//! Le vaisseau : ligne d'univers avec poussée, repère de bord, horloges et mesures.
//!
//! L'état porte la position, la quadrivitesse et un repère orthonormé (droite, haut, avant)
//! transporté à la Fermi-Walker : sans commande du pilote, le vaisseau ne tourne pas par
//! rapport à ses gyroscopes. La poussée est une accélération propre, celle que l'équipage ressent.

use crate::V4;
use crate::integrateur;
use crate::metrique::Kerr;

/// Nombre de composantes de l'état intégré.
const N: usize = 21;

/// État du vaisseau.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Etat {
    /// Position (t, x, y, z) en coordonnées de Kerr-Schild.
    pub x: V4,
    /// Quadrivitesse dx/dτ.
    pub u: V4,
    /// Repère de bord : droite, haut, avant.
    pub e: [V4; 3],
    /// Temps propre écoulé à bord.
    pub tau: f64,
    /// Rapidité dépensée ∫ a dτ (le « Δv » relativiste, en unités de c).
    pub rapidite: f64,
    /// Pas d'intégration proposé pour la suite.
    pas: f64,
}

/// Commande du pilote pendant un pas.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Commande {
    /// Accélération propre, en unités de c⁴/(GM).
    pub acceleration: f64,
    /// Direction de la poussée dans le repère de bord (droite, haut, avant), unitaire.
    pub direction: [f64; 3],
}

impl Commande {
    /// Moteurs coupés : chute libre.
    pub const COUPEE: Self = Self { acceleration: 0.0, direction: [0.0, 0.0, 1.0] };
}

/// Ce qu'il est advenu du vaisseau.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Sort {
    /// Toujours en vol.
    EnVol,
    /// A touché la surface de l'astre.
    Surface,
    /// A atteint la singularité.
    Singularite,
}

/// Rayon en deçà duquel on arrête le calcul (la courbure y dépasse toute structure).
pub const R_ARRET: f64 = 0.02;

fn axpy(a: f64, x: &V4, y: &V4) -> V4 {
    [a * x[0] + y[0], a * x[1] + y[1], a * x[2] + y[2], a * x[3] + y[3]]
}

impl Etat {
    /// Vaisseau au point `pos` (x, y, z) animé de la vitesse coordonnée `v` = dx/dt.
    /// Renvoie `None` si cette vitesse n'est pas de genre temps en ce point.
    pub fn depuis_vitesse(m: &Kerr, pos: [f64; 3], v: [f64; 3]) -> Option<Self> {
        let x = [0.0, pos[0], pos[1], pos[2]];
        let w = [1.0, v[0], v[1], v[2]];
        let n = m.produit(&x, &w, &w);
        if n.is_nan() || n >= 0.0 {
            return None;
        }
        let ut = 1.0 / (-n).sqrt();
        let u = [ut, ut * v[0], ut * v[1], ut * v[2]];
        let r = (pos[0] * pos[0] + pos[1] * pos[1] + pos[2] * pos[2]).sqrt().max(1e-12);
        // Repère de départ : avant vers l'astre, haut vers l'axe de rotation.
        let avant = [0.0, -pos[0] / r, -pos[1] / r, -pos[2] / r];
        let mut haut = [0.0, 0.0, 0.0, 1.0];
        if (avant[3]).abs() > 0.99 {
            haut = [0.0, 0.0, 1.0, 0.0];
        }
        let droite = [
            0.0,
            avant[2] * haut[3] - avant[3] * haut[2],
            avant[3] * haut[1] - avant[1] * haut[3],
            avant[1] * haut[2] - avant[2] * haut[1],
        ];
        let mut etat = Self { x, u, e: [droite, haut, avant], tau: 0.0, rapidite: 0.0, pas: 1e-3 * r };
        etat.orthonormer(m);
        Some(etat)
    }

    /// Réoriente le vaisseau comme au départ : avant vers l'astre, haut vers l'axe de rotation.
    pub fn viser_centre(&mut self, m: &Kerr) {
        let pos = [self.x[1], self.x[2], self.x[3]];
        let r = (pos[0] * pos[0] + pos[1] * pos[1] + pos[2] * pos[2]).sqrt().max(1e-12);
        let avant = [0.0, -pos[0] / r, -pos[1] / r, -pos[2] / r];
        let haut = if avant[3].abs() > 0.99 { [0.0, 0.0, 1.0, 0.0] } else { [0.0, 0.0, 0.0, 1.0] };
        let droite = [
            0.0,
            avant[2] * haut[3] - avant[3] * haut[2],
            avant[3] * haut[1] - avant[1] * haut[3],
            avant[1] * haut[2] - avant[2] * haut[1],
        ];
        self.e = [droite, haut, avant];
        self.orthonormer(m);
    }

