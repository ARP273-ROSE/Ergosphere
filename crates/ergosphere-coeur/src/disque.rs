//! Disque d'accrétion mince relativiste : flux rayonné par chaque anneau (Novikov et Thorne 1973 ;
//! forme fermée de Page et Thorne 1974, éq. 15n), autour d'un trou noir de Kerr, orbites progrades.
//!
//! Flux par face, en unités physiques : F(r) = 3GMṀ/(8πr³) · Φ, où Φ porte toute la relativité
//! (Φ → 1 loin du trou, Φ = 0 à la dernière orbite stable : couple nul au bord interne).
//! Le gaz rayonne en corps noir : T = (F/σ)^¼.

use crate::metrique::Kerr;
use crate::unites::{C, G, SIGMA_SB};

/// Énergie par unité de masse d'une orbite circulaire équatoriale prograde de rayon `r` (GM/c²).
pub fn energie_orbite(a: f64, r: f64) -> f64 {
    let s = a / r.powf(1.5);
    (1.0 - 2.0 / r + s) / (1.0 - 3.0 / r + 2.0 * s).sqrt()
}

/// Rendement de l'accrétion : fraction de l'énergie de masse rayonnée avant la dernière orbite stable.
pub fn rendement(a: f64) -> f64 {
    1.0 - energie_orbite(a, Kerr::new(a).isco(true))
}

/// Facteur relativiste Φ du flux au rayon `r` (GM/c²), pour une rotation `a` de 0 à 1.
pub fn facteur_flux(a: f64, r: f64) -> f64 {
    let x0 = Kerr::new(a).isco(true).sqrt();
    let x = r.sqrt();
    if x <= x0 {
        return 0.0;
    }
    let tiers = a.clamp(-1.0, 1.0).acos() / 3.0;
    let pi3 = std::f64::consts::FRAC_PI_3;
    let racines = [2.0 * (tiers - pi3).cos(), 2.0 * (tiers + pi3).cos(), -2.0 * tiers.cos()];
    let mut somme = x - x0 - 1.5 * a * (x / x0).ln();
    for i in 0..3 {
        let (p, q, s) = (racines[i], racines[(i + 1) % 3], racines[(i + 2) % 3]);
        // Sans rotation une racine est nulle, et son terme aussi : (p − a)²/p → a/6 → 0.
        if p.abs() > 1e-12 {
            somme -= 3.0 * (p - a).powi(2) / (p * (p - q) * (p - s)) * ((x - p) / (x0 - p)).ln();
        }
    }
    (x * x * somme / (x * x * x - 3.0 * x + 2.0 * a)).max(0.0)
}

/// Température (K) du disque au rayon `r` (GM/c²) autour d'une masse `masse_kg`, de rotation `a`,
/// rayonnant la fraction `taux` de la luminosité d'Eddington.
pub fn temperature(masse_kg: f64, a: f64, taux: f64, r: f64) -> f64 {
    // Luminosité d'Eddington 4πGM m_p c / σ_T, et débit qui la fournit avec le rendement de l'orbite.
    let l_edd = 4.0 * std::f64::consts::PI * G * masse_kg * 1.672_621_925e-27 * C / 6.652_458_732e-29;
    let debit = taux * l_edd / (rendement(a) * C * C);
    let r_m = r * G * masse_kg / (C * C);
    let flux = 3.0 * G * masse_kg * debit / (8.0 * std::f64::consts::PI * r_m.powi(3)) * facteur_flux(a, r);
    (flux / SIGMA_SB).powf(0.25)
}

/// Température (K) sous laquelle le disque ne donne plus de lumière visible mesurable : à 1 000 K, un
/// corps noir a une luminance visible dix milliards de fois plus faible qu'à 10 000 K.
pub const T_INVISIBLE: f64 = 1000.0;

/// Rayon (GM/c²) où le disque, en se refroidissant vers l'extérieur, passe sous `T_INVISIBLE` : on
/// n'en montre rien au-delà. Plafonné à 10⁷ GM/c².
pub fn rayon_visible(masse_kg: f64, a: f64, taux: f64) -> f64 {
    // Au-delà du maximum la température décroît : dichotomie en log r.
    let (mut bas, mut haut) = (10.0 * Kerr::new(a).isco(true), 1e7);
    if temperature(masse_kg, a, taux, bas) < T_INVISIBLE {
        return bas;
    }
    if temperature(masse_kg, a, taux, haut) > T_INVISIBLE {
        return haut;
    }
    for _ in 0..60 {
        let milieu = (bas * haut).sqrt();
        if temperature(masse_kg, a, taux, milieu) > T_INVISIBLE {
            bas = milieu;
        } else {
            haut = milieu;
        }
    }
    haut
}

/// Table de `n` températures (K) du bord interne (dernière orbite stable) au rayon `r_ext`, régulière
/// en u = ln(r/r_int)/ln(r_ext/r_int). Renvoie aussi la température maximale.
pub fn table(masse_kg: f64, a: f64, taux: f64, r_ext: f64, n: usize) -> (Vec<f32>, f64) {
    let r_int = Kerr::new(a).isco(true);
    let t: Vec<f64> = (0..n)
        .map(|i| {
            let u = i as f64 / (n - 1) as f64;
            temperature(masse_kg, a, taux, r_int * (r_ext / r_int).powf(u))
        })
        .collect();
    let maxi = t.iter().copied().fold(0.0, f64::max);
    (t.into_iter().map(|v| v as f32).collect(), maxi)
}

