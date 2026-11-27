import QtQuick
import Quickshell
import qs.services

PanelWindow {
    id: racine

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.hauteurBarre
    exclusiveZone: Theme.hauteurBarre
    color: Theme.surface

    Row {
        id: gauche
        anchors.left: parent.left
        anchors.leftMargin: Theme.espaceMoyen
        height: parent.height
        spacing: Theme.espacePetit

        BoutonIcone {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 34
            implicitHeight: 34
            tailleIcone: 22
            icone: "deployed_code"
            couleurIcone: Theme.primary
            onClique: Etat.basculer("lanceur")
        }

        Bureaux {}

        Taches {}

        TitreActif {
            width: Math.min(360, horloge.x - x - Theme.espaceGrand * 2)
            height: parent.height
        }
    }

    Horloge {
        id: horloge
        anchors.horizontalCenter: parent.horizontalCenter
        onClique: Etat.basculer("tableau")
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.espaceMoyen
        height: parent.height
        spacing: Theme.espacePetit

        Tray {}

        BoutonIcone {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 34
            implicitHeight: 34
            tailleIcone: 20
            icone: "power_settings_new"
            onClique: Etat.basculer("reglages")
        }
    }
}
