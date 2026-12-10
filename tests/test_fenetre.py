"""La fenêtre du lanceur, hors écran : les quatre onglets, les bornes du départ, le lancement
de la scène, les phrases de résultat, les deux langues."""
import subprocess
import sys
import time
from pathlib import Path

import pytest

QtWidgets = pytest.importorskip("PyQt6.QtWidgets")
RACINE = Path(__file__).resolve().parent.parent


@pytest.fixture(scope="module")
def app():
    from ergosphere_lanceur import i18n, style
    i18n.definir_langue("fr")
    a = QtWidgets.QApplication.instance() or QtWidgets.QApplication([])
    style.appliquer(a)
    return a


def _attendre(app, condition, delai=60):
    fin = time.monotonic() + delai
    while not condition() and time.monotonic() < fin:
        app.processEvents()
        time.sleep(0.02)
    assert condition()


@pytest.fixture
def fenetre(app, tmp_path):
    from ergosphere_lanceur import fenetre as module
    from ergosphere_lanceur import i18n
    i18n.definir_langue("fr")
    w = module.Fenetre(tmp_path / "donnees")
    w.show()
    yield w
    w.close()
    i18n.definir_langue("fr")


@pytest.fixture
def prete(app, fenetre, besoin_outil):
    """Fenêtre dont le catalogue est lu et les deux calculs affichés."""
    _attendre(app, fenetre.calculs_finis)
    return fenetre


def _choisir(w, cle):
    from PyQt6.QtCore import Qt
    for i in range(w.liste.count()):
        if w.liste.item(i).data(Qt.ItemDataRole.UserRole) == cle:
            w.liste.setCurrentRow(i)
            return
    raise AssertionError(cle)


def _donnee(liste, valeur):
    liste.setCurrentIndex(liste.findData(valeur))
    assert liste.currentData() == valeur


def test_style_fige(app):
    # (le style Fusion est enveloppé par la feuille de style : on contrôle police et palette)
    assert app.font().family() == "Source Sans 3"
    from PyQt6.QtGui import QPalette
    from ergosphere_lanceur import style
    assert app.palette().color(QPalette.ColorRole.Window).name().lower() == style.VIDE.lower()


def test_ouverture(app, prete, tmp_path):
    w = prete
    assert w.windowTitle() == "Ergosphère"
    assert [w.onglets.tabText(i) for i in range(w.onglets.count())] == ["Vol", "Voyage", "Situation", "Lentille"]
    assert w.liste.count() == len(w.astres) == 9
    assert w.astre_choisi()["genre"] == "trou_noir"              # premier choix : un trou noir
    assert w.btn_lancer.isEnabled() and w.btn_lancer.text() == "Lancer"
    assert w.depart.count() == 3 and w.depart.currentData() == "orbite"
    assert w.rayon.value() == 300.0 and w.masse.value() == 1000.0      # disque d'accrétion : départ au large
    assert w.lieu_rayon.value() == 12.0
    assert w.destination.count() == len(w.destinations) + 1 and w.lieu_astre.count() == 9
    assert w.lieu_astre.currentData() == w.astre_choisi()["cle"]
    _attendre(app, lambda: "fils" in w.machine.text())
    assert w.qualite.count() == 4 and w.qualite.itemText(0).startswith("Automatique (")
    assert w.qualite_choisie() == w.classe_machine() in (0, 1, 2)
    for i in range(3):
        w.onglets.setCurrentIndex(i)
        app.processEvents()
        image = w.grab()
        assert not image.isNull()
        image.save(str(tmp_path / f"lanceur-{i}.png"))


def test_fiche_et_reserves(app, prete):
    w = prete
    _choisir(w, "sgr_a")
    assert w.nom.text().startswith("Sagittarius A*")
    assert "trou noir" in w.details.text() and "GRAVITY 2022" in w.details.text()
    assert "26\u202f996 années-lumière" in w.details.text()
    assert w.etat.isVisible() and "incertaines" in w.etat.text()          # rotation NON MESURÉE
    _choisir(w, "soleil")
    assert "étoile" in w.details.text() and "695\u202f700 km" in w.details.text() and "5\u202f772 K" in w.details.text()
    assert not w.etat.isVisible()
    _choisir(w, "terre")
    assert "planète" in w.details.text() and "planète" in w.liste.currentItem().text()


