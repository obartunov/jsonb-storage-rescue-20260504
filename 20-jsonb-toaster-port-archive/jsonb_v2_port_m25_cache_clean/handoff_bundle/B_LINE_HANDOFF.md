# jsonb_v2 / M3-HOT → B-line — Session Handoff

Date: 2026-04-30 / 2026-05-01
Outgoing session transcript: `/mnt/transcripts/2026-04-30-23-30-11-jsonb-v2-m3hot-bline-pivot.txt`
This handoff: `/home/claude/m3hot_evidence/B_LINE_HANDOFF.md`
Bundle: `/home/claude/m3hot_evidence/handoff_bundle/`

## 0. Required reading before any B-line work

Read in this order. Do not skip. Each item is the architectural anchor for the next.

1. **`reference/toast-nizhny-2022.pdf`** — Bartunov "New TOAST in town: One Toast Fits All" talk, PGMeetup.NN 2022. The architectural anchor for everything in this tree. Establishes the curse of TOAST (full chunk duplication on UPDATE, no partial detoast), the proposed remedies (per-chunk compression, sliced detoast, in-place diff updates, shared TOAST), and the pluggable-TOAST API as the legal way to ship them. Slides on "Jsonb deTOAST improvements" enumerate the optimizations that the `jsonb_toaster` branch implements; the talk's TODO slide ("Updates for long chunked arrays — rewrite only affected chunks") is the B-line itself.

2. **`postgrespro/postgres@jsonb_toaster` branch** — clone via `git clone --depth 1 -b jsonb_toaster https://github.com/postgrespro/postgres.git /tmp/jsonb_toaster_branch`. The actual implementation of all optimizations described in the talk. Our `contrib/jsonb_v2/` is a sequential port of subsets of this branch; the still-to-port pieces for B-line are listed in section 5.

3. **This document, sections 1–9** below.


## 1. State of the code

PostgreSQL development tree: `/home/claude/postgres`
Branch: `jsonb_v2_port_m25_cache_clean`
HEAD: `b4f58f04e24b39fa76fda3799a010ffa0f2269ad` ("jsonb_v2: slot small top-level strings automatically")
Working tree: clean.
Built install: `/home/claude/pg-install/`, cluster `/home/claude/pgdata` (port 5432).

Commit chain from vanilla PG19devel anchor up to HEAD (10 commits, in apply order):

| # | hash (origin) | author | what |
|---|---|---|---|
| baseline | `3dd42ee9` | upstream | vanilla PG19devel anchor — "Suppress 'has no symbols' linker warnings on macOS" |
| 1 | `2c021b0a` | Malakhov | Pluggable TOAST API — core patch [1/3] core changes |
| 2 | `5aed9e9d` | Malakhov | Pluggable TOAST API — core patch [2/3] infrastructure |
| 3 | `a9f1b83b` | Malakhov | Pluggable TOAST API — core patch [3/3] bytea appendable |
| 4 | `2f6be891` | r2d2 | WIP dirty rescue before M3-HOT-PROBE (M2.5/M3-A handoff state) |
| 5 | `66ef68e7` | r2d2 | jsonb_v2: M3-HOT status overlay probe |
| 6 | `e97d33a0` | r2d2 | jsonb_v2: add M3-HOT basic regression test |
| 7 | `c6aff8eb` | r2d2 | jsonb_v2: add M3-HOT README and runner |
| 8 | `428d0a85` | r2d2 | jsonb_v2: reframe Habr UC4 as status-only hot overlay probe |
| 9 | `702e1ec2` | r2d2 | jsonb_v2: fix multi-key correctness gap in M3-HOT hot path |
| 10 | `b4f58f04` | r2d2 | jsonb_v2: slot small top-level strings automatically (current HEAD) |

Commit 4 (`2f6be891`) is itself a roll-up of M1 → M2 → M2.5 → M3 → M3-A work that was committed as "WIP dirty rescue" before the M3-HOT iteration began. It includes:

- `contrib/jsonb_v2/` (initial M1/M2/M2.5/M3 port: 5 directory modes, vtable plug-in, scalar dir, subtree cache, parent_off/parent_len, M3-A in-place chunk patching via `systable_inplace_update_*`)
- four core-side helper patches that the M3-A path depends on:
  - `00-genam-toast-relations-relax.diff`
  - `01-jsonb-vtable-struct.diff` (defines `JsonbToastRoutine` with `get_object_field` and `set_scalar_field`)
  - `03-toast-helper-update-hook-priority.diff`
  - `04-toastapi-relaxed-assert.diff`

