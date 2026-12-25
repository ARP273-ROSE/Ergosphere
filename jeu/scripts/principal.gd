extends Node
## Ergosphère — scène de vol.
##
## Ce script ne calcule aucune physique : il lit le clavier, demande au cœur (ErgosphereSimulation,
## en Rust) d'avancer le vaisseau, passe la caméra au nuanceur et affiche les instruments.
##
## Arguments (après « -- ») :
##   --astre=CLE  --depart=orbite|immobile|chute  --r0=RAYON(GM/c²)  --rotation=A  --inclinaison=DEGRES
##   --langue=fr|en  --masse=TONNES  --qualite=0|1|2  --echelle=0.5 (fixe l'échelle de rendu)
##   --disque=froid  --arriere  --lacet=DEGRES --tangage=DEGRES (orientation de départ)
##   --vitesse=BETA ou --rapidite=ETA (impulsion de départ vers l'avant)  --fige (le temps ne s'écoule pas)
##   --visite (visite guidée : rien à piloter, une légende explique chaque étape ; Espace : étape suivante ; --etape=N pour commencer à l'étape N)
##   --nu (sans instruments ni aide)  --ciel=photo (photographie de la Voie lactée même près d'un astre compact)
##   --croisiere=CLE_DESTINATION --g=ACCELERATION (voyage accéléré, retournement à mi-parcours) --niveau=1|2|3
##   --schema=1|2|3 (espace-temps, vue de dessus et courbure, pilotage)  --ecole ou --ecole=N (école de pilotage, leçon N)
##   --poussee=avant|frein|droite|accelerer|freiner  --frappe=S,B,G… (essais sans clavier : une touche toutes les cinq
##   images)  --aide (ouvre l'aide des touches)
##   --capture=CHEMIN.png  --instruments=CHEMIN.json (écrit, puis quitte)

const G0 := 9.80665
const CASES_ETOILES := 128
## Exposition de la lueur diffuse de la Voie lactée. Modérée : à l'œil elle est faible, et déviée par un astre
## compact elle ne doit pas prendre le pas sur les étoiles.
const EXPO_CIEL := 0.55
const LOG_CD_TABLE := 7.910348    # log₁₀ : unité de luminance des tables → cd/m² (voir couleur.rs)
const PAS_PAR_QUALITE := [110, 180, 260]

