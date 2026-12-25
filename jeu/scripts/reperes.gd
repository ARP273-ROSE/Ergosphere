class_name Reperes
extends Control
## Deux repères posés sur l'image : « cap », là où va le vaisseau, et « arrière », là d'où il vient (sens du mouvement
## calculé par le cœur). Hors champ, une pointe au bord de la zone libre dit de quel côté tourner les yeux.

const AMBRE := Color(1.0, 0.81, 0.44)
const GRIS := Color(0.72, 0.77, 0.86)
const CONTOUR := Color(0.01, 0.02, 0.04)
const TAN_DEMI_CHAMP := 0.7

## Direction du mouvement dans le repère de la VUE (x droite, y haut, z vers le fond) ; nulle : rien à montrer.
var sens := Vector3.ZERO
## Demi-largeur libre entre les panneaux : la pointe « cap » y reste.
var demi_libre := INF
var _police: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_police = load("res://polices/SourceSans3-Semibold.otf")


func montrer(d: Vector3) -> void:
	if not d.is_equal_approx(sens):
		sens = d
		queue_redraw()


func _draw() -> void:
	if sens.length() < 0.5:
		return
	_repere(sens, Textes.t("repere_cap"), AMBRE, true)
	_repere(-sens, Textes.t("repere_arriere"), GRIS, false)


func _repere(d: Vector3, nom: String, couleur: Color, cap: bool) -> void:
	var centre := size * 0.5
	var demi := Vector2(size.y, size.y) * 0.5 / TAN_DEMI_CHAMP
	if d.z > 0.05:
		var p := centre + Vector2(d.x, -d.y) / d.z * demi
		if Rect2(Vector2.ZERO, size).grow(-24.0).has_point(p):
			# Dans le champ : une cible (cap) ou une croix (arrière).
			for passe in [[CONTOUR, 5.0], [couleur, 2.0]]:
				if cap:
					draw_arc(p, 11.0, 0.0, TAU, 40, passe[0], passe[1], true)
					for k in 4:
						var u := Vector2.from_angle(k * PI / 2.0)
						draw_line(p + u * 11.0, p + u * 18.0, passe[0], passe[1], true)
				else:
					draw_line(p + Vector2(-9, -9), p + Vector2(9, 9), passe[0], passe[1], true)
					draw_line(p + Vector2(-9, 9), p + Vector2(9, -9), passe[0], passe[1], true)
			_nom(p + Vector2(0, 34), nom, couleur)
			return
	if not cap:
		return
	var u := Vector2(d.x, -d.y)
	if u.length() < 1.0e-3:
		return
	u = u.normalized()
	var portee := size.y * 0.37
	if absf(u.x) * portee > demi_libre - 24.0:
		portee = maxf(demi_libre - 24.0, 60.0) / absf(u.x)
	var bout := centre + u * portee
	var n := Vector2(-u.y, u.x)
	var pointe := PackedVector2Array([bout + u * 14.0, bout - u * 6.0 + n * 10.0, bout - u * 6.0 - n * 10.0])
	draw_polyline(PackedVector2Array([pointe[0], pointe[1], pointe[2], pointe[0], pointe[1]]), CONTOUR, 5.0, true)
	draw_colored_polygon(pointe, couleur)
	_nom(bout + Vector2(0, 32), nom, couleur)


func _nom(p: Vector2, nom: String, couleur: Color) -> void:
	var l := _police.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string_outline(_police, p - Vector2(l * 0.5, 0), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, CONTOUR)
	draw_string(_police, p - Vector2(l * 0.5, 0), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, couleur)
