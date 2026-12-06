class_name Cockpit
extends Control
## Habitacle discret, en bas de l'image : un repère fixe par rapport au vaisseau (ce n'est pas de la physique,
## c'est un instrument dessiné par-dessus l'image calculée). Il dit de quel côté l'on regarde et ce que font
## les moteurs :
##   - vue avant : le nez du vaisseau ; vue arrière : ses deux tuyères ;
##   - une flamme sort à l'opposé de la poussée : devant quand on freine (vue avant), derrière quand on pousse
##     (visible en vue arrière), sur le côté pour une poussée latérale ;
##   - quand la flamme est hors champ (poussée vue de l'avant, freinage vu de l'arrière), sa lueur borde la coque.

const COQUE := Color(0.05, 0.06, 0.09, 0.92)
const ARETE := Color(0.54, 0.71, 1.0, 0.55)
const LUEUR := Color(1.0, 0.62, 0.2)

var arriere := false            ## vue arrière
var poussee := Vector3.ZERO     ## direction de la poussée dans le repère de bord (x droite, z avant)
var etiquette := ""             ## « AVANT » / « ARRIÈRE », déjà traduite

var _flammes: Array[ColorRect] = []      # 0, 1 : devant ou derrière (gauche, droite) ; 2 : côté gauche ; 3 : côté droit
var _forces := [0.0, 0.0, 0.0, 0.0]
var _lueur := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nuanceur: Shader = load("res://nuanceurs/flamme.gdshader")
	for k in 4:
		var f := ColorRect.new()
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.show_behind_parent = true
		var mat := ShaderMaterial.new()
		mat.shader = nuanceur
		mat.set_shader_parameter("graine", 3.7 * k)
		f.material = mat
		add_child(f)
		_flammes.append(f)


## Place la flamme `k` : base au point `base`, pointe vers `pointe`, largeur `l`.
func _poser(k: int, base: Vector2, pointe: Vector2, l: float) -> void:
	var f := _flammes[k]
	var axe := pointe - base
	f.size = Vector2(l, axe.length())
	f.pivot_offset = Vector2(l * 0.5, 0.0)
	f.position = base - f.pivot_offset
	f.rotation = axe.angle() - PI / 2.0


func _process(delta: float) -> void:
	var w := size.x
	var h := size.y
	var u := clampf(h / 900.0, 1.0, 1.2)
	var cx := w * 0.5
	var haut := h - 84.0 * u
	# Forces visées : allumage et extinction progressifs (un quart de seconde).
	var axial := 0.0
	var hors_champ := 0.0
	if poussee.z < 0.0:
		if arriere: hors_champ = 1.0
		else: axial = 1.0
	elif poussee.z > 0.0:
		if arriere: axial = 1.0
		else: hors_champ = 1.0
	# une poussée vers la droite crache à gauche ; en vue arrière, gauche et droite de l'écran s'échangent
	var cote := poussee.x * (-1.0 if arriere else 1.0)
	var cibles := [axial, axial, 1.0 if cote > 0.0 else 0.0, 1.0 if cote < 0.0 else 0.0]
	var pas := minf(delta * 6.0, 1.0)
	for k in 4:
		_forces[k] = lerpf(_forces[k], cibles[k], pas)
		_flammes[k].visible = _forces[k] > 0.01
		(_flammes[k].material as ShaderMaterial).set_shader_parameter("force", _forces[k])
	_lueur = lerpf(_lueur, hors_champ, pas)
	if arriere:
		_poser(0, Vector2(cx - 46.0 * u, haut + 6.0 * u), Vector2(cx - 30.0 * u, haut - 170.0 * u), 84.0 * u)
		_poser(1, Vector2(cx + 46.0 * u, haut + 6.0 * u), Vector2(cx + 30.0 * u, haut - 170.0 * u), 84.0 * u)
	else:
		_poser(0, Vector2(cx - 74.0 * u, haut + 10.0 * u), Vector2(cx - 44.0 * u, haut - 130.0 * u), 60.0 * u)
		_poser(1, Vector2(cx + 74.0 * u, haut + 10.0 * u), Vector2(cx + 44.0 * u, haut - 130.0 * u), 60.0 * u)
	_poser(2, Vector2(cx - 140.0 * u, haut + 34.0 * u), Vector2(cx - 290.0 * u, haut - 14.0 * u), 60.0 * u)
	_poser(3, Vector2(cx + 140.0 * u, haut + 34.0 * u), Vector2(cx + 290.0 * u, haut - 14.0 * u), 60.0 * u)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var u := clampf(h / 900.0, 1.0, 1.2)
	var cx := w * 0.5
	var haut := h - 84.0 * u          # sommet de la coque, au centre
	var demi := 190.0 * u             # demi-largeur de la coque
	# Coque : un dos bas et bombé, au centre du bas de l'écran.
	var bord := PackedVector2Array()
	for i in 49:
		var d := -1.0 + 2.0 * i / 48.0
		bord.append(Vector2(cx + demi * d, haut + 58.0 * u * d * d))
	var plein := bord.duplicate()
	plein.append(Vector2(cx + demi, h))
	plein.append(Vector2(cx - demi, h))
	draw_colored_polygon(plein, COQUE)
	if _lueur > 0.01:
		# la flamme est de l'autre côté du vaisseau : sa lueur borde la coque
		draw_polyline(bord, Color(LUEUR, 0.12 * _lueur), 14.0 * u, true)
		draw_polyline(bord, Color(LUEUR, 0.3 * _lueur), 6.0 * u, true)
		draw_polyline(bord, Color(LUEUR, 0.9 * _lueur), 1.6 * u, true)
	else:
		draw_polyline(bord, ARETE, 1.4 * u, true)
	if arriere:
		# Vue arrière : les deux tuyères du moteur principal.
		for s in [-1.0, 1.0]:
			var c := Vector2(cx + s * 46.0 * u, haut + 6.0 * u)
			draw_circle(c, 15.0 * u, COQUE)
			draw_arc(c, 15.0 * u, 0.0, TAU, 40, ARETE, 1.4 * u, true)
			draw_arc(c, 8.5 * u, 0.0, TAU, 32, Color(LUEUR, 0.25 + 0.75 * _forces[0]) if _forces[0] > 0.01 else ARETE, 1.2 * u, true)
	else:
		# Vue avant : le nez, qui dépasse à peine.
		var nez := PackedVector2Array([Vector2(cx - 44.0 * u, haut + 3.0 * u), Vector2(cx - 8.0 * u, haut - 20.0 * u),
			Vector2(cx, haut - 23.0 * u), Vector2(cx + 8.0 * u, haut - 20.0 * u), Vector2(cx + 44.0 * u, haut + 3.0 * u)])
		draw_colored_polygon(nez, COQUE)
		draw_polyline(nez, ARETE, 1.4 * u, true)
	var police := get_theme_default_font()
	var taille := int(12.0 * u)
	var l := police.get_string_size(etiquette, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	draw_string(police, Vector2(cx - l * 0.5, haut + 26.0 * u), etiquette, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(1.0, 0.82, 0.4, 0.85))
