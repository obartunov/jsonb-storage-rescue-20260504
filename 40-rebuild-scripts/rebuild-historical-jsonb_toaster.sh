#!/usr/bin/env bash
# rebuild-historical-jsonb_toaster.sh — восстановить postgrespro@jsonb_toaster
# для reference (чтения / сравнения с JBTL).
#
# Использование:
#   ./rebuild-historical-jsonb_toaster.sh /path/to/output/jsonb_toaster_branch

set -euo pipefail

DEST="${1:-$HOME/historical-jsonb_toaster}"
RESCUE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUNDLE="$RESCUE_ROOT/20-jsonb-toaster-port-archive/historical-jsonb_toaster/bundles/postgrespro-jsonb_toaster-583a292.bundle"

if [[ ! -f "$BUNDLE" ]]; then
    echo "FATAL: bundle not found: $BUNDLE" >&2
    exit 1
fi

echo "[1/3] verify bundle"
mkdir -p "$DEST" && cd "$DEST"
git init --quiet
git bundle verify "$BUNDLE"

echo "[2/3] clone from bundle"
cd "$(dirname "$DEST")"
rm -rf "$DEST"
git clone "$BUNDLE" "$DEST"

echo "[3/3] sanity"
cd "$DEST"
git log --oneline -3
echo
test -f contrib/jsonb_toaster/jsonb_toaster.c && \
    echo "  OK: contrib/jsonb_toaster/jsonb_toaster.c"
test -f contrib/jsonb_toaster/jsonb_toast_internals.c && \
    echo "  OK: contrib/jsonb_toaster/jsonb_toast_internals.c"
echo
echo "=== ready ==="
echo "Tree:    $DEST"
echo "HEAD:    583a29271866a359b9923bdfd73b5ea5a0952f43"
echo "Tag:     postgrespro-jsonb_toaster-583a292"
echo
echo "This is a REFERENCE clone (read-only архитектурный source)."
echo "Не предназначен для развития; не строится здесь."
