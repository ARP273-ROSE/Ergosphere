class_name Cockpit
extends Control
## Habitacle : un repère fixe par rapport au vaisseau, dessiné par-dessus l'image calculée (ce n'est pas de la
## physique, c'est un instrument). Il dit de quel côté l'on regarde et ce que font les moteurs :
##   - vue avant : planche de bord et nez du vaisseau ; vue arrière : les deux tuyères ;
##   - une flamme sort à l'opposé de la poussée : derrière quand on pousse vers l'avant (visible en vue
##     arrière), devant quand on freine (visible en vue avant), sur le côté pour une poussée latérale ;
##   - au centre de la planche, le vaisseau vu de dessus (nez en haut) avec ses flammes, toujours visible.

const COQUE := Color(0.09, 0.11, 0.15, 0.96)
const ARETE := Color(0.54, 0.71, 1.0, 0.9)
const FEU := Color(1.0, 0.62, 0.18, 0.95)
const FEU_CLAIR := Color(1.0, 0.93, 0.6, 0.95)

var arriere := false            ## vue arrière
var poussee := Vector3.ZERO     ## direction de la poussée dans le repère de bord (x droite, z avant)
var etiquette := ""             ## « VUE AVANT » / « VUE ARRIÈRE », déjà traduite
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Flamme : triangle effilé de `base` vers `pointe`, de demi-largeur `l`, qui vacille.
func _flamme(base: Vector2, pointe: Vector2, l: float) -> void:
	var axe := pointe - base
	var n := Vector2(-axe.y, axe.x).normalized() * l
	var k := 0.85 + 0.15 * sin(_t * 31.0 + base.x * 0.05)
	draw_colored_polygon(PackedVector2Array([base - n, base + axe * k, base + n]), FEU)
	draw_colored_polygon(PackedVector2Array([base - n * 0.45, base + axe * k * 0.6, base + n * 0.45]), FEU_CLAIR)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var u := h / 900.0
	var cx := w * 0.5
	var haut := h - 150.0 * u          # arête supérieure de la planche de bord, au centre
	# Planche de bord : bande sombre bombée en bas de l'écran.
	var bord := PackedVector2Array()
	for i in 41:
		var x := w * (0.24 + 0.52 * i / 40.0)
		var d := (x - cx) / (w * 0.26)
		bord.append(Vector2(x, haut + 70.0 * u * d * d))
	var contour := bord.duplicate()
	contour.append(Vector2(w * 0.80, h))
	contour.append(Vector2(w * 0.20, h))
	draw_colored_polygon(contour, COQUE)
	draw_polyline(bord, ARETE, 2.0 * u, true)

	var pousse_avant := poussee.z > 0.0
	var freine := poussee.z < 0.0
	if not arriere:
		# Freinage : deux flammes partent de part et d'autre du nez, vers l'avant (le centre de l'image).
		if freine:
			_flamme(Vector2(cx - 150.0 * u, haut + 8.0 * u), Vector2(cx - 60.0 * u, haut - 170.0 * u), 16.0 * u)
			_flamme(Vector2(cx + 150.0 * u, haut + 8.0 * u), Vector2(cx + 60.0 * u, haut - 170.0 * u), 16.0 * u)
		# Nez du vaisseau, qui dépasse de la planche.
		var nez := PackedVector2Array([Vector2(cx - 90.0 * u, haut + 6.0 * u), Vector2(cx, haut - 70.0 * u), Vector2(cx + 90.0 * u, haut + 6.0 * u)])
		draw_colored_polygon(nez, COQUE)
		draw_polyline(nez, ARETE, 2.0 * u, true)
	else:
		# Vue arrière : les deux tuyères du moteur principal, et leur flamme quand on pousse vers l'avant.
		for s in [-1.0, 1.0]:
			var c := Vector2(cx + s * 120.0 * u, haut - 4.0 * u)
			if pousse_avant:
				_flamme(c, Vector2(cx + s * 40.0 * u, haut - 230.0 * u), 26.0 * u)
			draw_circle(c, 34.0 * u, COQUE)
			draw_arc(c, 34.0 * u, 0.0, TAU, 40, ARETE, 2.0 * u, true)
			draw_arc(c, 20.0 * u, 0.0, TAU, 32, ARETE, 1.5 * u, true)

	# Pictogramme : le vaisseau vu de dessus, nez en haut, avec la flamme à l'opposé de la poussée.
	var p := Vector2(cx, h - 82.0 * u)
	var e := 20.0 * u
	if pousse_avant: _flamme(p + Vector2(0, 1.4 * e), p + Vector2(0, 3.2 * e), 0.5 * e)
	if freine: _flamme(p + Vector2(0, -1.5 * e), p + Vector2(0, -3.2 * e), 0.4 * e)
	if poussee.x > 0.0: _flamme(p + Vector2(-0.7 * e, 0.3 * e), p + Vector2(-2.6 * e, 0.3 * e), 0.4 * e)
	if poussee.x < 0.0: _flamme(p + Vector2(0.7 * e, 0.3 * e), p + Vector2(2.6 * e, 0.3 * e), 0.4 * e)
	var coque := PackedVector2Array([p + Vector2(0, -1.6 * e), p + Vector2(0.8 * e, 0.9 * e), p + Vector2(0.5 * e, 1.4 * e),
		p + Vector2(-0.5 * e, 1.4 * e), p + Vector2(-0.8 * e, 0.9 * e), p + Vector2(0, -1.6 * e)])
	draw_colored_polygon(coque, Color(0.2, 0.25, 0.33))
	draw_polyline(coque, ARETE, 1.5 * u, true)
	# Le regard : un petit cône du côté où l'on regarde (devant le nez, ou derrière la queue).
	var sens := 1.0 if arriere else -1.0
	var o := p + Vector2(0, sens * 1.5 * e)
	draw_polyline(PackedVector2Array([o + Vector2(-1.3 * e, sens * 1.6 * e), o, o + Vector2(1.3 * e, sens * 1.6 * e)]), Color(1.0, 0.82, 0.4, 0.9), 1.5 * u, true)
	var police := get_theme_default_font()
	var taille := int(17.0 * u)
	var l := police.get_string_size(etiquette, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	draw_string(police, Vector2(cx - 210.0 * u - l, h - 76.0 * u), etiquette, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(1.0, 0.82, 0.4))
