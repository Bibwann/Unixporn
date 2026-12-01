import QtQuick
import qs.services

// Bouton rond posé dans une bulle ou un widget ; `plein` : l'action principale ou le choix en cours.
Rectangle {
    id: racine

    property string icone: ""
    property bool plein: false
    property bool actif: true
    property bool nu: false             // l'icône seule, grande, sans pastille
    signal clique

    height: width
    radius: width / 2
    color: plein ? Theme.primary : pointeur.hovered && actif ? Qt.alpha(Theme.texte, 0.14) : nu ? "transparent" : Qt.alpha(Theme.texte, 0.08)
    opacity: actif ? 1 : 0.35
    scale: appui.pressed ? 0.86 : pointeur.hovered && actif ? 1.1 : 1

    Behavior on scale {
        NumberAnimation { duration: Theme.dureeRapide; easing.type: Easing.OutBack; easing.overshoot: 3 }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.dureeRapide }
    }

    Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        onTextChanged: if (Theme.niveauAnim > 0) rebond.restart()
        NumberAnimation on scale {
            id: rebond
            running: false
            from: 0.5
            to: 1
            duration: Theme.dureeLente
            easing.type: Easing.OutBack
            easing.overshoot: 3
        }
        text: racine.icone
        color: racine.plein ? Theme.surPrimary : racine.nu ? Theme.primary : Theme.texte
        font.family: Theme.policeIcones
        font.variableAxes: ({ "FILL": racine.nu ? 0 : 1 })
        renderType: Text.NativeRendering     // sans lui, le remplissage de l'icône n'est pas dessiné
        font.pixelSize: Math.round(racine.width * (racine.nu ? 0.92 : 0.62))
    }

    // un HoverHandler : une zone à survol retirerait celui de la bulle, et ses boutons de coin disparaîtraient
    HoverHandler {
        id: pointeur
        cursorShape: Qt.PointingHandCursor
    }
    MouseArea {
        id: appui
        anchors.fill: parent
        enabled: racine.actif
        onClicked: racine.clique()
    }
}
