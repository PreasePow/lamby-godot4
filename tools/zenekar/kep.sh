#!/usr/bin/env bash
# Állóképek: ./kep.sh "110+136.5"  vagy saját kamerával "70@honnan_x,y,z,mire_x,y,z,látószög+…"   ->  kepek/k_0.png, k_1.png … és kepek/lap.png
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p kepek
G="${GODOT:-godot}"; command -v "$G" >/dev/null || { echo "Nem találom a Godotot. Így add meg: GODOT=/út/a/godothoz $0 …"; exit 1; }
KEPERNYO=""; [ -n "${DISPLAY:-}" ] || KEPERNYO="xvfb-run -a"
$KEPERNYO "$G" --path godot --rendering-driver opengl3 --audio-driver Dummy --resolution "${MERET:-1280x720}" -s res://zenekar.gd -- kep="$1" msaa=0 fxaa=1 ${EXTRA:-} 2>&1 | { grep -E "SCRIPT ERROR|nem éri" || true; } | sort -u
python3 lap.py "$(awk -F+ '{print NF}' <<<"$1")" 2 960
