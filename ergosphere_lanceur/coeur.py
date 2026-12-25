"""Pont entre le lanceur et les programmes d'Ergosphère : l'outil `ergosphere` (cœur Rust) et la scène 3D.

Le lanceur ne calcule aucune physique : il demande à l'outil, qui est le même cœur que celui
de la scène. Ce qu'il affiche dans ses onglets est donc ce que les instruments montreront en vol.

Sécurité des appels : toujours une liste d'arguments (jamais de ligne de commande composée),
un délai, une sortie bornée ; les clés sont contrôlées et les nombres écrits par ce module.
"""
from __future__ import annotations

import json
import math
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
SORTIE_MAX = 1 << 20          # le catalogue entier tient en quelques kilo-octets
DELAI = 30                    # secondes : chaque calcul est immédiat
ROTATION_MAX = 0.998          # plafond de Thorne pour un trou noir entouré d'un disque
DEPARTS = ("orbite", "immobile", "chute")
NIVEAUX = (1, 2, 3)            # niveau du cours affiché en vol : l'idée, les formules, la formulation complète
MARGE = 1.02                  # on part un peu au-dessus de la limite, jamais dessus
_CLE = re.compile(r"[a-z0-9_]{1,40}")


def _exe(nom: str) -> str:
    return nom + (".exe" if sys.platform == "win32" else "")


def trouver_outil() -> Path | None:
    """L'outil `ergosphere` : variable ERGOSPHERE_OUTIL, paquet installé, puis compilation locale."""
    candidats = [os.environ.get("ERGOSPHERE_OUTIL"), RACINE / "bin" / _exe("ergosphere"),
                 RACINE / "target" / "release" / _exe("ergosphere")]
    for c in candidats:
        if c and Path(c).is_file():
            return Path(c)
    return None


def trouver_jeu() -> list[str] | None:
    """Commande de la scène 3D : exécutable exporté s'il existe, sinon Godot sur le projet."""
    exporte = os.environ.get("ERGOSPHERE_JEU")
    if exporte and Path(exporte).is_file():
        return [exporte]
    dossier = RACINE / "jeu_exporte"
    for nom in (_exe("ergosphere_3d"), "ergosphere_3d.x86_64", "ergosphere_3d.arm64",
                "Ergosphere3D.app/Contents/MacOS/Ergosphere3D"):
        if (dossier / nom).is_file():
            return [str(dossier / nom)]
    godot = shutil.which("godot") or shutil.which("godot4")
    if godot and (RACINE / "jeu" / "project.godot").is_file():
        return [godot, "--path", str(RACINE / "jeu")]
    return None


def _nombre(x: float) -> str:
    """Écriture d'un nombre pour l'outil et la scène : point décimal, jamais de signe ni d'option."""
    x = float(x)
    if not math.isfinite(x) or x < 0.0:
        raise ValueError("nombre hors domaine")
    return repr(x)


def _appeler(arguments: list[str]) -> dict:
    """Lance l'outil et rend son JSON. Toute anomalie devient {"ok": False, "code": …}.

    Codes : outil_absent, delai, format (sortie illisible), refus (l'outil a répondu non :
    son message, en clair, est dans "message").
    """
    outil = trouver_outil()
    if outil is None:
        return {"ok": False, "code": "outil_absent"}
    options = {}
    if sys.platform == "win32":
        options["creationflags"] = 0x08000000      # CREATE_NO_WINDOW : pas de console fugitive
    try:
        fait = subprocess.run([str(outil), *arguments], capture_output=True, timeout=DELAI,
                              check=False, stdin=subprocess.DEVNULL, **options)
    except subprocess.TimeoutExpired:
        return {"ok": False, "code": "delai"}
    except OSError:
        return {"ok": False, "code": "outil_absent"}
    if fait.returncode != 0:
        return {"ok": False, "code": "refus",
                "message": fait.stderr[:500].decode("utf-8", errors="replace").strip()}
    if len(fait.stdout) > SORTIE_MAX:
        return {"ok": False, "code": "format"}
    try:
        resultat = json.loads(fait.stdout.decode("utf-8"))
    except (ValueError, UnicodeDecodeError):
        return {"ok": False, "code": "format"}
    if not isinstance(resultat, dict):
        return {"ok": False, "code": "format"}
    resultat.setdefault("ok", True)
    return resultat


