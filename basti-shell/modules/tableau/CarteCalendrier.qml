import QtQuick
import Quickshell
import qs.services

Carte {
    id: racine

    readonly property var langue: Qt.locale("fr_FR")
    readonly property int tailleCase: Math.floor((width - 2 * marge) / 7)

    property int decalage: 0
    property int sens: 1
    readonly property date aujourdhui: horloge.date
    readonly property date debutMois: new Date(aujourdhui.getFullYear(), aujourdhui.getMonth() + decalage, 1)

    property date moisAffiche
    property var cases: []

    function calculerCases(mois) {
        const decalageSemaine = (new Date(mois.getFullYear(), mois.getMonth(), 1).getDay() + 6) % 7;
        const liste = [];
        for (let i = 0; i < 42; i++)
            liste.push(new Date(mois.getFullYear(), mois.getMonth(), 1 - decalageSemaine + i));
        return liste;
    }

    Component.onCompleted: {
        moisAffiche = debutMois;
        cases = calculerCases(debutMois);
    }

    function changer(pas) {
        sens = pas;
        decalage += pas;
    }

    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }

    Item {
        id: entete
        width: parent.width
        height: 36

        BoutonRond {
            anchors.left: parent.left
            icone: "chevron_left"
            onClique: racine.changer(-1)
        }

        Text {
            anchors.centerIn: parent
            text: {
                const t = racine.debutMois.toLocaleDateString(racine.langue, "MMMM yyyy");
                return t.charAt(0).toUpperCase() + t.slice(1);
            }
            color: Theme.texte
            font.family: Theme.policeTexte
            renderType: Text.NativeRendering
            font.weight: Font.Medium
            font.pixelSize: Theme.px(15)
        }

        BoutonRond {
            anchors.right: parent.right
            icone: "chevron_right"
            onClique: racine.changer(1)
        }
    }

    Row {
        id: jours
        anchors.top: entete.bottom
        anchors.topMargin: Theme.espaceMoyen

        Repeater {
            model: 7

            Text {
                required property int index

                width: racine.tailleCase
                horizontalAlignment: Text.AlignHCenter
                textFormat: Text.PlainText
                text: racine.langue.dayName((index + 1) % 7, Locale.NarrowFormat)
                color: Theme.outline
                font.family: Theme.policeTexte
                renderType: Text.NativeRendering
                font.pixelSize: Theme.px(12)
            }
        }
    }

    Item {
        id: fenetre
        anchors.top: jours.bottom
        anchors.topMargin: Theme.espaceMoyen
        width: parent.width
        height: racine.tailleCase * 6
        clip: true

        Item {
            id: grille
            width: parent.width
            height: parent.height

            Connections {
                target: racine

                function onDebutMoisChanged() {
                    glisse.restart();
                }
            }

            SequentialAnimation {
                id: glisse

                ParallelAnimation {
                    NumberAnimation {
                        target: grille; property: "x"; to: -racine.sens * 40
                        duration: Theme.dureeRapide; easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: grille; property: "opacity"; to: 0
                        duration: Theme.dureeRapide
                    }
                }
                ScriptAction { script: { grille.x = racine.sens * 40; racine.moisAffiche = racine.debutMois; racine.cases = racine.calculerCases(racine.debutMois); } }
                ParallelAnimation {
                    NumberAnimation {
                        target: grille; property: "x"; to: 0
                        duration: Theme.dureeNormale; easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: grille; property: "opacity"; to: 1
                        duration: Theme.dureeNormale
                    }
                }
            }

            Grid {
                columns: 7

                Repeater {
                    model: racine.cases

                    Item {
                        id: jour

                        required property var modelData

                        width: racine.tailleCase
                        height: racine.tailleCase

                        readonly property bool courant: modelData.getFullYear() === racine.aujourdhui.getFullYear()
                            && modelData.getMonth() === racine.aujourdhui.getMonth()
                            && modelData.getDate() === racine.aujourdhui.getDate()
                        readonly property bool dansLeMois: modelData.getMonth() === racine.moisAffiche.getMonth()

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height) - 4
                            height: width
                            radius: width / 2
                            color: Theme.primary
                            opacity: jour.courant ? 1 : 0
                        }

                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: jour.modelData.getDate()
                            color: jour.courant ? Theme.surPrimary : jour.dansLeMois ? Theme.texte : Theme.outlineVariant
                            font.family: Theme.policeTexte
                            renderType: Text.NativeRendering
                            font.pixelSize: Theme.px(13)
                            font.weight: jour.courant ? Font.Medium : Font.Normal
                        }
                    }
                }
            }
        }
    }
}