def test_bornes_du_depart(app, prete):
    from ergosphere_lanceur import coeur
    w = prete
    _choisir(w, "sgr_a")
    assert w.rotation.isEnabled() and w.rotation.value() == 0.0 and w.rotation.maximum() == coeur.ROTATION_MAX
    assert w.rayon.value() == 12.0 and w.rayon.minimum() == pytest.approx(3.06)      # orbite : au-dessus de l'orbite de la lumière
    assert not w.disque_froid.isEnabled()
    _donnee(w.depart, "chute")
    assert w.rayon.minimum() == pytest.approx(2.04)
    w.rayon.setValue(0.5)
    assert w.rayon.value() == pytest.approx(2.04)                                    # jamais sous l'horizon
    w.rotation.setValue(0.998)
    assert w.rayon.minimum() == pytest.approx(1.02 * coeur.horizon(0.998), abs=1e-3)
    w.rayon.setValue(1.2)
    _donnee(w.depart, "immobile")
    assert w.rayon.value() == pytest.approx(2.04)                                    # remonté hors de l'ergosphère
    assert "horizon" in w.aide_rayon.text() and "km" in w.aide_rayon.text()

    _choisir(w, "3c273")
    assert w.rotation.value() == 0.9 and w.disque_froid.isEnabled()                  # rotation du catalogue
    w.disque_froid.setChecked(True)
    _choisir(w, "j0740")
    assert not w.rotation.isEnabled() and w.rotation_choisie() is None
    assert not w.disque_froid.isEnabled() and not w.disque_froid.isChecked()
    surface = w.astre_choisi()["rayon_geometrique"]
    assert w.rayon.minimum() == pytest.approx(1.05 * surface, abs=1e-3) and w.rayon.value() == 12.0
    w.rayon.setValue(1.0)
    assert w.rayon.value() > surface                                                 # jamais sous la surface
    _choisir(w, "soleil")
    assert w.rayon.value() == pytest.approx(1.5 * w.astre_choisi()["rayon_geometrique"])
    assert "surface" in w.aide_rayon.text()


def test_lancement_de_la_scene(app, prete, monkeypatch, tmp_path):
    """Le bouton lance la scène avec les réglages choisis, puis se réarme à sa fermeture."""
    from ergosphere_lanceur import coeur
    w = prete
    temoin = tmp_path / "arguments.txt"
    faux = tmp_path / "faux_jeu.py"
    faux.write_text("import sys, pathlib\npathlib.Path(sys.argv[1]).write_text('\\n'.join(sys.argv[2:]))\n")
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: [sys.executable, str(faux), str(temoin)])
    _choisir(w, "3c273")
    _donnee(w.depart, "chute")
    w.rayon.setValue(20.0)
    w.rotation.setValue(0.5)
    w.masse.setValue(250)
    _donnee(w.qualite, 0)
    _donnee(w.niveau, 2)
    w.disque_froid.setChecked(True)
    w.lancer()
    assert not w.btn_lancer.isEnabled() and not w.btn_partir.isEnabled()
    assert "déjà ouverte" in w.aide_partir.text()
    w.partir()                                                    # ni un voyage par-dessus un vol
    w.lancer()                                                    # un second clic ne lance rien de plus
    _attendre(app, lambda: w._jeu is None)
    assert temoin.read_text().splitlines() == [
        "--", "--astre=3c273", "--depart=chute", "--r0=20.0", "--langue=fr", "--masse=250.0", "--rotation=0.5",
        "--qualite=0", "--niveau=2", "--disque=froid"]
    assert w.btn_partir.isEnabled() and w.btn_lancer.isEnabled() and "Vol terminé" in w.statusBar().currentMessage()

    # astre à surface, réglages par défaut, interface en anglais : ni rotation ni disque
    w._changer_langue("en")
    _choisir(w, "soleil")
    _donnee(w.qualite, -1)
    w.lancer()
    _attendre(app, lambda: w._jeu is None)
    recu = temoin.read_text().splitlines()
    assert recu[1:3] == ["--astre=soleil", "--depart=chute"] and "--langue=en" in recu      # le départ choisi reste
    assert f"--qualite={w.classe_machine()}" in recu
    assert not any(a.startswith(("--rotation", "--disque")) for a in recu)


