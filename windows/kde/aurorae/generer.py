#!/usr/bin/env python3
"""Génère le thème Aurorae Windows11 (barre de titre de Windows 11 en mode sombre) dans le dossier donné :
fond plat #202020, boutons de légende 46×32, glyphes de 10 px au trait de 1 px, fermer rouge #c42b1c au survol.
Les coins de 8 px et l'ombre viennent de l'effet Round-Corners (réglé par `ui windows`).
Usage : python3 -I generer.py <dossier du thème>"""
import json
import sys
from pathlib import Path

CIBLE = Path(sys.argv[1])
L, H = 46, 32
FOND = "#202020"
BLANC = "#ffffff"
GRIS = "#5cffffff"      # glyphes d'une fenêtre inactive (36 % de blanc)
TERNE = "#33ffffff"     # bouton désactivé
SURVOL = "#0fffffff"
APPUI = "#0affffff"
ROUGE = "#c42b1c"
ROUGE_APPUI = "#c83c31"


def rgba(h):
    """#aarrggbb ou #rrggbb → attributs fill / fill-opacity (SVG 1.1 ne lit pas l'alpha en hexadécimal)."""
    h = h.lstrip("#")
    if len(h) == 8:
        return f'fill="#{h[2:]}" fill-opacity="{int(h[:2], 16) / 255:.3f}"'
    return f'fill="#{h}"'


def trait(h):
    h = h.lstrip("#")
    if len(h) == 8:
        return f'stroke="#{h[2:]}" stroke-opacity="{int(h[:2], 16) / 255:.3f}"'
    return f'stroke="#{h}"'


def glyphe(nom, couleur):
    s = f'{trait(couleur)} stroke-width="1" fill="none"'
    cx, cy = L / 2, H / 2
    if nom == "close":
        return f'<path d="M{cx-5} {cy-5} L{cx+5} {cy+5} M{cx+5} {cy-5} L{cx-5} {cy+5}" {s}/>'
    if nom == "minimize":
        return f'<path d="M{cx-5} {cy+0.5} L{cx+5} {cy+0.5}" {s}/>'
    if nom == "maximize":
        return f'<rect x="{cx-4.5}" y="{cy-4.5}" width="9" height="9" rx="1.5" {s}/>'
    if nom == "restore":
        return (f'<rect x="{cx-4.5}" y="{cy-2.5}" width="7" height="7" rx="1.2" {s}/>'
                f'<path d="M{cx-2.5} {cy-2.5} V{cy-3.2} A1.3 1.3 0 0 1 {cx-1.2} {cy-4.5} H{cx+3.2} '
                f'A1.3 1.3 0 0 1 {cx+4.5} {cy-3.2} V{cy+1.2} A1.3 1.3 0 0 1 {cx+3.2} {cy+2.5} H{cx+2.5}" {s}/>')
    return ""


def bouton(nom):
    fermer = nom == "close"
    etats = [  # (élément Aurorae, fond, glyphe)
        ("active", None, BLANC),
        ("hover", ROUGE if fermer else SURVOL, BLANC),
        ("pressed", ROUGE_APPUI if fermer else APPUI, BLANC if fermer else "#c5ffffff"),
        ("deactivated", None, TERNE),
        ("inactive", None, GRIS),
        ("hover-inactive", ROUGE if fermer else SURVOL, BLANC),
        ("pressed-inactive", ROUGE_APPUI if fermer else APPUI, BLANC if fermer else "#c5ffffff"),
        ("deactivated-inactive", None, TERNE),
    ]
    blocs = []
    for i, (eid, fond, couleur) in enumerate(etats):
        ox = i * (L + 4)
        fond_svg = f'<rect width="{L}" height="{H}" {rgba(fond)}/>' if fond else f'<rect width="{L}" height="{H}" fill="none"/>'
        blocs.append(f'  <g id="{eid}-center" transform="translate({ox},0)">{fond_svg}{glyphe(nom, couleur)}</g>')
    largeur = len(etats) * (L + 4)
    return (f'<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="{largeur}" '
            f'height="{H}" viewBox="0 0 {largeur} {H}">\n' + "\n".join(blocs) + "\n</svg>\n")


def decoration():
    def neuf(prefixe, ox):
        f = rgba(FOND)
        return "\n".join(f'  <g id="{prefixe}-{nom}" transform="translate({ox + x},{y})"><rect width="{w}" height="{h}" {f}/></g>'
                         for nom, x, y, w, h in [("topleft", 0, 0, 4, H), ("top", 6, 0, 40, H), ("topright", 48, 0, 4, H),
                                                 ("left", 0, H + 2, 4, 20), ("center", 6, H + 2, 40, 20), ("right", 48, H + 2, 4, 20),
                                                 ("bottomleft", 0, H + 24, 4, 4), ("bottom", 6, H + 24, 40, 4), ("bottomright", 48, H + 24, 4, 4)])
    return (f'<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="120" height="{H + 30}">\n'
            + neuf("decoration", 0) + "\n" + neuf("decoration-inactive", 60) + "\n</svg>\n")


CIBLE.mkdir(parents=True, exist_ok=True)
(CIBLE / "decoration.svg").write_text(decoration())
for nom in ("close", "minimize", "maximize", "restore"):
    (CIBLE / f"{nom}.svg").write_text(bouton(nom))
(CIBLE / "metadata.json").write_text(json.dumps({
    "KPackageStructure": "aurorae",
    "KPlugin": {"Authors": [{"Name": "Unixporn"}], "Category": "Plasma 6 Window Decorations",
                "Description": "Barre de titre de Windows 11 (mode sombre)", "EnabledByDefault": True,
                "Id": "Windows11", "License": "MIT", "Name": "Windows 11", "ServiceTypes": ["aurorae"], "Version": "1.0"},
}, indent=2, ensure_ascii=False) + "\n")
(CIBLE / "Windows11rc").write_text(f"""[General]
ActiveTextColor=255,255,255
InactiveTextColor=160,160,160
Animation=0
LeftButtons=_M
RightButtons=IAX
Shadow=false
TitleAlignment=Left
TitleVerticalAlignment=Center
UseTextShadow=false

[Layout]
BorderBottom=0
BorderLeft=0
BorderRight=0
ButtonHeight={H}
ButtonWidth={L}
ButtonWidthMenu=16
ButtonMarginTop=0
ButtonSpacing=0
ExplicitButtonSpacer=12
PaddingBottom=0
PaddingLeft=0
PaddingRight=0
PaddingTop=0
TitleBorderLeft=10
TitleBorderRight=8
TitleEdgeTop=0
TitleEdgeBottom=0
TitleEdgeLeft=0
TitleEdgeRight=0
TitleEdgeTopMaximized=0
TitleEdgeBottomMaximized=0
TitleEdgeLeftMaximized=0
TitleEdgeRightMaximized=0
TitleHeight={H}
""")
print(CIBLE)
