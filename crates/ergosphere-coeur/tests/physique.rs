//! Contrôles de physique : chaque test compare le cœur à un résultat exact connu.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic, missing_docs)]

use ergosphere_coeur::metrique::Kerr;
use ergosphere_coeur::rayon_lumiere::{self, Origine};
use ergosphere_coeur::restreinte::{self, Profil};
use ergosphere_coeur::unites::{ANNEE, ANNEE_LUMIERE, C, Echelle, G0};
use ergosphere_coeur::vaisseau::{Commande, Etat, Sort, horloge_lointaine, mesurer, u_statique};
use ergosphere_coeur::{couleur, energie};
use std::f64::consts::PI;

fn proche(a: f64, b: f64, tol: f64) {
    assert!((a - b).abs() <= tol * b.abs().max(1e-300), "{a} ≠ {b} (tolérance relative {tol})");
}

#[test]
fn metrique_et_inverse() {
    let m = Kerr::new(0.7);
    let x = [0.0, 3.0, -2.0, 1.5];
    let (g, gi) = (m.g(&x), m.g_inv(&x));
    for i in 0..4 {
        for j in 0..4 {
            let s: f64 = (0..4).map(|k| g[i][k] * gi[k][j]).sum();
            assert!((s - f64::from(u8::from(i == j))).abs() < 1e-13);
        }
    }
}

#[test]
fn kretschmann_schwarzschild_et_kerr() {
    // Schwarzschild : 48 M²/r⁶.
    let m = Kerr::new(0.0);
    let x = [0.0, 2.0, 1.0, 2.0];
    proche(m.kretschmann(&x), 48.0 / 3f64.powi(6), 1e-10);
    // Kerr : 48 (r² − a²c²)[(r² + a²c²)² − 16 a² r² c²] / (r² + a²c²)⁶, c = cos θ = z/r.
    let m = Kerr::new(0.9);
    let x = [0.0, 1.7, -0.6, 1.1];
    let r = m.r(&x);
    let c = x[3] / r;
    let (a2c2, r2) = (0.81 * c * c, r * r);
    let attendu = 48.0 * (r2 - a2c2) * ((r2 + a2c2).powi(2) - 16.0 * r2 * a2c2) / (r2 + a2c2).powi(6);
    proche(m.kretschmann(&x), attendu, 1e-9);
}

#[test]
fn orbite_circulaire_schwarzschild() {
    let m = Kerr::new(0.0);
    let r = 10.0;
    let mut e = Etat::orbite_circulaire(&m, r).unwrap();
    let periode_propre = 2.0 * PI * r.powf(1.5) * (1.0 - 3.0 / r).sqrt();
    assert_eq!(e.avancer(&m, &Commande::COUPEE, periode_propre, 0.0), Sort::EnVol);
    // Revenu au point de départ, après une période de temps coordonnée 2π r^{3/2}.
    assert!((e.x[1] - r).abs() < 1e-6 && e.x[2].abs() < 1e-6, "{:?}", e.x);
    proche(e.x[0], 2.0 * PI * r.powf(1.5), 1e-8);
    let mes = mesurer(&m, &e);
    proche(mes.energie, (1.0 - 2.0 / r) / (1.0 - 3.0 / r).sqrt(), 1e-9);
    proche(mes.moment, r / (1.0 - 3.0 / r).sqrt() * (1.0 / r).sqrt(), 1e-9);
    proche(mes.taux_bord_sur_loin, (1.0 - 3.0 / r).sqrt(), 1e-9);
}

#[test]
fn precession_geodetique() {
    // Un gyroscope en orbite circulaire tourne de 2π(1 − √(1 − 3M/r)) par orbite (de Sitter).
    let m = Kerr::new(0.0);
    let r = 8.0;
    let mut e = Etat::orbite_circulaire(&m, r).unwrap();
    let avant0 = e.e[2];
    e.avancer(&m, &Commande::COUPEE, 2.0 * PI * r.powf(1.5) * (1.0 - 3.0 / r).sqrt(), 0.0);
    // De retour au même point, à la même vitesse : on compare les axes dans le même repère local.
    let cosinus = m.produit(&e.x, &e.e[2], &avant0);
    let attendu = (2.0 * PI * (1.0 - 3.0 / r).sqrt()).cos();
    assert!((cosinus - attendu).abs() < 1e-6, "{cosinus} ≠ {attendu}");
}

