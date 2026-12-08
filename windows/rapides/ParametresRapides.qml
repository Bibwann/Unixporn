import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs.services

// Paramètres rapides de Windows 11 (Win+A, ou la zone réseau / son / batterie) : tuiles, luminosité, volume,
// pied avec la batterie, « Modifier » et « Tous les paramètres ». Wi-Fi, Bluetooth et la sortie son
// ont leur page détaillée, qui remplace la grille dans le même panneau.
Scope {
    id: rapides

    readonly property bool ouvert: Panneaux.ouvert === "rapides"
    property real progression: 0
    property string page: ""        // "" | wifi | bluetooth | son

    onOuvertChanged: {
        if (ouvert) {
            page = "";
            Systeme.relire();
            fermeture.stop();
            ouverture.restart();
        } else {
            page = "";      // coupe aussi la recherche de réseaux Wi-Fi
            ouverture.stop();
            fermeture.restart();
        }
    }
    onPageChanged: if (Systeme.appareilWifi) Systeme.appareilWifi.scannerEnabled = page === "wifi"

    NumberAnimation {
        id: ouverture
        target: rapides; property: "progression"; to: 1
        duration: Theme.dureeOuverture
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeEntree
    }
    NumberAnimation {
        id: fermeture
        target: rapides; property: "progression"; to: 0
        duration: Theme.dureeFermeture
        easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.courbeSortie
    }

    // qs ipc call rapides page wifi : ouvre une page détaillée (tests)
    IpcHandler {
        target: "rapides"
        function page(nom: string): void {
            Panneaux.ouvert = "rapides";
            rapides.page = nom;
        }
    }

    readonly property var sorties: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)

    PanelWindow {
        visible: rapides.ouvert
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

        visible: rapides.ouvert || rapides.progression > 0.001
        anchors { bottom: true; right: true }
        margins { bottom: Theme.hauteurBarre + 12; right: 12 }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 360
        implicitHeight: cadre.height
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "windows-rapides"
        WlrLayershell.keyboardFocus: rapides.ouvert ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        BackgroundEffect.blurRegion: Region { item: cadre; radius: Theme.rayon }

        Rectangle {
            id: cadre
            width: parent.width
            height: rapides.page === "" ? principal.height + pied.height : 420
            y: (1 - rapides.progression) * 60
            opacity: Math.min(1, rapides.progression * 1.6)
            radius: Theme.rayon
            color: Theme.acrylique
            border.color: Theme.bordure
            clip: true
            focus: rapides.ouvert
            Keys.onEscapePressed: rapides.page !== "" ? rapides.page = "" : Panneaux.fermer()
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            // ——— page principale ———
            Column {
                id: principal
                width: parent.width
                topPadding: 24
                bottomPadding: 16
                spacing: 12
                visible: rapides.page === ""
                opacity: visible ? 1 : 0

                Grid {
                    x: 24
                    columns: 3
                    columnSpacing: 12
                    rowSpacing: 12

                    TuileRapide {
                        glyphe: ""
                        nom: Systeme.reseau || "Wi-Fi"
                        actif: Systeme.wifi
                        chevron: true
                        onBasculer: Systeme.basculerWifi()
                        onDetailler: rapides.page = "wifi"
                    }
                    TuileRapide {
                        glyphe: ""
                        nom: Systeme.appareilBt || "Bluetooth"
                        actif: Systeme.bluetooth
                        chevron: true
                        onBasculer: Systeme.basculerBluetooth()
                        onDetailler: rapides.page = "bluetooth"
                    }
                    TuileRapide {
                        glyphe: ""
                        nom: "Mode Avion"
                        actif: Systeme.avion
                        onBasculer: Systeme.basculerAvion()
                    }
                    TuileRapide {
                        glyphe: ""
                        nom: "Économiseur d’énergie"
                        actif: Systeme.economie
                        onBasculer: Systeme.basculerEconomie()
                    }
                    TuileRapide {
                        glyphe: ""
                        nom: "Éclairage nocturne"
                        actif: Systeme.nuit
                        onBasculer: Systeme.basculerNuit()
                    }
                    TuileRapide {
                        glyphe: ""
                        nom: "Accessibilité"
                        chevron: true
                        onBasculer: { Systeme.ouvrirParametres("kcm_access"); Panneaux.fermer(); }
                        onDetailler: { Systeme.ouvrirParametres("kcm_access"); Panneaux.fermer(); }
                    }
                }

                // luminosité (écran de portable seulement)
                Row {
                    visible: Systeme.aLuminosite
                    x: 20
                    height: 40
                    spacing: 6
                    Bouton { glyphe: ""; anchors.verticalCenter: parent.verticalCenter }
                    CurseurFluent {
                        width: 274
                        anchors.verticalCenter: parent.verticalCenter
                        valeur: Systeme.luminosite
                        onDeplace: v => Systeme.regleLuminosite(v)
                    }
                }
                Row {
                    x: 20
                    height: 40
                    spacing: 6
                    Bouton {
                        glyphe: Systeme.glypheSon
                        anchors.verticalCenter: parent.verticalCenter
                        onClic: Systeme.basculerMuet()
                    }
                    CurseurFluent {
                        width: 236
                        anchors.verticalCenter: parent.verticalCenter
                        valeur: Systeme.volume
                        onDeplace: v => Systeme.regleVolume(v)
                    }
                    Bouton {
                        glyphe: ""
                        anchors.verticalCenter: parent.verticalCenter
                        onClic: rapides.page = "son"
                    }
                }
            }

            // ——— pied : batterie, Modifier, Tous les paramètres ———
            Rectangle {
                id: pied
                visible: rapides.page === ""
                anchors.bottom: parent.bottom
                width: parent.width
                height: 48
                color: "transparent"
                clip: true
                // fond plus sombre, coins arrondis en bas seulement
                Rectangle { y: -Theme.rayon; width: parent.width; height: parent.height + Theme.rayon; radius: Theme.rayon; color: "#40000000" }
                Rectangle { width: parent.width; height: 1; color: Theme.bordure }

                Row {
                    visible: Systeme.aBatterie
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Text {
                        text: Systeme.glypheBatterie
                        font.family: Theme.icones
                        font.pixelSize: 16
                        color: Theme.texte
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: Math.round(Systeme.charge * 100) + " %"
                        font.family: Theme.police
                        font.pixelSize: 12
                        color: Theme.texte
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Bouton { glyphe: ""; onClic: { Systeme.ouvrirParametres(""); Panneaux.fermer(); } }
                    Bouton { glyphe: ""; onClic: { Systeme.ouvrirParametres(""); Panneaux.fermer(); } }
                }
            }

            // ——— pages détaillées ———
            PageDetail {
                visible: rapides.page === "wifi"
                titre: "Wi-Fi"
                interrupteur: true
                actif: Systeme.wifi
                onBasculer: Systeme.basculerWifi()
                onRetour: rapides.page = ""
                lien: "Plus de paramètres Wi-Fi"
                onOuvrirLien: { Systeme.ouvrirParametres("kcm_networkmanagement"); Panneaux.fermer(); }
                elements: {
                    if (!Systeme.appareilWifi || !Systeme.wifi)
                        return [];
                    const vus = {};
                    for (const r of Systeme.appareilWifi.networks.values) {
                        if (!r.name)
                            continue;
                        const p = vus[r.name];
                        if (!p || r.connected || (!p.connected && r.signalStrength > p.signalStrength))
                            vus[r.name] = r;
                    }
                    return Object.values(vus).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
                        .map(r => ({
                            objet: r,
                            glyphe: r.signalStrength > 0.75 ? "" : r.signalStrength > 0.5 ? "" : r.signalStrength > 0.25 ? "" : "",
                            titre: r.name,
                            detail: r.connected ? "Connecté, sécurisé" : r.known ? "Enregistré" : "",
                            connecte: r.connected
                        }));
                }
                onChoisir: el => {
                    if (el.objet.connected)
                        el.objet.disconnect();
                    else if (el.objet.known)
                        el.objet.connect();
                    else {
                        Systeme.ouvrirParametres("kcm_networkmanagement");
                        Panneaux.fermer();
                    }
                }
            }
            PageDetail {
                visible: rapides.page === "bluetooth"
                titre: "Bluetooth"
                interrupteur: true
                actif: Systeme.bluetooth
                onBasculer: Systeme.basculerBluetooth()
                onRetour: rapides.page = ""
                lien: "Plus de paramètres Bluetooth"
                onOuvrirLien: { Systeme.ouvrirParametres("kcm_bluetooth"); Panneaux.fermer(); }
                elements: !Systeme.bluetooth ? [] : (Systeme.adaptateur?.devices.values ?? []).filter(d => d.paired)
                    .map(d => ({ objet: d, glyphe: "", titre: d.name, detail: d.connected ? "Connecté" : "Associé", connecte: d.connected }))
                onChoisir: el => el.objet.connected ? el.objet.disconnect() : el.objet.connect()
            }
            PageDetail {
                visible: rapides.page === "son"
                titre: "Sortie son"
                onRetour: rapides.page = ""
                lien: "Plus de paramètres de volume"
                onOuvrirLien: { Systeme.ouvrirParametres("kcm_pulseaudio"); Panneaux.fermer(); }
                elements: rapides.sorties.map(n => ({ objet: n, glyphe: "", titre: n.description || n.nickname || n.name,
                    detail: "", connecte: n === Pipewire.defaultAudioSink }))
                onChoisir: el => Pipewire.preferredDefaultAudioSink = el.objet
            }
        }
    }

    // bouton rond-carré discret (icône seule), comme ceux du pied et des curseurs
    component Bouton: Rectangle {
        id: b
        property string glyphe: ""
        signal clic
        width: 40
        height: 36
        radius: Theme.rayonPetit
        color: zoneB.pressed ? Theme.appui : zoneB.containsMouse ? Theme.survol : "transparent"
        Text {
            anchors.centerIn: parent
            text: b.glyphe
            font.family: Theme.icones
            font.pixelSize: 16
            color: Theme.texte
        }
        MouseArea { id: zoneB; anchors.fill: parent; hoverEnabled: true; onClicked: b.clic() }
    }
}
