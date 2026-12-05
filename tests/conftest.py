"""Réglages communs des tests : données dans un dossier jetable, interface hors écran."""
import os
import sys
import tempfile
from pathlib import Path

import pytest

os.environ.setdefault("ERGOSPHERE_DONNEES", tempfile.mkdtemp(prefix="ergosphere-essais-"))
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
RACINE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RACINE))


def outil() -> Path | None:
    from ergosphere_lanceur import coeur
    return coeur.trouver_outil()


@pytest.fixture
def besoin_outil():
    """Saute le test si le cœur n'est pas compilé (cargo build --release -p ergosphere-outils)."""
    if outil() is None:
        pytest.skip("outil ergosphere non compilé")
    return outil()
