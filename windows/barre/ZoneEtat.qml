import QtQuick
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.services

// Groupe réseau, son et batterie : un seul bouton qui ouvre les paramètres rapides, comme sous Windows 11.
BoutonBarre {
    id: zone

    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property real volume: sortie?.audio?.volume ?? 0
    readonly property bool muet: sortie?.audio?.muted ?? false
    readonly property var batterie: UPower.displayDevice
    readonly property bool aBatterie: batterie?.isLaptopBattery ?? false
    readonly property real charge: batterie?.percentage ?? 0     // 0 à 1
    readonly property bool enCharge: batterie?.state === UPowerDeviceState.Charging || batterie?.state === UPowerDeviceState.FullyCharged

    largeur: rangee.implicitWidth + 22
    enfonce: Panneaux.ouvert === "rapides"
    onClic: Panneaux.basculer("rapides")

    PwObjectTracker { objects: [zone.sortie] }

    Row {
        id: rangee
        anchors.centerIn: parent
        spacing: 10

        Glyphe { code: ""; repli: "network-wireless-signal-excellent"; anchors.verticalCenter: parent.verticalCenter }
        Glyphe {
            anchors.verticalCenter: parent.verticalCenter
            code: zone.muet || zone.volume === 0 ? "" : zone.volume < 0.34 ? "" : zone.volume < 0.67 ? "" : ""
            repli: zone.muet ? "audio-volume-muted" : zone.volume < 0.34 ? "audio-volume-low" : zone.volume < 0.67 ? "audio-volume-medium" : "audio-volume-high"
        }
        Glyphe {
            visible: zone.aBatterie
            anchors.verticalCenter: parent.verticalCenter
            // Battery0…Battery10 (EBA0…EBAA), en charge : EBAB…EBB5
            code: String.fromCharCode((zone.enCharge ? 0xEBAB : 0xEBA0) + Math.round(zone.charge * 10))
            repli: "battery-" + String(Math.round(zone.charge * 10) * 10).padStart(3, "0") + (zone.enCharge ? "-charging" : "")
        }
    }
}
