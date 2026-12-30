#!/usr/bin/env bash
# Letölti a szabadon használható (CC0) emberadatot, ellenőrzi, és felépíti belőle a 13 zenészt. Kell hozzá: npm, python3 (numpy, pillow).
set -euo pipefail
cd "$(dirname "$0")"
CSOMAG=ara3d-data-1.4.0.tgz
OSSZEG=31493adf286a733f5c066eef152b1ce3c6e616f2e6a99041e69ab7a33caabb1e
mkdir -p adat
[ -f "adat/$CSOMAG" ] || (cd adat && npm pack ara3d-data@1.4.0 --silent)
echo "$OSSZEG  adat/$CSOMAG" | sha256sum -c -
[ -d adat/package ] || tar -xzf "adat/$CSOMAG" -C adat
python3 emberek.py 2>/dev/null
