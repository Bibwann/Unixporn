import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.services

// Surveille la batterie en décharge et envoie une notification aux seuils bas et critique.
Scope {
    id: racine

    readonly property var batterie: UPower.displayDevice
    property bool basSignale: false
    property bool critiqueSignale: false

    function verifier() {
        if (!Parametres.valeur("energie.alertes") || !batterie || !batterie.ready || !batterie.isPresent)
            return;
        const pct = Math.round(batterie.percentage * 100);
        const bas = Parametres.valeur("energie.seuilBas") ?? 20;
        const critique = Parametres.valeur("energie.seuilCritique") ?? 8;

        if (batterie.state === UPowerDeviceState.Charging
                || batterie.state === UPowerDeviceState.FullyCharged
                || batterie.state === UPowerDeviceState.PendingCharge) {
            basSignale = false;
            critiqueSignale = false;
            return;
        }
        if (batterie.state !== UPowerDeviceState.Discharging)
            return;
        if (pct > bas + 3)
            basSignale = false;
        if (pct > critique + 3)
            critiqueSignale = false;

        if (pct <= critique && !critiqueSignale) {
            critiqueSignale = true;
            basSignale = true;
            Quickshell.execDetached([
                "notify-send", "-a", "Batterie", "-u", "critical", "-i", "battery-caution",
                "Batterie critique (" + pct + " %)",
                "Branche le chargeur maintenant pour éviter une extinction."
            ]);
        } else if (pct <= bas && !basSignale) {
            basSignale = true;
            Quickshell.execDetached([
                "notify-send", "-a", "Batterie", "-u", "normal", "-i", "battery-low",
                "Batterie faible (" + pct + " %)",
                "Pense à brancher le PC ou à passer en profil Économie."
            ]);
        }
    }

    Component.onCompleted: verifier()

    Connections {
        target: racine.batterie
        function onReadyChanged() { racine.verifier(); }
        function onPercentageChanged() { racine.verifier(); }
        function onStateChanged() { racine.verifier(); }
    }
}
