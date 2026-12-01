import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.modules.notifications
import qs.services
import qs.bar as Elements      // `Bulle` seul désigne aussi la bulle de notification

// Pilule d'état système dans la barre (réseau, son, batterie) : ouvre le panneau Réglages.
Item {
    id: racine

    property var menu
    // de combien la zone cliquable dépasse la pilule, pour atteindre le bord de l'écran
    property real debordDroite: 0
    property real debordVertical: 0
    readonly property bool actif: Etat.panneau === "reglages"
    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property var batterie: UPower.displayDevice
    readonly property bool aBatterie: batterie !== null && batterie.ready && batterie.isPresent
    readonly property int pctBatterie: Math.round((batterie?.percentage ?? 0) * 100)
    readonly property bool batterieBasse: aBatterie && pctBatterie <= Parametres.valeur("energie.seuilBas") && batterie?.state !== UPowerDeviceState.Charging

    readonly property string iconeReseau: {
        const devs = Networking.devices.values;
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wired && devs[i].connected)
                return "lan";
        }
        if (!Networking.wifiEnabled)
            return "wifi_off";
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wifi && devs[i].connected)
                return "wifi";
        }
        return "wifi_find";
    }

    readonly property string iconeSon: {
        if (!sortie?.audio || sortie.audio.muted || sortie.audio.volume < 0.01)
            return "volume_off";
        return sortie.audio.volume < 0.4 ? "volume_down" : "volume_up";
    }

    readonly property string iconeBatterie: {
        if (!aBatterie)
            return "";
        if (batterie.state === UPowerDeviceState.Charging)
            return "battery_charging_full";
        if (pctBatterie >= 90) return "battery_full";
        if (pctBatterie >= 65) return "battery_5_bar";
        if (pctBatterie >= 40) return "battery_3_bar";
        if (pctBatterie >= 20) return "battery_2_bar";
        return "battery_1_bar";
    }

    PwObjectTracker {
        objects: racine.sortie ? [racine.sortie] : []
    }

    implicitWidth: rangee.implicitWidth + 18
    implicitHeight: 30

    // molette sur la pilule : volume, un cran = 5 %
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const audio = racine.sortie?.audio;
            if (audio)
                audio.volume = Math.max(0, Math.min(1, audio.volume + event.angleDelta.y / 120 * 0.05));
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: racine.actif ? Theme.primaryContainer : (zone.containsMouse ? Theme.surfaceContainerHigh : Qt.alpha(Theme.surfaceContainerHigh, 0.55))
        scale: zone.pressed ? 0.96 : 1

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
        }

        Row {
            id: rangee

            anchors.centerIn: parent
            spacing: 7

            // micro, caméra, partage d'écran : visibles seulement pendant qu'une appli s'en sert
            Repeater {
                model: [
                    { "icone": "mic", "montre": Confidentialite.micro.length > 0 },
                    { "icone": "videocam", "montre": Confidentialite.cameraConfirmee },
                    { "icone": "screen_share", "montre": Confidentialite.ecran.length > 0 }
                ]

                Rectangle {
                    required property var modelData
                    visible: modelData.montre
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    radius: 11
                    color: Theme.error

                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: parent.modelData.icone
                        color: Theme.surface
                        font.family: Theme.policeIcones
                        font.pixelSize: Theme.px(14)
                    }
                }
            }

            Text {
                visible: Notifs.nePasDeranger
                anchors.verticalCenter: parent.verticalCenter
                text: "notifications_off"
                color: racine.actif ? Theme.surPrimaryContainer : Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(16)
            }

            Rectangle {
                visible: !Notifs.nePasDeranger && Notifs.nonLues > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 6
                height: 6
                radius: 3
                color: racine.actif ? Theme.surPrimaryContainer : Theme.primary
            }

            Text {
                visible: Parametres.valeur("barre.indReseau")
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: racine.iconeReseau
                color: racine.actif ? Theme.surPrimaryContainer : Theme.texte
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(17)
            }

            Text {
                visible: Parametres.valeur("barre.indSon")
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: racine.iconeSon
                color: racine.actif ? Theme.surPrimaryContainer : (racine.sortie?.audio?.muted ? Theme.texteSecondaire : Theme.texte)
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(17)
            }

            Row {
                visible: racine.aBatterie && Parametres.valeur("barre.indBatterie")
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: racine.iconeBatterie
                    color: racine.batterieBasse ? Theme.error : (racine.actif ? Theme.surPrimaryContainer : Theme.texte)
                    font.family: Theme.policeIcones
                    font.pixelSize: Theme.px(17)
                }

                Text {
                    visible: Parametres.valeur("barre.indPctBatterie")
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: racine.pctBatterie + "%"
                    color: racine.batterieBasse ? Theme.error : (racine.actif ? Theme.surPrimaryContainer : Theme.texte)
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(11)
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }
            }

            Text {
                visible: !Parametres.valeur("barre.indReseau") && !Parametres.valeur("barre.indSon") && !(racine.aBatterie && Parametres.valeur("barre.indBatterie"))
                anchors.verticalCenter: parent.verticalCenter
                text: "tune"
                color: racine.actif ? Theme.surPrimaryContainer : Theme.texte
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(17)
            }
        }

        Elements.Bulle {
            cible: racine
            readonly property string qui: [
                Confidentialite.micro.length > 0 ? "Micro : " + Confidentialite.micro.join(", ") : "",
                Confidentialite.cameraConfirmee ? "Caméra en cours d'utilisation" : "",
                Confidentialite.ecran.length > 0 ? "Écran partagé : " + Confidentialite.ecran.join(", ") : ""
            ].filter(l => l !== "").join(" · ")
            visible: zone.containsMouse && qui !== ""
            texte: qui
        }

        MouseArea {
            id: zone

            anchors.fill: parent
            anchors.rightMargin: -racine.debordDroite
            anchors.topMargin: -racine.debordVertical
            anchors.bottomMargin: -racine.debordVertical
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.LeftButton) {
                    Etat.basculer("reglages");
                    return;
                }
                if (!racine.menu)
                    return;
                racine.menu.ouvrir(racine, [
                    { "icone": "wifi", "texte": "Paramètres réseau", "action": () => Etat.lancerAppli(["systemsettings", "kcm_networkmanagement"]) },
                    { "icone": "volume_up", "texte": "Paramètres audio", "action": () => Etat.lancerAppli(["systemsettings", "kcm_pulseaudio"]) },
                    { "icone": "bluetooth", "texte": "Paramètres Bluetooth", "action": () => Etat.lancerAppli(["systemsettings", "kcm_bluetooth"]) },
                    { "icone": "battery_full", "texte": "Gestion de l'énergie", "action": () => Etat.lancerAppli(["systemsettings", "kcm_powerdevilprofilesconfig"]) },
                    { "sep": true },
                    { "icone": "palette", "texte": "Personnaliser…", "action": () => Etat.ouvrirPersonnaliser() }
                ], 0, racine.height + 6);
            }
        }
    }
}
