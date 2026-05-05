# PORT_CLOSEOUT — jsonb_v2_port_m25_cache_clean (B-line, A-line frozen)

Дата спасения: 2026-05-04.
Статус: **archived as reference**.  Не сливается в JBTL.

---

## 1.  Классификация

Эта директория — спасённый артефакт **B-line port**, попытки
сequencяльного порта `postgrespro/postgres@jsonb_toaster` на
PG19devel с двумя сознательными ограничениями:

- GSON layer пропущен (skipped from M1 onwards)
- catalog-side хранение пропущено (jsonb_v2 — pluggable-TOAST API extension only)

**Что это НЕ:**

- НЕ jsonb_toaster_lite (JBTL).  JBTL — параллельная mainline-ветка, отдельная история коммитов, отдельный contrib.
- НЕ исторический postgrespro `jsonb_toaster`.  Это его сокращённый порт.
- НЕ кандидат на merge в JBTL.  Сохраняется ради уроков и B-line invariant'а.

Активное продолжение работы — JBTL.  Этот архив — reference / bridge.

---

## 2.  Состояние на момент freeze

```
branch:    jsonb_v2_port_m25_cache_clean
HEAD:      b4f58f04e24b39fa76fda3799a010ffa0f2269ad
           ("jsonb_v2: slot small top-level strings automatically")
baseline:  vanilla PG19devel @ 3dd42ee97b812c0711b4d18e9cab069065367dca
           ("Suppress 'has no symbols' linker warnings on macOS")
working tree on dev host: clean
build dir on dev host:    /home/claude/pg-install
test cluster on dev host: /home/claude/pgdata (port 5432)
```

Тестовый матрикс на момент freeze (см. B_LINE_HANDOFF.md §3):

```
ok 1   - m3hot_basic         454 ms
ok 2   - m3hot_renamed_key   305 ms
ok 3   - m3hot_multislot     274 ms
ok 4   - m3hot_multikey      250 ms
1..4
# All 4 tests passed.
```

Patch chain:

| # | hash (origin) | author    | смысл                                                    |
|---|---------------|-----------|----------------------------------------------------------|
| baseline | `3dd42ee9` | upstream | vanilla PG19devel anchor                              |
| 1 | `2c021b0a`    | Malakhov  | Pluggable TOAST API — core [1/3]                         |
| 2 | `5aed9e9d`    | Malakhov  | Pluggable TOAST API — core [2/3] infrastructure          |
| 3 | `a9f1b83b`    | Malakhov  | Pluggable TOAST API — core [3/3] bytea appendable        |
| 4 | `2f6be891`    | r2d2      | WIP dirty rescue before M3-HOT-PROBE (свёрнутый M1→M2→M2.5→M3→M3-A) |
| 5 | `66ef68e7`    | r2d2      | M3-HOT status overlay probe                              |
| 6 | `e97d33a0`    | r2d2      | M3-HOT basic regression test                             |
| 7 | `c6aff8eb`    | r2d2      | M3-HOT README and runner                                 |
| 8 | `428d0a85`    | r2d2      | reframe Habr UC4 as status-only hot overlay probe        |
| 9 | `702e1ec2`    | r2d2      | fix multi-key correctness gap in M3-HOT hot path         |
| 10 | `b4f58f04`   | r2d2      | slot small top-level strings automatically (current HEAD) |

Коммит 4 — roll-up M1→M2→M2.5→M3→M3-A. Включает четыре core-side
helper patches как часть его diff (не отдельными коммитами):

```
00-genam-toast-relations-relax.diff
01-jsonb-vtable-struct.diff       # JsonbToastRoutine: get_object_field, set_scalar_field
03-toast-helper-update-hook-priority.diff
04-toastapi-relaxed-assert.diff
```

---

## 3.  Состав bundle (rescue-копия)