def profil_machine() -> dict:
    """Relevé de la machine par le cœur ({} si l'outil manque)."""
    r = _appeler(["hote"])
    return r if isinstance(r.get("hote"), dict) and isinstance(r.get("reglage"), dict) else {}


def catalogue() -> dict:
    """Astres et destinations du cœur : {"ok": True, "astres": [...], "destinations": [...]}."""
    r = _appeler(["astres"])
    if r.get("ok") and not (isinstance(r.get("astres"), list) and isinstance(r.get("destinations"), list)):
        return {"ok": False, "code": "format"}
    return r


def situation(cle: str, rayon: float, rotation: float | None = None) -> dict:
    """Ce qu'on subit, immobile, au rayon donné (en GM/c²) de l'astre."""
    if not _CLE.fullmatch(str(cle)):
        return {"ok": False, "code": "refus", "message": ""}
    try:
        arguments = ["situation", cle, _nombre(rayon)]
        if rotation is not None:
            arguments.append(_nombre(min(rotation, ROTATION_MAX)))
    except (TypeError, ValueError):
        return {"ok": False, "code": "refus", "message": ""}
    return _appeler(arguments)


def voyage(cible: str | float, acceleration_g: float, survol: bool = False, ejection: float = 1.0) -> dict:
    """Voyage à accélération constante vers une destination du catalogue (clé) ou une distance
    libre (nombre d'années-lumière). `ejection` : vitesse d'éjection du moteur, en fraction de c."""
    try:
        if isinstance(cible, str):
            if not _CLE.fullmatch(cible):
                raise ValueError("clé")
        else:
            cible = _nombre(cible)
        arguments = ["voyage", cible, _nombre(acceleration_g)]
        if survol:
            arguments.append("survol")
        arguments.append(_nombre(ejection))
    except (TypeError, ValueError):
        return {"ok": False, "code": "refus", "message": ""}
    return _appeler(arguments)


# ----------------------------------------------------------------------------- limites du départ
# Deux formules fermées de la métrique de Kerr (plan équatorial, sens de la rotation), pour borner
# le rayon de départ sans interroger l'outil à chaque cran de la molette. Un test les compare aux
# valeurs du cœur : elles ne peuvent pas s'en écarter sans qu'on le sache.
def horizon(rotation: float) -> float:
    """Rayon de l'horizon d'un trou noir de rotation a, en GM/c²."""
    a = min(abs(rotation), 1.0)
    return 1.0 + math.sqrt(1.0 - a * a)


def orbite_photons(rotation: float) -> float:
    """Rayon de l'orbite circulaire de la lumière (sens de la rotation), en GM/c²."""
    a = min(abs(rotation), 1.0)
    return 2.0 * (1.0 + math.cos(2.0 / 3.0 * math.acos(-a)))


def rayon_minimal(astre: dict, depart: str, rotation: float | None = None) -> float:
    """Plus petit rayon de départ admis (GM/c²) : au-dessus de la surface, ou, pour un trou noir,
    de ce que le départ choisi exige (hors de l'ergosphère pour rester immobile, au-dessus de
    l'orbite de la lumière pour une orbite circulaire, au-dessus de l'horizon pour une chute)."""
    surface = float(astre.get("rayon_geometrique") or 0.0)
    if astre.get("genre") != "trou_noir":
        return max(1.05 * surface, 0.1)
    a = float(astre.get("rotation") or 0.0) if rotation is None else float(rotation)
    if depart == "immobile":
        limite = 2.0            # bord de l'ergosphère dans le plan équatorial, quelle que soit la rotation
    elif depart == "orbite":
        limite = orbite_photons(a)
    else:
        limite = horizon(a)
    return MARGE * limite


def _communs(qualite: int | None, niveau: int | None) -> list[str]:
    """Arguments partagés par le vol et le voyage : qualité de l'image, niveau du cours."""
    arguments = []
    if qualite is not None:
        arguments.append(f"--qualite={max(0, min(2, int(qualite)))}")
    if niveau is not None:
        if niveau not in NIVEAUX:
            raise ValueError("niveau invalide")
        arguments.append(f"--niveau={int(niveau)}")
    return arguments


