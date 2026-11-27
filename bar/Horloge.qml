import QtQuick
import Quickshell
import qs.services

Item {
    id: racine

    implicitWidth: Theme.largeurBarre
    implicitHeight: 52

    signal clique

    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.centerIn: parent
        width: 40
        height: 46
        radius: zone.containsMouse ? Theme.rayonMoyen : Theme.rayonPetit
        color: zone.containsMouse ? Theme.surfaceContainerHigh : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    Text {
        anchors.centerIn: parent
        horizontalAlignment: Text.AlignHCenter
        text: Qt.formatDateTime(horloge.date, "HH\nmm")
        color: Theme.texte
        font.family: Theme.policeTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
        font.pixelSize: 17
        lineHeight: 0.95
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: racine.clique()
    }
}