#[test]
fn constantes_du_mouvement_kerr() {
    let m = Kerr::new(0.9);
    let mut e = Etat::depuis_vitesse(&m, [10.0, 0.0, 3.0], [0.0, 0.3, 0.05]).unwrap();
    let m0 = mesurer(&m, &e);
    assert_eq!(e.avancer(&m, &Commande::COUPEE, 2000.0, 0.0), Sort::EnVol);
    let m1 = mesurer(&m, &e);
    proche(m1.energie, m0.energie, 1e-7);
    proche(m1.moment, m0.moment, 1e-7);
    proche(-m.produit(&e.x, &e.u, &e.u), 1.0, 1e-12);
    // Repère resté orthonormé.
    for i in 0..3 {
        for j in 0..3 {
            let p = m.produit(&e.x, &e.e[i], &e.e[j]);
            assert!((p - f64::from(u8::from(i == j))).abs() < 1e-10);
        }
    }
}

#[test]
fn chute_radiale_temps_propre() {
    // Pluie : de r0 à r, τ = (2/3)(r0^{3/2} − r^{3/2})/√2. On traverse l'horizon sans encombre.
    let m = Kerr::new(0.0);
    let mut e = Etat::pluie(&m, [10.0, 0.0, 0.0]).unwrap();
    proche(mesurer(&m, &e).energie, 1.0, 1e-12);
    let tau = (2.0 / 3.0) * (10f64.powf(1.5) - 1.0) / 2f64.sqrt();
    assert_eq!(e.avancer(&m, &Commande::COUPEE, tau, 0.0), Sort::EnVol);
    proche(m.r(&e.x), 1.0, 1e-7);
    let mes = mesurer(&m, &e);
    assert!(mes.sous_horizon);
    assert!(mes.v_statique.is_none());
    // La chute se termine à la singularité.
    assert_eq!(e.avancer(&m, &Commande::COUPEE, 10.0, 0.0), Sort::Singularite);
    proche(e.tau, (2.0 / 3.0) * 10f64.powf(1.5) / 2f64.sqrt(), 1e-3);
}

#[test]
fn sur_place_sous_poussee() {
    // Pousser vers le haut de M/(r²√(1 − 2M/r)) maintient immobile.
    let m = Kerr::new(0.0);
    let r: f64 = 4.0;
    let mut e = Etat::statique(&m, [r, 0.0, 0.0]).unwrap();
    let mes = mesurer(&m, &e);
    let attendu = 1.0 / (r * r * (1.0 - 2.0 / r).sqrt());
    proche(mes.poussee_surplace.unwrap(), attendu, 1e-12);
    proche(mes.v_liberation.unwrap(), (2.0 / r).sqrt(), 1e-12);
    // L'avant pointe vers l'astre : on pousse vers l'arrière.
    let c = Commande { acceleration: attendu, direction: [0.0, 0.0, -1.0] };
    e.avancer(&m, &c, 50.0, 0.0);
    proche(m.r(&e.x), r, 1e-8);
    proche(e.rapidite, 50.0 * attendu, 1e-12);
    // L'horloge de bord retarde de √(1 − 2M/r).
    proche(mesurer(&m, &e).taux_bord_sur_loin, (1.0 - 2.0 / r).sqrt(), 1e-8);
    // Rapidité d'évasion : celle de la vitesse de libération.
    proche(mes.rapidite_evasion, (2.0 / r).sqrt().atanh(), 1e-7);
}

