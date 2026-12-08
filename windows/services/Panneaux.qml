pragma Singleton

import QtQuick
import Quickshell

// Le panneau ouvert (un seul à la fois, comme sous Windows) : "" | "demarrer" | "rapides" | "notifications"
Singleton {
    property string ouvert: ""

    function basculer(nom) {
        ouvert = ouvert === nom ? "" : nom;
    }
    function fermer() {
        ouvert = "";
    }
}
