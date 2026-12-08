pragma Singleton

import QtQuick
import Quickshell

// Noms affichés à la Windows pour les applis Linux qui tiennent le même rôle.
Singleton {
    readonly property var table: ({
        "org.kde.dolphin": "Explorateur de fichiers",
        "org.kde.konsole": "Terminal",
        "fr.bastien.BastiTerm": "Terminal",
        "systemsettings": "Paramètres",
        "kdesystemsettings": "Paramètres",
        "org.kde.discover": "Microsoft Store",
        "org.kde.kcalc": "Calculatrice",
        "org.kde.spectacle": "Outil Capture d'écran",
        "org.kde.kate": "Bloc-notes",
        "org.kde.kwrite": "Bloc-notes",
        "org.kde.gwenview": "Photos",
        "org.kde.elisa": "Lecteur multimédia",
        "org.kde.okular": "Lecteur PDF",
        "org.kde.ark": "Archives",
        "org.kde.plasma-systemmonitor": "Gestionnaire des tâches",
        "org.kde.kcharselect": "Table des caractères"
    })

    function nom(entree) {
        if (!entree)
            return "";
        return table[entree.id] ?? entree.name;
    }
}