def commande_croisiere(destination: str, acceleration_g: float = 1.0, langue: str = "fr",
                       masse_tonnes: float = 1000.0, qualite: int | None = None,
                       niveau: int | None = None) -> list[str] | None:
    """Ligne de commande de la scène 3D en mode voyage : accélération constante vers une destination
    du catalogue, retournement à mi-parcours (None si la scène manque de cette installation).

    La scène ne sait faire que ce voyage-là : ni distance libre, ni survol. Lève ValueError si un
    réglage est hors domaine.
    """
    if not _CLE.fullmatch(str(destination)) or langue not in ("fr", "en"):
        raise ValueError("réglage invalide")
    if not float(acceleration_g) > 0.0:
        raise ValueError("accélération hors domaine")
    arguments = ["--", f"--croisiere={destination}", f"--g={_nombre(acceleration_g)}",
                 f"--langue={langue}", f"--masse={_nombre(masse_tonnes)}", *_communs(qualite, niveau)]
    jeu = trouver_jeu()
    if jeu is None:
        return None
    return [*jeu, *arguments]


FIGURES_LENTILLE = ("croix", "anneau", "arc", "double", "simple")


def commande_lentille(figure: str = "croix", langue: str = "fr", niveau: int | None = None) -> list[str] | None:
    """Ligne de commande de la scène « lentille gravitationnelle » (None si la scène manque).

    Lève ValueError si un réglage est hors domaine.
    """
    if figure not in FIGURES_LENTILLE or langue not in ("fr", "en"):
        raise ValueError("réglage invalide")
    arguments = ["--", f"--lentille={figure}", f"--langue={langue}", *_communs(None, niveau)]
    jeu = trouver_jeu()
    if jeu is None:
        return None
    return [*jeu, *arguments]


def commande_visite(langue: str = "fr") -> list[str] | None:
    """Ligne de commande de la visite guidée : rien à piloter (None si la scène manque)."""
    if langue not in ("fr", "en"):
        raise ValueError("réglage invalide")
    jeu = trouver_jeu()
    if jeu is None:
        return None
    return [*jeu, "--", "--visite", f"--langue={langue}"]


def commande_ecole(langue: str = "fr") -> list[str] | None:
    """Ligne de commande de l'école de pilotage : huit leçons autour de Sagittarius A* (None si la scène manque)."""
    if langue not in ("fr", "en"):
        raise ValueError("réglage invalide")
    jeu = trouver_jeu()
    if jeu is None:
        return None
    return [*jeu, "--", "--ecole", f"--langue={langue}"]


def commande_jeu(astre: str, depart: str = "orbite", r0: float = 30.0, rotation: float | None = None,
                 langue: str = "fr", masse_tonnes: float = 1000.0, qualite: int | None = None,
                 disque_froid: bool | None = None, vitesse: float | None = None,
                 inclinaison: float | None = None, niveau: int | None = None) -> list[str] | None:
    """Ligne de commande complète de la scène 3D (None si elle manque de cette installation).

    Lève ValueError si un réglage est hors domaine : rien d'invalide ne part vers la scène.
    """
    if not _CLE.fullmatch(str(astre)) or depart not in DEPARTS or langue not in ("fr", "en"):
        raise ValueError("réglage invalide")
    arguments = ["--", f"--astre={astre}", f"--depart={depart}", f"--r0={_nombre(r0)}",
                 f"--langue={langue}", f"--masse={_nombre(masse_tonnes)}"]
    if rotation is not None:
        arguments.append(f"--rotation={_nombre(min(rotation, ROTATION_MAX))}")
    if inclinaison is not None:
        arguments.append(f"--inclinaison={repr(float(max(-90.0, min(90.0, inclinaison))))}")
    arguments += _communs(qualite, niveau)
    # Sans consigne, la scène montre le disque à sa température calculée.
    if disque_froid is not None:
        arguments.append("--disque=froid" if disque_froid else "--disque=reel")
    if vitesse is not None:
        if not 0.0 <= float(vitesse) < 1.0:
            raise ValueError("vitesse hors domaine")
        arguments.append(f"--vitesse={_nombre(vitesse)}")
    jeu = trouver_jeu()
    if jeu is None:
        return None
    return [*jeu, *arguments]
