//! Liaison entre le cœur d'Ergosphère et Godot.
//!
//! Cette bibliothèque ne calcule rien : elle traduit. Le cœur travaille en unités géométriques
//! et en double précision ; la liaison rend au moteur des grandeurs SI pour l'affichage, et le
//! strict nécessaire en simple précision pour le nuanceur (position et repère de la caméra).
// Les fonctions exposées au moteur sont des méthodes et reçoivent leurs arguments par valeur : c'est l'interface.
#![allow(clippy::needless_pass_by_value, clippy::unused_self)]

use ergosphere_coeur::catalogue::{self, ASTRES, Astre, DESTINATIONS, Genre};
use ergosphere_coeur::croisiere::Croisiere;
use ergosphere_coeur::hote::Hote;
use ergosphere_coeur::metrique::Kerr;
use ergosphere_coeur::potentiel::Constantes;
use ergosphere_coeur::restreinte;
use ergosphere_coeur::unites::{C, T_FOND_COSMOLOGIQUE};
use ergosphere_coeur::vaisseau::{
    Commande, Etat, Issue, Prevision, Sort, constantes, direction_apparente, mesurer, prevoir,
    sens_du_mouvement,
};
use ergosphere_coeur::{couleur, diffus, disque, ecole, energie};
use godot::prelude::*;

/// Point d'entrée de l'extension : seul endroit de la liaison où `unsafe` apparaît.
#[allow(unsafe_code)]
mod entree {
    use godot::prelude::*;

    struct Extension;

    // SAFETY : déclaration exigée telle quelle par godot-rust ; aucune fonction redéfinie.
    #[gdextension]
    unsafe impl ExtensionLibrary for Extension {}
}

fn genre(g: Genre) -> &'static str {
    match g {
        Genre::Etoile => "etoile",
        Genre::NaineBlanche => "naine_blanche",
        Genre::EtoileNeutrons => "etoile_neutrons",
        Genre::TrouNoir => "trou_noir",
    }
}

fn ou_nan(v: Option<f64>) -> f64 {
    v.unwrap_or(f64::NAN)
}

/// Une partie : un astre, un vaisseau.
#[derive(GodotClass)]
#[class(base = RefCounted, init)]
struct ErgosphereSimulation {
    partie: Option<Partie>,
}

struct Partie {
    astre: &'static Astre,
    metrique: Kerr,
    etat: Etat,
    sort: Sort,
    /// Heures des horloges lointaines au départ, pour les remettre à zéro.
    t0_loin: f64,
    t0_vu: f64,
    disque_interne: f64,
    /// Position de départ, pour la distance parcourue.
    x0: [f64; 4],
    /// Voyage en ligne droite loin de toute masse : formules fermées (voir `croisiere.rs`).
    croisiere: Option<Croisiere>,
    /// Dernière trajectoire prévue moteurs coupés ([`ErgosphereSimulation::prevoir`]).
    prevision: Option<Prevision>,
    /// Quadri-accélération des moteurs quand ils tiennent le vaisseau sur place ; `None` : la poussée commandée.
    tenue: Option<[f64; 4]>,
}

impl Partie {
    /// Le vaisseau vole-t-il encore, hors voyage au pilote automatique ?
    fn pilotable(&self) -> bool {
        self.sort == Sort::EnVol && self.croisiere.is_none()
    }

    fn constantes(&self) -> Constantes {
        let (energie, moment_z, carter) = constantes(&self.metrique, &self.etat);
        Constantes { a: self.metrique.a(), energie, moment_z, carter }
    }
}

fn vecteur(d: [f64; 3]) -> Vector3 {
    Vector3::new(d[0] as f32, d[1] as f32, d[2] as f32)
}

#[godot_api]
impl ErgosphereSimulation {
    /// Catalogue des astres.
    #[func]
    fn astres(&self) -> VarArray {
        ASTRES
            .iter()
            .map(|a| {
                vdict! {
                    "cle" => a.cle, "nom_fr" => a.nom_fr, "nom_en" => a.nom_en, "genre" => genre(a.genre),
                    "masse_solaire" => a.masse_solaire, "rotation" => a.rotation, "source" => a.source, "source_en" => a.source_en,
                }
                .to_variant()
            })
            .collect()
    }

