# Journal

## 0.2.1 — mises à jour bloquées sur certains Windows (28/12/2026)

- Mises à jour bloquées sur certains Windows : un vieux certificat périmé du magasin de Windows faisait échouer la recherche, et l'application se disait « à jour ». Les certificats périmés sont écartés, des racines de secours sont livrées avec l'application (la vérification reste toujours active), et un échec s'affiche « Impossible de vérifier », avec un bouton vers la page de téléchargement. Si ton ancienne version ne propose rien, installe celle-ci une fois à la main.
- Rapports d'incident plus justes : un vrai plantage n'est plus passé sous silence, la mise en veille de l'ordinateur n'est plus prise pour un gel, et les rapports restés en attente sont envoyés au lieu d'être effacés.

## 0.2.0 — école de pilotage et trajectoire prévue (25/12/2026)

- **École de pilotage** (touche L, ou bouton du lanceur) : huit leçons, chacune avec un but vérifié par le cœur sur l'état réel du vol (freiner pour descendre, arrondir l'orbite, monter, rester sur place, dernière orbite stable, s'échapper, franchir l'horizon). Un test pilote le vaisseau et réussit les leçons par le geste qu'elles indiquent.
- **Commandes** : ← freine et → accélère le long du mouvement ; B met en orbite circulaire, S tient sur place ; mêmes commandes en boutons à la souris ; F1 rappelle les touches. Poussée de départ dix fois plus douce, départ à r = 30.
- **Trajectoire prévue moteurs coupés**, en tirets sur la vue de dessus, et son verdict en une phrase (orbite, fuite, chute et dans combien de temps).
- **Potentiel effectif** et **équation du mouvement radial** (Schwarzschild, Carter pour un trou noir en rotation), les deux membres calculés séparément.
- **La vue suit l'astre là où on le voit** : l'aberration le décentrait (18° à 0,3 c). Repères « cap » et « arrière ».
- **Disque d'accrétion** : assombrissement vers le bord d'une atmosphère diffusante (Chandrasekhar), angle exact dans le repère du gaz. Tramage d'un demi-niveau contre les marches des dégradés lents.
- Schémas sans halo ni transparence, panneaux opaques, parenthèses des formules à la hauteur des fractions, puissances de dix en exposants (10⁷ et non 10^7).
- Corrigé : les instruments restaient affichés pendant la visite guidée ; interface trop grande sur un petit écran.
- La désinstallation (Windows) demande s'il faut aussi effacer les réglages ; par défaut, non.

- **Cœur** : constantes du mouvement `constantes` (E, L_z, constante de Carter Q), `sens_du_mouvement` (direction du mouvement dans le repère de bord), `prevoir` (chute libre calculée à l'avance : points, issue, rayons extrêmes). Module navigateur : `prevoir`, `prevu`, valeurs 40–44, disposition 3. Outil `visite` : table couleur → température (`table_inverse`).
- **Vol pour le navigateur** (`crates/ergosphere-web`, `outils/construire_web.sh`) : le cœur de calcul compilé en WebAssembly pour la page « Autour d'un trou noir » de Coupole Web. Le module n'importe rien et n'échange que des nombres ; ses entrées sont bornées.
- **Aides au pilotage** (cœur) : `Etat::rejoindre` (impulsion idéale vers une quadrivitesse, rapidité comptée), `Etat::u_orbite` (orbite circulaire passant par la position), `Etat::tenir_sur_place` (ligne d'univers statique exacte, moteurs = terme de courbure), `u_statique`, `horloge_lointaine` (temps lointain et dτ/dt). Le module navigateur les expose (`orbite`, `sur_place`, valeurs 38–39, disposition 2).

## 0.1.0 — première version publiée (08/12/2026)

Première version distribuée avec le lanceur et la mise à jour automatique signée (Windows, Linux x86_64).
macOS et Linux ARM64 : pas encore.

- **Les équations, en direct** (touche Q en vol) : métrique, quadrivitesse, équation géodésique, grandeurs conservées, courbure et équation d'Einstein, avec leurs valeurs du moment, composées comme dans un livre ; chaque carte renvoie à la séance du cours de relativité générale où la formule est établie.
- **Manuel** (menu Aide, français et anglais) : commandes, cours en trois niveaux, chapitre « Du cours à l'écran » avec exemple chiffré et sept expériences à refaire.
- **Visite guidée** sans pilotage (neuf étapes commentées) et **pilotage assisté** : les flèches rapprochent, éloignent ou déplacent de côté, un bandeau dit ce que fait le vaisseau.
- **Chaîne de fabrication** (`.github/workflows/binaires.yml`) : liaison Rust et outil compilés par système, jeu exporté pour Windows et Linux et essayé sur une image calculée, puis publication du kit (installeur, archives, manifeste de mise à jour signé).

- Cœur de calcul en Rust : espace-temps de Kerr en coordonnées de Kerr-Schild, vaisseau avec poussée et repère de bord, horloges, vitesses locales, marées, énergie d'évasion, voyages à accélération constante, échelle des énergies, catalogue de neuf astres.
- Scène de vol : un rayon lumineux par pixel sur la carte graphique, disque d'accrétion, surface des étoiles, ciel réel décalé par effet Doppler, fond diffus cosmologique.
- Schémas en vol : cadran « vitesse totale : toujours c », diagramme d'espace-temps avec cônes de lumière ; cours par phase sur trois niveaux.
- Mode voyage : accélération constante, retournement automatique, temps compressé, arrivée près de l'astre visé.
- Ciel : étoiles ponctuelles d'un catalogue (elles restent des points près d'un trou noir, seul leur éclat change) sur une Voie lactée diffuse.
- Schémas : trajectoire vue de dessus avec les orbites remarquables, courbure de l'espace, zones de genre temps, lumière et espace.
- Schémas redessinés en tracé fin et lissé ; courbe d'entraînement de l'espace autour d'un trou noir en rotation.
- Outil en ligne de commande `ergosphere` (machine, astres, situation, voyage).
- Lanceur bilingue au standard du kit.
