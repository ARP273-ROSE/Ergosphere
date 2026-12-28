"""Fenêtre du lanceur : trois onglets — Vol (astre, départ, lancement de la scène 3D), Voyage
(trajet à accélération constante) et Situation (ce qu'on subit, immobile, près d'un astre).

Aucune physique n'est calculée ici : chaque nombre affiché vient de l'outil `ergosphere`, le
même cœur que la scène. Rien de long ne tourne sur le fil de l'interface : les appels à
l'outil passent par un fil de travail et reviennent par un signal Qt.
"""
from __future__ import annotations

import math
import threading
from pathlib import Path

from PyQt6 import QtCore, QtGui, QtWidgets
from PyQt6.QtCore import Qt

from . import __version__, coeur, style
from .i18n import ABSENT, LANGUES, definir_langue, duree, langue, longueur, nombre, tr

RACINE = Path(__file__).resolve().parent.parent
RAYON_AVEC_DISQUE = 300.0         # GM/c² : assez loin pour voir le disque d'accrétion s'éteindre vers le large
RAYON_VOL = 30.0                  # GM/c² : assez haut pour piloter sans tomber, assez bas pour voir le mirage
RAYON_PAR_DEFAUT = 12.0           # GM/c² : au large de la dernière orbite stable d'un trou noir sans rotation
MOTEURS = (("photons", 1.0), ("fusion", 0.1), ("libre", None))
# Seuils du verdict de marée, en g entre la tête et les pieds : des ordres de grandeur pour situer
# le lecteur (imperceptible, sensible, dangereux, mortel), pas des limites médicales.
SEUILS_MAREE = (0.01, 1.0, 10.0)
REPERE_MIN = 1e-3                 # en dessous, « = 0,0000007 × … » : on ne donne que les joules


def _html(t: str) -> str:
    return (t or "").replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\n", "<br>")


def _paragraphes(lignes: list[str], alerte: str = "") -> str:
    corps = "".join(f"<p style='margin:0 0 12px 0'>{ligne}</p>" for ligne in lignes if ligne)
    if alerte:
        corps += f"<p style='margin:6px 0 0 0;color:{style.OCRE};font-weight:600'>{alerte}</p>"
    return corps


def nom_de(objet: dict) -> str:
    """Nom d'un astre ou d'une destination dans la langue courante."""
    return str(objet.get(f"nom_{langue()}") or objet.get("nom_en") or objet.get("cle") or "")


def genre_de(astre: dict) -> str:
    """Nature de l'astre, en clair. Le catalogue range la Terre avec les astres à surface
    ordinaire ; on l'appelle par son nom."""
    cle = "planete" if astre.get("cle") == "terre" else str(astre.get("genre"))
    return tr(f"genre.{cle}")


def _source(objet: dict) -> str:
    """Origine des valeurs, dans la langue de l'interface (le français à défaut)."""
    return str(objet.get(f"source_{langue()}") or objet.get("source") or "")


def a_des_reserves(astre: dict) -> bool:
    """Le catalogue écrit en capitales ce qui est incertain (ESTIMÉE, INCONNUE, NON MESURÉE…)."""
    mots = str(astre.get("source") or "").replace(";", " ").replace(",", " ").split()
    return any(len(m) >= 5 and m.isalpha() and m.isupper() for m in mots)


def texte_vitesse(beta, un_moins=None) -> str:
    """Une vitesse en clair : km/s si elle est petite, pourcentage de c, ou « c × (1 − …) »
    quand elle en est si proche qu'un pourcentage n'afficherait que des 9."""
    if beta is None and un_moins is None:
        return ABSENT
    if un_moins is None:
        un_moins = 1.0 - float(beta)
    if beta is None:
        beta = 1.0 - float(un_moins)
    if un_moins < 1e-3:
        return tr("vitesse.proche", x=nombre(un_moins, 2))
    if beta < 0.01:
        return tr("vitesse.kms", n=nombre(beta * 299792.458))
    return tr("vitesse.pourcent", n=nombre(100.0 * beta))


def texte_energie(e) -> str:
    """« 8,6 × 10²¹ J = 13,8 × consommation mondiale d'énergie d'une année »."""
    if not isinstance(e, dict):
        return ABSENT
    repere = e.get(f"repere_{langue()}") or e.get("repere_en") or ""
    fois = e.get("fois")
    if not repere or not isinstance(fois, (int, float)) or fois < REPERE_MIN:
        return tr("energie.seule", joules=nombre(e.get("joules")))        # un repère mille fois trop grand n'éclaire rien
    return tr("energie.repere", joules=nombre(e.get("joules")), fois=nombre(e.get("fois")), repere=_html(str(repere)))


def texte_voyage(r: dict, destination: dict | None = None) -> str:
    """Le résultat d'un voyage, en phrases simples (HTML)."""
    if not r.get("ok"):
        return _paragraphes([], _html(tr("erreur." + str(r.get("code") or "format"))))
    gamma, un_moins = r.get("gamma_max"), r.get("un_moins_beta_max")
    if not un_moins and gamma:
        un_moins = 1.0 / (2.0 * gamma * gamma)        # 1 − β trop petit pour un nombre flottant
    lignes = [
        tr("v.trajet.survol" if r.get("survol") else "v.trajet.retournement",
           distance=tr("unite.al", n=nombre(r.get("distance_al"))), g=nombre(r.get("acceleration_g"))),
        tr("v.bord", duree=duree(_annees(r.get("annees_bord")))),
        tr("v.depart", duree=duree(_annees(r.get("annees_depart")))),
        tr("v.vitesse", vitesse=texte_vitesse(None, un_moins) if un_moins else ABSENT, gamma=nombre(gamma)),
        tr("v.masse", ejection=nombre(r.get("vitesse_ejection_c")), rapport=nombre(r.get("rapport_de_masse"))),
        tr("v.energie.carburant", energie=texte_energie(r.get("energie_carburant_par_tonne_utile"))),
        tr("v.energie.mouvement", energie=texte_energie(r.get("energie_cinetique_max_par_tonne"))),
        tr("v.fond", t=nombre(r.get("decalage_fond_cosmologique_k"))),
    ]
    if destination and _source(destination):
        lignes.append(f"<span style='color:{style.CENDRE}'>"
                      + tr("v.source", source=_html(_source(destination))) + "</span>")
    return _paragraphes(lignes, tr("v.expansion") if r.get("expansion_negligee_a_tort") else "")


def _annees(valeur):
    return None if valeur is None else float(valeur) * 365.25 * 86400.0


