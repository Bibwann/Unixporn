import QtQuick
import QtQuick.Layouts
import qs.modules.panneau
import qs.services

CadrePanneau {
    id: racine

    nom: "tableau"
    largeurPanneau: Parametres.valeur("tableau.largeur")
    alignement: "centre"
    hauteurPanneau: colonne.height + 2 * Theme.espaceGrand

    onOuverture: {
        horloge.jouer(Parametres.rang("tableau", "horloge"), delaiContenu);
        horloge.rejouerChiffres(delaiContenu);
        lecteur.regler();
        lecteur.jouer(Parametres.rang("tableau", "lecteur"), delaiContenu);
        calendrier.jouer(Parametres.rang("tableau", "calendrier"), delaiContenu);
        ressources.jouer(Parametres.rang("tableau", "ressources"), delaiContenu);
        ressources.remplirJauges(delaiContenu + 120);
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: Theme.espaceGrand
        contentHeight: colonne.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        GridLayout {
            id: colonne
            width: parent.width
            columns: 1
            rowSpacing: Theme.espaceMoyen

            CarteHorloge {
                id: horloge
                bulle: "heure"
                Layout.fillWidth: true
                Layout.row: Parametres.rang("tableau", "horloge")
                visible: Parametres.montre("tableau", "horloge")
            }

            CarteLecteur {
                id: lecteur
                bulle: "lecture"
                Layout.fillWidth: true
                Layout.row: Parametres.rang("tableau", "lecteur")
                visible: Parametres.montre("tableau", "lecteur") && aLecteur
            }

            CarteCalendrier {
                id: calendrier
                bulle: "calendrier"
                Layout.fillWidth: true
                Layout.row: Parametres.rang("tableau", "calendrier")
                visible: Parametres.montre("tableau", "calendrier")
            }

            CarteRessources {
                id: ressources
                Layout.fillWidth: true
                Layout.row: Parametres.rang("tableau", "ressources")
                visible: Parametres.montre("tableau", "ressources")
                actif: racine.ouvert && visible
            }
        }
    }
}
