import QtQuick
import qs.services

// Un texte qui change en roulant : l'ancien monte et s'efface, le nouveau arrive par dessous.
Item {
    id: racine

    property string texte: ""
    property color couleur: Theme.texte
    property int taille: 20
    property int graisse: Font.Medium
    property bool anime: true           // faux pour une mesure relue en continu : l'animer redessinerait sans cesse
    property string avant: ""
    property string montre: ""
    property real t: 1

    function changer() {
        if (montre === texte)
            return;
        avant = montre;
        montre = texte;
        if (anime && avant !== "" && Theme.niveauAnim > 0)
            roulement.restart();
        else
            t = 1;
    }
    onTexteChanged: changer()
    Component.onCompleted: changer()

    implicitWidth: nouveau.implicitWidth
    implicitHeight: nouveau.implicitHeight
    clip: t < 1

    NumberAnimation {
        id: roulement
        target: racine
        property: "t"
        from: 0
        to: 1
        duration: Theme.dureeLente
        easing.type: Easing.OutBack
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: -racine.height * racine.t
        visible: racine.t < 1
        opacity: 1 - racine.t
        textFormat: Text.PlainText
        text: racine.avant
        color: racine.couleur
        font: nouveau.font
        renderType: Text.NativeRendering
    }
    Text {
        id: nouveau
        anchors.horizontalCenter: parent.horizontalCenter
        y: racine.height * (1 - racine.t)
        opacity: Math.min(1, racine.t)
        textFormat: Text.PlainText
        text: racine.montre
        color: racine.couleur
        font.family: Theme.policeTexte
        font.pixelSize: racine.taille
        font.weight: racine.graisse
        renderType: Text.NativeRendering
    }
}
