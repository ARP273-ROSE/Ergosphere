//! Relativité restreinte : Doppler, aberration, voyage à accélération propre constante, fusée.
//!
//! Vitesses en fraction de c ; le reste en SI.

use crate::unites::C;

/// Facteur de Lorentz.
pub fn gamma(beta: f64) -> f64 {
    1.0 / (1.0 - beta * beta).sqrt()
}

/// Facteur Doppler ν_reçue / ν_émise pour un observateur de vitesse `beta` qui regarde dans une
/// direction faisant, dans SON repère, un angle de cosinus `cos_obs` avec sa vitesse.
pub fn doppler(beta: f64, cos_obs: f64) -> f64 {
    1.0 / (gamma(beta) * (1.0 - beta * cos_obs))
}

/// Aberration : cosinus de l'angle sous lequel l'observateur en mouvement voit une source qui,
/// au repos, serait à l'angle de cosinus `cos_repos` de la direction du mouvement.
/// Le ciel se resserre vers l'avant.
pub fn aberration(beta: f64, cos_repos: f64) -> f64 {
    (cos_repos + beta) / (1.0 + beta * cos_repos)
}

/// Profil d'un voyage à accélération propre constante.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Profil {
    /// Accélérer jusqu'à mi-chemin, se retourner, freiner : on arrive à l'arrêt.
    Retournement,
    /// Accélérer tout du long : on passe la cible à pleine vitesse.
    Survol,
}

/// Bilan d'un voyage en espace-temps plat (sans expansion de l'univers).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Voyage {
    /// Durée à bord (s).
    pub temps_bord: f64,
    /// Durée pour ceux restés au départ (s).
    pub temps_depart: f64,
    /// Facteur de Lorentz maximal atteint.
    pub gamma_max: f64,
    /// Vitesse maximale (fraction de c).
    pub beta_max: f64,
    /// Rapidité totale dépensée par les moteurs (unités de c).
    pub rapidite: f64,
}

/// Voyage sur `distance` mètres à l'accélération propre `acceleration` (m/s²).
pub fn voyage(distance: f64, acceleration: f64, profil: Profil) -> Voyage {
    let k = C / acceleration;
    let (troncons, d) = match profil {
        Profil::Retournement => (2.0, distance / 2.0),
        Profil::Survol => (1.0, distance),
    };
    // Sur un tronçon : γ = 1 + a d / c², τ = (c/a) acosh γ, t = (c/a) √(γ² − 1).
    let g = 1.0 + acceleration * d / (C * C);
    // acosh(1 + e) et √(γ² − 1) restent précis pour e minuscule.
    let e = g - 1.0;
    let racine = (e * (e + 2.0)).sqrt();
    let eta = (e + racine).ln_1p();
    Voyage {
        temps_bord: troncons * k * eta,
        temps_depart: troncons * k * racine,
        gamma_max: g,
        beta_max: racine / g,
        rapidite: troncons * eta,
    }
}

/// Équation de la fusée relativiste : rapport masse de départ / masse d'arrivée pour dépenser
/// la rapidité `rapidite` avec une vitesse d'éjection `v_ejection` (fraction de c ; 1 = photons).
pub fn rapport_de_masse(rapidite: f64, v_ejection: f64) -> f64 {
    (rapidite / v_ejection).exp()
}

/// Énergie cinétique (J) d'une masse `masse` (kg) au facteur de Lorentz `gamma`.
pub fn energie_cinetique(masse: f64, gamma: f64) -> f64 {
    (gamma - 1.0) * masse * C * C
}

/// Énergie de masse (J) du carburant consommé par une fusée de masse utile `masse_utile` (kg)
/// et de rapport de masse `rapport`. Pour une fusée à photons parfaite, c'est exactement
/// l'énergie dépensée ; c'est un minimum pour toute autre.
pub fn energie_carburant(masse_utile: f64, rapport: f64) -> f64 {
    (rapport - 1.0) * masse_utile * C * C
}
