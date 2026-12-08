#!/usr/bin/env python3
"""Construit le thème d'icônes BastiWindows (~/.local/share/icons/BastiWindows) à partir d'une installation
Windows à soi : logos des applis (paquets WindowsApps et SystemApps) et dossiers de Windows 11 (imageres).
Les applis Linux qui tiennent le même rôle prennent le logo Windows ; le reste vient de Breeze sombre.
Rien de ce que produit ce script ne va dans le dépôt (images sous droits de Microsoft).

Usage : python3 -I icones-windows.py <racine du disque Windows> <dossier de travail vide>"""
import glob
import shutil
import struct
import subprocess
import sys
from pathlib import Path

RACINE = Path(sys.argv[1])
TRAVAIL = Path(sys.argv[2])
CIBLE = Path.home() / ".local/share/icons/BastiWindows"
APPS = RACINE / "Program Files/WindowsApps"
SYS = RACINE / "Windows"

# logo Windows → noms d'icônes freedesktop des applis Linux équivalentes
LOGOS = {
    "explorateur": (["org.kde.dolphin", "system-file-manager"],
                    SYS / "SystemApps/Microsoft.Windows.FileExplorer_cw5n1h2txyewy/Assets",
                    "SquareTile44x44.targetsize-*_altform-unplated_devicefamily-colorfulunplated.png"),
    "parametres": (["systemsettings", "preferences-system", "kdesystemsettings"],
                   SYS / "ImmersiveControlPanel/images", "logo.targetsize-*_altform-unplated.png"),
    "terminal": (["fr.bastien.BastiTerm", "basti-term", "org.kde.konsole", "utilities-terminal"],
                 "Microsoft.WindowsTerminal_*", "Images/Square44x44Logo.targetsize-*_altform-unplated.png"),
    "store": (["org.kde.discover", "plasmadiscover"], "Microsoft.WindowsStore_*", "Assets/AppTiles/StoreAppList.targetsize-*_altform-unplated.png"),
    "calculatrice": (["org.kde.kcalc", "accessories-calculator"], "Microsoft.WindowsCalculator_*", "Assets/CalculatorAppList.targetsize-*_altform-unplated.png"),
    "blocnotes": (["org.kde.kate", "kate", "org.kde.kwrite", "kwrite", "accessories-text-editor"], "Microsoft.WindowsNotepad_*", "Assets/NotepadAppList.targetsize-*_altform-unplated.png"),
    "photos": (["org.kde.gwenview", "gwenview"], "Microsoft.Windows.Photos_*", "Assets/Retail/PhotosAppList.targetsize-*_altform-unplated.png"),
    "capture": (["org.kde.spectacle", "spectacle"], "Microsoft.ScreenSketch_*", "Assets/SnippingToolAppList.targetsize-*_altform-unplated.png"),
    "paint": (["org.kde.kolourpaint", "kolourpaint"], "Microsoft.Paint_*", "Assets/PaintAppList.targetsize-*_altform-unplated.png"),
}

# groupe d'icônes de imageres.dll → noms freedesktop (dossiers, corbeille, ordinateur)
IMAGERES = {
    3: ["folder", "inode-directory", "folder-development", "folder-git", "folder-templates", "folder-publicshare",
        "folder-root", "folder-remote", "folder-open"],
    112: ["folder-documents"],
    113: ["folder-pictures", "folder-image"],
    108: ["folder-music", "folder-sound"],
    189: ["folder-videos", "folder-video"],
    184: ["folder-download", "folder-downloads"],
    183: ["folder-desktop", "user-desktop"],
    123: ["user-home", "folder-home"],
    55: ["user-trash"],
    54: ["user-trash-full"],
    109: ["computer", "computer-laptop"],
    32: ["drive-harddisk"],
    25: ["folder-network", "network-workgroup"],
}


def plus_grand(motifs):
    """Le fichier du motif dont le targetsize est le plus grand."""
    def taille(p):
        try:
            return int(p.split("targetsize-")[1].split("_")[0].split(".")[0])
        except (IndexError, ValueError):
            return 0
    trouves = sorted(glob.glob(str(motifs)), key=taille)
    return Path(trouves[-1]) if trouves else None


def poser(source, noms, dossier):
    (CIBLE / dossier).mkdir(parents=True, exist_ok=True)
    for nom in noms:
        shutil.copyfile(source, CIBLE / dossier / f"{nom}.png")


def icone_ressource(fichier_mun, groupe, sortie):
    """Image la plus grande d'un groupe d'icônes d'un binaire Windows (extrait par 7z), en PNG."""
    from PIL import Image
    dossier = TRAVAIL / fichier_mun.name
    if not dossier.exists():
        dossier.mkdir(parents=True)
        subprocess.run(["7z", "x", "-y", f"-o{dossier}", str(fichier_mun), ".rsrc/GROUP_ICON/*", ".rsrc/ICON/*"],
                       check=True, stdout=subprocess.DEVNULL)
    rsrc = dossier / ".rsrc"
    g = next((p for p in (rsrc / "GROUP_ICON").iterdir() if p.stem == str(groupe)), None)
    if g is None:
        return False
    b = g.read_bytes()
    meilleure = None
    for i in range(struct.unpack_from("<H", b, 4)[0]):
        w, _, _, _, _, bpp, _, ident = struct.unpack_from("<BBBBHHIH", b, 6 + 14 * i)
        cle = (w or 256, bpp)
        if meilleure is None or cle > meilleure[0]:
            meilleure = (cle, ident)
    if meilleure is None:
        return False
    image = next((p for p in (rsrc / "ICON").iterdir() if p.stem == str(meilleure[1])), None)
    if image is None:
        return False
    im = Image.open(image)
    if im.format == "ICO":
        im.size = max(im.info.get("sizes", {im.size}))
    im.convert("RGBA").save(sortie)
    return True


def main():
    if CIBLE.exists():
        shutil.rmtree(CIBLE)
    poses = 0
    for nom, (noms, base, motif) in LOGOS.items():
        dossiers = [base] if isinstance(base, Path) else sorted(APPS.glob(base))
        source = next((s for d in dossiers if (s := plus_grand(d / motif))), None)
        if source:
            poser(source, noms, "apps")
            poses += 1
        else:
            print(f"logo introuvable : {nom}", file=sys.stderr)

    tache = TRAVAIL / "gestionnaire.png"
    if icone_ressource(SYS / "SystemResources/Taskmgr.exe.mun", 30651, tache):   # premier groupe : l'icône de l'appli
        poser(tache, ["org.kde.plasma-systemmonitor", "utilities-system-monitor"], "apps")
        poses += 1

    for groupe, noms in IMAGERES.items():
        png = TRAVAIL / f"imageres-{groupe}.png"
        if icone_ressource(SYS / "SystemResources/imageres.dll.mun", groupe, png):
            poser(png, noms, "places")
            poses += 1

    (CIBLE / "index.theme").write_text(
        "[Icon Theme]\nName=BastiWindows\nComment=Logos et dossiers de Windows 11 (copiés depuis Windows)\n"
        "Inherits=breeze-dark,hicolor\nDirectories=apps,places\n\n"
        "[apps]\nSize=256\nType=Scalable\nMinSize=8\nMaxSize=512\nContext=Applications\n\n"
        "[places]\nSize=256\nType=Scalable\nMinSize=8\nMaxSize=512\nContext=Places\n")
    print(f"{poses} icônes Windows dans {CIBLE}")


main()
