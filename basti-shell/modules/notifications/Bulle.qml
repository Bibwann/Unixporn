import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

Item {
    id: racine

    required property int nid
    required property var notif
    property int rang: 0
    property bool premiere: true
    readonly property var actions: notif?.actions ?? []
    signal fermer

    readonly property bool critique: notif?.urgency === 2
    readonly property bool groupee: rang > 0

    function chemin(i) {
        if (!i || i === "")
            return "";
        if (i.startsWith("/") || i.startsWith("file:") || i.startsWith("image:") || i.startsWith("data:"))
            return i;
        return Quickshell.iconPath(i, true);
    }

    readonly property string image: chemin(notif?.image ?? "")
    readonly property string iconeAppli: chemin(notif?.appIcon ?? "")
    readonly property string grandeIcone: image !== "" ? image : iconeAppli

    // temps d'affichage : celui demandé par l'appli (en millisecondes) sinon le réglage ; plafonné, la barre
    // de temps restant redessine l'écran tant qu'elle court
    readonly property int duree: Math.min(30000, (notif?.expireTimeout ?? 0) > 0 ? notif.expireTimeout : Parametres.valeur("notifications.duree") * 1000)

    width: ListView.view ? ListView.view.width : 380
    height: carte.y + carte.height
    transformOrigin: Item.Right
    // niveau 3 : les bulles d'une même appli s'empilent en éventail
    rotation: Theme.niveauAnim >= 3 ? -Math.min(rang, 3) * 1.1 : 0
    scale: Theme.niveauAnim >= 3 ? 1 - Math.min(rang, 3) * 0.025 : 1

    Behavior on rotation {
        NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
    }

    Rectangle {
        id: carte

        y: racine.premiere ? 0 : (racine.groupee ? 3 : Theme.espaceMoyen)
        width: racine.width
        height: contenu.implicitHeight + 2 * Theme.espaceGrand
        radius: Theme.rayonMoyen
        color: Theme.surfaceContainer
        border.width: racine.critique ? Math.max(2, Theme.epaisseurBordure) : Theme.epaisseurBordure
        border.color: racine.critique ? Theme.error : Theme.couleurBordure

        x: 0
        opacity: 1 - Math.min(1, Math.max(0, x) / width)

        Behavior on y {
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }
        Behavior on x {
            enabled: !glisse.drag.active
            NumberAnimation { duration: Theme.dureeNormale; easing.type: Theme.courbe; easing.overshoot: Theme.rebond }
        }

        HoverHandler { id: survolCarte }

        // glisser vers la droite ferme la bulle, relâcher trop tôt la ramène en ressort
        NumberAnimation {
            id: envol

            target: carte
            property: "x"
            to: racine.width + 20
            duration: Theme.dureeRapide
            easing.type: Easing.InCubic
            onFinished: {
                racine.notif?.dismiss();
                racine.fermer();
            }
        }

        MouseArea {
            id: glisse

            property bool aGlisse: false

            anchors.fill: parent
            hoverEnabled: true
            drag.target: carte
            drag.axis: Drag.XAxis
            drag.minimumX: -12
            drag.maximumX: racine.width
            cursorShape: Qt.PointingHandCursor
            onPressed: aGlisse = false
            onPositionChanged: {
                if (drag.active && Math.abs(carte.x) > 6)
                    aGlisse = true;
            }
            onReleased: {
                if (carte.x > carte.width * 0.3)
                    envol.start();
                else
                    carte.x = 0;
            }
            onClicked: {
                if (aGlisse)
                    return;
                for (const a of racine.actions) {
                    if (a.identifier === "default") {
                        a.invoke();
                        break;
                    }
                }
                racine.fermer();
            }
        }

        // temps restant : se vide, se fige au survol ou pendant le glissement ; les critiques restent
        property real reste: 1

        NumberAnimation {
            id: decompte

            target: carte
            property: "reste"
            from: 1
            to: 0
            duration: racine.duree
            running: !racine.critique && racine.notif !== null
            paused: survolCarte.hovered || glisse.drag.active
            onFinished: racine.fermer()
        }

        // fermer pour de bon ; la bulle qui s'efface seule laisse la notification dans le centre
        Rectangle {
            z: 2
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 6
            width: 24
            height: 24
            radius: 12
            color: croix.containsMouse ? Theme.surfaceContainerHighest : "transparent"

            Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: "close"
                color: croix.containsMouse ? Theme.error : Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(16)
            }

            MouseArea {
                id: croix
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    racine.notif?.dismiss();
                    racine.fermer();
                }
            }
        }

        ColumnLayout {
            id: contenu

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Theme.espaceGrand
                rightMargin: Theme.espaceGrand + 20      // la croix
            }
            spacing: Theme.espaceMoyen

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.espaceMoyen

                Image {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    Layout.alignment: Qt.AlignTop
                    visible: racine.grandeIcone !== ""
                    source: racine.grandeIcone
                    sourceSize: Qt.size(80, 80)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        visible: !racine.groupee && (racine.notif?.appName ?? "") !== ""

                        Image {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            visible: racine.image !== "" && racine.iconeAppli !== ""
                            source: racine.image !== "" ? racine.iconeAppli : ""
                            sourceSize: Qt.size(28, 28)
                            asynchronous: true
                        }

                        Text {
                            Layout.fillWidth: true
                            text: racine.notif?.appName ?? ""
                            textFormat: Text.PlainText
                            color: Theme.texteSecondaire
                            font.family: Theme.policeTexte
                            renderType: Text.NativeRendering
                            font.pixelSize: Theme.px(11)
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: racine.notif?.summary ?? ""
                        textFormat: Text.PlainText
                        color: Theme.texte
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: Theme.px(14)
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: Parametres.valeur("notifications.apercu") ? Notifs.texteSur(racine.notif?.body ?? "") : ""
                        textFormat: Text.StyledText
                        color: Theme.texteSecondaire
                        font.family: Theme.policeTexte
                        renderType: Text.NativeRendering
                        font.pixelSize: Theme.px(13)
                        wrapMode: Text.WordWrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }

                    // barre de progression si fournie par l'appli (hints.value 0..100)
                    Rectangle {
                        readonly property var val: racine.notif?.hints?.value
                        visible: val !== undefined && val !== null && Number.isFinite(Number(val))
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        implicitHeight: 5
                        radius: 2.5
                        color: Theme.surfaceContainerHighest

                        Rectangle {
                            height: parent.height
                            width: parent.width * Math.max(0, Math.min(1, Number(parent.val || 0) / 100))
                            radius: 2.5
                            color: Theme.primary
                        }
                    }

                    // copie rapide si un code 2FA / OTP est détecté
                    Rectangle {
                        readonly property string codeOtp: Notifs.extraireCode2FA(racine.notif?.summary, racine.notif?.body)
                        property bool copie: false
                        visible: codeOtp !== ""
                        Layout.topMargin: 4
                        implicitWidth: rowOtp.implicitWidth + 18
                        implicitHeight: 28
                        radius: height / 2
                        color: maOtp.containsMouse ? Theme.primary : Theme.primaryContainer

                        Row {
                            id: rowOtp
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                textFormat: Text.PlainText
                                text: parent.parent.copie ? "check" : "content_copy"
                                color: maOtp.containsMouse ? Theme.surPrimary : Theme.surPrimaryContainer
                                font.family: Theme.policeIcones
                                font.pixelSize: Theme.px(15)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                textFormat: Text.PlainText
                                text: parent.parent.copie ? "Copié !" : ("Copier " + parent.parent.codeOtp)
                                color: maOtp.containsMouse ? Theme.surPrimary : Theme.surPrimaryContainer
                                font.family: Theme.policeTexte
                                font.pixelSize: Theme.px(12)
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: maOtp
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                // le code passe par l'environnement (lisible par le seul propriétaire), pas par argv que tout le monde lit
                                Quickshell.execDetached({
                                    "command": ["sh", "-c", "printf %s \"$BASTI_OTP\" | exec wl-copy --sensitive -n"],
                                    "environment": { "BASTI_OTP": parent.codeOtp }
                                });
                                parent.copie = true;
                            }
                        }
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: Theme.espaceMoyen
                visible: actions.count > 0

                Repeater {
                    id: actions

                    model: racine.actions.filter(a => a.identifier !== "default")

                    Rectangle {
                        id: bouton

                        required property var modelData

                        width: etiquette.implicitWidth + 2 * Theme.espaceGrand
                        height: 32
                        radius: zone.containsMouse ? Theme.rayonMoyen : height / 2
                        color: zone.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh
                        scale: zone.pressed ? 0.94 : 1

                        Behavior on color {
                            ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                        }
                        Behavior on radius {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
                        }
                        Behavior on scale {
                            NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe }
                        }

                        Text {
                            id: etiquette

                            anchors.centerIn: parent
                            text: bouton.modelData.text
                            textFormat: Text.PlainText
                            color: zone.containsMouse ? Theme.surPrimaryContainer : Theme.texte
                            font.family: Theme.policeTexte
                            renderType: Text.NativeRendering
                            font.pixelSize: Theme.px(13)

                            Behavior on color {
                                ColorAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
                            }
                        }

                        MouseArea {
                            id: zone

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                // invoke() peut détruire ce bouton : garder la bulle avant.
                                const bulle = racine;
                                bouton.modelData.invoke();
                                bulle?.fermer();
                            }
                        }
                    }
                }
            }
        }

        // bouton de fermeture explicite (essentiel pour les notifications critiques sans décompte)
        Rectangle {
            visible: racine.critique || survolCarte.hovered
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 8
            anchors.rightMargin: 8
            width: 24
            height: 24
            radius: 12
            color: maFermer.containsMouse ? Theme.surfaceContainerHighest : Qt.alpha(Theme.surfaceContainerHigh, 0.85)
            z: 2

            Text {
                anchors.centerIn: parent
                text: "close"
                color: maFermer.containsMouse ? Theme.texte : Theme.texteSecondaire
                font.family: Theme.policeIcones
                font.pixelSize: Theme.px(15)
            }

            MouseArea {
                id: maFermer
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    racine.notif?.dismiss();
                    racine.fermer();
                }
            }
        }

        // barre de temps restant
        Rectangle {
            anchors {
                left: parent.left
                bottom: parent.bottom
                leftMargin: Theme.espaceGrand
                bottomMargin: 6
            }
            width: (parent.width - 2 * Theme.espaceGrand) * carte.reste
            height: 3
            radius: 1.5
            visible: !racine.critique
            color: Theme.primary
            opacity: survolCarte.hovered ? 0.35 : 0.7

            Behavior on opacity {
                NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbeDouce }
            }
        }
    }
}
