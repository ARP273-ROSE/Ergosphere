class_name Equations
extends Control
## Les équations de la relativité générale, évaluées en direct là où se trouve le vaisseau.
## Chaque carte : la formule, ses valeurs numériques du moment (unités géométriques G = c = M = 1, coordonnées de
## Kerr-Schild t, x, y, z), une phrase qui dit ce qu'elle signifie, et la séance du cours où elle est établie
## (É. Parizot, Relativité générale, master 2025-2026). Les nombres viennent du cœur de calcul : métrique exacte,
## symboles de Christoffel et tenseur de Riemann par dérivation automatique.

const BLEU := Color(0.54, 0.71, 1.0)
const AMBRE := Color(1.0, 0.81, 0.44)
const VERT := Color(0.5, 0.84, 0.63)
const ROUGE := Color(1.0, 0.42, 0.37)
const GRIS := Color(0.6, 0.64, 0.72)
const CLAIR := Color(0.9, 0.93, 0.98)
const LARGEUR := 640.0
const AXES := ["t", "x", "y", "z"]

const T := {
	"titre": ["LES ÉQUATIONS, EN DIRECT", "THE EQUATIONS, LIVE"],
	"unites": ["unités : G = c = M = 1 · coordonnées (t, x, y, z) de Kerr-Schild", "units: G = c = M = 1 · Kerr-Schild coordinates (t, x, y, z)"],
	"cours": ["cours, séance", "course, session"],
	"t1": ["1 · La métrique : la règle qui mesure durées et longueurs", "1 · The metric: the ruler for durations and lengths"],
	"plat": ["f = 0 : espace-temps plat", "f = 0: flat spacetime"],
	"e1": ["Loin de l'astre, la diagonale vaut (−1, 1, 1, 1) et le reste 0 : c'est la relativité restreinte. Tout écart à ces valeurs, c'est la gravitation. Le coin en haut à gauche (temps-temps) règle les horloges : une horloge immobile ici bat %s seconde par seconde lointaine.",
		"Far from the body the diagonal is (−1, 1, 1, 1) and the rest 0: that is special relativity. Any departure from these values is gravity. The top-left corner (time-time) sets the clocks: a clock at rest here ticks %s second per far-away second."],
	"e1b": ["Ici ce coin est positif : rester immobile est impossible, « ne pas bouger » n'est plus une direction du temps.",
		"Here that corner is positive: staying at rest is impossible, \"not moving\" is no longer a direction of time."],
	"t2": ["2 · Votre quadrivitesse : votre direction dans l'espace-temps", "2 · Your four-velocity: your direction in spacetime"],
	"e2": ["Pendant une seconde à votre montre, t avance de %s. La métrique appliquée à u donne toujours −1 : dans l'espace-temps, tout le monde avance à la même vitesse, c.",
		"During one second on your watch, t advances by %s. The metric applied to u always gives −1: in spacetime everyone moves at the same speed, c."],
	"toujours": ["toujours −1", "always −1"],
	"t3": ["3 · L'équation géodésique : la chute libre", "3 · The geodesic equation: free fall"],
	"courbure": ["courbure  −Γuu", "curvature  −Γuu"],
	"moteurs": ["moteurs  a", "engines  a"],
	"total": ["total", "total"],
	"e3_libre": ["Moteurs coupés (a = 0) : vous allez « tout droit ». Les nombres de la colonne courbure ne sont pas une force : c'est la grille de coordonnées, courbée par la masse, qui les fait apparaître. Γ se calcule avec les dérivées de g.",
		"Engines off (a = 0): you are going \"straight\". The numbers in the curvature column are not a force: they appear because the coordinate grid is bent by the mass. Γ is built from the derivatives of g."],
	"e3_pousse": ["Moteurs allumés : la colonne moteurs s'ajoute, et vous quittez la géodésique. C'est la seule vraie force à bord, celle que vous sentez dans votre siège.",
		"Engines on: the engines column is added and you leave the geodesic. It is the only real force on board, the one you feel in your seat."],
	"t4": ["4 · Ce qui se conserve : les symétries", "4 · What is conserved: the symmetries"],
	"e4": ["Cet espace-temps ne dépend ni de t, ni de l'angle autour de l'axe. À chaque symétrie sa grandeur conservée : énergie et moment cinétique, par kilogramme. Moteurs coupés, ces deux nombres ne bougent pas ; allumez-les et regardez.",
		"This spacetime depends neither on t nor on the angle around the axis. Each symmetry gives a conserved quantity: energy and angular momentum, per kilogram. Engines off, these two numbers stay put; switch them on and watch."],
	"lie": ["E < 1 : lié à l'astre", "E < 1: bound to the body"],
	"libre": ["E ≥ 1 : peut s'échapper", "E ≥ 1: can escape"],
	"t5": ["5 · La courbure, et l'équation d'Einstein", "5 · Curvature, and Einstein's equation"],
	"vide": ["ici, le vide : T = 0, donc R_{μν} = 0", "here, vacuum: T = 0, hence R_{μν} = 0"],
	"verifie": ["calculé ici : nul aux arrondis près", "computed here: zero up to rounding"],
	"schw": ["sans rotation : 48/r⁶ =", "without spin: 48/r⁶ ="],
	"e5": ["La matière dit à l'espace-temps comment se courber. Hors de l'astre il n'y a pas de matière, donc le tenseur de Ricci est nul — le programme le recalcule à chaque image. Il reste pourtant de la courbure : celle de marée (Riemann), qui étire et écrase. K la mesure ; elle explose près du centre.",
		"Matter tells spacetime how to curve. Outside the body there is no matter, so the Ricci tensor vanishes — the program recomputes it every frame. Yet curvature remains: tidal curvature (Riemann), which stretches and squeezes. K measures it; it blows up near the centre."],
}

