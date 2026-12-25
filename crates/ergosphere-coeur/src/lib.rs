//! Cœur de calcul d'Ergosphère.
//!
//! Tout est calculé en double précision et en **unités géométriques** (G = c = 1) rapportées à
//! la masse M de l'astre central : longueurs en GM/c², temps en GM/c³. Le passage aux unités
//! SI se fait aux frontières, par [`unites::Echelle`].
//!
//! Aucune dépendance à un moteur 3D : la liaison (`ergosphere-godot`) n'est qu'une traduction.

pub mod catalogue;
pub mod couleur;
pub mod croisiere;
pub mod diffus;
pub mod disque;
pub mod ecole;
pub mod energie;
pub mod hote;
pub mod integrateur;
pub mod jet;
pub mod metrique;
pub mod potentiel;
pub mod rayon_lumiere;
pub mod restreinte;
pub mod unites;
pub mod vaisseau;

/// Quadrivecteur (t, x, y, z).
pub type V4 = [f64; 4];
/// Matrice 4×4.
pub type M4 = [[f64; 4]; 4];