#[test]
fn marees_schwarzschild() {
    // Immobile : étirement radial 2M/r³, compression transverse M/r³.
    let m = Kerr::new(0.0);
    let r: f64 = 6.0;
    let e = Etat::statique(&m, [r, 0.0, 0.0]).unwrap();
    let mes = mesurer(&m, &e);
    proche(mes.marees_propres[0], 2.0 / r.powi(3), 1e-10);
    proche(mes.marees_propres[1], -1.0 / r.powi(3), 1e-10);
    proche(mes.marees_propres[2], -1.0 / r.powi(3), 1e-10);
    // L'axe « avant » est radial.
    proche(mes.marees[2][2], 2.0 / r.powi(3), 1e-10);
    // En chute radiale, mêmes valeurs (invariance sous poussée radiale), jusque sous l'horizon.
    let e = Etat::pluie(&m, [1.5, 0.0, 0.0]).unwrap();
    let mes = mesurer(&m, &e);
    proche(mes.marees_propres[0], 2.0 / 1.5f64.powi(3), 1e-9);
    proche(mes.marees_propres[2], -1.0 / 1.5f64.powi(3), 1e-9);
}

#[test]
fn horloge_lointaine_vue() {
    // Immobile en r, on voit l'horloge lointaine battre 1/√(1 − 2M/r) fois plus vite.
    let m = Kerr::new(0.0);
    let e = Etat::statique(&m, [3.0, 0.0, 0.0]).unwrap();
    proche(mesurer(&m, &e).taux_loin_vu, 1.0 / (1.0f64 - 2.0 / 3.0).sqrt(), 1e-12);
    // En chute libre depuis l'infini, à la traversée de l'horizon, on la voit battre à ½ : pas de
    // « fin des temps » visible. Formule : 1/(1 + √(2M/r)).
    let e = Etat::pluie(&m, [2.0, 0.0, 0.0]).unwrap();
    proche(mesurer(&m, &e).taux_loin_vu, 0.5, 1e-12);
}

#[test]
fn photons_hamilton_contre_christoffel() {
    // Les formules écrites à la main (celles du nuanceur) contre la dérivation automatique.
    let m = Kerr::new(0.8);
    let x = [0.0, 5.0, 1.0, 2.0];
    let e = Etat::statique(&m, [x[1], x[2], x[3]]).unwrap();
    let (pt, p) = rayon_lumiere::photon_recu(&m, &e, [0.36, -0.48, 0.8]);
    let gi = m.g_inv(&x);
    let pc = [pt, p[0], p[1], p[2]];
    let mut k = [0.0; 4];
    for i in 0..4 {
        k[i] = (0..4).map(|j| gi[i][j] * pc[j]).sum();
    }
    assert!(m.produit(&x, &k, &k).abs() < 1e-12, "le photon n'est pas de genre lumière");
    let (dx, dp) = rayon_lumiere::hamilton(0.8, [x[1], x[2], x[3]], p, pt);
    for i in 0..3 {
        proche(dx[i], k[i + 1], 1e-12);
    }
    // dp_i/dλ = d(g_iν k^ν)/dλ : on le vérifie par différence sur un petit pas géodésique.
    let h = 1e-5;
    let acc = m.christoffel(&x, &k, &k);
    let x2 = [x[0] + h * k[0], x[1] + h * k[1], x[2] + h * k[2], x[3] + h * k[3]];
    let k2 = [k[0] - h * acc[0], k[1] - h * acc[1], k[2] - h * acc[2], k[3] - h * acc[3]];
    let p2 = m.abaisse(&x2, &k2);
    assert!((p2[0] - pt).abs() < 1e-9, "p_t doit se conserver");
    for i in 0..3 {
        assert!(((p2[i + 1] - p[i]) / h - dp[i]).abs() < 1e-4, "dp[{i}]");
    }
}

