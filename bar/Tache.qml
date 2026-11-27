import QtQuick
import Quickshell
import qs.services

Item {
    id: racine

    required property var fenetre
    readonly property bool active: fenetre.active

    implicitWidth: Theme.largeurBarre
    implicitHeight: 40

    function cheminIcone() {
        const entree = (fenetre.appli ? DesktopEntries.heuristicLookup(fenetre.appli) : null)
            ?? DesktopEntries.heuristicLookup(fenetre.classe.toLowerCase());
        const nom = entree?.icon || fenetre.classe.toLowerCase();
        return Quickshell.iconPath(nom, "application-x-executable");
    }

    Rectangle {
        anchors.centerIn: parent
        width: 36
        height: 36
        radius: zone.containsMouse ? Theme.rayonMoyen : Theme.rayonPetit
        color: zone.containsMouse ? Theme.surfaceContainerHigh : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: racine.active ? 22 : 6
        radius: 2
        topLeftRadius: 0
        bottomLeftRadius: 0
        color: Theme.primary
        opacity: racine.active ? 1 : 0

        Behavior on height {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }
        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }
    }

    Image {
        anchors.centerIn: parent
        width: 24
        height: 24
        sourceSize: Qt.size(48, 48)
        source: racine.cheminIcone()
        opacity: racine.fenetre.reduite ? 0.4 : 1
        scale: zone.pressed ? 0.88 : 1

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                Kwin.fermer(racine.fenetre.id);
            else if (racine.active)
                Kwin.reduire(racine.fenetre.id);
            else
                Kwin.activer(racine.fenetre.id);
        }
    }

    Bulle {
        cible: racine
        visible: zone.containsMouse
        texte: racine.fenetre.titre
    }
}
