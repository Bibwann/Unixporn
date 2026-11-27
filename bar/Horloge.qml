import QtQuick
import Quickshell
import qs.services

Item {
    id: racine

    implicitWidth: libelle.implicitWidth + 2 * Theme.espaceGrand
    implicitHeight: Theme.hauteurBarre

    signal clique

    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: 32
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
        id: libelle
        anchors.centerIn: parent
        text: Qt.locale("fr_FR").toString(horloge.date, "ddd d MMM") + "   " + Qt.formatDateTime(horloge.date, "HH:mm")
        color: Theme.texte
        font.family: Theme.policeTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
        font.pixelSize: 14
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: racine.clique()
    }
}
