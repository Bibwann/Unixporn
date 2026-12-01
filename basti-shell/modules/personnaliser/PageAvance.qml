import QtQuick
import qs.services

Page {
    titre: "Avancé"

    Text {
        width: parent.width
        text: "Glisse un élément pour le déplacer. L'œil le retire ou le remet. Le changement est immédiat."
        color: Theme.texteSecondaire
        wrapMode: Text.WordWrap
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte - 1
        renderType: Text.NativeRendering
    }

    ListeOrdre {
        zone: "reglages"
        titre: "Réglages rapides"
        noms: ({ "son": "Volume", "luminosite": "Luminosité", "tuiles": "Tuiles Wi-Fi, Bluetooth…", "notifications": "Notifications",
                 "batterie": "Batterie et profil", "liens": "Personnaliser et Paramètres", "alimentation": "Boutons d'alimentation" })
    }

    ListeOrdre {
        zone: "tableau"
        titre: "Tableau de bord"
        noms: ({ "horloge": "Horloge", "lecteur": "Lecteur multimédia", "calendrier": "Calendrier", "ressources": "Ressources du système" })
    }

    ListeOrdre {
        zone: "barreGauche"
        titre: "Barre, côté gauche"
        noms: ({ "lanceur": "Bouton du lanceur", "bureaux": "Bureaux", "taches": "Applications ouvertes", "titre": "Titre et lecteur" })
        reglagesVisibilite: ({ "taches": "barre.taches", "titre": "barre.titre" })
    }

    ListeOrdre {
        zone: "barreDroite"
        titre: "Barre, côté droit"
        noms: ({ "tray": "Zone de notification", "indicateurs": "Réseau, son, batterie" })
        reglagesVisibilite: ({ "tray": "barre.tray" })
        fixes: ["indicateurs"]                  // seul bouton de la barre vers les Réglages
    }
}
