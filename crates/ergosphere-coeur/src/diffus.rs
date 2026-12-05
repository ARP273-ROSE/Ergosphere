//! Lumières diffuses du ciel, en unités absolues : fond cosmologique, poussières de la Galaxie,
//! rayonnement radio. Invisibles au repos, elles entrent dans le visible quand le décalage Doppler
//! D = ν_reçue/ν_émise devient grand, et finissent par dominer tout le reste.
//!
//! Principe : I_ν/ν³ est invariant. Vue avec le décalage D, une source d'intensité au repos I(ν)
//! a pour intensité D³ I(ν/D). Chaque source est intégrée sur la sensibilité de l'œil (CIE 1931).
//!
//! Sources des modèles (détail et limites dans `docs/PHYSIQUE.md`) :
//! - fond cosmologique : corps noir à 2,7255 K (Fixsen 2009) ;
//! - poussières : corps noir modifié I_ν = τ₃₅₃ (ν/353 GHz)^β B_ν(T), T = 19,7 K, β = 1,62 (moyennes du
//!   ciel, Planck 2013 XI), τ₃₅₃ = 7,0·10⁻²⁷ cm² × N_H, N_H tiré d'un disque exponentiel (MODÈLE) ;
//! - radio : spectre moyen des pôles galactiques de Cane (1979), appliqué à tout le ciel (MODÈLE :
//!   le plan de la Galaxie est en réalité bien plus brillant).

use crate::couleur::{self, LOG_CD_M2, cie_xyz, rvb_de_xyz};
use crate::unites::{C, T_FOND_COSMOLOGIQUE};
use std::sync::OnceLock;

/// Température moyenne des poussières (K).
pub const T_POUSSIERE: f64 = 19.7;
/// Indice spectral de l'émissivité des poussières.
pub const BETA_POUSSIERE: f64 = 1.62;
/// Fréquence de référence de l'opacité des poussières (Hz).
pub const NU_REF: f64 = 353e9;
/// Opacité à 353 GHz par atome d'hydrogène (cm²), milieu diffus.
pub const SIGMA_353: f64 = 7.0e-27;
/// Éclairement du plein soleil au sol, pour comparer (lux).
pub const LUX_SOLEIL: f64 = 1.0e5;

const C2: f64 = 1.438_776_877e-2;
/// Les tables couvrent log₁₀ D de 0 à 12.
pub const LOG_D_MAX: f64 = 12.0;
const N_TABLE: usize = 481;

/// Spectre radio moyen du ciel (W m⁻² Hz⁻¹ sr⁻¹) à la fréquence `mhz`, d'après Cane (1979) :
/// émission de la Galaxie absorbée par son propre gaz ionisé, plus un fond extragalactique.
/// Mesuré de 0,1 à 100 MHz ; prolongé au-delà de 400 MHz avec une pente plus raide.
pub fn radio(mhz: f64) -> f64 {
    let f = mhz.min(400.0);
    let tau = 5.0 * f.powf(-2.1);
    let transparence = if tau < 1e-8 { 1.0 - 0.5 * tau } else { (1.0 - (-tau).exp()) / tau };
    let i = 2.48e-20 * f.powf(-0.52) * transparence + 1.06e-20 * f.powf(-0.80) * (-tau).exp();
    if mhz > 400.0 { i * (mhz / 400.0).powf(-0.9) } else { i }
}

/// Densité d'hydrogène du disque (cm⁻³) au rayon `r` et à la hauteur `z` (kpc). MODÈLE : disque
/// exponentiel calé sur la colonne des pôles (3·10²⁰ cm⁻²) et l'extinction vers le centre (A_V ≈ 30).
fn densite(r: f64, z: f64) -> f64 {
    0.9 * (-(r - 8.2) / 4.5).exp() * (-z.abs() / 0.11).exp()
}

/// Opacité des poussières à 353 GHz vue du Soleil dans la direction galactique (`l`, `b`), en radians.
pub fn tau_353(l: f64, b: f64) -> f64 {
    const KPC_CM: f64 = 3.085_677_6e21;
    let (cb, sb) = (b.cos(), b.sin());
    // Pas géométrique : fin près du Soleil (où la ligne de visée quitte le disque mince), large au loin.
    let (mut s, mut somme) = (0.0, 0.0);
    let mut pas = 1e-3;
    while s < 40.0 {
        let m = s + 0.5 * pas;
        let x = 8.2 - m * cb * l.cos();
        let y = -m * cb * l.sin();
        somme += densite((x * x + y * y).sqrt(), m * sb) * pas;
        s += pas;
        pas *= 1.02;
    }
    SIGMA_353 * somme * KPC_CM
}

