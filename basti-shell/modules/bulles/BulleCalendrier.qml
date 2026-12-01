import QtQuick
import qs.services

// Le mois en cours, aujourd'hui dans une pastille.
Item {
    id: racine

    readonly property date maintenant: Catalogue.maintenant
    readonly property var langue: Qt.locale("fr_FR")
    readonly property int decalage: (new Date(maintenant.getFullYear(), maintenant.getMonth(), 1).getDay() + 6) % 7
    readonly property int jours: new Date(maintenant.getFullYear(), maintenant.getMonth() + 1, 0).getDate()
    readonly property real cellule: Math.floor(width * 0.094)

    Column {
        anchors.centerIn: parent
        spacing: Math.round(racine.width * 0.018)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.PlainText
            text: {
                const t = racine.langue.toString(racine.maintenant, "MMMM yyyy");
                return t.charAt(0).toUpperCase() + t.slice(1);
            }
            color: Theme.primary
            font.family: Theme.policeTexte
            font.pixelSize: Math.max(10, Math.round(racine.width * 0.066))
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }

        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 7

            Repeater {
                model: ["L", "M", "M", "J", "V", "S", "D"]

                Text {
                    required property string modelData

                    width: racine.cellule
                    horizontalAlignment: Text.AlignHCenter
                    textFormat: Text.PlainText
                    text: modelData
                    color: Theme.outline
                    font.family: Theme.policeTexte
                    font.pixelSize: Math.max(8, Math.round(racine.cellule * 0.5))
                    renderType: Text.NativeRendering
                }
            }

            Repeater {
                model: racine.decalage + racine.jours

                Item {
                    id: case_

                    required property int index
                    readonly property int jour: index - racine.decalage + 1
                    readonly property bool courant: jour === racine.maintenant.getDate()

                    width: racine.cellule
                    height: racine.cellule

                    Rectangle {
                        anchors.fill: parent
                        visible: case_.courant
                        radius: width / 2
                        antialiasing: true
                        color: Theme.primary
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: case_.jour > 0
                        textFormat: Text.PlainText
                        text: case_.jour
                        color: case_.courant ? Theme.surPrimary : Theme.texte
                        font.family: Theme.policeTexte
                        font.pixelSize: Math.max(8, Math.round(racine.cellule * 0.52))
                        renderType: Text.NativeRendering
                    }
                }
            }
        }
    }
}