var _sim: RefCounted
var _par: Dictionary
var _args := {}
var _materiau: ShaderMaterial
var _vue: SubViewport
var _rect: ColorRect
var _ecran: TextureRect
var _texte: RichTextLabel
var _aide: Label
var _fin: Label
var _table := PackedFloat32Array()
var _table_n := 256
var _echelle := 1.0
var _echelle_fixe := false
var _poussee_g := 1.0
var _rythme := 1.0          # secondes de bord par seconde réelle
var _masse_kg := 1.0e6
var _sort := 0
var _arriere := false
var _disque_froid := false
var _sans_disque := false     # touche D : retirer le disque pour voir tout le mirage
var _expo_main := 0.0         # réglage de l'exposition par l'utilisateur (log₁₀), touches O et P
var _log_cd := -2.34          # exposition : log₁₀ de la luminance (cd/m²) rendue à 1
var _voie_lactee := true
var _filtre_ciel := 1.0
var _images := 0
var _duree_image := 0.016
var _chrono_texte := 0.0
var _poussee_active := Vector3.ZERO
var _schemas: Schemas
var _lecon: RichTextLabel
var _panneau_droit: PanelContainer
var _niveau := 0
var _cap := Vector2(90.0, 30.0)   # direction galactique du mouvement (l, b en degrés)
var _diffus := {}
# Visite guidée : étapes [durée (s), clé du texte, astre à rejoindre ("" : rester), rayon de départ, action, départ].
# Au-dessus d'un disque le vaisseau reste immobile, temps figé : une orbite inclinée traverserait le plan du disque.
const VISITE := [
	[14.0, "visite_1", "sgr_a", "30", "", "orbite"],
	[14.0, "visite_2", "", "", "", ""],
	[16.0, "visite_3", "", "", "", ""],
	[16.0, "visite_4", "sgr_a", "8", "", "orbite"],
	[16.0, "visite_5", "cygnus_x1", "80", "", "immobile"],
	[14.0, "visite_6", "", "", "froid", ""],
	[16.0, "visite_7", "", "", "sans_disque", ""],
	[16.0, "visite_8", "j0740", "12", "", "orbite"],
	[1.0e9, "visite_9", "", "", "", ""],
]
var _visite := -1            # étape en cours ; −1 hors visite
var _visite_chrono := 0.0
var _expo_saut := true       # changement de scène : l'exposition s'applique d'un coup, sans transition
var _legende: Label
var _assiste := true          # pilotage assisté : le vaisseau regarde toujours l'astre, les flèches poussent
var _etat_pilote: Label
var _cockpit: Cockpit
var _interface := 1.0         # échelle de l'interface (1 : un point = un pixel)
var _manette := Vector2.ZERO  # commande assistée : x le long du mouvement (+1 accélérer), y vers l'astre
var _tenue := false           # « sur place » : moteurs réglés pour compenser exactement la gravitation
var _regard := Basis.IDENTITY # orientation de la vue dans le repère de bord (colonnes : droite, haut, avant)
var _prevue := {}             # trajectoire prévue moteurs coupés
var _chrono_prevue := 0.0
var _avis := ""               # message passager du bandeau
var _avis_reste := 0.0
var _reperes: Reperes
var _ecole: Ecole
var _panneau_ecole: PanelContainer
var _en_ecole := false
var _barre: HBoxContainer     # commandes à la souris, en bas de l'écran
var _tenus := {}              # boutons à tenir enfoncés
var _aide_panneau: PanelContainer
var _affichage := 0           # panneau de droite : 0 pilotage, 1 espace-temps et cours, 2 aucun
var _infos := 0               # panneau de gauche : 0 l'essentiel, 1 tout, 2 masqué
var _schemas2: Schemas        # vue de dessus et courbure, sous le panneau de gauche
var _panneau_s2: PanelContainer
var _equations: Equations     # les équations en direct (touche Q), à la place du panneau de gauche
var _panneau_eq: PanelContainer
var _rythme_reel := 1.0       # secondes de bord par seconde réelle, ralenti près de l'horizon compris
var _r_courant := 1.0e9
var _tendance := 0            # −1 : on s'approche ; +1 : on s'éloigne ; 0 : distance stable
var _voyage := {}           # vide hors voyage ; sinon destination, distance, durée de bord totale
const ARRIVEES := {"cygnus_x1": "cygnus_x1", "centre_galactique": "sgr_a", "m87": "m87", "3c273": "3c273", "sirius": "sirius_b"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var morceaux := a.substr(2).split("=", true, 1)
			_args[morceaux[0]] = morceaux[1] if morceaux.size() > 1 else ""
	var langue: String = _args.get("langue", OS.get_locale_language())
	Textes.langue = 0 if langue == "fr" else 1
	_regler_interface()
	if _args.has("lentille"):
		# Scène à part : lentille mince, sans vaisseau ni instruments de vol.
		var scene := Lentille.new()
		scene.args = _args
		get_parent().add_child.call_deferred(scene)
		set_process(false)
		set_process_unhandled_key_input(false)
		queue_free()
		return
	_masse_kg = float(_args.get("masse", "1000")) * 1000.0
	_disque_froid = _args.get("disque", "") == "froid"
	_arriere = _args.has("arriere")
	_sim = ClassDB.instantiate("ErgosphereSimulation")
	_table_n = 256
	_table = _sim.table_couleur(_table_n)
	_construire_scene()
	_assiste = not (_args.has("libre") or _args.has("lacet") or _args.has("tangage") or _args.has("arriere"))
	_demarrer()
	_niveau = clampi(int(_args.get("niveau", "1")) - 1, 0, 2)
	if _args.has("schema") or not _voyage.is_empty():
		_affichage = 0 if _args.get("schema", "") == "3" else 1
	_poser_affichage()
	if _args.get("schema", "") == "2":
		_schemas.vue = 1
	if _args.has("ecole"):
		_basculer_ecole(clampi(int(_args["ecole"]), 1, Ecole.LECONS.size()) - 1)
	if _args.has("visite"):
		_panneau_droit.visible = false
		_texte.get_parent().visible = false
		_aide.visible = false
		_etat_pilote.visible = false
		_cockpit.visible = false
		_barre.visible = false
		_reperes.visible = false
		_barre.visible = false
		_reperes.visible = false
		for i in clampi(int(_args.get("etape", "1")), 1, VISITE.size()):
			_visite_suivante()
	if _args.has("nu"):
		_panneau_droit.visible = false
		_texte.get_parent().visible = false
		_aide.visible = false
		_etat_pilote.visible = false
		_cockpit.visible = false
	get_viewport().size_changed.connect(_redimensionner)


func _demarrer() -> void:
	var cle: String = _args.get("astre", "sgr_a")
	var ok: bool
	_voyage = {}
	_schemas.effacer()
	_schemas2.effacer()
	_tenue = false
	_prevue = {}
	_schemas.prevue = {}
	_schemas.colline = {}
	_chrono_prevue = 0.0
	_avis = ""
	if _args.has("croisiere"):
		# Départ : immobile à mille unités astronomiques du Soleil, dos à lui. L'espace-temps y est plat.
		ok = _sim.demarrer("soleil", -1.0, "immobile", 1.0e11, 0.0)
		_sim.tourner(1, PI)
		_sim.croisiere_demarrer()
		for d in _sim.destinations():
			if d["cle"] == _args["croisiere"]:
				_voyage = d.duplicate()
		if _voyage.is_empty():
			_voyage = _sim.destinations()[0].duplicate()
	else:
		ok = _sim.demarrer(cle, float(_args.get("rotation", "-1")), _args.get("depart", "orbite"),
			float(_args.get("r0", "30")), deg_to_rad(float(_args["inclinaison"])) if _args.has("inclinaison") else NAN)
	if not ok:
		push_error("départ impossible : " + cle)
		_sim.demarrer("sgr_a", -1.0, "orbite", 12.0, deg_to_rad(8.0))
	# La Voie lactée est inclinée de 60° sur le plan équatorial de l'astre (choix de mise en scène) ; en
	# voyage, le ciel est tourné pour que le cap (axe x) pointe vers la vraie direction de la destination.
	var rot := Basis(Vector3(1, 0, 0), deg_to_rad(60.0))
	_cap = Vector2(90.0, 30.0)
	if not _voyage.is_empty():
		_cap = Vector2(_voyage["l_deg"], _voyage["b_deg"])
		rot = Basis(Vector3(0, 0, 1), deg_to_rad(_cap.x)) * Basis(Vector3(0, 1, 0), -deg_to_rad(_cap.y))
	_materiau.set_shader_parameter("ciel_rot", rot)
	_par = _sim.parametres()
	_sort = 0
	_fin.visible = false
	if _args.has("lacet"):
		_sim.tourner(1, deg_to_rad(float(_args["lacet"])))
	if _args.has("tangage"):
		_sim.tourner(0, deg_to_rad(float(_args["tangage"])))
	if _args.has("vitesse"):
		_sim.impulsion(float(_args["vitesse"]))
	if _args.has("rapidite"):
		_sim.impulsion_rapidite(float(_args["rapidite"]))
	# Rythme de départ : une orbite au rayon de départ dure environ une minute réelle.
	var m: Dictionary = _sim.mesures(_masse_kg)
	var periode: float = TAU * pow(m["r"], 1.5) * _par["temps_s"]
	_rythme = _arrondi_decade(periode / 60.0)
	# Poussée de départ : l'ordre de grandeur de ce qu'il faut pour tenir sur place.
	var surplace: float = m["poussee_surplace_ms2"]
	_poussee_g = 1.0 if is_nan(surplace) else maxf(_arrondi_decade(surplace / G0), 0.1)
	if _pilote_assiste():
		# Une orbite en quarante secondes, et un dixième de la poussée de sur-place : une seconde de moteurs change
		# alors la vitesse d'un à deux pour cent. On voit l'effet, on garde la main ; dix fois plus éjectait en trois
		# secondes.
		_rythme = periode / 40.0
		if not is_nan(surplace):
			_poussee_g = maxf(pow(10.0, roundf(log(0.1 * surplace / G0) / log(10.0))), 0.01)
	if not _voyage.is_empty():
		# Durée de bord du voyage (formule fermée du mouvement hyperbolique), pour régler le rythme :
		# le trajet entier dure environ quarante secondes réelles.
		_poussee_g = float(_args.get("g", "1"))
		var k: float = 299792458.0 / (_poussee_g * G0)
		var e: float = _poussee_g * G0 * _voyage["distance_m"] / (2.0 * 299792458.0 * 299792458.0)
		_voyage["duree_bord"] = 2.0 * k * log(1.0 + e + sqrt(e * (e + 2.0)))
		_rythme = _voyage["duree_bord"] / 40.0
	var qualite := int(_args.get("qualite", str(_sim.hote()["classe"])))
	_materiau.set_shader_parameter("pas_max", PAS_PAR_QUALITE[clampi(qualite, 0, 2)])
	_materiau.set_shader_parameter("rot_a", _par["rotation"])
	var trou: bool = _par["genre"] == "trou_noir"
	_materiau.set_shader_parameter("horizon", _par["horizon"] if trou else 0.0)
	_materiau.set_shader_parameter("r_surface", _par["surface"])
	_materiau.set_shader_parameter("t_surface", 0.0 if trou else _par["temperature_surface"])
	_materiau.set_shader_parameter("disque", _par["disque"])
	# Près d'un astre compact : étoiles du catalogue seules, sans la photographie de la Voie lactée (touche M).
	_voie_lactee = _par["genre"] == "etoile" or not _voyage.is_empty() or _args.get("ciel", "") == "photo"
	_materiau.set_shader_parameter("ciel_diffus", _voie_lactee)
	_materiau.set_shader_parameter("disque_rin", _par["disque_interne"])
	# Le disque va jusqu'où il reste visible (calculé par le cœur) : pas de bord conventionnel.
	var r_ext: float = _par["disque_externe"]
	_materiau.set_shader_parameter("disque_rout", r_ext)
	if _par["disque"]:
		var profil: PackedFloat32Array = _sim.table_disque(r_ext, 4096)
		_materiau.set_shader_parameter("disque_n", 4096)
		_materiau.set_shader_parameter("disque_profil", ImageTexture.create_from_image(
			Image.create_from_data(4096, 1, false, Image.FORMAT_RF, profil.to_byte_array())))
	_materiau.set_shader_parameter("t_fond", _par["fond_cosmologique_k"])
	if _args.has("echelle"):
		_echelle = clampf(float(_args["echelle"]), 0.1, 1.0)
		_echelle_fixe = true
	_redimensionner()


static func _arrondi_decade(v: float) -> float:
	if v <= 0.0 or is_nan(v) or is_inf(v):
		return 1.0
	return pow(10.0, roundf(log(v) / log(10.0) * 2.0) / 2.0)


func _construire_scene() -> void:
	_vue = SubViewport.new()
	_vue.disable_3d = true
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vue)
	_rect = ColorRect.new()
	_materiau = ShaderMaterial.new()
	_materiau.shader = load("res://nuanceurs/espace_temps.gdshader")
	_rect.material = _materiau
	_vue.add_child(_rect)

	# Table du corps noir : ligne 0 = couleur et luminance, ligne 1 = température d'après la couleur.
	var octets := PackedFloat32Array()
	octets.resize(_table_n * 8)
	for i in _table_n * 4:
		octets[i] = _table[i]
	for i in _table_n:
		octets[_table_n * 4 + 4 * i] = _table[_table_n * 4 + i]
	var image := Image.create_from_data(_table_n, 2, false, Image.FORMAT_RGBAF, octets.to_byte_array())
	_materiau.set_shader_parameter("table", ImageTexture.create_from_image(image))
	_materiau.set_shader_parameter("table_n", _table_n)
	var td: PackedFloat32Array = _sim.table_diffus(_table_n)
	_materiau.set_shader_parameter("table_diffus", ImageTexture.create_from_image(
		Image.create_from_data(_table_n, 2, false, Image.FORMAT_RGBAF, td.to_byte_array())))
	_materiau.set_shader_parameter("diffus_n", _table_n)
	_materiau.set_shader_parameter("poussiere", ImageTexture.create_from_image(
		Image.create_from_data(360, 180, false, Image.FORMAT_RF, _sim.carte_poussiere().to_byte_array())))
	_materiau.set_shader_parameter("ciel", load("res://ciel/voie_lactee_cube.png") as Texture2D)
	_materiau.set_shader_parameter("etoiles", _texture_etoiles())
	_materiau.set_shader_parameter("etoiles_n", CASES_ETOILES)

	_ecran = TextureRect.new()
	_ecran.texture = _vue.get_texture()
	_ecran.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ecran.stretch_mode = TextureRect.STRETCH_SCALE
	_ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ecran.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_ecran)

	var panneau := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.065)
	style.border_color = Color(0.13, 0.15, 0.2)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(16)
	style.anti_aliasing = true
	# Même police que le lanceur, pour toute l'interface en vol.
	var theme_vol := Theme.new()
	theme_vol.default_font = load("res://polices/SourceSans3-Regular.otf")
	theme_vol.set_font("bold_font", "RichTextLabel", load("res://polices/SourceSans3-Semibold.otf"))
	panneau.theme = theme_vol
	panneau.add_theme_stylebox_override("panel", style)
	var gauche := VBoxContainer.new()
	gauche.position = Vector2(14, 14)
	gauche.add_theme_constant_override("separation", 12)
	add_child(gauche)
	_panneau_ecole = PanelContainer.new()
	_panneau_ecole.add_theme_stylebox_override("panel", style)
	_panneau_ecole.theme = theme_vol
	_panneau_ecole.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_panneau_ecole.visible = false
	gauche.add_child(_panneau_ecole)
	_ecole = Ecole.new()
	_ecole.choisie.connect(_choisir_lecon)
	_panneau_ecole.add_child(_ecole)
	panneau.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	gauche.add_child(panneau)
	_panneau_s2 = PanelContainer.new()
	_panneau_s2.add_theme_stylebox_override("panel", style)
	_panneau_s2.theme = theme_vol
	_panneau_s2.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	gauche.add_child(_panneau_s2)
	_panneau_eq = PanelContainer.new()
	_panneau_eq.add_theme_stylebox_override("panel", style)
	_panneau_eq.theme = theme_vol
	_panneau_eq.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_panneau_eq.visible = _args.has("equations")
	gauche.add_child(_panneau_eq)
	_equations = Equations.new()
	_panneau_eq.add_child(_equations)
	_schemas2 = Schemas.new()
	_schemas2.vue = 1
	_panneau_s2.add_child(_schemas2)
	_texte = RichTextLabel.new()
	_texte.bbcode_enabled = true
	_texte.fit_content = true
	_texte.scroll_active = false
	_texte.autowrap_mode = TextServer.AUTOWRAP_OFF
	_texte.add_theme_font_size_override("normal_font_size", 15)
	_texte.add_theme_font_size_override("bold_font_size", 15)
	_texte.add_theme_color_override("default_color", Color(0.86, 0.9, 0.96))
	panneau.add_child(_texte)

	_panneau_droit = PanelContainer.new()
	_panneau_droit.add_theme_stylebox_override("panel", style)
	_panneau_droit.theme = theme_vol
	_panneau_droit.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panneau_droit.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panneau_droit.position = Vector2(-14, 14)
	add_child(_panneau_droit)
	var colonne := VBoxContainer.new()
	_panneau_droit.add_child(colonne)
	_schemas = Schemas.new()
	colonne.add_theme_constant_override("separation", 10)
	colonne.add_child(_schemas)
	_lecon = RichTextLabel.new()
	_lecon.bbcode_enabled = true
	_lecon.fit_content = true
	_lecon.scroll_active = false
	_lecon.custom_minimum_size = Vector2(470, 0)
	_lecon.add_theme_font_size_override("normal_font_size", 14)
	_lecon.add_theme_font_size_override("bold_font_size", 14)
	_lecon.add_theme_color_override("default_color", Color(0.86, 0.9, 0.96))
	colonne.add_child(_lecon)

	_reperes = Reperes.new()
	add_child(_reperes)
	move_child(_reperes, _ecran.get_index() + 1)      # sous les panneaux, qui le recouvrent
	_cockpit = Cockpit.new()
	add_child(_cockpit)
	move_child(_cockpit, _reperes.get_index() + 1)
	_construire_barre(theme_vol)

	_aide = Label.new()
	_aide.text = Textes.t("aide")
	_aide.theme = theme_vol
	_aide.add_theme_font_size_override("font_size", 13)
	_aide.add_theme_color_override("font_color", Color(0.8, 0.85, 0.92, 0.95))
	# Contour sombre : la ligne reste lisible devant un disque éblouissant.
	_aide.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.04, 0.6))
	_aide.add_theme_constant_override("outline_size", 4)
	_aide.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide.position.y -= 28
	add_child(_aide)

	_aide_panneau = PanelContainer.new()
	_aide_panneau.theme = theme_vol
	_aide_panneau.add_theme_stylebox_override("panel", style)
	_aide_panneau.set_anchors_preset(Control.PRESET_CENTER)
	_aide_panneau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aide_panneau.grow_vertical = Control.GROW_DIRECTION_BOTH
	_aide_panneau.visible = _args.has("aide")
	var touches := Label.new()
	touches.text = Textes.t("aide_complete")
	touches.add_theme_font_size_override("font_size", 16)
	touches.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96))
	_aide_panneau.add_child(touches)
	add_child(_aide_panneau)

	# Bandeau de pilotage, en haut au centre : où l'on regarde, si l'on s'approche ou s'éloigne.
	_etat_pilote = Label.new()
	_etat_pilote.theme = theme_vol
	_etat_pilote.add_theme_font_size_override("font_size", 18)
	_etat_pilote.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.04, 0.9))
	_etat_pilote.add_theme_constant_override("outline_size", 6)
	_etat_pilote.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_etat_pilote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etat_pilote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etat_pilote.position.y += 8
	add_child(_etat_pilote)

	_legende = Label.new()
	_legende.theme = theme_vol
	_legende.add_theme_font_size_override("font_size", 26)
	_legende.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.04, 0.9))
	_legende.add_theme_constant_override("outline_size", 8)
	_legende.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_legende.offset_left = 120
	_legende.offset_right = -120
	_legende.offset_top = -200
	_legende.offset_bottom = -40
	_legende.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legende.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legende.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_legende.visible = false
	add_child(_legende)

	_fin = Label.new()
	_fin.theme = theme_vol
	_fin.add_theme_font_size_override("font_size", 30)
	_fin.set_anchors_preset(Control.PRESET_CENTER)
	_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fin.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fin.visible = false
	add_child(_fin)


