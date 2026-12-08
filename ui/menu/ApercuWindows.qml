import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io

// Aperçu du style Windows 11, aux mêmes mesures que le shell (windows/) : barre de 48 px, Démarrer 642 × 726,
// Segoe UI Variable et Segoe Fluent Icons si elles sont copiées. Suit les réglages (accent, fond).
// Démo : Win ouvre Démarrer, « expl » + Entrée lance l'Explorateur, un toast arrive, clic sur l'icône = réduire.
Item {
    id: bureau

    property bool anime: false
    property string fond: ""
    property var reglages: ({})

    readonly property real k: 1600 / (Quickshell.screens[0]?.width ?? 1600)
    readonly property color accent: /^#/.test(reglages.accent ?? "") ? reglages.accent : "#0078d4"
    readonly property color accentClair: Qt.colorEqual(accent, "#0078d4") ? "#60cdff" : Qt.lighter(accent, 1.6)
    readonly property string police: Qt.fontFamilies().includes("Segoe UI Variable") ? "Segoe UI Variable" : "Inter"
    readonly property string glyphes: Qt.fontFamilies().includes("Segoe Fluent Icons") ? "Segoe Fluent Icons" : ""

    // mêmes noms et mêmes épinglés que le shell Windows
    readonly property var noms: ({ "org.kde.dolphin": "Explorateur de fichiers", "org.kde.konsole": "Terminal", "fr.bastien.BastiTerm": "Terminal",
        "systemsettings": "Paramètres", "org.kde.discover": "Microsoft Store", "org.kde.kcalc": "Calculatrice", "org.kde.spectacle": "Outil Capture d'écran",
        "org.kde.kate": "Bloc-notes", "org.kde.gwenview": "Photos", "org.kde.elisa": "Lecteur multimédia", "org.kde.okular": "Lecteur PDF", "org.kde.ark": "Archives" })
    function nom(e) { return e ? (noms[e.id] ?? e.name) : ""; }
    // applis fictives (icônes génériques du thème), pas celles de l'utilisateur
    readonly property var catalogue: [["org.kde.dolphin", "Explorateur de fichiers", "system-file-manager"], ["navigateur", "Navigateur", "internet-web-browser"],
        ["org.kde.konsole", "Terminal", "utilities-terminal"], ["systemsettings", "Paramètres", "preferences-system"], ["org.kde.discover", "Microsoft Store", "system-software-install"],
        ["org.kde.kate", "Bloc-notes", "accessories-text-editor"], ["org.kde.okular", "Lecteur PDF", "application-pdf"], ["org.kde.gwenview", "Photos", "image-x-generic"],
        ["org.kde.spectacle", "Outil Capture d'écran", "applets-screenshooter"], ["org.kde.kcalc", "Calculatrice", "accessories-calculator"],
        ["org.kde.elisa", "Lecteur multimédia", "multimedia-audio-player"], ["org.kde.ark", "Archives", "package-x-generic"]].map(c => ({ id: c[0], name: c[1], icon: c[2] }))
    readonly property var barreIds: ["system-file-manager", "internet-web-browser", "utilities-terminal", "system-software-install"]
    readonly property var epingles: catalogue
    readonly property var resultats: {
        const q = tape.toLowerCase();
        if (!q) return [];
        return catalogue.filter(e => nom(e).toLowerCase().includes(q))
            .sort((a, b) => (nom(b).toLowerCase().startsWith(q) ? 1 : 0) - (nom(a).toLowerCase().startsWith(q) ? 1 : 0)).slice(0, 5);
    }

    property real demarrer: 0
    property real explorateur: 0
    property real toast: 0
    property string tape: ""

    component Glyphe: Text {
        property string code
        text: code
        font.family: bureau.glyphes
        color: "white"
        visible: bureau.glyphes !== ""
    }

    Image {
        anchors.fill: parent
        source: "file://" + (bureau.reglages.fond || Quickshell.env("HOME") + "/.local/share/basti-windows/fond.jpg")
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1600
        asynchronous: true
    }

    // Explorateur : s'ouvre en zoom depuis 90 %, se réduit vers son icône
    FausseFenetre {
        x: 300; y: 110; width: 1000; height: 640
        titre: "Explorateur de fichiers"
        accent: bureau.accent
        rayon: 8
        apparition: bureau.explorateur
    }

    // menu Démarrer
    Rectangle {
        id: menuDemarrer
        anchors.horizontalCenter: parent.horizontalCenter
        y: barre.y - height - 12 * bureau.k + (1 - bureau.demarrer) * 80 * bureau.k
        width: 642 * bureau.k; height: 726 * bureau.k
        radius: 8
        color: "#f0202020"
        border.color: "#1affffff"
        opacity: Math.min(1, bureau.demarrer * 1.6)
        visible: opacity > 0.01
        clip: true

        Rectangle {
            x: 32 * bureau.k; y: 30 * bureau.k
            width: parent.width - 64 * bureau.k; height: 36 * bureau.k; radius: height / 2
            color: "#b31d1d1d"
            border.color: bureau.tape ? "#33ffffff" : "#1affffff"
            Glyphe { x: 16 * bureau.k; anchors.verticalCenter: parent.verticalCenter; code: ""; font.pixelSize: 14 * bureau.k; color: "#c5ffffff" }
            Text {
                x: 44 * bureau.k; anchors.verticalCenter: parent.verticalCenter
                text: bureau.tape || "Rechercher des applications, des paramètres et des documents"
                color: bureau.tape ? "white" : "#87ffffff"
                font.family: bureau.police; font.pixelSize: 14 * bureau.k
            }
        }

        // page : épinglés, ou résultats quand on tape
        Item {
            y: 86 * bureau.k
            width: parent.width; height: parent.height - y - 64 * bureau.k
            visible: !bureau.tape

            Text { x: 52 * bureau.k; y: 4 * bureau.k; text: "Épinglé"; color: "white"; font.family: bureau.police; font.pixelSize: 14 * bureau.k; font.weight: Font.DemiBold }
            Rectangle {
                anchors.right: parent.right; anchors.rightMargin: 52 * bureau.k; y: 2 * bureau.k
                width: tout.implicitWidth + 20 * bureau.k; height: 24 * bureau.k; radius: 4
                color: "#0dffffff"; border.color: "#1affffff"
                Text { id: tout; anchors.centerIn: parent; text: "Toutes les applications  ›"; color: "white"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
            }
            Grid {
                x: 26 * bureau.k; y: 38 * bureau.k
                columns: 6
                Repeater {
                    model: bureau.epingles
                    Item {
                        required property var modelData
                        width: 96 * bureau.k; height: 84 * bureau.k
                        Image { anchors.horizontalCenter: parent.horizontalCenter; y: 14 * bureau.k; width: 32 * bureau.k; height: width; sourceSize: Qt.size(64, 64); source: Quickshell.iconPath(parent.modelData.icon, "application-x-executable") }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 54 * bureau.k; width: parent.width - 8 * bureau.k; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: bureau.nom(parent.modelData); color: "white"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
                    }
                }
            }
            Text { x: 52 * bureau.k; y: 230 * bureau.k; text: "Recommandé"; color: "white"; font.family: bureau.police; font.pixelSize: 14 * bureau.k; font.weight: Font.DemiBold }
        }
        Column {
            x: 26 * bureau.k; y: 86 * bureau.k
            width: parent.width - 52 * bureau.k
            visible: bureau.tape !== ""
            spacing: 2
            Text { leftPadding: 12 * bureau.k; bottomPadding: 6 * bureau.k; text: "Meilleur résultat"; color: "white"; font.family: bureau.police; font.pixelSize: 14 * bureau.k; font.weight: Font.DemiBold }
            Repeater {
                model: bureau.resultats
                Rectangle {
                    required property var modelData
                    required property int index
                    width: parent.width; height: 40 * bureau.k; radius: 4
                    color: index === 0 ? "#0fffffff" : "transparent"
                    Image { x: 12 * bureau.k; anchors.verticalCenter: parent.verticalCenter; width: 24 * bureau.k; height: width; sourceSize: Qt.size(48, 48); source: Quickshell.iconPath(parent.modelData.icon, "application-x-executable") }
                    Column {
                        x: 48 * bureau.k; anchors.verticalCenter: parent.verticalCenter
                        Text { text: bureau.nom(modelData); color: "white"; font.family: bureau.police; font.pixelSize: 14 * bureau.k }
                        Text { visible: index === 0; text: "Application"; color: "#c5ffffff"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
                    }
                }
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width; height: 64 * bureau.k
            color: "#33000000"
            Rectangle { width: parent.width; height: 1; color: "#1affffff" }
            Rectangle {
                x: 50 * bureau.k; anchors.verticalCenter: parent.verticalCenter
                width: 32 * bureau.k; height: width; radius: width / 2; color: "#3a3a3a"
                Glyphe { anchors.centerIn: parent; code: ""; font.pixelSize: 16 * bureau.k }
            }
            Text { x: 94 * bureau.k; anchors.verticalCenter: parent.verticalCenter; text: utilisateur.nom; color: "white"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
            Glyphe { anchors.right: parent.right; anchors.rightMargin: 52 * bureau.k; anchors.verticalCenter: parent.verticalCenter; code: ""; font.pixelSize: 16 * bureau.k }
        }
    }

    QtObject { id: utilisateur; readonly property string nom: "Utilisateur" }

    // toast en bas à droite
    Rectangle {
        x: parent.width - width - 12 * bureau.k + (1 - bureau.toast) * 420 * bureau.k
        y: barre.y - height - 12 * bureau.k
        width: 364 * bureau.k; height: 96 * bureau.k
        radius: 8
        color: "#f0202020"
        border.color: "#1affffff"
        visible: bureau.toast > 0.01
        Row {
            x: 16 * bureau.k; y: 14 * bureau.k; spacing: 8 * bureau.k
            Image { width: 16 * bureau.k; height: width; sourceSize: Qt.size(32, 32); source: Quickshell.iconPath("applets-screenshooter", "camera-photo") }
            Text { text: "Outil Capture d'écran"; color: "#c5ffffff"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
        }
        Column {
            x: 16 * bureau.k; y: 44 * bureau.k
            Text { text: "Capture d'écran enregistrée"; color: "white"; font.family: bureau.police; font.pixelSize: 14 * bureau.k; font.weight: Font.DemiBold }
            Text { text: "Sélectionnez pour la modifier."; color: "#c5ffffff"; font.family: bureau.police; font.pixelSize: 14 * bureau.k }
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
            id: centre
            anchors.centerIn: parent
            spacing: 4 * bureau.k

            Item {
                width: 44 * bureau.k; height: 40 * bureau.k
                anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: 4; color: bureau.demarrer > 0.5 ? "#0fffffff" : "transparent"; border.color: bureau.demarrer > 0.5 ? "#0affffff" : "transparent" }
                Shape {
                    id: logo
                    anchors.centerIn: parent
                    readonly property real t: 24 * bureau.k
                    readonly property real c: t * 0.47
                    width: t; height: t
                    scale: logoAppui.running ? 0.82 : 1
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
                    PauseAnimation { id: logoAppui; duration: 140 }
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 196 * bureau.k; height: 36 * bureau.k; radius: height / 2
                color: "#1affffff"; border.color: "#1affffff"
                Glyphe { x: 14 * bureau.k; anchors.verticalCenter: parent.verticalCenter; code: ""; font.pixelSize: 15 * bureau.k }
                Text { x: 40 * bureau.k; anchors.verticalCenter: parent.verticalCenter; text: "Rechercher"; color: "#c5ffffff"; font.family: bureau.police; font.pixelSize: 14 * bureau.k }
            }
            Item {
                width: 44 * bureau.k; height: 40 * bureau.k
                anchors.verticalCenter: parent.verticalCenter
                Glyphe { anchors.centerIn: parent; code: ""; font.pixelSize: 22 * bureau.k }
            }
            Repeater {
                model: bureau.barreIds
                Item {
                    id: tache
                    required property string modelData
                    required property int index
                    width: 44 * bureau.k; height: 40 * bureau.k
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property bool active: index === 0 && bureau.explorateur > 0.5
                    Rectangle { anchors.fill: parent; radius: 4; color: tache.active ? "#0fffffff" : "transparent" }
                    Image { anchors.centerIn: parent; width: 24 * bureau.k; height: width; sourceSize: Qt.size(48, 48); source: Quickshell.iconPath(tache.modelData, true) }
                    Rectangle {
                        visible: tache.index === 0 && bureau.explorateur > 0.01
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 1
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: (tache.active ? 16 : 6) * bureau.k; height: 3 * bureau.k; radius: height / 2
                        color: tache.active ? bureau.accentClair : "#9e9e9e"
                    }
                }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12 * bureau.k
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14 * bureau.k
            Glyphe { anchors.verticalCenter: parent.verticalCenter; code: ""; font.pixelSize: 12 * bureau.k }
            Glyphe { anchors.verticalCenter: parent.verticalCenter; code: ""; font.pixelSize: 16 * bureau.k }
            Glyphe { anchors.verticalCenter: parent.verticalCenter; code: ""; font.pixelSize: 16 * bureau.k }
            Glyphe { anchors.verticalCenter: parent.verticalCenter; code: ""; font.pixelSize: 16 * bureau.k }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { anchors.right: parent.right; text: Qt.formatTime(new Date(), "HH:mm"); color: "white"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
                Text { anchors.right: parent.right; text: Qt.formatDate(new Date(), "dd/MM/yyyy"); color: "white"; font.family: bureau.police; font.pixelSize: 12 * bureau.k }
            }
            Glyphe { anchors.verticalCenter: parent.verticalCenter; code: ""; font.pixelSize: 15 * bureau.k }
        }
    }

    // --- démo ---
    Curseur { id: souris; visible: bureau.anime; x: 980; y: 520 }
    Touche { id: touche }

    SequentialAnimation {
        running: bureau.anime
        loops: Animation.Infinite
        onStopped: { bureau.demarrer = 0; bureau.explorateur = 0; bureau.toast = 0; bureau.tape = ""; }

        PropertyAction { target: souris; property: "glisse"; value: false }
        PropertyAction { target: souris; property: "x"; value: 980 }
        PropertyAction { target: souris; property: "y"; value: 520 }
        PropertyAction { target: souris; property: "glisse"; value: true }
        PauseAnimation { duration: 700 }

        // touche Windows : Démarrer monte depuis la barre (courbe Fluent)
        ScriptAction { script: { touche.appuyer("⊞ Win"); logoAppui.restart(); } }
        PauseAnimation { duration: 420 }
        NumberAnimation { target: bureau; property: "demarrer"; to: 1; duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.1, 0.9, 0.2, 1, 1, 1] }
        PauseAnimation { duration: 900 }
        PropertyAction { target: bureau; property: "tape"; value: "e" }
        PauseAnimation { duration: 130 }
        PropertyAction { target: bureau; property: "tape"; value: "ex" }
        PauseAnimation { duration: 130 }
        PropertyAction { target: bureau; property: "tape"; value: "exp" }
        PauseAnimation { duration: 130 }
        PropertyAction { target: bureau; property: "tape"; value: "expl" }
        PauseAnimation { duration: 700 }

        // Entrée : l'Explorateur s'ouvre
        ScriptAction { script: touche.appuyer("Entrée") }
        PauseAnimation { duration: 420 }
        NumberAnimation { target: bureau; property: "demarrer"; to: 0; duration: 150; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.7, 0, 1, 0.5, 1, 1] }
        PropertyAction { target: bureau; property: "tape"; value: "" }
        NumberAnimation { target: bureau; property: "explorateur"; to: 1; duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.1, 0.9, 0.2, 1, 1, 1] }
        PauseAnimation { duration: 900 }

        // un toast arrive par la droite
        NumberAnimation { target: bureau; property: "toast"; to: 1; duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.1, 0.9, 0.2, 1, 1, 1] }
        PauseAnimation { duration: 2000 }
        NumberAnimation { target: bureau; property: "toast"; to: 0; duration: 220; easing.type: Easing.InCubic }

        // clic sur l'icône de l'Explorateur : la fenêtre se réduit
        ScriptAction {
            script: {
                const icone = centre.children[3];   // première appli : l'Explorateur
                const p = icone.mapToItem(bureau, icone.width / 2, icone.height / 2);
                souris.x = p.x; souris.y = p.y;
            }
        }
        PauseAnimation { duration: 750 }
        ScriptAction { script: souris.clic() }
        NumberAnimation { target: bureau; property: "explorateur"; to: 0; duration: 200; easing.type: Easing.InCubic }
        PauseAnimation { duration: 600 }
        PropertyAction { target: souris; property: "x"; value: 980 }
        PropertyAction { target: souris; property: "y"; value: 520 }
        PauseAnimation { duration: 1200 }
    }
}
