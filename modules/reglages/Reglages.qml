import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.services
import qs.modules.notifications

PanelWindow {
    id: racine

    readonly property bool ouvert: Etat.panneau === "reglages"
    property real progression: ouvert ? 1 : 0
    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property var batterie: UPower.displayDevice
    readonly property bool aBatterie: batterie !== null && batterie.ready && batterie.isPresent
    readonly property var adaptateur: Bluetooth.defaultAdapter

    readonly property int hauteurBarre: Theme.hauteurBarre
    property real luminosite: 0
    property bool aLuminosite: false
    property bool modeNuit: false
    property real luminositeEnvoyee: -1

    Behavior on progression {
        NumberAnimation {
            duration: Theme.dureeLente
            easing.type: Theme.courbeEmphase.type
            easing.bezierCurve: Theme.courbeEmphase.bezierCurve
        }
    }

    visible: progression > 0.001
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    margins.top: hauteurBarre
    WlrLayershell.namespace: "basti-reglages"
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onOuvertChanged: {
        if (ouvert) {
            lireLuminosite.running = true;
            lireNuit.running = true;
        } else {
            for (let i = 0; i < puissance.children.length; i++)
                puissance.children[i].reinitialiser?.();
        }
    }

    PwObjectTracker {
        objects: racine.sortie ? [racine.sortie] : []
    }

    Process {
        id: lireLuminosite

        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const champs = text.trim().split(",");
                if (champs.length >= 5) {
                    racine.aLuminosite = true;
                    racine.luminosite = parseInt(champs[3]) / 100;
                }
            }
        }
    }

    Process {
        id: ecrireLuminosite

        onExited: {
            if (racine.luminositeEnvoyee !== racine.luminosite)
                racine.envoyerLuminosite();
        }
    }

    function envoyerLuminosite() {
        if (ecrireLuminosite.running)
            return;
        luminositeEnvoyee = luminosite;
        ecrireLuminosite.command = ["brightnessctl", "-c", "backlight", "set", Math.max(1, Math.round(luminosite * 100)) + "%"];
        ecrireLuminosite.running = true;
    }

    Process {
        id: lireNuit

        command: ["kreadconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active"]
        stdout: StdioCollector {
            onStreamFinished: racine.modeNuit = text.trim() === "true"
        }
    }

    Process {
        id: ecrireNuit
    }

    Process {
        id: recharger

        command: ["dbus-send", "--session", "--dest=org.kde.KWin", "--type=method_call", "/KWin", "org.kde.KWin.reconfigure"]
    }

    function definirNuit(actif) {
        modeNuit = actif;
        ecrireNuit.command = ["kwriteconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active", actif ? "true" : "false"];
        ecrireNuit.running = true;
    }

    Connections {
        target: ecrireNuit

        function onExited() {
            recharger.running = true;
        }
    }

    Process {
        id: lancer
    }

    function executer(commande) {
        Etat.fermer();
        lancer.command = commande;
        lancer.running = true;
    }

    readonly property var commandeDeconnexion: ["dbus-send", "--session", "--dest=org.kde.Shutdown", "--type=method_call", "/Shutdown", "org.kde.Shutdown.logout"]

    MouseArea {
        anchors.fill: parent
        onClicked: Etat.fermer()
    }

    Item {
        id: zone

        anchors.fill: parent
        focus: racine.ouvert
        Keys.onEscapePressed: Etat.fermer()

        Item {
            id: panneau

            readonly property int largeurPanneau: 340

            width: largeurPanneau
            height: contenu.implicitHeight + 2 * Theme.espaceGrand
            anchors.right: parent.right
            y: -height * (1 - racine.progression)
            opacity: racine.progression
            clip: true

            Rectangle {
                y: -Theme.rayonGrand
                width: parent.width
                height: parent.height + Theme.rayonGrand
                radius: Theme.rayonGrand
                color: Theme.surface
            }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                id: contenu

                x: Theme.espaceGrand
                y: Theme.espaceGrand
                width: panneau.largeurPanneau - 2 * Theme.espaceGrand
                spacing: Theme.espaceMoyen

                Curseur {
                    Layout.fillWidth: true
                    icone: racine.sortie?.audio?.muted ? "volume_off" : ((racine.sortie?.audio?.volume ?? 0) < 0.4 ? "volume_down" : "volume_up")
                    valeur: racine.sortie?.audio?.volume ?? 0
                    grise: racine.sortie?.audio?.muted ?? false
                    visible: racine.sortie !== null && racine.sortie.audio !== null
                    onChange: v => {
                        if (racine.sortie?.audio)
                            racine.sortie.audio.volume = v;
                    }
                    onBasculeIcone: {
                        if (racine.sortie?.audio)
                            racine.sortie.audio.muted = !racine.sortie.audio.muted;
                    }
                }

                Curseur {
                    Layout.fillWidth: true
                    visible: racine.aLuminosite
                    icone: "brightness_6"
                    valeur: racine.luminosite
                    onChange: v => {
                        racine.luminosite = v;
                        racine.envoyerLuminosite();
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: Theme.espaceMoyen
                    rowSpacing: Theme.espaceMoyen

                    Tuile {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: Networking.wifiEnabled ? "wifi" : "wifi_off"
                        etiquette: "Wi-Fi"
                        active: Networking.wifiEnabled
                        onClique: Networking.wifiEnabled = !Networking.wifiEnabled
                    }

                    Tuile {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: racine.adaptateur?.enabled ? "bluetooth" : "bluetooth_disabled"
                        etiquette: "Bluetooth"
                        active: racine.adaptateur?.enabled ?? false
                        disponible: racine.adaptateur !== null
                        onClique: racine.adaptateur.enabled = !racine.adaptateur.enabled
                    }

                    Tuile {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: Notifs.nePasDeranger ? "notifications_off" : "notifications"
                        etiquette: "Ne pas déranger"
                        active: Notifs.nePasDeranger
                        onClique: Notifs.nePasDeranger = !Notifs.nePasDeranger
                    }

                    Tuile {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: "nightlight"
                        etiquette: "Mode nuit"
                        active: racine.modeNuit
                        onClique: racine.definirNuit(!racine.modeNuit)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: racine.aBatterie
                    spacing: Theme.espaceMoyen

                    Text {
                        text: racine.batterie?.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_full"
                        color: Theme.texteSecondaire
                        font.family: Theme.policeIcones
                        font.pixelSize: 22
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Math.round((racine.batterie?.percentage ?? 0) * 100) + " %"
                        color: Theme.texte
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: 14
                    }
                }

                RowLayout {
                    id: puissance

                    Layout.fillWidth: true
                    spacing: Theme.espaceMoyen

                    BoutonPuissance {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: "lock"
                        onAction: racine.executer(["loginctl", "lock-session"])
                    }

                    BoutonPuissance {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: "logout"
                        confirmation: true
                        onAction: racine.executer(racine.commandeDeconnexion)
                    }

                    BoutonPuissance {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: "bedtime"
                        onAction: racine.executer(["systemctl", "suspend"])
                    }

                    BoutonPuissance {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: "restart_alt"
                        confirmation: true
                        onAction: racine.executer(["systemctl", "reboot"])
                    }

                    BoutonPuissance {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icone: "power_settings_new"
                        confirmation: true
                        onAction: racine.executer(["systemctl", "poweroff"])
                    }
                }
            }
        }
    }
}
