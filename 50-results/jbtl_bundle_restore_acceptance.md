# JBTL bundle restore — acceptance log

Date: 2026-05-04
Bundle: `30-jbtl/bundles/jbtl-state-20260504.bundle` (248 240 bytes)
Method: thin-bundle restore поверх vanilla postgres clone

## Restore command sequence executed

```
git clone --filter=blob:none https://github.com/postgres/postgres.git jbtl-restore-test
cd jbtl-restore-test
git fetch /path/to/30-jbtl/bundles/jbtl-state-20260504.bundle \
    'refs/heads/jbtl-m5.0b:refs/heads/jbtl-m5.0b' \
    'refs/heads/toastapi-stack:refs/heads/toastapi-stack' \
    'refs/tags/baseline-pg19-8d829f5a:refs/tags/baseline-pg19-8d829f5a' \
    'refs/tags/toastapi-pgpro-2026-04-24:refs/tags/toastapi-pgpro-2026-04-24' \
    'refs/tags/jbtl-m5.0b-complete:refs/tags/jbtl-m5.0b-complete'
git checkout jbtl-m5.0b
```

Все 5 refs подтянулись без ошибок.  `git checkout jbtl-m5.0b`
завершился успешно ("Switched to branch 'jbtl-m5.0b'").

## HEAD после checkout

```
fd991d1a3d (HEAD -> jbtl-m5.0b, tag: jbtl-m5.0b-complete) jsonb_toaster_lite: non-default schema smoke test
c196b059dd toastapi: support toaster lookup in non-default extension schema
d30c55647e jsonb_toaster_lite: M5.0b pre-commit review fixes
de0e7d942f jsonb_toaster_lite: M5.0b ship — production SUBTREE storage
baf7084712 (tag: toastapi-pgpro-2026-04-24, toastapi-stack) Pluggable TOAST API - core patch [3/3] - bytea appendable toaster
84cbc35676 Pluggable TOAST API - core patch [2/3] - TOAST API. Infrastructure for custom TOAST facilities
3d0fb70ff0 Pluggable TOAST API - core patch [1/3] - core changes necessary for API and Toasters
8d829f5a02 (tag: baseline-pg19-8d829f5a) Fix JSON_ARRAY(query) empty set handling and view deparsing
```

8 коммитов от vanilla baseline к JBTL HEAD, как и ожидалось.
3 наших аннотированных tag всех на правильных commit'ах:

```
jbtl-m5.0b-complete         -> fd991d1a3d
toastapi-pgpro-2026-04-24   -> baf7084712
baseline-pg19-8d829f5a      -> 8d829f5a02
```

## Byte-equal проверка с running tree

Запущено три раза для трёх contrib trees:

```
diff -r --brief contrib/jsonb_toaster_lite /home/claude/work/pg/contrib/jsonb_toaster_lite
diff -r --brief contrib/toastapi          /home/claude/work/pg/contrib/toastapi
diff -r --brief contrib/bytea_toaster     /home/claude/work/pg/contrib/bytea_toaster
```

Все три команды дали пустой вывод — zero divergence.

## Файловые counts (восстановленное дерево)

```
contrib/toastapi:           21 files
contrib/bytea_toaster:      12 files
contrib/jsonb_toaster_lite: 62 files
```

Совпадает с инвентаризацией build-tree.

## Markers grep в jsonb_toaster_lite.h

```
JBTL_POINTER_SUBTREE   :  4 occurrences
JbtlSubtreeHeader      :  5 occurrences
```

Маркеры на месте — SUBTREE storage код в восстановленном дереве.

## Verdict

PASS.  Bundle thin restore воспроизводит дерево байт-в-байт с
running `/home/claude/work/pg`.  SHA коммитов сохранены (это
прямое fetch от bundle, не git am rewrite).

## Что это означает практически

Следующая сессия может одной командой получить точно то же
состояние JBTL что и в этой:

```
bash 40-rebuild-scripts/rebuild-jbtl.sh /tmp/jbtl-tree
```

И сразу продолжать M5.0c с того же HEAD, без повторной apply
серии патчей и без Postgres Pro internal toastapi archive.

Это и есть страховка которую закрывал rescue.

— @r2d2