fn capture(m: &Kerr, b: f64) -> bool {
    // Photon lancé de très loin, parallèlement à l'axe x, avec le paramètre d'impact b dans le plan équatorial.
    // On le remonte dans le passé : même géométrie, par symétrie, que de le suivre vers l'avant
    // en inversant le sens de rotation — on teste donc ici la remontée, celle du nuanceur.
    // Impulsion d'un photon se propageant vers +x (donc venu de −x) : remonté, il part vers −x.
    let s = Etat::statique(m, [2000.0, b, 0.0]).unwrap();
    let mut kk = s.u;
    let norme = m.produit(&s.x, &[0.0, 1.0, 0.0, 0.0], &[0.0, 1.0, 0.0, 0.0]).sqrt();
    // Direction spatiale +x projetée orthogonalement à u puis normée.
    let mut d = [0.0, 1.0 / norme, 0.0, 0.0];
    let du = m.produit(&s.x, &d, &s.u);
    for c in 0..4 {
        d[c] += du * s.u[c];
    }
    let n = m.produit(&s.x, &d, &d).sqrt();
    for c in 0..4 {
        kk[c] += d[c] / n;
    }
    let pb = m.abaisse(&s.x, &kk);
    matches!(
        rayon_lumiere::remonter(m, [2000.0, b, 0.0], [pb[1], pb[2], pb[3]], pb[0], 0.0, 4000.0),
        Origine::Horizon
    )
}

fn impact_critique(m: &Kerr, mut dedans: f64, mut dehors: f64) -> f64 {
    for _ in 0..40 {
        let milieu = 0.5 * (dedans + dehors);
        if capture(m, milieu) { dedans = milieu } else { dehors = milieu }
    }
    0.5 * (dedans + dehors)
}

#[test]
fn ombre_schwarzschild() {
    // Paramètre d'impact critique √27 M (à la correction de distance finie près).
    let m = Kerr::new(0.0);
    let b = impact_critique(&m, 4.0, 7.0);
    proche(b, 27f64.sqrt(), 2e-3);
    let b2 = -impact_critique(&m, -4.0, -7.0);
    proche(b2, b, 1e-6);
}

#[test]
fn ombre_kerr_asymetrique() {
    // Plan équatorial : |b| = 3√r_ph ∓ a (côté qui tourne avec le trou / contre lui).
    let m = Kerr::new(0.9);
    let prograde = 3.0 * m.orbite_photons(true).sqrt() - 0.9;
    let retrograde = 3.0 * m.orbite_photons(false).sqrt() + 0.9;
    let b1 = impact_critique(&m, 1.0, 9.0).abs();
    let b2 = impact_critique(&m, -1.0, -9.0).abs();
    let (petit, grand) = if b1 < b2 { (b1, b2) } else { (b2, b1) };
    proche(petit, prograde, 3e-3);
    proche(grand, retrograde, 3e-3);
}

#[test]
fn deviation_de_la_lumiere() {
    // b = 100 M : 4M/b + (15π/4)(M/b)² (second ordre).
    let m = Kerr::new(0.0);
    let b = 100.0;
    let x0 = 1.0e5;
    let s = Etat::statique(&m, [x0, b, 0.0]).unwrap();
    // Photon se propageant vers +x en (x0, b) : on le remonte jusqu'à l'autre côté.
    let k = [1.0, 1.0, 0.0, 0.0];
    let pb = m.abaisse(&s.x, &k);
    // k n'est pas exactement nul à distance finie : on corrige p_t pour annuler H.
    let gi = m.g_inv(&s.x);
    let (a_, b_, c_) = (
        gi[0][0],
        2.0 * (gi[0][1] * pb[1] + gi[0][2] * pb[2]),
        gi[1][1] * pb[1] * pb[1] + 2.0 * gi[1][2] * pb[1] * pb[2] + gi[2][2] * pb[2] * pb[2],
    );
    let ptc = (-b_ + (b_ * b_ - 4.0 * a_ * c_).sqrt()) / (2.0 * a_);
    match rayon_lumiere::remonter(&m, [x0, b, 0.0], [pb[1], pb[2], pb[3]], ptc, 0.0, 2.0 * x0) {
        Origine::Ciel(d) => {
            let angle = d[1].atan2(-d[0]).abs();
            let attendu = 4.0 / b + 15.0 * PI / 4.0 / (b * b);
            // Correction de distance finie : de l'ordre de 2b/x0 × 4/b… on tolère 1 %.
            proche(angle, attendu, 1e-2);
        }
        autre => panic!("le rayon devait venir du ciel : {autre:?}"),
    }
}

