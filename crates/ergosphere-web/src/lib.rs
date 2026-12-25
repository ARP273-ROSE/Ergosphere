//! Le vol d'Ergosphère pour le navigateur.
//!
//! Même cœur de calcul que l'application, compilé en WebAssembly. Le module n'importe rien de la page
//! (ni fonction, ni mémoire) et n'échange avec elle que des nombres : la page appelle [`demarrer`], puis
//! [`avancer`] (ou [`sur_place`]) à chaque image, [`orbite`] et [`prevoir`] à la demande, et lit le résultat valeur par valeur avec [`valeur`]. Aucune adresse mémoire
//! ne traverse la frontière ; toute entrée non finie ou hors bornes est refusée ou bornée ici.
//!
//! Les 25 premières valeurs ont la disposition d'une image des films de la visite (voir l'outil
//! `ergosphere visite`), de sorte que la page affiche un vol piloté comme elle affiche un film.

// Seule entorse du dépôt : exporter une fonction sous son nom exige `#[unsafe(no_mangle)]`.
// Aucun bloc `unsafe`, aucun pointeur : l'attribut ne fait que fixer le nom du symbole.
#![allow(unsafe_code)]

use ergosphere_coeur::metrique::Kerr;
use ergosphere_coeur::vaisseau::{
    Commande, Etat, Issue, Prevision, Sort, constantes, horloge_lointaine, mesurer, prevoir as prevoir_coeur,
    sens_du_mouvement,
};
use std::sync::Mutex;

/// Numéro de la disposition des valeurs ; la page refuse un module qui n'annonce pas celui qu'elle attend.
pub const DISPOSITION: i32 = 3;
/// Nombre de valeurs lisibles par [`valeur`].
pub const NOMBRE_VALEURS: i32 = 45;
/// Plus grand nombre de points d'une trajectoire prévue.
const PREVISION_MAX: usize = 900;
/// Plus grande durée de bord avancée en un appel (unités de GM/c³).
const DUREE_MAX: f64 = 1.0e4;
/// Plus grande accélération propre acceptée (unités de c⁴/GM).
const ACCELERATION_MAX: f64 = 1.0e4;
/// Plus grand rayon de départ accepté (unités de GM/c²).
const RAYON_MAX: f64 = 1.0e6;

struct Vol {
    m: Kerr,
    surface: f64,
    etat: Etat,
    sort: Sort,
    /// Quadri-accélération des moteurs au dernier pas, a^μ.
    moteurs: [f64; 4],
    /// Kretschmann et plus grande composante de Ricci, calculés à la demande (coûteux) puis gardés.
    courbure: Option<(f64, f64)>,
    /// Poussée de sur-place et vitesse pour un observateur immobile, calculées à la demande puis gardées.
    mesures: Option<(f64, f64)>,
    /// Heure de l'horloge lointaine au départ.
    t0_loin: f64,
    /// Dernière trajectoire prévue ([`prevoir`]).
    prevision: Option<Prevision>,
}

static VOL: Mutex<Option<Vol>> = Mutex::new(None);

fn fini(v: &[f64]) -> bool {
    v.iter().all(|x| x.is_finite())
}

/// Commence un vol autour d'un astre de rotation `a` (0 ≤ a < 1) et de rayon de surface `surface`
/// (0 pour un trou noir), au point (`x`, `y`, `z`) avec la vitesse coordonnée (`vx`, `vy`, `vz`) = dx/dt.
/// Renvoie 1 si le vol est lancé, 0 si les valeurs sont refusées (non finies, hors bornes, vitesse qui
/// n'est pas de genre temps, départ sous la surface).
#[unsafe(no_mangle)]
pub extern "C" fn demarrer(a: f64, surface: f64, x: f64, y: f64, z: f64, vx: f64, vy: f64, vz: f64) -> i32 {
    if !fini(&[a, surface, x, y, z, vx, vy, vz])
        || !(0.0..=0.9999).contains(&a)
        || !(0.0..=RAYON_MAX).contains(&surface)
    {
        return 0;
    }
    let m = Kerr::new(a);
    let r = m.r(&[0.0, x, y, z]);
    if !r.is_finite() || r > RAYON_MAX || r <= surface.max(ergosphere_coeur::vaisseau::R_ARRET) {
        return 0;
    }
    let Some(etat) = Etat::depuis_vitesse(&m, [x, y, z], [vx, vy, vz]) else { return 0 };
    let Ok(mut vol) = VOL.lock() else { return 0 };
    let t0_loin = horloge_lointaine(&m, &etat).0;
    *vol = Some(Vol {
        m,
        surface,
        etat,
        sort: Sort::EnVol,
        moteurs: [0.0; 4],
        courbure: None,
        mesures: None,
        t0_loin,
        prevision: None,
    });
    1
}