    /// Vaisseau immobile par rapport aux étoiles lointaines (impossible dans l'ergosphère).
    pub fn statique(m: &Kerr, pos: [f64; 3]) -> Option<Self> {
        Self::depuis_vitesse(m, pos, [0.0; 3])
    }

    /// Orbite circulaire prograde de rayon `r` dans le plan équatorial.
    pub fn orbite_circulaire(m: &Kerr, r: f64) -> Option<Self> {
        let om = m.omega_kepler(r);
        // En Kerr-Schild, x + iy = (r + ia) e^{iφ} : le point (r, 0) est en (r, −a)… on part de φ tel que y = 0.
        let rho = (r * r + m.a() * m.a()).sqrt();
        Self::depuis_vitesse(m, [rho, 0.0, 0.0], [0.0, om * rho, 0.0])
    }

    /// Chute libre radiale partie du repos à l'infini (« observateur de pluie »), pour a = 0.
    pub fn pluie(m: &Kerr, pos: [f64; 3]) -> Option<Self> {
        let r = (pos[0] * pos[0] + pos[1] * pos[1] + pos[2] * pos[2]).sqrt();
        let s = (2.0 / r).sqrt();
        let drdt = -s * (1.0 + s) / (1.0 + s + s * s);
        Self::depuis_vitesse(m, pos, [drdt * pos[0] / r, drdt * pos[1] / r, drdt * pos[2] / r])
    }

    /// Remet u unitaire et le repère orthonormé (Gram-Schmidt dans la métrique) : efface la dérive numérique.
    pub fn orthonormer(&mut self, m: &Kerr) {
        let x = self.x;
        let n = -m.produit(&x, &self.u, &self.u);
        if n > 0.0 {
            let k = 1.0 / n.sqrt();
            self.u = [self.u[0] * k, self.u[1] * k, self.u[2] * k, self.u[3] * k];
        }
        // Ordre : avant, haut, droite (l'avant est la référence du pilote).
        for i in [2usize, 1, 0] {
            let mut w = self.e[i];
            w = axpy(m.produit(&x, &w, &self.u), &self.u, &w);
            for j in [2usize, 1, 0] {
                if j <= i {
                    continue;
                }
                let ej = self.e[j];
                w = axpy(-m.produit(&x, &w, &ej), &ej, &w);
            }
            let n = m.produit(&x, &w, &w);
            if n > 0.0 {
                let k = 1.0 / n.sqrt();
                self.e[i] = [w[0] * k, w[1] * k, w[2] * k, w[3] * k];
            }
        }
    }

    /// Tourne le vaisseau de `angle` radians autour de l'axe de bord `axe`
    /// (0 : droite = tangage, 1 : haut = lacet, 2 : avant = roulis).
    pub fn tourner(&mut self, axe: usize, angle: f64) {
        let (i, j) = match axe {
            0 => (1, 2),
            1 => (2, 0),
            _ => (0, 1),
        };
        let (c, s) = (angle.cos(), angle.sin());
        let (a, b) = (self.e[i], self.e[j]);
        for k in 0..4 {
            self.e[i][k] = c * a[k] + s * b[k];
            self.e[j][k] = -s * a[k] + c * b[k];
        }
    }

    /// Impulsion instantanée de rapidité `eta` dans la direction `n` du repère de bord (unitaire).
    /// Le repère est entraîné sans rotation (transformation de Lorentz pure).
    pub fn impulsion(&mut self, n: [f64; 3], eta: f64) {
        let mut d = [0.0; 4];
        for i in 0..3 {
            for k in 0..4 {
                d[k] += n[i] * self.e[i][k];
            }
        }
        let (ch, sh) = (eta.cosh(), eta.sinh());
        let u = self.u;
        for k in 0..4 {
            self.u[k] = ch * u[k] + sh * d[k];
            for i in 0..3 {
                self.e[i][k] += n[i] * ((ch - 1.0) * d[k] + sh * u[k]);
            }
        }
        self.rapidite += eta.abs();
    }

