class_name Formules
extends RefCounted
## Petite composition mathématique dans la police de LaTeX (Latin Modern Math) : lettres en italique mathématique,
## indices `_{…}`, exposants `^{…}` (superposés quand ils se suivent), fractions `\frac{…}{…}`, mots droits
## `\text{…}`, parenthèses étirées à la hauteur d'une fraction.
## Une boîte : largeur `l`, hauteur `h` au-dessus de la ligne de base, profondeur `p` en dessous, et ses tracés `t` :
## [x, y, texte, taille, police], [x1, y1, x2, y2] (barre de fraction) ou [x, haut, bas, largeur, sens, taille]
## (parenthèse, sens 1 : ouvrante, −1 : fermante).

var _maths: Font = load("res://polices/latinmodern-math.otf")
var _police: Font = load("res://polices/SourceSans3-Regular.otf")


## Un nombre composé (« 1,2×10^{−3} ») pour du texte courant : exposant en caractères supérieurs.
static func en_ligne(s: String) -> String:
	var i := s.find("^{")
	if i < 0:
		return s
	var j := s.find("}", i)
	var e := ""
	for c in s.substr(i + 2, j - i - 2):
		e += "⁻" if c == "−" else "⁰¹²³⁴⁵⁶⁷⁸⁹"[int(c)]
	return s.substr(0, i) + e + s.substr(j + 1)


## Indice de la parenthèse qui ferme celle de l'indice `i` ; −1 si elle n'est pas dans ce texte.
static func _fermante(texte: String, i: int) -> int:
	var niveau := 0
	for j in range(i, texte.length()):
		if texte[j] == "(":
			niveau += 1
		elif texte[j] == ")":
			niveau -= 1
			if niveau == 0:
				return j
	return -1



## Lettres latines et grecques en italique mathématique (plans Unicode mathématiques), comme le fait LaTeX.
static func _italique(texte: String) -> String:
	var r := ""
	for i in texte.length():
		var c := texte.unicode_at(i)
		if c == 0x68:
			c = 0x210E                       # h : constante de Planck, seule lettre hors du bloc
		elif c >= 0x61 and c <= 0x7A:
			c += 0x1D44E - 0x61
		elif c >= 0x41 and c <= 0x5A:
			c += 0x1D434 - 0x41
		elif c >= 0x3B1 and c <= 0x3C9:
			c += 0x1D6FC - 0x3B1
		elif c == 0x2202:
			c = 0x1D715
		r += String.chr(c)
	return r


## Groupe entre accolades commençant à `i` (sur l'accolade ouvrante) : [contenu, indice après la fermante].
static func _groupe(texte: String, i: int) -> Array:
	var niveau := 0
	var j := i
	while j < texte.length():
		if texte[j] == "{":
			niveau += 1
		elif texte[j] == "}":
			niveau -= 1
			if niveau == 0:
				break
		j += 1
	return [texte.substr(i + 1, j - i - 1), j + 1]


