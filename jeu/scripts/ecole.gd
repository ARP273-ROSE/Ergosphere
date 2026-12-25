class_name Ecole
extends VBoxContainer
## École de pilotage : huit leçons courtes, une à la fois. Ce script affiche ; le but de chaque leçon est vérifié par
## le cœur sur l'état réel du vol (crates/ergosphere-coeur/src/ecole.rs, mêmes clés, même ordre).

signal choisie(numero: int)

const BLEU := "#8ab4ff"
const AMBRE := "#ffcf70"
const VERT := "#80d6a1"
const GRIS := "#a3adbd"

const LECONS := [
	{"cle": "lire",
		"titre": ["ne touchez à rien",
			"hands off"],
		"but": ["But : faites un quart de tour sans pousser.",
			"Goal: go a quarter of the way round without thrusting."],
		"geste": ["Regardez la vue de dessus : la flèche ambre est le vaisseau, les tirets clairs sa trajectoire à venir. Sur l’image, le repère « cap » montre où il va.",
			"Watch the top view: the amber arrow is the ship, the light dashes its path ahead. On the picture, the “heading” mark shows where it is going."],
		"pourquoi": ["Vous êtes en orbite circulaire à 30 GM/c², moteurs coupés : c’est une chute libre, une géodésique. Rien ne vous retient et pourtant vous ne tombez pas : votre vitesse de côté (0,19 c) vous fait sans cesse « rater » l’astre. Votre horloge bat plus lentement que celle d’un observateur lointain, d’un facteur √(1 − 3GM/rc²).",
			"You are on a circular orbit at 30 GM/c², engines off: this is free fall, a geodesic. Nothing holds you and yet you do not fall: your sideways speed (0.19 c) makes you keep “missing” the body. Your clock runs slower than a far-away observer’s, by a factor √(1 − 3GM/rc²)."],
		"bravo": ["Un quart de tour sans carburant : en orbite, on ne pilote pas, on tombe juste à côté.",
			"A quarter turn without fuel: in orbit you do not steer, you just fall alongside."],
	},
	{"cle": "descendre",
		"titre": ["freiner pour descendre",
			"brake to go down"],
		"but": ["But : amenez le point bas de l’orbite prévue sous r = 20 GM/c² (sans tomber dans le trou).",
			"Goal: bring the low point of the predicted orbit below r = 20 GM/c² (without falling into the hole)."],
		"geste": ["Tenez ← (freiner) une seconde ou deux, relâchez, regardez les tirets : l’orbite devient un ovale qui plonge de l’autre côté. Recommencez par petites touches.",
			"Hold ← (brake) for a second or two, release, watch the dashes: the orbit becomes an oval that dips on the far side. Repeat in short bursts."],
		"pourquoi": ["Pousser vers l’astre ne fait pas descendre durablement : on gagne de la vitesse et on remonte. Pour descendre il faut perdre du moment cinétique L, donc freiner. Sur le potentiel effectif, la ligne E descend et la cuvette se déplace : le point de rebroussement de gauche (le périastre) glisse vers le trou.",
			"Thrusting towards the body does not lower you for long: you gain speed and climb back. To go down you must lose angular momentum L, so you brake. On the effective potential the E line drops and the well shifts: the left turning point (the periapsis) slides towards the hole."],
		"bravo": ["Votre orbite plonge maintenant sous r = 20. Vous avez freiné ici, et c’est de l’autre côté qu’elle a baissé.",
			"Your orbit now dips below r = 20. You braked here, and it is the far side that came down."],
	},
	{"cle": "circulariser",
		"titre": ["arrondir l’orbite en bas",
			"round the orbit off down below"],
		"but": ["But : une orbite presque ronde sous r = 24 GM/c².",
			"Goal: a nearly round orbit below r = 24 GM/c²."],
		"geste": ["Laissez-vous descendre jusqu’au point bas (touche « . » : le temps passe plus vite), puis freinez là-bas, et seulement là : le point haut descend à son tour. S’il en manque, attendez le passage suivant au point bas ; freiner sans relâche ferait tomber. En dernier recours, B (« orbite ici ») fait la correction exacte d’un coup.",
			"Coast down to the low point (“.” key: time runs faster), then brake there, and only there: the high point comes down in turn. If it is not enough, wait for the next pass at the low point; braking non-stop would make you fall. As a last resort, B (“orbit here”) makes the exact correction at once."],
		"pourquoi": ["C’est le transfert de Hohmann des ingénieurs : une poussée change l’orbite partout sauf à l’endroit où on la donne. Freiner au point haut abaisse le point bas ; freiner au point bas abaisse le point haut. Plus bas, on tourne plus vite (ω² = GM/r³ reste vraie dans Schwarzschild) alors qu’on a freiné deux fois.",
			"This is the engineers’ Hohmann transfer: a burn changes the orbit everywhere except where you make it. Braking at the high point lowers the low point; braking at the low point lowers the high point. Lower down you go round faster (ω² = GM/r³ still holds in Schwarzschild) even though you braked twice."],
		"bravo": ["Orbite ronde, plus basse. Regardez les horloges : le temps de bord a encore ralenti par rapport au loin.",
			"Round orbit, lower down. Look at the clocks: on-board time has slowed further compared with far away."],
	},
	{"cle": "monter",
		"titre": ["accélérer pour monter",
			"speed up to climb"],
		"but": ["But : amenez le point haut de l’orbite prévue au-dessus de r = 40 GM/c², en restant lié (E < 1).",
			"Goal: bring the high point of the predicted orbit above r = 40 GM/c², staying bound (E < 1)."],
		"geste": ["Tenez → (accélérer) par petites touches et surveillez la ligne « énergie E » : si elle atteint 1, vous partez pour de bon.",
			"Hold → (speed up) in short bursts and watch the “energy E” line: if it reaches 1, you leave for good."],
		"pourquoi": ["Accélérer augmente E et L. Sur le potentiel effectif, la ligne E monte et le point de rebroussement de droite (l’apoastre) s’éloigne ; à E = 1 il part à l’infini : c’est la vitesse de libération. Tout en haut de l’orbite, vous irez plus lentement qu’ici.",
			"Speeding up raises E and L. On the effective potential the E line rises and the right turning point (the apoapsis) moves out; at E = 1 it goes to infinity: that is escape velocity. At the top of the orbit you will be moving slower than here."],
		"bravo": ["Point haut au-dessus de r = 40, et toujours lié à l’astre.",
			"High point above r = 40, and still bound to the body."],
	},
	{"cle": "surplace",
		"titre": ["rester sur place",
			"hover"],
		"but": ["But : restez immobile huit secondes et comparez les deux horloges.",
			"Goal: stay still for eight seconds and compare the two clocks."],
		"geste": ["Appuyez sur S (« sur place »). Lisez la poussée qu’il faut (en g) et le rapport des horloges. Une flèche vous rend la main.",
			"Press S (“hover”). Read the thrust it takes (in g) and the ratio of the clocks. Any arrow gives you back control."],
		"pourquoi": ["Rester immobile n’est pas « ne rien faire » : il faut pousser sans arrêt, avec l’accélération GM/(r²√(1 − 2GM/rc²)), qui devient infinie à l’horizon. Ouvrez les équations en direct (Q) : la colonne des moteurs annule exactement la colonne de la courbure. Immobile, votre horloge ralentit de √(1 − 2GM/rc²) : moins qu’en orbite au même rayon, où la vitesse s’ajoute.",
			"Hovering is not “doing nothing”: you must thrust all the time, with acceleration GM/(r²√(1 − 2GM/rc²)), which becomes infinite at the horizon. Open the live equations (Q): the engine column exactly cancels the curvature column. Hovering, your clock slows by √(1 − 2GM/rc²): less than in orbit at the same radius, where speed adds its share."],
		"bravo": ["Huit secondes immobile, moteurs allumés en permanence : c’est le prix du sur-place.",
			"Eight seconds hovering, engines on throughout: that is the price of staying put."],
	},
	{"cle": "isco",
		"titre": ["la dernière orbite stable",
			"the last stable orbit"],
		"but": ["But : une orbite presque ronde entre r = 6 et r = 9 GM/c².",
			"Goal: a nearly round orbit between r = 6 and r = 9 GM/c²."],
		"geste": ["Freinez pour faire plonger le point bas vers r ≈ 7 (pas plus bas : sous 6, plus rien ne vous retient), laissez-vous descendre jusque-là, puis B (« orbite ici »).",
			"Brake to make the low point dip to r ≈ 7 (no lower: below 6 nothing holds you), coast down to it, then B (“orbit here”)."],
		"pourquoi": ["Chez Newton on peut tourner aussi bas qu’on veut. Ici le terme en 1/r³ du potentiel effectif l’emporte près du trou : sous r = 6 GM/c² la cuvette disparaît, il n’y a plus d’orbite circulaire stable. C’est là que finit le disque d’accrétion, tracé en vert sur la vue de dessus. Entre 6 et 3 une orbite circulaire existe encore mais le moindre écart la fait tomber ou partir.",
			"With Newton you can orbit as low as you like. Here the 1/r³ term of the effective potential wins near the hole: below r = 6 GM/c² the well vanishes, there is no stable circular orbit any more. That is where the accretion disc ends, drawn in green in the top view. Between 6 and 3 a circular orbit still exists but the slightest nudge makes it fall or fly off."],
		"bravo": ["Vous tournez au ras de la dernière orbite stable, à près de la moitié de la vitesse de la lumière.",
			"You are orbiting just above the last stable orbit, at nearly half the speed of light."],
	},
	{"cle": "fuir",
		"titre": ["s’échapper",
			"escape"],
		"but": ["But : atteignez E ≥ 1, trajectoire prévue « vous partez à l’infini ».",
			"Goal: reach E ≥ 1, predicted path “you leave for infinity”."],
		"geste": ["Tenez → (accélérer). Si c’est trop lent, PgHaut multiplie la poussée par dix. La propulsion dépensée s’affiche : comparez-la à celle d’une descente.",
			"Hold → (speed up). If it is too slow, PgUp multiplies the thrust by ten. The propulsion spent is shown: compare it with a descent."],
		"pourquoi": ["E est l’énergie totale par unité de masse, énergie de masse comprise, mesurée de très loin. E = 1 : on arrive à l’infini avec une vitesse nulle. Accélérer dans le sens du mouvement est le moyen le moins cher d’augmenter E (effet Oberth) : la même poussée rapporte plus quand on va déjà vite, donc en bas de l’orbite.",
			"E is the total energy per unit mass, rest energy included, measured from far away. E = 1: you reach infinity with zero speed. Thrusting along the motion is the cheapest way to raise E (Oberth effect): the same thrust pays more when you are already fast, that is at the bottom of the orbit."],
		"bravo": ["E ≥ 1 : moteurs coupés, vous ne reviendrez plus.",
			"E ≥ 1: engines off, you will not come back."],
	},
	{"cle": "plonger",
		"titre": ["franchir l’horizon",
			"cross the horizon"],
		"but": ["But : passez sous l’horizon (r = 2 GM/c²) et observez l’horloge lointaine.",
			"Goal: go below the horizon (r = 2 GM/c²) and watch the far-away clock."],
		"geste": ["R (recommencer), puis freinez longtemps (←) jusqu’à ce que la prévision annonce l’horizon. Le temps ralentit tout seul près du trou : regardez le ciel se refermer.",
			"R (restart), then brake for a long time (←) until the forecast announces the horizon. Time slows down by itself near the hole: watch the sky close in."],
		"pourquoi": ["À bord, rien de spécial à l’horizon : le temps de bord reste fini (quelques minutes ici) jusqu’à la singularité. Vu de loin, l’horloge lointaine s’emballe : dτ/dt tend vers 0, le vaisseau semble se figer et rougir, il n’est jamais « vu » franchir l’horizon. Dessous, r joue le rôle du temps : aucune poussée ne fait remonter, comme on ne remonte pas vers hier.",
			"On board, nothing special happens at the horizon: on-board time stays finite (a few minutes here) down to the singularity. Seen from afar, the far-away clock runs away: dτ/dt tends to 0, the ship seems to freeze and redden, it is never “seen” crossing. Below, r plays the part of time: no thrust takes you back up, just as you cannot go back to yesterday."],
		"bravo": ["Horizon franchi. Essayez de pousser vers le haut : r continue de diminuer.",
			"Horizon crossed. Try thrusting upwards: r keeps decreasing."],
	},
]
const T := {
	"entete": ["École de pilotage · leçon %d sur %d", "Flight school · lesson %d of %d"],
	"pourquoi": ["Pourquoi ça marche", "Why it works"],
	"suivante": ["Leçon suivante (Entrée)", "Next lesson (Enter)"],
	"precedente": ["Précédente (Retour arrière)", "Previous (Backspace)"],
}