/// Avance de `duree` (temps de bord, GM/c³) sous une poussée d'accélération propre `acceleration` (c⁴/GM)
/// dans la direction (`dx`, `dy`, `dz`) du repère de bord (droite, haut, avant). `assiste` non nul : le
/// vaisseau est ensuite réorienté face à l'astre. Renvoie 0 en vol, 1 à la surface, 2 à la singularité,
/// −1 si aucun vol n'est lancé.
#[unsafe(no_mangle)]
pub extern "C" fn avancer(duree: f64, acceleration: f64, dx: f64, dy: f64, dz: f64, assiste: i32) -> i32 {
    let Ok(mut garde) = VOL.lock() else { return -1 };
    let Some(vol) = garde.as_mut() else { return -1 };
    let n = (dx * dx + dy * dy + dz * dz).sqrt();
    let commande = if fini(&[acceleration, dx, dy, dz]) && n > 1e-6 && acceleration > 0.0 {
        Commande { acceleration: acceleration.min(ACCELERATION_MAX), direction: [dx / n, dy / n, dz / n] }
    } else {
        Commande::COUPEE
    };
    if vol.sort == Sort::EnVol && duree.is_finite() && duree > 0.0 {
        vol.sort = vol.etat.avancer(&vol.m, &commande, duree.min(DUREE_MAX), vol.surface);
        if assiste != 0 && vol.sort == Sort::EnVol {
            vol.etat.viser_centre(&vol.m);
        }
        vol.courbure = None;
        vol.mesures = None;
    }
    vol.moteurs = [0.0; 4];
    if vol.sort == Sort::EnVol {
        for (i, d) in commande.direction.iter().enumerate() {
            for (k, mk) in vol.moteurs.iter_mut().enumerate() {
                *mk += commande.acceleration * d * vol.etat.e[i][k];
            }
        }
    }
    match vol.sort {
        Sort::EnVol => 0,
        Sort::Surface => 1,
        Sort::Singularite => 2,
    }
}

/// Met le vaisseau sur l'orbite circulaire qui passe par sa position (impulsion idéale, rapidité comptée).
/// Renvoie 1 si c'est fait, 0 si aucune orbite circulaire n'y existe (sous l'orbite de la lumière, hors du plan
/// équatorial d'un astre en rotation), −1 si aucun vol n'est en cours.
#[unsafe(no_mangle)]
pub extern "C" fn orbite() -> i32 {
    let Ok(mut garde) = VOL.lock() else { return -1 };
    let Some(vol) = garde.as_mut() else { return -1 };
    if vol.sort != Sort::EnVol {
        return 0;
    }
    let Some(cible) = vol.etat.u_orbite(&vol.m) else { return 0 };
    vol.etat.rejoindre(&vol.m, &cible);
    vol.etat.viser_centre(&vol.m);
    vol.moteurs = [0.0; 4];
    vol.courbure = None;
    vol.mesures = None;
    1
}

