import QtQuick

// Touche de clavier affichée en bas de la démo pendant qu'on « l'appuie » : appuyer("⊞ Win") la montre,
// l'enfonce puis la retire. Le texte tapé s'affiche à côté.
Item {
    id: t

    property string texte: ""
    property bool montree: false
    property bool enfoncee: false
    property real k: 1

    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height * 0.42
    width: cap.width
    height: cap.height
    z: 999
    opacity: montree ? 1 : 0
    scale: montree ? 1 : 0.85
    Behavior on opacity { NumberAnimation { duration: 160 } }
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

    function appuyer(nom) {
        texte = nom;
        sequence.restart();
    }

    Rectangle {   // bord inférieur de la touche (épaisseur)
        x: cap.x; y: cap.y + 6 * t.k
        width: cap.width; height: cap.height
        radius: cap.radius
        color: "#9a9aa0"
        visible: !t.enfoncee
    }
    Rectangle {
        id: cap
        y: t.enfoncee ? 6 * t.k : 0
        width: Math.max(74 * t.k, etiquette.implicitWidth + 44 * t.k)
        height: 74 * t.k
        radius: 14 * t.k
        gradient: Gradient {
            GradientStop { position: 0; color: t.enfoncee ? "#dcdce0" : "#fbfbfd" }
            GradientStop { position: 1; color: t.enfoncee ? "#cfcfd4" : "#e9e9ee" }
        }
        border.color: "#80000000"
        Behavior on y { NumberAnimation { duration: 70 } }
        Text {
            id: etiquette
            anchors.centerIn: parent
            text: t.texte
            color: "#202024"
            font.pixelSize: 26 * t.k
            font.weight: Font.DemiBold
        }
    }

    SequentialAnimation {
        id: sequence
        PropertyAction { target: t; property: "montree"; value: true }
        PauseAnimation { duration: 260 }
        PropertyAction { target: t; property: "enfoncee"; value: true }
        PauseAnimation { duration: 160 }
        PropertyAction { target: t; property: "enfoncee"; value: false }
        PauseAnimation { duration: 380 }
        PropertyAction { target: t; property: "montree"; value: false }
    }
}