func _redimensionner() -> void:
	# L'interface s'étire avec la fenêtre (réglage du projet) ; l'image du ciel, elle, se calcule en pixels réels.
	var taille := Vector2(get_window().size)
	var cible := Vector2i((taille * _echelle).max(Vector2(160, 90)))
	if _vue.size != cible:
		_vue.size = cible
		_rect.size = Vector2(cible)
	_materiau.set_shader_parameter("aspect", taille.x / taille.y)
	_materiau.set_shader_parameter("angle_pixel", 2.0 * 0.7 / float(cible.y))


## Échelle de l'interface : celle que le système demande pour cet écran (150 % sur un écran 4K, par exemple), sans
## jamais dépasser ce que la fenêtre peut loger. `--interface=1.5` l'impose ; F2 et F3 la règlent en vol.
func _regler_interface(facteur := 0.0) -> void:
	if facteur <= 0.0:
		facteur = float(_args.get("interface", "0"))
	if facteur <= 0.0:
		facteur = DisplayServer.screen_get_dpi(get_window().current_screen) / 96.0
	var fen := Vector2(get_window().size)
	_interface = clampf(facteur, 0.7, maxf(0.7, minf(fen.x / 1500.0, fen.y / 840.0)))
	get_window().content_scale_factor = _interface


## Pilotage assisté en service (jamais pendant un voyage au pilote automatique ni pendant la visite).
func _pilote_assiste() -> bool:
	return _assiste and _voyage.is_empty() and _visite < 0


