#!/usr/bin/env bash
# Palette Material You (matugen), écrite en JSON plat pour Theme.qml, puis schéma KDE BastiShell.
# Réglages lus dans ~/.config/basti-shell/reglages.json : couleurs.source (fond | fixe), couleurs.schema,
# couleurs.accentFixe, couleurs.contraste, couleurs.preference (auto = couleur dominante analysée, sinon préférence matugen).
set -euo pipefail
reglages=$HOME/.config/basti-shell/reglages.json
sortie=${XDG_STATE_HOME:-$HOME/.local/state}/basti-shell/couleurs.json
mkdir -p "$(dirname "$sortie")"

lire() {  # $1 clé (couleurs.schema), $2 valeur par défaut
    python3 -c 'import json,sys
try: d=json.load(open(sys.argv[1]))
except Exception: d={}
for k in sys.argv[2].split("."): d=d.get(k) if isinstance(d,dict) else None
print(sys.argv[3] if d is None or d == "" else d)' "$reglages" "$1" "$2"
}

fond=${1:-$(lire fond.actuel "$HOME/Pictures/Wallpapers/outer-wilds.jpg")}

schema=$(lire couleurs.schema scheme-tonal-spot)
contraste=$(lire couleurs.contraste 0)
if [[ $(lire couleurs.source fond) == fixe ]]; then
    source=(color hex "$(lire couleurs.accentFixe '#ffb690')")
else
    preference=$(lire couleurs.preference auto)
    if [[ $preference == auto ]]; then   # couleur qui couvre le plus le fond (bridge/analyser-fond.py)
        source=(color hex "$(python3 "$(dirname "$0")/analyser-fond.py" "$fond")")
    else
        source=(image "$fond" --prefer "$preference")
    fi
fi

~/.cargo/bin/matugen "${source[@]}" -t "$schema" --contrast "$contraste" --json hex --dry-run -m dark 2>/dev/null \
    | python3 -c 'import json,sys; c=json.load(sys.stdin)["colors"]; print(json.dumps({k: v["dark"]["color"] for k, v in c.items()}, indent=1))' \
    > "$sortie.tmp"
mv "$sortie.tmp" "$sortie"
python3 "$HOME/.local/share/ui-styles/basti-shell-couleurs.py" >/dev/null 2>&1 \
    && { plasma-apply-colorscheme BreezeDark >/dev/null 2>&1; plasma-apply-colorscheme BastiShell >/dev/null 2>&1; dbus-send --session --dest=org.kde.KWin --type=method_call /KWin org.kde.KWin.reconfigure >/dev/null 2>&1; } || true
# (KDE ne relit pas un schéma déjà appliqué sous le même nom : on passe par Breeze sombre pour forcer la relecture)
echo "$sortie"
