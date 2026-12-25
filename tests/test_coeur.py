"""Le pont du lanceur vers le cœur : ces tests passent par le vrai outil `ergosphere` compilé.

Ce qu'ils vérifient, c'est le contrat entre les deux programmes (sous-commandes, champs,
refus) et quelques valeurs de physique connues par ailleurs, pour qu'un champ mal lu ou
une unité confondue se voie ici et non à l'écran.
"""
import json
import math
import subprocess
import sys

import pytest

from ergosphere_lanceur import coeur

pytestmark = pytest.mark.usefixtures("besoin_outil")


def test_catalogue():
    c = coeur.catalogue()
    assert c["ok"]
    cles = [a["cle"] for a in c["astres"]]
    assert {"terre", "soleil", "sgr_a", "m87"} <= set(cles) and len(cles) == len(set(cles))
    for a in c["astres"]:
        assert a["nom_fr"] and a["nom_en"] and a["source"]
        assert a["genre"] in {"etoile", "naine_blanche", "etoile_neutrons", "trou_noir"}
        assert a["masse_solaire"] > 0 and a["longueur_m"] > 0 and 0 <= a["rotation"] <= coeur.ROTATION_MAX
        assert (a["rayon_geometrique"] == 0) == (a["genre"] == "trou_noir")
    for d in c["destinations"]:
        assert d["nom_fr"] and d["nom_en"] and d["distance_al"] > 0 and isinstance(d["expansion"], bool)
    assert any(d["expansion"] for d in c["destinations"])


def test_situation_sans_rotation():
    """Schwarzschild à r = 12 : valeurs fermées (libération √(2/r), horloge √(1 − 2/r))."""
    s = coeur.situation("sgr_a", 12.0)
    assert s["ok"] and s["astre"] == "sgr_a" and s["horizon"] == 2.0 and s["isco"] == 6.0
    assert s["v_liberation_c"] == pytest.approx(math.sqrt(2 / 12), rel=1e-9)
    assert s["taux_horloge"] == pytest.approx(math.sqrt(1 - 2 / 12), rel=1e-9)
    assert s["poussee_surplace_g"] > 1000 and 0 < s["maree_tete_pieds_g"] < 1e-3
    assert s["periode_orbite_s"] > 0 and s["r_m"] > 1e10
    for cle in ("energie_evasion_par_kg", "energie_evasion_1000t"):
        e = s[cle]
        assert e["joules"] > 0 and e["fois"] > 0 and e["repere_fr"] and e["repere_en"]
    assert s["energie_evasion_1000t"]["joules"] == pytest.approx(1e6 * s["energie_evasion_par_kg"]["joules"])


def test_situation_meme_geometrie_autre_echelle():
    """À rayon égal en GM/c², la marée d'un petit astre est immensément plus forte."""
    assert coeur.situation("j0740", 12.0)["maree_tete_pieds_g"] > 1e9 * coeur.situation("sgr_a", 12.0)["maree_tete_pieds_g"]


def test_situation_rotation_reglable():
    lent, vite = coeur.situation("sgr_a", 6.0, rotation=0.0), coeur.situation("sgr_a", 6.0, rotation=0.9)
    assert lent["rotation"] == 0.0 and vite["rotation"] == 0.9 and vite["horizon"] < lent["horizon"]
    assert coeur.situation("sgr_a", 6.0, rotation=5.0)["rotation"] == coeur.ROTATION_MAX   # plafonnée, jamais transmise telle quelle


def test_situation_refusee():
    dedans = coeur.situation("sgr_a", 1.5)
    assert dedans == {"ok": False, "code": "refus", "message": dedans["message"]} and dedans["message"]
    assert coeur.situation("astre_inconnu", 12.0)["code"] == "refus"
    for mauvais in (float("nan"), float("inf"), -3.0, "douze"):
        assert coeur.situation("sgr_a", mauvais)["code"] == "refus"


@pytest.mark.parametrize("cle", ["--aide", "sgr_a; echo", "../x", "", "SGR_A", "a" * 41])
def test_cle_piegee_jamais_transmise(cle, monkeypatch):
    """Une clé qui n'en est pas une n'atteint pas l'outil : ni option, ni chemin, ni commande."""
    appels = []
    monkeypatch.setattr(coeur.subprocess, "run", lambda *a, **k: appels.append(a))
    assert coeur.situation(cle, 12.0)["code"] == "refus"
    assert coeur.voyage(cle, 1.0)["code"] == "refus"
    with pytest.raises(ValueError):
        coeur.commande_jeu(cle)
    assert appels == []


