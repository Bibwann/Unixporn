import QtQuick
import Quickshell
import qs.services

PanelWindow {
    id: racine

    anchors {
        top: true
        bottom: true
        left: true
    }
    implicitWidth: Theme.largeurBarre
    exclusiveZone: Theme.largeurBarre
    color: Theme.surface

    Column {
        id: haut
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: Theme.espaceMoyen
        spacing: Theme.espaceMoyen

        BoutonIcone {
            anchors.horizontalCenter: parent.horizontalCenter
            icone: "deployed_code"
            couleurIcone: Theme.primary
            onClique: Etat.basculer("lanceur")
        }

        Bureaux {}

        TitreActif {
            width: parent.width
            height: 140
        }

        Taches {}
    }

    Column {
        id: bas
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottomMargin: Theme.espaceMoyen
        spacing: Theme.espacePetit

        Tray {}

        Horloge {
            onClique: Etat.basculer("tableau")
        }

        BoutonIcone {
            anchors.horizontalCenter: parent.horizontalCenter
            icone: "power_settings_new"
            onClique: Etat.basculer("reglages")
        }
    }
}