    /// Destinations de voyage (distances en mètres).
    #[func]
    fn destinations(&self) -> VarArray {
        DESTINATIONS
            .iter()
            .map(|d| {
                vdict! {
                    "cle" => d.cle, "nom_fr" => d.nom_fr, "nom_en" => d.nom_en,
                    "distance_m" => d.distance_m, "expansion" => d.expansion, "source" => d.source, "source_en" => d.source_en,
                    "l_deg" => d.galactique.0, "b_deg" => d.galactique.1,
                }
                .to_variant()
            })
            .collect()
    }

    /// Machine hôte et réglage de départ.
    #[func]
    fn hote(&self) -> VarDictionary {
        let h = Hote::detecter();
        let r = h.reglage(None);
        vdict! {
            "systeme" => h.systeme, "architecture" => h.architecture,
            "fils" => h.fils_disponibles as i64, "classe" => i64::from(r.classe),
        }
    }

    /// Table des couleurs du corps noir : `n` × (r, v, b, log₁₀ luminance), puis `n` × log₁₀ T
    /// de la table inverse (indice de couleur → température).
    #[func]
    fn table_couleur(&self, n: i64) -> PackedFloat32Array {
        let n = n.clamp(2, 4096) as usize;
        let mut t: Vec<f32> = couleur::table(n).into_iter().flatten().collect();
        t.extend(couleur::table_inverse(n));
        PackedFloat32Array::from(t.as_slice())
    }

    /// Températures (K) du disque d'accrétion, du bord interne au rayon `r_ext` (GM/c²) : `n` valeurs
    /// régulières en ln(r/r_int)/ln(r_ext/r_int). Voir `disque.rs`.
    #[func]
    fn table_disque(&self, r_ext: f64, n: i64) -> PackedFloat32Array {
        let Some(p) = &self.partie else { return PackedFloat32Array::new() };
        let n = n.clamp(2, 4096) as usize;
        let t = disque::table(p.astre.echelle().masse_kg, p.metrique.a(), p.astre.eddington, r_ext, n).0;
        PackedFloat32Array::from(t.as_slice())
    }

    /// Table des lumières diffuses pour le nuanceur : `n` × (r, v, b, log₁₀ luminance) pour les
    /// poussières (opacité 1), puis autant pour la radio, en log₁₀ du décalage Doppler de 0 à 12.
    #[func]
    fn table_diffus(&self, n: i64) -> PackedFloat32Array {
        let t: Vec<f32> = diffus::table(n.clamp(2, 4096) as usize).into_iter().flatten().collect();
        PackedFloat32Array::from(t.as_slice())
    }

    /// Carte de l'opacité des poussières (360 × 180, coordonnées galactiques, même projection que le ciel).
    #[func]
    fn carte_poussiere(&self) -> PackedFloat32Array {
        PackedFloat32Array::from(diffus::carte_poussiere())
    }

    /// Lumières diffuses : luminance maximale en vue (log₁₀ cd/m²) jusqu'au décalage `d_avant`, et, en
    /// croisière, éclairement (lux) d'une surface tournée vers l'avant du mouvement, source par source.
    /// (`l_deg`, `b_deg`) : direction galactique du mouvement.
    #[func]
    fn ciel_diffus(&self, d_avant: f64, l_deg: f64, b_deg: f64) -> VarDictionary {
        let (l, b) = (l_deg.to_radians(), b_deg.to_radians());
        let axe = [b.cos() * l.cos(), b.cos() * l.sin(), b.sin()];
        let tau = diffus::tau_carte(axe);
        let mut log_max = -1000.0_f64;
        if d_avant.is_finite() && d_avant > 1.0 {
            let fin = d_avant.log10().min(diffus::LOG_D_MAX);
            for i in 0..=80 {
                let d = 10f64.powf(fin * f64::from(i) / 80.0);
                log_max = log_max
                    .max(diffus::log_luminance(diffus::Source::Fond, d))
                    .max(diffus::log_luminance(diffus::Source::Poussiere, d) + tau.max(1e-300).log10())
                    .max(diffus::log_luminance(diffus::Source::Radio, d));
            }
        }
        let lux = match self.partie.as_ref().and_then(|p| p.croisiere.as_ref()) {
            Some(c) => diffus::eclairement(c.eta, axe),
            None => [0.0; 3],
        };
        // Teinte du voile d'éblouissement : celle des sources, pondérée par leur éclairement.
        let total = (lux[0] + lux[1] + lux[2]).max(1e-300);
        let d = d_avant.max(1.0);
        let sources = [diffus::Source::Fond, diffus::Source::Poussiere, diffus::Source::Radio];
        let mut voile = [0.0_f64; 3];
        for (k, source) in sources.into_iter().enumerate() {
            let t = diffus::teinte(source, d);
            for j in 0..3 {
                voile[j] += lux[k] / total * t[j];
            }
        }
        vdict! {
            "voile" => Vector3::new(voile[0] as f32, voile[1] as f32, voile[2] as f32),
            "log_lum_max" => log_max, "lux_fond" => lux[0], "lux_poussiere" => lux[1], "lux_radio" => lux[2],
            "lux_soleil" => diffus::LUX_SOLEIL, "tau_avant" => tau,
        }
    }

