pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// État et commandes du matériel pour les paramètres rapides : réseau, Bluetooth, mode avion, économiseur,
// éclairage nocturne (KWin), luminosité (brightnessctl), son (PipeWire), batterie.
Singleton {
    id: racine

    // ——— Wi-Fi ———
    readonly property var appareilWifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool filaire: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property bool wifi: Networking.wifiEnabled
    readonly property string reseau: {
        if (!appareilWifi || !wifi)
            return "";
        return appareilWifi.networks.values.find(r => r.connected)?.name ?? "";
    }
    function basculerWifi() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // ——— Bluetooth ———
    readonly property var adaptateur: Bluetooth.defaultAdapter
    readonly property bool bluetooth: adaptateur?.enabled ?? false
    readonly property string appareilBt: adaptateur?.devices.values.find(d => d.connected)?.name ?? ""
    // sous un blocage rfkill, BlueZ refuse d'allumer l'adaptateur : le lever d'abord, puis insister le temps qu'il revienne
    function activerBluetooth(oui) {
        if (!adaptateur)
            return;
        if (oui)
            Quickshell.execDetached(["sh", "-c", "rfkill unblock bluetooth; for i in 1 2 3 4 5; do bluetoothctl power on && exit; sleep 0.4; done"]);
        else
            adaptateur.enabled = false;
    }
    function basculerBluetooth() {
        activerBluetooth(!bluetooth);
    }

    // ——— mode avion : Wi-Fi et Bluetooth coupés ensemble, remis comme ils étaient ———
    readonly property bool avion: !wifi && !bluetooth
    property var avantAvion: ({ "wifi": true, "bluetooth": true })
    function basculerAvion() {
        const sortie = avion;
        if (!sortie)
            avantAvion = { "wifi": wifi, "bluetooth": bluetooth };
        Networking.wifiEnabled = sortie && avantAvion.wifi;
        activerBluetooth(sortie && avantAvion.bluetooth);
    }

    // ——— économiseur d'énergie = profil « économie » ———
    readonly property bool economie: PowerProfiles.profile === PowerProfile.PowerSaver
    function basculerEconomie() {
        PowerProfiles.profile = economie ? PowerProfile.Balanced : PowerProfile.PowerSaver;
    }

    // ——— batterie ———
    readonly property var batterie: UPower.displayDevice
    readonly property bool aBatterie: batterie?.isLaptopBattery ?? false
    readonly property real charge: batterie?.percentage ?? 0
    readonly property bool enCharge: batterie?.state === UPowerDeviceState.Charging || batterie?.state === UPowerDeviceState.FullyCharged
    readonly property string glypheBatterie: String.fromCharCode((enCharge ? 0xEBAB : 0xEBA0) + Math.round(charge * 10))

    // ——— son ———
    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property real volume: sortie?.audio?.volume ?? 0
    readonly property bool muet: sortie?.audio?.muted ?? false
    readonly property string glypheSon: muet || volume === 0 ? "" : volume < 0.34 ? "" : volume < 0.67 ? "" : ""
    function regleVolume(v) {
        if (!sortie?.audio)
            return;
        sortie.audio.volume = Math.max(0, Math.min(1, v));
        if (sortie.audio.muted && v > 0)
            sortie.audio.muted = false;
    }
    function basculerMuet() {
        if (sortie?.audio)
            sortie.audio.muted = !sortie.audio.muted;
    }
    PwObjectTracker { objects: [racine.sortie].filter(o => o) }

    // ——— éclairage nocturne de KWin ———
    property bool nuit: false
    function basculerNuit() {
        nuit = !nuit;
        ecrireNuit.command = ["kwriteconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active", nuit ? "true" : "false"];
        ecrireNuit.running = true;
    }
    Process {
        id: lireNuit
        running: true
        command: ["kreadconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active"]
        stdout: StdioCollector { onStreamFinished: racine.nuit = text.trim() === "true" }
    }
    Process {
        id: ecrireNuit
        onExited: Quickshell.execDetached(["dbus-send", "--session", "--dest=org.kde.KWin", "--type=method_call", "/KWin", "org.kde.KWin.reconfigure"])
    }

    // ——— luminosité : une écriture à la fois, la dernière valeur demandée part dès que la précédente est finie ———
    property bool aLuminosite: false
    property real luminosite: 1
    property real luminositeEnvoyee: -1
    function regleLuminosite(v) {
        luminosite = Math.max(0.01, Math.min(1, v));
        envoyerLuminosite();
    }
    function envoyerLuminosite() {
        if (ecrireLum.running)
            return;
        luminositeEnvoyee = luminosite;
        ecrireLum.command = ["brightnessctl", "-c", "backlight", "set", Math.max(1, Math.round(luminosite * 100)) + "%"];
        ecrireLum.running = true;
    }
    function relire() {
        lireLum.running = true;
        lireNuit.running = true;
    }
    Process {
        id: lireLum
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const champs = text.trim().split(",");
                const lu = parseInt(champs[3]) / 100;
                if (champs.length >= 5 && isFinite(lu)) {   // NaN !== NaN relancerait l'écriture sans fin
                    racine.aLuminosite = true;
                    racine.luminosite = lu;
                }
            }
        }
    }
    Process {
        id: ecrireLum
        onExited: if (racine.luminositeEnvoyee !== racine.luminosite) racine.envoyerLuminosite()
    }

    // ——— Paramètres système de KDE, à la page voulue ———
    function ouvrirParametres(module) {
        Applis.executer(module ? ["systemsettings", module] : ["systemsettings"]);
    }
}
