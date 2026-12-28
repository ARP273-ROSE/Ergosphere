"""Textes du lanceur d'Ergosphère en français et en anglais, langue détectée automatiquement.

Porte aussi l'écriture des nombres : virgule décimale en français, point en anglais, puissances
de dix lisibles (1,3 × 10¹²), durées et longueurs dans une unité qui parle.

Règles (celles du kit des applications) :
* chaque clé existe dans les deux langues — un test l'exige ;
* les champs de format ({n}, {nom}…) sont les mêmes d'une langue à l'autre,
  sinon le texte lèverait une erreur à l'exécution, chez l'utilisateur ;
* une clé manquante retombe sur l'anglais, puis sur la clé elle-même :
  un texte non traduit est un défaut cosmétique, un bouton vide est une panne.

Ce module ne dépend pas de Qt.
"""
from __future__ import annotations

import math
import os
import sys

LANGUES = ("fr", "en")
_langue = None


def detecter() -> str:
    """Langue d'AFFICHAGE du système (pas celle des formats de date).

    Windows : GetUserDefaultUILanguage (la locale de format peut être
    britannique chez un francophone, et inversement). macOS : la liste
    AppleLanguages des préférences globales, lue sans lancer de commande.
    Linux : variables d'environnement.
    """
    for var in ("LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG"):
        val = os.environ.get(var, "")
        if val and val not in ("C", "POSIX") and not val.startswith("C."):
            return "fr" if val.lower().startswith("fr") else "en"
    if sys.platform == "win32":
        try:
            import ctypes
            langid = ctypes.windll.kernel32.GetUserDefaultUILanguage()
            return "fr" if (langid & 0x3FF) == 0x0C else "en"
        except Exception:
            pass
    if sys.platform == "darwin":
        try:
            import plistlib
            from pathlib import Path
            chemin = Path.home() / "Library" / "Preferences" / ".GlobalPreferences.plist"
            with open(chemin, "rb") as f:
                langues = plistlib.load(f).get("AppleLanguages") or []
            if langues:
                return "fr" if str(langues[0]).lower().startswith("fr") else "en"
        except Exception:
            pass
    return "en"


def definir_langue(code: str | None) -> str:
    """Fixe la langue ('fr', 'en', ou None/'auto' pour la détection)."""
    global _langue
    _langue = code if code in LANGUES else detecter()
    return _langue


def langue() -> str:
    return _langue or definir_langue(None)


def tr(cle: str, **champs) -> str:
    textes = TEXTES.get(cle)
    if not textes:
        return cle
    modele = textes.get(langue()) or textes.get("en") or cle
    try:
        return modele.format(**champs) if champs else modele
    except (KeyError, IndexError, ValueError):
        return modele


def pluriel(n: int, cle_un: str, cle_plusieurs: str, **champs) -> str:
    return tr(cle_un if n == 1 else cle_plusieurs, n=n, **champs)


# ----------------------------------------------------------------------------- nombres
_EXPOSANTS = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
ABSENT = "—"
ANNEE = 365.25 * 86400.0          # année julienne, en secondes
ANNEE_LUMIERE = 9.4607304725808e15  # mètres
UNITE_ASTRONOMIQUE = 1.495978707e11


def _local(texte: str) -> str:
    """Passe une écriture « 1,234.5 » à la langue courante (espace fine et virgule en français)."""
    if langue() == "fr":
        return texte.replace(",", " ").replace(".", ",")
    return texte


def nombre(x, chiffres: int = 3) -> str:
    """Écrit un nombre avec `chiffres` chiffres significatifs, dans la langue courante.

    Entre un millième et un million : écriture ordinaire (12,5 ; 0,034 ; 26 996). Au-delà :
    puissance de dix lisible (1,3 × 10¹²). Une valeur absente ou non finie donne un tiret.
    """
    try:
        x = float(x)
    except (TypeError, ValueError):
        return ABSENT
    if not math.isfinite(x):
        return ABSENT
    if x == 0.0:
        return "0"
    chiffres = max(1, int(chiffres))
    mantisse, _, exposant = f"{x:.{chiffres - 1}e}".partition("e")
    e = int(exposant)
    if -3 <= e < 6:
        if e >= chiffres - 1:
            texte = f"{round(x):,d}"                      # un entier s'écrit en entier
        else:
            texte = f"{x:,.{chiffres - 1 - e}f}"
            if "." in texte:
                texte = texte.rstrip("0").rstrip(".")
        return _local(texte)
    if "." in mantisse:
        mantisse = mantisse.rstrip("0").rstrip(".")
    puissance = "10" + str(e).translate(_EXPOSANTS)
    if mantisse in ("1", "-1"):
        return ("-" if x < 0 else "") + puissance
    return f"{_local(mantisse)} × {puissance}"


