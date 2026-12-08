import QtQuick
import qs.services

// Interrupteur WinUI 3 avec son libellé à gauche (« Activé » / « Désactivé »), comme dans Paramètres.
Row {
    id: i

    property bool actif: false
    signal basculer

    spacing: 12
    layoutDirection: Qt.RightToLeft

    Item {
        width: 40; height: 20
        anchors.verticalCenter: parent.verticalCenter
        Rectangle {
            anchors.fill: parent
            radius: 10
            color: i.actif ? (zone.containsMouse ? Qt.darker(Theme.accentClair, 1.1) : Theme.accentClair) : zone.containsMouse ? "#0fffffff" : "transparent"
            border.color: i.actif ? "transparent" : "#9effffff"
            Rectangle {
                property real d: zone.containsMouse ? 14 : 12
                width: zone.pressed ? 17 : d
                height: d
                radius: d / 2
                anchors.verticalCenter: parent.verticalCenter
                x: i.actif ? parent.width - width - 4 : 4
                color: i.actif ? "#e6000000" : "#cdffffff"
                Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Behavior on d { NumberAnimation { duration: 100 } }
                Behavior on width { NumberAnimation { duration: 100 } }
            }
        }
        MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: i.basculer() }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: i.actif ? "Activé" : "Désactivé"
        color: Theme.texte
        font.family: Theme.police
        font.pixelSize: 14
    }
}