def texte_situation(r: dict, astre: dict | None = None) -> str:
    """Ce qu'on subit, immobile, à cet endroit — en phrases simples (HTML)."""
    if not r.get("ok"):
        code = str(r.get("code") or "format")
        return _paragraphes([], _html(tr("s.refus") if code == "refus" else tr("erreur." + code)))
    maree = r.get("maree_tete_pieds_g")
    verdict = sum(abs(maree) >= s for s in SEUILS_MAREE) if maree is not None else 0
    taux = r.get("taux_horloge")
    periode = r.get("periode_orbite_s")
    lignes = [
        tr("s.lieu", r=nombre(r.get("r")), nom=_html(nom_de(astre or {"cle": r.get("astre")})),
           longueur=longueur(r.get("r_m"))),
        tr("s.poussee", g=nombre(r.get("poussee_surplace_g"))),
        tr("s.maree", g=nombre(abs(maree)) if maree is not None else ABSENT, verdict=tr(f"maree.{verdict}")),
        tr("s.liberation", vitesse=texte_vitesse(r.get("v_liberation_c"))),
        tr("s.horloge", duree=duree(3600.0 / taux) if taux else ABSENT),
        tr("s.energie", kg=texte_energie(r.get("energie_evasion_par_kg")),
           vaisseau=texte_energie(r.get("energie_evasion_1000t"))),
        tr("s.orbite", duree=duree(periode)) if periode is not None else tr("s.orbite.aucune"),
    ]
    return _paragraphes(lignes)


