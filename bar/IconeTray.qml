import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.services

Item {
    id: racine

    required property SystemTrayItem item

    implicitWidth: visible ? 28 : 0
    implicitHeight: Theme.hauteurBarre
    visible: item.status !== Status.Passive

    Image {
        anchors.centerIn: parent
        width: 18
        height: 18
        sourceSize: Qt.size(36, 36)
        source: racine.item.icon
        opacity: zone.containsMouse ? 1 : 0.8
        scale: zone.pressed ? 0.85 : 1

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }
    }

    QsMenuAnchor {
        id: menu
        menu: racine.item.menu
        anchor.item: racine
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton && racine.item.hasMenu)
                menu.open();
            else if (mouse.button === Qt.LeftButton && !racine.item.onlyMenu)
                racine.item.activate();
            else if (racine.item.hasMenu)
                menu.open();
        }
    }
}
