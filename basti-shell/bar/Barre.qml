import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services

PanelWindow {
    id: racine

    readonly property bool flottante: Parametres.valeur("barre.forme") === "flottante"
    // un panneau ou un menu ouvert prolonge la barre : elle prend alors le fond plein du panneau (Theme.surface)
    readonly property bool panneauOuvert: Etat.panneau !== "" || menu.ouvert
    readonly property bool surBureauVide: Parametres.valeur("barre.transparenteSurBureauVide") && !panneauOuvert && !Adaptatif.contactSur(screen)
    readonly property real alphaCible: surBureauVide ? 0 : (panneauOuvert ? 1 : Parametres.valeur("barre.opacite"))
    property real alphaFond: alphaCible
    property real marge: flottante ? Theme.espaceMoyen : 0
    readonly property int basOmbre: 12          // place sous la barre flottante pour son ombre
    readonly property bool flou: Parametres.valeur("barre.flou") && alphaFond > 0.15 && alphaFond < 0.98
    readonly property real ombreTexte: surBureauVide ? 1 : 0
    property real ombreTexteAnim: ombreTexte

    Behavior on alphaFond {
        NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbeDouce }
    }
    Behavior on marge {
        NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbeDouce }
    }
    Behavior on ombreTexteAnim {
        NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbeDouce }
    }

    anchors {
        top: !Theme.barreEnBas
        bottom: Theme.barreEnBas
        left: true
        right: true
    }
    margins {
        top: Math.max(0, Math.round(marge))
        bottom: Math.max(0, Math.round(marge))
        left: Math.max(0, Math.round(marge))
        right: Math.max(0, Math.round(marge))
    }
    implicitHeight: Theme.hauteurBarre + (flottante ? basOmbre : 0)
    exclusiveZone: Theme.hauteurBarre + (flottante ? Theme.espaceMoyen : 0)
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "dock"    // nom reconnu par KWin (voir Fond.qml)

    mask: Region {
        item: fond
    }

    BackgroundEffect.blurRegion: racine.flou ? regionFond : regionVide

    Region {
        id: regionFond
        item: fond
        radius: fond.radius
    }
    Region {
        id: regionVide
        width: 0
        height: 0
    }

    function limiteDroite() {
        return Math.min(horloge.x, droite.x);
    }

    // Abscisse d'un élément : somme des largeurs de ceux qui le précèdent dans l'ordre choisi.
    function avant(zone, elements, id) {
        let x = 0;
        for (const autre of Parametres.ordre(zone)) {
            if (autre === id)
                break;
            x += elements[autre].visible ? elements[autre].width : 0;
        }
        return x;
    }

    function largeur(zone, elements) {
        return avant(zone, elements, "");
    }

    // Place occupée après un élément de gauche (sans le titre, qui prend ce qui reste).
    function apres(id) {
        const ordre = Parametres.ordre("barreGauche");
        return ordre.slice(ordre.indexOf(id) + 1).filter(a => a !== "titre")
            .reduce((somme, a) => somme + (partiesGauche[a].visible ? partiesGauche[a].width : 0), 0);
    }

    readonly property var partiesGauche: ({ "lanceur": boutonLanceur, "bureaux": bureaux, "taches": pliTaches, "titre": pliContexte })
    readonly property var partiesDroite: ({ "tray": pliTray, "indicateurs": indicateurs })

    // ombre SDF GPU sans FBO offscreen
    RectangularShadow {
        anchors.fill: fond
        visible: racine.flottante && Parametres.valeur("barre.ombre") && racine.alphaFond > 0.15
        radius: fond.radius
        blur: 10
        spread: 0
        offset: Qt.vector2d(0, Theme.barreEnBas ? -2 : 2)
        color: Qt.rgba(0, 0, 0, 0.32 * racine.alphaFond)
    }

    // fond de la barre
    Rectangle {
        id: fond
        y: Theme.barreEnBas && racine.flottante ? racine.basOmbre : 0
        width: parent.width
        height: Theme.hauteurBarre
        radius: racine.flottante ? Theme.rayonGrand : 0
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, racine.alphaFond)
        border.width: racine.flottante ? Theme.epaisseurBordure : 0
        border.color: Qt.alpha(Theme.couleurBordure, racine.alphaFond)

        Behavior on radius {
            NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
        Behavior on border.width {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    // trait entre la barre collée et le bureau
    Rectangle {
        y: Theme.barreEnBas ? fond.y : fond.y + fond.height - height
        width: parent.width
        height: racine.flottante ? 0 : Theme.epaisseurBordure
        color: Theme.couleurBordure
        opacity: racine.flottante ? 0 : racine.alphaFond

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    MouseArea {
        anchors.fill: fond
        acceptedButtons: Qt.RightButton
        onClicked: mouse => menu.ouvrir(fond, [
            { "icone": "palette", "texte": "Personnaliser…", "action": () => Etat.ouvrirPersonnaliser() },
            { "icone": "settings", "texte": "Paramètres système", "action": () => Etat.lancerAppli(["systemsettings"]) }
        ], mouse.x, fond.height + 4)
    }

    // voile dégradé léger sous le contenu quand la barre est transparente (sans FBO offscreen ni MultiEffect)
    Rectangle {
        y: fond.y
        width: fond.width
        height: fond.height
        radius: fond.radius
        opacity: racine.ombreTexteAnim
        visible: opacity > 0.01
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.barreEnBas ? "transparent" : Qt.rgba(0, 0, 0, 0.42) }
            GradientStop { position: 1.0; color: Theme.barreEnBas ? Qt.rgba(0, 0, 0, 0.42) : "transparent" }
        }
    }

    Item {
        id: contenu
        y: fond.y
        width: fond.width
        height: fond.height

        Item {
            id: gauche
            anchors.left: parent.left
            anchors.leftMargin: Theme.espaceMoyen
            width: racine.largeur("barreGauche", racine.partiesGauche)
            height: parent.height

            BoutonIcone {
                id: boutonLanceur
                x: racine.avant("barreGauche", racine.partiesGauche, "lanceur")
                visible: Parametres.montre("barreGauche", "lanceur")
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 34
                implicitHeight: 34
                // souris poussée dans le coin : le bouton répond jusqu'au dernier pixel
                debordGauche: !racine.flottante && x === 0 ? gauche.x : 0
                debordVertical: racine.flottante ? 0 : (parent.height - height) / 2
                tailleIcone: 22
                icone: "deployed_code"
                couleurIcone: Theme.primary
                actif: Etat.panneau === "lanceur"
                onClique: Etat.basculer("lanceur")
            }

            Bureaux {
                id: bureaux
                x: racine.avant("barreGauche", racine.partiesGauche, "bureaux")
                visible: Parametres.montre("barreGauche", "bureaux")
                menu: menu
                ecran: racine.screen
            }

            Pli {
                id: pliTaches
                x: racine.avant("barreGauche", racine.partiesGauche, "taches")
                montre: Parametres.valeur("barre.taches")
                Taches {
                    menu: menu
                    largeurMax: Math.max(0, racine.limiteDroite() - pliTaches.x - gauche.x - 48 - racine.apres("taches"))
                }
            }

            Pli {
                id: pliContexte
                x: racine.avant("barreGauche", racine.partiesGauche, "titre")
                montre: Parametres.valeur("barre.titre")
                marge: Theme.espaceMoyen
                Contexte {
                    dispo: Math.max(0, racine.limiteDroite() - pliContexte.x - gauche.x - Theme.espaceGrand * 2 - racine.apres("titre"))
                }
            }
        }

        Horloge {
            id: horloge
            readonly property bool centre: Parametres.valeur("barre.horloge") === "centre"
            x: centre ? (parent.width - width) / 2 : droite.x - width - Theme.espaceMoyen
            actif: Etat.panneau === "tableau"
            onClique: Etat.basculer("tableau")
            onCliqueDroit: menu.ouvrir(horloge, [
                { "icone": "palette", "texte": "Personnaliser…", "action": () => Etat.ouvrirPersonnaliser() }
            ], 0, height + 4)

            Behavior on x {
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }
        }

        Item {
            id: droite
            anchors.right: parent.right
            anchors.rightMargin: Theme.espaceMoyen
            width: racine.largeur("barreDroite", racine.partiesDroite)
            height: parent.height

            Pli {
                id: pliTray
                x: racine.avant("barreDroite", racine.partiesDroite, "tray")
                montre: Parametres.valeur("barre.tray")
                marge: Theme.espaceMoyen
                Tray {
                    menu: menu
                }
            }

            Indicateurs {
                id: indicateurs
                x: racine.avant("barreDroite", racine.partiesDroite, "indicateurs")
                anchors.verticalCenter: parent.verticalCenter
                debordDroite: !racine.flottante && x + width === droite.width ? contenu.width - droite.x - droite.width : 0
                debordVertical: racine.flottante ? 0 : (parent.height - height) / 2
                menu: menu
            }
        }
    }

    MenuContextuel {
        id: menu
        ecran: racine.screen
        versHaut: Theme.barreEnBas
    }

    CoinBureau {
        id: coinBureau
        screen: racine.screen
        choix: String(Parametres.valeur("barre.boutonBureau") || "bas-droite")
        icone: "desktop_windows"
        texte: "Bureau"
        onClique: Kwin.montrerBureau()
    }

    CoinBureau {
        screen: racine.screen
        // jamais sur le même coin que la languette du bureau : elle prend alors l'autre
        readonly property string voulu: Parametres.valeur("barre.boutonApercu")
        choix: voulu !== "aucun" && voulu === coinBureau.choix ? (voulu === "bas-gauche" ? "bas-droite" : "bas-gauche") : voulu
        icone: "view_cozy"
        texte: "Aperçu"
        onClique: Etat.ouvrirApercu()
    }
}