func _boite(texte: String, taille: float, maths: bool) -> Dictionary:
	var police := _maths if maths else _police
	var b := {"l": 0.0, "h": taille * 0.72, "p": taille * 0.22, "t": []}
	var i := 0
	var n := texte.length()
	var courant := ""
	var haut_dernier := 0.0      # hauteur du dernier groupe entre parenthèses étirées : l'exposant s'y accroche
	while i <= n:
		var c := texte[i] if i < n else ""
		var commande := ""
		if c == "\\" and texte.substr(i, 6) == "\\frac{":
			commande = "frac"
		elif c == "\\" and texte.substr(i, 6) == "\\text{":
			commande = "text"
		elif (c == "_" or c == "^") and i + 1 < n and texte[i + 1] == "{":
			commande = "indice"
		elif c == "(" and _fermante(texte, i) > 0 and texte.substr(i, _fermante(texte, i) - i).contains("\\frac"):
			commande = "parentheses"
		if i < n and commande == "":
			courant += c
			i += 1
			continue
		if courant != "":
			var s := _italique(courant) if maths else courant
			b["t"].append([b["l"], 0.0, s, taille, police])
			b["l"] += police.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(taille)).x
			courant = ""
			haut_dernier = 0.0
		if i >= n:
			break
		if commande == "text":
			var g := _groupe(texte, i + 5)
			b["t"].append([b["l"], 0.0, g[0], taille, _maths])
			b["l"] += _maths.get_string_size(g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(taille)).x
			i = g[1]
		elif commande == "parentheses":
			# comme \\left( … \\right) : des parenthèses à la hauteur de la fraction, centrées sur sa barre
			var j := _fermante(texte, i)
			var dedans := _boite(texte.substr(i + 1, j - i - 1), taille, maths)
			var axe := taille * 0.27
			var demi := maxf(dedans["h"] - axe, dedans["p"] + axe) + taille * 0.04
			var lp := taille * 0.3
			b["t"].append([b["l"] + taille * 0.06, -axe - demi, -axe + demi, lp, 1.0, taille])
			_poser(b, dedans, b["l"] + taille * 0.06 + lp, 0.0)
			b["l"] += taille * 0.16 + 2.0 * lp + dedans["l"]
			b["t"].append([b["l"] - taille * 0.1, -axe - demi, -axe + demi, lp, -1.0, taille])
			b["h"] = maxf(b["h"], axe + demi)
			b["p"] = maxf(b["p"], demi - axe)
			haut_dernier = axe + demi
			i = j + 1
		elif commande == "frac":
			var g1 := _groupe(texte, i + 5)
			var g2 := _groupe(texte, g1[1])
			var num := _boite(g1[0], taille * 0.86, maths)
			var den := _boite(g2[0], taille * 0.86, maths)
			var large := maxf(num["l"], den["l"]) + taille * 0.3
			var axe := taille * 0.27                      # hauteur de la barre au-dessus de la ligne de base
			var x0: float = b["l"] + taille * 0.08
			_poser(b, num, x0 + (large - num["l"]) * 0.5, -(axe + taille * 0.16 + num["p"]))
			_poser(b, den, x0 + (large - den["l"]) * 0.5, -(axe - taille * 0.14 - den["h"]))
			b["t"].append([x0, -axe, x0 + large, -axe])
			b["h"] = maxf(b["h"], axe + taille * 0.16 + num["p"] + num["h"])
			b["p"] = maxf(b["p"], -axe + taille * 0.14 + den["h"] + den["p"])
			b["l"] = x0 + large + taille * 0.08
			haut_dernier = 0.0
			i = g2[1]
		else:
			# indice, exposant, ou les deux à la suite : superposés à la même abscisse
			var large := 0.0
			var monte := maxf(taille * 0.4, haut_dernier - taille * 0.32)
			while i + 1 < n and (texte[i] == "_" or texte[i] == "^") and texte[i + 1] == "{":
				var bas := texte[i] == "_"
				var g := _groupe(texte, i + 1)
				var petit := _boite(g[0], taille * 0.7, maths)
				_poser(b, petit, b["l"] + (-taille * 0.05 if bas else taille * 0.02), taille * 0.2 if bas else -monte)
				large = maxf(large, petit["l"] - (taille * 0.07 if bas else 0.0))
				if bas:
					b["p"] = maxf(b["p"], taille * 0.2 + petit["p"])
				else:
					b["h"] = maxf(b["h"], monte + petit["h"])
				i = g[1]
			b["l"] += large + taille * 0.05
	return b


## Pose la boîte `e` dans `b`, décalée de (dx, dy).
static func _poser(b: Dictionary, e: Dictionary, dx: float, dy: float) -> void:
	for t in e["t"]:
		if t.size() == 5:
			b["t"].append([t[0] + dx, t[1] + dy, t[2], t[3], t[4]])
		elif t.size() == 6:
			b["t"].append([t[0] + dx, t[1] + dy, t[2] + dy, t[3], t[4], t[5]])
		else:
			b["t"].append([t[0] + dx, t[1] + dy, t[2] + dx, t[3] + dy])


func largeur(texte: String, taille := 19.0) -> float:
	return _boite(texte, taille, true)["l"]


## Écrit une formule sur `ou`, ligne de base en `pos` ; rend l'abscisse de fin.  `maths` faux : texte courant (notes),
## avec indices et exposants mais sans italique mathématique.
func ecrire(ou: CanvasItem, pos: Vector2, texte: String, couleur: Color, taille := 19.0, maths := true) -> float:
	var b := _boite(texte, taille, maths)
	for t in b["t"]:
		if t.size() == 5:
			ou.draw_string(t[4], pos + Vector2(t[0], t[1]), t[2], HORIZONTAL_ALIGNMENT_LEFT, -1, int(t[3]), couleur)
		elif t.size() == 6:
			_parenthese(ou, pos + Vector2(t[0], 0.0), t[1], t[2], t[3], t[4], t[5], couleur)
		else:
			ou.draw_line(pos + Vector2(t[0], t[1]), pos + Vector2(t[2], t[3]), couleur, maxf(1.0, taille * 0.055))
	return pos.x + b["l"]


## Parenthèse tracée : fine aux bouts, pleine au milieu, comme celles de la police ; jamais un caractère déformé.
func _parenthese(ou: CanvasItem, o: Vector2, haut: float, bas: float, large: float, sens: float, taille: float, couleur: Color) -> void:
	var dehors := PackedVector2Array()
	var dedans := PackedVector2Array()
	for k in 25:
		var s := -1.0 + k / 12.0
		var x := large * (0.12 + 0.72 * pow(absf(s), 2.2))
		var plein := taille * lerpf(0.03, 0.072, 1.0 - s * s)
		var y := lerpf(haut, bas, 0.5 + 0.5 * s)
		dehors.append(o + Vector2(sens * x, y))
		dedans.append(o + Vector2(sens * (x + plein), y))
	dedans.reverse()
	dehors.append_array(dedans)
	ou.draw_colored_polygon(dehors, couleur)
	dehors.append(dehors[0])
	ou.draw_polyline(dehors, couleur, 0.6, true)
