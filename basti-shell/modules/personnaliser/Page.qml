import QtQuick
import qs.services

// Page d'onglet : défile, empile ses lignes avec un titre.
Flickable {
    id: racine

    property string titre: ""
    property var fenetre: null
    default property alias lignes: colonne.data

    contentWidth: width
    contentHeight: colonne.implicitHeight + 56
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: colonne

        x: 28
        y: 24
        width: racine.width - 56
        spacing: 18

        Text {
            textFormat: Text.PlainText
            text: racine.titre
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.tailleTexte + 9
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
    }

    // barre de défilement : sans elle, rien ne dit que la page continue (QtQuick.Controls coûterait de la RAM)
    Rectangle {
        id: ascenseur

        parent: racine      // fixe, hors du contenu qui défile
        visible: racine.visibleArea.heightRatio < 1
        x: racine.width - width - 4
        y: racine.visibleArea.yPosition * racine.height
        width: prise.containsMouse || prise.pressed ? 8 : 5
        height: racine.visibleArea.heightRatio * racine.height
        radius: width / 2
        color: Qt.alpha(Theme.texte, prise.pressed ? 0.6 : 0.35)

        MouseArea {
            id: prise
            property real depart: 0
            anchors.fill: parent
            anchors.leftMargin: -6
            hoverEnabled: true
            preventStealing: true
            onPressed: mouse => depart = mouse.y
            onPositionChanged: mouse => {
                if (pressed)
                    racine.contentY = Math.max(0, Math.min(racine.contentHeight - racine.height,
                        racine.contentY + (mouse.y - depart) * racine.contentHeight / racine.height));
            }
        }
    }
}
