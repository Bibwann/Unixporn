import QtQuick
import Quickshell.Services.UPower
import qs.services

// Batterie, autonomie et profil d'alimentation à portée d'un clic.
Item {
    id: racine

    readonly property var batterie: UPower.displayDevice
    readonly property int reste: batterie?.state === UPowerDeviceState.Charging ? batterie.timeToFull : batterie?.timeToEmpty ?? 0
    readonly property string detail: {
        const duree = reste > 0 ? Math.floor(reste / 3600) + " h " + String(Math.floor(reste / 60) % 60).padStart(2, "0") : "";
        if (batterie?.state === UPowerDeviceState.Charging)
            return duree ? "plein dans " + duree : "en charge";
        if (batterie?.state === UPowerDeviceState.Discharging)
            return duree ? "encore " + duree : "sur batterie";
        return "sur secteur";
    }
    readonly property var profils: [
        { "id": PowerProfile.PowerSaver, "icone": "eco", "nom": "Économie" },
        { "id": PowerProfile.Balanced, "icone": "balance", "nom": "Équilibré" },
        { "id": PowerProfile.Performance, "icone": "bolt", "nom": "Performances" }
    ]

    Column {
        anchors.centerIn: parent
        width: parent.width * 0.76
        spacing: racine.height * 0.02

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: Math.round((racine.batterie?.percentage ?? 0) * 100) + " %"
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Math.round(racine.width * 0.19)
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: racine.detail
            elide: Text.ElideRight
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Math.max(10, Math.round(racine.width * 0.085))
            renderType: Text.NativeRendering
        }
        Item {
            width: 1
            height: racine.height * 0.03
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: racine.width * 0.045

            Repeater {
                model: racine.profils

                BoutonBulle {
                    required property var modelData
                    width: racine.width * 0.21
                    icone: modelData.icone
                    plein: PowerProfiles.profile === modelData.id
                    actif: modelData.id !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                    onClique: PowerProfiles.profile = modelData.id
                }
            }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: racine.profils.find(p => p.id === PowerProfiles.profile)?.nom ?? ""
            color: Theme.primary
            font.family: Theme.policeTexte
            font.pixelSize: Math.max(10, Math.round(racine.width * 0.08))
            renderType: Text.NativeRendering
        }
    }
}
