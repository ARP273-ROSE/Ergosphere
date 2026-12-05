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
| Voyages | accélération propre constante en espace plat : formules fermées |

## Ce qui est dessiné en vol

| Schéma | Ce qu'il montre | Exactitude |
|---|---|---|
| Cadran « vitesse totale » | (dτ/dt)² + (v/c)² = 1 pour l'observateur immobile sur place : immobile dans l'espace, on avance à c dans le temps | exact ; absent là où nul ne peut rester immobile (ergosphère, sous l'horizon) |
| Diagramme d'espace-temps | temps de Kerr-Schild en hauteur, rayon en largeur ; ligne d'univers du vaisseau ; cônes de lumière ; zones de genre temps, lumière, espace nommées | bord entrant à 45°, bord sortant de pente Δ/(r² + 2Mr + a²) : directions nulles principales, exactes ; la quadrivitesse dessinée est (u^r, u^t) |
| Trajectoire vue de dessus | projection sur le plan équatorial, avec horizon, ergosphère, orbite de la lumière, dernière orbite stable | coordonnées de Kerr-Schild : un cercle de rayon r est dessiné au rayon √(r² + a²) ; cercles valables dans le plan équatorial |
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
- **Disque d'accrétion** : mince, opaque, orbites circulaires de Kepler-Kerr exactes pour le Doppler ; profil de température de Shakura-Sunyaev (non relativiste) ; température maximale estimée pour 10 % du débit d'Eddington ; stries décoratives (±12 %). À sa vraie température (10⁵ à 10⁷ K) le disque est bleu-blanc partout : l'option « refroidi à 9 000 K » n'existe que pour voir les couleurs du Doppler.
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
| Impulsion et Doppler loin de l'astre | relativité restreinte | 10⁻⁸ |
| Voyages à 1 g (Proxima, centre galactique, Andromède) | SageMath | 12 chiffres |
| **Image rendue** : diamètre de l'ombre à r = 30 M | 174,6 px | 2 px (mesuré : 174) |
