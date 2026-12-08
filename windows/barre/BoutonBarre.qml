import QtQuick
import qs.services

// Bouton de la barre des tâches : fond discret au survol, plus marqué quand son panneau est ouvert.
Item {
    id: b

    property real largeur: 44
    property bool enfonce: false
    readonly property alias appuye: zone.pressed
    readonly property alias survole: zone.containsMouse
    default property alias contenu: fond.data

    signal clic
    signal clicDroit

    width: largeur
    height: 40
    anchors.verticalCenter: parent?.verticalCenter

    Rectangle {
        id: fond
        anchors.fill: parent
        radius: Theme.rayonPetit
        color: zone.pressed ? Theme.appui : (zone.containsMouse || b.enfonce) ? Theme.survol : "transparent"
        border.color: (zone.containsMouse || b.enfonce) ? "#0affffff" : "transparent"
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? b.clicDroit() : b.clic()
    }
}
