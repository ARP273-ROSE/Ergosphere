//! Constantes physiques (CODATA 2022, UAI 2015) et passage unités géométriques ↔ SI.

/// Vitesse de la lumière (m/s), exacte.
pub const C: f64 = 299_792_458.0;
/// Constante de gravitation (m³ kg⁻¹ s⁻²), CODATA 2022.
pub const G: f64 = 6.674_30e-11;
/// Paramètre gravitationnel du Soleil GM☉ (m³/s²), valeur nominale UAI 2015.
pub const GM_SOLEIL: f64 = 1.327_124_4e20;
/// Masse du Soleil (kg) = GM☉ / G.
pub const M_SOLEIL: f64 = GM_SOLEIL / G;
/// Pesanteur normale (m/s²), exacte par convention.
pub const G0: f64 = 9.806_65;
/// Année julienne (s).
pub const ANNEE: f64 = 365.25 * 86_400.0;
/// Année-lumière (m).
pub const ANNEE_LUMIERE: f64 = C * ANNEE;
/// Unité astronomique (m), exacte.
pub const UA: f64 = 149_597_870_700.0;
/// Parsec (m).
pub const PARSEC: f64 = UA * 648_000.0 / std::f64::consts::PI;
/// Constante de Stefan-Boltzmann (W m⁻² K⁻⁴).
pub const SIGMA_SB: f64 = 5.670_374_419e-8;
/// Température du fond diffus cosmologique (K), Fixsen 2009.
pub const T_FOND_COSMOLOGIQUE: f64 = 2.725_5;

/// Échelle d'un astre de masse M : convertit les grandeurs sans dimension du cœur en SI.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Echelle {
    /// Masse de l'astre (kg).
    pub masse_kg: f64,
}

impl Echelle {
    /// Échelle d'un astre donné en masses solaires.
    pub fn solaire(masses_solaires: f64) -> Self {
        Self { masse_kg: masses_solaires * M_SOLEIL }
    }
    /// Longueur unité GM/c² (m) : la moitié du rayon de Schwarzschild.
    pub fn longueur(&self) -> f64 {
        G * self.masse_kg / (C * C)
    }
    /// Temps unité GM/c³ (s).
    pub fn temps(&self) -> f64 {
        self.longueur() / C
    }
    /// Accélération unité c⁴/(GM) (m/s²).
    pub fn acceleration(&self) -> f64 {
        C * C / self.longueur()
    }
    /// Gradient d'accélération unité c⁶/(GM)² (s⁻²) : l'échelle des marées.
    pub fn maree(&self) -> f64 {
        let t = self.temps();
        1.0 / (t * t)
    }
}
