#!/usr/bin/env bash
# Windows-os exe készítése: tools/windows/build.sh GODOT VERZIO KIMENETI_MAPPA
# Kell hozzá a Godot 4.8 parancssorból és az ugyanahhoz a verzióhoz tartozó export sablonok.
set -euo pipefail
godot=$1 version=$2 target=$3
root=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$target"; out=$(cd "$target" && pwd)
# Másolatból dolgozik, hogy a saját export-beállításaidhoz ne nyúljon.
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
tar -C "$root" -c --exclude=.git --exclude=.godot --exclude=./docs --exclude=./marketing --exclude=./models --exclude=./letoltes . | tar -C "$work" -x
sed "s/@VERZIO@/$version/" "$root/tools/windows/presets.cfg" > "$work/export_presets.cfg"
sed -i "s/^config\/name=.*/&\nconfig\/version=\"$version\"/" "$work/project.godot"
"$godot" --headless --path "$work" --import > "$out/build.log" 2>&1
pack="$work/csomag/Lamby"; mkdir -p "$pack"
"$godot" --headless --path "$work" --export-release "${4:-Windows}" "$pack/Lamby.exe" >> "$out/build.log" 2>&1
"$godot" --headless --path "$work" -s res://tools/windows/licenc.gd -- "$pack/GODOT_LICENC.txt" >> "$out/build.log" 2>&1
sed 's/$/\r/' "$root/tools/windows/OLVASS_EL.txt" > "$pack/OLVASS_EL.txt"
rm -f "$out/Lamby-$version-windows.zip"
(cd "$work/csomag" && python3 -m zipfile -c "$out/Lamby-$version-windows.zip" Lamby)
cp "$pack/Lamby.exe" "$out/"
ls -l "$out"
