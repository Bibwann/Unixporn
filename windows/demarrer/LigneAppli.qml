import QtQuick
import Quickshell
import qs.services

// Ligne d'appli (toutes les applis, résultats de recherche) : icône 24 px et nom.
Rectangle {
    id: ligne

    property var entree: null
    property bool enAvant: false
    signal lancee

    width: ListView.view ? ListView.view.width : parent.width
    height: 40
    radius: Theme.rayonPetit
    color: zone.pressed ? Theme.appui : (zone.containsMouse || enAvant) ? Theme.survol : "transparent"

    Image {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24; height: 24
        sourceSize: Qt.size(48, 48)
        source: Quickshell.iconPath(ligne.entree?.icon ?? "", "application-x-executable")
    }
    Column {
        x: 48
        anchors.verticalCenter: parent.verticalCenter
        Text { text: Noms.nom(ligne.entree); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
        Text { visible: ligne.enAvant; text: "Application"; color: Theme.texteSecondaire; font.family: Theme.police; font.pixelSize: 12 }
    }
    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            Applis.lancer(ligne.entree);
            ligne.lancee();
        }
    }
}