    /// Commence une partie. `rotation` négative : celle du catalogue. `depart` : `orbite`,
    /// `immobile` ou `chute` ; `r0` en unités de GM/c² ; `inclinaison` en radians au-dessus du plan équatorial
    /// (non finie : valeur par défaut selon l'astre).
    #[func]
    fn demarrer(&mut self, cle: GString, rotation: f64, depart: GString, r0: f64, inclinaison: f64) -> bool {
        let Some(astre) = catalogue::astre(&cle.to_string()) else { return false };
        let a = if astre.genre == Genre::TrouNoir && rotation >= 0.0 { rotation } else { astre.rotation };
        let m = Kerr::new(a);
        let surface = astre.rayon_geometrique();
        let r0 = if r0.is_finite() { r0.max(1.05 * surface).max(0.1) } else { 10.0 };
        // Sans consigne : 18° au-dessus d'un disque d'accrétion (pour le voir de dessus), 8° sinon.
        let inclinaison = if inclinaison.is_finite() {
            inclinaison
        } else if astre.disque {
            18.0_f64.to_radians()
        } else {
            8.0_f64.to_radians()
        };
        let (ci, si) = (inclinaison.cos(), inclinaison.sin());
        let rho = (r0 * r0 + a * a).sqrt();
        let pos = [rho * ci, 0.0, r0 * si];
        let etat = match depart.to_string().as_str() {
            "orbite" => {
                let v = m.omega_kepler(r0) * rho;
                // Départ au point le plus haut de l'orbite inclinée : le plan équatorial (et le disque) est vu de dessus.
                Etat::depuis_vitesse(&m, pos, [0.0, v, 0.0])
            }
            "chute" => Etat::pluie(&m, pos),
            _ => Etat::statique(&m, pos),
        };
        let Some(etat) = etat else { return false };
        let mes = mesurer(&m, &etat);
        self.partie = Some(Partie {
            astre,
            metrique: m,
            etat,
            sort: Sort::EnVol,
            t0_loin: mes.t_loin,
            t0_vu: mes.t_loin_vu,
            disque_interne: m.isco(true),
            x0: etat.x,
            croisiere: None,
            prevision: None,
            tenue: None,
        });
        true
    }

    /// Sens du mouvement dans le repère de bord (x droite, y haut, z avant), unitaire ; nul si le vaisseau est immobile.
    #[func]
    fn sens(&self) -> Vector3 {
        self.partie
            .as_ref()
            .and_then(|p| sens_du_mouvement(&p.metrique, &p.etat))
            .map_or(Vector3::ZERO, vecteur)
    }

    /// Direction du repère de bord où l'on voit l'astre, aberration comprise : c'est là que regarde le pilotage assisté.
    #[func]
    fn direction_astre(&self) -> Vector3 {
        self.partie
            .as_ref()
            .map_or(Vector3::new(0.0, 0.0, 1.0), |p| vecteur(direction_apparente(&p.metrique, &p.etat)))
    }