#[test]
fn voyages_relativistes() {
    // Andromède à 1 g avec retournement : valeurs fermées.
    let d = 2.5e6 * ANNEE_LUMIERE;
    let v = restreinte::voyage(d, G0, Profil::Retournement);
    let k = C / G0;
    proche(v.temps_bord, 2.0 * k * (1.0 + G0 * d / (2.0 * C * C)).acosh(), 1e-12);
    assert!(v.temps_bord / ANNEE > 28.0 && v.temps_bord / ANNEE < 29.5, "{}", v.temps_bord / ANNEE);
    proche(v.temps_depart / ANNEE, 2.5e6, 1e-5);
    // Petit trajet : limite newtonienne t = 2√(d/a).
    let v = restreinte::voyage(1.0e9, G0, Profil::Retournement);
    proche(v.temps_bord, 2.0 * (1.0e9 / G0).sqrt(), 1e-6);
    // Fusée à photons : rapport de masse e^η.
    proche(restreinte::rapport_de_masse(1.0, 1.0), std::f64::consts::E, 1e-15);
    // Doppler et aberration.
    proche(restreinte::doppler(0.6, 1.0), 2.0, 1e-14);
    proche(restreinte::doppler(0.6, -1.0), 0.5, 1e-14);
    proche(restreinte::aberration(0.6, 0.0), 0.6, 1e-14);
}

#[test]
fn echelles() {
    // Soleil : GM/c² = 1476,625 m ; Sgr A* : horizon ≈ 12,7 millions de km.
    proche(Echelle::solaire(1.0).longueur(), 1476.625, 1e-6);
    proche(2.0 * Echelle::solaire(4.297e6).longueur(), 1.269e10, 1e-3);
    // Marée à l'horizon d'un trou noir de 10 M☉, tête-pieds sur 1 m : ~ 2·10⁸ m/s² par mètre.
    let ech = Echelle::solaire(10.0);
    let gradient = 2.0 / 8.0 * ech.maree();
    assert!(gradient > 1.0e8 && gradient < 3.0e8, "{gradient}");
}

#[test]
fn couleurs_du_corps_noir() {
    // Soleil : blanc légèrement chaud ; 3000 K : rouge-orangé ; 20000 K : bleuté.
    let s = couleur::corps_noir(5772.0);
    assert!(s.rvb[0] > 0.95 && s.rvb[2] > 0.75, "{s:?}");
    let f = couleur::corps_noir(3000.0);
    assert!(f.rvb[0] == 1.0 && f.rvb[2] < 0.35, "{f:?}");
    let c = couleur::corps_noir(20000.0);
    assert!(c.rvb[2] == 1.0 && c.rvb[0] < 0.75, "{c:?}");
    // Luminance croissante avec T ; régime de Rayleigh-Jeans (∝ T) à très haute température.
    let (a, b) = (couleur::corps_noir(1.0e7), couleur::corps_noir(2.0e7));
    proche(b.log_luminance - a.log_luminance, 2f64.log10(), 1e-3);
    // Le fond cosmologique (2,7 K) est invisible : des centaines d'ordres de grandeur sous le Soleil.
    assert!(couleur::corps_noir(2.7255).log_luminance < s.log_luminance - 1000.0);
    assert_eq!(couleur::table(64).len(), 64);
}

#[test]
fn reperes_d_energie() {
    let (r, n) = energie::comparer(1.0e21);
    assert_eq!(r.cle, "primaire_monde");
    proche(n, 1.0e21 / 6.2e20, 1e-12);
    for paire in energie::REPERES.windows(2) {
        assert!(paire[0].joules < paire[1].joules, "repères non triés : {}", paire[1].cle);
    }
}

