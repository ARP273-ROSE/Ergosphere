//! `ergosphere` : les calculs du cœur en ligne de commande, en JSON (le lanceur les met en forme).
//!
//! - `ergosphere hote` : la machine et le réglage de départ ;
//! - `ergosphere astres` : le catalogue ;
//! - `ergosphere situation <astre> <r/M> [rotation]` : ce qu'on subit, immobile, à ce rayon ;
//! - `ergosphere voyage <distance en années-lumière | clé> <accélération en g> [survol] [éjection/c]`.

use ergosphere_coeur::catalogue::{self, ASTRES, DESTINATIONS, Genre};
use ergosphere_coeur::energie;
use ergosphere_coeur::hote::Hote;
use ergosphere_coeur::metrique::Kerr;
use ergosphere_coeur::restreinte::{self, Profil};
use ergosphere_coeur::unites::{ANNEE, ANNEE_LUMIERE, C, G0};
use ergosphere_coeur::vaisseau::{Commande, Etat, mesurer};
use ergosphere_coeur::{couleur, disque};
use serde_json::{Value, json};
use std::process::ExitCode;

fn comparaison(joules: f64) -> Value {
    let (r, n) = energie::comparer(joules);
    json!({ "joules": joules, "repere": r.cle, "repere_fr": r.nom_fr, "repere_en": r.nom_en, "fois": n, "source": r.source })
}

fn genre(g: Genre) -> &'static str {
    match g {
        Genre::Etoile => "etoile",
        Genre::NaineBlanche => "naine_blanche",
        Genre::EtoileNeutrons => "etoile_neutrons",
        Genre::TrouNoir => "trou_noir",
    }
}

fn astres() -> Value {
    let liste: Vec<Value> = ASTRES
        .iter()
        .map(|a| {
            let e = a.echelle();
            json!({
                "cle": a.cle, "nom_fr": a.nom_fr, "nom_en": a.nom_en, "genre": genre(a.genre),
                "masse_solaire": a.masse_solaire, "rayon_m": a.rayon_m, "rotation": a.rotation,
                "temperature_k": a.temperature_k, "distance_al": a.distance_al, "disque": a.disque, "eddington": a.eddington,
                "source": a.source, "source_en": a.source_en, "longueur_m": e.longueur(), "temps_s": e.temps(),
                "rayon_geometrique": a.rayon_geometrique(),
            })
        })
        .collect();
    let destinations: Vec<Value> = DESTINATIONS
        .iter()
        .map(|d| {
            json!({ "cle": d.cle, "nom_fr": d.nom_fr, "nom_en": d.nom_en,
            "distance_al": d.distance_m / ANNEE_LUMIERE, "expansion": d.expansion, "source": d.source, "source_en": d.source_en })
        })
        .collect();
    json!({ "astres": liste, "destinations": destinations })
}

fn situation(cle: &str, r: f64, rotation: Option<f64>) -> Result<Value, String> {
    let astre = catalogue::astre(cle).ok_or_else(|| format!("astre inconnu : {cle}"))?;
    let m = Kerr::new(rotation.unwrap_or(astre.rotation));
    let ech = astre.echelle();
    if !(r.is_finite() && r > 0.0) {
        return Err("rayon invalide".into());
    }
    let rho = (r * r + m.a() * m.a()).sqrt();
    let etat = Etat::statique(&m, [rho, 0.0, 0.0])
        .ok_or("impossible de rester immobile ici (ergosphère ou intérieur de l'horizon)")?;
    let mes = mesurer(&m, &etat);
    let poussee = mes.poussee_surplace.unwrap_or(f64::NAN) * ech.acceleration();
    let etirement = mes.marees_propres[0] * ech.maree();
    let v_lib = mes.v_liberation.unwrap_or(f64::NAN);
    let gamma_lib = restreinte::gamma(v_lib);
    Ok(json!({
        "astre": astre.cle, "rotation": m.a(), "r": r, "r_m": r * ech.longueur(),
        "horizon": if astre.genre == Genre::TrouNoir { Some(m.horizon()) } else { None },
        "surface": astre.rayon_geometrique(),
        "isco": m.isco(true), "orbite_photons": m.orbite_photons(true),
        "poussee_surplace_ms2": poussee, "poussee_surplace_g": poussee / G0,
        "maree_s2": etirement,
        "maree_tete_pieds_g": etirement * 1.8 / G0,
        "v_liberation_c": v_lib,
        "taux_horloge": mes.taux_bord_sur_loin,
        "energie_evasion_par_kg": comparaison(restreinte::energie_cinetique(1.0, gamma_lib)),
        "energie_evasion_1000t": comparaison(restreinte::energie_cinetique(1.0e6, gamma_lib)),
        "periode_orbite_s": if r > m.orbite_photons(true) { Some(2.0 * std::f64::consts::PI / m.omega_kepler(r) * ech.temps()) } else { None },
    }))
}