    /// Change la vitesse d'un coup pour `cible` (quadrivitesse unitaire au même point) : impulsion idéale, transformation
    /// de Lorentz pure qui entraîne le repère sans le tourner. Renvoie la rapidité dépensée (aussi ajoutée au total).
    pub fn rejoindre(&mut self, m: &Kerr, cible: &V4) -> f64 {
        let x = self.x;
        let gamma = -m.produit(&x, &self.u, cible);
        if !gamma.is_finite() || gamma < 1.0 - 1e-9 {
            return 0.0;
        }
        let gamma = gamma.max(1.0);
        let u = self.u;
        let s = [u[0] + cible[0], u[1] + cible[1], u[2] + cible[2], u[3] + cible[3]];
        // Λw = w − 2 g(w, u) u' + g(w, u + u')/(1 + γ) (u + u') : envoie u sur u', laisse fixe ce qui leur est orthogonal.
        for i in 0..3 {
            let w = self.e[i];
            let (a, b) = (m.produit(&x, &w, &u), m.produit(&x, &w, &s) / (1.0 + gamma));
            for k in 0..4 {
                self.e[i][k] = w[k] - 2.0 * a * cible[k] + b * s[k];
            }
        }
        self.u = *cible;
        self.orthonormer(m);
        let eta = gamma.acosh();
        self.rapidite += eta;
        eta
    }

    /// Quadrivitesse de l'orbite circulaire qui passe par la position actuelle : dans le plan du mouvement actuel
    /// sans rotation de l'astre ; avec rotation, seulement dans le plan équatorial (ailleurs, aucune orbite n'est
    /// plane), dans le sens de la rotation. `None` en deçà de l'orbite de la lumière, où aucune n'existe.
    pub fn u_orbite(&self, m: &Kerr) -> Option<V4> {
        let [_, x, y, z] = self.x;
        let r = m.r(&self.x);
        if r.is_nan() || r <= m.orbite_photons(true) * 1.0001 {
            return None;
        }
        let v = if m.a() == 0.0 {
            let rh = [x / r, y / r, z / r];
            let w = [self.u[1] / self.u[0], self.u[2] / self.u[0], self.u[3] / self.u[0]];
            let p = w[0] * rh[0] + w[1] * rh[1] + w[2] * rh[2];
            let mut t = [w[0] - p * rh[0], w[1] - p * rh[1], w[2] - p * rh[2]];
            let mut n = (t[0] * t[0] + t[1] * t[1] + t[2] * t[2]).sqrt();
            if n.is_nan() || n <= 1e-9 {
                // chute purement radiale : n'importe quel plan convient, on prend celui qui contient l'axe z
                t = [-rh[1], rh[0], 0.0];
                n = (t[0] * t[0] + t[1] * t[1]).sqrt();
                if n < 1e-9 {
                    t = [1.0, 0.0, 0.0];
                    n = 1.0;
                }
            }
            let vitesse = m.omega_kepler(r) * r / n;
            [t[0] * vitesse, t[1] * vitesse, t[2] * vitesse]
        } else {
            if z.abs() > 0.02 * r {
                return None;
            }
            let om = m.omega_kepler(r);
            [-om * y, om * x, 0.0]
        };
        let w = [1.0, v[0], v[1], v[2]];
        let n = m.produit(&self.x, &w, &w);
        if n.is_nan() || n >= 0.0 {
            return None;
        }
        let ut = 1.0 / (-n).sqrt();
        Some([ut, ut * v[0], ut * v[1], ut * v[2]])
    }

    /// Reste immobile pendant `dtau` : la vitesse est d'abord ramenée à celle de l'observateur immobile (impulsion),
    /// puis les moteurs fournissent exactement l'accélération Γ^μ_αβ u^α u^β qui compense la gravitation : la ligne
    /// d'univers est exacte, sans intégration. Renvoie cette quadri-accélération, ou `None` là où nul ne peut rester
    /// immobile (sous l'horizon, dans l'ergosphère).
    pub fn tenir_sur_place(&mut self, m: &Kerr, dtau: f64) -> Option<V4> {
        let us = u_statique(m, &self.x)?;
        self.rejoindre(m, &us);
        let acc = m.christoffel(&self.x, &us, &us);
        if dtau.is_finite() && dtau > 0.0 {
            self.x[0] += dtau * us[0];
            self.tau += dtau;
            self.rapidite += m.produit(&self.x, &acc, &acc).max(0.0).sqrt() * dtau;
        }
        Some(acc)
    }

