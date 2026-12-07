import QtQuick
import qs.services

// L'apparence choisie (Personnaliser > Bulles et widgets) autour des mêmes informations.
Item {
    id: racine

    property string style: "galets"      // galets | bulles | gouttes | epure
    property string type: ""
    property var infos: ({})
    property string image: ""
    property bool survol: false
    property bool reglable: false
    property real vitesseX: 0
    property real vitesseY: 0

    function secouer(force) {
        apparence.item?.secouer(force);
    }

    Loader {
        id: apparence
        anchors.fill: parent
        sourceComponent: racine.type === "terminal" ? term : (racine.style === "bulles" ? savon : widget)
    }

    Component {
        id: term
        BulleTerminal {}
    }

    Component {
        id: savon

        BulleInfo {
            icone: racine.infos.icone
            valeur: racine.infos.valeur
            legende: racine.infos.legende
            part: racine.infos.part
            teinte: racine.infos.teinte
            genre: ["heure", "calendrier", "lecture", "energie", "terminal"].includes(racine.type) ? racine.type : ""
            image: racine.image
            survol: racine.survol
            reglable: racine.reglable
            vitesseX: racine.vitesseX
            vitesseY: racine.vitesseY
        }
    }

    Component {
        id: widget

        Widget {
            style: racine.style
            type: racine.type
            icone: racine.infos.icone
            valeur: racine.infos.valeur
            legende: racine.infos.legende
            part: racine.infos.part
            teinte: racine.infos.teinte
            image: racine.image
            survol: racine.survol
            reglable: racine.reglable
            mesure: Catalogue.entree(racine.type).mesure ?? false
            maintenant: Catalogue.maintenant
            // porté, le widget penche du côté où il va
            rotation: Theme.niveauAnim > 0 ? Math.max(-6, Math.min(6, racine.vitesseX / 260)) : 0
        }
    }
}
