import QtQuick
import qs.services

Item {
    id: racine

    property string icone: ""
    property color couleurIcone: Theme.texte
    property color couleurFond: "transparent"
    property int tailleIcone: 22
    property bool actif: true

    signal clique

    implicitWidth: 36
    implicitHeight: 36
    opacity: actif ? 1 : 0.38

    Rectangle {
        anchors.fill: parent
        radius: zone.containsMouse && racine.actif ? Theme.rayonMoyen : width / 2
        color: zone.containsMouse && racine.actif
            ? (racine.couleurFond.a > 0.01 ? Qt.lighter(racine.couleurFond, 1.14) : Theme.surfaceContainerHighest)
            : racine.couleurFond

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: racine.icone
        color: racine.couleurIcone
        font.family: Theme.policeIcones
        font.pixelSize: racine.tailleIcone
        scale: zone.pressed ? 0.88 : 1

        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        enabled: racine.actif
        cursorShape: Qt.PointingHandCursor
        onClicked: racine.clique()
    }
}
