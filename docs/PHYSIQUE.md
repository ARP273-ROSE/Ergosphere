# La physique d'Ergosphère : ce qui est exact, ce qui est approché, comment c'est contrôlé

Unités internes : G = c = 1, longueurs en GM/c², temps en GM/c³. Conversion SI aux frontières.

## Exact (aux erreurs d'intégration près, tolérance 10⁻¹⁰)

| Grandeur | Méthode |
|---|---|
| Espace-temps | Kerr, coordonnées de Kerr-Schild ; a = 0 donne Schwarzschild ; rotation plafonnée à 0,998 |
| Trajectoire | équation des géodésiques avec quadri-accélération de poussée, Dormand-Prince 5(4) à pas adaptatif |
| Orientation | repère de bord transporté à la Fermi-Walker (gyroscopes) : la précession géodétique en sort seule |
| Horloge de bord | temps propre |
| Horloge lointaine « calculée » | temps de Boyer-Lindquist ; diverge à l'horizon |
| Horloge lointaine « vue » | temps avancé t + r : ce qu'on lit au télescope sur une horloge placée au-dessus de soi ; fini à l'horizon (exact pour a = 0) |
| Vitesses locales | par rapport à l'observateur immobile et à la chute libre depuis l'infini (a = 0) |
| Poussée pour rester sur place | norme de la quadri-accélération de l'observateur immobile |
| Marées | −R_μανβ projeté sur le repère de bord, courbure par dérivation automatique |
| Évasion | rapidité minimale pour atteindre E = 1 par une impulsion idéalement orientée ; condition nécessaire |
| Énergie dépensée | fusée à photons parfaite : m(e^η − 1)c², η = ∫a dτ ; minimum pour toute autre fusée |
| Image | un rayon par pixel remonté par les équations de Hamilton dans Kerr-Schild |
| Aberration, Doppler, décalage gravitationnel | g = (p·u)_reçu / (p·u)_émis ; aucune formule ajoutée |
| Couleur | un corps noir décalé de g est un corps noir de température g·T (I_ν/ν³ invariant) ; table CIE 1931 |
| Fond diffus cosmologique | corps noir à 2,7255 K × g : devient visible devant à très grande vitesse |
| Constantes du mouvement | E = −u_t, L_z, constante de Carter Q |
| Trajectoire prévue | la même intégration, moteurs coupés, depuis l'état courant |
| Direction où l'on voit l'astre | rayon principal sortant de Kerr, aberration comprise ; centre l'ombre exactement sans rotation, à la largeur de l'asymétrie de l'ombre près avec |
| Voyages | accélération propre constante en espace plat : formules fermées |

## Ce qui est dessiné en vol

| Schéma | Ce qu'il montre | Exactitude |
|---|---|---|
| Cadran « vitesse totale » | (dτ/dt)² + (v/c)² = 1 pour l'observateur immobile sur place : immobile dans l'espace, on avance à c dans le temps | exact ; absent là où nul ne peut rester immobile (ergosphère, sous l'horizon) |
| Diagramme d'espace-temps | temps de Kerr-Schild en hauteur, rayon en largeur ; ligne d'univers du vaisseau ; cônes de lumière ; zones de genre temps, lumière, espace nommées | bord entrant à 45°, bord sortant de pente Δ/(r² + 2Mr + a²) : directions nulles principales, exactes ; la quadrivitesse dessinée est (u^r, u^t) |
| Trajectoire vue de dessus | projection sur le plan équatorial, avec horizon, ergosphère, orbite de la lumière, dernière orbite stable | coordonnées de Kerr-Schild : un cercle de rayon r est dessiné au rayon √(r² + a²) ; cercles valables dans le plan équatorial |
| Potentiel effectif | V₊(r), plus grande racine en E de l'équation radiale de Carter ; √[(1 − 2/r)(1 + L²/r²)] sans rotation ; rayons de rebroussement par dichotomie | exact ; sans objet sous l'horizon |
| Équation radiale | (dr/dτ)² donné par la formule et mesuré sur la trajectoire intégrée | deux calculs indépendants, écart < 10⁻⁸ |
| Courbure de l'espace | coupe de la surface de Flamm, z = √(8M(r − 2M)), et rapport « chemin réel / rayon » 1/√(1 − 2M/r) | exact sans rotation et hors de l'horizon ; non tracé sinon, et dit à l'écran ; ne représente pas le temps |
| Entraînement de l'espace | pour un trou en rotation : vitesse angulaire ω(r) d'un observateur sans moment cinétique, en tours par seconde et en fraction de celle de l'horizon | ω = 2Ma/(r³ + a²r + 2Ma²), exact dans le plan équatorial (rayon de Boyer-Lindquist) ; Ω_H = a/(2Mr₊) |
| Cours | une leçon par phase (loin, immobile, grande vitesse, près de l'astre, sous la dernière orbite stable, ergosphère, sous l'horizon, voyage), trois niveaux | texte relu contre les formules du cœur |

## Voyage accéléré

Accélération propre constante, retournement à la moitié du **temps de bord**, pas d'intégration coupés
exactement à mi-parcours et à l'arrivée : la distance parcourue tombe juste. Le vaisseau est intégré
par les mêmes équations que près d'un astre (l'espace-temps de Kerr très loin de la masse est plat).
À γ élevé le ciel entier se comprime dans un cône plus petit qu'un pixel : l'écran noir est le
résultat exact, pas un défaut. Le Doppler affiché est calculé par une forme sans soustraction
(E² − e_t² = (1 − f) + e_droite,t² + e_haut,t²), valable jusqu'aux γ de plusieurs millions.