var numero := 0
var reussie := false
var angle := 0.0              ## angle parcouru autour de l'astre depuis le début de la leçon (radians)
var immobile := 0.0           ## secondes réelles passées sur place depuis le début de la leçon
var _dernier := Vector3.ZERO
var _texte := RichTextLabel.new()
var _jauge := ProgressBar.new()
var _bravo := RichTextLabel.new()
var _prec := Button.new()
var _suiv := Button.new()


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	for t in [_texte, _bravo]:
		t.bbcode_enabled = true
		t.fit_content = true
		t.scroll_active = false
		t.custom_minimum_size = Vector2(440, 0)
		t.add_theme_font_size_override("normal_font_size", 15)
		t.add_theme_font_size_override("bold_font_size", 15)
		t.add_theme_color_override("default_color", Color(0.86, 0.9, 0.96))
	_jauge.max_value = 1.0
	_jauge.step = 0.001
	_jauge.show_percentage = false
	_jauge.custom_minimum_size = Vector2(440, 8)
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0.11, 0.13, 0.175)
	fond.set_corner_radius_all(4)
	var plein := StyleBoxFlat.new()
	plein.bg_color = Color(AMBRE)
	plein.set_corner_radius_all(4)
	_jauge.add_theme_stylebox_override("background", fond)
	_jauge.add_theme_stylebox_override("fill", plein)
	var boutons := HBoxContainer.new()
	boutons.add_theme_constant_override("separation", 8)
	_prec.text = _t("precedente")
	_suiv.text = _t("suivante")
	for b in [_prec, _suiv]:
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 14)
		habiller(b)
		boutons.add_child(b)
	_prec.pressed.connect(func() -> void: choisie.emit(numero - 1))
	_suiv.pressed.connect(func() -> void: choisie.emit(numero + 1))
	for e in [_texte, _jauge, _bravo, boutons]:
		add_child(e)


