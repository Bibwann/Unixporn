import QtQuick
import qs.services

// Un caractère d'horloge qui défile verticalement quand il change.
Item {
    id: racine

    property string valeur: "0"
    property int taille: 64
    property int graisse: Font.Light
    property color couleur: Theme.texte
    property string precedente: valeur
    property real defile: 1

    width: mesure.width
    height: mesure.height
    clip: true

    TextMetrics {
        id: mesure
        font.family: Theme.policeTexte
        font.pixelSize: racine.taille
        font.weight: racine.graisse
        text: racine.valeur === ":" ? ":" : "8"
    }

    onValeurChanged: {
        if (Theme.niveauAnim < 2) {
            defile = 1;
            precedente = valeur;
            return;
        }
        anim.stop();
        defile = 0;
        anim.start();
    }

    // relance le défilement depuis le chiffre précédent (ouverture du tableau)
    function jouer(depuis) {
        if (Theme.niveauAnim < 2 || valeur === ":")
            return;
        anim.stop();
        precedente = depuis;
        defile = 0;
        anim.start();
    }

    NumberAnimation {
        id: anim
        target: racine
        property: "defile"
        to: 1
        duration: Theme.dureeLente
        easing.type: Easing.OutCubic
        onFinished: racine.precedente = racine.valeur
    }

    Text {
        y: -racine.defile * racine.height
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        text: racine.precedente
        opacity: 1 - racine.defile
        color: racine.couleur
        font.family: Theme.policeTexte
        renderType: Text.NativeRendering
        font.weight: racine.graisse
        font.pixelSize: racine.taille
    }

    Text {
        y: (1 - racine.defile) * racine.height
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        text: racine.valeur
        opacity: racine.defile
        color: racine.couleur
        font.family: Theme.policeTexte
        renderType: Text.NativeRendering
        font.weight: racine.graisse
        font.pixelSize: racine.taille
    }
}
