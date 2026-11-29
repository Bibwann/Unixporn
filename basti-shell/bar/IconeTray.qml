import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.services

Item {
    id: racine

    required property SystemTrayItem item
    property var menu

    readonly property int tailleIcone: Parametres.valeur("barre.tailleIcones") - 4

    implicitWidth: visible ? tailleIcone + 10 : 0
    implicitHeight: Theme.hauteurBarre
    visible: item.status !== Status.Passive

    readonly property string nom: item.title !== "" ? item.title : item.id
    readonly property bool menuOuvert: menu !== undefined && menu !== null && menu.ouvert && menu.cible === racine
    readonly property bool menuActif: menu !== undefined && menu !== null && (menu.ouvert || menu.garder) && menu.cible === racine

    // menu de l'appli chargé au survol / tant que le menu contextuel reste actif (inclut la fermeture animée)
    QsMenuOpener {
        id: ouvreur
        menu: (zone.containsMouse || racine.menuActif) && racine.item.hasMenu ? racine.item.menu : null
    }

    // un ouvreur par sous-menu, rangé dans le même ordre que les entrées
    Instantiator {
        id: sousOuvreurs
        model: ouvreur.children
        onObjectAdded: if (racine.menuOuvert) Qt.callLater(() => { if (racine.menuOuvert) racine.menu.entrees = racine.entrees(); })
        onObjectRemoved: if (racine.menuOuvert) Qt.callLater(() => { if (racine.menuOuvert) racine.menu.entrees = racine.entrees(); })
        delegate: QsMenuOpener {
            required property var modelData
            menu: modelData.hasChildren ? modelData : null
            onChildrenChanged: {
                if (racine.menuOuvert)
                    Qt.callLater(() => { if (racine.menuOuvert) racine.menu.entrees = racine.entrees(); });
            }
        }
    }

    function texteNet(t) {
        return (t ?? "").replace(/&(.)/g, "$1");
    }

    function convertir(e, sousListe) {
        if (e.isSeparator)
            return { "sep": true };
        const r = {
            "texte": texteNet(e.text),
            "coche": e.buttonType !== QsMenuButtonType.None && e.checkState === Qt.Checked,
            "desactive": !e.enabled,
            "action": () => e.triggered()
        };
        if (sousListe)
            r.sous = sousListe;
        return r;
    }

    function entrees() {
        const l = [];
        const enfants = ouvreur.children ? ouvreur.children.values : [];
        enfants.forEach((e, i) => {
            if (e.hasChildren) {
                const o = sousOuvreurs.objectAt(i);
                const sous = o && o.children ? o.children.values.filter(x => !x.isSeparator).map(x => convertir(x, null)) : [];
                l.push(convertir(e, sous.length > 0 ? sous : null));
            } else {
                l.push(convertir(e, null));
            }
        });
        if (l.length > 0)
            l.push({ "sep": true });
        l.push({ "icone": "close", "texte": "Quitter " + racine.nom, "action": () => Kwin.quitterIcone(racine.item.id, false) });
        l.push({
            "icone": "dangerous", "texte": "Forcer la fermeture", "danger": true, "confirmer": true,
            "action": () => Kwin.quitterIcone(racine.item.id, true)
        });
        return l;
    }

    function ouvrirMenu() {
        if (!racine.menu)
            return;
        racine.menu.cible = racine;
        racine.menu.ouvrir(racine, entrees(), 0, racine.height + 4);
    }

    Image {
        anchors.centerIn: parent
        width: racine.tailleIcone
        height: racine.tailleIcone
        asynchronous: true
        sourceSize: Qt.size(racine.tailleIcone * 2, racine.tailleIcone * 2)
        source: racine.item.icon
        opacity: zone.containsMouse || racine.menuOuvert ? 1 : 0.8
        scale: zone.pressed ? 0.85 : 1

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                racine.ouvrirMenu();
            else if (mouse.button === Qt.MiddleButton)
                racine.item.secondaryActivate();
            else if (racine.item.onlyMenu)
                racine.ouvrirMenu();
            else
                racine.item.activate();
        }
        onWheel: wheel => {
            if (wheel.angleDelta.y !== 0)
                racine.item.scroll(wheel.angleDelta.y, false);
            if (wheel.angleDelta.x !== 0)
                racine.item.scroll(wheel.angleDelta.x, true);
        }
    }

    Bulle {
        cible: racine
        visible: zone.containsMouse && !racine.menuOuvert && texte !== ""
        texte: racine.item.tooltipTitle !== "" ? racine.item.tooltipTitle : racine.nom
    }
}
