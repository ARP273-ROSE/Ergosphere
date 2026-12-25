# Ergosphère

*[Version française](README.md)*

A relativistic flight simulator: fly a ship around a star, a neutron star or a black hole.
Everything you see and everything the instruments read comes from the equations of special and
general relativity, computed live.

- **Through the window**: each pixel is a light ray followed through curved spacetime —
  gravitational lensing, the black hole shadow, the accretion disc, stars crowding ahead and
  turning blue at high speed.
- **On the instruments**: ship clock and distant clock (computed, and as actually seen), local
  speeds, thrust needed to hover, head-to-feet tidal forces, energy needed to leave — compared
  with a power plant, world production, the Sun.
- **Flight school**: eight lessons, from “hands off” to “cross the horizon”, with the predicted path, the
  effective potential and the equation of motion checked live.
- **Trip calculator**: ship time to reach Andromeda at 1 g, and what it costs.

Physics comes first: what is exact, what is approximate and how each result is checked is
described in [`docs/PHYSIQUE.md`](docs/PHYSIQUE.md) (French).

## Install

- **Windows**: [`Ergosphere-Setup.exe`](https://github.com/ARP273-ROSE/Ergosphere/releases/latest/download/Ergosphere-Setup.exe), then run it.
- **Linux x86_64**: [`Ergosphere-linux-x86_64.tar.gz`](https://github.com/ARP273-ROSE/Ergosphere/releases/latest/download/Ergosphere-linux-x86_64.tar.gz); unpack it, then `./installer.sh`.

The application updates itself (signed archives). The manual is in the Help menu and in
[`docs/manuel-en.pdf`](docs/manuel-en.pdf).

## Build

```sh
docker build -t cimes-rust -f outils/Dockerfile.rust outils   # pinned Rust toolchain
outils/cargo.sh test                                          # physics checks
outils/construire_jeu.sh                                      # Rust binding → jeu/bin
godot --path jeu -- --astre=m87 --depart=orbite --r0=20 --langue=en
python run.py                                                 # launcher
```

Godot 4.6; Rust 1.100; Python 3.12 or later with PyQt6.

## Licence

MIT. Milky Way: NASA/Goddard Space Flight Center Scientific Visualization Studio (public domain). Stars: Bright Star Catalogue, 5th edition (Hoffleit and Warren 1991, Yale).
