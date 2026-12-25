class_name Schemas
extends Control
## Schémas dessinés en direct d'après les instruments, en tracé vectoriel lissé.
## Vue 0 :
##   - le cadran « vitesse totale » : (dτ/dt)² + (v/c)² = 1 pour l'observateur immobile sur place ;
##   - le diagramme d'espace-temps (temps de Kerr-Schild en hauteur, rayon en largeur) avec la ligne
##     d'univers du vaisseau et les cônes de lumière, dont la pente sortante Δ/(r² + 2r + a²) est exacte.
## Vue 1 :
##   - la trajectoire vue de dessus, avec les orbites remarquables ;
##   - la courbure de l'espace : la surface de Flamm en fil de fer.
## Vue 2 (pilotage) :
##   - la trajectoire vue de dessus, avec celle que suivra le vaisseau moteurs coupés (tirets) ;
##   - le potentiel effectif V(r) et le niveau d'énergie E ; l'équation du mouvement radial, vérifiée en direct.
## Un instrument : aplats et traits francs, ni dégradé, ni halo, ni transparence.

const AA := true        # lissage des tracés
const BLEU := Color(0.54, 0.71, 1.0)
const AMBRE := Color(1.0, 0.81, 0.44)
const ROUGE := Color(1.0, 0.42, 0.37)
const VERT := Color(0.5, 0.84, 0.63)
const GRIS := Color(0.53, 0.57, 0.65)
const CLAIR := Color(0.86, 0.9, 0.96)
const FOND := Color(0.035, 0.05, 0.085)
const FILET := Color(0.12, 0.14, 0.19)
const REPERE := Color(0.075, 0.095, 0.14)        # repères de distance, discrets
const GRILLE := Color(0.11, 0.13, 0.175)
const AMBRE_SOMBRE := Color(0.2, 0.16, 0.085)    # ergosphère, surface d'une étoile
const ROUGE_SOMBRE := Color(0.155, 0.085, 0.1)   # sous l'horizon
const BLEU_SOMBRE := Color(0.105, 0.145, 0.23)   # intérieur d'un cône de lumière, zone interdite

var _m := {}
var _zone := Rect2()               # cadre du schéma en cours de tracé
var _par := {}
var _histoire := PackedVector2Array()
var _trace := PackedVector2Array()   # trajectoire vue de dessus (x, y de Kerr-Schild)
var _pos := Vector3.ZERO
var _police: Font
var _police_titre: Font
var _cadre := StyleBoxFlat.new()
var _formules := Formules.new()
## Trajectoire prévue moteurs coupés (voir `prevoir` de la liaison) ; vide : rien à tracer.
var prevue := {}
## Potentiel effectif (voir `colline` de la liaison) entre les rayons `_colline_bornes()`.
var colline := {}
## 0 : cadran et diagramme d'espace-temps ; 1 : vue de dessus et courbure de l'espace ; 2 : pilotage.
var vue := 0:
	set(v):
		vue = v
		custom_minimum_size = Vector2(470, 628 if v == 2 else 486)
		size = custom_minimum_size
		queue_redraw()


func _ready() -> void:
	_police = load("res://polices/SourceSans3-Regular.otf")
	_police_titre = load("res://polices/SourceSans3-Semibold.otf")
	vue = vue
	_cadre.bg_color = FOND
	_cadre.border_color = FILET
	_cadre.set_border_width_all(1)
	_cadre.set_corner_radius_all(8)
	_cadre.anti_aliasing = true


func effacer() -> void:
	_histoire.clear()
	_trace.clear()


func maj(m: Dictionary, par: Dictionary, pos: Vector3) -> void:
	_m = m
	_par = par
	_pos = pos
	var q := Vector2(pos.x, pos.y)
	if _trace.is_empty() or _trace[_trace.size() - 1].distance_to(q) > 0.01 * maxf(m["r"], 1.0):
		_trace.append(q)
		if _trace.size() > 3000:
			_trace = _trace.slice(1000)
	var p := Vector2(m["r"], m["t_ks"])
	if _histoire.is_empty() or _histoire[_histoire.size() - 1].distance_squared_to(p) > 0.0:
		_histoire.append(p)
		if _histoire.size() > 1200:
			_histoire = _histoire.slice(400)
	queue_redraw()


func _draw() -> void:
	if _m.is_empty():
		return
	if vue == 0:
		_cadran(Rect2(4, 6, size.x - 8, 152))
		_diagramme(Rect2(4, 190, size.x - 8, size.y - 194))
	elif vue == 2:
		_dessus(Rect2(4, 26, size.x - 8, 296))
		_potentiel(Rect2(4, 352, size.x - 8, 164))
		_equation_radiale(Rect2(4, 520, size.x - 8, 108))
	else:
		_dessus(Rect2(4, 26, size.x - 8, 252))
		if _par["rotation"] > 0.01:
			_entrainement(Rect2(4, 308, size.x - 8, size.y - 312))
		else:
			_plongement(Rect2(4, 308, size.x - 8, size.y - 312))


