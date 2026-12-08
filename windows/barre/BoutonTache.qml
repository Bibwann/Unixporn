import QtQuick
import Quickshell
import qs.services

// Une appli de la barre des tâches : icône, trait sous l'icône (gris si ouverte, long et coloré si active).
BoutonBarre {
    id: bouton

    property var tache: ({ id: "", entree: null, fenetres: [] })

    readonly property var fenetres: tache.fenetres
    readonly property var active: fenetres.find(f => f.active) ?? null
    readonly property bool ouverte: fenetres.length > 0
    property int suivante: 0

    enfonce: active !== null && !active.reduite

    onClic: {
        if (!ouverte) {
            Applis.lancer(tache.entree);
            rebond.restart();
        } else if (fenetres.length === 1) {
            const f = fenetres[0];
            f.active && !f.reduite ? Kwin.reduire(f.id) : Kwin.activer(f.id);
        } else {
            // plusieurs fenêtres : on passe de l'une à l'autre
            suivante = (suivante + 1) % fenetres.length;
            Kwin.activer(fenetres[suivante].id);
        }
    }

    // liste de raccourcis : nom de l'appli, épingler / détacher, fermer
    onClicDroit: {
        const e = tache.entree;
        const epinglee = Reglages.epingles.includes(tache.id);
        const lignes = [];
        if (e)
            lignes.push({ icone: e.icon, texte: Noms.nom(e), action: () => Applis.lancer(e) });
        if (e)
            lignes.push(epinglee
                ? { glyphe: "\uE77A", texte: "Détacher de la barre des tâches", action: () => Reglages.epingler(tache.id, false) }
                : { glyphe: "\uE718", texte: "Épingler à la barre des tâches", action: () => Reglages.epingler(tache.id, true) });
        if (ouverte)
            lignes.push({ glyphe: "\uE711", texte: fenetres.length > 1 ? "Fermer toutes les fenêtres" : "Fermer la fenêtre",
                action: () => fenetres.forEach(f => Kwin.fermer(f.id)) });
        const p = bouton.mapToItem(null, bouton.width / 2, 0);
        MenuContexte.ouvrir(lignes, p.x);
    }

    Image {
        id: icone
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        width: 24
        height: 24
        sourceSize: Qt.size(48, 48)
        source: Quickshell.iconPath(bouton.tache.entree?.icon ?? bouton.tache.id.toLowerCase(), "application-x-executable")
        scale: bouton.appuye ? 0.82 : 1
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        // lancement : l'icône saute deux fois, comme sous Windows 11
        SequentialAnimation {
            id: rebond
            loops: 2
            NumberAnimation { target: icone; property: "anchors.verticalCenterOffset"; to: -6; duration: 160; easing.type: Easing.OutQuad }
            NumberAnimation { target: icone; property: "anchors.verticalCenterOffset"; to: -1; duration: 220; easing.type: Easing.OutBounce }
        }
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 1
        height: 3
        radius: 1.5
        visible: bouton.ouverte
        width: bouton.enfonce ? 16 : 6
        color: bouton.enfonce ? Theme.accentClair : "#9e9e9e"
        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    // nom de l'appli au survol
    PopupWindow {
        visible: bouton.survole && !bouton.appuye && Panneaux.ouvert === ""
        anchor.item: bouton
        anchor.rect.y: -8
        anchor.rect.width: bouton.width
        anchor.rect.height: 1
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        implicitWidth: nom.implicitWidth + 20
        implicitHeight: 32
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.rayon
            color: "#f22c2c2c"
            border.color: Theme.bordure
            Text {
                id: nom
                anchors.centerIn: parent
                text: bouton.active?.titre || (bouton.tache.entree ? Noms.nom(bouton.tache.entree) : bouton.tache.id)
                color: Theme.texte
                font.family: Theme.police
                font.pixelSize: 12
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 320)
            }
        }
    }
}
