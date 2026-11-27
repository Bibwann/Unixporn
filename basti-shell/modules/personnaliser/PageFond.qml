import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services

Page {
    id: racine

    titre: "Fond d'écran"

    readonly property string dossier: {
        const d = Parametres.valeur("fond.dossier");
        return (d && d !== "") ? d : (Quickshell.env("HOME") + "/Pictures/Wallpapers");
    }
    readonly property string actuel: Parametres.valeur("fond.actuel") || (Quickshell.env("HOME") + "/Pictures/Wallpapers/outer-wilds.jpg")
    property var images: []

    Component.onCompleted: lister.running = true

    Process {
        id: lister
        command: ["sh", "-c", "find \"$1\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | sort", "_", racine.dossier]
        stdout: StdioCollector {
            onStreamFinished: {
                racine.images = text.split("\n").map(l => l.trim()).filter(l => l !== "");
            }
        }
    }

    function appliquerFond(chemin) {
        Parametres.ecrire("fond.actuel", chemin);
        Parametres.ecrire("fond.parLeShell", true);
        // synchronise aussi l'écran de verrouillage Plasma
        Quickshell.execDetached([
            "kwriteconfig6", "--file", "kscreenlockerrc",
            "--group", "Greeter", "--group", "Wallpaper", "--group", "org.kde.image", "--group", "General",
            "--key", "Image", "file://" + chemin
        ]);
        if (fenetre && Parametres.valeur("couleurs.source") !== "fixe")
            fenetre.regenerer();
    }

    Ligne {
        titre: "Dossier des fonds"
        description: racine.dossier
        Row {
            spacing: 8
            Bouton {
                texte: "Actualiser"
                onClique: lister.running = true
            }
            Bouton {
                texte: "Ouvrir le dossier"
                accent: true
                onClique: Quickshell.execDetached(["xdg-open", racine.dossier])
            }
        }
    }

    Text {
        visible: racine.images.length === 0
        text: "Aucune image trouvée dans " + racine.dossier
        color: Theme.texteSecondaire
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte
        renderType: Text.NativeRendering
    }

    Grid {
        width: parent.width
        columns: 3
        spacing: 12

        Repeater {
            model: racine.images

            Item {
                id: carte
                required property string modelData
                readonly property bool choisi: modelData === racine.actuel

                width: Math.floor((parent.width - 24) / 3)
                height: Math.round(width * 0.62)

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.rayonMoyen
                    color: Theme.surfaceContainerHigh
                    border.width: carte.choisi ? 3 : (maImg.containsMouse ? 1 : 0)
                    border.color: carte.choisi ? Theme.primary : Theme.outline
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: carte.choisi ? 3 : 0
                        source: "file://" + carte.modelData
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(280, 174)
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 26
                        color: Qt.alpha(Theme.surface, 0.78)

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            verticalAlignment: Text.AlignVCenter
                            text: carte.modelData.split("/").pop()
                            color: carte.choisi ? Theme.primary : Theme.texte
                            font.family: Theme.policeTexte
                            font.pixelSize: 11
                            font.weight: carte.choisi ? Font.Medium : Font.Normal
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        id: maImg
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: racine.appliquerFond(carte.modelData)
                    }
                }
            }
        }
    }
}
