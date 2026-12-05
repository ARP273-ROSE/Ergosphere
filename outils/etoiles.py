#!/usr/bin/env python3
"""Fabrique jeu/ciel/etoiles.bin à partir du Bright Star Catalogue (Yale, 5e édition, Hoffleit et Warren 1991, catalogue CDS V/50).

Usage : outils/etoiles.py bsc5.dat.gz
Source : http://tdc-www.harvard.edu/catalogs/bsc5.dat.gz

Chaque étoile : 5 flottants 32 bits (x, y, z, flux, température), direction unitaire en coordonnées
galactiques (x vers le centre galactique, z vers le pôle nord galactique), flux = 10^(−0,4 V),
température de couleur tirée de B−V (Ballesteros 2012).
"""
import gzip, math, struct, sys
from pathlib import Path

sortie = Path(__file__).resolve().parent.parent / "jeu" / "ciel" / "etoiles.bin"
etoiles = []
with gzip.open(sys.argv[1], "rt", encoding="latin-1") as f:
    for ligne in f:
        try:
            lon, lat = math.radians(float(ligne[90:96])), math.radians(float(ligne[96:102]))
            v = float(ligne[102:107])
        except ValueError:
            continue                      # objets retirés du catalogue (novæ, amas) : pas de position
        try:
            bv = float(ligne[109:114])
        except ValueError:
            bv = 0.65                     # couleur inconnue : solaire
        t = 4600.0 * (1.0 / (0.92 * bv + 1.7) + 1.0 / (0.92 * bv + 0.62))
        etoiles.append((math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon), math.sin(lat),
                        10 ** (-0.4 * v), t))
etoiles.sort(key=lambda e: -e[3])
sortie.write_bytes(b"".join(struct.pack("<5f", *e) for e in etoiles))
print(f"{len(etoiles)} étoiles → {sortie.name} ; la plus brillante : flux {etoiles[0][3]:.2f}, {etoiles[0][4]:.0f} K")
