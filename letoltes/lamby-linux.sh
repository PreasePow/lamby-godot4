#!/usr/bin/env bash
# Lamby letöltése és telepítése Linuxra. Rendszergazdai jog nem kell hozzá.
#
#   bash lamby-linux.sh           letölti vagy frissíti a játékot
#   bash lamby-linux.sh torles    letörli, a mentett beállításokat meghagyja
#
# Csak ezeket hozza létre a saját mappádban:
#   ~/.local/share/lamby/                        a játék
#   ~/.local/bin/lamby                           az indító parancs
#   ~/.local/share/applications/lamby.desktop    a menüpont
set -euo pipefail

source_url=https://github.com/PreasePow/lamby-godot4/raw/main
data=${XDG_DATA_HOME:-$HOME/.local/share}
game=$data/lamby
command=$HOME/.local/bin/lamby
entry=$data/applications/lamby.desktop

stop() { echo "Hiba: $*" >&2; exit 1; }

# Csak azt írja felül vagy törli, amit ő maga készített.
ours() { [ ! -e "$1" ] || grep -q "PreasePow/lamby-godot4" "$1"; }

fetch() {
	if command -v curl > /dev/null; then
		curl -fL --progress-bar -o "$2" "$source_url/$1"
	elif command -v wget > /dev/null; then
		wget -q -O "$2" "$source_url/$1"
	else
		stop "a letöltéshez curl vagy wget kell."
	fi
}

ours "$command" || stop "a $command fájl már létezik, és nem ehhez a játékhoz tartozik."
ours "$entry" || stop "a $entry fájl már létezik, és nem ehhez a játékhoz tartozik."
if [ -d "$game" ] && [ ! -f "$game/Lamby.x86_64" ]; then
	stop "a $game mappa már létezik, és nem ez a játék van benne."
fi

case ${1:-} in
	"") ;;
	torles)
		rm -rf -- "$game"
		rm -f -- "$command" "$entry"
		echo "Lamby törölve. A beállításaid megmaradtak."
		exit 0 ;;
	*) stop "ismeretlen kapcsoló: $1 (csak a torles használható)" ;;
esac

[ "$(uname -s)" = Linux ] || stop "ez a változat csak Linuxra való."
[ "$(uname -m)" = x86_64 ] || stop "csak 64 bites (x86_64) gépen fut, ez pedig $(uname -m)."
command -v unzip > /dev/null || stop "az unzip program hiányzik, előbb azt telepítsd."

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
echo "Letöltés (kb. 32 MB)..."
fetch letoltes/Lamby-linux.zip "$work/Lamby-linux.zip"
fetch letoltes/SHA256SUMS "$work/SHA256SUMS"
fetch assets/icon.png "$work/icon.png"

echo "Ellenőrzés..."
(cd "$work" && grep ' Lamby-linux.zip$' SHA256SUMS | sha256sum -c --quiet -) \
	|| stop "a letöltött fájl hibás. Próbáld újra pár perc múlva."
unzip -q "$work/Lamby-linux.zip" -d "$work"
chmod +x "$work/Lamby/Lamby.x86_64"
mv "$work/icon.png" "$work/Lamby/icon.png"

mkdir -p "$data/applications" "$(dirname "$command")"
rm -rf -- "$game"
mv "$work/Lamby" "$game"
cat > "$command" <<END
#!/bin/sh
# https://github.com/PreasePow/lamby-godot4
exec "$game/Lamby.x86_64" "\$@"
END
chmod +x "$command"
cat > "$entry" <<END
[Desktop Entry]
# https://github.com/PreasePow/lamby-godot4
Type=Application
Name=Lamby
Comment=2D akció-platformer
Exec="$game/Lamby.x86_64"
Icon=$game/icon.png
Categories=Game;
END

echo "Kész! Indítás a menüből (Lamby), vagy ezzel a paranccsal:"
case ":$PATH:" in
	*":$HOME/.local/bin:"*) echo "  lamby" ;;
	*) echo "  $command" ;;
esac
