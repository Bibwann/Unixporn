pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: racine

    property string panneau: ""

    function basculer(nom) {
        panneau = panneau === nom ? "" : nom;
    }

    function fermer() {
        panneau = "";
    }

    Connections {
        target: Kwin

        function onBasculer(nom) {
            racine.basculer(nom);
        }
    }

    IpcHandler {
        target: "panneaux"

        function basculer(nom: string): void {
            racine.basculer(nom);
        }
    }
}
