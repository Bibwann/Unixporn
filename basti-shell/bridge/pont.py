#!/usr/bin/env python3
"""Pont entre KWin et basti-shell.

KWin n'offre pas à Quickshell la liste des fenêtres ni les bureaux virtuels. Ce pont :
- possède le nom DBus org.basti.shell (méthodes Etat, Basculer, Renvoyer, et Lanceur, Tableau, Reglages sans argument) ;
- charge kwin_script.js dans KWin, qui lui envoie l'état à chaque changement ;
- écrit sur stdout une ligne JSON par événement (lue par services/Kwin.qml) ;
- lit sur stdin des commandes JSON : {"cmd": "activer"|"fermer"|"reduire", "id": ...}, {"cmd": "bureau", "id": ...} {"cmd": "montrerBureau"},
  {"cmd": "agrandir"|"pleinEcran"|"dessus"|"tousBureaux", "id": ...}, {"cmd": "versBureau", "id": ..., "bureau": ...}
  {"cmd": "tuer", "pid": ...}, {"cmd": "quitterIcone"|"tuerIcone", "id": <Id de l'icône>},
  {"cmd": "creerBureau", "nom": ...}, {"cmd": "supprimerBureau", "id": ...}, {"cmd": "renommerBureau", "id": ..., "nom": ...}.
"""
import json
import os
import sys
import tempfile
import time

import warnings

import gi

warnings.filterwarnings("ignore", category=DeprecationWarning)

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

ICI = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(ICI, "kwin_script.js")
NOM_SCRIPT = "basti-shell-pont"
# les seuls panneaux qu'un appel D-Bus peut ouvrir : ceux des raccourcis de kwin_script.js
PANNEAUX = {"lanceur", "tableau", "reglages", "personnaliser", "pressepapiers", "capture", "copilot"}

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
reduites_bureau = []


