# Journal

## Non publié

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
