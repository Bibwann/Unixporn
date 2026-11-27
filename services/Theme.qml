pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: racine

    readonly property var repli: ({
        "primary": "#ffb690", "on_primary": "#542202", "primary_container": "#703715",
        "on_primary_container": "#ffdbca", "secondary": "#e6beab", "tertiary": "#cec890",
        "surface": "#1a120e", "surface_container": "#271e19", "surface_container_high": "#322823",
        "surface_container_highest": "#3d332e", "surface_container_low": "#221a15",
        "on_surface": "#f0dfd8", "on_surface_variant": "#d7c2b9", "outline": "#a08d84",
        "outline_variant": "#52443d", "error": "#ffb4ab", "error_container": "#93000a",
        "on_error_container": "#ffdad6", "shadow": "#000000"
    })

    property var lues: ({})

    function couleur(nom) {
        return lues[nom] ?? repli[nom] ?? "#ff00ff";
    }

    readonly property color primary: couleur("primary")
    readonly property color surPrimary: couleur("on_primary")
    readonly property color primaryContainer: couleur("primary_container")
    readonly property color surPrimaryContainer: couleur("on_primary_container")
    readonly property color secondary: couleur("secondary")
    readonly property color tertiary: couleur("tertiary")
    readonly property color surface: couleur("surface")
    readonly property color surfaceContainer: couleur("surface_container")
    readonly property color surfaceContainerLow: couleur("surface_container_low")
    readonly property color surfaceContainerHigh: couleur("surface_container_high")
    readonly property color surfaceContainerHighest: couleur("surface_container_highest")
    readonly property color texte: couleur("on_surface")
    readonly property color texteSecondaire: couleur("on_surface_variant")
    readonly property color outline: couleur("outline")
    readonly property color outlineVariant: couleur("outline_variant")
    readonly property color error: couleur("error")
    readonly property color errorContainer: couleur("error_container")
    readonly property color surErrorContainer: couleur("on_error_container")

    readonly property string policeTexte: "Rubik"
    readonly property string policeIcones: "Material Symbols Rounded"

    readonly property int rayonPetit: 8
    readonly property int rayonMoyen: 14
    readonly property int rayonGrand: 22

    readonly property int espacePetit: 4
    readonly property int espaceMoyen: 8
    readonly property int espaceGrand: 16

    readonly property int largeurBarre: 52

    readonly property int dureeRapide: 150
    readonly property int dureeNormale: 280
    readonly property int dureeLente: 450

    readonly property int courbe: Easing.OutCubic
    readonly property var courbeEmphase: ({
        "type": Easing.BezierSpline,
        "bezierCurve": [0.2, 0, 0, 1, 1, 1]
    })

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/basti-shell/couleurs.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                racine.lues = JSON.parse(text());
            } catch (e) {
                console.warn("couleurs.json illisible :", e);
            }
        }
    }
}