class Fenetre(QtWidgets.QMainWindow):
    """Fenêtre principale du lanceur."""

    _catalogue_recu = QtCore.pyqtSignal(object)       # dict du catalogue (ou de l'erreur)
    _machine = QtCore.pyqtSignal(object)              # dict du relevé
    _resultat = QtCore.pyqtSignal(str, int, object)   # (« voyage » ou « situation », numéro de passe, dict)
    _maj_signal = QtCore.pyqtSignal(object, bool)

    def __init__(self, donnees: Path):
        super().__init__()
        self.donnees = Path(donnees)
        self.reglages = QtCore.QSettings(str(self.donnees / "reglages.ini"), QtCore.QSettings.Format.IniFormat)
        self.astres: list[dict] = []
        self.destinations: list[dict] = []
        self._erreur_catalogue = ""                   # code d'erreur si le catalogue n'a pas pu être lu
        self._profil: dict = {}
        self._passes = {"voyage": 0, "situation": 0}
        self._recus: dict[str, tuple[int, dict | None]] = {"voyage": (0, None), "situation": (0, None)}
        self._jeu: QtCore.QProcess | None = None
        self._boite_maj = None
        self._etiquettes: list[tuple[QtWidgets.QLabel, str, bool]] = []
        self.setWindowTitle("Ergosphère")
        logo = RACINE / "logo_256.png"
        if logo.exists():
            self.setWindowIcon(QtGui.QIcon(str(logo)))
        self.resize(1180, 820)
        self.setMinimumSize(1000, 780)
        self._minuteries = {}
        for sorte in self._passes:
            minuterie = QtCore.QTimer(self)
            minuterie.setSingleShot(True)
            minuterie.setInterval(120)                # on attend la fin de la saisie avant de calculer
            minuterie.timeout.connect(lambda s=sorte: self._calculer(s))
            self._minuteries[sorte] = minuterie
        self._construire()
        self._construire_menus()
        self._catalogue_recu.connect(self._recevoir_catalogue)
        self._machine.connect(self._recevoir_machine)
        self._resultat.connect(self._recevoir_resultat)
        self._maj_signal.connect(self._update_result)
        self._fil(lambda: self._emettre(self._catalogue_recu, coeur.catalogue()), "ergosphere-catalogue")
        self._fil(lambda: self._emettre(self._machine, coeur.profil_machine()), "ergosphere-machine")

    # ------------------------------------------------------------------ fils de travail
    # Un fil qui émet un signal vers une fenêtre en cours de destruction peut faire planter l'interpréteur
    # à la sortie : les fils sont suivis, n'émettent plus rien une fois la fenêtre fermée, et la fermeture
    # les attend un court instant.
    def _fil(self, travail, nom: str):
        fil = threading.Thread(target=travail, daemon=True, name=nom)
        self._fils = [f for f in getattr(self, "_fils", []) if f.is_alive()] + [fil]
        fil.start()

    def _emettre(self, signal, *valeurs):
        if not getattr(self, "_fermee", False):
            signal.emit(*valeurs)

    def attendre_fils(self, delai: float = 5.0):
        """Ferme le robinet des signaux, puis attend la fin des fils de travail (au plus `delai` secondes)."""
        self._fermee = True
        for fil in getattr(self, "_fils", []):
            fil.join(delai)

    def calculs_finis(self) -> bool:
        """Vrai quand le catalogue est lu et que les deux onglets de calcul affichent leur dernier résultat."""
        return (bool(self.astres or self._erreur_catalogue)
                and not any(m.isActive() for m in self._minuteries.values())
                and all(self._recus[s][0] == self._passes[s] for s in self._passes))

    # ------------------------------------------------------------------ construction
    def _etiquette(self, cle: str, objet: str = "", majuscules: bool = False) -> QtWidgets.QLabel:
        """Étiquette dont le texte suit la langue (retraduite par _traduire)."""
        etiquette = QtWidgets.QLabel()
        if objet:
            etiquette.setObjectName(objet)
        self._etiquettes.append((etiquette, cle, majuscules))
        return etiquette

    @staticmethod
    def _carte() -> tuple[QtWidgets.QFrame, QtWidgets.QVBoxLayout]:
        carte = QtWidgets.QFrame()
        carte.setObjectName("carte")
        boite = QtWidgets.QVBoxLayout(carte)
        boite.setContentsMargins(22, 16, 22, 16)
        boite.setSpacing(10)
        return carte, boite

    @staticmethod
    def _nombre(mini: float, maxi: float, valeur: float, decimales: int = 3) -> QtWidgets.QDoubleSpinBox:
        champ = QtWidgets.QDoubleSpinBox()
        champ.setDecimals(decimales)
        champ.setRange(mini, maxi)
        champ.setValue(valeur)
        champ.setStepType(QtWidgets.QAbstractSpinBox.StepType.AdaptiveDecimalStepType)
        champ.setKeyboardTracking(False)              # on calcule à la fin de la saisie, pas à chaque chiffre
        champ.setMinimumWidth(190)
        return champ

    def _formulaire(self) -> QtWidgets.QFormLayout:
        formulaire = QtWidgets.QFormLayout()
        formulaire.setHorizontalSpacing(18)
        formulaire.setVerticalSpacing(9)
        formulaire.setLabelAlignment(Qt.AlignmentFlag.AlignLeft | Qt.AlignmentFlag.AlignVCenter)
        formulaire.setFieldGrowthPolicy(QtWidgets.QFormLayout.FieldGrowthPolicy.AllNonFixedFieldsGrow)
        return formulaire

    def _zone_resultat(self, objet: str = "resultat") -> tuple[QtWidgets.QScrollArea, QtWidgets.QLabel]:
        """Texte riche dans une zone défilante : un long résultat ne tasse jamais le reste de la page."""
        texte = QtWidgets.QLabel()
        texte.setObjectName(objet)
        texte.setWordWrap(True)
        texte.setTextFormat(Qt.TextFormat.RichText)
        texte.setTextInteractionFlags(Qt.TextInteractionFlag.TextSelectableByMouse)
        texte.setAlignment(Qt.AlignmentFlag.AlignTop | Qt.AlignmentFlag.AlignLeft)
        zone = QtWidgets.QScrollArea()
        zone.setWidgetResizable(True)
        zone.setFrameShape(QtWidgets.QFrame.Shape.NoFrame)
        zone.setHorizontalScrollBarPolicy(Qt.ScrollBarPolicy.ScrollBarAlwaysOff)
        zone.setWidget(texte)
        return zone, texte

    def _construire(self):
        centre = QtWidgets.QWidget()
        self.setCentralWidget(centre)
        racine = QtWidgets.QVBoxLayout(centre)
        racine.setContentsMargins(22, 16, 22, 12)
        racine.setSpacing(10)

        entete = QtWidgets.QHBoxLayout()
        logo = RACINE / "logo_64.png"
        if logo.exists():
            image = QtWidgets.QLabel()
            image.setPixmap(QtGui.QPixmap(str(logo)))
            entete.addWidget(image)
        titres = QtWidgets.QVBoxLayout()
        titres.setSpacing(0)
        titre = QtWidgets.QLabel("Ergosphère")
        titre.setObjectName("titre")
        titres.addWidget(titre)
        titres.addWidget(self._etiquette("app.sous_titre", "sous_titre"))
        entete.addLayout(titres)
        entete.addStretch(1)
        racine.addLayout(entete)

        self.onglets = QtWidgets.QTabWidget()
        self.onglets.setDocumentMode(True)
        for page in (self._page_vol(), self._page_voyage(), self._page_situation(), self._page_lentille()):
            self.onglets.addTab(page, "")
        racine.addWidget(self.onglets, 1)
        self.statusBar().setSizeGripEnabled(False)
        self._traduire()
        self._changement_moteur()                     # (fige la vitesse d'éjection du moteur proposé)
        try:
            retenu = int(self.reglages.value("niveau", 1))
        except (TypeError, ValueError):
            retenu = 1
        self.niveau.setCurrentIndex(max(0, self.niveau.findData(retenu)))

    def _page_vol(self) -> QtWidgets.QWidget:
        page = QtWidgets.QWidget()
        corps = QtWidgets.QHBoxLayout(page)
        corps.setContentsMargins(0, 8, 0, 0)
        corps.setSpacing(16)

        gauche = QtWidgets.QVBoxLayout()
        gauche.addWidget(self._etiquette("astres.titre", "section", majuscules=True))
        self.liste = QtWidgets.QListWidget()
        self.liste.setFixedWidth(310)
        self.liste.setVerticalScrollMode(QtWidgets.QAbstractItemView.ScrollMode.ScrollPerPixel)
        self.liste.currentItemChanged.connect(lambda *_: self._changement_astre())
        self.liste.itemDoubleClicked.connect(lambda *_: self.lancer())
        gauche.addWidget(self.liste, 1)
        corps.addLayout(gauche)

        milieu = QtWidgets.QVBoxLayout()
        milieu.setSpacing(12)
        carte, fiche = self._carte()
        self.nom = QtWidgets.QLabel()
        self.nom.setObjectName("nom_astre")
        self.nom.setWordWrap(True)
        fiche.addWidget(self.nom)
        self.etat = QtWidgets.QLabel()
        self.etat.setObjectName("secondaire")
        self.etat.setWordWrap(True)
        fiche.addWidget(self.etat)
        zone, self.details = self._zone_resultat("fiche")
        fiche.addWidget(zone, 1)
        milieu.addWidget(carte, 1)
        self.machine = QtWidgets.QLabel("…")
        self.machine.setObjectName("secondaire")
        self.machine.setWordWrap(True)
        milieu.addWidget(self.machine)
        corps.addLayout(milieu, 1)

        droite = QtWidgets.QVBoxLayout()
        droite.setSpacing(12)
        carte, boite = self._carte()
        carte.setFixedWidth(360)
        boite.addWidget(self._etiquette("vol.reglages", "section", majuscules=True))
        formulaire = self._formulaire()
        formulaire.setRowWrapPolicy(QtWidgets.QFormLayout.RowWrapPolicy.WrapAllRows)   # étiquette au-dessus du champ
        formulaire.setVerticalSpacing(5)
        self.depart = QtWidgets.QComboBox()
        self.depart.currentIndexChanged.connect(lambda *_: self._borner_rayon())
        formulaire.addRow(self._etiquette("vol.depart"), self.depart)
        self.rayon = self._nombre(0.1, 1e13, RAYON_VOL)
        self.rayon.valueChanged.connect(lambda *_: self._afficher_aide_rayon())
        formulaire.addRow(self._etiquette("vol.rayon"), self.rayon)
        self.aide_rayon = QtWidgets.QLabel()
        self.aide_rayon.setObjectName("secondaire")
        self.aide_rayon.setWordWrap(True)
        self.aide_rayon.setMinimumHeight(58)          # trois lignes : la carte ne bouge pas quand le texte change
        self.aide_rayon.setAlignment(Qt.AlignmentFlag.AlignTop | Qt.AlignmentFlag.AlignLeft)
        formulaire.addRow(self.aide_rayon)
        self.rotation = self._nombre(0.0, coeur.ROTATION_MAX, 0.0)
        self.rotation.setStepType(QtWidgets.QAbstractSpinBox.StepType.DefaultStepType)
        self.rotation.setSingleStep(0.05)
        self.rotation.valueChanged.connect(lambda *_: self._borner_rayon())
        formulaire.addRow(self._etiquette("vol.rotation"), self.rotation)
        self.masse = self._nombre(1.0, 1e9, 1000.0, decimales=0)
        formulaire.addRow(self._etiquette("vol.masse"), self.masse)
        self.qualite = QtWidgets.QComboBox()
        formulaire.addRow(self._etiquette("vol.qualite"), self.qualite)
        self.niveau = QtWidgets.QComboBox()
        self.niveau.currentIndexChanged.connect(
            lambda *_: self.reglages.setValue("niveau", self.niveau.currentData() or 1))
        formulaire.addRow(self._etiquette("vol.niveau"), self.niveau)
        self.disque_froid = QtWidgets.QCheckBox()
        formulaire.addRow(self.disque_froid)
        boite.addLayout(formulaire)
        boite.addStretch(1)
        droite.addWidget(carte, 1)
        self.btn_ecole = QtWidgets.QPushButton()
        self.btn_ecole.clicked.connect(self.apprendre)
        droite.addWidget(self.btn_ecole)
        self.btn_visite = QtWidgets.QPushButton()
        self.btn_visite.clicked.connect(self.visiter)
        droite.addWidget(self.btn_visite)
        self.btn_lancer = QtWidgets.QPushButton()
        self.btn_lancer.setObjectName("principal")
        self.btn_lancer.setDefault(True)
        self.btn_lancer.clicked.connect(self.lancer)
        droite.addWidget(self.btn_lancer)
        corps.addLayout(droite)
        return page

    def _page_calcul(self, cle_reglages: str, cle_resultat: str, formulaire: QtWidgets.QFormLayout,
                     pied: list[QtWidgets.QWidget] = ()):
        """Mise en page commune aux onglets Voyage et Situation : réglages à gauche, phrases à droite."""
        page = QtWidgets.QWidget()
        corps = QtWidgets.QHBoxLayout(page)
        corps.setContentsMargins(0, 8, 0, 0)
        corps.setSpacing(16)
        carte, boite = self._carte()
        carte.setFixedWidth(500)
        boite.addWidget(self._etiquette(cle_reglages, "section", majuscules=True))
        boite.addLayout(formulaire)
        boite.addStretch(1)
        for element in pied:
            boite.addWidget(element)
        corps.addWidget(carte)
        carte, boite = self._carte()
        boite.addWidget(self._etiquette(cle_resultat, "section", majuscules=True))
        zone, texte = self._zone_resultat()
        boite.addWidget(zone, 1)
        corps.addWidget(carte, 1)
        return page, texte

    def _page_voyage(self) -> QtWidgets.QWidget:
        formulaire = self._formulaire()
        self.destination = QtWidgets.QComboBox()
        self.destination.currentIndexChanged.connect(lambda *_: self._changement_destination())
        formulaire.addRow(self._etiquette("voyage.destination"), self.destination)
        self.distance = self._nombre(0.001, 1e11, 4.2465)
        self.distance.valueChanged.connect(lambda *_: self._demander("voyage"))
        formulaire.addRow(self._etiquette("voyage.distance"), self.distance)
        self.acceleration = self._nombre(0.01, 1000.0, 1.0, decimales=2)
        self.acceleration.valueChanged.connect(lambda *_: self._demander("voyage"))
        formulaire.addRow(self._etiquette("voyage.acceleration"), self.acceleration)
        self.profil = QtWidgets.QComboBox()
        self.profil.currentIndexChanged.connect(lambda *_: (self._afficher_partir(), self._demander("voyage")))
        formulaire.addRow(self._etiquette("voyage.profil"), self.profil)
        self.moteur = QtWidgets.QComboBox()
        self.moteur.currentIndexChanged.connect(lambda *_: self._changement_moteur())
        formulaire.addRow(self._etiquette("voyage.moteur"), self.moteur)
        self.ejection = self._nombre(0.001, 1.0, 1.0)
        self.ejection.valueChanged.connect(lambda *_: self._demander("voyage"))
        formulaire.addRow(self._etiquette("voyage.ejection"), self.ejection)
        self.aide_partir = QtWidgets.QLabel()
        self.aide_partir.setObjectName("secondaire")
        self.aide_partir.setWordWrap(True)
        self.btn_partir = QtWidgets.QPushButton()
        self.btn_partir.setObjectName("principal")
        self.btn_partir.clicked.connect(self.partir)
        page, self.texte_voyage = self._page_calcul("voyage.reglages", "voyage.resultat", formulaire,
                                                    pied=[self.aide_partir, self.btn_partir])
        return page

    def _page_situation(self) -> QtWidgets.QWidget:
        formulaire = self._formulaire()
        self.lieu_astre = QtWidgets.QComboBox()
        self.lieu_astre.currentIndexChanged.connect(lambda *_: self._changement_lieu())
        formulaire.addRow(self._etiquette("situation.astre"), self.lieu_astre)
        self.lieu_rayon = self._nombre(0.1, 1e13, RAYON_PAR_DEFAUT)
        self.lieu_rayon.valueChanged.connect(lambda *_: self._demander("situation"))
        formulaire.addRow(self._etiquette("situation.rayon"), self.lieu_rayon)
        page, self.texte_situation = self._page_calcul("situation.reglages", "situation.resultat", formulaire)
        return page

    def _page_lentille(self) -> QtWidgets.QWidget:
        formulaire = self._formulaire()
        self.figure = QtWidgets.QComboBox()
        for figure in coeur.FIGURES_LENTILLE:
            self.figure.addItem("", figure)
        formulaire.addRow(self._etiquette("lentille.figure"), self.figure)
        self.btn_observer = QtWidgets.QPushButton()
        self.btn_observer.setObjectName("principal")
        self.btn_observer.clicked.connect(self.observer)
        page, self.texte_lentille = self._page_calcul("lentille.reglages", "lentille.resultat", formulaire,
                                                      pied=[self.btn_observer])
        return page

    def observer(self):
        """Ouvre la scène « lentille gravitationnelle » sur la figure choisie."""
        if self._jeu is not None:
            return
        try:
            commande = coeur.commande_lentille(self.figure.currentData(), langue=langue(),
                                               niveau=self.niveau.currentData())
        except ValueError:
            QtWidgets.QMessageBox.warning(self, "Ergosphère", tr("erreur.reglage"))
            return
        self._demarrer_jeu(commande, tr("etat.lentille_lancee"))

    def visiter(self):
        """Ouvre la visite guidée : neuf étapes commentées, sans pilotage."""
        if self._jeu is not None:
            return
        self._demarrer_jeu(coeur.commande_visite(langue=langue()), tr("etat.visite_lancee"))

    def apprendre(self):
        """Ouvre l'école de pilotage : huit leçons, chacune avec un but vérifié sur le vol."""
        if self._jeu is not None:
            return
        self._demarrer_jeu(coeur.commande_ecole(langue=langue()), tr("etat.ecole_lancee"))

    def _construire_menus(self):
        barre = self.menuBar()
        barre.clear()
        fichier = barre.addMenu(tr("menu.fichier"))
        fichier.addAction(tr("menu.quitter"), self.close)

        menu_langue = barre.addMenu(tr("menu.langue"))
        groupe = QtGui.QActionGroup(self)
        choix = self.reglages.value("langue", "auto")
        for code in ("auto", *LANGUES):
            action = menu_langue.addAction(tr(f"menu.langue.{code}"))
            action.setCheckable(True)
            action.setChecked(choix == code)
            action.triggered.connect(lambda _=False, c=code: self._changer_langue(c))
            groupe.addAction(action)

        aide = barre.addMenu(tr("menu.aide"))
        aide.addAction(tr("menu.manuel"), self._ouvrir_manuel)
        aide.addAction(tr("menu.signaler"), self._signaler_probleme)
        aide.addAction(tr("menu.maj"), lambda: self._check_update(manual=True))
        aide.addSeparator()
        self.act_autoreport = aide.addAction(tr("menu.rapports"))
        self.act_autoreport.setCheckable(True)
        try:
            import reporting
            self.act_autoreport.setChecked(reporting.consentement() is True)
        except Exception:
            self.act_autoreport.setEnabled(False)
        self.act_autoreport.toggled.connect(self._basculer_rapports)
        aide.addSeparator()
        aide.addAction(tr("menu.a_propos"), self._a_propos)

    # ------------------------------------------------------------------ langue
    @staticmethod
    def _garnir(liste: QtWidgets.QComboBox, elements: list[tuple[str, object]]):
        """Remplit une liste déroulante en gardant le choix courant (reconnu par sa donnée)."""
        choisi = liste.currentData()
        liste.blockSignals(True)
        liste.clear()
        for texte, donnee in elements:
            liste.addItem(texte, donnee)
        position = liste.findData(choisi) if choisi is not None else -1
        liste.setCurrentIndex(max(0, position))
        liste.blockSignals(False)

    def _traduire(self):
        for etiquette, cle, majuscules in self._etiquettes:
            etiquette.setText(tr(cle).upper() if majuscules else tr(cle))
        for i, cle in enumerate(("onglet.vol", "onglet.voyage", "onglet.situation", "onglet.lentille")):
            self.onglets.setTabText(i, tr(cle))
        for i, figure in enumerate(coeur.FIGURES_LENTILLE):
            self.figure.setItemText(i, tr(f"lentille.figure.{figure}"))
        self.btn_observer.setText(tr("bouton.observer"))
        self.texte_lentille.setText(tr("lentille.texte"))
        # Virgule décimale en français, point en anglais, quelle que soit la langue du système.
        locale = QtCore.QLocale(QtCore.QLocale.Language.French if langue() == "fr" else QtCore.QLocale.Language.English)
        locale.setNumberOptions(QtCore.QLocale.NumberOption.OmitGroupSeparator)
        for champ, suffixe in ((self.rayon, "unite.gmc2"), (self.lieu_rayon, "unite.gmc2"), (self.masse, "unite.tonnes"),
                               (self.distance, "unite.al.suffixe"), (self.acceleration, "unite.g"),
                               (self.ejection, "unite.c"), (self.rotation, "")):
            champ.setLocale(locale)
            champ.setSuffix(tr(suffixe) if suffixe else "")
        self.rotation.setToolTip(tr("vol.rotation.aide") if self.rotation.isEnabled() else tr("vol.rotation.sans_objet"))
        self.acceleration.setToolTip(tr("voyage.acceleration.aide"))
        self.disque_froid.setText(tr("vol.disque_froid"))
        self.disque_froid.setToolTip(tr("vol.disque_froid.aide"))
        self.btn_lancer.setText(tr("bouton.lancer"))
        self.btn_ecole.setText(tr("bouton.ecole"))
        self.btn_ecole.setToolTip(tr("bouton.ecole.aide"))
        self.btn_visite.setText(tr("bouton.visite"))
        self.btn_visite.setToolTip(tr("bouton.visite.aide"))
        self._garnir(self.depart, [(tr(f"depart.{d}"), d) for d in coeur.DEPARTS])
        self._garnir(self.profil, [(tr("profil.retournement"), "retournement"), (tr("profil.survol"), "survol")])
        self._garnir(self.moteur, [(tr(f"moteur.{nom}"), nom) for nom, _ in MOTEURS])
        self._garnir(self.niveau, [(tr(f"niveau.{n}"), n) for n in coeur.NIVEAUX])
        self.niveau.setToolTip(tr("vol.niveau.aide"))
        self.btn_partir.setText(tr("bouton.partir"))
        self._garnir_qualite()
        self._afficher_machine()
        self._remplir_catalogue()
        self._afficher_partir()
        self._afficher_resultat("voyage")
        self._afficher_resultat("situation")

    def _changer_langue(self, code: str):
        self.reglages.setValue("langue", code)
        definir_langue(None if code == "auto" else code)
        self._construire_menus()
        self._traduire()

    # ------------------------------------------------------------------ catalogue
    def _recevoir_catalogue(self, r: dict):
        if r.get("ok"):
            self.astres = [a for a in r["astres"] if isinstance(a, dict) and a.get("cle")]
            self.destinations = [d for d in r["destinations"] if isinstance(d, dict) and d.get("cle")]
            self._erreur_catalogue = "" if self.astres else "format"
        else:
            self._erreur_catalogue = str(r.get("code") or "format")
        self._remplir_catalogue()
        self.destination.setCurrentIndex(0)           # (la liste ne portait jusque-là que « distance libre »)
        self._changement_destination()
        self._changement_lieu()
        self._afficher_resultat("voyage")
        self._afficher_resultat("situation")

    def _remplir_catalogue(self):
        """Remet les astres et les destinations dans les trois onglets, dans la langue courante."""
        choisi = self._cle_choisie()
        self.liste.blockSignals(True)
        self.liste.clear()
        for a in self.astres:
            resume = tr("astre.resume", genre=genre_de(a), masse=tr("astre.masse", n=nombre(a.get("masse_solaire"))))
            element = QtWidgets.QListWidgetItem(f"{nom_de(a)}\n{resume}")
            element.setData(Qt.ItemDataRole.UserRole, a["cle"])
            self.liste.addItem(element)
            if a["cle"] == choisi:
                self.liste.setCurrentItem(element)
        self.liste.blockSignals(False)
        if self.liste.currentItem() is None and self.liste.count():
            # premier choix : un trou noir, c'est pour lui qu'on vient
            depart = next((i for i, a in enumerate(self.astres) if a.get("genre") == "trou_noir"), 0)
            self.liste.setCurrentRow(depart)                 # (déclenche _changement_astre)
        else:
            self._afficher_fiche()
            self._afficher_aide_rayon()
        premier = self.lieu_astre.count() == 0
        self._garnir(self.lieu_astre, [(nom_de(a), a["cle"]) for a in self.astres])
        if premier and self.astres:
            self.lieu_astre.blockSignals(True)               # même premier choix que dans l'onglet Vol
            self.lieu_astre.setCurrentIndex(self.lieu_astre.findData(self._cle_choisie()))
            self.lieu_astre.blockSignals(False)
        destinations = [(f"{nom_de(d)} — {tr('unite.al', n=nombre(d.get('distance_al')))}", d["cle"])
                        for d in self.destinations]
        self._garnir(self.destination, [*destinations, (tr("voyage.libre"), "")])

    def _cle_choisie(self) -> str | None:
        element = self.liste.currentItem()
        return element.data(Qt.ItemDataRole.UserRole) if element else None

    def _astre(self, cle) -> dict | None:
        return next((a for a in self.astres if a["cle"] == cle), None)

    def astre_choisi(self) -> dict | None:
        """L'astre sélectionné dans l'onglet Vol."""
        return self._astre(self._cle_choisie())

    # ------------------------------------------------------------------ onglet Vol
    def _changement_astre(self):
        a = self.astre_choisi()
        trou = bool(a and a.get("genre") == "trou_noir")
        self.rotation.blockSignals(True)
        self.rotation.setEnabled(trou)
        self.rotation.setValue(float(a.get("rotation") or 0.0) if trou else 0.0)
        self.rotation.setToolTip(tr("vol.rotation.aide") if trou else tr("vol.rotation.sans_objet"))
        self.rotation.blockSignals(False)
        disque = bool(a and a.get("disque"))
        self.disque_froid.setEnabled(disque)
        if not disque:
            self.disque_froid.setChecked(False)
        self._afficher_fiche()
        self._borner_rayon(remettre=True)

    @staticmethod
    def _rayon_propose(astre: dict, mini: float, en_vol: bool = True) -> float:
        surface = float(astre.get("rayon_geometrique") or 0.0)
        # Autour d'un disque d'accrétion, on part du large : de près on est dedans et on n'en voit rien.
        large = (RAYON_AVEC_DISQUE if astre.get("disque") else RAYON_VOL) if en_vol else RAYON_PAR_DEFAUT
        return max(large, 1.5 * surface, mini)

    def rotation_choisie(self) -> float | None:
        """Rotation réglée pour un trou noir ; None pour un astre à surface (celle du catalogue vaut)."""
        a = self.astre_choisi()
        return self.rotation.value() if a and a.get("genre") == "trou_noir" else None

    def _borner_rayon(self, remettre: bool = False):
        """Le rayon de départ reste au-dessus de la surface, ou de ce que le départ choisi exige."""
        a = self.astre_choisi()
        if a is None:
            return
        mini = coeur.rayon_minimal(a, self.depart.currentData() or "orbite", self.rotation_choisie())
        mini = math.ceil(mini * 1000.0) / 1000.0
        self.rayon.setMinimum(mini)
        if remettre:
            self.rayon.setValue(self._rayon_propose(a, mini))
        self._afficher_aide_rayon()

    def _afficher_aide_rayon(self):
        a = self.astre_choisi()
        if a is None:
            self.aide_rayon.setText("")
            return
        distance = longueur(self.rayon.value() * float(a.get("longueur_m") or 0.0))
        if a.get("genre") == "trou_noir":
            self.aide_rayon.setText(tr("vol.rayon.aide.trou", longueur=distance,
                                       horizon=nombre(coeur.horizon(self.rotation.value())),
                                       mini=nombre(self.rayon.minimum(), 4)))
        else:
            self.aide_rayon.setText(tr("vol.rayon.aide.astre", longueur=distance,
                                       surface=nombre(a.get("rayon_geometrique"))))

    def _afficher_fiche(self):
        a = self.astre_choisi()
        self.btn_lancer.setEnabled(bool(a and self._jeu is None))
        if a is None:
            self.nom.setText("")
            self.details.setText("")
            self.etat.setObjectName("refus" if self._erreur_catalogue else "secondaire")
            self.etat.setText(tr("erreur." + self._erreur_catalogue) if self._erreur_catalogue
                              else tr("astres.chargement"))
            self.etat.setVisible(True)
        else:
            self.nom.setText(nom_de(a))
            self.etat.setObjectName("attention")
            self.etat.setText(tr("fiche.reserve"))
            self.etat.setVisible(a_des_reserves(a))
            self.details.setText(self._tableau(a))
        self.etat.style().unpolish(self.etat)
        self.etat.style().polish(self.etat)

    def _tableau(self, a: dict) -> str:
        unite = float(a.get("longueur_m") or 0.0)
        trou = a.get("genre") == "trou_noir"
        lignes = [
            (tr("fiche.genre"), genre_de(a)),
            (tr("fiche.masse"), tr("fiche.masse.valeur", n=nombre(a.get("masse_solaire")))),
        ]
        if trou:
            rotation = float(a.get("rotation") or 0.0)
            lignes.append((tr("fiche.horizon"), longueur(coeur.horizon(rotation) * unite)))
            lignes.append((tr("fiche.rotation"), tr("fiche.rotation.valeur", a=nombre(rotation))))
        elif a.get("rayon_m") is not None:
            lignes.append((tr("fiche.rayon"), longueur(a["rayon_m"])))
        lignes.append((tr("fiche.unite"), longueur(unite)))
        if a.get("temperature_k") is not None:
            lignes.append((tr("fiche.temperature"), tr("unite.kelvin", n=nombre(a["temperature_k"]))))
        if a.get("distance_al"):
            lignes.append((tr("fiche.distance"), tr("unite.al", n=nombre(a["distance_al"]))))
        if trou:
            lignes.append((tr("fiche.disque"), tr("dlg.oui") if a.get("disque") else tr("dlg.non")))
        lignes.append((tr("fiche.source"), _source(a) or ABSENT))
        html = "".join(f"<tr><td style='color:{style.CENDRE};padding:4px 18px 4px 0;white-space:nowrap'>{_html(k)}</td>"
                       f"<td style='padding:4px 0'>{_html(v)}</td></tr>" for k, v in lignes)
        return f"<table cellspacing='0'>{html}</table>"

    # ------------------------------------------------------------------ machine et qualité
    def _recevoir_machine(self, profil: dict):
        self._profil = profil or {}
        self._garnir_qualite()
        self._afficher_machine()

    def classe_machine(self) -> int | None:
        """Classe de réglage proposée par le cœur pour cette machine (0, 1 ou 2), si elle est connue."""
        classe = (self._profil.get("reglage") or {}).get("classe")
        return classe if classe in (0, 1, 2) else None

    def _garnir_qualite(self):
        classe = self.classe_machine()
        auto = tr("qualite.auto") if classe is None else tr("qualite.auto.classe", classe=tr(f"qualite.{classe}").lower())
        self._garnir(self.qualite, [(auto, -1), *((tr(f"qualite.{q}"), q) for q in (0, 1, 2))])

    def qualite_choisie(self) -> int | None:
        """Qualité à passer à la scène ; None : elle choisira seule, d'après la machine."""
        choix = self.qualite.currentData()
        return self.classe_machine() if choix in (None, -1) else int(choix)

    def _afficher_machine(self):
        h = self._profil.get("hote") if self._profil else None
        if not h:
            self.machine.setText(tr("machine.inconnue") if coeur.trouver_outil() is None else "…")
            return
        memoire = (tr("machine.memoire", n=round(h["memoire_mio"] / 1024)) if h.get("memoire_mio")
                   else tr("machine.memoire.inconnue"))
        self.machine.setText(tr("machine.resume", systeme=h.get("systeme", ""), architecture=h.get("architecture", ""),
                                fils=h.get("fils_disponibles", ABSENT), memoire=memoire))

    # ------------------------------------------------------------------ lancement de la scène 3D
    def lancer(self):
        a = self.astre_choisi()
        if a is None or self._jeu is not None:
            return
        try:
            commande = coeur.commande_jeu(
                a["cle"], depart=self.depart.currentData() or "orbite", r0=self.rayon.value(),
                rotation=self.rotation_choisie(), langue=langue(), masse_tonnes=self.masse.value(),
                qualite=self.qualite_choisie(),
                disque_froid=self.disque_froid.isChecked() if a.get("disque") else None,
                niveau=self.niveau.currentData())
        except ValueError:
            QtWidgets.QMessageBox.warning(self, "Ergosphère", tr("erreur.reglage"))
            return
        self._demarrer_jeu(commande, tr("etat.jeu_lance", nom=nom_de(a)))

    def empechement_de_partir(self) -> str:
        """Clé du texte qui dit pourquoi le voyage ne peut pas se faire dans la scène ; vide s'il le peut.

        La scène ne fait que le voyage vers une destination du catalogue, avec retournement."""
        if self.destination_choisie() is None:
            return "partir.libre"
        if self.profil.currentData() == "survol":
            return "partir.survol"
        return "partir.en_cours" if self._jeu is not None else ""

    def _afficher_partir(self):
        raison = self.empechement_de_partir()
        self.btn_partir.setEnabled(not raison and bool(self.destinations))
        self.aide_partir.setText(tr(raison) if raison else tr("partir.pret"))

    def partir(self):
        """Fait le voyage de l'onglet Voyage dans la scène 3D."""
        d = self.destination_choisie()
        if d is None or self.empechement_de_partir():
            return
        try:
            commande = coeur.commande_croisiere(
                d["cle"], self.acceleration.value(), langue=langue(), masse_tonnes=self.masse.value(),
                qualite=self.qualite_choisie(), niveau=self.niveau.currentData())
        except ValueError:
            QtWidgets.QMessageBox.warning(self, "Ergosphère", tr("erreur.reglage"))
            return
        self._demarrer_jeu(commande, tr("etat.voyage_lance", nom=nom_de(d)))

    def _demarrer_jeu(self, commande: list[str] | None, message: str):
        if commande is None:
            QtWidgets.QMessageBox.warning(self, "Ergosphère", tr("erreur.jeu_absent"))
            return
        processus = QtCore.QProcess(self)
        processus.setProgram(commande[0])
        processus.setArguments(commande[1:])
        processus.setProcessChannelMode(QtCore.QProcess.ProcessChannelMode.ForwardedChannels)
        processus.finished.connect(self._jeu_fini)
        processus.errorOccurred.connect(self._jeu_erreur)
        self._jeu = processus
        self.btn_lancer.setEnabled(False)
        self._afficher_partir()
        processus.start()
        self.statusBar().showMessage(message)

    def _jeu_fini(self, code: int, etat):
        normal = etat == QtCore.QProcess.ExitStatus.NormalExit and code == 0
        self._jeu = None
        self.statusBar().showMessage(tr("etat.jeu_fini") if normal else tr("etat.jeu_plante", code=code), 10000)
        if not normal:
            try:
                import reporting
                reporting.envoyer("moteur", description=f"scène 3D arrêtée, code {code} ; {self._contexte()}",
                                  version=__version__)
            except Exception:
                pass
        self._afficher_fiche()
        self._afficher_partir()

    def _jeu_erreur(self, erreur):
        if erreur == QtCore.QProcess.ProcessError.FailedToStart:
            self._jeu = None
            self._afficher_fiche()
            self._afficher_partir()
            QtWidgets.QMessageBox.warning(self, "Ergosphère", tr("erreur.jeu_echec"))

    def _contexte(self) -> str:
        """Réglages du vol, pour un rapport : rien de personnel."""
        return (f"astre={self._cle_choisie()} depart={self.depart.currentData()} r0={self.rayon.value():g} "
                f"rotation={self.rotation_choisie()} masse={self.masse.value():g} qualite={self.qualite_choisie()} "
                f"disque_froid={self.disque_froid.isChecked()} niveau={self.niveau.currentData()} langue={langue()} "
                f"voyage={self.destination.currentData() or 'libre'} g={self.acceleration.value():g}")

    # ------------------------------------------------------------------ onglets Voyage et Situation
    def _changement_destination(self):
        d = self.destination_choisie()
        self.distance.blockSignals(True)
        self.distance.setEnabled(d is None)
        if d is not None and d.get("distance_al"):
            self.distance.setValue(float(d["distance_al"]))
        self.distance.blockSignals(False)
        self._afficher_partir()
        self._demander("voyage")

    def destination_choisie(self) -> dict | None:
        """La destination du catalogue choisie ; None pour une distance libre."""
        cle = self.destination.currentData()
        return next((d for d in self.destinations if d["cle"] == cle), None) if cle else None

    def _changement_moteur(self):
        ejection = dict(MOTEURS).get(self.moteur.currentData())
        self.ejection.blockSignals(True)
        self.ejection.setEnabled(ejection is None)
        if ejection is not None:
            self.ejection.setValue(ejection)
        self.ejection.blockSignals(False)
        self._demander("voyage")

    def _changement_lieu(self):
        a = self._astre(self.lieu_astre.currentData())
        if a is not None:
            mini = math.ceil(coeur.rayon_minimal(a, "immobile") * 1000.0) / 1000.0
            self.lieu_rayon.blockSignals(True)
            self.lieu_rayon.setMinimum(mini)
            self.lieu_rayon.setValue(self._rayon_propose(a, mini, en_vol=False))
            self.lieu_rayon.blockSignals(False)
        self._demander("situation")

    def _demander(self, sorte: str):
        """Programme un calcul : il part quand la saisie se calme."""
        if self.astres and not getattr(self, "_fermee", False):
            self._minuteries[sorte].start()

    def _calculer(self, sorte: str):
        self._passes[sorte] += 1
        passe = self._passes[sorte]
        if sorte == "voyage":
            d = self.destination_choisie()
            cible = d["cle"] if d is not None else self.distance.value()
            g, survol, ejection = self.acceleration.value(), self.profil.currentData() == "survol", self.ejection.value()
            travail = lambda: coeur.voyage(cible, g, survol=survol, ejection=ejection)  # noqa: E731
        else:
            cle, rayon = self.lieu_astre.currentData(), self.lieu_rayon.value()
            travail = lambda: coeur.situation(str(cle), rayon)  # noqa: E731
        self._fil(lambda: self._emettre(self._resultat, sorte, passe, travail()), f"ergosphere-{sorte}")

    def _recevoir_resultat(self, sorte: str, passe: int, r: dict):
        if passe != self._passes[sorte]:
            return                                    # résultat d'une passe périmée
        self._recus[sorte] = (passe, r)
        self._afficher_resultat(sorte)

    def _afficher_resultat(self, sorte: str):
        r = self._recus[sorte][1]
        cible = self.texte_voyage if sorte == "voyage" else self.texte_situation
        if r is None:
            erreur = tr("erreur." + self._erreur_catalogue) if self._erreur_catalogue else "…"
            cible.setText(_paragraphes([], _html(erreur)) if self._erreur_catalogue else erreur)
        elif sorte == "voyage":
            cible.setText(texte_voyage(r, self.destination_choisie()))
        else:
            cible.setText(texte_situation(r, self._astre(r.get("astre")) or self._astre(self.lieu_astre.currentData())))

    def closeEvent(self, ev):
        for minuterie in self._minuteries.values():
            minuterie.stop()
        if self._boite_maj is not None:
            try:
                self._boite_maj.close()
            except RuntimeError:
                pass                # (déjà détruite par deleteLater)
        self.attendre_fils(3.0)
        super().closeEvent(ev)

    # ------------------------------------------------------------------ aide
    def _ouvrir_manuel(self):
        try:
            import interface_kit
            if interface_kit.ouvrir_manuel([RACINE / "docs"], langue()):
                return
        except Exception:
            pass
        QtWidgets.QMessageBox.information(self, "Ergosphère", tr("manuel.absent"))

    def _a_propos(self):
        boite = QtWidgets.QMessageBox(self)
        boite.setWindowTitle(tr("menu.a_propos").replace("&", ""))
        logo = RACINE / "logo_128.png"
        if logo.exists():
            boite.setIconPixmap(QtGui.QPixmap(str(logo)))
        boite.setText(tr("a_propos.texte", version=__version__))
        boite.exec()

    def _basculer_rapports(self, coche: bool):
        try:
            import reporting
            reporting.definir_consentement(bool(coche))
        except Exception:
            pass

    # ------------------------------------------------------------------ mise à jour (kit commun)
    def _check_update(self, manual: bool = False):
        if manual:
            self.statusBar().showMessage(tr("maj.recherche"))

        def worker():
            try:
                import updater
                info = updater.check(__version__)
                if not info and updater.DERNIERE_ERREUR:
                    info = {"erreur": updater.DERNIERE_ERREUR}
            except Exception as e:
                info = {"erreur": str(e) or type(e).__name__}
            self._emettre(self._maj_signal, info, manual)

        threading.Thread(target=worker, daemon=True, name="ergosphere-maj").start()

    def _maj_non_verifiee(self, erreur: str):
        """« Impossible de vérifier » n'est pas « à jour » (réseau coupé, certificat refusé…)."""
        import updater
        box = QtWidgets.QMessageBox(QtWidgets.QMessageBox.Icon.Warning, tr("maj.titre"),
                                    tr("maj.non_verifiee", version=__version__), parent=self)
        box.setDetailedText(erreur)
        page = box.addButton(tr("maj.page"), QtWidgets.QMessageBox.ButtonRole.AcceptRole)
        box.addButton(tr("maj.plus_tard"), QtWidgets.QMessageBox.ButtonRole.RejectRole)
        box.exec()
        if box.clickedButton() is page:
            QtGui.QDesktopServices.openUrl(QtCore.QUrl(f"https://github.com/{updater.REPO}/releases/latest"))

    def _update_result(self, info, manual: bool):
        self.statusBar().clearMessage()
        if info and "erreur" in info:
            if manual:
                self._maj_non_verifiee(info["erreur"])
            return
        if not info:
            if manual:
                QtWidgets.QMessageBox.information(self, tr("maj.titre"), tr("maj.a_jour", version=__version__))
            return
        try:
            import updater
            installe = bool(updater.is_packaged())
            page = f"https://github.com/{updater.REPO}/releases/latest"
        except Exception:
            installe, page = False, ""
        # Boîte NON modale et sans propriétaire : une boîte modale rattachée à une fenêtre
        # encore cachée au démarrage rendrait l'application inutilisable.
        box = QtWidgets.QMessageBox()
        box.setWindowTitle(tr("maj.titre"))
        box.setText(tr("maj.dispo", nouvelle=info["version"], version=__version__))
        notes = (info.get("notes") or "").strip()
        try:
            import updater
            notes = updater.notes_dans_la_langue(notes, langue())
        except Exception:
            pass
        if notes:
            box.setDetailedText(notes[:4000])
        oui = box.addButton(tr("maj.installer") if installe else tr("maj.page"), QtWidgets.QMessageBox.ButtonRole.AcceptRole)
        box.addButton(tr("maj.plus_tard"), QtWidgets.QMessageBox.ButtonRole.RejectRole)
        box.setModal(False)

        def choisi(bouton):
            # Lâcher la boîte APRÈS le clic : sans propriétaire, sa dernière référence Python la détruisait pendant
            # que Qt traitait encore le clic — le lanceur se fermait d'un coup (faute de segmentation), même défaut
            # que celui trouvé sur Cimes le 10/12/2026.
            box.deleteLater()
            QtCore.QTimer.singleShot(0, lambda: setattr(self, "_boite_maj", None))
            if bouton is not oui:
                return
            if not installe:
                if page:
                    QtGui.QDesktopServices.openUrl(QtCore.QUrl(page))
                return
            self._telecharger_maj(info)

        box.buttonClicked.connect(choisi)
        self._boite_maj = box
        box.show()

    def _telecharger_maj(self, info: dict):
        import updater
        if self._jeu is not None:
            QtWidgets.QMessageBox.warning(self, tr("maj.titre"), tr("maj.verrou"))
            return
        dlg = QtWidgets.QProgressDialog(tr("maj.telechargement"), None, 0, 100, self)
        dlg.setWindowTitle(tr("maj.titre"))
        dlg.setWindowModality(Qt.WindowModality.WindowModal)
        dlg.setCancelButton(None)
        dlg.setMinimumDuration(0)
        etat = {"fait": 0, "total": 0, "fini": False, "erreur": None, "pose": False}

        def _prog(done, total):
            etat["fait"], etat["total"] = done, total

        def worker():
            try:
                etat["pose"] = bool(updater.download_and_apply(info, progress=_prog))
            except Exception as exc:
                etat["erreur"] = exc
            finally:
                etat["fini"] = True

        threading.Thread(target=worker, daemon=True, name="ergosphere-maj-pose").start()
        poll = QtCore.QTimer(self)
        poll.setInterval(100)

        def tick():
            if not etat["fini"]:
                if etat["total"] > 0:
                    dlg.setValue(min(99, etat["fait"] * 100 // etat["total"]))
                return
            poll.stop()
            dlg.close()
            if etat["erreur"] is not None or not etat["pose"]:
                texte = str(etat["erreur"] or "archive")
                verrou = ("WinError 32" in texte or "used by another process" in texte
                          or isinstance(etat["erreur"], PermissionError))
                QtWidgets.QMessageBox.warning(self, tr("maj.titre"),
                                              tr("maj.verrou") if verrou else tr("maj.echec", erreur=texte))
                return
            QtWidgets.QMessageBox.information(self, tr("maj.titre"), tr("maj.redemarre"))
            try:
                updater.restart()
            finally:
                QtWidgets.QApplication.quit()

        poll.timeout.connect(tick)
        poll.start()
        self._maj_poll = poll

    # ------------------------------------------------------------------ rapports
    def _signaler_probleme(self):
        try:
            import reporting
        except Exception:
            return
        dlg = QtWidgets.QDialog(self)
        dlg.setWindowTitle(tr("signal.titre"))
        dlg.resize(560, 360)
        lo = QtWidgets.QVBoxLayout(dlg)
        lo.addWidget(QtWidgets.QLabel(tr("signal.invite")))
        texte = QtWidgets.QPlainTextEdit()
        texte.setPlaceholderText(tr("signal.exemple"))
        lo.addWidget(texte)
        note = QtWidgets.QLabel(tr("signal.note"))
        note.setWordWrap(True)
        lo.addWidget(note)
        btns = QtWidgets.QDialogButtonBox(QtWidgets.QDialogButtonBox.StandardButton.Ok
                                          | QtWidgets.QDialogButtonBox.StandardButton.Cancel)
        btns.button(QtWidgets.QDialogButtonBox.StandardButton.Ok).setText(tr("signal.envoyer"))
        btns.button(QtWidgets.QDialogButtonBox.StandardButton.Cancel).setText(tr("signal.annuler"))
        btns.accepted.connect(dlg.accept)
        btns.rejected.connect(dlg.reject)
        lo.addWidget(btns)
        if dlg.exec() != QtWidgets.QDialog.DialogCode.Accepted:
            return
        description = texte.toPlainText().strip()
        if not description:
            return
        accord = reporting.consentement()
        if accord is not True:
            reporting.definir_consentement(True)
        rapport = reporting.envoyer("manuel", description=description + "\n\n" + self._contexte(), version=__version__)
        if accord is not True:
            reporting.definir_consentement(bool(accord))
        chemin = None
        try:
            chemin = reporting.paquet_local(rapport, None)
        except Exception:
            pass
        msg = (tr("signal.parti") if rapport.get("transmis", True) and not chemin else tr("signal.local", chemin=chemin))
        QtWidgets.QMessageBox.information(self, tr("signal.merci"), msg)
