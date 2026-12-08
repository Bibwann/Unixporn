import QtQuick
import Quickshell
import Quickshell.Io

// Aperçu animé de basti-shell : barre du haut aux couleurs du fond, une fenêtre s'ouvre,
// le lanceur descend de la barre, puis on passe au bureau 2 et retour.
Item {
    id: bureau

    property bool anime: false
    property string fond: ""
    property var reglages: ({})

    property var p: ({})   // palette matugen de basti-shell, si elle existe
    readonly property color primaire: p.primary ?? "#8bd5bd"
    readonly property color surface: p.surface ?? "#0f1512"
    readonly property color surfaceHaute: p.surface_container_high ?? "#252b28"
    readonly property color texte: p.on_surface ?? "#dee4e0"

    property real fenetre1: 0
    property real lanceur: 0
    property int bureauActif: 0

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/basti-shell/couleurs.json"
        onLoaded: {
            try { bureau.p = JSON.parse(text()); } catch (e) {}
        }
    }

    Image {
        anchors.fill: parent
        source: bureau.fond ? "file://" + bureau.fond : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1600
        asynchronous: true
    }

    // bureaux : le 2 glisse depuis la droite
    Item {
        anchors.fill: parent
        anchors.topMargin: 34
        clip: true
        Item {
            width: parent.width; height: parent.height
            x: bureau.bureauActif === 0 ? 0 : -width
            Behavior on x { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }

            FausseFenetre {
                x: 140; y: 90; width: 820; height: 560
                titre: "basti-term"
                icone: "utilities-terminal"
                terminal: true
                rayon: 14
                apparition: bureau.fenetre1
            }
            FausseFenetre {
                x: parent.width + 380; y: 120; width: 900; height: 600
                titre: "Fichiers"
                icone: "org.kde.dolphin"
                accent: bureau.primaire
                rayon: 14
            }
        }
    }

    // barre du haut
    Rectangle {
        width: parent.width
        height: 34
        color: Qt.alpha(bureau.surface, 0.92)

        Row {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Rectangle { width: 18; height: 18; radius: 5; color: bureau.primaire; anchors.verticalCenter: parent.verticalCenter }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        width: index === bureau.bureauActif ? 30 : 9; height: 9; radius: 5
                        color: index === bureau.bureauActif ? bureau.primaire : Qt.alpha(bureau.texte, 0.35)
                        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                    }
                }
            }
            Repeater {
                model: ["org.kde.dolphin", "utilities-terminal", "brave-browser", "discord", "code"]
                Image {
                    required property string modelData
                    width: 20; height: 20
                    anchors.verticalCenter: parent.verticalCenter
                    source: Quickshell.iconPath(modelData, true)
                    sourceSize: Qt.size(40, 40)
                }
            }
        }
        Text {
            anchors.centerIn: parent
            text: Qt.formatTime(new Date(), "hh:mm")
            color: bureau.texte
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            Repeater {
                model: ["network-wireless", "audio-volume-high", "battery-080"]
                Image {
                    required property string modelData
                    width: 17; height: 17
                    source: Quickshell.iconPath(modelData + "-symbolic", true) || Quickshell.iconPath(modelData, true)
                    sourceSize: Qt.size(34, 34)
                }
            }
            Text { text: "90 %"; color: bureau.texte; font.pixelSize: 13 }
        }
    }

    // lanceur : naît de la barre, au centre
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 34
        width: 560
        height: 470 * bureau.lanceur
        radius: 22
        color: Qt.alpha(bureau.surfaceHaute, 0.97)
        clip: true
        visible: bureau.lanceur > 0.01

        Column {
            x: 24; y: 24
            spacing: 18
            opacity: bureau.lanceur
            Rectangle {
                width: 512; height: 46; radius: 23
                color: Qt.alpha(bureau.texte, 0.08)
                Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: "Rechercher…"; color: Qt.alpha(bureau.texte, 0.6); font.pixelSize: 16 }
            }
            Grid {
                columns: 5
                spacing: 26
                Repeater {
                    model: ["org.kde.dolphin", "utilities-terminal", "brave-browser", "discord", "code",
                        "systemsettings", "firefox", "org.kde.konsole", "org.kde.kate", "org.kde.okular"]
                    Column {
                        required property string modelData
                        spacing: 8
                        Image { width: 56; height: 56; source: Quickshell.iconPath(modelData, true); sourceSize: Qt.size(112, 112); anchors.horizontalCenter: parent.horizontalCenter }
                        Rectangle { width: 60; height: 7; radius: 4; color: Qt.alpha(bureau.texte, 0.35) }
                    }
                }
            }
        }
    }

    SequentialAnimation {
        running: bureau.anime
        loops: Animation.Infinite
        onStopped: { bureau.fenetre1 = 1; bureau.lanceur = 0; bureau.bureauActif = 0; }

        PropertyAction { target: bureau; property: "fenetre1"; value: 0 }
        PauseAnimation { duration: 500 }
        NumberAnimation { target: bureau; property: "fenetre1"; to: 1; duration: 320; easing.type: Easing.OutBack }
        PauseAnimation { duration: 900 }
        NumberAnimation { target: bureau; property: "lanceur"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        PauseAnimation { duration: 1500 }
        NumberAnimation { target: bureau; property: "lanceur"; to: 0; duration: 260; easing.type: Easing.InCubic }
        PauseAnimation { duration: 600 }
        PropertyAction { target: bureau; property: "bureauActif"; value: 1 }
        PauseAnimation { duration: 1600 }
        PropertyAction { target: bureau; property: "bureauActif"; value: 0 }
        PauseAnimation { duration: 1200 }
        NumberAnimation { target: bureau; property: "fenetre1"; to: 0; duration: 220; easing.type: Easing.InCubic }
    }
    Component.onCompleted: fenetre1 = 1
}