def test_voyage_proxima():
    """Proxima à 1 g avec retournement : la valeur des manuels (environ 3,5 ans à bord, 5,8 au départ)."""
    v = coeur.voyage("proxima", 1.0)
    assert v["ok"] and not v["survol"] and not v["expansion_negligee_a_tort"]
    assert v["annees_bord"] == pytest.approx(3.54, abs=0.03) and v["annees_depart"] == pytest.approx(5.85, abs=0.05)
    assert v["annees_depart"] > v["annees_bord"] and v["gamma_max"] > 3
    assert v["un_moins_beta_max"] == pytest.approx(1 - math.sqrt(1 - 1 / v["gamma_max"] ** 2), rel=1e-9)
    assert v["rapport_de_masse"] > 1 and v["decalage_fond_cosmologique_k"] > 2.7
    assert v["energie_carburant_par_tonne_utile"]["joules"] > v["energie_cinetique_max_par_tonne"]["joules"] > 0


def test_voyage_profil_moteur_et_distance_libre():
    arret, survol = coeur.voyage("proxima", 1.0), coeur.voyage("proxima", 1.0, survol=True)
    assert survol["survol"] and survol["annees_bord"] < arret["annees_bord"] and survol["gamma_max"] > arret["gamma_max"]
    fusion = coeur.voyage("proxima", 1.0, ejection=0.1)
    assert fusion["vitesse_ejection_c"] == 0.1 and fusion["rapport_de_masse"] > 1e6 * arret["rapport_de_masse"]
    assert fusion["annees_bord"] == arret["annees_bord"]
    libre = coeur.voyage(4.2465, 1.0)
    assert libre["annees_bord"] == pytest.approx(arret["annees_bord"], rel=1e-3)
    assert coeur.voyage(2.5e-5, 0.5)["ok"] and coeur.voyage(1.0e10, 3.0)["ok"]       # écriture « 2.5e-05 », « 10000000000.0 »


def test_voyage_expansion_signalee_et_refus():
    assert coeur.voyage("3c273", 1.0)["expansion_negligee_a_tort"] is True
    assert coeur.voyage(5.0e9, 1.0)["expansion_negligee_a_tort"] is True
    assert coeur.voyage("andromede", 1.0)["expansion_negligee_a_tort"] is False
    for arguments in (("proxima", 0.0), ("proxima", -1.0), (0.0, 1.0), ("destination_inconnue", 1.0)):
        assert coeur.voyage(*arguments)["code"] == "refus", arguments
    assert coeur.voyage("proxima", 1.0, ejection=1.5)["code"] == "refus"
    assert coeur.voyage("proxima", 1.0, ejection=0.0)["code"] == "refus"


def test_profil_machine():
    p = coeur.profil_machine()
    assert p["hote"]["fils_disponibles"] >= 1 and p["reglage"]["fils_calcul"] >= 1
    assert p["reglage"]["classe"] in (0, 1, 2)


def test_sortie_de_l_outil(besoin_outil):
    for arguments in (["hote"], ["astres"], ["situation", "soleil", "500000"], ["voyage", "sirius", "1"]):
        fait = subprocess.run([str(besoin_outil), *arguments], capture_output=True, timeout=60)
        assert fait.returncode == 0 and isinstance(json.loads(fait.stdout), dict), arguments
    mauvais = subprocess.run([str(besoin_outil), "commande-inconnue"], capture_output=True, timeout=60)
    assert mauvais.returncode == 2 and mauvais.stdout == b"" and mauvais.stderr


@pytest.mark.parametrize("a", [0.0, 0.3, 0.9, 0.998])
def test_limites_du_depart_egales_a_celles_du_coeur(a):
    """Les deux formules fermées du lanceur (horizon, orbite de la lumière) sont celles du cœur."""
    s = coeur.situation("sgr_a", 50.0, rotation=a)
    assert coeur.horizon(a) == pytest.approx(s["horizon"], rel=1e-12)
    assert coeur.orbite_photons(a) == pytest.approx(s["orbite_photons"], rel=1e-9)


