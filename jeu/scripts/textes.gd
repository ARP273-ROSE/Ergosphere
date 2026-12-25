class_name Textes
## Textes de l'interface 3D, en français et en anglais. Une seule table : aucune chaîne en dur ailleurs.

const T := {
	"astre": ["Astre", "Body"],
	"masse": ["masse", "mass"],
	"rotation": ["rotation a/M", "spin a/M"],
	"position": ["Position", "Position"],
	"horizon": ["horizon", "horizon"],
	"surface": ["surface", "surface"],
	"sous_horizon": ["SOUS L'HORIZON : plus aucun retour possible", "BELOW THE HORIZON: no way back"],
	"horloges": ["Horloges", "Clocks"],
	"bord": ["à bord", "on board"],
	"loin": ["au loin (calculée)", "far away (computed)"],
	"vue": ["au loin (vue au télescope)", "far away (seen by telescope)"],
	"jamais": ["∞ — vu de loin, l'horizon n'est jamais atteint", "∞ — seen from afar, the horizon is never reached"],
	"rythme": ["rythme", "rate"],
	"vitesses": ["Vitesses locales", "Local speeds"],
	"v_statique": ["par rapport à un observateur immobile", "relative to a hovering observer"],
	"v_pluie": ["par rapport à la chute libre", "relative to free fall"],
	"v_lib": ["vitesse de libération", "escape speed"],
	"impossible": ["impossible ici", "impossible here"],
	"forces": ["Forces", "Forces"],
	"poussee": ["poussée", "thrust"],
	"coupee": ["moteurs coupés (chute libre)", "engines off (free fall)"],
	"surplace": ["pour rester sur place", "to hover"],
	"maree": ["marée tête-pieds (1,8 m)", "head-to-feet tide (1.8 m)"],
	"m_ok": ["imperceptible", "imperceptible"],
	"m_sensible": ["sensible", "noticeable"],
	"m_dur": ["douloureux", "painful"],
	"m_mortel": ["mortel", "lethal"],
	"m_spaghetti": ["le corps est déchiré", "the body is torn apart"],
	"energies": ["Énergies (vaisseau de %s t, fusée à photons parfaite)", "Energies (%s t ship, perfect photon rocket)"],
	"etat": ["état", "state"],
	"lie": ["lié à l'astre", "bound to the body"],
	"libre": ["libre (peut s'éloigner à l'infini)", "unbound (can reach infinity)"],
	"evasion": ["pour s'échapper", "to escape"],
	"depense": ["dépensé depuis le départ", "spent since start"],
	"eclairement": ["éclairement face à la marche (hors étoiles)", "illuminance facing forward (stars excluded)"],
	"plein_soleil": ["le plein soleil", "full sunlight"],
	"src_poussiere": ["poussières", "dust"], "src_fond": ["fond cosmologique", "cosmic background"], "src_radio": ["radio", "radio"],
	"carburant": ["carburant brûlé depuis le départ", "fuel burnt since start"],
	"masse_vaisseau": ["la masse du vaisseau", "the ship's mass"],
	"fois": ["%s × %s", "%s × %s"],
	"lumiere": ["Lumière des étoiles lointaines", "Light from distant stars"],
	"avant": ["vers l'avant", "ahead"],
	"arriere": ["vers l'arrière", "behind"],
	"fond": ["fond cosmologique devant", "cosmic background ahead"],
	"temps": ["écoulement", "time flow"],
	"par_s": ["de bord par seconde réelle", "of ship time per real second"],
	"filtre": ["filtre sur le ciel (éblouissement)", "sky filter (glare)"],
	"s_temps": ["dans le temps", "through time"],
	"s_espace": ["dans l'espace", "through space"],
	"s_norme": ["Vitesse totale : toujours c", "Total speed: always c"],
	"s_local": ["(vue par un observateur immobile ici)", "(seen by an observer hovering here)"],
	"s_pas_immobile": ["ici, nul ne peut rester immobile", "here, nothing can stay at rest"],
	"s_diagramme": ["Espace-temps : votre ligne d'univers et les cônes de lumière", "Spacetime: your worldline and the light cones"],
	"s_axes": ["temps ↑ (unité GM/c³)", "time ↑ (unit GM/c³)"],
	"s_genre_temps": ["genre temps", "timelike"],
	"s_genre_lumiere": ["genre lumière", "lightlike"],
	"s_genre_espace": ["genre espace : inaccessible", "spacelike: out of reach"],
	"s_dessus": ["Trajectoire vue de dessus", "Trajectory seen from above"],
	"s_prevue": ["trajectoire prévue, moteurs coupés", "path ahead, engines off"],
	"s_potentiel": ["Potentiel effectif : la ligne E ne passe pas sous la courbe", "Effective potential: the E line cannot go under the curve"],
	"s_potentiel_dedans": ["sous l'horizon, plus de cuvette : tout mène au centre", "below the horizon, no well left: everything leads to the centre"],
	"s_eq_schw": ["(\\frac{dr}{dτ})^{2} = E^{2} − (1 − \\frac{2GM}{rc^{2}})(1 + \\frac{L^{2}}{r^{2}c^{2}})", "(\\frac{dr}{dτ})^{2} = E^{2} − (1 − \\frac{2GM}{rc^{2}})(1 + \\frac{L^{2}}{r^{2}c^{2}})"],
	"s_eq_kerr": ["Σ^{2} (\\frac{dr}{dτ})^{2} = [E(r^{2} + a^{2}) − aL_{z}]^{2} − Δ[r^{2} + (L_{z} − aE)^{2} + Q]", "Σ^{2} (\\frac{dr}{dτ})^{2} = [E(r^{2} + a^{2}) − aL_{z}]^{2} − Δ[r^{2} + (L_{z} − aE)^{2} + Q]"],
	"s_eq_verifie": ["(dr/dτ)² en unités de c² — formule : %s · trajectoire : %s", "(dr/dτ)² in units of c² — formula: %s · path: %s"],
	"s_isco": ["dernière orbite stable", "last stable orbit"],
	"s_photons": ["orbite de la lumière", "photon orbit"],
	"s_ergo": ["ergosphère", "ergosphere"],
	"s_sens": ["↺ rotation du trou noir", "↺ spin of the black hole"],
	"s_plongement": ["Courbure de l'espace (coupe, sans le temps)", "Curvature of space (cross-section, time left out)"],
	"s_plong_kerr": ["tracé exact seulement sans rotation", "exact only without spin"],
	"s_plong_dedans": ["sous l'horizon : plus de « creux », r est devenu le temps", "below the horizon: no more \"well\", r has become time"],
	"s_metre": ["ici, 1 m de rayon = %s m de chemin réel", "here, 1 m of radius = %s m of real path"],
	"s_entrainement": ["Entraînement de l'espace par la rotation", "Dragging of space by the spin"],
	"s_omega_h": ["rotation de l'horizon", "rotation of the horizon"],
	"s_tours": ["ici, l'espace tourne à %s tours/s (%s %% de l'horizon)", "here, space turns at %s rev/s (%s %% of the horizon)"],
	"s_plong_dedans_kerr": ["sous l'horizon", "below the horizon"],
	"cours": ["Cours", "Lesson"],
	"niveau": ["niveau %d/3 — N pour changer", "level %d/3 — N to change"],
	"voyage": ["Voyage", "Trip"],
	"vers": ["vers", "to"],
	"reste": ["reste à parcourir", "distance left"],
	"gamma": ["facteur de Lorentz γ", "Lorentz factor γ"],
	"cone": ["la moitié avant du ciel tient dans un cône de demi-angle", "the front half of the sky fits in a cone of half-angle"],
	"phase_a": ["accélération", "accelerating"],
	"phase_f": ["retourné : freinage", "flipped: braking"],
	"au_depart": ["écoulé au point de départ", "elapsed at the starting point"],
	"arrive": ["Arrivée : %s à bord, %s pour ceux restés au départ.", "Arrived: %s on board, %s for those left at the start."],
	"expansion": ["⚠ si loin, l'expansion de l'univers compte : calcul en espace plat, sous-estimé", "⚠ this far, cosmic expansion matters: flat-space estimate, too low"],
	"image": ["image", "frame"],
	"vue_arriere": ["VUE ARRIÈRE", "REAR VIEW"],
	"disque_froid": ["disque montré à 9 000 K (pédagogique) — T : température calculée", "disc shown at 9,000 K (educational) — T: computed temperature"],
	"visite_1": ["Vous êtes à bord d'un vaisseau en orbite autour du trou noir du centre de notre Galaxie, Sagittarius A*, quatre millions de fois la masse du Soleil. Rien à piloter : regardez.", "You are aboard a ship orbiting the black hole at the centre of our Galaxy, Sagittarius A*, four million times the mass of the Sun. Nothing to fly: just watch."],
	"visite_2": ["Le disque noir est l'ombre du trou noir : la lumière qui passe trop près y tombe et ne revient jamais. Il n'y a rien à voir dedans.", "The black disc is the black hole's shadow: light passing too close falls in and never returns. There is nothing to see inside."],
	"visite_3": ["Les points sont de vraies étoiles du catalogue. Près de l'ombre, le trou noir courbe leur lumière : chaque étoile y apparaît une seconde fois, écrasée contre le bord. C'est le mirage gravitationnel.", "The dots are real catalogue stars. Near the shadow the black hole bends their light: each star appears a second time, squashed against the edge. This is gravitational lensing."],
	"visite_4": ["Même trou noir, vu de près. L'ombre remplit le ciel, et les étoiles glissent autour d'elle à mesure que le vaisseau tourne.", "Same black hole, seen from close up. The shadow fills the sky, and the stars slide around it as the ship orbits."],
	"visite_5": ["Autre trou noir : Cygnus X-1, vingt et une fois la masse du Soleil. Il arrache du gaz à une étoile voisine ; ce gaz forme un disque à des millions de degrés. Il est si lumineux qu'on ne voit plus aucune étoile, comme en plein jour. L'image est arrêtée.", "Another black hole: Cygnus X-1, twenty-one times the mass of the Sun. It strips gas from a neighbouring star; the gas forms a disc at millions of degrees. It is so bright that no star shows any more, as in daylight. The picture is frozen."],
	"visite_6": ["Le même disque, montré bien plus froid qu'en vrai pour distinguer ses couleurs : le point noir au centre est l'ombre du trou noir.", "The same disc, shown much cooler than it really is so its colours can be told apart: the black dot at the centre is the black hole's shadow."],
	"visite_7": ["On retire le disque : les étoiles réapparaissent, déviées autour de l'ombre du trou noir.", "The disc is removed: the stars come back, bent around the black hole's shadow."],
	"visite_8": ["Dernier astre : une étoile à neutrons, deux fois la masse du Soleil dans vingt-cinq kilomètres. Sa gravité courbe tant la lumière qu'on voit plus de la moitié de sa surface à la fois.", "Last body: a neutron star, twice the mass of the Sun within twenty-five kilometres. Its gravity bends light so much that more than half of its surface is visible at once."],
	"visite_9": ["Fin de la visite. Les autres raccourcis (1 à 8) permettent de piloter soi-même ; le manuel explique les instruments.", "End of the tour. The other shortcuts (1 to 8) let you fly yourself; the manual explains the instruments."],
	"visite_touches": ["étape %d sur %d — Espace : suivant · Échap : quitter", "step %d of %d — Space: next · Esc: quit"],
	"exposition": ["exposition : blanc à %s cd/m² — O : exposer plus · P : moins", "exposure: white at %s cd/m² — O: expose more · P: less"],
	"disque_retire": ["disque retiré de l'image — D : le remettre", "disc removed from the picture — D: put it back"],
	"disque_reel": ["disque à sa température calculée — T : le montrer à 9 000 K · D : le retirer", "disc at its computed temperature — T: show it at 9,000 K · D: remove it"],
	"fin_surface": ["Le vaisseau s'est écrasé sur la surface.", "The ship crashed on the surface."],
	"fin_singularite": ["Le vaisseau a atteint la singularité.", "The ship reached the singularity."],
	"recommencer": ["R : recommencer", "R: restart"],
	"image_sans_disque": [
		"À l'image — l'ombre de l'astre et les étoiles du catalogue, chacune déviée par lui : près de l'ombre elles se dédoublent et s'amplifient. Rien d'autre n'est dessiné. M : ajouter la photographie de la Voie lactée.",
		"On screen — the body's shadow and the catalogue stars, each one bent by it: near the shadow they split and brighten. Nothing else is drawn. M: add the Milky Way photograph.",
	],
	"image_disque": [
		"À l'image — le disque d'accrétion, opaque, à la température calculée en chaque point : partout bleu-blanc tant il est chaud, éteint à son bord interne, le plus brillant un peu plus loin, puis de plus en plus froid et sombre vers le large, sans bord. L'image est exposée pour lui, comme par un appareil photo : les étoiles, des milliards de fois moins lumineuses, n'y apparaissent plus (O pour exposer plus, D pour retirer le disque). Sa partie arrière apparaît relevée au-dessus et au-dessous de l'ombre. T : le montrer à 9 000 K pour distinguer ses couleurs.",
		"On screen — the accretion disc, opaque, at the temperature computed at each point: blue-white everywhere because it is so hot, dark at its inner edge, brightest a little further out, then ever cooler and dimmer outwards, with no rim. The picture is exposed for it, as a camera would: the stars, billions of times fainter, no longer show (O to expose more, D to remove the disc). Its far side appears lifted above and below the shadow. T: show it at 9,000 K to tell its colours apart.",
	],
	"poussee_reglee": ["moteurs allumés, ils donneraient", "engines on would give"],
	"ralenti": ["ralenti près de l'horizon", "slowed near the horizon"],
	"infos_plus": ["H : tous les instruments · Q : équations en direct · G : schémas · F2/F3 : taille", "H: all instruments · Q: live equations · G: diagrams · F2/F3: size"],
	"cockpit_avant": ["AVANT", "FRONT"],
	"cockpit_arriere": ["ARRIÈRE", "REAR"],
	"pilote_libre": ["PILOTAGE LIBRE (C : regarder l'astre · F : pilotage assisté)", "FREE FLIGHT (C: face the body · F: assisted flight)"],
	"vue_avant": ["vue vers l'avant du vaisseau", "looking ahead of the ship"],
	"pilote_approche": ["vous vous APPROCHEZ", "you are getting CLOSER"],
	"pilote_eloigne": ["vous vous ÉLOIGNEZ", "you are moving AWAY"],
	"pilote_stable": ["distance stable", "steady distance"],
	"pilote_moteur_coupe": ["moteurs coupés", "engines off"],
	"pilote_moteur_vers": ["moteurs : poussée vers l'astre", "engines: thrust towards the body"],
	"pilote_moteur_oppose": ["moteurs : poussée à l'opposé de l'astre", "engines: thrust away from the body"],
	"pilote_moteur_accelere": ["moteurs : vous accélérez (dans le sens du mouvement)", "engines: speeding up (along the motion)"],
	"pilote_moteur_freine": ["moteurs : vous freinez (contre le sens du mouvement)", "engines: braking (against the motion)"],
	"pilote_moteur_tenue": ["moteurs : ils compensent exactement la gravitation", "engines: exactly cancelling gravity"],
	"pilote_immobile": ["vous êtes IMMOBILE", "you are HOVERING"],
	"verdict_cercle": ["Moteurs coupés : orbite circulaire à r = %s GM/c²", "Engines off: circular orbit at r = %s GM/c²"],
	"verdict_orbite": ["Moteurs coupés : vous restez en orbite, entre r = %s et r = %s GM/c²", "Engines off: you stay in orbit, between r = %s and r = %s GM/c²"],
	"verdict_fuite": ["Moteurs coupés : vous partez à l'infini", "Engines off: you leave for infinity"],
	"verdict_horizon": ["Moteurs coupés : vous franchissez l'horizon dans %s de temps de bord", "Engines off: you cross the horizon in %s of on-board time"],
	"verdict_surface": ["Moteurs coupés : vous touchez la surface dans %s de temps de bord", "Engines off: you hit the surface in %s of on-board time"],
	"avis_orbite": ["Vitesse corrigée d'un coup : vous êtes sur l'orbite circulaire qui passe ici", "Speed corrected at once: you are on the circular orbit through this point"],
	"avis_orbite_impossible": ["Pas d'orbite circulaire ici : en deçà de l'orbite de la lumière, même la lumière ne peut pas tourner en rond", "No circular orbit here: inside the photon orbit, not even light can go round"],
	"avis_orbite_plan": ["Autour d'un trou noir en rotation, l'orbite circulaire n'existe que dans le plan équatorial : vous n'y êtes pas", "Around a spinning black hole, circular orbits only exist in the equatorial plane: you are not in it"],
	"avis_sur_place_impossible": ["Impossible de rester sur place ici : l'espace entraîne tout", "Hovering is impossible here: space drags everything along"],
	"repere_cap": ["cap", "heading"],
	"repere_arriere": ["arrière", "behind"],
	"b_freiner": ["← freiner", "← brake"],
	"b_accelerer": ["→ accélérer", "→ speed up"],
	"b_vers": ["↑ vers l'astre", "↑ to the body"],
	"b_oppose": ["↓ s'éloigner", "↓ away"],
	"b_orbite": ["B orbite ici", "B orbit here"],
	"b_sur_place": ["S sur place", "S hover"],
	"b_poussee_moins": ["PgBas poussée ÷10", "PgDn thrust ÷10"],
	"b_poussee_plus": ["PgHaut ×10", "PgUp ×10"],
	"b_temps_moins": [", temps −", ", time −"],
	"b_temps_plus": [". temps +", ". time +"],
	"b_recommencer": ["R recommencer", "R restart"],
	"b_ecole": ["L école", "L school"],
	"b_aide": ["F1 aide", "F1 help"],
	"poste_trajet": ["r = [b]%s GM/c²[/b] = %s", "r = [b]%s GM/c²[/b] = %s"],
	"poste_horloges": ["À bord [b]%s[/b] · au loin [b]%s[/b] (une seconde de bord vaut %s s lointaines)", "On board [b]%s[/b] · far away [b]%s[/b] (one second on board is %s far-away seconds)"],
	"poste_horloges_horizon": ["À bord [b]%s[/b] · au loin, plus d'heure", "On board [b]%s[/b] · far away, no time left"],
	"poste_poussee": ["Poussée réglée [b]%s g[/b] · rester sur place ici : %s", "Thrust setting [b]%s g[/b] · hovering here: %s"],
	"poste_energie": ["Énergie E = [b]%s[/b] · propulsion dépensée [b]%s c[/b]", "Energy E = [b]%s[/b] · propulsion spent [b]%s c[/b]"],
	"aide_complete": [
		"PILOTAGE ASSISTÉ (par défaut) — la vue suit l'astre\n→ accélérer : pousser dans le sens du mouvement, l'orbite s'élargit\n← freiner : pousser contre le mouvement, l'orbite se resserre\n↑ pousser vers l'astre · ↓ à l'opposé\nB se mettre en orbite circulaire ici · S rester sur place\nPgHaut / PgBas poussée × 10 / ÷ 10 · « . » / « , » temps plus rapide / plus lent\nR recommencer · L école de pilotage · F pilotage libre\n\nAFFICHAGE\nG schémas (pilotage, espace-temps, aucun) · H instruments (essentiel, tout, aucun)\nQ équations en direct · N niveau du cours · F2 / F3 taille des textes · K habitacle\n\nIMAGE\nV vue arrière · O / P exposition · D disque · T disque à 9 000 K · M Voie lactée\n\nF1 fermer cette aide · Échap quitter",
		"ASSISTED FLIGHT (default) — the view follows the body\n→ speed up: thrust along the motion, the orbit widens\n← brake: thrust against the motion, the orbit tightens\n↑ thrust towards the body · ↓ away from it\nB go into a circular orbit here · S hover\nPgUp / PgDn thrust × 10 / ÷ 10 · “.” / “,” time faster / slower\nR restart · L flight school · F free flight\n\nDISPLAY\nG diagrams (piloting, spacetime, none) · H instruments (essential, all, none)\nQ live equations · N lesson level · F2 / F3 text size · K cockpit\n\nPICTURE\nV rear view · O / P exposure · D disc · T disc at 9,000 K · M Milky Way\n\nF1 close this help · Esc quit",
	],
	"aide": [
		"Flèches : orienter · A/E : roulis · Espace : pousser · X : freiner · PgHaut/PgBas : poussée ×10 · , et . : temps · V : vue arrière · T, D : disque · O/P : exposition · M : Voie lactée · G : schémas · N : niveau du cours · H : instruments · R : recommencer · Échap : quitter",
		"Arrows: turn · A/E: roll · Space: thrust · X: brake · PgUp/PgDn: thrust ×10 · , and . : time · V: rear view · T, D: disc · O/P: exposure · M: Milky Way · G: diagrams · N: lesson level · H: instruments · R: restart · Esc: quit",
	],
	"lentille_titre": ["Lentille gravitationnelle", "Gravitational lens"],
	"lentille_modele": [
		"Une galaxie d'avant-plan (au centre) dévie la lumière d'un quasar et de galaxies bien plus lointains. Chaque point de l'image est calculé par l'équation de la lentille.",
		"A foreground galaxy (centre) bends the light of a quasar and of far more distant galaxies. Every point of the picture is computed with the lens equation.",
	],
	"lentille_reglages": ["RÉGLAGES", "SETTINGS"],
	"lentille_q": ["aplatissement de la galaxie (rapport d'axes)", "galaxy flattening (axis ratio)"],
	"lentille_source": ["position vraie du quasar", "true position of the quasar"],
	"lentille_images": ["ce qu'on voit", "what you see"],
	"lentille_fig_0": ["un anneau d'Einstein", "an Einstein ring"],
	"lentille_fig_1": ["1 image, peu déformée", "1 image, slightly distorted"],
	"lentille_fig_2": ["2 images, de part et d'autre", "2 images, on either side"],
	"lentille_fig_3": ["3 images (pointe de caustique à nu)", "3 images (naked cusp)"],
	"lentille_fig_4b": ["4 images, dont trois proches fondues en arc", "4 images, three of them merging into an arc"],
	"lentille_fig_4": ["4 images : croix d'Einstein", "4 images: Einstein cross"],
	"lentille_reel": ["DANS LE CIEL", "IN THE SKY"],
	"lentille_reel_texte": [
		"Croix : Q2237+0305 (Pégase), quasar à z = 1,695 vu quatre fois autour du noyau d'une galaxie à z = 0,039, dans 1,8 seconde d'arc. Anneau presque complet : B1938+666.",
		"Cross: Q2237+0305 (Pegasus), a quasar at z = 1.695 seen four times around the core of a galaxy at z = 0.039, within 1.8 arcseconds. Nearly complete ring: B1938+666.",
	],
	"lentille_sans": ["Lentille retirée : le ciel tel qu'il serait sans la galaxie.", "Lens removed: the sky as it would be without the galaxy."],
	"lentille_plan": ["Plan de la source : caustique et position du quasar", "Source plane: caustic and quasar position"],
	"lentille_legende_ronde": ["galaxie ronde : la caustique se réduit au point central · cercle : coupure", "round galaxy: the caustic shrinks to the central point · circle: cut"],
	"lentille_legende": ["jaune : caustique (4 images dedans) · gris : coupure (2 images dedans)", "yellow: caustic (4 images inside) · grey: cut (2 images inside)"],
	"lentille_aide": [
		"Flèches : déplacer le quasar · A/E : aplatir ou arrondir la galaxie · 1 à 5 : anneau, croix, arc, double, simple · L : lumière de la galaxie · C : courbe critique · S : sans la lentille · N : niveau du cours · R : recommencer · Échap : quitter",
		"Arrows: move the quasar · A/E: flatten or round the galaxy · 1 to 5: ring, cross, arc, double, single · L: galaxy light · C: critical curve · S: without the lens · N: lesson level · R: restart · Esc: quit",
	],
}

