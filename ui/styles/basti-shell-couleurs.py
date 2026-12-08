#!/usr/bin/env python3
"""Écrit le schéma KDE BastiShell.colors, le thème Aurorae et le thème d'icônes BastiShell
à partir de ~/.local/state/basti-shell/couleurs.json et reglages.json,
pour que les fenêtres KDE et leurs boutons suivent exactement la palette du shell."""
import json
import os
import subprocess
from pathlib import Path

SOURCE = Path.home() / ".local/state/basti-shell/couleurs.json"
REGLAGES = Path.home() / ".config/basti-shell/reglages.json"
CIBLE_COLORS = Path.home() / ".local/share/color-schemes/BastiShell.colors"
CIBLE_AURORAE = Path.home() / ".local/share/aurorae/themes/BastiShell"
CIBLE_ICONES = Path.home() / ".local/share/icons/BastiShell"

# symbole « folder » de Material Symbols Rounded (Apache 2.0), le même que dessine le bureau du shell
DOSSIER = ("M160-160q-33 0-56.5-23.5T80-240v-480q0-33 23.5-56.5T160-800h207q16 0 30.5 6t25.5 17l57 57h320"
           "q33 0 56.5 23.5T880-640v400q0 33-23.5 56.5T800-160H160Zm0-80h640v-400H447l-80-80H160v480Zm0 0v-480 480Z")
ICONES = {
    "places": ["folder", "inode-directory", "folder-documents", "folder-download", "folder-downloads", "folder-music",
               "folder-pictures", "folder-videos", "folder-templates", "folder-publicshare", "folder-desktop",
               "folder-development", "folder-git", "folder-home", "folder-root", "folder-network", "folder-remote",
               "folder-open", "user-desktop", "user-home"],
    "apps": ["org.kde.dolphin", "system-file-manager"],
}


def ecrire_atomique(chemin: Path, contenu: str) -> bool:
    """Écrit seulement si le contenu change ; renvoie True si le fichier a été réécrit."""
    if chemin.exists() and chemin.read_text(encoding="utf-8") == contenu:
        return False
    chemin.parent.mkdir(parents=True, exist_ok=True)
    tmp = chemin.with_name(f".{chemin.name}.{os.getpid()}.tmp")
    tmp.write_text(contenu, encoding="utf-8")
    os.replace(tmp, chemin)
    return True

c = json.loads(SOURCE.read_text())
reglages = json.loads(REGLAGES.read_text()) if REGLAGES.exists() else {}
style_boutons = reglages.get("fenetres", {}).get("styleBoutons", "pastilles")


def rgb(nom):
    h = c[nom].lstrip("#")
    return ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4))


def groupe(fond, fond_alt, texte, texte_inactif):
    return {
        "BackgroundNormal": rgb(fond),
        "BackgroundAlternate": rgb(fond_alt),
        "ForegroundNormal": rgb(texte),
        "ForegroundInactive": rgb(texte_inactif),
        "ForegroundActive": rgb("primary"),
        "ForegroundLink": rgb("primary"),
        "ForegroundVisited": rgb("tertiary"),
        "ForegroundNegative": rgb("error"),
        "ForegroundNeutral": rgb("tertiary"),
        "ForegroundPositive": rgb("secondary"),
        "DecorationFocus": rgb("primary"),
        "DecorationHover": rgb("primary"),
    }


def ecrire_colorscheme():
    groupes = {
        "Colors:Window": groupe("surface", "surface_container_low", "on_surface", "on_surface_variant"),
        "Colors:View": groupe("surface_container_low", "surface_container", "on_surface", "on_surface_variant"),
        "Colors:Button": groupe("surface_container_high", "surface_container_highest", "on_surface", "on_surface_variant"),
        "Colors:Header": groupe("surface", "surface_container_low", "on_surface", "on_surface_variant"),
        "Colors:Header][Inactive": groupe("surface", "surface_container_low", "on_surface_variant", "outline"),
        "Colors:Tooltip": groupe("surface_container_highest", "surface_container_high", "on_surface", "on_surface_variant"),
        "Colors:Complementary": groupe("surface_container_lowest", "surface_container_low", "on_surface", "on_surface_variant"),
        "Colors:Selection": groupe("primary", "primary_container", "on_primary", "on_primary_container"),
    }
    lignes = ["[General]", "ColorScheme=BastiShell", "Name=basti-shell", ""]
    for nom, valeurs in groupes.items():
        lignes.append(f"[{nom}]")
        lignes += [f"{k}={v}" for k, v in valeurs.items()]
        lignes.append("")
    lignes += [
        "[WM]",
        f"activeBackground={rgb('surface')}",
        f"activeForeground={rgb('on_surface')}",
        f"inactiveBackground={rgb('surface')}",
        f"inactiveForeground={rgb('on_surface_variant')}",
        f"activeBlend={rgb('surface')}",
        f"inactiveBlend={rgb('surface')}",
        "",
        "[KDE]",
        "contrast=4",
    ]
    ecrire_atomique(CIBLE_COLORS, "\n".join(lignes) + "\n")


