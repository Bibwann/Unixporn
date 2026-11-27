import QtQuick
import qs.services

Item {
    id: racine

    property string icone: ""
    property real valeur: 0
    property bool grise: false
    readonly property alias deplace: zone.pressed

    // valeur montrée : celle du doigt pendant le glissement (aucune latence), celle du système sinon
    property real locale: 0
    readonly property real affichee: zone.pressed ? locale : valeur
    property bool enAttente: false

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
            width: Math.max(parent.height, parent.width * Math.min(1, Math.max(0, racine.affichee)))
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
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            function maj(x) {
                racine.locale = Math.min(1, Math.max(0, (x + piste.height) / piste.width));
                // envoi limité à ~30 Hz, la valeur affichée suit la souris sans attendre
                if (limite.running)
                    racine.enAttente = true;
                else
                    envoyer();
            }
            function envoyer() {
                racine.enAttente = false;
                racine.change(racine.locale);
                limite.restart();
            }
            onPressed: mouse => maj(mouse.x)
            onPositionChanged: mouse => maj(mouse.x)
            onReleased: {
                if (racine.enAttente)
                    envoyer();
            }
        }

        Timer {
            id: limite

            interval: 33
            onTriggered: {
                if (racine.enAttente)
                    zone.envoyer();
            }
        }

        // poignée : grossit pendant le glissement
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(piste.height, piste.width * Math.min(1, Math.max(0, racine.affichee))) - 12
            width: zone.pressed ? 6 : 4
            height: zone.pressed ? 30 : 20
            radius: width / 2
            color: racine.grise ? Theme.texteSecondaire : Theme.surPrimary
            opacity: zone.pressed || zone.containsMouse ? 0.9 : 0.55

            Behavior on width {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }
            Behavior on height {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }
            Behavior on opacity {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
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
