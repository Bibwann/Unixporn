import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Bulles de notification : le PanelWindow n'existe que pendant qu'au moins une bulle est affichée (LazyLoader).
Scope {
    id: racine

    property bool occupee: false

    Timer {
        id: retombee
        interval: Theme.dureeNormale + 100
        onTriggered: racine.occupee = modele.count > 0
    }

    ListModel {
        id: modele
        onCountChanged: {
            if (count > 0) {
                racine.occupee = true;
                retombee.stop();
            } else {
                retombee.restart();
            }
        }
    }

    function retirer(id) {
        for (let i = 0; i < modele.count; i++) {
            if (modele.get(i).nid === id) {
                modele.remove(i);
                return;
            }
        }
    }

    function rangDe(i, total) {
        const nom = Notifs.trouver(modele.get(i)?.nid)?.appName ?? "";
        let rang = 0;
        for (let j = i - 1; j >= 0 && nom !== ""; j--) {
            if ((Notifs.trouver(modele.get(j).nid)?.appName ?? "") !== nom)
                break;
            rang++;
        }
        return rang;
    }

    Connections {
        target: Notifs
        function onRecue(notif) {
            racine.retirer(notif.id);
            modele.insert(0, { "nid": notif.id });
        }
    }

    Connections {
        target: Notifs.liste
        function onValuesChanged() {
            for (let i = modele.count - 1; i >= 0; i--) {
                if (Notifs.trouver(modele.get(i).nid) === null)
                    modele.remove(i);
            }
        }
    }

    LazyLoader {
        active: racine.occupee

        PanelWindow {
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "notification"
            exclusionMode: ExclusionMode.Ignore
            anchors {
                top: true
                right: Parametres.valeur("notifications.position") === "droite"
            }
            margins {
                top: Theme.hauteurBarre + Theme.espaceMoyen
                right: Parametres.valeur("notifications.position") === "droite" ? Theme.espaceGrand : 0
            }
            implicitWidth: 380
            implicitHeight: Math.max(1, vue.contentHeight)
            visible: true
            color: "transparent"
            mask: Region { item: zoneBulles }

            Item {
                id: zoneBulles
                width: parent.width
                height: vue.contentHeight

                ListView {
                    id: vue
                    width: parent.width
                    height: 1200
                    interactive: false
                    model: modele
                    spacing: 0

                    add: Transition {
                        ParallelAnimation {
                            NumberAnimation {
                                property: "x"
                                from: 400
                                to: 0
                                duration: Theme.dureeNormale
                                easing.type: Theme.courbeEmphase.type
                                easing.bezierCurve: Theme.courbeEmphase.bezierCurve
                            }
                            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.dureeNormale; easing.type: Theme.courbeDouce }
                            NumberAnimation {
                                property: "scale"
                                from: Theme.niveauAnim >= 2 ? 0.88 : 1
                                to: 1
                                duration: Theme.dureeNormale * 1.3
                                easing.type: Theme.courbe
                                easing.overshoot: Theme.rebond
                            }
                        }
                    }
                    remove: Transition {
                        ParallelAnimation {
                            NumberAnimation { property: "x"; to: 400; duration: Theme.dureeNormale; easing.type: Easing.InCubic }
                            NumberAnimation { property: "opacity"; to: 0; duration: Theme.dureeNormale }
                        }
                    }
                    displaced: Transition {
                        NumberAnimation {
                            properties: "x,y"
                            duration: Theme.dureeNormale
                            easing.type: Theme.courbeEmphase.type
                            easing.bezierCurve: Theme.courbeEmphase.bezierCurve
                        }
                    }

                    delegate: Bulle {
                        required property int index

                        notif: Notifs.trouver(nid)
                        rang: racine.rangDe(index, modele.count)
                        premiere: index === 0
                        onFermer: racine.retirer(nid)
                    }
                }
            }
        }
    }
}