These four patches are part of commit 4's diff against commit 3, not separately committed.

## 2. Bundle layout

`/home/claude/m3hot_evidence/handoff_bundle/`:

```
patches/
  0001-Pluggable-TOAST-API-core-patch-1-3-core-changes-nece.patch
  0002-Pluggable-TOAST-API-core-patch-2-3-TOAST-API.-Infras.patch
  0003-Pluggable-TOAST-API-core-patch-3-3-bytea-appendable-.patch
  0004-WIP-dirty-rescue-before-M3-HOT-PROBE.patch
  0005-jsonb_v2-M3-HOT-status-overlay-probe.patch
  0006-jsonb_v2-add-M3-HOT-basic-regression-test.patch
  0007-jsonb_v2-add-M3-HOT-README-and-runner.patch
  0008-jsonb_v2-reframe-Habr-UC4-as-status-only-hot-overlay.patch
  0009-jsonb_v2-fix-multi-key-correctness-gap-in-M3-HOT-hot.patch
  0010-jsonb_v2-slot-small-top-level-strings-automatically.patch
all_changes.patch        # monolithic backup, 11247 lines, md5 18cb3b9bc99bbd161c29f7468ff166bc
reference/
  toast-nizhny-2022.pdf  # Bartunov "New TOAST in town: One Toast Fits All" talk
                         # 4.9 MB, md5 9f0e56d3bdb67ed206bda268c0f5a609
                         # The architectural anchor for this whole effort —
                         # MUST READ before starting B-line work.
```

Total: 10 git format-patch files + 1 monolithic backup + 1 reference talk PDF. ~5.4 MB.

## 3. Reproducibility — verified

The series was applied to a fresh clone of vanilla PG19devel at `3dd42ee9`, built, installed, regression-tested. All 4 jsonb_v2 tests passed:

```
ok 1   - m3hot_basic         454 ms
ok 2   - m3hot_renamed_key   305 ms
ok 3   - m3hot_multislot     274 ms
ok 4   - m3hot_multikey      250 ms
1..4
# All 4 tests passed.
```

Build artifacts confirmed:
- `build/contrib/jsonb_v2/jsonb_v2.so`
- `build/contrib/toastapi/toastapi.so`

Content equality between rebuilt tree and origin verified via `diff -r --brief contrib/jsonb_v2 contrib/toastapi src/include/utils/jsonb.h` — zero divergence.

Commit hashes after `git am` differ from origin (different timestamps/committers — expected). To preserve original hashes, use `all_changes.patch` with `git apply` plus a single composite commit, or use `git fetch` from the dev host.

## 4. Rebuild instructions for new session

### From the bundle (clean baseline reproduction)

```bash
# 1. Get vanilla PG19devel
git clone https://github.com/postgres/postgres.git pg
cd pg
git checkout 3dd42ee97b812c0711b4d18e9cab069065367dca

# 2. Apply all 10 patches in order
git config user.email handoff@local
git config user.name handoff
git am /path/to/handoff_bundle/patches/*.patch

# 3. Verify HEAD content matches expected
test -f contrib/jsonb_v2/jsonb_v2.c
test -f contrib/jsonb_v2/sql/m3hot_basic.sql
test -f contrib/toastapi/toastapi.c
grep -c "JSONB_V2_MODE_DIR_V4" contrib/jsonb_v2/jsonb_v2.c    # expect: 14+
grep -c "JSV_HOT_ENUM_LOCAL"   contrib/jsonb_v2/jsonb_v2.c    # expect: 13+

# 4. Build
mkdir -p $HOME/pg-install
meson setup build --prefix=$HOME/pg-install -Dcassert=true -Dbuildtype=debug
ninja -C build
meson install -C build

# 5. Init cluster
mkdir -p $HOME/pgdata
$HOME/pg-install/bin/initdb -D $HOME/pgdata
echo "shared_preload_libraries = 'toastapi'" >> $HOME/pgdata/postgresql.conf
$HOME/pg-install/bin/pg_ctl -D $HOME/pgdata -l $HOME/pg.log start

# 6. Run regression tests
PATH=$HOME/pg-install/bin:$PATH \
  make -C contrib/jsonb_v2 USE_PGXS=1 installcheck \
       PGUSER=$USER PGHOST=/tmp PGPORT=5432

# Expected output:
#   ok 1   - m3hot_basic
#   ok 2   - m3hot_renamed_key
#   ok 3   - m3hot_multislot
#   ok 4   - m3hot_multikey
#   1..4
#   # All 4 tests passed.
```

### Fallback if `git am` fails

