#!/usr/bin/env python3
"""Change le nom affiché d'un raccourci .desktop : seules les clés Name de [Desktop Entry], écriture atomique.

Usage : renommer-raccourci.py <fichier.desktop> <nouveau nom>
"""
import os
import re
import shutil
import sys
import tempfile


def renommer(chemin, nom):
    # un retour à la ligne ajouterait des clés au fichier, dont une commande
    if any(ord(c) < 32 or ord(c) == 127 for c in nom):
        raise SystemExit("nom refusé : caractère de contrôle")
    if os.path.islink(chemin):
        raise SystemExit("ce raccourci est un lien : sa cible n'est pas modifiée")
    with open(chemin, encoding="utf-8", newline="") as f:
        lignes = f.read().splitlines(keepends=True)
    valeur = nom.replace("\\", "\\\\")
    section = None
    entete = None
    remplace = False
    for i, ligne in enumerate(lignes):
        if ligne.startswith("["):
            section = ligne.strip()
            if section == "[Desktop Entry]":
                entete = i
        elif section == "[Desktop Entry]":
            m = re.match(r"(Name(?:\[fr(?:_FR)?\])?)=[^\r\n]*", ligne)
            if m:
                lignes[i] = f"{m[1]}={valeur}{ligne[m.end():]}"
                remplace = remplace or m[1] == "Name"
    if entete is None:
        raise SystemExit("section [Desktop Entry] absente")
    if not remplace:
        lignes.insert(entete + 1, f"Name={valeur}\n")
    descripteur, tmp = tempfile.mkstemp(dir=os.path.dirname(chemin), prefix=".renommage-")
    with os.fdopen(descripteur, "w", encoding="utf-8", newline="") as f:
        f.write("".join(lignes))
    shutil.copymode(chemin, tmp)
    os.replace(tmp, chemin)


if __name__ == "__main__":
    renommer(*sys.argv[1:3])