def duree(secondes) -> str:
    """Écrit une durée dans l'unité qui parle : de la milliseconde au milliard d'années."""
    try:
        s = float(secondes)
    except (TypeError, ValueError):
        return ABSENT
    if not math.isfinite(s) or s < 0.0:
        return ABSENT
    if s < 1.0:
        return tr("duree.ms", n=nombre(s * 1000.0))
    if s < 120.0:
        return tr("duree.s", n=nombre(s))
    if s < 48 * 3600.0:
        total = round(s)
        h, m, sec = total // 3600, total % 3600 // 60, total % 60
        morceaux = [f"{h} h" if h else "", f"{m} min" if m else "", f"{sec} s" if sec and h < 10 else ""]
        return " ".join(p for p in morceaux if p)
    if s < 2 * ANNEE:
        return tr("duree.jours", n=nombre(s / 86400.0))
    ans = s / ANNEE
    if ans < 1e6:
        return tr("duree.ans", n=nombre(ans))
    if ans < 1e9:
        return tr("duree.millions", n=nombre(ans / 1e6))
    return tr("duree.milliards", n=nombre(ans / 1e9))


def longueur(metres) -> str:
    """Écrit une longueur dans l'unité qui parle : du millimètre à l'année-lumière."""
    try:
        m = float(metres)
    except (TypeError, ValueError):
        return ABSENT
    if not math.isfinite(m) or m < 0.0:
        return ABSENT
    if m < 0.01:
        return tr("longueur.mm", n=nombre(m * 1000.0))
    if m < 1.0:
        return tr("longueur.cm", n=nombre(m * 100.0))
    if m < 1000.0:
        return tr("longueur.m", n=nombre(m))
    if m < 0.1 * UNITE_ASTRONOMIQUE:
        return tr("longueur.km", n=nombre(m / 1000.0))
    if m < 0.1 * ANNEE_LUMIERE:
        return tr("longueur.ua", n=nombre(m / UNITE_ASTRONOMIQUE))
    return tr("unite.al", n=nombre(m / ANNEE_LUMIERE))