#[test]
fn impulsion_et_doppler() {
    // Très loin de l'astre, une impulsion β vers l'avant donne le Doppler de la relativité restreinte.
    let m = Kerr::new(0.0);
    let mut e = Etat::statique(&m, [1.0e9, 0.0, 0.0]).unwrap();
    e.impulsion([0.0, 0.0, 1.0], 0.6f64.atanh());
    proche(-m.produit(&e.x, &e.u, &e.u), 1.0, 1e-12);
    assert!(m.produit(&e.x, &e.u, &e.e[2]).abs() < 1e-12);
    proche(mesurer(&m, &e).v_statique.unwrap(), 0.6, 1e-8);
    let (pt, _) = rayon_lumiere::photon_recu(&m, &e, [0.0, 0.0, 1.0]);
    proche(-1.0 / pt, restreinte::doppler(0.6, 1.0), 1e-8);
    let (pt, _) = rayon_lumiere::photon_recu(&m, &e, [0.0, 0.0, -1.0]);
    proche(-1.0 / pt, restreinte::doppler(0.6, -1.0), 1e-8);
}

#[test]
fn solution_du_vide() {
    // La métrique écrite dans metrique.rs est bien une solution d'Einstein dans le vide :
    // le tenseur de Ricci R_αβ = g^μν R_μανβ s'annule, pour Schwarzschild comme pour Kerr.
    for a in [0.0, 0.5, 0.998] {
        let m = Kerr::new(a);
        let x = [0.0, 1.7, -0.6, 1.1];
        let (r, gi) = (m.riemann(&x), m.g_inv(&x));
        let echelle = m.kretschmann(&x).sqrt();
        for al in 0..4 {
            for be in 0..4 {
                let mut ricci = 0.0;
                for mu in 0..4 {
                    for nu in 0..4 {
                        ricci += gi[mu][nu] * r[mu][al][nu][be];
                    }
                }
                assert!(ricci.abs() < 1e-11 * echelle.max(1.0), "Ricci[{al}][{be}] = {ricci} pour a = {a}");
            }
        }
    }
}

