//! Croisière en ligne droite, loin de toute masse : mouvement hyperbolique en formules fermées.
//!
//! L'intégration pas à pas de la ligne d'univers perd ses chiffres dès que γ dépasse quelques
//! millions (la norme u·u = −1 est une différence de termes en γ²). Or un voyage vers le centre
//! de la Galaxie en un quart d'heure de bord atteint γ ≈ 2·10¹⁰. Ici tout se déduit de la
//! **rapidité** η (v = c tanh η), qui s'ajoute simplement : dη = α dτ. Aucune soustraction de
//! grands nombres, quelle que soit la vitesse.
//!
//! Unités géométriques (c = 1), comme le reste du cœur.

/// État d'un vaisseau en croisière rectiligne.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Croisiere {
    /// Direction du trajet (unitaire, coordonnées d'espace du repère de départ).
    pub axe: [f64; 3],
    /// Rapidité le long de l'axe (positive : on s'éloigne du départ).
    pub eta: f64,
    /// Distance parcourue le long de l'axe, mesurée dans le repère de départ.
    pub s: f64,
    /// Temps écoulé dans le repère de départ.
    pub t: f64,
    /// Temps propre écoulé à bord.
    pub tau: f64,
    /// Rapidité dépensée par les moteurs, ∫ |α| dτ.
    pub rapidite: f64,
    /// Orientation du vaisseau (droite, haut, avant), telle qu'elle serait à l'arrêt : le repère de
    /// bord réel s'en déduit par la transformation de Lorentz pure de rapidité η le long de l'axe.
    pub triade: [[f64; 3]; 3],
}

impl Croisiere {
    /// Départ à l'arrêt, vaisseau orienté selon `triade` (droite, haut, avant), cap sur `axe`.
    pub fn nouvelle(axe: [f64; 3], triade: [[f64; 3]; 3]) -> Self {
        let n = (axe[0] * axe[0] + axe[1] * axe[1] + axe[2] * axe[2]).sqrt().max(1e-300);
        Self {
            axe: [axe[0] / n, axe[1] / n, axe[2] / n],
            eta: 0.0,
            s: 0.0,
            t: 0.0,
            tau: 0.0,
            rapidite: 0.0,
            triade,
        }
    }

    /// Avance de `dtau` de temps de bord sous l'accélération propre `alpha` le long de l'axe
    /// (négative : freinage). Exact : η croît linéairement, t et s en découlent sans approximation.
    pub fn avancer(&mut self, alpha: f64, dtau: f64) {
        let d_eta = alpha * dtau;
        // sinh b − sinh a = 2 cosh((a+b)/2) sinh((b−a)/2), et de même pour cosh : pas de soustraction.
        // Avec (b−a)/2 = α dτ/2, diviser par α donne le facteur dτ · sinhc(α dτ/2).
        let demi = 0.5 * d_eta;
        let sinhc = if demi.abs() < 1e-4 { 1.0 + demi * demi / 6.0 } else { demi.sinh() / demi };
        let milieu = self.eta + demi;
        self.t += milieu.cosh() * dtau * sinhc;
        self.s += milieu.sinh() * dtau * sinhc;
        self.eta += d_eta;
        self.tau += dtau;
        self.rapidite += d_eta.abs();
    }

    /// Facteur de Lorentz.
    pub fn gamma(&self) -> f64 {
        self.eta.cosh()
    }

    /// Vitesse (fraction de c, signée le long de l'axe).
    pub fn beta(&self) -> f64 {
        self.eta.tanh()
    }

    /// 1 − |v|/c, calculé sans soustraction : 2 / (e^{2|η|} + 1).
    pub fn un_moins_beta(&self) -> f64 {
        2.0 / ((2.0 * self.eta.abs()).exp() + 1.0)
    }

    /// Facteur Doppler ν_reçue / ν_émise pour la lumière d'une source au repos, vue à bord dans la
    /// direction `n` (unitaire, exprimée dans la triade au repos). D = 1 / (γ (1 − β cos θ′)).
    pub fn doppler(&self, n: [f64; 3]) -> f64 {
        let signe = if self.eta < 0.0 { -1.0 } else { 1.0 };
        // 1 − cos θ′ = |n − v̂|² / 2 : exact même quand on regarde droit devant.
        let un_moins_cos: f64 = (0..3).map(|i| (n[i] - signe * self.axe[i]).powi(2)).sum::<f64>() / 2.0;
        let beta = self.eta.abs().tanh();
        1.0 / (self.gamma() * (self.un_moins_beta() + beta * un_moins_cos))
    }