def test_niveau_du_cours(app, prete, tmp_path):
    w = prete
    assert [w.niveau.itemData(i) for i in range(w.niveau.count())] == [1, 2, 3] and w.niveau.currentData() == 1
    assert w.niveau.itemText(0) == "1 · L'idée"
    _donnee(w.niveau, 3)
    w._changer_langue("en")
    assert w.niveau.currentData() == 3 and w.niveau.currentText() == "3 · The full formulation"
    w._changer_langue("fr")
    # retenu d'une session à l'autre
    from ergosphere_lanceur import fenetre as module
    autre = module.Fenetre(tmp_path / "donnees")
    try:
        assert autre.niveau.currentData() == 3
    finally:
        autre.close()


def test_partir(app, prete, monkeypatch, tmp_path):
    """Le bouton Partir fait le voyage dans la scène : destination du catalogue et retournement seulement."""
    from ergosphere_lanceur import coeur
    w = prete
    temoin = tmp_path / "arguments.txt"
    faux = tmp_path / "faux_jeu.py"
    faux.write_text("import sys, pathlib\npathlib.Path(sys.argv[1]).write_text('\\n'.join(sys.argv[2:]))\n")
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: [sys.executable, str(faux), str(temoin)])
    assert w.btn_partir.text() == "Partir" and w.btn_partir.isEnabled() and "scène 3D" in w.aide_partir.text()

    _donnee(w.profil, "survol")
    assert not w.btn_partir.isEnabled() and "arrêt à l'arrivée" in w.aide_partir.text()
    w.partir()
    _donnee(w.profil, "retournement")
    assert w.btn_partir.isEnabled()
    _donnee(w.destination, "")
    assert not w.btn_partir.isEnabled() and "destination de la liste" in w.aide_partir.text()
    w.partir()
    assert w._jeu is None and not temoin.exists()                 # rien n'est parti tant que c'était impossible

    _donnee(w.destination, "sirius")
    w.acceleration.setValue(2.5)
    _donnee(w.niveau, 2)
    _donnee(w.qualite, 1)
    w.masse.setValue(50)
    assert w.btn_partir.isEnabled()
    w.partir()
    assert not w.btn_partir.isEnabled() and not w.btn_lancer.isEnabled()
    assert "Voyage lancé : Sirius" in w.statusBar().currentMessage()
    w.lancer()                                                    # ni un vol par-dessus un voyage
    _attendre(app, lambda: w._jeu is None)
    assert temoin.read_text().splitlines() == [
        "--", "--croisiere=sirius", "--g=2.5", "--langue=fr", "--masse=50.0", "--qualite=1", "--niveau=2"]
    assert w.btn_partir.isEnabled() and w.btn_lancer.isEnabled()

    w._changer_langue("en")
    assert w.btn_partir.text() == "Depart" and "3D scene" in w.aide_partir.text()
    vus = []
    monkeypatch.setattr(QtWidgets.QMessageBox, "warning", lambda *a, **k: vus.append(a[2]))
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: None)
    w.partir()
    assert len(vus) == 1 and "3D scene is missing" in vus[0] and w.btn_partir.isEnabled()