## Boutons de pilotage : mêmes actions que les touches écrites dessus, pour la souris. Les quatre premiers se tiennent
## enfoncés, comme les flèches.
func _construire_barre(theme_vol: Theme) -> void:
	_barre = HBoxContainer.new()
	_barre.theme = theme_vol
	_barre.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_barre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_barre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_barre.offset_bottom = -8
	_barre.add_theme_constant_override("separation", 5)
	add_child(_barre)
	for cle in ["b_freiner", "b_accelerer", "b_vers", "b_oppose"]:
		_tenus[cle] = _bouton(cle, Callable())
	_bouton("b_orbite", _mettre_en_orbite)
	_bouton("b_sur_place", _basculer_sur_place)
	_bouton("b_poussee_moins", _regler_poussee.bind(0.1))
	_bouton("b_poussee_plus", _regler_poussee.bind(10.0))
	_bouton("b_temps_moins", _regler_temps.bind(1.0 / sqrt(10.0)))
	_bouton("b_temps_plus", _regler_temps.bind(sqrt(10.0)))
	_bouton("b_recommencer", _demarrer)
	_bouton("b_ecole", _basculer_ecole)
	_bouton("b_aide", _basculer_aide)


func _bouton(cle: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = Textes.t(cle)
	b.focus_mode = Control.FOCUS_NONE      # le clavier pilote : il ne doit pas actionner un bouton
	b.add_theme_font_size_override("font_size", 13)
	Ecole.habiller(b)
	if action.is_valid():
		b.pressed.connect(action)
	_barre.add_child(b)
	return b


func _regler_poussee(facteur: float) -> void:
	_poussee_g = clampf(_poussee_g * facteur, 0.01, 1.0e14)


func _regler_temps(facteur: float) -> void:
	_rythme *= facteur


func _basculer_aide() -> void:
	_aide_panneau.visible = not _aide_panneau.visible


func _signaler(cle: String) -> void:
	_avis = Textes.t(cle)
	_avis_reste = 6.0
	_chrono_texte = 0.0


func _mettre_en_orbite() -> void:
	if _sort != 0 or not _voyage.is_empty():
		return
	if _sim.orbite():
		_tenue = false
		_chrono_prevue = 0.0
		_signaler("avis_orbite")
	else:
		_signaler("avis_orbite_plan" if _par["rotation"] > 0.0 else "avis_orbite_impossible")


func _basculer_sur_place() -> void:
	if _sort != 0 or not _voyage.is_empty():
		return
	_tenue = not _tenue
	_chrono_prevue = 0.0


## Panneau de droite selon `_affichage` ; en mode espace-temps, la vue de dessus et la courbure passent à gauche.
func _poser_affichage() -> void:
	_schemas.vue = 2 if _affichage == 0 else 0
	_lecon.visible = _affichage == 1
	_panneau_droit.visible = _affichage < 2 and _visite < 0 and not _args.has("nu")
	# Se resserre sur son contenu, accroché en haut à droite.
	_panneau_droit.offset_left = -14
	_panneau_droit.offset_right = -14
	_panneau_droit.offset_top = 14
	_panneau_droit.offset_bottom = 14
	_chrono_texte = 0.0


## École : toujours autour de Sagittarius A* (sans rotation), départ en orbite circulaire à r = 30 dans l'équateur.
func _basculer_ecole(numero := 0) -> void:
	if _en_ecole:
		_en_ecole = false
		_chrono_texte = 0.0
		return
	for cle in ["rotation", "vitesse", "rapidite", "lacet", "tangage", "croisiere", "fige"]:
		_args.erase(cle)
	_args.merge({"astre": "sgr_a", "depart": "orbite", "r0": "30", "inclinaison": "0"}, true)
	_en_ecole = true
	_assiste = true
	_arriere = false
	_affichage = 0
	_infos = 0
	_demarrer()
	_poser_affichage()
	_ecole.poser(numero)


func _choisir_lecon(numero: int) -> void:
	if numero < 0 or numero >= Ecole.LECONS.size():
		return
	var avant := numero < _ecole.numero
	_ecole.poser(numero)
	# On enchaîne sur le même vol ; vaisseau perdu ou retour en arrière : nouvelle orbite de départ.
	if avant or _sort != 0:
		_demarrer()


## La vue assistée regarde l'astre là où on le VOIT : à grande vitesse l'aberration le décale vers l'avant du mouvement
## (18° à 0,3 c), alors que le nez du vaisseau, lui, vise sa direction vraie.
func _orienter_regard() -> void:
	_regard = Basis.IDENTITY
	if not (_visite >= 0 or _pilote_assiste()):
		return
	var avant: Vector3 = _sim.direction_astre()
	var haut := Vector3.UP - Vector3.UP.dot(avant) * avant
	if haut.length() < 0.05:
		return
	haut = haut.normalized()
	_regard = Basis(haut.cross(avant), haut, avant)


## Trajectoire prévue et potentiel effectif : recalculés deux à trois fois par seconde, et l'école avec eux.
func _prevoir(delta: float, r: float) -> void:
	_chrono_prevue -= delta
	if _chrono_prevue > 0.0 or not _voyage.is_empty() or _visite >= 0:
		return
	_chrono_prevue = 0.35
	_prevue = _sim.prevoir(600)
	_schemas.prevue = _prevue
	var b := _schemas.bornes_colline(r, _par)
	var c: Dictionary = _sim.colline(b.x, b.y, 240)
	if not c.is_empty():
		c["bornes"] = b
	_schemas.colline = c
	if _en_ecole:
		_ecole.maj(_sim.avancement(_ecole.numero, _ecole.angle, _ecole.immobile))


## Ce que devient le vaisseau si l'on ne touche plus à rien, en une phrase.
func _verdict() -> String:
	if _prevue.is_empty():
		return ""
	var bas: float = _prevue["r_min"]
	var haut: float = _prevue["r_max"]
	match int(_prevue["issue"]):
		0:
			if haut - bas < 0.02 * (haut + bas):
				return Textes.t("verdict_cercle") % Textes.nombre(0.5 * (haut + bas))
			return Textes.t("verdict_orbite") % [Textes.nombre(bas), Textes.nombre(haut)]
		1: return Textes.t("verdict_surface") % Textes.duree(_prevue["duree_s"])
		2: return Textes.t("verdict_horizon") % Textes.duree(_prevue["duree_s"])
		3: return Textes.t("verdict_fuite")
	return ""


## Bandeau du haut et commandes du bas, selon le mode de pilotage.
func _afficher_pilote(m: Dictionary) -> void:
	var assiste := _pilote_assiste()
	var montrer: bool = _visite < 0 and not _args.has("nu")
	_barre.visible = assiste and montrer
	_aide.visible = not assiste and montrer
	if _visite >= 0 or not _voyage.is_empty():
		_etat_pilote.text = ""
		return
	var ur: float = m["ur"]
	var seuil := 1.0e-3 * minf(1.0, sqrt(2.0 / maxf(m["r"], 2.0)) * 10.0)
	_tendance = 0 if absf(ur) < seuil else (1 if ur > 0.0 else -1)
	var mouvement: String = Textes.t("pilote_immobile" if _tenue else ["pilote_approche", "pilote_stable", "pilote_eloigne"][_tendance + 1])
	if assiste:
		var moteur := "pilote_moteur_coupe"
		if _tenue: moteur = "pilote_moteur_tenue"
		elif _manette.x > 0.0: moteur = "pilote_moteur_accelere"
		elif _manette.x < 0.0: moteur = "pilote_moteur_freine"
		elif _manette.y > 0.0: moteur = "pilote_moteur_vers"
		elif _manette.y < 0.0: moteur = "pilote_moteur_oppose"
		_etat_pilote.text = "%s · %s" % [mouvement, Textes.t(moteur)]
	else:
		_etat_pilote.text = "%s — %s\n%s" % [Textes.t("pilote_libre"), Textes.t("vue_arriere" if _arriere else "vue_avant"), mouvement]
		_aide.text = Textes.t("aide")
	_etat_pilote.text += "\n" + (_avis if _avis != "" else _verdict())
	# Le bandeau tient entre les panneaux : il va à la ligne plutôt que de les recouvrir.
	var gauche: float = _panneau_eq.get_parent().size.x * _panneau_eq.get_parent().scale.x + 26.0
	var droite: float = (_panneau_droit.size.x + 26.0) if _panneau_droit.visible else 26.0
	var marge := maxf(gauche, droite)
	_reperes.demi_libre = get_viewport().get_visible_rect().size.x * 0.5 - marge
	if _etat_pilote.size.x > 0.0 and get_viewport().get_visible_rect().size.x - 2.0 * marge > 260.0:
		_etat_pilote.offset_left = marge
		_etat_pilote.offset_right = -marge


## Visite guidée : passe à l'étape suivante (change d'astre s'il le faut, applique l'action, affiche la légende).
func _visite_suivante() -> void:
	_visite = mini(_visite + 1, VISITE.size() - 1)
	var etape: Array = VISITE[_visite]
	_visite_chrono = etape[0]
	if etape[2] != "":
		_args["astre"] = etape[2]
		_args["r0"] = etape[3]
		_args["depart"] = etape[5]
		# Immobile : le temps est figé, sinon le vaisseau, moteurs coupés, tomberait.
		if etape[5] == "immobile":
			_args["fige"] = ""
		else:
			_args.erase("fige")
		_args.erase("rotation")
		_disque_froid = false
		_sans_disque = false
		_expo_main = 0.0
		_sort = 0
		_demarrer()
	match etape[4]:
		"froid": _disque_froid = true
		"sans_disque":
			_sans_disque = true
			_materiau.set_shader_parameter("disque", false)
	_expo_saut = true
	_legende.text = Textes.t(etape[1]) + "\n" + Textes.t("visite_touches") % [_visite + 1, VISITE.size()]
	# Lisible aussi en 4K et à travers un bureau à distance : la taille suit la hauteur de la fenêtre.
	var h := float(get_window().size.y) / _interface
	_legende.add_theme_font_size_override("font_size", int(maxf(24.0, h / 34.0)))
	_legende.offset_top = -0.3 * h
	_legende.visible = true


func _unhandled_key_input(evenement: InputEvent) -> void:
	var e := evenement as InputEventKey
	if e == null or not e.pressed or e.echo:
		return
	if _visite >= 0:
		# En visite : seulement « suivant » et « quitter ».
		match e.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_SPACE, KEY_ENTER, KEY_RIGHT: _visite_suivante()
		return
	match e.keycode:
		KEY_ESCAPE: get_tree().quit()
		KEY_PAGEUP: _regler_poussee(10.0)
		KEY_PAGEDOWN: _regler_poussee(0.1)
		KEY_PERIOD: _regler_temps(sqrt(10.0))
		KEY_COMMA: _regler_temps(1.0 / sqrt(10.0))
		KEY_B: _mettre_en_orbite()
		KEY_S: _basculer_sur_place()
		KEY_L: _basculer_ecole()
		KEY_F1: _basculer_aide()
		KEY_ENTER, KEY_KP_ENTER:
			if _en_ecole: _choisir_lecon(_ecole.numero + 1)
		KEY_BACKSPACE:
			if _en_ecole: _choisir_lecon(_ecole.numero - 1)
		KEY_V:
			_arriere = not _arriere
		KEY_F:
			if _voyage.is_empty():
				_assiste = not _assiste
				_tenue = false
				_arriere = false
		KEY_C: _sim.viser_centre()
		KEY_K: _cockpit.visible = not _cockpit.visible
		KEY_T: _disque_froid = not _disque_froid
		KEY_D:
			if _par["disque"]:
				_sans_disque = not _sans_disque
				_materiau.set_shader_parameter("disque", not _sans_disque)
		KEY_O: _expo_main += 0.5
		KEY_P: _expo_main -= 0.5
		KEY_M:
			_voie_lactee = not _voie_lactee
			_materiau.set_shader_parameter("ciel_diffus", _voie_lactee)
		KEY_H:
			# Trois états : l'essentiel, tout, masqué.
			_infos = (_infos + 1) % 3
			_texte.get_parent().visible = _infos < 2
			_chrono_texte = 0.0
		KEY_G:
			_affichage = (_affichage + 1) % 3
			_poser_affichage()
		KEY_Q:
			_panneau_eq.visible = not _panneau_eq.visible
			_chrono_texte = 0.0
		KEY_F2: _regler_interface(_interface - 0.1)
		KEY_F3: _regler_interface(_interface + 0.1)
		KEY_N: _niveau = (_niveau + 1) % 3
		KEY_R: _demarrer()


func _process(delta: float) -> void:
	_images += 1
	if _args.has("frappe") and _images % 5 == 0:
		var frappes: PackedStringArray = _args["frappe"].split(",", false)
		var n := int(_images / 5.0) - 1
		if n < frappes.size():
			var e := InputEventKey.new()
			e.keycode = OS.find_keycode_from_string(frappes[n])
			e.pressed = true
			Input.parse_input_event(e)
	_duree_image = lerpf(_duree_image, delta, 0.1)
	if _visite >= 0:
		_visite_chrono -= delta
		if _visite_chrono <= 0.0:
			_visite_suivante()
	# Orientation : le vaisseau tourne à 40°/s, quelle que soit l'échelle de temps.
	var vitesse_rot := deg_to_rad(40.0) * delta
	var tangage := Input.get_axis("ui_down", "ui_up")
	var lacet := Input.get_axis("ui_left", "ui_right")
	var roulis := float(Input.is_key_pressed(KEY_E)) - float(Input.is_key_pressed(KEY_A))
	_poussee_active = Vector3.ZERO
	_manette = Vector2.ZERO
	match _args.get("poussee", ""):
		"accelerer": lacet = 1.0
		"freiner": lacet = -1.0
	if _pilote_assiste():
		# Pilotage assisté : l'astre reste devant. ← → poussent le long du mouvement (freiner, accélérer), ↑ ↓ vers
		# l'astre ou à l'opposé. Vaisseau immobile, « le long du mouvement » est sa droite.
		lacet += float(_tenus["b_accelerer"].is_pressed()) - float(_tenus["b_freiner"].is_pressed())
		tangage += float(_tenus["b_vers"].is_pressed()) - float(_tenus["b_oppose"].is_pressed())
		_manette = Vector2(clampf(lacet, -1.0, 1.0), clampf(tangage, -1.0, 1.0))
		var sens: Vector3 = _sim.sens()
		if sens == Vector3.ZERO:
			sens = Vector3.RIGHT
		_poussee_active = _manette.x * sens + _manette.y * Vector3(0, 0, 1)
	else:
		if tangage != 0.0: _sim.tourner(0, -tangage * vitesse_rot)
		if lacet != 0.0: _sim.tourner(1, lacet * vitesse_rot)
		if roulis != 0.0: _sim.tourner(2, roulis * vitesse_rot)
		if Input.is_key_pressed(KEY_SPACE): _poussee_active = Vector3(0, 0, 1)
		elif Input.is_key_pressed(KEY_X): _poussee_active = Vector3(0, 0, -1)
	if _poussee_active != Vector3.ZERO:
		_tenue = false      # une poussée reprend la main
	match _args.get("poussee", ""):      # essai sans clavier : --poussee=avant|frein|droite
		"avant": _poussee_active = Vector3(0, 0, 1)
		"frein": _poussee_active = Vector3(0, 0, -1)
		"droite": _poussee_active = Vector3(1, 0, 0)
	# Près de l'horizon et dessous, le temps de bord est ralenti pour que la chute se voie : de 1,5 fois l'horizon
	# jusqu'au centre, elle dure au moins vingt-cinq secondes réelles (durée de bord d'une chute libre partie de loin).
	_rythme_reel = _rythme
	if _par["genre"] == "trou_noir" and _voyage.is_empty() and _visite < 0 and _r_courant < 1.5 * _par["horizon"]:
		var chute: float = _par["temps_s"] * (2.0 / 3.0) * pow(1.5 * _par["horizon"], 1.5) / sqrt(2.0)
		_rythme_reel = minf(_rythme, chute / 25.0)
	var duree := minf(delta, 0.1) * _rythme_reel
	if not _voyage.is_empty():
		# Pilote automatique : pousser jusqu'à la moitié du temps de bord, se retourner, freiner.
		# Les pas sont coupés exactement à mi-parcours et à l'arrivée : la distance tombe juste.
		var tau: float = _sim.mesures(_masse_kg)["tau_s"]
		var moitie: float = _voyage["duree_bord"] / 2.0
		if tau < moitie:
			_poussee_active = Vector3(0, 0, 1)
			duree = minf(duree, moitie - tau)
		else:
			_poussee_active = Vector3(0, 0, -1)
			duree = minf(duree, _voyage["duree_bord"] - tau)
		if duree <= _voyage["duree_bord"] * 1.0e-12:
			_arriver()
			return
	if _sort == 0 and not _args.has("fige"):
		if _tenue:
			if _sim.sur_place(duree) != 0:
				_tenue = false
				_signaler("avis_sur_place_impossible")
		else:
			_sort = _sim.avancer(duree, _poussee_g * G0, _poussee_active)
		if _sort != 0:
			_prevue = {}
			_fin.text = Textes.t("fin_surface" if _sort == 1 else "fin_singularite") + "\n" + Textes.t("recommencer")
			_fin.visible = true

	if _visite >= 0 or _pilote_assiste():
		_sim.viser_centre()      # le vaisseau garde l'astre devant lui
	_orienter_regard()
	_cockpit.arriere = _arriere
	# Flammes : seules comptent les composantes franches de la poussée.
	var flamme := _poussee_active if _sort == 0 else Vector3.ZERO
	if _tenue:
		flamme = Vector3(0, 0, -1)
	_cockpit.poussee = Vector3(flamme.x if absf(flamme.x) > 0.35 else 0.0, 0.0, flamme.z if absf(flamme.z) > 0.35 else 0.0)
	_cockpit.etiquette = Textes.t("cockpit_arriere" if _arriere else "cockpit_avant")
	var m: Dictionary = _sim.mesures(_masse_kg)
	_envoyer_camera(m)
	var cam: PackedFloat32Array = _sim.camera()
	_schemas.maj(m, _par, Vector3(cam[0], cam[1], cam[2]))
	_schemas2.maj(m, _par, Vector3(cam[0], cam[1], cam[2]))
	_r_courant = m["r"]
	_prevoir(delta, m["r"])
	var sens_vu := Vector3.ZERO
	if _pilote_assiste() and _sort == 0:
		sens_vu = _regard.transposed() * _sim.sens()
		if _arriere:
			sens_vu = Vector3(-sens_vu.x, sens_vu.y, -sens_vu.z)
	_reperes.montrer(sens_vu)
	if _en_ecole and _sort == 0:
		_ecole.suivre(Vector3(cam[0], cam[1], cam[2]), delta, _tenue)
	if _avis_reste > 0.0:
		_avis_reste -= delta
		if _avis_reste <= 0.0:
			_avis = ""
	_chrono_texte -= delta
	if _chrono_texte <= 0.0:
		_chrono_texte = 0.1
		if _panneau_eq.visible and _voyage.is_empty():
			_equations.maj(_sim.equations(_poussee_g * G0, _poussee_active))
		_afficher_pilote(m)
		_afficher(m)
		_afficher_cours(m)
	_reguler()
	if _args.has("capture") and _images == int(_args.get("images", "6")):
		_afficher(m)
		_afficher_cours(m)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_args["capture"])
		if _args.has("instruments"):
			var f := FileAccess.open(_args["instruments"], FileAccess.WRITE)
			var rendu := {"carte": RenderingServer.get_video_adapter_name(), "fenetre": [get_viewport().size.x, get_viewport().size.y],
				"echelle": _echelle, "interface": _interface, "ppp": DisplayServer.screen_get_dpi(get_window().current_screen), "ecran": [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y], "echelle_ecran": DisplayServer.screen_get_scale(), "images_par_seconde": Engine.get_frames_per_second(), "duree_image_ms": _duree_image * 1000.0}
			f.store_string(JSON.stringify({"mesures": m, "parametres": _par, "rendu": rendu, "texte": _texte.get_parsed_text()}, "  "))
		get_tree().quit()


