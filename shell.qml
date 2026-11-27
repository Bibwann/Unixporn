import QtQuick
import Quickshell
import qs.bar
import qs.modules.lanceur
import qs.modules.tableau
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens

        Barre {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    Lanceur {}
    Tableau {}

    // Emplacements des modules futurs, pilotés par Etat.panneau :
    // lanceur, tableau, reglages, notifications (dossier modules/).
}
