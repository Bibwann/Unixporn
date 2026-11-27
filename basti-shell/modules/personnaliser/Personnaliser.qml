import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

FloatingWindow {
    id: racine

    property int onglet: 0
    property bool generation: false
    property bool confirmation: false

    readonly property var onglets: [
        { "icone": "palette", "nom": "Couleurs", "page": "PageCouleurs.qml" },
        { "icone": "wallpaper", "nom": "Fond", "page": "PageFond.qml" },
        { "icone": "toolbar", "nom": "Barre", "page": "PageBarre.qml" },
        { "icone": "desktop_windows", "nom": "Bureaux", "page": "PageBureaux.qml" },
        { "icone": "web_asset", "nom": "Panneaux", "page": "PagePanneaux.qml" },
        { "icone": "rounded_corner", "nom": "Bordures", "page": "PageBordures.qml" },
        { "icone": "animation", "nom": "Animations", "page": "PageAnimations.qml" },
        { "icone": "text_fields", "nom": "Police", "page": "PagePolice.qml" },
        { "icone": "tune", "nom": "Système", "page": "PageSysteme.qml" },
        { "icone": "info", "nom": "À propos", "page": "PageAPropos.qml" }
    ]

    title: "basti-shell — Personnaliser"
    visible: Etat.personnaliser
    color: Theme.surface
    implicitWidth: 900
    implicitHeight: 620
    minimumSize: Qt.size(720, 480)

    onClosed: Etat.personnaliser = false

    // Palette : relancée par bridge/couleurs.sh, regroupe les changements rapprochés.
    function regenerer() {
        relance.restart();
    }

    Timer {
        id: relance

        interval: 350
        onTriggered: {
            if (palette.running) {
                relance.restart();
                return;
            }
            racine.generation = true;
            palette.running = true;
        }
    }

    Process {
        id: palette

        command: ["bash", Quickshell.shellDir + "/bridge/couleurs.sh"]
        onRunningChanged: if (!running)
            racine.generation = false
    }

    // Fenêtres : KWin (effet shapecorners), regroupé et relancé si besoin.
    function appliquerKwin() {
        kwin.restart();
    }

    Timer {
        id: kwin

        interval: 250
        onTriggered: {
            if (appliqueKwin.running) {
                kwin.restart();
                return;
            }
            const r = Parametres.valeur("bordures.rayonFenetres");
            const o = Parametres.valeur("bordures.ombreFenetres");
            const c = Parametres.valeur("bordures.contourFenetres") ? 1 : 0;
            const k = "kwriteconfig6 --file kwinrc --group Round-Corners --key ";
            appliqueKwin.command = ["bash", "-c", `${k}Size ${r}; ${k}InactiveCornerRadius ${r}; ${k}ShadowSize ${o}; ${k}OutlineThickness ${c}; `
                + "dbus-send --session --type=method_call --dest=org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect string:kwin4_effect_shapecorners"];
            appliqueKwin.running = true;
        }
    }

    Process {
        id: appliqueKwin
    }

    function appliquerBoutons() {
        majBoutons.running = false;
        majBoutons.running = true;
    }

    Process {
        id: majBoutons
        command: ["sh", "-c", "python3 \"$HOME/.local/share/ui-styles/basti-shell-couleurs.py\" >/dev/null 2>&1 && dbus-send --session --dest=org.kde.KWin --type=method_call /KWin org.kde.KWin.reconfigure"]
    }

    // Fondu + léger glissement entre onglets.
    function allerA(i) {
        if (i === onglet)
            return;
        confirmation = false;
        onglet = i;
        transition.restart();
    }

    SequentialAnimation {
        id: transition

        ParallelAnimation {
            NumberAnimation { target: chargeur; property: "opacity"; to: 0; duration: Theme.dureeRapide * 0.6; easing.type: Theme.courbeDouce }
            NumberAnimation { target: chargeur; property: "decalage"; to: -12; duration: Theme.dureeRapide * 0.6; easing.type: Theme.courbeDouce }
        }
        ScriptAction { script: { chargeur.source = racine.onglets[racine.onglet].page; chargeur.decalage = 16; } }
        ParallelAnimation {
            NumberAnimation { target: chargeur; property: "opacity"; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            NumberAnimation { target: chargeur; property: "decalage"; to: 0; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
    }

    Item {
        anchors.fill: parent

        Rectangle {
            id: barreLaterale

            width: 210
            height: parent.height
            color: Theme.surfaceContainerLow

            Rectangle {
                id: indicateur

                x: 12
                y: 12 + racine.onglet * 46
                width: parent.width - 24
                height: 40
                radius: Theme.rayonMoyen
                color: Theme.primaryContainer

                Behavior on y {
                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
                }
            }

            Repeater {
                model: racine.onglets

                delegate: Item {
                    id: ligne

                    required property var modelData
                    required property int index
                    readonly property bool actif: racine.onglet === index

                    x: 12
                    y: 12 + index * 46
                    width: barreLaterale.width - 24
                    height: 40

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.rayonMoyen
                        color: Theme.surfaceContainerHighest
                        opacity: !ligne.actif && zone.containsMouse ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 14 + (Theme.niveauAnim >= 3 && zone.containsMouse ? 4 : 0)
                        spacing: 12

                        Behavior on x {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
                        }

                        Text {
                            text: ligne.modelData.icone
                            color: ligne.actif ? Theme.surPrimaryContainer : Theme.texteSecondaire
                            font.family: Theme.policeIcones
                            font.pixelSize: 22
                            renderType: Text.NativeRendering

                            Behavior on color {
                                ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: ligne.modelData.nom
                            color: ligne.actif ? Theme.surPrimaryContainer : Theme.texte
                            font.family: Theme.policeTexte
                            font.pixelSize: Theme.tailleTexte
                            font.weight: ligne.actif ? Font.Medium : Font.Normal
                            renderType: Text.NativeRendering

                            Behavior on color {
                                ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                            }
                        }
                    }

                    MouseArea {
                        id: zone

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: racine.allerA(ligne.index)
                    }
                }
            }
        }

        Loader {
            id: chargeur

            property real decalage: 0

            anchors.left: barreLaterale.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: pied.top
            anchors.topMargin: decalage
            anchors.bottomMargin: -decalage
            source: racine.onglets[racine.onglet].page
            onLoaded: item.fenetre = racine
        }

        Rectangle {
            id: pied

            anchors.left: barreLaterale.right
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 60
            color: Theme.surface

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.outlineVariant
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Text {
                    visible: racine.confirmation
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Tout remettre par défaut ?"
                    color: Theme.texte
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.tailleTexte
                    renderType: Text.NativeRendering
                }

                Bouton {
                    visible: racine.confirmation
                    texte: "Annuler"
                    onClique: racine.confirmation = false
                }

                Bouton {
                    texte: racine.confirmation ? "Confirmer" : "Réinitialiser"
                    accent: racine.confirmation
                    onClique: {
                        if (!racine.confirmation) {
                            racine.confirmation = true;
                            return;
                        }
                        racine.confirmation = false;
                        Parametres.reinitialiser();
                        racine.regenerer();
                        racine.appliquerKwin();
                    }
                }
            }
        }
    }
}
