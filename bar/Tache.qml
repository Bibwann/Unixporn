import QtQuick
import Quickshell
import qs.services

Item {
    id: racine

    required property var fenetre
    readonly property bool active: fenetre.active

    implicitWidth: 40
    implicitHeight: Theme.hauteurBarre

    function cheminIcone() {
        const entree = (fenetre.appli ? DesktopEntries.heuristicLookup(fenetre.appli) : null)
            ?? DesktopEntries.heuristicLookup(fenetre.classe.toLowerCase());
        const nom = entree?.icon || fenetre.classe.toLowerCase();
        return Quickshell.iconPath(nom, "application-x-executable");
    }

    Rectangle {
        anchors.centerIn: parent
        width: 34
        height: 34
        radius: zone.containsMouse ? Theme.rayonMoyen : Theme.rayonPetit
        color: zone.containsMouse ? Theme.surfaceContainerHigh : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        height: 3
        width: racine.active ? 18 : 6
        radius: 2
        bottomLeftRadius: 0
        bottomRightRadius: 0
        color: Theme.primary
        opacity: racine.active ? 1 : 0

        Behavior on width {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }
        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }
    }

    Image {
        anchors.centerIn: parent
        width: 22
        height: 22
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
