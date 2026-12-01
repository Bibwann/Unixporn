import QtQuick
import qs.services

// Zone contextuelle de la barre : au repos seulement l'icône de l'appli active ;
// son nom et le titre de la fenêtre se déplient au survol (barre.etiquettes : survol | toujours | jamais).
Item {
    id: racine

    property real dispo: 300                 // largeur maximale de la zone
    readonly property string etiquettes: Parametres.valeur("barre.etiquettes")
    readonly property bool deplie: etiquettes === "toujours" || (etiquettes === "survol" && survol.hovered)

    // état courant (suit la fenêtre active)
    readonly property var fenetre: Kwin.fenetreActive
    readonly property string cle: fenetre ? (fenetre.appli || fenetre.classe) : ""

    // instantané affiché (change pendant que l'ancien contenu est effacé)
    property string afficheIcone: ""
    property string afficheNom: ""
    property string afficheTitre: ""
    property bool afficheVide: true
    property var cleAffichee: null

    readonly property real largeurIcone: afficheVide ? 0 : 28
    readonly property real largeurExtension: Math.max(0, Math.min(extension.implicitWidth, dispo - largeurIcone))

    readonly property real largeurNaturelle: largeurIcone + (deplie ? largeurExtension : 0)

    width: largeurNaturelle
    height: Theme.hauteurBarre
    clip: true

    Behavior on width {
        NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
    }

    function instantane() {
        const f = fenetre;
        afficheVide = !f;
        afficheIcone = Adaptatif.iconeAppli(f);
        afficheNom = Adaptatif.nomAppli(f);
        afficheTitre = f ? f.titre : "";
        cleAffichee = cle;
    }

    onCleChanged: {
        if (cleAffichee === null || Theme.niveauAnim === 0)
            instantane();
        else
            changement.restart();
    }
    Component.onCompleted: instantane()

    // le titre change dans la même appli : simple fondu du texte
    readonly property string titreCourant: fenetre ? fenetre.titre : ""
    onTitreCourantChanged: {
        if (cle === cleAffichee && !changement.running)
            fonduTitre.restart();
    }

    SequentialAnimation {
        id: fonduTitre
        NumberAnimation { target: texteTitre; property: "opacity"; to: 0; duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        ScriptAction { script: racine.afficheTitre = racine.titreCourant }
        NumberAnimation { target: texteTitre; property: "opacity"; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
    }

    SequentialAnimation {
        id: changement
        ParallelAnimation {
            NumberAnimation { target: boite; property: "x"; to: -18; duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            NumberAnimation { target: boite; property: "opacity"; to: 0; duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }
        ScriptAction { script: { racine.instantane(); boite.x = 18; } }
        ParallelAnimation {
            NumberAnimation { target: boite; property: "x"; to: 0; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            NumberAnimation { target: boite; property: "opacity"; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }
    }

    HoverHandler { id: survol }

    Item {
        id: boite
        height: parent.height
        width: racine.largeurIcone + racine.largeurExtension

        Item {
            id: pastille
            width: 28
            height: parent.height
            visible: !racine.afficheVide

            Image {
                anchors.centerIn: parent
                width: 20
                height: 20
                asynchronous: true
                sourceSize: Qt.size(40, 40)
                source: racine.afficheIcone
            }
        }

        Item {
            id: extension
            x: racine.largeurIcone
            height: parent.height
            implicitWidth: appliLigne.implicitWidth
            width: racine.largeurExtension
            clip: true
            opacity: racine.deplie ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce } }

            Row {
                id: appliLigne
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.espaceMoyen

                Text {
                    id: texteNom
                    text: racine.afficheNom
                    visible: text !== ""
                    color: Theme.texte
                    font.family: Theme.policeTexte
                    font.weight: Font.Bold
                    font.pixelSize: Theme.px(13)
                    renderType: Text.NativeRendering
                }
                Text {
                    id: texteTitre
                    text: racine.afficheTitre
                    width: Math.min(implicitWidth, Math.max(0, racine.dispo - racine.largeurIcone - (texteNom.visible ? texteNom.implicitWidth + Theme.espaceMoyen : 0)))
                    elide: Text.ElideRight
                    color: Theme.texteSecondaire
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(13)
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