    fn vers_tableau(&self) -> [f64; N] {
        let mut y = [0.0; N];
        y[..4].copy_from_slice(&self.x);
        y[4..8].copy_from_slice(&self.u);
        for i in 0..3 {
            y[8 + 4 * i..12 + 4 * i].copy_from_slice(&self.e[i]);
        }
        y[20] = self.rapidite;
        y
    }

    fn depuis_tableau(&mut self, y: &[f64; N]) {
        self.x.copy_from_slice(&y[..4]);
        self.u.copy_from_slice(&y[4..8]);
        for i in 0..3 {
            self.e[i].copy_from_slice(&y[8 + 4 * i..12 + 4 * i]);
        }
        self.rapidite = y[20];
    }

    /// Avance de `dtau` de temps propre sous la commande donnée.
    /// `r_surface` : rayon de la surface de l'astre s'il en a une (0 pour un trou noir).
    pub fn avancer(&mut self, m: &Kerr, commande: &Commande, dtau: f64, r_surface: f64) -> Sort {
        let alpha = commande.acceleration;
        let d = commande.direction;
        let derivee = |y: &[f64; N]| -> [f64; N] {
            let x = [y[0], y[1], y[2], y[3]];
            let u = [y[4], y[5], y[6], y[7]];
            let mut dy = [0.0; N];
            let mut acc = [0.0; 4];
            for i in 0..3 {
                for k in 0..4 {
                    acc[k] += alpha * d[i] * y[8 + 4 * i + k];
                }
            }
            let guu = m.christoffel(&x, &u, &u);
            for k in 0..4 {
                dy[k] = u[k];
                dy[4 + k] = acc[k] - guu[k];
            }
            for i in 0..3 {
                let e = [y[8 + 4 * i], y[9 + 4 * i], y[10 + 4 * i], y[11 + 4 * i]];
                let gue = m.christoffel(&x, &u, &e);
                for k in 0..4 {
                    // Fermi-Walker : De/dτ = (e·a) u, et e·a = α dᵢ dans un repère orthonormé.
                    dy[8 + 4 * i + k] = alpha * d[i] * u[k] - gue[k];
                }
            }
            dy[20] = alpha;
            dy
        };
        let mut reste = dtau;
        let mut essais = 0u32;
        while reste > 0.0 && essais < 200_000 {
            essais += 1;
            let r = m.r(&self.x);
            if r <= R_ARRET {
                return Sort::Singularite;
            }
            if r <= r_surface {
                return Sort::Surface;
            }
            let h = self.pas.min(reste).max(1e-14);
            let p = integrateur::pas(&derivee, &self.vers_tableau(), h, 1e-10, 1e-12);
            if p.erreur <= 1.0 || h <= 1e-13 {
                self.depuis_tableau(&p.y);
                self.tau += h;
                reste -= h;
                self.orthonormer(m);
            }
            self.pas = integrateur::pas_suivant(h, p.erreur).min(0.2 * r.max(0.05));
        }
        Sort::EnVol
    }
}

/// Quadrivitesse de l'observateur immobile au point `x` (le long du champ de Killing ∂t) ; `None` là où nul ne peut
/// rester immobile (sous l'horizon, dans l'ergosphère).
pub fn u_statique(m: &Kerr, x: &V4) -> Option<V4> {
    let gtt = m.g(x)[0][0];
    (gtt < 0.0).then(|| [1.0 / (-gtt).sqrt(), 0.0, 0.0, 0.0])
}

/// Horloge lointaine : heure « comptable » de Boyer-Lindquist (diverge à l'horizon), et rythme dτ/dt du temps de
/// bord par seconde de cette horloge.
pub fn horloge_lointaine(m: &Kerr, etat: &Etat) -> (f64, f64) {
    let (x, u) = (etat.x, etat.u);
    let r = m.r(&x);
    let gr = m.grad_r(&x);
    let ur = gr[0] * u[1] + gr[1] * u[2] + gr[2] * u[3];
    let delta = r * r - 2.0 * r + m.a() * m.a();
    (x[0] + m.ecart_temps_bl(r), 1.0 / (u[0] - 2.0 * r / delta * ur))
}

