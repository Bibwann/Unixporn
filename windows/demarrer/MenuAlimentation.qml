import QtQuick
import Quickshell
import qs.services
import qs.barre

// Menu du bouton d'alimentation : Verrouiller, Mettre en veille, Arrêter, Redémarrer.
Rectangle {
    id: m

    signal choisi

    width: 200
    height: colonne.implicitHeight + 8
    radius: Theme.rayon
    color: "#f22c2c2c"
    border.color: Theme.bordure

    Column {
        id: colonne
        x: 4; y: 4
        width: parent.width - 8
        Repeater {
            model: [
                { texte: "Verrouiller", code: "", repli: "system-lock-screen", cmd: ["loginctl", "lock-session"] },
                { texte: "Mettre en veille", code: "", repli: "system-suspend", cmd: ["systemctl", "suspend"] },
                { texte: "Arrêter", code: "", repli: "system-shutdown", cmd: ["systemctl", "poweroff"] },
                { texte: "Redémarrer", code: "", repli: "system-reboot", cmd: ["systemctl", "reboot"] }
            ]
            Rectangle {
                required property var modelData
                width: parent.width; height: 36
                radius: Theme.rayonPetit
                color: zone.containsMouse ? Theme.survol : "transparent"
                Row {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    Glyphe { code: modelData.code; repli: modelData.repli; taille: 14; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: modelData.texte; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    id: zone
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        m.choisi();
                        Quickshell.execDetached(modelData.cmd);
                    }
                }
            }
        }
    }
}
