#!/usr/bin/env bash
# rebuild-jbtl.sh — восстановить JBTL HEAD (m5.0b complete) из bundle.
#
# Использование:
#   ./rebuild-jbtl.sh /path/to/output/pg-tree
#
# Что делает:
#   1. Клонирует vanilla postgres (нужен github.com).
#   2. Накатывает наш JBTL bundle (toastapi-stack + jbtl-m5.0b + 3 tag).
#   3. Чек-аут jbtl-m5.0b.
#   4. Печатает sanity check.

set -euo pipefail

DEST="${1:-$HOME/jbtl-restore}"
RESCUE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUNDLE="$RESCUE_ROOT/30-jbtl/bundles/jbtl-state-20260504.bundle"

if [[ ! -f "$BUNDLE" ]]; then
    echo "FATAL: bundle not found: $BUNDLE" >&2
    exit 1
fi

echo "[1/5] clone vanilla postgres -> $DEST"
git clone --filter=blob:none https://github.com/postgres/postgres.git "$DEST"
cd "$DEST"
git config user.email "rebuild@local"
git config user.name  "rebuild"

echo "[2/5] verify baseline commit reachable"
git cat-file -t 8d829f5a0203ed4395e2d4d3931cd225a00c1b14 >/dev/null

echo "[3/5] verify bundle"
git bundle verify "$BUNDLE"

echo "[4/5] fetch refs from bundle"
git fetch "$BUNDLE" \
    'refs/heads/jbtl-m5.0b:refs/heads/jbtl-m5.0b' \
    'refs/heads/toastapi-stack:refs/heads/toastapi-stack' \
    'refs/tags/baseline-pg19-8d829f5a:refs/tags/baseline-pg19-8d829f5a' \
    'refs/tags/toastapi-pgpro-2026-04-24:refs/tags/toastapi-pgpro-2026-04-24' \
    'refs/tags/jbtl-m5.0b-complete:refs/tags/jbtl-m5.0b-complete'

echo "[5/5] checkout jbtl-m5.0b and verify HEAD"
git checkout jbtl-m5.0b
echo
echo "=== HEAD ==="
git log --oneline --decorate -8
echo
echo "=== sanity ==="
test -f contrib/jsonb_toaster_lite/jsonb_toaster_lite.c && \
    echo "  OK: contrib/jsonb_toaster_lite/jsonb_toaster_lite.c"
test -f contrib/toastapi/toastapi.c && \
    echo "  OK: contrib/toastapi/toastapi.c"
test -f contrib/bytea_toaster && \
    echo "  OK: contrib/bytea_toaster/" || true
echo
echo "=== ready ==="
echo "Tree:   $DEST"
echo "Branch: jbtl-m5.0b"
echo "Tag:    jbtl-m5.0b-complete"
echo
echo "Next: configure + build (see RESTORE.md §3)."
