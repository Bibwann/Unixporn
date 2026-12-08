import QtQuick

// Icône prise dans les fichiers de Breeze et hicolor, pas dans le thème actif : l'aperçu montre les icônes du style.
// Les chemins sont trouvés une fois par ChercheurIcones (carte nom → fichier).
Image {
    property string nom: ""
    property var chemins: ({})

    source: chemins[nom] ? "file://" + chemins[nom] : ""
    sourceSize: Qt.size(width * 2, height * 2)
}
