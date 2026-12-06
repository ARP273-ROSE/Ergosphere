//! Les astres visitables et les destinations de voyage, avec l'origine de chaque valeur.

use crate::unites::{ANNEE_LUMIERE, Echelle};

/// Nature de l'astre : décide de ce qui arrête le vaisseau et de ce qu'on voit.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Genre {
    /// Planète ou étoile ordinaire.
    Etoile,
    /// Naine blanche.
    NaineBlanche,
    /// Étoile à neutrons.
    EtoileNeutrons,
    /// Trou noir.
    TrouNoir,
}

/// Un astre.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Astre {
    /// Clé stable.
    pub cle: &'static str,
    /// Nom français.
    pub nom_fr: &'static str,
    /// Nom anglais.
    pub nom_en: &'static str,
    /// Nature.
    pub genre: Genre,
    /// Masse (masses solaires).
    pub masse_solaire: f64,
    /// Rayon de la surface (m) ; absent pour un trou noir.
    pub rayon_m: Option<f64>,
    /// Rotation a/M retenue pour la métrique (0 pour les astres à surface : approximation).
    pub rotation: f64,
    /// Température de la surface ou, pour un trou noir, absente.
    pub temperature_k: Option<f64>,
    /// Distance au Soleil (années-lumière), si elle a un sens simple.
    pub distance_al: Option<f64>,
    /// Vrai si le trou noir est entouré d'un disque d'accrétion mince et lumineux.
    pub disque: bool,
    /// Luminosité en fraction de celle d'Eddington (0 : sans objet).
    pub eddington: f64,
    /// Origine des valeurs et réserves.
    pub source: &'static str,
    /// La même, en anglais.
    pub source_en: &'static str,
}

impl Astre {
    /// Échelle de conversion vers le SI.
    pub fn echelle(&self) -> Echelle {
        Echelle::solaire(self.masse_solaire)
    }
    /// Rayon de la surface en unités de GM/c² (0 pour un trou noir).
    pub fn rayon_geometrique(&self) -> f64 {
        self.rayon_m.map_or(0.0, |r| r / self.echelle().longueur())
    }
}