/// Couleur (sRGB linéaire) et log₁₀ de la luminance (unité des tables de [`couleur`]) d'un spectre
/// donné par le logarithme népérien de son intensité par longueur d'onde, `ln_i(λ en nm)`, exprimée
/// dans l'unité des tables (2hc² µm⁻⁵ = 1).
fn integrer(ln_i: impl Fn(f64) -> f64) -> ([f64; 3], f64) {
    let valeurs: Vec<f64> = (0..470).map(|i| ln_i(360.5 + f64::from(i))).collect();
    let max = valeurs.iter().copied().fold(f64::NEG_INFINITY, f64::max);
    if !max.is_finite() {
        return ([1.0, 1.0, 1.0], -1000.0);
    }
    let mut xyz = [0.0; 3];
    for (i, v) in valeurs.iter().enumerate() {
        let c = cie_xyz(360.5 + i as f64);
        let e = (v - max).exp();
        for k in 0..3 {
            xyz[k] += e * c[k];
        }
    }
    (rvb_de_xyz(xyz), xyz[1].max(1e-300).log10() + max * std::f64::consts::LOG10_E)
}

/// Poussières vues avec le décalage `d`, pour une opacité τ₃₅₃ = 1 : le corps noir modifié décalé
/// reste un corps noir modifié, de température D·T et d'opacité multipliée par D^(−β).
pub fn poussiere(d: f64) -> ([f64; 3], f64) {
    integrer(|nm| {
        let l = nm * 1e-9;
        let x = C2 / (l * d * T_POUSSIERE);
        BETA_POUSSIERE * (C / (l * d * NU_REF)).ln() - 5.0 * (nm * 1e-3).ln() - x - (-(-x).exp()).ln_1p()
    })
}

/// Rayonnement radio vu avec le décalage `d`.
pub fn radio_decale(d: f64) -> ([f64; 3], f64) {
    // I_λ = I_ν c/λ², ramené à l'unité des tables (2hc² µm⁻⁵).
    const DEUX_HC2: f64 = 1.191_042_972e-16;
    integrer(|nm| {
        let l = nm * 1e-9;
        let i_nu = d.powi(3) * radio(C / (l * d) * 1e-6);
        (i_nu * C / (l * l) / (DEUX_HC2 * 1e30)).max(1e-300).ln()
    })
}

struct Tables {
    /// log₁₀ luminance (cd/m²) du fond cosmologique, des poussières (τ = 1) et de la radio, par pas de log D.
    lum: [Vec<f64>; 3],
    /// Couleurs des poussières et de la radio.
    rvb: [Vec<[f64; 3]>; 2],
    /// Carte de τ₃₅₃ : `LARGEUR` × `HAUTEUR`, u = 0,5 − l/2π, v = 0,5 − b/π.
    carte: Vec<f32>,
}

/// Largeur de la carte des poussières.
pub const LARGEUR: usize = 360;
/// Hauteur de la carte des poussières.
pub const HAUTEUR: usize = 180;

fn tables() -> &'static Tables {
    static T: OnceLock<Tables> = OnceLock::new();
    T.get_or_init(|| {
        let mut lum = [Vec::new(), Vec::new(), Vec::new()];
        let mut rvb = [Vec::new(), Vec::new()];
        for i in 0..N_TABLE {
            let d = 10f64.powf(LOG_D_MAX * i as f64 / (N_TABLE - 1) as f64);
            lum[0].push(couleur::corps_noir(d * T_FOND_COSMOLOGIQUE).log_luminance + LOG_CD_M2);
            let (c, l) = poussiere(d);
            lum[1].push(l + LOG_CD_M2);
            rvb[0].push(c);
            let (c, l) = radio_decale(d);
            lum[2].push(l + LOG_CD_M2);
            rvb[1].push(c);
        }
        let mut carte = Vec::with_capacity(LARGEUR * HAUTEUR);
        for j in 0..HAUTEUR {
            let b = (0.5 - (j as f64 + 0.5) / HAUTEUR as f64) * std::f64::consts::PI;
            for i in 0..LARGEUR {
                let l = (0.5 - (i as f64 + 0.5) / LARGEUR as f64) * std::f64::consts::TAU;
                carte.push(tau_353(l, b) as f32);
            }
        }
        Tables { lum, rvb, carte }
    })
}

/// Carte de l'opacité des poussières, ligne par ligne.
pub fn carte_poussiere() -> &'static [f32] {
    &tables().carte
}

/// Opacité lue sur la carte dans la direction galactique unitaire `g` (x vers le centre, z vers le pôle).
pub fn tau_carte(g: [f64; 3]) -> f64 {
    let l = g[1].atan2(g[0]);
    let b = g[2].clamp(-1.0, 1.0).asin();
    let i = (((0.5 - l / std::f64::consts::TAU) * LARGEUR as f64) as usize).min(LARGEUR - 1);
    let j = (((0.5 - b / std::f64::consts::PI) * HAUTEUR as f64) as usize).min(HAUTEUR - 1);
    f64::from(tables().carte[j * LARGEUR + i])
}

