import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.bar
import qs.services

// Icônes de ~/Desktop dessinées dans le fond d'écran du shell : fichiers, menus et actions
// (placement et sélection : GrilleIcones). Dossier surveillé par inotifywait, sans sondage.
Item {
    id: racine

    required property ShellScreen ecran
    readonly property string dossier: Quickshell.env("HOME") + "/Desktop"
    readonly property string tri: Parametres.valeur("fond.triBureau") ?? "type"
    property var elements: []
    property string modeSaisie: ""        // "" | "nouveauDossier" | "renommer"
    property string cibleRenommer: ""
    property bool cibleEstDesktop: false
    property string texteSaisie: ""
    property string erreurFichier: ""

    property bool rechargementEnAttente: false
    property string dernierJson: ""

    readonly property int tailleIcone: Parametres.valeur("fond.tailleIcones")
    // positions choisies à la souris, par écran puis par nom de fichier
    property var memoire: ({})

    Timer {
        id: effacerErreur
        interval: 4500
        onTriggered: racine.erreurFichier = ""
    }

    function signalerErreur(msg) {
        racine.erreurFichier = msg;
        effacerErreur.restart();
    }

    function jeter(liste) {
        executerActionFichier(["gio", "trash", "--"].concat(liste.map(e => e.chemin)), "Impossible de mettre à la corbeille");
    }

    function renommer(el) {
        demarrerSaisie("renommer", el.chemin, el.estDesktop ? el.nom : el.fichier, el.estDesktop);
    }

    // déplace ou copie des fichiers dans un dossier sans jamais écraser : code 1 si l'un d'eux est refusé
    function transferer(commande, dossier, chemins) {
        executerActionFichier(["sh", "-c",
            "c=$1; d=$2; shift 2; r=0; for f; do b=${f%/}; b=${b##*/}; "
            + "if [ -e \"$d/$b\" ] || [ -L \"$d/$b\" ]; then r=1; elif [ \"$c\" = mv ]; then mv -n -- \"$f\" \"$d/\" || r=1; "
            + "else cp -a -n -- \"$f\" \"$d/\" || r=1; fi; done; exit $r",
            "_", commande, dossier].concat(chemins), "Certains éléments n'ont pas été transférés (nom déjà pris ?)");
    }

    function deposerSur(cible, liste) {
        if (cible.estDossier)
            transferer("mv", cible.chemin, liste.map(e => e.chemin));
        else
            Etat.lancerAppli(["gio", "launch", cible.chemin].concat(liste.map(e => e.chemin)));
    }

    function recevoir(urls, cible, emplacement) {
        // un nom qui n'est pas de l'UTF-8 ne se décode pas : il est écarté sans bloquer le reste du dépôt
        const chemins = urls.filter(u => u.startsWith("file:///")).map(u => {
            try {
                return decodeURIComponent(u.slice(7));
            } catch (e) {
                return "";
            }
        }).filter(c => c !== "");
        if (chemins.length === 0) {
            signalerErreur("Seuls des fichiers locaux peuvent être déposés ici");
            return;
        }
        if (cible && !cible.estDossier) {
            Etat.lancerAppli(["gio", "launch", cible.chemin].concat(chemins));
            return;
        }
        if (!cible) {
            const places = Object.assign({}, grille.cases);
            for (const c of chemins) {
                const nom = c.replace(/\/$/, "").split("/").pop();
                if (!places[nom])
                    places[nom] = emplacement;
            }
            memoriser(places);
        }
        transferer("cp", cible ? cible.chemin : dossier, chemins);
    }

    // reçoit les touches que la grille ne traite pas
    Keys.onPressed: event => {
        if (modeSaisie !== "")
            return;
        const choisis = grille.choisis();
        if (event.key === Qt.Key_F2 && choisis.length === 1)
            renommer(choisis[0]);
        else if (event.key === Qt.Key_Delete && choisis.length > 0)
            jeter(choisis);
        else
            return;
        event.accepted = true;
    }

    FileView {
        id: fichierPositions
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/basti-shell/bureau-positions.json"
        blockLoading: true
        blockWrites: true
        printErrors: false
        onLoaded: {
            try {
                const lu = JSON.parse(text());
                if (typeof lu !== "object" || lu === null || Array.isArray(lu))
                    throw new Error("la racine n'est pas un objet");
                racine.memoire = lu;
            } catch (e) {
                console.warn("bureau-positions.json illisible :", e);
            }
        }
    }

    function memoriser(positions) {
        const copie = Object.assign({}, memoire);
        copie[ecran.name] = positions;
        memoire = copie;
        fichierPositions.setText(JSON.stringify(copie) + "\n");
    }

    function ranger(tri) {
        memoriser({});
        Parametres.ecrire("fond.triBureau", tri);
    }

    property string _msgErreurAction: ""
    Process {
        id: procFichier
        onExited: code => {
            if (code !== 0)
                racine.signalerErreur(racine._msgErreurAction || "Opération fichier refusée");
            recharger.restart();
        }
    }

    function executerActionFichier(cmd, msgErreur) {
        if (procFichier.running)
            return;
        _msgErreurAction = msgErreur;
        procFichier.command = cmd;
        procFichier.running = true;
    }

    onTriChanged: recharger.restart()
    Component.onCompleted: {
        lister.running = true;
        if (visible)
            surveillant.running = true;
    }
    onVisibleChanged: {
        if (visible) {
            surveillant.running = true;
            recharger.restart();
        } else {
            relanceSurveillant.stop();
            surveillant.running = false;
        }
    }

    Timer {
        id: recharger
        interval: 220
        onTriggered: {
            if (lister.running) {
                racine.rechargementEnAttente = true;
            } else {
                racine.rechargementEnAttente = false;
                lister.running = true;
            }
        }
    }

    Process {
        id: lister
        command: ["python3", Quickshell.shellDir + "/bridge/lister-bureau.py", racine.tri, racine.dossier]
        stdout: StdioCollector {
            onStreamFinished: racine.dernierJson = text
        }
        onExited: (code) => {
            if (code === 0 && racine.dernierJson !== "") {
                try {
                    racine.elements = JSON.parse(racine.dernierJson);
                } catch (e) {
                    console.warn("lister-bureau JSON invalide :", e);
                }
            }
            if (racine.rechargementEnAttente) {
                racine.rechargementEnAttente = false;
                recharger.restart();
            }
        }
    }

    // surveillance passive du dossier ~/Desktop sans polling
    Process {
        id: surveillant
        command: ["setpriv", "--pdeathsig", "TERM", "--", "inotifywait", "-m", "-q", "-e", "create,delete,move,moved_to,moved_from,close_write,delete_self,move_self", racine.dossier]
        stdout: SplitParser {
            onRead: recharger.restart()
        }
        onExited: if (racine.visible) relanceSurveillant.restart()
    }

    Timer {
        id: relanceSurveillant
        interval: 2000
        onTriggered: if (racine.visible) surveillant.running = true
    }

    function ouvrirElements(liste) {
        for (const el of liste.slice(0, 10)) {
            if (el.estDesktop)
                Etat.lancerAppli(["kioclient", "exec", el.chemin]);
            else if (el.estDossier)   // Dolphin se contente d'activer un dossier déjà ouvert, ce que Wayland laisse en arrière-plan
                Etat.lancerAppli(["dolphin", "--new-window", el.chemin]);
            else
                Etat.lancerAppli(["xdg-open", el.chemin]);
        }
    }

    function menuBureau(mx, my) {
        menu.cible = grille;
        menu.ouvrir(grille, [
            { "icone": "create_new_folder", "texte": "Nouveau dossier…", "action": () => racine.demarrerSaisie("nouveauDossier", "", "Nouveau dossier") },
            { "icone": "folder_open", "texte": "Ouvrir dans Dolphin", "action": () => Etat.lancerAppli(["dolphin", racine.dossier]) },
            { "icone": "terminal", "texte": "Ouvrir dans Terminal", "action": () => Etat.lancerAppli(["basti-term", "--directory", racine.dossier]) },
            { "icone": "terminal", "texte": "Ouvrir dans Konsole", "action": () => Etat.lancerAppli(["konsole", "--workdir", racine.dossier]) },
            { "sep": true },
            {
                "icone": "sort", "texte": "Ranger les icônes",
                "sous": [
                    { "icone": "category", "texte": "Par type (Dossiers → Applis)", "coche": racine.tri === "type", "action": () => racine.ranger("type") },
                    { "icone": "sort_by_alpha", "texte": "Par nom (A → Z)", "coche": racine.tri === "nom", "action": () => racine.ranger("nom") },
                    { "icone": "schedule", "texte": "Par date récente", "coche": racine.tri === "date", "action": () => racine.ranger("date") }
                ]
            },
            { "icone": "refresh", "texte": "Actualiser", "action": () => recharger.restart() },
            { "sep": true },
            { "icone": "palette", "texte": "Personnaliser…", "action": () => Etat.ouvrirPersonnaliser() }
        ], mx, my);
    }

    function menuSelection(mx, my) {
        const liste = grille.choisis();
        const n = liste.length;
        const suffixe = n > 1 ? " (" + n + ")" : "";
        const entrees = [
            { "icone": "open_in_new", "texte": "Ouvrir" + suffixe, "action": () => racine.ouvrirElements(liste) },
            {
                "icone": "content_copy", "texte": n > 1 ? "Copier les chemins" : "Copier le chemin",
                "action": () => Quickshell.execDetached(["wl-copy", "-n", "--", liste.map(e => e.chemin).join("\n")])
            }
        ];
        if (n === 1) {
            if (liste[0].estDossier) {
                entrees.push(
                    { "icone": "terminal", "texte": "Ouvrir dans Terminal", "action": () => Etat.lancerAppli(["basti-term", "--directory", liste[0].chemin]) },
                    { "icone": "terminal", "texte": "Ouvrir dans Konsole", "action": () => Etat.lancerAppli(["konsole", "--workdir", liste[0].chemin]) }
                );
            }
            entrees.push({ "icone": "edit", "texte": "Renommer…", "action": () => racine.renommer(liste[0]) });
        }
        entrees.push({ "sep": true }, {
            "icone": "delete", "texte": "Mettre à la corbeille" + suffixe, "danger": true, "confirmer": true,
            "action": () => racine.jeter(liste)
        });
        menu.cible = grille;
        menu.ouvrir(grille, entrees, mx, my);
    }

    function demarrerSaisie(mode, cible, initial, estDesktop) {
        texteSaisie = initial;
        cibleRenommer = cible;
        cibleEstDesktop = !!estDesktop;
        modeSaisie = mode;
    }

    function validerSaisie(brut) {
        const nom = (brut ?? "").trim();
        if (nom !== "" && nom !== "." && nom !== ".." && !/[\/\x00-\x1f\x7f]/.test(nom)) {
            if (modeSaisie === "nouveauDossier") {
                executerActionFichier(
                    ["sh", "-c", "[ ! -e \"$1\" ] && mkdir -- \"$1\"", "_", racine.dossier + "/" + nom],
                    "Ce dossier existe déjà ou est invalide"
                );
            } else if (modeSaisie === "renommer" && cibleRenommer !== "" && nom !== texteSaisie) {
                // l'icône renommée garde sa place
                const places = memoire[ecran.name];
                if (!cibleEstDesktop && places && places[texteSaisie])
                    memoriser(Object.assign({}, places, { [nom]: places[texteSaisie] }));
                if (cibleEstDesktop) {
                    // pour un .desktop, met à jour Name= et Name[fr]= afin que le nom affiché change réellement
                    executerActionFichier(
                        ["python3", Quickshell.shellDir + "/bridge/renommer-raccourci.py", cibleRenommer, nom],
                        "Impossible de renommer ce raccourci"
                    );
                } else {
                    executerActionFichier(
                        ["sh", "-c", "[ ! -e \"$2\" ] && [ ! -L \"$2\" ] && mv -nT -- \"$1\" \"$2\"", "_", cibleRenommer, racine.dossier + "/" + nom],
                        "Un élément portant ce nom existe déjà"
                    );
                }
            }
        }
        modeSaisie = "";
        cibleRenommer = "";
        cibleEstDesktop = false;
    }

    GrilleIcones {
        id: grille
        anchors.fill: parent
        readonly property int marge: 8
        readonly property int placeBarre: Theme.hauteurBarre
            + (Parametres.valeur("barre.forme") === "flottante" ? Theme.espaceMoyen : 0)
        anchors.topMargin: marge + (Theme.barreEnBas ? 0 : placeBarre)
        anchors.leftMargin: marge
        anchors.rightMargin: marge
        anchors.bottomMargin: marge + (Theme.barreEnBas ? placeBarre : 0)
        focus: true
        elements: racine.elements
        positions: racine.memoire[racine.ecran.name] ?? ({})
        parGroupe: racine.tri === "type"
        celluleL: racine.tailleIcone + 52
        celluleH: racine.tailleIcone + 54
        duree: Theme.dureeNormale
        couleurCadre: Theme.primary
        onAppui: Etat.fermer()
        onOuvrir: liste => racine.ouvrirElements(liste)
        onMenuElement: (x, y) => racine.menuSelection(x, y)
        onMenuFond: (x, y) => racine.menuBureau(x, y)
        onDeplacement: positions => racine.memoriser(positions)
        onDepotSur: (cible, liste) => racine.deposerSur(cible, liste)
        onDepotExterne: (urls, cible, emplacement) => racine.recevoir(urls, cible, emplacement)

        tuile: Item {
            id: tuile
            readonly property var modelData: parent.element
            readonly property bool choisi: parent.choisi
            readonly property bool survole: parent.survole
            readonly property bool vise: parent.vise

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: Theme.rayonMoyen
                color: tuile.choisi || tuile.vise
                    ? Qt.alpha(Theme.primaryContainer, 0.72)
                    : (tuile.survole ? Qt.alpha(Theme.surfaceContainer, 0.58) : "transparent")
                border.width: tuile.vise ? 2 : (tuile.choisi ? 1 : 0)
                border.color: Theme.primary

                Behavior on color {
                    ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    spacing: 5

                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: racine.tailleIcone
                        height: racine.tailleIcone
                        scale: tuile.survole ? 1.05 : 1

                        Behavior on scale {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
                        }

                        // dossiers : le symbole du shell à la couleur d'accent (le thème BastiShell dessine le même dans Dolphin)
                        readonly property bool dossierDuShell: tuile.modelData.estDossier && tuile.modelData.icone === "folder"

                        Item {
                            visible: parent.dossierDuShell
                            anchors.fill: parent

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: 2
                                text: "folder"
                                color: "#88000000"
                                font.family: Theme.policeIcones
                                font.pixelSize: racine.tailleIcone
                            }
                            Text {
                                anchors.centerIn: parent
                                text: "folder"
                                color: Theme.primary
                                font.family: Theme.policeIcones
                                font.pixelSize: racine.tailleIcone
                            }
                        }

                        Image {
                            id: imgIcone
                            visible: !parent.dossierDuShell
                            anchors.fill: parent
                            asynchronous: true
                            fillMode: tuile.modelData.miniature ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                            sourceSize: Qt.size(racine.tailleIcone * 2, racine.tailleIcone * 2)
                            cache: tuile.modelData.miniature === true
                            source: {
                                if (parent.dossierDuShell)
                                    return "";
                                if (tuile.modelData.miniature)
                                    return tuile.modelData.uri || Etat.urlFichier(tuile.modelData.chemin);
                                if (tuile.modelData.icone.startsWith("/"))
                                    return tuile.modelData.iconeUri || Etat.urlFichier(tuile.modelData.icone);
                                return Adaptatif.icone(tuile.modelData.icone, tuile.modelData.estDossier ? "folder" : "application-x-executable");
                            }
                        }

                        // secours vectoriel si une icône n'existe pas dans le thème
                        Text {
                            visible: imgIcone.visible && imgIcone.status !== Image.Ready
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: tuile.modelData.estDesktop ? "apps" : "description"
                            color: Theme.texteSecondaire
                            font.family: Theme.policeIcones
                            font.pixelSize: racine.tailleIcone - 6
                        }
                    }

                    Item {
                        width: parent.width
                        height: etiquette.implicitHeight

                        Text {
                            x: 0
                            y: 1
                            width: parent.width
                            text: tuile.modelData.nom
                            textFormat: Text.PlainText
                            color: "#cc000000"
                            font.family: Theme.policeTexte
                            font.pixelSize: Theme.px(12)
                            font.weight: Font.Medium
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }

                        Text {
                            id: etiquette
                            width: parent.width
                            text: tuile.modelData.nom
                            textFormat: Text.PlainText
                            color: tuile.choisi ? Theme.surPrimaryContainer : "#ffffff"
                            font.family: Theme.policeTexte
                            font.pixelSize: Theme.px(12)
                            font.weight: Font.Medium
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }
        }
    }

    // bandeau discret en cas d'erreur d'opération fichier (collision, permissions…)
    Rectangle {
        visible: racine.erreurFichier !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: (Theme.barreEnBas ? Theme.hauteurBarre : 0) + 42
        width: txtErrBureau.implicitWidth + 28
        height: 36
        radius: height / 2
        color: Theme.errorContainer
        z: 5

        Text {
            id: txtErrBureau
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: racine.erreurFichier
            color: Theme.surErrorContainer
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(12)
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
    }

    MenuContextuel {
        id: menu
        ecran: racine.ecran
    }

    // dialogue léger en couche Overlay pour « Nouveau dossier » et « Renommer »
    LazyLoader {
        active: racine.modeSaisie !== ""

        PanelWindow {
            screen: racine.ecran
            visible: true
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Qt.alpha("#000000", 0.25)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "basti-bureau-saisie"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            MouseArea {
                anchors.fill: parent
                onClicked: racine.modeSaisie = ""
            }

            Rectangle {
                anchors.centerIn: parent
                width: 320
                height: 112
                radius: Theme.rayonGrand
                color: Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant

                MouseArea { anchors.fill: parent }

                Column {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    Text {
                        textFormat: Text.PlainText
                        text: racine.modeSaisie === "nouveauDossier" ? "Nouveau dossier sur le bureau" : "Renommer"
                        color: Theme.texte
                        font.family: Theme.policeTexte
                        font.pixelSize: Theme.px(13)
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    Rectangle {
                        width: parent.width
                        height: 38
                        radius: Theme.rayonMoyen
                        color: Theme.surfaceContainerHigh
                        border.width: 1
                        border.color: Theme.primary

                        TextInput {
                            id: champSaisie
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            text: racine.texteSaisie
                            color: Theme.texte
                            selectionColor: Theme.primaryContainer
                            selectedTextColor: Theme.surPrimaryContainer
                            font.family: Theme.policeTexte
                            font.pixelSize: Theme.px(13)
                            renderType: Text.NativeRendering
                            selectByMouse: true
                            clip: true
                            Component.onCompleted: {
                                forceActiveFocus();
                                selectAll();
                            }
                            onAccepted: racine.validerSaisie(text)
                            Keys.onEscapePressed: racine.modeSaisie = ""
                        }
                    }
                }
            }
        }
    }
}
