#!/usr/bin/env python3
"""Pont entre KWin et basti-shell.

KWin n'offre pas à Quickshell la liste des fenêtres ni les bureaux virtuels. Ce pont :
- possède le nom DBus org.basti.shell (méthodes Etat, Basculer, Renvoyer, et Lanceur, Tableau, Reglages sans argument) ;
- charge kwin_script.js dans KWin, qui lui envoie l'état à chaque changement ;
- écrit sur stdout une ligne JSON par événement (lue par services/Kwin.qml) ;
- lit sur stdin des commandes JSON : {"cmd": "activer"|"fermer"|"reduire", "id": ...}, {"cmd": "bureau", "id": ...} {"cmd": "montrerBureau"},
  {"cmd": "agrandir"|"pleinEcran"|"dessus"|"tousBureaux", "id": ...}, {"cmd": "versBureau", "id": ..., "bureau": ...}
  ou {"cmd": "tuer", "pid": ...}.
"""
import json
import os
import sys
import tempfile

import warnings

import gi

warnings.filterwarnings("ignore", category=DeprecationWarning)

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

ICI = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(ICI, "kwin_script.js")
NOM_SCRIPT = "basti-shell-pont"

INTERFACE = """
<node>
  <interface name="org.basti.shell">
    <method name="Etat"><arg type="s" name="json" direction="in"/></method>
    <method name="Basculer"><arg type="s" name="panneau" direction="in"/></method>
    <method name="Renvoyer"/>
    <method name="Lanceur"/>
    <method name="Tableau"/>
    <method name="Reglages"/>
  </interface>
</node>
"""

bus = Gio.bus_get_sync(Gio.BusType.SESSION)
dernier_etat = None


def emettre(objet):
    sys.stdout.write(json.dumps(objet, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def kwin(chemin, interface, methode, params=None, retour=None):
    return bus.call_sync("org.kde.KWin", chemin, interface, methode, params,
                         GLib.VariantType(retour) if retour else None,
                         Gio.DBusCallFlags.NONE, 2000, None)


def charger_script(chemin, nom):
    if kwin("/Scripting", "org.kde.kwin.Scripting", "isScriptLoaded", GLib.Variant("(s)", (nom,)), "(b)")[0]:
        kwin("/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (nom,)), "(b)")
    ident = kwin("/Scripting", "org.kde.kwin.Scripting", "loadScript",
                 GLib.Variant("(ss)", (chemin, nom)), "(i)")[0]
    kwin(f"/Scripting/Script{ident}", "org.kde.kwin.Script", "run")


def decharger_script(nom):
    try:
        kwin("/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (nom,)), "(b)")
    except GLib.Error:
        pass


def executer_une_fois(code):
    """Exécute un bout de script KWin (activer une fenêtre, changer de bureau...)."""
    with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False) as f:
        f.write(code)
    try:
        charger_script(f.name, "basti-shell-action")
    finally:
        GLib.timeout_add(500, lambda: (decharger_script("basti-shell-action"), os.unlink(f.name), False)[-1])


ACTIONS = {
    "activer": "w.minimized = false; workspace.activeWindow = w;",
    "fermer": "w.closeWindow();",
    "reduire": "w.minimized = !w.minimized;",
    "agrandir": "w.setMaximize(!(w.width >= w.output.geometry.width - 2), !(w.width >= w.output.geometry.width - 2));",
    "pleinEcran": "w.fullScreen = !w.fullScreen;",
    "dessus": "w.keepAbove = !w.keepAbove;",
    "tousBureaux": "w.onAllDesktops = !w.onAllDesktops;",
}


def commande(ligne):
    try:
        c = json.loads(ligne)
    except json.JSONDecodeError:
        return
    ident = json.dumps(str(c.get("id", "")))
    if c.get("cmd") == "tuer" and str(c.get("pid", "")).isdigit():   # forcer la fermeture (appli figée)
        try:
            os.kill(int(c["pid"]), 9)
        except OSError:
            pass
    elif c.get("cmd") == "versBureau":
        bureau = json.dumps(str(c.get("bureau", "")))
        executer_une_fois(
            f"var w = workspace.windowList().filter(function (w) {{ return w.internalId.toString() == {ident}; }})[0];"
            f" var d = workspace.desktops.filter(function (d) {{ return d.id == {bureau}; }})[0];"
            " if (w && d) w.desktops = [d];")
    elif c.get("cmd") == "montrerBureau":
        executer_une_fois("workspace.showDesktop(!workspace.showingDesktop);")
    elif c.get("cmd") == "bureau":
        executer_une_fois(
            f"var d = workspace.desktops.filter(function (d) {{ return d.id == {ident}; }})[0];"
            " if (d) workspace.currentDesktop = d;")
    elif c.get("cmd") in ACTIONS:
        executer_une_fois(
            f"var w = workspace.windowList().filter(function (w) {{ return w.internalId.toString() == {ident}; }})[0];"
            f" if (w) {{ {ACTIONS[c['cmd']]} }}")


def lire_stdin(source, condition):
    ligne = sys.stdin.readline()
    if not ligne:
        boucle.quit()
        return False
    commande(ligne)
    return True


def appel(connexion, expediteur, chemin, interface, methode, params, invocation):
    global dernier_etat
    if methode == "Etat":
        dernier_etat = json.loads(params.unpack()[0])
        emettre(dernier_etat)
    elif methode == "Basculer":
        emettre({"type": "basculer", "panneau": params.unpack()[0]})
    elif methode in ("Lanceur", "Tableau", "Reglages"):   # sans argument : appelables par ModifierOnlyShortcuts de KWin
        emettre({"type": "basculer", "panneau": methode.lower()})
    elif methode == "Renvoyer" and dernier_etat:
        emettre(dernier_etat)
    invocation.return_value(None)


def nom_obtenu(connexion, nom):
    charger_script(SCRIPT, NOM_SCRIPT)


def nom_perdu(connexion, nom):
    sys.stderr.write("pont : le nom org.basti.shell est déjà pris\n")
    boucle.quit()


noeud = Gio.DBusNodeInfo.new_for_xml(INTERFACE)
bus.register_object("/Shell", noeud.interfaces[0], appel, None, None)
Gio.bus_own_name_on_connection(bus, "org.basti.shell", Gio.BusNameOwnerFlags.NONE, nom_obtenu, nom_perdu)
GLib.io_add_watch(sys.stdin, GLib.IO_IN | GLib.IO_HUP, lire_stdin)

boucle = GLib.MainLoop()
try:
    boucle.run()
finally:
    decharger_script(NOM_SCRIPT)