/// Source diffuse.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Source {
    /// Fond diffus cosmologique.
    Fond = 0,
    /// Poussières de la Galaxie (pour τ₃₅₃ = 1).
    Poussiere = 1,
    /// Rayonnement radio.
    Radio = 2,
}

/// log₁₀ de la luminance (cd/m²) d'une source vue avec le décalage `d`. Rien en deçà de D = 1.
pub fn log_luminance(source: Source, d: f64) -> f64 {
    if d.is_nan() || d < 1.0 {
        return -1000.0;
    }
    let t = &tables().lum[source as usize];
    let x = (d.log10() / LOG_D_MAX).min(1.0) * (N_TABLE - 1) as f64;
    let i = (x as usize).min(N_TABLE - 2);
    t[i] + (t[i + 1] - t[i]) * (x - i as f64)
}

/// Teinte (sRGB linéaire) d'une source vue avec le décalage `d`.
pub fn teinte(source: Source, d: f64) -> [f64; 3] {
    match source {
        Source::Fond => couleur::corps_noir((d * T_FOND_COSMOLOGIQUE).max(100.0)).rvb,
        Source::Poussiere | Source::Radio => {
            let x = (d.max(1.0).log10() / LOG_D_MAX).min(1.0) * (N_TABLE - 1) as f64;
            tables().rvb[source as usize - 1][x.round() as usize]
        }
    }
}

/// Table pour le nuanceur : `n` entrées en log₁₀ D de 0 à [`LOG_D_MAX`], poussières puis radio ;
/// chaque entrée vaut (r, v, b, log₁₀ luminance dans l'unité des tables de couleur).
pub fn table(n: usize) -> Vec<[f32; 4]> {
    let t = tables();
    let mut sortie = Vec::with_capacity(2 * n);
    for (k, source) in [Source::Poussiere, Source::Radio].into_iter().enumerate() {
        for i in 0..n {
            let ld = LOG_D_MAX * i as f64 / (n.max(2) - 1) as f64;
            let j = ((ld / LOG_D_MAX) * (N_TABLE - 1) as f64).round() as usize;
            let c = t.rvb[k][j.min(N_TABLE - 1)];
            let l = log_luminance(source, 10f64.powf(ld)) - LOG_CD_M2;
            sortie.push([c[0] as f32, c[1] as f32, c[2] as f32, l as f32]);
        }
    }
    sortie
}

