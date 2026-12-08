import QtQuick

// Style sans aperçu dessiné : fond neutre et nom du style.
Rectangle {
    property bool anime: false
    property string fond: ""
    property var reglages: ({})
    color: "#202326"
    Text { anchors.centerIn: parent; text: "Pas d'aperçu"; color: "#80ffffff"; font.pixelSize: 40 }
}
