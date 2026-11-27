import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

Item {
    id: racine

    required property int nid
    required property var notif
    readonly property var actions: notif?.actions ?? []
    signal fermer

    readonly property bool critique: notif?.urgency === 2
    readonly property string icone: {
        const i = (notif?.image ? notif.image : notif?.appIcon) ?? "";
        if (i === "")
            return "";
        if (i.startsWith("/") || i.startsWith("file:") || i.startsWith("image:") || i.startsWith("data:"))
            return i;
        return Quickshell.iconPath(i, true);
    }

    width: ListView.view ? ListView.view.width : 380
    height: carte.height + Theme.espaceMoyen

    Rectangle {
        id: carte

        width: racine.width
        height: contenu.implicitHeight + 2 * Theme.espaceGrand
        radius: Theme.rayonMoyen
        color: Theme.surfaceContainer
        border.width: racine.critique ? 2 : 0
        border.color: Theme.error

        x: 0
        opacity: 1 - Math.min(1, Math.max(0, x) / width)

        Behavior on x {
            enabled: !glisse.drag.active
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe }
        }

        MouseArea {
            id: glisse

            anchors.fill: parent
            hoverEnabled: true
            drag.target: carte
            drag.axis: Drag.XAxis
            drag.minimumX: 0
            drag.maximumX: racine.width
            cursorShape: Qt.PointingHandCursor
            onReleased: {
                if (carte.x > carte.width * 0.3)
                    racine.fermer();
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

        Timer {
            interval: 5000
            running: !racine.critique && !glisse.containsMouse && !glisse.drag.active
            repeat: false
            onTriggered: racine.fermer()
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
                    visible: racine.icone !== ""
                    source: racine.icone
                    sourceSize: Qt.size(80, 80)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: (racine.notif?.appName ?? "")
                        color: Theme.texteSecondaire
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        visible: text !== ""
                    }

                    Text {
                        Layout.fillWidth: true
                        text: (racine.notif?.summary ?? "")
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
                        text: (racine.notif?.body ?? "")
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
                        radius: height / 2
                        color: zone.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh

                        Behavior on color {
                            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }

                        Text {
                            id: etiquette

                            anchors.centerIn: parent
                            text: bouton.modelData.text
                            color: Theme.texte
                            font.family: Theme.policeTexte
                            renderType: Text.NativeRendering
                            font.pixelSize: 13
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
    }
}
