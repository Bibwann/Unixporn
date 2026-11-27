import QtQuick
import qs.services

Column {
    spacing: 2

    Repeater {
        model: Kwin.fenetresDuBureau

        Tache {
            required property var modelData
            fenetre: modelData
        }
    }
}