/// Reste immobile pendant `duree` (temps de bord, GM/c³) : moteurs réglés pour compenser exactement la gravitation.
/// Renvoie 0 si c'est fait, 3 là où nul ne peut rester immobile (sous l'horizon, dans l'ergosphère), la sorte du
/// vol s'il est terminé (1, 2), −1 si aucun vol n'est en cours.
#[unsafe(no_mangle)]
pub extern "C" fn sur_place(duree: f64) -> i32 {
    let Ok(mut garde) = VOL.lock() else { return -1 };
    let Some(vol) = garde.as_mut() else { return -1 };
    match vol.sort {
        Sort::EnVol => {}
        Sort::Surface => return 1,
        Sort::Singularite => return 2,
    }
    let d = if duree.is_finite() { duree.clamp(0.0, DUREE_MAX) } else { 0.0 };
    let Some(acc) = vol.etat.tenir_sur_place(&vol.m, d) else { return 3 };
    vol.etat.viser_centre(&vol.m);
    vol.moteurs = acc;
    vol.courbure = None;
    vol.mesures = None;
    0
}

/// Calcule la trajectoire que suivra le vaisseau moteurs coupés, en au plus `n` points (bornés à 900), et la garde
/// pour [`prevu`]. Renvoie le nombre de points, 0 si le vol est terminé, −1 si aucun vol n'est en cours.
#[unsafe(no_mangle)]
pub extern "C" fn prevoir(n: i32) -> i32 {
    let Ok(mut garde) = VOL.lock() else { return -1 };
    let Some(vol) = garde.as_mut() else { return -1 };
    if vol.sort != Sort::EnVol {
        vol.prevision = None;
        return 0;
    }
    let p = prevoir_coeur(&vol.m, &vol.etat, vol.surface, (n.max(2) as usize).min(PREVISION_MAX));
    let k = p.points.len() as i32;
    vol.prevision = Some(p);
    k
}

/// Lit la trajectoire prévue : 0 issue (0 orbite liée, 1 surface, 2 horizon, 3 fuite, 4 indécise), 1 plus petit
/// rayon, 2 plus grand rayon, 3 temps de bord couvert, puis x, y, z de chaque point à partir de 4. NaN hors bornes.
#[unsafe(no_mangle)]
pub extern "C" fn prevu(i: i32) -> f64 {
    let Ok(garde) = VOL.lock() else { return f64::NAN };
    let Some(p) = garde.as_ref().and_then(|v| v.prevision.as_ref()) else { return f64::NAN };
    match i {
        0 => match p.issue {
            Issue::Orbite => 0.0,
            Issue::Surface => 1.0,
            Issue::Horizon => 2.0,
            Issue::Evasion => 3.0,
            Issue::Indecise => 4.0,
        },
        1 => p.r_min,
        2 => p.r_max,
        3 => p.duree,
        _ if i >= 4 => p.points.get(((i - 4) / 3) as usize).map_or(f64::NAN, |q| q[((i - 4) % 3) as usize]),
        _ => f64::NAN,
    }
}

