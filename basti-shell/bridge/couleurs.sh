#!/usr/bin/env bash
# Palette Material You (matugen), écrite en JSON plat pour Theme.qml, puis schéma KDE BastiShell.
# Réglages lus dans ~/.config/basti-shell/reglages.json : couleurs.source (fond | fixe), couleurs.schema,
# couleurs.accentFixe, couleurs.contraste, couleurs.preference (auto = couleur dominante analysée, sinon préférence matugen).
set -euo pipefail
reglages=$HOME/.config/basti-shell/reglages.json
sortie=${XDG_STATE_HOME:-$HOME/.local/state}/basti-shell/couleurs.json
mkdir -p "$(dirname "$sortie")"

verrou=${XDG_RUNTIME_DIR:-/tmp}/basti-couleurs.lock
exec 9>"$verrou"
flock 9

IFS=$'\t' read -r fond_cfg schema contraste source_cfg accent_fixe preference < <(
    python3 -I - "$reglages" "$HOME/Pictures/Wallpapers/outer-wilds.jpg" <<'PY'
import json, sys
try:
    d = json.load(open(sys.argv[1]))
except Exception:
    d = {}
def g(cle, defaut):
    cur = d
    for k in cle.split("."):
        cur = cur.get(k) if isinstance(cur, dict) else None
    return defaut if cur is None or cur == "" else str(cur)
vals = [
    g("fond.actuel", sys.argv[2]),
    g("couleurs.schema", "scheme-tonal-spot"),
    g("couleurs.contraste", "0"),
    g("couleurs.source", "fond"),
    g("couleurs.accentFixe", "#ffb690"),
    g("couleurs.preference", "auto"),
]
print("\t".join(v.replace("\t", " ").replace("\n", " ") for v in vals))
PY
)

fond=${1:-$fond_cfg}

if [[ $source_cfg == fixe || ! -f $fond ]]; then
    source=(color hex "$accent_fixe")
else
    if [[ $preference == auto ]]; then   # couleur qui couvre le plus le fond (bridge/analyser-fond.py)
        source=(color hex "$(python3 -I "$(dirname "$0")/analyser-fond.py" "$fond")")
    else
        source=(image "$fond" --prefer "$preference")
    fi
fi

matugen_bin=$(command -v matugen || echo "$HOME/.cargo/bin/matugen")
if [[ ! -x $matugen_bin ]]; then
    echo "couleurs.sh : matugen introuvable" >&2
    exit 1
fi

tmp=$(mktemp "$(dirname "$sortie")/couleurs.XXXXXX.tmp")
trap 'rm -f "$tmp"' EXIT

"$matugen_bin" "${source[@]}" -t "$schema" --contrast "$contraste" --json hex --dry-run -m dark \
    | python3 -I -c 'import json,sys; c=json.load(sys.stdin)["colors"]; print(json.dumps({k: v["dark"]["color"] for k, v in c.items()}, indent=1))' \
    > "$tmp"
mv -f "$tmp" "$sortie"
trap - EXIT

if python3 -I "$HOME/.local/share/ui-styles/basti-shell-couleurs.py" >/dev/null; then
    plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true
    plasma-apply-colorscheme BastiShell >/dev/null 2>&1 || true
    dbus-send --session --dest=org.kde.KWin --type=method_call /KWin org.kde.KWin.reconfigure >/dev/null 2>&1 || true
fi
# (KDE ne relit pas un schéma déjà appliqué sous le même nom : on passe par Breeze sombre pour forcer la relecture)
echo "$sortie"
