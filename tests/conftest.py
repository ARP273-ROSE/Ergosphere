"""Réglages communs des tests : données dans un dossier jetable, interface hors écran."""
import os
import sys
import tempfile
from pathlib import Path

import pytest

os.environ.setdefault("PERIASTRE_DONNEES", tempfile.mkdtemp(prefix="periastre-essais-"))
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
RACINE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RACINE))


def outil() -> Path | None:
    from periastre_lanceur import coeur
    return coeur.trouver_outil()


@pytest.fixture
def besoin_outil():
    """Saute le test si le cœur n'est pas compilé (cargo build --release -p periastre-outils)."""
    if outil() is None:
        pytest.skip("outil periastre non compilé")
    return outil()
