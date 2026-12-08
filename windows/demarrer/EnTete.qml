import QtQuick
import qs.services
import qs.barre

// Titre de section du menu Démarrer, avec son petit bouton à droite (« Toutes les applications > »).
Item {
    id: t

    property string titre
    property string bouton
    property bool retour: false
    signal clic

    width: parent.width
    height: 28

    Text {
        x: 52
        anchors.verticalCenter: parent.verticalCenter
        text: t.titre
        color: Theme.texte
        font.family: Theme.police
        font.pixelSize: 14
        font.weight: Font.DemiBold
    }
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 52
        anchors.verticalCenter: parent.verticalCenter
        width: contenu.implicitWidth + 20
        height: 24
        radius: Theme.rayonPetit
        color: zone.pressed ? Theme.appui : zone.containsMouse ? Theme.carteSurvol : Theme.carte
        border.color: Theme.bordure
        Row {
            id: contenu
            anchors.centerIn: parent
            spacing: 8
            layoutDirection: t.retour ? Qt.RightToLeft : Qt.LeftToRight
            Text { text: t.bouton; color: Theme.texte; font.family: Theme.police; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            Glyphe { code: t.retour ? "" : ""; repli: t.retour ? "go-previous" : "go-next"; taille: 10; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; onClicked: t.clic() }
    }
}
