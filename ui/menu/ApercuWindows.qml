import QtQuick
import QtQuick.Shapes
import Quickshell

// Aperçu animé du style Windows 11 : fond Bloom, barre des tâches centrée, le menu Démarrer monte,
// puis l'Explorateur s'ouvre. Suit les réglages (accent, fond).
Item {
    id: bureau

    property bool anime: false
    property string fond: ""
    property var reglages: ({})

    readonly property color accent: /^#/.test(reglages.accent ?? "") ? reglages.accent : "#0078d4"
    readonly property color accentClair: Qt.colorEqual(accent, "#0078d4") ? "#60cdff" : Qt.lighter(accent, 1.6)
    readonly property string police: Qt.fontFamilies().includes("Segoe UI Variable") ? "Segoe UI Variable" : "Inter"
    readonly property string glyphes: Qt.fontFamilies().includes("Segoe Fluent Icons") ? "Segoe Fluent Icons" : ""
    readonly property real k: 1600 / (Quickshell.screens[0]?.width ?? 1600)

    property real demarrer: 0
    property real explorateur: 0

    Image {
        anchors.fill: parent
        source: "file://" + (bureau.reglages.fond || Quickshell.env("HOME") + "/.local/share/basti-windows/fond.jpg")
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1600
        asynchronous: true
    }

    FausseFenetre {
        x: 330; y: 150; width: 940; height: 600
        titre: "Explorateur de fichiers"
        accent: bureau.accent
        rayon: 8
        apparition: bureau.explorateur
    }

    // menu Démarrer
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: barre.y - height - 12 * bureau.k + (1 - bureau.demarrer) * 60
        width: 642 * bureau.k; height: 726 * bureau.k
        radius: 8
        color: "#f0202020"
        border.color: "#1affffff"
        opacity: Math.min(1, bureau.demarrer * 1.5)
        visible: opacity > 0.01

        Rectangle {
            x: 32 * bureau.k; y: 30 * bureau.k
            width: parent.width - 64 * bureau.k; height: 36 * bureau.k; radius: height / 2
            color: "#1d1d1d"; border.color: "#1affffff"
            Text { x: 44 * bureau.k; anchors.verticalCenter: parent.verticalCenter; text: "Rechercher des applications, des paramètres et des documents"; color: "#87ffffff"; font.family: bureau.police; font.pixelSize: 14 * bureau.k }
        }
        Text { x: 52 * bureau.k; y: 92 * bureau.k; text: "Épinglé"; color: "white"; font.family: bureau.police; font.pixelSize: 14 * bureau.k; font.weight: Font.DemiBold }
        Grid {
            x: 26 * bureau.k; y: 130 * bureau.k
            columns: 6
            Repeater {
                model: ["org.kde.dolphin", "brave-origin", "utilities-terminal", "systemsettings", "org.kde.discover", "org.kde.okular",
                    "org.kde.gwenview", "org.kde.spectacle", "org.kde.kcalc", "org.kde.kate", "org.kde.ark", "org.kde.elisa"]
                Item {
                    required property string modelData
                    width: 96 * bureau.k; height: 84 * bureau.k
                    Image { anchors.horizontalCenter: parent.horizontalCenter; y: 14 * bureau.k; width: 32 * bureau.k; height: width; sourceSize: Qt.size(64, 64); source: Quickshell.iconPath(modelData, true) }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 58 * bureau.k; width: 56 * bureau.k; height: 6 * bureau.k; radius: 3; color: "#50ffffff" }
                }
            }
        }
        Text { x: 52 * bureau.k; y: 330 * bureau.k; text: "Recommandé"; color: "white"; font.family: bureau.police; font.pixelSize: 14 * bureau.k; font.weight: Font.DemiBold }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width; height: 64 * bureau.k
            radius: 8
            color: "#33000000"
            Rectangle { x: 50 * bureau.k; anchors.verticalCenter: parent.verticalCenter; width: 32 * bureau.k; height: width; radius: width / 2; color: "#3a3a3a" }
        }
    }

    // barre des tâches
    Rectangle {
        id: barre
        width: parent.width
        height: 48 * bureau.k
        y: parent.height - height
        color: "#e81c1c1c"
        Rectangle { width: parent.width; height: 1; color: "#1affffff" }

        Row {
            anchors.centerIn: parent
            spacing: 4 * bureau.k

            Item {
                width: 44 * bureau.k; height: 40 * bureau.k
                Rectangle { anchors.fill: parent; radius: 4; color: bureau.demarrer > 0.5 ? "#14ffffff" : "transparent" }
                Shape {
                    id: logo
                    anchors.centerIn: parent
                    readonly property real t: 24 * bureau.k
                    readonly property real c: t * 0.47
                    width: t; height: t
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 0; strokeColor: "transparent"
                        fillGradient: LinearGradient {
                            x1: 0; y1: 0; x2: logo.t; y2: logo.t
                            GradientStop { position: 0; color: "#61d1ff" }
                            GradientStop { position: 1; color: "#0f6fd8" }
                        }
                        PathRectangle { x: 0; y: 0; width: logo.c; height: logo.c; radius: 1 }
                        PathRectangle { x: logo.t - logo.c; y: 0; width: logo.c; height: logo.c; radius: 1 }
                        PathRectangle { x: 0; y: logo.t - logo.c; width: logo.c; height: logo.c; radius: 1 }
                        PathRectangle { x: logo.t - logo.c; y: logo.t - logo.c; width: logo.c; height: logo.c; radius: 1 }
                    }
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 196 * bureau.k; height: 36 * bureau.k; radius: height / 2
                color: "#1affffff"; border.color: "#1affffff"
                Text {
                    x: 40 * bureau.k; anchors.verticalCenter: parent.verticalCenter
                    text: "Rechercher"; color: "#c5ffffff"; font.family: bureau.police; font.pixelSize: 14 * bureau.k
                }
                Text {
                    visible: bureau.glyphes !== ""
                    x: 14 * bureau.k; anchors.verticalCenter: parent.verticalCenter
                    text: ""; color: "white"; font.family: bureau.glyphes; font.pixelSize: 15 * bureau.k
                }
            }
            Repeater {
                model: ["org.kde.dolphin", "brave-origin", "utilities-terminal", "org.kde.discover"]
                Item {
                    required property string modelData
                    required property int index
                    width: 44 * bureau.k; height: 40 * bureau.k
                    Image { anchors.centerIn: parent; width: 24 * bureau.k; height: width; sourceSize: Qt.size(48, 48); source: Quickshell.iconPath(modelData, true) }
                    Rectangle {
                        visible: index === 0 && bureau.explorateur > 0.5
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 16 * bureau.k; height: 3 * bureau.k; radius: height / 2
                        color: bureau.accentClair
                    }
                }
            }
        }

        Column {
            anchors.right: parent.right
            anchors.rightMargin: 52 * bureau.k
            anchors.verticalCenter: parent.verticalCenter
            Text { anchors.right: parent.right; text: Qt.formatTime(new Date(), "HH:mm"); color: "white"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
            Text { anchors.right: parent.right; text: Qt.formatDate(new Date(), "dd/MM/yyyy"); color: "white"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
        }
    }

    SequentialAnimation {
        running: bureau.anime
        loops: Animation.Infinite
        onStopped: { bureau.demarrer = 0; bureau.explorateur = 1; }

        PropertyAction { target: bureau; property: "explorateur"; value: 0 }
        PauseAnimation { duration: 600 }
        NumberAnimation { target: bureau; property: "demarrer"; to: 1; duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.1, 0.9, 0.2, 1, 1, 1] }
        PauseAnimation { duration: 1700 }
        NumberAnimation { target: bureau; property: "demarrer"; to: 0; duration: 150; easing.type: Easing.InCubic }
        NumberAnimation { target: bureau; property: "explorateur"; to: 1; duration: 220; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 2600 }
        NumberAnimation { target: bureau; property: "explorateur"; to: 0; duration: 160; easing.type: Easing.InCubic }
    }
    Component.onCompleted: explorateur = 1
}