    /// Met le vaisseau sur l'orbite circulaire qui passe par sa position (impulsion idéale, comptée dans la
    /// propulsion dépensée). Faux si aucune n'y existe.
    #[func]
    fn orbite(&mut self) -> bool {
        let Some(p) = self.partie.as_mut().filter(|p| p.pilotable()) else { return false };
        let Some(cible) = p.etat.u_orbite(&p.metrique) else { return false };
        p.tenue = None;
        p.etat.rejoindre(&p.metrique, &cible);
        p.etat.viser_centre(&p.metrique);
        true
    }

    /// Reste immobile pendant `duree_s` secondes de bord, moteurs réglés pour compenser exactement la gravitation.
    /// Renvoie 0 si c'est fait, 3 là où nul ne peut rester immobile (sous l'horizon, dans l'ergosphère).
    #[func]
    fn sur_place(&mut self, duree_s: f64) -> i64 {
        let Some(p) = self.partie.as_mut().filter(|p| p.pilotable()) else { return 3 };
        let duree = if duree_s.is_finite() { duree_s.max(0.0) / p.astre.echelle().temps() } else { 0.0 };
        p.tenue = p.etat.tenir_sur_place(&p.metrique, duree);
        if p.tenue.is_none() {
            return 3;
        }
        p.etat.viser_centre(&p.metrique);
        0
    }

    /// Trajectoire que suivra le vaisseau moteurs coupés : `points` (Kerr-Schild), `issue` (0 orbite liée, 1 surface,
    /// 2 horizon, 3 fuite, 4 indécise), `r_min`, `r_max` et `duree_s` (temps de bord couvert). Vide si le vol est fini.
    #[func]
    fn prevoir(&mut self, n: i64) -> VarDictionary {
        let Some(p) = self.partie.as_mut() else { return VarDictionary::new() };
        if !p.pilotable() {
            p.prevision = None;
            return VarDictionary::new();
        }
        let v = prevoir(&p.metrique, &p.etat, p.astre.rayon_geometrique(), n.clamp(2, 2000) as usize);
        let points: Vec<Vector3> = v.points.iter().map(|q| vecteur(*q)).collect();
        let issue = match v.issue {
            Issue::Orbite => 0,
            Issue::Surface => 1,
            Issue::Horizon => 2,
            Issue::Evasion => 3,
            Issue::Indecise => 4,
        };
        let d = vdict! {
            "points" => &PackedVector3Array::from(points.as_slice()), "issue" => issue,
            "r_min" => v.r_min, "r_max" => v.r_max, "duree_s" => v.duree * p.astre.echelle().temps(),
        };
        p.prevision = Some(v);
        d
    }

    /// Potentiel effectif pour le tracé : `n` valeurs V₊(r) de `r_min` à `r_max`, régulières en ln r, puis `bas` et
    /// `haut` (rayons de rebroussement, NaN s'il n'y en a pas), `energie`, `moment_z`, `carter`, et (dr/dτ)² donné par
    /// la `formule` et `mesure` sur la trajectoire.
    #[func]
    fn colline(&self, r_min: f64, r_max: f64, n: i64) -> VarDictionary {
        let Some(p) = self.partie.as_ref().filter(|p| p.croisiere.is_none()) else {
            return VarDictionary::new();
        };
        if !(r_min > 0.0 && r_max > r_min && r_max.is_finite()) {
            return VarDictionary::new();
        }
        let c = p.constantes();
        let n = n.clamp(2, 2000);
        let v: Vec<f64> =
            (0..n).map(|k| c.potentiel(r_min * (r_max / r_min).powf(k as f64 / (n - 1) as f64))).collect();
        let x = p.etat.x;
        let r = p.metrique.r(&x);
        let g = p.metrique.grad_r(&x);
        let ur = g[0] * p.etat.u[1] + g[1] * p.etat.u[2] + g[2] * p.etat.u[3];
        let (bas, haut) = if r > p.metrique.horizon() { c.bornes(r) } else { (None, None) };
        vdict! {
            "v" => &PackedFloat64Array::from(v.as_slice()), "bas" => ou_nan(bas), "haut" => ou_nan(haut),
            "energie" => c.energie, "moment_z" => c.moment_z, "carter" => c.carter,
            "formule" => c.vitesse_radiale2(r, x[3] / r), "mesure" => ur * ur,
        }
    }