## Approché, et annoncé comme tel

- **Astres à surface** (Soleil, naine blanche, étoile à neutrons) : extérieur de Schwarzschild, rotation négligée ; surface de température uniforme, assombrissement centre-bord d'Eddington.
- **Disque d'accrétion** : mince, opaque, orbites circulaires de Kepler-Kerr exactes pour le Doppler ; flux de chaque anneau donné par la forme fermée de Page et Thorne (1974, éq. 15n) du modèle de Novikov et Thorne (1973), rotation comprise : F = 3GMṀ/(8πr³)·Φ, nul à la dernière orbite stable, T = (F/σ)^¼ ; débit fixé par la luminosité de chaque astre en fraction d'Eddington (champ `eddington` du catalogue : Cygnus X-1 0,02 dans l'état mou ; 3C 273 ≈ 1, à la limite de validité du disque mince ; TON 618 0,08, de seconde main ; M87* 3,6·10⁻⁶, donc pas de disque mince) avec le rendement de l'orbite (5,7 % sans rotation, 32 % à a = 0,998) ; forme fermée vérifiée contre l'intégrale d'origine (test `forme_fermee_egale_integrale`). Aucun habillage. Le disque est suivi jusqu'au rayon où il tombe à 1 000 K (`rayon_visible`), au-delà duquel il ne donne plus de lumière visible : pas de bord conventionnel. **Exposition unique** : toute l'image partage une exposition, `_log_cd` = log₁₀ de la luminance (cd/m²) rendue à 1 ; corps noirs en cd/m² (table + 7,910348), photographie de la Voie lactée à 2,5·10⁻³ cd/m² pour la valeur 1, étoile de magnitude V à 2,54·10⁻⁶·10^(−0,4 V) lux divisés par l'angle solide de sa tache. Réglée sur le plus brillant en vue, décalable à la main (O, P). À sa vraie température (10⁵ à 10⁷ K) le disque est bleu-blanc partout : l'option « refroidi à 9 000 K » n'existe que pour voir les couleurs du Doppler. Luminance selon l'angle : loi de Chandrasekhar I ∝ 1 + 2,06 μ d'une atmosphère qui diffuse (électrons libres), à flux égal ; valable pour les parties chaudes, seulement indicative loin du centre où l'absorption domine.
- **Ciel**, en deux couches, comme chez Riazuelo (arXiv:1511.06025) :
  - *étoiles* : 9 096 points du Bright Star Catalogue (direction, éclat, température tirée de B−V). Une étoile reste un point ; son éclat est multiplié par le rapport entre l'angle solide d'un pixel au repos et celui qu'il couvre réellement sur le ciel (amplification gravitationnelle et aberration, calculées par différence entre pixels voisins, plafonnées à 60), et sa couleur est celle d'un corps noir à g·T. Limites : une étoile par case du ciel (les plus faibles d'un amas serré sont perdues), pas d'étoiles au-delà de la magnitude 6,5 à 7, images d'ordre élevé collées à l'ombre non résolues.
  - *fond diffus* : carte NASA de la Voie lactée sans étoiles, lissée, traitée comme un corps noir dont la température est déduite de la couleur ; brillance de surface conservée, donc étirée en arcs près de l'anneau d'Einstein. Ciel et corps brillants sont exposés séparément.
- **Simple précision dans le nuanceur** : suffisant pour l'image ; le grain au ras de l'ombre est la divergence logarithmique de la déviation.
- **Horloge « vue »** pour a ≠ 0 : exacte sur l'axe seulement.
- **Voyages lointains** : l'expansion de l'univers n'est pas prise en compte (drapeau `expansion_negligee_a_tort` au-delà de quelques centaines de millions d'années-lumière).
- **Rotation non mesurée** de Sgr A*, 3C 273, TON 618 : valeurs d'illustration, réglables.

## Contrôles (`outils/cargo.sh test`, `verif/verif.sage`, `outils/controle_rendu.sh`)

| Contrôle | Référence | Écart admis |
|---|---|---|
| g·g⁻¹ = 1 | identité | 10⁻¹³ |
| Tenseur de Ricci nul (a = 0 ; 0,5 ; 0,998) | solution du vide | 10⁻¹¹ |
| Invariant de Kretschmann, Schwarzschild et Kerr | formules fermées | 10⁻⁹ |
| Orbite circulaire : période, énergie, moment, ralentissement | formules fermées | 10⁻⁸ |
| Précession géodétique par orbite | 2π(1 − √(1 − 3M/r)) | 10⁻⁶ |
| Constantes du mouvement en Kerr, repère orthonormé | conservation | 10⁻⁷ |
| Chute radiale : temps propre jusqu'à l'horizon puis la singularité | formule fermée | 10⁻⁷ |
| Sur-place sous poussée, horloge, vitesse de libération | M/(r²√(1 − 2M/r)), √(2M/r) | 10⁻⁸ |
| Marées immobile et en chute, jusque sous l'horizon | 2M/r³, −M/r³ | 10⁻⁹ |
| Horloge lointaine vue à la traversée de l'horizon | rythme ½ | 10⁻¹² |
| Équations du nuanceur contre la dérivation automatique | identité | 10⁻¹² |
| Ombre de Schwarzschild | b = √27 M | 2·10⁻³ |
| Ombre de Kerr, côtés prograde et rétrograde | 3√r_ph ∓ a | 3·10⁻³ |
| Déviation de la lumière, b = 100 M | 4M/b + 15πM²/4b² | 10⁻² |
| Équation de Carter contre la trajectoire (a = 0 ; 0,6 ; 0,998, orbites inclinées) | (dr/dτ)² | 10⁻⁸ |
| Points de rebroussement contre les extrêmes de la trajectoire | E = V₊(r) | 2·10⁻³ (pas des points) |
| Aberration de l'astre en orbite | sin δ = v | 10⁻⁹ |
| Assombrissement du disque : flux conservé | ∫ I μ dμ = ½ | 10⁻⁷ |
| École : chaque leçon de poussée réussie par son geste | but atteint | temps borné |
| Impulsion et Doppler loin de l'astre | relativité restreinte | 10⁻⁸ |
| Voyages à 1 g (Proxima, centre galactique, Andromède) | SageMath | 12 chiffres |
| **Image rendue** : diamètre de l'ombre à r = 30 M | 174,6 px | 2 px (mesuré : 174) |

## Lumières diffuses du ciel à très grande vitesse

Au repos, trois lumières remplissent le ciel sans que l'œil les voie. Vues avec un décalage Doppler
D = ν_reçue/ν_émise, elles gardent I_ν/ν³ : leur intensité devient D³ I(ν/D), intégrée ensuite sur la
sensibilité de l'œil (CIE 1931). Code : `crates/ergosphere-coeur/src/diffus.rs`.

| Source | Modèle au repos | Origine |
|---|---|---|
| Fond cosmologique | corps noir à 2,7255 K, isotrope | Fixsen 2009 |
| Poussières de la Galaxie | I_ν = τ₃₅₃ (ν/353 GHz)^β B_ν(T), T = 19,7 K, β = 1,62 ; τ₃₅₃ = 7,0·10⁻²⁷ cm² × N_H | Planck 2013 XI (moyennes du ciel) |
| Colonne d'hydrogène N_H | disque exponentiel : 0,9 cm⁻³ au Soleil, échelles 4,5 kpc en rayon et 0,11 kpc en hauteur | **MODÈLE** calé sur 3·10²⁰ cm⁻² aux pôles et A_V ≈ 30 à 40 vers le centre |
| Radio | I = 2,48·10⁻²⁰ ν^−0,52 (1 − e^−τ)/τ + 1,06·10⁻²⁰ ν^−0,80 e^−τ W m⁻² Hz⁻¹ sr⁻¹, τ = 5,0 ν^−2,1, ν en MHz | Cane 1979 (spectre moyen des pôles), appliqué à tout le ciel : **MODÈLE** |

Un corps noir modifié décalé reste un corps noir modifié, de température D·T et d'opacité multipliée par
D^−β : les poussières s'allument vers D ≈ 100, culminent, puis s'effacent. Le terme (1 − e^−τ)/τ du spectre
radio est l'absorption par le gaz ionisé de la Galaxie : en deçà de 3 MHz environ le ciel radio s'éteint,
ce qui borne l'éclat aux vitesses extrêmes.

**Éclairement.** Pour une surface tournée vers l'avant, E = ∫ L(D) cos θ′ dΩ′ avec
D = 1/(γ(1 − β cos θ′)), intégré en ln D. Résultats (cap sur le centre galactique) : poussières ≈ 50 lux
vers γ ≈ 300, fond cosmologique ≈ 11 000 lux vers γ ≈ 7 000, radio ≈ 2·10⁶ lux (une vingtaine de fois le
plein soleil, pris à 10⁵ lux) vers γ ≈ 4·10⁸. Les deux premiers recoupent une vidéo de référence qui annonce
« un salon » puis « un jour couvert » ; pour la radio elle annonce 140 à 330 fois le soleil : l'écart vient
de ce que le spectre des pôles sous-estime le plan de la Galaxie.

**Rendu.** La valeur 1 de l'image de la Voie lactée est prise égale à 2,5·10⁻³ cd/m² (convention, à un
facteur 2 près). Le filtre du ciel suit l'éclairement, comme un œil qui s'adapte. Autour de la tache, un
voile d'éblouissement de luminance 10·E/θ² (E en lux, θ en degrés ; Stiles-Holladay, repris par la CIE).

