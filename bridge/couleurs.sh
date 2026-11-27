#!/usr/bin/env bash
# Palette Material You (matugen), écrite en JSON plat pour Theme.qml, puis schéma KDE BastiShell.
# Réglages lus dans ~/.config/basti-shell/reglages.json : couleurs.source (fond | fixe), couleurs.schema,
# couleurs.accentFixe, couleurs.contraste.
set -euo pipefail
fond=${1:-$HOME/Pictures/Wallpapers/outer-wilds.jpg}
reglages=$HOME/.config/basti-shell/reglages.json
sortie=${XDG_STATE_HOME:-$HOME/.local/state}/basti-shell/couleurs.json
mkdir -p "$(dirname "$sortie")"

lire() {  # $1 clé (couleurs.schema), $2 valeur par défaut
    python3 -c 'import json,sys
try: d=json.load(open(sys.argv[1]))
except Exception: d={}
for k in sys.argv[2].split("."): d=d.get(k) if isinstance(d,dict) else None
print(sys.argv[3] if d is None else d)' "$reglages" "$1" "$2"
}

schema=$(lire couleurs.schema scheme-tonal-spot)
contraste=$(lire couleurs.contraste 0)
if [[ $(lire couleurs.source fond) == fixe ]]; then
    source=(color hex "$(lire couleurs.accentFixe '#ffb690')")
else
    source=(image "$fond" --prefer saturation)
fi

~/.cargo/bin/matugen "${source[@]}" -t "$schema" --contrast "$contraste" --json hex --dry-run -m dark 2>/dev/null \
    | python3 -c 'import json,sys; c=json.load(sys.stdin)["colors"]; print(json.dumps({k: v["dark"]["color"] for k, v in c.items()}, indent=1))' \
    > "$sortie.tmp"
mv "$sortie.tmp" "$sortie"
python3 "$HOME/.local/share/ui-styles/basti-shell-couleurs.py" >/dev/null 2>&1 \
    && plasma-apply-colorscheme BastiShell >/dev/null 2>&1 || true
echo "$sortie"
