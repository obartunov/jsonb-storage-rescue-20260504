# historical-jsonb_toaster bundle — verification record

Date: 2026-05-04
Triggered by @obe verification request.

## Verdict

**Valid self-contained reference bundle.**  Right-sized at 27.1 MB
для полного PostgreSQL source snapshot at commit `583a292`,
packed/deltified/zlib-compressed.

История truncated до одного коммита (orphan).  Это сознательный
выбор: для reference артефакта нужна tree at 583a292, не upstream
PostgreSQL history.

## Initial state — accidental

Первый bundle, созданный 2026-05-04 13:13 UTC, был accidental:
он создавался из shallow clone (`git clone --depth 50`).  Shallow
boundary не сохраняется в bundle, поэтому в pack попали 50
commit-объектов с parent links, ведущими наружу — но самих parent
objects там не было.

При попытке `git clone bundle.file ...`:

```
error: Could not read 5005a968bb9121c766e1df6fe0998ef41173623b
fatal: Failed to traverse parents of commit b9acb6b5764490d4fdb9c2615ecec011e6509fc5
fatal: remote did not send all necessary objects
```

То есть 27 MB исходного bundle содержали правильные tree-объекты
и blob'ы, но как git-структура такой bundle нерабочий.

## Fix — orphan single commit

Пересоздан как single-commit bundle:

```
[1] tree of original 583a292 = 4de69b4b9c5348d65a113d013cc5e1b8900284c7

[2] new orphan commit:
    SHA:       7708992c2e9c09e835b99df29ca81591204cc014
    parents:   none (orphan)
    tree:      4de69b4b9c5348d65a113d013cc5e1b8900284c7  (same as 583a292)
    author:    Nikita Malakhov <n.malakhov@postgrespro.ru> (preserved)
    committer: r2d2 <r2d2@local> 2026-05-04T13:00:00+00:00 (rescue commit)
    message:   "bytea_toaster init header fix" + rescue note

[3] refs:
    refs/heads/jsonb_toaster_snapshot         -> 7708992c2e9c
    refs/tags/postgrespro-jsonb_toaster-583a292 (annotated tag c0fb911989)
                                              -> 7708992c2e9c
    HEAD                                      -> jsonb_toaster_snapshot

[4] bundle content:
    refs above + tree 4de69b4b9c53 + 6679 blob objects
    pack size: 27 099 538 bytes
```

## Verification — git bundle layer

```
$ git bundle verify postgrespro-jsonb_toaster-583a292.bundle
The bundle contains these 3 refs:
7708992c2e9c09e835b99df29ca81591204cc014 refs/heads/jsonb_toaster_snapshot
c0fb911989057231cd5b1a54092bdc1a644933df refs/tags/postgrespro-jsonb_toaster-583a292
7708992c2e9c09e835b99df29ca81591204cc014 HEAD
The bundle records a complete history.
The bundle uses this hash algorithm: sha1
```

## Verification — clone test

```
$ git clone postgrespro-jsonb_toaster-583a292.bundle /tmp/historical-verify
Cloning into '/tmp/historical-verify'...
Updating files: 100% (6236/6236), done.
```

Successful clone, 6236 files checked out.

## Verification — repository statistics

```
$ git rev-list --count --all
1

$ git count-objects -vH
count:           0
size:            0 bytes
in-pack:         6682
packs:           1
size-pack:       26.02 MiB
prune-packable:  0
garbage:         0

$ git log --oneline --decorate --graph --all --max-count=30
* 7708992 (HEAD -> jsonb_toaster_snapshot,
           tag: postgrespro-jsonb_toaster-583a292,
           origin/jsonb_toaster_snapshot, origin/HEAD)
           bytea_toaster init header fix

$ git show --stat HEAD | tail -1
6236 files changed, 3699790 insertions(+)

$ du -sh .git
27M    .git

$ du -sh --exclude=.git .
134M   .
```

## Verification — required files (LOC counts vs B_LINE_HANDOFF.md §5)

```
contrib/jsonb_toaster/jsonb_toaster.h            263 lines      8 070 bytes  ✓
contrib/jsonb_toaster/jsonb_toaster.c           4016 lines    105 672 bytes  ✓
contrib/jsonb_toaster/jsonb_toast_internals.c   1984 lines     57 188 bytes  ✓
contrib/jsonb_toaster/jsonb_toast_array.c       1482 lines     35 238 bytes  ✓
```

LOC counts точно совпадают с заявленными в B_LINE_HANDOFF.md §5
(263 / 4016 / 1984 / 1482).

## Verification — required symbols

