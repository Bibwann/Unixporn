import QtQuick
import qs.services

Item {
    id: racine

    property real valeur: 0
    property string texte: ""
    property string icone: ""
    property string etiquette: ""
    property color couleur: Theme.primary
    property real affichee: valeur
    // 0 -> 1 : remplissage à l'ouverture du tableau
    property real entree: 1

    implicitHeight: 96 + etiquetteTexte.implicitHeight + Theme.espaceMoyen

    Behavior on affichee {
        NumberAnimation { duration: Theme.dureeLente; easing.type: Theme.courbe }
    }

    onAfficheeChanged: arc.requestPaint()
    onEntreeChanged: arc.requestPaint()
    onCouleurChanged: arc.requestPaint()

    Canvas {
        id: arc
        anchors.horizontalCenter: parent.horizontalCenter
        width: 96
        height: 96

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.lineWidth = 8;
            ctx.lineCap = "round";
            const rayon = (width - ctx.lineWidth) / 2;
            const debut = -Math.PI / 2;

            ctx.strokeStyle = Theme.surfaceContainerHighest;
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, rayon, 0, 2 * Math.PI);
            ctx.stroke();

            if (racine.affichee * racine.entree > 0.005) {
                ctx.strokeStyle = racine.couleur;
                ctx.beginPath();
                ctx.arc(width / 2, height / 2, rayon, debut, debut + 2 * Math.PI * Math.min(1, racine.affichee * racine.entree));
                ctx.stroke();
            }
        }
    }

    Column {
        anchors.centerIn: arc

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: racine.icone
            color: racine.couleur
            font.family: Theme.policeIcones
            font.pixelSize: 20
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: racine.texte
            color: Theme.texte
            font.family: Theme.policeTexte
            renderType: Text.NativeRendering
            font.weight: Font.Medium
            font.pixelSize: 14
        }
    }

    Text {
        id: etiquetteTexte
        anchors.top: arc.bottom
        anchors.topMargin: Theme.espaceMoyen
        anchors.horizontalCenter: parent.horizontalCenter
        text: racine.etiquette
        color: Theme.texteSecondaire
        font.family: Theme.policeTexte
        renderType: Text.NativeRendering
        font.pixelSize: 12
    }
}
