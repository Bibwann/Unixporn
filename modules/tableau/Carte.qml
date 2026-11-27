import QtQuick
import qs.services

Rectangle {
    default property alias contenu: interieur.data
    property int marge: Theme.espaceGrand

    implicitHeight: interieur.childrenRect.height + 2 * marge
    radius: Theme.rayonMoyen
    color: Theme.surfaceContainer

    Item {
        id: interieur
        x: parent.marge
        y: parent.marge
        width: parent.width - 2 * parent.marge
        height: childrenRect.height
    }
}
