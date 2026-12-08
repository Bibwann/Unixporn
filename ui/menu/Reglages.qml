import QtQuick
import QtQuick.Layouts

// Panneau des réglages du style au centre du carrousel ; chaque changement passe par `ui regler`.
Rectangle {
    id: panneau

    property string style: ""
    property var valeurs: ({})
    property bool ouvert: false
    property bool actif: false

    signal regler(string cle, string valeur)
    signal choisirImage
    signal personnaliser

    readonly property var accents: ["#e5484d", "#f76b15", "#ffc53d", "#30a46c", "#12a594", "#3e63dd", "#8e4ec6", "#d6409f"]

    width: 380
    radius: 16
    color: "#e6181a20"
    border.color: "#30ffffff"
    z: 10
    opacity: ouvert ? 1 : 0
    visible: opacity > 0
    transform: Translate { x: panneau.ouvert ? 0 : 30; Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } }
    Behavior on opacity { NumberAnimation { duration: 200 } }

    MouseArea { anchors.fill: parent }   // les clics ne traversent pas jusqu'au voile

    component Titre: Text {
        color: "#a0ffffff"
        font.pixelSize: 13
        font.weight: Font.DemiBold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 0.8
    }
    component Bouton: Rectangle {
        id: b
        property string texte
        property bool choisi: false
        property bool actifB: true
        signal clic
        implicitWidth: t.implicitWidth + 28
        implicitHeight: 36
        radius: 10
        opacity: actifB ? 1 : 0.4
        color: choisi ? "white" : zone.containsMouse ? "#33ffffff" : "#1fffffff"
        Text { id: t; anchors.centerIn: parent; text: b.texte; color: b.choisi ? "black" : "white"; font.pixelSize: 15 }
        MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; enabled: b.actifB; cursorShape: Qt.PointingHandCursor; onClicked: b.clic() }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 14

        Text {
            text: "Réglages"
            color: "white"
            font.pixelSize: 22
            font.weight: Font.DemiBold
        }

        // --- Fedora KDE ---
        ColumnLayout {
            visible: panneau.style === "fedora"
            spacing: 10
            Layout.fillWidth: true

            Titre { text: "Apparence" }
            RowLayout {
                spacing: 8
                Bouton { texte: "Sombre"; choisi: panneau.valeurs.theme === "sombre"; onClic: panneau.regler("theme", "sombre") }
                Bouton { texte: "Clair"; choisi: panneau.valeurs.theme === "clair"; onClic: panneau.regler("theme", "clair") }
            }

            Titre { text: "Couleur d'accent"; Layout.topMargin: 6 }
            RowLayout {
                spacing: 8
                Bouton { texte: "Breeze"; choisi: panneau.valeurs.accent === "defaut"; onClic: panneau.regler("accent", "defaut") }
                Bouton { texte: "Du fond"; choisi: panneau.valeurs.accent === "fond"; onClic: panneau.regler("accent", "fond") }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: panneau.accents
                    Rectangle {
                        required property string modelData
                        width: 30; height: 30; radius: 15
                        color: modelData
                        border.width: panneau.valeurs.accent === modelData ? 3 : 0
                        border.color: "white"
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: panneau.regler("accent", parent.modelData) }
                    }
                }
            }

            Titre { text: "Fond d'écran"; Layout.topMargin: 6 }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: width / 1.6
                radius: 10
                clip: true
                color: "#20ffffff"
                Image {
                    anchors.fill: parent
                    source: panneau.valeurs.fond ? "file://" + panneau.valeurs.fond : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 400
                    asynchronous: true
                }
            }
            Bouton { texte: "Changer d'image…"; onClic: panneau.choisirImage() }
        }

        // --- Windows 11 ---
        ColumnLayout {
            visible: panneau.style === "windows"
            spacing: 10
            Layout.fillWidth: true

            Titre { text: "Couleur d'accent" }
            Flow {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: ["#0078d4"].concat(panneau.accents)
                    Rectangle {
                        required property string modelData
                        width: 30; height: 30; radius: 15
                        color: modelData
                        border.width: (panneau.valeurs.accent ?? "").toLowerCase() === modelData ? 3 : 0
                        border.color: "white"
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: panneau.regler("accent", parent.modelData) }
                    }
                }
            }

            Titre { text: "Fond d'écran"; Layout.topMargin: 6 }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: width / 1.6
                radius: 10
                clip: true
                color: "#20ffffff"
                Image {
                    anchors.fill: parent
                    source: panneau.valeurs.fond ? "file://" + panneau.valeurs.fond : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 400
                    asynchronous: true
                }
            }
            Bouton { texte: "Changer d'image…"; onClic: panneau.choisirImage() }
        }

        // --- basti-shell : tout se règle dans sa fenêtre Personnaliser ---
        ColumnLayout {
            visible: panneau.style === "bastishell"
            spacing: 12
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: "#d0ffffff"
                font.pixelSize: 15
                text: "Couleurs, barre, panneaux, animations et police se règlent dans la fenêtre Personnaliser de basti-shell."
                    + (panneau.actif ? "" : "\n\nElle s'ouvre une fois le style appliqué.")
            }
            Bouton { texte: "Ouvrir Personnaliser"; actifB: panneau.actif; onClic: panneau.personnaliser() }
        }

        Text {
            visible: !["fedora", "bastishell", "windows"].includes(panneau.style)
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: "#d0ffffff"
            font.pixelSize: 15
            text: "Aucun réglage pour ce style."
        }

        Item { Layout.fillHeight: true }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: "#80ffffff"
            font.pixelSize: 13
            text: panneau.actif ? "Style actif : les changements s'appliquent tout de suite." : "Enregistré ; appliqué avec le style (Entrée)."
        }
    }
}
