class_name Cours
## Le cours qui accompagne le vol : une leçon courte par phase, sur trois niveaux
## (1 : idée, 2 : formules de base, 3 : formulation covariante). Français puis anglais.

const TITRES := {
	"loin": ["Chute libre, loin de l'astre", "Free fall, far from the body"],
	"immobile": ["Immobile dans l'espace", "At rest in space"],
	"vitesse": ["Grande vitesse", "High speed"],
	"proche": ["Près de l'astre", "Close to the body"],
	"instable": ["Sous la dernière orbite stable", "Inside the last stable orbit"],
	"ergosphere": ["Dans l'ergosphère", "Inside the ergosphere"],
	"horizon": ["Sous l'horizon", "Below the horizon"],
	"croisiere": ["Voyage à accélération constante", "Constant-acceleration trip"],
	"lueurs": ["Les lumières invisibles du ciel", "The invisible lights of the sky"],
	"lentille": ["Lentille gravitationnelle", "Gravitational lens"],
}

const LECONS := {
	"loin": [[
		"Loin de l'astre, l'espace-temps est presque plat. Moteurs coupés, vous êtes en chute libre : vous ne sentez rien, et votre trajectoire est la « ligne droite » de l'espace-temps, une géodésique.",
		"Votre horloge mesure le temps propre τ, la longueur de votre ligne d'univers : dτ² = −ds²/c². Entre deux événements, la chute libre est le chemin de temps propre MAXIMAL.",
		"Géodésiques : d²x^μ/dτ² + Γ^μ_αβ u^α u^β = 0, avec g_μν u^μ u^ν = −c². La poussée ajoute une quadri-accélération a^μ orthogonale à u^μ.",
	], [
		"Far from the body, spacetime is almost flat. Engines off, you are in free fall: you feel nothing, and your path is the \"straight line\" of spacetime, a geodesic.",
		"Your clock measures proper time τ, the length of your worldline: dτ² = −ds²/c². Between two events, free fall is the path of MAXIMAL proper time.",
		"Geodesics: d²x^μ/dτ² + Γ^μ_αβ u^α u^β = 0, with g_μν u^μ u^ν = −c². Thrust adds a four-acceleration a^μ orthogonal to u^μ.",
	]],
	"immobile": [[
		"Immobile dans l'espace, vous avancez quand même : dans le temps. Votre « vitesse dans l'espace-temps » vaut toujours c ; ici elle est tout entière dirigée vers le futur (voir le cadran). Mais près d'un astre, rester immobile exige de pousser sans cesse.",
		"La quadrivitesse a toujours la norme c. Pour un observateur local : (dτ/dt)² + (v/c)² = 1. Plus on va vite dans l'espace, moins on avance dans son temps propre par seconde de l'observateur.",
		"u^μ = dx^μ/dτ, g_μν u^μ u^ν = −c². Observateur statique : u = (1/√(−g_tt), 0, 0, 0) ; son accélération propre GM/(r²√(1 − 2GM/rc²)) devient infinie à l'horizon.",
	], [
		"At rest in space, you still move: through time. Your \"speed through spacetime\" is always c; here it points entirely toward the future (see the dial). But near a body, staying at rest requires constant thrust.",
		"The four-velocity always has norm c. For a local observer: (dτ/dt)² + (v/c)² = 1. The faster you go through space, the less proper time you gain per second of the observer.",
		"u^μ = dx^μ/dτ, g_μν u^μ u^ν = −c². Static observer: u = (1/√(−g_tt), 0, 0, 0); its proper acceleration GM/(r²√(1 − 2GM/rc²)) diverges at the horizon.",
	]],
	"vitesse": [[
		"À grande vitesse, le ciel se resserre vers l'avant (aberration) et bleuit (effet Doppler) ; derrière, il rougit et s'éteint. Comparée à celles restées au repos, votre horloge compte moins de secondes.",
		"γ = 1/√(1 − v²/c²). Doppler droit devant : ν' = ν γ(1 + v/c). Aberration : cos θ' = (cos θ + β)/(1 + β cos θ).",
		"L'intervalle ds² = −c²dt² + dx² est le même pour tous. Genre temps (ds² < 0) : l'intérieur du cône de lumière, où vit votre ligne d'univers. Genre lumière (ds² = 0) : le bord du cône. Genre espace (ds² > 0) : l'extérieur, qu'aucun signal ne peut relier.",
	], [
		"At high speed the sky crowds ahead (aberration) and turns blue (Doppler effect); behind, it reddens and fades. Compared with those left at rest, your clock counts fewer seconds.",
		"γ = 1/√(1 − v²/c²). Doppler straight ahead: ν' = ν γ(1 + v/c). Aberration: cos θ' = (cos θ + β)/(1 + β cos θ).",
		"The interval ds² = −c²dt² + dx² is the same for everyone. Timelike (ds² < 0): inside the light cone, where your worldline lives. Lightlike (ds² = 0): the edge of the cone. Spacelike (ds² > 0): outside, which no signal can connect.",
	]],
	"proche": [[
		"Le temps n'a pas de « vitesse » en soi : seul compte l'écart entre deux horloges que l'on compare. Ici, pendant que la vôtre avance d'une seconde, une horloge restée au loin avance de plus d'une seconde (voir les deux horloges). Sur le schéma, les cônes de lumière penchent vers l'astre : l'avenir de toute chose s'incline vers lui.",
		"Observateur immobile : dτ = dt √(1 − 2GM/rc²). Marée : étirement radial 2GM/r³ par mètre, compression transverse GM/r³.",
		"Kerr-Schild : g = η + f l⊗l, l de genre lumière et entrant. Sur le schéma les rayons entrants sont à 45° ; les sortants suivent dr/dt = Δ/(r² + 2Mr + a²), nul à l'horizon.",
	], [
		"Time has no “speed” of its own: only the gap between two clocks you compare means something. Here, while yours advances one second, a clock left far away advances more than one second (see the two clocks). On the diagram the light cones lean toward the body: the future of everything tilts toward it.",
		"Hovering observer: dτ = dt √(1 − 2GM/rc²). Tide: radial stretch 2GM/r³ per metre, transverse squeeze GM/r³.",
		"Kerr-Schild: g = η + f l⊗l, with l lightlike and ingoing. On the diagram ingoing rays are at 45°; outgoing ones follow dr/dt = Δ/(r² + 2Mr + a²), zero at the horizon.",
	]],
	"instable": [[
		"Vous êtes sous la dernière orbite stable : ici aucune orbite circulaire ne tient, la moindre perturbation fait plonger. Plus bas, seule la lumière peut encore tourner en rond, sur l'orbite de photons.",
		"Sans rotation : dernière orbite stable à 6 GM/c², orbite de photons à 3 GM/c², horizon à 2 GM/c². Avec rotation, les orbites qui tournent dans le sens du trou se rapprochent de l'horizon.",
		"Potentiel effectif V² = (1 − 2M/r)(1 + L²/r²) : son minimum disparaît pour L² < 12 M². Kerr : rayons de Bardeen, Press et Teukolsky (1972).",
	], [
		"You are inside the last stable orbit: no circular orbit holds here, the slightest disturbance makes you plunge. Lower down only light can still circle, on the photon orbit.",
		"Without spin: last stable orbit at 6 GM/c², photon orbit at 3 GM/c², horizon at 2 GM/c². With spin, orbits turning with the hole move closer to the horizon.",
		"Effective potential V² = (1 − 2M/r)(1 + L²/r²): its minimum vanishes for L² < 12 M². Kerr: radii of Bardeen, Press and Teukolsky (1972).",
	]],
	"ergosphere": [[
		"Vous êtes dans l'ergosphère : l'espace lui-même est entraîné par la rotation du trou noir. Rester immobile par rapport aux étoiles est impossible, quelle que soit la poussée ; mais on peut encore ressortir.",
		"La limite statique est la surface où g_tt = 0. Entre elle et l'horizon, tout tourne avec le trou. On peut y prélever de l'énergie de rotation (processus de Penrose).",
		"Le vecteur de Killing ∂_t y est de genre espace : l'énergie E = −p·∂_t peut être négative. Horizon en r₊ = M + √(M² − a²).",
	], [
		"You are inside the ergosphere: space itself is dragged by the spin of the black hole. Staying at rest relative to the stars is impossible whatever the thrust; but you can still get out.",
		"The static limit is the surface where g_tt = 0. Between it and the horizon everything turns with the hole. Rotational energy can be extracted there (Penrose process).",
		"The Killing vector ∂_t is spacelike there: the energy E = −p·∂_t can be negative. Horizon at r₊ = M + √(M² − a²).",
	]],
	"horizon": [[
		"Vous avez franchi l'horizon sans rien sentir de particulier. Mais regardez le schéma : votre cône de lumière est entièrement tourné vers le centre. Ressortir demanderait de dépasser la lumière. Le centre n'est plus un lieu devant vous : c'est votre futur.",
		"Sous l'horizon, r décroît aussi sûrement que le temps passe. Sans rotation, il reste au plus πGM/c³ de temps propre, obtenu en ne poussant PAS : toute poussée le raccourcit.",
		"En coordonnées de Schwarzschild, r devient de genre temps (g_rr < 0). La singularité r = 0 est une surface de genre espace : un instant, pas un endroit.",
	], [
		"You crossed the horizon without feeling anything special. But look at the diagram: your light cone points entirely toward the centre. Getting out would mean outrunning light. The centre is no longer a place ahead of you: it is your future.",
		"Below the horizon r decreases as surely as time passes. Without spin, at most πGM/c³ of proper time remains, obtained by NOT thrusting: any thrust shortens it.",
		"In Schwarzschild coordinates r becomes timelike (g_rr < 0). The singularity r = 0 is a spacelike surface: a moment, not a place.",
	]],
	"croisiere": [[
		"Voyage à accélération constante : à bord, un poids constant. Vue du départ, votre vitesse approche celle de la lumière sans l'atteindre ; à bord, il s'écoule bien moins de temps qu'au départ, ce qui met les galaxies à portée d'une vie… mais pas à portée d'énergie : regardez la dépense.",
		"Mouvement hyperbolique : γ = 1 + ad/c², τ = (c/a) acosh γ. À 1 g, c/a ≈ 0,97 an. Fusée à photons parfaite : m₀/m₁ = e^{aτ/c}.",
		"Ligne d'univers : x = (c²/a)(cosh(aτ/c) − 1), t = (c/a) sinh(aτ/c) : une hyperbole du diagramme de Minkowski, asymptote au cône de lumière. Derrière vous, à la distance c²/a, un horizon de Rindler.",
	], [
		"Constant-acceleration trip: on board, a constant weight. Seen from the start your speed approaches that of light without reaching it; far less time elapses on board than back home, which puts galaxies within a lifetime… but not within an energy budget: watch the cost.",
		"Hyperbolic motion: γ = 1 + ad/c², τ = (c/a) acosh γ. At 1 g, c/a ≈ 0.97 year. Perfect photon rocket: m₀/m₁ = e^{aτ/c}.",
		"Worldline: x = (c²/a)(cosh(aτ/c) − 1), t = (c/a) sinh(aτ/c): a hyperbola of the Minkowski diagram, asymptotic to the light cone. Behind you, at distance c²/a, a Rindler horizon.",
	]],
	"lueurs": [[
		"À cette vitesse les étoiles ont quitté le visible : leur lumière est devenue rayons X ou gamma. Ce qui brille devant vous était invisible au départ : d'abord la lueur infrarouge des poussières de la Galaxie, puis le fond cosmologique (le reste du Big Bang), enfin les ondes radio. Suivez l'éclairement en lux : il finit par dépasser le plein soleil.",
		"Décalage D = ν_reçue/ν_émise = 1/(γ(1 − β cos θ′)), jusqu'à e^η droit devant. Un corps noir de température T devient un corps noir à D·T : le fond à 2,7 K atteint 6 000 K pour D ≈ 2 200. Les poussières (20 K) s'allument dès D ≈ 100, la radio domine au-delà de D ≈ 10⁶.",
		"Invariant de Lorentz : I_ν/ν³. L'intensité reçue vaut D³ I(ν/D), et l'angle solide se contracte en D⁻². Éclairement d'une surface tournée vers l'avant : E = ∫ L(D) cos θ′ dΩ′ = (2π/γβ) ∫ L(D) cos θ′ dD/D². Voile d'éblouissement de l'œil : 10·E/θ² (E en lux, θ en degrés).",
	], [
		"At this speed the stars have left the visible: their light is now X-rays or gamma rays. What shines ahead was invisible at departure: first the infrared glow of the Galaxy's dust, then the cosmic background (the afterglow of the Big Bang), finally radio waves. Watch the illuminance in lux: it ends up exceeding full sunlight.",
		"Shift D = ν_received/ν_emitted = 1/(γ(1 − β cos θ′)), up to e^η straight ahead. A black body at temperature T becomes a black body at D·T: the 2.7 K background reaches 6,000 K for D ≈ 2,200. Dust (20 K) lights up from D ≈ 100, radio dominates beyond D ≈ 10⁶.",
		"Lorentz invariant: I_ν/ν³. Received intensity is D³ I(ν/D), and solid angle contracts as D⁻². Illuminance of a forward-facing surface: E = ∫ L(D) cos θ′ dΩ′ = (2π/γβ) ∫ L(D) cos θ′ dD/D². Veiling glare of the eye: 10·E/θ² (E in lux, θ in degrees).",
	]],
	"lentille": [[
		"Une masse courbe l'espace-temps, et la lumière qui passe à côté est déviée. Une galaxie placée devant un quasar agit comme une loupe déformante : alignement parfait, la lumière arrive de tous les côtés et dessine un anneau ; galaxie allongée, il reste quatre images en croix. Déplacez la source : les images glissent, fusionnent en arc, disparaissent par paires.",
		"Un rayon passant à la distance b d'une masse M est dévié de α = 4GM/(c²b), le double de la valeur newtonienne. Équation de la lentille : β = θ − α(θ), avec β la position vraie de la source et θ celle de l'image. Alignement parfait : anneau de rayon θ_E = √(4GM·D_ls / (c²·D_l·D_s)). La brillance de surface est conservée : une image plus étendue est donc plus lumineuse (amplification).",
		"Potentiel de lentille ψ : α = ∇ψ, ∇²ψ = 2κ, κ = Σ/Σ_cr, Σ_cr = c²D_s/(4πG·D_l·D_ls). Amplification μ = 1/det(∂β/∂θ) : infinie sur les courbes critiques, dont les images dans le plan source sont les caustiques. Franchir une caustique crée ou détruit deux images de parités opposées. Les retards entre images (principe de Fermat) mesurent H₀. Ici : ellipsoïde isotherme singulier, κ = √q/(2√(q²x² + y²)).",
	], [
		"A mass curves spacetime, and light passing nearby is bent. A galaxy in front of a quasar acts as a distorting magnifying glass: perfectly aligned, light arrives from all sides and draws a ring; with an elongated galaxy, four images remain, in a cross. Move the source: the images slide, merge into an arc, vanish in pairs.",
		"A ray passing at distance b from a mass M is bent by α = 4GM/(c²b), twice the Newtonian value. Lens equation: β = θ − α(θ), β being the true source position and θ the image position. Perfect alignment: a ring of radius θ_E = √(4GM·D_ls / (c²·D_l·D_s)). Surface brightness is conserved: a larger image is therefore brighter (magnification).",
		"Lens potential ψ: α = ∇ψ, ∇²ψ = 2κ, κ = Σ/Σ_cr, Σ_cr = c²D_s/(4πG·D_l·D_ls). Magnification μ = 1/det(∂β/∂θ): infinite on the critical curves, whose images in the source plane are the caustics. Crossing a caustic creates or destroys two images of opposite parity. Time delays between images (Fermat's principle) measure H₀. Here: singular isothermal ellipsoid, κ = √q/(2√(q²x² + y²)).",
	]],
}

## Phase de vol d'après les instruments.
static func phase(m: Dictionary, par: Dictionary, croisiere: bool) -> String:
	if croisiere:
		return "lueurs" if m["energie"] > 50.0 else "croisiere"
	if m["sous_horizon"]:
		return "horizon"
	var trou: bool = par["genre"] == "trou_noir"
	if is_nan(m["v_statique"]):
		return "ergosphere"
	if trou and m["r"] < par["isco"]:
		return "instable"
	if m["v_statique"] < 1.0e-3:
		return "immobile"
	if m["r"] > 50.0 and m["v_statique"] > 0.3:
		return "vitesse"
	if m["r"] <= 50.0:
		return "proche"
	return "loin"

static func titre(cle: String, langue: int) -> String:
	return TITRES[cle][langue]

static func texte(cle: String, niveau: int, langue: int) -> String:
	return Textes.insecables(LECONS[cle][langue][clampi(niveau, 0, 2)])
