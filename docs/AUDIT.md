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
avec la métrique complète. La carte de la Voie lactée (`outils/ciel/voie_lactee.jpg`, équirectangulaire) est convertie en cube par
`outils/ciel_cube.py` : un cube n'a pas de pôle où les méridiens convergent. À moins de 18° des pôles
galactiques (fondu jusqu'à 30°) le fond est lissé sur 0,5° puis regarni d'un grain sans direction, pour
effacer les stries en éventail de la carte d'origine ; les étoiles, elles, viennent du catalogue.

## Comparaison avec une vidéo de référence (05/12)

Vidéo « A Realistic Trip to the Center of the Milky Way in Real Time – No Cuts (4K HDR) », chaîne
*Physics - problems and solutions* (https://youtu.be/4R7VcBGVLH4). Voyage de 26 700 années-lumière à
1,61 million de g d'accélération propre, retournement à mi-parcours, vu depuis le poste d'observation.
Ses chiffres ont été refaits avec le cœur d'Ergosphère et recoupés avec SageMath :

| Grandeur | Vidéo | Ergosphère / SageMath |
|---|---|---|
| Durée à bord | 15 min et demie | 15,52 min |
| Durée au départ | 26 700 ans | 26 700,000 001 ans |
| Facteur de Lorentz au retournement | (non donné) | 2,22·10¹⁰ |
| Carburant d'une fusée à photons parfaite | 2 000 milliards de milliards de fois la masse | 1,97·10²¹ |

Ce que la vidéo montre, et où en est Ergosphère :

| Élément | Ergosphère |
|---|---|
| Mouvement hyperbolique, temps de bord et temps au départ | **Fait**, exact (formules fermées, `croisiere.rs`) |
| Aberration : le ciel se resserre vers l'avant | **Fait**, exact à tout γ |
| Décalage Doppler des étoiles (couleur et éclat) | **Fait** (corps noirs du catalogue) |
| Fond cosmologique décalé jusqu'au visible | **Fait** (corps noir à 2,7255 K × Doppler) |
| Carburant et énergie dépensée | **Fait** (énergie, et depuis le 05/12 le rapport de masse) |
| Lueur thermique des poussières de la Galaxie (≈ 19 K, infrarouge lointain) | **Fait** le 05/12 (modèle de disque, pas de carte mesurée) |
| Rayonnement radio de la Galaxie, dominant aux très grands γ | **Fait** le 05/12 (spectre moyen des pôles : plan sous-estimé) |
| Gaz ionisé opaque aux ondes radio | **En partie** : absorption moyenne du spectre de Cane, rien de propre au centre |
| Structure du centre : disque circumnucléaire, mini-spirale, amas d'étoiles, étoiles S | **Absent** |
| Galaxie en trois dimensions : les étoiles défilent, le ciel change à l'arrivée | **Absent** : le ciel est à l'infini, le même au départ et à l'arrivée |
| Éclairement absolu (lux, comparaison au plein soleil) | **Fait** le 05/12, hors étoiles |
| Modèle de l'œil (pupille, adaptation, éblouissement, traînées, vision de nuit) | **En partie** : filtre réglé sur l'éclairement et voile d'éblouissement ; le reste absent |
| Vaisseau modélisé autour de l'observateur | **Absent** (hors sujet pour la physique) |

Recoupement : calculés indépendamment, les maximums d'éclairement valent ≈ 50 lux (poussières), ≈ 11 000 lux
(fond cosmologique) et ≈ 2·10⁶ lux (radio). La vidéo annonce « un salon », « un jour couvert », puis 140 à
330 fois le plein soleil : accord sur les deux premiers, radio six à quinze fois plus faible chez nous
(spectre des pôles appliqué à tout le ciel). Détail dans `docs/PHYSIQUE.md`.

Défaut trouvé en refaisant ce voyage, et corrigé : au-delà de γ ≈ 10⁷ l'intégration pas à pas de la ligne
d'univers perdait tous ses chiffres (distance, γ et Doppler faux ; le voyage vers 3C 273 à 1 g, γ ≈ 10⁹ à
mi-parcours, était touché aussi). Un voyage se calcule désormais par les formules fermées du mouvement
hyperbolique, et le nuanceur applique l'aberration et le Doppler sans soustraction de grands nombres.
Trois tests le vérifient, dont le voyage de la vidéo.

## Audit général (05/12, après le disque relativiste)

| Domaine | Contrôle fait | Résultat |
|---|---|---|
| Physique du disque | forme fermée de Page et Thorne comparée à l'intégrale d'origine (4 rotations, 4 rayons) ; maximum du flux à 9,55 GM/c² et rendement de 5,72 % sans rotation, 32 % à a = 0,998 | conforme, tests dans `disque.rs` |
| Physique de l'image | diamètre de l'ombre à r = 30 GM/c² (`outils/controle_rendu.sh`) | 174 px pour 174,6 attendus |
| Lumière du disque | corps noir vu à la température g·T (I_ν/ν³ invariant) ; Doppler des orbites de Kepler-Kerr exactes | relu, conforme |
| Robustesse | douze lancements avec des arguments absurdes (astre inconnu, rayon négatif, infini ou non numérique, rotation 5, vitesse 2, masse négative, figure inconnue) | aucun plantage, une image rendue à chaque fois |
| Sécurité du lanceur | relecture : outil et scène lancés par liste d'arguments (jamais par un interpréteur de commandes), nombres validés et réécrits, délai et taille de sortie bornés ; mise à jour en https seul, signée | rien à corriger |
| Dépendances Rust | `cargo deny check` (failles connues, licences, sources) | advisories, bans, licenses, sources : ok |
| Parallélisme | l'image est calculée par la carte graphique, un rayon par pixel, tous en parallèle ; le processeur n'intègre qu'une trajectoire (le vaisseau) par image, quelques microsecondes | le module `parallele` et la dépendance `rayon` ne servaient à rien : retirés |
| Goulots d'étranglement | le coût est celui du nuanceur : au plus 110, 180 ou 260 pas de Runge-Kutta par pixel selon la qualité, quatre évaluations de la métrique par pas ; la résolution interne se règle seule pour tenir 45 images par seconde | disque étendu : image identique à 110 et 260 pas (18 pixels d'écart sur 1,44 million) |

