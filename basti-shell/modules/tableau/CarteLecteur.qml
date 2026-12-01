import QtQuick
import Quickshell.Services.Mpris
import qs.services

Carte {
    id: racine

    // un lecteur arrêté (Brave en garde un en permanence) n'a rien à montrer
    readonly property var lecteur: Mpris.players.values.find(p => p.isPlaying)
        ?? Mpris.players.values.find(p => p.playbackState === MprisPlaybackState.Paused) ?? null

    readonly property bool aLecteur: lecteur !== null
    visible: aLecteur

    // repliée sur une ligne quand le son vient de la fenêtre qu'on regarde ; décidé à l'ouverture du tableau
    property bool replie: true

    function regler() {
        replie = lecteur !== null && lecteur.isPlaying && Adaptatif.lecteurDe(lecteur, Kwin.fenetreActive);
    }

    property bool surA: true
    readonly property string urlPochette: lecteur?.trackArtUrl ?? ""

    function pochettePrete(image) {
        if (image === (surA ? imageB : imageA) && (image.status === Image.Ready || image.status === Image.Error) && image.source == urlPochette)
            surA = !surA;
    }

    onUrlPochetteChanged: {
        const cible = surA ? imageB : imageA;
        cible.source = urlPochette;
        if (urlPochette === "" || (cible.status === Image.Ready && cible.source == urlPochette))
            surA = !surA;
    }

    Component.onCompleted: imageA.source = urlPochette

    function formater(secondes) {
        if (!Number.isFinite(secondes))
            return "0:00";
        const s = Math.max(0, Math.floor(secondes));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    Timer {
        interval: 1000
        repeat: true
        running: racine.visible && !racine.replie && racine.lecteur !== null && racine.lecteur.isPlaying
        onTriggered: racine.lecteur.positionChanged()
    }

    Item {
        width: parent.width
        height: racine.replie ? ligne.height : detail.height

        MouseArea {
            width: parent.width
            height: racine.replie ? ligne.height : pochette.height
            cursorShape: Qt.PointingHandCursor
            onClicked: racine.replie = !racine.replie
        }

        Item {
            id: ligne
            visible: racine.replie
            width: parent.width
            height: 24

            Text {
                id: note
                anchors.verticalCenter: parent.verticalCenter
                text: "music_note"
                color: Theme.primary
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(20)
            }
            Text {
                anchors.left: note.right
                anchors.leftMargin: Theme.espaceMoyen
                anchors.right: deplier.left
                anchors.rightMargin: Theme.espaceMoyen
                anchors.verticalCenter: parent.verticalCenter
                text: [racine.lecteur?.trackTitle, racine.lecteur?.trackArtist].filter(s => s).join(" · ")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.texte
                font.family: Theme.policeTexte
                font.pixelSize: Theme.px(13)
                renderType: Text.NativeRendering
            }
            Text {
                id: deplier
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "expand_more"
                color: Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(20)
            }
        }

        Item {
            id: detail
            visible: !racine.replie
            width: parent.width
            height: childrenRect.height

        Rectangle {
            id: pochette
            width: 72
            height: 72
            radius: Theme.rayonMoyen
            color: Theme.surfaceContainerHigh
            clip: true

            // fondu enchaîné : la nouvelle pochette se charge dans l'image cachée, puis les deux s'échangent
            Image {
                id: imageA
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(144, 144)
                opacity: racine.surA && status === Image.Ready ? 1 : 0
                onStatusChanged: racine.pochettePrete(imageA)

                Behavior on opacity {
                    NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbeDouce }
                }
            }

            Image {
                id: imageB
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(144, 144)
                opacity: !racine.surA && status === Image.Ready ? 1 : 0
                onStatusChanged: racine.pochettePrete(imageB)

                Behavior on opacity {
                    NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbeDouce }
                }
            }

            Text {
                anchors.centerIn: parent
                opacity: 1 - Math.max(imageA.opacity, imageB.opacity)
                text: "music_note"
                color: Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(30)
            }
        }

        Column {
            anchors.left: pochette.right
            anchors.leftMargin: Theme.espaceGrand
            anchors.right: parent.right
            anchors.verticalCenter: pochette.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                text: racine.lecteur?.trackTitle ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.texte
                font.family: Theme.policeTexte
                renderType: Text.NativeRendering
                font.weight: Font.Medium
                font.pixelSize: Theme.px(16)
            }

            Text {
                width: parent.width
                text: racine.lecteur?.trackArtist ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.texteSecondaire
                font.family: Theme.policeTexte
                renderType: Text.NativeRendering
                font.pixelSize: Theme.px(13)
            }
        }

        Item {
            id: progression
            anchors.top: pochette.bottom
            anchors.topMargin: Theme.espaceGrand
            width: parent.width
            height: 16

            readonly property real fraction: racine.lecteur && racine.lecteur.lengthSupported
                && Number.isFinite(racine.lecteur.length) && Number.isFinite(racine.lecteur.position) && racine.lecteur.length > 0
                ? Math.max(0, Math.min(1, Catalogue.positionDe(racine.lecteur) / racine.lecteur.length)) : 0

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 6
                radius: 3
                color: Theme.surfaceContainerHighest

                Rectangle {
                    width: parent.width * progression.fraction
                    height: parent.height
                    radius: 3
                    color: Theme.primary

                    Behavior on width {
                        NumberAnimation { duration: 900; easing.type: Easing.Linear }
                    }
                }
            }
        }

        Row {
            id: temps
            anchors.top: progression.bottom
            width: parent.width
            visible: racine.lecteur !== null && racine.lecteur.lengthSupported

            Text {
                width: parent.width / 2
                textFormat: Text.PlainText
                text: racine.lecteur ? racine.formater(Catalogue.positionDe(racine.lecteur)) : ""
                color: Theme.outline
                font.family: Theme.policeTexte
                renderType: Text.NativeRendering
                font.pixelSize: Theme.px(11)
            }

            Text {
                width: parent.width / 2
                horizontalAlignment: Text.AlignRight
                textFormat: Text.PlainText
                text: racine.lecteur ? racine.formater(racine.lecteur.length) : ""
                color: Theme.outline
                font.family: Theme.policeTexte
                renderType: Text.NativeRendering
                font.pixelSize: Theme.px(11)
            }
        }

        Row {
            anchors.top: temps.bottom
            anchors.topMargin: Theme.espaceMoyen
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.espaceGrand

            BoutonRond {
                anchors.verticalCenter: parent.verticalCenter
                icone: "skip_previous"
                tailleIcone: 26
                actif: racine.lecteur?.canGoPrevious ?? false
                onClique: racine.lecteur?.previous()
            }

            BoutonRond {
                width: 52
                height: 52
                icone: racine.lecteur?.isPlaying ? "pause" : "play_arrow"
                tailleIcone: 30
                couleurIcone: Theme.surPrimary
                couleurFond: Theme.primary
                actif: racine.lecteur?.canTogglePlaying ?? false
                onClique: racine.lecteur?.togglePlaying()
            }

            BoutonRond {
                anchors.verticalCenter: parent.verticalCenter
                icone: "skip_next"
                tailleIcone: 26
                actif: racine.lecteur?.canGoNext ?? false
                onClique: racine.lecteur?.next()
            }
        }
        }
    }
}
