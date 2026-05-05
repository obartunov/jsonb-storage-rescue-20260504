# RESTORE — как восстановить дерево из rescue bundle

Три независимых пути восстановления.  Минимальный нужный для
продолжения работы — §1 (JBTL).  §2 и §3 — для reference / lessons.

Все скрипты в `40-rebuild-scripts/` запускаются через `bash <script>.sh`
(`chmod +x` на `/mnt/user-data/outputs` mount не работает; на dev-host
после копирования можно выставить execute bit как обычно).

---

## 1.  JBTL active dev tree (рекомендованный путь)

Восстанавливает `m5.0b-complete` HEAD для продолжения M5.0c.
Использует thin git bundle поверх vanilla postgres clone.

### Минимальные команды (вручную)

```bash
# 1. Clone vanilla postgres
git clone --filter=blob:none https://github.com/postgres/postgres.git pg
cd pg

# 2. Verify bundle (опционально)
git bundle verify /path/to/30-jbtl/bundles/jbtl-state-20260504.bundle

# 3. Fetch our refs from bundle
git fetch /path/to/30-jbtl/bundles/jbtl-state-20260504.bundle \
    'refs/heads/jbtl-m5.0b:refs/heads/jbtl-m5.0b' \
    'refs/heads/toastapi-stack:refs/heads/toastapi-stack' \
    'refs/tags/baseline-pg19-8d829f5a:refs/tags/baseline-pg19-8d829f5a' \
    'refs/tags/toastapi-pgpro-2026-04-24:refs/tags/toastapi-pgpro-2026-04-24' \
    'refs/tags/jbtl-m5.0b-complete:refs/tags/jbtl-m5.0b-complete'

# 4. Checkout JBTL active
git checkout jbtl-m5.0b
```

Альтернатива через clone-from-bundle ниже не работает для thin
bundle: `git clone bundle.file` ожидает self-contained bundle, а
наш thin требует baseline commit извне.

### Через скрипт

```bash
bash /path/to/40-rebuild-scripts/rebuild-jbtl.sh /tmp/jbtl-tree
```

### Sanity checks после восстановления

```bash
cd /tmp/jbtl-tree
git log --oneline --decorate -8       # должно быть 8 коммитов от 8d829f5a02
git tag --points-at HEAD               # → jbtl-m5.0b-complete
test -f contrib/jsonb_toaster_lite/jsonb_toaster_lite.c
test -f contrib/toastapi/toastapi.c
test -f contrib/bytea_toaster/Makefile
grep -c "JBTL_POINTER_SUBTREE" contrib/jsonb_toaster_lite/jsonb_toaster_lite.h
# expect: ≥ 5
```

### Build (если нужен)

```bash
cd /tmp/jbtl-tree
mkdir -p $HOME/pg-install
./configure --enable-debug --enable-cassert --without-icu \
            --prefix=$HOME/pg-install
make -j$(nproc)
make install
make -C contrib/toastapi install
make -C contrib/bytea_toaster install
make -C contrib/jsonb_toaster_lite install

initdb -D /tmp/pgdata
echo "shared_preload_libraries = 'toastapi'" >> /tmp/pgdata/postgresql.conf
$HOME/pg-install/bin/pg_ctl -D /tmp/pgdata -l /tmp/pg.log -o '-p 5433' start

make -C contrib/toastapi              installcheck PGPORT=5433 USE_PGXS=1 \
    PG_CONFIG=$HOME/pg-install/bin/pg_config
make -C contrib/bytea_toaster         installcheck PGPORT=5433 USE_PGXS=1 \
    PG_CONFIG=$HOME/pg-install/bin/pg_config
make -C contrib/jsonb_toaster_lite    installcheck PGPORT=5433 USE_PGXS=1 \
    PG_CONFIG=$HOME/pg-install/bin/pg_config
```

Ожидаемая матрица: `19/19` (1 + 1 + 17), как в `CHECKS.md`
оригинального handoff.

---

## 2.  Historical postgrespro/postgres@jsonb_toaster (reference)

Read-only клон для архитектурных ссылок.  Доступно в три способа инспектирования:

### Способ 1: git bundle (самый быстрый для clone)

```bash
git clone /path/to/20-jsonb-toaster-port-archive/historical-jsonb_toaster/bundles/postgrespro-jsonb_toaster-583a292.bundle \
    historical-jsonb_toaster
cd historical-jsonb_toaster
git log --oneline -3
# Expect: 583a292 bytea_toaster init header fix (first in log, chronologically last)
git tag -l postgrespro*
# Expect: postgrespro-jsonb_toaster-583a292
```

### Способ 2: history-export — полный diff и format-patch серия от merge-base

```bash
EXPORT=/path/to/20-jsonb-toaster-port-archive/historical-jsonb_toaster/history-export

# Merge-base SHA между master и jsonb_toaster
cat "$EXPORT/merge-base.txt"  # 7d158e8cb44b602ab76a3660b9f5f5c5c5992a1f

# История: 127 коммитов от merge-base до HEAD (583a292)
less "$EXPORT/topic-commits.txt"  # граф коммитов

# Статистика: 193 files changed, 22K+ insertions, 3K deletions
cat "$EXPORT/diffstat-mergebase-to-jsonb_toaster.txt"

# Полный unified diff (1.1 MB)
less "$EXPORT/full-diff-mergebase-to-jsonb_toaster.diff"

# Полная 127-коммитная format-patch серия
ls "$EXPORT/format-patches/"  # 0001..0127 patches
```