/// Assombrissement vers le bord d'un disque dont l'atmosphère diffuse la lumière (électrons libres, cas des parties
/// chaudes) : luminance dans la direction qui fait avec la normale un angle de cosinus `mu`, rapportée à la
/// luminance isotrope de même flux. Loi de Chandrasekhar, I ∝ 1 + 2,06 μ (1950, table XXIV, à 3 % près).
pub fn assombrissement(mu: f64) -> f64 {
    (1.0 + 2.06 * mu.clamp(0.0, 1.0)) / (1.0 + 2.06 * 2.0 / 3.0)
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Moment cinétique par unité de masse et vitesse angulaire de l'orbite circulaire prograde.
    fn moment(a: f64, r: f64) -> f64 {
        let s = a / r.powf(1.5);
        r.sqrt() * (1.0 - 2.0 * s + a * a / (r * r)) / (1.0 - 3.0 / r + 2.0 * s).sqrt()
    }
    fn omega(a: f64, r: f64) -> f64 {
        1.0 / (r.powf(1.5) + a)
    }

    /// La forme fermée contre l'intégrale d'origine (Page et Thorne 1974, éq. 15d) :
    /// f = −Ω,r (E − ΩL)⁻² ∫ (E − ΩL) L,r dr depuis la dernière orbite stable, F = Ṁ f/(4πr).
    #[test]
    fn forme_fermee_egale_integrale() {
        for a in [0.0, 0.5, 0.9, 0.998] {
            let r0 = Kerr::new(a).isco(true);
            for r in [1.3 * r0, 10.0, 30.0, 300.0] {
                let n = 200_000;
                let h = (r - r0) / f64::from(n);
                let g = |s: f64| {
                    let dl = (moment(a, s + 1e-6) - moment(a, s - 1e-6)) / 2e-6;
                    (energie_orbite(a, s) - omega(a, s) * moment(a, s)) * dl
                };
                // Simpson.
                let mut integrale = g(r0) + g(r);
                for i in 1..n {
                    integrale += g(r0 + f64::from(i) * h) * if i % 2 == 1 { 4.0 } else { 2.0 };
                }
                integrale *= h / 3.0;
                let dom = (omega(a, r + 1e-6) - omega(a, r - 1e-6)) / 2e-6;
                let f = -dom / (energie_orbite(a, r) - omega(a, r) * moment(a, r)).powi(2) * integrale;
                let phi = f / r * (2.0 * r.powi(3) / 3.0);
                assert!((facteur_flux(a, r) - phi).abs() < 1e-6, "a = {a}, r = {r}");
            }
        }
    }

    #[test]
    fn reperes_connus() {
        // Sans rotation : rendement 1 − √(8/9) = 5,72 %, flux maximal à 9,55 GM/c².
        assert!((rendement(0.0) - (1.0 - (8.0f64 / 9.0).sqrt())).abs() < 1e-12);
        let pic = (0..20_000)
            .map(|i| 6.01 + f64::from(i) * 7e-4)
            .max_by(|p, q| {
                (facteur_flux(0.0, *p) / p.powi(3)).total_cmp(&(facteur_flux(0.0, *q) / q.powi(3)))
            })
            .unwrap_or(0.0);
        assert!((pic - 9.551).abs() < 2e-3, "{pic}");
        // Rotation limite de Thorne (a = 0,998) : rendement de 32 %.
        assert!((rendement(0.998) - 0.321).abs() < 2e-3, "{}", rendement(0.998));
        // Loin du trou, on retrouve le disque newtonien.
        assert!((facteur_flux(0.7, 1e8) - 1.0).abs() < 1e-3);
        assert_eq!(facteur_flux(0.7, Kerr::new(0.7).isco(true)), 0.0);
    }

    #[test]
    fn table_coherente() {
        let (t, maxi) = table(10.0 * 1.988_41e30, 0.5, 0.1, 24.0, 4096);
        assert_eq!(t[0], 0.0);
        // Dix masses solaires à un dixième d'Eddington : quelques millions de kelvins.
        assert!(maxi > 2e6 && maxi < 2e7, "{maxi}");
        // Bord visible : la température y vaut bien le seuil, et le rayon est très au-delà du maximum.
        let r = rayon_visible(10.0 * 1.988_41e30, 0.5, 0.1);
        assert!((temperature(10.0 * 1.988_41e30, 0.5, 0.1, r) / T_INVISIBLE - 1.0).abs() < 1e-6);
        assert!(r > 1e4, "{r}");
        assert!((f64::from(t.iter().copied().fold(0.0f32, f32::max)) - maxi).abs() < 1.0);
    }

    #[test]
    fn l_assombrissement_conserve_le_flux() {
        // ∫ I μ dμ = 1/2, comme pour une émission isotrope
        let n = 10_000;
        let f: f64 =
            (0..n).map(|k| (f64::from(k) + 0.5) / f64::from(n)).map(|mu| assombrissement(mu) * mu).sum();
        assert!((f / f64::from(n) - 0.5).abs() < 1e-7);
        assert!(assombrissement(1.0) > 1.28 && assombrissement(0.0) < 0.43);
    }
}
