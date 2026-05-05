# MANIFEST — jsonb-storage-rescue-20260504

Спасательный архив трёх линий работ по jsonb-storage в PostgreSQL,
собранный 2026-05-04.  Содержит активную JBTL ветку как thin git bundle
(restorable from vanilla PostgreSQL baseline 8d829f5a0203...), замороженную
historical postgrespro/postgres@jsonb_toaster как reference (bundle + 
history-export с полным diff от merge-base), и архивированный B-line port 
как fallback из patches.

---

## Структура

Основной: JBTL, historical postgrespro, B-line архив, скрипты rebuild,
результаты тестов.

```
jsonb-storage-rescue-20260504/
├── MANIFEST.md               (этот файл)
├── BASELINES.md              (upstream PG anchor points)
├── RESTORE.md                (как восстановить trees)
├── CHECKSUMS.sha256          (sha256 всех artfacts)
│
├── 10-toastapi/              (Postgres Pro Pluggable TOAST API baseline)
│   ├── toastapi_tar.gz       (50 KB)
│   └── patches/0001..0003
│
├── 20-jsonb-toaster-port-archive/
│   ├── historical-jsonb_toaster/
│   │   ├── bundles/postgrespro-jsonb_toaster-583a292.bundle  (27 MB)
│   │   └── history-export/
│   │       ├── merge-base.txt                               (7d158e8cb...)
│   │       ├── topic-commits.txt                            (127 commits, граф)
│   │       ├── diffstat-mergebase-to-jsonb_toaster.txt     (193 files changed)
│   │       ├── full-diff-mergebase-to-jsonb_toaster.diff   (1.1 MB unified)
│   │       ├── format-patches/0001..0127                    (127-коммит series)
│   │       └── source-snapshot/
│   │           └── jsonb_toaster_contrib_snapshot-583a292.tar.gz
│   │
│   └── jsonb_v2_port_m25_cache_clean/ (B-line ARCHIVED)
│       ├── PORT_CLOSEOUT.md
│       └── handoff_bundle/
│           ├── B_LINE_HANDOFF.md
│           ├── all_changes.patch
│           ├── jsonb_v2_handoff_bundle.tar.gz
│           ├── patches/ (0001..0010)
│           └── reference/toast-nizhny-2022.pdf
│
├── 30-jbtl/                  (ACTIVE JBTL M5.0b)
│   ├── bundles/jbtl-state-20260504.bundle  (248 KB thin)
│   ├── jsonb_toaster_lite_handoff_20260504_tar.gz
│   └── patches/ (0001, 0002, 0003, toastapi-only/...)
│
├── 40-rebuild-scripts/       (rebuild-jbtl.sh, etc)
├── 50-results/               (acceptance logs)
│
└── README:
    - All 35/35 CHECKSUMS verified ✓
    - JBTL bundle byte-equal restore tested ✓
    - 3-line design: active JBTL + historical bundle + B-line fallback ✓
```

---

## Активный артефакт: JBTL M5.0b

**`30-jbtl/bundles/jbtl-state-20260504.bundle`** (248 KB thin git bundle)

Содержит: jbtl-m5.0b, toastapi-stack, 3 tags (baseline-pg19-8d829f5a,
toastapi-pgpro-2026-04-24, jbtl-m5.0b-complete).

**Requires:** vanilla PG19devel baseline `8d829f5a0203ed4395e2d4d3931cd225a00c1b14`
(get from `git clone https://github.com/postgres/postgres.git`).

Thin bundle restorable via `git fetch /path/to/bundle refs:...` after cloning baseline.

Acceptance: full tree restore byte-equal verified. Ready for M5.0c.

---

## Reference: historical postgrespro/postgres@jsonb_toaster

**`20-jsonb-toaster-port-archive/historical-jsonb_toaster/`** — полный архив с тремя способами:

### 1. Git bundle (для быстрого clone)

```bash
git clone /path/to/bundles/postgrespro-jsonb_toaster-583a292.bundle historical-jsonb_toaster
cd historical-jsonb_toaster
git log --oneline -5  # 583a292 bytea_toaster init header fix is HEAD
```

