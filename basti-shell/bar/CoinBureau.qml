import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Coin de l'écran qui montre le bureau (comme sous Windows) : un trait discret toujours visible, qui s'éclaire au survol.
PanelWindow {
    id: racine

    readonly property string choix: Parametres.valeur("barre.boutonBureau")
    readonly property bool droite: choix === "bas-droite"

    visible: choix !== "aucun"
    anchors {
        bottom: true
        left: !droite
        right: droite
    }
    implicitWidth: 16
    implicitHeight: 40
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "basti-coin-bureau"

    Rectangle {
        anchors.fill: parent
        topLeftRadius: racine.droite ? 8 : 0
        topRightRadius: racine.droite ? 0 : 8
        color: Theme.primary
        opacity: zone.pressed ? 0.9 : (zone.containsMouse ? 0.6 : 0)

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
    }

    // repère permanent : petit trait vertical, comme le séparateur du bouton bureau de Windows
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: racine.droite ? 3 : parent.width - 4
        width: 1
        height: 18
        color: Theme.outline
        opacity: zone.containsMouse ? 0 : 0.6
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Kwin.montrerBureau()
    }
}
