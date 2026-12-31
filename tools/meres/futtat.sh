#!/usr/bin/env bash
# A mérőszkriptek futtatása képernyő nélküli gépen is.
#   futtat.sh proci  SZKRIPT [értékek]   csak a processzor munkája, kép nélkül
#   futtat.sh pc     SZKRIPT [értékek]   a Windowson és Linuxon használt OpenGL-lel
#   futtat.sh telefon SZKRIPT [értékek]  az Androidon használt Vulkan megjelenítővel
# A Godot helye a GODOT, a kép mérete a MERET változóban adható meg.
set -u
mod=$1; szkript=$(realpath "$2"); shift 2
godot=${GODOT:-godot}; meret=${MERET:-1300x585}
cd "$(dirname "$0")/../.."
case $mod in
	proci) "$godot" --headless --path . --audio-driver Dummy -s "$szkript" -- "$@" ;;
	# Szoftveres rajzolásnál a két beállítás nélkül némelyik processzoron leáll a meghajtó.
	pc) GALLIUM_OVERRIDE_CPU_CAPS=sse4.1 xvfb-run -a -s "-screen 0 2800x1600x24" "$godot" --path . --fixed-fps 60 --rendering-method gl_compatibility --resolution "$meret" --audio-driver Dummy -s "$szkript" -- "$@" ;;
	telefon) LP_NATIVE_VECTOR_WIDTH=256 xvfb-run -a -s "-screen 0 2800x1600x24" "$godot" --path . --fixed-fps 60 --rendering-method mobile --rendering-driver vulkan --resolution "$meret" --audio-driver Dummy -s "$szkript" -- "$@" ;;
	*) echo "proci, pc vagy telefon"; exit 1 ;;
esac
