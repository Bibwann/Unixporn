import QtQuick
import qs.services

Page {
    id: racine

    titre: "Couleurs et police"

    function ecrire(cle, v) {
        Parametres.ecrire(cle, v);
        if (fenetre)
            fenetre.regenerer();
    }

    Ligne {
        titre: "Source de la palette"
        description: "Tirée du fond d'écran ou d'une couleur choisie."
        Segments {
            modele: [{ "v": "fond", "t": "Fond d'écran" }, { "v": "fixe", "t": "Couleur fixe" }]
            valeur: Parametres.valeur("couleurs.source")
            onChoisi: v => racine.ecrire("couleurs.source", v)
        }
    }

    Ligne {
        titre: "Couleur fixe"
        description: "Utilisée quand la source est « Couleur fixe »."
        pleine: true
        actif: Parametres.valeur("couleurs.source") === "fixe"
        SelecteurCouleur {
            valeur: Parametres.valeur("couleurs.accentFixe")
            onChoisie: c => racine.ecrire("couleurs.accentFixe", c)
        }
    }

    Ligne {
        titre: "Schéma"
        description: "Façon dont matugen décline la couleur de base."
        pleine: true
        Segments {
            largeurMax: 560
            valeur: Parametres.valeur("couleurs.schema")
            modele: [
                { "v": "scheme-tonal-spot", "t": "Équilibré" },
                { "v": "scheme-vibrant", "t": "Vibrant" },
                { "v": "scheme-expressive", "t": "Expressif" },
                { "v": "scheme-fidelity", "t": "Fidèle" },
                { "v": "scheme-content", "t": "Contenu" },
                { "v": "scheme-rainbow", "t": "Arc-en-ciel" },
                { "v": "scheme-fruit-salad", "t": "Salade de fruits" },
                { "v": "scheme-monochrome", "t": "Monochrome" },
                { "v": "scheme-neutral", "t": "Neutre" }
            ]
            onChoisi: v => racine.ecrire("couleurs.schema", v)
        }
    }

    Ligne {
        titre: "Couleur prise sur le fond"
        description: "Quelle couleur de l'image sert de base. Auto : celle qui la couvre le plus."
        pleine: true
        actif: Parametres.valeur("couleurs.source") !== "fixe"
        Segments {
            largeurMax: 560
            valeur: Parametres.valeur("couleurs.preference")
            modele: [
                { "v": "auto", "t": "Auto" },
                { "v": "saturation", "t": "La plus vive" },
                { "v": "darkness", "t": "La plus sombre" },
                { "v": "lightness", "t": "La plus claire" },
                { "v": "value", "t": "La plus lumineuse" }
            ]
            onChoisi: v => racine.ecrire("couleurs.preference", v)
        }
    }

    Ligne {
        titre: "Contraste"
        description: "De -1 (doux) à 1 (marqué)."
        CurseurValeur {
            min: -1
            max: 1
            pas: 0.1
            decimales: 1
            valeur: Parametres.valeur("couleurs.contraste")
            onChange: v => racine.ecrire("couleurs.contraste", v)
        }
    }

    Ligne {
        titre: "L'accent suit l'appli active"
        description: "L'accent prend la couleur de l'icône de la fenêtre active."
        Interrupteur {
            valeur: Parametres.valeur("couleurs.suivreAppliActive")
            onBascule: v => Parametres.ecrire("couleurs.suivreAppliActive", v)
        }
    }

    Ligne {
        titre: "Aperçu"
        description: racine.fenetre && racine.fenetre.generation ? "Génération de la palette…" : "Palette courante."
        pleine: true
        Row {
            spacing: 8
            Repeater {
                model: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.primaryContainer, Theme.surfaceContainerHighest,
                    Theme.surfaceContainerHigh, Theme.surfaceContainer, Theme.surface]
                delegate: Rectangle {
                    required property var modelData
                    width: 44
                    height: 44
                    radius: Theme.rayonPetit
                    color: modelData
                    border.width: 1
                    border.color: Theme.outlineVariant
                    Behavior on color {
                        ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                    }
                }
            }
        }
    }
    Ligne {
        titre: "Police"
        pleine: true
        Segments {
            modele: [{ "v": "Rubik", "t": "Rubik" }, { "v": "Inter", "t": "Inter" }, { "v": "SF Pro Text", "t": "SF Pro Text" }, { "v": "FiraCode Nerd Font", "t": "FiraCode Nerd Font" }]
            valeur: Parametres.valeur("police.texte")
            onChoisi: v => Parametres.ecrire("police.texte", v)
        }
    }
    Ligne {
        titre: "Taille du texte"
        description: "Textes et icônes de tout le shell (13 px : tailles d'origine)."
        CurseurValeur { min: 11; max: 14; valeur: Parametres.valeur("police.taille"); suffixe: " px"; onChange: v => Parametres.ecrire("police.taille", v) }
    }
    Ligne {
        titre: "Aperçu du texte"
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
