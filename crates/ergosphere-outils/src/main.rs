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
use ergosphere_coeur::vaisseau::{Etat, mesurer};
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

/// Une scène de la visite guidée, prête pour un rendu hors du moteur (page web) : paramètres de l'astre,
/// repère du vaisseau au départ (position, puis covecteurs u, droite, haut, avant), table du disque.
/// `immobile` : vaisseau statique ; sinon orbite circulaire inclinée, partie de son point le plus haut.
fn scene_visite(cle: &str, r0: f64, immobile: bool) -> Result<Value, String> {
    let astre = catalogue::astre(cle).ok_or("astre inconnu")?;
    let trou = astre.genre == Genre::TrouNoir;
    let a = if trou { astre.rotation } else { 0.0 };
    let m = Kerr::new(a);
    let inclinaison = if astre.disque { 18.0_f64 } else { 8.0_f64 }.to_radians();
    let (ci, si) = (inclinaison.cos(), inclinaison.sin());
    let rho = (r0 * r0 + a * a).sqrt();
    let pos = [rho * ci, 0.0, r0 * si];
    let etat = if immobile {
        Etat::statique(&m, pos)
    } else {
        Etat::depuis_vitesse(&m, pos, [0.0, m.omega_kepler(r0) * rho, 0.0])
    }
    .ok_or("départ impossible")?;
    let mut camera = vec![etat.x[1], etat.x[2], etat.x[3]];
    for v in [&etat.u, &etat.e[0], &etat.e[1], &etat.e[2]] {
        camera.extend(m.abaisse(&etat.x, v));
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
        "camera": camera,
        // Orbite (sans rotation de l'astre, l'espace-temps est à symétrie sphérique : le repère du vaisseau qui
        // regarde l'astre tourne en bloc autour de la normale au plan de l'orbite).
        "immobile": immobile,
        "normale": [-si, 0.0, ci],
        "temps_s": ech.temps(),
    }))
}

fn visite() -> Result<Value, String> {
    let table: Vec<f32> = couleur::table(256).into_iter().flatten().collect();
    Ok(json!({
        "table_couleur": table,
        "log_cd_table": couleur::LOG_CD_M2,
        "scenes": [
            scene_visite("sgr_a", 30.0, false)?,
            scene_visite("sgr_a", 8.0, false)?,
            scene_visite("cygnus_x1", 80.0, true)?,
            scene_visite("j0740", 12.0, false)?,
        ],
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