/// Astres du simulateur.
pub const ASTRES: [Astre; 9] = [
    Astre {
        cle: "terre",
        nom_fr: "Terre",
        nom_en: "Earth",
        genre: Genre::Etoile,
        masse_solaire: 3.003_49e-6,
        rayon_m: Some(6.371e6),
        rotation: 0.0,
        temperature_k: Some(288.0),
        distance_al: None,
        disque: false,
        eddington: 0.0,
        source: "UAI 2015 ; rayon moyen",
        source_en: "IAU 2015; mean radius",
    },
    Astre {
        cle: "soleil",
        nom_fr: "Soleil",
        nom_en: "Sun",
        genre: Genre::Etoile,
        masse_solaire: 1.0,
        rayon_m: Some(6.957e8),
        rotation: 0.0,
        temperature_k: Some(5772.0),
        distance_al: Some(0.0),
        disque: false,
        eddington: 0.0,
        source: "valeurs nominales UAI 2015",
        source_en: "IAU 2015 nominal values",
    },
    Astre {
        cle: "sirius_b",
        nom_fr: "Sirius B (naine blanche)",
        nom_en: "Sirius B (white dwarf)",
        genre: Genre::NaineBlanche,
        masse_solaire: 1.018,
        rayon_m: Some(5.634e6),
        rotation: 0.0,
        temperature_k: Some(25_000.0),
        distance_al: Some(8.6),
        disque: false,
        eddington: 0.0,
        source: "Bond et al. 2017",
        source_en: "Bond et al. 2017",
    },
    Astre {
        cle: "j0740",
        nom_fr: "PSR J0740+6620 (étoile à neutrons)",
        nom_en: "PSR J0740+6620 (neutron star)",
        genre: Genre::EtoileNeutrons,
        masse_solaire: 2.08,
        rayon_m: Some(12_390.0),
        rotation: 0.0,
        temperature_k: Some(1.0e6),
        distance_al: Some(3_700.0),
        disque: false,
        eddington: 0.0,
        source: "Fonseca et al. 2021 (masse), Riley et al. 2021 (rayon NICER) ; température de surface ESTIMÉE ; rotation (346 Hz) négligée dans la métrique",
        source_en: "Fonseca et al. 2021 (mass), Riley et al. 2021 (NICER radius); surface temperature ESTIMATED; spin (346 Hz) neglected in the metric",
    },
    Astre {
        cle: "cygnus_x1",
        nom_fr: "Cygnus X-1 (trou noir stellaire)",
        nom_en: "Cygnus X-1 (stellar black hole)",
        genre: Genre::TrouNoir,
        masse_solaire: 21.2,
        rayon_m: None,
        rotation: 0.998,
        temperature_k: None,
        distance_al: Some(7_200.0),
        disque: true,
        eddington: 0.02,
        source: "Miller-Jones et al. 2021 ; rotation > 0,9985 (Zhao et al. 2021), plafonnée à 0,998 ; luminosité ≈ 2 % d'Eddington dans l'état mou (disque jusqu'à la dernière orbite stable)",
        source_en: "Miller-Jones et al. 2021; spin > 0.9985 (Zhao et al. 2021), capped at 0.998; luminosity ≈ 2% of Eddington in the soft state (disc down to the last stable orbit)",
    },
    Astre {
        cle: "sgr_a",
        nom_fr: "Sagittarius A* (centre de la Galaxie)",
        nom_en: "Sagittarius A* (Galactic centre)",
        genre: Genre::TrouNoir,
        masse_solaire: 4.297e6,
        rayon_m: None,
        rotation: 0.0,
        temperature_k: None,
        distance_al: Some(26_996.0),
        disque: false,
        eddington: 0.0,
        source: "GRAVITY 2022 (masse, 8277 pc) ; rotation NON MESURÉE, réglable",
        source_en: "GRAVITY 2022 (mass, 8277 pc); spin NOT MEASURED, adjustable",
    },
    Astre {
        cle: "m87",
        nom_fr: "M87* (galaxie Messier 87)",
        nom_en: "M87* (galaxy Messier 87)",
        genre: Genre::TrouNoir,
        masse_solaire: 6.5e9,
        rayon_m: None,
        rotation: 0.9,
        temperature_k: None,
        distance_al: Some(5.48e7),
        disque: false,
        eddington: 3.6e-6,
        source: "EHT 2019 (masse, 16,8 Mpc) ; rotation 0,9 INCERTAINE (Tamburini et al. 2020, discuté) ; luminosité ≈ 3,6·10⁻⁶ d'Eddington, gaz chaud, épais et peu lumineux : PAS de disque mince",
        source_en: "EHT 2019 (mass, 16.8 Mpc); spin 0.9 UNCERTAIN (Tamburini et al. 2020, debated); luminosity ≈ 3.6·10⁻⁶ of Eddington, hot, thick and faint gas: NO thin disc",
    },
    Astre {
        cle: "3c273",
        nom_fr: "3C 273 (quasar)",
        nom_en: "3C 273 (quasar)",
        genre: Genre::TrouNoir,
        masse_solaire: 2.6e8,
        rayon_m: None,
        rotation: 0.9,
        temperature_k: None,
        distance_al: None,
        disque: true,
        eddington: 1.0,
        source: "GRAVITY 2018 (masse) ; z = 0,158 ; rotation INCONNUE, valeur d'illustration ; luminosité de l'ordre de celle d'Eddington (≈ 10⁴⁷ erg/s), à la limite de validité du disque mince",
        source_en: "GRAVITY 2018 (mass); z = 0.158; spin UNKNOWN, illustrative value; luminosity of the order of Eddington (≈ 10⁴⁷ erg/s), at the limit of validity of the thin disc",
    },
    Astre {
        cle: "ton618",
        nom_fr: "TON 618 (quasar géant)",
        nom_en: "TON 618 (giant quasar)",
        genre: Genre::TrouNoir,
        masse_solaire: 4.07e10,
        rayon_m: None,
        rotation: 0.9,
        temperature_k: None,
        distance_al: None,
        disque: true,
        eddington: 0.08,
        source: "Ge et al. 2019 (masse, INCERTAINE : 6,6·10¹⁰ selon Shemmer et al. 2004) ; z = 2,219 ; rotation INCONNUE ; luminosité ≈ 4·10⁴⁰ W (valeur de seconde main), soit ≈ 8 % d'Eddington",
        source_en: "Ge et al. 2019 (mass, UNCERTAIN: 6.6·10¹⁰ according to Shemmer et al. 2004); z = 2.219; spin UNKNOWN; luminosity ≈ 4·10⁴⁰ W (second-hand value), i.e. ≈ 8% of Eddington",
    },
];