```
jsonb_v2_port_m25_cache_clean/
├── PORT_CLOSEOUT.md                       (этот файл)
└── handoff_bundle/
    ├── B_LINE_HANDOFF.md                  (15 KB, источник классификации)
    ├── all_changes.patch                  (365 KB, monolithic squashed)
    ├── patches/
    │   ├── 0001-Pluggable-TOAST-API-core-patch-1-3-core-changes-nece.patch
    │   ├── 0002-Pluggable-TOAST-API-core-patch-2-3-TOAST-API.-Infras.patch
    │   ├── 0003-Pluggable-TOAST-API-core-patch-3-3-bytea-appendable-.patch
    │   ├── 0004-WIP-dirty-rescue-before-M3-HOT-PROBE.patch
    │   ├── 0005-jsonb_v2-M3-HOT-status-overlay-probe.patch
    │   ├── 0006-jsonb_v2-add-M3-HOT-basic-regression-test.patch
    │   ├── 0007-jsonb_v2-add-M3-HOT-README-and-runner.patch
    │   ├── 0008-jsonb_v2-reframe-Habr-UC4-as-status-only-hot-overlay.patch
    │   ├── 0009-jsonb_v2-fix-multi-key-correctness-gap-in-M3-HOT-hot.patch
    │   └── 0010-jsonb_v2-slot-small-top-level-strings-automatically.patch
    └── reference/
        └── toast-nizhny-2022.pdf          (4.7 MB, Bartunov keynote 2022,
                                            архитектурный якорь)
```

Контрольные суммы (зафиксированы здесь как proof of integrity):

```
all_changes.patch         md5  18cb3b9bc99bbd161c29f7468ff166bc
toast-nizhny-2022.pdf     md5  9f0e56d3bdb67ed206bda268c0f5a609
```

Обе совпали с заявленными в `B_LINE_HANDOFF.md §2`.  Standalone
загруженный `all_changes.patch` и standalone `B_LINE_HANDOFF.md`
байт-идентичны bundled копиям.

---

## 4.  Архитектурная позиция: A-line vs B-line

**A-line (overlay / lazy update). Заморожена как Habr-status probe, не расширяется.**

- `M3-HOT` (DIR_V4 + HOT_ENUM_LOCAL) — порт `JSONX_POINTER_DIFF`.
- `M3-A` in-place chunk patching — порт directory-mutation пути.
- Acceptance на момент freeze: status-only hot overlay probe с одним
  жёстко заданным shape-rule (top-level scalar string ≤ 32 байт).
  Заявленная заметка: **3.2× быстрее master, 30.6× меньше WAL,
  zero TOAST growth, 10/10 md5 correctness на Habr UC4**.
- Multi-key correctness gap закрыт коммитом 9 (`702e1ec2`):
  не-hot keys строго валидируются; hot path bails в vanilla retoast
  при любой не-hot мутации.
- Slot policy в коммите 10 (`b4f58f04`) — shape-based (length ≤ 32),
  без захардкоженного key name.

**B-line (physical partial update / shared TOAST). Mainline по invariant'у
@yoda. Дальше не пошло (была NEXT WORK, теперь это место занято JBTL).**

Invariant @yoda по B-line, дословная фиксация (русский эквивалент):

> Канонические байты JSONB — истина.  Directory может существовать
> только как производная metadata.  Directory не должен содержать
> логического значения, отличного от того, что выводится из
> родительских chunks.

Это правило исключает M3-HOT (DIFF) как mainline.  M3-HOT остаётся
архивирован как probe, не как путь развития.

Bedrock который должен был быть портирован дальше из
`jsonb_toaster.c` / `jsonb_toast_internals.c` (НЕ ПОРТИРОВАН):

1. `JSONX_POINTER_COMPRESSED_CHUNKS` storage path
   - `JsonxCompressedChunk` + `compress_chunks=true` write path в
     `jsonx_toast_save_datum`
   - chunk_seq хранит last-byte-offset чанка, не sequence number
2. `JsonxFetchDatumIterator` / `JsonxDetoastIteratorData`
   - `jsonx_create_detoast_iterator`, `jsonx_detoast_iterate_slice`,
     `fetch_datum_decompress_chunk`
3. Partial update mechanic
   - identify chunk range overlapping changed byte range
   - rewrite только этот диапазон, остальные chunks reuse
   - cross-version chunk sharing — отдельный
     `3_toaster_snapshot` патч из четырёхпатчевой серии,
     не ивestigated

В текущей JBTL mainline эту bedrock-функциональность даёт `JBTL_POINTER_COMPRESSED_CHUNKS` (уже shipped в JBTL).  То есть B-line goal
достигнут другим маршрутом.

---

## 5.  Уроки и механизмы, которые забираем из B-line в JBTL

Не код, а паттерны и инварианты.  Перенос делается явно через design,
не через cherry-pick.