    /// Avancement (0 à 1) de la leçon de pilotage numéro `lecon` (à partir de 0), d'après la dernière trajectoire
    /// prévue. `angle` : angle parcouru autour de l'astre (radians) ; `immobile` : secondes réelles passées sur place.
    #[func]
    fn avancement(&self, lecon: i64, angle: f64, immobile: f64) -> f64 {
        let Some(p) = &self.partie else { return 0.0 };
        let s = ecole::Situation {
            r: p.metrique.r(&p.etat.x),
            horizon: p.metrique.horizon(),
            energie: p.constantes().energie,
            prevision: p.prevision.as_ref(),
            angle,
            immobile,
        };
        usize::try_from(lecon).map_or(0.0, |k| ecole::avancement(k, &s))
    }

    /// Passe en croisière rectiligne : cap sur l'avant du vaisseau, départ à l'arrêt. À n'appeler que
    /// loin de l'astre (r > 10⁸ GM/c²), là où l'espace-temps est plat à mieux que 10⁻⁸ près.
    #[func]
    fn croisiere_demarrer(&mut self) -> bool {
        let Some(p) = &mut self.partie else { return false };
        if p.metrique.r(&p.etat.x) < 1e8 {
            return false;
        }
        let e = &p.etat.e;
        let triade = [[e[0][1], e[0][2], e[0][3]], [e[1][1], e[1][2], e[1][3]], [e[2][1], e[2][2], e[2][3]]];
        p.croisiere = Some(Croisiere::nouvelle(triade[2], triade));
        true
    }

    /// Optique de la croisière pour le nuanceur : sens de la vitesse (3), droite, haut, avant (3 chacun,
    /// orientation au repos), puis 1/γ, 1 − β et β. Vide hors croisière.
    #[func]
    fn croisiere_optique(&self) -> PackedFloat32Array {
        let Some(c) = self.partie.as_ref().and_then(|p| p.croisiere.as_ref()) else {
            return PackedFloat32Array::new();
        };
        let signe = if c.eta < 0.0 { -1.0 } else { 1.0 };
        let mut t: Vec<f32> = c.axe.iter().map(|v| (signe * v) as f32).collect();
        for v in &c.triade {
            t.extend(v.iter().map(|x| *x as f32));
        }
        t.extend([(1.0 / c.gamma()) as f32, c.un_moins_beta() as f32, c.eta.abs().tanh() as f32]);
        PackedFloat32Array::from(t.as_slice())
    }

    /// Caractéristiques fixes de la partie, pour le nuanceur et l'affichage.
    #[func]
    fn parametres(&self) -> VarDictionary {
        let Some(p) = &self.partie else { return VarDictionary::new() };
        let ech = p.astre.echelle();
        vdict! {
            "cle" => p.astre.cle, "nom_fr" => p.astre.nom_fr, "nom_en" => p.astre.nom_en,
            "genre" => genre(p.astre.genre), "source" => p.astre.source,
            "masse_solaire" => p.astre.masse_solaire,
            "rotation" => p.metrique.a(), "horizon" => p.metrique.horizon(),
            "surface" => p.astre.rayon_geometrique(),
            "temperature_surface" => ou_nan(p.astre.temperature_k),
            "disque" => p.astre.disque, "disque_interne" => p.disque_interne,
            "disque_temperature" => disque::table(ech.masse_kg, p.metrique.a(), p.astre.eddington, 4.0 * p.disque_interne, 4096).1,
            "eddington" => p.astre.eddington,
            "disque_externe" => disque::rayon_visible(ech.masse_kg, p.metrique.a(), p.astre.eddington),
            "disque_rendement" => disque::rendement(p.metrique.a()),
            "isco" => p.metrique.isco(true), "orbite_photons" => p.metrique.orbite_photons(true),
            "longueur_m" => ech.longueur(), "temps_s" => ech.temps(), "acceleration_ms2" => ech.acceleration(),
            "fond_cosmologique_k" => T_FOND_COSMOLOGIQUE,
        }
    }

