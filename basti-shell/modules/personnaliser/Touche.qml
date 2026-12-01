import QtQuick
import qs.services

// Une touche de clavier dessinée (liseré clair, épaisseur en bas).
Item {
    id: racine

    property string texte: ""

    implicitWidth: Math.max(26, libelle.implicitWidth + 16)
    implicitHeight: 28
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: Theme.outlineVariant
    }
    Rectangle {
        width: parent.width
        height: parent.height - 3
        radius: 6
        color: Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.outlineVariant

        Text {
            id: libelle
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: racine.texte
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.tailleTexte - 2
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
    }
}