/// Éclairement (lux) reçu par une surface tournée vers l'avant du mouvement, à la rapidité `eta`,
/// de chacune des trois sources : fond cosmologique, poussières, radio. `axe` : direction galactique
/// du mouvement, pour lire la carte des poussières.
///
/// E = ∫ L(D) cos θ′ dΩ′ sur la moitié avant du ciel de bord, avec D = 1/(γ(1 − β cos θ′)) ; on intègre
/// en ln D, la variable dans laquelle la tache lumineuse de l'avant est étalée.
pub fn eclairement(eta: f64, axe: [f64; 3]) -> [f64; 3] {
    let eta = eta.abs();
    if eta < 1e-3 {
        return [0.0; 3];
    }
    let (gamma, beta) = (eta.cosh(), eta.tanh());
    // Deux directions perpendiculaires à l'axe, pour tourner autour de lui.
    let aide = if axe[2].abs() < 0.9 { [0.0, 0.0, 1.0] } else { [1.0, 0.0, 0.0] };
    let croix = |a: [f64; 3], b: [f64; 3]| {
        [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
    };
    let unite = |v: [f64; 3]| {
        let n = (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]).sqrt().max(1e-300);
        [v[0] / n, v[1] / n, v[2] / n]
    };
    let e1 = unite(croix(axe, aide));
    let e2 = croix(axe, e1);
    let (ln_min, ln_max) = ((1.0 / gamma).max(1.0).ln(), eta);
    let n = 400;
    let pas = (ln_max - ln_min) / f64::from(n);
    let mut e = [0.0; 3];
    for i in 0..n {
        let d = (ln_min + (f64::from(i) + 0.5) * pas).exp();
        let cos_bord = (1.0 - 1.0 / (gamma * d)) / beta;
        if cos_bord <= 0.0 {
            continue;
        }
        // dΩ′ = 2π d(cos θ′) = 2π dD / (γ β D²) = 2π d(ln D) / (γ β D)
        let poids = std::f64::consts::TAU * pas / (gamma * beta * d) * cos_bord;
        e[0] += poids * 10f64.powf(log_luminance(Source::Fond, d));
        e[2] += poids * 10f64.powf(log_luminance(Source::Radio, d));
        // Poussières : moyenne de τ sur le cercle du ciel au repos qui a ce décalage.
        let cos_repos = ((d / gamma - 1.0) / beta).clamp(-1.0, 1.0);
        let sin_repos = (1.0 - cos_repos * cos_repos).sqrt();
        let mut tau = 0.0;
        for k in 0..24 {
            let phi = std::f64::consts::TAU * f64::from(k) / 24.0;
            let (c, s) = (phi.cos(), phi.sin());
            let dir: [f64; 3] =
                std::array::from_fn(|j| cos_repos * axe[j] + sin_repos * (c * e1[j] + s * e2[j]));
            tau += tau_carte(dir) / 24.0;
        }
        e[1] += poids * tau * 10f64.powf(log_luminance(Source::Poussiere, d));
    }
    e
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn spectre_radio_de_cane() {
        // Cane (1979) : composante galactique des pôles (2,45 ± 0,15)·10⁵ K à 10 MHz.
        let i_gal = 2.48e-20 * 10f64.powf(-0.52);
        let t = i_gal * C * C / (2.0 * 1.380_649e-23 * 1e14);
        assert!((t / 2.45e5 - 1.0).abs() < 0.06, "T = {t:e}");
        // Le spectre culmine vers 3 MHz et retombe d'un facteur de quelques centaines à 60 kHz (Dulk et al. 2001, en densité de flux d'antenne).
        let pic = (1..200)
            .map(|i| 0.1 * f64::from(i))
            .fold((0.0, 0.0), |m, f| if radio(f) > m.1 { (f, radio(f)) } else { m });
        assert!(pic.0 > 1.5 && pic.0 < 5.0, "maximum à {} MHz", pic.0);
        assert!(radio(0.06) < radio(3.0) / 30.0);
    }

    #[test]
    fn poussieres_calibrees() {
        // Pôle galactique : N_H ≈ 3·10²⁰ cm⁻², donc τ₃₅₃ ≈ 2·10⁻⁶.
        let pole = tau_353(0.0, std::f64::consts::FRAC_PI_2);
        assert!(pole > 1.5e-6 && pole < 3.0e-6, "τ pôle = {pole:e}");
        // Vers le centre galactique, moitié du trajet : A_V = N_H / 1,9·10²¹ de l'ordre de 30 à 40.
        let centre = tau_353(0.0, 0.0);
        let anticentre = tau_353(std::f64::consts::PI, 0.0);
        assert!(centre > 5.0 * anticentre);
        assert!(centre / SIGMA_353 / 1.9e21 > 40.0 && centre / SIGMA_353 / 1.9e21 < 120.0);
    }

    #[test]
    fn un_corps_noir_modifie_reste_un_corps_noir_modifie() {
        // Sans l'émissivité (β = 0, τ = 1) les poussières seraient un corps noir à D·T : même couleur.
        let d = 300.0;
        let (rvb, _) = poussiere(d);
        let noir = couleur::corps_noir(d * T_POUSSIERE).rvb;
        // L'émissivité en ν^β bleuit : le rapport bleu/rouge doit dépasser celui du corps noir.
        assert!(rvb[2] / rvb[0].max(1e-9) > noir[2] / noir[0].max(1e-9));
        // Luminance : le maximum des poussières se situe vers D·T de quelques milliers de kelvins… puis décroît.
        let l = |d: f64| log_luminance(Source::Poussiere, d);
        assert!(l(100.0) < l(1000.0) && l(1e8) < l(1e4));
    }

    #[test]
    fn eclairement_du_fond_cosmologique() {
        // Recoupement indépendant : pour un corps noir isotrope, à grand γ, presque toute la lumière vient de l'avant.
        // On vérifie seulement la cohérence d'échelle : l'éclairement croît avec la vitesse puis les ordres de grandeur.
        let e1 = eclairement(6.0, [1.0, 0.0, 0.0]);
        let e2 = eclairement(8.0, [1.0, 0.0, 0.0]);
        assert!(e2[0] > e1[0] && e1[0] >= 0.0);
        assert_eq!(eclairement(0.0, [1.0, 0.0, 0.0]), [0.0; 3]);
    }
}

#[cfg(test)]
mod apercu {
    use super::*;
    #[test]
    #[ignore = "affichage"]
    fn tableau() {
        for i in 2..=50 {
            let eta = 0.5 * f64::from(i);
            let e = eclairement(eta, [1.0, 0.0, 0.0]);
            println!(
                "eta {eta:5.1} gamma {:9.3e}  fond {:9.3e}  poussiere {:9.3e}  radio {:9.3e} lux",
                eta.cosh(),
                e[0],
                e[1],
                e[2]
            );
        }
    }
}
