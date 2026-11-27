#!/usr/bin/env bash
# Vérification de basti-shell sans jamais arrêter le service (l'arrêter fait planter Brave).
# Usage : tools/verif.sh [secondes]   → erreurs QML depuis N s (défaut 30), état du service, du pont et du script KWin.
set -uo pipefail
s=${1:-30}
code=0
echo "service : $(systemctl --user is-active basti-shell)"
pont=$(pgrep -f 'basti-shell/bridge/pont' | head -1)
echo "pont : ${pont:-ABSENT}"; [[ -n $pont ]] || code=1
charge=$(busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting isScriptLoaded s basti-shell-pont 2>/dev/null)
echo "script KWin : $charge"; [[ $charge == "b true" ]] || code=1
erreurs=$(journalctl --user -u basti-shell --since "-${s}s" -o cat | grep -E 'WARN|ERROR' | grep -v -E 'desktopentry|qt.qpa.services')
if [[ -n $erreurs ]]; then echo "erreurs QML :"; echo "$erreurs" | sort | uniq -c | sort -rn | head -20; code=1; else echo "erreurs QML : aucune"; fi
pid=$(systemctl --user show -p MainPID --value basti-shell)
[[ $pid != 0 ]] && grep -E 'VmRSS|Threads' /proc/$pid/status | tr '\n' ' ' && echo
exit $code