func _envoyer_camera(m: Dictionary) -> void:
	var c: PackedFloat32Array = _sim.camera()
	if c.size() < 19:
		return
	_materiau.set_shader_parameter("cam_pos", Vector3(c[0], c[1], c[2]))
	_materiau.set_shader_parameter("cov_u", Vector4(c[3], c[4], c[5], c[6]))
	# Les trois axes de la vue, combinaisons des axes de bord (droite, haut, avant).
	var bord := [Vector4(c[7], c[8], c[9], c[10]), Vector4(c[11], c[12], c[13], c[14]), Vector4(c[15], c[16], c[17], c[18])]
	var noms := ["cov_droite", "cov_haut", "cov_avant"]
	for i in 3:
		var axe: Vector3 = _regard[i]
		_materiau.set_shader_parameter(noms[i], axe.x * bord[0] + axe.y * bord[1] + axe.z * bord[2])
	_materiau.set_shader_parameter("vue_arriere", _arriere)
	var o: PackedFloat32Array = _sim.croisiere_optique()
	_materiau.set_shader_parameter("croisiere", o.size() == 15)
	if o.size() == 15:
		var noms_cr := ["cr_vitesse", "cr_droite", "cr_haut", "cr_avant"]
		for i in 4:
			_materiau.set_shader_parameter(noms_cr[i], Vector3(o[3 * i], o[3 * i + 1], o[3 * i + 2]))
		_materiau.set_shader_parameter("cr_inv_gamma", o[12])
		_materiau.set_shader_parameter("cr_un_moins_beta", o[13])
		_materiau.set_shader_parameter("cr_beta", o[14])
	_materiau.set_shader_parameter("phase_disque", m["tau_s"] / _par["temps_s"])
	var t_disque: float = 9000.0 if _disque_froid else _par["disque_temperature"]
	_materiau.set_shader_parameter("disque_facteur", t_disque / maxf(_par["disque_temperature"], 1.0))
	# Corps lumineux en vue (disque, surface) : le plus chaud fixe l'exposition.
	var t_expo := 0.0
	# Un corps ne règle l'exposition que s'il occupe une part visible du champ (plus d'un demi-degré environ) :
	# en voyage, l'étoile de départ n'est bientôt plus qu'un point parmi les autres.
	var r_ici: float = m["r"]
	if _par["disque"] and not _sans_disque and r_ici < 100.0 * _par["disque_externe"]:
		t_expo = t_disque * (0.5 if _disque_froid else 1.0)
	if _par["genre"] != "trou_noir" and r_ici < 100.0 * _par["surface"]:
		t_expo = maxf(t_expo, _par["temperature_surface"])
	var d_avant: float = m["doppler_avant"]
	# Filtre du ciel : à grande vitesse les étoiles de l'avant deviennent aveuglantes ; on assombrit
	# en proportion (puissance 0,75) du gain de luminance d'une étoile de 5 000 K droit devant.
	_filtre_ciel = 1.0
	if not is_nan(d_avant) and d_avant > 1.0:
		_filtre_ciel = pow(10.0, 0.75 * (_log_luminance(5000.0 * d_avant) - _log_luminance(5000.0)))
	# Lumières diffuses (fond cosmologique, poussières, radio), en candelas par mètre carré : le filtre
	# monte pour que la plus brillante en vue reste lisible. Convention : la valeur 1 de l'image de la Voie
	# lactée vaut 2,5·10⁻³ cd/m² (ses régions les plus brillantes, environ 19 mag/arcsec²).
	_diffus = _sim.ciel_diffus(d_avant if not is_nan(d_avant) else 1.0, _cap.x, _cap.y)
	var log_ref := log(2.5e-3) / log(10.0)
	# L'œil s'adapte à la lumière qu'il reçoit : le filtre suit l'éclairement, de sorte que le voile
	# d'éblouissement à 2° de la tache (2,5 E cd/m²) soit rendu au quart de l'échelle. La tache elle-même sature.
	var lux: float = _diffus["lux_fond"] + _diffus["lux_poussiere"] + _diffus["lux_radio"]
	_filtre_ciel = maxf(_filtre_ciel, 10.0 * lux / 2.5e-3)
	var v: Vector3 = _diffus["voile"]
	# UNE seule exposition pour toute l'image, comme un appareil photo : `_log_cd` est le log₁₀ de la luminance
	# (cd/m²) rendue à 1. Elle se règle sur ce qu'il y a de plus brillant, ciel ou corps lumineux, puis la main
	# de l'utilisateur la décale (touches O et P). Exposé pour un disque, l'appareil ne voit plus les étoiles.
	var cible := log_ref + log(_filtre_ciel / EXPO_CIEL) / log(10.0)
	if t_expo > 0.0:
		cible = maxf(cible, _log_luminance(maxf(t_expo, 3000.0)) + LOG_CD_TABLE - 0.5)
	cible -= _expo_main
	_log_cd = lerpf(_log_cd, cible, 1.0 if _images < 3 or _expo_saut else 0.08)
	_expo_saut = false
	var gain := pow(10.0, -_log_cd)
	_materiau.set_shader_parameter("log_expo", _log_cd - LOG_CD_TABLE)
	_materiau.set_shader_parameter("voile", v * (10.0 * lux * gain))
	_materiau.set_shader_parameter("log_ref_diffus", _log_cd - LOG_CD_TABLE)
	_materiau.set_shader_parameter("expo_ciel", 2.5e-3 * gain)
	# Étoile de magnitude V : éclairement 2,54·10⁻⁶ × 10^(−0,4 V) lux hors atmosphère, réparti sur une tache
	# gaussienne de π × 1,6 pixels ; divisé par l'angle solide du pixel, c'est une luminance.
	var angle_px: float = 2.0 * 0.7 / float(_vue.size.y)
	_materiau.set_shader_parameter("expo_etoiles", 2.54e-6 / (PI * 1.6 * angle_px * angle_px) * gain)


