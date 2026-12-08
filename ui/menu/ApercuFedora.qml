import QtQuick
import Quickshell

// Aperçu animé de Fedora KDE (Plasma 6 d'origine) : barre flottante en bas, menu Kickoff qui s'ouvre,
// puis une fenêtre Breeze. Suit les réglages du menu (clair ou sombre, couleur d'accent, fond).
Item {
    id: bureau

    property bool anime: false
    property string fond: ""
    property var reglages: ({})

    readonly property bool sombre: reglages.theme !== "clair"
    readonly property color accent: /^#/.test(reglages.accent ?? "") ? reglages.accent : "#3daee9"
    readonly property color panneau: sombre ? "#e6202326" : "#e6eff0f1"
    readonly property color texte: sombre ? "#fcfcfc" : "#232629"

    ChercheurIcones {
        id: icones
        themes: bureau.sombre ? ["breeze-dark", "breeze", "hicolor"] : ["breeze", "hicolor"]
        noms: ["fedora-logo-icon", "system-file-manager", "utilities-terminal", "firefox", "plasmadiscover", "systemsettings",
            "spectacle", "kate", "okular", "network-wireless-signal-excellent", "audio-volume-high", "battery-080"]
    }

    property real menuOuvert: 0
    property real fenetre: 0

    Image {
        anchors.fill: parent
        source: bureau.fond ? "file://" + bureau.fond : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1600
        asynchronous: true
    }

    FausseFenetre {
        x: 300; y: 120; width: 900; height: 620
        titre: "Dossier personnel — Dolphin"
        icone: ""
        sombre: bureau.sombre
        accent: bureau.accent
        rayon: 8
        apparition: bureau.fenetre
    }

    // Kickoff
    Rectangle {
        x: 8
        y: barre.y - height - 8 + 30 * (1 - bureau.menuOuvert)
        width: 640; height: 560
        radius: 10
        color: bureau.panneau
        opacity: bureau.menuOuvert
        visible: opacity > 0.01

        Rectangle {
            x: 16; y: 16; width: parent.width - 32; height: 40; radius: 6
            color: bureau.sombre ? "#2a2e32" : "white"
            border.color: bureau.accent
            Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Rechercher…"; color: Qt.alpha(bureau.texte, 0.6); font.pixelSize: 15 }
        }
        Column {
            x: 16; y: 76
            spacing: 6
            Repeater {
                model: ["Favoris", "Toutes les applications", "Bureautique", "Développement", "Graphisme", "Internet", "Multimédia", "Système", "Utilitaires"]
                Rectangle {
                    required property string modelData
                    required property int index
                    width: 220; height: 38; radius: 5
                    color: index === 0 ? Qt.alpha(bureau.accent, 0.3) : "transparent"
                    Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: bureau.texte; font.pixelSize: 14 }
                }
            }
        }
        Grid {
            x: 260; y: 84
            columns: 4
            spacing: 24
            Repeater {
                model: ["system-file-manager", "utilities-terminal", "firefox", "systemsettings", "plasmadiscover", "spectacle", "kate", "okular"]
                Column {
                    required property string modelData
                    spacing: 6
                    IconeFichier { width: 52; height: 52; nom: modelData; anchors.horizontalCenter: parent.horizontalCenter; chemins: icones.chemins }
                    Rectangle { width: 58; height: 7; radius: 4; color: Qt.alpha(bureau.texte, 0.4) }
                }
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width; height: 52; radius: 10
            color: Qt.alpha(bureau.texte, 0.05)
            Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: "Applications    Emplacements"; color: bureau.texte; font.pixelSize: 14 }
        }
    }

    // barre flottante du bas
    Rectangle {
        id: barre
        x: 8
        y: parent.height - height - 8
        width: parent.width - 16
        height: 48
        radius: 10
        color: bureau.panneau

        Row {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Rectangle {
                width: 40; height: 40; radius: 6
                color: bureau.menuOuvert > 0.5 ? Qt.alpha(bureau.accent, 0.35) : "transparent"
                IconeFichier { anchors.centerIn: parent; width: 30; height: 30; nom: "fedora-logo-icon"; chemins: icones.chemins }
            }
            Repeater {
                model: ["system-file-manager", "utilities-terminal", "firefox", "plasmadiscover"]
                Item {
                    required property string modelData
                    required property int index
                    width: 44; height: 40
                    IconeFichier { anchors.centerIn: parent; width: 30; height: 30; nom: modelData; chemins: icones.chemins }
                    Rectangle {
                        visible: index === 0 && bureau.fenetre > 0.5
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 30; height: 3; radius: 2
                        color: bureau.accent
                    }
                }
            }
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            Repeater {
                model: ["network-wireless-signal-excellent", "audio-volume-high", "battery-080"]
                IconeFichier {
                    required property string modelData
                    width: 20; height: 20
                    anchors.verticalCenter: parent.verticalCenter
                    nom: modelData
                    chemins: icones.chemins
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(new Date(), "hh:mm"); color: bureau.texte; font.pixelSize: 14 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(new Date(), "dd/MM/yyyy"); color: bureau.texte; font.pixelSize: 11 }
            }
        }
    }

    SequentialAnimation {
        running: bureau.anime
        loops: Animation.Infinite
        onStopped: { bureau.menuOuvert = 0; bureau.fenetre = 1; }

        PropertyAction { target: bureau; property: "fenetre"; value: 0 }
        PauseAnimation { duration: 700 }
        NumberAnimation { target: bureau; property: "menuOuvert"; to: 1; duration: 250; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 1600 }
        NumberAnimation { target: bureau; property: "menuOuvert"; to: 0; duration: 180; easing.type: Easing.InCubic }
        NumberAnimation { target: bureau; property: "fenetre"; to: 1; duration: 260; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 2600 }
        NumberAnimation { target: bureau; property: "fenetre"; to: 0; duration: 200; easing.type: Easing.InCubic }
    }
    Component.onCompleted: fenetre = 1
}
