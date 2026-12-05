class_name Lentille
extends Control
## Scène « lentille gravitationnelle » : une galaxie d'avant-plan dévie la lumière d'un quasar lointain.
## Lentille mince (champ faible) : équation β = θ − α(θ), ellipsoïde isotherme singulier + cisaillement.
## Arguments : --lentille=croix|anneau|arc|double|simple  --langue  --niveau  --nu  --capture=CHEMIN.png --images=N

const PREREGLAGES := {
	"croix": [0.7, Vector2(0.03, 0.02)],
	"anneau": [1.0, Vector2(0.0, 0.0)],
	"arc": [0.8, Vector2(0.14, 0.0)],
	"double": [0.8, Vector2(0.45, 0.25)],
	"simple": [0.8, Vector2(1.5, 0.7)],
}
const ORDRE := ["anneau", "croix", "arc", "double", "simple"]
const CHAMP := 2.4

var args := {}
var _materiau: ShaderMaterial
var _q := 0.7
var _source := Vector2(0.03, 0.02)
var _lumiere := true
var _courbes := false
var _sans := false
var _niveau := 0
var _images := 0
var _texte: RichTextLabel
var _lecon: RichTextLabel
var _plan: Control
var _trace: Control
var _critique := PackedVector2Array()
var _caustique := PackedVector2Array()
var _coupure := PackedVector2Array()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_niveau = clampi(int(args.get("niveau", "1")) - 1, 0, 2)
	var fond := ColorRect.new()
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_materiau = ShaderMaterial.new()
	_materiau.shader = load("res://nuanceurs/lentille.gdshader")
	fond.material = _materiau
	add_child(fond)
	_trace = Control.new()
	_trace.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trace.draw.connect(_dessiner_trace)
	add_child(_trace)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.065, 0.78)
	style.border_color = Color(1.0, 1.0, 1.0, 0.1)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(16)
	var theme_vol := Theme.new()
	theme_vol.default_font = load("res://polices/SourceSans3-Regular.otf")
	theme_vol.set_font("bold_font", "RichTextLabel", load("res://polices/SourceSans3-Semibold.otf"))

	var gauche := PanelContainer.new()
	gauche.theme = theme_vol
	gauche.add_theme_stylebox_override("panel", style)
	gauche.position = Vector2(14, 14)
	gauche.custom_minimum_size = Vector2(430, 0)
	add_child(gauche)
	_texte = _etiquette(15, 400)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gauche.add_child(_texte)

	var droite := PanelContainer.new()
	droite.theme = theme_vol
	droite.add_theme_stylebox_override("panel", style)
	droite.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	droite.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	droite.position = Vector2(-14, 14)
	add_child(droite)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	droite.add_child(colonne)
	_plan = Control.new()
	_plan.custom_minimum_size = Vector2(440, 250)
	_plan.draw.connect(_dessiner_plan)
	colonne.add_child(_plan)
	_lecon = _etiquette(14, 440)
	colonne.add_child(_lecon)

	var aide := Label.new()
	aide.text = Textes.t("lentille_aide")
	aide.theme = theme_vol
	aide.add_theme_font_size_override("font_size", 13)
	aide.add_theme_color_override("font_color", Color(0.8, 0.85, 0.92, 0.95))
	aide.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.04, 0.6))
	aide.add_theme_constant_override("outline_size", 4)
	aide.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aide.position.y -= 28
	add_child(aide)
	if args.has("nu"):
		gauche.visible = false
		droite.visible = false
		aide.visible = false
	_prereglage(args.get("lentille", "croix"))


func _etiquette(taille: int, largeur: int) -> RichTextLabel:
	var e := RichTextLabel.new()
	e.bbcode_enabled = true
	e.fit_content = true
	e.scroll_active = false
	e.custom_minimum_size = Vector2(largeur, 0)
	e.add_theme_font_size_override("normal_font_size", taille)
	e.add_theme_font_size_override("bold_font_size", taille)
	e.add_theme_color_override("default_color", Color(0.86, 0.9, 0.96))
	return e