## Luminance visible d'un corps noir, lue dans la table du cœur.
func _log_luminance(t: float) -> float:
	var lt := log(maxf(t, 1.0)) / log(10.0)
	var x := clampf((lt - 2.0) / 6.0, 0.0, 1.0) * (_table_n - 1)
	var i := mini(int(x), _table_n - 2)
	return lerpf(_table[4 * i + 3], _table[4 * i + 7], x - i) + maxf(lt - 8.0, 0.0)


## Échelle de rendu : on vise 45 images par seconde en jouant sur la définition de l'image.
func _reguler() -> void:
	if _echelle_fixe or _images % 20 != 0 or _images < 40:
		return
	var cible := 1.0 / 45.0
	if _duree_image > cible * 1.15 and _echelle > 0.3:
		_echelle = maxf(_echelle * 0.88, 0.3)
		_redimensionner()
	elif _duree_image < cible * 0.75 and _echelle < 1.0:
		_echelle = minf(_echelle * 1.08, 1.0)
		_redimensionner()


func _titre(cle: String) -> String:
	return "[font_size=6] [/font_size]\n[color=#8ab4ff][b]%s[/b][/color]\n" % Textes.t(cle).to_upper()


func _ligne(cle: String, valeur: String) -> String:
	return "[color=#99a3b5]%s[/color]  [b]%s[/b]\n" % [Textes.t(cle), valeur]


