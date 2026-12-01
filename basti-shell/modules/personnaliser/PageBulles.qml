import QtQuick
import Quickshell
import qs.services

// Éditeur des bulles : un plan de l'écran pour les placer, les réglages de celle qu'on choisit, et le
// catalogue de tout ce qu'on peut poser. Chaque changement se voit aussitôt sur le bureau.
Page {
    id: racine

    titre: "Bulles et widgets"

    property var choix: []           // bulles cochées sur le plan
    readonly property var cochees: choix.filter(t => Flottants.bulles.indexOf(t) >= 0)
    readonly property string active: cochees[cochees.length - 1] ?? ""
    readonly property var reglage: Flottants.reglages[active] ?? ({})

    function cocher(type) {
        choix = cochees.indexOf(type) >= 0 ? cochees.filter(t => t !== type) : cochees.concat(type);
    }
    function regler(changements) {
        const tout = {};
        for (const t of cochees)
            tout[t] = changements;
        Flottants.noterBulles(tout);
    }
    readonly property var ecran: Quickshell.screens[0]

    function taille(type) {
        return Flottants.reglages[type]?.taille ?? Catalogue.entree(type).taille;
    }

    Ligne {
        titre: "Style"
        description: "L'apparence de tous les widgets posés."
        pleine: true
        Segments {
            largeurMax: parent.width
            modele: [{ "v": "galets", "t": "Galets" }, { "v": "bulles", "t": "Bulles de savon" }, { "v": "gouttes", "t": "Gouttes" }, { "v": "epure", "t": "Épuré" }]
            valeur: Parametres.valeur("bulles.style")
            onChoisi: v => Parametres.ecrire("bulles.style", v)
        }
    }
    Ligne {
        titre: "Placement"
        description: Flottants.bulles.length > 0 ? "Fais glisser une bulle pour la placer. Clique pour la cocher ou la décocher : les réglages ci-dessous valent pour toutes les cochées."
            : "Aucune bulle posée : choisis-en dans le catalogue ci-dessous."
        pleine: true

        Rectangle {
            id: plan

            readonly property real echelle: width / racine.ecran.width

            width: parent.width
            height: Math.round(racine.ecran.height * echelle)
            radius: Theme.rayonMoyen
            color: Theme.surfaceContainer
            clip: true

            Image {
                anchors.fill: parent
                source: Etat.urlFichier(FondAnime.imageBase)
                sourceSize.width: 640
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: 0.45
            }

            Repeater {
                model: Flottants.bulles

                Rectangle {
                    id: pion

                    required property string modelData
                    required property int index
                    readonly property var r: Flottants.reglages[modelData] ?? ({})
                    readonly property bool elue: racine.cochees.indexOf(modelData) >= 0
                    property bool deplacee: false

                    function replacer() {
                        if (prise.drag.active || (r.x ?? -1) < 0)
                            return;
                        x = r.x * plan.echelle;
                        y = r.y * plan.echelle;
                    }
                    onRChanged: replacer()
                    Component.onCompleted: replacer()
                    Connections {
                        target: plan
                        function onEchelleChanged() { pion.replacer(); }
                    }

                    width: Math.max(22, racine.taille(modelData) * plan.echelle)
                    height: width
                    radius: width / 2
                    color: elue ? Theme.primaryContainer : Qt.alpha(Theme.surfaceContainerHighest, 0.92)
                    border.width: elue ? 2 : 1
                    border.color: elue ? Theme.primary : Theme.outline
                    scale: prise.pressed ? 1.12 : 1

                    Behavior on scale {
                        NumberAnimation { duration: Theme.dureeRapide; easing.type: Easing.OutBack }
                    }

                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: Catalogue.entree(pion.modelData).icone
                        color: pion.elue ? Theme.surPrimaryContainer : Theme.texte
                        font.family: Theme.policeIcones
                        font.pixelSize: Math.round(pion.width * 0.55)
                    }
                    MouseArea {
                        id: prise
                        anchors.fill: parent
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        preventStealing: true
                        drag.target: pion.r.fige ? null : pion
                        drag.minimumX: 0
                        drag.maximumX: plan.width - pion.width
                        drag.minimumY: 0
                        drag.maximumY: plan.height - pion.height
                        onPressed: pion.deplacee = false
                        onPositionChanged: if (drag.active) pion.deplacee = true
                        onReleased: {
                            if (pion.deplacee)
                                Flottants.noterBulle(pion.modelData, { "x": Math.round(pion.x / plan.echelle), "y": Math.round(pion.y / plan.echelle) });
                            else
                                racine.cocher(pion.modelData);
                        }
                    }
                }
            }
        }
    }

    Ligne {
        visible: Flottants.bulles.length > 0
        titre: racine.cochees.length === 0 ? "Aucune bulle cochée"
            : racine.cochees.length === 1 ? "1 cochée : " + Catalogue.entree(racine.active).nom : racine.cochees.length + " bulles cochées"
        pleine: true
        Flow {
            width: parent.width
            spacing: 8
            Bouton {
                visible: racine.cochees.length > 0
                texte: "Fermer les cochées"
                accent: true
                onClique: Flottants.fermeture(racine.cochees)
            }
            Bouton {
                texte: "Tout fermer"
                onClique: Flottants.fermeture(Flottants.bulles)
            }
            Bouton {
                texte: racine.cochees.length === Flottants.bulles.length ? "Tout décocher" : "Tout cocher"
                onClique: racine.choix = racine.cochees.length === Flottants.bulles.length ? [] : Flottants.bulles.slice()
            }
        }
    }
    Ligne {
        visible: racine.active !== ""
        titre: "Taille"
        description: "Aussi réglable sur le bureau, par la poignée en bas à droite d'une bulle."
        CurseurValeur {
            min: 64
            max: 180
            pas: 4
            valeur: racine.active !== "" ? racine.taille(racine.active) : 64
            suffixe: " px"
            onChange: v => racine.regler({ "taille": v })
        }
    }
    Ligne {
        visible: racine.active !== ""
        titre: "Au premier plan"
        description: "Toujours au-dessus des fenêtres."
        Interrupteur { valeur: racine.reglage.dessus ?? false; onBascule: v => racine.regler({ "dessus": v }) }
    }
    Ligne {
        visible: racine.active !== ""
        titre: "Bloquée sur place"
        description: "Ne bouge plus, ni tirée ni poussée. Aussi par le cadenas qui apparaît au survol."
        Interrupteur { valeur: racine.reglage.fige ?? false; onBascule: v => racine.regler({ "fige": v }) }
    }
    Ligne {
        visible: racine.active !== ""
        titre: "Se laisse emporter"
        description: "Suit la plus grosse bulle de son amas quand on la tire."
        Interrupteur { valeur: racine.reglage.suit !== false; onBascule: v => racine.regler({ "suit": v }) }
    }

    Text {
        text: "Poser sur le bureau"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Repeater {
        model: ["Infos", "Son et écran", "Bascules", "Raccourcis", "Alimentation"]

        Ligne {
            id: rubrique

            required property string modelData

            titre: modelData
            description: modelData === "Alimentation" ? "Tout sauf le verrouillage demande un second clic." : ""
            pleine: true

            Flow {
                width: parent.width
                spacing: 8

                Repeater {
                    model: Catalogue.entrees.filter(e => e.groupe === rubrique.modelData && Flottants.permise(e.type)
                        && (e.type !== "batterie" || Catalogue.aBatterie))

                    Bouton {
                        required property var modelData
                        readonly property bool posee: Flottants.bulles.indexOf(modelData.type) >= 0
                        texte: modelData.nom
                        accent: posee
                        onClique: {
                            if (posee) {
                                Flottants.fermeture([modelData.type]);
                            } else {
                                Flottants.ajouter(modelData.type);
                                racine.choix = [modelData.type];
                            }
                        }
                    }
                }
            }
        }
    }

    Text {
        topPadding: 8
        text: "Ce qui peut devenir une bulle"
        color: Theme.primary
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }
    Ligne {
        titre: "Bouton « bulle » au survol"
        description: "Le petit bouton qui apparaît sur les jauges, les tuiles et les curseurs. Coupé : les bulles se posent d'ici seulement."
        Interrupteur { valeur: Parametres.valeur("bulles.boutons"); onBascule: v => Parametres.ecrire("bulles.boutons", v) }
    }
    Ligne {
        titre: "Autorisées"
        description: "Décoche ce que tu ne veux jamais voir en bulle : son bouton disparaît, et la bulle posée se range."
        pleine: true
        Flow {
            width: parent.width
            spacing: 8

            Repeater {
                model: Catalogue.entrees.filter(e => e.type !== "batterie" || Catalogue.aBatterie)

                Bouton {
                    required property var modelData
                    readonly property bool oui: Flottants.permise(modelData.type)
                    texte: (oui ? "✓ " : "") + modelData.nom
                    accent: oui
                    onClique: Flottants.permettre(modelData.type, !oui)
                }
            }
        }
    }

    Ligne {
        titre: "Bulles souples"
        description: "Elles s'allongent en glissant, tremblent au choc et respirent sous la souris. Coupé en profil Économie."
        Interrupteur { valeur: Parametres.valeur("animations.bullesSouples"); onBascule: v => Parametres.ecrire("animations.bullesSouples", v) }
    }
    Ligne {
        titre: "Micro-bulles"
        description: "À l'éclatement d'une bulle ; rien au repos. Coupées en profil Économie."
        Interrupteur { valeur: Parametres.valeur("animations.bulles"); onBascule: v => Parametres.ecrire("animations.bulles", v) }
    }
}