/// Trouve un astre par sa clé.
pub fn astre(cle: &str) -> Option<&'static Astre> {
    ASTRES.iter().find(|a| a.cle == cle)
}

/// Une destination de voyage.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Destination {
    /// Clé stable.
    pub cle: &'static str,
    /// Nom français.
    pub nom_fr: &'static str,
    /// Nom anglais.
    pub nom_en: &'static str,
    /// Distance (m).
    pub distance_m: f64,
    /// Direction dans le ciel : longitude et latitude galactiques (degrés).
    pub galactique: (f64, f64),
    /// Vrai si l'expansion de l'univers n'est plus négligeable : le calcul en espace plat sous-estime.
    pub expansion: bool,
    /// Origine de la valeur.
    pub source: &'static str,
    /// La même, en anglais.
    pub source_en: &'static str,
}

/// Destinations du calculateur de voyage.
pub const DESTINATIONS: [Destination; 7] = [
    Destination {
        cle: "proxima",
        galactique: (313.94, -1.93),
        nom_fr: "Proxima du Centaure",
        nom_en: "Proxima Centauri",
        distance_m: 4.2465 * ANNEE_LUMIERE,
        expansion: false,
        source: "Gaia DR3",
        source_en: "Gaia DR3",
    },
    Destination {
        cle: "sirius",
        galactique: (227.23, -8.89),
        nom_fr: "Sirius",
        nom_en: "Sirius",
        distance_m: 8.6 * ANNEE_LUMIERE,
        expansion: false,
        source: "Hipparcos",
        source_en: "Hipparcos",
    },
    Destination {
        cle: "cygnus_x1",
        galactique: (71.33, 3.07),
        nom_fr: "Cygnus X-1",
        nom_en: "Cygnus X-1",
        distance_m: 7_200.0 * ANNEE_LUMIERE,
        expansion: false,
        source: "Miller-Jones et al. 2021",
        source_en: "Miller-Jones et al. 2021",
    },
    Destination {
        cle: "centre_galactique",
        galactique: (359.94, -0.05),
        nom_fr: "centre de la Galaxie",
        nom_en: "Galactic centre",
        distance_m: 26_996.0 * ANNEE_LUMIERE,
        expansion: false,
        source: "GRAVITY 2022",
        source_en: "GRAVITY 2022",
    },
    Destination {
        cle: "andromede",
        galactique: (121.17, -21.57),
        nom_fr: "galaxie d'Andromède",
        nom_en: "Andromeda galaxy",
        distance_m: 2.5e6 * ANNEE_LUMIERE,
        expansion: false,
        source: "≈ 765 kpc (Riess et al. 2012)",
        source_en: "≈ 765 kpc (Riess et al. 2012)",
    },
    Destination {
        cle: "m87",
        galactique: (283.78, 74.49),
        nom_fr: "galaxie M87",
        nom_en: "galaxy M87",
        distance_m: 5.48e7 * ANNEE_LUMIERE,
        expansion: false,
        source: "EHT 2019 : 16,8 Mpc",
        source_en: "EHT 2019: 16.8 Mpc",
    },
    Destination {
        cle: "3c273",
        galactique: (289.95, 64.36),
        nom_fr: "quasar 3C 273",
        nom_en: "quasar 3C 273",
        distance_m: 2.4e9 * ANNEE_LUMIERE,
        expansion: true,
        source: "z = 0,158 ; distance approchée, expansion négligée : ESTIMÉ",
        source_en: "z = 0.158; approximate distance, expansion neglected: ESTIMATED",
    },
];
