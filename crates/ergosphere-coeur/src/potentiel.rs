//! Mouvement radial en chute libre : équation de Carter et potentiel effectif.
//!
//! Sans rotation, avec L² = L_z² + Q : (dr/dτ)² = E² − (1 − 2/r)(1 + L²/r²).
//! Avec rotation : Σ² (dr/dτ)² = R(r) = [E(r² + a²) − a L_z]² − Δ [r² + (L_z − aE)² + Q], Δ = r² − 2r + a²,
//! Σ = r² + a² cos²θ. Le vaisseau ne va que là où E ≥ V₊(r), plus grande racine en E de R(r) = 0 :
//! V₊ est la « colline » que l'on trace, E le niveau de l'eau.

/// Constantes du mouvement en chute libre, par unité de masse, et rotation de l'astre.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Constantes {
    /// Rotation a de l'astre.
    pub a: f64,
    /// Énergie E = −u_t.
    pub energie: f64,
    /// Moment cinétique autour de l'axe de rotation.
    pub moment_z: f64,
    /// Constante de Carter Q.
    pub carter: f64,
}

impl Constantes {
    /// R(r) de Carter : positif là où le mouvement radial est permis.
    pub fn radial(&self, r: f64) -> f64 {
        let (a, e, l) = (self.a, self.energie, self.moment_z);
        let delta = r * r - 2.0 * r + a * a;
        let p = e * (r * r + a * a) - a * l;
        p * p - delta * (r * r + (l - a * e).powi(2) + self.carter)
    }

    /// (dr/dτ)² au rayon `r` et à la colatitude de cosinus `cos_theta`.
    pub fn vitesse_radiale2(&self, r: f64, cos_theta: f64) -> f64 {
        let sigma = r * r + self.a * self.a * cos_theta * cos_theta;
        self.radial(r) / (sigma * sigma)
    }

    /// Potentiel effectif V₊(r) : énergie minimale pour se trouver au rayon `r` avec ce moment cinétique.
    /// NaN sous l'horizon, où la notion n'a plus de sens.
    pub fn potentiel(&self, r: f64) -> f64 {
        let (a, l) = (self.a, self.moment_z);
        let delta = r * r - 2.0 * r + a * a;
        if !(delta >= 0.0 && r > 0.0) {
            return f64::NAN;
        }
        let r2a = r * r + a * a;
        let aa = r2a * r2a - delta * a * a;
        let cc = a * a * l * l - delta * (r * r + l * l + self.carter);
        let disc = 16.0 * a * a * l * l * r * r - 4.0 * aa * cc;
        (4.0 * a * l * r + disc.max(0.0).sqrt()) / (2.0 * aa)
    }

    /// Rayons de rebroussement de part et d'autre du rayon permis `ici` : (le plus bas, le plus haut).
    /// `None` en bas : le vaisseau tombe ; en haut : il part à l'infini. Balayage puis dichotomie.
    pub fn bornes(&self, ici: f64) -> (Option<f64>, Option<f64>) {
        let f = |r: f64| self.energie - self.potentiel(r);
        let racine = |mut dedans: f64, mut dehors: f64| {
            for _ in 0..60 {
                let m = 0.5 * (dedans + dehors);
                if f(m) >= 0.0 { dedans = m } else { dehors = m }
            }
            0.5 * (dedans + dehors)
        };
        let rh = 1.0 + (1.0 - self.a * self.a).max(0.0).sqrt();
        let (mut bas, mut haut) = (None, None);
        let mut r = ici;
        while r - rh > 1e-6 {
            let suivant = rh + (r - rh) * 0.985;
            if f(suivant) < 0.0 {
                bas = Some(racine(r, suivant));
                break;
            }
            r = suivant;
        }
        r = ici;
        while r < (1e3 * ici).max(1e5) {
            let suivant = r * 1.01 + 0.01;
            if f(suivant) < 0.0 {
                haut = Some(racine(r, suivant));
                break;
            }
            r = suivant;
        }
        if haut.is_none() && self.energie < 1.0 {
            haut = Some(2.0 / (1.0 - self.energie * self.energie)); // très loin : limite newtonienne
        }
        (bas, haut)
    }
}