**Limites.** Pas de carte mesurée des poussières ni du ciel radio ; pas de raies du gaz ; l'éclairement
ne compte pas les étoiles ; le reste du modèle de l'œil (pupille, adaptation lente, images rémanentes)
n'est pas fait ; le ciel reste celui du voisinage du Soleil pendant tout le trajet.

## Lentille gravitationnelle (scène à part)

Lentille mince en champ faible : chaque point θ de l'écran est relié au point β du plan de la source par
β = θ − α(θ), et la brillance de surface est conservée, I(θ) = I_source(β). Angles en rayons d'Einstein.

- **Lentille** : ellipsoïde isotherme singulier de rapport d'axes q (Kormann, Schneider et Bartelmann 1994),
  α = (√q/√(1−q²)) · (atan(√(1−q²)·x/ψ), atanh(√(1−q²)·y/ψ)), ψ = √(q²x² + y²). Contrôle numérique :
  div α = 2κ avec κ = √q/(2ψ) à 10⁻¹⁰ près, rotationnel nul.
- **Courbe critique** : κ = 1/2, soit l'ellipse q²x² + y² = q ; son image est la caustique (astroïde). La coupure
  est l'image de θ → 0. Nombre d'images : 1 dehors, 2 dans la coupure, 4 dans la caustique.
- **Approché** : profil de masse idéalisé (ni cœur, ni cisaillement extérieur réglable, ni microlentilles) ;
  quasar, galaxie hôte et champ de galaxies sont dessinés, pas des données. Référence réelle citée :
  Q2237+0305 (Huchra et al. 1985), z = 0,039 et 1,695, images dans 1,8″.
