import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Coin de l'écran qui montre le bureau : invisible, s'éclaire au survol.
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
    implicitWidth: 12
    implicitHeight: 12
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "basti-coin-bureau"

    Rectangle {
        anchors.fill: parent
        topLeftRadius: racine.droite ? 6 : 0
        topRightRadius: racine.droite ? 0 : 6
        color: Theme.primary
        opacity: zone.pressed ? 0.95 : (zone.containsMouse ? 0.75 : 0)

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Kwin.montrerBureau()
    }
}
