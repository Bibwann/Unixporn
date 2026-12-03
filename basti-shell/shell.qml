import QtQuick
import Quickshell
import qs.bar
import qs.modules.bulles
import qs.modules.capture
import qs.modules.fond
import qs.modules.lancement
import qs.modules.lanceur
import qs.modules.notifications
import qs.modules.osd
import qs.modules.panneau
import qs.modules.personnaliser
import qs.modules.pressepapiers
import qs.modules.reglages
import qs.modules.tableau
import qs.services

ShellRoot {
    Component.onCompleted: {
        // Libère KSplash une fois l'arbre QML du shell chargé
        Quickshell.execDetached([
            "dbus-send", "--session", "--dest=org.kde.KSplash",
            "--type=method_call", "/KSplash", "org.kde.KSplash.setStage", "string:desktop"
        ]);
        // Active le démon presse-papiers dès le démarrage
        void PressePapiers.entrees;
        // page de connexion des réseaux à portail captif
        void PortailCaptif.portail;
    }

    Connections {
        target: Kwin
        function onDisqueInsere(d) {
            if (!d)
                return;
            Quickshell.execDetached([
                "notify-send", "-a", "Périphériques", "-i", "drive-removable-media-usb",
                "Volume connecté : " + (d.nom || "Clé USB"),
                d.monte ? ("Monté sur " + d.monte) : "Ouvre-le depuis Dolphin pour le monter."
            ]);
        }
    }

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

    // Panneaux chargés à la demande et libérés après fermeture pour limiter la RAM au repos
    ChargeurPanneau {
        nom: "lanceur"
        panneau: Component { Lanceur {} }
    }
    ChargeurPanneau {
        nom: "tableau"
        panneau: Component { Tableau {} }
    }
    ChargeurPanneau {
        nom: "reglages"
        panneau: Component { Reglages {} }
    }
    ChargeurPanneau {
        nom: "pressepapiers"
        panneau: Component { PanneauPressePapiers {} }
    }
    ChargeurPanneau {
        nom: "capture"
        panneau: Component { Capture {} }
    }

    LazyLoader {
        active: Etat.personnaliser
        Personnaliser {}
    }

    LazyLoader {
        active: Flottants.bulles.length > 0
        Grappe {}
    }

    LazyLoader {
        active: Etat.iconeLancee !== ""
        Lancement {}
    }

    Bulles {}
    Osd {}
    AlertesBatterie {}
}
