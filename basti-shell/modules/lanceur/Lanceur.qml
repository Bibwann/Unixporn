import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.panneau
import qs.services

CadrePanneau {
    id: racine

    nom: "lanceur"
    largeurPanneau: 480
    hauteurPanneau: champ.height + barreFiltres.height + (carteSpeciale.visible ? carteSpeciale.height + Theme.espaceMoyen : 0)
        + liste.height + (zoneFichiers.visible ? zoneFichiers.height + Theme.espaceMoyen : 0) + pied.height
        + 5 * Theme.espaceMoyen + 2 * Theme.espaceGrand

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

    // sur le texte nettoyé : pendant onTextChanged il n'est pas encore à jour, la recherche avait un caractère de retard
    onTexteBrutChanged: {
        rechercher();
        chercherFichiers();
        liste.currentIndex = 0;
        liste.defilerVers(0);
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

    // ——— fichiers : l'index de KDE, interrogé après une courte pause de frappe ———
    property var fichiers: []
    property int fichierChoisi: -1       // -1 : la sélection est dans les applis
    property string fichiersPour: ""

    function chercherFichiers() {
        fichierChoisi = -1;
        const voulu = Parametres.valeur("lanceur.fichiers") && texteBrut.length >= 3 && !modeCommande && resultatCalcul === "";
        if (!voulu) {
            pauseFrappe.stop();
            fichiers = [];
        } else {
            pauseFrappe.restart();
        }
    }

    function ouvrirFichier(chemin, dossier) {
        // un raccourci ou un script ne se lance pas depuis une recherche : on montre son dossier
        const nom = chemin.slice(chemin.lastIndexOf("/") + 1);
        const programme = !nom.includes(".") || /\.(desktop|sh|py|pl|rb|appimage|jar|run|exe|bin)$/i.test(nom);
        Etat.fermer();
        Etat.lancerAppli(["xdg-open", dossier || programme ? chemin.slice(0, chemin.lastIndexOf("/")) || "/" : chemin]);
    }

    Timer {
        id: pauseFrappe
        interval: 220
        onTriggered: {
            if (chercheur.running) {
                chercheur.running = false;
                restart();
                return;
            }
            racine.fichiersPour = racine.texteBrut;
            chercheur.command = ["baloosearch6", "-l", "5", "--", racine.texteBrut];
            chercheur.running = true;
        }
    }

    Process {
        id: chercheur
        stdout: StdioCollector {
            onStreamFinished: {
                if (racine.fichiersPour === racine.texteBrut)
                    racine.fichiers = text.split("\n").filter(l => l.startsWith("/"));
            }
        }
    }

    function descendre() {
        if (fichiers.length > 0 && (resultats.length === 0 || liste.currentIndex >= resultats.length - 1))
            fichierChoisi = Math.min(fichiers.length - 1, fichierChoisi + 1);
        else
            liste.incrementCurrentIndex();
    }

    function monter() {
        if (fichierChoisi >= 0)
            fichierChoisi--;
        else
            liste.decrementCurrentIndex();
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
        if (fichiers.length > 0 && (fichierChoisi >= 0 || resultats.length === 0)) {
            ouvrirFichier(fichiers[Math.max(0, fichierChoisi)], false);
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
        fichiers = [];
        fichierChoisi = -1;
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
            textFormat: Text.PlainText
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

            onAccepted: racine.lancer()

            Keys.onDownPressed: racine.descendre()
            Keys.onUpPressed: racine.monter()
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
                    textFormat: Text.PlainText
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
                        racine.fichierChoisi = -1;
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
                textFormat: Text.PlainText
                text: racine.modeCommande ? "terminal" : "calculate"
                color: Theme.surPrimaryContainer
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(22)
            }

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: racine.modeCommande ? ("Exécuter : " + racine.commandeTexte) : ("= " + racine.resultatCalcul)
                color: Theme.surPrimaryContainer
                font.family: Theme.policeTexte
                font.pixelSize: Theme.px(15)
                font.weight: Font.Medium
                elide: Text.ElideRight
                renderType: Text.NativeRendering
            }

            Text {
                textFormat: Text.PlainText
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
        // avec des fichiers trouvés, la liste ne garde que la place de ses résultats
        height: (racine.fichiers.length > 0 ? Math.min(7, racine.resultats.length) : 7) * 54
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
                        textFormat: Text.PlainText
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
                        textFormat: Text.PlainText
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
                    if (racine.sourisBougee(mapToItem(null, mouse.x, mouse.y)) && !racine.lancement) {
                        racine.fichierChoisi = -1;
                        liste.currentIndex = ligne.index;
                    }
                }
                onClicked: {
                    // un fichier choisi au clavier passerait avant l'appli cliquée
                    racine.fichierChoisi = -1;
                    liste.currentIndex = ligne.index;
                    racine.lancer();
                }
            }
        }
    }

    // --- PIED : COMPTEUR + RACCOURCIS RAPIDES ---

    // --- FICHIERS TROUVÉS ---
    Column {
        id: zoneFichiers
        x: Theme.espaceGrand
        y: liste.y + liste.height + Theme.espaceMoyen
        width: parent.width - 2 * Theme.espaceGrand
        visible: racine.fichiers.length > 0

        Repeater {
            model: racine.fichiers

            Rectangle {
                id: trouve

                required property string modelData
                required property int index
                readonly property bool choisi: racine.fichierChoisi === index || survolFichier.containsMouse

                width: parent.width
                height: 34
                radius: Theme.rayonPetit
                color: choisi ? Theme.primaryContainer : "transparent"

                Text {
                    id: picto
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: "draft"
                    color: trouve.choisi ? Theme.surPrimaryContainer : Theme.primary
                    font.family: Theme.policeIcones
                    font.pixelSize: Theme.px(17)
                }
                Text {
                    id: nomFichier
                    anchors.left: picto.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width * 0.55)
                    textFormat: Text.PlainText
                    text: trouve.modelData.slice(trouve.modelData.lastIndexOf("/") + 1)
                    elide: Text.ElideMiddle
                    color: trouve.choisi ? Theme.surPrimaryContainer : Theme.texte
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(13)
                    renderType: Text.NativeRendering
                }
                Text {
                    anchors.left: nomFichier.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    textFormat: Text.PlainText
                    text: trouve.modelData.slice(0, trouve.modelData.lastIndexOf("/")).replace(Quickshell.env("HOME"), "~")
                    elide: Text.ElideLeft
                    color: trouve.choisi ? Theme.surPrimaryContainer : Theme.texteSecondaire
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(11)
                    renderType: Text.NativeRendering
                }
                // clic droit : le dossier qui le contient
                MouseArea {
                    id: survolFichier
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => racine.ouvrirFichier(trouve.modelData, mouse.button === Qt.RightButton)
                }
            }
        }
    }

    RowLayout {
        id: pied
        x: Theme.espaceGrand
        y: liste.y + liste.height + Theme.espaceMoyen + (zoneFichiers.visible ? zoneFichiers.height + Theme.espaceMoyen : 0)
        width: parent.width - 2 * Theme.espaceGrand
        height: 34
        spacing: 6

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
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
                { "icone": "terminal", "nom": "Terminal", "cmd": ["basti-term"] },
                { "logo": "utilities-terminal", "cmd": ["konsole"] },
                { "icone": "settings", "nom": "Paramètres", "cmd": ["systemsettings"] },
                { "icone": "palette", "nom": "Thème", "perso": true }
            ]

            Rectangle {
                required property var modelData
                height: 30
                width: modelData.logo ? 30 : rowRapide.implicitWidth + 14
                radius: Theme.rayonPetit
                color: maRapide.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh

                Behavior on color {
                    ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                }

                Image {
                    visible: !!modelData.logo
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    asynchronous: true
                    sourceSize: Qt.size(18, 18)
                    cache: false
                    source: modelData.logo ? Adaptatif.icone(modelData.logo, "utilities-terminal") : ""
                }

                Row {
                    id: rowRapide
                    visible: !modelData.logo
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: modelData.icone ?? ""
                        color: maRapide.containsMouse ? Theme.primary : Theme.texteSecondaire
                        font.family: Theme.policeIcones
                        font.pixelSize: Theme.px(16)
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: modelData.nom ?? ""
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
