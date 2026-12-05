# Audit préalable (décembre 2026)

## 1. Ce qui existe déjà

| Logiciel | Ce qu'il fait | Ce qui manque pour l'objectif |
|---|---|---|
| Kerbal Space Program (+ Principia) | pilotage, orbites newtoniennes, budget de Δv | aucune relativité : ni horloges, ni optique, ni trou noir |
| Universe Sandbox | N corps newtonien, collisions | pas de relativité générale, pas de pilotage |
| SpaceEngine | univers entier, trous noirs avec mirage gravitationnel | code fermé ; déplacement non physique (pas d'accélération propre, pas de temps propre, pas d'énergie) |
| Celestia, Stellarium | planétariums | pas de dynamique relativiste |
| *A Slower Speed of Light* (MIT, bibliothèque OpenRelativity, Unity) | Doppler, aberration, à vitesse de la lumière abaissée | relativité restreinte seule, pas de vaisseau, plus maintenu |
| *Real Time Relativity* (ANU), *Velocity Raptor* | relativité restreinte pédagogique | idem |
| GYOTO, GRay2, Odyssey, Blacklight | tracé de rayons de recherche dans Kerr (GRay2 : Kerr-Schild cartésien sur carte graphique) | outils d'astrophysiciens : pas de pilotage, pas d'instruments de bord, pas temps réel interactif |
| DNGR (film *Interstellar*) | images de référence d'un trou noir en rotation | interne à un studio, heures par image |
| Films de Riazuelo, pages de Hamilton (JILA) | chute dans un trou noir, calculée correctement | vidéos : on ne pilote pas |
| Toile (même auteur) | 60 ateliers RR / RG / MQ dans le navigateur, dont une promenade près d'un trou noir | ateliers séparés, simple précision, pas de vol continu ni d'énergies |

**Constat** : chaque brique existe quelque part, jamais ensemble. Je n'ai trouvé aucun logiciel libre qui permette de
*piloter* un vaisseau dont la trajectoire, les horloges, les forces de marée, le budget d'énergie et
l'image vue par le hublot sortent des **mêmes** équations exactes.

## 2. Ce qui se calcule sur un ordinateur personnel, et ce qui demande un supercalculateur

| Calcul | Machine | Raison |
|---|---|---|
| Trajectoire d'un vaisseau ou d'un photon autour d'un astre connu (Schwarzschild, Kerr) | PC, temps réel | l'espace-temps est une formule ; un pas de calcul coûte une microseconde |
| Image déformée par un trou noir | PC, temps réel sur carte graphique | un rayon par pixel, tous indépendants |
| Horloges, marées, Doppler, énergies | PC, instantané | formules exactes |
| Ondes gravitationnelles loin de la source, spirale lente de deux astres, vibration finale | PC, instantané | développements analytiques (post-newtonien, modes quasi normaux) |
| Signal complet d'une fusion de trous noirs | PC, secondes | modèles ajustés sur des simulations déjà faites ; catalogue public SXS |
| **Résoudre** les équations d'Einstein pendant une fusion | supercalculateur, semaines à mois | l'espace-temps est l'inconnue : équations non linéaires couplées sur une grille 3D |
| Fusion d'étoiles à neutrons, disques turbulents magnétisés | supercalculateur, millions d'heures-cœur | matière, champ magnétique, neutrinos en plus |

Conséquence : autour d'**un** astre, Ergosphère calcule tout exactement et en direct. Une fusion ne
pourra être que *rejouée* à partir de résultats publiés, avec une géométrie approchée et annoncée
comme telle (voir `PROGRESSION.md`, étapes suivantes).

## 3. Sources consultées

- GRay2, intégrateur de géodésiques en Kerr-Schild cartésien : https://arxiv.org/abs/1706.07062
- GRay : https://arxiv.org/abs/1303.5057 — Blacklight : https://arxiv.org/abs/2203.15963
- James, von Tunzelmann, Franklin, Thorne, *Gravitational lensing by spinning black holes in astrophysics, and in the movie Interstellar* : https://arxiv.org/abs/1502.03808
- *A Slower Speed of Light* : https://gamelab.mit.edu/games/a-slower-speed-of-light/
- Godot 4.6 : https://godotengine.org/releases/4.6/ — godot-rust : https://github.com/godot-rust/gdext
- Bevy : https://bevy.org/news/
- Carte du ciel : NASA/Goddard Space Flight Center Scientific Visualization Studio, *Deep Star Maps 2020*, https://svs.gsfc.nasa.gov/4851 (domaine public)
- Étoiles : *Bright Star Catalogue*, 5e édition, Hoffleit et Warren 1991, http://tdc-www.harvard.edu/catalogs/bsc5.html
- Rendu des étoiles en points (et non en image déformée) : A. Riazuelo, *Seeing relativity I*, https://arxiv.org/abs/1511.06025
- Thèses de Weiskopf (2001) et Zahn (2008), Tübingen, sur la visualisation de la relativité.

## Limite numérique du nuanceur (05/12)

Le nuanceur calcule en simple précision. Au-delà de r = 10⁶ GM/c², il traite l'espace comme plat : la
déviation de la lumière y est inférieure à 4/r = 4·10⁻⁶ rad (moins d'un centième de pixel), et les termes en
r⁴ de la métrique dépasseraient 3·10³⁸. La trajectoire du vaisseau, elle, reste calculée en double précision
avec la métrique complète. Les deux calottes polaires de la carte de la Voie lactée (à moins de 24° des pôles galactiques, plein effet
sous 12°) sont lissées sur 0,7° pour supprimer les stries en étoile de la projection d'origine : on y perd le
grain fin du fond diffus, pas les étoiles, qui viennent du catalogue.
