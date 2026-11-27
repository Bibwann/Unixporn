import QtQuick
import qs.services

Item {
    id: racine

    property string icone: ""
    property color couleurIcone: Theme.texteSecondaire
    property int tailleIcone: 24
    readonly property alias survol: zone.containsMouse

    signal clique

    implicitWidth: 40
    implicitHeight: 40

    Rectangle {
        anchors.fill: parent
        radius: zone.containsMouse ? Theme.rayonMoyen : Theme.rayonPetit
        color: zone.containsMouse ? Theme.surfaceContainerHigh : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    Text {
        anchors.centerIn: parent
        text: racine.icone
        color: racine.couleurIcone
        font.family: Theme.policeIcones
        font.pixelSize: racine.tailleIcone
        scale: zone.pressed ? 0.88 : 1

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: racine.clique()
    }
}