# ───────────────────────────── outils de tracé ─────────────────────────────

func _texte(pos: Vector2, t: String, couleur := GRIS, taille := 12, titre := false) -> void:
	var f := _police_titre if titre else _police
	if _zone.size.x > 0.0:   # une étiquette ne sort jamais de son cadre
		var large := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		pos.x = clampf(pos.x, _zone.position.x + 4.0, maxf(_zone.position.x + 4.0, _zone.end.x - large - 4.0))
	draw_string_outline(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 4, Color(0.01, 0.02, 0.04, 0.7))
	draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


func _trait(a: Vector2, b: Vector2, couleur: Color, largeur := 1.0) -> void:
	draw_line(a, b, couleur, largeur, AA)


func _fleche(a: Vector2, b: Vector2, couleur: Color, largeur := 1.4, tete := 7.0) -> void:
	var d := b - a
	if d.length() < 1.0:
		return
	var u := d.normalized()
	var n := Vector2(-u.y, u.x)
	_trait(a, b - u * tete * 0.8, couleur, largeur)
	draw_colored_polygon(PackedVector2Array([b, b - u * tete + n * tete * 0.38, b - u * tete - n * tete * 0.38]), couleur)


func _pointille(a: Vector2, b: Vector2, couleur: Color, largeur := 1.0, pas := 4.0) -> void:
	var longueur := a.distance_to(b)
	if longueur < 1.0:
		return
	var u := (b - a) / longueur
	var s := 0.0
	while s < longueur:
		_trait(a + u * s, a + u * minf(s + pas, longueur), couleur, largeur)
		s += 2.0 * pas


func _cercle_pointille(centre: Vector2, rayon: float, couleur: Color, largeur := 1.0) -> void:
	var n := clampi(int(rayon * TAU / 9.0), 12, 120)
	for i in n:
		draw_arc(centre, rayon, TAU * i / n, TAU * (i + 0.55) / n, 4, couleur, largeur, AA)


func _point(p: Vector2, couleur: Color) -> void:
	draw_circle(p, 5.0, Color(0.02, 0.03, 0.05))
	draw_circle(p, 3.6, couleur)


func _titre(z: Rect2, cle: String) -> void:
	_zone = Rect2()
	_texte(Vector2(z.position.x + 2, z.position.y - 9), Textes.t(cle), BLEU, 13, AA)
	_zone = z


# ───────────────────────────── cadran ─────────────────────────────

func _cadran(z: Rect2) -> void:
	var o := Vector2(z.position.x + 44, z.end.y - 26)
	var rayon := z.size.y - 44.0
	# Quart de disque : l'ensemble des partages possibles d'une vitesse totale égale à c.
	var secteur := PackedVector2Array([o])
	for i in 33:
		var t := -PI / 2.0 * i / 32.0
		secteur.append(o + Vector2(cos(t), sin(t)) * rayon)
	draw_colored_polygon(secteur, FOND)
	draw_arc(o, rayon, -PI / 2.0, 0.0, 64, CLAIR, 1.6, AA)
	for i in 11:
		var t := -PI / 2.0 * i / 10.0
		var d := Vector2(cos(t), sin(t))
		_trait(o + d * (rayon - (8.0 if i % 5 == 0 else 4.0)), o + d * rayon, CLAIR, 1.2)
	_fleche(o, o + Vector2(rayon + 18, 0), Color(GRIS, 0.9), 1.0, 6.0)
	_fleche(o, o + Vector2(0, -rayon - 18), Color(GRIS, 0.9), 1.0, 6.0)
	_texte(o + Vector2(-38, -rayon - 22), Textes.t("s_temps"), BLEU, 13)
	_texte(o + Vector2(rayon - 34, 19), Textes.t("s_espace"), AMBRE, 13)
	var x := o.x + rayon + 44
	_texte(Vector2(x, z.position.y + 26), Textes.t("s_norme"), CLAIR, 14, AA)
	var v: float = _m["v_statique"]
	if is_nan(v):
		_texte(Vector2(x, z.position.y + 54), Textes.t("s_pas_immobile"), ROUGE, 13)
		return
	var w := sqrt(maxf(1.0 - v * v, 0.0))
	var pointe := o + Vector2(v, -w) * rayon
	# Les deux composantes, reportées sur les axes.
	_pointille(pointe, Vector2(pointe.x, o.y), Color(AMBRE, 0.8))
	_pointille(pointe, Vector2(o.x, pointe.y), Color(BLEU, 0.8))
	_trait(o, Vector2(pointe.x, o.y), AMBRE, 3.0)
	_trait(o, Vector2(o.x, pointe.y), BLEU, 3.0)
	_fleche(o, pointe, Color(1, 1, 1), 2.4, 10.0)
	draw_rect(Rect2(x, z.position.y + 43, 9, 9), AMBRE)
	_texte(Vector2(x + 16, z.position.y + 52), "%s : %s c" % [Textes.t("s_espace"), Textes.nombre(v)], AMBRE, 13)
	draw_rect(Rect2(x, z.position.y + 64, 9, 9), BLEU)
	_texte(Vector2(x + 16, z.position.y + 73), "%s : %s c" % [Textes.t("s_temps"), Textes.nombre(w)], BLEU, 13)
	_texte(Vector2(x, z.position.y + 100), Textes.t("s_local"), GRIS, 12)


