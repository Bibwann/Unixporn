import QtQuick
import qs.services

// Un caractère de l'horloge : défile verticalement au changement (niveau >= 2), fondu au niveau 1.
Item {
    id: racine

    property string texte: ""
    property color couleur: Theme.texte
    property int taille: 14
    property int graisse: Font.Medium

    implicitWidth: (premier ? haut : bas_).implicitWidth
    implicitHeight: haut.implicitHeight
    clip: true

    property bool premier: true   // vrai : « haut » est le Text affiché

    Component.onCompleted: haut.text = texte

    onTexteChanged: {
        anim.stop();
        const entrant = premier ? bas_ : haut;
        const sortant = premier ? haut : bas_;
        entrant.text = texte;
        premier = !premier;
        const h = racine.implicitHeight;
        entrant.y = Theme.niveauAnim >= 2 ? h : 0;
        entrant.opacity = 0;
        sortant.opacity = 1;
        cibleEntrant = entrant;
        cibleSortant = sortant;
        anim.restart();
    }
    property Item cibleEntrant
    property Item cibleSortant

    ParallelAnimation {
        id: anim
        NumberAnimation { target: racine.cibleEntrant; property: "y"; to: 0; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        NumberAnimation { target: racine.cibleEntrant; property: "opacity"; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        NumberAnimation { target: racine.cibleSortant; property: "y"; to: Theme.niveauAnim >= 2 ? -racine.implicitHeight : 0; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        NumberAnimation { target: racine.cibleSortant; property: "opacity"; to: 0; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
    }

    component Chiffre: Text {
        color: racine.couleur
        font.family: Theme.policeTexte
        font.weight: racine.graisse
        font.pixelSize: racine.taille
        renderType: Text.NativeRendering
    }

    Chiffre { id: haut }
    Chiffre { id: bas_; opacity: 0 }
}
