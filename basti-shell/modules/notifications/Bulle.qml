import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

Item {
    id: racine

    required property int nid
    required property var notif
    property int rang: 0
    property bool premiere: true
    readonly property var actions: notif?.actions ?? []
    signal fermer

    readonly property bool critique: notif?.urgency === 2
    readonly property bool groupee: rang > 0

    function chemin(i) {
        if (!i || i === "")
            return "";
        if (i.startsWith("/") || i.startsWith("file:") || i.startsWith("image:") || i.startsWith("data:"))
            return i;
        return Quickshell.iconPath(i, true);
    }

    readonly property string image: chemin(notif?.image ?? "")
    readonly property string iconeAppli: chemin(notif?.appIcon ?? "")
    readonly property string grandeIcone: image !== "" ? image : iconeAppli

    // temps d'affichage : celui demandé par l'appli (en secondes) sinon 6 s
    readonly property int duree: (notif?.expireTimeout ?? 0) > 0 ? notif.expireTimeout * 1000 : Parametres.valeur("notifications.duree") * 1000

    width: ListView.view ? ListView.view.width : 380
    height: carte.y + carte.height
    transformOrigin: Item.Right
    // niveau 3 : les bulles d'une même appli s'empilent en éventail
    rotation: Theme.niveauAnim >= 3 ? -Math.min(rang, 3) * 1.1 : 0
    scale: Theme.niveauAnim >= 3 ? 1 - Math.min(rang, 3) * 0.025 : 1

    Behavior on rotation {
        NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
    }

    Rectangle {
        id: carte

        y: racine.premiere ? 0 : (racine.groupee ? 3 : Theme.espaceMoyen)
        width: racine.width
        height: contenu.implicitHeight + 2 * Theme.espaceGrand
        radius: Theme.rayonMoyen
        color: Theme.surfaceContainer
        border.width: racine.critique ? Math.max(2, Theme.epaisseurBordure) : Theme.epaisseurBordure
        border.color: racine.critique ? Theme.error : Theme.couleurBordure

        x: 0
        opacity: 1 - Math.min(1, Math.max(0, x) / width)

        Behavior on y {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
        Behavior on x {
            enabled: !glisse.drag.active
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }

        // glisser vers la droite ferme la bulle, relâcher trop tôt la ramène en ressort
        NumberAnimation {
            id: envol

            target: carte
            property: "x"
            to: racine.width + 20
            duration: Theme.dureeRapide
            easing.type: Easing.InCubic
            onFinished: racine.fermer()
        }

        MouseArea {
            id: glisse

            anchors.fill: parent
            hoverEnabled: true
            drag.target: carte
            drag.axis: Drag.XAxis
            drag.minimumX: -12
            drag.maximumX: racine.width
            cursorShape: Qt.PointingHandCursor
            onReleased: {
                if (carte.x > carte.width * 0.3)
                    envol.start();
                else
                    carte.x = 0;
            }
            onClicked: {
                for (const a of racine.actions) {
                    if (a.identifier === "default") {
                        a.invoke();
                        break;
                    }
                }
                racine.fermer();
            }
        }

        // temps restant : se vide, se fige au survol ou pendant le glissement ; les critiques restent
        property real reste: 1

        NumberAnimation {
            id: decompte

            target: carte
            property: "reste"
            from: 1
            to: 0
            duration: racine.duree
            running: !racine.critique && racine.notif !== null
            paused: glisse.containsMouse || glisse.drag.active
            onFinished: racine.fermer()
        }

        ColumnLayout {
            id: contenu

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Theme.espaceGrand
            }
            spacing: Theme.espaceMoyen

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.espaceMoyen

                Image {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    Layout.alignment: Qt.AlignTop
                    visible: racine.grandeIcone !== ""
                    source: racine.grandeIcone
                    sourceSize: Qt.size(80, 80)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        visible: !racine.groupee && (racine.notif?.appName ?? "") !== ""

                        Image {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            visible: racine.image !== "" && racine.iconeAppli !== ""
                            source: racine.image !== "" ? racine.iconeAppli : ""
                            sourceSize: Qt.size(28, 28)
                            asynchronous: true
                        }

                        Text {
                            Layout.fillWidth: true
                            text: racine.notif?.appName ?? ""
                            color: Theme.texteSecondaire
                            font.family: Theme.policeTexte
                            renderType: Text.NativeRendering
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: racine.notif?.summary ?? ""
                        color: Theme.texte
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: racine.notif?.body ?? ""
                        textFormat: Text.StyledText
                        color: Theme.texteSecondaire
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: Theme.espaceMoyen
                visible: actions.count > 0

                Repeater {
                    id: actions

                    model: racine.actions.filter(a => a.identifier !== "default")

                    Rectangle {
                        id: bouton

                        required property var modelData

                        width: etiquette.implicitWidth + 2 * Theme.espaceGrand
                        height: 32
                        radius: zone.containsMouse ? Theme.rayonMoyen : height / 2
                        color: zone.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh
                        scale: zone.pressed ? 0.94 : 1

                        Behavior on color {
                            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }
                        Behavior on radius {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
                        }
                        Behavior on scale {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
                        }

                        Text {
                            id: etiquette

                            anchors.centerIn: parent
                            text: bouton.modelData.text
                            color: zone.containsMouse ? Theme.surPrimaryContainer : Theme.texte
                            font.family: Theme.policeTexte
                            renderType: Text.NativeRendering
                            font.pixelSize: 13

                            Behavior on color {
                                ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                            }
                        }

                        MouseArea {
                            id: zone

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                bouton.modelData.invoke();
                                racine.fermer();
                            }
                        }
                    }
                }
            }
        }

        // barre de temps restant
        Rectangle {
            anchors {
                left: parent.left
                bottom: parent.bottom
                leftMargin: Theme.espaceGrand
                bottomMargin: 6
            }
            width: (parent.width - 2 * Theme.espaceGrand) * carte.reste
            height: 3
            radius: 1.5
            visible: !racine.critique
            color: Theme.primary
            opacity: glisse.containsMouse ? 0.35 : 0.7

            Behavior on opacity {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
        }
    }
}
