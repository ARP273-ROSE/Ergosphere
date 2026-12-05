#!/usr/bin/env python3
"""Logo d'Ergosphère : UNE source SVG (logo.svg), tout le reste en est rendu.

    QT_QPA_PLATFORM=offscreen python make_logo.py      (PyQt6 + Pillow)

Une orbite elliptique claire autour d'un disque noir cerclé d'un anneau lumineux ; le point
de l'orbite le plus proche de l'astre — le ergosphère — est marqué. Le disque noir est au foyer
de l'ellipse, comme le veut la première loi de Kepler.
Sorties : logo.svg (la source), logo_{16,32,64,128,256,512,1024}.png, logo.png (= 256),
logo.ico (Windows, multi-tailles) et logo.icns (macOS).
"""
import math
import sys
from pathlib import Path

ICI = Path(__file__).resolve().parent
NUIT, NUIT_BAS, ORBITE, ANNEAU, ANNEAU_CLAIR, POINT = "#1A2036", "#0A0C14", "#CFE3FA", "#F0A64A", "#FFE2B0", "#FFFFFF"
CENTRE = (286.0, 252.0)        # centre de l'ellipse
DEMI_AXES = (188.0, 146.0)     # demi-grand axe, demi-petit axe
PENCHE = -28.0                 # degrés


def construire_svg() -> str:
    n = 512
    (cx, cy), (a, b) = CENTRE, DEMI_AXES
    foyer = cx - math.sqrt(a * a - b * b)       # l'astre, à un foyer
    ergosphere = cx - a                          # le point de l'orbite le plus proche de lui
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<svg width="{n}" height="{n}" viewBox="0 0 {n} {n}" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="ciel" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{NUIT}"/>
      <stop offset="100%" stop-color="{NUIT_BAS}"/>
    </linearGradient>
    <radialGradient id="lueur" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="{ANNEAU}" stop-opacity="0"/>
      <stop offset="52%" stop-color="{ANNEAU}" stop-opacity="0.55"/>
      <stop offset="100%" stop-color="{ANNEAU}" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <rect x="16" y="16" width="480" height="480" rx="96" fill="url(#ciel)"/>
  <g transform="rotate({PENCHE:g} {cx:g} {cy:g})">
    <ellipse cx="{cx:g}" cy="{cy:g}" rx="{a:g}" ry="{b:g}" fill="none" stroke="{ORBITE}" stroke-width="11"/>
    <circle cx="{foyer:.1f}" cy="{cy:g}" r="84" fill="url(#lueur)"/>
    <circle cx="{foyer:.1f}" cy="{cy:g}" r="46" fill="none" stroke="{ANNEAU}" stroke-width="13"/>
    <circle cx="{foyer:.1f}" cy="{cy:g}" r="45" fill="none" stroke="{ANNEAU_CLAIR}" stroke-width="4"/>
    <circle cx="{foyer:.1f}" cy="{cy:g}" r="40" fill="#000000"/>
    <circle cx="{ergosphere:g}" cy="{cy:g}" r="24" fill="{NUIT_BAS}"/>
    <circle cx="{ergosphere:g}" cy="{cy:g}" r="16" fill="{POINT}"/>
  </g>
</svg>
'''


def rendre(svg: Path, sortie: Path, taille: int) -> None:
    from PyQt6.QtCore import QRectF
    from PyQt6.QtGui import QImage, QPainter
    from PyQt6.QtSvg import QSvgRenderer
    img = QImage(taille, taille, QImage.Format.Format_ARGB32)
    img.fill(0)
    p = QPainter(img)
    p.setRenderHint(QPainter.RenderHint.Antialiasing, True)
    p.setRenderHint(QPainter.RenderHint.SmoothPixmapTransform, True)
    QSvgRenderer(str(svg)).render(p, QRectF(0, 0, taille, taille))
    p.end()
    img.save(str(sortie), "PNG")


def main():
    from PyQt6.QtWidgets import QApplication
    app = QApplication(sys.argv)  # noqa: F841 — requis pour le rendu
    svg = ICI / "logo.svg"
    svg.write_text(construire_svg(), encoding="utf-8")
    for taille in (16, 32, 64, 128, 256, 512, 1024):
        rendre(svg, ICI / f"logo_{taille}.png", taille)
    (ICI / "logo.png").write_bytes((ICI / "logo_256.png").read_bytes())
    from PIL import Image
    img = Image.open(ICI / "logo_1024.png").convert("RGBA")
    img.save(ICI / "logo.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48),
                                      (64, 64), (128, 128), (256, 256)])
    img.save(ICI / "logo.icns")
    print("logo.svg -> logo_*.png, logo.png, logo.ico, logo.icns")


if __name__ == "__main__":
    main()
