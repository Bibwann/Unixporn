import QtQuick
import qs.services

// Liste de choix en pastilles. modele : [{ "v": valeur, "t": libellé }]
Flow {
    id: racine

    property var modele: []
    property var valeur
    property int largeurMax: 0
    signal choisi(var v)

    spacing: 6
    property real total: 0
    width: largeurMax > 0 ? largeurMax : total

    function mesurer() {
        let t = 0;
        for (let i = 0; i < rep.count; i++) {
            const it = rep.itemAt(i);
            if (it)
                t += it.width + spacing;
        }
        total = Math.max(0, t - spacing);
    }

    Repeater {
        id: rep

        model: racine.modele
        onItemAdded: Qt.callLater(racine.mesurer)

        delegate: Rectangle {
            id: pastille

            required property var modelData
            readonly property bool actif: racine.valeur === modelData.v

            width: libelle.implicitWidth + 28
            height: 32
            radius: height / 2
            onWidthChanged: Qt.callLater(racine.mesurer)
            color: actif ? Theme.primaryContainer : (survol.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
            scale: survol.pressed ? 0.94 : (Theme.niveauAnim >= 3 && survol.containsMouse ? 1.05 : 1)

            Behavior on color {
                ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
            Behavior on scale {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }

            Text {
                id: libelle

                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: pastille.modelData.t
                color: pastille.actif ? Theme.surPrimaryContainer : Theme.texteSecondaire
                font.family: Theme.policeTexte
                font.pixelSize: Theme.tailleTexte - 1
                font.weight: pastille.actif ? Font.Medium : Font.Normal
                renderType: Text.NativeRendering

                Behavior on color {
                    ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                }
            }

            MouseArea {
                id: survol

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: racine.choisi(pastille.modelData.v)
            }
        }
    }
}