def test_scene_absente_ou_en_panne(app, prete, monkeypatch, tmp_path):
    from ergosphere_lanceur import coeur
    w = prete
    vus = []
    monkeypatch.setattr(QtWidgets.QMessageBox, "warning", lambda *a, **k: vus.append(a[2]))
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: None)
    w.lancer()
    assert len(vus) == 1 and "scène 3D est absente" in vus[0]
    assert w._jeu is None and w.btn_lancer.isEnabled()
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: [str(tmp_path / "programme-introuvable")])
    w.lancer()
    _attendre(app, lambda: len(vus) == 2)
    assert "n'a pas pu démarrer" in vus[1] and w._jeu is None and w.btn_lancer.isEnabled()


def test_scene_qui_plante(app, prete, monkeypatch, tmp_path):
    """Un arrêt sur erreur est dit dans la barre d'état, et le bouton se réarme."""
    from ergosphere_lanceur import coeur
    import reporting
    envoyes = []
    monkeypatch.setattr(reporting, "envoyer", lambda *a, **k: envoyes.append((a, k)) or {})
    faux = tmp_path / "plante.py"
    faux.write_text("import sys\nsys.exit(3)\n")
    monkeypatch.setattr(coeur, "trouver_jeu", lambda: [sys.executable, str(faux)])
    prete.lancer()
    _attendre(app, lambda: prete._jeu is None)
    assert "code 3" in prete.statusBar().currentMessage() and prete.btn_lancer.isEnabled()
    assert len(envoyes) == 1 and envoyes[0][0] == ("moteur",) and "astre=" in envoyes[0][1]["description"]


def test_voyage(app, prete):
    w = prete
    assert w.destination.currentData() == "proxima" and not w.distance.isEnabled()
    assert w.distance.value() == pytest.approx(4.2465, abs=1e-3) and not w.ejection.isEnabled()
    t = w.texte_voyage.text()
    assert "<b>4,25 années-lumière</b>" in t and "<b>1 g</b>" in t and "s'arrêter à l'arrivée" in t
    assert "À bord, le voyage dure <b>3,5" in t and "restés au départ, il dure <b>5,8" in t
    assert "95 % de la vitesse de la lumière" in t
    assert "tonnes</b> pour chaque tonne" in t and "Gaia DR3" in t
    assert " J = " in t and " × " in t and "expansion" not in t

    _donnee(w.profil, "survol")
    _donnee(w.moteur, "fusion")
    assert w.ejection.value() == 0.1 and not w.ejection.isEnabled()
    _attendre(app, w.calculs_finis)
    t = w.texte_voyage.text()
    assert "sans s'arrêter" in t and "éjecte sa matière à 0,1 c" in t and "× 10" in t

    # très loin : vitesse écrite « c × (1 − …) » et avertissement sur l'expansion
    _donnee(w.destination, "3c273")
    _donnee(w.moteur, "libre")
    assert w.ejection.isEnabled()
    w.ejection.setValue(0.5)
    _attendre(app, w.calculs_finis)
    t = w.texte_voyage.text()
    assert "c × (1 − " in t and "⁻" in t and "l'expansion de l'univers ne peut pas être négligée" in t
    assert "milliards d'années</b>" in t

    # distance libre
    _donnee(w.destination, "")
    assert w.distance.isEnabled()
    w.distance.setValue(100.0)
    w.acceleration.setValue(2.0)
    _attendre(app, w.calculs_finis)
    t = w.texte_voyage.text()
    assert "<b>100 années-lumière</b>" in t and "<b>2 g</b>" in t and "expansion" not in t and "Gaia" not in t
    assert w._recus["voyage"][1]["distance_al"] == pytest.approx(100.0)


