#!/usr/bin/env python3
"""Démon léger de presse-papiers Wayland pour basti-shell (zéro dépendance externe).
- Surveille les copies via `wl-paste --watch` (0 % CPU au repos).
- Persiste les 40 dernières entrées texte/image dans ~/.local/state/basti-shell/presse-papiers.json.
- Ignore tout contenu marqué `x-kde-passwordManagerHint` (mots de passe jamais enregistrés).
- Ré-offre la dernière entrée via `wl-copy` si la fenêtre source se ferme et vide la sélection.
"""
import contextlib
import fcntl
import hashlib
import json
import os
import subprocess
import sys
import time
from pathlib import Path

ETAT_DIR = Path(os.environ.get("XDG_STATE_HOME", str(Path.home() / ".local/state"))) / "basti-shell"
FICHIER = ETAT_DIR / "presse-papiers.json"
VERROU = ETAT_DIR / ".presse-papiers.verrou"
DERNIERE = ETAT_DIR / ".presse-papiers.derniere"    # id de la sélection courante si elle est dans l'historique
DOSSIER_IMG = ETAT_DIR / "presse-papiers-imgs"
MAX_ENTREES = 40
MAX_TEXTE = 65536
MAX_IMG = 8 * 1024 * 1024

os.umask(0o077)    # l'historique contient tout ce qui est copié : lisible par son seul propriétaire
ETAT_DIR.mkdir(parents=True, exist_ok=True)
DOSSIER_IMG.mkdir(parents=True, exist_ok=True)


@contextlib.contextmanager
def verrou():
    with open(VERROU, "w") as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        yield


def restreindre():
    for chemin in (FICHIER, DOSSIER_IMG, *DOSSIER_IMG.glob("*")):
        if chemin.exists():
            chemin.chmod(0o700 if chemin.is_dir() else 0o600)


def charger():
    if not FICHIER.exists():
        return []
    try:
        data = json.loads(FICHIER.read_text(encoding="utf-8"))
        return data if isinstance(data, list) else []
    except Exception:
        return []


def sauvegarder(entrees):
    entrees = entrees[:MAX_ENTREES]
    garder_imgs = {e.get("chemin") for e in entrees if e.get("type") == "image"}
    for f in DOSSIER_IMG.glob("*"):
        if str(f) not in garder_imgs:
            try:
                f.unlink()
            except OSError:
                pass
    tmp = FICHIER.with_name(f".{FICHIER.name}.{os.getpid()}.tmp")
    tmp.write_text(json.dumps(entrees, ensure_ascii=False), encoding="utf-8")
    os.replace(tmp, FICHIER)


def lister_types():
    try:
        r = subprocess.run(["wl-paste", "--list-types"], capture_output=True, text=True, timeout=1.5)
        if r.returncode != 0:
            return []
        return [l.strip() for l in r.stdout.splitlines() if l.strip()]
    except Exception:
        return []


def lire_mime(mime, limite):
    try:
        r = subprocess.run(["wl-paste", "--no-newline", "--type", mime], capture_output=True, timeout=2.0)
        if r.returncode != 0 or not r.stdout or len(r.stdout) > limite:
            return None
        return r.stdout
    except Exception:
        return None


def reoffrir(entree):
    if not entree:
        return
    try:
        if entree.get("type") == "texte":
            p = subprocess.Popen(["wl-copy", "--type", "text/plain;charset=utf-8"], stdin=subprocess.PIPE)
            p.communicate(entree.get("texte", "").encode("utf-8"), timeout=1.5)
        elif entree.get("type") == "image":
            chemin = Path(entree.get("chemin", ""))
            if chemin.is_file():
                p = subprocess.Popen(["wl-copy", "--type", "image/png"], stdin=subprocess.PIPE)
                p.communicate(chemin.read_bytes(), timeout=2.0)
    except Exception:
        pass


def capturer_evenement():
    with verrou():
        _capturer()


def _capturer():
    # fourni par `wl-paste --watch` : data, nil (vide), clear (vidage voulu) ou sensitive
    etat = os.environ.get("CLIPBOARD_STATE", "data")

    # Sélection vidée (fenêtre source fermée) : on ne la ré-offre que si c'est bien elle qui est enregistrée,
    # sinon un mot de passe ou un contenu non géré serait remplacé par une ancienne copie.
    if etat == "nil":
        # Des applis vident la sélection juste avant d'y poser la nouvelle copie : ré-offrir trop tôt
        # l'écraserait avec l'ancienne. On laisse passer ce délai et on vérifie qu'elle est toujours vide.
        time.sleep(0.4)
        if lister_types():
            return
        entrees = charger()
        if entrees and DERNIERE.exists() and DERNIERE.read_text() == entrees[0].get("id"):
            reoffrir(entrees[0])
        return

    types = lister_types()
    if etat == "data" and not types:    # lecture en échec : ne rien conclure
        return

    nouvelle = None
    # Ne jamais enregistrer un secret (KeePassXC, Bitwarden, gestionnaire de mots de passe KDE)
    if etat == "data" and not any("passwordManagerHint" in t or "x-kde-password" in t for t in types):
        nouvelle = lire_selection(types)

    DERNIERE.write_text(nouvelle["id"] if nouvelle else "")
    if not nouvelle:
        return

    entrees = [e for e in charger() if e.get("id") != nouvelle["id"]]
    entrees.insert(0, nouvelle)
    sauvegarder(entrees)


def lire_selection(types):
    # le texte passe avant l'image : un tableur offre les deux
    if any(t.startswith("text/plain") for t in types) or "UTF8_STRING" in types:
        mime = "text/plain;charset=utf-8" if "text/plain;charset=utf-8" in types else "text/plain"
        brut = lire_mime(mime, MAX_TEXTE)
        texte = brut.decode("utf-8", errors="replace") if brut else ""
        if texte.strip():
            return {
                "id": hashlib.sha1(texte.encode("utf-8")).hexdigest()[:16],
                "type": "texte",
                "texte": texte,
                "apercu": " ".join(texte.strip().splitlines()[:3])[:180],
                "ts": int(time.time() * 1000),
            }
    if "image/png" in types:
        brut = lire_mime("image/png", MAX_IMG)
        if brut:
            h = hashlib.sha1(brut).hexdigest()[:16]
            cible = DOSSIER_IMG / f"{h}.png"
            if not cible.exists():
                cible.write_bytes(brut)
            return {
                "id": h,
                "type": "image",
                "chemin": str(cible),
                "apercu": f"Image PNG ({max(1, len(brut) // 1024)} Ko)",
                "ts": int(time.time() * 1000),
            }
    return None


def copier_id(ident):
    for e in charger():
        if e.get("id") == ident:
            reoffrir(e)
            return


def supprimer_id(ident):
    with verrou():
        sauvegarder([e for e in charger() if e.get("id") != ident])


def vider():
    with verrou():
        sauvegarder([])


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "daemon"
    if cmd == "capture":
        capturer_evenement()
    elif cmd == "copier" and len(sys.argv) > 2:
        copier_id(sys.argv[2])
    elif cmd == "supprimer" and len(sys.argv) > 2:
        supprimer_id(sys.argv[2])
    elif cmd == "vider":
        vider()
    else:
        # Mode démon : lance `wl-paste --watch` qui invoque `capture` à chaque changement
        restreindre()
        moi = os.path.abspath(__file__)
        os.execvp("wl-paste", ["wl-paste", "--watch", "python3", moi, "capture"])


if __name__ == "__main__":
    main()