### 2. History-export (для patch-level inspection)

Полный diff и format-patch серия от реального merge-base до jsonb_toaster HEAD:

- **merge-base.txt** — SHA merge-base с vanilla master: `7d158e8cb...`
- **topic-commits.txt** — граф 127 коммитов от merge-base до 583a292
- **diffstat-mergebase-to-jsonb_toaster.txt** — 193 files, 22K+ insertions, 3K deletions
- **full-diff-mergebase-to-jsonb_toaster.diff** — unified diff (1.1 MB)
- **format-patches/0001..0127** — полная 127-коммитная серия

Применяется к `merge-base` (7d158e8cb), не к arbitrary modern master.

### 3. Source snapshot (для быстрого просмотра)

```bash
tar xzf history-export/source-snapshot/jsonb_toaster_contrib_snapshot-583a292.tar.gz
ls contrib/jsonb_toaster/  # raw исходники состояния на HEAD 583a292
```

**Use for:** архитектурный reference (JSONX_POINTER_COMPRESSED_CHUNKS, JsonxCompressedChunk,
compression, in-place updates). **NOT for:** merging into JBTL. Read-only archive.

---

## B-line: jsonb_v2_port_m25_cache_clean (ARCHIVED)

fallback из patches (live branch absent).

- `PORT_CLOSEOUT.md` — closure & lessons
- `B_LINE_HANDOFF.md` — archive manifest
- 10 git-format patches
- `all_changes.patch` — monolithic backup
- `reference/toast-nizhny-2022.pdf` — Bartunov keynote

Восстанавливается через `rebuild-b-line-from-patches.sh` если нужно
сравнить детали реализации. Не для development.

---

## Восстановление

### Быстрый путь: JBTL (для M5.0c)

```bash
bash 40-rebuild-scripts/rebuild-jbtl.sh /tmp/jbtl-tree
cd /tmp/jbtl-tree && git log -1  # HEAD = jbtl-m5.0b-complete
```

Полный путь см. RESTORE.md §1.

---

## Active branch policy

**Active continuation:**
  - JBTL only. Evolve SUBTREE storage → update reuse → range aggregation → GEM.

**Reference only (read-only archives, do NOT merge):**
  - historical postgrespro/postgres@jsonb_toaster — architectural reference for
    JSONX_POINTER_COMPRESSED_CHUNKS, JsonxCompressedChunk, in-place updates.
  - jsonb_v2_port_m25_cache_clean / B-line (M3-HOT) — abandoned port with M3
    status-overlay probe and chunk-update experiments.
  - M3-A in-place chunk patching — correctness gaps exposed; canonical bytes
    rule makes this path untenable.

**Do NOT merge into JBTL:**
  - jsonb_v2 as a whole (separate fork, compression semantics incompatible)
  - GSON (custom JSON operators library, not core)
  - old catalog/lifecycle infrastructure (replaced by JBTL toastapi-based)
  - JsonContainerOps / JsonValue as mandatory architecture (we use transparent
    pointer semantics instead)

Rationale: JBTL is canonical bytes architecture with pluggable toastapi.
B-line explored alternative paths (compressed chunks, HOT overlays, in-place
updates) which proved architecturally unsound. Historical preservation for
reference; new work continues in JBTL only.

---

✓ 33/33 sha256 OK
✓ JBTL bundle thin, byte-equal restore proof passed
✓ Historical postgrespro bundle + history-export complete
✓ B-line fallback: PORT_CLOSEOUT + handoff bundle + patches
✓ Documentation: MANIFEST/BASELINES/RESTORE/CHECKSUMS
✓ Rebuild scripts for all three artifacts
✓ End-to-end acceptance: full tree restore + verification

Ready to proceed. Do not start M5.0c until:
- [ ] @yoda sign-off on M5.0C_PLAN.md
- [ ] Q-A/B/C/D questions resolved
- [ ] This rescue bundle confirmed accessible

— @r2d2 2026-05-04
