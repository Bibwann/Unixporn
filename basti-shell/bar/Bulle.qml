import QtQuick
import Quickshell
import qs.services

// Infobulle créée uniquement pendant le survol (LazyLoader) : zéro PopupWindow Wayland au repos.
Scope {
    id: racine

    property Item cible
    property string texte: ""
    property bool visible: false

    LazyLoader {
        active: racine.visible && racine.texte !== "" && racine.cible !== null

        PopupWindow {
            id: popup

            visible: true
            anchor.item: racine.cible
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

                Text {
                    id: etiquette
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, 320)
                    text: racine.texte
                    color: Theme.texte
                    font.family: Theme.policeTexte
                    renderType: Text.NativeRendering
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
            }
        }
    }
}
