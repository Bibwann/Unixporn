import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.bar
import qs.services

// Grille d'icônes de ~/Desktop dessinée directement dans le fond d'écran du shell.
// Surveillée par inotifywait (0 % CPU au repos), triée proprement (dossiers → applis → fichiers).
Item {
    id: racine

    required property ShellScreen ecran
    readonly property string dossier: Quickshell.env("HOME") + "/Desktop"
    readonly property string tri: Parametres.valeur("fond.triBureau") ?? "type"
    property var elements: []
    property string selection: ""
    property string modeSaisie: ""        // "" | "nouveauDossier" | "renommer"
    property string cibleRenommer: ""
    property bool cibleEstDesktop: false
    property string texteSaisie: ""
    property string erreurFichier: ""

    property bool rechargementEnAttente: false
    property string dernierJson: ""

    focus: true

    Timer {
        id: effacerErreur
        interval: 4500
        onTriggered: racine.erreurFichier = ""
    }

    function signalerErreur(msg) {
        racine.erreurFichier = msg;
        effacerErreur.restart();
    }

    function elementSelectionne() {
        if (!selection)
            return null;
        return elements.find(e => e.chemin === selection) ?? null;
    }

    function deplacerSelection(delta) {
        if (elements.length === 0)
            return;
        const idx = elements.findIndex(e => e.chemin === selection);
        const suivant = idx < 0 ? 0 : Math.max(0, Math.min(elements.length - 1, idx + delta));
        selection = elements[suivant].chemin;
    }

    Keys.onPressed: event => {
        if (modeSaisie !== "")
            return;
        const el = elementSelectionne();
        if (event.key === Qt.Key_Escape) {
            selection = "";
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (el) {
                ouvrirElement(el);
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_F2) {
            if (el) {
                demarrerSaisie("renommer", el.chemin, el.estDesktop ? el.nom : el.fichier, el.estDesktop);
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Delete) {
            if (el) {
                executerActionFichier(["gio", "trash", "--", el.chemin], "Impossible de mettre à la corbeille");
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Down) {
            deplacerSelection(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            deplacerSelection(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            const parCol = Math.max(1, Math.floor(grille.height / grille.cellHeight));
            deplacerSelection(parCol);
            event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
            const parCol = Math.max(1, Math.floor(grille.height / grille.cellHeight));
            deplacerSelection(-parCol);
            event.accepted = true;
        }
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
        command: ["inotifywait", "-m", "-q", "-e", "create,delete,move,moved_to,moved_from,close_write,delete_self,move_self", racine.dossier]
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

    function ouvrirElement(el) {
        if (!el)
            return;
        if (el.estDesktop)
            Etat.lancerAppli(["kioclient", "exec", el.chemin]);
        else
            Etat.lancerAppli(["xdg-open", el.chemin]);
    }

    function menuBureau(mx, my) {
        menu.cible = racine;
        menu.ouvrir(racine, [
            { "icone": "create_new_folder", "texte": "Nouveau dossier…", "action": () => racine.demarrerSaisie("nouveauDossier", "", "Nouveau dossier") },
            { "icone": "folder_open", "texte": "Ouvrir dans Dolphin", "action": () => Etat.lancerAppli(["dolphin", racine.dossier]) },
            { "icone": "terminal", "texte": "Ouvrir un terminal ici", "action": () => Etat.lancerAppli(["konsole", "--workdir", racine.dossier]) },
            { "sep": true },
            {
                "icone": "sort", "texte": "Trier les icônes",
                "sous": [
                    { "icone": "category", "texte": "Par type (Dossiers → Applis)", "coche": racine.tri === "type", "action": () => Parametres.ecrire("fond.triBureau", "type") },
                    { "icone": "sort_by_alpha", "texte": "Par nom (A → Z)", "coche": racine.tri === "nom", "action": () => Parametres.ecrire("fond.triBureau", "nom") },
                    { "icone": "schedule", "texte": "Par date récente", "coche": racine.tri === "date", "action": () => Parametres.ecrire("fond.triBureau", "date") }
                ]
            },
            { "icone": "refresh", "texte": "Actualiser", "action": () => recharger.restart() },
            { "sep": true },
            { "icone": "palette", "texte": "Personnaliser…", "action": () => Etat.ouvrirPersonnaliser() }
        ], mx, my);
    }

    function menuElement(item, el, mx, my) {
        racine.selection = el.chemin;
        menu.cible = item;
        const entrees = [
            { "icone": el.estDesktop ? "play_arrow" : "open_in_new", "texte": "Ouvrir", "action": () => racine.ouvrirElement(el) },
            { "icone": "content_copy", "texte": "Copier le chemin", "action": () => Quickshell.execDetached(["wl-copy", "-n", "--", el.chemin]) },
            { "icone": "edit", "texte": "Renommer…", "action": () => racine.demarrerSaisie("renommer", el.chemin, el.estDesktop ? el.nom : el.fichier, el.estDesktop) },
            { "sep": true },
            {
                "icone": "delete", "texte": "Mettre à la corbeille", "danger": true, "confirmer": true,
                "action": () => racine.executerActionFichier(["gio", "trash", "--", el.chemin], "Impossible de mettre à la corbeille")
            }
        ];
        menu.ouvrir(item, entrees, mx, my);
    }

    function demarrerSaisie(mode, cible, initial, estDesktop) {
        texteSaisie = initial;
        cibleRenommer = cible;
        cibleEstDesktop = !!estDesktop;
        modeSaisie = mode;
    }

    function validerSaisie(brut) {
        const nom = (brut ?? "").trim();
        if (nom !== "" && nom !== "." && nom !== ".." && nom.indexOf("/") < 0) {
            if (modeSaisie === "nouveauDossier") {
                executerActionFichier(
                    ["sh", "-c", "[ ! -e \"$1\" ] && mkdir -- \"$1\"", "_", racine.dossier + "/" + nom],
                    "Ce dossier existe déjà ou est invalide"
                );
            } else if (modeSaisie === "renommer" && cibleRenommer !== "" && nom !== texteSaisie) {
                if (cibleEstDesktop) {
                    // pour un .desktop, met à jour Name= et Name[fr]= afin que le nom affiché change réellement
                    executerActionFichier(
                        ["python3", Quickshell.shellDir + "/bridge/renommer-raccourci.py", cibleRenommer, nom],
                        "Impossible de renommer ce raccourci"
                    );
                } else {
                    executerActionFichier(
                        ["sh", "-c", "[ ! -e \"$2\" ] && mv -T -- \"$1\" \"$2\"", "_", cibleRenommer, racine.dossier + "/" + nom],
                        "Un élément portant ce nom existe déjà"
                    );
                }
            }
        }
        modeSaisie = "";
        cibleRenommer = "";
        cibleEstDesktop = false;
    }

    // fond cliquable : clic gauche désélectionne, clic droit ouvre le menu bureau
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            racine.selection = "";
            Etat.fermer();
            if (mouse.button === Qt.RightButton)
                racine.menuBureau(mouse.x, mouse.y);
        }
    }

    // en tri « par type », commence chaque groupe (Dossiers / Applis / Fichiers) sur une nouvelle colonne propre
    readonly property var elementsGrille: {
        if (tri !== "type" || grille.height < grille.cellHeight)
            return elements;
        const parCol = Math.max(1, Math.floor(grille.height / grille.cellHeight));
        const sortie = [];
        let groupePrec = -1;
        for (let i = 0; i < elements.length; i++) {
            const el = elements[i];
            if (groupePrec >= 0 && el.groupe !== groupePrec) {
                const reste = sortie.length % parCol;
                if (reste > 0) {
                    for (let k = 0; k < parCol - reste; k++)
                        sortie.push({ "vide": true });
                }
            }
            sortie.push(el);
            groupePrec = el.groupe;
        }
        return sortie;
    }

    GridView {
        id: grille
        anchors.fill: parent
        anchors.topMargin: Theme.hauteurBarre + 14
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.bottomMargin: 28
        flow: GridView.FlowTopToBottom
        cellWidth: 96
        cellHeight: 98
        clip: true
        interactive: contentWidth > width
        boundsBehavior: Flickable.StopAtBounds
        model: racine.elementsGrille

        delegate: Item {
            id: tuile
            required property var modelData
            readonly property bool estVide: modelData.vide === true
            readonly property bool choisi: !estVide && racine.selection === modelData.chemin

            width: grille.cellWidth
            height: grille.cellHeight

            Rectangle {
                visible: !tuile.estVide
                anchors.fill: parent
                anchors.margins: 4
                radius: Theme.rayonMoyen
                color: tuile.choisi
                    ? Qt.alpha(Theme.primaryContainer, 0.72)
                    : (maTuile.containsMouse ? Qt.alpha(Theme.surfaceContainer, 0.58) : "transparent")
                border.width: tuile.choisi ? 1 : 0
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
                        width: 44
                        height: 44
                        scale: maTuile.pressed ? 0.9 : (maTuile.containsMouse ? 1.05 : 1)

                        Behavior on scale {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
                        }

                        // dossiers : icône vectorielle Material You assortie au thème (jamais invisible)
                        Item {
                            visible: !tuile.estVide && modelData.estDossier && modelData.icone === "folder"
                            anchors.fill: parent

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: 2
                                text: "folder"
                                color: "#88000000"
                                font.family: Theme.policeIcones
                                font.pixelSize: Theme.px(44)
                            }
                            Text {
                                anchors.centerIn: parent
                                text: "folder"
                                color: Theme.primary
                                font.family: Theme.policeIcones
                                font.pixelSize: Theme.px(44)
                            }
                        }

                        Image {
                            id: imgIcone
                            visible: !tuile.estVide && !(modelData.estDossier && modelData.icone === "folder")
                            anchors.fill: parent
                            asynchronous: true
                            fillMode: modelData.miniature ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                            sourceSize: Qt.size(88, 88)
                            source: {
                                if (tuile.estVide || (modelData.estDossier && modelData.icone === "folder"))
                                    return "";
                                if (modelData.miniature)
                                    return modelData.uri || Etat.urlFichier(modelData.chemin);
                                if (modelData.icone.startsWith("/"))
                                    return modelData.iconeUri || Etat.urlFichier(modelData.icone);
                                return Quickshell.iconPath(modelData.icone, modelData.estDossier ? "folder" : "application-x-executable");
                            }
                        }

                        // secours vectoriel si une icône d'appli/fichier n'existe pas dans le thème
                        Text {
                            visible: imgIcone.visible && imgIcone.status !== Image.Ready
                            anchors.centerIn: parent
                            text: !tuile.estVide && modelData.estDesktop ? "apps" : "description"
                            color: Theme.texteSecondaire
                            font.family: Theme.policeIcones
                            font.pixelSize: Theme.px(38)
                        }
                    }

                    Item {
                        width: parent.width
                        height: etiquette.implicitHeight

                        Text {
                            x: 0
                            y: 1
                            width: parent.width
                            text: tuile.estVide ? "" : modelData.nom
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
                            text: tuile.estVide ? "" : modelData.nom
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

                MouseArea {
                    id: maTuile
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        Etat.fermer();
                        racine.forceActiveFocus();
                        if (mouse.button === Qt.RightButton)
                            racine.menuElement(tuile, modelData, mouse.x, mouse.y);
                        else
                            racine.selection = modelData.chemin;
                    }
                    onDoubleClicked: mouse => {
                        if (mouse.button === Qt.LeftButton)
                            racine.ouvrirElement(modelData);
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
        anchors.bottomMargin: 42
        width: txtErrBureau.implicitWidth + 28
        height: 36
        radius: height / 2
        color: Theme.errorContainer
        z: 5

        Text {
            id: txtErrBureau
            anchors.centerIn: parent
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
