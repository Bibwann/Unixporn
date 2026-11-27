import QtQuick
import qs.services

// Page d'onglet : défile, empile ses lignes avec un titre.
Flickable {
    id: racine

    property string titre: ""
    property var fenetre: null
    default property alias lignes: colonne.data

    contentWidth: width
    contentHeight: colonne.implicitHeight + 56
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: colonne

        x: 28
        y: 24
        width: racine.width - 56
        spacing: 18

        Text {
            text: racine.titre
            color: Theme.texte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.tailleTexte + 9
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
    }
}
