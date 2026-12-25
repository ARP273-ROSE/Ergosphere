# Ergosphère

*[English version](README.en.md)*

Simulateur de vol relativiste : on pilote un vaisseau autour d'une étoile, d'une étoile à neutrons
ou d'un trou noir, et tout ce qu'on voit et tout ce qu'affichent les instruments sort des
équations de la relativité restreinte et générale, calculées en direct.

- **Par le hublot** : chaque pixel est un rayon lumineux suivi à travers l'espace-temps courbe —
  mirages gravitationnels, ombre du trou noir, disque d'accrétion, étoiles resserrées et bleuies
  vers l'avant à grande vitesse.
- **Aux instruments** : horloge de bord et horloge lointaine (calculée, et telle qu'on la voit),
  vitesses locales, poussée nécessaire pour rester sur place, forces de marée de la tête aux
  pieds, énergie pour repartir — comparée à une centrale, à la production mondiale, au Soleil.
- **École de pilotage** : huit leçons, de « ne touchez à rien » à « franchir l'horizon », avec la
  trajectoire prévue, le potentiel effectif et l'équation du mouvement vérifiée en direct.
- **Calculateur de voyage** : combien de temps à bord pour rejoindre Andromède à 1 g, et à quel prix.

La physique passe avant tout : ce qui est exact, ce qui est approché et la façon dont chaque
résultat est contrôlé sont décrits dans [`docs/PHYSIQUE.md`](docs/PHYSIQUE.md).

## Installer

- **Windows** : [`Ergosphere-Setup.exe`](https://github.com/ARP273-ROSE/Ergosphere/releases/latest/download/Ergosphere-Setup.exe), puis le lancer.
- **Linux x86_64** : [`Ergosphere-linux-x86_64.tar.gz`](https://github.com/ARP273-ROSE/Ergosphere/releases/latest/download/Ergosphere-linux-x86_64.tar.gz), à décompresser, puis `./installer.sh`.

L'application se met à jour seule (archives signées). Le manuel est dans le menu Aide et dans
[`docs/manuel-fr.pdf`](docs/manuel-fr.pdf).

## Construire

```sh
docker build -t cimes-rust -f outils/Dockerfile.rust outils   # chaîne Rust figée
outils/cargo.sh test                                          # contrôles de physique
outils/construire_jeu.sh                                      # liaison Rust → jeu/bin
godot --path jeu -- --astre=m87 --depart=orbite --r0=20       # voler
python run.py                                                 # lanceur
```

Godot 4.6 ; Rust 1.100 ; Python 3.12 ou plus récent avec PyQt6.

## Licence

MIT. Voie lactée : NASA/Goddard Space Flight Center Scientific Visualization Studio (domaine public). Étoiles : Bright Star Catalogue, 5e édition (Hoffleit et Warren 1991, Yale).
