#!/bin/sh
# Egy próba (vagy ha nincs megadva, az összes) futtatása kép és hang nélkül: tools/probak/futtat.sh mozgas
# KEPKOCKA=20 vagy 144: ennyi képkocka másodpercenként (a játék mindig 60-szor lép). IDO: legfeljebb ennyi másodperc.
# A Godot helye a GODOT változóban adható meg. A beállításokat külön mappába menti, a sajátjaidhoz nem nyúl.
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
godot=${GODOT:-/home/claude/godot/Godot_v4.8-stable_linux.x86_64}
XDG_DATA_HOME=$(mktemp -d); export XDG_DATA_HOME
[ $# -gt 0 ] && names=$1 || names=$(cd "$here" && ls *.gd | sed 's/\.gd$//' | grep -v '^proba$')
[ $# -gt 0 ] && shift
# Ezek csak a kép nélküli futtatásból jönnek (a Dash utóképéhez nincs képernyőkép), nem hibák.
noise='^Godot Engine\|^$\|Parameter "t" is null\|dummy/storage\|_capture (res\|GDScript backtrace (most recent call first)\|\[1\] update (res://scripts/dash_fx\|\[2\] _animate_dash\|\[3\] _physics_process (res://scripts/player_rig_3d\|leaked at exit\|still in use at exit\|at: cleanup\|at: clear\|Camera2D overridden\|_update_process_callback'
for name in $names; do
	echo "=== $name"
	timeout "${IDO:-170}" "$godot" --headless --fixed-fps "${KEPKOCKA:-60}" --path "$root" --audio-driver Dummy -s "$here/$name.gd" -- "$@" 2>&1 | grep -v "$noise"
done
rm -rf "$XDG_DATA_HOME"