#[test]
fn se_mettre_en_orbite_puis_rester_sur_place() {
    let m = Kerr::new(0.0);
    // Départ immobile à r = 10 : l'impulsion vers l'orbite circulaire coûte la rapidité atanh(v), v = √(1/(r − 2))
    // la vitesse de l'orbite pour l'observateur immobile.
    let mut e = Etat::statique(&m, [10.0, 0.0, 0.0]).unwrap();
    let cible = e.u_orbite(&m).unwrap();
    let eta = e.rejoindre(&m, &cible);
    let v = (1.0_f64 / 8.0).sqrt();
    proche(eta, v.atanh(), 1e-9);
    assert!((m.produit(&e.x, &e.u, &e.u) + 1.0).abs() < 1e-12);
    for i in 0..3 {
        assert!(m.produit(&e.x, &e.u, &e.e[i]).abs() < 1e-12);
    }
    for _ in 0..50 {
        e.avancer(&m, &Commande::COUPEE, 2.0, 0.0);
    }
    assert!((m.r(&e.x) - 10.0).abs() < 1e-6, "r = {}", m.r(&e.x));
    // Sur place : position fixe, poussée 1/(r²√(1 − 2/r)), dépense proportionnelle au temps de bord.
    let r0 = e.rapidite;
    let pos = e.x;
    let acc = e.tenir_sur_place(&m, 5.0).unwrap();
    assert_eq!(pos[1..], e.x[1..]);
    let attendu = 1.0 / (100.0 * 0.8_f64.sqrt());
    proche(m.produit(&e.x, &acc, &acc).sqrt(), attendu, 1e-6); // r = 10 à 10⁻⁶ près après l'orbite
    proche(e.rapidite - r0, v.atanh() + 5.0 * attendu, 1e-6);
    let (_, taux) = horloge_lointaine(&m, &e);
    proche(taux, 0.8_f64.sqrt(), 1e-6);
    // Sous l'horizon, nul ne reste immobile ; sous l'orbite de la lumière, aucune orbite circulaire.
    let mut dedans = Etat::pluie(&m, [1.5, 0.0, 0.0]).unwrap();
    assert!(dedans.tenir_sur_place(&m, 1.0).is_none());
    assert!(Etat::pluie(&m, [2.9, 0.0, 0.0]).unwrap().u_orbite(&m).is_none());
    // Avec rotation : orbite équatoriale seulement, et dans l'ergosphère, pas de sur-place.
    let k = Kerr::new(0.9);
    let hors_plan = Etat::statique(&k, [6.0, 0.0, 3.0]).unwrap();
    assert!(hors_plan.u_orbite(&k).is_none());
    let mut plan = Etat::statique(&k, [(36.0_f64 + 0.81).sqrt(), 0.0, 0.0]).unwrap();
    let c = plan.u_orbite(&k).unwrap();
    plan.rejoindre(&k, &c);
    for _ in 0..50 {
        plan.avancer(&k, &Commande::COUPEE, 2.0, 0.0);
    }
    assert!((k.r(&plan.x) - 6.0).abs() < 1e-6, "r = {}", k.r(&plan.x));
    // r = 1,95 dans le plan équatorial : entre l'horizon (1,44) et le bord de l'ergosphère (2)
    let dans_ergo = [0.0, (1.95_f64 * 1.95 + 0.81).sqrt(), 0.0, 0.0];
    assert!(u_statique(&k, &dans_ergo).is_none());
    assert!(u_statique(&k, &[0.0, (2.05_f64 * 2.05 + 0.81).sqrt(), 0.0, 0.0]).is_some());
}

