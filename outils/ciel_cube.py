#!/usr/bin/env python3
"""Fabrique jeu/ciel/voie_lactee_cube.png à partir de la carte équirectangulaire du ciel.

Une carte équirectangulaire a deux pôles où les méridiens convergent : le grain de l'image y dessine un
éventail. Un cube n'a pas de pôle. Six faces côte à côte, chacune entourée d'une marge pour que le lissage
entre pixels reste juste au bord. Convention des faces : celle de face_uv() dans le nuanceur.

Usage : outils/ciel_cube.py outils/ciel/voie_lactee.jpg jeu/ciel/voie_lactee_cube.png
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


def lire_cube(faces, d):
    """Lecture bilinéaire dans les six faces déjà quantifiées (N×N chacune), dans les directions d."""
    a = np.abs(d)
    axe = np.argmax(a, axis=-1)
    grand = np.take_along_axis(a, axe[..., None], -1)[..., 0]
    signe = np.take_along_axis(d, axe[..., None], -1)[..., 0] < 0
    autres = np.array([[1, 2], [0, 2], [0, 1]])[axe]
    p = np.take_along_axis(d, autres[..., 0:1], -1)[..., 0] / grand
    s = np.take_along_axis(d, autres[..., 1:2], -1)[..., 0] / grand
    f = 2 * axe + signe
    x = np.clip((p + 1) / 2 * N - 0.5, 0, N - 1)
    y = np.clip((s + 1) / 2 * N - 0.5, 0, N - 1)
    x0, y0 = np.minimum(np.floor(x).astype(int), N - 2), np.minimum(np.floor(y).astype(int), N - 2)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    haut = faces[f, y0, x0] * (1 - fx) + faces[f, y0, x0 + 1] * fx
    bas = faces[f, y0 + 1, x0] * (1 - fx) + faces[f, y0 + 1, x0 + 1] * fx
    return haut * (1 - fy) + bas * fy


def main(entree, sortie):
    carte = np.asarray(Image.open(entree).convert("RGB")).astype(np.float32)
    t = N + 2 * MARGE
    q = ((np.arange(t) - MARGE + 0.5) / N) * 2 - 1
    qx, qy = np.meshgrid(q, q)                      # qx : première coordonnée de la face, qy : seconde
    un = np.ones_like(qx)
    reperes = [(un, qx, qy), (-un, qx, qy), (qx, un, qy), (qx, -un, qy), (qx, qy, un), (qx, qy, -un)]
    dedans = slice(MARGE, MARGE + N)
    faces = np.zeros((6, N, N, 3), np.float32)
    directions = []
    alea = np.random.default_rng(1)
    for i, (x, y, z) in enumerate(reperes):
        d = np.stack([x, y, z], -1)
        d /= np.linalg.norm(d, axis=-1, keepdims=True)
        directions.append(d)
        d = d[dedans, dedans]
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
        # Tramage (pas de paliers dans les zones sombres), puis valeurs entières : celles du fichier.
        faces[i] = np.round((face + alea.uniform(-0.5, 0.5, face.shape)).clip(0, 255))
    # Les marges sont lues dans les faces voisines DÉJÀ quantifiées : de part et d'autre d'une arête, le
    # lissage entre pixels donne alors la même valeur, et l'arête ne se voit pas. D'où aussi le format sans
    # perte : une compression par blocs romprait cet accord (et ses blocs se voient quand on pousse le contraste).
    atlas = np.zeros((t, 6 * t, 3), np.float32)
    for i, d in enumerate(directions):
        case = lire_cube(faces, d)
        case[dedans, dedans] = faces[i]
        atlas[:, i * t:(i + 1) * t] = case
    Image.fromarray(np.round(atlas).clip(0, 255).astype(np.uint8)).save(sortie, optimize=True)
    print(sortie, atlas.shape)


if __name__ == "__main__":
    main(*sys.argv[1:3])
