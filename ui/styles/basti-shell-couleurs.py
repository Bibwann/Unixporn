#!/usr/bin/env python3
"""Écrit ~/.local/share/color-schemes/BastiShell.colors à partir de la palette du shell (couleurs.json),
pour que les fenêtres KDE aient les mêmes couleurs que basti-shell."""
import json
from pathlib import Path

SOURCE = Path.home() / ".local/state/basti-shell/couleurs.json"
CIBLE = Path.home() / ".local/share/color-schemes/BastiShell.colors"

c = json.loads(SOURCE.read_text())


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
lignes += ["[WM]", f"activeBackground={rgb('surface')}", f"activeForeground={rgb('on_surface')}",
           f"inactiveBackground={rgb('surface')}", f"inactiveForeground={rgb('on_surface_variant')}",
           f"activeBlend={rgb('surface')}", f"inactiveBlend={rgb('surface')}", ""]
lignes += ["[KDE]", "contrast=4"]

CIBLE.parent.mkdir(parents=True, exist_ok=True)
CIBLE.write_text("\n".join(lignes) + "\n")
print(CIBLE)
