pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Wi-Fi d'hôtel, de gare ou d'école : NetworkManager voit que le réseau intercepte le trafic (état « Portal »).
// Plasma ouvrait alors la page de connexion ; sans plasmashell, c'est ici.
Singleton {
    id: racine

    readonly property bool portail: Networking.connectivity === NetworkConnectivity.Portal
    property bool dejaOuvert: false

    onPortailChanged: {
        if (!portail) {
            dejaOuvert = false;
            return;
        }
        ouvrir();
    }

    function ouvrir() {
        if (dejaOuvert || procOuvrir.running)
            return;
        dejaOuvert = true;
        Quickshell.execDetached(["notify-send", "-a", "Réseau", "-i", "network-wireless-hotspot",
            "Connexion requise", "Ce réseau demande de s'identifier : la page de connexion s'ouvre."]);
        procOuvrir.running = true;
    }

    // l'adresse de test de NetworkManager : le portail la redirige vers sa page de connexion (HTTP, jamais HTTPS)
    Process {
        id: procOuvrir
        command: ["sh", "-c", "u=$(NetworkManager --print-config 2>/dev/null | sed -n 's/^uri=//p' | head -n 1);"
            + " exec xdg-open \"${u:-http://neverssl.com}\""]
    }
}