/// Constantes du mouvement en chute libre : énergie E = −u_t, moment cinétique L_z = x u_y − y u_x autour de l'axe de
/// rotation, constante de Carter Q = p_θ² + cos²θ [a²(1 − E²) + L_z²/sin²θ] (par unité de masse ; Q = 0 dans le plan
/// équatorial ; sans rotation, L_z² + Q est le carré du moment cinétique total).
pub fn constantes(m: &Kerr, etat: &Etat) -> (f64, f64, f64) {
    let x = etat.x;
    let ub = m.abaisse(&x, &etat.u);
    let (e, lz) = (-ub[0], x[1] * ub[2] - x[2] * ub[1]);
    let r = m.r(&x);
    let cos = (x[3] / r).clamp(-1.0, 1.0);
    let sin = (1.0 - cos * cos).sqrt().max(1e-9);
    // θ est le même angle en Boyer-Lindquist et en Kerr-Schild : p_θ = u_μ ∂x^μ/∂θ à r et φ fixés.
    let p_theta = cos / sin * (x[1] * ub[1] + x[2] * ub[2]) - r * sin * ub[3];
    let q = p_theta * p_theta + cos * cos * (m.a() * m.a() * (1.0 - e * e) + lz * lz / (sin * sin));
    (e, lz, q)
}

/// Sens du mouvement dans le repère de bord (droite, haut, avant), unitaire : la direction dans laquelle le vaisseau
/// avance par rapport à l'observateur immobile sur place ; là où nul ne peut rester immobile (ergosphère, sous
/// l'horizon), par rapport à l'observateur normal aux tranches de temps de Kerr-Schild. `None` si le vaisseau est
/// lui-même immobile (moins de 10⁻⁶ c).
pub fn sens_du_mouvement(m: &Kerr, etat: &Etat) -> Option<[f64; 3]> {
    let x = etat.x;
    let reference = u_statique(m, &x).unwrap_or_else(|| {
        let gi = m.g_inv(&x);
        let n = (-gi[0][0]).sqrt();
        [-gi[0][0] / n, -gi[1][0] / n, -gi[2][0] / n, -gi[3][0] / n]
    });
    let gamma = -m.produit(&x, &reference, &etat.u);
    let s = [
        m.produit(&x, &reference, &etat.e[0]),
        m.produit(&x, &reference, &etat.e[1]),
        m.produit(&x, &reference, &etat.e[2]),
    ];
    let n = (s[0] * s[0] + s[1] * s[1] + s[2] * s[2]).sqrt();
    (n.is_finite() && gamma.is_finite() && n > 1e-6 * gamma).then(|| [-s[0] / n, -s[1] / n, -s[2] / n])
}

/// Direction du repère de bord (droite, haut, avant) où l'on VOIT le centre de l'astre, aberration comprise : à
/// l'opposé de la propagation du rayon lumineux principal sortant, k ∝ (r² + a² + 2r) ∂_t + Δ ∂_r + 2a ∂_φ
/// (Kerr-Schild). Sans rotation c'est exactement le rayon radial ; à grande vitesse de côté, l'astre apparaît
/// décalé vers l'avant du mouvement par rapport à sa direction « vraie ».
pub fn direction_apparente(m: &Kerr, etat: &Etat) -> [f64; 3] {
    let x = etat.x;
    let (r, a) = (m.r(&x), m.a());
    let (_, l) = m.champs([x[1], x[2], x[3]]);
    let delta = r * r - 2.0 * r + a * a;
    let k =
        [r * r + a * a + 2.0 * r, delta * l[0] - 2.0 * a * x[2], delta * l[1] + 2.0 * a * x[1], delta * l[2]];
    let s = [m.produit(&x, &k, &etat.e[0]), m.produit(&x, &k, &etat.e[1]), m.produit(&x, &k, &etat.e[2])];
    let n = (s[0] * s[0] + s[1] * s[1] + s[2] * s[2]).sqrt();
    if n.is_finite() && n > 0.0 { [-s[0] / n, -s[1] / n, -s[2] / n] } else { [0.0, 0.0, 1.0] }
}

