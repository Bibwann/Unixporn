import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.tableau
import qs.services

// Les bulles posées sur le bureau (infos et commandes, voir services/Catalogue.qml). Des bulles proches forment
// un amas : tirer la plus grosse l'emmène, comme porté par le vent ; tirer une autre la sort de l'amas. Au
// lâcher elles s'écartent pour ne pas se recouvrir et s'aimantent aux bords. Une bulle bloquée ne bouge jamais.
// Au repos, chaque bulle est une
// fenêtre à sa taille ; pendant un mouvement, elles volent dans un calque qui laisse passer les clics.
Scope {
    id: racine

    readonly property var ecran: Quickshell.screens[0]
    readonly property int marge: 10
    readonly property bool decouvert: !Kwin.verrouille && (Kwin.bureauAffiche || !Kwin.bureauCouvert)
    // un jeu ou une vidéo en plein écran : les bulles de premier plan passeraient par-dessus
    readonly property bool pleinEcran: Kwin.fenetresDuBureau.some(f => f.active && f.pleinEcran)
    // des mesures à lire : une bulle d'information visible
    readonly property bool mesure: !Kwin.verrouille && !pleinEcran && Flottants.bulles.some(t => Catalogue.entree(t).mesure
        && (decouvert || Flottants.reglages[t]?.dessus))

    property bool inscrite: false
    function inscrire(oui) {
        if (oui === inscrite)
            return;
        inscrite = oui;
        Mesures.clients += oui ? 1 : -1;
    }
    onMesureChanged: inscrire(mesure)
    Component.onCompleted: {
        inscrire(mesure);
        Qt.callLater(placerNouvelles);
    }
    Component.onDestruction: inscrire(false)

    // ——— mouvement ———
    property string saisie: ""          // bulle tenue par la souris
    property bool envol: false          // les bulles sont dans le calque
    property real temps: 0
    property real calme: 0
    readonly property int jeu: 8        // espace gardé entre deux bulles (px)
    readonly property int portee: 60    // jusqu'à cet écart, deux bulles font partie du même amas

    function bulle(cle) {
        return fenetres.instances.find(f => f.cle === cle) ?? null;
    }

    function borneX(x, d) {
        return Math.max(0, Math.min(x, ecran.width - d));
    }
    function borneY(y, d) {
        const barre = Theme.hauteurBarre + (Parametres.valeur("barre.forme") === "flottante" ? Theme.espaceMoyen : 0);
        const haut = Theme.barreEnBas ? 0 : barre;
        return Math.max(haut, Math.min(y, ecran.height - (Theme.barreEnBas ? barre : 0) - d));
    }

    // résolution ou échelle changée : chaque bulle revient dans l'écran
    readonly property string format: ecran.width + "x" + ecran.height
    onFormatChanged: {
        for (const f of fenetres.instances)
            f.replacer();
    }
    // près d'un bord, la bulle s'y range avec une petite marge
    function aimante(v, borne, d) {
        const min = borne(-1e6, d) + 12, max = borne(1e6, d) - 12;
        return v < min + 16 ? min : v > max - 16 ? max : v;
    }

    readonly property string style: Parametres.valeur("bulles.style")
    readonly property bool ronds: style === "bulles" || style === "gouttes"

    // écart entre deux bords ; négatif quand ils se recouvrent
    function ecartEntre(a, ax, ay, b, bx, by) {
        const aw = a.larg ?? a.d, ah = a.haut ?? a.d;
        const bw = b.larg ?? b.d, bh = b.haut ?? b.d;
        const dx = ax + aw / 2 - bx - bw / 2, dy = ay + ah / 2 - by - bh / 2;
        if (ronds && !a.estTerminal && !b.estTerminal)
            return Math.hypot(dx, dy) - (aw + bw) / 2;
        return Math.max(Math.abs(dx) - (aw + bw) / 2, Math.abs(dy) - (ah + bh) / 2);
    }
    onStyleChanged: {
        // au démarrage, aucune bulle n'est encore là : décoller maintenant les empêcherait de prendre leur place
        if (!(fenetres.instances.length > 0))
            return;
        decoller();
        ordonner(null);
    }

    // les bulles reliées à celle-ci de proche en proche
    function amas(depart) {
        const dedans = [depart];
        for (let i = 0; i < dedans.length; i++) {
            const a = dedans[i];
            for (const b of fenetres.instances) {
                if (b.suit && !b.fige && dedans.indexOf(b) < 0 && ecartEntre(a, a.px, a.py, b, b.px, b.py) < portee)
                    dedans.push(b);
            }
        }
        return dedans;
    }

    function decoller() {
        pose.stop();
        if (!envol) {
            for (const f of fenetres.instances) {
                f.cibleX = f.px;
                f.cibleY = f.py;
            }
        }
        envol = true;
        calme = 0;
    }

    function saisir(f) {
        decoller();
        saisie = f.cle;
        const groupe = amas(f);
        const mene = groupe.every(b => b.d <= f.d);
        let rang = 0;
        for (const b of fenetres.instances) {
            b.membre = mene && b !== f && groupe.indexOf(b) >= 0;
            if (b.membre) {
                b.ecartX = b.px - f.px;
                b.ecartY = b.py - f.py;
                b.rang_vent = rang++;
            }
        }
        f.cibleX = f.px;
        f.cibleY = f.py;
    }

    // repousse les cibles qui se recouvrent ; `fixe` ne bouge pas
    function ordonner(fixe) {
        const l = fenetres.instances;
        for (let tour = 0; tour < 40; tour++) {
            let bouge = false;
            for (let i = 0; i < l.length; i++) {
                for (let j = i + 1; j < l.length; j++) {
                    const a = l[i], b = l[j];
                    const manque = jeu - ecartEntre(a, a.cibleX, a.cibleY, b, b.cibleX, b.cibleY);
                    if (manque <= 0.5)
                        continue;
                    let dx = b.cibleX + b.d / 2 - a.cibleX - a.d / 2, dy = b.cibleY + b.d / 2 - a.cibleY - a.d / 2;
                    if (Math.abs(dx) + Math.abs(dy) < 1)
                        dx = 1;
                    // des carrés se séparent par le côté où ils se recouvrent le moins
                    if (!ronds) {
                        if (Math.abs(dx) >= Math.abs(dy))
                            dy = 0;
                        else
                            dx = 0;
                    }
                    const n = Math.hypot(dx, dy);
                    const aFixe = a === fixe || a.fige, bFixe = b === fixe || b.fige;
                    if (aFixe && bFixe)
                        continue;
                    const pa = aFixe ? 0 : bFixe ? 1 : 0.5;
                    a.cibleX = borneX(a.cibleX - dx / n * manque * pa, a.d);
                    a.cibleY = borneY(a.cibleY - dy / n * manque * pa, a.d);
                    b.cibleX = borneX(b.cibleX + dx / n * manque * (1 - pa), b.d);
                    b.cibleY = borneY(b.cibleY + dy / n * manque * (1 - pa), b.d);
                    bouge = true;
                }
            }
            if (!bouge)
                return;
        }
    }

    function lacher(f) {
        // un peu d'élan, puis l'aimant des bords ; l'amas retrouve sa forme autour de la place d'arrivée
        const x = aimante(borneX(f.cibleX + f.vx * 0.12, f.d), borneX, f.d);
        const y = aimante(borneY(f.cibleY + f.vy * 0.12, f.d), borneY, f.d);
        f.cibleX = x;
        f.cibleY = y;
        for (const b of fenetres.instances) {
            if (b.membre) {
                b.cibleX = borneX(x + b.ecartX, b.d);
                b.cibleY = borneY(y + b.ecartY, b.d);
                b.membre = false;
            }
        }
        ordonner(f);
        saisie = "";
    }

    function atterrir() {
        const places = {};
        for (const f of fenetres.instances) {
            f.vx = 0;
            f.vy = 0;
            f.px = f.cibleX;
            f.py = f.cibleY;
            places[f.cle] = { "x": Math.round(f.px), "y": Math.round(f.py) };
        }
        Flottants.noterBulles(places);
        pose.start();
    }

    // une image : chaque bulle rejoint sa cible ; l'amas emmené vise sa place près de la bulle tenue
    function avancer(dt) {
        temps += dt;
        const m = bulle(saisie);
        const allure = m ? Math.hypot(m.vx, m.vy) : 0;
        let agitation = 0;
        for (const f of fenetres.instances) {
            let cx = f.cibleX, cy = f.cibleY, vif = 0;
            if (f.membre && m) {
                // la houle du vent : un balancement en travers, qui s'éteint avec la vitesse
                const houle = Theme.bullesSavon && allure > 40 ? Math.sin(temps * 5 + f.rang_vent * 1.9) * Math.min(allure, 900) * 0.022 : 0;
                cx = borneX(m.px + f.ecartX - (houle ? m.vy / allure * houle : 0), f.larg);
                cy = borneY(m.py + f.ecartY + (houle ? m.vx / allure * houle : 0), f.haut);
                // plus une bulle est loin dans la file, plus elle traîne
                vif = 170 - (f.rang_vent % 6) * 20;
            }
            // un ressort : la bulle part et arrive en douceur, et dépasse à peine sa place
            const raideur = f === m ? 520 : f.membre ? vif : 130;
            const frein = 2 * (f === m ? 1 : 0.74) * Math.sqrt(raideur);
            const pas = Math.ceil(dt / 0.008), h = dt / pas;
            let x = f.px, y = f.py, vx = f.vx, vy = f.vy;
            for (let i = 0; i < pas; i++) {
                vx += (raideur * (cx - x) - frein * vx) * h;
                vy += (raideur * (cy - y) - frein * vy) * h;
                x += vx * h;
                y += vy * h;
            }
            f.vx = vx;
            f.vy = vy;
            f.px = x;
            f.py = y;
            const v = Math.hypot(f.vx, f.vy);
            agitation = Math.max(agitation, v, Math.hypot(cx - x, cy - y) * 20);
        }
        if (saisie === "" && agitation < 14) {
            calme += dt;
            if (calme > 0.12)
                atterrir();
        } else {
            calme = 0;
        }
    }

    // les bulles tout juste ajoutées prennent la première place libre
    function placerNouvelles() {
        const posees = fenetres.instances.filter(f => (f.reglage.x ?? -1) >= 0);
        const places = {};
        for (const f of fenetres.instances.filter(f => (f.reglage.x ?? -1) < 0)) {
            let choix = [borneX(ecran.width / 2 - f.larg / 2, f.larg), borneY(120, f.haut)];
            recherche: for (let x = 90; x < ecran.width - f.larg; x += 36) {
                for (let y = Theme.hauteurBarre + 40; y < ecran.height - f.haut - 60; y += 36) {
                    if (posees.every(b => ecartEntre(f, x, y, b, b.px, b.py) >= jeu + 6)) {
                        choix = [x, y];
                        break recherche;
                    }
                }
            }
            f.px = choix[0];
            f.py = choix[1];
            f.ancrer();
            posees.push(f);
            places[f.cle] = { "x": Math.round(f.px), "y": Math.round(f.py) };
        }
        if (Object.keys(places).length > 0)
            Flottants.noterBulles(places);
    }

    // ranger des bulles : elles éclatent en micro-bulles puis quittent le bureau
    property var partantes: []
    function eclater(types) {
        partantes = partantes.concat(types);
        if (!Theme.bullesSavon) {
            retirerPartantes();
            return;
        }
        decoller();
        eclatement.restart();
    }
    function retirerPartantes() {
        const l = partantes;
        partantes = [];
        envol = false;
        saisie = "";
        Flottants.retirer(l);
    }

    Connections {
        target: Flottants
        function onFermeture(types) { racine.eclater(types); }
        function onBullesChanged() { Qt.callLater(racine.placerNouvelles); }
    }

    FrameAnimation {
        running: racine.envol && !pose.running && !eclatement.running
        onTriggered: racine.avancer(Math.min(0.05, Math.max(0.001, frameTime)))
    }

    // les petites fenêtres rejoignent les bulles avant qu'elles y retournent
    SequentialAnimation {
        id: pose
        ScriptAction { script: { for (const f of fenetres.instances) f.ancrer(); } }
        PauseAnimation { duration: 48 }
        ScriptAction { script: racine.envol = false }
    }

    SequentialAnimation {
        id: eclatement
        PauseAnimation { duration: 40 }
        ScriptAction {
            script: {
                for (const f of fenetres.instances.filter(f => racine.partantes.indexOf(f.cle) >= 0)) {
                    sillage.gerbe(f.px + f.d / 2, f.py + f.d / 2, f.d / 2);
                    f.eclatee = true;
                }
            }
        }
        PauseAnimation { duration: 700 }
        ScriptAction { script: racine.retirerPartantes() }
    }

    PanelWindow {
        id: calque

        screen: racine.ecran
        visible: racine.envol && !racine.pleinEcran
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dock"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        Sillage {
            id: sillage
            anchors.fill: parent
        }
    }

    Variants {
        id: fenetres
        model: Flottants.bulles

        PanelWindow {
            id: fenetre

            required property string modelData
            readonly property string cle: modelData
            readonly property var reglage: Flottants.reglages[cle] ?? ({})
            property int tailleVive: 0       // pendant qu'on tire la poignée de taille
            readonly property bool estTerminal: cle === "terminal"
            readonly property int d: tailleVive > 0 ? tailleVive : (reglage.taille ?? Catalogue.entree(cle).taille)
            readonly property int larg: estTerminal ? Math.round(d * 1.48) : d
            readonly property int haut: d
            readonly property bool suit: reglage.suit !== false
            readonly property bool dessus: reglage.dessus ?? false
            readonly property bool fige: reglage.fige ?? false     // bloquée sur place
            readonly property int rang: Math.max(0, Flottants.bulles.indexOf(cle))
            property real ecartX: 0
            property real ecartY: 0
            property bool membre: false      // emportée par la bulle tenue
            property int rang_vent: 0

            property real px: 0
            property real py: 0
            property real cibleX: 0
            property real cibleY: 0
            property real vx: 0
            property real vy: 0
            property int ancreX: 0
            property int ancreY: 0
            property bool eclatee: false

            function ancrer() {
                ancreX = Math.round(px);
                ancreY = Math.round(py);
            }

            function replacer() {
                if (racine.envol || (reglage.x ?? -1) < 0)
                    return;
                px = racine.borneX(reglage.x, larg);
                py = racine.borneY(reglage.y, haut);
                ancrer();
            }

            Component.onCompleted: replacer()
            Connections {
                target: Flottants
                function onReglagesChanged() { fenetre.replacer(); }
            }

            // Apparue directement dans la couche du bas, une fenêtre passe sous celle des icônes (montée là par la vidéo
            // de fond) ; en y descendant depuis le dessus, elle se place devant. Chaque widget naît donc au-dessus.
            property bool pose: false
            onBackingWindowVisibleChanged: {
                pose = false;
                if (backingWindowVisible)
                    descente.restart();
            }
            Timer {
                id: descente
                interval: 150
                onTriggered: fenetre.pose = true
            }

            screen: racine.ecran
            visible: !racine.pleinEcran
            anchors { top: true; left: true }
            margins { left: ancreX - racine.marge; top: ancreY - racine.marge }
            implicitWidth: larg + 2 * racine.marge
            implicitHeight: haut + 2 * racine.marge
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: fenetre.dessus || !fenetre.pose ? WlrLayer.Overlay : WlrLayer.Bottom
            WlrLayershell.namespace: "dock"
            WlrLayershell.keyboardFocus: fenetre.cle === "terminal" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            // au repos seul le disque prend les clics ; survolée, ses coins aussi, où se posent les boutons
            mask: Region { item: survol.hovered ? fenetre.contentItem : cadre }

            Item {
                id: cadre
                x: racine.marge
                y: racine.marge
                width: fenetre.larg
                height: fenetre.haut
            }

            MouseArea {
                property real departX: 0
                property real departY: 0
                property real origineX: 0
                property real origineY: 0

                anchors.fill: cadre
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: pressed && !fenetre.fige ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                // ce que fait l'appui : "anneau" et "hauteur" règlent la valeur, "" déplace
                property string reglage: ""
                property real niveauDepart: 0
                property real hauteurDepart: 0

                // position sur l'anneau : 0 en haut, 1 après un tour
                function tour(souris) {
                    const a = Math.atan2(souris.x - width / 2, height / 2 - souris.y) / (2 * Math.PI);
                    return a < 0 ? a + 1 : a;
                }
                // position le long du curseur d'un widget (voir Widget.qml)
                function le_long(souris) {
                    const marge = width * (racine.style === "gouttes" ? 0.24 : 0.14);
                    return (souris.x - marge) / (width - 2 * marge);
                }
                property bool tiree: false
                property real cran: 0
                onWheel: souris => {
                    cran += souris.angleDelta.y;
                    if (Math.abs(cran) < 120)
                        return;
                    Catalogue.molette(fenetre.cle, Math.sign(cran));
                    cran = 0;
                }
                onClicked: souris => {
                    if (souris.button === Qt.RightButton)
                        Etat.ouvrirOnglet("Bulles");
                    else if (!tiree)
                        Catalogue.actionner(fenetre.cle);
                }
                onPressed: souris => {
                    tiree = false;
                    reglage = "";
                    if (souris.button === Qt.RightButton)
                        return;
                    savon.secouer(0.55);
                    if (Catalogue.reglable(fenetre.cle) && racine.style !== "bulles") {
                        // widgets : le bas porte un curseur qu'on tire de gauche à droite
                        reglage = souris.y > height * 0.70 ? "barre" : fenetre.fige ? "hauteur" : "";
                        niveauDepart = Catalogue.niveau(fenetre.cle);
                        hauteurDepart = souris.y;
                        if (reglage === "barre") {
                            tiree = true;
                            Catalogue.fixer(fenetre.cle, le_long(souris));
                            return;
                        }
                    } else if (Catalogue.reglable(fenetre.cle)) {
                        const loin = Math.hypot(souris.x - width / 2, souris.y - height / 2) > width * 0.31;
                        // bloquée, elle ne se déplace pas : tirer vers le haut ou le bas règle aussi
                        reglage = loin ? "anneau" : fenetre.fige ? "hauteur" : "";
                        niveauDepart = Catalogue.niveau(fenetre.cle);
                        hauteurDepart = souris.y;
                        if (reglage === "anneau") {
                            tiree = true;
                            Catalogue.fixer(fenetre.cle, tour(souris));
                            return;
                        }
                    }
                    departX = souris.x + fenetre.ancreX;
                    departY = souris.y + fenetre.ancreY;
                    origineX = fenetre.px;
                    origineY = fenetre.py;
                    if (racine.envol) {          // rattrapée au vol
                        tiree = true;
                        racine.saisir(fenetre);
                    }
                }
                onPositionChanged: souris => {
                    if (!(pressedButtons & Qt.LeftButton))
                        return;
                    if (reglage === "anneau") {
                        let v = tour(souris);
                        const avant = Catalogue.niveau(fenetre.cle);
                        // passer le haut de l'anneau ne saute pas d'un bout à l'autre
                        if (Math.abs(v - avant) > 0.5)
                            v = avant > 0.5 ? 1 : 0;
                        Catalogue.fixer(fenetre.cle, v);
                        return;
                    }
                    if (reglage === "barre") {
                        Catalogue.fixer(fenetre.cle, le_long(souris));
                        return;
                    }
                    if (reglage === "hauteur") {
                        if (!tiree && Math.abs(souris.y - hauteurDepart) < 4)
                            return;
                        tiree = true;
                        Catalogue.fixer(fenetre.cle, niveauDepart + (hauteurDepart - souris.y) / 180);
                        return;
                    }
                    if (fenetre.fige)
                        return;
                    const dx = souris.x + fenetre.ancreX - departX;
                    const dy = souris.y + fenetre.ancreY - departY;
                    if (racine.saisie !== fenetre.cle) {
                        if (Math.abs(dx) + Math.abs(dy) < 5)
                            return;
                        tiree = true;
                        racine.saisir(fenetre);
                    }
                    fenetre.cibleX = racine.borneX(origineX + dx, fenetre.larg);
                    fenetre.cibleY = racine.borneY(origineY + dy, fenetre.haut);
                }
                onReleased: {
                    if (racine.saisie === fenetre.cle)
                        racine.lacher(fenetre);
                }
                onCanceled: {
                    if (racine.saisie === fenetre.cle)
                        racine.lacher(fenetre);
                }
            }

            HoverHandler {
                id: survol
                parent: corps
            }

            Item {
                id: corps

                readonly property bool dehors: racine.envol && calque.backingWindowVisible

                parent: dehors ? calque.contentItem : fenetre.contentItem
                // calés sur le pixel de l'écran : à cheval entre deux, textes et liserés tremblent
                readonly property real pas: racine.ecran.devicePixelRatio
                x: dehors ? Math.round((fenetre.px - racine.marge) * pas) / pas : 0
                y: dehors ? Math.round((fenetre.py - racine.marge) * pas) / pas : 0
                width: fenetre.larg + 2 * racine.marge
                height: fenetre.haut + 2 * racine.marge
                visible: !fenetre.eclatee

                Visuel {
                    id: savon

                    x: racine.marge
                    y: racine.marge
                    width: fenetre.larg
                    height: fenetre.haut
                    style: racine.style
                    type: fenetre.cle
                    infos: Catalogue.montrer(fenetre.cle)
                    image: fenetre.cle === "lecture" ? Catalogue.pochette : ""
                    survol: survol.hovered
                    vitesseX: fenetre.vx
                    vitesseY: fenetre.vy
                    reglable: Catalogue.reglable(fenetre.cle)
                    // chaque widget naît à son tour
                    SequentialAnimation on opacity {
                        running: Theme.niveauAnim > 0
                        PropertyAction { value: 0 }
                        PauseAnimation { duration: fenetre.rang * 55 }
                        NumberAnimation { to: 1; duration: Theme.dureeNormale }
                    }
                }

                BoutonCarte {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    montre: survol.hovered
                    icone: fenetre.fige ? "lock" : "lock_open"
                    enfonce: fenetre.fige
                    onClique: Flottants.noterBulle(fenetre.cle, { "fige": !fenetre.fige })
                }
                BoutonCarte {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    montre: survol.hovered
                    icone: "push_pin"
                    enfonce: fenetre.dessus
                    onClique: Flottants.noterBulle(fenetre.cle, { "dessus": !fenetre.dessus })
                }
                BoutonCarte {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    montre: survol.hovered
                    icone: "close"
                    onClique: racine.eclater([fenetre.cle])
                }

                // poignée de taille, en bas à droite : le coin haut gauche reste fixe pendant qu'on la tire
                Rectangle {
                    z: 3
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: 24
                    height: 24
                    radius: 12
                    color: surPoignee.hovered || poignee.pressed ? Theme.primaryContainer : Theme.surfaceContainerHighest
                    opacity: survol.hovered || poignee.pressed ? 1 : 0
                    visible: opacity > 0 && !racine.envol

                    Text {
                        anchors.centerIn: parent
                        text: "open_in_full"
                        color: Theme.texte
                        font.family: Theme.policeIcones
                        font.pixelSize: 13
                        rotation: 90
                    }

                    HoverHandler { id: surPoignee }

                    MouseArea {
                        id: poignee
                        property real depart: 0
                        property int taille: 0
                        anchors.fill: parent
                        preventStealing: true
                        cursorShape: Qt.SizeFDiagCursor
                        onPressed: souris => {
                            const p = mapToItem(fenetre.contentItem, souris.x, souris.y);
                            taille = fenetre.d;
                            depart = p.x + p.y;
                        }
                        onPositionChanged: souris => {
                            if (!pressed)
                                return;
                            const p = mapToItem(fenetre.contentItem, souris.x, souris.y);
                            const minT = fenetre.estTerminal ? 220 : 64;
                            const maxT = fenetre.estTerminal ? 540 : 180;
                            fenetre.tailleVive = Math.max(minT, Math.min(maxT, Math.round(taille + (p.x + p.y - depart) / 2)));
                        }
                        onCanceled: fenetre.tailleVive = 0
                        onReleased: {
                            if (fenetre.tailleVive === 0)
                                return;
                            const d = fenetre.tailleVive;
                            Flottants.noterBulle(fenetre.cle, { "taille": d });
                            fenetre.tailleVive = 0;
                            savon.secouer(0.8);
                            // les voisines s'écartent de la bulle agrandie
                            racine.decoller();
                            racine.ordonner(fenetre);
                        }
                    }
                }
            }
        }
    }
}