func _prereglage(nom: String) -> void:
	var p: Array = PREREGLAGES.get(nom, PREREGLAGES["croix"])
	_q = p[0]
	_source = p[1]
	_recalculer()


## Déviation de l'ellipsoïde isotherme singulier (même formule que le nuanceur), en rayons d'Einstein.
func deviation(t: Vector2) -> Vector2:
	var r := maxf(t.length(), 1.0e-9)
	if _q > 0.995:
		return t / r
	var qp := sqrt(1.0 - _q * _q)
	var psi := maxf(sqrt(_q * _q * t.x * t.x + t.y * t.y), 1.0e-9)
	return sqrt(_q) / qp * Vector2(atan(qp * t.x / psi), atanh(clampf(qp * t.y / psi, -0.999999, 0.999999)))


## Courbe critique (κ = 1/2 : l'ellipse q²x² + y² = q), son image la caustique, et la coupure (θ → 0).
func _recalculer() -> void:
	_critique.clear()
	_caustique.clear()
	_coupure.clear()
	for i in 241:
		var phi := TAU * i / 240.0
		var t := Vector2(cos(phi) / sqrt(_q), sqrt(_q) * sin(phi))
		_critique.append(t)
		_caustique.append(t - deviation(t))
		_coupure.append(-deviation(Vector2(cos(phi), sin(phi))))
	_afficher()


## Nombre d'images : une de plus en franchissant la coupure, deux de plus en entrant dans la caustique.
func nombre_images() -> int:
	if _q > 0.995:
		return 0 if _source.length() < 1.0e-3 else (2 if _source.length() < 1.0 else 1)
	var n := 1
	if Geometry2D.is_point_in_polygon(_source, _coupure):
		n += 1
	if Geometry2D.is_point_in_polygon(_source, _caustique):
		n += 2
	return n


func _afficher() -> void:
	_materiau.set_shader_parameter("q", _q)
	_materiau.set_shader_parameter("source", _source)
	_materiau.set_shader_parameter("lumiere_lentille", 1.0 if _lumiere else 0.0)
	_materiau.set_shader_parameter("sans_lentille", 1.0 if _sans else 0.0)
	_materiau.set_shader_parameter("champ", CHAMP)
	var n := nombre_images()
	var figure := "lentille_fig_%d" % n
	if n == 4 and _source.length() > 0.07:
		figure = "lentille_fig_4b"
	var s := "[color=#8ab4ff][b]%s[/b][/color]\n%s\n\n" % [Textes.t("lentille_titre"), Textes.t("lentille_modele")]
	s += "[color=#8ab4ff][b]%s[/b][/color]\n" % Textes.t("lentille_reglages")
	s += "%s  [b]%s[/b]\n" % [Textes.t("lentille_q"), _dec("%.2f" % _q)]
	s += "%s  [b]%s[/b] θ_E\n" % [Textes.t("lentille_source"), _dec("%+.2f ; %+.2f" % [_source.x, _source.y])]
	s += "%s  [b]%s[/b]\n\n" % [Textes.t("lentille_images"), Textes.t(figure)]
	s += "[color=#8ab4ff][b]%s[/b][/color]\n%s" % [Textes.t("lentille_reel"), Textes.t("lentille_reel_texte")]
	if _sans:
		s += "\n\n[color=#ffd166]%s[/color]" % Textes.t("lentille_sans")
	_texte.text = s
	_lecon.text = "[color=#8ab4ff][b]%s — %s[/b][/color]  [color=#8a93a3]%s[/color]\n%s" % [Textes.t("cours"),
		Cours.titre("lentille", Textes.langue), Textes.t("niveau") % (_niveau + 1), Cours.texte("lentille", _niveau, Textes.langue)]
	_plan.queue_redraw()
	_trace.queue_redraw()


## Virgule décimale en français.
func _dec(s: String) -> String:
	return s.replace(".", ",") if Textes.langue == 0 else s