static var langue := 0

static func t(cle: String) -> String:
	return insecables(T[cle][langue]) if T.has(cle) else cle

## En français, espace insécable avant ; : ! ? pour qu'aucune ligne ne commence par un signe.
static func insecables(s: String) -> String:
	if langue != 0:
		return s
	return s.replace(" ;", "\u00a0;").replace(" :", "\u00a0:").replace(" !", "\u00a0!").replace(" ?", "\u00a0?")

## Nombre à trois chiffres significatifs, avec puissance de dix lisible.
static func nombre(v: float) -> String:
	if is_nan(v):
		return "—"
	if is_inf(v):
		return "∞"
	var a := absf(v)
	var s: String
	if a == 0.0:
		s = "0"
	elif a >= 1.0e5 or a < 1.0e-3:
		var e := int(floor(log(a) / log(10.0)))
		if a / pow(10.0, e) >= 9.995:   # l'arrondi du logarithme ne doit pas donner « 10,00·10¹¹ »
			e += 1
		s = "%.2f·10%s" % [v / pow(10.0, e), exposant(e)]
	elif a >= 100.0:
		s = "%.0f" % v
	elif a >= 10.0:
		s = "%.1f" % v
	elif a >= 1.0:
		s = "%.2f" % v
	else:
		s = "%.4f" % v
	return s.replace(".", ",") if langue == 0 else s

