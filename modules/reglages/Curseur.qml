import QtQuick
import qs.services

Item {
    id: racine

    property string icone: ""
    property real valeur: 0
    property bool grise: false
    readonly property alias deplace: zone.pressed

    signal change(real v)
    signal basculeIcone

    implicitHeight: 44

    Rectangle {
        id: piste

        anchors.fill: parent
        radius: height / 2
        color: Theme.surfaceContainerHigh
        clip: true

        Rectangle {
            id: remplissage

            height: parent.height
            width: Math.max(parent.height, parent.width * Math.min(1, Math.max(0, racine.valeur)))
            radius: height / 2
            color: racine.grise ? Theme.outlineVariant : Theme.primary

            Behavior on width {
                enabled: !zone.pressed
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
            }
            Behavior on color {
                ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
        }

        MouseArea {
            id: zone

            anchors.fill: parent
            anchors.leftMargin: piste.height
            cursorShape: Qt.PointingHandCursor
            function maj(x) {
                racine.change(Math.min(1, Math.max(0, (x + piste.height) / piste.width)));
            }
            onPressed: mouse => maj(mouse.x)
            onPositionChanged: mouse => maj(mouse.x)
        }
    }

    Item {
        id: boutonIcone

        width: parent.height
        height: parent.height

        Text {
            anchors.centerIn: parent
            text: racine.icone
            color: racine.grise ? Theme.texteSecondaire : Theme.surPrimary
            font.family: Theme.policeIcones
            font.pixelSize: 22
            scale: zoneIcone.pressed ? 0.85 : 1

            Behavior on color {
                ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
            Behavior on scale {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
            }
        }

        MouseArea {
            id: zoneIcone

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: racine.basculeIcone()
        }
    }
}
