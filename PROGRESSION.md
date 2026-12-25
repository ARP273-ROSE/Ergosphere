# Progression d'Ergosphère

**REPRENDRE ICI (05/12/2026)** : première journée. Dépôt **local seulement** (branche `main`), rien sur
GitHub : créer le dépôt distant est une décision de l'utilisateur (privé d'abord, comme l'application sœur).

## Où on en est

- **Cœur Rust** (`crates/ergosphere-coeur`) : Kerr en Kerr-Schild, vaisseau avec poussée et repère de
  Fermi-Walker, instruments (horloges, vitesses, marées, évasion), voyages à accélération constante,
  énergies comparées, catalogue (9 astres, 7 destinations), couleur du corps noir, rayons lumineux.
  **19 tests verts**, clippy sans avertissement, `cargo deny` et `cargo audit` sans alerte.
- **Outil** `ergosphere` : `hote`, `astres`, `situation`, `voyage` (JSON).
- **Scène de vol** (`jeu/`, Godot 4.6, rendu compatibilité) : nuanceur à un rayon par pixel, disque,
  surface, ciel NASA décalé, fond cosmologique, instruments bilingues, régulateur de définition.
- **Schémas en vol** (demande du 05/12 : « la physique doit s'afficher ») : cadran « vitesse totale :
  toujours c » et diagramme d'espace-temps avec cônes de lumière qui basculent (`jeu/scripts/schemas.gd`) ;
  **cours par phase** sur trois niveaux, FR/EN (`jeu/scripts/cours.gd`, touche N).
- **Mode voyage** (`--croisiere=CLE --g=G`) : accélération, retournement automatique, temps compressé
  (trajet ≈ 40 s réelles), arrivée près de l'astre s'il est au catalogue. Essayé : 3C 273 à 1 g
  (γ = 5,5 millions), Sirius à 1000 g jusqu'à l'arrivée sur Sirius B.
- **Ciel en deux couches** (remarque du 05/12, méthode Riazuelo) : étoiles ponctuelles du Bright Star
  Catalogue (`outils/etoiles.py` → `jeu/ciel/etoiles.bin`), éclat amplifié sans étirement ; Voie lactée
  diffuse NASA sans étoiles (`jeu/ciel/voie_lactee.jpg`, lissée). L'ancienne photo du ciel entier est retirée.
- **Contrôle de l'image** : `outils/controle_rendu.sh` → ombre de 174 px pour 174,6 attendus.
- **Contrôle indépendant** : `verif/verif.sage` (voyages à 12 chiffres, orbites de photons de Kerr).
- **Lanceur PyQt6 et kit** : voir la section « Lanceur » plus bas.
- Documents : `docs/AUDIT.md` (existant, PC ou supercalculateur), `docs/DECISIONS.md`,
  `docs/PHYSIQUE.md` (exact / approché / contrôles), `docs/captures/`.

## Vérifié, et comment

| Quoi | Comment |
|---|---|
| Physique du cœur | `outils/cargo.sh test` : 19 contrôles contre des formules fermées (liste dans `docs/PHYSIQUE.md`) |
| Équations du nuanceur | même formules que `rayon_lumiere.rs`, lui-même contrôlé contre la dérivation automatique ; ombre mesurée dans l'image |
| Scènes | captures sans carte graphique (rendu logiciel) : Sgr A*, M87*, Cygnus X-1 (a = 0,998), étoile à neutrons, Soleil, vol à γ = 10, chute sous l'horizon |
| Valeurs SI | Soleil à 2,2 millions de km : 27,05 m/s², 245 km/s, horloge à 1 − 10⁻⁶ |

### Essai sur PC Windows avec carte graphique (05/12, mené par une session sur le PC)

- L'exécutable Windows démarre sans erreur (bibliothèque, nuanceur, OpenGL), lancé depuis le partage réseau.
  Piège : le partage refuse de lancer un fichier sans droit d'exécution (`outils/essai_windows.sh` le pose).
- Cadence en 3840 × 2130, pleine définition, sans synchronisation verticale, carte RTX 5070 Ti :
  Sgr A* qualité 2 : 120 images/s (valeur ronde, sans doute un plafond) ; Cygnus X-1 a = 0,998 : 67 à 70 en
  qualité 2, 106 en qualité 0. Le régulateur n'a jamais eu à réduire la définition.
- Valeurs lues à l'écran recoupées : 0,3162 c = 1/√10 et rythme × 1,15 à r = 12.
- Défauts trouvés et corrigés le jour même : **ciel entièrement noir pendant un voyage** (les puissances de r
  dépassaient la capacité des nombres en simple précision à 10¹¹ GM/c² ; au-delà de 10⁶ GM/c² l'espace est
  maintenant traité comme plat) ; stries au pôle de la carte de la Voie lactée (calottes polaires de la carte lissées) ; étiquettes des schémas qui sortaient du cadre ; graduations qui se chevauchaient ;
  ligne d'aide illisible devant un disque brillant (contour sombre).
- Reste à revoir par un œil humain : pilotage au clavier, le disque vu de très près (grand aplat bleu pâle
  strié), le panneau de gauche qui cache une partie de l'ombre.

### Comparaison avec une vidéo de référence (05/12)

Tableau complet dans `docs/AUDIT.md`. Ses chiffres (15,5 min de bord pour 26 700 années-lumière à
1,61 million de g, carburant 2·10²¹ fois la masse) sont retrouvés par le cœur et par SageMath. En refaisant
ce voyage : l'intégration pas à pas était fausse au-delà de γ ≈ 10⁷ → un voyage passe maintenant par
`crates/ergosphere-coeur/src/croisiere.rs` (formules fermées) et par un chemin dédié du nuanceur.
En croisière, les flèches tournent le regard ; la poussée reste sur l'axe du trajet (pilote automatique).
Ajouté ensuite le même jour (`diffus.rs`) : poussières, radio et fond cosmologique en unités absolues,
éclairement en lux, voile d'éblouissement, ciel orienté vers la vraie direction de la destination.
Manquent encore : carte mesurée des poussières et du ciel radio, structure du centre galactique, Galaxie en
trois dimensions, reste du modèle de l'œil.

Essais du 05/12 sur le PC (RTX 5070 Ti) après ces ajouts : voyage au centre galactique suivi jusqu'à
γ = 4·10⁹ et au freinage, valeurs cohérentes avec les formules ; lumières diffuses et halo rendus comme ici ;
voyage vers 3C 273 avec un ciel différent (plan galactique rejeté en arc). Le motif en éventail au pôle de la carte du ciel a demandé quatre essais ; solution retenue : carte en cube
(`outils/ciel_cube.py`), vérifiée ici, à revoir une fois sur le PC.

## PAS vérifié

- **Pilotage au clavier** : jamais essayé à la main (seulement par arguments de départ).
- Vue de l'intérieur de l'horizon : l'image n'a pas été comparée à une référence publiée
  (Hamilton, Riazuelo). Le noir vers l'avant et le ciel rougi vers l'arrière sont plausibles, sans plus.
- macOS : rien de construit ni d'essayé. Paquets d'installation : pas construits.
- Astres à surface : rotation négligée (Schwarzschild). Disque : profil non relativiste.

## Suite, dans l'ordre

1. Essai sur le PC : fait le 05/12 (voir plus haut). Reste l'essai de pilotage à la main.
2. Manuel PDF LaTeX (format maison, FR + EN, captures réelles) : exigé par le standard, **pas commencé**.
3. Dépôt GitHub privé + contrôle continu **Linux seul** (dépôt privé : Windows ×2, macOS ×10 en minutes).
4. Export Godot et construction des trois systèmes (workflow du kit), publication 0.1.0 en brouillon.
5. Schémas : faits le 05/12 — vue de dessus, courbure de l'espace (Flamm), genres nommés sur le cône
   (touche G : deux vues puis masqué ; `--schema=1|2`). Tracé vectoriel lissé et police du lanceur (demande du 05/12 :
   « jolis, finesse »), courbe d'entraînement de l'espace quand le trou tourne. Reste : plongement pour
   a ≠ 0, choix `--schema` dans le lanceur. Écran dense : l'interface s'étire déjà avec la fenêtre (réglage
   du projet, base 1600 × 900) ; depuis le 05/12 le ciel est calculé en pixels réels de la fenêtre
   (avant : plafonné à 1600 × 900 puis agrandi). Vérifié en 3840 × 2160 en rendu logiciel.
   Voyage : marquer le point de retournement, afficher l'horizon de Rindler, étoiles ponctuelles pour
   voir le ciel se comprimer plus longtemps. Cours : le relier aux pages des volumes de cours.
5 bis. Pilotage : pilote automatique (tenir une orbite, sur-place), tracé de la trajectoire passée et
   prévue (carte en coupe avec horizon, ISCO, orbite de photons), poussée dans les six directions.
6. Physique : observateurs de moment cinétique nul pour Kerr ; profil de disque de Novikov-Thorne ;
   étoiles ponctuelles du catalogue (flux en g² × amplification) ; rotation des étoiles à neutrons.
7. Voyage au long cours : mode « croisière » (espace plat) entre deux astres, puis expansion de
   l'univers (ΛCDM : horizon des événements cosmologique, galaxies inatteignables).
8. Ondes gravitationnelles et fusion : rejouer GW150914 (catalogue public SXS ou modèle de
   substitution), géométrie approchée et étiquetée ; voir `docs/AUDIT.md` § 2.
9. Visualisation de l'espace-temps lui-même : cônes de lumière locaux, grille de l'espace entraîné
   (Kerr), diagramme de plongement.

## Commandes

```sh
chown -R 3000:3000 .                       # avant tout cargo (fichiers créés en root)
outils/cargo.sh test                       # physique
outils/cargo.sh clippy --workspace --all-targets
outils/cargo.sh deny check && outils/cargo.sh audit
outils/construire_jeu.sh                   # liaison Rust → jeu/bin
outils/controle_rendu.sh                   # ombre mesurée dans l'image
outils/captures.sh                         # refait docs/captures
godot --path jeu -- --astre=cygnus_x1 --depart=orbite --r0=10 --disque=froid
```

`outils/local.env` (non versionné) donne à `cargo.sh` les chemins de l'hôte quand Docker est piloté
depuis un conteneur. L'image Docker `cimes-rust` est partagée avec l'application sœur.

## Pièges rencontrés

- Rayons remontés vers l'horizon : l'impulsion diverge, un pas fixé en paramètre affine saute
  par-dessus le trou et ressort de l'autre côté (points parasites dans l'ombre, pire en Kerr
  extrême). Remède : pas mesuré en longueur parcourue, arrêt sur |p|² > 10⁶ et sur p_t ≥ 0.
