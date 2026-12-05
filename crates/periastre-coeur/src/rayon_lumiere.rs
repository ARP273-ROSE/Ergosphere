//! Rayons lumineux : équations de Hamilton écrites à la main en Kerr-Schild.
//!
//! Ce sont les mêmes formules, ligne pour ligne, que celles du nuanceur graphique : le cœur
//! sert de référence (double précision, contrôlée contre la dérivation automatique) à ce que
//! la carte graphique calcule en simple précision pour chaque pixel.

use crate::integrateur;
use crate::metrique::Kerr;
use crate::vaisseau::Etat;

/// Dérivées (dx/dλ, dp/dλ) d'un photon de position `x` et d'impulsion covariante (`pt`, `p`).
pub fn hamilton(a: f64, x: [f64; 3], p: [f64; 3], pt: f64) -> ([f64; 3], [f64; 3]) {
    let a2 = a * a;
    let rr = x[0] * x[0] + x[1] * x[1] + x[2] * x[2];
    let w = rr - a2;
    let r2 = 0.5 * (w + (w * w + 4.0 * a2 * x[2] * x[2]).sqrt());
    let r = r2.sqrt();
    let s = r2 * r2 + a2 * x[2] * x[2];
    let d = r2 + a2;
    let f = 2.0 * r2 * r / s;
    let l = [(r * x[0] + a * x[1]) / d, (r * x[1] - a * x[0]) / d, x[2] / r];
    let dr = [r2 * r * x[0] / s, r2 * r * x[1] / s, r * x[2] * d / s];
    let pp = -pt + l[0] * p[0] + l[1] * p[1] + l[2] * p[2];
    let xy = x[0] * p[0] + x[1] * p[1];
    let lxy = l[0] * p[0] + l[1] * p[1];
    let mut dx = [0.0; 3];
    let mut dp = [0.0; 3];
    for i in 0..3 {
        dx[i] = p[i] - f * pp * l[i];
        let mut df = f * (3.0 / r - 4.0 * r2 * r / s) * dr[i];
        let mut dlp = (dr[i] * xy - 2.0 * r * dr[i] * lxy) / d - x[2] * p[2] * dr[i] / r2;
        match i {
            0 => dlp += (r * p[0] - a * p[1]) / d,
            1 => dlp += (r * p[1] + a * p[0]) / d,
            _ => {
                df -= f * 2.0 * a2 * x[2] / s;
                dlp += p[2] / r;
            }
        }
        dp[i] = 0.5 * df * pp * pp + f * pp * dlp;
    }
    (dx, dp)
}

/// Photon reçu par le vaisseau depuis la direction `n` de son repère (droite, haut, avant) :
/// renvoie son impulsion covariante (pt, p), normalisée pour que l'énergie mesurée à bord vaille 1.
pub fn photon_recu(m: &Kerr, etat: &Etat, n: [f64; 3]) -> (f64, [f64; 3]) {
    // Le photon vient de n : il se propage selon −n. k = u − nᵢeᵢ donne −k·u = 1.
    let mut k = etat.u;
    for i in 0..3 {
        for c in 0..4 {
            k[c] -= n[i] * etat.e[i][c];
        }
    }
    let p = m.abaisse(&etat.x, &k);
    (p[0], [p[1], p[2], p[3]])
}

/// Ce qu'un rayon remonté dans le passé a rencontré.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Origine {
    /// Le rayon vient de l'horizon : pixel noir.
    Horizon,
    /// Le rayon vient de la surface de l'astre, au point donné.
    Surface([f64; 3]),
    /// Le rayon vient du ciel lointain, de la direction donnée (unitaire).
    Ciel([f64; 3]),
    /// Calcul abandonné (trop de pas) : rayon enroulé près de l'orbite de photons.
    Indetermine,
}

/// Remonte un photon vers son origine depuis `x` avec l'impulsion (`pt`, `p`).
/// `r_loin` : rayon au-delà duquel le ciel est considéré atteint.
pub fn remonter(m: &Kerr, x: [f64; 3], p: [f64; 3], pt: f64, r_surface: f64, r_loin: f64) -> Origine {
    let a = m.a();
    let f = |y: &[f64; 6]| -> [f64; 6] {
        let (dx, dp) = hamilton(a, [y[0], y[1], y[2]], [y[3], y[4], y[5]], pt);
        [dx[0], dx[1], dx[2], dp[0], dp[1], dp[2]]
    };
    let mut y = [x[0], x[1], x[2], p[0], p[1], p[2]];
    let limite = m.horizon() * 1.002;
    let mut h = -0.01;
    for _ in 0..100_000 {
        let pos = [0.0, y[0], y[1], y[2]];
        let r = m.r(&pos);
        if r <= limite {
            return Origine::Horizon;
        }
        if r <= r_surface {
            return Origine::Surface([y[0], y[1], y[2]]);
        }
        let (dx, _) = hamilton(a, [y[0], y[1], y[2]], [y[3], y[4], y[5]], pt);
        // En remontant le temps on avance selon −dx/dλ.
        let sortant = -(y[0] * dx[0] + y[1] * dx[1] + y[2] * dx[2]) > 0.0;
        if r >= r_loin && sortant {
            let n = (dx[0] * dx[0] + dx[1] * dx[1] + dx[2] * dx[2]).sqrt();
            return Origine::Ciel([-dx[0] / n, -dx[1] / n, -dx[2] / n]);
        }
        let p_ = integrateur::pas(&f, &y, h, 1e-10, 1e-12);
        if p_.erreur <= 1.0 || h.abs() < 1e-12 {
            y = p_.y;
        }
        h = -integrateur::pas_suivant(h.abs(), p_.erreur).min(0.5 * r);
    }
    Origine::Indetermine
}
