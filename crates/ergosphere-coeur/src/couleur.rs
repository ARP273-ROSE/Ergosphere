//! Couleur d'un corps noir, pour rendre les décalages Doppler et gravitationnel.
//!
//! Un corps noir de température T vu avec un décalage g = ν_reçue/ν_émise est exactement un
//! corps noir de température g·T (I_ν/ν³ est invariant). Il suffit donc d'une table
//! température → (couleur, luminance visible) : elle traite d'un coup le changement de teinte,
//! l'éclat, et le passage de l'infrarouge ou de l'ultraviolet dans le visible.

/// Deuxième constante de rayonnement hc/k (m·K), CODATA 2022.
const C2: f64 = 1.438_776_877e-2;

fn lobe(l: f64, mu: f64, s1: f64, s2: f64) -> f64 {
    let t = (l - mu) / if l < mu { s1 } else { s2 };
    (-0.5 * t * t).exp()
}

/// Fonctions colorimétriques CIE 1931 (ajustement de Wyman, Sloan et Shirley 2013), λ en nm.
pub fn cie_xyz(l: f64) -> [f64; 3] {
    [
        1.056 * lobe(l, 599.8, 37.9, 31.0) + 0.362 * lobe(l, 442.0, 16.0, 26.7)
            - 0.065 * lobe(l, 501.1, 20.4, 26.2),
        0.821 * lobe(l, 568.8, 46.9, 40.5) + 0.286 * lobe(l, 530.9, 16.3, 31.1),
        1.217 * lobe(l, 437.0, 11.8, 36.0) + 0.681 * lobe(l, 459.0, 26.0, 13.8),
    ]
}

/// Couleur d'un corps noir.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CorpsNoir {
    /// Teinte en sRGB linéaire, plus grande composante ramenée à 1.
    pub rvb: [f64; 3],
    /// Logarithme décimal de la luminance visible (unité arbitraire mais commune à toutes les températures).
    pub log_luminance: f64,
}

/// Couleur et luminance visible d'un corps noir de température `t` kelvins.
pub fn corps_noir(t: f64) -> CorpsNoir {
    // Intégration de 360 à 830 nm. Pour éviter le dépassement aux basses températures, on
    // factorise l'exponentielle dominante exp(−C2/(λmax·T)).
    let l_ref = 830e-9;
    let exposant_ref = C2 / (l_ref * t);
    let mut xyz = [0.0; 3];
    let n = 470;
    for i in 0..n {
        let nm = 360.5 + f64::from(i);
        let l = nm * 1e-9;
        let x = C2 / (l * t);
        // B_λ ∝ λ⁻⁵ / (e^x − 1) = λ⁻⁵ e^{−x} / (1 − e^{−x})
        let b = (nm * 1e-3).powi(-5) * (-(x - exposant_ref)).exp() / (1.0 - (-x).exp());
        let c = cie_xyz(nm);
        for k in 0..3 {
            xyz[k] += b * c[k];
        }
    }
    let m = [[3.2406, -1.5372, -0.4986], [-0.9689, 1.8758, 0.0415], [0.0557, -0.2040, 1.0570]];
    let mut rvb = [0.0; 3];
    for i in 0..3 {
        rvb[i] = (m[i][0] * xyz[0] + m[i][1] * xyz[1] + m[i][2] * xyz[2]).max(0.0);
    }
    let max = rvb[0].max(rvb[1]).max(rvb[2]).max(1e-300);
    CorpsNoir {
        rvb: [rvb[0] / max, rvb[1] / max, rvb[2] / max],
        log_luminance: xyz[1].max(1e-300).log10() - exposant_ref * std::f64::consts::LOG10_E,
    }
}

/// Passage de l'unité de luminance des tables aux candelas par mètre carré (en log₁₀) :
/// 683 lm/W × 2hc² × (1 µm)⁻⁵ × pas de 1 nm.
pub const LOG_CD_M2: f64 = 7.910_346;

/// sRGB linéaire (plus grande composante ramenée à 1) d'un triplet CIE XYZ.
pub fn rvb_de_xyz(xyz: [f64; 3]) -> [f64; 3] {
    let m = [[3.2406, -1.5372, -0.4986], [-0.9689, 1.8758, 0.0415], [0.0557, -0.2040, 1.0570]];
    let mut rvb = [0.0; 3];
    for i in 0..3 {
        rvb[i] = (m[i][0] * xyz[0] + m[i][1] * xyz[1] + m[i][2] * xyz[2]).max(0.0);
    }
    let max = rvb[0].max(rvb[1]).max(rvb[2]).max(1e-300);
    [rvb[0] / max, rvb[1] / max, rvb[2] / max]
}

/// Bornes de la table : log₁₀ de la température.
pub const LOG_T_MIN: f64 = 2.0;
/// Borne haute de la table.
pub const LOG_T_MAX: f64 = 8.0;

/// Table de `n` entrées régulièrement espacées en log₁₀ T entre [`LOG_T_MIN`] et [`LOG_T_MAX`] :
/// (r, v, b, log₁₀ luminance) par entrée, prête à devenir une texture.
pub fn table(n: usize) -> Vec<[f32; 4]> {
    (0..n)
        .map(|i| {
            let lt = LOG_T_MIN + (LOG_T_MAX - LOG_T_MIN) * i as f64 / (n.max(2) - 1) as f64;
            let c = corps_noir(10f64.powf(lt));
            [c.rvb[0] as f32, c.rvb[1] as f32, c.rvb[2] as f32, c.log_luminance as f32]
        })
        .collect()
}

/// Bornes de la table inverse : indice de couleur q = (R − B)/(R + B).
pub const Q_MIN: f64 = -0.3;
/// Borne haute de la table inverse.
pub const Q_MAX: f64 = 1.0;

/// Table inverse : pour `n` valeurs de q = (R − B)/(R + B) régulièrement espacées entre
/// [`Q_MIN`] et [`Q_MAX`], log₁₀ de la température du corps noir qui a cette couleur.
/// Sert à attribuer une température à chaque point d'une image du ciel avant de la décaler.
pub fn table_inverse(n: usize) -> Vec<f32> {
    let q = |lt: f64| {
        let c = corps_noir(10f64.powf(lt));
        (c.rvb[0] - c.rvb[2]) / (c.rvb[0] + c.rvb[2])
    };
    (0..n)
        .map(|i| {
            let cible = Q_MIN + (Q_MAX - Q_MIN) * i as f64 / (n.max(2) - 1) as f64;
            // q décroît quand T croît : dichotomie entre 800 K et 40 000 K.
            let (mut froid, mut chaud) = (2.9f64, 4.6f64);
            for _ in 0..40 {
                let milieu = 0.5 * (froid + chaud);
                if q(milieu) > cible { froid = milieu } else { chaud = milieu }
            }
            (0.5 * (froid + chaud)) as f32
        })
        .collect()
}