def svg_decoration():
    surf = c["surface"]
    surf_inact = c.get("surface_container_low", surf)
    # 9-slice Aurorae sans ombre (KDE-Rounded-Corners dessine les coins et ombres)
    def bloc(prefixe, couleur, ox):
        return f"""
  <g id="{prefixe}-topleft" transform="translate({ox},0)"><rect width="8" height="36" fill="{couleur}"/></g>
  <g id="{prefixe}-top" transform="translate({ox+10},0)"><rect width="40" height="36" fill="{couleur}"/></g>
  <g id="{prefixe}-topright" transform="translate({ox+52},0)"><rect width="8" height="36" fill="{couleur}"/></g>
  <g id="{prefixe}-left" transform="translate({ox},38)"><rect width="8" height="20" fill="{couleur}"/></g>
  <g id="{prefixe}-center" transform="translate({ox+10},38)"><rect width="40" height="20" fill="{couleur}"/></g>
  <g id="{prefixe}-right" transform="translate({ox+52},38)"><rect width="8" height="20" fill="{couleur}"/></g>
  <g id="{prefixe}-bottomleft" transform="translate({ox},60)"><rect width="8" height="8" fill="{couleur}"/></g>
  <g id="{prefixe}-bottom" transform="translate({ox+10},60)"><rect width="40" height="8" fill="{couleur}"/></g>
  <g id="{prefixe}-bottomright" transform="translate({ox+52},60)"><rect width="8" height="8" fill="{couleur}"/></g>"""

    return f"""<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="140" height="80" viewBox="0 0 140 80">
{bloc("decoration", surf, 0)}
{bloc("decoration-inactive", surf_inact, 70)}
</svg>
"""


def glyphe(nom, couleur):
    stroke = f'stroke="{couleur}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" fill="none"'
    if nom == "close":
        return f'<path d="M8.5 8.5 L15.5 15.5 M15.5 8.5 L8.5 15.5" {stroke}/>'
    if nom == "minimize":
        return f'<path d="M8 13 L16 13" {stroke}/>'
    if nom == "maximize":
        return f'<rect x="8.2" y="8.2" width="7.6" height="7.6" rx="1.6" {stroke}/>'
    if nom == "restore":
        return (
            f'<rect x="8.5" y="10.2" width="5.2" height="5.2" rx="1.1" {stroke}/>'
            f'<path d="M10.4 10.2 V9.2 A1.0 1.0 0 0 1 11.4 8.2 H14.5 A1.0 1.0 0 0 1 15.5 9.2 V12.3 A1.0 1.0 0 0 1 14.5 13.3 H13.7" {stroke}/>'
        )
    return ""


def svg_bouton(nom):
    surf_high = c["surface_container_high"]
    surf_low = c["surface_container_low"]
    outline = c["outline_variant"]
    txt = c["on_surface"]
    txt_var = c["on_surface_variant"]
    prim = c["primary"]
    on_prim = c["on_primary"]
    prim_cont = c["primary_container"]
    on_prim_cont = c["on_primary_container"]
    err = c["error"]
    err_cont = c["error_container"]
    on_err_cont = c["on_error_container"]
    on_err = c.get("on_error", c["surface"])

    est_fermer = nom == "close"
    mac_couleurs = {"close": "#f28b82", "minimize": "#fdd663", "maximize": "#81c995", "restore": "#81c995"}

    def etat(eid, ox, fond, bord, icone_col, afficher_icone=True, rayon=10):
        cercle = f'<circle cx="12" cy="12" r="{rayon}" fill="{fond}"' + (f' stroke="{bord}" stroke-width="1.2"' if bord else "") + "/>"
        sym = glyphe(nom, icone_col) if afficher_icone else ""
        return f'  <g id="{eid}" transform="translate({ox},0)"><rect width="24" height="24" fill="none"/>{cercle}{sym}</g>'

    if style_boutons == "contours":
        etats = [
            etat("active-center", 0, "none", outline, txt),
            etat("hover-center", 28, err if est_fermer else prim, "", on_err if est_fermer else on_prim),
            etat("pressed-center", 56, err_cont if est_fermer else prim_cont, "", on_err_cont if est_fermer else on_prim_cont),
            etat("inactive-center", 84, "none", outline, txt_var),
            etat("deactivated-center", 112, "none", outline, txt_var),
        ]
    elif style_boutons == "mac":
        mc = mac_couleurs.get(nom, prim)
        etats = [
            etat("active-center", 0, mc, "", c["surface"], afficher_icone=False, rayon=7.2),
            etat("hover-center", 28, mc, "", c["surface"], afficher_icone=True, rayon=7.8),
            etat("pressed-center", 56, err_cont if est_fermer else prim_cont, "", txt, afficher_icone=True, rayon=7.2),
            etat("inactive-center", 84, surf_high, "", txt_var, afficher_icone=False, rayon=7.0),
            etat("deactivated-center", 112, surf_low, "", txt_var, afficher_icone=False, rayon=7.0),
        ]
    else:  # pastilles Material You (défaut)
        etats = [
            etat("active-center", 0, surf_high, "", txt),
            etat("hover-center", 28, err if est_fermer else prim, "", on_err if est_fermer else on_prim),
            etat("pressed-center", 56, err_cont if est_fermer else prim_cont, "", on_err_cont if est_fermer else on_prim_cont),
            etat("inactive-center", 84, surf_low, "", txt_var),
            etat("deactivated-center", 112, surf_low, "", txt_var),
        ]

    return '<?xml version="1.0" encoding="UTF-8"?>\n' \
           '<svg xmlns="http://www.w3.org/2000/svg" width="140" height="24" viewBox="0 0 140 24">\n' \
           + "\n".join(etats) + "\n</svg>\n"