# ───────────────────────────── diagramme d'espace-temps ─────────────────────────────

func _diagramme(z: Rect2) -> void:
	draw_style_box(_cadre, z)
	_titre(z, "s_diagramme")
	var r: float = _m["r"]
	var t: float = _m["t_ks"]
	var a: float = _par["rotation"]
	var trou: bool = _par["genre"] == "trou_noir"
	var rmax := maxf(8.0, 1.7 * r)
	var ech := z.size.x / rmax
	var tmin := t - 0.7 * z.size.y / ech
	var vers := func(rr: float, tt: float) -> Vector2:
		return Vector2(z.position.x + rr * ech, z.end.y - (tt - tmin) * ech)
	# Graduation en rayon.
	var pas := pow(10.0, floorf(log(rmax / 4.0) / log(10.0)))
	if rmax / pas > 10.0:
		pas *= 2.0 if rmax / pas < 20.0 else 5.0
	var g := pas
	var libre := 0.0
	while g < rmax:
		var xg := z.position.x + g * ech
		_trait(Vector2(xg, z.position.y + 1), Vector2(xg, z.end.y - 1), GRILLE)
		var large := _police.get_string_size(Textes.nombre(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if xg + 3.0 > libre and xg + large + 8.0 < z.end.x - 76.0:   # ni chevauchement, ni sur le nom de l'axe
			_texte(Vector2(xg + 3, z.end.y - 5), Textes.nombre(g), CLAIR, 12)
			libre = xg + large + 10.0
		g += pas
	# Graduation en temps, au même pas : un carreau vaut autant en temps qu'en rayon.
	var tg := ceilf(tmin / pas) * pas
	while tg < tmin + z.size.y / ech:
		var yg := z.end.y - (tg - tmin) * ech
		if yg > z.position.y + 20.0 and yg < z.end.y - 16.0:
			_trait(Vector2(z.position.x + 1, yg), Vector2(z.end.x - 1, yg), GRILLE)
			var et := Textes.nombre(tg)
			_texte(Vector2(z.end.x - _police.get_string_size(et, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x - 6, yg - 3), et, CLAIR, 12)
		tg += pas
	# Horizon (ou surface) : la zone d'où rien ne ressort, en aplat.
	var limite: float = _par["horizon"] if trou else _par["surface"]
	var xl := z.position.x + limite * ech
	if limite * ech > 1.5 and xl < z.end.x:
		var c := ROUGE if trou else AMBRE
		draw_polygon(PackedVector2Array([Vector2(z.position.x + 1, z.position.y + 1), Vector2(xl, z.position.y + 1),
			Vector2(xl, z.end.y - 1), Vector2(z.position.x + 1, z.end.y - 1)]),
			PackedColorArray([ROUGE_SOMBRE if trou else AMBRE_SOMBRE]))
		_trait(Vector2(xl, z.position.y + 1), Vector2(xl, z.end.y - 1), c, 2.0)
		_texte(Vector2(xl + 5, z.position.y + 16), Textes.t("horizon" if trou else "surface"), c, 13)
	if trou:
		for paire in [[_par["orbite_photons"], BLEU], [_par["isco"], VERT]]:
			var xo: float = z.position.x + paire[0] * ech
			if xo < z.end.x - 4:
				_pointille(Vector2(xo, z.position.y + 2), Vector2(xo, z.end.y - 2), Color(paire[1], 0.8), 1.2)
	# Champ de petits cônes de lumière : ils basculent vers l'astre.
	for i in range(1, 9):
		var rc := rmax * (i - 0.5) / 8.0
		for j in 3:
			_cone(Vector2(z.position.x + rc * ech, z.end.y - z.size.y * (0.16 + 0.29 * j)), rc, a, 13.0, 0.4)
	# Ligne d'univers du vaisseau.
	var points := PackedVector2Array()
	for p in _histoire:
		var q: Vector2 = vers.call(p.x, p.y)
		if z.has_point(q):
			points.append(q)
	if points.size() >= 2:
		draw_polyline(points, AMBRE, 2.0, AA)
	# Cône de lumière du vaisseau et sa quadrivitesse (toujours à l'intérieur du cône).
	var ici: Vector2 = vers.call(r, t)
	var bords := _cone(ici, r, a, 66.0, 1.0)
	_fleche(ici, ici + Vector2(_m["ur"], -_m["ut"]).normalized() * 50.0, AMBRE, 2.4, 10.0)
	_point(ici, AMBRE)
	# Les trois genres d'intervalle, vus depuis l'événement « ici, maintenant ».
	var axe: Vector2 = (bords[0] + bords[1]).normalized()
	var p_temps: Vector2 = ici + axe * 80.0 + Vector2(-28, 0)
	var p_lumiere: Vector2 = ici + bords[0] * 70.0 + Vector2(-86, -2)
	p_temps.x = maxf(p_temps.x, z.position.x + 4.0)
	p_lumiere.x = maxf(p_lumiere.x, z.position.x + 4.0)
	if absf(p_temps.y - p_lumiere.y) < 13.0 and absf(p_temps.x - p_lumiere.x) < 80.0:
		p_lumiere.y = p_temps.y + 14.0   # près du bord, les deux étiquettes se décalent au lieu de se couvrir
	_texte(p_temps, Textes.t("s_genre_temps"), AMBRE, 13)
	_texte(p_lumiere, Textes.t("s_genre_lumiere"), BLEU, 13)
	_texte(ici + Vector2(46, 18), Textes.t("s_genre_espace"), CLAIR, 13)
	_texte(Vector2(z.end.x - 150, z.position.y + 16), Textes.t("s_axes"), CLAIR, 12)
	_texte(Vector2(z.end.x - 70, z.end.y - 5), "r (GM/c²)", CLAIR, 12)


## Cône de lumière futur au rayon rc : bord entrant à 45°, bord sortant de pente dr/dt = Δ/(r² + 2r + a²).
## Rend les deux directions (entrante, sortante).
func _cone(o: Vector2, rc: float, a: float, taille: float, force: float) -> Array:
	var entrant := Vector2(-1.0, -1.0).normalized()
	var pente := (rc * rc - 2.0 * rc + a * a) / (rc * rc + 2.0 * rc + a * a)
	if _par["genre"] != "trou_noir":
		pente = (rc - 2.0) / (rc + 2.0)
	var sortant := Vector2(pente, -1.0).normalized()
	var p1 := o + entrant * taille
	var p2 := o + sortant * taille
	if force > 0.5:
		draw_colored_polygon(PackedVector2Array([o, p1, p2]), BLEU_SOMBRE)
	var bord := BLEU if force > 0.5 else Color(BLEU, 0.6)
	_trait(o, p1, bord, 2.2 if force > 0.5 else 1.2)
	_trait(o, p2, bord, 2.2 if force > 0.5 else 1.2)
	return [entrant, sortant]


# ───────────────────────────── trajectoire vue de dessus ─────────────────────────────

## Projection sur le plan équatorial (coordonnées de Kerr-Schild : un cercle de rayon r y a pour
## rayon dessiné √(r² + a²)).
func _dessus(z: Rect2) -> void:
	draw_style_box(_cadre, z)
	_titre(z, "s_dessus")
	var a: float = _par["rotation"]
	var trou: bool = _par["genre"] == "trou_noir"
	var ici := Vector2(_pos.x, _pos.y)
	# Toute la trajectoire récente reste dans le cadre.
	var loin := ici.length()
	for p in _trace:
		loin = maxf(loin, p.length())
	# La trajectoire prévue compte dans le cadrage, sans le laisser s'envoler quand elle part à l'infini.
	var suite: PackedVector3Array = prevue.get("points", PackedVector3Array()) if vue == 2 else PackedVector3Array()
	var suite_loin := 0.0
	for p in suite:
		suite_loin = maxf(suite_loin, Vector2(p.x, p.y).length())
	loin = maxf(loin, minf(suite_loin, 3.0 * maxf(ici.length(), 6.0)))
	var portee := maxf(1.12 * loin, 6.0)
	var ech := 0.5 * (z.size.y - 8.0) / portee
	var centre := z.get_center()
	var legende: Array = []
	var rayon_de := func(r: float) -> float:
		return sqrt(r * r + a * a) * ech
	# Repères de distance, très discrets.
	var pas := pow(10.0, floorf(log(portee / 2.0) / log(10.0)))
	var k := 1
	while k * pas * ech < 0.5 * z.size.x:
		if k * pas * ech < 0.5 * z.size.y - 4.0:
			draw_arc(centre, k * pas * ech, 0.0, TAU, 96, REPERE, 1.0, AA)
		k += 1
	_trait(Vector2(z.position.x + 6, centre.y), Vector2(z.end.x - 6, centre.y), REPERE)
	_trait(Vector2(centre.x, z.position.y + 6), Vector2(centre.x, z.end.y - 6), REPERE)
	if trou:
		var orbites := [[_par["isco"], VERT, "s_isco"], [_par["orbite_photons"], BLEU, "s_photons"]]
		for o in orbites:
			var ro: float = rayon_de.call(o[0])
			if ro > 2.0 and ro < 0.5 * z.size.y - 4.0:
				_cercle_pointille(centre, ro, o[1], 1.1)
			legende.append([Textes.t(o[2]), o[1], true])
		var rh: float = rayon_de.call(_par["horizon"])
		if a > 0.01:
			# Ergosphère : entre l'horizon et r = 2 dans le plan équatorial.
			var re: float = rayon_de.call(2.0)
			draw_circle(centre, re, AMBRE_SOMBRE)
			draw_arc(centre, re, 0.0, TAU, 96, AMBRE, 1.0, AA)
			legende.append([Textes.t("s_ergo"), AMBRE, false])
		draw_circle(centre, rh, Color.BLACK)
		draw_arc(centre, rh, 0.0, TAU, 96, ROUGE, 1.3, AA)
		legende.append([Textes.t("horizon"), ROUGE, false])
		if a > 0.01:
			# Sens de rotation du trou noir (et de l'entraînement de l'espace) : sens direct.
			var rr := maxf(rh * 0.55, 5.0)
			draw_arc(centre, rr, -0.3, -TAU * 0.7, 32, Color(CLAIR, 0.7), 1.0, AA)
			var bout := centre + Vector2(cos(-TAU * 0.7), sin(-TAU * 0.7)) * rr
			var tang := Vector2(sin(-TAU * 0.7), -cos(-TAU * 0.7))
			_fleche(bout - tang * 2.0, bout + tang * 5.0, Color(CLAIR, 0.7), 1.0, 5.0)
	else:
		var rs: float = rayon_de.call(_par["surface"])
		draw_circle(centre, maxf(rs, 1.5), AMBRE)
		legende.append([Textes.t("surface"), AMBRE, false])
	if suite.size() >= 2:
		var chemin := PackedVector2Array()
		# Orbite presque ronde : un seul tour, sinon les tirets du second comblent les vides du premier.
		var ronde: bool = float(prevue["r_max"]) - float(prevue["r_min"]) < 0.04 * float(prevue["r_max"])
		var tour := 0.0
		for i in suite.size():
			if ronde and i > 0:
				tour += suite[i].angle_to(suite[i - 1])
				if tour > TAU:
					break
			chemin.append(centre + Vector2(suite[i].x, -suite[i].y) * ech)
		_tirets(chemin, z.grow(-3.0), CLAIR, 1.2)
		var bout := chemin[chemin.size() - 1]
		if int(prevue["issue"]) in [1, 2] and z.grow(-3.0).has_point(bout):
			_trait(bout + Vector2(-5, -5), bout + Vector2(5, 5), ROUGE, 2.0)
			_trait(bout + Vector2(-5, 5), bout + Vector2(5, -5), ROUGE, 2.0)
		legende.append([Textes.t("s_prevue"), CLAIR, true])
	var points := PackedVector2Array()
	for p in _trace:
		var q := centre + Vector2(p.x, -p.y) * ech
		if z.grow(-2.0).has_point(q):
			points.append(q)
	if points.size() >= 2:
		draw_polyline(points, AMBRE, 1.7, AA)
	# Le vaisseau : une pointe tournée dans le sens du mouvement.
	var nez := centre + Vector2(ici.x, -ici.y) * ech
	var n := _trace.size()
	if n >= 2 and _trace[n - 1].distance_to(_trace[n - 2]) > 0.0:
		var d := (_trace[n - 1] - _trace[n - 2]).normalized()
		var u := Vector2(d.x, -d.y)
		var w := Vector2(-u.y, u.x)
		draw_colored_polygon(PackedVector2Array([nez + u * 7.0, nez - u * 4.5 + w * 4.0, nez - u * 2.0, nez - u * 4.5 - w * 4.0]), AMBRE)
	else:
		_point(nez, AMBRE)
	# Légende et échelle.
	for i in legende.size():
		var y := z.end.y - 11.0 - 15.0 * i
		if legende[i][2]:
			_pointille(Vector2(z.position.x + 10, y), Vector2(z.position.x + 28, y), legende[i][1], 1.3, 3.0)
		else:
			_trait(Vector2(z.position.x + 10, y), Vector2(z.position.x + 28, y), legende[i][1], 1.5)
		_texte(Vector2(z.position.x + 34, y + 4), legende[i][0], legende[i][1], 11)
	var barre := pas
	if barre * ech < 30.0:
		barre *= 5.0
	var bx := z.end.x - 14.0
	var by := z.end.y - 14.0
	_trait(Vector2(bx - barre * ech, by), Vector2(bx, by), CLAIR, 1.2)
	_trait(Vector2(bx - barre * ech, by - 3), Vector2(bx - barre * ech, by + 3), CLAIR, 1.2)
	_trait(Vector2(bx, by - 3), Vector2(bx, by + 3), CLAIR, 1.2)
	_texte(Vector2(bx - barre * ech, by - 7), "%s GM/c²" % Textes.nombre(barre), CLAIR, 10)


## Ligne brisée en tirets réguliers le long du chemin (et non segment par segment), coupée au cadre.
func _tirets(chemin: PackedVector2Array, cadre: Rect2, couleur: Color, largeur: float) -> void:
	const PLEIN := 6.0
	const VIDE := 4.0
	var s := 0.0
	var morceau := PackedVector2Array()
	for k in chemin.size() - 1:
		var a := chemin[k]
		var b := chemin[k + 1]
		var l := a.distance_to(b)
		var fait := 0.0
		while l - fait > 1.0e-4:
			var dans := fmod(s, PLEIN + VIDE)
			var trace := dans < PLEIN
			var pas := minf(l - fait, (PLEIN if trace else PLEIN + VIDE) - dans + 1.0e-3)
			var p := a.lerp(b, fait / l)
			var q := a.lerp(b, (fait + pas) / l)
			if trace and cadre.has_point(p) and cadre.has_point(q):
				if morceau.is_empty():
					morceau.append(p)
				morceau.append(q)
			if not trace or not cadre.has_point(q):
				if morceau.size() >= 2:
					draw_polyline(morceau, couleur, largeur, AA)
				morceau.clear()
			fait += pas
			s += pas
	if morceau.size() >= 2:
		draw_polyline(morceau, couleur, largeur, AA)


# ───────────────────────────── potentiel effectif ─────────────────────────────

## Rayons extrêmes du tracé du potentiel : de l'horizon (ou de la surface) à un peu plus loin que le point haut.
func bornes_colline(r: float, par: Dictionary) -> Vector2:
	var bas: float = par["horizon"] if par["genre"] == "trou_noir" else par["surface"]
	var haut: float = colline.get("haut", NAN)
	return Vector2(bas * 1.001, maxf(maxf(2.5 * r, 12.0 * bas), minf(1.5 * haut, 100.0 * r) if not is_nan(haut) else 0.0))


## Le vaisseau ne va que là où la ligne E passe au-dessus de la courbe V(r) ; il rebrousse chemin là où elle la touche.
func _potentiel(z: Rect2) -> void:
	draw_style_box(_cadre, z)
	_titre(z, "s_potentiel")
	if colline.is_empty():
		return
	var r: float = _m["r"]
	var e: float = colline["energie"]
	var v: PackedFloat64Array = colline["v"]
	var b: Vector2 = colline["bornes"]
	if r <= b.x or v.size() < 2:
		_texte(Vector2(z.position.x + 12, z.get_center().y), Textes.t("s_potentiel_dedans"), ROUGE, 13)
		return
	# Échelle verticale serrée autour de E et de 1 (la limite de fuite) : la cuvette se lit, la muraille sort du cadre.
	var ici := clampf(log(r / b.x) / log(b.y / b.x), 0.0, 1.0) * (v.size() - 1)
	var creux := maxf(maxf(absf(1.0 - e), 1.0 - v[int(ici)]), 1.0e-12)
	var vmin := minf(1.0, e) - 1.6 * creux
	var vmax := maxf(1.0, e) + 1.1 * creux
	var c := Rect2(z.position.x + 34, z.position.y + 10, z.size.x - 46, z.size.y - 34)
	var px := func(rr: float) -> float:
		return c.position.x + clampf(log(rr / b.x) / log(b.y / b.x), 0.0, 1.0) * c.size.x
	var py := func(vv: float) -> float:
		return c.end.y - clampf((vv - vmin) / (vmax - vmin), 0.0, 1.0) * c.size.y
	# Zone interdite : l'aplat sous la courbe, colonne par colonne (la courbe peut sortir du cadre).
	var courbe := PackedVector2Array()
	for k in v.size():
		var x := c.position.x + c.size.x * k / (v.size() - 1)
		var y: float = py.call(v[k]) if not is_nan(v[k]) else c.end.y
		courbe.append(Vector2(x, y))
		if k > 0 and y < c.end.y - 0.5:
			draw_rect(Rect2(courbe[k - 1].x, y, x - courbe[k - 1].x + 0.5, c.end.y - y), BLEU_SOMBRE)
	var morceau := PackedVector2Array()
	for p in courbe:
		if p.y > c.position.y + 0.2 and p.y < c.end.y - 0.2:
			morceau.append(p)
		else:
			if morceau.size() >= 2:
				draw_polyline(morceau, BLEU, 1.8, AA)
			morceau.clear()
	if morceau.size() >= 2:
		draw_polyline(morceau, BLEU, 1.8, AA)
	# Axe des rayons, logarithmique, et niveau E = 1.
	_trait(Vector2(c.position.x, c.end.y), Vector2(c.end.x, c.end.y), GRIS, 1.0)
	var nom_x := c.end.x - 52.0
	var libre := c.position.x - 10.0
	var d := pow(10.0, floorf(log(b.x) / log(10.0)))
	while d < b.y:
		for f in [1.0, 2.0, 3.0, 6.0]:
			var x: float = px.call(f * d)
			var nom := Textes.compact(f * d)
			var l := _police.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			if f * d < b.x * 1.02 or f * d > b.y or x - 0.5 * l < libre or x + 0.5 * l > nom_x - 4.0:
				continue
			_trait(Vector2(x, c.end.y), Vector2(x, c.end.y + 4), GRIS, 1.0)
			_texte(Vector2(x - 0.5 * l, c.end.y + 16), nom, GRIS, 11)
			libre = x + 0.5 * l + 6.0
		d *= 10.0
	_texte(Vector2(nom_x, c.end.y + 16), "r (GM/c²)", GRIS, 11)
	var y1: float = py.call(1.0)
	_pointille(Vector2(c.position.x, y1), Vector2(c.end.x, y1), GRIS, 1.0, 3.0)
	# Le niveau d'énergie, là où le mouvement est permis, ses deux points de rebroussement, et le vaisseau.
	var ye: float = py.call(e)
	var bas: float = colline["bas"]
	var haut: float = colline["haut"]
	var x0: float = px.call(bas) if not is_nan(bas) else c.position.x
	var x1: float = px.call(minf(haut, b.y)) if not is_nan(haut) else c.end.x
	_trait(Vector2(x0, ye), Vector2(x1, ye), AMBRE, 2.0)
	if not is_nan(bas):
		_trait(Vector2(x0, ye - 6), Vector2(x0, ye + 6), AMBRE, 2.0)
	if not is_nan(haut) and haut < b.y:
		_trait(Vector2(x1, ye - 6), Vector2(x1, ye + 6), AMBRE, 2.0)
	_point(Vector2(px.call(r), ye), AMBRE)
	var serre := absf(ye - y1) < 13.0
	_texte(Vector2(c.position.x - 24, ye + 4 + ((7.0 if ye >= y1 else -7.0) if serre else 0.0)), "E", AMBRE, 13, true)
	_texte(Vector2(c.position.x - 24, y1 + 4 - ((7.0 if ye >= y1 else -7.0) if serre else 0.0)), "1", GRIS, 12)
	_texte(Vector2(c.end.x - 30, z.position.y + 16), "V(r)", BLEU, 13)


## L'équation du mouvement radial (Schwarzschild, ou Carter pour Kerr) et ses deux membres calculés séparément.
func _equation_radiale(z: Rect2) -> void:
	_zone = Rect2()
	if colline.is_empty():
		return
	var kerr: bool = _par["rotation"] > 0.0
	var f := Textes.t("s_eq_kerr" if kerr else "s_eq_schw")
	var taille := 17.0
	taille *= minf(1.0, (z.size.x - 4.0) / _formules.largeur(f, taille))
	_formules.ecrire(self, Vector2(z.position.x + 2, z.position.y + 34), f, CLAIR, taille)
	var lz: float = colline["moment_z"]
	var q: float = colline["carter"]
	var ecart: float = 1.0 - float(colline["energie"])
	var cst := "E = %s   ·   " % (Textes.fin(colline["energie"]) if absf(ecart) >= 1.0e-4 or ecart == 0.0
		else "1 %s %s" % ["−" if ecart > 0.0 else "+", Textes.nombre(absf(ecart))])
	cst += "L_{z} = %s   ·   Q = %s" % [Textes.fin(lz), Textes.fin(q)] if kerr else "L = %s GM/c" % Textes.fin(sqrt(maxf(lz * lz + q, 0.0)))
	_formules.ecrire(self, Vector2(z.position.x + 2, z.position.y + 70), cst, AMBRE, 14, false)
	var deux := Textes.t("s_eq_verifie") % [Textes.fin(colline["formule"]), Textes.fin(colline["mesure"])]
	_formules.ecrire(self, Vector2(z.position.x + 2, z.position.y + 92), deux, GRIS, 13, false)


# ───────────────────────────── courbure de l'espace ─────────────────────────────

## La surface de Flamm, z(r) = √(8M(r − 2M)), en fil de fer : entre deux cercles elle a la même
## longueur que l'espace réel, plus grande que la différence des rayons. Exacte sans rotation,
## hors de l'horizon ; elle ne représente PAS le temps, et rien ne « tombe » le long d'elle.
func _plongement(z: Rect2) -> void:
	draw_style_box(_cadre, z)
	_titre(z, "s_plongement")
	var r: float = _m["r"]
	var trou: bool = _par["genre"] == "trou_noir"
	var bas: float = 2.0 if trou else maxf(_par["surface"], 2.0)
	var rmax := maxf(2.0 * r, 10.0)
	var haut := sqrt(8.0 * (rmax - 2.0)) - sqrt(8.0 * (bas - 2.0))
	const INCLINAISON := 0.2
	var ech := minf(0.5 * (z.size.x - 28.0) / rmax, (z.size.y - 46.0) / (2.0 * rmax * INCLINAISON + haut))
	var centre := Vector2(z.get_center().x, z.position.y + 14.0 + rmax * INCLINAISON * ech)
	var vers := func(rr: float, phi: float) -> Vector2:
		var prof := sqrt(8.0 * (rmax - 2.0)) - sqrt(8.0 * (maxf(rr, 2.0) - 2.0))
		return centre + Vector2(rr * cos(phi), prof + rr * sin(phi) * INCLINAISON) * ech
	# Méridiens puis parallèles ; l'arrière de la surface est plus pâle que l'avant.
	for j in 24:
		var phi := TAU * j / 24.0
		var pts := PackedVector2Array()
		for i in 25:
			pts.append(vers.call(bas + (rmax - bas) * pow(i / 24.0, 2.0), phi))
		draw_polyline(pts, Color(BLEU, 0.26 if sin(phi) > -0.01 else 0.1), 1.0, AA)
	for i in 9:
		var rr := bas + (rmax - bas) * pow(i / 8.0, 1.7)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var c := BLEU
		var fort := 0.5
		if i == 0:
			c = ROUGE if trou else AMBRE
			fort = 1.0
		for j in 73:
			var phi := TAU * j / 72.0
			pts.append(vers.call(rr, phi))
			cols.append(Color(c, fort * (0.3 + 0.7 * (0.5 + 0.5 * sin(phi)))))
		draw_polyline_colors(pts, cols, 1.5 if i == 0 else 1.0, AA)
	if r > bas:
		var phi := atan2(-_pos.y, _pos.x)
		# Le parallèle du vaisseau, puis le vaisseau.
		var cercle := PackedVector2Array()
		for j in 73:
			cercle.append(vers.call(r, TAU * j / 72.0))
		draw_polyline(cercle, Color(AMBRE, 0.45), 1.0, AA)
		_point(vers.call(r, phi), AMBRE)
		# Un mètre de rayon coûte 1/√(1 − 2M/r) mètres de chemin.
		_texte(Vector2(z.position.x + 12, z.end.y - 10), Textes.t("s_metre") % Textes.nombre(1.0 / sqrt(1.0 - 2.0 / r)), AMBRE, 12)
	else:
		_texte(Vector2(z.position.x + 12, z.end.y - 10), Textes.t("s_plong_dedans"), ROUGE, 12)


# ───────────────────────────── entraînement de l'espace ─────────────────────────────

## Autour d'un trou noir en rotation, l'espace lui-même tourne : un observateur sans moment
## cinétique est emporté à la vitesse angulaire ω = 2Ma/(r³ + a²r + 2Ma²) (plan équatorial,
## rayon de Boyer-Lindquist), qui vaut Ω_H = a/(2M r₊) à l'horizon.
func _entrainement(z: Rect2) -> void:
	draw_style_box(_cadre, z)
	_titre(z, "s_entrainement")
	var a: float = _par["rotation"]
	var r: float = _m["r"]
	var rh: float = _par["horizon"]
	var omega := func(rr: float) -> float:
		return 2.0 * a / (rr * rr * rr + a * a * rr + 2.0 * a * a)
	var omega_h: float = a / (2.0 * rh)
	var rmax := maxf(1.6 * r, 8.0)
	var cadre := Rect2(z.position.x + 44, z.position.y + 18, z.size.x - 62, z.size.y - 62)
	var vers := func(rr: float, w: float) -> Vector2:
		return Vector2(cadre.position.x + (rr - rh) / (rmax - rh) * cadre.size.x, cadre.end.y - w / omega_h * cadre.size.y)
	_fleche(cadre.position + Vector2(0, cadre.size.y), cadre.position + Vector2(0, -8), Color(GRIS, 0.9), 1.0, 6.0)
	_fleche(cadre.position + Vector2(0, cadre.size.y), cadre.end + Vector2(10, 0), Color(GRIS, 0.9), 1.0, 6.0)
	_pointille(vers.call(rh, omega_h), vers.call(rmax, omega_h), Color(ROUGE, 0.4))
	_texte(vers.call(rmax, omega_h) + Vector2(-122, -5), Textes.t("s_omega_h"), ROUGE, 11)
	# Ergosphère : jusqu'à r = 2 dans le plan équatorial.
	if rmax > 2.0:
		var xe: Vector2 = vers.call(2.0, 0.0)
		draw_rect(Rect2(cadre.position.x, cadre.position.y, xe.x - cadre.position.x, cadre.size.y), AMBRE_SOMBRE)
		_pointille(Vector2(xe.x, cadre.position.y), xe, Color(AMBRE, 0.5))
	var courbe := PackedVector2Array()
	var aire := PackedVector2Array([vers.call(rh, 0.0)])
	for i in 65:
		var rr := rh + (rmax - rh) * pow(i / 64.0, 1.6)
		var p: Vector2 = vers.call(rr, omega.call(rr))
		courbe.append(p)
		aire.append(p)
	aire.append(vers.call(rmax, 0.0))
	draw_colored_polygon(aire, BLEU_SOMBRE)
	draw_polyline(courbe, BLEU, 1.6, AA)
	_texte(cadre.position + Vector2(-40, -4), "ω", CLAIR, 13)
	_texte(Vector2(cadre.end.x - 50, cadre.end.y + 16), "r (GM/c²)", GRIS, 10)
	_texte(Vector2(cadre.position.x - 4, cadre.end.y + 16), Textes.nombre(rh), ROUGE, 10)
	if r > rh:
		var w: float = omega.call(r)
		var p: Vector2 = vers.call(r, w)
		_pointille(p, Vector2(p.x, cadre.end.y), Color(AMBRE, 0.5))
		_point(p, AMBRE)
		_texte(Vector2(z.position.x + 12, z.end.y - 10), Textes.t("s_tours") % [
			Textes.nombre(w / (TAU * _par["temps_s"])), Textes.nombre(100.0 * w / omega_h)], AMBRE, 12)
	else:
		_texte(Vector2(z.position.x + 12, z.end.y - 10), Textes.t("s_plong_dedans_kerr"), ROUGE, 12)
