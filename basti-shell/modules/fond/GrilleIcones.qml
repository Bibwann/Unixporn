import QtQuick

// Placement libre aimanté à une grille, sélection (clic, Ctrl, Maj, rectangle) et glisser des icônes.
// Ne dépend que de QtQuick : testé à la souris par tools/tests/tst_grille.qml.
Item {
    id: racine

    property var elements: []             // [{ chemin, fichier, groupe, … }] dans l'ordre de tri
    property var positions: ({})          // { fichier: [colonne, ligne] } pour les icônes déjà déplacées
    property bool parGroupe: false        // placement automatique : une nouvelle colonne par groupe
    property var selection: []            // chemins choisis
    property real celluleL: 96             // taille minimale d'une case
    property real celluleH: 98
    property int duree: 0                 // animation d'une icône vers sa case (ms)
    property color couleurCadre: "white"
    property Component tuile              // reçoit parent.element, parent.choisi, parent.survole

    signal appui
    signal ouvrir(var elements)
    signal menuElement(real x, real y)
    signal menuFond(real x, real y)
    signal deplacement(var positions)
    signal depotSur(var cible, var elements)                  // icônes lâchées sur un dossier ou une appli
    signal depotExterne(var urls, var cible, var emplacement)  // fichiers venus d'une autre appli

    readonly property int colonnes: Math.max(1, Math.floor(width / celluleL))
    readonly property int lignes: Math.max(1, Math.floor(height / celluleH))
    // pas réel : le reste de la division est réparti entre les cases, la dernière touche le bord
    readonly property real pasL: width / colonnes
    readonly property real pasH: height / lignes
    readonly property var cases: placer(elements, positions, colonnes, lignes)

    property string curseur: ""           // dernière icône choisie : départ des flèches et de Maj+clic
    property string survol: ""
    property bool glisse: false
    property point decalage: Qt.point(0, 0)
    property string vise: ""              // dossier ou appli qui recevra le dépôt en cours
    property var caseExterne: null        // case sous des fichiers venus d'une autre appli
    // déplacement en cases entières : l'aperçu n'est recalculé que lorsqu'il change
    readonly property int sautColonnes: Math.round(decalage.x / pasL)
    readonly property int sautLignes: Math.round(decalage.y / pasH)
    readonly property var apercu: {
        if (vise !== "")
            return [];
        if (glisse)
            return Object.values(destinations(sautColonnes, sautLignes));
        return caseExterne ? [caseExterne] : [];
    }

    onElementsChanged: {
        const presents = elements.map(e => e.chemin);
        const reste = selection.filter(c => presents.includes(c));
        if (reste.length !== selection.length)
            selection = reste;
    }

    // case libre la plus proche de (col, lig) ; la case elle-même si elle est libre
    function caseLibre(occupees, col, lig, nbCol, nbLig) {
        let meilleure = null;
        let distance = Infinity;
        for (let c = 0; c < nbCol; c++) {
            for (let l = 0; l < nbLig; l++) {
                const d = (c - col) * (c - col) + (l - lig) * (l - lig);
                if (d < distance && !occupees[c + "," + l]) {
                    meilleure = [c, l];
                    distance = d;
                }
            }
        }
        return meilleure ?? [nbCol - 1, nbLig - 1];
    }

    function placer(liste, memoire, nbCol, nbLig) {
        const res = {};
        const occupees = {};
        const prendre = (e, c) => {
            res[e.fichier] = c;
            occupees[c[0] + "," + c[1]] = true;
        };
        const borne = (v, max) => Math.max(0, Math.min(max - 1, v));
        for (const e of liste) {
            const p = memoire[e.fichier];
            if (p)
                prendre(e, caseLibre(occupees, borne(p[0], nbCol), borne(p[1], nbLig), nbCol, nbLig));
        }
        const libre = Object.keys(res).length === 0;
        let rang = 0;
        let groupe = null;
        for (const e of liste) {
            if (res[e.fichier])
                continue;
            if (libre && parGroupe && groupe !== null && e.groupe !== groupe && rang % nbLig !== 0)
                rang += nbLig - rang % nbLig;
            groupe = e.groupe;
            while (rang < nbCol * nbLig && occupees[Math.floor(rang / nbLig) + "," + (rang % nbLig)])
                rang++;
            prendre(e, rang < nbCol * nbLig ? [Math.floor(rang / nbLig), rang % nbLig] : [nbCol - 1, nbLig - 1]);
        }
        return res;
    }

    // zone sensible d'une icône : sa case moins une marge, pour laisser de la place au rectangle de sélection
    function zone(e) {
        const c = cases[e.fichier] ?? [0, 0];
        return Qt.rect(c[0] * pasL + 4, c[1] * pasH + 4, pasL - 8, pasH - 8);
    }

    function sous(x, y) {
        return elements.find(e => {
            const z = zone(e);
            return x >= z.x && x < z.x + z.width && y >= z.y && y < z.y + z.height;
        }) ?? null;
    }

    function choisis() {
        return elements.filter(e => selection.includes(e.chemin));
    }

    // icône qui recevrait un dépôt en (x, y) : il faut viser son centre, sinon on ne fait que ranger à côté
    function cibleSous(x, y, portes) {
        const e = sous(x, y);
        if (!e || portes.some(p => p.chemin === e.chemin))
            return null;
        const z = zone(e);
        if (Math.abs(x - z.x - z.width / 2) > z.width * 0.35 || Math.abs(y - z.y - z.height / 2) > z.height * 0.35)
            return null;
        if (e.estDossier)
            return e;
        const documents = portes.every(p => !p.estDossier && !p.estDesktop);
        return e.estDesktop && documents ? e : null;
    }

    function occupation(liste) {
        const occupees = {};
        for (const e of liste)
            occupees[cases[e.fichier][0] + "," + cases[e.fichier][1]] = true;
        return occupees;
    }

    // case d'arrivée de chaque icône choisie après un saut de (dc, dl) : sert à l'aperçu et au dépôt
    function destinations(dc, dl) {
        const occupees = occupation(elements.filter(e => !selection.includes(e.chemin)));
        const res = {};
        for (const e of choisis()) {
            const c = cases[e.fichier];
            const cible = caseLibre(occupees,
                Math.max(0, Math.min(colonnes - 1, c[0] + dc)),
                Math.max(0, Math.min(lignes - 1, c[1] + dl)), colonnes, lignes);
            res[e.fichier] = cible;
            occupees[cible[0] + "," + cible[1]] = true;
        }
        return res;
    }

    function deposer(dc, dl) {
        if (dc === 0 && dl === 0)
            return;
        deplacement(Object.assign({}, cases, destinations(dc, dl)));
    }

    function caseSous(x, y) {
        return [Math.max(0, Math.min(colonnes - 1, Math.floor(x / pasL))),
            Math.max(0, Math.min(lignes - 1, Math.floor(y / pasH)))];
    }

    // flèches : icône la plus proche dans la direction demandée
    function viser(dc, dl) {
        const depart = elements.find(e => e.chemin === curseur && selection.includes(e.chemin));
        let cible = null;
        if (!depart) {
            cible = elements[0] ?? null;
        } else {
            const o = cases[depart.fichier];
            let score = Infinity;
            for (const e of elements) {
                const c = cases[e.fichier];
                const avance = (c[0] - o[0]) * dc + (c[1] - o[1]) * dl;
                const ecart = Math.abs((c[0] - o[0]) * dl) + Math.abs((c[1] - o[1]) * dc);
                if (avance > 0 && avance + 2 * ecart < score) {
                    cible = e;
                    score = avance + 2 * ecart;
                }
            }
        }
        if (cible) {
            selection = [cible.chemin];
            curseur = cible.chemin;
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_A && (event.modifiers & Qt.ControlModifier))
            selection = elements.map(e => e.chemin);
        else if (event.key === Qt.Key_Escape)
            selection = [];
        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && selection.length > 0)
            ouvrir(choisis());
        else if (event.key === Qt.Key_Left)
            viser(-1, 0);
        else if (event.key === Qt.Key_Right)
            viser(1, 0);
        else if (event.key === Qt.Key_Up)
            viser(0, -1);
        else if (event.key === Qt.Key_Down)
            viser(0, 1);
        else
            return;
        event.accepted = true;
    }

    MouseArea {
        id: souris

        property var presse: null         // icône sous l'appui, null sur le fond
        property point origine: Qt.point(0, 0)
        property var avant: []            // sélection conservée par un rectangle tracé avec Ctrl
        property bool bouge: false
        property bool reduire: false      // clic simple sur une sélection multiple : ne garder que l'icône au relâchement

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        preventStealing: true
        cursorShape: racine.glisse ? Qt.ClosedHandCursor : (racine.survol !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor)

        onPressed: mouse => {
            racine.appui();
            racine.forceActiveFocus();
            const e = racine.sous(mouse.x, mouse.y);
            const ctrl = mouse.modifiers & Qt.ControlModifier;
            presse = e;
            origine = Qt.point(mouse.x, mouse.y);
            bouge = false;
            reduire = false;
            if (mouse.button === Qt.RightButton) {
                if (!e) {
                    racine.selection = [];
                    racine.menuFond(mouse.x, mouse.y);
                } else {
                    if (!racine.selection.includes(e.chemin))
                        racine.selection = [e.chemin];
                    racine.curseur = e.chemin;
                    racine.menuElement(mouse.x, mouse.y);
                }
                return;
            }
            if (!e) {
                avant = ctrl ? racine.selection : [];
                racine.selection = avant;
                return;
            }
            const choisie = racine.selection.includes(e.chemin);
            if (ctrl) {
                racine.selection = choisie ? racine.selection.filter(c => c !== e.chemin) : racine.selection.concat([e.chemin]);
                if (choisie)
                    presse = null;
            } else if (mouse.modifiers & Qt.ShiftModifier) {
                const ordre = racine.elements.map(x => x.chemin);
                const a = Math.max(0, ordre.indexOf(racine.curseur));
                const b = ordre.indexOf(e.chemin);
                racine.selection = ordre.slice(Math.min(a, b), Math.max(a, b) + 1);
                return;
            } else if (!choisie) {
                racine.selection = [e.chemin];
            } else {
                reduire = true;
            }
            racine.curseur = e.chemin;
        }

        onPositionChanged: mouse => {
            racine.survol = racine.sous(mouse.x, mouse.y)?.chemin ?? "";
            if (!(pressedButtons & Qt.LeftButton))
                return;
            const dx = mouse.x - origine.x;
            const dy = mouse.y - origine.y;
            if (!bouge && Math.abs(dx) + Math.abs(dy) < 8)
                return;
            bouge = true;
            if (presse) {
                racine.glisse = true;
                racine.decalage = Qt.point(dx, dy);
                racine.vise = racine.cibleSous(mouse.x, mouse.y, racine.choisis())?.chemin ?? "";
            } else {
                cadre.visible = true;
                cadre.x = Math.min(origine.x, mouse.x);
                cadre.y = Math.min(origine.y, mouse.y);
                cadre.width = Math.abs(dx);
                cadre.height = Math.abs(dy);
                const dedans = racine.elements.filter(e => {
                    const z = racine.zone(e);
                    return z.x < cadre.x + cadre.width && z.x + z.width > cadre.x
                        && z.y < cadre.y + cadre.height && z.y + z.height > cadre.y;
                }).map(e => e.chemin);
                racine.selection = avant.concat(dedans.filter(c => !avant.includes(c)));
            }
        }

        onReleased: mouse => {
            if (racine.glisse) {
                const dc = racine.sautColonnes;
                const dl = racine.sautLignes;
                racine.glisse = false;
                racine.decalage = Qt.point(0, 0);
                racine.vise = "";
                const portes = racine.choisis();
                const cible = racine.cibleSous(mouse.x, mouse.y, portes);
                if (cible)
                    racine.depotSur(cible, portes);
                else
                    racine.deposer(dc, dl);
            } else if (reduire && !bouge && presse) {
                racine.selection = [presse.chemin];
            }
            cadre.visible = false;
        }

        onCanceled: {
            racine.vise = "";
            racine.glisse = false;
            racine.decalage = Qt.point(0, 0);
            cadre.visible = false;
        }

        onExited: racine.survol = ""

        onDoubleClicked: mouse => {
            const e = racine.sous(mouse.x, mouse.y);
            if (e && mouse.button === Qt.LeftButton && !(mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)))
                racine.ouvrir([e]);
        }
    }

    DropArea {
        anchors.fill: parent
        keys: ["text/uri-list"]
        onPositionChanged: drag => {
            racine.vise = racine.cibleSous(drag.x, drag.y, [])?.chemin ?? "";
            const c = racine.caseSous(drag.x, drag.y);
            const libre = racine.caseLibre(racine.occupation(racine.elements), c[0], c[1], racine.colonnes, racine.lignes);
            if (String(libre) !== String(racine.caseExterne))
                racine.caseExterne = libre;
        }
        onExited: {
            racine.vise = "";
            racine.caseExterne = null;
        }
        onDropped: drop => {
            racine.vise = "";
            racine.caseExterne = null;
            if (!drop.hasUrls)
                return;
            const cible = racine.cibleSous(drop.x, drop.y, []);
            // toujours une copie : la source n'est jamais supprimée
            drop.accept(Qt.CopyAction);
            racine.depotExterne(drop.urls.map(u => String(u)), cible, racine.caseSous(drop.x, drop.y));
        }
    }

    // emplacements d'arrivée, dessinés sous les icônes ; le modèle est un nombre pour qu'ils glissent d'une case à l'autre
    Repeater {
        model: racine.apercu.length

        delegate: Rectangle {
            required property int index
            readonly property var emplacement: racine.apercu[index] ?? [0, 0]

            objectName: "apercu"
            x: emplacement[0] * racine.pasL + 4
            y: emplacement[1] * racine.pasH + 4
            width: racine.pasL - 8
            height: racine.pasH - 8
            radius: 12
            color: Qt.alpha(racine.couleurCadre, 0.22)
            border.width: 2
            border.color: racine.couleurCadre

            Behavior on x {
                NumberAnimation { duration: racine.duree / 2; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                NumberAnimation { duration: racine.duree / 2; easing.type: Easing.OutCubic }
            }
        }
    }

    Repeater {
        model: racine.elements

        delegate: Loader {
            required property var modelData
            readonly property var element: modelData
            readonly property bool choisi: racine.selection.includes(modelData.chemin)
            readonly property bool survole: racine.survol === modelData.chemin
            readonly property bool porte: racine.glisse && choisi
            readonly property bool vise: racine.vise === modelData.chemin
            readonly property var emplacement: racine.cases[modelData.fichier] ?? [0, 0]

            x: emplacement[0] * racine.pasL + (porte ? racine.decalage.x : 0)
            y: emplacement[1] * racine.pasH + (porte ? racine.decalage.y : 0)
            z: porte ? 2 : 0
            width: racine.pasL
            height: racine.pasH
            opacity: porte ? 0.8 : 1
            sourceComponent: racine.tuile

            Behavior on x {
                enabled: !porte
                NumberAnimation { duration: racine.duree; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                enabled: !porte
                NumberAnimation { duration: racine.duree; easing.type: Easing.OutCubic }
            }
        }
    }

    Rectangle {
        id: cadre
        visible: false
        z: 3
        color: Qt.alpha(racine.couleurCadre, 0.18)
        border.width: 1
        border.color: racine.couleurCadre
        radius: 4
    }
}