/// Ce que devient le vaisseau si les moteurs restent coupés.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Issue {
    /// Reste autour de l'astre (orbite liée, entre `r_min` et `r_max`).
    Orbite,
    /// Touche la surface de l'astre.
    Surface,
    /// Franchit l'horizon.
    Horizon,
    /// Part à l'infini (E ≥ 1 et s'éloigne).
    Evasion,
    /// Pas de verdict dans la durée calculée.
    Indecise,
}

/// Trajectoire de chute libre calculée à l'avance depuis l'état courant.
#[derive(Debug, Clone, PartialEq)]
pub struct Prevision {
    /// Positions (x, y, z) successives, la première étant la position actuelle.
    pub points: Vec<[f64; 3]>,
    /// Ce que devient le vaisseau.
    pub issue: Issue,
    /// Plus petit rayon rencontré.
    pub r_min: f64,
    /// Plus grand rayon rencontré.
    pub r_max: f64,
    /// Temps de bord couvert par la prévision.
    pub duree: f64,
}

/// Prévoit la chute libre du vaisseau (moteurs coupés) : au plus `n_max` points, espacés d'environ un cent-cinquantième
/// de tour, jusqu'à un verdict (deux tours accomplis, surface, horizon, fuite).
pub fn prevoir(m: &Kerr, etat: &Etat, r_surface: f64, n_max: usize) -> Prevision {
    let mut e = *etat;
    let energie = -m.abaisse(&e.x, &e.u)[0];
    let r0 = m.r(&e.x);
    let trou = r_surface <= 0.0;
    let mut p = Prevision {
        points: vec![[e.x[1], e.x[2], e.x[3]]],
        issue: Issue::Indecise,
        r_min: r0,
        r_max: r0,
        duree: 0.0,
    };
    let tau0 = e.tau;
    let mut angle = 0.0;
    let mut demi_tours = 0;
    let mut sens = 0.0;
    while p.points.len() < n_max.max(2) {
        let r = m.r(&e.x);
        let avant = [e.x[1], e.x[2], e.x[3]];
        let sort = e.avancer(m, &Commande::COUPEE, 0.04 * r.max(1.0).powf(1.5), r_surface);
        let r = m.r(&e.x);
        if !r.is_finite() {
            break;
        }
        let ici = [e.x[1], e.x[2], e.x[3]];
        p.points.push(ici);
        p.r_min = p.r_min.min(r);
        p.r_max = p.r_max.max(r);
        if sort == Sort::Surface {
            p.issue = Issue::Surface;
            break;
        }
        if sort == Sort::Singularite || (trou && r <= m.horizon()) {
            p.issue = Issue::Horizon;
            break;
        }
        let g = m.grad_r(&e.x);
        let ur = g[0] * e.u[1] + g[1] * e.u[2] + g[2] * e.u[3];
        if energie >= 1.0 && ur > 0.0 && r > 4.0 * r0 + 20.0 {
            p.issue = Issue::Evasion;
            break;
        }
        if ur * sens < 0.0 {
            demi_tours += 1;
        }
        if ur != 0.0 {
            sens = ur;
        }
        let (na, nb) = (
            (avant[0] * avant[0] + avant[1] * avant[1] + avant[2] * avant[2]).sqrt(),
            (ici[0] * ici[0] + ici[1] * ici[1] + ici[2] * ici[2]).sqrt(),
        );
        let c = (avant[0] * ici[0] + avant[1] * ici[1] + avant[2] * ici[2]) / (na * nb).max(1e-300);
        angle += c.clamp(-1.0, 1.0).acos();
        if energie < 1.0 && (angle > 4.2 * std::f64::consts::PI || demi_tours >= 4) {
            p.issue = Issue::Orbite;
            break;
        }
    }
    if p.issue == Issue::Indecise && energie < 1.0 && demi_tours >= 2 {
        p.issue = Issue::Orbite;
    }
    p.duree = e.tau - tau0;
    p
}