def test_situation(app, prete):
    w = prete
    _donnee(w.lieu_astre, "sgr_a")
    assert w.lieu_rayon.value() == 12.0 and w.lieu_rayon.minimum() == pytest.approx(2.04)
    _attendre(app, w.calculs_finis)
    t = w.texte_situation.text()
    assert "Sagittarius A* (centre de la Galaxie) : à <b>12 GM/c²</b> du centre" in t
    assert "pousser en permanence à <b>10\u202f988 g</b>" in t
    assert "on ne sent rien" in t and "40,8 % de la vitesse de la lumière" in t
    assert "Une heure passée ici = <b>1 h 5 min 44 s</b>" in t
    assert "par kilogramme" in t and "bombe d'Hiroshima" in t and "1 h 32 min 8 s" in t

    _donnee(w.lieu_astre, "j0740")
    _attendre(app, w.calculs_finis)
    assert "aucun corps humain n'y résiste" in w.texte_situation.text()
    _donnee(w.lieu_astre, "terre")
    _attendre(app, w.calculs_finis)
    t = w.texte_situation.text()
    assert "km/s" in t and "on ne sent rien" in t and "Terre" in t
    assert "J par kilogramme" in t and "⁻⁷ ×" not in t                # repère trop grand : les joules seuls
    assert w._recus["situation"][1]["poussee_surplace_g"] == pytest.approx(1 / 1.5 ** 2, rel=0.01)   # à 1,5 rayon terrestre


def test_phrases_des_cas_limites(app):
    """Refus du cœur, champs absents, nombres non finis : une phrase, jamais une exception."""
    from ergosphere_lanceur import fenetre as module
    assert "ergosphère" in module.texte_situation({"ok": False, "code": "refus"})
    assert "trop de temps" in module.texte_situation({"ok": False, "code": "delai"})
    assert "absent de cette installation" in module.texte_voyage({"ok": False, "code": "outil_absent"})
    vide = module.texte_voyage({"ok": True})
    assert "—" in vide and "None" not in vide
    vide = module.texte_situation({"ok": True, "periode_orbite_s": None})
    assert "—" in vide and "None" not in vide and "Aucune orbite circulaire" in vide
    # 1 − β sous la précision des nombres : on le tire du facteur de Lorentz
    extreme = module.texte_voyage({"ok": True, "gamma_max": 1e12, "un_moins_beta_max": 0.0})
    assert "c × (1 − 5 × 10⁻²⁵)" in extreme
    assert module.texte_vitesse(0.5) == "50 % de la vitesse de la lumière"
    assert module.texte_vitesse(0.9995) == "c × (1 − 5 × 10⁻⁴)"
    assert module.texte_vitesse(3.7e-5) == "11,1 km/s"
    assert module.texte_vitesse(None) == "—"


def test_changement_de_langue_a_chaud(app, prete):
    w = prete
    _choisir(w, "m87")
    w.rayon.setValue(15.0)
    _donnee(w.depart, "chute")
    assert w.rayon.textFromValue(12.5) == "12,500" and w.rayon.suffix() == " GM/c²"
    w._changer_langue("en")
    assert [w.onglets.tabText(i) for i in range(3)] == ["Flight", "Journey", "Situation"]
    assert w.btn_lancer.text() == "Launch" and w.rayon.textFromValue(12.5) == "12.500"
    assert w.astre_choisi()["cle"] == "m87" and w.rayon.value() == 15.0 and w.depart.currentData() == "chute"
    assert w.nom.text().startswith("M87* (galaxy") and "black hole" in w.details.text()
    assert "threads" in w.machine.text() or w.machine.text() == "…"
    assert "On board, the journey lasts <b>3.5" in w.texte_voyage.text()
    assert "To hover here" in w.texte_situation.text() and "Hiroshima bomb" in w.texte_situation.text()
    assert w.distance.suffix() == " light-years" and w.depart.currentText() == "In free fall from far away"
    titres = [a.text() for a in w.menuBar().actions()]
    assert titres == ["&File", "&Language", "&Help"]
    w._changer_langue("fr")
    assert w.btn_lancer.text() == "Lancer" and "À bord" in w.texte_voyage.text()


def test_menu_aide(app, fenetre, monkeypatch):
    aide = fenetre.menuBar().actions()[-1].menu()
    textes = [a.text() for a in aide.actions() if not a.isSeparator()]
    assert textes == ["&Manuel", "&Signaler un problème…", "&Rechercher une mise à jour",
                      "Envoyer les rapports d'&incident automatiquement", "À &propos"]
    vus = []
    monkeypatch.setattr(QtWidgets.QMessageBox, "information", lambda *a, **k: vus.append(a[2]))
    import interface_kit
    monkeypatch.setattr(interface_kit, "ouvrir_manuel", lambda *a, **k: False)
    fenetre._ouvrir_manuel()
    assert vus and "manuel" in vus[0]


