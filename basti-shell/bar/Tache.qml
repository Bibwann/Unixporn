import QtQuick
import Quickshell
import qs.services

Item {
    id: racine

    // champs du ListModel de Taches
    required property string ident
    required property string titre
    required property string classe
    required property string appli
    required property bool reduite
    required property bool active
    required property bool dessus
    required property bool agrandissable
    required property bool pleinEcran
    required property bool tous
    required property int pid
    required property bool ferme        // appli épinglée sans fenêtre sur ce bureau
    required property string epingle    // son identifiant épinglé, "" sinon

    property var menu

    readonly property int tailleIcone: Parametres.valeur("barre.tailleIcones")
    readonly property bool surFond: Parametres.valeur("barre.indicateurAppli") === "fond"

    implicitWidth: tailleIcone + 18
    implicitHeight: Theme.hauteurBarre

    readonly property var fenetreBrute: ({ "appli": appli, "classe": classe })
    readonly property bool menuOuvert: menu !== undefined && menu !== null && menu.ouvert && menu.cible === racine

    // une fenêtre sur un autre bureau est rappelée ; sinon l'appli est lancée
    function ouvrirEpinglee() {
        const e = Adaptatif.appliEpinglee(epingle);
        if (!e)
            return;
        const ailleurs = Kwin.fenetres.find(w => Adaptatif.memeAppli(w, e));
        if (ailleurs) {
            Kwin.activer(ailleurs.id);
            return;
        }
        Etat.lancerEntree(e);
        attente.restart();
    }

    function entreesEpingle(e) {
        const id = racine.epingle || e?.id;
        if (!id)
            return [];
        if (!racine.epingle)
            return [{ "icone": "keep", "texte": "Épingler à la barre", "action": () => Parametres.epingler(id, true) }];
        return [
            { "icone": "keep_off", "texte": "Désépingler", "action": () => Parametres.epingler(id, false) },
            { "icone": "chevron_left", "texte": "Avancer", "action": () => Parametres.deplacerEpingle(id, -1) },
            { "icone": "chevron_right", "texte": "Reculer", "action": () => Parametres.deplacerEpingle(id, 1) }
        ];
    }

    function montrerMenu(l) {
        racine.menu.cible = racine;
        racine.menu.ouvrir(racine, l, 0, racine.height + 4);
    }

    function ouvrirMenu() {
        if (ferme) {
            montrerMenu([{ "icone": "open_in_new", "texte": "Ouvrir", "action": () => ouvrirEpinglee() }, { "sep": true }]
                .concat(entreesEpingle(null)));
            return;
        }
        const f = Kwin.fenetres.find(w => w.id === racine.ident);
        if (!f)
            return;
        const e = Adaptatif.entree(f);
        const l = [];
        if (e) {
            l.push({ "icone": "add_box", "texte": "Nouvelle fenêtre", "action": () => Etat.lancerEntree(e) });
            l.push(...entreesEpingle(e));
            l.push({ "sep": true });
        }
        l.push({
            "icone": f.reduite ? "open_in_full" : "minimize",
            "texte": f.reduite ? "Restaurer" : "Réduire",
            "action": () => f.reduite ? Kwin.activer(f.id) : Kwin.reduire(f.id)
        });
        if (f.agrandissable)
            l.push({ "icone": "crop_square", "texte": "Agrandir", "action": () => Kwin.action("agrandir", f.id) });
        l.push({ "icone": "fullscreen", "texte": "Plein écran", "coche": f.pleinEcran, "action": () => Kwin.action("pleinEcran", f.id) });
        l.push({ "icone": "push_pin", "texte": "Toujours au-dessus", "coche": f.dessus, "action": () => Kwin.action("dessus", f.id) });
        const tous = f.bureaux.length === 0;
        l.push({ "icone": "select_all", "texte": "Sur tous les bureaux", "coche": tous, "action": () => Kwin.action("tousBureaux", f.id) });
        if (Kwin.bureaux.length > 1) {
            l.push({
                "icone": "drive_file_move",
                "texte": "Déplacer vers le bureau",
                "sous": Kwin.bureaux.map(b => ({
                    "icone": "desktop_windows",
                    "texte": b.nom,
                    "coche": f.bureaux.length === 1 && f.bureaux[0] === b.id,
                    "action": () => Kwin.versBureau(f.id, b.id)
                }))
            });
        }
        l.push({ "sep": true });
        l.push({ "icone": "close", "texte": "Fermer", "action": () => Kwin.fermer(f.id) });
        l.push({ "icone": "dangerous", "texte": "Forcer la fermeture", "danger": true, "confirmer": true, "action": () => Kwin.tuer(f.pid) });
        montrerMenu(l);
    }

    function cheminIcone() {
        return Adaptatif.iconeAppli(fenetreBrute);
    }

    Rectangle {
        anchors.centerIn: parent
        width: racine.tailleIcone + 12
        height: width
        radius: (zone.containsMouse || racine.menuOuvert) ? Theme.rayonMoyen : Theme.rayonPetit
        color: racine.menuOuvert ? Theme.primaryContainer : (zone.containsMouse ? Theme.surfaceContainerHigh : (racine.surFond && racine.active ? Theme.primaryContainer : "transparent"))
        clip: true

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        Behavior on radius {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }

        Ondulation { id: onde }
    }

    Image {
        id: icone
        anchors.centerIn: parent
        width: racine.tailleIcone
        height: racine.tailleIcone
        asynchronous: true
        cache: false    // voir Adaptatif.icone
        sourceSize: Qt.size(racine.tailleIcone * 2, racine.tailleIcone * 2)
        source: racine.cheminIcone()
        opacity: racine.reduite ? 0.4 : racine.ferme ? 0.72 : 1
        // en cours de lancement : l'icône sautille, dix secondes au plus
        transform: Translate { id: saut }
        SequentialAnimation {
            id: attente
            loops: 14
            NumberAnimation { target: saut; property: "y"; to: -6; duration: 240; easing.type: Easing.OutQuad }
            NumberAnimation { target: saut; property: "y"; to: 0; duration: 420; easing.type: Easing.OutBounce }
        }
        scale: zone.pressed ? 0.88 : (zone.containsMouse && Theme.niveauAnim >= 3 ? 1.22 : 1)
        transformOrigin: Item.Bottom

        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => onde.declencher(mouse.x, mouse.y)
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                racine.ouvrirMenu();
            else if (racine.ferme) {
                if (mouse.button === Qt.LeftButton)
                    racine.ouvrirEpinglee();
            } else if (mouse.button === Qt.MiddleButton)
                Kwin.fermer(racine.ident);
            else if (racine.active)
                Kwin.reduire(racine.ident);
            else
                Kwin.activer(racine.ident);
        }
    }

    Bulle {
        cible: racine
        visible: zone.containsMouse && !racine.menuOuvert
        texte: racine.titre
    }
}
