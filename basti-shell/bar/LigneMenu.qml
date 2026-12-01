import QtQuick
import qs.services

// Une entrée du menu contextuel : icône, libellé, coche, sous-liste dépliable (un niveau) ou confirmation en place.
Item {
    id: racine

    required property var entree
    property bool deplie: false
    property bool confirme: false

    signal choisi(var e)

    readonly property bool separateur: entree.sep === true
    readonly property bool desactive: entree.desactive === true
    readonly property color couleurTexte: entree.danger ? Theme.error : Theme.texte

    width: parent ? parent.width : 232
    implicitHeight: separateur ? 9 : 34 + sous.hauteur

    Timer {
        id: delaiConfirmation
        interval: 3000
        onTriggered: racine.confirme = false
    }

    Rectangle {
        visible: racine.separateur
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.espaceMoyen
        width: parent.width - 2 * Theme.espaceMoyen
        height: 1
        color: Theme.outlineVariant
    }

    Rectangle {
        id: tete
        visible: !racine.separateur
        width: parent.width
        height: 34
        radius: Theme.rayonPetit
        opacity: racine.desactive ? 0.4 : 1
        color: zone.containsMouse && !racine.desactive ? (racine.entree.danger ? Theme.errorContainer : Theme.surfaceContainerHighest) : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
        }

        Text {
            id: pictogramme
            x: Theme.espaceMoyen
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: racine.confirme ? "warning" : (racine.entree.icone ?? "")
            color: racine.couleurTexte
            font.family: Theme.policeIcones
            font.pixelSize: Theme.px(18)
            scale: zone.containsMouse && Theme.niveauAnim >= 3 ? 1.15 : 1

            Behavior on scale {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }
        }

        Text {
            anchors.left: pictogramme.right
            anchors.leftMargin: Theme.espaceMoyen
            anchors.right: fin.left
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: racine.confirme ? "Confirmer : " + (racine.entree.texte ?? "").toLowerCase() : (racine.entree.texte ?? "")
            elide: Text.ElideRight
            color: racine.couleurTexte
            font.family: Theme.policeTexte
            font.pixelSize: Theme.px(13)
            renderType: Text.NativeRendering
        }

        Text {
            id: fin
            anchors.right: parent.right
            anchors.rightMargin: Theme.espaceMoyen
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: racine.entree.sous ? "chevron_right" : (racine.entree.coche ? "check" : "")
            color: Theme.texteSecondaire
            font.family: Theme.policeIcones
            font.pixelSize: Theme.px(18)
            rotation: racine.deplie ? 90 : 0

            Behavior on rotation {
                NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }
        }

        MouseArea {
            id: zone
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: racine.desactive ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: {
                if (racine.desactive) {
                    return;
                } else if (racine.entree.sous) {
                    racine.deplie = !racine.deplie;
                } else if (racine.entree.confirmer && !racine.confirme) {
                    racine.confirme = true;
                    delaiConfirmation.restart();
                } else {
                    racine.choisi(racine.entree);
                }
            }
        }
    }

    Item {
        id: sous
        readonly property real hauteurNaturelle: (racine.entree.sous ?? []).length * 32
        property real hauteur: racine.deplie ? hauteurNaturelle : 0

        Behavior on hauteur {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }

        y: 34
        width: parent.width
        height: hauteur
        clip: true
        opacity: hauteur > 0 ? 1 : 0

        Column {
            id: colonne
            width: parent.width

            Repeater {
                model: racine.entree.sous ?? []

                Rectangle {
                    id: sousLigne
                    required property var modelData
                    width: colonne.width
                    height: 32
                    radius: Theme.rayonPetit
                    color: zoneSous.containsMouse ? Theme.surfaceContainerHighest : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                    }

                    Text {
                        id: iconeSous
                        x: Theme.espaceMoyen + 14
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: sousLigne.modelData.icone ?? ""
                        color: Theme.texte
                        font.family: Theme.policeIcones
                        font.pixelSize: Theme.px(18)
                    }
                    Text {
                        anchors.left: iconeSous.right
                        anchors.leftMargin: Theme.espaceMoyen
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: sousLigne.modelData.texte
                        color: Theme.texte
                        font.family: Theme.policeTexte
                        font.pixelSize: Theme.px(13)
                        renderType: Text.NativeRendering
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.espaceMoyen
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: sousLigne.modelData.coche ? "check" : ""
                        color: Theme.texteSecondaire
                        font.family: Theme.policeIcones
                        font.pixelSize: Theme.px(18)
                    }
                    MouseArea {
                        id: zoneSous
                        anchors.fill: parent
                        hoverEnabled: !sousLigne.modelData.desactive
                        enabled: !sousLigne.modelData.desactive
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: racine.choisi(sousLigne.modelData)
                    }
                }
            }
        }
    }
}