#[test]
fn constantes_du_mouvement_prevision_et_sens() {
    use ergosphere_coeur::vaisseau::{Issue, constantes, prevoir, sens_du_mouvement};
    // Kerr, orbite inclinée : E, L_z et la constante de Carter restent constantes le long de la géodésique.
    let m = Kerr::new(0.9);
    let mut e = Etat::depuis_vitesse(&m, [9.0, 0.0, 3.0], [0.0, 0.3, 0.12]).unwrap();
    let c0 = constantes(&m, &e);
    assert!(c0.2 > 1.0, "orbite inclinée : Q > 0 ({})", c0.2);
    for _ in 0..300 {
        assert_eq!(e.avancer(&m, &Commande::COUPEE, 2.0, 0.0), Sort::EnVol);
        let c = constantes(&m, &e);
        for (a, b) in [(c.0, c0.0), (c.1, c0.1), (c.2, c0.2)] {
            assert!((a - b).abs() < 1e-7 * b.abs().max(1.0), "{a} {b}");
        }
    }
    // Sans rotation : L_z² + Q = L² ; orbite circulaire équatoriale, L² = r²/(r − 3), Q = 0.
    let s = Kerr::new(0.0);
    let o = Etat::orbite_circulaire(&s, 10.0).unwrap();
    let (en, lz, q) = constantes(&s, &o);
    assert!((lz * lz - 100.0 / 7.0).abs() < 1e-9 && q.abs() < 1e-12);
    assert!((en - 0.8 / 0.7_f64.sqrt()).abs() < 1e-12);
    let incline = Etat::depuis_vitesse(&s, [10.0, 0.0, 0.0], [0.0, 0.2, 0.2]).unwrap();
    let (_, lz, q) = constantes(&s, &incline);
    let ub = s.abaisse(&incline.x, &incline.u);
    let l2 = (10.0 * ub[2]).powi(2) + (10.0 * ub[3]).powi(2);
    assert!((lz * lz + q - l2).abs() < 1e-10);

    // Sens du mouvement : en orbite, perpendiculaire à la direction de l'astre ; immobile, aucun.
    let mut o = Etat::orbite_circulaire(&s, 10.0).unwrap();
    o.viser_centre(&s);
    let d = sens_du_mouvement(&s, &o).unwrap();
    // (l'axe « avant » est la direction radiale des coordonnées de Kerr-Schild, ramenée dans l'espace du vaisseau :
    // elle penche de quelques degrés par rapport à la radiale de l'observateur immobile)
    assert!(d[1].abs() < 1e-9 && d[0].abs() > 0.99 && d[2].abs() < 0.1, "{d:?}");
    assert!((d[0] * d[0] + d[1] * d[1] + d[2] * d[2] - 1.0).abs() < 1e-12);
    // une poussée dans ce sens augmente l'énergie, la poussée opposée la diminue
    for signe in [1.0, -1.0] {
        let mut v = o;
        v.avancer(
            &s,
            &Commande { acceleration: 1e-3, direction: [signe * d[0], signe * d[1], signe * d[2]] },
            1.0,
            0.0,
        );
        assert!(signe * (constantes(&s, &v).0 - en) > 1e-5);
    }
    assert!(sens_du_mouvement(&s, &Etat::statique(&s, [10.0, 0.0, 0.0]).unwrap()).is_none());
    // dans l'ergosphère et sous l'horizon : toujours défini pour un vaisseau en mouvement
    let k = Kerr::new(0.9);
    let dedans = Etat::depuis_vitesse(&k, [1.8, 0.0, 0.0], [-0.3, 0.3, 0.0]).unwrap();
    assert!(sens_du_mouvement(&k, &dedans).is_some());

    // Prévision : orbite circulaire, chute, fuite, orbite elliptique entre les racines de E² = V(r).
    let o = Etat::orbite_circulaire(&s, 10.0).unwrap();
    let p = prevoir(&s, &o, 0.0, 600);
    assert_eq!(p.issue, Issue::Orbite);
    assert!((p.r_min - 10.0).abs() < 1e-6 && (p.r_max - 10.0).abs() < 1e-6);
    let chute = prevoir(&s, &Etat::statique(&s, [10.0, 0.0, 0.0]).unwrap(), 0.0, 600);
    assert_eq!(chute.issue, Issue::Horizon);
    assert!(chute.points.len() > 10 && chute.r_min <= 2.0);
    assert_eq!(prevoir(&s, &Etat::statique(&s, [10.0, 0.0, 0.0]).unwrap(), 4.0, 600).issue, Issue::Surface);
    let fuite = Etat::depuis_vitesse(&s, [10.0, 0.0, 0.0], [0.3, 0.5, 0.0]).unwrap();
    assert_eq!(prevoir(&s, &fuite, 0.0, 600).issue, Issue::Evasion);
    let ell = Etat::depuis_vitesse(&s, [20.0, 0.0, 0.0], [0.0, 0.2, 0.0]).unwrap();
    let (en, lz, _) = constantes(&s, &ell);
    let p = prevoir(&s, &ell, 0.0, 900);
    assert_eq!(p.issue, Issue::Orbite);
    let v = |r: f64| (1.0 - 2.0 / r) * (1.0 + lz * lz / (r * r)) - en * en;
    // racines par dichotomie de part et d'autre du départ (apoastre ou périastre selon la vitesse)
    let racine = |mut a: f64, mut b: f64| {
        for _ in 0..80 {
            let c = 0.5 * (a + b);
            if v(a) * v(c) <= 0.0 { b = c } else { a = c }
        }
        0.5 * (a + b)
    };
    let (bas, haut) = if v(20.5) > 0.0 { (racine(6.0, 19.9), 20.0) } else { (20.0, racine(20.1, 400.0)) };
    assert!(
        (p.r_min - bas).abs() < 0.02 * bas && (p.r_max - haut).abs() < 0.02 * haut,
        "{} {} / {bas} {haut}",
        p.r_min,
        p.r_max
    );
}