fn voyage(cible: &str, g: f64, survol: bool, ejection: f64) -> Result<Value, String> {
    let (distance, expansion) = match DESTINATIONS.iter().find(|d| d.cle == cible) {
        Some(d) => (d.distance_m, d.expansion),
        None => {
            let al: f64 = cible.parse().map_err(|_| format!("destination inconnue : {cible}"))?;
            (al * ANNEE_LUMIERE, al > 3.0e8)
        }
    };
    if !(distance > 0.0 && g > 0.0 && ejection > 0.0 && ejection <= 1.0) {
        return Err("valeurs hors domaine".into());
    }
    let v = restreinte::voyage(distance, g * G0, if survol { Profil::Survol } else { Profil::Retournement });
    let rapport = restreinte::rapport_de_masse(v.rapidite, ejection);
    Ok(json!({
        "distance_al": distance / ANNEE_LUMIERE, "acceleration_g": g, "survol": survol,
        "annees_bord": v.temps_bord / ANNEE, "annees_depart": v.temps_depart / ANNEE,
        "gamma_max": v.gamma_max, "un_moins_beta_max": 1.0 / (v.gamma_max * v.gamma_max * (1.0 + v.beta_max)),
        "rapidite": v.rapidite, "vitesse_ejection_c": ejection,
        "rapport_de_masse": rapport,
        "energie_cinetique_max_par_tonne": comparaison(restreinte::energie_cinetique(1000.0, v.gamma_max)),
        "energie_carburant_par_tonne_utile": comparaison(restreinte::energie_carburant(1000.0, rapport)),
        "decalage_fond_cosmologique_k": ergosphere_coeur::unites::T_FOND_COSMOLOGIQUE * v.gamma_max * (1.0 + v.beta_max),
        "expansion_negligee_a_tort": expansion,
        "c": C,
    }))
}

/// Nombre d'images clés d'un film de la visite.
const IMAGES_FILM: usize = 480;

/// Mouvement du vaisseau dans une scène de la visite.
#[derive(Clone, Copy, PartialEq)]
enum Mouvement {
    /// Orbite circulaire en chute libre (une révolution, qui boucle).
    Orbite,
    /// Chute libre radiale depuis le repos à l'infini, jusqu'au centre (astre sans rotation).
    Chute,
    /// Suite d'observateurs immobiles le long d'un tour de l'astre, à hauteur et distance variables.
    Tour,
}

/// Plus grande composante, en valeur absolue, du tenseur de Ricci R_αβ = g^{μν} R_μανβ (nul dans le vide).
fn ricci_max(m: &Kerr, x: &[f64; 4]) -> f64 {
    let riemann = m.riemann(x);
    let gi = m.g_inv(x);
    let mut max = 0.0_f64;
    for al in 0..4 {
        for be in 0..4 {
            let mut v = 0.0;
            for mu in 0..4 {
                for nu in 0..4 {
                    v += gi[mu][nu] * riemann[mu][al][nu][be];
                }
            }
            max = max.max(v.abs());
        }
    }
    max
}

/// Valeurs par image clé d'un film.
const VALEURS_FILM: usize = 25;

/// Position et repère (covecteurs u, droite, haut, avant), 19 valeurs ; puis, pour l'affichage des équations,
/// −Γ^μ_αβ u^α u^β (4), l'invariant de Kretschmann et la plus grande composante du tenseur de Ricci.
fn image_cle(m: &Kerr, etat: &Etat, film: &mut Vec<f32>) {
    #[allow(clippy::cast_possible_truncation)]
    {
        film.extend(etat.x[1..4].iter().map(|&v| v as f32));
        for v in [&etat.u, &etat.e[0], &etat.e[1], &etat.e[2]] {
            film.extend(m.abaisse(&etat.x, v).iter().map(|&c| c as f32));
        }
        film.extend(m.christoffel(&etat.x, &etat.u, &etat.u).iter().map(|&c| -c as f32));
        film.push(m.kretschmann(&etat.x) as f32);
        film.push(ricci_max(m, &etat.x) as f32);
    }
}

