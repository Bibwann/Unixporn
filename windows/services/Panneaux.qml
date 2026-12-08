pragma Singleton

import QtQuick
import Quickshell

// Le panneau ouvert (un seul à la fois, comme sous Windows) : "" | "demarrer" | "rapides" | "notifications"
Singleton {
    property string ouvert: ""
    property bool parametres: false     // fenêtre Paramètres > Barre des tâches

    signal menuWinX                     // Win+X : la barre ouvre le menu au-dessus de Démarrer

    function basculer(nom) {
        ouvert = ouvert === nom ? "" : nom;
    }
    function fermer() {
        ouvert = "";
    }
}