    /// Tourne le vaisseau autour d'un de ses axes (0 tangage, 1 lacet, 2 roulis) : même convention
    /// que [`crate::vaisseau::Etat::tourner`].
    pub fn tourner(&mut self, axe: usize, angle: f64) {
        let (i, j) = match axe {
            0 => (1, 2),
            1 => (2, 0),
            _ => (0, 1),
        };
        let (c, s) = (angle.cos(), angle.sin());
        let (a, b) = (self.triade[i], self.triade[j]);
        for k in 0..3 {
            self.triade[i][k] = c * a[k] + s * b[k];
            self.triade[j][k] = -s * a[k] + c * b[k];
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::restreinte::{self, Profil};
    use crate::unites::{ANNEE_LUMIERE, C, G0};

    const TRIADE: [[f64; 3]; 3] = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]];

    /// Fait le voyage en `n` pas inégaux, retournement à mi-temps de bord ; renvoie (croisière, η max).
    fn voyager(distance_m: f64, a_ms2: f64, n: usize) -> (Croisiere, f64) {
        // Unité de longueur : 1 m ; de temps : 1 m / c. L'accélération vaut a/c².
        let alpha = a_ms2 / (C * C);
        let bilan = restreinte::voyage(distance_m, a_ms2, Profil::Retournement);
        let moitie = bilan.temps_bord * C / 2.0;
        let mut c = Croisiere::nouvelle([0.0, 0.0, 2.0], TRIADE);
        let mut eta_max: f64 = 0.0;
        for sens in [1.0, -1.0] {
            let mut reste = moitie;
            for i in 0..n {
                let pas = if i + 1 == n { reste } else { reste * (0.2 + 0.1 * (i % 3) as f64) };
                c.avancer(sens * alpha, pas);
                reste -= pas;
                eta_max = eta_max.max(c.eta);
            }
        }
        (c, eta_max)
    }

    #[test]
    fn centre_galactique_en_un_quart_d_heure() {
        // Le voyage d'une vidéo de référence : 26 700 années-lumière à 1,61 million de g.
        let d = 26_700.0 * ANNEE_LUMIERE;
        let (c, eta_max) = voyager(d, 1.61e6 * G0, 57);
        assert!((c.s / d - 1.0).abs() < 1e-12, "arrivée à {} de la distance", c.s / d);
        assert!(c.eta.abs() < 1e-9, "on arrive à l'arrêt");
        let minutes = c.tau / C / 60.0;
        assert!((minutes - 15.5).abs() < 0.1, "durée de bord {minutes} min");
        let annees = c.t / ANNEE_LUMIERE;
        assert!((annees - 26_700.0).abs() < 1.0, "durée au départ {annees} ans");
        assert!((eta_max.cosh() / 2.2e10 - 1.0).abs() < 0.02, "γ max {}", eta_max.cosh());
        // Fusée à photons parfaite : rapport de masse e^{rapidité} ≈ 2·10²¹.
        let rapport = restreinte::rapport_de_masse(c.rapidite, 1.0);
        assert!(rapport > 1.5e21 && rapport < 2.5e21, "rapport de masse {rapport:e}");
    }

    #[test]
    fn accord_avec_la_formule_du_bilan() {
        for (d, g) in [(8.6, 1.0), (2.4e9, 1.0), (4.2, 1000.0)] {
            let dm = d * ANNEE_LUMIERE;
            let bilan = restreinte::voyage(dm, g * G0, Profil::Retournement);
            let (c, eta_max) = voyager(dm, g * G0, 31);
            assert!((c.s / dm - 1.0).abs() < 1e-11);
            assert!((c.t / C / bilan.temps_depart - 1.0).abs() < 1e-11);
            assert!((eta_max.cosh() / bilan.gamma_max - 1.0).abs() < 1e-11);
        }
    }

    #[test]
    fn doppler_et_vitesse_sans_perte_de_chiffres() {
        let mut c = Croisiere::nouvelle([0.0, 0.0, 1.0], TRIADE);
        c.avancer(1.0, 24.0);
        // Droit devant : D = e^η ; droit derrière : e^−η ; de côté : 1/γ.
        assert!((c.doppler([0.0, 0.0, 1.0]) / 24.0_f64.exp() - 1.0).abs() < 1e-12);
        assert!((c.doppler([0.0, 0.0, -1.0]) * 24.0_f64.exp() - 1.0).abs() < 1e-12);
        assert!((c.doppler([1.0, 0.0, 0.0]) * c.gamma() - 1.0).abs() < 1e-12);
        assert!((c.un_moins_beta() / (2.0 * (-48.0_f64).exp()) - 1.0).abs() < 1e-12);
        // À basse vitesse on retrouve la formule ordinaire.
        let mut l = Croisiere::nouvelle([0.0, 0.0, 1.0], TRIADE);
        l.avancer(0.5, 1.0);
        let b = l.beta();
        assert!((l.doppler([0.0, 0.0, 1.0]) - restreinte::doppler(b, 1.0)).abs() < 1e-14);
        assert!((l.un_moins_beta() - (1.0 - b)).abs() < 1e-15);
    }
}
