import QtQuick
import qs.modules.notifications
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
        titre: "Fichiers dans le lanceur"
        description: "À partir de trois lettres, d'après l'index de KDE."
        Interrupteur { valeur: racine.b("lanceur.fichiers"); onBascule: v => Parametres.ecrire("lanceur.fichiers", v) }
    }
    Ligne {
        titre: "Tuile Caféine"
        description: "Empêche la mise en veille, sans limite ou pour une durée."
        Interrupteur { valeur: racine.b("reglagesRapides.cafeine"); onBascule: v => Parametres.ecrire("reglagesRapides.cafeine", v) }
    }
    Ligne {
        titre: "Tuile Mode avion"
        description: "Coupe le Wi-Fi et le Bluetooth ensemble."
        Interrupteur { valeur: racine.b("reglagesRapides.avion"); onBascule: v => Parametres.ecrire("reglagesRapides.avion", v) }
    }
    Ligne {
        titre: "Batterie des accessoires"
        description: "Souris, clavier ou casque sans fil, dans les réglages rapides."
        Interrupteur { valeur: racine.b("reglagesRapides.peripheriques"); onBascule: v => Parametres.ecrire("reglagesRapides.peripheriques", v) }
    }
    Ligne {
        titre: "Ne pas déranger"
        description: "Les bulles se taisent, sauf les urgentes ; tout reste dans l'historique. Gardé après un redémarrage."
        Interrupteur { valeur: Notifs.nePasDeranger; onBascule: v => Parametres.ecrire("notifications.nePasDeranger", v) }
    }
    Ligne {
        titre: "Texte dans les bulles"
        description: "Désactivé : seul le titre s'affiche, le texte reste dans l'historique."
        Interrupteur { valeur: racine.b("notifications.apercu"); onBascule: v => Parametres.ecrire("notifications.apercu", v) }
    }
    Ligne {
        titre: "Son des notifications"
        description: "Un petit son à l'arrivée d'une bulle."
        Interrupteur { valeur: racine.b("notifications.son"); onBascule: v => Parametres.ecrire("notifications.son", v) }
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
