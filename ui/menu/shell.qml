import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Menu « ui » : carrousel plein écran des styles du bureau, lancé par `ui menu` (Meta+Maj+U).
// Indépendant de basti-shell : il tourne sous tous les styles et s'arrête dès qu'on le ferme.
ShellRoot {
    id: menu

    property var styles: []          // [{ id, desc, actif }], lu dans `ui list`
    property var reglages: ({})      // { style: { cle: valeur } }, lu dans `ui reglages`
    readonly property string ui: Quickshell.env("UI_CMD") || "ui"
    property int index: 0
    property bool reglagesOuverts: Quickshell.env("UI_MENU_REGLAGES") === "reglages"
    property bool fermeture: false

    readonly property var noms: ({ bastishell: "basti-shell", fedora: "Fedora KDE", windows: "Windows 11", macos: "macOS" })
    readonly property var courant: styles[index] ?? null

    function fermer() {
        fermeture = true;
        sortie.start();
    }
    function appliquer(id) {
        if (styles.find(s => s.id === id)?.actif) {
            fermer();
            return;
        }
        Quickshell.execDetached([ui, id]);
        fermer();
    }
    function regler(style, cle, valeur) {
        ecriture.command = [ui, "regler", style, cle, valeur];
        ecriture.running = true;
    }
    function aller(i) {
        index = Math.max(0, Math.min(styles.length - 1, i));
    }

    Process {
        id: ecriture
        onExited: lecture.running = true
    }
    Process {
        id: lecture
        running: true
        command: [menu.ui, "reglages"]
        stdout: StdioCollector {
            onStreamFinished: {
                const r = {};
                for (const ligne of text.split("\n")) {
                    const m = ligne.match(/^(\w+)\.(\w+)=(.*)$/);
                    if (m) { r[m[1]] = r[m[1]] ?? {}; r[m[1]][m[2]] = m[3]; }
                }
                menu.reglages = r;
            }
        }
    }
    Process {
        running: true
        command: [menu.ui, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const liste = [];
                for (const ligne of text.split("\n")) {
                    const m = ligne.match(/^([* ]) (\S+)\s+(.*)$/);
                    if (m) liste.push({ id: m[2], desc: m[3], actif: m[1] === "*" });
                }
                menu.styles = liste;
                const voulu = liste.findIndex(s => s.id === Quickshell.env("UI_MENU_STYLE"));
                menu.index = Math.max(0, voulu >= 0 ? voulu : liste.findIndex(s => s.actif));
            }
        }
    }

    Process {
        id: selecteur
        property string style: ""
        command: ["kdialog", "--title", "Fond d'écran", "--getopenfilename",
            Quickshell.env("HOME") + "/Pictures", "Images (*.png *.jpg *.jpeg *.webp *.avif)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const chemin = text.trim();
                if (chemin) menu.regler(selecteur.style, "fond", chemin);
            }
        }
        onExited: fenetre.visible = true
    }

    PanelWindow {
        id: fenetre

        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "ui-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        anchors { top: true; bottom: true; left: true; right: true }

        BackgroundEffect.blurRegion: Region { item: voile }

        Rectangle {
            id: voile
            anchors.fill: parent
            color: "#c8080a10"
            opacity: 0

            NumberAnimation on opacity { id: entree; to: 1; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation on opacity {
                id: sortie
                running: false
                to: 0; duration: 180; easing.type: Easing.InCubic
                onFinished: Qt.quit()
            }

            MouseArea {
                anchors.fill: parent
                onClicked: menu.reglagesOuverts ? menu.reglagesOuverts = false : menu.fermer()
            }

            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) menu.reglagesOuverts ? menu.reglagesOuverts = false : menu.fermer();
                else if (e.key === Qt.Key_Left) menu.aller(menu.index - 1);
                else if (e.key === Qt.Key_Right) menu.aller(menu.index + 1);
                else if (e.key === Qt.Key_Tab || e.key === Qt.Key_R) menu.reglagesOuverts = !menu.reglagesOuverts;
                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && menu.courant) menu.appliquer(menu.courant.id);
                else return;
                e.accepted = true;
            }

            // titre du style sous le curseur
            Column {
                id: titre
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.06
                spacing: 6

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 12
                    Text {
                        text: menu.courant ? (menu.noms[menu.courant.id] ?? menu.courant.id) : ""
                        color: "white"
                        font.pixelSize: 34
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        visible: menu.courant?.actif ?? false
                        anchors.verticalCenter: parent.verticalCenter
                        width: badge.width + 20; height: 26; radius: 13
                        color: "#33ffffff"
                        Text { id: badge; anchors.centerIn: parent; text: "actif"; color: "white"; font.pixelSize: 14 }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: menu.courant?.desc ?? ""
                    color: "#c8ffffff"
                    font.pixelSize: 16
                }
            }

            // carrousel
            Item {
                id: scene
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: titre.bottom
                anchors.bottom: pied.top
                anchors.margins: 24

                readonly property real largeurCarte: Math.min(width * 0.62, (height - 20) * 1.6)

                Repeater {
                    model: menu.styles

                    Carte {
                        required property var modelData
                        required property int index
                        style: modelData.id
                        actif: modelData.actif
                        enAvant: index === menu.index
                        decalage: index - menu.index
                        largeur: scene.largeurCarte
                        fondDefaut: Quickshell.env("UI_FOND") ?? ""
                        reglages: menu.reglages[modelData.id] ?? {}
                        onChoisie: menu.index === index ? menu.appliquer(style) : menu.aller(index)
                    }
                }

                Reglages {
                    style: menu.courant?.id ?? ""
                    valeurs: menu.reglages[style] ?? {}
                    onRegler: (cle, valeur) => menu.regler(style, cle, valeur)
                    onChoisirImage: {
                        fenetre.visible = false;   // le menu couvre tout : le sélecteur passerait dessous
                        selecteur.style = style;
                        selecteur.running = true;
                    }
                    onPersonnaliser: {
                        Quickshell.execDetached([menu.ui, "perso"]);
                        menu.fermer();
                    }
                    ouvert: menu.reglagesOuverts
                    actif: menu.courant?.actif ?? false
                    anchors.verticalCenter: parent.verticalCenter
                    x: (parent.width + scene.largeurCarte) / 2 - width - 18
                    height: scene.largeurCarte / 1.6 - 36
                }
            }

            // points et aide
            Column {
                id: pied
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: parent.height * 0.05
                spacing: 16

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    Repeater {
                        model: menu.styles.length
                        Rectangle {
                            required property int index
                            width: index === menu.index ? 28 : 8; height: 8; radius: 4
                            color: index === menu.index ? "white" : "#66ffffff"
                            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 28
                    Repeater {
                        model: [["←  →", "choisir"], ["Entrée", "appliquer"], ["Tab", "réglages"], ["Échap", "fermer"]]
                        Row {
                            required property var modelData
                            spacing: 8
                            Rectangle {
                                width: touche.width + 14; height: 24; radius: 6
                                color: "#26ffffff"
                                border.color: "#40ffffff"
                                Text { id: touche; anchors.centerIn: parent; text: modelData[0]; color: "white"; font.pixelSize: 13 }
                            }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: "#b0ffffff"; font.pixelSize: 14 }
                        }
                    }
                }
            }
        }
    }
}
