import QtQuick
import qs.services

Page {
    id: racine

    titre: "Bordures et fenêtres"

    function b(cle) {
        return Parametres.valeur(cle);
    }

    function ecrire(cle, v) {
        Parametres.ecrire(cle, v);
        if (fenetre)
            fenetre.appliquerKwin();
    }

    Ligne {
        titre: "Rayon des panneaux"
        description: "Panneaux, cartes et boutons du shell."
        CurseurValeur { min: 0; max: 30; valeur: racine.b("bordures.rayon"); suffixe: " px"; onChange: v => Parametres.ecrire("bordures.rayon", v) }
    }
    Ligne {
        titre: "Espacements"
        description: "Marges de la barre et des panneaux : serrées ou aérées."
        CurseurValeur { min: 0.5; max: 1.3; pas: 0.1; decimales: 1; suffixe: "×"; valeur: racine.b("apparence.densite"); onChange: v => Parametres.ecrire("apparence.densite", v) }
    }
    Ligne {
        titre: "Épaisseur de bordure"
        CurseurValeur { min: 0; max: 3; valeur: racine.b("bordures.epaisseur"); suffixe: " px"; onChange: v => Parametres.ecrire("bordures.epaisseur", v) }
    }
    Ligne {
        titre: "Couleur de bordure"
        Segments {
            modele: [{ "v": "outline", "t": "Contour" }, { "v": "primary", "t": "Accent" }, { "v": "aucune", "t": "Aucune" }]
            valeur: racine.b("bordures.couleur")
            onChoisi: v => Parametres.ecrire("bordures.couleur", v)
        }
    }

    Text {
        topPadding: 8
        text: "Fenêtres (appliqué aussi à KWin)"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Ligne {
        titre: "Rayon des coins"
        CurseurValeur { min: 0; max: 30; valeur: racine.b("bordures.rayonFenetres"); suffixe: " px"; onChange: v => racine.ecrire("bordures.rayonFenetres", v) }
    }
    Ligne {
        titre: "Contour"
        description: "Fin liseré autour des fenêtres."
        Interrupteur { valeur: racine.b("bordures.contourFenetres"); onBascule: v => racine.ecrire("bordures.contourFenetres", v) }
    }
    Ligne {
        titre: "Taille de l'ombre"
        CurseurValeur { min: 0; max: 80; pas: 2; valeur: racine.b("bordures.ombreFenetres"); suffixe: " px"; onChange: v => racine.ecrire("bordures.ombreFenetres", v) }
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
}