/// Valeur numéro `i` de l'état courant, ou NaN (pas de vol, numéro hors bornes, grandeur sans objet).
///
/// 0–2 position ; 3–18 covecteurs u, droite, haut, avant ; 19–22 −Γ^μ_αβ u^α u^β ; 23 invariant de
/// Kretschmann ; 24 plus grande composante de Ricci ; 25 r ; 26 temps de bord ; 27 temps coordonnée ;
/// 28–31 quadri-accélération des moteurs ; 32 poussée de sur-place ; 33 vitesse pour un observateur
/// immobile ; 34 dr/dτ ; 35 rapidité dépensée ; 36 sort (0 en vol, 1 surface, 2 singularité) ; 37 horizon ;
/// 38 temps écoulé sur l'horloge lointaine depuis le départ (infini sous l'horizon) ; 39 dτ/dt, temps de bord par
/// seconde lointaine ; 40–42 sens du mouvement dans le repère de bord (droite, haut, avant ; nul immobile) ;
/// 43 moment cinétique L_z ; 44 constante de Carter Q.
#[unsafe(no_mangle)]
pub extern "C" fn valeur(i: i32) -> f64 {
    let Ok(mut garde) = VOL.lock() else { return f64::NAN };
    let Some(vol) = garde.as_mut() else { return f64::NAN };
    let (m, e) = (&vol.m, &vol.etat);
    let x = e.x;
    match i {
        0..=2 => x[1 + i as usize],
        3..=18 => {
            let k = (i - 3) as usize;
            let v = if k < 4 { &e.u } else { &e.e[k / 4 - 1] };
            m.abaisse(&x, v)[k % 4]
        }
        19..=22 => -m.christoffel(&x, &e.u, &e.u)[(i - 19) as usize],
        23 | 24 => {
            let c = *vol.courbure.get_or_insert_with(|| (m.kretschmann(&x), m.ricci_max(&x)));
            if i == 23 { c.0 } else { c.1 }
        }
        25 => m.r(&x),
        26 => e.tau,
        27 => x[0],
        28..=31 => vol.moteurs[(i - 28) as usize],
        32 | 33 => {
            let c = *vol.mesures.get_or_insert_with(|| {
                let mes = mesurer(m, e);
                (mes.poussee_surplace.unwrap_or(f64::NAN), mes.v_statique.unwrap_or(f64::NAN))
            });
            if i == 32 { c.0 } else { c.1 }
        }
        34 => {
            let g = m.grad_r(&x);
            g[0] * e.u[1] + g[1] * e.u[2] + g[2] * e.u[3]
        }
        35 => e.rapidite,
        36 => match vol.sort {
            Sort::EnVol => 0.0,
            Sort::Surface => 1.0,
            Sort::Singularite => 2.0,
        },
        37 => m.horizon(),
        38 | 39 => {
            if m.r(&x) <= m.horizon() {
                return if i == 38 { f64::INFINITY } else { 0.0 };
            }
            let (t, taux) = horloge_lointaine(m, e);
            if i == 38 { t - vol.t0_loin } else { taux }
        }
        40..=42 => sens_du_mouvement(m, e).map_or(0.0, |d| d[(i - 40) as usize]),
        43 => constantes(m, e).1,
        44 => constantes(m, e).2,
        _ => f64::NAN,
    }
}

/// Numéro de la disposition des valeurs ([`DISPOSITION`]).
#[unsafe(no_mangle)]
pub extern "C" fn disposition() -> i32 {
    DISPOSITION
}

/// Nombre de valeurs lisibles ([`NOMBRE_VALEURS`]).
#[unsafe(no_mangle)]
pub extern "C" fn nombre_valeurs() -> i32 {
    NOMBRE_VALEURS
}

