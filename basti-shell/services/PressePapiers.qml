pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Historique et persistance du presse-papiers Wayland (remplace Klipper quand plasmashell est arrêté).
Singleton {
    id: racine

    property var entrees: []
    readonly property string programme: Quickshell.shellDir + "/bridge/presse-rs/target/release/basti-presse"
    readonly property int expiration: Parametres.valeur("pressepapiers.expirationHeures")
    readonly property string fichierEtat: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state"))
        + "/basti-shell/presse-papiers.json"

    function copier(entree) {
        if (!entree || !entree.id)
            return;
        Quickshell.execDetached([programme, "copier", String(entree.id)]);
    }

    function supprimer(id) {
        if (!id)
            return;
        Quickshell.execDetached([programme, "supprimer", String(id)]);
    }

    function vider() {
        Quickshell.execDetached([programme, "vider"]);
    }

    function purger() {
        Quickshell.execDetached([programme, "purger", String(expiration)]);
    }

    // la durée est un argument du surveillant : le relancer pour qu'il la reçoive
    // relance posée ici aussi : un processus coupé avant d'avoir démarré ne signale pas sa sortie
    onExpirationChanged: {
        demon.running = false;
        relance.restart();
    }

    Process {
        id: demon
        command: [racine.programme, "daemon", String(racine.expiration)]
        running: true
        onExited: relance.restart()
    }

    Timer {
        id: relance
        interval: 2000
        onTriggered: demon.running = true
    }

    // sans nouvelle copie, rien d'autre ne retire les entrées expirées
    Timer {
        interval: 15 * 60 * 1000
        repeat: true
        running: racine.expiration > 0
        onTriggered: racine.purger()
    }

    FileView {
        id: lecture
        path: racine.fichierEtat
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text() || "[]");
                racine.entrees = Array.isArray(d) ? d : [];
            } catch (e) {}
        }
    }
}
