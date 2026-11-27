import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

// section repliable « Notifications » : notifications gardées, regroupées par appli
ColumnLayout {
    id: racine

    property bool deplie: false
    readonly property int total: modele.count

    spacing: Theme.espacePetit

    ListModel {
        id: modele
    }

    function chemin(i) {
        if (!i || i === "")
            return "";
        if (i.startsWith("/") || i.startsWith("file:") || i.startsWith("image:") || i.startsWith("data:"))
            return i;
        return Quickshell.iconPath(i, true);
    }

    // aligne le modèle sur les notifications suivies, en gardant les notifications d'une appli côte à côte
    function synchroniser() {
        const vivantes = {};
        for (const n of Notifs.liste.values)
            vivantes[n.id] = n;
        for (let i = modele.count - 1; i >= 0; i--) {
            if (!vivantes[modele.get(i).nid])
                modele.remove(i);
        }
        const presentes = {};
        for (let i = 0; i < modele.count; i++)
            presentes[modele.get(i).nid] = true;
        for (const n of Notifs.liste.values) {
            if (presentes[n.id])
                continue;
            let pos = 0;
            for (let i = 0; i < modele.count; i++) {
                if (modele.get(i).app === n.appName) {
                    pos = i;
                    break;
                }
            }
            modele.insert(pos, {
                "nid": n.id,
                "app": n.appName,
                "resume": n.summary,
                "corps": n.body,
                "icone": chemin(n.image !== "" ? n.image : n.appIcon)
            });
        }
    }

    Component.onCompleted: synchroniser()

    Connections {
        target: Notifs.liste

        function onValuesChanged() {
            racine.synchroniser();
        }
    }

    // en-tête
    Item {
        Layout.fillWidth: true
        implicitHeight: 40

        Rectangle {
            anchors.fill: parent
            radius: entete.containsMouse ? Theme.rayonMoyen : height / 2
            color: entete.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh

            Behavior on color {
                ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
            Behavior on radius {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
            }
        }

        MouseArea {
            id: entete

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: racine.deplie = !racine.deplie
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: Theme.espaceGrand
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.espaceMoyen

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Notifs.nePasDeranger ? "notifications_off" : "notifications"
                color: Theme.texte
                font.family: Theme.policeIcones
                font.pixelSize: 20
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Notifications" + (racine.total > 0 ? "  " + racine.total : "")
                color: Theme.texte
                font.family: Theme.policeTexte
                renderType: Text.NativeRendering
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: Theme.espaceMoyen
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Rectangle {
                id: effacer

                anchors.verticalCenter: parent.verticalCenter
                width: etiquetteEffacer.implicitWidth + 2 * Theme.espaceMoyen
                height: 26
                radius: height / 2
                color: zoneEffacer.containsMouse ? Theme.primaryContainer : "transparent"
                opacity: racine.total > 0 ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                }
                Behavior on color {
                    ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                }

                Text {
                    id: etiquetteEffacer

                    anchors.centerIn: parent
                    text: "Tout effacer"
                    color: Theme.texteSecondaire
                    font.family: Theme.policeTexte
                    renderType: Text.NativeRendering
                    font.pixelSize: 11
                }

                MouseArea {
                    id: zoneEffacer

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notifs.toutEffacer()
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "expand_more"
                color: Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: 22
                rotation: racine.deplie ? 180 : 0

                Behavior on rotation {
                    NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
                }
            }
        }
    }

    // liste repliable
    Item {
        id: cadre

        Layout.fillWidth: true
        implicitHeight: racine.deplie ? Math.max(48, Math.min(liste.contentHeight, 300)) : 0
        clip: true
        opacity: racine.deplie ? 1 : 0
        visible: implicitHeight > 0.5

        Behavior on implicitHeight {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
        Behavior on opacity {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
        }

        Text {
            anchors.centerIn: parent
            visible: racine.total === 0
            text: "Aucune notification"
            color: Theme.texteSecondaire
            font.family: Theme.policeTexte
            renderType: Text.NativeRendering
            font.pixelSize: 12
        }

        ListView {
            id: liste

            anchors.fill: parent
            model: modele
            spacing: Theme.espacePetit
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                    NumberAnimation { property: "x"; from: 60; to: 0; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: Theme.dureeRapide }
                    NumberAnimation { property: "x"; to: 80; duration: Theme.dureeRapide; easing.type: Easing.InCubic }
                }
            }
            displaced: Transition {
                NumberAnimation { properties: "x,y"; duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
            }

            delegate: Item {
                id: ligne

                required property int index
                required property int nid
                required property string app
                required property string resume
                required property string corps
                required property string icone

                readonly property bool debutGroupe: index <= 0 || index - 1 >= modele.count || modele.get(index - 1).app !== app

                width: ListView.view.width
                height: colonne.implicitHeight

                ColumnLayout {
                    id: colonne

                    width: parent.width
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: ligne.index === 0 ? 0 : Theme.espacePetit
                        Layout.leftMargin: Theme.espaceMoyen
                        visible: ligne.debutGroupe && ligne.app !== ""
                        text: ligne.app
                        color: Theme.primary
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: texteLigne.implicitHeight + 2 * Theme.espaceMoyen
                        radius: Theme.rayonPetit
                        color: zoneLigne.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer

                        Behavior on color {
                            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }

                        MouseArea {
                            id: zoneLigne

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const n = Notifs.trouver(ligne.nid);
                                if (!n)
                                    return;
                                for (const a of n.actions) {
                                    if (a.identifier === "default") {
                                        a.invoke();
                                        break;
                                    }
                                }
                                n.dismiss();
                            }
                        }

                        RowLayout {
                            id: texteLigne

                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                margins: Theme.espaceMoyen
                            }
                            spacing: Theme.espaceMoyen

                            Image {
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                Layout.alignment: Qt.AlignTop
                                visible: ligne.icone !== ""
                                source: ligne.icone
                                sourceSize: Qt.size(48, 48)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    Layout.fillWidth: true
                                    text: ligne.resume
                                    color: Theme.texte
                                    font.family: Theme.policeTexte
                                    renderType: Text.NativeRendering
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    text: ligne.corps
                                    textFormat: Text.StyledText
                                    color: Theme.texteSecondaire
                                    font.family: Theme.policeTexte
                                    renderType: Text.NativeRendering
                                    font.pixelSize: 11
                                    maximumLineCount: 2
                                    wrapMode: Text.WordWrap
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignTop
                                text: "close"
                                color: croix.containsMouse ? Theme.error : Theme.texteSecondaire
                                font.family: Theme.policeIcones
                                font.pixelSize: 16
                                scale: croix.containsMouse ? 1.2 : 1

                                Behavior on color {
                                    ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                                }
                                Behavior on scale {
                                    NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
                                }

                                MouseArea {
                                    id: croix

                                    anchors.fill: parent
                                    anchors.margins: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Notifs.trouver(ligne.nid)?.dismiss()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