var _e := {}
var _police: Font
var _gras: Font


func _ready() -> void:
	_police = load("res://polices/SourceSans3-Regular.otf")
	_gras = load("res://polices/SourceSans3-Semibold.otf")
	custom_minimum_size = Vector2(LARGEUR, 900)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func maj(e: Dictionary) -> void:
	_e = e
	queue_redraw()


static func _t(cle: String) -> String:
	return Textes.insecables(T[cle][Textes.langue])


## Nombre à quatre chiffres après la virgule, signe compris ; notation scientifique hors de portée.
static func _n(v: float, signe := true) -> String:
	if is_nan(v):
		return "—"
	var a := absf(v)
	var s: String
	if a != 0.0 and (a < 1.0e-3 or a >= 1.0e5):
		var ex := int(floorf(log(a) / log(10.0)))
		s = ("%.2f" % (a / pow(10.0, ex))) + "·10^{" + str(ex).replace("-", "−") + "}"
	else:
		s = "%.4f" % a
	if Textes.langue == 0:
		s = s.replace(".", ",")
	return ("−" if v < 0.0 else ("+" if signe else "")) + s


## Écrit une formule avec indices `_{…}` et exposants `^{…}` ; rend l'abscisse de fin.
func _f(pos: Vector2, texte: String, couleur := CLAIR, taille := 17, gras := false, mesure := false) -> float:
	var police := _gras if gras else _police
	var x := pos.x
	var i := 0
	var n := texte.length()
	while i < n:
		var mode := 0
		if i + 1 < n and texte[i + 1] == "{" and (texte[i] == "_" or texte[i] == "^"):
			mode = 1 if texte[i] == "_" else 2
			i += 2
		var j := i
		if mode != 0:
			j = texte.find("}", i)
		else:
			while j < n and not (j + 1 < n and texte[j + 1] == "{" and (texte[j] == "_" or texte[j] == "^")):
				j += 1
		var morceau := texte.substr(i, j - i)
		var t := taille if mode == 0 else int(taille * 0.68)
		var dy := 0.0 if mode == 0 else (taille * 0.22 if mode == 1 else -taille * 0.42)
		if not mesure:
			draw_string(police, Vector2(x, pos.y + dy), morceau, HORIZONTAL_ALIGNMENT_LEFT, -1, t, couleur)
		x += police.get_string_size(morceau, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		i = j + (1 if mode != 0 else 0)
	return x


## Formule alignée à droite sur l'abscisse `x_fin`.
func _f_droite(x_fin: float, y: float, texte: String, couleur := CLAIR, taille := 17) -> void:
	var l := _f(Vector2.ZERO, texte, couleur, taille, false, true)
	_f(Vector2(x_fin - l, y), texte, couleur, taille)


## Titre de carte, avec le renvoi au cours à droite ; rend l'ordonnée suivante.
func _carte(y: float, cle: String, seances: String) -> float:
	draw_line(Vector2(0, y), Vector2(LARGEUR, y), Color(1, 1, 1, 0.14), 1.0)
	draw_string(_gras, Vector2(0, y + 22), _t(cle), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BLEU)
	var renvoi := "%s %s" % [_t("cours"), seances]
	var l := _police.get_string_size(renvoi, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(_police, Vector2(LARGEUR - l, y + 22), renvoi, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, VERT)
	return y + 50.0


## Paragraphe d'explication ; rend l'ordonnée suivante.
func _explication(y: float, texte: String) -> float:
	draw_multiline_string(_police, Vector2(0, y), texte, HORIZONTAL_ALIGNMENT_LEFT, LARGEUR, 14, -1, GRIS)
	return y + _police.get_multiline_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, LARGEUR, 14).y + 12.0


func _draw() -> void:
	if _e.is_empty():
		return
	var g: PackedFloat64Array = _e["g"]
	var u: PackedFloat64Array = _e["u"]
	var ub: PackedFloat64Array = _e["u_bas"]
	var x: PackedFloat64Array = _e["x"]
	var gam: PackedFloat64Array = _e["gamma_uu"]
	var mot: PackedFloat64Array = _e["moteurs"]
	var y := 18.0
	draw_string(_gras, Vector2(0, y), _t("titre"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CLAIR)
	y += 20.0
	draw_string(_police, Vector2(0, y), _t("unites") + "   ·   r = " + _n(_e["r"], false).replace("^{", "").replace("}", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GRIS)
	y += 16.0

	# 1 · métrique
	y = _carte(y, "t1", "9c, 14b")
	_f(Vector2(0, y), "ds² = g_{μν} dx^{μ} dx^{ν}")
	_f(Vector2(250, y), "g_{μν} = η_{μν} + f l_{μ} l_{ν}")
	y += 28.0
	var fx := _f(Vector2(0, y), "f = 2r³ / (r⁴ + a²z²) = ", CLAIR, 16)
	fx = _f(Vector2(fx, y), _n(_e["f"], false), AMBRE, 16)
	_f(Vector2(fx + 18, y), "(" + _t("plat") + ")", GRIS, 13)
	y += 30.0
	for k in 4:
		_f(Vector2(150.0 + 118.0 * k + 60.0, y), AXES[k], GRIS, 13)
	y += 6.0
	var haut := y
	for i in 4:
		y += 24.0
		if i == 0:
			_f(Vector2(40, y + 36.0), "g_{μν} =", CLAIR, 17)
		_f(Vector2(126, y), AXES[i], GRIS, 13)
		for k in 4:
			var v: float = g[4 * i + k]
			var plat := -1.0 if (i == 0 and k == 0) else (1.0 if i == k else 0.0)
			# en couleur : ce qui s'écarte de l'espace-temps plat
			_f_droite(150.0 + 118.0 * k + 104.0, y, _n(v), AMBRE if absf(v - plat) > 5.0e-5 else GRIS, 16)
	# crochets de la matrice
	for cote in [[146.0, 1.0], [150.0 + 118.0 * 3 + 112.0, -1.0]]:
		var bx: float = cote[0]
		var s: float = cote[1]
		draw_polyline(PackedVector2Array([Vector2(bx + 7.0 * s, haut + 4), Vector2(bx, haut + 4), Vector2(bx, y + 8), Vector2(bx + 7.0 * s, y + 8)]), CLAIR, 1.5)
	y += 34.0
	if g[0] < 0.0:
		y = _explication(y, _t("e1") % _n(sqrt(-g[0]), false).replace("^{", "").replace("}", ""))
	else:
		y = _explication(y, _t("e1") % "—" + " " + _t("e1b"))

	# 2 · quadrivitesse
	y = _carte(y, "t2", "11a")
	fx = _f(Vector2(0, y), "u^{μ} = dx^{μ}/dτ = ( ")
	for k in 4:
		fx = _f(Vector2(fx, y), _n(u[k]) + (" ;  " if k < 3 else ""), AMBRE)
	_f(Vector2(fx, y), " )")
	y += 28.0
	fx = _f(Vector2(0, y), "g_{μν} u^{μ} u^{ν} = ")
	fx = _f(Vector2(fx, y), _n(_e["norme"]), AMBRE)
	_f(Vector2(fx + 18, y), "(" + _t("toujours") + ")", GRIS, 13)
	y += 26.0
	y = _explication(y, _t("e2") % _n(u[0], false).replace("^{", "").replace("}", ""))

	# 3 · géodésique
	y = _carte(y, "t3", "7a, 9a")
	_f(Vector2(0, y), "d²x^{μ}/dτ² = − Γ^{μ}_{αβ} u^{α} u^{β} + a^{μ}")
	y += 30.0
	var cols := [250.0, 420.0, 590.0]
	var noms := ["courbure", "moteurs", "total"]
	for c in 3:
		var lt := _police.get_string_size(_t(noms[c]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(_police, Vector2(cols[c] - lt, y), _t(noms[c]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GRIS)
	var pousse := false
	for k in 4:
		y += 24.0
		_f(Vector2(40, y), "μ = " + AXES[k], GRIS, 15)
		_f_droite(cols[0], y, _n(-gam[k]), AMBRE, 16)
		pousse = pousse or mot[k] != 0.0
		_f_droite(cols[1], y, _n(mot[k]), ROUGE if mot[k] != 0.0 else GRIS, 16)
		_f_droite(cols[2], y, _n(mot[k] - gam[k]), CLAIR, 16)
	y += 32.0
	y = _explication(y, _t("e3_pousse" if pousse else "e3_libre"))

	# 4 · grandeurs conservées
	y = _carte(y, "t4", "13b")
	fx = _f(Vector2(0, y), "E = − u_{t} = ")
	fx = _f(Vector2(fx, y), _n(_e["energie"], false), AMBRE)
	_f(Vector2(fx + 14, y), "(" + _t("lie" if _e["energie"] < 1.0 else "libre") + ")", GRIS, 13)
	fx = _f(Vector2(360, y), "L_{z} = x u_{y} − y u_{x} = ")
	_f(Vector2(fx, y), _n(_e["moment_z"]), AMBRE)
	y += 26.0
	y = _explication(y, _t("e4"))

	# 5 · courbure
	y = _carte(y, "t5", "9b, 10b, 12b")
	_f(Vector2(0, y), "G_{μν} = (8πG/c⁴) T_{μν}")
	_f(Vector2(270, y), _t("vide"), CLAIR, 15)
	y += 28.0
	fx = _f(Vector2(0, y), "max |R_{μν}| = ")
	fx = _f(Vector2(fx, y), _n(_e["ricci_max"], false), AMBRE)
	_f(Vector2(fx + 14, y), "(" + _t("verifie") + ")", GRIS, 13)
	y += 28.0
	fx = _f(Vector2(0, y), "K = R_{μανβ} R^{μανβ} = ")
	fx = _f(Vector2(fx, y), _n(_e["kretschmann"], false), AMBRE)
	if _e["rotation"] == 0.0:
		_f(Vector2(fx + 18, y), _t("schw") + " " + _n(48.0 / pow(_e["r"], 6.0), false), GRIS, 13)
	y += 26.0
	y = _explication(y, _t("e5"))
	if absf(custom_minimum_size.y - y) > 1.0:
		custom_minimum_size.y = y