    /// Avance de `duree_s` secondes de temps de bord, sous une poussée de `acceleration` m/s²
    /// dans la direction `direction` du repère de bord (x droite, y haut, z avant).
    /// Renvoie 0 en vol, 1 à la surface, 2 à la singularité.
    #[func]
    fn avancer(&mut self, duree_s: f64, acceleration: f64, direction: Vector3) -> i64 {
        let Some(p) = &mut self.partie else { return 0 };
        p.tenue = None;
        if p.sort == Sort::EnVol && duree_s.is_finite() && duree_s > 0.0 {
            let ech = p.astre.echelle();
            if let Some(c) = &mut p.croisiere {
                // Pilote automatique : la poussée suit l'axe du trajet (z > 0 : accélérer, z < 0 : freiner).
                let alpha = if acceleration.is_finite() && acceleration > 0.0 {
                    f64::from(direction.z.signum()) * acceleration / ech.acceleration()
                } else {
                    0.0
                };
                c.avancer(if direction.z == 0.0 { 0.0 } else { alpha }, duree_s / ech.temps());
                p.etat.x = [
                    p.x0[0] + c.t,
                    p.x0[1] + c.s * c.axe[0],
                    p.x0[2] + c.s * c.axe[1],
                    p.x0[3] + c.s * c.axe[2],
                ];
                p.etat.tau = c.tau;
                p.etat.rapidite = c.rapidite;
                return 0;
            }
            let n = f64::from(direction.length());
            let commande = if n > 1e-6 && acceleration.is_finite() && acceleration > 0.0 {
                Commande {
                    acceleration: acceleration / ech.acceleration(),
                    direction: [
                        f64::from(direction.x) / n,
                        f64::from(direction.y) / n,
                        f64::from(direction.z) / n,
                    ],
                }
            } else {
                Commande::COUPEE
            };
            p.sort =
                p.etat.avancer(&p.metrique, &commande, duree_s / ech.temps(), p.astre.rayon_geometrique());
        }
        match p.sort {
            Sort::EnVol => 0,
            Sort::Surface => 1,
            Sort::Singularite => 2,
        }
    }

    /// Tourne le vaisseau autour d'un axe de bord (0 tangage, 1 lacet, 2 roulis).
    #[func]
    fn tourner(&mut self, axe: i64, angle: f64) {
        if let Some(p) = &mut self.partie
            && angle.is_finite()
        {
            p.etat.tourner(axe.clamp(0, 2) as usize, angle);
            if let Some(c) = &mut p.croisiere {
                c.tourner(axe.clamp(0, 2) as usize, angle);
            }
        }
    }

    /// Réoriente le vaisseau face à l'astre (visite guidée : la caméra suit l'astre le long de l'orbite).
    #[func]
    fn viser_centre(&mut self) {
        if let Some(p) = &mut self.partie {
            p.etat.viser_centre(&p.metrique);
        }
    }

    /// Impulsion instantanée vers l'avant : `beta` est la vitesse acquise (fraction de c) vue du
    /// vaisseau avant l'impulsion. Négatif : vers l'arrière.
    #[func]
    fn impulsion(&mut self, beta: f64) {
        if let Some(p) = &mut self.partie
            && beta.is_finite()
            && beta.abs() < 1.0
        {
            p.etat.impulsion([0.0, 0.0, 1.0], beta.atanh());
            p.etat.orthonormer(&p.metrique);
        }
    }

    /// Impulsion donnée par sa rapidité (pour les vitesses si proches de c que β ne se distingue plus de 1).
    #[func]
    fn impulsion_rapidite(&mut self, eta: f64) {
        if let Some(p) = &mut self.partie
            && eta.is_finite()
            && eta.abs() < 40.0
        {
            p.etat.impulsion([0.0, 0.0, 1.0], eta);
            p.etat.orthonormer(&p.metrique);
        }
    }

    /// Caméra pour le nuanceur : position (3), puis les covecteurs u, droite, haut, avant (4 chacun).
    #[func]
    fn camera(&self) -> PackedFloat32Array {
        let Some(p) = &self.partie else { return PackedFloat32Array::new() };
        let e = &p.etat;
        let mut t = vec![e.x[1] as f32, e.x[2] as f32, e.x[3] as f32];
        for v in [&e.u, &e.e[0], &e.e[1], &e.e[2]] {
            t.extend(p.metrique.abaisse(&e.x, v).iter().map(|c| *c as f32));
        }
        PackedFloat32Array::from(t.as_slice())
    }

