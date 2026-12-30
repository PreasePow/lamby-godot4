#!/usr/bin/env bash
# Android Studio-projekt a Play Áruházhoz: ./studio.sh VERZIO KIMENETI_MAPPA
# Ugyanaz a program, mint az epit.sh APK-ja, de Android 16-ra (API 36) és .aab csomaghoz előkészítve.
set -euo pipefail
v=$1; itt=$(cd "$(dirname "$0")" && pwd); p="$2/Terfarago-AndroidStudio"; test ! -e "$p" || { echo "Már van ilyen mappa: $p"; exit 1; }
mkdir -p "$p/app/src/main/assets" "$p/gradle/wrapper"; s="$itt/android/studio"
cp "$s/settings.gradle" "$s/build.gradle" "$s/gradle.properties" "$p/"; cp "$s"/gradle/wrapper/* "$p/gradle/wrapper/"; cp "$s/gradlew" "$s/gradlew.bat" "$p/"
sed "s/@VERZIO@/$v/; s/@SORSZAM@/$(( ${v%%.*} * 100 + ${v#*.} ))/" "$s/app.gradle" > "$p/app/build.gradle"
cp -r "$itt/android/java" "$p/app/src/main/java"; cp -r "$itt/android/res" "$p/app/src/main/res"; cp -r "$itt/web" "$p/app/src/main/assets/web"; cp "$s/LEPESEK.txt" "$p/"; cp -r "$itt/bolt" "$p/bolt"
mkdir -p "$p/app/src/main/res/mipmap-xxxhdpi" "$p/app/src/main/res/drawable-xxxhdpi"
rsvg-convert -w 192 -h 192 "$itt/web/ikon.svg" -o "$p/app/src/main/res/mipmap-xxxhdpi/ikon.png"
sed 's/<rect width="512" height="512" rx="112" fill="#ffc61a"\/>/<g transform="translate(97 97) scale(.62)">/; s/<\/svg>/<\/g><\/svg>/' "$itt/web/ikon.svg" | rsvg-convert -w 432 -h 432 -o "$p/app/src/main/res/drawable-xxxhdpi/ikon_elol.png"
# A Studio a csomagnevet és a verziót a build.gradle-ből veszi. Az Android 16 miatt két külön beállítás is kell.
python3 - "$itt/android/AndroidManifest.xml" "$p/app/src/main/AndroidManifest.xml" <<'P'
import sys, re
s = open(sys.argv[1], encoding='utf-8').read()
s = re.sub(r' package="[^"]*" android:versionCode="[^"]*" android:versionName="[^"]*"', '', s); s = re.sub(r'\s*<uses-sdk [^>]*/>', '', s)
s = s.replace('android:authorities="hu.preasepow.korhang.kiado"', 'android:authorities="${applicationId}.kiado"')
s = s.replace('<application ', '<application android:enableOnBackInvokedCallback="false" ', 1)
s = s.replace('        <activity ', '        <!-- Tableten is maradjon fekve. -->\n        <property android:name="android.window.PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY" android:value="true"/>\n        <activity ', 1)
open(sys.argv[2], 'w', encoding='utf-8').write(s)
P
printf '.gradle/\nbuild/\nlocal.properties\n*.jks\n*.keystore\n' > "$p/.gitignore"; echo "Kész: $p"
