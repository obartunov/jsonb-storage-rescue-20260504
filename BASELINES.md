# BASELINES — upstream PG anchors

Точки отчёта upstream PostgreSQL для трёх линий работ.  Каждая линия
встаёт поверх своего baseline; они между собой совместимы по родовой
ветке (`master` mainline PG), но в разные моменты времени.

---

## 1.  JBTL active line — `8d829f5a02`

```
SHA:     8d829f5a0203ed4395e2d4d3931cd225a00c1b14
Author:  Richard Guo <rguo@postgresql.org>
Subject: Fix JSON_ARRAY(query) empty set handling and view deparsing
Tag:     baseline-pg19-8d829f5a   (внутри JBTL bundle)
Branch:  master mainline PG (vanilla)
Repo:    github.com/postgres/postgres
```

Это origin commit для:
- ветки `toastapi-stack` (тег `toastapi-pgpro-2026-04-24`,
  3 коммита Malakhov)
- ветки `jbtl-m5.0b` (тег `jbtl-m5.0b-complete`, 5 коммитов поверх
  toastapi-stack: M5.0b ship + pre-commit fixes + qualified-name
  fix + nondefault_schema smoke)

Используется в `rebuild-jbtl.sh`.  Виден в JBTL bundle как
required (excluded) ref.

---

## 2.  Historical postgrespro fork — `583a29271866`

```
SHA:     583a29271866a359b9923bdfd73b5ea5a0952f43
Subject: bytea_toaster init header fix
Tag:     postgrespro-jsonb_toaster-583a292
Branch:  jsonb_toaster (postgrespro/postgres fork)
Repo:    github.com/postgrespro/postgres
```

HEAD ветки `jsonb_toaster` Postgres Pro fork на момент 2026-05-04.
Тот же commit упомянут в `M5.0_spec.md §0` как reference для bench:

> Measured on postgrespro fork (commit 583a292) at /opt/pg-jbt port 5434

Bundle покрывает depth=50 (50 последних коммитов), достаточно для
архитектурного reference (источник `JSONX_POINTER_COMPRESSED_CHUNKS`,
`jsonx_create_detoast_iterator`, `JsonxCompressedChunk`).  Полная
история не нужна.

---

## 3.  B-line port — `3dd42ee9`

```
SHA:     3dd42ee97b812c0711b4d18e9cab069065367dca
Subject: Suppress 'has no symbols' linker warnings on macOS
Tag:     (нет в нашем bundle; восстанавливается из vanilla postgres)
Branch:  master mainline PG vanilla PG19devel
Repo:    github.com/postgres/postgres
```

Origin для архивированной ветки `jsonb_v2_port_m25_cache_clean`
(HEAD `b4f58f04e24b39fa76fda3799a010ffa0f2269ad` "jsonb_v2: slot
small top-level strings automatically").  10-патчевая серия
накатывается на этот baseline, см. `B_LINE_HANDOFF.md §4`.

Используется в `rebuild-b-line-from-patches.sh`.  В JBTL bundle
не входит (B-line ARCHIVED, не сливается в JBTL).

---

## Соотношение между baseline'ами

```
master upstream timeline ──────────────────────────────►
                                                
        3dd42ee9                                8d829f5a02
        ▲                                       ▲
        │                                       │
        B-line baseline                         JBTL baseline
        (Apr/May 2026)                          (Apr/May 2026)
        
        │                                       │
        ▼                                       ▼
        +10 patches → b4f58f04                  +3 patches Malakhov
        (B-line, ARCHIVED)                      → baf7084712 (toastapi-stack)
                                                    │
                                                    ▼
                                                +5 patches @r2d2 / @obe
                                                → fd991d1a3d (jbtl-m5.0b)
                                                
        
postgrespro fork timeline (separate)
                                                
        ... → 583a29271866 (jsonb_toaster HEAD)
              READ-ONLY reference
```

JBTL и B-line оба наследники mainline PG, но из разных commits, и не
объединяются.  Postgres Pro fork существует параллельно в постоянной
ветке `jsonb_toaster`, не сливается с mainline.

---

## Восстановление baseline'ов из публичных источников

Все три baseline'а доступны через `github.com`, который в этой среде
открыт.  Команды:

```
# JBTL (vanilla mainline PG)
git clone https://github.com/postgres/postgres.git pg
cd pg && git checkout 8d829f5a0203ed4395e2d4d3931cd225a00c1b14

# Historical postgrespro
git clone --depth 50 -b jsonb_toaster \
    https://github.com/postgrespro/postgres.git historical
# HEAD будет 583a29271866 (или more recent, если ветка движется)

# B-line baseline
git clone https://github.com/postgres/postgres.git pg-bline
cd pg-bline && git checkout 3dd42ee97b812c0711b4d18e9cab069065367dca
```

Все три бенчмарка делают `--filter=blob:none` (partial clone) для
ускорения; необходимые blobs подтягиваются по ходу `git am` /
`git checkout`.

— @r2d2