#[cfg(test)]
#[allow(clippy::unwrap_used, clippy::panic)]
mod tests {
    use super::*;
    use crate::metrique::Kerr;
    use crate::vaisseau::{Commande, Etat, Issue, constantes, prevoir};

    fn de(m: &Kerr, e: &Etat) -> Constantes {
        let (energie, moment_z, carter) = constantes(m, e);
        Constantes { a: m.a(), energie, moment_z, carter }
    }

    #[test]
    fn sans_rotation_le_potentiel_est_celui_du_cours() {
        let c = Constantes { a: 0.0, energie: 0.97, moment_z: 3.2, carter: 4.0 };
        for r in [2.5_f64, 4.0, 10.0, 80.0] {
            let v2 = (1.0 - 2.0 / r) * (1.0 + (3.2 * 3.2 + 4.0) / (r * r));
            assert!((c.potentiel(r).powi(2) - v2).abs() < 1e-13);
            assert!((c.vitesse_radiale2(r, 0.3) - (0.97 * 0.97 - v2)).abs() < 1e-13);
        }
        assert!(c.potentiel(1.5).is_nan());
        // orbite circulaire à r = 10 : L² = r²/(r − 3), fond de la cuvette, E = V
        let l = (100.0_f64 / 7.0).sqrt();
        let c = Constantes { a: 0.0, energie: 0.8 / 0.7_f64.sqrt(), moment_z: l, carter: 0.0 };
        assert!((c.potentiel(10.0) - c.energie).abs() < 1e-14);
        assert!(c.potentiel(9.5) > c.energie && c.potentiel(10.5) > c.energie);
    }

    /// Orbite inclinée et ovale autour de trous noirs qui tournent : la formule redonne (dr/dτ)² mesuré, et les
    /// rayons extrêmes de la trajectoire intégrée sont les points de rebroussement.
    #[test]
    fn la_formule_et_la_trajectoire_integree_concordent() {
        for a in [0.0, 0.6, 0.998] {
            let m = Kerr::new(a);
            let mut e = Etat::depuis_vitesse(&m, [14.0, 0.0, 5.0], [0.03, 0.26, 0.04]).unwrap();
            let c = de(&m, &e);
            let p = prevoir(&m, &e, 0.0, 900);
            let (bas, haut) = c.bornes(m.r(&e.x));
            assert_eq!(p.issue, Issue::Orbite);
            assert!((p.r_min / bas.unwrap() - 1.0).abs() < 2e-3, "a = {a} : {} {bas:?}", p.r_min);
            assert!((p.r_max / haut.unwrap() - 1.0).abs() < 2e-3, "a = {a} : {} {haut:?}", p.r_max);
            for _ in 0..40 {
                e.avancer(&m, &Commande::COUPEE, 9.0, 0.0);
                let (r, g) = (m.r(&e.x), m.grad_r(&e.x));
                let ur = g[0] * e.u[1] + g[1] * e.u[2] + g[2] * e.u[3];
                assert!((ur * ur - c.vitesse_radiale2(r, e.x[3] / r)).abs() < 1e-8, "a = {a}, r = {r}");
            }
        }
    }

    /// Loin d'une étoile (r = 3·10⁶), la cuvette est mille milliards de fois moins creuse : bornes encore justes.
    #[test]
    fn loin_de_l_astre_les_bornes_sont_newtoniennes() {
        let (bas, haut) = (3.0e6_f64, 5.0e6_f64);
        let l = (2.0 * bas * haut / (bas + haut)).sqrt();
        let c = Constantes { a: 0.0, energie: 1.0 - 1.0 / (bas + haut), moment_z: l, carter: 0.0 };
        let (b, h) = c.bornes(4.0e6);
        assert!(
            (b.unwrap() / bas - 1.0).abs() < 1e-3 && (h.unwrap() / haut - 1.0).abs() < 1e-3,
            "{b:?} {h:?}"
        );
    }

    #[test]
    fn chute_et_fuite_n_ont_pas_de_borne() {
        let tombe = Constantes { a: 0.0, energie: 0.95, moment_z: 1.0, carter: 0.0 };
        assert!(tombe.bornes(5.0).0.is_none());
        let fuit = Constantes { a: 0.0, energie: 1.1, moment_z: 6.0, carter: 0.0 };
        assert!(fuit.bornes(30.0).1.is_none() && fuit.bornes(30.0).0.is_some());
    }
}