/// Ce que les instruments de bord affichent. Tout est sans dimension (unités de M).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Mesures {
    /// Coordonnée radiale r.
    pub r: f64,
    /// Énergie par unité de masse vue de l'infini, E = −u_t (1 = au repos à l'infini).
    pub energie: f64,
    /// Moment cinétique par unité de masse autour de l'axe de rotation.
    pub moment: f64,
    /// Vitesse mesurée par un observateur immobile sur place (fraction de c), s'il peut exister.
    pub v_statique: Option<f64>,
    /// Vitesse mesurée par un observateur en chute libre depuis l'infini (a = 0 seulement).
    pub v_pluie: Option<f64>,
    /// Accélération propre nécessaire pour rester immobile sur place, si c'est possible.
    pub poussee_surplace: Option<f64>,
    /// Vitesse de libération locale par rapport à l'observateur immobile.
    pub v_liberation: Option<f64>,
    /// Rapidité minimale à dépenser (impulsion idéale, bien orientée) pour atteindre E = 1.
    /// Condition nécessaire, pas suffisante : il faut aussi viser hors du cône de capture.
    pub rapidite_evasion: f64,
    /// Vrai sous l'horizon : aucune dépense ne permet de ressortir.
    pub sous_horizon: bool,
    /// dτ/dt : temps de bord par seconde de l'horloge lointaine (temps de Boyer-Lindquist).
    pub taux_bord_sur_loin: f64,
    /// Rythme auquel on VOIT battre une horloge lointaine placée au-dessus de soi, par seconde de bord.
    pub taux_loin_vu: f64,
    /// Heure de l'horloge lointaine « comptable » (diverge à l'horizon).
    pub t_loin: f64,
    /// Heure lue au télescope sur l'horloge lointaine placée au-dessus de soi (finie à l'horizon).
    pub t_loin_vu: f64,
    /// Gradient d'accélération de marée dans le repère de bord (droite, haut, avant) ; positif = étirement.
    pub marees: [[f64; 3]; 3],
    /// Valeurs propres des marées, de la plus étirante à la plus comprimante.
    pub marees_propres: [f64; 3],
}

/// Valeurs propres d'une matrice symétrique 3×3, décroissantes (méthode trigonométrique).
pub fn valeurs_propres(a: &[[f64; 3]; 3]) -> [f64; 3] {
    let p1 = a[0][1] * a[0][1] + a[0][2] * a[0][2] + a[1][2] * a[1][2];
    let q = (a[0][0] + a[1][1] + a[2][2]) / 3.0;
    let p2 = (a[0][0] - q).powi(2) + (a[1][1] - q).powi(2) + (a[2][2] - q).powi(2) + 2.0 * p1;
    let p = (p2 / 6.0).sqrt();
    if p < 1e-300 {
        return [q, q, q];
    }
    let mut b = *a;
    for i in 0..3 {
        b[i][i] -= q;
        for j in 0..3 {
            b[i][j] /= p;
        }
    }
    let det = b[0][0] * (b[1][1] * b[2][2] - b[1][2] * b[2][1])
        - b[0][1] * (b[1][0] * b[2][2] - b[1][2] * b[2][0])
        + b[0][2] * (b[1][0] * b[2][1] - b[1][1] * b[2][0]);
    let phi = (det / 2.0).clamp(-1.0, 1.0).acos() / 3.0;
    let l1 = q + 2.0 * p * phi.cos();
    let l3 = q + 2.0 * p * (phi + 2.0 * std::f64::consts::FRAC_PI_3).cos();
    [l1, 3.0 * q - l1 - l3, l3]
}

/// Rapidité minimale pour atteindre E = 1 à partir de l'énergie `e`, sachant ξ·ξ = −(1 − f).
fn rapidite_evasion(e: f64, un_moins_f: f64) -> f64 {
    if e >= 1.0 {
        return 0.0;
    }
    let s2 = e * e - un_moins_f;
    let s = s2.max(0.0).sqrt();
    if un_moins_f > 1e-12 {
        (1.0 / un_moins_f.sqrt()).acosh() - (s / e).atanh()
    } else if un_moins_f < -1e-12 {
        (1.0 / (-un_moins_f).sqrt()).asinh() - (e / s).atanh()
    } else {
        -(e.max(1e-300)).ln()
    }
}