def test_rayon_minimal():
    c = {a["cle"]: a for a in coeur.catalogue()["astres"]}
    for cle in ("terre", "soleil", "j0740"):
        for depart in coeur.DEPARTS:
            assert coeur.rayon_minimal(c[cle], depart) == pytest.approx(1.05 * c[cle]["rayon_geometrique"])
    trou = c["sgr_a"]
    assert coeur.rayon_minimal(trou, "chute", 0.0) == pytest.approx(2.04)
    assert coeur.rayon_minimal(trou, "orbite", 0.0) == pytest.approx(3.06)
    assert coeur.rayon_minimal(trou, "immobile", 0.998) == pytest.approx(2.04)
    assert coeur.rayon_minimal(trou, "orbite", 0.998) < 1.1 * coeur.rayon_minimal(trou, "chute", 0.998) < 1.2
    assert coeur.rayon_minimal(c["m87"], "chute") == pytest.approx(1.02 * coeur.horizon(0.9))     # rotation du catalogue
    # au rayon minimal, le cœur accepte bien de rester immobile, quelle que soit la rotation
    for a in (0.0, 0.5, 0.998):
        assert coeur.situation("sgr_a", coeur.rayon_minimal(trou, "immobile", a), rotation=a)["ok"]


def test_outil_absent(monkeypatch, tmp_path):
    monkeypatch.setattr(coeur, "trouver_outil", lambda: None)
    assert coeur.catalogue() == {"ok": False, "code": "outil_absent"}
    assert coeur.profil_machine() == {}
    monkeypatch.setattr(coeur, "trouver_outil", lambda: tmp_path / "absent")
    assert coeur.catalogue()["code"] == "outil_absent"


@pytest.mark.skipif(sys.platform == "win32", reason="faux outil écrit en script shell")
@pytest.mark.parametrize("script, code", [("echo 'pas du json'", "format"), ("echo '[1, 2]'", "format"),
                                          ("echo '{}'", "format"), ("echo non >&2; exit 2", "refus"),
                                          ("sleep 5", "delai")])
def test_reponse_anormale_de_l_outil(monkeypatch, tmp_path, script, code):
    """Un outil qui répond n'importe quoi, refuse ou ne répond pas donne un code, jamais une exception."""
    faux = tmp_path / "ergosphere"
    faux.write_text(f"#!/bin/sh\n{script}\n")
    faux.chmod(0o755)
    monkeypatch.setenv("ERGOSPHERE_OUTIL", str(faux))
    monkeypatch.setattr(coeur, "DELAI", 0.5)
    assert coeur.catalogue() == ({"ok": False, "code": code} if code != "refus"
                                 else {"ok": False, "code": "refus", "message": "non"})


def test_variable_d_environnement_prioritaire(monkeypatch, tmp_path, besoin_outil):
    faux = tmp_path / "ergosphere"
    faux.write_bytes(b"")
    monkeypatch.setenv("ERGOSPHERE_OUTIL", str(faux))
    assert coeur.trouver_outil() == faux
    monkeypatch.setenv("ERGOSPHERE_OUTIL", str(tmp_path / "absent"))
    assert coeur.trouver_outil() == besoin_outil


def test_commande_du_jeu(monkeypatch):
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: ["/chemin/jeu"])
    commande = coeur.commande_jeu("m87", depart="chute", r0=8.5, rotation=0.5, langue="en", masse_tonnes=250,
                                  qualite=1, disque_froid=True, vitesse=0.3, inclinaison=20)
    assert commande == ["/chemin/jeu", "--", "--astre=m87", "--depart=chute", "--r0=8.5", "--langue=en",
                        "--masse=250.0", "--rotation=0.5", "--inclinaison=20.0", "--qualite=1", "--disque=froid",
                        "--vitesse=0.3"]
    simple = coeur.commande_jeu("soleil", r0=700000)
    assert simple == ["/chemin/jeu", "--", "--astre=soleil", "--depart=orbite", "--r0=700000.0", "--langue=fr",
                      "--masse=1000.0"]
    assert "--qualite=2" in coeur.commande_jeu("sgr_a", qualite=7)
    assert coeur.commande_jeu("sgr_a", niveau=3)[-1] == "--niveau=3"
    for mauvais in ({"depart": "ailleurs"}, {"langue": "de"}, {"r0": float("nan")}, {"r0": -1}, {"vitesse": 1.0},
                    {"masse_tonnes": float("inf")}, {"niveau": 4}, {"niveau": 0}):
        with pytest.raises(ValueError):
            coeur.commande_jeu("sgr_a", **mauvais)
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: None)
    assert coeur.commande_jeu("sgr_a") is None


