import QtQuick
import Quickshell
import qs.services

PopupWindow {
    id: racine

    property Item cible
    property string texte: ""

    anchor.item: cible
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: Theme.espaceMoyen

    implicitWidth: etiquette.implicitWidth + 2 * Theme.espaceGrand
    implicitHeight: etiquette.implicitHeight + 2 * Theme.espaceMoyen
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: Theme.rayonMoyen
        color: Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.outlineVariant
        opacity: racine.visible ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }

        Text {
            id: etiquette
            anchors.centerIn: parent
            width: Math.min(implicitWidth, 320)
            text: racine.texte
            elide: Text.ElideRight
            color: Theme.texte
            font.family: Theme.policeTexte
            renderType: Text.NativeRendering
            font.pixelSize: 13
        }
    }
}