## Nombre à cinq décimales pour comparer deux calculs ; en dessous du bruit d'arrondi, zéro.
static func fin(v: float) -> String:
	if is_nan(v):
		return "—"
	if absf(v) < 5.0e-10:
		return "0"
	if absf(v) < 1.0e-3 or absf(v) >= 1.0e4:
		return nombre(v).replace("-", "−")
	var s := "%.5f" % absf(v)
	return ("−" if v < 0.0 else "") + (s.replace(".", ",") if langue == 0 else s)

## Graduation : 2, 30, 6000, 3·10⁵.
static func compact(v: float) -> String:
	if v >= 1.0e4:
		var e := int(roundf(floorf(log(v) / log(10.0) + 1.0e-9)))
		return "%d·10%s" % [roundi(v / pow(10.0, e)), exposant(e)]
	return nombre(v) if v < 1.0 else str(roundi(v))

## Entier en caractères supérieurs : 10⁻⁷ et non 10^-7.
static func exposant(e: int) -> String:
	var r := "⁻" if e < 0 else ""
	for c in str(absi(e)):
		r += "⁰¹²³⁴⁵⁶⁷⁸⁹"[int(c)]
	return r

static func duree(s: float) -> String:
	if is_nan(s) or is_inf(s):
		return "—"
	var a := absf(s)
	var u := [[3.15576e16, ["milliards d'années", "billion years"]], [3.15576e13, ["millions d'années", "million years"]],
		[3.15576e7, ["ans", "years"]], [86400.0, ["jours", "days"]], [3600.0, ["h", "h"]], [60.0, ["min", "min"]],
		[1.0, ["s", "s"]], [1.0e-3, ["ms", "ms"]], [1.0e-6, ["µs", "µs"]], [1.0e-9, ["ns", "ns"]]]
	for e in u:
		if a >= e[0] or e[0] == 1.0e-9:
			return "%s %s" % [nombre(s / e[0]), e[1][langue]]
	return nombre(s) + " s"

static func longueur(m: float) -> String:
	var a := absf(m)
	var u := [[9.4607304725808e15, ["années-lumière", "light-years"]], [1.495978707e11, ["ua", "au"]],
		[1000.0, ["km", "km"]], [1.0, ["m", "m"]]]
	for e in u:
		if a >= e[0] or e[0] == 1.0:
			return "%s %s" % [nombre(m / e[0]), e[1][langue]]
	return nombre(m) + " m"

## `un_moins` : 1 − β quand on le connaît sans soustraction (croisière) ; sinon négatif.
static func vitesse(beta: float, un_moins := -1.0) -> String:
	if is_nan(beta):
		return t("impossible")
	if beta > 0.9999:
		return "c × (1 − %s)" % nombre(un_moins if un_moins >= 0.0 else 1.0 - beta)
	if beta < 0.001:
		return "%s km/s" % nombre(beta * 299792.458)
	return "%s c" % nombre(beta)

static func acceleration(ms2: float) -> String:
	if is_nan(ms2):
		return t("impossible")
	return "%s g" % nombre(ms2 / 9.80665)
