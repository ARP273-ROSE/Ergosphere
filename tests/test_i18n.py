"""Garde-fous de traduction du lanceur : rien n'existe dans une seule langue, et les nombres
s'écrivent comme on les lit dans chaque langue."""
import re
import string
import subprocess
import sys
from pathlib import Path

import pytest

RACINE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RACINE))
from ergosphere_lanceur import i18n  # noqa: E402

SOURCES = [RACINE / "run.py", *sorted((RACINE / "ergosphere_lanceur").glob("*.py"))]


@pytest.fixture(autouse=True)
def _langue_remise():
    yield
    i18n.definir_langue("fr")


def champs(modele: str) -> set:
    return {nom for _, nom, _, _ in string.Formatter().parse(modele) if nom}


def test_toutes_les_cles_dans_les_deux_langues():
    for cle, textes in i18n.TEXTES.items():
        assert set(textes) == set(i18n.LANGUES), cle
        for lg in i18n.LANGUES:
            assert textes.get(lg, "").strip(), f"{cle} : texte {lg} vide ou absent"


def test_memes_champs_de_format():
    for cle, textes in i18n.TEXTES.items():
        assert champs(textes["fr"]) == champs(textes["en"]), cle


def test_memes_balises():
    """Le gras d'une phrase de résultat est le même dans les deux langues, et toujours refermé."""
    for cle, textes in i18n.TEXTES.items():
        for lg in i18n.LANGUES:
            assert textes[lg].count("<b>") == textes[lg].count("</b>"), cle
        assert textes["fr"].count("<b>") == textes["en"].count("<b>"), cle


def test_chaque_cle_utilisee_existe():
    manquantes, utilisees = set(), set()
    for f in SOURCES:
        texte = f.read_text(encoding="utf-8")
        for cle in re.findall(r'\btr\(\s*"([a-z_0-9.]+)"\s*[,)]', texte):
            utilisees.add(cle)
            if cle not in i18n.TEXTES:
                manquantes.add(f"{f.name} : {cle}")
        # clés passées par un autre chemin que tr("…") directement (tables, conditions)
        for cle in re.findall(r'"([a-z_0-9]+\.[a-z_0-9.]+)"', texte):
            if cle in i18n.TEXTES:
                utilisees.add(cle)
            elif f.name == "fenetre.py" and not cle.endswith((".png", ".ini", ".py")):
                manquantes.add(f"{f.name} : {cle}")
    assert not manquantes, manquantes
    # familles construites à l'exécution : tr(f"genre.{…}"), tr("erreur." + code)…
    familles = ("genre.", "depart.", "moteur.", "qualite.", "maree.", "menu.langue.", "erreur.", "niveau.")
    orphelines = {c for c in i18n.TEXTES if c not in utilisees and not c.startswith(familles)}
    assert not orphelines, orphelines


def test_familles_de_cles_completes():
    """Les clés construites à l'exécution existent pour chaque valeur que le cœur peut rendre."""
    from ergosphere_lanceur import coeur, fenetre
    rust = (RACINE / "crates" / "ergosphere-outils" / "src" / "main.rs").read_text(encoding="utf-8")
    genres = set(re.findall(r'Genre::\w+ => "([a-z_]+)"', rust))
    assert {"etoile", "trou_noir"} <= genres
    attendues = ([f"genre.{g}" for g in genres | {"planete"}] + [f"depart.{d}" for d in coeur.DEPARTS]
                 + [f"moteur.{nom}" for nom, _ in fenetre.MOTEURS] + [f"qualite.{q}" for q in (0, 1, 2)]
                 + [f"maree.{i}" for i in range(len(fenetre.SEUILS_MAREE) + 1)]
                 + [f"erreur.{c}" for c in ("outil_absent", "delai", "format", "refus")]
                 + [f"menu.langue.{c}" for c in ("auto", *i18n.LANGUES)] + [f"niveau.{n}" for n in coeur.NIVEAUX])
    for cle in attendues:
        assert cle in i18n.TEXTES, cle


def test_cle_inconnue_ne_casse_rien():
    assert i18n.tr("cle.qui.n.existe.pas") == "cle.qui.n.existe.pas"
    assert i18n.tr("v.bord") == i18n.TEXTES["v.bord"]["fr"]            # champ manquant : le modèle, pas une erreur


def test_detection_par_environnement(monkeypatch):
    for var in ("LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG"):
        monkeypatch.delenv(var, raising=False)
    monkeypatch.setenv("LANG", "fr_FR.UTF-8")
    assert i18n.detecter() == "fr"
    monkeypatch.setenv("LANG", "de_DE.UTF-8")
    assert i18n.detecter() == "en"


def test_option_version():
    sortie = subprocess.run([sys.executable, str(RACINE / "run.py"), "--version"],
                            capture_output=True, text=True, encoding="utf-8", timeout=60)
    assert sortie.returncode == 0 and sortie.stdout.startswith("Ergosphère ")


# ----------------------------------------------------------------------------- nombres
@pytest.mark.parametrize("x, fr, en", [
    (0, "0", "0"), (12, "12", "12"), (12.5, "12,5", "12.5"), (0.034, "0,034", "0.034"),
    (0.9128709, "0,913", "0.913"), (26996, "26 996", "26,996"), (10987.86, "10 988", "10,988"),
    (1.3e12, "1,3 × 10¹²", "1.3 × 10¹²"), (3.00349e-6, "3 × 10⁻⁶", "3 × 10⁻⁶"), (8.578e21, "8,58 × 10²¹", "8.58 × 10²¹"),
    (1e6, "10⁶", "10⁶"), (1e-20, "10⁻²⁰", "10⁻²⁰"), (-2.5e7, "-2,5 × 10⁷", "-2.5 × 10⁷"), (0.001, "0,001", "0.001"),
    (None, "—", "—"), (float("nan"), "—", "—"), (float("inf"), "—", "—"), ("texte", "—", "—"),
])
def test_ecriture_des_nombres(x, fr, en):
    i18n.definir_langue("fr")
    assert i18n.nombre(x) == fr
    i18n.definir_langue("en")
    assert i18n.nombre(x) == en


def test_durees_et_longueurs():
    an = i18n.ANNEE
    i18n.definir_langue("fr")
    assert [i18n.duree(s) for s in (0.0026, 45, 3943.6, 40000, 3 * 86400, 3.5266 * an, 2.5e6 * an, 1.3e10 * an)] == [
        "2,6 ms", "45 s", "1 h 5 min 44 s", "11 h 6 min", "3 jours", "3,53 ans", "2,5 millions d'années",
        "13 milliards d'années"]
    assert [i18n.longueur(m) for m in (0.0044, 0.5, 300, 6.371e6, 7.6e10, 4.0e16)] == [
        "4,4 mm", "50 cm", "300 m", "6 371 km", "0,508 fois la distance Terre-Soleil", "4,23 années-lumière"]
    i18n.definir_langue("en")
    assert i18n.duree(3.5266 * an) == "3.53 years" and i18n.duree(2.5e6 * an) == "2.5 million years"
    assert i18n.longueur(6.371e6) == "6,371 km" and i18n.longueur(4.0e16) == "4.23 light-years"
    for vide in (None, float("nan"), -1.0):
        assert i18n.duree(vide) == "—" and i18n.longueur(vide) == "—"