Use the monolithic patch:

```bash
git checkout 3dd42ee97b812c0711b4d18e9cab069065367dca
git apply /path/to/handoff_bundle/all_changes.patch
git add -A && git commit -m "jsonb_v2 M3-HOT bundle (squashed)"
```

History is lost but content is identical.

## 5. Reference branch for B-line port (NEXT WORK)

`postgrespro/postgres` branch `jsonb_toaster` contains the full `contrib/jsonb_toaster/` (7745 LOC across 4 files) plus the GSON layer (skipped in our port). This is the source of all M-line work to date and the source of the still-to-port pieces for B-line.

```bash
git clone --depth 1 -b jsonb_toaster \
  https://github.com/postgrespro/postgres.git /tmp/jsonb_toaster_branch
```

Key files (relative to that clone):

```
contrib/jsonb_toaster/jsonb_toaster.h            (263 LOC)  pointer types, public API
contrib/jsonb_toaster/jsonb_toaster.c           (4016 LOC)  vtable, plug-in points
contrib/jsonb_toaster/jsonb_toast_internals.c   (1984 LOC)  TOAST machinery (B-line bedrock)
contrib/jsonb_toaster/jsonb_toast_array.c       (1482 LOC)  chunked array path
```

Eight pointer types defined in `jsonb_toaster.h`; mapping to our state:

| pointer type | our port status | role |
|---|---|---|
| `JSONX_PLAIN_JSONB` | n/a (we use vanilla TOAST baseline) | regular jsonb |
| `JSONX_POINTER` | DIR_V3 (M2.5) | jsonx-aware ordinary chunked storage |
| `JSONX_POINTER_DIRECT_TIDS` | not ported | inline chunk TID array (read optimization, defer) |
| `JSONX_POINTER_DIRECT_TIDS_COMP` | not ported | + compressed TIDs (defer) |
| **`JSONX_POINTER_COMPRESSED_CHUNKS`** | **NOT PORTED — B-line bedrock** | per-chunk compression, enables partial update |
| `JSONX_POINTER_DIFF` | DIR_V4 / HOT_ENUM_LOCAL (M3-HOT) | inline diff (A-line, archived) |
| `JSONX_POINTER_DIFF_COMP` | not ported | + compressed (defer) |
| `JSONX_CHUCKED_ARRAY` | not ported | chunked array (out of B-line proof scope) |

## 6. Architectural taxonomy

**A-line (overlay / lazy update). Frozen as Habr-status probe, not extended.**

- M3-HOT (DIR_V4 + HOT_ENUM_LOCAL) ports `JSONX_POINTER_DIFF`.
- M3-A in-place chunk patching ports the directory-mutation path.
- Acceptance: status-only hot overlay probe (one hardcoded shape rule: top-level scalar string ≤ 32 bytes). 3.2× faster than master, 30.6× less WAL, zero TOAST growth, 10/10 md5 correctness on Habr UC4.
- Multi-key correctness gap fixed in commit 9 (`702e1ec2`): non-hot key changes now strictly validated; hot path bails to vanilla retoast on any non-hot mutation.
- Slot policy in commit 10 (`b4f58f04`) is shape-based (length ≤ 32), no hardcoded key name.

**B-line (physical partial update / shared TOAST). Mainline. NEXT WORK.**

Invariant (per @yoda):

> canonical JSONB bytes are the truth. Directory may exist only as derived metadata. Directory must not contain a different logical value from the parent chunks.

This rules out everything in M3-HOT (DIFF) as mainline. M3-HOT stays archived.

Bedrock to port from `jsonb_toaster.c`/`jsonb_toast_internals.c`:

1. `JSONX_POINTER_COMPRESSED_CHUNKS` storage path
   - `JsonxCompressedChunk` struct + `compress_chunks=true` write path in `jsonx_toast_save_datum` (line ≈488 onwards)
   - chunk_seq stores last-byte-offset of chunk (not sequence number)
2. `JsonxFetchDatumIterator` / `JsonxDetoastIteratorData` infrastructure
   - `jsonx_create_detoast_iterator`
   - `jsonx_detoast_iterate_slice`
   - `fetch_datum_decompress_chunk`
3. Partial update mechanic
   - identify chunk range overlapping changed byte range
   - rewrite only those chunks, reuse the rest
   - cross-version chunk sharing is **not** in `jsonb_toaster` itself — it's a separate `3_toaster_snapshot` patch from the four-patch series, not yet investigated.

Smallest B-line proof probe (already specified, see B-line artifact report at end of transcript and section below):

