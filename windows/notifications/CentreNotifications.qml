import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.barre

// Centre de notifications et calendrier de Windows 11 (Win+N, ou clic sur l'horloge) : deux cartes empilées
// en bas à droite, entrée par la droite. Notifications groupées par appli, « Tout effacer », Ne pas déranger ;
// calendrier du mois repliable ; séance de concentration (Ne pas déranger pendant la durée choisie).
Scope {
    id: centre

    readonly property bool ouvert: Panneaux.ouvert === "notifications"
    property real progression: 0
    property bool calendrierReplie: false
    property int decalageMois: 0
    property int minutesConcentration: 30
    property double finConcentration: 0

    onOuvertChanged: {
        if (ouvert) {
            decalageMois = 0;
            fermeture.stop();
            ouverture.restart();
        } else {
            ouverture.stop();
            fermeture.restart();
        }
    }

    NumberAnimation {
        id: ouverture
        target: centre; property: "progression"; to: 1
        duration: Theme.dureeOuverture
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree
    }
    NumberAnimation {
        id: fermeture
        target: centre; property: "progression"; to: 0
        duration: Theme.dureeFermeture
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeSortie
    }

    // à la minute ; à la seconde seulement pendant le décompte d'une séance de concentration affichée
    SystemClock { id: horloge; precision: centre.ouvert && centre.enConcentration ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property string jourCourant: horloge.date.toDateString()   // ne change qu'à minuit

    // groupes par appli, la plus récente d'abord
    readonly property var groupes: {
        const parAppli = {};
        const ordre = [];
        const liste = [...Notifs.liste.values].reverse();
        for (const n of liste) {
            const cle = n.appName || "Notification";
            if (!parAppli[cle]) {
                parAppli[cle] = [];
                ordre.push(cle);
            }
            parAppli[cle].push(n);
        }
        return ordre.map(cle => ({ appli: cle, notifs: parAppli[cle] }));
    }

    // séance de concentration : Ne pas déranger jusqu'à la fin
    readonly property bool enConcentration: finConcentration > horloge.date.getTime()
    function demarrerConcentration() {
        if (enConcentration) {
            finConcentration = 0;
            Notifs.nePasDeranger = false;
        } else {
            finConcentration = Date.now() + minutesConcentration * 60000;
            Notifs.nePasDeranger = true;
        }
    }
    Timer {
        running: centre.finConcentration > 0
        interval: Math.max(1000, centre.finConcentration - Date.now())
        onTriggered: {
            centre.finConcentration = 0;
            Notifs.nePasDeranger = false;
        }
    }

    // grille du mois : 6 semaines commençant le lundi
    readonly property date moisAffiche: {
        const d = new Date(jourCourant);
        return new Date(d.getFullYear(), d.getMonth() + decalageMois, 1);
    }
    readonly property var jours: {
        const premier = moisAffiche;
        const decal = (premier.getDay() + 6) % 7;
        const debut = new Date(premier.getFullYear(), premier.getMonth(), 1 - decal);
        const auj = new Date(jourCourant);
        const liste = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(debut.getFullYear(), debut.getMonth(), debut.getDate() + i);
            liste.push({
                jour: d.getDate(),
                dansMois: d.getMonth() === premier.getMonth(),
                aujourdhui: d.toDateString() === auj.toDateString()
            });
        }
        return liste;
    }

    PanelWindow {
        visible: centre.ouvert
        anchors { top: true; left: true; right: true; bottom: true }
        margins.bottom: Theme.hauteurBarre
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "windows-capteur"
        MouseArea { anchors.fill: parent; onClicked: Panneaux.fermer() }
    }

    PanelWindow {
        id: fenetre

        visible: centre.ouvert || centre.progression > 0.001
        anchors { bottom: true; right: true }
        margins { bottom: Theme.hauteurBarre + 12; right: 12 }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 364
        implicitHeight: Math.min(colonne.implicitHeight, (screen?.height ?? 1000) - Theme.hauteurBarre - 24)
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "windows-notifications"
        WlrLayershell.keyboardFocus: centre.ouvert ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        BackgroundEffect.blurRegion: Region {
            Region { item: carteNotifs; radius: Theme.rayon }
            Region { item: carteCalendrier; radius: Theme.rayon }
        }

        Column {
            id: colonne
            width: parent.width
            anchors.bottom: parent.bottom
            spacing: 12
            x: (1 - centre.progression) * 380
            opacity: Math.min(1, centre.progression * 1.6)
            focus: centre.ouvert
            Keys.onEscapePressed: Panneaux.fermer()

            // ——— notifications ———
            Rectangle {
                id: carteNotifs
                width: parent.width
                readonly property real maxi: fenetre.screen ? fenetre.screen.height - Theme.hauteurBarre - 36 - carteCalendrier.height : 500
                height: Math.min(maxi, enTete.height + (centre.groupes.length ? listeNotifs.contentHeight + 12 : 96))
                radius: Theme.rayon
                color: Theme.acrylique
                border.color: Theme.bordure
                clip: true

                Item {
                    id: enTete
                    width: parent.width
                    height: 52
                    Text {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notifications"
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        BoutonTexte {
                            visible: centre.groupes.length > 0
                            texte: "Tout effacer"
                            onClic: Notifs.toutEffacer()
                        }
                        BoutonBarre {
                            largeur: 32
                            height: 32
                            enfonce: Notifs.nePasDeranger
                            onClic: Notifs.nePasDeranger = !Notifs.nePasDeranger
                            Glyphe {
                                anchors.centerIn: parent
                                code: Notifs.nePasDeranger ? "" : ""
                                repli: Notifs.nePasDeranger ? "notifications-disabled" : "notifications"
                                taille: 14
                                couleur: Notifs.nePasDeranger ? Theme.accentClair : Theme.texte
                            }
                        }
                    }
                }

                Text {
                    visible: centre.groupes.length === 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: enTete.height + 28
                    text: "Aucune nouvelle notification"
                    color: Theme.texteSecondaire
                    font.family: Theme.police
                    font.pixelSize: 14
                }

                ListView {
                    id: listeNotifs
                    x: 8
                    y: enTete.height
                    width: parent.width - 16
                    height: parent.height - y - 8
                    clip: true
                    spacing: 12
                    model: centre.groupes
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Column {
                        required property var modelData
                        width: listeNotifs.width
                        spacing: 4

                        Item {
                            width: parent.width
                            height: 28
                            Row {
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8
                                Image {
                                    width: 16; height: 16; sourceSize: Qt.size(32, 32)
                                    anchors.verticalCenter: parent.verticalCenter
                                    source: modelData.notifs[0].appIcon || modelData.notifs[0].desktopEntry
                                        ? Quickshell.iconPath(modelData.notifs[0].appIcon || modelData.notifs[0].desktopEntry, "dialog-information")
                                        : modelData.notifs[0].image || Quickshell.iconPath("dialog-information")
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.appli
                                    color: Theme.texte
                                    font.family: Theme.police
                                    font.pixelSize: 12
                                }
                            }
                        }
                        Repeater {
                            model: modelData.notifs
                            CarteNotif {
                                required property var modelData
                                notif: modelData
                                enTete: false
                                width: listeNotifs.width
                                color: Theme.carte
                                onActivee: Panneaux.fermer()
                            }
                        }
                    }
                }
            }

            // ——— calendrier ———
            Rectangle {
                id: carteCalendrier
                width: parent.width
                height: teteCal.height + (centre.calendrierReplie ? 0 : mois.height) + concentration.height
                radius: Theme.rayon
                color: Theme.acrylique
                border.color: Theme.bordure
                clip: true
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                Item {
                    id: teteCal
                    width: parent.width
                    height: 48
                    Text {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.locale("fr_FR").toString(horloge.date, "dddd d MMMM")
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    BoutonBarre {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        largeur: 32
                        height: 32
                        onClic: centre.calendrierReplie = !centre.calendrierReplie
                        Glyphe { anchors.centerIn: parent; code: centre.calendrierReplie ? "" : ""; repli: "go-down"; taille: 12 }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.bordure; visible: !centre.calendrierReplie }
                }

                Item {
                    id: mois
                    y: teteCal.height
                    width: parent.width
                    height: 56 + 28 + 6 * 44 + 8
                    opacity: centre.calendrierReplie ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    Text {
                        x: 16; y: 18
                        text: Qt.locale("fr_FR").toString(centre.moisAffiche, "MMMM yyyy")
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        y: 10
                        spacing: 2
                        BoutonBarre {
                            largeur: 32; height: 32
                            onClic: centre.decalageMois--
                            Glyphe { anchors.centerIn: parent; code: ""; repli: "go-up"; taille: 12 }
                        }
                        BoutonBarre {
                            largeur: 32; height: 32
                            onClic: centre.decalageMois++
                            Glyphe { anchors.centerIn: parent; code: ""; repli: "go-down"; taille: 12 }
                        }
                    }

                    Row {
                        id: semaine
                        x: 14; y: 56
                        Repeater {
                            model: ["lu", "ma", "me", "je", "ve", "sa", "di"]
                            Text {
                                required property string modelData
                                width: 48
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                color: Theme.texte
                                font.family: Theme.police
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    Grid {
                        x: 14
                        y: semaine.y + 28
                        columns: 7
                        // la molette change de mois, comme sous Windows
                        MouseArea {
                            parent: mois
                            anchors.fill: parent
                            acceptedButtons: Qt.NoButton
                            onWheel: e => centre.decalageMois += e.angleDelta.y > 0 ? -1 : 1
                        }
                        Repeater {
                            model: centre.jours
                            Item {
                                required property var modelData
                                width: 48
                                height: 44
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 40; height: 40; radius: 20
                                    color: modelData.aujourdhui ? Theme.accentClair : zoneJour.containsMouse ? Theme.survol : "transparent"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.jour
                                    color: modelData.aujourdhui ? "#e6000000" : modelData.dansMois ? Theme.texte : Theme.texteTertiaire
                                    font.family: Theme.police
                                    font.pixelSize: 14
                                }
                                MouseArea { id: zoneJour; anchors.fill: parent; hoverEnabled: true }
                            }
                        }
                    }
                }

                // séance de concentration
                Item {
                    id: concentration
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 56
                    Rectangle { width: parent.width; height: 1; color: Theme.bordure }

                    Row {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        visible: !centre.enConcentration
                        BoutonBarre {
                            largeur: 32; height: 32
                            onClic: centre.minutesConcentration = Math.max(5, centre.minutesConcentration - (centre.minutesConcentration > 60 ? 15 : 5))
                            Glyphe { anchors.centerIn: parent; code: ""; repli: "list-remove"; taille: 12 }
                        }
                        Text {
                            width: 64
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignHCenter
                            text: centre.minutesConcentration + " min"
                            color: Theme.texte
                            font.family: Theme.police
                            font.pixelSize: 14
                        }
                        BoutonBarre {
                            largeur: 32; height: 32
                            onClic: centre.minutesConcentration = Math.min(240, centre.minutesConcentration + (centre.minutesConcentration >= 60 ? 15 : 5))
                            Glyphe { anchors.centerIn: parent; code: ""; repli: "list-add"; taille: 12 }
                        }
                    }
                    Text {
                        visible: centre.enConcentration
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            const s = Math.max(0, Math.round((centre.finConcentration - horloge.date.getTime()) / 1000));
                            return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") + " restantes";
                        }
                        color: Theme.texte
                        font.family: Theme.police
                        font.pixelSize: 14
                    }
                    BoutonTexte {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        glyphe: centre.enConcentration ? "" : ""
                        texte: centre.enConcentration ? "Arrêter la séance" : "Concentration"
                        onClic: centre.demarrerConcentration()
                    }
                }
            }
        }
    }

    // bouton à texte WinUI (fond de carte, bordure fine)
    component BoutonTexte: Rectangle {
        id: bt
        property string texte: ""
        property string glyphe: ""
        signal clic
        width: rangee.implicitWidth + 24
        height: 32
        radius: Theme.rayonPetit
        color: zoneBt.pressed ? Theme.appui : zoneBt.containsMouse ? Theme.carteSurvol : Theme.carte
        border.color: Theme.bordure
        Row {
            id: rangee
            anchors.centerIn: parent
            spacing: 8
            Text {
                visible: bt.glyphe !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: bt.glyphe
                font.family: Theme.icones
                font.pixelSize: 12
                color: Theme.texte
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: bt.texte
                font.family: Theme.police
                font.pixelSize: 14
                color: Theme.texte
            }
        }
        MouseArea { id: zoneBt; anchors.fill: parent; hoverEnabled: true; onClicked: bt.clic() }
    }
}
