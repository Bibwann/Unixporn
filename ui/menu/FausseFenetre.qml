import QtQuick
import Quickshell

// Fausse fenêtre des aperçus : barre de titre, barre latérale et lignes de contenu.
// apparition (0 → 1) la fait grandir depuis son centre, comme les animations d'ouverture de KWin.
Item {
    id: f

    property string titre: ""
    property string icone: ""
    property bool sombre: true
    property color accent: "#3daee9"
    property real rayon: 10
    property string boutons: "droite"     // droite | gauche (pastilles colorées)
    property real apparition: 1
    property bool terminal: false

    readonly property color fondFenetre: sombre ? "#202326" : "#eff0f1"
    readonly property color fondBarre: sombre ? "#2a2e32" : "#dee0e2"
    readonly property color texte: sombre ? "#fcfcfc" : "#232629"

    opacity: apparition
    scale: 0.85 + 0.15 * apparition
    visible: apparition > 0.01

    Rectangle {
        anchors { fill: parent; topMargin: 6; bottomMargin: -10; leftMargin: -4; rightMargin: -4 }
        radius: f.rayon + 2
        color: "#50000000"
        z: -1
    }

    Rectangle {
        anchors.fill: parent
        radius: f.rayon
        color: f.terminal ? "#141618" : f.fondFenetre
        clip: true

        Rectangle {
            id: barre
            width: parent.width
            height: 38
            color: f.terminal ? "#1c1f22" : f.fondBarre

            Row {
                visible: f.boutons === "gauche"
                anchors.verticalCenter: parent.verticalCenter
                x: 14
                spacing: 8
                Repeater {
                    model: ["#ff5f57", "#febc2e", "#28c840"]
                    Rectangle { required property string modelData; width: 13; height: 13; radius: 7; color: modelData }
                }
            }
            Row {
                visible: f.icone !== "" && f.boutons === "droite"
                anchors.verticalCenter: parent.verticalCenter
                x: 12
                spacing: 8
                Image { width: 20; height: 20; source: f.icone ? Quickshell.iconPath(f.icone, true) : ""; sourceSize: Qt.size(40, 40) }
            }
            Text {
                anchors.centerIn: parent
                text: f.titre
                color: f.texte
                font.pixelSize: 14
                font.weight: Font.Medium
            }
            Row {
                visible: f.boutons === "droite"
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 14
                spacing: 18
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: 12; height: index === 0 ? 2 : 12
                        anchors.verticalCenter: parent.verticalCenter
                        color: index === 0 ? f.texte : "transparent"
                        border.color: f.texte
                        border.width: index === 0 ? 0 : 1.5
                        radius: index === 2 ? 6 : 1
                    }
                }
            }
        }

        // contenu : terminal (lignes de texte) ou appli (barre latérale + lignes)
        Column {
            visible: f.terminal
            x: 18; y: barre.height + 16
            spacing: 9
            Repeater {
                model: [["#7ee787", 0.32], ["#e6edf3", 0.55], ["#e6edf3", 0.4], ["#79c0ff", 0.22], ["#e6edf3", 0.6], ["#7ee787", 0.3]]
                Rectangle { required property var modelData; width: f.width * modelData[1]; height: 9; radius: 3; color: modelData[0]; opacity: 0.75 }
            }
        }
        Rectangle {
            visible: !f.terminal
            y: barre.height
            width: Math.min(220, parent.width * 0.28)
            height: parent.height - barre.height
            color: Qt.darker(f.fondFenetre, f.sombre ? 1.15 : 1.04)
            Column {
                x: 14; y: 16
                spacing: 12
                Repeater {
                    model: 6
                    Rectangle {
                        required property int index
                        width: parent.parent.width - 28; height: 26; radius: 6
                        color: index === 1 ? Qt.alpha(f.accent, 0.35) : "transparent"
                        Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 3; color: f.accent; opacity: 0.85 }
                        Rectangle { x: 34; anchors.verticalCenter: parent.verticalCenter; width: 60 + (index * 37) % 50; height: 8; radius: 4; color: f.texte; opacity: 0.45 }
                    }
                }
            }
        }
        Grid {
            visible: !f.terminal
            x: Math.min(220, parent.width * 0.28) + 26
            y: barre.height + 24
            columns: Math.max(1, Math.floor((f.width - x - 20) / 110))
            spacing: 22
            Repeater {
                model: 12
                Column {
                    spacing: 8
                    Rectangle { width: 64; height: 52; radius: 8; color: f.accent; opacity: 0.65; anchors.horizontalCenter: parent.horizontalCenter }
                    Rectangle { width: 70; height: 8; radius: 4; color: f.texte; opacity: 0.4 }
                }
            }
        }
    }
}