def ecrire_aurorae():
    CIBLE_AURORAE.mkdir(parents=True, exist_ok=True)
    metadata = {
        "KPackageStructure": "aurorae",
        "KPlugin": {
            "Authors": [{"Name": "basti-shell"}],
            "Category": "Plasma 6 Window Decorations",
            "Description": "Décoration dynamique Material You générée par basti-shell",
            "EnabledByDefault": True,
            "Id": "BastiShell",
            "License": "MIT",
            "Name": "BastiShell",
            "ServiceTypes": ["aurorae"],
            "Version": "1.0",
        },
    }
    ecrire_atomique(CIBLE_AURORAE / "metadata.json", json.dumps(metadata, indent=2, ensure_ascii=False) + "\n")
    ecrire_atomique(CIBLE_AURORAE / "BastiShellrc", f"""[General]
ActiveTextColor={rgb('on_surface')}
InactiveTextColor={rgb('on_surface_variant')}
Animation=120
LeftButtons=
RightButtons=IAX
Shadow=false
TitleAlignment=Center
TitleVerticalAlignment=Center
UseTextShadow=false

[Layout]
BorderBottom=0
BorderLeft=0
BorderRight=0
ButtonHeight=24
ButtonWidth=24
ButtonMarginTop=0
ButtonMarginBottom=0
ButtonMarginLeft=0
ButtonMarginRight=0
ButtonSpacing=6
ExplicitButtonSpacer=8
PaddingBottom=0
PaddingLeft=0
PaddingRight=0
PaddingTop=0
TitleBorderLeft=12
TitleBorderRight=12
TitleEdgeTop=6
TitleEdgeBottom=6
TitleEdgeLeft=10
TitleEdgeRight=10
TitleEdgeTopMaximized=4
TitleEdgeBottomMaximized=4
TitleEdgeLeftMaximized=8
TitleEdgeRightMaximized=8
TitleHeight=24
""")
    ecrire_atomique(CIBLE_AURORAE / "decoration.svg", svg_decoration())
    for nom in ("close", "minimize", "maximize", "restore"):
        ecrire_atomique(CIBLE_AURORAE / f"{nom}.svg", svg_bouton(nom))


def ecrire_icones():
    """Thème d'icônes : Papirus-Dark, avec les dossiers et Dolphin dessinés à la couleur d'accent."""
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 -960 960 960">'
           f'<path fill="{c["primary"]}" d="{DOSSIER}"/></svg>\n')
    sections = []
    change = False
    for dossier, noms in ICONES.items():
        contexte = "Places" if dossier == "places" else "Applications"
        sections.append(f"[{dossier}]\nSize=64\nType=Scalable\nMinSize=8\nMaxSize=512\nContext={contexte}\n")
        for nom in noms:
            change |= ecrire_atomique(CIBLE_ICONES / dossier / f"{nom}.svg", svg)
    change |= ecrire_atomique(CIBLE_ICONES / "index.theme",
                              "[Icon Theme]\nName=BastiShell\nComment=Dossiers aux couleurs de basti-shell\n"
                              f"Inherits=Papirus-Dark,breeze-dark,hicolor\nDirectories={','.join(ICONES)}\n\n"
                              + "\n".join(sections))
    if change:
        relire_icones()


def relire_icones():
    """Les processus Qt déjà lancés (KWin et son Alt+Tab, les applis) gardent en mémoire une icône par nom et par
    nom de thème : réécrire un fichier sous le même nom ne leur suffit pas. Passer par un autre thème puis revenir
    change la clé de leur cache, comme pour le schéma de couleurs."""
    if theme_icones_actif() != "BastiShell":
        return
    for theme in ("breeze-dark", "BastiShell"):
        subprocess.run(["/usr/libexec/plasma-changeicons", theme], check=False,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def theme_icones_actif():
    r = subprocess.run(["kreadconfig6", "--file", "kdeglobals", "--group", "Icons", "--key", "Theme"],
                       capture_output=True, text=True, check=False)
    return r.stdout.strip()


ecrire_colorscheme()
ecrire_aurorae()
ecrire_icones()
print(CIBLE_COLORS)