def test_mise_a_jour_non_modale_et_sans_proprietaire(app, fenetre, monkeypatch):
    """La boîte « mise à jour disponible » ne bloque jamais la fenêtre, et se ferme avec elle."""
    vus = []
    monkeypatch.setattr(QtWidgets.QMessageBox, "information", lambda *a, **k: vus.append(a[2]))
    fenetre._update_result(None, False)
    assert vus == [] and fenetre._boite_maj is None
    fenetre._update_result(None, True)
    assert len(vus) == 1 and "est à jour" in vus[0]
    fenetre._update_result({"version": "9.9.9", "notes": "notes"}, False)
    boite = fenetre._boite_maj
    assert boite is not None and not boite.isModal() and boite.parent() is None and "9.9.9" in boite.text()
    fenetre.close()
    assert not boite.isVisible()


def test_coeur_absent(app, tmp_path, monkeypatch):
    """Sans le cœur de calcul : un message clair dans chaque onglet, rien de lançable, pas de plantage."""
    from ergosphere_lanceur import coeur
    from ergosphere_lanceur import fenetre as module
    monkeypatch.setattr(coeur, "trouver_outil", lambda: None)
    w = module.Fenetre(tmp_path / "donnees")
    w.show()
    try:
        _attendre(app, w.calculs_finis)
        _attendre(app, lambda: "pas pu être interrogé" in w.machine.text())
        assert w.liste.count() == 0 and not w.btn_lancer.isEnabled() and not w.btn_partir.isEnabled()
        w.partir()
        assert "absent de cette installation" in w.etat.text()
        assert "absent de cette installation" in w.texte_voyage.text()
        assert "absent de cette installation" in w.texte_situation.text()
        w.lancer()
        w._changer_langue("en")
        assert "missing from this installation" in w.etat.text()
        assert w.qualite.itemText(0) == "Automatic" and w.qualite_choisie() is None
    finally:
        w.close()


def test_option_check():
    fait = subprocess.run([sys.executable, str(RACINE / "run.py"), "--check"], capture_output=True, text=True, timeout=120)
    assert fait.returncode == 0 and fait.stdout.strip().endswith("OK"), fait.stderr


def test_source_dans_la_langue_de_l_interface():
    from ergosphere_lanceur import fenetre, i18n
    objet = {"source": "UAI 2015 ; rayon moyen", "source_en": "IAU 2015; mean radius"}
    avant = i18n.langue()
    try:
        i18n.definir_langue("en")
        assert fenetre._source(objet) == "IAU 2015; mean radius"
        assert fenetre._source({"source": "Gaia DR3"}) == "Gaia DR3"
        i18n.definir_langue("fr")
        assert fenetre._source(objet) == "UAI 2015 ; rayon moyen"
    finally:
        i18n.definir_langue(avant)


def test_boite_de_mise_a_jour_survit_au_clic(app, fenetre):
    """Cliquer dans la boîte « mise à jour disponible » fermait le lanceur d'un coup (la boîte, sans propriétaire,
    était détruite pendant que Qt traitait encore le clic). Ici « Plus tard » : même chemin, sans téléchargement."""
    fenetre._update_result({"version": "9.9.9", "notes": ""}, False)
    box = fenetre._boite_maj
    assert box is not None
    plus_tard = [b for b in box.buttons() if box.buttonRole(b) == QtWidgets.QMessageBox.ButtonRole.RejectRole][0]
    del box                 # (seule la fenêtre la tient, comme dans le lanceur)
    plus_tard.click()
    for _ in range(20):
        app.processEvents()
        time.sleep(0.01)
    assert fenetre._boite_maj is None
