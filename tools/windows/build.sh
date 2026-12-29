#!/usr/bin/env bash
# Letölthető csomag készítése: tools/windows/build.sh GODOT VERZIO KIMENETI_MAPPA [windows|linux]
# Kell hozzá a Godot 4.8 parancssorból és az ugyanahhoz a verzióhoz tartozó export sablonok.
set -euo pipefail
godot=$1 version=$2 target=$3 system=${4:-windows}
case $system in
	windows) preset=Windows file=Lamby.exe ;;
	linux) preset=Linux file=Lamby.x86_64 ;;
	*) echo "Ismeretlen rendszer: $system" >&2; exit 1 ;;
esac
root=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$target"; out=$(cd "$target" && pwd)
# Másolatból dolgozik, hogy a saját export-beállításaidhoz ne nyúljon.
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
tar -C "$root" -c --exclude=.git --exclude=.godot --exclude=./docs --exclude=./marketing --exclude=./models --exclude=./letoltes --exclude=./kellekek . | tar -C "$work" -x
sed "s/@VERZIO@/$version/" "$root/tools/windows/presets.cfg" > "$work/export_presets.cfg"
sed -i "s/^config\/name=.*/&\nconfig\/version=\"$version\"/" "$work/project.godot"
"$godot" --headless --path "$work" --import > "$out/build.log" 2>&1
pack="$work/csomag/Lamby"; mkdir -p "$pack"
"$godot" --headless --path "$work" --export-release "$preset" "$pack/$file" >> "$out/build.log" 2>&1
"$godot" --headless --path "$work" -s res://tools/windows/licenc.gd -- "$pack/GODOT_LICENC.txt" >> "$out/build.log" 2>&1
if [ "$system" = windows ]; then
	sed 's/$/\r/' "$root/tools/windows/OLVASS_EL.txt" > "$pack/OLVASS_EL.txt"
else
	cp "$root/tools/windows/OLVASS_EL_linux.txt" "$pack/OLVASS_EL.txt"
	chmod +x "$pack/$file"
fi
if [ "$system" = windows ]; then
	rm -f "$out/Lamby-$version-windows.zip"
	(cd "$work/csomag" && python3 -m zipfile -c "$out/Lamby-$version-windows.zip" Lamby)
else
	# Linuxon ez a megszokott, és a futtatási jogot is megőrzi.
	tar -C "$work/csomag" --owner=0 --group=0 --numeric-owner -czf "$out/Lamby-$version-linux.tar.gz" Lamby
fi
cp "$pack/$file" "$out/"
ls -l "$out"
