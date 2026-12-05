//! Calcul sur tous les cœurs quand la fonction `parallele` est active, en série sinon.

/// Applique `f` à chaque élément, en parallèle si possible ; l'ordre du résultat est celui de l'entrée.
#[cfg(feature = "parallele")]
pub fn appliquer<T: Sync, R: Send>(entrees: &[T], f: impl Fn(&T) -> R + Sync + Send) -> Vec<R> {
    use rayon::prelude::*;
    entrees.par_iter().map(f).collect()
}

/// Applique `f` à chaque élément (version en série).
#[cfg(not(feature = "parallele"))]
pub fn appliquer<T: Sync, R: Send>(entrees: &[T], f: impl Fn(&T) -> R + Sync + Send) -> Vec<R> {
    entrees.iter().map(f).collect()
}
