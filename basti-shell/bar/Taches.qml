import QtQuick
import Quickshell
import qs.services

// Icônes des fenêtres du bureau courant. Modèle stable (réconcilié par identifiant) pour que
// l'apparition, la disparition et le réordonnancement soient animés au lieu de tout recréer.
ListView {
    id: racine

    property var menu
    property real largeurMax: 600
    property real xActif: 0
    property bool aActif: false

    orientation: ListView.Horizontal
    interactive: contentWidth > width
    clip: contentWidth > width
    spacing: Parametres.valeur("barre.espacementIcones")
    width: Math.min(contentWidth, Math.max(0, largeurMax))
    height: Theme.hauteurBarre
    model: modele

    ListModel { id: modele }

    function champs(f) {
        return {
            "ident": f.id, "titre": f.titre ?? "", "classe": f.classe ?? "", "appli": f.appli ?? "",
            "reduite": f.reduite, "active": f.active, "dessus": f.dessus ?? false,
            "agrandissable": f.agrandissable ?? true, "pleinEcran": f.pleinEcran ?? false,
            "tous": f.bureaux.length === 0, "pid": f.pid ?? 0,
            "ferme": f.ferme ?? false, "epingle": f.epingle ?? ""
        };
    }

    readonly property var epingles: Parametres.valeur("barre.epingles")
    onEpinglesChanged: synchroniser()

    // les épinglées d'abord, dans leur ordre, avec leurs fenêtres ou une icône qui lance ; puis le reste
    function aAfficher() {
        const reste = Kwin.fenetresDuBureau.slice();
        const l = [];
        for (const id of epingles) {
            const e = Adaptatif.appliEpinglee(id);
            if (!e)
                continue;
            const siennes = reste.filter(f => Adaptatif.memeAppli(f, e));
            for (const f of siennes) {
                reste.splice(reste.indexOf(f), 1);
                l.push(Object.assign({}, f, { "epingle": id }));
            }
            if (siennes.length === 0)
                l.push({ "id": "epingle:" + id, "ferme": true, "epingle": id, "appli": e.id, "classe": e.id, "titre": e.name,
                         "reduite": false, "active": false, "bureaux": [Kwin.bureau] });
        }
        return l.concat(reste);
    }

    function synchroniser() {
        const liste = aAfficher();
        const ids = liste.map(f => f.id);
        for (let i = modele.count - 1; i >= 0; i--) {
            if (!ids.includes(modele.get(i).ident))
                modele.remove(i);
        }
        liste.forEach((f, i) => {
            let j = -1;
            for (let k = 0; k < modele.count; k++) {
                if (modele.get(k).ident === f.id) {
                    j = k;
                    break;
                }
            }
            if (j < 0) {
                modele.insert(i, champs(f));
            } else {
                if (j !== i)
                    modele.move(j, i, 1);
                const cur = modele.get(i);
                const ch = champs(f);
                // n'écrit dans le ListModel que si un champ affiché a changé (évite de réévaluer les délégués en glissant une fenêtre)
                if (cur.titre !== ch.titre || cur.reduite !== ch.reduite || cur.active !== ch.active
                        || cur.dessus !== ch.dessus || cur.pleinEcran !== ch.pleinEcran
                        || cur.tous !== ch.tous || cur.appli !== ch.appli || cur.classe !== ch.classe || cur.epingle !== ch.epingle)
                    modele.set(i, ch);
            }
        });
        aActif = liste.some(f => f.active);
    }

    Component.onCompleted: synchroniser()
    Connections {
        target: Kwin
        function onFenetresChanged() { racine.synchroniser(); }
        function onBureauChanged() { racine.synchroniser(); }
    }
    Connections {
        target: DesktopEntries
        function onApplicationsChanged() { racine.synchroniser(); }
    }

    delegate: Tache {
        menu: racine.menu
        Binding {
            target: racine
            property: "xActif"
            value: x + width / 2
            when: active
        }
    }

    add: Transition {
        ParallelAnimation {
            NumberAnimation { property: "scale"; from: 0.6; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            NumberAnimation {
                property: "y"; from: Theme.niveauAnim >= 3 ? (Theme.barreEnBas ? 10 : -10) : 0; to: 0
                duration: Theme.dureeLente; easing.type: Easing.OutBounce
            }
        }
    }
    remove: Transition {
        ParallelAnimation {
            NumberAnimation { property: "scale"; to: 0.6; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            NumberAnimation { property: "opacity"; to: 0; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }
    displaced: Transition {
        NumberAnimation { properties: "x"; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
    }
    move: displaced

    // indicateur de l'appli active (barre.indicateurAppli) : un seul trait ou point qui glisse sous l'icône
    Rectangle {
        readonly property string style: Parametres.valeur("barre.indicateurAppli")
        z: 2
        height: style === "point" ? 5 : 3
        width: style === "point" ? 5 : 18
        y: racine.height - height - (style === "point" ? 2 : 0)
        radius: height / 2
        x: racine.xActif - racine.contentX - width / 2
        color: Theme.primary
        opacity: racine.aActif && style !== "fond" ? 1 : 0

        Behavior on x {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
        Behavior on color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }
}
