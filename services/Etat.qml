pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: racine

    property string panneau: ""
    property bool personnaliser: false

    function ouvrirPersonnaliser() {
        panneau = "";
        personnaliser = true;
    }

    function basculer(nom) {
        if (nom === "personnaliser") {
            personnaliser = !personnaliser;
            panneau = "";
            return;
        }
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

        function personnaliser(): void {
            racine.ouvrirPersonnaliser();
        }
    }
}