**Важно:** `full-diff-mergebase-to-jsonb_toaster.diff` и `format-patches/` применяются к
merge-base commit (7d158e8cb...), не к текущему upstream master. Если применяете:

```bash
# Правильно:
git checkout 7d158e8cb...  # merge-base
git am /path/to/format-patches/*.patch

# Неправильно:
git checkout master  # arbitrary modern master
git apply full-diff...  # может не примениться
```

### Способ 3: source-snapshot (для быстрого просмотра исходников)

```bash
tar xzf /path/to/history-export/source-snapshot/jsonb_toaster_contrib_snapshot-583a292.tar.gz
ls -la contrib/jsonb_toaster/
```

### Через скрипт

```bash
bash /path/to/40-rebuild-scripts/rebuild-historical-jsonb_toaster.sh \
     /tmp/historical
```

### Ключевые файлы для изучения

Соответствие pointer-форм JBTL ↔ jsonb_toaster (JSONX_POINTER_COMPRESSED_CHUNKS и т.д.) —
в `PORT_CLOSEOUT.md §8` B-line каталога. В historical tree:

```
contrib/jsonb_toaster/jsonb_toaster.h            (~263 LOC)
contrib/jsonb_toaster/jsonb_toaster.c           (~4016 LOC)
contrib/jsonb_toaster/jsonb_toast_internals.c   (~1984 LOC)
contrib/jsonb_toaster/jsonb_toast_array.c       (~1482 LOC)
```

---

## 3.  B-line jsonb_v2_port_m25_cache_clean (fallback из patches)

ARCHIVED, восстанавливается только если нужно сравнить детали
M3-HOT реализации с текущим JBTL дизайном.  Не для слияния.

Live branch у нас отсутствует (Олег-side dev-host) — поэтому путь
через `git am` 10-патчевой серии.  SHA коммитов после восстановления
будут отличаться от оригинальных (committer rewrite); содержание
файлов идентично.

### Команды

```bash
# 1. Clone vanilla postgres at B-line baseline
git clone https://github.com/postgres/postgres.git pg-bline
cd pg-bline
git checkout 3dd42ee97b812c0711b4d18e9cab069065367dca
git config user.email "rebuild@local"
git config user.name  "rebuild"

# 2. Apply 10 patches in order
PATCHES=/path/to/20-jsonb-toaster-port-archive/jsonb_v2_port_m25_cache_clean/handoff_bundle/patches
git am --committer-date-is-author-date "$PATCHES"/*.patch

# 3. Sanity
test -f contrib/jsonb_v2/jsonb_v2.c
test -f contrib/jsonb_v2/sql/m3hot_basic.sql
grep -c "JSONB_V2_MODE_DIR_V4" contrib/jsonb_v2/jsonb_v2.c    # expect: 14+
grep -c "JSV_HOT_ENUM_LOCAL"   contrib/jsonb_v2/jsonb_v2.c    # expect: 13+
```

### Через скрипт

```bash
bash /path/to/40-rebuild-scripts/rebuild-b-line-from-patches.sh \
     /tmp/jsonb_v2_b-line
```

### Альтернатива: monolithic squash

Если `git am` хвостом упирается в conflict (committer-side issue):

```bash
git checkout 3dd42ee97b812c0711b4d18e9cab069065367dca
git apply /path/to/handoff_bundle/all_changes.patch
git add -A && git commit -m "jsonb_v2 M3-HOT bundle (squashed)"
```

История теряется (1 monolithic commit вместо 10), но содержимое
дерева идентично.

---

## Проверка целостности перед восстановлением

```bash
cd /path/to/jsonb-storage-rescue-20260504
sha256sum -c CHECKSUMS.sha256
```

Все строки должны напечатать `: OK`.

---

## Что делать если bundle повреждён

1. JBTL bundle восстанавливается из patches:
   - vanilla `8d829f5a02`
   - `git am 10-toastapi/patches/0001..0003`
   - `git am 30-jbtl/patches/0001-...M5.0b-ship.patch`
   - `git am 30-jbtl/patches/0002-...pre-commit-review-fixes.patch`
   - `git am 30-jbtl/patches/toastapi-only/0001-toastapi-qualified-name-fix.patch`
   - `git am 30-jbtl/patches/toastapi-only/0002-jsonb_toaster_lite-nondefault-schema-smoke.patch`
   - SHA будут другие, но дерево идентично.

2. Historical bundle: `git clone -b jsonb_toaster
   https://github.com/postgrespro/postgres.git`.  Public source
   доступен.

3. B-line: уже работает через patches как описано в §3.

То есть bundles — оптимизация, не единственный путь.  Patches —
authoritative source.

— @r2d2
