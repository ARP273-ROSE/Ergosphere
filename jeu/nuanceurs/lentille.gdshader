shader_type canvas_item;
// Lentille gravitationnelle forte, en lentille mince : chaque point de l'écran est une direction θ du ciel,
// que l'équation de la lentille β = θ − α(θ) relie au point β du plan de la source d'où vient la lumière.
// La brillance de surface est conservée le long du rayon : I(θ) = I_source(β). Angles en rayons d'Einstein.
//
// Lentille : ellipsoïde isotherme singulier (Kormann, Schneider et Bartelmann 1994), grand axe selon x,
// de rapport d'axes q, plus un cisaillement extérieur. Vérifié : div α = 2κ avec κ = √q / (2√(q²x² + y²)).

uniform float aspect = 1.7778;
uniform float champ = 2.4;            // demi-hauteur de l'écran, en rayons d'Einstein
uniform float q = 0.7;
uniform float cisaillement = 0.0;
uniform vec2 source = vec2(0.0);
uniform float lumiere_lentille = 1.0;
uniform float sans_lentille = 0.0;    // 1 : le ciel tel qu'il serait sans la galaxie (comparaison)

vec2 deviation(vec2 t) {
	float r = max(length(t), 1.0e-6);
	vec2 a;
	if (q > 0.995) {
		a = t / r;
	} else {
		float qp = sqrt(1.0 - q * q);
		float psi = max(sqrt(q * q * t.x * t.x + t.y * t.y), 1.0e-6);
		float s = clamp(qp * t.y / psi, -0.999999, 0.999999);
		a = sqrt(q) / qp * vec2(atan(qp * t.x / psi), 0.5 * log((1.0 + s) / (1.0 - s)));
	}
	return a + cisaillement * vec2(t.x, -t.y);
}

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Ce qu'il y a dans le plan de la source : le quasar, sa galaxie hôte, et un champ de galaxies lointaines.
vec3 plan_source(vec2 b) {
	vec2 d = b - source;
	float r = length(d);
	// Quasar : source presque ponctuelle, très brillante, blanc bleuté.
	vec3 c = vec3(0.75, 0.85, 1.0) * 40.0 * exp(-r * r / (2.0 * 0.008 * 0.008));
	// Galaxie hôte : disque exponentiel à deux bras.
	float angle = atan(d.y, d.x);
	float bras = 0.55 + 0.45 * cos(2.0 * angle - 9.0 * sqrt(r));
	c += vec3(1.0, 0.82, 0.6) * 0.5 * exp(-r / 0.05) + vec3(0.55, 0.7, 1.0) * 0.22 * bras * exp(-r / 0.16);
	// Champ lointain : une galaxie au plus par case.
	const float PAS = 0.55;
	vec2 cellule = floor(b / PAS);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 k = cellule + vec2(float(i), float(j));
			if (hasard(k + 7.3) < 0.45) {
				continue;
			}
			vec2 centre = (k + vec2(hasard(k), hasard(k + 3.1))) * PAS;
			float taille = 0.012 + 0.03 * hasard(k + 5.7);
			float pa = 6.2832 * hasard(k + 1.9);
			float aplat = 0.35 + 0.65 * hasard(k + 8.8);
			vec2 e = b - centre;
			e = vec2(cos(pa) * e.x + sin(pa) * e.y, (-sin(pa) * e.x + cos(pa) * e.y) / aplat);
			float teinte = hasard(k + 2.2);
			c += mix(vec3(1.0, 0.7, 0.45), vec3(0.6, 0.75, 1.0), teinte) * 1.4 * exp(-length(e) / taille);
		}
	}
	return c;
}

void fragment() {
	vec2 t = (UV - 0.5) * 2.0 * champ * vec2(aspect, -1.0);
	vec2 b = sans_lentille > 0.5 ? t : t - deviation(t);
	vec3 c = plan_source(b);
	if (sans_lentille < 0.5) {
		// Tout près du centre, un modèle singulier étale le fond en fines traînées ; une vraie galaxie a un
		// cœur, qui éteint presque entièrement cette image centrale : on ne la montre pas.
		c *= smoothstep(0.0, 0.15, length(t));
	}
	if (sans_lentille < 0.5) {
		// Lumière propre de la galaxie-lentille (elliptique, profil de de Vaucouleurs), au premier plan.
		float re = sqrt(q * t.x * t.x + t.y * t.y / q);
		c += lumiere_lentille * vec3(1.0, 0.8, 0.55) * 0.9 * exp(-7.67 * (pow(re / 1.6 + 1.0e-4, 0.25) - 0.55));
	}
	// Quelques étoiles de notre Galaxie, au premier plan : elles ne sont pas déviées.
	vec2 g = floor(t * 9.0);
	vec2 pe = (g + vec2(hasard(g + 11.0), hasard(g + 13.0))) / 9.0;
	c += vec3(1.0) * step(0.93, hasard(g + 17.0)) * 6.0 * hasard(g + 19.0) * exp(-dot(t - pe, t - pe) / (2.0 * 0.004 * 0.004));
	COLOR = vec4(pow(vec3(1.0) - exp(-c), vec3(1.0 / 2.2)), 1.0);
}
