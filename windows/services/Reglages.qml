pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Réglages du style Windows, écrits par `ui regler windows …` dans ~/.config/ui/windows.conf (cle=valeur).
Singleton {
    id: racine

    property var valeurs: ({})

    readonly property var epingles: (valeurs.epingles || "org.kde.dolphin,brave-origin,org.kde.konsole,systemsettings,org.kde.discover")
        .split(",").filter(e => e !== "")

    function valeur(cle) {
        return valeurs[cle] ?? "";
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/ui/windows.conf"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const v = {};
            for (const ligne of text().split("\n")) {
                const i = ligne.indexOf("=");
                if (i > 0)
                    v[ligne.slice(0, i)] = ligne.slice(i + 1);
            }
            racine.valeurs = v;
        }
        onLoadFailed: racine.valeurs = {}
    }
}
