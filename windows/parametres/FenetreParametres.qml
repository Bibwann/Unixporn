import QtQuick
import Quickshell
import qs.services

// Application Paramètres de Windows 11, ouverte sur Personnalisation > Barre des tâches (clic droit sur la barre).
// Les autres rubriques du volet gauche ouvrent la page des Paramètres système de KDE qui tient le même rôle.
FloatingWindow {
    id: fenetre

    visible: Panneaux.parametres
    title: "Paramètres"
    implicitWidth: 1100
    implicitHeight: 760
    minimumSize: Qt.size(680, 500)
    color: "#202020"
    onVisibleChanged: if (!visible) Panneaux.parametres = false

    readonly property var rubriques: [
        { glyphe: "", texte: "Accueil", module: "" },
        { glyphe: "", texte: "Système", module: "kcm_about-distro" },
        { glyphe: "", texte: "Bluetooth et appareils", module: "kcm_bluetooth" },
        { glyphe: "", texte: "Réseau et Internet", module: "kcm_networkmanagement" },
        { glyphe: "", texte: "Personnalisation", module: null },
        { glyphe: "", texte: "Applications", module: "kcm_componentchooser" },
        { glyphe: "", texte: "Comptes", module: "kcm_users" },
        { glyphe: "", texte: "Heure et langue", module: "kcm_clock" },
        { glyphe: "", texte: "Jeux", module: "kcm_gamecontroller" },
        { glyphe: "", texte: "Accessibilité", module: "kcm_access" },
        { glyphe: "", texte: "Confidentialité et sécurité", module: "kcm_screenlocker" },
        { glyphe: "", texte: "Windows Update", module: "mises-a-jour" }
    ]

    function ouvrirKde(module) {
        if (module === "mises-a-jour")
            Applis.executer(["plasma-discover", "--mode", "update"]);
        else
            Applis.executer(module ? ["systemsettings", module] : ["systemsettings"]);
    }

    Item {
        id: couche
        anchors.fill: parent

        // ——— volet gauche ———
        Item {
            id: volet
            width: 300
            height: parent.height

            Row {
                x: 16; y: 16
                spacing: 12
                Rectangle {
                    width: 64; height: 64; radius: 32
                    color: "#3a3a3a"
                    Text { anchors.centerIn: parent; text: ""; font.family: Theme.icones; font.pixelSize: 28; color: Theme.texteSecondaire }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: Quickshell.env("USER"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Text { text: "Compte local"; color: Theme.texteSecondaire; font.family: Theme.police; font.pixelSize: 12 }
                }
            }

            Rectangle {
                x: 16; y: 100
                width: parent.width - 32
                height: 32
                radius: Theme.rayonPetit
                color: "#0fffffff"
                border.color: "#12ffffff"
                Rectangle { anchors.bottom: parent.bottom; x: 1; width: parent.width - 2; height: 1; color: "#8bffffff" }
                Text {
                    x: 11
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Rechercher un paramètre"
                    color: Theme.texteSecondaire
                    font.family: Theme.police
                    font.pixelSize: 14
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: ""
                    font.family: Theme.icones
                    font.pixelSize: 12
                    color: Theme.texteSecondaire
                }
            }

            Column {
                x: 12; y: 148
                width: parent.width - 24
                spacing: 4
                Repeater {
                    model: fenetre.rubriques
                    Rectangle {
                        required property var modelData
                        readonly property bool choisie: modelData.module === null
                        width: parent.width
                        height: 36
                        radius: Theme.rayonPetit
                        color: zoneR.pressed ? Theme.appui : (choisie || zoneR.containsMouse) ? "#0fffffff" : "transparent"
                        Rectangle {
                            visible: parent.choisie
                            width: 3; height: 16; radius: 1.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.accentClair
                        }
                        Text {
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.glyphe
                            font.family: Theme.icones
                            font.pixelSize: 16
                            color: Theme.texte
                        }
                        Text {
                            x: 48
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.texte
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 14
                        }
                        MouseArea {
                            id: zoneR
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: if (!parent.choisie) fenetre.ouvrirKde(modelData.module)
                        }
                    }
                }
            }
        }

        // ——— page : Personnalisation > Barre des tâches ———
        Flickable {
            id: page
            x: volet.width
            width: parent.width - x
            height: parent.height
            contentHeight: contenu.implicitHeight + 40
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: contenu
                x: 40
                y: 20
                width: Math.min(1000, page.width - 80)
                spacing: 4

                Row {
                    height: 64
                    spacing: 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Personnalisation"
                        color: Theme.texteSecondaire
                        font.family: Theme.policeAffichage
                        font.pixelSize: 28
                        font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: 2
                        text: ""
                        font.family: Theme.icones
                        font.pixelSize: 16
                        color: Theme.texteSecondaire
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Barre des tâches"
                        color: Theme.texte
                        font.family: Theme.policeAffichage
                        font.pixelSize: 28
                        font.weight: Font.DemiBold
                    }
                }

                Item { width: 1; height: 8 }

                Section {
                    glyphe: ""
                    titre: "Éléments de la barre des tâches"
                    description: "Afficher ou masquer les boutons qui apparaissent dans la barre des tâches"

                    Ligne {
                        glyphe: ""
                        titre: "Rechercher"
                        ListeDeroulante {
                            couche: couche
                            anchors.verticalCenter: parent.verticalCenter
                            choix: [
                                { valeur: "masquer", texte: "Masquer" },
                                { valeur: "icone", texte: "Icône de recherche uniquement" },
                                { valeur: "etiquette", texte: "Icône et étiquette de recherche" },
                                { valeur: "zone", texte: "Zone de recherche" }
                            ]
                            valeur: Reglages.barre("recherche")
                            onChoisi: v => Reglages.ecrire("recherche", v)
                        }
                    }
                    Ligne {
                        glyphe: ""
                        titre: "Vue des tâches"
                        Interrupteur {
                            anchors.verticalCenter: parent.verticalCenter
                            actif: Reglages.barre("vueTaches") === "oui"
                            onBasculer: Reglages.ecrire("vueTaches", actif ? "non" : "oui")
                        }
                    }
                }

                Item { width: 1; height: 4 }

                Section {
                    glyphe: ""
                    titre: "Comportements de la barre des tâches"
                    description: "Alignement de la barre des tâches, masquage automatique, heure et date"

                    Ligne {
                        titre: "Alignement de la barre des tâches"
                        ListeDeroulante {
                            couche: couche
                            anchors.verticalCenter: parent.verticalCenter
                            choix: [{ valeur: "centre", texte: "Centre" }, { valeur: "gauche", texte: "Gauche" }]
                            valeur: Reglages.barre("alignement")
                            onChoisi: v => Reglages.ecrire("alignement", v)
                        }
                    }
                    Coche {
                        texte: "Masquer automatiquement la barre des tâches"
                        cle: "masquerAuto"
                    }
                    Coche {
                        texte: "Masquer l’heure et la date dans la barre d’état système"
                        cle: "masquerHorloge"
                    }
                    Coche {
                        texte: "Sélectionner le coin le plus éloigné de la barre des tâches pour afficher le bureau"
                        cle: "coinBureau"
                    }
                }
            }
        }
    }

    // carte repliable de Paramètres (expander WinUI) : en-tête 68 px, contenu en lignes séparées
    component Section: Column {
        id: s
        property string glyphe: ""
        property string titre: ""
        property string description: ""
        property bool deplie: true
        default property alias lignes: corps.data
        width: parent.width
        spacing: 1

        Rectangle {
            width: parent.width
            height: 68
            radius: Theme.rayonPetit
            color: zoneS.containsMouse ? "#0dffffff" : "#08ffffff"
            border.color: "#19000000"
            Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: s.glyphe; font.family: Theme.icones; font.pixelSize: 20; color: Theme.texte }
            Column {
                x: 60
                anchors.verticalCenter: parent.verticalCenter
                Text { text: s.titre; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                Text { text: s.description; color: Theme.texteSecondaire; font.family: Theme.police; font.pixelSize: 12 }
            }
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: 32; height: 32; radius: Theme.rayonPetit
                color: zoneS.containsMouse ? "#0fffffff" : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: s.deplie ? "" : ""
                    font.family: Theme.icones
                    font.pixelSize: 12
                    color: Theme.texte
                }
            }
            MouseArea { id: zoneS; anchors.fill: parent; hoverEnabled: true; onClicked: s.deplie = !s.deplie }
        }
        Column {
            id: corps
            visible: s.deplie
            width: parent.width
            spacing: 1
        }
    }

    component Ligne: Rectangle {
        id: li
        property string glyphe: ""
        property string titre: ""
        default property alias controle: zoneControle.data
        width: parent.width
        height: 56
        color: "#08ffffff"
        Text { visible: li.glyphe !== ""; x: 20; anchors.verticalCenter: parent.verticalCenter; text: li.glyphe; font.family: Theme.icones; font.pixelSize: 16; color: Theme.texte }
        Text { x: 60; anchors.verticalCenter: parent.verticalCenter; text: li.titre; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
        Row {
            id: zoneControle
            anchors.right: parent.right
            anchors.rightMargin: 20
            height: parent.height
        }
    }

    component Coche: Rectangle {
        id: co
        property string texte: ""
        property string cle: ""
        width: parent.width
        height: 48
        color: "#08ffffff"
        CaseACocher {
            x: 60
            width: parent.width - 80
            anchors.verticalCenter: parent.verticalCenter
            texte: co.texte
            coche: Reglages.barre(co.cle) === "oui"
            onBasculer: Reglages.ecrire(co.cle, coche ? "non" : "oui")
        }
    }
}
