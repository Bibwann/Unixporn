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
    property var parId: ({})
    property bool cascade: false
    property bool lancement: false

    function normaliser(texte) {
        return (texte ?? "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
    }

    function rechercher() {
        const requete = normaliser(saisie.text.trim());
        const applis = DesktopEntries.applications.values.filter(a => !a.noDisplay);
        const nom = a => normaliser(a.name);

        if (requete === "") {
            synchroniser(applis.sort((a, b) => nom(a).localeCompare(nom(b))));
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

        synchroniser(applis
            .map(a => ({ "appli": a, "score": score(a) }))
            .filter(r => r.score >= 0)
            .sort((a, b) => a.score - b.score || nom(a.appli).localeCompare(nom(b.appli)))
            .map(r => r.appli));
    }

    // met le ListModel en phase avec la liste triée, ligne par ligne, pour que add/remove/displaced s'animent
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

    function lancer() {
        if (lancement || liste.currentIndex < 0 || liste.currentIndex >= resultats.length)
            return;
        resultats[liste.currentIndex].execute();
        if (Theme.niveauAnim === 0 || !liste.currentItem) {
            Etat.fermer();
            return;
        }
        lancement = true;
        liste.currentItem.lancerAnimation();
    }

    onOuverture: {
        lancement = false;
        cascade = true;
        finCascade.restart();
        saisie.text = "";
        modele.clear();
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

    ListModel {
        id: modele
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
        border.width: 2
        border.color: saisie.activeFocus ? Theme.primary : Qt.alpha(Theme.primary, 0)

        Behavior on border.color {
            ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }

        // halo qui s'illumine au focus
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
            text: "search"
            color: saisie.activeFocus ? Theme.primary : Theme.texteSecondaire
            font.family: Theme.policeIcones
            font.pixelSize: 22

            Behavior on color {
                ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
            }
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
                liste.defilerVers(0);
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
        model: modele
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        highlightFollowsCurrentItem: false

        // défilement doux : tout passe par cette animation (molette, clavier, retour en haut)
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
            if (!currentItem)
                return;
            const haut = currentItem.y;
            const bas = haut + currentItem.height;
            const cible = defil.running ? defil.to : contentY;
            if (haut < cible)
                defilerVers(haut);
            else if (bas > cible + height)
                defilerVers(bas - height);
        }

        WheelHandler {
            onWheel: event => liste.defilerVers((defil.running ? defil.to : liste.contentY) - event.angleDelta.y * 0.7)
        }

        // surbrillance qui glisse avec un ressort
        highlight: Rectangle {
            width: liste.width
            height: 56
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
            height: 56

            function lancerAnimation() {
                animLancement.start();
            }

            // cascade à l'ouverture : glissement + fondu, décalé par ligne
            property real entree: 1

            SequentialAnimation {
                id: animEntree
                PauseAnimation { duration: racine.delaiContenu + Math.min(ligne.index, 9) * 25 * Theme.facteurDuree }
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
                    sourceSize: Qt.size(32, 32)
                    source: Quickshell.iconPath(ligne.appli?.icon ?? "", "application-x-executable")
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
                        font.pixelSize: 15

                        Behavior on color {
                            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: ligne.appli?.comment ?? ""
                        elide: Text.ElideRight
                        color: Theme.texteSecondaire
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: 12
                    }
                }
            }

            // lancement : l'icône grossit et s'efface, puis le panneau se ferme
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
                onPositionChanged: if (!racine.lancement) liste.currentIndex = ligne.index
                onClicked: {
                    liste.currentIndex = ligne.index;
                    racine.lancer();
                }
            }
        }
    }
}
