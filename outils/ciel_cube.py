#!/usr/bin/env python3
"""Fabrique jeu/ciel/voie_lactee_cube.jpg à partir de la carte équirectangulaire du ciel.

Une carte équirectangulaire a deux pôles où les méridiens convergent : le grain de l'image y dessine un
éventail. Un cube n'a pas de pôle. Six faces côte à côte, chacune entourée d'une marge pour que le lissage
entre pixels reste juste au bord. Convention des faces : celle de face_uv() dans le nuanceur.

Usage : outils/ciel_cube.py outils/ciel/voie_lactee.jpg jeu/ciel/voie_lactee_cube.jpg
"""
import sys

import numpy as np
from PIL import Image

N, MARGE = 1280, 8


def lire(carte, d):
    """Lecture bilinéaire de la carte dans les directions d (…, 3), repère galactique."""
    h, w, _ = carte.shape
    u = (0.5 - np.arctan2(d[..., 1], d[..., 0]) / (2 * np.pi)) * w - 0.5
    v = (0.5 - np.arcsin(np.clip(d[..., 2], -1, 1)) / np.pi) * h - 0.5
    u0, v0 = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = (u - u0)[..., None], (v - v0)[..., None]
    v0c, v1c = np.clip(v0, 0, h - 1), np.clip(v0 + 1, 0, h - 1)
    a = carte[v0c, u0 % w] * (1 - fu) + carte[v0c, (u0 + 1) % w] * fu
    b = carte[v1c, u0 % w] * (1 - fu) + carte[v1c, (u0 + 1) % w] * fu
    return a * (1 - fv) + b * fv


def flou(image, sigma):
    """Flou gaussien séparable."""
    r = int(3 * sigma)
    noyau = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)
    noyau /= noyau.sum()
    for axe in (0, 1):
        image = np.apply_along_axis(lambda v: np.convolve(np.pad(v, r, mode="edge"), noyau, mode="valid"), axe, image)
    return image


def main(entree, sortie):
    carte = np.asarray(Image.open(entree).convert("RGB")).astype(np.float32)
    t = N + 2 * MARGE
    q = ((np.arange(t) - MARGE + 0.5) / N) * 2 - 1
    qx, qy = np.meshgrid(q, q)                      # qx : première coordonnée de la face, qy : seconde
    un = np.ones_like(qx)
    faces = [(un, qx, qy), (-un, qx, qy), (qx, un, qy), (qx, -un, qy), (qx, qy, un), (qx, qy, -un)]
    atlas = np.zeros((t, 6 * t, 3), np.float32)
    alea = np.random.default_rng(1)
    for i, (x, y, z) in enumerate(faces):
        d = np.stack([x, y, z], -1)
        d /= np.linalg.norm(d, axis=-1, keepdims=True)
        face = lire(carte, d)
        if i >= 4:
            # Faces des pôles : la carte d'origine y est striée en éventail. On lisse le voisinage du pôle
            # (0,5°, en lumière linéaire pour ne pas l'assombrir), puis on lui rend un grain sans direction,
            # de même force que celui du ciel voisin : la calotte ne se distingue plus du reste.
            angle = np.degrees(np.arccos(np.clip(np.abs(d[..., 2]), 0, 1)))
            lisse = flou((face / 255.0) ** 2.2, 6.0) ** (1 / 2.2) * 255.0
            anneau = (angle > 32) & (angle < 42)
            force = (face - flou(face, 6.0))[anneau].std()
            grain = flou(alea.normal(size=face.shape[:2]), 1.2)[..., None]
            grain *= force / grain.std()
            p = np.clip((30.0 - angle) / 12.0, 0, 1)[..., None]
            face = face * (1 - p) + (lisse + grain) * p
        atlas[:, i * t:(i + 1) * t] = face
    atlas += alea.uniform(-0.5, 0.5, atlas.shape)     # tramage : pas de paliers dans les zones sombres
    Image.fromarray(atlas.clip(0, 255).astype(np.uint8)).save(sortie, quality=95, subsampling=0)
    print(sortie, atlas.shape)


if __name__ == "__main__":
    main(*sys.argv[1:3])