def emettre(objet):
    sys.stdout.write(json.dumps(objet, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def kwin(chemin, interface, methode, params=None, retour=None):
    return bus.call_sync("org.kde.KWin", chemin, interface, methode, params,
                         GLib.VariantType(retour) if retour else None,
                         Gio.DBusCallFlags.NONE, 2000, None)


def script_charge(nom):
    return kwin("/Scripting", "org.kde.kwin.Scripting", "isScriptLoaded", GLib.Variant("(s)", (nom,)), "(b)")[0]


def charger_script(chemin, nom):
    # l'ancienne version (pont tué sans nettoyage) doit être déchargée avant, sinon loadScript échoue
    # et c'est elle qui reste active
    for _ in range(20):
        if not script_charge(nom):
            break
        kwin("/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (nom,)), "(b)")
        time.sleep(0.05)
    ident = kwin("/Scripting", "org.kde.kwin.Scripting", "loadScript",
                 GLib.Variant("(ss)", (chemin, nom)), "(i)")[0]
    if ident < 0:
        sys.stderr.write(f"pont : KWin refuse de charger {nom}\n")
        return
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


def bureaux_dbus(methode, params):
    try:
        kwin("/VirtualDesktopManager", "org.kde.KWin.VirtualDesktopManager", methode, params)
    except GLib.Error as e:
        sys.stderr.write(f"pont : {methode} a échoué : {e.message}\n")


def pid_du_service(service):
    """PID du processus qui possède un nom DBus (ex. :1.42 ou org.kde.StatusNotifierItem-1234-1)."""
    if not service:
        return None
    try:
        return bus.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus",
                             "GetConnectionUnixProcessID", GLib.Variant("(s)", (service,)),
                             GLib.VariantType("(u)"), Gio.DBusCallFlags.NONE, 1000, None)[0]
    except GLib.Error:
        return None


def pid_de_l_icone(ident):
    """PID de l'appli dont l'icône (StatusNotifierItem) a cet Id, via le StatusNotifierWatcher de KDE."""
    try:
        items = bus.call_sync("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher",
                              "org.freedesktop.DBus.Properties", "Get",
                              GLib.Variant("(ss)", ("org.kde.StatusNotifierWatcher", "RegisteredStatusNotifierItems")),
                              GLib.VariantType("(v)"), Gio.DBusCallFlags.NONE, 1000, None)[0]
    except GLib.Error:
        return None
    for item in items:
        service, _, chemin = item.partition("/")
        try:
            item_id = bus.call_sync(service, "/" + chemin if chemin else "/StatusNotifierItem",
                                    "org.freedesktop.DBus.Properties", "Get",
                                    GLib.Variant("(ss)", ("org.kde.StatusNotifierItem", "Id")),
                                    GLib.VariantType("(v)"), Gio.DBusCallFlags.NONE, 500, None)[0]
        except GLib.Error:
            continue
        if item_id == ident:
            return pid_du_service(service)
    return None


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
    if c.get("cmd") in ("quitterIcone", "tuerIcone"):   # appli d'une icône de la zone de notification
        pid = pid_de_l_icone(str(c.get("id", "")))
        if pid and pid > 1:
            try:
                os.kill(pid, 15 if c["cmd"] == "quitterIcone" else 9)
            except OSError:
                pass
    elif c.get("cmd") == "creerBureau":
        bureaux_dbus("createDesktop", GLib.Variant("(us)", (int(c.get("position", 999)), str(c.get("nom", "")))))
    elif c.get("cmd") == "supprimerBureau":
        bureaux_dbus("removeDesktop", GLib.Variant("(s)", (str(c.get("id", "")),)))
    elif c.get("cmd") == "renommerBureau":
        bureaux_dbus("setDesktopName", GLib.Variant("(ss)", (str(c.get("id", "")), str(c.get("nom", "")))))
    elif c.get("cmd") == "tuer" and str(c.get("pid", "")).isdigit():   # forcer la fermeture (appli figée)
        pid = int(c["pid"])
        if pid > 1:
            try:
                os.kill(pid, 9)
            except OSError:
                pass
    elif c.get("cmd") == "versBureau":
        bureau = json.dumps(str(c.get("bureau", "")))
        executer_une_fois(
            f"var w = workspace.windowList().filter(function (w) {{ return w.internalId.toString() == {ident}; }})[0];"
            f" var d = workspace.desktops.filter(function (d) {{ return d.id == {bureau}; }})[0];"
            " if (w && d) w.desktops = [d];")
    elif c.get("cmd") == "montrerBureau":
        global reduites_bureau
        fenetres = (dernier_etat or {}).get("fenetres", [])
        bureau_actuel = (dernier_etat or {}).get("bureau", "")
        sur_bureau = [f for f in fenetres if not f.get("bureaux") or bureau_actuel in f.get("bureaux", [])]
        visibles = [f["id"] for f in sur_bureau if not f.get("reduite")]
        if visibles:
            reduites_bureau = reduites_bureau + visibles
            ids_js = json.dumps(visibles)
            executer_une_fois(
                f"var ids = {ids_js};"
                " workspace.windowList().forEach(function (w) {"
                " if (ids.indexOf(w.internalId.toString()) >= 0) w.minimized = true;"
                " });")
        elif reduites_bureau:
            ids_js = json.dumps(reduites_bureau)
            reduites_bureau = []
            executer_une_fois(
                f"var ids = {ids_js};"
                " workspace.windowList().forEach(function (w) {"
                " if (ids.indexOf(w.internalId.toString()) >= 0) w.minimized = false;"
                " });")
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
    try:
        commande(ligne)
    except GLib.Error as e:
        sys.stderr.write(f"pont : erreur DBus sur commande : {e.message}\n")
    return True


def appel(connexion, expediteur, chemin, interface, methode, params, invocation):
    global dernier_etat
    if methode == "Etat":
        # seul KWin (son script) a le droit de dire où sont les fenêtres
        proprietaire = etat = None
        try:
            proprietaire = bus.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus",
                                         "GetNameOwner", GLib.Variant("(s)", ("org.kde.KWin",)),
                                         GLib.VariantType("(s)"), Gio.DBusCallFlags.NONE, 2000, None).unpack()[0]
            etat = json.loads(params.unpack()[0])
        except (GLib.Error, ValueError):
            pass
        if proprietaire != expediteur or not isinstance(etat, dict) or etat.get("type") != "etat":
            sys.stderr.write("pont : état refusé, il ne vient pas de KWin ou n'est pas un état\n")
        else:
            dernier_etat = etat
            emettre(dernier_etat)
    elif methode == "Basculer":
        if params.unpack()[0] in PANNEAUX:
            emettre({"type": "basculer", "panneau": params.unpack()[0]})
    elif methode in ("Lanceur", "Tableau", "Reglages"):   # sans argument : appelables par ModifierOnlyShortcuts de KWin
        emettre({"type": "basculer", "panneau": methode.lower()})
    elif methode == "Renvoyer" and dernier_etat:
        emettre(dernier_etat)
    invocation.return_value(None)


possede_le_nom = False


def nom_obtenu(connexion, nom):
    global possede_le_nom
    possede_le_nom = True
    charger_script(SCRIPT, NOM_SCRIPT)


def nom_perdu(connexion, nom):
    # un nouveau pont (rechargement du shell) a pris la place : on part sans toucher à son script KWin
    global possede_le_nom
    possede_le_nom = False
    boucle.quit()


noeud = Gio.DBusNodeInfo.new_for_xml(INTERFACE)
bus.register_object("/Shell", noeud.interfaces[0], appel, None, None)
Gio.bus_own_name_on_connection(bus, "org.basti.shell",
                               Gio.BusNameOwnerFlags.ALLOW_REPLACEMENT | Gio.BusNameOwnerFlags.REPLACE,
                               nom_obtenu, nom_perdu)
GLib.io_add_watch(sys.stdin, GLib.IO_IN | GLib.IO_HUP, lire_stdin)

boucle = GLib.MainLoop()
GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, 15, lambda: (boucle.quit(), False)[1])
try:
    boucle.run()
finally:
    if possede_le_nom:
        decharger_script(NOM_SCRIPT)