- Un disque à sa vraie température est bleu-blanc partout (régime de Rayleigh-Jeans) : l'asymétrie
  Doppler n'y vaut que g, pas g⁴. D'où l'option « refroidi », étiquetée pédagogique.
- Ciel et corps brillants ne peuvent pas partager une exposition (douze ordres de grandeur).
- À grande vitesse, la bande de la Voie lactée devient un **anneau** devant soi : c'est exact
  (l'aberration envoie un grand cercle sur un cercle), pas un défaut.
- Calcul symbolique du Ricci sous SageMath : plus de dix minutes, abandonné ; fait en Rust.
- Aux γ de plusieurs millions, E − e_t perd tous ses chiffres (l'orthonormalité du repère n'est tenue
  qu'à ε·γ² près) : le Doppler avant sortait négatif. Forme sans soustraction dans la liaison.
- Retournement d'un voyage : le décider sur la distance fait manquer l'arrivée de plusieurs pour cent
  (la moitié du trajet se parcourt dans la dernière unité de rapidité) ; le décider sur le temps de bord.
- `γ` proche de 1 : la vitesse tirée de γ n'a que 8 chiffres ; affichée nulle sous 10⁻⁷ c.

## Lanceur

Fenêtre PyQt6 au kit (`run.py`, `ergosphere_lanceur/`), trois onglets : Vol (astre, départ, rayon,
rotation, qualité, niveau du cours), Voyage (calcul + bouton « Partir » qui lance `--croisiere`),
Énergies. Tests : `python -m pytest -q tests` (environnement Python 3.12 + PyQt6) (97 verts, 1 sauté, une fois les
fichiers suivis par git) ; `run.py --check` : OK.

**Essai sur un PC Windows sans rien compiler** : `outils/essai_windows.sh` (compilation croisée
+ export Godot) pose `bin/ergosphere.exe` et `jeu_exporte/ergosphere_3d.exe` avec sa liaison ; ces
dossiers ne sont pas versionnés. Sur le PC : `python run.py`, ou les raccourcis `.bat` de
`jeu_exporte/`. L'export Linux a été essayé hors du dépôt (capture conforme) ; **l'exécutable
Windows n'a jamais été lancé** (seules ses dépendances ont été contrôlées : DLL système uniquement).

À reprendre :
- **Publication (08/12/2026)** : `.github/workflows/binaires.yml` compile la liaison et l'outil sous Windows et Linux,
  exporte le jeu pour les deux, l'essaie (image calculée sur écran virtuel), puis appelle `release.yml`. Une étiquette
  `vX.Y.Z` publie ; le lancement à la main avec « essai » construit tout sans publier. `kit.json` « systemes_unix »
  limite à Linux x86_64 ; macOS et Linux ARM restent à écrire (préréglages d'export, bibliothèque universelle).
  Le secret de signature des mises à jour est posé sur le dépôt. Première version : 0.1.0.
- Jamais essayé : l'installeur Windows sur un vrai PC, la mise à jour automatique d'une version à la suivante
  (il faudra une 0.1.1 pour la voir), macOS, envoi d'un rapport.
- Manuel PDF livré dans les paquets (`docs/`, menu Aide). `source` des astres seulement en français.
- Seuils du verdict de marée (0,01 / 1 / 10 g) : ordres de grandeur, à valider.
- La scène Godot ne tourne pas en `--headless` : passer par Xvfb pour tout essai automatique.

## Manuel et ciel en cube (05/12/2026)

- **Manuel** : `docs/manuel-fr.pdf` (13 pages, format maison), sources dans `docs/src`, compilation par
  `docs/src/compiler.sh fr`. Reprend le cours des trois niveaux phase par phase. **Reste : la version anglaise**
  (`manuel-en.tex`, le script la compile dès qu'elle existe).
- **Ciel en cube contrôlé sur le PC en 4K** : l'éventail du pôle a disparu. Restent, visibles seulement en
  poussant le contraste ×4 à ×6 : une couture entre deux faces (bord gauche d'une vue de pôle) et de petits
  blocs clairs de 10 à 40 px (compression de la texture ?). Pistes : importer le cube sans compression,
  élargir la marge des faces. Cadence relevée : 104 images/s (112 à 117 avant le cube).
- **Couture et blocs corrigés** : les blocs étaient ceux de la compression JPEG de la carte, la couture venait
  d'un tramage différent de part et d'autre des arêtes. Carte en PNG sans perte (6,5 Mo), marges lues dans les
  faces voisines déjà quantifiées. Contrôlé ici à contraste ×6 ; à revoir sur le PC en 4K.

## Retours de lecture du manuel (05/12/2026, suite)

- **« La vitesse du temps n'a pas de sens »** : cours (FR/EN) et manuel reformulés, on compare deux horloges.
- **« Structure grise autour du trou noir »** : c'est la Voie lactée déviée ; Sgr A* n'a pas de disque. Une ligne
  « À l'image — … » sous le cours le dit en vol, et le manuel a une section « Ce qu'on voit autour de l'astre ».
- **Lentille gravitationnelle** : scène `--lentille=croix|anneau|arc|double|simple` (`jeu/scripts/lentille.gd`,
  `jeu/nuanceurs/lentille.gdshader`), onglet « Lentille » du lanceur, cours en trois niveaux, section du manuel.
- **Trait en travers du ciel** : c'était le raccord gauche/droite de la carte d'origine, corrigé dans `ciel_cube.py`.
- Restes : manuel anglais ; disque vu de près (aplat bleu uniforme, peu parlant) ; cisaillement extérieur de la
  lentille (uniforme prévu dans le nuanceur, pas de touche) ; essai de la lentille sur le PC.
- **Disque d'accrétion** : départ en orbite au point haut de l'orbite inclinée (18° par défaut au-dessus d'un
  disque, 8° sinon), rayon proposé 60 GM/c² dans le lanceur pour les astres à disque, exposition calée sur le
  point le plus chaud, grain du gaz et bord irrégulier (habillage annoncé comme tel).
- **« Un cheveu sur la soupe »** (les traînées grises autour du trou noir) : lueur diffuse de la Voie lactée
  nettement moins exposée (`EXPO_CIEL` 1,6 → 0,55), carte lue lissée là où le mirage étire le ciel (mipmaps,
  marge des faces portée à 32 points). Les étoiles restent des points. À confirmer que c'était bien
  cela qu'il visait.
- **Disque et environnement jugés peu réalistes** : disque montré refroidi par défaut (`--disque=reel` ou touche T
  pour la vraie température), bord extérieur fondu et transparent ; Voie lactée fondue dans sa lueur moyenne là où
  le mirage l'étire fort (plus d'anneaux de nuages). Avis de l'utilisateur à reprendre sur le résultat.
- **« Un disque collé sur une image fixe »** : plus de traitement différent selon la zone de l'image. Près d'un
  astre compact la carte de la Voie lactée est lue partout lissée (`ciel_lissage` 4,5), donc plus de limite ni
  d'anneaux ; le gaz du disque qui n'émet presque rien est transparent (plus de silhouette noire).
- **« Tout calculer, sans bricolage »** (consigne) : retirés le grain du disque, son bord fondu, la transparence du
  gaz froid, l'éblouissement, le lissage de la carte. Près d'un astre compact : étoiles du catalogue seules
  (touche M pour la photographie de la Voie lactée), disque opaque à sa température calculée (touche T : 9 000 K).
  Recherches lues : James et al. 2015 (rendu d'Interstellar : faisceaux de rayons, I_ν/ν³, Doppler omis dans le
  film), visualisation NASA SVS 13326 (2019). Approximations restantes, annoncées : disque mince sans correction
  de rotation dans le profil, rayon extérieur conventionnel, catalogue limité à la magnitude 6,5.
- **Profil relativiste du disque** : `crates/ergosphere-coeur/src/disque.rs` (Page et Thorne 1974, forme fermée
  vérifiée contre l'intégrale, rendement selon la rotation) ; table de températures passée au nuanceur
  (`disque_profil`). Le disque est éteint à son bord interne et culmine un peu plus loin. Restent conventionnels :
  10 % d'Eddington et le rayon extérieur.
- **Bord du disque jugé artificiel** (tranchant) : le rayon extérieur conventionnel (24 GM/c²) est supprimé ; le
  disque est suivi jusqu'à 1 000 K (`disque::rayon_visible`), les rayons qui vont vers son plan ne sont plus
  rendus au ciel à `r_loin`. Vu de r = 60, le disque est une plaine qui s'assombrit vers le large. À savoir :
  une orbite inclinée traverse désormais le plan du disque.
- **Audit général** (performance, robustesse, sécurité, parallélisme, physique) : tableau dans `docs/AUDIT.md`.
  Rien de cassé ; module `parallele` et dépendance `rayon` retirés (inutilisés) ; départ proposé à 300 GM/c² pour
  les astres à disque. À faire : mesurer la cadence sur carte graphique ; taux d'Eddington sourcé par astre (M87*
  n'a pas de disque mince en réalité).
- **« Fais le truc juste physiquement »** : taux d'Eddington par astre (`eddington` dans le catalogue ; M87* perd
  son disque mince, Cygnus X-1 à 2 %, 3C 273 à 1, TON 618 à 0,08) ; exposition unique en cd/m² pour disque,
  étoiles et Voie lactée (`_log_cd`, touches O/P) : exposée pour un disque, l'image ne montre plus les étoiles ;
  touche D pour retirer le disque. Sources dans `docs/AUDIT.md`.
- **Visite guidée** (`--visite`, `--etape=N`) : neuf étapes sans pilotage, légende à l'écran, Espace pour avancer ;
  demandée parce que le vol est difficile à travers un bureau à distance et que l'écran n'était pas compris.
  Raccourci Windows « 0 - Visite guidee ». Pas encore de bouton dans le lanceur ni de page dans le manuel.
- **Visite guidée, défaut de l'étape 6** (« j'ai rien vu ») : la caméra ne suivait pas l'astre et l'orbite inclinée
  traversait le disque. Corrigé : `viser_centre` à chaque image, vaisseau immobile et temps figé au-dessus du
  disque, exposition appliquée d'un coup au changement de scène. Leçon : essayer une séquence à sa vraie durée
  (`--images=N`), pas seulement étape par étape.
- **Manuel anglais** : `docs/src/manuel-en.tex` → `docs/manuel-en.pdf` (17 pages), captures `_en` ; trois captures
  (chute, voyages) restent celles de l'interface française. Corrections tirées de sa relecture : étoile à neutrons,
  « plus de la moitié de la surface » (pas toute) ; phrase du lanceur sur les horloges reformulée ; captures du
  lanceur refaites ; visite guidée décrite dans les deux manuels ; bouton « Visite guidée » dans le lanceur.
- **Coupole Web** : sous-commande `ergosphere visite` (scènes de la visite en JSON) pour la page « Autour d'un trou
  noir » de Coupole Web, qui reprend le nuanceur tel quel (GLSL ES 3.00). Validée en local là-bas, non publiée.
  Restes : captures françaises de la chute et des voyages à refaire ; workflow de binaires ; vol libre sur le web.
- **Régression corrigée (06/12)** : depuis l'exposition unique, les voyages étaient noirs (l'exposition se réglait sur
  la surface de l'étoile de départ, même à des années-lumière). Un corps ne règle plus l'exposition qu'à moins de
  cent fois sa taille. Captures de la chute et des voyages refaites (FR et EN) : `--astre=sgr_a --depart=chute --r0=7
  --inclinaison=15 --images=52`, `--croisiere=sirius --g=1 --images=150`, `--croisiere=centre_galactique --g=1610000
  --images=77`. Leçon : après un changement d'exposition, rejouer aussi une scène de voyage.
- Catalogue : champ `source_en` (astres et destinations) ; le lanceur anglais affiche les sources en anglais.
- `ergosphere visite` : chaque scène porte un film de 480 images clés (orbite intégrée, chute dans Sgr A*, tour de
  Cygnus X-1 par observateurs immobiles) ; Coupole Web 0.13.0 les rejoue, la page y était jugée statique.
- **Pilotage assisté (06/12)** — retour de l'utilisateur sur son PC : « je comprends rien au pilotage, ça tourne dans
  tous les sens, on ne sait pas si on regarde l'avant ou l'arrière ; j'accélère je m'éloigne, je ralentis je
  m'éloigne aussi ». Désormais par défaut : `viser_centre` à chaque image, flèches = poussée (↑ vers l'astre, ↓ à
  l'opposé, ←→ de côté), bandeau du haut (s'approche / s'éloigne / stable, état des moteurs). F : pilotage libre
  (ancien comportement), C : regarder l'astre. `--libre`, `--lacet`, `--tangage`, `--arriere` démarrent en libre.
  Non essayé au clavier ici (pas de clavier sous xvfb) : à confirmer sur le PC.
- **Cockpit (06/12)**, demandé par l'utilisateur (« une sorte de cockpit… une flamme vers l'avant si je freine ou vers
  l'arrière si je pousse ») : `jeu/scripts/cockpit.gd`, planche de bord, nez en vue avant, tuyères en vue arrière,
  flammes à l'opposé de la poussée, pictogramme du vaisseau vu de dessus. C'est un instrument dessiné par-dessus
  l'image, pas de la physique ; K le masque ; absent en visite et avec `--nu`. Essai sans clavier : `--poussee=avant|frein|droite`.
- Cockpit refait le soir même (« un truc discret en bas de l'image plutôt qu'un truc qui prend la moitié de l'écran,
  et de belles flammes ») : coque basse au centre (58 px de haut sur 900), flammes par nuanceur
  (`jeu/nuanceurs/flamme.gdshader`, bruit fractal, allumage progressif), lueur sur l'arête quand la flamme est hors
  champ. Goût de l'utilisateur : instruments discrets, jamais envahissants.
- **Retours du 06/12 au soir (écran 32 pouces 4K)** : « tout est énorme et pas très bien défini », « schémas moches,
  un peu flous », « dommage de devoir choisir quoi afficher », « plein d'infos à gauche », « mort direct à l'horizon ».
  - Interface : étirement du projet désactivé ; `content_scale_factor` = échelle du système (ppp/96), plafonnée par
    la taille de la fenêtre ; `--interface=X`, F2/F3. En 4K à 150 % : 2560×1440 points, tracés nets au pixel.
  - Schémas : deux blocs visibles ensemble (cadran + espace-temps à droite ; vue de dessus + courbure sous le
    panneau de gauche, s'il reste la place). G affiche ou masque. Le dessin lui-même n'a pas été refait.
  - Panneau de gauche : H fait défiler l'essentiel / tout / masqué (l'essentiel par défaut).
  - Chute : sous 1,5 fois l'horizon, le temps de bord est ralenti pour que la descente au centre dure ~25 s.
  - « poussée : 0 g — moteurs coupés » puis « moteurs allumés, ils donneraient N g » (au lieu de « (N g) »).
  - Essais en grande fenêtre : `godot --resolution 3840x2160 … -- --interface=1.5` (sans `--resolution`, la fenêtre
    reste en 1600×900 sous xvfb quel que soit l'écran virtuel).
  - « Les graphiques et schémas sont blurry… le graphique temps vs espace » : le diagramme d'espace-temps était
    dessiné en dégradés et halos (cônes fondus, zone de l'horizon en dégradé, sillage estompé, traits à 30 %).
    Redessiné en aplats et traits pleins, graduations en rayon ET en temps (même pas), textes de 12–13 points.
    Leçon : dans un schéma, pas de dégradé ni de transparence décorative ; l'utilisateur les lit comme du flou.
- **Équations en direct (06/12, touche Q, `--equations`)** — demande : « visualiser les équations de la RG en direct,
  voir les formules et ce que ça représente, les g_μν, les valeurs numériques bouger… mettre de l'intuition sur ces
  maths… d'où les liens vers le cours ». `jeu/scripts/equations.gd` (rendu maison des indices et exposants) +
  `ErgosphereSimulation.equations()` : métrique 4×4 de Kerr-Schild (écarts à l'espace plat en couleur), u^μ et sa
  norme, équation géodésique terme à terme (courbure / moteurs / total), E et L_z, max |R_μν| recalculé (nul aux
  arrondis) et Kretschmann. Renvois aux séances du cours de relativité générale d'É. Parizot (master 2025-2026) :
  9c, 14b · 11a · 7a, 9a · 13b · 9b, 10b, 12b. Pistes : tenseur de Riemann composante par composante, marées,
  symboles Γ un par un, coordonnées de Boyer-Lindquist, transport parallèle, Kruskal (séance 15).
  Piège : `outils/construire_jeu.sh` peut échouer en silence si on masque sa sortie ; `cargo clippy` de l'espace de
  travail ne compile pas la liaison Godot.
- **Manuel : chapitre « Du cours au simulateur » (06/12)** — demande : « étoffe à mort ton manuel sur le lien avec le
  cours, les formules et le simu ». `docs/src/cours-equations-{fr,en}.tex` (inclus dans les manuels, 28 pages) :
  unités géométriques, tableau séance → écran, lecture d'une formule à indices avec somme écrite en entier, une
  sous-section par carte (trois niveaux, exemple chiffré, expérience à faire), horizon carte/monde, rotation, limites.
  Exemples chiffrés produits par `ergosphere equations <astre> <r> orbite|immobile|chute` (nouveau) et recoupés avec
  les formules fermées. Reste possible : liens cliquables vers les pages du cours (privé, donc hors dépôt).
- **Équations portées dans Coupole Web (07/12)** — `ergosphere visite` : 25 valeurs par image clé (les 19 du repère,
  puis −Γuu, Kretschmann, max |Ricci|), plus `longueur_m`, `acceleration_ms2`, `moteurs` par scène. Tout changement
  de ce format impose de relancer `outils/exporter_ergosphere.py` côté Coupole Web (`VALEURS_PAR_IMAGE`).
- **Formules composées comme en LaTeX (07/12)** — demande : « des équations et chiffres en LaTeX dans le programme,
  bien écrites, claires ». `equations.gd` : petite composition mathématique (italique mathématique, indices et
  exposants superposés, fractions, `\text{}`) dans la police Latin Modern Math (GUST Font License, embarquée dans
  `jeu/polices/`). Tout est tracé en vectoriel par Godot : net à toute échelle, nombres vivants compris. Limite :
  seules les constructions prévues (pas de racines ni de grands délimiteurs extensibles). À faire : même rendu côté
  Coupole Web (MathML natif + même police).

## Vol pour le navigateur (08/12/2026)

- `crates/ergosphere-web` : six fonctions exportées (`demarrer`, `avancer`, `valeur`, `disposition`, `nombre_valeurs`,
  `arreter`), état interne, aucune adresse mémoire échangée. Les 25 premières valeurs ont la disposition d'une image
  de film de `ergosphere visite`. Seule entorse à `unsafe_code = deny` : l'attribut `#[unsafe(no_mangle)]`.
- Compiler : `docker build -t ergosphere-rust-web -f outils/Dockerfile.web outils` une fois, puis
  `outils/construire_web.sh` (61 Ko). Coupole Web le reprend par son `outils/exporter_ergosphere.py`, qui inscrit
  l'empreinte du module : **toute recompilation demande de relancer cet export**, sinon la page refuse le module.
- `Kerr::ricci_max` est passé dans le cœur (il était recopié dans l'outil et dans la liaison Godot).
- Essais : `outils/cargo.sh test -p ergosphere-web` (4) ; clippy strict : `-p ergosphere-web --all-targets`.

## 25/12/2026 — aides au pilotage, suite (poussé, pas de nouvelle version)

Cœur : `constantes` (E, L_z, constante de Carter), `sens_du_mouvement`, `prevoir` (trajectoire de chute libre à
l'avance, issue : orbite, surface, horizon, fuite) ; 21 essais de physique. Module navigateur : `prevoir`, `prevu`,
valeurs 40–44, disposition 3. Outil `visite` : `table_inverse`. Servent à l'école de pilotage de la page web.

## 25/12/2026 — version 0.2.0 : école de pilotage dans l'application de bureau

- Demande : porter dans l'application tout ce qui existe sur la page web, après audit complet (fonctionnement, image,
  physique), et publier. Constats et suites : `docs/AUDIT.md`, dernière partie. Détail des nouveautés : `JOURNAL.md`.
- Cœur : `potentiel.rs` (équation radiale de Carter, V₊, points de rebroussement), `ecole.rs` (huit buts, essayés par un
  élève simulé), `vaisseau::direction_apparente`, `disque::assombrissement`.
- Jeu : `ecole.gd`, `reperes.gd`, `formules.gd` (composition mathématique sortie de `equations.gd`), `schemas.gd` vue 2.
- Essais sans clavier : `--ecole=N`, `--poussee=freiner|accelerer`, `--frappe=S,B,G` (une touche toutes les cinq
  images), `--schema=3`, `--aide`, avec `--capture=`.
- Le nuanceur a changé (assombrissement du disque, tramage) : la copie de Coupole Web n'a pas été réexportée.
- Pistes : pousser hors du plan de l'orbite en mode assisté, leçons autour d'un trou noir en rotation, cadence à
  remesurer sur carte graphique.
- **Publiée le 25/12** (étiquette v0.2.0, une seule page de version en ligne). Vérifié sur les fichiers publiés :
  somme de contrôle, jeu Linux lancé et image calculée ; la 0.1.0 propose la 0.2.0, accepte sa signature et refuse une
  archive altérée. Non vérifié : installeur et mise à jour sur un vrai Windows.
- Fabrication : l'image Windows de GitHub n'a plus `unzip` ; remplacé par le `tar.exe` de Windows.
