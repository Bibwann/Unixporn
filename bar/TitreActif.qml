import QtQuick
import qs.services

Item {
    id: racine

    property string titre: Kwin.fenetreActive?.titre ?? ""
    property string affiche: ""

    clip: true

    onTitreChanged: fondu.restart()
    Component.onCompleted: affiche = titre

    SequentialAnimation {
        id: fondu
        NumberAnimation {
            target: libelle; property: "opacity"; to: 0
            duration: Theme.dureeRapide; easing.type: Theme.courbe
        }
        ScriptAction { script: racine.affiche = racine.titre }
        NumberAnimation {
            target: libelle; property: "opacity"; to: 1
            duration: Theme.dureeNormale; easing.type: Theme.courbe
        }
    }

    Text {
        id: libelle
        anchors.centerIn: parent
        width: racine.height
        rotation: -90
        text: racine.affiche
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        color: Theme.texteSecondaire
        font.family: Theme.policeTexte
        renderType: Text.NativeRendering
        font.pixelSize: 12
    }
}
