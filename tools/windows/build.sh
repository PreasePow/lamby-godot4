#!/usr/bin/env bash
# Letölthető csomag készítése: tools/windows/build.sh GODOT VERZIO KIMENETI_MAPPA [windows|linux|deb|android]
# Kell hozzá a Godot 4.8 parancssorból és az ugyanahhoz a verzióhoz tartozó export sablonok.
# Androidhoz a Godot szerkesztőbeállításaiban legyen megadva a Java és az Android SDK, az aláíró kulcs pedig
# a GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER és _PASSWORD környezeti változókban. A kulcs nem kerülhet a repóba.
set -euo pipefail
godot=$1 version=$2 target=$3 system=${4:-windows}
case $system in
	windows) preset=Windows file=Lamby.exe ;;
	linux|deb) preset=Linux file=Lamby.x86_64 ;;
	android) preset=Android file=Lamby.apk; : "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?nincs megadva az aláíró kulcs}" ;;
	*) echo "Ismeretlen rendszer: $system" >&2; exit 1 ;;
esac
root=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$target"; out=$(cd "$target" && pwd)
# Másolatból dolgozik, hogy a saját export-beállításaidhoz ne nyúljon.
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
tar -C "$root" -c --exclude=.git --exclude=.godot --exclude=./docs --exclude=./marketing --exclude=./models --exclude=./letoltes --exclude=./kellekek . | tar -C "$work" -x
# Az Android egész számot kér: 0.117 → 117, 1.2 → 1002.
sed "s/@VERZIO@/$version/; s/@SZAM@/$((10#${version%%.*} * 1000 + 10#${version#*.}))/" "$root/tools/windows/presets.cfg" > "$work/export_presets.cfg"
sed -i "s/^config\/name=.*/&\nconfig\/version=\"$version\"/" "$work/project.godot"
"$godot" --headless --path "$work" --import > "$out/build.log" 2>&1
pack="$work/csomag/Lamby"; mkdir -p "$pack"
"$godot" --headless --path "$work" --export-release "$preset" "$pack/$file" >> "$out/build.log" 2>&1
if [ "$system" = android ]; then
	cp "$pack/$file" "$out/Lamby-$version.apk"; ls -l "$out"; exit 0
fi
"$godot" --headless --path "$work" -s res://tools/windows/licenc.gd -- "$pack/GODOT_LICENC.txt" >> "$out/build.log" 2>&1
# A táblák betűje a szabad Milonga módosítása, a licencének a játékkal együtt kell járnia.
{ printf '\n\n----- EaronMese (assets/fonts) -----\n\n'; cat "$root/assets/fonts/OFL.txt"; } >> "$pack/GODOT_LICENC.txt"
{ printf '\n\n----- Éles nagyítás (shaders/sharp_view.gdshader) -----\n\n'; cat "$root/docs/licencek/FSR.txt"; } >> "$pack/GODOT_LICENC.txt"
# A zene felvett hangszerhangjainak készítői (CC BY 4.0: kötelező feltüntetni).
{ printf '\n\n----- Zene (assets/audio/bosses) -----\n\n'; cat "$root/assets/audio/bosses/durbincs/HANGOK.txt"; } >> "$pack/GODOT_LICENC.txt"
{ printf '\n\n----- Zene (assets/audio/music) -----\n\n'; cat "$root/assets/audio/music/HANGOK.txt"; } >> "$pack/GODOT_LICENC.txt"
if [ "$system" = windows ]; then
	sed 's/$/\r/' "$root/tools/windows/OLVASS_EL.txt" > "$pack/OLVASS_EL.txt"
else
	cp "$root/tools/windows/OLVASS_EL_linux.txt" "$pack/OLVASS_EL.txt"
	chmod +x "$pack/$file"
	# Próbaindítás kép nélkül: kiderül, ha a csomagból kimaradt valami.
	"$pack/$file" --headless --quit-after 120 > "$out/proba.log" 2>&1 || true
	if grep -qE "SCRIPT ERROR|Failed to load" "$out/proba.log"; then
		echo "A csomag hibásan indul, részletek: $out/proba.log" >&2; exit 1
	fi
fi
if [ "$system" = windows ]; then
	rm -f "$out/Lamby-$version-windows.zip"
	(cd "$work/csomag" && python3 -m zipfile -c "$out/Lamby-$version-windows.zip" Lamby)
elif [ "$system" = deb ]; then
	# Telepítőcsomag Ubuntura, Debianra és Mintre (dpkg-deb kell hozzá).
	deb="$work/deb"
	install -Dm755 "$pack/$file" "$deb/usr/lib/lamby/Lamby.x86_64"
	install -d "$deb/usr/bin"
	ln -s ../lib/lamby/Lamby.x86_64 "$deb/usr/bin/lamby"
	install -Dm644 "$root/tools/windows/deb/lamby.desktop" "$deb/usr/share/applications/lamby.desktop"
	install -Dm644 "$root/assets/icon.png" "$deb/usr/share/icons/hicolor/256x256/apps/lamby.png"
	install -d "$deb/usr/share/doc/lamby"
	# Az indításról szóló rész itt nem kell, mert a menüből indul.
	{ printf 'LAMBY\n\nIndítás: a menüből (Lamby), vagy terminálban: lamby\n\n'; sed -n '/^IRÁNYÍTÁS/,$p' "$pack/OLVASS_EL.txt" | sed 's/a GODOT_LICENC.txt/az itteni copyright/'; } > "$deb/usr/share/doc/lamby/OLVASS_EL.txt"
	install -Dm644 "$pack/GODOT_LICENC.txt" "$deb/usr/share/doc/lamby/copyright"
	sed -i '1i A Lamby (c) 2026 PreasePow, minden jog fenntartva: https://github.com/PreasePow/lamby-godot4\n' "$deb/usr/share/doc/lamby/copyright"
	size=$(du -sk "$deb" | cut -f1)
	install -d "$deb/DEBIAN"
	sed "s/@VERZIO@/$version/; s/@MERET@/$size/" "$root/tools/windows/deb/control" > "$deb/DEBIAN/control"
	chmod -R u=rwX,go=rX "$deb"
	# Az xz-t a régebbi Debian is ismeri.
	dpkg-deb --root-owner-group -Zxz --build "$deb" "$out/Lamby-$version.deb"
else
	# Linuxon ez a megszokott, és a futtatási jogot is megőrzi.
	tar -C "$work/csomag" --owner=0 --group=0 --numeric-owner -czf "$out/Lamby-$version-linux.tar.gz" Lamby
fi
cp "$pack/$file" "$out/"
ls -l "$out"
