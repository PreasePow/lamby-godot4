#!/usr/bin/env bash
set -euo pipefail

MODE="auto" # auto | repo | media | tablet
INSTALL_MEDIA_TOOLS=0

for arg in "$@"; do
  case "$arg" in
    --mode=*) MODE="${arg#*=}" ;;
    --with-media) INSTALL_MEDIA_TOOLS=1 ;;
  esac
done

has_cmd() { command -v "$1" >/dev/null 2>&1; }

detect_mode() {
  if [ "$MODE" != "auto" ]; then
    echo "$MODE"
    return
  fi
  if [ -f "project.godot" ] || [ -d ".git" ]; then
    echo "repo"
  elif ! has_cmd git && ! has_cmd python3; then
    echo "tablet"
  else
    echo "repo"
  fi
}

ACTIVE_MODE="$(detect_mode)"
echo "[INFO] Aktiv profil: $ACTIVE_MODE"

ensure_agents_md() {
  if [ ! -f "AGENTS.md" ]; then
    cat > AGENTS.md <<'EOF'
# AGENTS.md
- Dolgozz kis, lezárt diffekkel (lehetőleg 1-2 fájl / kör).
- Valaszolj tomoren, mellebeszeles nelkul.
- Ne nevezz at semleges osztalyokat/csomopontokat (HealBag, ShieldTimerController, PlayerHUD).
- A PROJECT_SPEC.md es STATUS.md az iranyado; a nyitott balance/TODO ertekeket ne talald ki.
EOF
    echo "[OK] AGENTS.md letrehozva."
  fi
}

write_repo_map() {
  mkdir -p .ai
  if has_cmd rg; then
    rg --files --hidden -g '!.git/**' -g '!addons/**' | head -n 400 > .ai/repo_map.txt || true
  elif has_cmd find; then
    find . -maxdepth 4 -not -path '*/.git*' > .ai/repo_map.txt || true
  fi
  echo "[OK] .ai/repo_map.txt frissitve."
}

case "$ACTIVE_MODE" in
  tablet)
    # Böngészős/tabletes környezet: nincs helyi CLI-telepítés, csak szabály- és kézikönyv-ellenőrzés.
    echo "[SKIP] Tablet/bongeszo mod: nincs CLI-telepites."
    ensure_agents_md
    ;;

  media)
    # Devlog / 3D / asset pipeline: külön ellenőrzés, játékidőben ne fusson.
    ensure_agents_md
    for tool in ffmpeg ffprobe whisper blender python3; do
      if has_cmd "$tool"; then
        echo "[OK] $tool elerheto"
      else
        echo "[MISSING] $tool (csak szukseg eseten, csomagkezelovel telepitsd)"
      fi
    done
    if [ "$INSTALL_MEDIA_TOOLS" -eq 1 ] && has_cmd brew; then
      brew install ffmpeg || true
    fi
    ;;

  repo|*)
    # Godot / kód repó: térkép + szabályok; külső CLI csak export/asset-ellenőrzéshez.
    ensure_agents_md
    write_repo_map
    if has_cmd claude; then
      echo "[INFO] Claude CLI jelen; pluginokat/skilleket csak kulon allowlist alapjan adj hozza."
    fi
    # Kockazatos / nem hivatalos token-routerek szandekosan tiltva.
    ;;
esac
