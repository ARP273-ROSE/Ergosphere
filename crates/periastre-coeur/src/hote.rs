//! Machine hôte : ce qu'elle sait faire, et le réglage de départ qui en découle.
//!
//! Le réglage n'est qu'un point de départ : le régulateur du rendu l'ajuste ensuite d'après
//! les temps d'image mesurés.

use serde::Serialize;

/// Ce que le cœur a relevé sur la machine.
#[derive(Debug, Clone, Serialize)]
pub struct Hote {
    /// Système (`linux`, `windows`, `macos`…).
    pub systeme: &'static str,
    /// Architecture (`x86_64`, `aarch64`…).
    pub architecture: &'static str,
    /// Fils d'exécution disponibles pour ce processus.
    pub fils_disponibles: usize,
    /// Mémoire vive totale en Mio, si le système la donne.
    pub memoire_mio: Option<u64>,
}

/// Réglage de départ déduit de la machine.
#[derive(Debug, Clone, Serialize, PartialEq, Eq)]
pub struct Reglage {
    /// Fils de calcul du cœur (un fil est laissé à l'affichage).
    pub fils_calcul: usize,
    /// Classe de machine : 0 modeste, 1 moyenne, 2 forte.
    pub classe: u8,
}

fn memoire_mio() -> Option<u64> {
    let texte = std::fs::read_to_string("/proc/meminfo").ok()?;
    let ligne = texte.lines().find(|l| l.starts_with("MemTotal:"))?;
    let ko: u64 = ligne.split_whitespace().nth(1)?.parse().ok()?;
    Some(ko / 1024)
}

impl Hote {
    /// Relève la machine courante.
    pub fn detecter() -> Self {
        Self {
            systeme: std::env::consts::OS,
            architecture: std::env::consts::ARCH,
            fils_disponibles: std::thread::available_parallelism().map_or(1, std::num::NonZero::get),
            memoire_mio: memoire_mio(),
        }
    }

    /// Réglage de départ. Une mémoire connue par ailleurs remplace celle du relevé.
    pub fn reglage(&self, memoire_mio: Option<u64>) -> Reglage {
        let memoire = memoire_mio.or(self.memoire_mio);
        let classe = match (self.fils_disponibles, memoire) {
            (..=2, _) | (_, Some(..=3_500)) => 0,
            (..=6, _) | (_, Some(..=12_000)) => 1,
            _ => 2,
        };
        Reglage { fils_calcul: self.fils_disponibles.saturating_sub(1).clamp(1, 32), classe }
    }
}
