import QtQuick
import Quickshell.Services.Mpris
import qs.services

// Zone contextuelle de la barre : au repos seulement l'icône de l'appli active (ou lecture/pause si un lecteur joue) ;
// nom, titre ou commandes du lecteur se déplient au survol (barre.etiquettes : survol | toujours | jamais).
Item {
    id: racine

    property real dispo: 300                 // largeur maximale de la zone
    readonly property string etiquettes: Parametres.valeur("barre.etiquettes")
    readonly property bool deplie: etiquettes === "toujours" || (etiquettes === "survol" && survol.hovered)

    // état courant (suit la fenêtre active)
    readonly property var fenetre: Kwin.fenetreActive
    readonly property var lecteur: Parametres.valeur("barre.contenuSelonAppli") ? Adaptatif.lecteur : null
    readonly property string cle: (lecteur ? "lecteur:" : "appli:") + (fenetre ? (fenetre.appli || fenetre.classe) : "")

    // instantané affiché (change pendant que l'ancien contenu est effacé)
    property var afficheLecteur: null
    property string afficheIcone: ""
    property string afficheNom: ""
    property string afficheTitre: ""
    property bool afficheVide: true
    property string cleAffichee: ""

    readonly property bool enLecture: afficheLecteur !== null && afficheLecteur.isPlaying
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
        afficheLecteur = lecteur;
        afficheIcone = Adaptatif.iconeAppli(f);
        afficheNom = Adaptatif.nomAppli(f);
        afficheTitre = f ? f.titre : "";
        cleAffichee = cle;
    }

    onCleChanged: {
        if (cleAffichee === "" || Theme.niveauAnim === 0)
            instantane();
        else
            changement.restart();
    }
    onLecteurChanged: {
        if (cle === cleAffichee && afficheLecteur !== lecteur)
            afficheLecteur = lecteur;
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

    Timer {
        interval: 1000
        repeat: true
        running: racine.afficheLecteur !== null && racine.afficheLecteur.isPlaying && racine.deplie
        onTriggered: racine.afficheLecteur.positionChanged()
    }

    HoverHandler { id: survol }

    Item {
        id: boite
        height: parent.height
        width: racine.largeurIcone + racine.largeurExtension

        // icône : appli, ou lecture/pause animée quand un lecteur joue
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
                opacity: racine.enLecture ? 0 : 1
                scale: racine.enLecture ? 0.5 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce } }
                Behavior on scale { NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond } }
            }

            Text {
                id: glyphe
                anchors.centerIn: parent
                text: racine.enLecture ? "play_arrow" : "pause"
                color: Theme.primary
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(20)
                renderType: Text.NativeRendering
                opacity: racine.afficheLecteur !== null && racine.enLecture ? 1 : 0
                scale: racine.afficheLecteur !== null && racine.enLecture ? 1 : 0.5

                Behavior on opacity { NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce } }
                Behavior on scale { NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond } }
                Behavior on color { ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce } }
            }
        }

        Item {
            id: extension
            x: racine.largeurIcone
            height: parent.height
            implicitWidth: racine.afficheLecteur ? lecteurLigne.implicitWidth : appliLigne.implicitWidth
            width: racine.largeurExtension
            clip: true
            opacity: racine.deplie ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce } }

            Row {
                id: appliLigne
                visible: !racine.afficheLecteur
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.espaceMoyen

                Text {
                    id: texteNom
                    text: racine.afficheNom
                    visible: Parametres.valeur("barre.contenuSelonAppli") && text !== ""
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

            Row {
                id: lecteurLigne
                visible: racine.afficheLecteur !== null
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.espacePetit

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 200)
                    elide: Text.ElideRight
                    text: {
                        const l = racine.afficheLecteur;
                        if (!l)
                            return "";
                        const titre = l.trackTitle ?? "";
                        const artiste = l.trackArtist ?? "";
                        return titre + (artiste ? " · " + artiste : "");
                    }
                    color: Theme.texte
                    font.family: Theme.policeTexte
                    font.pixelSize: Theme.px(13)
                    renderType: Text.NativeRendering
                }
                BoutonIcone {
                    implicitWidth: 28; implicitHeight: 28; tailleIcone: 18
                    icone: "skip_previous"
                    onClique: racine.afficheLecteur?.previous()
                }
                BoutonIcone {
                    implicitWidth: 28; implicitHeight: 28; tailleIcone: 20
                    icone: racine.enLecture ? "pause" : "play_arrow"
                    couleurIcone: Theme.primary
                    onClique: racine.afficheLecteur?.togglePlaying()
                }
                BoutonIcone {
                    implicitWidth: 28; implicitHeight: 28; tailleIcone: 18
                    icone: "skip_next"
                    onClique: racine.afficheLecteur?.next()
                }
            }

            // progression du morceau (mise à jour discrète au pixel sans animation continue à 60-144 FPS)
            Rectangle {
                visible: racine.afficheLecteur !== null
                anchors.bottom: parent.bottom
                height: 2
                radius: 1
                color: Theme.outlineVariant
                width: parent.width

                Rectangle {
                    height: parent.height
                    radius: 1
                    color: Theme.primary
                    width: {
                        const l = racine.afficheLecteur;
                        if (!l || !Number.isFinite(l.length) || !Number.isFinite(l.position) || l.length <= 0)
                            return 0;
                        return Math.round(parent.width * Math.max(0, Math.min(1, l.position / l.length)));
                    }
                    Behavior on color { ColorAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce } }
                }
            }
        }
    }
}
