import QtQuick
import qs.services

Page {
    id: racine

    titre: "Barre"

    function b(cle) {
        return Parametres.valeur(cle);
    }

    Ligne {
        titre: "Position"
        Segments {
            modele: [{ "v": "haut", "t": "En haut" }, { "v": "bas", "t": "En bas" }]
            valeur: racine.b("barre.position")
            onChoisi: v => Parametres.ecrire("barre.position", v)
        }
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
        titre: "Bouton retour bureau"
        description: "Bouton discret en bas de l'écran pour réduire/restaurer les fenêtres."
        Segments {
            modele: [{ "v": "aucun", "t": "Aucun" }, { "v": "bas-gauche", "t": "Bas gauche" }, { "v": "bas-droite", "t": "Bas droite" }]
            valeur: racine.b("barre.boutonBureau")
            onChoisi: v => Parametres.ecrire("barre.boutonBureau", v)
        }
    }
    Ligne {
        titre: "Bouton aperçu"
        description: "Languette en bas de l'écran : toutes les fenêtres et les bureaux d'un coup."
        Segments {
            modele: [{ "v": "aucun", "t": "Aucun" }, { "v": "bas-gauche", "t": "Bas gauche" }, { "v": "bas-droite", "t": "Bas droite" }]
            valeur: racine.b("barre.boutonApercu")
            onChoisi: v => Parametres.ecrire("barre.boutonApercu", v)
        }
    }
    Ligne {
        titre: "Taille des icônes"
        description: "Icônes des tâches ; celles de la zone de notification sont un peu plus petites."
        CurseurValeur { min: 16; max: 30; valeur: racine.b("barre.tailleIcones"); suffixe: " px"; onChange: v => Parametres.ecrire("barre.tailleIcones", v) }
    }
    Ligne {
        titre: "Espacement des icônes"
        CurseurValeur { min: 0; max: 12; valeur: racine.b("barre.espacementIcones"); suffixe: " px"; onChange: v => Parametres.ecrire("barre.espacementIcones", v) }
    }
    Ligne {
        titre: "Marque de l'appli active"
        description: "Trait ou point sous l'icône, ou fond coloré."
        Segments {
            modele: [{ "v": "trait", "t": "Trait" }, { "v": "point", "t": "Point" }, { "v": "fond", "t": "Fond" }]
            valeur: racine.b("barre.indicateurAppli")
            onChoisi: v => Parametres.ecrire("barre.indicateurAppli", v)
        }
    }
    Ligne {
        titre: "Date"
        description: "Date à côté de l'heure."
        Segments {
            modele: [{ "v": "courte", "t": "Courte" }, { "v": "longue", "t": "Longue" }, { "v": "aucune", "t": "Aucune" }]
            valeur: racine.b("barre.date")
            onChoisi: v => Parametres.ecrire("barre.date", v)
        }
    }
    Ligne {
        titre: "Heure sur 24 h"
        description: "Désactivé : 12 h avec AM/PM."
        Interrupteur { valeur: racine.b("barre.format24h"); onBascule: v => Parametres.ecrire("barre.format24h", v) }
    }
    Ligne {
        titre: "Ombre de la barre flottante"
        Interrupteur { valeur: racine.b("barre.ombre"); onBascule: v => Parametres.ecrire("barre.ombre", v) }
    }

    Text {
        topPadding: 8
        text: "Indicateurs de la barre"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Ligne {
        titre: "Micro, caméra, partage d'écran"
        description: "Une pastille rouge pendant qu'une appli s'en sert ; au survol, laquelle."
        Interrupteur { valeur: racine.b("barre.indConfidentialite"); onBascule: v => Parametres.ecrire("barre.indConfidentialite", v) }
    }
    Ligne {
        titre: "Réseau (Wi-Fi / Ethernet)"
        Interrupteur { valeur: racine.b("barre.indReseau"); onBascule: v => Parametres.ecrire("barre.indReseau", v) }
    }
    Ligne {
        titre: "Volume / Muet"
        Interrupteur { valeur: racine.b("barre.indSon"); onBascule: v => Parametres.ecrire("barre.indSon", v) }
    }
    Ligne {
        titre: "Batterie"
        Interrupteur { valeur: racine.b("barre.indBatterie"); onBascule: v => Parametres.ecrire("barre.indBatterie", v) }
    }
    Ligne {
        titre: "Pourcentage batterie"
        Interrupteur { valeur: racine.b("barre.indPctBatterie"); onBascule: v => Parametres.ecrire("barre.indPctBatterie", v) }
    }
}
