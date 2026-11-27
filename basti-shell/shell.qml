import QtQuick
import Quickshell
import qs.bar
import qs.modules.fond
import qs.modules.lanceur
import qs.modules.notifications
import qs.modules.osd
import qs.modules.personnaliser
import qs.modules.reglages
import qs.modules.tableau
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens

        Fond {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        Barre {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    // Panneaux chargés à la demande (LazyLoader) et libérés après fermeture pour limiter la RAM au repos
    LazyLoader {
        id: chargeurLanceur
        property bool garder: false
        active: Etat.panneau === "lanceur" || garder
        Connections {
            target: Etat
            function onPanneauChanged() {
                if (Etat.panneau === "lanceur") {
                    timerLanceur.stop();
                    chargeurLanceur.garder = true;
                } else if (chargeurLanceur.garder) {
                    timerLanceur.restart();
                }
            }
        }
        Timer {
            id: timerLanceur
            interval: 1500
            onTriggered: chargeurLanceur.garder = false
        }
        Lanceur {}
    }

    LazyLoader {
        id: chargeurTableau
        property bool garder: false
        active: Etat.panneau === "tableau" || garder
        Connections {
            target: Etat
            function onPanneauChanged() {
                if (Etat.panneau === "tableau") {
                    timerTableau.stop();
                    chargeurTableau.garder = true;
                } else if (chargeurTableau.garder) {
                    timerTableau.restart();
                }
            }
        }
        Timer {
            id: timerTableau
            interval: 1500
            onTriggered: chargeurTableau.garder = false
        }
        Tableau {}
    }

    LazyLoader {
        id: chargeurReglages
        property bool garder: false
        active: Etat.panneau === "reglages" || garder
        Connections {
            target: Etat
            function onPanneauChanged() {
                if (Etat.panneau === "reglages") {
                    timerReglages.stop();
                    chargeurReglages.garder = true;
                } else if (chargeurReglages.garder) {
                    timerReglages.restart();
                }
            }
        }
        Timer {
            id: timerReglages
            interval: 1500
            onTriggered: chargeurReglages.garder = false
        }
        Reglages {}
    }

    LazyLoader {
        active: Etat.personnaliser
        Personnaliser {}
    }

    Bulles {}
    Osd {}
    AlertesBatterie {}
}
