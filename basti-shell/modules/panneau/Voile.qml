import QtQuick
import qs.services

// Voile noir derrière un panneau ou un menu, à l'opacité réglée (panneaux.voile) ; `progression` va de 0 à 1.
// `flou` : vrai quand le flou du fond doit être demandé à KWin (réglage actif et voile assez présent).
Rectangle {
    id: racine

    property real progression: 0
    readonly property bool flou: Parametres.valeur("panneaux.flouFond") && progression > 0.05

    anchors.fill: parent
    color: "black"
    opacity: Parametres.valeur("panneaux.voile") * Math.max(0, Math.min(1, progression))
}
