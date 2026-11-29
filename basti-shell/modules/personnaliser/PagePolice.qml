import QtQuick
import qs.services

Page {
    id: racine

    titre: "Police"

    Ligne {
        titre: "Famille"
        pleine: true
        Segments {
            modele: [{ "v": "Rubik", "t": "Rubik" }, { "v": "Inter", "t": "Inter" }, { "v": "SF Pro Text", "t": "SF Pro Text" }, { "v": "FiraCode Nerd Font", "t": "FiraCode Nerd Font" }]
            valeur: Parametres.valeur("police.texte")
            onChoisi: v => Parametres.ecrire("police.texte", v)
        }
    }
    Ligne {
        titre: "Taille"
        description: "Textes et icônes de tout le shell (13 px : tailles d'origine)."
        CurseurValeur { min: 11; max: 14; valeur: Parametres.valeur("police.taille"); suffixe: " px"; onChange: v => Parametres.ecrire("police.taille", v) }
    }
    Ligne {
        titre: "Aperçu"
        pleine: true
        Text {
            width: parent.width
            text: "Portez ce vieux whisky au juge blond qui fume.\n0123456789  Terminal  Paramètres  Lanceur"
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.tailleTexte
            wrapMode: Text.WordWrap
            renderType: Text.NativeRendering
        }
    }
}