## Panneau d'instruments réduit à ce qui sert en leçon.
func _afficher_poste(m: Dictionary) -> void:
	var s := Textes.t("poste_trajet") % [Textes.nombre(m["r"]), Textes.longueur(m["r_m"])] + "\n"
	if m["sous_horizon"]:
		s += Textes.t("poste_horloges_horizon") % Textes.duree(m["tau_s"]) + "\n"
	else:
		s += Textes.t("poste_horloges") % [Textes.duree(m["tau_s"]), Textes.duree(m["t_loin_s"]), Textes.nombre(1.0 / m["taux"])] + "\n"
	s += Textes.t("poste_energie") % [Textes.fin(m["energie"]), Textes.nombre(tanh(m["rapidite_depensee"]))] + "\n"
	s += Textes.t("poste_poussee") % [Textes.nombre(_poussee_g), Textes.acceleration(m["poussee_surplace_ms2"])]
	_texte.text = s


func _afficher(m: Dictionary) -> void:
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _en_ecole and _infos == 0 else TextServer.AUTOWRAP_OFF
	_texte.custom_minimum_size.x = 440.0 if _en_ecole and _infos == 0 else 0.0
	if _en_ecole and _infos == 0:
		_afficher_poste(m)
	else:
		_afficher_instruments(m)
	_ranger_panneaux()


func _afficher_instruments(m: Dictionary) -> void:
	var L: float = _par["longueur_m"]
	var s := ""
	s += "[color=#8ab4ff][b]%s[/b][/color] — %s %s M☉" % [_par["nom_fr" if Textes.langue == 0 else "nom_en"], Textes.t("masse"), Textes.nombre(_par["masse_solaire"])]
	if _par["genre"] == "trou_noir":
		s += " · %s %s" % [Textes.t("rotation"), Textes.nombre(_par["rotation"])]
	s += "\n"
	s += _titre("position")
	s += "r = [b]%s GM/c²[/b] = %s\n" % [Textes.nombre(m["r"]), Textes.longueur(m["r_m"])]
	if _par["genre"] == "trou_noir":
		s += "%s : %s GM/c² = %s\n" % [Textes.t("horizon"), Textes.nombre(_par["horizon"]), Textes.longueur(_par["horizon"] * L)]
		if m["sous_horizon"]:
			s += "[color=#ff6b5e][b]%s[/b][/color]\n" % Textes.t("sous_horizon")
	else:
		s += "%s : %s GM/c² = %s\n" % [Textes.t("surface"), Textes.nombre(_par["surface"]), Textes.longueur(_par["surface"] * L)]
	if not _voyage.is_empty():
		var suf := "fr" if Textes.langue == 0 else "en"
		s += "[color=#ffd166][b]%s %s %s[/b][/color] — %s\n" % [Textes.t("voyage"), Textes.t("vers"), _voyage["nom_" + suf],
			Textes.t("phase_a" if m["tau_s"] < _voyage["duree_bord"] / 2.0 else "phase_f")]
		s += _ligne("reste", Textes.longueur(maxf(_voyage["distance_m"] - m["distance_m"], 0.0)))
		s += _ligne("gamma", Textes.nombre(m["energie"]))
		if m["energie"] > 1.5:
			s += _ligne("cone", "%s°" % Textes.nombre(rad_to_deg(asin(1.0 / m["energie"]))))
		s += _ligne("au_depart", Textes.duree(m["t_depart_s"]))
		if _voyage["expansion"]:
			s += "[color=#ff6b5e]%s[/color]\n" % Textes.t("expansion")
	s += _titre("horloges")
	s += _ligne("bord", Textes.duree(m["tau_s"]))
	if m["sous_horizon"]:
		s += _ligne("loin", Textes.t("jamais"))
	else:
		s += _ligne("loin", Textes.duree(m["t_loin_s"]) + "  (%s ×%s)" % [Textes.t("rythme"), Textes.nombre(1.0 / m["taux"])])
	if _infos == 1:
		s += _ligne("vue", Textes.duree(m["t_vu_s"]) + "  (%s ×%s)" % [Textes.t("rythme"), Textes.nombre(m["taux_vu"])])
	s += _titre("vitesses")
	s += _ligne("v_statique", Textes.vitesse(m["v_statique"], m.get("un_moins_v", -1.0)))
	if _infos == 1:
		if not is_nan(m["v_pluie"]):
			s += _ligne("v_pluie", Textes.vitesse(m["v_pluie"], m.get("un_moins_v", -1.0)))
		s += _ligne("v_lib", Textes.vitesse(m["v_liberation"]))
	s += _titre("forces")
	if _poussee_active == Vector3.ZERO:
		s += _ligne("poussee", "0 g — %s" % Textes.t("coupee"))
		s += _ligne("poussee_reglee", "%s g" % Textes.nombre(_poussee_g))
	else:
		s += _ligne("poussee", "%s g" % Textes.nombre(_poussee_g))
	s += _ligne("surplace", Textes.acceleration(m["poussee_surplace_ms2"]))
	var maree_g: float = m["maree_etirement_s2"] * 1.8 / G0
	var verdict := "m_ok"
	if maree_g > 1000.0: verdict = "m_spaghetti"
	elif maree_g > 10.0: verdict = "m_mortel"
	elif maree_g > 1.0: verdict = "m_dur"
	elif maree_g > 0.01: verdict = "m_sensible"
	s += _ligne("maree", "%s g — %s" % [Textes.nombre(maree_g), Textes.t(verdict)])
	if _infos == 1:
		s += "[font_size=6] [/font_size]\n[color=#8ab4ff][b]%s[/b][/color]\n" % (Textes.t("energies") % Textes.nombre(_masse_kg / 1000.0)).to_upper()
		s += _ligne("etat", "E/mc² = %s — %s" % [Textes.nombre(m["energie"]), Textes.t("lie" if m["energie"] < 1.0 - 1.0e-9 else "libre")])
		var suffixe := "fr" if Textes.langue == 0 else "en"
		if m["energie"] < 1.0 - 1.0e-9 and not m["sous_horizon"]:
			s += _ligne("evasion", "Δv ≥ %s\n      %s J ≈ %s" % [Textes.vitesse(tanh(m["rapidite_evasion"])), Textes.nombre(m["energie_evasion_j"]),
				Textes.t("fois") % [Textes.nombre(m["evasion_fois"]), m["evasion_repere_" + suffixe]]])
		if m["rapidite_depensee"] > 0.0:
			s += _ligne("depense", "%s J ≈ %s" % [Textes.nombre(m["energie_depensee_j"]),
				Textes.t("fois") % [Textes.nombre(m["depense_fois"]), m["depense_repere_" + suffixe]]])
			if m["rapport_masse"] > 1.01:
				s += _ligne("carburant", "%s × %s" % [Textes.nombre(m["rapport_masse"] - 1.0), Textes.t("masse_vaisseau")])
		s += _titre("lumiere")
		s += _ligne("avant", "ν × %s" % Textes.nombre(m["doppler_avant"]))
		s += _ligne("arriere", "ν × %s" % Textes.nombre(m["doppler_arriere"]))
		if not is_nan(m["doppler_avant"]):
			s += _ligne("fond", "%s K" % Textes.nombre(_par["fond_cosmologique_k"] * m["doppler_avant"]))
		if not _diffus.is_empty():
			var lux: float = _diffus["lux_fond"] + _diffus["lux_poussiere"] + _diffus["lux_radio"]
			if lux > 1.0e-3:
				s += _ligne("eclairement", "%s lux = %s × %s" % [Textes.nombre(lux), Textes.nombre(lux / _diffus["lux_soleil"]), Textes.t("plein_soleil")])
				s += "      [color=#8a93a3]%s %s · %s %s · %s %s lux[/color]\n" % [Textes.t("src_poussiere"), Textes.nombre(_diffus["lux_poussiere"]),
					Textes.t("src_fond"), Textes.nombre(_diffus["lux_fond"]), Textes.t("src_radio"), Textes.nombre(_diffus["lux_radio"])]
	s += "[color=#8a93a3]%s : %s %s · %s : %d×%d, %.0f/s" % [Textes.t("temps"), Textes.duree(_rythme_reel) + ("" if _rythme_reel == _rythme else " (%s)" % Textes.t("ralenti")), Textes.t("par_s"),
		Textes.t("image"), _vue.size.x, _vue.size.y, 1.0 / maxf(_duree_image, 1.0e-4)]
	if _filtre_ciel > 1.5:
		s += "\n%s ÷%s" % [Textes.t("filtre"), Textes.nombre(_filtre_ciel)]
	s += "\n%s" % (Textes.t("exposition") % Textes.nombre(pow(10.0, _log_cd)))
	if _par["disque"]:
		s += "\n%s" % Textes.t("disque_retire" if _sans_disque else ("disque_froid" if _disque_froid else "disque_reel"))
	if _arriere:
		s += " · [color=#ffd166]%s[/color]" % Textes.t("vue_arriere")
	s += "[/color]"
	if _infos == 0:
		s += "\n[color=#8a93a3]%s[/color]" % Textes.t("infos_plus")
	_texte.text = s