TEXTES: dict[str, dict[str, str]] = {
    # ------------------------------------------------------------------ fenêtre
    "app.sous_titre": {"fr": "Simulateur de vol relativiste", "en": "Relativistic flight simulator"},
    "onglet.vol": {"fr": "Vol", "en": "Flight"},
    "onglet.voyage": {"fr": "Voyage", "en": "Journey"},
    "onglet.situation": {"fr": "Situation", "en": "Situation"},
    "onglet.lentille": {"fr": "Lentille", "en": "Lens"},
    "lentille.reglages": {"fr": "La figure de départ", "en": "The starting figure"},
    "lentille.figure": {"fr": "Figure", "en": "Figure"},
    "lentille.figure.croix": {"fr": "Croix d'Einstein (quatre images)", "en": "Einstein cross (four images)"},
    "lentille.figure.anneau": {"fr": "Anneau d'Einstein", "en": "Einstein ring"},
    "lentille.figure.arc": {"fr": "Arc géant", "en": "Giant arc"},
    "lentille.figure.double": {"fr": "Image double", "en": "Double image"},
    "lentille.figure.simple": {"fr": "Image simple, peu déformée", "en": "Single image, slightly distorted"},
    "lentille.resultat": {"fr": "Ce qu'on y voit", "en": "What it shows"},
    "lentille.texte": {
        "fr": "<p>Une galaxie placée devant un quasar lointain dévie sa lumière : selon l'alignement et la forme "
              "de la galaxie, le quasar apparaît en <b>anneau</b>, en <b>croix</b> de quatre images, en <b>arc</b> "
              "ou en image double.</p><p>Dans la scène, on déplace le quasar avec les flèches et on aplatit la "
              "galaxie : les images glissent, fusionnent et disparaissent par paires en franchissant la "
              "<b>caustique</b>, tracée dans le plan de la source.</p><p>Calcul : équation de la lentille mince, "
              "ellipsoïde isotherme singulier. Modèle réel : la Croix d'Einstein, Q2237+0305.</p>",
        "en": "<p>A galaxy in front of a distant quasar bends its light: depending on the alignment and on the "
              "shape of the galaxy, the quasar appears as a <b>ring</b>, a <b>cross</b> of four images, an "
              "<b>arc</b> or a double image.</p><p>In the scene you move the quasar with the arrow keys and "
              "flatten the galaxy: the images slide, merge and vanish in pairs when crossing the <b>caustic</b>, "
              "drawn in the source plane.</p><p>Computation: thin-lens equation, singular isothermal ellipsoid. "
              "Real example: the Einstein Cross, Q2237+0305.</p>"},
    "bouton.visite": {"fr": "Visite guidée (rien à piloter)", "en": "Guided tour (nothing to fly)"},
    "bouton.visite.aide": {"fr": "Neuf étapes commentées à l'écran ; Espace passe à la suivante.",
                           "en": "Nine steps with on-screen captions; Space moves to the next."},
    "etat.visite_lancee": {"fr": "Visite guidée ouverte", "en": "Guided tour opened"},
    "bouton.ecole": {"fr": "École de pilotage (huit leçons)", "en": "Flight school (eight lessons)"},
    "bouton.ecole.aide": {"fr": "Freiner pour descendre, accélérer pour monter, s'échapper, franchir l'horizon : un but à la fois.",
                          "en": "Brake to go down, speed up to climb, escape, cross the horizon: one goal at a time."},
    "etat.ecole_lancee": {"fr": "École de pilotage ouverte", "en": "Flight school opened"},
    "bouton.observer": {"fr": "Observer", "en": "Observe"},
    "etat.lentille_lancee": {"fr": "Lentille gravitationnelle ouverte", "en": "Gravitational lens opened"},
    # ------------------------------------------------------------------ astres
    "astres.titre": {"fr": "Astres", "en": "Bodies"},
    "astres.chargement": {"fr": "Lecture du catalogue…", "en": "Reading the catalogue…"},
    "astre.resume": {"fr": "{genre} · {masse}", "en": "{genre} · {masse}"},
    "astre.masse": {"fr": "{n} M☉", "en": "{n} M☉"},
    "genre.planete": {"fr": "planète", "en": "planet"},
    "genre.etoile": {"fr": "étoile", "en": "star"},
    "genre.naine_blanche": {"fr": "naine blanche", "en": "white dwarf"},
    "genre.etoile_neutrons": {"fr": "étoile à neutrons", "en": "neutron star"},
    "genre.trou_noir": {"fr": "trou noir", "en": "black hole"},
    "fiche.genre": {"fr": "Nature", "en": "Kind"},
    "fiche.masse": {"fr": "Masse", "en": "Mass"},
    "fiche.masse.valeur": {"fr": "{n} fois celle du Soleil", "en": "{n} times that of the Sun"},
    "fiche.rayon": {"fr": "Rayon", "en": "Radius"},
    "fiche.horizon": {"fr": "Rayon de l'horizon", "en": "Horizon radius"},
    "fiche.unite": {"fr": "Unité de longueur GM/c²", "en": "Length unit GM/c²"},
    "fiche.rotation": {"fr": "Rotation", "en": "Spin"},
    "fiche.rotation.valeur": {"fr": "{a} (0 : aucune ; 1 : la plus rapide possible)", "en": "{a} (0: none; 1: fastest possible)"},
    "fiche.temperature": {"fr": "Température de surface", "en": "Surface temperature"},
    "fiche.distance": {"fr": "Distance au Soleil", "en": "Distance from the Sun"},
    "fiche.disque": {"fr": "Disque de matière chaude", "en": "Disc of hot matter"},
    "fiche.source": {"fr": "Source", "en": "Source"},
    "fiche.reserve": {"fr": "Certaines valeurs de cet astre sont incertaines, estimées ou choisies pour l'illustration : la source le précise.",
                      "en": "Some values for this body are uncertain, estimated or chosen for illustration: see the source."},
    "unite.kelvin": {"fr": "{n} K", "en": "{n} K"},
    "unite.al": {"fr": "{n} années-lumière", "en": "{n} light-years"},
    "longueur.mm": {"fr": "{n} mm", "en": "{n} mm"},
    "longueur.cm": {"fr": "{n} cm", "en": "{n} cm"},
    "longueur.m": {"fr": "{n} m", "en": "{n} m"},
    "longueur.km": {"fr": "{n} km", "en": "{n} km"},
    "longueur.ua": {"fr": "{n} fois la distance Terre-Soleil", "en": "{n} times the Earth-Sun distance"},
    "duree.ms": {"fr": "{n} ms", "en": "{n} ms"},
    "duree.s": {"fr": "{n} s", "en": "{n} s"},
    "duree.jours": {"fr": "{n} jours", "en": "{n} days"},
    "duree.ans": {"fr": "{n} ans", "en": "{n} years"},
    "duree.millions": {"fr": "{n} millions d'années", "en": "{n} million years"},
    "duree.milliards": {"fr": "{n} milliards d'années", "en": "{n} billion years"},
    # ------------------------------------------------------------------ onglet Vol
    "vol.reglages": {"fr": "Départ", "en": "Start"},
    "vol.depart": {"fr": "Situation de départ", "en": "Starting situation"},
    "depart.orbite": {"fr": "En orbite circulaire", "en": "On a circular orbit"},
    "depart.immobile": {"fr": "Immobile (moteur allumé pour tenir)", "en": "Hovering (engine on to hold position)"},
    "depart.chute": {"fr": "En chute libre depuis le lointain", "en": "In free fall from far away"},
    "vol.rayon": {"fr": "Rayon de départ", "en": "Starting radius"},
    "unite.gmc2": {"fr": " GM/c²", "en": " GM/c²"},
    "vol.rayon.aide.astre": {"fr": "soit {longueur} du centre · surface à {surface} GM/c²",
                             "en": "i.e. {longueur} from the centre · surface at {surface} GM/c²"},
    "vol.rayon.aide.trou": {"fr": "soit {longueur} du centre · horizon à {horizon} GM/c² · minimum pour ce départ : {mini}",
                            "en": "i.e. {longueur} from the centre · horizon at {horizon} GM/c² · minimum for this start: {mini}"},
    "vol.rotation": {"fr": "Rotation du trou noir", "en": "Black hole spin"},
    "vol.rotation.aide": {"fr": "De 0 (aucune) à 0,998 (la plus rapide admise). La valeur proposée est celle du catalogue.",
                          "en": "From 0 (none) to 0.998 (fastest allowed). The suggested value is the catalogue one."},
    "vol.rotation.sans_objet": {"fr": "Réglable pour un trou noir seulement.", "en": "Adjustable for a black hole only."},
    "vol.masse": {"fr": "Masse du vaisseau", "en": "Ship mass"},
    "unite.tonnes": {"fr": " t", "en": " t"},
    "vol.qualite": {"fr": "Qualité de l'image", "en": "Image quality"},
    "qualite.auto": {"fr": "Automatique", "en": "Automatic"},
    "qualite.auto.classe": {"fr": "Automatique ({classe})", "en": "Automatic ({classe})"},
    "qualite.0": {"fr": "Légère", "en": "Light"},
    "qualite.1": {"fr": "Moyenne", "en": "Medium"},
    "qualite.2": {"fr": "Complète", "en": "Full"},
    "vol.niveau": {"fr": "Niveau du cours", "en": "Course level"},
    "vol.niveau.aide": {"fr": "Le cours affiché pendant le vol : l'idée en mots simples, les formules, ou la formulation complète.",
                        "en": "The course shown during the flight: the idea in plain words, the formulas, or the full formulation."},
    "niveau.1": {"fr": "1 · L'idée", "en": "1 · The idea"},
    "niveau.2": {"fr": "2 · Les formules", "en": "2 · The formulas"},
    "niveau.3": {"fr": "3 · La formulation complète", "en": "3 · The full formulation"},
    "vol.disque_froid": {"fr": "Disque montré à 9 000 K (pédagogique)", "en": "Disc shown at 9,000 K (educational)"},
    "vol.disque_froid.aide": {"fr": "Montre le disque à une température où l'œil distingue ses couleurs. Le vrai disque est bien plus chaud.",
                              "en": "Shows the disc at a temperature where the eye can tell its colours. The real disc is far hotter."},
    "bouton.lancer": {"fr": "Lancer", "en": "Launch"},
    "machine.resume": {"fr": "Cette machine : {systeme} {architecture} · {fils} fils d'exécution · {memoire}",
                       "en": "This machine: {systeme} {architecture} · {fils} threads · {memoire}"},
    "machine.memoire": {"fr": "{n} Gio de mémoire", "en": "{n} GiB of memory"},
    "machine.memoire.inconnue": {"fr": "mémoire inconnue", "en": "memory unknown"},
    "machine.inconnue": {"fr": "Le cœur de calcul n'a pas pu être interrogé.", "en": "The computing core could not be queried."},
    # ------------------------------------------------------------------ erreurs
    "erreur.outil_absent": {"fr": "Le cœur de calcul d'Ergosphère est absent de cette installation. Réinstallez l'application.",
                            "en": "The Ergosphère computing core is missing from this installation. Reinstall the application."},
    "erreur.delai": {"fr": "Le calcul a pris trop de temps.", "en": "The computation took too long."},
    "erreur.format": {"fr": "Le cœur de calcul a rendu une réponse illisible.", "en": "The computing core returned an unreadable answer."},
    "erreur.refus": {"fr": "Ces valeurs sont hors du domaine du calcul.", "en": "These values are outside the range of the computation."},
    "erreur.reglage": {"fr": "Un réglage du départ est hors domaine.", "en": "A start setting is out of range."},
    "erreur.jeu_absent": {"fr": "La scène 3D est absente de cette installation : ni programme exporté, ni Godot. Réinstallez l'application.",
                          "en": "The 3D scene is missing from this installation: neither an exported program nor Godot. Reinstall the application."},
    "erreur.jeu_echec": {"fr": "La scène 3D n'a pas pu démarrer.", "en": "The 3D scene could not start."},
    "etat.jeu_lance": {"fr": "Vol lancé : {nom}", "en": "Flight started: {nom}"},
    "etat.jeu_fini": {"fr": "Vol terminé.", "en": "Flight ended."},
    "etat.jeu_plante": {"fr": "La scène 3D s'est arrêtée sur une erreur (code {code}).",
                        "en": "The 3D scene stopped on an error (code {code})."},
    # ------------------------------------------------------------------ onglet Voyage
    "voyage.reglages": {"fr": "Le voyage", "en": "The journey"},
    "voyage.resultat": {"fr": "Ce que cela donne", "en": "What it gives"},
    "voyage.destination": {"fr": "Destination", "en": "Destination"},
    "voyage.libre": {"fr": "Distance libre", "en": "Free distance"},
    "voyage.distance": {"fr": "Distance", "en": "Distance"},
    "unite.al.suffixe": {"fr": " années-lumière", "en": " light-years"},
    "voyage.acceleration": {"fr": "Accélération", "en": "Acceleration"},
    "voyage.acceleration.aide": {"fr": "1 g : celle de la pesanteur sur Terre. On se sent alors à bord comme chez soi.",
                                 "en": "1 g: that of gravity on Earth. On board, you then feel as at home."},
    "unite.g": {"fr": " g", "en": " g"},
    "voyage.profil": {"fr": "Profil", "en": "Profile"},
    "profil.retournement": {"fr": "Arrêt à l'arrivée (retournement à mi-chemin)", "en": "Stop on arrival (flip at mid-course)"},
    "profil.survol": {"fr": "Survol (on accélère jusqu'au bout)", "en": "Fly-by (accelerating all the way)"},
    "voyage.moteur": {"fr": "Moteur", "en": "Engine"},
    "moteur.photons": {"fr": "Fusée à photons (éjection à 1 c)", "en": "Photon rocket (exhaust at 1 c)"},
    "moteur.fusion": {"fr": "Fusion (éjection à 0,1 c)", "en": "Fusion (exhaust at 0.1 c)"},
    "moteur.libre": {"fr": "Valeur libre", "en": "Free value"},
    "voyage.ejection": {"fr": "Vitesse d'éjection", "en": "Exhaust speed"},
    "unite.c": {"fr": " c", "en": " c"},
    "bouton.partir": {"fr": "Partir", "en": "Depart"},
    "partir.pret": {"fr": "Fait le voyage dans la scène 3D, temps accéléré, avec les réglages de qualité et de niveau de l'onglet Vol.",
                    "en": "Makes the journey in the 3D scene, time sped up, with the quality and level settings of the Flight tab."},
    "partir.libre": {"fr": "La scène 3D ne fait le voyage que vers une destination de la liste : choisissez-en une pour partir.",
                     "en": "The 3D scene only makes the journey to a destination from the list: pick one to depart."},
    "partir.survol": {"fr": "La scène 3D ne fait que le voyage avec arrêt à l'arrivée : choisissez ce profil pour partir.",
                      "en": "The 3D scene only makes the journey that stops on arrival: pick that profile to depart."},
    "partir.en_cours": {"fr": "La scène 3D est déjà ouverte.", "en": "The 3D scene is already open."},
    "etat.voyage_lance": {"fr": "Voyage lancé : {nom}", "en": "Journey started: {nom}"},
    "v.trajet.retournement": {"fr": "<b>{distance}</b> à parcourir en accélérant sans cesse à <b>{g} g</b> jusqu'à mi-chemin, puis en freinant de même pour s'arrêter à l'arrivée.",
                              "en": "<b>{distance}</b> to cover, accelerating steadily at <b>{g} g</b> up to mid-course, then braking just as hard to stop on arrival."},
    "v.trajet.survol": {"fr": "<b>{distance}</b> à parcourir en accélérant sans cesse à <b>{g} g</b>, sans freiner : on passe devant la destination sans s'arrêter.",
                        "en": "<b>{distance}</b> to cover, accelerating steadily at <b>{g} g</b> without braking: the ship flies past the destination without stopping."},
    "v.bord": {"fr": "À bord, le voyage dure <b>{duree}</b>.", "en": "On board, the journey lasts <b>{duree}</b>."},
    "v.depart": {"fr": "Pour ceux qui sont restés au départ, il dure <b>{duree}</b>.",
                 "en": "For those who stayed behind, it lasts <b>{duree}</b>."},
    "v.vitesse": {"fr": "Vitesse la plus grande atteinte : <b>{vitesse}</b>. À ce moment, pendant qu'une horloge du départ avance de {gamma} secondes, celle du bord avance d'une seconde.",
                  "en": "Highest speed reached: <b>{vitesse}</b>. At that moment, while a clock left behind advances by {gamma} seconds, the one on board advances by one second."},
    "vitesse.proche": {"fr": "c × (1 − {x})", "en": "c × (1 − {x})"},
    "vitesse.pourcent": {"fr": "{n} % de la vitesse de la lumière", "en": "{n}% of the speed of light"},
    "vitesse.kms": {"fr": "{n} km/s", "en": "{n} km/s"},
    "v.masse": {"fr": "Avec un moteur qui éjecte sa matière à {ejection} c, il faut partir avec <b>{rapport} tonnes</b> pour chaque tonne à l'arrivée, carburant compris.",
                "en": "With an engine that throws its exhaust out at {ejection} c, the ship must leave with <b>{rapport} tonnes</b> for each tonne on arrival, fuel included."},
    "v.energie.mouvement": {"fr": "Énergie de mouvement d'une tonne à la vitesse la plus grande : <b>{energie}</b>.",
                            "en": "Energy of motion of one tonne at the highest speed: <b>{energie}</b>."},
    "v.energie.carburant": {"fr": "Énergie du carburant pour chaque tonne à l'arrivée : <b>{energie}</b>.",
                            "en": "Fuel energy for each tonne on arrival: <b>{energie}</b>."},
    "energie.repere": {"fr": "{joules} J = {fois} × {repere}", "en": "{joules} J = {fois} × {repere}"},
    "energie.seule": {"fr": "{joules} J", "en": "{joules} J"},
    "v.fond": {"fr": "Droit devant, le rayonnement fossile de l'univers, à 2,7 K au repos, est vu à <b>{t} K</b>.",
               "en": "Straight ahead, the relic radiation of the universe, at 2.7 K at rest, is seen at <b>{t} K</b>."},
    "v.expansion": {"fr": "Attention : à cette distance, l'expansion de l'univers ne peut pas être négligée. Ce calcul l'ignore : ses durées ne valent que comme ordre de grandeur.",
                    "en": "Warning: at this distance, the expansion of the universe cannot be neglected. This computation ignores it: its durations are only orders of magnitude."},
    "v.source": {"fr": "Distance retenue : {source}.", "en": "Distance used: {source}."},
    # ------------------------------------------------------------------ onglet Situation
    "situation.reglages": {"fr": "Le lieu", "en": "The place"},
    "situation.resultat": {"fr": "Ce qu'on y subit, immobile", "en": "What you endure there, hovering"},
    "situation.astre": {"fr": "Astre", "en": "Body"},
    "situation.rayon": {"fr": "Distance au centre", "en": "Distance from the centre"},
    "s.lieu": {"fr": "{nom} : à <b>{r} GM/c²</b> du centre, soit {longueur}.",
               "en": "{nom}: at <b>{r} GM/c²</b> from the centre, i.e. {longueur}."},
    "s.poussee": {"fr": "Pour rester immobile ici, le moteur doit pousser en permanence à <b>{g} g</b> (sur Terre, on pèse 1 g).",
                  "en": "To hover here, the engine must push steadily at <b>{g} g</b> (on Earth, you weigh 1 g)."},
    "s.maree": {"fr": "Entre la tête et les pieds (1,80 m), la marée étire le corps de <b>{g} g</b> : {verdict}.",
                "en": "Between head and feet (1.80 m), the tide stretches the body by <b>{g} g</b>: {verdict}."},
    "maree.0": {"fr": "on ne sent rien", "en": "you feel nothing"},
    "maree.1": {"fr": "on sent un étirement, sans danger", "en": "you feel a stretch, harmless"},
    "maree.2": {"fr": "très pénible, dangereux si cela dure", "en": "very painful, dangerous if it lasts"},
    "maree.3": {"fr": "aucun corps humain n'y résiste", "en": "no human body withstands it"},
    "s.liberation": {"fr": "Vitesse de libération, celle qu'il faut pour repartir sans moteur : <b>{vitesse}</b>.",
                     "en": "Escape velocity, the speed needed to leave without an engine: <b>{vitesse}</b>."},
    "s.horloge": {"fr": "Une heure passée ici = <b>{duree}</b> pour ceux qui sont restés au loin.",
                  "en": "One hour spent here = <b>{duree}</b> for those who stayed far away."},
    "s.energie": {"fr": "Énergie pour repartir au loin : {kg} par kilogramme ; pour un vaisseau de 1000 tonnes, <b>{vaisseau}</b>.",
                  "en": "Energy to get far away again: {kg} per kilogram; for a 1000-tonne ship, <b>{vaisseau}</b>."},
    "s.orbite": {"fr": "Sans moteur, une orbite circulaire à cette distance se boucle en <b>{duree}</b> (temps compté au loin).",
                 "en": "Without an engine, a circular orbit at this distance takes <b>{duree}</b> per lap (time counted far away)."},
    "s.orbite.aucune": {"fr": "Aucune orbite circulaire n'existe à cette distance : il faut pousser, ou tomber.",
                        "en": "No circular orbit exists at this distance: you must push, or fall."},
    "s.refus": {"fr": "On ne peut pas rester immobile à cet endroit : on y est emporté par la rotation de l'espace (ergosphère), ou déjà sous l'horizon.",
                "en": "You cannot hover at this place: you are dragged along by the rotation of space (ergosphere), or already below the horizon."},
    # ------------------------------------------------------------------ menus
    "menu.fichier": {"fr": "&Fichier", "en": "&File"},
    "menu.quitter": {"fr": "&Quitter", "en": "&Quit"},
    "menu.langue": {"fr": "&Langue", "en": "&Language"},
    "menu.langue.auto": {"fr": "Celle du système", "en": "System language"},
    "menu.langue.fr": {"fr": "Français", "en": "Français"},
    "menu.langue.en": {"fr": "English", "en": "English"},
    "menu.aide": {"fr": "&Aide", "en": "&Help"},
    "menu.manuel": {"fr": "&Manuel", "en": "&Manual"},
    "menu.signaler": {"fr": "&Signaler un problème…", "en": "&Report a problem…"},
    "menu.maj": {"fr": "&Rechercher une mise à jour", "en": "&Check for updates"},
    "menu.rapports": {"fr": "Envoyer les rapports d'&incident automatiquement", "en": "Send &incident reports automatically"},
    "menu.a_propos": {"fr": "À &propos", "en": "&About"},
    "a_propos.texte": {"fr": "<b>Ergosphère {version}</b><br>Simulateur de vol relativiste : étoiles, trous noirs et voyages à vitesse proche de celle de la lumière.<br><br>Cœur de calcul en Rust, affichage par Godot.",
                       "en": "<b>Ergosphère {version}</b><br>Relativistic flight simulator: stars, black holes and journeys close to the speed of light.<br><br>Computing core in Rust, rendering by Godot."},
    "manuel.absent": {"fr": "Le manuel n'est pas encore livré avec cette version.", "en": "The manual is not shipped with this version yet."},
    # ------------------------------------------------------------------ kit : accord, MAJ, signalement
    "accord.titre": {"fr": "Aider à améliorer Ergosphère ?", "en": "Help improve Ergosphère?"},
    "accord.texte": {"fr": "En cas de plantage, Ergosphère peut envoyer un rapport technique (version, système, trace de l'erreur). Aucun fichier personnel n'est transmis. Ce choix se change à tout moment dans le menu Aide.",
                     "en": "If it crashes, Ergosphère can send a technical report (version, system, error trace). No personal file is sent. You can change this at any time in the Help menu."},
    "dlg.oui": {"fr": "Oui", "en": "Yes"},
    "dlg.non": {"fr": "Non", "en": "No"},
    "demarrage.echec": {"fr": "Ergosphère n'a pas pu démarrer.\n\n{erreur}\n\nJournal : {chemin}",
                        "en": "Ergosphère could not start.\n\n{erreur}\n\nLog: {chemin}"},
    "maj.titre": {"fr": "Mise à jour", "en": "Update"},
    "maj.recherche": {"fr": "Recherche d'une mise à jour…", "en": "Checking for updates…"},
    "maj.a_jour": {"fr": "Ergosphère {version} est à jour.", "en": "Ergosphère {version} is up to date."},
    "maj.dispo": {"fr": "La version {nouvelle} est disponible (vous avez la {version}).",
                  "en": "Version {nouvelle} is available (you have {version})."},
    "maj.installer": {"fr": "Installer", "en": "Install"},
    "maj.non_verifiee": {
        "fr": "Impossible de vérifier s'il existe une version plus récente que Ergosphère {version}.\n\nVérifiez votre connexion, ou ouvrez la page de téléchargement.",
        "en": "Could not check for a version newer than Ergosphère {version}.\n\nCheck your connection, or open the download page."},
    "maj.page": {"fr": "Ouvrir la page de téléchargement", "en": "Open the download page"},
    "maj.plus_tard": {"fr": "Plus tard", "en": "Later"},
    "maj.telechargement": {"fr": "Téléchargement de la mise à jour…", "en": "Downloading the update…"},
    "maj.verrou": {"fr": "La mise à jour n'a pas pu remplacer un fichier en cours d'utilisation. Fermez la scène 3D puis recommencez.",
                   "en": "The update could not replace a file in use. Close the 3D scene and try again."},
    "maj.echec": {"fr": "La mise à jour a échoué.\n\n{erreur}", "en": "The update failed.\n\n{erreur}"},
    "maj.redemarre": {"fr": "Mise à jour installée. Ergosphère va redémarrer.", "en": "Update installed. Ergosphère will restart."},
    "signal.titre": {"fr": "Signaler un problème", "en": "Report a problem"},
    "signal.invite": {"fr": "Décrivez ce qui s'est passé :", "en": "Describe what happened:"},
    "signal.exemple": {"fr": "Exemple : l'image reste noire après le lancement d'un vol autour de M87*…",
                       "en": "Example: the picture stays black after starting a flight around M87*…"},
    "signal.note": {"fr": "Le rapport contient la version, le système, les réglages du vol et votre texte. Aucun fichier personnel.",
                    "en": "The report holds the version, the system, the flight settings and your text. No personal file."},
    "signal.envoyer": {"fr": "Envoyer", "en": "Send"},
    "signal.annuler": {"fr": "Annuler", "en": "Cancel"},
    "signal.merci": {"fr": "Merci", "en": "Thank you"},
    "signal.parti": {"fr": "Le rapport a été envoyé.", "en": "The report has been sent."},
    "signal.local": {"fr": "Le rapport n'a pas pu partir ; il est enregistré ici :\n{chemin}",
                     "en": "The report could not be sent; it is saved here:\n{chemin}"},
}