- one new mode `JSONB_V2_MODE_COMPRESSED_CHUNKS`
- same Habr UC4 dataset, same `ready → done` UPDATE
- three falsifying signals:
  1. `md5(payload::text) == default_toaster_equiv` — canonical-bytes invariant
  2. `0 < chunks_rewritten < total_chunks` — partial rewrite mechanic engaged
  3. WAL volume scales with `chunks_rewritten`, not total payload size

If signal 3 fails while 1 and 2 pass, the snapshot-sharing patch (`3_toaster_snapshot`) is needed; that's a useful negative result.

## 7. What does NOT carry forward

- All M3-HOT logic (DIR_V4 read/write, HOT_ENUM_LOCAL, overlay materialization). Frozen as probe.
- M3-A in-place chunk patching is a delicate corner case (mutates parent chunks under directory); B-line replaces it with chunk-range rewrite.
- GSON wrapper (skipped in the port from M1 onwards — keep skipping).
- DIRECT_TIDS / DIRECT_TIDS_COMP optimizations (defer; have a real VACUUM FULL tax).
- compress_fields / shared TOAST optimization (orthogonal to partial update; defer).
- chunked array mode (out of scope for the proof probe).

## 8. Lessons / anti-patterns from this session

1. **Use git, not web. Use the PDF in the bundle, not online fetch.** When a public branch is referenced, `git clone` it locally — do not try to fetch tree views via web (robots.txt blocks). When the talk PDF is referenced, read `reference/toast-nizhny-2022.pdf` from the bundle directly — do not try to fetch from `sai.msu.su` (slow, sometimes unreachable). The branch was always available at `https://github.com/postgrespro/postgres.git -b jsonb_toaster`; the talk PDF is now in the bundle. I wasted multiple turns on web_fetch and search_snippet attempts when both artifacts were one local read away.

2. **The current `jsonb_v2` is a port, not green-field.** Do not write design-from-memory documents about "what we should do for jsonb partial update". The branch already implemented it. Read the source, identify what's already ported, port what's not.

3. **Strange file state — verify before reset.** When file content "looks impossible" do `md5sum`, `wc -l`, `git diff --stat`, `grep exact symbols` BEFORE assuming filesystem drift or corruption. One full work session was almost wasted because of a phantom "drift" that was actually correct on disk.

4. **Backend-local counters mislead acceptance.** `jsonb_v2_stats_local` is process-private static. Cross-session reads return zeros even when hot path fires every time. Reliable cross-session signal is TOAST size delta; runner architecture must respect this.

5. **Don't generalize a probe.** Per @yoda directive after M3-HOT acceptance: do not pretend jsonb_v2 is a generic jsonb_set solution. The user-facing framing ("Habr UC4: status-only hot overlay probe") is narrower than the technical capability and that's intentional.

## 9. Open items for new session (priority order)

1. **B-line proof probe** — port `JSONX_POINTER_COMPRESSED_CHUNKS` path from `/tmp/jsonb_toaster_branch/contrib/jsonb_toaster/jsonb_toast_internals.c`. Smallest viable: just the storage + iterator. Add one new mode tag `JSONB_V2_MODE_COMPRESSED_CHUNKS`.
2. **Partial-rewrite update path** — using the new mode, implement chunk-range rewrite for the canonical Habr `ready → done` case. Hold to the B-line invariant.
3. **Decide on snapshot sharing** — measure WAL after #1+#2 first; if WAL still scales with payload not with rewritten chunks, then port `3_toaster_snapshot` from the patch series.
4. **Roadmap items deferred under A-line** (low priority now): A.3 Python verifier with non-zero exit, A.2 shared-memory counters.

## 10. Pointers

- Outgoing transcript: `/mnt/transcripts/2026-04-30-23-30-11-jsonb-v2-m3hot-bline-pivot.txt`
- Tree: `/home/claude/postgres` at HEAD `b4f58f04`
- Bundle: `/home/claude/m3hot_evidence/handoff_bundle/`
- Evidence and reports: `/home/claude/m3hot_evidence/`
  - `M3HOT_HANDOFF.md` — A-line handoff (M3-HOT freeze)
  - `M3HOT_ACCEPTANCE_v01.md` — A-line detailed acceptance write-up
  - `HABR_UC4_REPORT_v1.md` — also tracked in tree at `contrib/jsonb_v2/doc/`
  - `xpb_uc4_v1report_7run_v01.tsv` — raw 7-iteration TSV
- Reference branch: clone `postgrespro/postgres@jsonb_toaster` to `/tmp/jsonb_toaster_branch` per section 5
