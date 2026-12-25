//! École de pilotage : huit leçons, chacune avec un but vérifié sur l'état du vol.
//!
//! Les leçons se volent autour de Sagittarius A* (sans rotation), départ en orbite circulaire à r = 30 GM/c² ;
//! les seuils sont en GM/c². Les textes sont dans la scène de vol (`jeu/scripts/ecole.gd`).

use crate::vaisseau::{Issue, Prevision};
use std::f64::consts::FRAC_PI_2;

/// Clés des leçons, dans l'ordre.
pub const LECONS: [&str; 8] =
    ["lire", "descendre", "circulariser", "monter", "surplace", "isco", "fuir", "plonger"];

/// Ce que l'école regarde du vol.
#[derive(Debug, Clone, Copy)]
pub struct Situation<'a> {
    /// Rayon actuel.
    pub r: f64,
    /// Rayon de l'horizon.
    pub horizon: f64,
    /// Énergie E par unité de masse.
    pub energie: f64,
    /// Trajectoire prévue moteurs coupés, si le vol continue.
    pub prevision: Option<&'a Prevision>,
    /// Angle parcouru autour de l'astre depuis le début de la leçon (radians).
    pub angle: f64,
    /// Temps réel passé immobile depuis le début de la leçon (secondes).
    pub immobile: f64,
}

/// Avancement de la leçon numéro `lecon` (à partir de 0), entre 0 et 1 ; 1 : elle est réussie.
pub fn avancement(lecon: usize, s: &Situation) -> f64 {
    let borne = |v: f64| if v.is_finite() { v.clamp(0.0, 1.0) } else { 0.0 };
    let liee = s.prevision.filter(|p| p.issue == Issue::Orbite);
    let issue = s.prevision.map(|p| p.issue);
    let dehors = s.r > s.horizon;
    match LECONS.get(lecon).copied() {
        // ne rien faire : un quart de tour en chute libre
        Some("lire") => borne(s.angle / FRAC_PI_2),
        // freiner : le point bas de l'orbite prévue passe sous r = 20, sans tomber dans le trou
        Some("descendre") => liee.filter(|p| p.r_min > 6.5).map_or(0.0, |p| borne((30.0 - p.r_min) / 10.0)),
        // arrondir l'orbite en bas : presque un cercle, sous r = 24
        Some("circulariser") => liee
            .filter(|p| p.r_max < 24.0)
            .map_or(0.0, |p| borne(1.0 - ((p.r_max - p.r_min) / (p.r_max + p.r_min) - 0.03) / 0.2)),
        // accélérer : le point haut passe au-dessus de r = 40, toujours lié
        Some("monter") => liee.map_or(0.0, |p| borne((p.r_max - 24.0) / 16.0)),
        // huit secondes immobile
        Some("surplace") => borne(s.immobile / 8.0),
        // une orbite presque ronde juste au-dessus de la dernière orbite stable
        Some("isco") => liee.map_or(0.0, |p| {
            if p.r_min > 5.8 && p.r_max < 9.0 {
                borne(1.0 - (p.r_max - p.r_min - 1.0) / 2.0)
            } else {
                0.5 * borne((30.0 - p.r_max) / 21.0)
            }
        }),
        // s'échapper : la trajectoire prévue part à l'infini
        Some("fuir") if dehors && issue == Some(Issue::Evasion) => 1.0,
        Some("fuir") if dehors && issue != Some(Issue::Horizon) => 0.95 * borne((s.energie - 0.95) / 0.05),
        // franchir l'horizon
        Some("plonger") if !dehors => 1.0,
        Some("plonger") => 0.95 * borne((30.0 - s.r) / 28.0),
        _ => 0.0,
    }
}

#[cfg(test)]
#[allow(clippy::unwrap_used, clippy::panic)]
mod tests {
    use super::*;
    use crate::metrique::Kerr;
    use crate::vaisseau::{Commande, Etat, Sort, constantes, prevoir, sens_du_mouvement};

    /// Un élève : il pousse le long du mouvement par touches d'un vingtième de seconde, avec la poussée et le
    /// rythme de départ du jeu (un dixième du sur-place, une orbite en quarante secondes).
    struct Eleve {
        m: Kerr,
        e: Etat,
        secondes: f64,
    }

    const POUSSEE: f64 = 1.0e-4; // ~ un dixième de 1/(r²√(1 − 2/r)) à r = 30