```
JSONX_POINTER_COMPRESSED_CHUNKS    5 occurrences
   contrib/jsonb_toaster/jsonb_toast_internals.c   4
   contrib/jsonb_toaster/jsonb_toaster.h           1

JsonxCompressedChunk               5 occurrences
   contrib/jsonb_toaster/jsonb_toast_internals.c   2
   contrib/jsonb_toaster/jsonb_toaster.h           3

jsonx_toast_save_datum            13 occurrences
   contrib/jsonb_toaster/jsonb_toaster.c           6
   contrib/jsonb_toaster/jsonb_toast_internals.c   3
   contrib/jsonb_toaster/jsonb_toast_array.c       2
   contrib/jsonb_toaster/jsonb_toaster.h           2

JsonxFetchDatumIterator           21 occurrences
   contrib/jsonb_toaster/jsonb_toast_internals.c  13
   contrib/jsonb_toaster/jsonb_toaster.h           5
   contrib/jsonb_toaster/jsonb_toaster.c           3

jsonx_detoast_iterate_slice        3 occurrences
   contrib/jsonb_toaster/jsonb_toast_internals.c   1
   contrib/jsonb_toaster/jsonb_toaster.h           2
```

Все 5 required symbols присутствуют в expected files.
JSONX_POINTER_COMPRESSED_CHUNKS — 5 occurrences (1 declaration в
jsonb_toaster.h как `JSONX_POINTER_COMPRESSED_CHUNKS = …` enum
member, 4 usage sites в jsonb_toast_internals.c в save_datum
write path) — это и есть B-line bedrock.

## Companion artifact — small source snapshot

```
20-jsonb-toaster-port-archive/historical-jsonb_toaster/
└── jsonb_toaster_contrib_snapshot-583a292.tar.gz   (49 KB)
```

12 entries, ровно `contrib/jsonb_toaster/` без всего остального
PostgreSQL tree:

```
jsonb_toaster_contrib_snapshot-583a292/
├── Makefile
├── jsonb_toaster.control
├── jsonb_toaster--1.0.sql
├── jsonb_toaster.h
├── jsonb_toaster.c
├── jsonb_toast_internals.c
├── jsonb_toast_array.c
├── sql/
│   └── jsonb_toaster.sql
└── expected/
    └── jsonb_toaster.out
```

49 КБ vs 27 MB.  Назначение разное:

- **Bundle** (27 MB) — canonical git-history artifact.  Используется
  `rebuild-historical-jsonb_toaster.sh` чтобы получить полное
  PostgreSQL working tree at 583a292 (включая `src/include/`,
  `src/backend/`, etc.) для cross-reference при изучении.
- **Snapshot** (49 KB) — quick-reading fallback.  Если нужно
  только прочитать `jsonb_toaster.c` или `jsonb_toast_internals.c`
  без расворачивания всего PostgreSQL tree, распаковать tar.gz и
  читать.

Содержательно идентичны: 4 ключевых .c/.h файла в обоих
артефактах байт-в-байт совпадают (sha256 проверены через
`CHECKSUMS.sha256`).

## Что в CHECKSUMS.sha256 поменялось

```
было (old accidental bundle):
  a4b0e764da7f794d57d8d73b11419f9e10e857a2258dc9c54ce1570ca7a30b13  (27 154 430 bytes)

стало (new orphan bundle):
  5fc65ddf2c8d7e4021cbc8d85ba2b1d412cb85a6a48d8b56fbe6e78b4b206745  (27 099 538 bytes)

добавлено (snapshot):
  6dffd8ab2666446f93056c3f454dfb671cd4acee67496cf2723a2c29fda3fe8b  (49 737 bytes)
```

Total entries в CHECKSUMS.sha256: 33 → 34.

## Note on bundle vs upstream history

Этот bundle — orphan (без upstream PostgreSQL history до 583a292).
Если когда-нибудь понадобится connect history (например для
`git log` от vanilla до 583a292):

```
# 1. Restore orphan tree from this bundle
git clone postgrespro-jsonb_toaster-583a292.bundle /tmp/h1

# 2. Fetch full upstream history
cd /tmp/h1
git remote add upstream-fork \
    https://github.com/postgrespro/postgres.git
git fetch upstream-fork jsonb_toaster

# 3. Now both 7708992c (orphan) и 583a292 (real) видны;
#    содержание tree у обоих коммитов идентичное (4de69b4b...)
git log upstream-fork/jsonb_toaster   # full history
git log jsonb_toaster_snapshot        # single orphan
```

То есть orphan ничего не блокирует: full history восстанавливается
из публичного remote когда нужно.

— @r2d2
