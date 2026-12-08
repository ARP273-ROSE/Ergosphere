//! Espace-temps de Kerr en coordonnées de Kerr-Schild cartésiennes (M = 1).
//!
//! `g = η + f l⊗l`, avec `l` nul et entrant. Ces coordonnées traversent l'horizon sans
//! singularité : on peut y suivre le vaisseau jusqu'au bout. Pour a = 0 c'est Schwarzschild
//! (forme d'Eddington-Finkelstein entrante). L'axe de rotation est z.

use crate::jet::{Jet1, Jet2, Reel};
use crate::{M4, V4};

/// Rotation maximale admise (limite de Thorne 1974 pour un trou noir nourri par un disque).
pub const A_MAX: f64 = 0.998;

/// Métrique de Kerr de paramètre de rotation `a` (0 ≤ a ≤ [`A_MAX`]), en unités de M.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Kerr {
    a: f64,
}

/// Minkowski, signature (−,+,+,+).
pub const ETA: [f64; 4] = [-1.0, 1.0, 1.0, 1.0];

impl Kerr {
    /// Construit la métrique ; `a` est ramené dans `[0, A_MAX]`.
    pub fn new(a: f64) -> Self {
        Self { a: if a.is_finite() { a.clamp(0.0, A_MAX) } else { 0.0 } }
    }
    /// Paramètre de rotation a = J/M (en unités de M).
    pub fn a(&self) -> f64 {
        self.a
    }
    /// Rayon de l'horizon des événements.
    pub fn horizon(&self) -> f64 {
        1.0 + (1.0 - self.a * self.a).sqrt()
    }
    /// Rayon de l'horizon interne.
    pub fn horizon_interne(&self) -> f64 {
        1.0 - (1.0 - self.a * self.a).sqrt()
    }
    /// Dernière orbite circulaire stable dans le plan équatorial (Bardeen, Press, Teukolsky 1972).
    pub fn isco(&self, prograde: bool) -> f64 {
        let a = self.a;
        let z1 = 1.0 + (1.0 - a * a).cbrt() * ((1.0 + a).cbrt() + (1.0 - a).cbrt());
        let z2 = (3.0 * a * a + z1 * z1).sqrt();
        let s = ((3.0 - z1) * (3.0 + z1 + 2.0 * z2)).sqrt();
        if prograde { 3.0 + z2 - s } else { 3.0 + z2 + s }
    }
    /// Rayon de l'orbite circulaire de photons dans le plan équatorial.
    pub fn orbite_photons(&self, prograde: bool) -> f64 {
        let s = if prograde { -self.a } else { self.a };
        2.0 * (1.0 + (2.0 / 3.0 * s.acos()).cos())
    }
    /// Vitesse angulaire dΦ/dt d'une orbite circulaire équatoriale prograde de rayon `r`.
    pub fn omega_kepler(&self, r: f64) -> f64 {
        1.0 / (r.powf(1.5) + self.a)
    }

    /// Coordonnée radiale de Boyer-Lindquist `r` au point (x, y, z), pour tout type de nombre.
    pub fn r_gen<T: Reel>(&self, x: [T; 3]) -> T {
        let a2 = T::cst(self.a * self.a);
        let w = x[0] * x[0] + x[1] * x[1] + x[2] * x[2] - a2;
        let r2 = T::cst(0.5) * (w + (w * w + T::cst(4.0) * a2 * x[2] * x[2]).racine());
        r2.racine()
    }
    /// Coordonnée radiale `r` au point (x, y, z).
    pub fn r(&self, x: &V4) -> f64 {
        self.r_gen([x[1], x[2], x[3]])
    }
    /// Gradient spatial de `r`.
    pub fn grad_r(&self, x: &V4) -> [f64; 3] {
        self.r_gen([Jet1::variable(x[1], 0), Jet1::variable(x[2], 1), Jet1::variable(x[3], 2)]).d
    }

    /// Champ scalaire `f` et covecteur nul `l` (composantes spatiales ; l_t = 1).
    pub fn champs<T: Reel>(&self, x: [T; 3]) -> (T, [T; 3]) {
        let a = T::cst(self.a);
        let r = self.r_gen(x);
        let r2 = r * r;
        let f = T::cst(2.0) * r2 * r / (r2 * r2 + a * a * x[2] * x[2]);
        let d = r2 + a * a;
        (f, [(r * x[0] + a * x[1]) / d, (r * x[1] - a * x[0]) / d, x[2] / r])
    }

