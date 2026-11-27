import QtQuick
import qs.modules.panneau
import qs.services

CadrePanneau {
    id: racine

    nom: "tableau"
    largeurPanneau: 420
    alignement: "centre"
    hauteurPanneau: colonne.height + 2 * Theme.espaceGrand

    Flickable {
        anchors.fill: parent
        anchors.margins: Theme.espaceGrand
        contentHeight: colonne.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: colonne
            width: parent.width
            spacing: Theme.espaceMoyen

            CarteHorloge {
                width: parent.width
            }

            CarteLecteur {
                width: parent.width
            }

            CarteCalendrier {
                width: parent.width
            }

            CarteRessources {
                width: parent.width
                actif: racine.ouvert
            }
        }
    }
}
