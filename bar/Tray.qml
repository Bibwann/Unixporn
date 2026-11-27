import QtQuick
import Quickshell.Services.SystemTray

Column {
    spacing: 2

    Repeater {
        model: SystemTray.items

        IconeTray {
            required property SystemTrayItem modelData
            item: modelData
        }
    }
}
