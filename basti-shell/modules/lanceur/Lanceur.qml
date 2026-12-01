import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.panneau
import qs.services

CadrePanneau {
    id: racine

    nom: "lanceur"
    largeurPanneau: 480
    hauteurPanneau: champ.height + barreFiltres.height + (carteSpeciale.visible ? carteSpeciale.height + Theme.espaceMoyen : 0)
        + liste.height + pied.height + 5 * Theme.espaceMoyen + 2 * Theme.espaceGrand

    property var resultats: []
    property var parId: ({})
    property var indexApplis: []
    property bool cascade: false
    property bool lancement: false
    property bool copieVisible: false
    property string categorie: ""

    readonly property var categories: [
        { "id": "", "nom": "Toutes", "tags": [] },
        { "id": "internet", "nom": "Internet", "tags": ["Network", "WebBrowser", "InstantMessaging"] },
        { "id": "dev", "nom": "Dev", "tags": ["Development", "IDE", "TerminalEmulator"] },
        { "id": "systeme", "nom": "Système", "tags": ["System", "Settings"] },
        { "id": "outils", "nom": "Outils", "tags": ["Utility", "Office", "AudioVideo", "Graphics"] }
    ]

    readonly property string texteBrut: saisie.text.trim()
    readonly property bool modeCommande: texteBrut.startsWith(">") && texteBrut.length > 1
    readonly property string commandeTexte: modeCommande ? texteBrut.slice(1).trim() : ""

    readonly property string resultatCalcul: {
        let expr = texteBrut;
        if (expr.startsWith("="))
            expr = expr.slice(1).trim();
        else if (!/[+\-*/%]/.test(expr))
            return "";
        if (expr === "" || !/^[0-9+\-*/%().,\s]+$/.test(expr))
            return "";
        try {
            // retire les zéros de tête sur entiers (évite les erreurs octales en mode strict sur 08+2)
            const propre = expr.replace(/,/g, ".").replace(/(^|[^0-9.])0+(?=[0-9])/g, "$1");
            const val = Function("\"use strict\"; return (" + propre + ");")();
            if (typeof val === "number" && isFinite(val))
                return Number(val.toFixed(8)).toString();
        } catch (e) {}
        return "";
    }

    function normaliser(texte) {
        return (texte ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
    }

    function reconstruireIndex() {
        const brut = DesktopEntries.applications.values.filter(a => !a.noDisplay);
        const liste = brut.map(a => ({
            "appli": a,
            "nom": normaliser(a.name),
            "generique": normaliser(a.genericName),
            "mots": (a.keywords ?? []).map(k => normaliser(k)),
            "commentaire": normaliser(a.comment),
            "tags": a.categories ?? []
        }));
        liste.sort((a, b) => a.nom.localeCompare(b.nom));
        indexApplis = liste;
    }

    function correspondCategorie(entree) {
        if (categorie === "")
            return true;
        const cat = categories.find(c => c.id === categorie);
        if (!cat)
            return true;
        return entree.tags.some(t => cat.tags.includes(t));
    }

    function rechercher() {
        if (indexApplis.length === 0 && DesktopEntries.applications.values.length > 0)
            reconstruireIndex();
        const requete = normaliser(texteBrut);
        const filtres = indexApplis.filter(e => correspondCategorie(e));

        if (requete === "") {
            synchroniser(filtres.map(e => e.appli));
            return;
        }

        const score = e => {
            if (e.nom.startsWith(requete)) return 0;
            if (e.nom.includes(requete)) return 1;
            if (e.generique.includes(requete)) return 2;
            if (e.mots.some(k => k.includes(requete))) return 3;
            if (e.commentaire.includes(requete)) return 4;
            return -1;
        };

        // si la catégorie choisie ne trouve rien avec une requête texte, on élargit à toutes les applis
        const filtrer = listeSource => listeSource
            .map(e => ({ "entree": e, "score": score(e) }))
            .filter(r => r.score >= 0)
            .sort((a, b) => a.score - b.score || a.entree.nom.localeCompare(b.entree.nom))
            .map(r => r.entree.appli);

        let trouvees = filtrer(filtres);
        if (trouvees.length === 0 && categorie !== "")
            trouvees = filtrer(indexApplis);
        synchroniser(trouvees);
    }

    function synchroniser(nouveau) {
        const index = {};
        nouveau.forEach(a => index[a.id] = a);
        parId = index;
        resultats = nouveau;
        for (let i = modele.count - 1; i >= 0; i--) {
            if (!(modele.get(i).cle in index))
                modele.remove(i);
        }
        nouveau.forEach((a, pos) => {
            let actuel = -1;
            for (let j = pos; j < modele.count; j++) {
                if (modele.get(j).cle === a.id) {
                    actuel = j;
                    break;
                }
            }
            if (actuel < 0)
                modele.insert(pos, { "cle": a.id });
            else if (actuel !== pos)
                modele.move(actuel, pos, 1);
        });
    }

    function lancerSpecial() {
        if (modeCommande && commandeTexte !== "") {
            Etat.fermer();
            Etat.lancerAppli(["sh", "-c", commandeTexte]);
            return true;
        }
        if (resultatCalcul !== "") {
            Quickshell.execDetached(["wl-copy", "-n", "--", resultatCalcul]);
            copieVisible = true;
            fermerApresCopie.restart();
            return true;
        }
        return false;
    }

    Timer {
        id: fermerApresCopie
        interval: 450
        onTriggered: {
            racine.copieVisible = false;
            Etat.fermer();
        }
    }

    function lancer() {
        if (lancement)
            return;
        if (modeCommande || (resultatCalcul !== "" && (texteBrut.startsWith("=") || resultats.length === 0))) {
            lancerSpecial();
            return;
        }
        if (liste.currentIndex < 0 || liste.currentIndex >= resultats.length) {
            if (resultatCalcul !== "")
                lancerSpecial();
            return;
        }
        Etat.lancerEntree(resultats[liste.currentIndex]);
        if (Theme.niveauAnim === 0 || !liste.currentItem) {
            Etat.fermer();
            return;
        }
        lancement = true;
        liste.currentItem.lancerAnimation();
    }

    function cycleCategorie() {
        const i = categories.findIndex(c => c.id === categorie);
        categorie = categories[(i + 1) % categories.length].id;
        rechercher();
        liste.currentIndex = 0;
        liste.defilerVers(0);
    }

    // le survol ne prend la sélection qu'après un vrai mouvement de la souris (pas quand la liste glisse dessous)
    property var reperSouris: null
    function sourisBougee(point) {
        const bouge = reperSouris !== null && Math.hypot(point.x - reperSouris.x, point.y - reperSouris.y) >= 4;
        if (bouge || reperSouris === null)
            reperSouris = point;
        return bouge;
    }

    onOuverture: {
        reperSouris = null;
        lancement = false;
        copieVisible = false;
        fermerApresCopie.stop();
        cascade = true;
        finCascade.restart();
        categorie = "";
        saisie.text = "";
        modele.clear();
        reconstruireIndex();
        rechercher();
        liste.currentIndex = 0;
        liste.contentY = 0;
        saisie.forceActiveFocus();
    }

    Timer {
        id: finCascade
        interval: 900
        onTriggered: racine.cascade = false
    }

    ListModel { id: modele }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() {
            racine.reconstruireIndex();
            racine.rechercher();
        }
    }

    // --- CHAMP DE RECHERCHE ---
    Rectangle {
        id: champ
        x: Theme.espaceGrand
        y: Theme.espaceGrand
        width: parent.width - 2 * Theme.espaceGrand
        height: 46
        radius: Theme.rayonMoyen
        color: Theme.surfaceContainerHigh
        border.width: 2
        border.color: saisie.activeFocus ? Theme.primary : Qt.alpha(Theme.primary, 0)

        Behavior on border.color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }

        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.margins: -4
            radius: parent.radius + 4
            color: Theme.primary
            opacity: saisie.activeFocus ? 0.16 : 0

            Behavior on opacity {
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
        }

        Text {
            id: loupe
            anchors.left: parent.left
            anchors.leftMargin: Theme.espaceGrand
            anchors.verticalCenter: parent.verticalCenter
            text: racine.modeCommande ? "terminal" : (racine.resultatCalcul !== "" ? "calculate" : "search")
            color: saisie.activeFocus ? Theme.primary : Theme.texteSecondaire
            font.family: Theme.policeIcones
            font.pixelSize: Theme.px(22)

            Behavior on color {
                ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
        }

        Text {
            visible: saisie.text === ""
            anchors.left: loupe.right
            anchors.leftMargin: Theme.espaceMoyen
            anchors.right: boutonEffacer.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Rechercher applis, = calcul, > commande…"
            color: Qt.alpha(Theme.texteSecondaire, 0.7)
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(14)
            elide: Text.ElideRight
            renderType: Text.NativeRendering
        }

        TextInput {
            id: saisie
            anchors.left: loupe.right
            anchors.leftMargin: Theme.espaceMoyen
            anchors.right: boutonEffacer.left
            anchors.rightMargin: Theme.espacePetit
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.texte
            selectionColor: Theme.primaryContainer
            selectedTextColor: Theme.surPrimaryContainer
            font.family: Theme.policeTexte
            renderType: Text.NativeRendering
            font.pixelSize: Theme.px(15)
            clip: true

            onTextChanged: {
                racine.rechercher();
                liste.currentIndex = 0;
                liste.defilerVers(0);
            }
            onAccepted: racine.lancer()

            Keys.onDownPressed: liste.incrementCurrentIndex()
            Keys.onUpPressed: liste.decrementCurrentIndex()
            Keys.onTabPressed: racine.cycleCategorie()
        }

        Item {
            id: boutonEffacer
            visible: saisie.text !== ""
            anchors.right: parent.right
            anchors.rightMargin: Theme.espaceMoyen
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28

            Text {
                anchors.centerIn: parent
                text: "close"
                color: maEffacer.containsMouse ? Theme.texte : Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(18)
            }

            MouseArea {
                id: maEffacer
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    saisie.text = "";
                    saisie.forceActiveFocus();
                }
            }
        }
    }

    // --- FILTRES LÉGERS PAR CATÉGORIE ---
    Row {
        id: barreFiltres
        x: Theme.espaceGrand
        y: champ.y + champ.height + Theme.espaceMoyen
        width: parent.width - 2 * Theme.espaceGrand
        height: 30
        spacing: 6

        Repeater {
            model: racine.categories

            Rectangle {
                required property var modelData
                readonly property bool actif: racine.categorie === modelData.id

                height: 28
                width: txtCat.implicitWidth + 20
                radius: height / 2
                color: actif ? Theme.primaryContainer : (maCat.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)

                Behavior on color {
                    ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                }

                Text {
                    id: txtCat
                    anchors.centerIn: parent
                    text: modelData.nom
                    color: actif ? Theme.surPrimaryContainer : Theme.texteSecondaire
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(12)
                    font.weight: actif ? Font.Medium : Font.Normal
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: maCat
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        racine.categorie = modelData.id;
                        racine.rechercher();
                        liste.currentIndex = 0;
                        liste.defilerVers(0);
                        saisie.forceActiveFocus();
                    }
                }
            }
        }
    }

    // --- CARTE CALCULATRICE / COMMANDE ---
    Rectangle {
        id: carteSpeciale
        visible: racine.modeCommande || racine.resultatCalcul !== ""
        x: Theme.espaceGrand
        y: barreFiltres.y + barreFiltres.height + Theme.espaceMoyen
        width: parent.width - 2 * Theme.espaceGrand
        height: 48
        radius: Theme.rayonMoyen
        color: Theme.primaryContainer

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 10

            Text {
                text: racine.modeCommande ? "terminal" : "calculate"
                color: Theme.surPrimaryContainer
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(22)
            }

            Text {
                Layout.fillWidth: true
                text: racine.modeCommande ? ("Exécuter : " + racine.commandeTexte) : ("= " + racine.resultatCalcul)
                color: Theme.surPrimaryContainer
                font.family: Theme.policeTexte
                font.pixelSize: Theme.px(15)
                font.weight: Font.Medium
                elide: Text.ElideRight
                renderType: Text.NativeRendering
            }

            Text {
                text: racine.modeCommande ? "Entrée" : (racine.copieVisible ? "Copié !" : "Entrée : copier")
                color: racine.copieVisible ? Theme.surPrimaryContainer : Qt.alpha(Theme.surPrimaryContainer, 0.78)
                font.family: Theme.policeTexte
                font.pixelSize: Theme.px(11)
                font.weight: racine.copieVisible ? Font.Medium : Font.Normal
                renderType: Text.NativeRendering
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: racine.lancerSpecial()
        }
    }

    // --- LISTE DES APPLICATIONS ---
    ListView {
        id: liste
        x: Theme.espaceGrand
        y: (carteSpeciale.visible ? carteSpeciale.y + carteSpeciale.height : barreFiltres.y + barreFiltres.height) + Theme.espaceMoyen
        width: parent.width - 2 * Theme.espaceGrand
        height: 7 * 54
        clip: true
        model: modele
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        highlightFollowsCurrentItem: false

        function defilerVers(cible) {
            const max = Math.max(0, contentHeight - height);
            defil.stop();
            defil.to = Math.max(0, Math.min(max, cible));
            if (Theme.niveauAnim === 0)
                contentY = defil.to;
            else
                defil.start();
        }

        NumberAnimation {
            id: defil
            target: liste
            property: "contentY"
            duration: Theme.dureeNormale
            easing.type: Easing.OutCubic
        }

        onCurrentIndexChanged: {
            if (currentIndex < 0)
                return;
            const haut = currentIndex * 54;
            const bas = haut + 54;
            const cible = defil.running ? defil.to : contentY;
            if (haut < cible)
                defilerVers(haut);
            else if (bas > cible + height)
                defilerVers(bas - height);
        }

        Text {
            visible: racine.resultats.length === 0 && !racine.modeCommande && racine.resultatCalcul === ""
            anchors.centerIn: parent
            text: "Aucune application trouvée"
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(13)
            renderType: Text.NativeRendering
        }

        WheelHandler {
            onWheel: event => liste.defilerVers((defil.running ? defil.to : liste.contentY) - event.angleDelta.y * 0.7)
        }

        highlight: Rectangle {
            width: liste.width
            height: 54
            radius: Theme.rayonMoyen
            color: Theme.primaryContainer
            visible: liste.currentItem !== null
            y: liste.currentItem ? liste.currentItem.y : 0

            Behavior on y {
                enabled: !racine.cascade && Theme.niveauAnim > 0
                NumberAnimation {
                    duration: Theme.dureeNormale
                    easing.type: Theme.courbe
                    easing.overshoot: Theme.rebond
                }
            }
        }

        add: Transition {
            enabled: !racine.cascade && Theme.niveauAnim > 0
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                NumberAnimation { property: "scale"; from: 0.92; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }
        }

        remove: Transition {
            enabled: Theme.niveauAnim > 0
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                NumberAnimation { property: "scale"; to: 0.92; duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
        }

        displaced: Transition {
            enabled: Theme.niveauAnim > 0
            NumberAnimation { property: "y"; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }

        delegate: Item {
            id: ligne

            required property string cle
            required property int index
            readonly property var appli: racine.parId[cle]

            width: liste.width
            height: 54

            function lancerAnimation() { animLancement.start(); }

            property real entree: 1

            SequentialAnimation {
                id: animEntree
                PauseAnimation { duration: Math.max(0, racine.delaiContenu + Math.max(0, Math.min(ligne.index, 9)) * 25 * Theme.facteurDuree) }
                NumberAnimation {
                    target: ligne; property: "entree"; to: 1
                    duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond
                }
            }

            Component.onCompleted: {
                if (racine.cascade && Theme.niveauAnim >= 2) {
                    entree = 0;
                    animEntree.start();
                }
            }

            Item {
                id: contenuLigne
                width: parent.width
                height: parent.height
                opacity: Math.min(1, ligne.entree)
                transform: Translate { y: (1 - ligne.entree) * 14 }

                Image {
                    id: icone
                    x: Theme.espaceMoyen + 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    asynchronous: true
                    sourceSize: Qt.size(32, 32)
                    cache: false
                    source: Adaptatif.icone(ligne.appli?.icon ?? "", "application-x-executable")
                }

                Column {
                    anchors.left: icone.right
                    anchors.leftMargin: Theme.espaceGrand
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.espaceGrand
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        width: parent.width
                        text: ligne.appli?.name ?? ""
                        elide: Text.ElideRight
                        color: ligne.index === liste.currentIndex ? Theme.surPrimaryContainer : Theme.texte
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: Theme.px(14)
                        font.weight: ligne.index === liste.currentIndex ? Font.Medium : Font.Normal

                        Behavior on color {
                            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: ligne.appli?.comment ?? ""
                        elide: Text.ElideRight
                        color: ligne.index === liste.currentIndex ? Qt.alpha(Theme.surPrimaryContainer, 0.78) : Theme.texteSecondaire
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: Theme.px(11)
                    }
                }
            }

            SequentialAnimation {
                id: animLancement
                ParallelAnimation {
                    NumberAnimation { target: icone; property: "scale"; to: 1.7; duration: Theme.dureeNormale; easing.type: Easing.OutCubic }
                    NumberAnimation { target: icone; property: "opacity"; to: 0; duration: Theme.dureeNormale; easing.type: Easing.InQuad }
                }
                ScriptAction { script: Etat.fermer() }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: mouse => {
                    if (racine.sourisBougee(mapToItem(null, mouse.x, mouse.y)) && !racine.lancement)
                        liste.currentIndex = ligne.index;
                }
                onClicked: {
                    liste.currentIndex = ligne.index;
                    racine.lancer();
                }
            }
        }
    }

    // --- PIED : COMPTEUR + RACCOURCIS RAPIDES ---
    RowLayout {
        id: pied
        x: Theme.espaceGrand
        y: liste.y + liste.height + Theme.espaceMoyen
        width: parent.width - 2 * Theme.espaceGrand
        height: 34
        spacing: 6

        Text {
            Layout.fillWidth: true
            text: racine.resultats.length + (racine.resultats.length > 1 ? " applis" : " appli")
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(11)
            elide: Text.ElideRight
            renderType: Text.NativeRendering
        }

        Repeater {
            model: [
                { "icone": "folder", "nom": "Fichiers", "cmd": ["dolphin"] },
                { "icone": "terminal", "nom": "Terminal", "cmd": ["konsole"] },
                { "icone": "settings", "nom": "Paramètres", "cmd": ["systemsettings"] },
                { "icone": "palette", "nom": "Thème", "perso": true }
            ]

            Rectangle {
                required property var modelData
                height: 30
                width: rowRapide.implicitWidth + 14
                radius: Theme.rayonPetit
                color: maRapide.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh

                Behavior on color {
                    ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                }

                Row {
                    id: rowRapide
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.icone
                        color: maRapide.containsMouse ? Theme.primary : Theme.texteSecondaire
                        font.family: Theme.policeIcones
                        font.pixelSize: Theme.px(16)
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.nom
                        color: Theme.texte
                        font.family: Theme.policeTexte
                        font.pixelSize: Theme.px(11)
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: maRapide
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.perso) {
                            Etat.ouvrirPersonnaliser();
                        } else {
                            Etat.fermer();
                            Etat.lancerAppli(modelData.cmd);
                        }
                    }
                }
            }
        }
    }
}
