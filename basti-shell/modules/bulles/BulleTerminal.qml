import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Mini-terminal interactif en bulle paysagère redimensionnable (325x220 -> 800x540), lisible et fluide.
Rectangle {
    id: racine

    readonly property string maison: Quickshell.env("HOME") || "/"
    property string dossier: maison
    property string dossierPrecedent: maison
    property var entrees: []        // [{ genre: "cmd"|"out"|"err", texte: "..." }]
    property string derniereSortie: ""
    property var historique: []
    property int idxHist: -1
    property bool enCours: false

    // Compatibilité avec Visuel.secouer(force)
    function secouer(force) {}

    radius: Theme.rayonMoyen + 4
    color: Qt.alpha(Theme.surfaceContainer, 0.94)
    border.width: saisie.activeFocus ? 1.5 : 1
    border.color: saisie.activeFocus ? Theme.primary : Qt.alpha(Theme.outlineVariant, 0.85)
    clip: true

    Behavior on border.color {
        ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
    }

    readonly property string dossierAffiche: {
        const d = dossier.replace(/\/+$/, "");
        if (d === "" || d === "/")
            return "/";
        if (d === maison)
            return "~";
        if (d.startsWith(maison + "/"))
            return "~/" + d.slice(maison.length + 1);
        return d;
    }

    readonly property string suggestion: {
        const t = saisie.text;
        if (t.length < 1)
            return "";
        for (let i = historique.length - 1; i >= 0; i--) {
            if (historique[i].startsWith(t) && historique[i] !== t)
                return historique[i].slice(t.length);
        }
        return "";
    }

    function echapperHtml(s) {
        return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;");
    }

    function nettoyerAnsi(s) {
        return s
            .replace(/\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)/g, "")
            .replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "")
            .replace(/\r/g, "");
    }

    readonly property string htmlSortie: {
        if (entrees.length === 0)
            return "<span style='color:" + Theme.texteSecondaire + "'>Mini-terminal fish · clique en bas pour taper (Entrée, ↑/↓, →, Ctrl+C, Ctrl+L)</span>";
        const morceaux = [];
        for (let i = 0; i < entrees.length; i++) {
            const e = entrees[i];
            const t = echapperHtml(e.texte);
            if (e.genre === "cmd")
                morceaux.push("<span style='color:" + Theme.primary + ";font-weight:600'>" + t + "</span>");
            else if (e.genre === "err")
                morceaux.push("<span style='color:" + Theme.error + "'>" + t + "</span>");
            else
                morceaux.push("<span style='color:" + Theme.texte + "'>" + t + "</span>");
        }
        return morceaux.join("<br/>");
    }

    function ajouter(genre, txt) {
        const propre = nettoyerAnsi(txt);
        const suite = entrees.concat({ "genre": genre, "texte": propre });
        entrees = suite.length > 300 ? suite.slice(suite.length - 300) : suite;
        if (genre !== "cmd")
            derniereSortie = derniereSortie === "" ? propre : (derniereSortie + "\n" + propre);
        Qt.callLater(() => {
            if (defile.contentHeight > defile.height)
                defile.contentY = defile.contentHeight - defile.height;
        });
    }

    function lancer(brut) {
        const cmd = brut.trim();
        saisie.text = "";
        idxHist = -1;
        if (cmd === "")
            return;
        if (historique.length === 0 || historique[historique.length - 1] !== cmd)
            historique = historique.concat(cmd).slice(-100);
        if (cmd === "clear" || cmd === "cls") {
            entrees = [];
            derniereSortie = "";
            return;
        }
        if (cmd === "cd -") {
            const tmp = dossier;
            dossier = dossierPrecedent;
            dossierPrecedent = tmp;
            ajouter("cmd", dossierAffiche + " ❯ cd -");
            return;
        }
        if (proc.running) {
            ajouter("err", "Commande déjà en cours (Ctrl+C pour arrêter)");
            return;
        }
        derniereSortie = "";
        ajouter("cmd", dossierAffiche + " ❯ " + cmd);
        enCours = true;
        const script = cmd + "\nset -l _s $status\nprintf '\\n__BASTI_PWD__:%s\\n' \"$PWD\"\nexit $_s";
        proc.workingDirectory = dossier;
        proc.command = ["fish", "-c", script];
        proc.running = true;
    }

    Process {
        id: proc
        stdout: SplitParser {
            onRead: ligne => {
                if (ligne.startsWith("__BASTI_PWD__:")) {
                    const p = ligne.slice(14).trim();
                    if (p !== "" && p !== racine.dossier) {
                        racine.dossierPrecedent = racine.dossier;
                        racine.dossier = p;
                    }
                } else {
                    racine.ajouter("out", ligne);
                }
            }
        }
        stderr: SplitParser {
            onRead: ligne => racine.ajouter("err", ligne)
        }
        onExited: code => {
            racine.enCours = false;
            if (code !== 0)
                racine.ajouter("err", "[exit " + code + "]");
        }
    }

    // Barre supérieure (32 px) : laisse passer le drag de la bulle sauf sur les 3 boutons
    Rectangle {
        id: barre
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 32
        color: Qt.alpha(Theme.surfaceContainerLow, 0.92)

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Qt.alpha(Theme.outlineVariant, 0.55)
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: actions.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: "terminal"
                color: racine.enCours ? Theme.tertiary : Theme.primary
                font.family: Theme.policeIcones
                font.pixelSize: 16
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24
                textFormat: Text.PlainText
                text: racine.dossierAffiche
                elide: Text.ElideMiddle
                color: Theme.texte
                font.family: Theme.policeTexte
                font.pixelSize: 12
                font.weight: Font.Medium
                renderType: Text.NativeRendering
            }
        }

        Row {
            id: actions
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Rectangle {
                width: 24
                height: 24
                radius: 7
                visible: racine.derniereSortie !== ""
                color: maCopy.containsMouse ? Theme.surfaceContainerHighest : "transparent"

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "content_copy"
                    color: Theme.texteSecondaire
                    font.family: Theme.policeIcones
                    font.pixelSize: 15
                }
                MouseArea {
                    id: maCopy
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["wl-copy", "--", racine.derniereSortie])
                }
            }

            Rectangle {
                width: 24
                height: 24
                radius: 7
                color: maClear.containsMouse ? Theme.surfaceContainerHighest : "transparent"

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "delete_sweep"
                    color: Theme.texteSecondaire
                    font.family: Theme.policeIcones
                    font.pixelSize: 16
                }
                MouseArea {
                    id: maClear
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        racine.entrees = [];
                        racine.derniereSortie = "";
                    }
                }
            }

            Rectangle {
                width: 24
                height: 24
                radius: 7
                color: maGrand.containsMouse ? Theme.primaryContainer : "transparent"

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "open_in_new"
                    color: Theme.primary
                    font.family: Theme.policeIcones
                    font.pixelSize: 16
                }
                MouseArea {
                    id: maGrand
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Etat.lancerAppli(["basti-term", "--directory", racine.dossier])
                }
            }
        }
    }

    // Zone de sortie lisible, sélectionnable et défilable à la molette / au doigt
    Flickable {
        id: defile
        anchors.top: barre.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.bottom: ligneSaisie.top
        anchors.bottomMargin: 8
        contentWidth: width
        contentHeight: sortieTexte.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        WheelHandler {
            onWheel: ev => {
                const maxY = Math.max(0, defile.contentHeight - defile.height);
                defile.contentY = Math.max(0, Math.min(maxY, defile.contentY - ev.angleDelta.y * 0.6));
                ev.accepted = true;
            }
        }

        TextEdit {
            id: sortieTexte
            width: defile.width
            readOnly: true
            selectByMouse: true
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.RichText
            text: racine.htmlSortie
            selectionColor: Theme.primaryContainer
            selectedTextColor: Theme.surPrimaryContainer
            font.family: "FiraCode Nerd Font Mono"
            font.pixelSize: 12
        }

        MouseArea {
            anchors.fill: parent
            propagateComposedEvents: true
            onClicked: mouse => {
                saisie.forceActiveFocus();
                mouse.accepted = false;
            }
        }
    }

    // Ligne de commande en bas
    Rectangle {
        id: ligneSaisie
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        height: 34
        radius: Theme.rayonPetit + 2
        color: saisie.activeFocus ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
        border.width: saisie.activeFocus ? 1.5 : 1
        border.color: saisie.activeFocus ? Theme.primary : Qt.alpha(Theme.outlineVariant, 0.5)

        Behavior on border.color {
            ColorAnimation { duration: Theme.dureeRapide }
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: racine.enCours ? "…" : "❯"
                color: racine.enCours ? Theme.tertiary : Theme.primary
                font.family: "FiraCode Nerd Font Mono"
                font.pixelSize: 13
                font.bold: true
            }

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 20
                height: parent.height
                clip: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: saisie.cursorRectangle.x
                    visible: racine.suggestion !== "" && saisie.cursorPosition === saisie.text.length
                    textFormat: Text.PlainText
                    text: racine.suggestion
                    color: Theme.outline
                    font.family: "FiraCode Nerd Font Mono"
                    font.pixelSize: 12
                }

                TextInput {
                    id: saisie
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.texte
                    selectionColor: Theme.primaryContainer
                    selectedTextColor: Theme.surPrimaryContainer
                    font.family: "FiraCode Nerd Font Mono"
                    font.pixelSize: 12
                    selectByMouse: true

                    onAccepted: racine.lancer(text)

                    Keys.onPressed: ev => {
                        if (ev.key === Qt.Key_Escape) {
                            saisie.focus = false;
                            ev.accepted = true;
                        } else if ((ev.modifiers & Qt.ControlModifier) && ev.key === Qt.Key_L) {
                            racine.entrees = [];
                            racine.derniereSortie = "";
                            ev.accepted = true;
                        } else if ((ev.modifiers & Qt.ControlModifier) && ev.key === Qt.Key_C) {
                            if (proc.running) {
                                proc.running = false;
                                racine.enCours = false;
                                racine.ajouter("err", "^C");
                                ev.accepted = true;
                            }
                        } else if ((ev.key === Qt.Key_Right || ev.key === Qt.Key_Tab) && racine.suggestion !== "" && saisie.cursorPosition === saisie.text.length) {
                            saisie.text += racine.suggestion;
                            saisie.cursorPosition = saisie.text.length;
                            ev.accepted = true;
                        } else if (ev.key === Qt.Key_Up && racine.historique.length > 0) {
                            racine.idxHist = racine.idxHist < 0 ? racine.historique.length - 1 : Math.max(0, racine.idxHist - 1);
                            saisie.text = racine.historique[racine.idxHist];
                            saisie.cursorPosition = saisie.text.length;
                            ev.accepted = true;
                        } else if (ev.key === Qt.Key_Down && racine.historique.length > 0) {
                            if (racine.idxHist < 0)
                                return;
                            if (racine.idxHist >= racine.historique.length - 1) {
                                racine.idxHist = -1;
                                saisie.text = "";
                            } else {
                                racine.idxHist++;
                                saisie.text = racine.historique[racine.idxHist];
                                saisie.cursorPosition = saisie.text.length;
                            }
                            ev.accepted = true;
                        }
                    }
                }
            }
        }
    }
}