    /// Les équations de la relativité générale évaluées au point où se trouve le vaisseau, en unités géométriques
    /// (G = c = M = 1, coordonnées de Kerr-Schild t, x, y, z) : métrique, quadrivitesse, équation géodésique terme
    /// à terme, grandeurs conservées, courbure. `acceleration` (m/s²) et `direction` : la poussée en cours.
    #[func]
    fn equations(&self, acceleration: f64, direction: Vector3) -> VarDictionary {
        let Some(p) = &self.partie else { return VarDictionary::new() };
        let (m, e) = (&p.metrique, &p.etat);
        let x = e.x;
        let (f, l3) = m.champs([x[1], x[2], x[3]]);
        let g = m.g(&x);
        let u_bas = m.abaisse(&x, &e.u);
        let gamma = m.christoffel(&x, &e.u, &e.u);
        // Quadri-accélération des moteurs : a^μ = α d_i e_i^μ.
        let n = f64::from(direction.length());
        let alpha = if n > 1e-6 && acceleration.is_finite() {
            acceleration / p.astre.echelle().acceleration()
        } else {
            0.0
        };
        let d = [f64::from(direction.x), f64::from(direction.y), f64::from(direction.z)];
        let mut moteurs = [0.0; 4];
        if alpha > 0.0 {
            for (i, di) in d.iter().enumerate() {
                for (k, mk) in moteurs.iter_mut().enumerate() {
                    *mk += alpha * di / n * e.e[i][k];
                }
            }
        }
        if let Some(tenue) = p.tenue {
            moteurs = tenue;
        }
        // Ricci R_αβ = g^{μν} R_μανβ : nul dans le vide (équations d'Einstein).
        let ricci_max = m.ricci_max(&x);
        let matrice: Vec<f64> = g.iter().flatten().copied().collect();
        let mut d = vdict! {
            "r" => m.r(&x), "f" => f, "norme" => m.produit(&x, &e.u, &e.u),
            "energie" => -u_bas[0], "moment_z" => x[1] * u_bas[2] - x[2] * u_bas[1],
            "kretschmann" => m.kretschmann(&x), "ricci_max" => ricci_max, "rotation" => m.a(),
        };
        let tableaux: [(&str, &[f64]); 7] = [
            ("x", &x),
            ("l", &[1.0, l3[0], l3[1], l3[2]]),
            ("g", &matrice),
            ("u", &e.u),
            ("u_bas", &u_bas),
            ("gamma_uu", &gamma),
            ("moteurs", &moteurs),
        ];
        for (cle, valeurs) in tableaux {
            d.set(cle, &PackedFloat64Array::from(valeurs));
        }
        d
    }

