import QtQuick
import qs.services

Page {
    id: racine

    titre: "Système"

    function b(cle) {
        return Parametres.valeur(cle);
    }

    Text {
        text: "OSD (touches Fn volume, micro, luminosité)"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Ligne {
        titre: "Afficher la bulle OSD"
        Interrupteur { valeur: racine.b("osd.actif"); onBascule: v => Parametres.ecrire("osd.actif", v) }
    }
    Ligne {
        titre: "Durée d'affichage"
        CurseurValeur { min: 0.8; max: 4.0; pas: 0.2; decimales: 1; suffixe: " s"; valeur: racine.b("osd.duree"); onChange: v => Parametres.ecrire("osd.duree", v) }
    }

    Text {
        topPadding: 8
        text: "Alertes batterie"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Ligne {
        titre: "Notifications batterie faible"
        Interrupteur { valeur: racine.b("energie.alertes"); onBascule: v => Parametres.ecrire("energie.alertes", v) }
    }
    Ligne {
        titre: "Seuil batterie faible"
        CurseurValeur { min: 10; max: 35; pas: 1; suffixe: " %"; valeur: racine.b("energie.seuilBas"); onChange: v => Parametres.ecrire("energie.seuilBas", v) }
    }
    Ligne {
        titre: "Seuil batterie critique"
        CurseurValeur { min: 5; max: 15; pas: 1; suffixe: " %"; valeur: racine.b("energie.seuilCritique"); onChange: v => Parametres.ecrire("energie.seuilCritique", v) }
    }

    Text {
        topPadding: 8
        text: "Clavier"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Ligne {
        titre: "Touche Copilot"
        description: "Ce qu'elle ouvre."
        pleine: true
        Segments {
            largeurMax: parent.width
            modele: [{ "v": "lanceur", "t": "Lanceur" }, { "v": "tableau", "t": "Tableau" }, { "v": "reglages", "t": "Réglages" },
                { "v": "apercu", "t": "Aperçu" }, { "v": "capture", "t": "Capture" }, { "v": "pressepapiers", "t": "Presse-papiers" },
                { "v": "aucun", "t": "Rien" }]
            valeur: racine.b("raccourcis.copilot")
            onChoisi: v => Parametres.ecrire("raccourcis.copilot", v)
        }
    }

    Text {
        topPadding: 8
        text: "Presse-papiers"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Ligne {
        titre: "Effacer les copies après"
        description: "Les copies plus anciennes quittent l'historique."
        Segments {
            modele: [{ "v": 1, "t": "1 heure" }, { "v": 24, "t": "1 jour" }, { "v": 168, "t": "7 jours" }, { "v": 0, "t": "Jamais" }]
            valeur: racine.b("pressepapiers.expirationHeures")
            onChoisi: v => Parametres.ecrire("pressepapiers.expirationHeures", v)
        }
    }
}
