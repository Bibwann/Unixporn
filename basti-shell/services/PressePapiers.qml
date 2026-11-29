pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Historique et persistance du presse-papiers Wayland (remplace Klipper quand plasmashell est arrêté).
Singleton {
    id: racine

    property var entrees: []
    readonly property string script: Quickshell.shellDir + "/bridge/presse-papiers.py"
    readonly property string fichierEtat: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state"))
        + "/basti-shell/presse-papiers.json"

    function copier(entree) {
        if (!entree || !entree.id)
            return;
        Quickshell.execDetached(["python3", script, "copier", String(entree.id)]);
    }

    function supprimer(id) {
        if (!id)
            return;
        Quickshell.execDetached(["python3", script, "supprimer", String(id)]);
    }

    function vider() {
        Quickshell.execDetached(["python3", script, "vider"]);
    }

    Process {
        id: demon
        command: ["python3", racine.script, "daemon"]
        running: true
        onExited: relance.restart()
    }

    Timer {
        id: relance
        interval: 2000
        onTriggered: demon.running = true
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
