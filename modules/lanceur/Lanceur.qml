import QtQuick
import Quickshell
import qs.modules.panneau
import qs.services

CadrePanneau {
    id: racine

    nom: "lanceur"
    largeurPanneau: 460
    hauteurPanneau: champ.height + liste.height + 3 * Theme.espaceGrand

    property var resultats: []

    function normaliser(texte) {
        return (texte ?? "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
    }

    function rechercher() {
        const requete = normaliser(saisie.text.trim());
        const applis = DesktopEntries.applications.values.filter(a => !a.noDisplay);
        const nom = a => normaliser(a.name);

        if (requete === "") {
            resultats = applis.sort((a, b) => nom(a).localeCompare(nom(b)));
            return;
        }

        const score = a => {
            const n = nom(a);
            if (n.startsWith(requete))
                return 0;
            if (n.includes(requete))
                return 1;
            if (normaliser(a.genericName).includes(requete))
                return 2;
            if (a.keywords.some(k => normaliser(k).includes(requete)))
                return 3;
            return -1;
        };

        resultats = applis
            .map(a => ({ "appli": a, "score": score(a) }))
            .filter(r => r.score >= 0)
            .sort((a, b) => a.score - b.score || nom(a.appli).localeCompare(nom(b.appli)))
            .map(r => r.appli);
    }

    function lancer() {
        if (liste.currentIndex < 0 || liste.currentIndex >= resultats.length)
            return;
        resultats[liste.currentIndex].execute();
        Etat.fermer();
    }

    onOuverture: {
        saisie.text = "";
        rechercher();
        liste.currentIndex = 0;
        saisie.forceActiveFocus();
    }

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            racine.rechercher();
        }
    }

    Rectangle {
        id: champ
        x: Theme.espaceGrand
        y: Theme.espaceGrand
        width: parent.width - 2 * Theme.espaceGrand
        height: 48
        radius: Theme.rayonMoyen
        color: Theme.surfaceContainerHigh
        border.width: saisie.activeFocus ? 2 : 0
        border.color: Theme.primary

        Text {
            id: loupe
            anchors.left: parent.left
            anchors.leftMargin: Theme.espaceGrand
            anchors.verticalCenter: parent.verticalCenter
            text: "search"
            color: Theme.texteSecondaire
            font.family: Theme.policeIcones
            font.pixelSize: 22
        }

        TextInput {
            id: saisie
            anchors.left: loupe.right
            anchors.leftMargin: Theme.espaceMoyen
            anchors.right: parent.right
            anchors.rightMargin: Theme.espaceGrand
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.texte
            selectionColor: Theme.primaryContainer
            selectedTextColor: Theme.surPrimaryContainer
            font.family: Theme.policeTexte
            renderType: Text.NativeRendering
            font.pixelSize: 16
            clip: true

            onTextChanged: {
                racine.rechercher();
                liste.currentIndex = 0;
            }
            onAccepted: racine.lancer()

            Keys.onDownPressed: liste.incrementCurrentIndex()
            Keys.onUpPressed: liste.decrementCurrentIndex()
        }
    }

    ListView {
        id: liste
        x: Theme.espaceGrand
        y: champ.y + champ.height + Theme.espaceGrand
        width: parent.width - 2 * Theme.espaceGrand
        height: 8 * 56
        clip: true
        model: racine.resultats
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: Theme.dureeNormale
        highlightMoveVelocity: -1
        highlightFollowsCurrentItem: true

        highlight: Rectangle {
            radius: Theme.rayonMoyen
            color: Theme.primaryContainer
        }

        delegate: Item {
            id: ligne

            required property var modelData
            required property int index

            width: liste.width
            height: 56

            Image {
                id: icone
                x: Theme.espaceMoyen + 4
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 32
                sourceSize: Qt.size(32, 32)
                source: Quickshell.iconPath(ligne.modelData.icon, "application-x-executable")
            }

            Column {
                anchors.left: icone.right
                anchors.leftMargin: Theme.espaceGrand
                anchors.right: parent.right
                anchors.rightMargin: Theme.espaceGrand
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    width: parent.width
                    text: ligne.modelData.name
                    elide: Text.ElideRight
                    color: ligne.index === liste.currentIndex ? Theme.surPrimaryContainer : Theme.texte
                    font.family: Theme.policeTexte
                    renderType: Text.NativeRendering
                    font.pixelSize: 15

                    Behavior on color {
                        ColorAnimation { duration: Theme.dureeRapide }
                    }
                }

                Text {
                    width: parent.width
                    visible: text !== ""
                    text: ligne.modelData.comment
                    elide: Text.ElideRight
                    color: Theme.texteSecondaire
                    font.family: Theme.policeTexte
                    renderType: Text.NativeRendering
                    font.pixelSize: 12
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: liste.currentIndex = ligne.index
                onClicked: {
                    liste.currentIndex = ligne.index;
                    racine.lancer();
                }
            }
        }
    }
}
