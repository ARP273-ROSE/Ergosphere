//! Intégrateur de Dormand-Prince d'ordre 5(4), à pas adaptatif, sur un état de taille fixe.

/// Résultat d'un pas : état d'ordre 5 et erreur relative estimée (≤ 1 : pas accepté).
pub struct Pas<const N: usize> {
    /// État au bout du pas.
    pub y: [f64; N],
    /// Erreur rapportée à la tolérance.
    pub erreur: f64,
}

fn combine<const N: usize>(y: &[f64; N], h: f64, termes: &[(f64, &[f64; N])]) -> [f64; N] {
    let mut r = *y;
    for (c, k) in termes {
        for i in 0..N {
            r[i] += h * c * k[i];
        }
    }
    r
}

/// Un pas de Dormand-Prince de longueur `h` (qui peut être négative).
pub fn pas<const N: usize>(
    f: &impl Fn(&[f64; N]) -> [f64; N],
    y: &[f64; N],
    h: f64,
    rtol: f64,
    atol: f64,
) -> Pas<N> {
    let k1 = f(y);
    let k2 = f(&combine(y, h, &[(1.0 / 5.0, &k1)]));
    let k3 = f(&combine(y, h, &[(3.0 / 40.0, &k1), (9.0 / 40.0, &k2)]));
    let k4 = f(&combine(y, h, &[(44.0 / 45.0, &k1), (-56.0 / 15.0, &k2), (32.0 / 9.0, &k3)]));
    let k5 = f(&combine(
        y,
        h,
        &[(19372.0 / 6561.0, &k1), (-25360.0 / 2187.0, &k2), (64448.0 / 6561.0, &k3), (-212.0 / 729.0, &k4)],
    ));
    let k6 = f(&combine(
        y,
        h,
        &[
            (9017.0 / 3168.0, &k1),
            (-355.0 / 33.0, &k2),
            (46732.0 / 5247.0, &k3),
            (49.0 / 176.0, &k4),
            (-5103.0 / 18656.0, &k5),
        ],
    ));
    let y5 = combine(
        y,
        h,
        &[
            (35.0 / 384.0, &k1),
            (500.0 / 1113.0, &k3),
            (125.0 / 192.0, &k4),
            (-2187.0 / 6784.0, &k5),
            (11.0 / 84.0, &k6),
        ],
    );
    let k7 = f(&y5);
    // Écart entre les solutions d'ordre 5 et 4.
    let e = [71.0 / 57600.0, -71.0 / 16695.0, 71.0 / 1920.0, -17253.0 / 339_200.0, 22.0 / 525.0, -1.0 / 40.0];
    let mut erreur: f64 = 0.0;
    for i in 0..N {
        let d = h * (e[0] * k1[i] + e[1] * k3[i] + e[2] * k4[i] + e[3] * k5[i] + e[4] * k6[i] + e[5] * k7[i]);
        let echelle = atol + rtol * y[i].abs().max(y5[i].abs());
        erreur = erreur.max((d / echelle).abs());
    }
    if !erreur.is_finite() {
        erreur = f64::INFINITY;
    }
    Pas { y: y5, erreur }
}

/// Pas suivant proposé d'après l'erreur du pas courant.
pub fn pas_suivant(h: f64, erreur: f64) -> f64 {
    let facteur = if erreur > 0.0 { 0.9 * erreur.powf(-0.2) } else { 5.0 };
    h * facteur.clamp(0.2, 5.0)
}
