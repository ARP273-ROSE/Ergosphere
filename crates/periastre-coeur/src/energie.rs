//! Échelle des énergies : de la centrale électrique à la supernova, pour donner un sens aux joules.

/// Une énergie de référence.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Repere {
    /// Clé stable (traduite par l'interface).
    pub cle: &'static str,
    /// Libellé français.
    pub nom_fr: &'static str,
    /// Libellé anglais.
    pub nom_en: &'static str,
    /// Énergie (J).
    pub joules: f64,
    /// Origine de la valeur.
    pub source: &'static str,
}

const AN: f64 = 365.25 * 86_400.0;
const TWH: f64 = 3.6e15;

/// Repères, rangés par énergie croissante.
pub const REPERES: [Repere; 13] = [
    Repere {
        cle: "hiroshima",
        nom_fr: "bombe d'Hiroshima",
        nom_en: "Hiroshima bomb",
        joules: 6.3e13,
        source: "15 kt de TNT",
    },
    Repere {
        cle: "reacteur_an",
        nom_fr: "un réacteur de 1 GW pendant un an",
        nom_en: "a 1 GW reactor for one year",
        joules: 1.0e9 * AN,
        source: "définition",
    },
    Repere {
        cle: "tsar",
        nom_fr: "Tsar Bomba (plus grosse bombe jamais tirée)",
        nom_en: "Tsar Bomba (largest bomb ever detonated)",
        joules: 2.1e17,
        source: "50 Mt de TNT",
    },
    Repere {
        cle: "nucleaire_fr",
        nom_fr: "production nucléaire française d'une année",
        nom_en: "one year of French nuclear generation",
        joules: 361.7 * TWH,
        source: "RTE, bilan électrique 2024 : 361,7 TWh",
    },
    Repere {
        cle: "electricite_monde",
        nom_fr: "production électrique mondiale d'une année",
        nom_en: "one year of world electricity generation",
        joules: 29_925.0 * TWH,
        source: "Energy Institute, Statistical Review 2024 (année 2023)",
    },
    Repere {
        cle: "primaire_monde",
        nom_fr: "consommation mondiale d'énergie d'une année",
        nom_en: "one year of world energy consumption",
        joules: 6.2e20,
        source: "Energy Institute, Statistical Review 2024 : 620 EJ (année 2023)",
    },
    Repere {
        cle: "soleil_terre_an",
        nom_fr: "lumière du Soleil reçue par la Terre en un an",
        nom_en: "sunlight received by Earth in one year",
        joules: 1.74e17 * AN,
        source: "1361 W/m² sur le disque terrestre",
    },
    Repere {
        cle: "soleil_seconde",
        nom_fr: "le Soleil pendant une seconde",
        nom_en: "the Sun for one second",
        joules: 3.828e26,
        source: "luminosité nominale UAI 2015",
    },
    Repere {
        cle: "liaison_terre",
        nom_fr: "énergie pour disperser la Terre",
        nom_en: "energy to unbind the Earth",
        joules: 2.49e32,
        source: "énergie de liaison gravitationnelle (modèle PREM)",
    },
    Repere {
        cle: "soleil_an",
        nom_fr: "le Soleil pendant un an",
        nom_en: "the Sun for one year",
        joules: 3.828e26 * AN,
        source: "luminosité nominale UAI 2015",
    },
    Repere {
        cle: "supernova",
        nom_fr: "une supernova (énergie d'explosion)",
        nom_en: "a supernova (explosion energy)",
        joules: 1.0e44,
        source: "ordre de grandeur usuel, 10⁵¹ erg",
    },
    Repere {
        cle: "masse_soleil",
        nom_fr: "toute la masse du Soleil convertie en énergie",
        nom_en: "the whole mass of the Sun turned into energy",
        joules: 1.787e47,
        source: "M☉c²",
    },
    Repere {
        cle: "gw150914",
        nom_fr: "ondes gravitationnelles de GW150914",
        nom_en: "gravitational waves from GW150914",
        joules: 5.4e47,
        source: "LIGO/Virgo 2016 : 3 M☉c² rayonnées",
    },
];

/// Repère le plus parlant pour une énergie : le plus grand qui ne la dépasse pas (ou le plus
/// petit de la liste), et combien de fois il y tient.
pub fn comparer(joules: f64) -> (&'static Repere, f64) {
    let mut choisi = &REPERES[0];
    for r in &REPERES {
        if r.joules <= joules {
            choisi = r;
        }
    }
    (choisi, joules / choisi.joules)
}