func _dessiner_plan() -> void:
	var police: Font = load("res://polices/SourceSans3-Regular.otf")
	var taille := _plan.size
	var centre := Vector2(taille.x * 0.5, taille.y * 0.5 + 10.0)
	var echelle := (taille.y - 40.0) / 2.4
	_plan.draw_string(police, Vector2(0, 14), Textes.t("lentille_plan"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.54, 0.71, 1.0))
	_plan.draw_line(centre - Vector2(echelle * 1.6, 0), centre + Vector2(echelle * 1.6, 0), Color(1, 1, 1, 0.12))
	_plan.draw_line(centre - Vector2(0, echelle * 1.15), centre + Vector2(0, echelle * 1.15), Color(1, 1, 1, 0.12))
	if _q > 0.995:
		_plan.draw_arc(centre, echelle, 0, TAU, 96, Color(0.6, 0.7, 0.85, 0.7), 1.2)
		_plan.draw_circle(centre, 3.0, Color(1.0, 0.82, 0.4))
	else:
		var a := PackedVector2Array()
		var c := PackedVector2Array()
		for i in _caustique.size():
			a.append(centre + Vector2(_caustique[i].x, -_caustique[i].y) * echelle)
			c.append(centre + Vector2(_coupure[i].x, -_coupure[i].y) * echelle)
		_plan.draw_polyline(c, Color(0.6, 0.7, 0.85, 0.7), 1.2)
		_plan.draw_polyline(a, Color(1.0, 0.82, 0.4), 1.6)
	var p := centre + Vector2(_source.x, -_source.y) * echelle
	p = p.clamp(Vector2(4, 22), taille - Vector2(4, 4))
	_plan.draw_circle(p, 4.5, Color(0.75, 0.88, 1.0))
	_plan.draw_string(police, Vector2(0, taille.y - 2), Textes.t("lentille_legende_ronde" if _q > 0.995 else "lentille_legende"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.54, 0.58, 0.64))


## Courbe critique tracée sur l'image (touche C) : là où l'amplification devient infinie.
func _dessiner_trace() -> void:
	if not _courbes or _sans:
		return
	var taille := _trace.size
	var echelle := taille.y / (2.0 * CHAMP)
	var pts := PackedVector2Array()
	if _q > 0.995:
		for i in 121:
			pts.append(taille * 0.5 + Vector2(cos(TAU * i / 120.0), sin(TAU * i / 120.0)) * echelle)
	else:
		for t in _critique:
			pts.append(taille * 0.5 + Vector2(t.x, -t.y) * echelle)
	_trace.draw_polyline(pts, Color(1.0, 0.82, 0.4, 0.75), 1.5, true)


func _process(delta: float) -> void:
	# Le parent est la fenêtre, pas un conteneur : la taille se règle à la main.
	if size != get_viewport_rect().size:
		position = Vector2.ZERO
		size = get_viewport_rect().size
		_trace.queue_redraw()
	_materiau.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	var d := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_down", "ui_up"))
	var dq := float(Input.is_key_pressed(KEY_E)) - float(Input.is_key_pressed(KEY_A))
	if d != Vector2.ZERO or dq != 0.0:
		_source = (_source + d * delta * 0.35).clamp(Vector2(-2.5, -1.6), Vector2(2.5, 1.6))
		_q = clampf(_q + dq * delta * 0.25, 0.4, 1.0)
		_recalculer()
	_images += 1
	if args.has("capture") and _images == int(args.get("images", "6")):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args["capture"])
		get_tree().quit()


func _unhandled_key_input(evenement: InputEvent) -> void:
	if not evenement.pressed or evenement.echo:
		return
	match evenement.physical_keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			_prereglage(ORDRE[evenement.physical_keycode - KEY_1])
		KEY_L:
			_lumiere = not _lumiere
		KEY_C:
			_courbes = not _courbes
		KEY_S:
			_sans = not _sans
		KEY_N:
			_niveau = (_niveau + 1) % 3
		KEY_R:
			_prereglage("croix")
	_afficher()