/// Termine le vol en cours : [`valeur`] renvoie ensuite NaN.
#[unsafe(no_mangle)]
pub extern "C" fn arreter() {
    if let Ok(mut vol) = VOL.lock() {
        *vol = None;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    // Les essais partagent l'état du module : un seul essai à la fois.
    static SERIE: Mutex<()> = Mutex::new(());

    fn depart_orbite(r: f64) -> i32 {
        let om = Kerr::new(0.0).omega_kepler(r);
        demarrer(0.0, 0.0, r, 0.0, 0.0, 0.0, om * r, 0.0)
    }

    #[test]
    fn orbite_circulaire_libre_conserve_le_rayon_et_reste_unitaire() {
        let _g = SERIE.lock();
        assert_eq!(depart_orbite(8.0), 1);
        for _ in 0..400 {
            assert_eq!(avancer(1.0, 0.0, 0.0, 0.0, 1.0, 1), 0);
        }
        assert!((valeur(25) - 8.0).abs() < 1e-6, "r = {}", valeur(25));
        // énergie E = −u_t = (1 − 2/r)/√(1 − 3/r)
        assert!((-valeur(3) - 0.75 / (1.0_f64 - 3.0 / 8.0).sqrt()).abs() < 1e-9);
        // −Γuu radial = −u^t² Ω² r… au point courant, de norme 0,025 dans le plan de l'orbite
        let (cx, cy) = (valeur(20), valeur(21));
        assert!(((cx * cx + cy * cy).sqrt() - 0.025).abs() < 1e-7);
        assert!((valeur(23) - 48.0 / 8.0_f64.powi(6)).abs() < 1e-9);
        assert!(valeur(24).abs() < 1e-9);
        assert!((valeur(26) - 400.0).abs() < 1e-9);
        arreter();
    }

    #[test]
    fn pousser_vers_l_astre_rapproche_et_la_poussee_se_lit() {
        let _g = SERIE.lock();
        assert_eq!(depart_orbite(12.0), 1);
        for _ in 0..40 {
            avancer(1.0, 0.01, 0.0, 0.0, 1.0, 1);
        }
        assert!(valeur(25) < 11.9, "r = {}", valeur(25));
        assert!(valeur(34) < 0.0);
        let a: f64 = (28..32).map(|i| valeur(i).powi(2)).sum();
        assert!(a > 0.0);
        assert!((valeur(35) - 0.4).abs() < 1e-9);
        avancer(1.0, 0.0, 0.0, 0.0, 1.0, 1);
        assert!((28..32).all(|i| valeur(i) == 0.0));
        arreter();
    }

    #[test]
    fn la_chute_finit_a_la_singularite_ou_a_la_surface() {
        let _g = SERIE.lock();
        assert_eq!(demarrer(0.0, 0.0, 6.0, 0.0, 0.0, 0.0, 0.0, 0.0), 1);
        let mut sort = 0;
        for _ in 0..200 {
            sort = avancer(1.0, 0.0, 0.0, 0.0, 1.0, 1);
            if sort != 0 {
                break;
            }
        }
        assert_eq!(sort, 2);
        assert_eq!(avancer(1.0, 1.0, 0.0, 0.0, 1.0, 1), 2);
        assert_eq!(demarrer(0.0, 4.0, 6.0, 0.0, 0.0, 0.0, 0.0, 0.0), 1);
        for _ in 0..200 {
            sort = avancer(1.0, 0.0, 0.0, 0.0, 1.0, 1);
            if sort != 0 {
                break;
            }
        }
        assert_eq!(sort, 1);
        arreter();
    }

    #[test]
    fn se_mettre_en_orbite_et_rester_sur_place() {
        let _g = SERIE.lock();
        arreter();
        assert_eq!(orbite(), -1);
        assert_eq!(sur_place(1.0), -1);
        // immobile à r = 10, puis en orbite : le rayon ne bouge plus moteurs coupés
        assert_eq!(demarrer(0.0, 0.0, 10.0, 0.0, 0.0, 0.0, 0.0, 0.0), 1);
        assert_eq!(orbite(), 1);
        assert!(valeur(35) > 0.3);
        for _ in 0..100 {
            avancer(1.0, 0.0, 0.0, 0.0, 1.0, 1);
        }
        assert!((valeur(25) - 10.0).abs() < 1e-6);
        // horloges : le temps lointain avance plus vite que le temps de bord, rythme √(1 − 3/r) en orbite
        assert!((valeur(39) - (1.0_f64 - 0.3).sqrt()).abs() < 1e-6);
        assert!(valeur(38) > valeur(26));
        // sur place : position figée, moteurs = Γuu, total nul dans l'équation géodésique
        let (x, y) = (valeur(0), valeur(1));
        assert_eq!(sur_place(10.0), 0);
        assert_eq!(sur_place(10.0), 0);
        assert_eq!((valeur(0), valeur(1)), (x, y));
        for k in 0..4 {
            assert!((valeur(28 + k) + valeur(19 + k)).abs() < 1e-12);
        }
        assert!((valeur(39) - 0.8_f64.sqrt()).abs() < 1e-6);
        // sous l'horizon : impossible, et l'horloge lointaine n'a plus d'heure
        assert_eq!(demarrer(0.0, 0.0, 1.5, 0.0, 0.0, -0.5, 0.0, 0.0), 1);
        assert_eq!(sur_place(1.0), 3);
        assert_eq!(orbite(), 0);
        assert!(valeur(38).is_infinite() && valeur(39) == 0.0);
        arreter();
    }

    #[test]
    fn trajectoire_prevue_sens_du_mouvement_et_constantes() {
        let _g = SERIE.lock();
        arreter();
        assert_eq!(prevoir(100), -1);
        assert!(prevu(0).is_nan());
        assert_eq!(depart_orbite(10.0), 1);
        assert!(prevu(0).is_nan());
        let n = prevoir(1_000_000);
        assert!(n > 100 && n <= 900);
        assert_eq!(prevu(0), 0.0);
        assert!((prevu(1) - 10.0).abs() < 1e-6 && (prevu(2) - 10.0).abs() < 1e-6 && prevu(3) > 100.0);
        // premier point : la position actuelle ; hors bornes : NaN ; le vol lui-même n'a pas bougé
        assert_eq!((prevu(4), prevu(5), prevu(6)), (valeur(0), valeur(1), valeur(2)));
        assert!(prevu(4 + 3 * n).is_nan() && prevu(-1).is_nan() && prevu(i32::MAX).is_nan());
        assert_eq!(valeur(26), 0.0);
        // constantes : L_z² = r²/(r − 3), Q = 0 ; sens du mouvement unitaire, sur le côté
        assert!((valeur(43).powi(2) - 100.0 / 7.0).abs() < 1e-9 && valeur(44).abs() < 1e-12);
        let d = [valeur(40), valeur(41), valeur(42)];
        assert!((d[0] * d[0] + d[1] * d[1] + d[2] * d[2] - 1.0).abs() < 1e-12 && d[0].abs() > 0.99);
        // pousser dans le sens du mouvement fait monter l'énergie, et la prévision s'élargit
        let e0 = -valeur(3);
        for _ in 0..20 {
            avancer(1.0, 2e-3, valeur(40), valeur(41), valeur(42), 1);
        }
        assert!(-valeur(3) > e0 + 1e-3);
        assert!(prevoir(900) > 0 && prevu(2) > 11.0);
        // immobile : pas de sens du mouvement, et la prévision annonce la chute
        assert_eq!(demarrer(0.0, 0.0, 10.0, 0.0, 0.0, 0.0, 0.0, 0.0), 1);
        assert_eq!((valeur(40), valeur(41), valeur(42)), (0.0, 0.0, 0.0));
        assert!(prevoir(900) > 0);
        assert_eq!(prevu(0), 2.0);
        assert_eq!(prevoir(-5), 2);
        arreter();
        assert!(prevu(0).is_nan());
    }

    #[test]
    fn les_entrees_absurdes_sont_refusees() {
        let _g = SERIE.lock();
        arreter();
        assert!(valeur(0).is_nan());
        assert_eq!(avancer(1.0, 0.0, 0.0, 0.0, 1.0, 1), -1);
        assert_eq!(demarrer(f64::NAN, 0.0, 8.0, 0.0, 0.0, 0.0, 0.0, 0.0), 0);
        assert_eq!(demarrer(1.5, 0.0, 8.0, 0.0, 0.0, 0.0, 0.0, 0.0), 0);
        assert_eq!(demarrer(0.0, 0.0, f64::INFINITY, 0.0, 0.0, 0.0, 0.0, 0.0), 0);
        assert_eq!(demarrer(0.0, 0.0, 8.0, 0.0, 0.0, 0.0, 2.0, 0.0), 0, "plus vite que la lumière");
        assert_eq!(demarrer(0.0, 10.0, 8.0, 0.0, 0.0, 0.0, 0.0, 0.0), 0, "sous la surface");
        assert_eq!(demarrer(0.0, 0.0, 8.0, 0.0, 0.0, 0.0, 0.0, 0.0), 1);
        assert_eq!(avancer(f64::NAN, f64::NAN, f64::NAN, 0.0, 0.0, 1), 0);
        assert_eq!(avancer(-5.0, 1.0e300, 0.0, 0.0, 1.0, 1), 0);
        assert!((valeur(25) - 8.0).abs() < 1e-12);
        assert!(valeur(-1).is_nan() && valeur(NOMBRE_VALEURS).is_nan());
        assert!((0..NOMBRE_VALEURS).all(|i| valeur(i).is_finite()));
        assert_eq!(sur_place(f64::NAN), 0);
        assert!((valeur(25) - 8.0).abs() < 1e-12);
        assert_eq!((disposition(), nombre_valeurs()), (DISPOSITION, NOMBRE_VALEURS));
        arreter();
    }
}