def test_commande_du_voyage(monkeypatch):
    """Le voyage dans la scène : une destination du catalogue, une accélération, rien d'autre."""
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: ["/chemin/jeu"])
    assert coeur.commande_croisiere("sirius", 2.5, langue="en", masse_tonnes=50, qualite=1, niveau=2) == [
        "/chemin/jeu", "--", "--croisiere=sirius", "--g=2.5", "--langue=en", "--masse=50.0", "--qualite=1", "--niveau=2"]
    assert coeur.commande_croisiere("proxima") == [
        "/chemin/jeu", "--", "--croisiere=proxima", "--g=1.0", "--langue=fr", "--masse=1000.0"]
    for arguments, options in ((("--aide",), {}), (("proxima", 0.0), {}), (("proxima", -1.0), {}),
                               (("proxima", float("nan")), {}), (("proxima",), {"langue": "de"}),
                               (("proxima",), {"niveau": 5})):
        with pytest.raises(ValueError):
            coeur.commande_croisiere(*arguments, **options)
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: None)
    assert coeur.commande_croisiere("proxima") is None


def test_commande_de_l_ecole(monkeypatch):
    """L'école de pilotage : la langue, rien d'autre."""
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: ["/chemin/jeu"])
    assert coeur.commande_ecole("en") == ["/chemin/jeu", "--", "--ecole", "--langue=en"]
    with pytest.raises(ValueError):
        coeur.commande_ecole("de")
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: None)
    assert coeur.commande_ecole() is None


def test_commande_de_la_visite(monkeypatch):
    """La visite guidée : la langue, rien d'autre."""
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: ["/chemin/jeu"])
    assert coeur.commande_visite("en") == ["/chemin/jeu", "--", "--visite", "--langue=en"]
    with pytest.raises(ValueError):
        coeur.commande_visite("de")
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: None)
    assert coeur.commande_visite() is None


def test_commande_de_la_lentille(monkeypatch):
    """La scène « lentille » : une figure de la liste, la langue, le niveau du cours."""
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: ["/chemin/jeu"])
    assert coeur.commande_lentille("anneau", langue="en", niveau=3) == [
        "/chemin/jeu", "--", "--lentille=anneau", "--langue=en", "--niveau=3"]
    assert coeur.commande_lentille() == ["/chemin/jeu", "--", "--lentille=croix", "--langue=fr"]
    for arguments, options in ((("--aide",), {}), (("croix",), {"langue": "de"}), (("croix",), {"niveau": 5})):
        with pytest.raises(ValueError):
            coeur.commande_lentille(*arguments, **options)
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: None)
    assert coeur.commande_lentille() is None


def test_destinations_du_voyage_connues_de_la_scene():
    """Les clés passées à --croisiere sont celles du catalogue du cœur, que la scène relit."""
    for d in coeur.catalogue()["destinations"]:
        assert coeur._CLE.fullmatch(d["cle"]), d["cle"]


def test_trouver_jeu(monkeypatch, tmp_path):
    exporte = tmp_path / "ergosphere_3d"
    exporte.write_bytes(b"")
    monkeypatch.setenv("ERGOSPHERE_JEU", str(exporte))
    assert coeur.trouver_jeu() == [str(exporte)]
    monkeypatch.delenv("ERGOSPHERE_JEU")
    monkeypatch.setattr(coeur, "RACINE", tmp_path)
    monkeypatch.setattr(coeur.shutil, "which", lambda nom: None)
    assert coeur.trouver_jeu() is None                      # ni exécutable exporté, ni Godot
    (tmp_path / "jeu").mkdir()
    (tmp_path / "jeu" / "project.godot").write_text("")
    assert coeur.trouver_jeu() is None                      # le projet seul ne suffit pas
    monkeypatch.setattr(coeur.shutil, "which", lambda nom: "/usr/bin/godot" if nom == "godot" else None)
    assert coeur.trouver_jeu() == ["/usr/bin/godot", "--path", str(tmp_path / "jeu")]
    (tmp_path / "jeu_exporte").mkdir()
    (tmp_path / "jeu_exporte" / coeur._exe("ergosphere_3d")).write_bytes(b"")
    assert coeur.trouver_jeu() == [str(tmp_path / "jeu_exporte" / coeur._exe("ergosphere_3d"))]