## Boutons sobres, communs à l'école et à la barre de pilotage.
static func habiller(b: Button) -> void:
	for etat in [["normal", Color(0.05, 0.065, 0.105)], ["hover", Color(0.1, 0.13, 0.2)], ["pressed", Color(0.3, 0.23, 0.1)]]:
		var fond := StyleBoxFlat.new()
		fond.bg_color = etat[1]
		fond.border_color = Color(0.2, 0.24, 0.33)
		fond.set_border_width_all(1)
		fond.set_corner_radius_all(6)
		fond.content_margin_left = 8
		fond.content_margin_right = 8
		fond.content_margin_top = 4
		fond.content_margin_bottom = 4
		b.add_theme_stylebox_override(etat[0], fond)
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	b.add_theme_color_override("font_disabled_color", Color(0.38, 0.42, 0.5))


static func _t(cle: String) -> String:
	return Textes.insecables(T[cle][Textes.langue])


static func _l(n: int, partie: String) -> String:
	return Textes.insecables(LECONS[n][partie][Textes.langue])


func poser(n: int) -> void:
	numero = clampi(n, 0, LECONS.size() - 1)
	reussie = false
	angle = 0.0
	immobile = 0.0
	_dernier = Vector3.ZERO
	_texte.text = "[color=%s][b]%s[/b][/color]\n[font_size=19][b]%s[/b][/font_size]\n[color=%s]%s[/color]\n\n%s\n\n[color=%s][b]%s.[/b] %s[/color]" % [
		BLEU, _t("entete") % [numero + 1, LECONS.size()], _majuscule(_l(numero, "titre")), AMBRE, _l(numero, "but"),
		_l(numero, "geste"), GRIS, _t("pourquoi"), _l(numero, "pourquoi")]
	_bravo.text = ""
	_bravo.visible = false
	_jauge.value = 0.0
	_prec.disabled = numero == 0
	_suiv.disabled = numero == LECONS.size() - 1


static func _majuscule(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


## À chaque image : position du vaisseau, durée réelle écoulée, tenu sur place ou non.
func suivre(position_astre: Vector3, duree: float, tenue: bool) -> void:
	if _dernier != Vector3.ZERO and position_astre != Vector3.ZERO:
		angle += _dernier.angle_to(position_astre)
	_dernier = position_astre
	if tenue:
		immobile += duree


## Avancement rendu par le cœur (0 à 1) ; une leçon réussie le reste.
func maj(avancement: float) -> void:
	if avancement >= 1.0 and not reussie:
		reussie = true
		_bravo.text = "[color=%s][b]%s[/b][/color]" % [VERT, _l(numero, "bravo")]
		_bravo.visible = true
	_jauge.value = 1.0 if reussie else avancement
