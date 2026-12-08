import QtQuick
import qs.services

// Curseur WinUI 3 : piste de 4 px, partie remplie à l'accent, pouce rond (anneau gris, point d'accent qui grossit
// au survol et rétrécit à l'appui). Molette : pas de 2 %, comme Windows.
Item {
    id: c

    property real valeur: 0          // 0 à 1
    signal deplace(real v)

    implicitHeight: 32

    readonly property real course: width - 20

    function depuis(x) {
        return Math.max(0, Math.min(1, (x - 10) / course));
    }

    Rectangle {
        x: 10
        width: c.course
        height: 4
        radius: 2
        anchors.verticalCenter: parent.verticalCenter
        color: "#8bffffff"
    }
    Rectangle {
        x: 10
        width: c.course * c.valeur
        height: 4
        radius: 2
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.accentClair
    }

    Rectangle {
        id: pouce
        width: 20
        height: 20
        radius: 10
        x: c.course * c.valeur
        anchors.verticalCenter: parent.verticalCenter
        color: "#454545"
        border.color: "#23ffffff"

        Rectangle {
            anchors.centerIn: parent
            property real d: zone.pressed ? 10 : zone.containsMouse ? 14 : 12
            width: d
            height: d
            radius: d / 2
            color: Theme.accentClair
            Behavior on d { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onPressed: e => c.deplace(c.depuis(e.x))
        onPositionChanged: e => { if (pressed) c.deplace(c.depuis(e.x)); }
        onWheel: e => c.deplace(Math.max(0, Math.min(1, c.valeur + (e.angleDelta.y > 0 ? 0.02 : -0.02))))
    }
}