## Place des panneaux de gauche selon la hauteur disponible.
func _ranger_panneaux() -> void:
	# La vue de dessus se place sous le panneau s'il reste la place ; sinon elle s'efface.
	var haut_libre := float(get_window().size.y) / _interface - 80.0
	# Les équations prennent la place du panneau d'instruments et de la vue de dessus ; trop hautes pour la fenêtre,
	# elles sont réduites d'un bloc.
	var eq := _panneau_eq.visible and _voyage.is_empty()
	var montrer: bool = _visite < 0 and not _args.has("nu")
	_texte.get_parent().visible = _infos < 2 and not eq and montrer
	var ecole := _en_ecole and not eq
	_panneau_ecole.visible = ecole
	_panneau_s2.visible = not eq and not ecole and _affichage == 1 and _schemas.vue == 0 and _visite < 0 and not _args.has("nu") and (_infos == 2 or _texte.get_parent().size.y + 540.0 < haut_libre)
	if eq:
		var k := minf(1.0, haut_libre / maxf(_panneau_eq.size.y, 1.0))
		_panneau_eq.get_parent().scale = Vector2(k, k)
	elif ecole:
		# leçon et poste réduit d'un bloc si la fenêtre est basse
		var k := minf(1.0, (haut_libre + 20.0) / maxf(_panneau_ecole.size.y + _texte.get_parent().size.y + 12.0, 1.0))
		_panneau_eq.get_parent().scale = Vector2(k, k)
	else:
		_panneau_eq.get_parent().scale = Vector2.ONE


func _afficher_cours(m: Dictionary) -> void:
	var cle := Cours.phase(m, _par, not _voyage.is_empty())
	_lecon.text = "[color=#8ab4ff][b]%s — %s[/b][/color]  [color=#8a93a3]%s[/color]\n%s" % [Textes.t("cours"),
		Cours.titre(cle, Textes.langue), Textes.t("niveau") % (_niveau + 1), Cours.texte(cle, _niveau, Textes.langue)]
	if _voyage.is_empty() and _par["genre"] != "etoile" and float(m["r"]) < 100.0:
		_lecon.text += "\n[color=#b9c2d0]%s[/color]" % Textes.t("image_disque" if _par["disque"] else "image_sans_disque")


## Fin du voyage : bilan des deux horloges, puis mise en place près de l'astre d'arrivée s'il est au catalogue.
func _arriver() -> void:
	var m: Dictionary = _sim.mesures(_masse_kg)
	_fin.text = Textes.t("arrive") % [Textes.duree(m["tau_s"]), Textes.duree(m["t_depart_s"])]
	_fin.visible = true
	var cle: String = _voyage["cle"]
	_voyage = {}
	_args.erase("croisiere")
	if ARRIVEES.has(cle):
		_args["astre"] = ARRIVEES[cle]
		_args["depart"] = "immobile"
		_args["r0"] = "40"
		await get_tree().create_timer(6.0).timeout
		_demarrer()
	else:
		_poussee_active = Vector3.ZERO
		_rythme = 1.0


## Range les étoiles du catalogue dans les cases d'un cube (six faces côte à côte) : une étoile par
## case, la plus brillante. Chaque case porte (u, v sur la face, flux, température).
func _texture_etoiles() -> ImageTexture:
	var n := CASES_ETOILES
	var cases := PackedFloat32Array()
	cases.resize(6 * n * n * 4)
	var f := FileAccess.open("res://ciel/etoiles.bin", FileAccess.READ)
	if f != null:
		var donnees := f.get_buffer(f.get_length()).to_float32_array()
		for k in range(0, donnees.size() - 4, 5):
			var e := Vector3(donnees[k], donnees[k + 1], donnees[k + 2])
			var a := e.abs()
			var face: int
			var uv: Vector2
			if a.x >= a.y and a.x >= a.z:
				face = 0 if e.x > 0.0 else 1
				uv = Vector2(e.y, e.z) / a.x
			elif a.y >= a.z:
				face = 2 if e.y > 0.0 else 3
				uv = Vector2(e.x, e.z) / a.y
			else:
				face = 4 if e.z > 0.0 else 5
				uv = Vector2(e.x, e.y) / a.z
			uv = uv * 0.5 + Vector2(0.5, 0.5)
			var cx := clampi(int(uv.x * n), 0, n - 1)
			var cy := clampi(int(uv.y * n), 0, n - 1)
			var i := 4 * (cy * 6 * n + face * n + cx)
			if donnees[k + 3] > cases[i + 2]:
				cases[i] = uv.x
				cases[i + 1] = uv.y
				cases[i + 2] = donnees[k + 3]
				cases[i + 3] = donnees[k + 4]
	return ImageTexture.create_from_image(Image.create_from_data(6 * n, n, false, Image.FORMAT_RGBAF, cases.to_byte_array()))
