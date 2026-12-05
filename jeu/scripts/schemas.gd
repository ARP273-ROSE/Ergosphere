class_name Schemas
extends Control
## Schémas dessinés en direct d'après les instruments :
## 1. le cadran « vitesse dans l'espace-temps » : (dτ/dt)² + (v/c)² = 1 pour l'observateur local ;
## 2. le diagramme d'espace-temps (temps de Kerr-Schild en hauteur, rayon en largeur) avec la ligne
##    d'univers du vaisseau et les cônes de lumière, dont la pente sortante Δ/(r² + 2r + a²) est exacte.

const BLEU := Color(0.5, 0.7, 1.0)
const JAUNE := Color(1.0, 0.82, 0.4)
const ROUGE := Color(1.0, 0.42, 0.37)
const GRIS := Color(0.55, 0.6, 0.68)

var _m := {}
var _par := {}
var _histoire := PackedVector2Array()
var _police: Font


func _ready() -> void:
	_police = ThemeDB.fallback_font
	custom_minimum_size = Vector2(470, 470)


func effacer() -> void:
	_histoire.clear()


func maj(m: Dictionary, par: Dictionary) -> void:
	_m = m
	_par = par
	var p := Vector2(m["r"], m["t_ks"])
	if _histoire.is_empty() or _histoire[_histoire.size() - 1].distance_squared_to(p) > 0.0:
		_histoire.append(p)
		if _histoire.size() > 1200:
			_histoire = _histoire.slice(400)
	queue_redraw()


func _texte(pos: Vector2, t: String, couleur := GRIS, taille := 12) -> void:
	draw_string(_police, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


func _draw() -> void:
	if _m.is_empty():
		return
	_cadran(Rect2(8, 4, size.x - 16, 150))
	_diagramme(Rect2(8, 176, size.x - 16, size.y - 184))


func _cadran(z: Rect2) -> void:
	var centre := Vector2(z.position.x + 46, z.end.y - 22)
	var rayon := z.size.y - 34.0
	draw_line(centre, centre + Vector2(rayon + 14, 0), GRIS, 1.0)
	draw_line(centre, centre + Vector2(0, -rayon - 14), GRIS, 1.0)
	draw_arc(centre, rayon, -PI / 2.0, 0.0, 48, GRIS, 1.5)
	_texte(centre + Vector2(-38, -rayon - 2), Textes.t("s_temps"))
	_texte(centre + Vector2(rayon - 30, 16), Textes.t("s_espace"))
	var v: float = _m["v_statique"]
	if is_nan(v):
		_texte(centre + Vector2(rayon + 30, -rayon * 0.5), Textes.t("s_pas_immobile"), ROUGE)
		return
	var pointe := centre + Vector2(v, -sqrt(maxf(1.0 - v * v, 0.0))) * rayon
	draw_line(centre, pointe, JAUNE, 3.0)
	draw_circle(pointe, 4.0, JAUNE)
	var x := centre.x + rayon + 30
	_texte(Vector2(x, z.position.y + 24), Textes.t("s_norme"), BLEU, 13)
	_texte(Vector2(x, z.position.y + 50), "%s : %s c" % [Textes.t("s_espace"), Textes.nombre(v)], JAUNE, 13)
	_texte(Vector2(x, z.position.y + 70), "%s : %s c" % [Textes.t("s_temps"), Textes.nombre(sqrt(maxf(1.0 - v * v, 0.0)))], JAUNE, 13)
	_texte(Vector2(x, z.position.y + 96), Textes.t("s_local"))


func _diagramme(z: Rect2) -> void:
	draw_rect(z, Color(0.02, 0.03, 0.06, 0.55))
	draw_rect(z, Color(0.35, 0.55, 0.85, 0.4), false, 1.0)
	var r: float = _m["r"]
	var t: float = _m["t_ks"]
	var a: float = _par["rotation"]
	var trou: bool = _par["genre"] == "trou_noir"
	var rmax := maxf(8.0, 1.7 * r)
	var ech := z.size.x / rmax
	var tmin := t - 0.72 * z.size.y / ech
	var vers := func(rr: float, tt: float) -> Vector2:
		return Vector2(z.position.x + rr * ech, z.end.y - (tt - tmin) * ech)
	# Horizon ou surface.
	var limite: float = _par["horizon"] if trou else _par["surface"]
	if limite * ech > 1.0:
		draw_rect(Rect2(z.position, Vector2(limite * ech, z.size.y)), Color(1.0, 0.3, 0.25, 0.13))
		draw_line(vers.call(limite, tmin), Vector2(z.position.x + limite * ech, z.position.y), ROUGE, 1.5)
		_texte(Vector2(z.position.x + limite * ech + 4, z.position.y + 14), Textes.t("horizon" if trou else "surface"), ROUGE)
	# Champ de petits cônes de lumière : ils basculent vers l'astre.
	for i in range(1, 9):
		var rc := rmax * (i - 0.5) / 8.0
		for j in 3:
			var o := Vector2(z.position.x + rc * ech, z.end.y - z.size.y * (0.14 + 0.3 * j))
			_cone(o, rc, a, 15.0, Color(0.5, 0.7, 1.0, 0.33), false)
	# Ligne d'univers du vaisseau.
	var points := PackedVector2Array()
	for p in _histoire:
		var q: Vector2 = vers.call(p.x, p.y)
		if z.has_point(q):
			points.append(q)
	if points.size() >= 2:
		draw_polyline(points, JAUNE, 2.0)
	# Cône de lumière du vaisseau et sa quadrivitesse (toujours à l'intérieur du cône).
	var ici: Vector2 = vers.call(r, t)
	_cone(ici, r, a, 62.0, Color(0.5, 0.7, 1.0, 0.9), true)
	var u := Vector2(_m["ur"], -_m["ut"]).normalized() * 46.0
	draw_line(ici, ici + u, JAUNE, 2.5)
	draw_circle(ici, 4.0, JAUNE)
	_texte(Vector2(z.position.x + 6, z.end.y - 8), "r →", GRIS)
	_texte(Vector2(z.end.x - 150, z.end.y - 8), Textes.t("s_axes"), GRIS)
	_texte(Vector2(z.position.x + 6, z.position.y - 6), Textes.t("s_diagramme"), BLEU, 13)


## Cône de lumière futur au rayon rc : bord entrant à 45°, bord sortant de pente dr/dt = Δ/(r² + 2r + a²).
func _cone(o: Vector2, rc: float, a: float, taille: float, couleur: Color, plein: bool) -> void:
	var entrant := Vector2(-1.0, -1.0).normalized()
	var pente := (rc * rc - 2.0 * rc + a * a) / (rc * rc + 2.0 * rc + a * a)
	if _par["genre"] != "trou_noir":
		pente = (rc - 2.0) / (rc + 2.0)
	var sortant := Vector2(pente, -1.0).normalized()
	if plein:
		draw_colored_polygon(PackedVector2Array([o, o + entrant * taille, o + sortant * taille]), Color(couleur, 0.16))
	draw_line(o, o + entrant * taille, couleur, 1.5 if plein else 1.0)
	draw_line(o, o + sortant * taille, couleur, 1.5 if plein else 1.0)
