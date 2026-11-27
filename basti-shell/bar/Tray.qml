import QtQuick
import Quickshell.Services.SystemTray
import qs.services

Row {
    id: racine

    property var menu
    spacing: Parametres.valeur("barre.espacementIcones")

    Repeater {
        model: SystemTray.items

        IconeTray {
            required property SystemTrayItem modelData
            item: modelData
            menu: racine.menu
        }
    }
}