    impl Eleve {
        fn nouveau() -> Self {
            let m = Kerr::new(0.0);
            Self { e: Etat::orbite_circulaire(&m, 30.0).unwrap(), m, secondes: 0.0 }
        }
        /// Cinq pas de même poussée : le quart de seconde entre deux prévisions du jeu.
        fn pousser(&mut self, manette: f64) {
            for _ in 0..5 {
                self.pas(manette, POUSSEE);
            }
        }
        fn pas(&mut self, manette: f64, acc: f64) -> Sort {
            let d = sens_du_mouvement(&self.m, &self.e).unwrap_or([1.0, 0.0, 0.0]);
            let c = Commande { acceleration: acc, direction: d.map(|v| v * manette) };
            let c = if manette == 0.0 { Commande::COUPEE } else { c };
            self.secondes += 0.05;
            let sort =
                self.e.avancer(&self.m, &c, 0.05 * std::f64::consts::TAU * 30.0_f64.powf(1.5) / 40.0, 0.0);
            self.e.viser_centre(&self.m);
            sort
        }
        fn note(&self, lecon: usize) -> f64 {
            let p = prevoir(&self.m, &self.e, 0.0, 600);
            let s = Situation {
                r: self.m.r(&self.e.x),
                horizon: 2.0,
                energie: constantes(&self.m, &self.e).0,
                prevision: Some(&p),
                angle: 0.0,
                immobile: 0.0,
            };
            avancement(lecon, &s)
        }
        /// Pousse jusqu'à réussir la leçon ; rend le temps réel passé.
        fn jusqu_a(&mut self, lecon: usize, manette: f64) -> f64 {
            let t0 = self.secondes;
            while self.note(lecon) < 1.0 {
                self.pousser(manette);
                assert!(self.secondes - t0 < 120.0, "leçon {lecon} impossible ainsi : {}", self.note(lecon));
            }
            self.secondes - t0
        }
        /// Laisse courir, moteurs coupés, jusqu'au prochain point bas (en passant par le point haut s'il monte).
        fn descendre_au_point_bas(&mut self) {
            let (mut r, mut descend) = (self.m.r(&self.e.x), false);
            for _ in 0..4000 {
                self.pas(0.0, 0.0);
                let ici = self.m.r(&self.e.x);
                if descend && ici > r {
                    return;
                }
                descend |= ici < r;
                r = ici;
            }
            panic!("point bas jamais atteint");
        }
    }

    /// Chaque leçon de poussée est faisable par le geste qu'elle indique, en un temps raisonnable.
    #[test]
    fn les_lecons_se_reussissent_par_le_geste_indique() {
        // 2, puis 3 : freiner, descendre au point bas, freiner encore
        let mut v = Eleve::nouveau();
        assert!(v.note(1) < 0.05);
        let t = v.jusqu_a(1, -1.0);
        assert!((1.0..20.0).contains(&t), "descendre : {t} s");
        // freiner seulement autour du point bas : sans relâche, on tomberait
        let t0 = v.secondes;
        while v.note(2) < 1.0 {
            let bas = prevoir(&v.m, &v.e, 0.0, 600).r_min;
            let manette = if v.m.r(&v.e.x) < 1.04 * bas { -1.0 } else { 0.0 };
            v.pousser(manette);
            assert!(v.secondes - t0 < 180.0, "circulariser impossible ainsi : {}", v.note(2));
        }
        // 4 : accélérer ; un peu trop ne fait pas partir
        let mut v = Eleve::nouveau();
        let t = v.jusqu_a(3, 1.0);
        assert!((0.5..20.0).contains(&t), "monter : {t} s");
        // 7 : accélérer longtemps
        let t = v.jusqu_a(6, 1.0);
        assert!(t < 60.0, "fuir : {t} s");
        // 6 : point bas vers 7, y descendre, puis « orbite ici »
        let mut v = Eleve::nouveau();
        while prevoir(&v.m, &v.e, 0.0, 600).r_min > 7.0 {
            v.pousser(-1.0);
        }
        v.descendre_au_point_bas();
        let cible = v.e.u_orbite(&v.m).unwrap();
        v.e.rejoindre(&v.m, &cible);
        assert!(v.note(5) >= 1.0, "isco : {}", v.note(5));
        // 8 : freiner jusqu'à la chute
        let mut v = Eleve::nouveau();
        while prevoir(&v.m, &v.e, 0.0, 600).issue != Issue::Horizon {
            v.pousser(-1.0);
        }
        while v.m.r(&v.e.x) > 2.0 {
            assert_eq!(v.pas(0.0, 0.0), Sort::EnVol);
        }
        assert!(v.note(7) >= 1.0);
    }

    #[test]
    fn bornes_et_valeurs_absurdes() {
        let s = Situation {
            r: 30.0,
            horizon: 2.0,
            energie: f64::NAN,
            prevision: None,
            angle: f64::NAN,
            immobile: 9.0,
        };
        assert_eq!(avancement(0, &s), 0.0);
        assert_eq!(avancement(4, &s), 1.0);
        assert_eq!(avancement(6, &s), 0.0);
        assert_eq!(avancement(99, &s), 0.0);
        assert_eq!(avancement(0, &Situation { angle: 1.6, ..s }), 1.0);
    }
}