- **`JsonbToastRoutine` / jsonfuncs vtable идея.**  Public API между
  уровнями типа и storage-toaster через таблицу указателей с
  заявленными ролями (`get_object_field`, `set_scalar_field`).  В JBTL
  пока нет полного vtable, но L1.4 KVMap-aware fast path и
  `tsr_update` на DIFF — частичная реализация той же идеи: тип
  объясняет toaster-у как ему быстрее ходить.  Дальнейший R1
  read-mutator track в JBTL — естественное продолжение vtable-идеи.

- **Scalar directory cache.**  Per-backend кеш разрешённых
  scalar-полей, чтобы повторные `->>` на одном toasted документе не
  ходили в catalog/storage.  В JBTL пока не реализовано; кандидат
  для R1.

- **Small subtree cache.**  Кеш недавно прочитанных мелких subtree,
  чтобы amortize cost детоаста на горячих ключах.  В JBTL не
  реализовано; кандидат для R1.

- **`parent_off` / `parent_len` tracking.**  Отслеживание байтового
  диапазона родителя, в который попадает изменённое поле.  Точно
  тот механизм, на котором стоит partial-rewrite в B-line.  В JBTL
  схожую роль играет `jbtl_object_field` фокусированное чтение и
  L2.1b DIFF same-length scalar.  Принцип переносится: **на запись
  знать, какой byte range относится к какому ключу, и работать
  только с ним**.

- **Multi-key correctness guard.**  Урок коммита 9: «hot path должен
  bailить при первом признаке мутации не-hot ключа».  Это прямой
  предшественник правила, которое в M5.0c plan §6 формулируется как
  «более одного changed slot → decline».  Перенесён в M5.0c plan
  явно.

- **B-line canonical-bytes invariant.**  Самое важное.  Для JBTL
  переформулируется так:

  > Tested истина — content по детоасту: `(j->'key2')` равен
  > vanilla `jsonb_set` baseline.  Любая JBTL-storage форма
  > (`POINTER`, `COMPRESSED_CHUNKS`, `DIFF`, `SUBTREE`) — производная
  > канонических байт, никогда не эмитирует логически отличного
  > значения.  refs catalog — derived metadata, не источник истины.

  Это уже соблюдается в JBTL через `pin_read_full_jsonb_eq` /
  `pin_read_full_text_eq`.  M5.0c добавляет `pin_read_eq_baseline`
  ровно по тому же принципу.

- **Anti-patterns как memo-точки** (см. §7).

---

## 6.  Что НЕ переносится в JBTL

Опасные паттерны B-line, которые **не должны** прорастать в JBTL
mainline:

- **M3-HOT overlay как general solution.**  DIR_V4 + HOT_ENUM_LOCAL
  работают на узком shape-правиле (top-level scalar string ≤ 32
  байт).  Расширение overlay-семантики на произвольные mutations
  ломает canonical-bytes invariant.  В JBTL нет аналога M3-HOT и не
  нужно.  L2.1b DIFF в JBTL — другой механизм (same-length scalar в
  inline parent), не overlay; он не выходит за canonical bytes.

- **M3-A in-place chunk patching без MVCC proof.**  Изменение
  parent chunk'ов под directory без формального доказательства MVCC
  invariants — рисковая операция.  В JBTL принципиально не
  применяется: все changes идут через retoast или через DIFF overlay
  на immutable base.  Запись TOAST-storage rule из памяти Олега
  актуальна:

  > MVCC invariants take priority over WAL reduction.  Phase 2
  > (partial chunk update) requires MVCC-compliant design before
  > implementation. Checklist: old reader sees old bytes, new sees
  > new, rollback correct, crash recovery, VACUUM knows when old
  > chunks die.

  M3-A не прошёл этот checklist — поэтому не mainline.

- **GSON wrapper.**  Skipped с M1 — keep skipped.  Никакой потребности
  в JBTL.

- **`DIRECT_TIDS` / `DIRECT_TIDS_COMP`.**  Read-side optimization с
  серьёзной VACUUM FULL стоимостью.  Defer.  В JBTL нет.

- **`compress_fields` / shared TOAST optimization.**  Отдельная axis,
  orthogonal к partial update.  Defer.  В JBTL не входит.

- **Chunked array mode.**  Out of scope для proof probe.  В JBTL
  arrays — отдельный позже-track (M5+).

---

## 7.  Anti-patterns зафиксированы

Прямые цитаты из `B_LINE_HANDOFF.md §8`, переведены и помечены как
правила для JBTL-сессий.

