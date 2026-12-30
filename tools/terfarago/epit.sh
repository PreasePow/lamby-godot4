#!/usr/bin/env bash
# A Térfaragó csomagjai: ./epit.sh VERZIO KIMENET [KULCSTAR JELSZO]
# Kell hozzá: Blood, Go, JDK 17+, rsvg-convert, python3 (Pillow), és az Ubuntu csomagjai:
#   aapt apksigner zipalign dalvik-exchange libandroid-23-java binutils-mingw-w64-x86-64
set -euo pipefail
verzio=$1; mkdir -p "$2"; ki=$(cd "$2" && pwd); itt=$(cd "$(dirname "$0")" && pwd); m=$(mktemp -d); trap 'rm -rf "$m"' EXIT
if command -v blood >/dev/null; then (cd "$itt/blood" && blood test && blood build --release --target wasm32-unknown-unknown --emit cdylib -o "$itt/web/terfarago.wasm")
  (cd "$itt/szetszedo" && blood test && blood build --release --opt 3 --target wasm32-unknown-unknown --emit cdylib -o "$itt/web/szetszedo/szetszedo.wasm"); fi

# ---- Windows: egyetlen exe
cp -r "$itt/windows" "$m/win"; cp -r "$itt/web" "$m/win/web"
for s in 16 24 32 48 64 128 256; do rsvg-convert -w $s -h $s "$itt/web/ikon.svg" -o "$m/i$s.png"; done
python3 - "$m" <<'P'
import sys, struct
m = sys.argv[1]; k = [(s, open(f'{m}/i{s}.png', 'rb').read()) for s in (16, 24, 32, 48, 64, 128, 256)]; o = 6 + 16 * len(k); f = struct.pack('<HHH', 0, 1, len(k)); d = b''
for s, a in k: f += struct.pack('<BBBBHHII', s % 256, s % 256, 0, 0, 1, 32, len(a), o + len(d)); d += a
open(m + '/ikon.ico', 'wb').write(f + d)
P
v=${verzio//./,}; cat > "$m/adat.rc" <<R
#pragma code_page(65001)
1 ICON "$m/ikon.ico"
1 VERSIONINFO
FILEVERSION $v,0,0
PRODUCTVERSION $v,0,0
BEGIN
 BLOCK "StringFileInfo" BEGIN BLOCK "040E04B0" BEGIN
  VALUE "ProductName", "Térfaragó"
  VALUE "FileDescription", "Térfaragó, térhatású zenekeverő"
  VALUE "CompanyName", "PreasePow"
  VALUE "ProductVersion", "$verzio"
 END END
 BLOCK "VarFileInfo" BEGIN VALUE "Translation", 0x40E, 1200 END
END
R
x86_64-w64-mingw32-windres --preprocessor=cat -c 65001 "$m/adat.rc" -O coff -o "$m/win/adat_windows_amd64.syso"
(cd "$m/win" && GOTOOLCHAIN=local GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -H windowsgui" -o "$ki/Terfarago.exe" .)

# ---- Android: APK, a Google eszközei nélkül is
a="$m/apk"; cp -r "$itt/android" "$a"; jar=/usr/lib/android-sdk/platforms/android-23/android.jar
# 1.1 → 101, 1.12 → 112: az Android ebből tudja, melyik az újabb.
sorszam=$(( ${verzio%%.*} * 100 + ${verzio#*.} )); sed -i "s/@VERZIO@/$verzio/; s/@SORSZAM@/$sorszam/" "$a/AndroidManifest.xml"
mkdir -p "$a/res/mipmap-xxxhdpi" "$a/res/drawable-xxxhdpi"
rsvg-convert -w 192 -h 192 "$itt/web/ikon.svg" -o "$a/res/mipmap-xxxhdpi/ikon.png"
# Az alkalmazkodó ikon előtere kisebb, mert a széleit a telefon levágja.
sed 's/<rect width="512" height="512" rx="112" fill="#ffc61a"\/>/<g transform="translate(97 97) scale(.62)">/; s/<\/svg>/<\/g><\/svg>/' "$itt/web/ikon.svg" > "$m/elol.svg"
rsvg-convert -w 432 -h 432 "$m/elol.svg" -o "$a/res/drawable-xxxhdpi/ikon_elol.png"
mkdir -p "$a/assets" "$a/o" "$a/dex"; cp -r "$itt/web" "$a/assets/web"
aapt2 compile --dir "$a/res" -o "$a/res.zip"
aapt2 link -I "$jar" --manifest "$a/AndroidManifest.xml" -A "$a/assets" -0 ogg -0 wasm -0 woff2 -0 bin -o "$a/nyers.apk" "$a/res.zip"
javac -nowarn --release 8 -classpath "$jar" -d "$a/o" $(find "$a/java" -name '*.java') 2>&1 | grep -v -i "warning\|JAVA_TOOL" || true
dalvik-exchange --dex --min-sdk-version=26 --output="$a/dex/classes.dex" "$a/o"
(cd "$a/dex" && python3 - "$a/nyers.apk" <<'P'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], 'a', zipfile.ZIP_DEFLATED) as z: z.write('classes.dex')
P
)
zipalign -f 4 "$a/nyers.apk" "$a/igazitott.apk"
apksigner sign --ks "${3:?kulcstár kell}" --ks-pass "pass:${4:?jelszó kell}" --out "$ki/Terfarago.apk" "$a/igazitott.apk"; rm -f "$ki/Terfarago.apk.idsig"
apksigner verify --verbose "$ki/Terfarago.apk" 2>&1 | grep -E "^Verif|v[123] scheme"
ls -la "$ki"