/// Une scène de la visite guidée, pour un rendu hors du moteur (page web) : le film du mouvement, calculé ici image
/// par image (géodésique intégrée ou observateurs immobiles), et le disque d'accrétion.
fn scene_visite(cle: &str, r0: f64, mouvement: Mouvement) -> Result<Value, String> {
    let astre = catalogue::astre(cle).ok_or("astre inconnu")?;
    let trou = astre.genre == Genre::TrouNoir;
    let a = if trou { astre.rotation } else { 0.0 };
    let m = Kerr::new(a);
    let inclinaison = if astre.disque { 18.0_f64 } else { 8.0_f64 }.to_radians();
    let (ci, si) = (inclinaison.cos(), inclinaison.sin());
    let rho = (r0 * r0 + a * a).sqrt();
    let pos = [rho * ci, 0.0, r0 * si];
    let n = IMAGES_FILM;
    let mut film: Vec<f32> = Vec::with_capacity(VALEURS_FILM * n);
    #[allow(clippy::cast_precision_loss)]
    match mouvement {
        Mouvement::Orbite => {
            let mut etat = Etat::depuis_vitesse(&m, pos, [0.0, m.omega_kepler(r0) * rho, 0.0])
                .ok_or("départ impossible")?;
            // une révolution : période vue de loin 2π/Ω, soit 2π/(Ω u^t) de temps de bord
            let dtau = std::f64::consts::TAU / (m.omega_kepler(r0) * etat.u[0]) / n as f64;
            for _ in 0..n {
                etat.viser_centre(&m);
                image_cle(&m, &etat, &mut film);
                etat.avancer(&m, &Commande::COUPEE, dtau, 0.0);
            }
        }
        Mouvement::Chute => {
            if a != 0.0 {
                return Err("chute : astre sans rotation seulement".into());
            }
            // durée de bord de r0 jusqu'à r_fin : τ = (2/3)(r0^1,5 − r_fin^1,5)/√2 (chute depuis le repos à l'infini)
            let r_fin = 0.25_f64;
            let duree = (2.0 / 3.0) * (r0.powf(1.5) - r_fin.powf(1.5)) / 2.0_f64.sqrt();
            let dtau = duree / (n - 1) as f64;
            let mut etat = Etat::pluie(&m, pos).ok_or("départ impossible")?;
            for _ in 0..n {
                etat.viser_centre(&m);
                image_cle(&m, &etat, &mut film);
                etat.avancer(&m, &Commande::COUPEE, dtau, 0.0);
            }
        }
        Mouvement::Tour => {
            for k in 0..n {
                let az = std::f64::consts::TAU * k as f64 / n as f64;
                let lat = (22.0 + 15.0 * (2.0 * az).sin()).to_radians();
                let r = r0 * (0.65 + 0.35 * az.cos());
                let rho = (r * r + a * a).sqrt();
                let p = [rho * lat.cos() * az.cos(), rho * lat.cos() * az.sin(), r * lat.sin()];
                let etat = Etat::statique(&m, p).ok_or("départ impossible")?;
                image_cle(&m, &etat, &mut film);
            }
        }
    }
    if film.iter().any(|v| !v.is_finite()) {
        return Err(format!("film de {cle} : valeur non finie"));
    }
    let ech = astre.echelle();
    let isco = m.isco(true);
    let (profil, r_ext, t_max) = if astre.disque {
        let r_ext = disque::rayon_visible(ech.masse_kg, a, astre.eddington);
        let t_max = disque::table(ech.masse_kg, a, astre.eddington, 4.0 * isco, 4096).1;
        (disque::table(ech.masse_kg, a, astre.eddington, r_ext, 4096).0, r_ext, t_max)
    } else {
        (Vec::new(), 0.0, 0.0)
    };
    Ok(json!({
        "astre": cle, "r0": r0, "rotation": a,
        "horizon": if trou { m.horizon() } else { 0.0 },
        "surface": astre.rayon_geometrique(),
        "temperature_surface": if trou { 0.0 } else { astre.temperature_k.unwrap_or(0.0) },
        "disque": astre.disque, "disque_interne": isco, "disque_externe": r_ext, "disque_temperature": t_max,
        "disque_profil": profil,
        "film": film,
        "images": n,
        // le film d'une orbite ou d'un tour se referme sur lui-même ; la chute se rejoue depuis le début
        "boucle": mouvement != Mouvement::Chute,
        "temps_s": ech.temps(),
        "longueur_m": ech.longueur(),
        "acceleration_ms2": ech.acceleration(),
        // observateurs immobiles : les moteurs compensent exactement le terme de courbure
        "moteurs": mouvement == Mouvement::Tour,
    }))
}

