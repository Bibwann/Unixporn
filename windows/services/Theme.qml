pragma Singleton

import QtQuick
import Quickshell

// Jetons de Windows 11 en mode sombre (WinUI 3 / Fluent 2) : couleurs, polices, durées.
Singleton {
    // police : Segoe UI Variable si elle a été copiée depuis Windows (installer-polices.sh), sinon la plus proche
    readonly property string police: premiere(["Segoe UI Variable Text", "Segoe UI Variable", "Segoe UI", "Selawik", "Inter"])
    readonly property string policeAffichage: premiere(["Segoe UI Variable Display", "Segoe UI Variable", "Segoe UI", "Selawik", "Inter"])
    readonly property string icones: premiere(["Segoe Fluent Icons", "Segoe MDL2 Assets"])   // glyphes système, vide si absents

    function premiere(familles) {
        const dispo = Qt.fontFamilies();
        return familles.find(f => dispo.includes(f)) ?? "";
    }

    // accent : bleu Windows par défaut ; « Light 2 » sert aux remplissages en mode sombre
    readonly property color accent: Reglages.valeur("accent") || "#0078d4"
    readonly property color accentClair: Qt.colorEqual(accent, "#0078d4") ? "#60cdff" : Qt.lighter(accent, 1.6)

    // surfaces
    readonly property color barre: "#e01c1c1c"            // barre des tâches (Mica alt)
    readonly property color acrylique: "#e6202020"        // menu Démarrer, centre de notifications
    readonly property color carte: "#0dffffff"
    readonly property color carteSurvol: "#15ffffff"
    readonly property color survol: "#0fffffff"
    readonly property color appui: "#0affffff"
    readonly property color bordure: "#1affffff"
    readonly property color bordureForte: "#33ffffff"
    readonly property color champ: "#b31d1d1d"

    // texte
    readonly property color texte: "#ffffff"
    readonly property color texteSecondaire: "#c5ffffff"
    readonly property color texteTertiaire: "#87ffffff"

    // tailles
    readonly property int hauteurBarre: 48
    readonly property int rayon: 8
    readonly property int rayonPetit: 4

    // animations Fluent : décélération forte à l'ouverture, accélération à la fermeture
    readonly property int dureeOuverture: 250
    readonly property int dureeFermeture: 150
    readonly property var courbeEntree: [0.1, 0.9, 0.2, 1, 1, 1]
    readonly property var courbeSortie: [0.7, 0, 1, 0.5, 1, 1]
}
