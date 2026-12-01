pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Mesures de la batterie lues dans sysfs : UPower ne les rafraîchit que par à-coups.
// La lecture ne tourne que pendant que `actif` est vrai.
Singleton {
    id: racine

    property bool actif: false

    // souris, clavier, casque… : tout ce qui n'est pas l'ordinateur et annonce sa charge
    readonly property var iconesPeripherique: ({
        [UPowerDeviceType.Mouse]: "mouse", [UPowerDeviceType.Keyboard]: "keyboard", [UPowerDeviceType.Headset]: "headset_mic",
        [UPowerDeviceType.Headphones]: "headphones", [UPowerDeviceType.GamingInput]: "sports_esports",
        [UPowerDeviceType.Touchpad]: "touchpad_mouse", [UPowerDeviceType.Pen]: "stylus"
    })
    readonly property var peripheriques: UPower.devices.values.filter(d => d.ready && d.isPresent && iconesPeripherique[d.type] !== undefined)

    readonly property var upower: UPower.displayDevice
    readonly property var interne: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
    readonly property string dossier: interne?.nativePath ? "/sys/class/power_supply/" + interne.nativePath : ""
    readonly property bool enCharge: upower?.state === UPowerDeviceState.Charging
    readonly property bool surBatterie: upower?.state === UPowerDeviceState.Discharging

    property real puissance: 0          // W, dernière mesure
    property real puissanceLissee: 0    // W, moyenne exponentielle pour l'autonomie
    property int seuilCharge: 100       // % où le firmware arrête la charge

    readonly property real autonomieS: surBatterie && puissanceLissee > 0.5 ? (upower?.energy ?? 0) / puissanceLissee * 3600 : 0
    readonly property real finChargeS: enCharge && puissanceLissee > 0.5
        ? Math.max(0, (upower?.energyCapacity ?? 0) * seuilCharge / 100 - (upower?.energy ?? 0)) / puissanceLissee * 3600 : 0

    // Branchement ou changement de profil : l'ancienne moyenne ne vaut plus rien.
    function repartir() {
        puissanceLissee = 0;
        if (actif)
            lire();
    }

    function lire() {
        uevent.reload();
        seuil.reload();
    }

    onActifChanged: if (actif) repartir()
    onEnChargeChanged: repartir()
    onSurBatterieChanged: repartir()

    Connections {
        target: PowerProfiles
        function onProfileChanged() { racine.repartir(); }
    }

    FileView {
        id: uevent
        path: racine.actif && racine.dossier ? racine.dossier + "/uevent" : ""
        onLoaded: {
            const v = {};
            for (const ligne of text().split("\n")) {
                const [cle, valeur] = ligne.split("=");
                v[cle] = Math.abs(Number(valeur));
            }
            // µW directement, sinon µA × µV, selon le firmware
            const w = v.POWER_SUPPLY_POWER_NOW >= 0 ? v.POWER_SUPPLY_POWER_NOW / 1e6
                : v.POWER_SUPPLY_CURRENT_NOW * v.POWER_SUPPLY_VOLTAGE_NOW / 1e12;
            if (!(w >= 0))
                return;
            racine.puissance = w;
            racine.puissanceLissee = racine.puissanceLissee > 0 ? racine.puissanceLissee * 0.7 + w * 0.3 : w;
        }
    }

    FileView {
        id: seuil
        path: racine.actif && racine.dossier ? racine.dossier + "/charge_control_end_threshold" : ""
        printErrors: false
        onLoaded: racine.seuilCharge = parseInt(text()) || 100
    }

    Timer {
        interval: 1000
        repeat: true
        running: racine.actif
        triggeredOnStart: true
        onTriggered: racine.lire()
    }
}