fn visite() -> Result<Value, String> {
    let table: Vec<f32> = couleur::table(256).into_iter().flatten().collect();
    Ok(json!({
        "table_couleur": table,
        "log_cd_table": couleur::LOG_CD_M2,
        "scenes": [
            scene_visite("sgr_a", 30.0, Mouvement::Orbite)?,
            scene_visite("sgr_a", 8.0, Mouvement::Orbite)?,
            scene_visite("sgr_a", 20.0, Mouvement::Chute)?,
            scene_visite("cygnus_x1", 80.0, Mouvement::Tour)?,
            scene_visite("j0740", 12.0, Mouvement::Orbite)?,
        ],
    }))
}

/// Les équations au point de départ d'une situation : mêmes grandeurs que le panneau « Équations en direct »,
/// en unités géométriques (G = c = M = 1), coordonnées de Kerr-Schild. `depart` : orbite (circulaire, dans le plan
/// équatorial), immobile, ou chute (depuis le repos à l'infini, astre sans rotation).
fn equations(cle: &str, r0: f64, depart: &str) -> Result<Value, String> {
    let astre = catalogue::astre(cle).ok_or("astre inconnu")?;
    let a = if astre.genre == Genre::TrouNoir { astre.rotation } else { 0.0 };
    let m = Kerr::new(a);
    let rho = (r0 * r0 + a * a).sqrt();
    let pos = [rho, 0.0, 0.0];
    let etat = match depart {
        "orbite" => Etat::orbite_circulaire(&m, r0),
        "immobile" => Etat::statique(&m, pos),
        "chute" if a == 0.0 => Etat::pluie(&m, pos),
        _ => return Err("départ : orbite, immobile ou chute (chute : astre sans rotation)".into()),
    }
    .ok_or("départ impossible ici")?;
    let x = etat.x;
    let (f, l3) = m.champs([x[1], x[2], x[3]]);
    let u_bas = m.abaisse(&x, &etat.u);
    let gamma = m.christoffel(&x, &etat.u, &etat.u);
    let ricci_max = ricci_max(&m, &x);
    let ech = astre.echelle();
    Ok(json!({
        "astre": cle, "rotation": a, "x": x, "r": m.r(&x), "f": f, "l": [1.0, l3[0], l3[1], l3[2]],
        "g": m.g(&x), "u": etat.u, "u_bas": u_bas, "norme": m.produit(&x, &etat.u, &etat.u),
        "moins_gamma_uu": gamma.map(|v| -v),
        "energie": -u_bas[0], "moment_z": x[1] * u_bas[2] - x[2] * u_bas[1],
        "kretschmann": m.kretschmann(&x), "ricci_max": ricci_max,
        "unites": { "longueur_m": ech.longueur(), "temps_s": ech.temps(), "acceleration_ms2": ech.acceleration() },
    }))
}

fn nombre(args: &[String], i: usize, nom: &str) -> Result<f64, String> {
    args.get(i)
        .ok_or_else(|| format!("il manque : {nom}"))?
        .parse()
        .map_err(|_| format!("{nom} : nombre attendu"))
}

fn executer(args: &[String]) -> Result<Value, String> {
    match args.first().map(String::as_str) {
        Some("hote") => {
            let h = Hote::detecter();
            let r = h.reglage(None);
            Ok(json!({ "hote": h, "reglage": r }))
        }
        Some("astres") => Ok(astres()),
        Some("visite") => visite(),
        Some("equations") => {
            let cle = args.get(1).ok_or("il manque : astre")?;
            equations(cle, nombre(args, 2, "rayon")?, args.get(3).map_or("orbite", String::as_str))
        }
        Some("situation") => {
            let cle = args.get(1).ok_or("il manque : astre")?;
            situation(cle, nombre(args, 2, "rayon")?, args.get(3).and_then(|s| s.parse().ok()))
        }
        Some("voyage") => {
            let cible = args.get(1).ok_or("il manque : destination")?;
            let g = nombre(args, 2, "accélération")?;
            let survol = args.iter().any(|a| a == "survol");
            let ejection = args.iter().skip(3).find_map(|a| a.parse::<f64>().ok()).unwrap_or(1.0);
            voyage(cible, g, survol, ejection)
        }
        _ => Err("usage : ergosphere hote | astres | visite | situation <astre> <r/M> [rotation] | voyage <clé ou années-lumière> <g> [survol] [éjection/c]".into()),
    }
}

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match executer(&args) {
        Ok(v) => {
            println!("{}", serde_json::to_string_pretty(&v).unwrap_or_default());
            ExitCode::SUCCESS
        }
        Err(e) => {
            eprintln!("{e}");
            ExitCode::from(2)
        }
    }
}