Limites de réalisme qui restent, annoncées :

- Taux d'Eddington par astre (corrigé le 05/12) : M87* à 3,6·10⁻⁶ (Feng et al. 2016, arXiv:1607.08054), donc
  sans disque mince ; Cygnus X-1 à 2 % (état mou, arXiv:1107.2391 : 2,2 % pour 15 M☉ à 1,86 kpc, inchangé une
  fois ramené à 21 M☉ et 2,2 kpc) ; 3C 273 de l'ordre de 1 (10⁴⁷ erg/s pour 2,6·10⁸ M☉ donnerait même 3 : le
  disque mince y est hors de son domaine) ; TON 618 à 0,08 d'après une luminosité de seconde main (4·10⁴⁰ W).
- Exposition unique pour le disque, les étoiles et la Voie lactée (corrigé le 05/12) : avant, les étoiles
  restaient visibles à côté d'un disque des milliards de fois plus lumineux.
- Disque sans épaisseur ni turbulence ; au-delà du
  rayon où il tombe à 1 000 K le disque n'est plus montré du tout, alors qu'un gaz froid cacherait encore les
  étoiles : vu de plus loin que ce rayon, son contour sombre est net.
- Étoiles : catalogue jusqu'à la magnitude 6,5, ciel du voisinage solaire ; amplification plafonnée à 60 ;
  chaque étoile est une tache d'un pixel environ.
- Nuanceur en simple précision ; espace traité comme plat au-delà de 10⁶ GM/c².
- Fin d'intégration : un rayon est rendu au ciel à r = max(200 ; 2,5 r du vaisseau) avec sa direction du
  moment ; la déviation qui lui reste vaut (2/r)·tan(ψ/2), soit au plus un pixel environ en 4K.
- Dégradés très lents du disque : sortie sur 8 bits, tramée d'un demi-niveau depuis le 25/12.

Cadence mesurée sur carte graphique (RTX 5070 Ti, 3840×2160, pleine résolution interne, sans synchronisation
verticale) : Cygnus X-1 à r = 300, 160 images par seconde ; M87* à r = 300, 176 ; Sagittarius A* à r = 12,
47. Le cas lent est celui où l'ombre remplit l'écran : chaque rayon tourne longtemps près du trou avant de
tomber ou de repartir jusqu'à r = 200. Aucun pixel parasite, aucune couture dans les trois cas.

## Audit de l'application de bureau (25/12, version 0.2.0)

Fonctionnement, image et physique relus dans le code, puis jugés sur des captures (Sgr A*, Cygnus X-1, M87*, étoile à
neutrons, Soleil, voyage, visite, lentille, français et anglais, 1280×720 à 1920×1080).

| Constat | Suite |
|---|---|
| ← et → poussaient « de côté » : rien ne disait que l'une freine et l'autre accélère | poussée le long du mouvement calculé par le cœur |
| Poussée de départ égale à celle du sur-place : trois secondes suffisaient à être éjecté | un dixième, et une orbite en quarante secondes |
| Aucune idée de la suite : on découvrait la chute en tombant | trajectoire prévue, verdict, potentiel effectif |
| « Le nez pointe toujours vers l'astre », mais l'astre paraissait à 18° du centre à 0,3 c (aberration) | la vue regarde l'astre là où on le voit |
| Instruments affichés pendant la visite guidée | masqués |
| Ligne d'aide de 250 caractères, illisible devant un disque | boutons, et aide complète sur F1 |
| Halos, dégradés et transparences dans les schémas, étoiles visibles à travers les textes | aplats et panneaux opaques |
| Puissances écrites « 10^-7 » | exposants |
| Disque isotrope | assombrissement de Chandrasekhar, angle exact |
| Consigne « freinez au point bas » : un freinage continu fait tomber (vu en faisant piloter un test) | leçon 3 précisée : seulement autour du point bas |

Contrôles : ombre de 174 px pour 174,6 ; sur place, moteurs et courbure s'annulent à 10⁻¹⁰ près autour d'un trou noir de
rotation 0,998 ; formule radiale et vitesse mesurée égales à cinq chiffres en vol, jusque dans l'ergosphère.

Restent : piloter hors du plan de l'orbite en mode assisté ; leçons autour d'un trou noir en rotation ; disque sans
épaisseur ; cadence sur carte graphique à remesurer avec la vue recentrée (aucun rayon de plus n'est calculé).
