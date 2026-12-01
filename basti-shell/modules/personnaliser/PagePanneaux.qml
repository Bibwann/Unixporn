import QtQuick
import qs.services

Page {
    id: racine

    titre: "Panneaux"

    function b(cle) {
        return Parametres.valeur(cle);
    }

    Ligne {
        titre: "Flou derrière les panneaux"
        description: "Floute le bureau quand un panneau ou un menu est ouvert."
        Interrupteur { valeur: racine.b("panneaux.flouFond"); onBascule: v => Parametres.ecrire("panneaux.flouFond", v) }
    }
    Ligne {
        titre: "Voile derrière les panneaux"
        description: "Assombrit le bureau derrière un panneau ouvert."
        CurseurValeur { min: 0; max: 0.5; pas: 0.05; decimales: 2; valeur: racine.b("panneaux.voile"); onChange: v => Parametres.ecrire("panneaux.voile", v) }
    }
    Ligne {
        titre: "Largeur du tableau de bord"
        CurseurValeur { min: 340; max: 640; pas: 10; valeur: racine.b("tableau.largeur"); suffixe: " px"; onChange: v => Parametres.ecrire("tableau.largeur", v) }
    }
    Ligne {
        titre: "Détails système dépliés"
        description: "Cœurs, mémoire, disque et durée d'allumage visibles dès l'ouverture."
        Interrupteur { valeur: racine.b("tableau.detailsOuverts"); onBascule: v => Parametres.ecrire("tableau.detailsOuverts", v) }
    }
    Ligne {
        titre: "Position des notifications"
        description: "Bulles affichées en haut de l'écran."
        Segments {
            modele: [{ "v": "droite", "t": "Haut droite" }, { "v": "centre", "t": "Haut centre" }]
            valeur: racine.b("notifications.position")
            onChoisi: v => Parametres.ecrire("notifications.position", v)
        }
    }
    Ligne {
        titre: "Durée des notifications"
        description: "Quand l'appli n'impose pas la sienne."
        CurseurValeur { min: 2; max: 20; valeur: racine.b("notifications.duree"); suffixe: " s"; onChange: v => Parametres.ecrire("notifications.duree", v) }
    }
}
