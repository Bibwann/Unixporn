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
            anchor.edges: Theme.barreEnBas ? Edges.Top : Edges.Bottom
            anchor.gravity: Theme.barreEnBas ? Edges.Top : Edges.Bottom
            anchor.margins.top: Theme.barreEnBas ? 0 : Theme.espaceMoyen
            anchor.adjustment: PopupAdjustment.Slide

            implicitWidth: Math.min(etiquette.implicitWidth, 320) + 2 * Theme.espaceGrand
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
                    textFormat: Text.PlainText
                    text: racine.texte
                    color: Theme.texte
                    font.family: Theme.policeTexte
                    renderType: Text.NativeRendering
                    font.pixelSize: Theme.px(13)
                    elide: Text.ElideRight
                }
            }
        }
    }
}