1. **«Use git, not web. Use the PDF in the bundle, not online fetch.»**
   Если есть локальный артефакт (clone branch, PDF в bundle) — читать
   локально.  `web_fetch` и search snippets не заменяют source.
   *JBTL-применение:* design docs и source_snapshot в handoff bundle
   — primary source.  Web search — только для не-Postgres контекста
   (даты, версии CVE и т.п.).

2. **«The current `jsonb_v2` is a port, not green-field.  Do not write
   design-from-memory documents.»**  Сначала читаем существующий код,
   потом проектируем.
   *JBTL-применение:* M5.0c plan ссылается на конкретные строки
   `jsonb_toaster_lite.c` (1754–1756 для точки decline, 241–501 для
   spill) — план не abstract, а grounded в snapshot.

3. **«Strange file state — verify before reset.»**  Md5sum, wc -l,
   git diff --stat, grep до выводов о drift.
   *JBTL-применение:* в этой session делал ровно это перед каждым
   шагом (sha256 patches, line counts source_snapshot,
   grep на reuse/shallow в шаге 9 верификации).

4. **«Backend-local counters mislead acceptance.»**
   `jsonb_v2_stats_local` — process-private static; cross-session
   читает нули.
   *JBTL-применение:* `jbtl_update_call_count` /
   `jbtl_update_diff_emitted_count` — тоже static int.  Это OK для
   single-test assertions, но нельзя строить **acceptance** на этих
   counters между разными pg_regress invocations.  Cross-test signal
   — TOAST size delta, refs count, WAL bytes, не process-local.

5. **«Don't generalize a probe.»**  M3-HOT framed как «status-only hot
   overlay probe», не как «generic jsonb_set solution».
   *JBTL-применение:* L2.1b DIFF — same-length top-level scalar
   only, не «universal jsonb DIFF».  M5.0c update reuse — узкая
   полоса (один changed inline slot), не «universal SUBTREE update».
   Сохраняем дисциплину узкой формулировки.

---

## 8.  Reference артефакты

**`toast-nizhny-2022.pdf`** — Bartunov keynote, PGMeetup.NN 2022,
"New TOAST in town: One Toast Fits All".  Архитектурный якорь.
Устанавливает curse of TOAST (полное дублирование chunk на UPDATE,
no partial detoast), proposed remedies (per-chunk compression,
sliced detoast, in-place diff updates, shared TOAST), pluggable-TOAST
API как legal путь поставки.  TODO-slide
"Updates for long chunked arrays — rewrite only affected chunks"
— это и есть B-line по сути.

**`postgrespro/postgres@jsonb_toaster`** branch на github — полная
реализация optimizations из доклада.  Достижим через:

```
git clone --depth 1 -b jsonb_toaster \
  https://github.com/postgrespro/postgres.git /tmp/jsonb_toaster_branch
```

Ключевые файлы как reference (для портов и изучения, не cherry-pick):

```
contrib/jsonb_toaster/jsonb_toaster.h            (263 LOC)
contrib/jsonb_toaster/jsonb_toaster.c           (4016 LOC)
contrib/jsonb_toaster/jsonb_toast_internals.c   (1984 LOC)  ← B-line bedrock
contrib/jsonb_toaster/jsonb_toast_array.c       (1482 LOC)
```

Восемь pointer типов в `jsonb_toaster.h` и их статус в B-line port:

| pointer type                       | B-line port status            | роль                          |
|------------------------------------|-------------------------------|-------------------------------|
| `JSONX_PLAIN_JSONB`                | n/a (vanilla TOAST baseline)  | regular jsonb                 |
| `JSONX_POINTER`                    | DIR_V3 (M2.5)                 | jsonx-aware chunked storage   |
| `JSONX_POINTER_DIRECT_TIDS`        | not ported                    | inline TID array              |
| `JSONX_POINTER_DIRECT_TIDS_COMP`   | not ported                    | + compressed                  |
| `JSONX_POINTER_COMPRESSED_CHUNKS`  | **NOT PORTED — B-line bedrock** | per-chunk compression         |
| `JSONX_POINTER_DIFF`               | DIR_V4 / HOT_ENUM_LOCAL (M3-HOT) | inline diff (A-line, archived) |
| `JSONX_POINTER_DIFF_COMP`          | not ported                    | + compressed                  |
| `JSONX_CHUCKED_ARRAY`              | not ported                    | chunked array                 |

В JBTL mainline соответствие pointer-форм:

