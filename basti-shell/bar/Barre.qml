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
        NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
    }
    Behavior on ombreTexteAnim {
        NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbeDouce }
    }

    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        top: Math.round(marge)
        left: Math.round(marge)
        right: Math.round(marge)
    }
    implicitHeight: Theme.hauteurBarre + (flottante ? basOmbre : 0)
    exclusiveZone: Theme.hauteurBarre + (flottante ? Theme.espaceMoyen : 0)
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "basti-barre"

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

    // fond de la barre
    Rectangle {
        id: fond
        width: parent.width
        height: Theme.hauteurBarre
        radius: racine.flottante ? Theme.rayonGrand : 0
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, racine.alphaFond)
        border.width: racine.flottante ? Theme.epaisseurBordure : 0
        border.color: Theme.couleurBordure

        Behavior on radius {
            NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
        Behavior on border.width {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
        layer.enabled: racine.flottante && Parametres.valeur("barre.ombre") && racine.alphaFond > 0.05
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.35 * racine.alphaFond
            shadowBlur: 0.6
            shadowVerticalOffset: 3
            autoPaddingEnabled: true
        }
    }

    // trait sous la barre collée
    Rectangle {
        anchors.bottom: fond.bottom
        width: parent.width
        height: racine.flottante ? 0 : Theme.epaisseurBordure
        color: Theme.couleurBordure
        opacity: racine.flottante ? 0 : 1

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    MouseArea {
        anchors.fill: fond
        acceptedButtons: Qt.RightButton
        onClicked: mouse => menu.ouvrir(fond, [
            { "icone": "palette", "texte": "Personnaliser…", "action": () => Etat.ouvrirPersonnaliser() },
            { "icone": "settings", "texte": "Paramètres système", "action": () => Quickshell.execDetached(["systemsettings"]) }
        ], mouse.x, fond.height + 4)
    }

    // contenu : ombre portée légère sur le texte et les icônes quand le fond est transparent
    Item {
        id: contenu
        width: fond.width
        height: fond.height

        layer.enabled: racine.ombreTexteAnim > 0.01
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.7 * racine.ombreTexteAnim
            shadowBlur: 0.5
            shadowVerticalOffset: 1
            autoPaddingEnabled: false
        }

        Row {
            id: gauche
            anchors.left: parent.left
            anchors.leftMargin: Theme.espaceMoyen
            height: parent.height

            BoutonIcone {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 34
                implicitHeight: 34
                tailleIcone: 22
                icone: "deployed_code"
                couleurIcone: Theme.primary
                actif: Etat.panneau === "lanceur"
                onClique: Etat.basculer("lanceur")
            }

            Bureaux {
                menu: menu
            }

            Pli {
                montre: Parametres.valeur("barre.taches")
                Taches {
                    menu: menu
                }
            }

            Pli {
                montre: Parametres.valeur("barre.titre")
                marge: Theme.espaceMoyen
                Contexte {
                    dispo: Math.max(0, racine.limiteDroite() - x - gauche.x - Theme.espaceGrand * 2)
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

        Row {
            id: droite
            anchors.right: parent.right
            anchors.rightMargin: Theme.espaceMoyen
            height: parent.height

            Pli {
                montre: Parametres.valeur("barre.tray")
                Tray {
                    menu: menu
                }
            }

            BoutonIcone {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 34
                implicitHeight: 34
                tailleIcone: 20
                icone: "power_settings_new"
                actif: Etat.panneau === "reglages"
                onClique: Etat.basculer("reglages")
            }
        }
    }

    MenuContextuel {
        id: menu
        ecran: racine.screen
    }

    CoinBureau {
        screen: racine.screen
    }
}
