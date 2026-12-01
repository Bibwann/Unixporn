import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

FloatingWindow {
    id: racine

    property int onglet: 0
    readonly property bool generation: Etat.generationPalette
    property bool confirmation: false

    // rangés par zone de l'écran ; `groupe` ouvre une rubrique, `cle` est le nom demandé par Etat.ongletDemande
    readonly property var onglets: [
        { "groupe": "Apparence", "icone": "wallpaper", "cle": "Fond", "nom": "Fond d'écran", "page": "PageFond.qml" },
        { "icone": "palette", "cle": "Couleurs", "nom": "Couleurs et police", "page": "PageCouleurs.qml" },
        { "icone": "rounded_corner", "cle": "Bordures", "nom": "Fenêtres et bordures", "page": "PageBordures.qml" },
        { "groupe": "Bureau", "icone": "toolbar", "cle": "Barre", "nom": "Barre", "page": "PageBarre.qml" },
        { "icone": "bubble_chart", "cle": "Bulles", "nom": "Bulles et widgets", "page": "PageBulles.qml" },
        { "icone": "web_asset", "cle": "Panneaux", "nom": "Panneaux", "page": "PagePanneaux.qml" },
        { "icone": "desktop_windows", "cle": "Bureaux", "nom": "Bureaux virtuels", "page": "PageBureaux.qml" },
        { "groupe": "Mouvement", "icone": "animation", "cle": "Animations", "nom": "Animations", "page": "PageAnimations.qml" },
        { "groupe": "Ordinateur", "icone": "tune", "cle": "Système", "nom": "Système", "page": "PageSysteme.qml" },
        { "icone": "dashboard_customize", "cle": "Avancé", "nom": "Disposition avancée", "page": "PageAvance.qml" },
        { "icone": "info", "cle": "À propos", "nom": "À propos", "page": "PageAPropos.qml" }
    ]

    // haut de chaque ligne de la barre latérale, titres de rubrique compris
    readonly property var hauteurs: {
        let y = 6;
        return onglets.map(o => {
            if (o.groupe)
                y += 26;
            const ici = y;
            y += pas;
            return ici;
        });
    }
    readonly property int pas: 40

    title: "basti-shell — Personnaliser"
    visible: Etat.personnaliser
    color: Theme.surface
    implicitWidth: 900
    implicitHeight: 640
    minimumSize: Qt.size(720, 580)

    onClosed: Etat.personnaliser = false

    Shortcut {
        sequence: "Escape"
        onActivated: {
            if (racine.confirmation)
                racine.confirmation = false;
            else
                Etat.personnaliser = false;
        }
    }

    // Palette, KWin et boutons de fenêtre délégués au singleton Etat (survivent à la fermeture de la fenêtre).
    function regenerer() {
        Etat.regenererPaletteBientot();
    }

    function montrerDemande() {
        const i = onglets.findIndex(o => o.cle === Etat.ongletDemande);
        if (i >= 0)
            allerA(i);
    }

    // à la création aussi : la demande peut précéder le chargement de la fenêtre
    Component.onCompleted: montrerDemande()
    Connections {
        target: Etat
        function onOngletDemandeChanged() { racine.montrerDemande(); }
    }

    function appliquerKwin() {
        Etat.appliquerKwin();
    }

    function appliquerBoutons() {
        Etat.appliquerBoutonsFenetre();
    }

    // Fondu + léger glissement entre onglets.
    function allerA(i) {
        confirmation = false;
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

            width: 230
            height: parent.height
            color: Theme.surfaceContainerLow

            Rectangle {
                id: indicateur

                x: 12
                y: racine.hauteurs[racine.onglet]
                width: parent.width - 24
                height: racine.pas - 4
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
                    y: racine.hauteurs[index]
                    width: barreLaterale.width - 24
                    height: racine.pas - 4

                    Text {
                        visible: !!ligne.modelData.groupe
                        x: 14
                        y: -20
                        textFormat: Text.PlainText
                        text: (ligne.modelData.groupe ?? "").toUpperCase()
                        color: Theme.outline
                        font.family: Theme.policeTexte
                        font.pixelSize: Theme.px(10)
                        font.letterSpacing: 1.2
                        renderType: Text.NativeRendering
                    }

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
                            textFormat: Text.PlainText
                            text: ligne.modelData.icone
                            color: ligne.actif ? Theme.surPrimaryContainer : Theme.texteSecondaire
                            font.family: Theme.policeIcones
                            font.pixelSize: Theme.px(22)
                            renderType: Text.NativeRendering

                            Behavior on color {
                                ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText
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

                // remet TOUT par défaut : proposé seulement sur « À propos », pas au pied de chaque onglet
                Bouton {
                    visible: racine.onglets[racine.onglet].page === "PageAPropos.qml"
                    texte: racine.confirmation ? "Confirmer" : "Tout réinitialiser"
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
