import QtQuick
import Quickshell
import qs.bar
import qs.modules.fond
import qs.modules.lanceur
import qs.modules.notifications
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

    Lanceur {}
    Tableau {}
    Reglages {}
    Personnaliser {}
    Bulles {}

    // Emplacements des modules futurs, pilotés par Etat.panneau :
    // lanceur, tableau, reglages, notifications (dossier modules/).
}
