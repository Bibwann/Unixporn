import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.panneau
import qs.services

// Mini-panneau de capture d'écran et enregistrement vidéo (Meta+Shift+S), délégué à Spectacle.
CadrePanneau {
    id: racine

    nom: "capture"
    largeurPanneau: 380
    hauteurPanneau: col.implicitHeight + 2 * Theme.espaceGrand

    property int delaiSec: 0

    function lancerCapture(args) {
        Etat.fermer();
        cmdEnAttente = args;
        delaiFermeture.restart();
    }

    property var cmdEnAttente: []

    Timer {
        id: delaiFermeture
        // le panneau doit avoir disparu ; le délai choisi est compté ici (spectacle -d ne vaut pas pour la vidéo)
        interval: Theme.dureeLente + 50 + racine.delaiSec * 1000
        onTriggered: {
            if (racine.cmdEnAttente.length > 0) {
                Etat.lancerAppli(racine.cmdEnAttente);
                racine.cmdEnAttente = [];
            }
        }
    }

    ColumnLayout {
        id: col
        x: Theme.espaceGrand
        y: Theme.espaceGrand
        width: parent.width - 2 * Theme.espaceGrand
        spacing: Theme.espaceMoyen

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "screenshot_region"
                color: Theme.primary
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(20)
            }

            Text {
                Layout.fillWidth: true
                text: "Capture d'écran"
                color: Theme.texte
                font.family: Theme.policeTexte
                font.pixelSize: Theme.px(14)
                font.weight: Font.Medium
                renderType: Text.NativeRendering
            }

            Row {
                spacing: 4
                Repeater {
                    model: [0, 3, 5]
                    Rectangle {
                        required property int modelData
                        readonly property bool actif: racine.delaiSec === modelData
                        width: 34
                        height: 24
                        radius: height / 2
                        color: actif ? Theme.primaryContainer : Theme.surfaceContainerHigh

                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: modelData + " s"
                            color: actif ? Theme.surPrimaryContainer : Theme.texteSecondaire
                            font.family: Theme.policeTexte
                            font.pixelSize: Theme.px(11)
                            font.weight: actif ? Font.Medium : Font.Normal
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: racine.delaiSec = modelData
                        }
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Theme.espaceMoyen
            rowSpacing: Theme.espaceMoyen

            Repeater {
                model: [
                    { "icone": "crop", "nom": "Zone", "desc": "Sélection libre", "args": ["-r", "-b", "-c"] },
                    { "icone": "web_asset", "nom": "Fenêtre", "desc": "Fenêtre active", "args": ["-a", "-b", "-c"] },
                    { "icone": "desktop_windows", "nom": "Écran entier", "desc": "Tout l'écran", "args": ["-f", "-b", "-c"] },
                    { "icone": "videocam", "nom": "Enregistrer", "desc": "Vidéo de zone", "args": ["-R", "r"] }
                ]

                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: Theme.rayonMoyen
                    color: maMode.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh

                    Behavior on color {
                        ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        Text {
                            textFormat: Text.PlainText
                            text: modelData.icone
                            color: maMode.containsMouse ? Theme.surPrimaryContainer : Theme.primary
                            font.family: Theme.policeIcones
                            font.pixelSize: Theme.px(24)
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                textFormat: Text.PlainText
                                text: modelData.nom
                                color: maMode.containsMouse ? Theme.surPrimaryContainer : Theme.texte
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(13)
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            Text {
                                textFormat: Text.PlainText
                                text: modelData.desc
                                color: maMode.containsMouse ? Qt.alpha(Theme.surPrimaryContainer, 0.8) : Theme.texteSecondaire
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(11)
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    MouseArea {
                        id: maMode
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const cmd = ["spectacle"];
                            for (let i = 0; i < modelData.args.length; i++)
                                cmd.push(modelData.args[i]);
                            racine.lancerCapture(cmd);
                        }
                    }
                }
            }
        }
    }
}