    fn g_gen<T: Reel>(&self, x: [T; 3]) -> [[T; 4]; 4] {
        let (f, l3) = self.champs(x);
        let l = [T::cst(1.0), l3[0], l3[1], l3[2]];
        let mut g = [[T::cst(0.0); 4]; 4];
        for m in 0..4 {
            for n in 0..4 {
                g[m][n] = f * l[m] * l[n];
            }
            g[m][m] = g[m][m] + T::cst(ETA[m]);
        }
        g
    }

    /// Métrique covariante g_μν.
    pub fn g(&self, x: &V4) -> M4 {
        self.g_gen([x[1], x[2], x[3]])
    }
    /// Métrique contravariante g^μν = η^μν − f l^μ l^ν.
    pub fn g_inv(&self, x: &V4) -> M4 {
        let (f, l3) = self.champs([x[1], x[2], x[3]]);
        let l = [-1.0, l3[0], l3[1], l3[2]];
        let mut g = [[0.0; 4]; 4];
        for m in 0..4 {
            for n in 0..4 {
                g[m][n] = -f * l[m] * l[n];
            }
            g[m][m] += ETA[m];
        }
        g
    }
    /// Produit scalaire g(v, w).
    pub fn produit(&self, x: &V4, v: &V4, w: &V4) -> f64 {
        let (f, l3) = self.champs([x[1], x[2], x[3]]);
        let lv = v[0] + l3[0] * v[1] + l3[1] * v[2] + l3[2] * v[3];
        let lw = w[0] + l3[0] * w[1] + l3[1] * w[2] + l3[2] * w[3];
        -v[0] * w[0] + v[1] * w[1] + v[2] * w[2] + v[3] * w[3] + f * lv * lw
    }
    /// Abaisse l'indice : v_μ = g_μν v^ν.
    pub fn abaisse(&self, x: &V4, v: &V4) -> V4 {
        let (f, l3) = self.champs([x[1], x[2], x[3]]);
        let l = [1.0, l3[0], l3[1], l3[2]];
        let lv = l[0] * v[0] + l[1] * v[1] + l[2] * v[2] + l[3] * v[3];
        let mut r = [0.0; 4];
        for m in 0..4 {
            r[m] = ETA[m] * v[m] + f * lv * l[m];
        }
        r
    }

    /// Dérivées spatiales ∂_k g_μν (k = 0..3 pour x, y, z ; la métrique est stationnaire).
    fn dg(&self, x: &V4) -> [M4; 3] {
        let g = self.g_gen([Jet1::variable(x[1], 0), Jet1::variable(x[2], 1), Jet1::variable(x[3], 2)]);
        let mut d = [[[0.0; 4]; 4]; 3];
        for k in 0..3 {
            for m in 0..4 {
                for n in 0..4 {
                    d[k][m][n] = g[m][n].d[k];
                }
            }
        }
        d
    }

    /// Γ^μ_αβ v^α w^β : le terme de courbure des équations de transport.
    pub fn christoffel(&self, x: &V4, v: &V4, w: &V4) -> V4 {
        let dg = self.dg(x);
        // bas[ν] = ½ (∂_α g_νβ + ∂_β g_να − ∂_ν g_αβ) v^α w^β, avec ∂_t = 0.
        let mut bas = [0.0; 4];
        for k in 0..3 {
            let (vk, wk) = (v[k + 1], w[k + 1]);
            let mut gvw = 0.0;
            for n in 0..4 {
                let mut gw = 0.0;
                let mut gv = 0.0;
                for b in 0..4 {
                    gw += dg[k][n][b] * w[b];
                    gv += dg[k][n][b] * v[b];
                }
                bas[n] += 0.5 * (vk * gw + wk * gv);
                gvw += v[n] * gw;
            }
            bas[k + 1] -= 0.5 * gvw;
        }
        let gi = self.g_inv(x);
        let mut haut = [0.0; 4];
        for m in 0..4 {
            for n in 0..4 {
                haut[m] += gi[m][n] * bas[n];
            }
        }
        haut
    }

