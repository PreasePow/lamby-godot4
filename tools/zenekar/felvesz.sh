#!/usr/bin/env bash
# Videó a zene egy részéről: ./felvesz.sh ZENE.wav KEZDET VÉG KIMENET.mp4     (videókártya nélkül kb. 1 mp képkockánként)
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p kepek
G="${GODOT:-godot}"; command -v "$G" >/dev/null || { echo "Nem találom a Godotot. Így add meg: GODOT=/út/a/godothoz $0 …"; exit 1; }
ZENE=$1; A=$2; B=$3; KI=$4; HOSSZ=$(python3 -c "print(round($B-$A,3))"); N=$(python3 -c "print(round(($B-$A)*30))")
KEPERNYO=""; [ -n "${DISPLAY:-}" ] || KEPERNYO="xvfb-run -a"
$KEPERNYO "$G" --path godot --rendering-driver opengl3 --audio-driver Dummy --write-movie "$PWD/kepek/nyers.avi" --fixed-fps 30 -s res://zenekar.gd -- t0="$A" t1="$B" msaa=0 fxaa=1 > kepek/felvetel.log 2>&1
BETU=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf; VEGE=$(python3 -c "print(max(0,$HOSSZ-1.2))"); KIIRAS=$(python3 -c "print(max(0,$HOSSZ-4.7))")
ffmpeg -v error -y -i kepek/nyers.avi -ss "$A" -t "$HOSSZ" -i "$ZENE" -filter_complex "[0:v]trim=end_frame=$N,fade=in:0:14,fade=out:st=$VEGE:d=1.2,drawtext=fontfile=$BETU:text='Szaxofonhangok\\: MTG, CC BY 4.0':fontsize=26:fontcolor=white@0.62:x=w-tw-36:y=h-th-30:enable='gte(t,$KIIRAS)',format=yuv420p[v];[1:a]volume=-0.7dB,afade=in:d=0.35[a]" -map "[v]" -map "[a]" -c:v libx264 -preset slow -crf 21 -maxrate 3000k -bufsize 6000k -c:a aac -b:a 160k -movflags +faststart -shortest "$KI"
