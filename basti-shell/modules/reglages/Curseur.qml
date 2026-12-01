import QtQuick
import qs.modules.bulles
import qs.services

Item {
    id: racine

    property string bulle: ""       // type de bulle que cet élément peut devenir

    property string icone: ""
    property real valeur: 0
    property bool grise: false
    property bool aMenu: false
    property bool ouvert: false
    property string iconeMenu: "chevron_right"
    readonly property alias deplace: zone.pressed

    // valeur montrée : celle du curseur pendant le glissement, celle du système sinon
    property real locale: 0
    readonly property real affichee: zone.pressed ? locale : valeur
    property bool enAttente: false

    signal change(real v)
    signal basculeIcone
    signal menu
    signal clicDroit

    implicitHeight: 44

    Row {
        anchors.fill: parent
        spacing: racine.aMenu ? Theme.espacePetit : 0

        Item {
            id: blocPiste

            width: parent.width - (racine.aMenu ? 36 + Theme.espacePetit : 0)
            height: parent.height

            Rectangle {
                id: piste

                anchors.fill: parent
                radius: height / 2
                color: Theme.surfaceContainerHigh
                clip: true

                // où s'arrête le remplissage : à zéro, le rond de l'icône ; pendant un glisser, sous la souris
                readonly property real bord: height + (width - height) * Math.min(1, Math.max(0, racine.affichee))

                Rectangle {
                    id: remplissage

                    height: parent.height
                    width: piste.bord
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

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    // un cran de molette (120) vaut 5 %
                    onWheel: event => {
                        const v = Math.max(0, Math.min(1, racine.valeur + event.angleDelta.y / 120 * 0.05));
                        racine.change(v);
                    }
                }

                MouseArea {
                    id: zone

                    anchors.fill: parent
                    anchors.leftMargin: piste.height
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor

                    function maj(x) {
                        const utile = Math.max(1, piste.width - piste.height);
                        racine.locale = Math.min(1, Math.max(0, x / utile));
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

                    onPressed: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            racine.clicDroit();
                            return;
                        }
                        maj(mouse.x);
                    }
                    onPositionChanged: mouse => {
                        if (pressed && (mouse.buttons & Qt.LeftButton))
                            maj(mouse.x);
                    }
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

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: piste.bord - 12
                    width: zone.pressed ? 6 : 4
                    height: zone.pressed ? 28 : 18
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

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    textFormat: Text.PlainText
                    text: Math.round(Math.min(1, Math.max(0, racine.affichee)) * 100) + " %"
                    color: (remplissage.width > piste.width - 42 && !racine.grise) ? Theme.surPrimary : Theme.texteSecondaire
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(11)
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                    opacity: zone.pressed || zone.containsMouse ? 1 : 0.75

                    Behavior on color {
                        ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                    }
                }
            }

            Item {
                id: boutonIcone

                width: parent.height
                height: parent.height

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: racine.icone
                    color: racine.grise ? Theme.texteSecondaire : Theme.surPrimary
                    font.family: Theme.policeIcones
                    font.pixelSize: Theme.px(22)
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
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            racine.clicDroit();
                        else
                            racine.basculeIcone();
                    }
                }
            }
        }

        Rectangle {
            visible: racine.aMenu
            width: 36
            height: parent.height
            radius: racine.ouvert ? Theme.rayonMoyen : width / 2
            color: racine.ouvert ? Theme.primaryContainer : (zoneMenu.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
            scale: zoneMenu.pressed ? 0.92 : 1

            Behavior on color {
                ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
            Behavior on radius {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
            }

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: racine.iconeMenu
                color: racine.ouvert ? Theme.surPrimaryContainer : Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(20)
                rotation: racine.iconeMenu === "chevron_right" && racine.ouvert ? 90 : 0

                Behavior on rotation {
                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
                }
                Behavior on color {
                    ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                }
            }

            MouseArea {
                id: zoneMenu

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton)
                        racine.clicDroit();
                    else
                        racine.menu();
                }
            }
        }
    }

    PastilleBulle { type: racine.bulle }
}
