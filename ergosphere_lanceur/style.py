"""Apparence figée du lanceur : la même sur Windows, macOS et Linux, quel que soit le thème
du système. Le style lui-même (Fusion, palette complète, polices embarquées) est posé par le
module commun du kit ; ce fichier ne porte que les couleurs et la feuille de style d'Ergosphère.
"""
from __future__ import annotations

from pathlib import Path

POLICES = Path(__file__).resolve().parent / "polices"

VIDE = "#0F121B"        # fond général : noir bleuté de l'espace
VOILE = "#181C29"       # cartes, listes
VOILE_2 = "#222840"     # survol, lignes alternées
BORD = "#323A58"
CLAIR = "#E9ECF4"       # texte
CENDRE = "#929BB5"      # texte secondaire
ANNEAU = "#F0A64A"      # action : la lueur de l'anneau
ANNEAU_2 = "#F7C27C"
ORBITE = "#8FC1F2"      # liens, repères
VERT = "#6CC29A"
OCRE = "#E9B44C"        # attention
ROUGE = "#E8705F"       # refus
SUR_ANNEAU = "#17120A"  # texte posé sur la couleur d'action

COULEURS = {
    "fenetre": VIDE, "texte": CLAIR, "base": VOILE, "base_alt": VOILE_2,
    "bouton": VOILE_2, "texte_bouton": CLAIR, "selection": ANNEAU, "texte_selection": SUR_ANNEAU,
    "lien": ORBITE, "infobulle": VOILE_2, "texte_infobulle": CLAIR, "desactive": "#66708C",
    "clair": VOILE_2, "moyen": BORD, "sombre": "#080A10",
}

FEUILLE = f"""
QMainWindow, QDialog {{ background: {VIDE}; }}
QLabel#titre {{ font-size: 26px; font-weight: 700; color: {CLAIR}; }}
QLabel#sous_titre, QLabel#secondaire {{ color: {CENDRE}; }}
QLabel#nom_astre {{ font-size: 22px; font-weight: 700; }}
QLabel#section {{ color: {CENDRE}; font-weight: 600; letter-spacing: 1px; }}
QLabel#attention {{ color: {OCRE}; font-weight: 600; }}
QLabel#refus {{ color: {ROUGE}; font-weight: 600; }}
QLabel#resultat {{ font-size: 15px; }}
QLabel#fiche {{ background: transparent; }}
QFrame#carte {{ background: {VOILE}; border: 1px solid {BORD}; border-radius: 10px; }}
QScrollArea, QScrollArea > QWidget > QWidget {{ background: transparent; border: none; }}
QTabWidget::pane {{ border: none; top: 6px; }}
QTabBar::tab {{
    background: transparent; color: {CENDRE}; padding: 8px 22px; margin-right: 4px;
    border-bottom: 3px solid transparent; font-weight: 600; font-size: 15px;
}}
QTabBar::tab:hover {{ color: {CLAIR}; }}
QTabBar::tab:selected {{ color: {CLAIR}; border-bottom: 3px solid {ANNEAU}; }}
QListWidget {{
    background: {VOILE}; border: 1px solid {BORD}; border-radius: 10px; padding: 6px; outline: 0;
}}
QListWidget::item {{ padding: 8px 10px; border-radius: 7px; margin: 2px 0; }}
QListWidget::item:hover {{ background: {VOILE_2}; }}
QListWidget::item:selected {{ background: {ANNEAU}; color: {SUR_ANNEAU}; }}
QPushButton {{
    background: {VOILE_2}; border: 1px solid {BORD}; border-radius: 7px; padding: 8px 16px;
}}
QPushButton:hover {{ border-color: {ANNEAU}; }}
QPushButton:disabled {{ color: #66708C; }}
QPushButton#principal {{
    background: {ANNEAU}; color: {SUR_ANNEAU}; border: none; font-weight: 700; font-size: 15px;
    padding: 12px 34px;
}}
QPushButton#principal:hover {{ background: {ANNEAU_2}; }}
QPushButton#principal:disabled {{ background: {BORD}; color: #66708C; }}
QComboBox, QDoubleSpinBox {{
    background: {VIDE}; border: 1px solid {BORD}; border-radius: 6px; padding: 5px 8px; min-height: 22px;
    selection-background-color: {ANNEAU}; selection-color: {SUR_ANNEAU};
}}
QComboBox:hover, QDoubleSpinBox:hover, QComboBox:focus, QDoubleSpinBox:focus {{ border-color: {ANNEAU}; }}
QComboBox:disabled, QDoubleSpinBox:disabled {{ color: #66708C; background: {VOILE}; }}
QComboBox::drop-down {{ border: none; width: 24px; }}
QDoubleSpinBox::up-button, QDoubleSpinBox::down-button {{ width: 0; height: 0; border: none; }}
QComboBox QAbstractItemView {{
    background: {VOILE}; border: 1px solid {BORD}; outline: 0;
    selection-background-color: {ANNEAU}; selection-color: {SUR_ANNEAU};
}}
QCheckBox {{ spacing: 8px; }}
QCheckBox:disabled {{ color: #66708C; }}
QMenuBar {{ background: {VIDE}; border-bottom: 1px solid {BORD}; }}
QMenuBar::item {{ padding: 5px 10px; background: transparent; }}
QMenuBar::item:selected {{ background: {VOILE_2}; border-radius: 4px; }}
QMenu {{ background: {VOILE}; border: 1px solid {BORD}; padding: 4px; }}
QMenu::item {{ padding: 6px 26px 6px 22px; border-radius: 4px; }}
QMenu::item:selected {{ background: {ANNEAU}; color: {SUR_ANNEAU}; }}
QMenu::separator {{ height: 1px; background: {BORD}; margin: 4px 8px; }}
QStatusBar {{ background: {VIDE}; color: {CENDRE}; border-top: 1px solid {BORD}; }}
QPlainTextEdit, QLineEdit {{
    background: {VOILE}; border: 1px solid {BORD}; border-radius: 6px; padding: 5px;
    selection-background-color: {ANNEAU}; selection-color: {SUR_ANNEAU};
}}
QScrollBar:vertical {{ background: transparent; width: 11px; margin: 2px; }}
QScrollBar::handle:vertical {{ background: {BORD}; border-radius: 4px; min-height: 30px; }}
QScrollBar::add-line, QScrollBar::sub-line {{ height: 0; width: 0; }}
QToolTip {{ background: {VOILE_2}; color: {CLAIR}; border: 1px solid {BORD}; padding: 4px; }}
"""


def appliquer(app) -> None:
    """Fige l'apparence de toute l'application (fenêtre et boîtes de dialogue)."""
    import interface_kit
    interface_kit.appliquer_style(app, COULEURS, polices=POLICES, famille="Source Sans 3",
                                  taille=10.5, feuille=FEUILLE, sombre=True)
    interface_kit.installer_dialogues_fichiers()
