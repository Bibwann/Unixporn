import QtQuick
import qs.services

Page {
    id: racine

    titre: "Barre"

    function b(cle) {
        return Parametres.valeur(cle);
    }

    Ligne {
        titre: "Hauteur"
        CurseurValeur { min: 32; max: 56; valeur: racine.b("barre.hauteur"); suffixe: " px"; onChange: v => Parametres.ecrire("barre.hauteur", v) }
    }
    Ligne {
        titre: "Forme"
        description: "Collée au bord ou flottante."
        Segments {
            modele: [{ "v": "collee", "t": "Collée" }, { "v": "flottante", "t": "Flottante" }]
            valeur: racine.b("barre.forme")
            onChoisi: v => Parametres.ecrire("barre.forme", v)
        }
    }
    Ligne {
        titre: "Opacité"
        CurseurValeur { min: 0.2; max: 1; pas: 0.05; decimales: 2; valeur: racine.b("barre.opacite"); onChange: v => Parametres.ecrire("barre.opacite", v) }
    }
    Ligne {
        titre: "Transparente sur bureau vide"
        description: "La barre s'efface quand aucune fenêtre n'est ouverte."
        Interrupteur { valeur: racine.b("barre.transparenteSurBureauVide"); onBascule: v => Parametres.ecrire("barre.transparenteSurBureauVide", v) }
    }
    Ligne {
        titre: "Flou d'arrière-plan"
        Interrupteur { valeur: racine.b("barre.flou"); onBascule: v => Parametres.ecrire("barre.flou", v) }
    }
    Ligne {
        titre: "Contenu selon l'appli"
        description: "La barre s'adapte à la fenêtre active."
        Interrupteur { valeur: racine.b("barre.contenuSelonAppli"); onBascule: v => Parametres.ecrire("barre.contenuSelonAppli", v) }
    }
    Ligne {
        titre: "Nom des applis"
        description: "Affichage du nom à côté des icônes."
        Segments {
            modele: [{ "v": "survol", "t": "Au survol" }, { "v": "toujours", "t": "Toujours" }, { "v": "jamais", "t": "Jamais" }]
            valeur: racine.b("barre.etiquettes") === undefined ? "survol" : racine.b("barre.etiquettes")
            onChoisi: v => Parametres.ecrire("barre.etiquettes", v)
        }
    }
    Ligne {
        titre: "Titre de la fenêtre"
        Interrupteur { valeur: racine.b("barre.titre"); onBascule: v => Parametres.ecrire("barre.titre", v) }
    }
    Ligne {
        titre: "Liste des tâches"
        Interrupteur { valeur: racine.b("barre.taches"); onBascule: v => Parametres.ecrire("barre.taches", v) }
    }
    Ligne {
        titre: "Zone de notification"
        Interrupteur { valeur: racine.b("barre.tray"); onBascule: v => Parametres.ecrire("barre.tray", v) }
    }
    Ligne {
        titre: "Horloge"
        Segments {
            modele: [{ "v": "centre", "t": "Au centre" }, { "v": "droite", "t": "À droite" }]
            valeur: racine.b("barre.horloge")
            onChoisi: v => Parametres.ecrire("barre.horloge", v)
        }
    }
    Ligne {
        titre: "Secondes"
        Interrupteur { valeur: racine.b("barre.secondes"); onBascule: v => Parametres.ecrire("barre.secondes", v) }
    }
    Ligne {
        titre: "Bouton « montrer le bureau »"
        description: "Coin d'écran qui affiche le bureau."
        Segments {
            modele: [{ "v": "aucun", "t": "Aucun" }, { "v": "bas-gauche", "t": "Bas gauche" }, { "v": "bas-droite", "t": "Bas droite" }]
            valeur: racine.b("barre.boutonBureau")
            onChoisi: v => Parametres.ecrire("barre.boutonBureau", v)
        }
    }
}