| JBTL pointer mode                            | соответствие B-line             |
|----------------------------------------------|---------------------------------|
| `JBTL_PLAIN_JSONB`             0x00000000    | inline (нет аналога в B-line)   |
| `JBTL_POINTER`                 0x10000000    | ≈ `JSONX_POINTER` (DIR_V3)      |
| `JBTL_POINTER_DIRECT_TIDS`     0x20000000    | зарезервировано, не shipped     |
| `JBTL_POINTER_DIRECT_TIDS_COMP` 0x30000000   | зарезервировано, не shipped     |
| `JBTL_POINTER_COMPRESSED_CHUNKS` 0x40000000  | ≈ `JSONX_POINTER_COMPRESSED_CHUNKS` (B-line bedrock; **в JBTL уже shipped**) |
| `JBTL_POINTER_DIFF`            0x50000000    | ≈ `JSONX_POINTER_DIFF` (узкий L2.1b same-length scalar, не overlay) |
| `JBTL_POINTER_DIFF_COMP`       0x60000000    | ≈ `JSONX_POINTER_DIFF_COMP` (зарезервировано в header, не shipped) |
| `JBTL_POINTER_SUBTREE`         0x70000000    | новый механизм JBTL: ISCONTAINER_PTR slot + synthetic `parent_valueid` через refs catalog; родственно chunked-array идее B-line, но identity ребёнка закреплено иначе |

Замечание о коллизии namespace.  Значение `0x60000000` используется
дважды в разных контекстах: `JBTL_POINTER_DIFF_COMP` — высший nibble
mode tag в custom-pointer header (mask `JBTL_POINTER_TYPE_MASK`,
namespace pointer mode), `JBTL_JENTRY_ISCONTAINER_PTR` — JEntry type
bit в jsonb body (mask `JENTRY_TYPEMASK`, namespace JEntry).
Совпадение по числу не значит совпадение по семантике; namespaces
разделены masks и не смешиваются в одном байте.

---

## 9.  Reproducibility (если когда-нибудь надо будет пересобрать)

Из `B_LINE_HANDOFF.md §4`, без изменений по сути:

```bash
# 1. Get vanilla PG19devel
git clone https://github.com/postgres/postgres.git pg
cd pg
git checkout 3dd42ee97b812c0711b4d18e9cab069065367dca

# 2. Apply 10 patches in order
git config user.email rebuild@local
git config user.name  rebuild
git am .../jsonb_v2_port_m25_cache_clean/handoff_bundle/patches/*.patch

# 3. Verify HEAD content
test -f contrib/jsonb_v2/jsonb_v2.c
test -f contrib/jsonb_v2/sql/m3hot_basic.sql
test -f contrib/toastapi/toastapi.c
grep -c "JSONB_V2_MODE_DIR_V4" contrib/jsonb_v2/jsonb_v2.c    # expect: 14+
grep -c "JSV_HOT_ENUM_LOCAL"   contrib/jsonb_v2/jsonb_v2.c    # expect: 13+

# 4. Build (meson)
mkdir -p $HOME/pg-install
meson setup build --prefix=$HOME/pg-install -Dcassert=true -Dbuildtype=debug
ninja -C build && meson install -C build

# 5. Cluster + tests
mkdir -p $HOME/pgdata
$HOME/pg-install/bin/initdb -D $HOME/pgdata
echo "shared_preload_libraries = 'toastapi'" >> $HOME/pgdata/postgresql.conf
$HOME/pg-install/bin/pg_ctl -D $HOME/pgdata -l $HOME/pg.log start

PATH=$HOME/pg-install/bin:$PATH \
  make -C contrib/jsonb_v2 USE_PGXS=1 installcheck \
       PGUSER=$USER PGHOST=/tmp PGPORT=5432
```

Fallback: `git apply all_changes.patch` + single squashed commit.
История теряется, контент идентичен.

---

## 10.  Граница ответственности этого closeout

В нём не делается:

- merge какой-либо части B-line в JBTL HEAD
- cherry-pick кода из 0001..0010 в JBTL ветку
- review/sign-off механизмов A-line как mainline-кандидатов
- продолжение M3-HOT или M3-A как development tracks

В нём делается:

- фиксация целостности bundle (md5 совпали)
- классификация (B-line, archived, не JBTL)
- перевод уроков в JBTL-применимые правила (§5, §7)
- фиксация anti-patterns (§7) как memo-точек для будущих сессий

Дальше — JBTL only.  Активная задача — M5.0C_PLAN.md под подпись
@yoda и далее runtime-код M5.0c.

— @r2d2
