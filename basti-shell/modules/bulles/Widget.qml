import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.services

// Un widget en galet (carte des panneaux), en goutte (disque rempli) ou épuré (chiffres sur le fond).
// Chacun a son mouvement, joué quand sa valeur change ; au repos rien ne tourne.
Item {
    id: racine

    property string style: "galets"      // galets | gouttes | epure
    property string type: ""
    property string icone: ""
    property string valeur: ""
    property string legende: ""
    property real part: -1
    property color teinte: Theme.primary
    property string image: ""
    property bool survol: false
    property bool reglable: false
    property bool mesure: false         // relue en continu : ni roulement ni vague
    property date maintenant

    readonly property bool goutte: style === "gouttes"
    readonly property bool composee: type === "lecture" || type === "energie" || type === "terminal"    // contenu et boutons à elles
    readonly property bool epure: style === "epure"
    readonly property real niveau: Math.round(Math.max(0, Math.min(1, part)) * 100) / 100
    readonly property bool bascule: valeur === "" && type !== "heure" && type !== "calendrier"
    readonly property bool allume: bascule && part >= 0.999 && type !== "lecture"
    readonly property bool colonnes: !goutte && !epure && (type === "cpu" || type === "temperature")
    readonly property bool liquide: part >= 0 && !bascule && !colonnes && !epure
        && (goutte || type === "volume" || type === "luminosite" || type === "memoire" || type === "disque")
    readonly property bool barre: type !== "lecture" && part >= 0 && !colonnes && type !== "calendrier" && type !== "energie" && (epure ? !bascule || allume : !liquide && !bascule)

    function secouer(force) {
        if (Theme.niveauAnim > 0) {
            choc.force = force;
            choc.restart();
        }
    }
    Component.onCompleted: secouer(1)

    SequentialAnimation {
        id: choc
        property real force: 1
        NumberAnimation { target: corps; property: "scale"; to: 1 - 0.07 * choc.force; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: corps; property: "scale"; to: 1; duration: Theme.dureeLente; easing.type: Easing.OutBack; easing.overshoot: 3 }
    }

    // les dernières mesures, pour les colonnes
    property var histoire: [0, 0, 0, 0, 0, 0]
    onNiveauChanged: {
        if (colonnes)
            histoire = histoire.slice(1).concat(niveau);
        if (liquide && !mesure && Theme.niveauAnim > 0)
            clapot.restart();
    }
    // une bascule qui change : une onde part du centre, l'icône s'incline
    onAllumeChanged: if (Theme.niveauAnim > 0) onde.restart()

    Item {
        id: corps
        anchors.fill: parent

        ClippingRectangle {
            id: fond
            anchors.fill: parent
            radius: racine.goutte ? width / 2 : Math.min(width / 3, Theme.rayonGrand + 8)
            color: racine.epure ? Qt.alpha("black", racine.survol ? 0.42 : 0.26)
                : racine.allume ? Qt.tint(Qt.alpha(Theme.surfaceContainer, 0.92), Theme.primaryContainer)
                : racine.bascule && racine.teinte === Theme.error && racine.part >= 0.999 ? Qt.tint(Qt.alpha(Theme.surfaceContainer, 0.92), Qt.alpha(Theme.error, 0.4))
                : Qt.alpha(Theme.surfaceContainer, 0.92)
            border.width: racine.epure ? 0 : racine.goutte ? 2 : racine.survol ? 1.5 : 0
            border.color: Qt.alpha(racine.teinte, racine.survol ? 1 : 0.55)

            Behavior on color {
                ColorAnimation { duration: Theme.dureeNormale }
            }

            Image {
                anchors.fill: parent
                visible: racine.image !== ""
                source: racine.image
                sourceSize: Qt.size(360, 360)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: 0.5
            }

            Loader {
                anchors.fill: parent
                active: racine.liquide
                sourceComponent: Shape {
                    id: eau
                    property real hauteur: height * (1 - racine.niveau)
                    property real agitation: 0
                    preferredRendererType: Shape.CurveRenderer

                    function chemin() {
                        const a = 1.5 + 7 * agitation * (1 - agitation) * 4;
                        let d = "M 0 " + height;
                        for (let x = 0; x <= width + 7; x += 7)
                            d += " L " + x + " " + (hauteur + a * Math.sin(x / width * 9 + agitation * 11));
                        return d + " L " + width + " " + height + " Z";
                    }

                    Behavior on hauteur {
                        enabled: !racine.mesure
                        NumberAnimation { duration: Theme.dureeNormale; easing.type: Easing.OutCubic }
                    }
                    Connections {
                        target: clapot
                        function onStarted() { agite.restart(); }
                    }
                    NumberAnimation { id: agite; target: eau; property: "agitation"; from: 0; to: 1; duration: 900 }

                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: Qt.alpha(racine.teinte, 0.34)
                        PathSvg { path: eau.chemin() }
                    }
                }
            }

            Rectangle {
                id: cercle
                anchors.centerIn: parent
                width: 0
                height: width
                radius: width / 2
                color: Theme.primary
                opacity: 0

                ParallelAnimation {
                    id: onde
                    NumberAnimation { target: cercle; property: "width"; from: 0; to: racine.width * 1.6; duration: Theme.dureeLente * 1.4; easing.type: Easing.OutCubic }
                    NumberAnimation { target: cercle; property: "opacity"; from: 0.3; to: 0; duration: Theme.dureeLente * 1.4 }
                }
            }
        }
        // le signal du clapot, écouté par l'eau quand elle existe
        PauseAnimation { id: clapot; duration: 1 }

        // ——— icône : dans un coin du galet, au centre sinon ———
        Text {
            id: picto
            readonly property bool coin: !racine.goutte && !racine.epure && !racine.bascule
            visible: racine.type !== "heure" && racine.type !== "calendrier" && !racine.composee
            x: coin ? racine.width * 0.11 : (racine.width - width) / 2
            y: coin ? racine.height * 0.09 : racine.bascule ? racine.height * 0.40 - height / 2 : racine.height * 0.13
            textFormat: Text.PlainText
            text: racine.icone
            color: racine.allume ? Theme.surPrimaryContainer : racine.teinte
            font.family: Theme.policeIcones
            font.variableAxes: ({ "FILL": racine.allume ? 1 : 0 })
            font.pixelSize: Math.round(racine.width * (racine.bascule ? 0.34 : 0.19))
            rotation: racine.survol && racine.bascule ? -12 : 0
            scale: racine.survol ? 1.1 : 1
            Behavior on rotation {
                NumberAnimation { duration: Theme.dureeLente; easing.type: Easing.OutBack; easing.overshoot: 3 }
            }
            Behavior on scale {
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Easing.OutBack }
            }
        }

        Row {
            id: histogramme
            visible: racine.colonnes
            anchors.horizontalCenter: parent.horizontalCenter
            y: racine.height * 0.34
            spacing: racine.width * 0.035

            Repeater {
                model: racine.colonnes ? 6 : 0

                Item {
                    required property int index
                    width: racine.width * 0.09
                    height: racine.height * 0.30

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        radius: width / 2
                        height: width + (parent.height - width) * racine.histoire[parent.index]
                        color: parent.index === 5 ? racine.teinte : Qt.alpha(racine.teinte, 0.30)
                    }
                }
            }
        }

        Roulant {
            visible: racine.valeur !== "" && !racine.composee
            anchors.horizontalCenter: parent.horizontalCenter
            y: racine.height * (racine.colonnes ? 0.66 : 0.38)
            width: Math.min(implicitWidth, racine.width - 8)
            texte: racine.valeur
            anime: !racine.mesure
            taille: Math.round(racine.width * (racine.colonnes ? 0.15 : 0.21))
            graisse: racine.epure ? Font.Light : Font.Medium
        }

        // ——— heure ———
        Column {
            visible: racine.type === "heure"
            anchors.centerIn: parent

            Row {
                anchors.horizontalCenter: parent.horizontalCenter

                Repeater {
                    model: 5

                    Roulant {
                        required property int index
                        texte: Qt.formatTime(racine.maintenant, "HH:mm").charAt(index)
                        taille: Math.round(racine.width * 0.28)
                        graisse: racine.epure ? Font.Light : Font.Medium
                        couleur: index > 2 ? Theme.primary : Theme.texte
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                textFormat: Text.PlainText
                text: Qt.locale("fr_FR").toString(racine.maintenant, "ddd d MMM")
                color: Theme.texteSecondaire
                font.family: Theme.policeTexte
                font.pixelSize: Math.max(10, Math.round(racine.width * 0.095))
                renderType: Text.NativeRendering
            }
        }

        Loader {
            anchors.fill: parent
            active: racine.type === "calendrier"
            sourceComponent: BulleCalendrier {}
        }
        Loader {
            anchors.fill: parent
            active: racine.composee
            sourceComponent: racine.type === "lecture" ? lecture : racine.type === "terminal" ? terminal : energie
        }
        Component {
            id: lecture
            Lecture {}
        }
        Component {
            id: energie
            Energie {}
        }
        Component {
            id: terminal
            BulleTerminal {}
        }

        Text {
            visible: racine.type !== "heure" && racine.type !== "calendrier" && !racine.composee
            anchors.horizontalCenter: parent.horizontalCenter
            y: racine.height * (racine.reglable ? 0.62 : racine.bascule ? 0.68 : 0.80) - (racine.colonnes ? -racine.height * 0.04 : 0)
            width: racine.width * (racine.goutte ? 0.72 : 0.86)
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: racine.legende
            elide: Text.ElideRight
            color: racine.allume ? Theme.surPrimaryContainer : racine.epure ? Theme.texte : Theme.texteSecondaire
            font.family: Theme.policeTexte
            font.pixelSize: Math.max(10, Math.round(racine.width * 0.095))
            renderType: Text.NativeRendering
        }

        // ——— barre : remplissage, ou curseur qu'on tire ———
        Rectangle {
            id: piste
            visible: racine.barre || racine.reglable
            anchors.horizontalCenter: parent.horizontalCenter
            y: racine.height * (racine.reglable ? 0.78 : 0.70)
            width: racine.width * (racine.goutte ? 0.52 : 0.72)
            height: racine.reglable ? Math.max(8, racine.height * 0.08) : 5
            radius: height / 2
            color: Qt.alpha(Theme.texte, 0.18)

            Rectangle {
                width: Math.max(parent.height, parent.width * (racine.bascule && racine.type !== "lecture" ? 1 : racine.niveau))
                height: parent.height
                radius: height / 2
                color: racine.teinte
            }
        }
    }
}
