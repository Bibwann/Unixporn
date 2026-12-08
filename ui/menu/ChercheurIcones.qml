import QtQuick
import Quickshell.Io

// Trouve le fichier de chaque icône dans les thèmes donnés (le premier qui l'a), en une seule commande.
Process {
    id: chercheur

    property var noms: []
    property var themes: ["breeze-dark", "breeze", "hicolor"]
    property var chemins: ({})

    running: noms.length > 0
    command: ["sh", "-c", `for n in ${noms.map(n => "'" + n.replace(/'/g, "") + "'").join(" ")}; do
        f=$(find ${themes.map(t => "/usr/share/icons/" + t).join(" ")} \\( -name "$n.svg" -o -name "$n.png" \\) 2>/dev/null \\
            | awk '{ p = 0; if ($0 ~ /scalable|\\/48\\/|48x48|\\/22\\//) p = 2; else if ($0 ~ /256x256|\\/32\\//) p = 1; print p "\\t" $0 }' | sort -rs -k1,1 | head -1 | cut -f2)
        [ -n "$f" ] && echo "$n=$f"
    done`]
    stdout: StdioCollector {
        onStreamFinished: {
            const c = {};
            for (const ligne of text.split("\n")) {
                const i = ligne.indexOf("=");
                if (i > 0) c[ligne.slice(0, i)] = ligne.slice(i + 1);
            }
            chercheur.chemins = c;
        }
    }
}
