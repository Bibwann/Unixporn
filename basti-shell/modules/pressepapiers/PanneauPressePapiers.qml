import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.panneau
import qs.services

// Panneau d'historique du presse-papiers (Meta+V).
CadrePanneau {
    id: racine

    nom: "pressepapiers"
    largeurPanneau: 460
    hauteurPanneau: entete.height + champ.height + liste.height + 4 * Theme.espaceMoyen + 2 * Theme.espaceGrand

    readonly property var filtrees: {
        const q = saisie.text.trim().toLowerCase();
        const toutes = PressePapiers.entrees;
        if (!q)
            return toutes;
        return toutes.filter(e => (e.apercu || "").toLowerCase().includes(q) || (e.texte || "").toLowerCase().includes(q));
    }

    function choisir(entree) {
        if (!entree)
            return;
        PressePapiers.copier(entree);
        Etat.fermer();
    }

    onOuverture: {
        saisie.text = "";
        liste.currentIndex = 0;
        liste.contentY = 0;
        saisie.forceActiveFocus();
    }

    RowLayout {
        id: entete
        x: Theme.espaceGrand
        y: Theme.espaceGrand
        width: parent.width - 2 * Theme.espaceGrand
        height: 30
        spacing: 8

        Text {
            text: "content_paste"
            color: Theme.primary
            font.family: Theme.policeIcones
            font.pixelSize: Theme.px(20)
        }

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: "Presse-papiers" + (PressePapiers.entrees.length > 0 ? "  (" + PressePapiers.entrees.length + ")" : "")
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(14)
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }

        Rectangle {
            visible: PressePapiers.entrees.length > 0
            implicitWidth: txtVider.implicitWidth + 16
            implicitHeight: 26
            radius: height / 2
            color: maVider.containsMouse ? Theme.errorContainer : Theme.surfaceContainerHigh

            Text {
                id: txtVider
                anchors.centerIn: parent
                text: "Tout vider"
                color: maVider.containsMouse ? Theme.surErrorContainer : Theme.texteSecondaire
                font.family: Theme.policeTexte
                font.pixelSize: Theme.px(11)
                renderType: Text.NativeRendering
            }

            MouseArea {
                id: maVider
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: PressePapiers.vider()
            }
        }
    }

    Rectangle {
        id: champ
        x: Theme.espaceGrand
        y: entete.y + entete.height + Theme.espaceMoyen
        width: parent.width - 2 * Theme.espaceGrand
        height: 40
        radius: Theme.rayonMoyen
        color: Theme.surfaceContainerHigh
        border.width: saisie.activeFocus ? 2 : 0
        border.color: Theme.primary

        Text {
            id: loupe
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: "search"
            color: Theme.texteSecondaire
            font.family: Theme.policeIcones
            font.pixelSize: Theme.px(18)
        }

        Text {
            visible: saisie.text === ""
            anchors.left: loupe.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "Filtrer l'historique…"
            color: Qt.alpha(Theme.texteSecondaire, 0.7)
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(13)
            renderType: Text.NativeRendering
        }

        TextInput {
            id: saisie
            anchors.left: loupe.right
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.texte
            selectionColor: Theme.primaryContainer
            selectedTextColor: Theme.surPrimaryContainer
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(13)
            renderType: Text.NativeRendering
            clip: true
            onTextChanged: liste.currentIndex = 0
            onAccepted: {
                if (liste.currentIndex >= 0 && liste.currentIndex < racine.filtrees.length)
                    racine.choisir(racine.filtrees[liste.currentIndex]);
            }
            Keys.onDownPressed: liste.incrementCurrentIndex()
            Keys.onUpPressed: liste.decrementCurrentIndex()
            Keys.onEscapePressed: Etat.fermer()
        }
    }

    ListView {
        id: liste
        x: Theme.espaceGrand
        y: champ.y + champ.height + Theme.espaceMoyen
        width: parent.width - 2 * Theme.espaceGrand
        height: 360
        clip: true
        spacing: 6
        model: racine.filtrees
        boundsBehavior: Flickable.StopAtBounds

        Text {
            visible: racine.filtrees.length === 0
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: PressePapiers.entrees.length === 0 ? "Historique vide (copie un texte ou une image)" : "Aucun résultat"
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(13)
            renderType: Text.NativeRendering
        }

        delegate: Rectangle {
            id: carte
            required property var modelData
            required property int index
            readonly property bool sel: index === liste.currentIndex

            width: liste.width
            height: modelData.type === "image" ? 72 : Math.min(72, Math.max(46, txtEntree.implicitHeight + 18))
            radius: Theme.rayonMoyen
            color: sel ? Theme.primaryContainer : (maCarte.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)

            MouseArea {
                id: maCarte
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: racine.choisir(carte.modelData)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 8
                spacing: 10

                Image {
                    visible: carte.modelData.type === "image"
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 56
                    source: carte.modelData.type === "image" ? Etat.urlFichier(carte.modelData.chemin) : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(112, 112)
                }

                Text {
                    id: txtEntree
                    Layout.fillWidth: true
                    text: carte.modelData.apercu || ""
                    textFormat: Text.PlainText
                    color: carte.sel ? Theme.surPrimaryContainer : Theme.texte
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(12)
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }

                Item {
                    implicitWidth: 26
                    implicitHeight: 26

                    Text {
                        anchors.centerIn: parent
                        text: "close"
                        color: maSuppr.containsMouse ? Theme.error : (carte.sel ? Theme.surPrimaryContainer : Theme.texteSecondaire)
                        font.family: Theme.policeIcones
                        font.pixelSize: Theme.px(16)
                    }

                    MouseArea {
                        id: maSuppr
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: PressePapiers.supprimer(carte.modelData.id)
                    }
                }
            }
        }
    }
}
