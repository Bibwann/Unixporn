import QtQuick
import qs.modules.panneau
import qs.services

CadrePanneau {
    id: racine

    nom: "tableau"
    largeurPanneau: Parametres.valeur("tableau.largeur")
    alignement: "centre"
    hauteurPanneau: colonne.height + 2 * Theme.espaceGrand

    onOuverture: {
        horloge.jouer(0, delaiContenu);
        horloge.rejouerChiffres(delaiContenu);
        lecteur.jouer(1, delaiContenu);
        calendrier.jouer(2, delaiContenu);
        ressources.jouer(3, delaiContenu);
        ressources.remplirJauges(delaiContenu + 120);
    }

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
                id: horloge
                width: parent.width
            }

            CarteLecteur {
                id: lecteur
                width: parent.width
            }

            CarteCalendrier {
                id: calendrier
                width: parent.width
            }

            CarteRessources {
                id: ressources
                width: parent.width
                actif: racine.ouvert
            }
        }
    }
}
