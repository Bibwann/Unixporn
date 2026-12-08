#!/usr/bin/env bash
# Ouvre le menu `ui` du dépôt sur l'écran réel, le capture après N s, puis le ferme par son PID.
# Usage : [UI_MENU_STYLE=windows] [UI_MENU_REGLAGES=reglages] tools/menu-essai.sh <nom> [secondes]
set -u
R=$(cd "$(dirname "$0")/.." && pwd)
D=${XDG_RUNTIME_DIR:?}/basti-captures; mkdir -p -m 700 "$D"
nom=${1:-menu}; attente=${2:-4}
[[ $nom =~ ^[A-Za-z0-9._-]+$ ]] || { echo "nom invalide" >&2; exit 2; }
UI_CMD=$R/ui/bin/ui UI_FOND=$HOME/Pictures/Wallpapers/outer-wilds.jpg qs -p "$R/ui/menu" > "$D/$nom.log" 2>&1 &
pid=$!
sleep "$attente"
spectacle -b -n -f -o "$D/$nom.png"
kill "$pid" 2>/dev/null
grep -E "WARN|ERROR" "$D/$nom.log" | grep -v desktopentry | sort -u | head -20
python3 -I -c "
import sys
from PIL import Image
im = Image.open(sys.argv[1]); im.thumbnail((1400, 940)); im.save(sys.argv[2])" "$D/$nom.png" "$D/$nom-p.png"
echo "$D/$nom-p.png"
