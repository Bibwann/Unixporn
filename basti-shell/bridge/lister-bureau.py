#!/usr/bin/env python3
"""Liste ~/Desktop en JSON pour BureauIcones.qml (dossiers, vrais noms/icônes .desktop, fichiers)."""
import configparser
import json
import os
import sys
from pathlib import Path
from urllib.parse import quote

EXT_IMAGES = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".svg"}
EXT_ICONES = {
    ".pdf": "application-pdf",
    ".zip": "package-x-generic", ".tar": "package-x-generic", ".gz": "package-x-generic",
    ".xz": "package-x-generic", ".7z": "package-x-generic", ".rar": "package-x-generic",
    ".txt": "text-x-generic", ".md": "text-markdown", ".log": "text-x-generic",
    ".py": "text-x-python", ".js": "text-javascript", ".ts": "text-javascript",
    ".rs": "text-x-rust", ".sh": "text-x-script", ".qml": "text-x-qml",
    ".json": "application-json", ".yml": "text-x-generic", ".yaml": "text-x-generic",
    ".mp3": "audio-x-generic", ".flac": "audio-x-generic", ".ogg": "audio-x-generic", ".wav": "audio-x-generic",
    ".mp4": "video-x-generic", ".mkv": "video-x-generic", ".webm": "video-x-generic",
    ".odt": "x-office-document", ".docx": "x-office-document",
    ".ods": "x-office-spreadsheet", ".xlsx": "x-office-spreadsheet", ".csv": "text-csv",
}


def lire_desktop(chemin: Path):
    cp = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        cp.read(chemin, encoding="utf-8")
    except Exception:
        return chemin.stem, "application-x-executable"
    if not cp.has_section("Desktop Entry"):
        return chemin.stem, "application-x-executable"
    sec = cp["Desktop Entry"]
    nom = sec.get("Name[fr]") or sec.get("Name") or chemin.stem
    icone = sec.get("Icon") or "application-x-executable"
    return nom.strip(), icone.strip()


def icone_dossier(chemin: Path):
    dot = chemin / ".directory"
    if dot.is_file():
        cp = configparser.ConfigParser(interpolation=None, strict=False)
        try:
            cp.read(dot, encoding="utf-8")
            ic = cp.get("Desktop Entry", "Icon", fallback="").strip()
            if ic:
                return ic
        except Exception:
            pass
    return "folder"


def vers_uri(chemin_str: str) -> str:
    try:
        return Path(chemin_str).as_uri()
    except Exception:
        brut = os.fsencode(chemin_str)
        return "file://" + quote(brut, safe="/:@!$&'()*+,;=-._~")


def texte_sur(s: str) -> str:
    return s.encode("utf-8", errors="surrogateescape").decode("utf-8", errors="replace")


def main():
    tri = sys.argv[1] if len(sys.argv) > 1 else "type"
    bureau = Path(sys.argv[2]) if len(sys.argv) > 2 else (Path.home() / "Desktop")
    if not bureau.is_dir():
        print("[]")
        return

    entrees = []
    for item in bureau.iterdir():
        nom_fichier = texte_sur(item.name)
        if nom_fichier.startswith("."):
            continue
        try:
            st = item.stat()
            mtime = st.st_mtime
        except OSError:
            mtime = 0
        est_dossier = item.is_dir()
        est_desktop = (not est_dossier) and nom_fichier.lower().endswith(".desktop")
        miniature = False

        if est_dossier:
            nom = nom_fichier
            icone = texte_sur(icone_dossier(item))
            groupe = 0
        elif est_desktop:
            nom, icone = lire_desktop(item)
            nom = texte_sur(nom)
            icone = texte_sur(icone)
            groupe = 1
        else:
            nom = nom_fichier
            ext = Path(nom_fichier).suffix.lower()
            miniature = ext in EXT_IMAGES
            icone = EXT_ICONES.get(ext, "text-x-generic")
            groupe = 2

        chemin_sur = texte_sur(str(item))
        entrees.append({
            "chemin": chemin_sur,
            "uri": vers_uri(str(item)),
            "fichier": nom_fichier,
            "nom": nom,
            "icone": icone,
            "iconeUri": vers_uri(icone) if icone.startswith("/") else "",
            "estDossier": est_dossier,
            "estDesktop": est_desktop,
            "miniature": miniature,
            "groupe": groupe,
            "mtime": mtime,
        })

    if tri == "nom":
        entrees.sort(key=lambda e: e["nom"].casefold())
    elif tri == "date":
        entrees.sort(key=lambda e: (-e["mtime"], e["nom"].casefold()))
    else:  # type : dossiers, puis applis, puis fichiers (chacun A -> Z)
        entrees.sort(key=lambda e: (e["groupe"], e["nom"].casefold()))

    print(json.dumps(entrees, ensure_ascii=False))


if __name__ == "__main__":
    main()