    /// Instruments de bord, en unités SI. `masse_kg` : masse utile du vaisseau.
    #[func]
    fn mesures(&self, masse_kg: f64) -> VarDictionary {
        let Some(p) = &self.partie else { return VarDictionary::new() };
        let ech = p.astre.echelle();
        let m = mesurer(&p.metrique, &p.etat);
        // Décalage Doppler droit devant et droit derrière, pour une source immobile à l'infini.
        // −p_t = E ± e_t (e : covecteur « avant », négatif quand on avance). Aux très grands γ la différence E − e_t perd tous
        // ses chiffres ; on l'obtient par (E² − e_t²)/(E + e_t), avec E² − e_t² = (1 − f) + e_droite,t² + e_haut,t².
        let cov: Vec<f64> = p.etat.e.iter().map(|e| p.metrique.abaisse(&p.etat.x, e)[0]).collect();
        let (f, _) = p.metrique.champs([p.etat.x[1], p.etat.x[2], p.etat.x[3]]);
        let reste = (1.0 - f) + cov[0] * cov[0] + cov[1] * cov[1];
        let (grand, petit) = (m.energie + cov[2].abs(), reste / (m.energie + cov[2].abs()));
        // Photon venu de l'avant : −p_t = E + e_t.
        let (moins_pt_avant, moins_pt_arriere) = if cov[2] >= 0.0 { (grand, petit) } else { (petit, grand) };
        let doppler = |moins_pt: f64| if moins_pt > 0.0 { 1.0 / moins_pt } else { f64::NAN };
        let e_evasion = restreinte::energie_carburant(masse_kg, m.rapidite_evasion.exp());
        let e_depense = restreinte::energie_carburant(masse_kg, p.etat.rapidite.exp());
        let (rep_ev, fois_ev) = energie::comparer(e_evasion);
        let (rep_dep, fois_dep) = energie::comparer(e_depense);
        let (x, u) = (p.etat.x, p.etat.u);
        let gr = p.metrique.grad_r(&x);
        let ur = gr[0] * u[1] + gr[1] * u[2] + gr[2] * u[3];
        let distance = ((x[1] - p.x0[1]).powi(2) + (x[2] - p.x0[2]).powi(2) + (x[3] - p.x0[3]).powi(2))
            .sqrt()
            * ech.longueur();
        let mut d = vdict! {
            "t_ks" => x[0], "ut" => u[0], "ur" => ur, "distance_m" => distance,
            "t_depart_s" => (x[0] - p.x0[0]) * ech.temps(),
            "r" => m.r, "r_m" => m.r * ech.longueur(),
            "tau_s" => p.etat.tau * ech.temps(),
            "t_loin_s" => (m.t_loin - p.t0_loin) * ech.temps(),
            "t_vu_s" => (m.t_loin_vu - p.t0_vu) * ech.temps(),
            "taux" => m.taux_bord_sur_loin, "taux_vu" => m.taux_loin_vu,
            "energie" => m.energie, "moment" => m.moment,
            "v_statique" => ou_nan(m.v_statique), "v_pluie" => ou_nan(m.v_pluie),
            "v_liberation" => ou_nan(m.v_liberation),
            "poussee_surplace_ms2" => ou_nan(m.poussee_surplace) * ech.acceleration(),
            "maree_etirement_s2" => m.marees_propres[0] * ech.maree(),
            "maree_compression_s2" => m.marees_propres[2] * ech.maree(),
            "sous_horizon" => m.sous_horizon,
            "rapidite_evasion" => m.rapidite_evasion,
            "energie_evasion_j" => e_evasion,
            "evasion_repere_fr" => rep_ev.nom_fr, "evasion_repere_en" => rep_ev.nom_en, "evasion_fois" => fois_ev,
            "rapidite_depensee" => p.etat.rapidite,
            "energie_depensee_j" => e_depense,
            "depense_repere_fr" => rep_dep.nom_fr, "depense_repere_en" => rep_dep.nom_en, "depense_fois" => fois_dep,
            "doppler_avant" => doppler(moins_pt_avant), "doppler_arriere" => doppler(moins_pt_arriere),
            "c" => C,
        };
        d.set("rapport_masse", p.etat.rapidite.exp());
        if let Some(c) = &p.croisiere {
            // En croisière, tout ce qui dépend de la vitesse vient des formules fermées ; ce qui ne dépend
            // que du lieu (r, poussée pour rester sur place, marées) reste lu sur la métrique.
            let (g, av) = (c.gamma(), c.triade[2]);
            let radial = (c.axe[0] * x[1] + c.axe[1] * x[2] + c.axe[2] * x[3]) / m.r.max(1e-300);
            d.set("energie", g);
            d.set("taux", 1.0 / g);
            d.set("taux_vu", c.eta.exp());
            d.set("ut", g);
            d.set("ur", c.eta.sinh() * radial);
            d.set("v_statique", c.eta.abs().tanh());
            d.set("v_pluie", c.eta.abs().tanh());
            d.set("un_moins_v", c.un_moins_beta());
            d.set("distance_m", c.s * ech.longueur());
            d.set("t_depart_s", c.t * ech.temps());
            d.set("t_loin_s", c.t * ech.temps());
            d.set("t_vu_s", (c.t + c.s) * ech.temps());
            d.set("doppler_avant", c.doppler(av));
            d.set("doppler_arriere", c.doppler([-av[0], -av[1], -av[2]]));
        }
        d
    }
}
