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
    property var videos: []
    property bool pourSecteur: false    // les clics sur les vignettes règlent le fond sur secteur
    readonly property string choixSecteur: Parametres.valeur("fond.secteur")

    Component.onCompleted: {
        lister.running = true;
        listerVideos.running = true;
    }

    Process {
        id: listerVideos
        command: [FondAnime.binaire, "liste"]
        stdout: StdioCollector {
            onStreamFinished: racine.videos = JSON.parse(text || "[]")
        }
    }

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
        if (pourSecteur) {
            Parametres.ecrire("fond.secteur", chemin);
            return;
        }
        Parametres.ecrire("fond.actuel", chemin);
        Parametres.ecrire("fond.parLeShell", true);
        // synchronise aussi l'écran de verrouillage Plasma (Fond.qml déclenche déjà la palette)
        Quickshell.execDetached([
            "kwriteconfig6", "--file", "kscreenlockerrc",
            "--group", "Greeter", "--group", "Wallpaper", "--group", "org.kde.image", "--group", "General",
            "--key", "Image", Etat.urlFichier(chemin)
        ]);
    }

    Ligne {
        titre: "Fond à régler"
        description: "« Sur secteur » accepte aussi une vidéo."
        Segments {
            modele: [{ "v": false, "t": "Sur batterie" }, { "v": true, "t": "Sur secteur" }]
            valeur: racine.pourSecteur
            onChoisi: v => racine.pourSecteur = v
        }
    }

    Ligne {
        visible: racine.pourSecteur && racine.choixSecteur !== ""
        titre: "Sur secteur"
        description: "Un fond différent est choisi."
        Bouton {
            texte: "Reprendre celui de la batterie"
            onClique: Parametres.ecrire("fond.secteur", "")
        }
    }

    Ligne {
        visible: racine.choixSecteur.startsWith("video:")
        titre: "Vidéo aussi sur batterie"
        description: "En profil Économie, l'image reste fixe."
        Interrupteur {
            valeur: Parametres.valeur("fond.videoSurBatterie")
            onBascule: v => Parametres.ecrire("fond.videoSurBatterie", v)
        }
    }

    Ligne {
        titre: "Icônes du bureau"
        description: "Affiche les dossiers, raccourcis et fichiers de ~/Desktop."
        Interrupteur {
            valeur: Parametres.valeur("fond.iconesBureau") !== false
            onBascule: v => Parametres.ecrire("fond.iconesBureau", v)
        }
    }

    Ligne {
        titre: "Taille des icônes"
        CurseurValeur { min: 32; max: 72; pas: 4; valeur: Parametres.valeur("fond.tailleIcones"); suffixe: " px"; onChange: v => Parametres.ecrire("fond.tailleIcones", v) }
    }

    Ligne {
        titre: "Tri des icônes"
        description: "Pour les icônes non déplacées. Clic droit sur le bureau → Ranger les replace toutes."
        Segments {
            modele: [
                { "v": "type", "t": "Par type" },
                { "v": "nom", "t": "A → Z" },
                { "v": "date", "t": "Date" }
            ]
            valeur: Parametres.valeur("fond.triBureau") ?? "type"
            onChoisi: v => Parametres.ecrire("fond.triBureau", v)
        }
    }

    Ligne {
        titre: "Wallpaper Engine"
        description: "« S'abonner » télécharge un fond (les favoris ne téléchargent rien). Les vidéos installées apparaissent sous « Sur secteur »."
        Bouton {
            texte: "Ouvrir le Workshop"
            onClique: Etat.lancerAppli(["steam", "steam://url/SteamWorkshopPage/431960"])
        }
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
                onClique: Etat.lancerAppli(["xdg-open", racine.dossier])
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
                readonly property bool choisi: modelData === (racine.pourSecteur ? racine.choixSecteur : racine.actuel)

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
                        source: Etat.urlFichier(carte.modelData)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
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
                            font.pixelSize: Theme.px(11)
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

    Text {
        visible: racine.pourSecteur
        text: racine.videos.length > 0 ? "Vidéos Wallpaper Engine" : "Aucune vidéo Wallpaper Engine installée."
        color: Theme.texte
        font.family: Theme.policeTexte
        font.pixelSize: Theme.tailleTexte + 2
        font.weight: Font.Medium
        renderType: Text.NativeRendering
    }

    Grid {
        visible: racine.pourSecteur
        width: parent.width
        columns: 3
        spacing: 12

        Repeater {
            model: racine.videos

            Rectangle {
                id: vignette
                required property var modelData
                readonly property bool choisi: racine.choixSecteur === "video:" + modelData.id

                width: Math.floor((parent.width - 24) / 3)
                height: Math.round(width * 0.62)
                radius: Theme.rayonMoyen
                color: Theme.surfaceContainerHigh
                border.width: choisi ? 3 : (maVideo.containsMouse ? 1 : 0)
                border.color: choisi ? Theme.primary : Theme.outline

                Image {
                    anchors.fill: parent
                    anchors.margins: 3
                    source: vignette.modelData.apercu ? Etat.urlFichier(vignette.modelData.apercu) : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(280, 174)
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 3
                    height: 26
                    color: Qt.alpha(Theme.surface, 0.78)

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: Text.AlignVCenter
                        text: vignette.modelData.titre
                        textFormat: Text.PlainText
                        color: vignette.choisi ? Theme.primary : Theme.texte
                        font.family: Theme.policeTexte
                        font.pixelSize: Theme.px(11)
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: maVideo
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Parametres.ecrire("fond.secteur", "video:" + vignette.modelData.id)
                }
            }
        }
    }
}
