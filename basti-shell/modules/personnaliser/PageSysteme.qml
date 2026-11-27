import QtQuick
import qs.services

Page {
    id: racine

    titre: "Système"

    function b(cle) {
        return Parametres.valeur(cle);
    }

    Text {
        text: "Fenêtres"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Ligne {
        titre: "Boutons Réduire / Agrandir / Fermer"
        description: "Thème Aurorae BastiShell assorti aux couleurs Material You."
        Segments {
            modele: [
                { "v": "pastilles", "t": "Pastilles" },
                { "v": "contours", "t": "Contours" },
                { "v": "mac", "t": "Mac" }
            ]
            valeur: racine.b("fenetres.styleBoutons")
            onChoisi: v => {
                Parametres.ecrire("fenetres.styleBoutons", v);
                if (fenetre)
                    fenetre.appliquerBoutons();
            }
        }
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

    Text {
        topPadding: 8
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
}
