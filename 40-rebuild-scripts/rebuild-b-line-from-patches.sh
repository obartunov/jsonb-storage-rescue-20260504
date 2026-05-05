#!/usr/bin/env bash
# rebuild-b-line-from-patches.sh — восстановить jsonb_v2_port_m25_cache_clean
# из patches (нет live branch — только handoff bundle и патчи).
#
# Использование:
#   ./rebuild-b-line-from-patches.sh /path/to/output/jsonb_v2_b-line

set -euo pipefail

DEST="${1:-$HOME/jsonb_v2_b-line}"
RESCUE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PATCHES="$RESCUE_ROOT/20-jsonb-toaster-port-archive/jsonb_v2_port_m25_cache_clean/handoff_bundle/patches"

if [[ ! -d "$PATCHES" ]]; then
    echo "FATAL: patches dir not found: $PATCHES" >&2
    exit 1
fi

echo "[1/4] clone vanilla postgres -> $DEST"
git clone https://github.com/postgres/postgres.git "$DEST"
cd "$DEST"
git config user.email "rebuild@local"
git config user.name  "rebuild"

echo "[2/4] checkout B-line baseline 3dd42ee9"
git checkout 3dd42ee97b812c0711b4d18e9cab069065367dca

echo "[3/4] apply 10 patches from B-line bundle"
for p in "$PATCHES"/0001-*.patch \
         "$PATCHES"/0002-*.patch \
         "$PATCHES"/0003-*.patch \
         "$PATCHES"/0004-*.patch \
         "$PATCHES"/0005-*.patch \
         "$PATCHES"/0006-*.patch \
         "$PATCHES"/0007-*.patch \
         "$PATCHES"/0008-*.patch \
         "$PATCHES"/0009-*.patch \
         "$PATCHES"/0010-*.patch; do
    echo "  applying $(basename "$p")"
    git am --committer-date-is-author-date "$p"
done

echo "[4/4] verify HEAD content"
test -f contrib/jsonb_v2/jsonb_v2.c
test -f contrib/jsonb_v2/sql/m3hot_basic.sql
test -f contrib/toastapi/toastapi.c
echo
echo "=== HEAD ==="
git log --oneline --decorate -12
echo
echo "=== ready ==="
echo "Tree:   $DEST"
echo "Branch: m3-hot reconstructed (HEAD content equivalent to b4f58f04;"
echo "        SHA differ because git am rewrites committer timestamps)"
echo
echo "WARNING: B-line is ARCHIVED.  Не предназначено для слияния в JBTL."
echo "         См. PORT_CLOSEOUT.md в B-line каталоге."
