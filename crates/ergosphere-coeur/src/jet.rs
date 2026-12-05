//! Dérivation automatique : nombres portant leurs dérivées par rapport à (x, y, z).
//!
//! La métrique n'est écrite qu'une fois, pour un type `Reel` quelconque ; l'évaluer sur des
//! [`Jet1`] donne ses dérivées premières exactes (symboles de Christoffel), sur des [`Jet2`]
//! ses dérivées secondes (courbure, marées). Aucune différence finie nulle part.

use std::ops::{Add, Div, Mul, Neg, Sub};

/// Nombre sur lequel la métrique sait s'évaluer.
pub trait Reel:
    Copy + Add<Output = Self> + Sub<Output = Self> + Mul<Output = Self> + Div<Output = Self> + Neg<Output = Self>
{
    /// Constante (dérivées nulles).
    fn cst(v: f64) -> Self;
    /// Racine carrée.
    fn racine(self) -> Self;
    /// Valeur.
    fn val(self) -> f64;
}

impl Reel for f64 {
    fn cst(v: f64) -> Self {
        v
    }
    fn racine(self) -> Self {
        self.sqrt()
    }
    fn val(self) -> f64 {
        self
    }
}

/// Valeur et gradient.
#[derive(Debug, Clone, Copy)]
pub struct Jet1 {
    /// Valeur.
    pub v: f64,
    /// Dérivées premières.
    pub d: [f64; 3],
}

impl Jet1 {
    /// Variable indépendante numéro `i`.
    pub fn variable(v: f64, i: usize) -> Self {
        let mut d = [0.0; 3];
        d[i] = 1.0;
        Self { v, d }
    }
    fn chaine(self, f: f64, f1: f64) -> Self {
        Self { v: f, d: [f1 * self.d[0], f1 * self.d[1], f1 * self.d[2]] }
    }
}

impl Add for Jet1 {
    type Output = Self;
    fn add(self, o: Self) -> Self {
        Self { v: self.v + o.v, d: [self.d[0] + o.d[0], self.d[1] + o.d[1], self.d[2] + o.d[2]] }
    }
}
impl Sub for Jet1 {
    type Output = Self;
    fn sub(self, o: Self) -> Self {
        Self { v: self.v - o.v, d: [self.d[0] - o.d[0], self.d[1] - o.d[1], self.d[2] - o.d[2]] }
    }
}
impl Neg for Jet1 {
    type Output = Self;
    fn neg(self) -> Self {
        Self { v: -self.v, d: [-self.d[0], -self.d[1], -self.d[2]] }
    }
}
impl Mul for Jet1 {
    type Output = Self;
    fn mul(self, o: Self) -> Self {
        let mut d = [0.0; 3];
        for i in 0..3 {
            d[i] = self.d[i] * o.v + self.v * o.d[i];
        }
        Self { v: self.v * o.v, d }
    }
}
impl Div for Jet1 {
    type Output = Self;
    #[allow(clippy::suspicious_arithmetic_impl)]
    fn div(self, o: Self) -> Self {
        let inv = 1.0 / o.v;
        self * o.chaine(inv, -inv * inv)
    }
}
impl Reel for Jet1 {
    fn cst(v: f64) -> Self {
        Self { v, d: [0.0; 3] }
    }
    fn racine(self) -> Self {
        let s = self.v.sqrt();
        self.chaine(s, 0.5 / s)
    }
    fn val(self) -> f64 {
        self.v
    }
}

/// Valeur, gradient et hessienne.
#[derive(Debug, Clone, Copy)]
pub struct Jet2 {
    /// Valeur.
    pub v: f64,
    /// Dérivées premières.
    pub d: [f64; 3],
    /// Dérivées secondes (matrice symétrique).
    pub h: [[f64; 3]; 3],
}

impl Jet2 {
    /// Variable indépendante numéro `i`.
    pub fn variable(v: f64, i: usize) -> Self {
        let mut d = [0.0; 3];
        d[i] = 1.0;
        Self { v, d, h: [[0.0; 3]; 3] }
    }
    fn chaine(self, f: f64, f1: f64, f2: f64) -> Self {
        let mut d = [0.0; 3];
        let mut h = [[0.0; 3]; 3];
        for i in 0..3 {
            d[i] = f1 * self.d[i];
            for j in 0..3 {
                h[i][j] = f1 * self.h[i][j] + f2 * self.d[i] * self.d[j];
            }
        }
        Self { v: f, d, h }
    }
}

impl Add for Jet2 {
    type Output = Self;
    fn add(self, o: Self) -> Self {
        let mut r = self;
        r.v += o.v;
        for i in 0..3 {
            r.d[i] += o.d[i];
            for j in 0..3 {
                r.h[i][j] += o.h[i][j];
            }
        }
        r
    }
}
impl Neg for Jet2 {
    type Output = Self;
    fn neg(self) -> Self {
        let mut r = self;
        r.v = -r.v;
        for i in 0..3 {
            r.d[i] = -r.d[i];
            for j in 0..3 {
                r.h[i][j] = -r.h[i][j];
            }
        }
        r
    }
}
impl Sub for Jet2 {
    type Output = Self;
    fn sub(self, o: Self) -> Self {
        self + (-o)
    }
}
impl Mul for Jet2 {
    type Output = Self;
    fn mul(self, o: Self) -> Self {
        let mut d = [0.0; 3];
        let mut h = [[0.0; 3]; 3];
        for i in 0..3 {
            d[i] = self.d[i] * o.v + self.v * o.d[i];
            for j in 0..3 {
                h[i][j] = self.h[i][j] * o.v + self.d[i] * o.d[j] + self.d[j] * o.d[i] + self.v * o.h[i][j];
            }
        }
        Self { v: self.v * o.v, d, h }
    }
}
impl Div for Jet2 {
    type Output = Self;
    #[allow(clippy::suspicious_arithmetic_impl)]
    fn div(self, o: Self) -> Self {
        let inv = 1.0 / o.v;
        self * o.chaine(inv, -inv * inv, 2.0 * inv * inv * inv)
    }
}
impl Reel for Jet2 {
    fn cst(v: f64) -> Self {
        Self { v, d: [0.0; 3], h: [[0.0; 3]; 3] }
    }
    fn racine(self) -> Self {
        let s = self.v.sqrt();
        self.chaine(s, 0.5 / s, -0.25 / (s * self.v))
    }
    fn val(self) -> f64 {
        self.v
    }
}
