# Décisions et raisons

## 1. Qui calcule quoi

| Fonction | Outil | Pourquoi |
|---|---|---|
| Trajectoire du vaisseau, repère de bord, horloges, marées, énergies | **Rust**, double précision | près d'un horizon ou à γ = 10⁶ la simple précision ne suffit pas ; pas d'erreur mémoire ; courses entre fils refusées à la compilation |
| Un rayon lumineux par pixel | **nuanceur GLSL** sur la carte graphique | des millions de géodésiques indépendantes par image : c'est exactement le travail d'une carte graphique |
| Fenêtre 3D, clavier, instruments | **Godot 4.6** + GDScript | moteur libre, trois systèmes, rendu « compatibilité » (OpenGL 3.3) qui tourne aussi sur une machine ancienne ; aucune physique dans le script |
| Lanceur, installeur, mises à jour, rapports | **Python / PyQt6**, kit commun | standard des applications de l'auteur |

Le nuanceur et le cœur portent **les mêmes équations** : `rayon_lumiere.rs` est la référence en
double précision, le nuanceur en est la copie ligne pour ligne, et `outils/controle_rendu.sh`
mesure le résultat dans l'image.

## 2. Rust plutôt que C++

Même vitesse. Rust refuse à la compilation les lectures hors bornes, les usages après libération
et les courses entre fils ; `unsafe` est interdit dans tout le projet sauf la ligne d'entrée de
l'extension, imposée par godot-rust. Les dépendances sont peu nombreuses (34 paquets en tout,
3 directes : `serde`, `rayon`, `godot`) et contrôlées par `cargo deny` (licences, sources) et
`cargo audit` (failles connues). Aucun C++ : il n'y a pas d'existant à reprendre.

## 3. Godot plutôt que Bevy, wgpu nu, Unreal ou Unity

- L'image est un rectangle plein écran peint par un nuanceur : le moteur n'apporte que la fenêtre,
  le clavier, le texte et l'export. Godot fait cela sur les trois systèmes, sans licence.
- Bevy (tout en Rust) change d'interface à chaque version (0.18 en janvier, 0.19 en juin, 0.20 en
  octobre 2026) : coût d'entretien sans gain ici.
- wgpu nu : il faudrait réécrire texte, entrées, export et installeurs.
- Le cœur **ne dépend pas de Godot** ; la liaison (`crates/ergosphere-godot`) fait 250 lignes.

## 4. Coordonnées de Kerr-Schild

Les coordonnées usuelles (Schwarzschild, Boyer-Lindquist) deviennent singulières à l'horizon : on
ne peut pas y suivre un vaisseau qui tombe. Les coordonnées de Kerr-Schild cartésiennes
traversent l'horizon, n'ont pas de singularité sur l'axe, et couvrent Schwarzschild (a = 0) et
Kerr avec une seule formule. C'est aussi le choix de GRay2 et de Blacklight.

## 5. Dérivation automatique

La métrique n'est écrite qu'**une fois** (`metrique.rs`). Ses dérivées premières (Christoffel) et
secondes (courbure, marées) sont obtenues par des nombres qui portent leurs dérivées (`jet.rs`),
donc exactes à la précision machine, sans aucune différence finie et sans formule recopiée.

## 6. S'adapter à la machine

- `ergosphere hote` relève fils et mémoire, en déduit une classe 0/1/2 → nombre de pas par rayon
  (110 / 180 / 260).
- En vol, un régulateur vise 45 images par seconde en changeant la **définition** de l'image
  calculée (de 30 % à 100 % de la fenêtre), jamais la physique.
- Le cœur n'a besoin que d'un fil pour le vaisseau ; `rayon` sert aux lots de rayons du cœur
  (contrôles, futures cartes d'ombre). Aucun jeu d'instructions particulier n'est exigé :
  sur le projet voisin, AVX2 mesuré n'apportait rien.

**Mesuré** (processeur 6 cœurs sans carte graphique, rendu logiciel) : 14 images/s en 800 × 450.
Sur carte graphique : **non mesuré** — à faire sur le PC.

## 7. Licence : MIT. Carte du ciel : NASA, domaine public.
