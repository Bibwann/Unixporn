import QtQuick
import Quickshell
import qs.services

// Appli épinglée du menu Démarrer : icône 32 px et nom sur deux lignes au plus.
Rectangle {
    id: tuile

    required property var entree
    signal lancee

    width: 96
    height: 84
    radius: Theme.rayonPetit
    color: zone.pressed ? Theme.appui : zone.containsMouse ? Theme.survol : "transparent"

    Image {
        id: icone
        anchors.horizontalCenter: parent.horizontalCenter
        y: 14
        width: 32
        height: 32
        sourceSize: Qt.size(64, 64)
        source: Quickshell.iconPath(tuile.entree?.icon ?? "", "application-x-executable")
        scale: zone.pressed ? 0.88 : 1
        Behavior on scale { NumberAnimation { duration: 100 } }
    }
    Text {
        anchors.top: icone.bottom
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 8
        horizontalAlignment: Text.AlignHCenter
        text: Noms.nom(tuile.entree)
        color: Theme.texte
        font.family: Theme.police
        font.pixelSize: 12
        elide: Text.ElideRight
        maximumLineCount: 1
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            Applis.lancer(tuile.entree);
            tuile.lancee();
        }
    }
}