    /// Tenseur de Riemann entièrement covariant R_μανβ au point `x`.
    #[allow(clippy::many_single_char_names)]
    pub fn riemann(&self, x: &V4) -> [[[[f64; 4]; 4]; 4]; 4] {
        let g = self.g_gen([Jet2::variable(x[1], 0), Jet2::variable(x[2], 1), Jet2::variable(x[3], 2)]);
        // Dérivées premières et secondes avec indices d'espace-temps (nulles en temps).
        let d1 = |k: usize, m: usize, n: usize| if k == 0 { 0.0 } else { g[m][n].d[k - 1] };
        let d2 = |k: usize, j: usize, m: usize, n: usize| {
            if k == 0 || j == 0 { 0.0 } else { g[m][n].h[k - 1][j - 1] }
        };
        // Γ_ν,αβ
        let mut ch = [[[0.0; 4]; 4]; 4];
        for n in 0..4 {
            for a in 0..4 {
                for b in 0..4 {
                    ch[n][a][b] = 0.5 * (d1(a, n, b) + d1(b, n, a) - d1(n, a, b));
                }
            }
        }
        let gi = self.g_inv(x);
        let mut r = [[[[0.0; 4]; 4]; 4]; 4];
        for m in 0..4 {
            for a in 0..4 {
                for n in 0..4 {
                    for b in 0..4 {
                        let mut v = 0.5 * (d2(a, n, m, b) + d2(m, b, a, n) - d2(m, n, a, b) - d2(a, b, m, n));
                        for p in 0..4 {
                            for q in 0..4 {
                                v += gi[p][q] * (ch[p][a][n] * ch[q][m][b] - ch[p][a][b] * ch[q][m][n]);
                            }
                        }
                        r[m][a][n][b] = v;
                    }
                }
            }
        }
        r
    }

    /// Invariant de Kretschmann R_μανβ R^μανβ.
    pub fn kretschmann(&self, x: &V4) -> f64 {
        let r = self.riemann(x);
        let gi = self.g_inv(x);
        // Monte les quatre indices un par un.
        let mut haut = r;
        for position in 0..4 {
            let mut suivant = [[[[0.0; 4]; 4]; 4]; 4];
            for i in 0..4 {
                for j in 0..4 {
                    for k in 0..4 {
                        for l in 0..4 {
                            let mut v = 0.0;
                            for s in 0..4 {
                                let (a, b, c, d) = match position {
                                    0 => (s, j, k, l),
                                    1 => (i, s, k, l),
                                    2 => (i, j, s, l),
                                    _ => (i, j, k, s),
                                };
                                let idx = [i, j, k, l][position];
                                v += gi[idx][s] * haut[a][b][c][d];
                            }
                            suivant[i][j][k][l] = v;
                        }
                    }
                }
            }
            haut = suivant;
        }
        let mut k = 0.0;
        for i in 0..4 {
            for j in 0..4 {
                for m in 0..4 {
                    for n in 0..4 {
                        k += r[i][j][m][n] * haut[i][j][m][n];
                    }
                }
            }
        }
        k
    }

    /// Plus grande composante, en valeur absolue, du tenseur de Ricci R_αβ = g^{μν} R_μανβ
    /// (nul dans le vide : ce qu'il en reste mesure l'arrondi du calcul).
    pub fn ricci_max(&self, x: &V4) -> f64 {
        let riemann = self.riemann(x);
        let gi = self.g_inv(x);
        let mut max = 0.0_f64;
        for al in 0..4 {
            for be in 0..4 {
                let mut v = 0.0;
                for mu in 0..4 {
                    for nu in 0..4 {
                        v += gi[mu][nu] * riemann[mu][al][nu][be];
                    }
                }
                max = max.max(v.abs());
            }
        }
        max
    }

    /// Écart t_BL − t_KS au rayon `r` (à une constante près) : t_BL = t_KS − ∫ 2r/Δ dr.
    /// Diverge à l'horizon : c'est le temps de l'observateur lointain qui ne voit jamais la traversée.
    pub fn ecart_temps_bl(&self, r: f64) -> f64 {
        let (rp, rm) = (self.horizon(), self.horizon_interne());
        -2.0 / (rp - rm) * (rp * (r - rp).abs().ln() - rm * (r - rm).abs().ln())
    }
}
