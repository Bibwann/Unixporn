#!/usr/bin/env bash
# Palette Material You tirée du fond d'écran (matugen), écrite en JSON plat pour Theme.qml.
set -euo pipefail
fond=${1:-$HOME/Pictures/Wallpapers/outer-wilds.jpg}
sortie=${XDG_STATE_HOME:-$HOME/.local/state}/basti-shell/couleurs.json
mkdir -p "$(dirname "$sortie")"
~/.cargo/bin/matugen image "$fond" --json hex --dry-run --prefer saturation -m dark 2>/dev/null \
    | python3 -c 'import json,sys; c=json.load(sys.stdin)["colors"]; print(json.dumps({k: v["dark"]["color"] for k, v in c.items()}, indent=1))' \
    > "$sortie.tmp"
mv "$sortie.tmp" "$sortie"
echo "$sortie"