/// Relève les instruments.
pub fn mesurer(m: &Kerr, etat: &Etat) -> Mesures {
    let (x, u) = (etat.x, etat.u);
    let r = m.r(&x);
    let (f, _) = m.champs([x[1], x[2], x[3]]);
    let u_bas = m.abaisse(&x, &u);
    let energie = -u_bas[0];
    let moment = x[1] * u_bas[2] - x[2] * u_bas[1];
    let un_moins_f = 1.0 - f;
    let sous_horizon = r <= m.horizon();

    let mut v_statique = None;
    let mut poussee_surplace = None;
    let mut v_liberation = None;
    if un_moins_f > 0.0 {
        let gamma = energie / un_moins_f.sqrt();
        // En deçà de 10⁻⁷ c, ce n'est plus que l'arrondi du calcul de γ.
        let v = (1.0 - 1.0 / (gamma * gamma)).max(0.0).sqrt();
        v_statique = Some(if v < 1e-7 { 0.0 } else { v });
        let us = [1.0 / un_moins_f.sqrt(), 0.0, 0.0, 0.0];
        let acc = m.christoffel(&x, &us, &us);
        poussee_surplace = Some(m.produit(&x, &acc, &acc).max(0.0).sqrt());
        v_liberation = Some(f.clamp(0.0, 1.0).sqrt());
    }
    let mut v_pluie = None;
    if m.a() == 0.0
        && let Some(p) = Etat::pluie(m, [x[1], x[2], x[3]])
    {
        let gamma = -m.produit(&x, &u, &p.u);
        v_pluie = Some((1.0 - 1.0 / (gamma * gamma)).max(0.0).sqrt());
    }

    let gr = m.grad_r(&x);
    let ur = gr[0] * u[1] + gr[1] * u[2] + gr[2] * u[3];
    let (t_loin, taux_bord_sur_loin) = horloge_lointaine(m, etat);

    let riemann = m.riemann(&x);
    let mut marees = [[0.0; 3]; 3];
    for i in 0..3 {
        for j in i..3 {
            let mut v = 0.0;
            for mu in 0..4 {
                for al in 0..4 {
                    for nu in 0..4 {
                        for be in 0..4 {
                            v += riemann[mu][al][nu][be] * etat.e[i][mu] * u[al] * etat.e[j][nu] * u[be];
                        }
                    }
                }
            }
            marees[i][j] = -v;
            marees[j][i] = -v;
        }
    }

    Mesures {
        r,
        energie,
        moment,
        v_statique,
        v_pluie,
        poussee_surplace,
        v_liberation,
        rapidite_evasion: rapidite_evasion(energie, un_moins_f),
        sous_horizon,
        taux_bord_sur_loin,
        taux_loin_vu: u[0] + ur,
        t_loin,
        t_loin_vu: x[0] + r,
        marees,
        marees_propres: valeurs_propres(&marees),
    }
}

#[cfg(test)]
#[allow(clippy::unwrap_used, clippy::panic)]
mod tests {
    use super::*;

    /// Le rayon principal est de genre lumière ; immobile, l'astre est droit devant ; en orbite, il est décalé vers
    /// l'avant du mouvement de l'angle d'aberration, sin δ = v.
    #[test]
    fn direction_apparente_de_l_astre() {
        for (a, pos) in [(0.0, [9.0, 2.0, 1.0]), (0.9, [4.0, -3.0, 2.0]), (0.998, [1.2, 0.3, 0.4])] {
            let m = Kerr::new(a);
            let x = [0.0, pos[0], pos[1], pos[2]];
            let (r, l) = (m.r(&x), m.champs(pos).1);
            let d = r * r - 2.0 * r + a * a;
            let t = r * r + a * a + 2.0 * r;
            let k = [t, d * l[0] - 2.0 * a * x[2], d * l[1] + 2.0 * a * x[1], d * l[2]];
            assert!(m.produit(&x, &k, &k).abs() < 1e-10 * t * t, "a = {a}");
        }
        let m = Kerr::new(0.0);
        let d = direction_apparente(&m, &Etat::statique(&m, [12.0, 0.0, 0.0]).unwrap());
        assert!((d[2] - 1.0).abs() < 1e-12);
        let e = Etat::orbite_circulaire(&m, 12.0).unwrap();
        let (d, s) = (direction_apparente(&m, &e), sens_du_mouvement(&m, &e).unwrap());
        let v = mesurer(&m, &e).v_statique.unwrap();
        assert!((d[0] * s[0] + d[1] * s[1] + d[2] * s[2] - v).abs() < 1e-9, "{d:?} {s:?} {v}");
    }
}
