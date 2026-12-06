shader_type canvas_item;
render_mode blend_add;
// Flamme d'un moteur, pour le cockpit (instrument dessiné par-dessus l'image calculée : ce n'est pas de la physique).
// UV.y = 0 à la tuyère, 1 à la pointe ; UV.x en travers. Bruit fractal qui défile vers la pointe.

uniform float force : hint_range(0.0, 1.0) = 0.0;
uniform float graine = 0.0;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fractal(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		s += a * bruit(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return s;
}

void fragment() {
	float y = UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float t = TIME + graine;
	// la flamme s'allonge avec la force ; elle ondule de plus en plus vers la pointe
	float longueur = 0.25 + 0.75 * force;
	float s = y / longueur;
	float b1 = fractal(vec2(x * 2.2 + graine, s * 3.0 - t * 4.5));
	float b2 = fractal(vec2(x * 6.0 - graine, s * 8.0 - t * 8.0));
	float sc = clamp(s, 0.0, 1.0);
	// l'axe ondule vers la pointe ; le panache s'évase un peu à la sortie puis s'effile
	float axe = x + (b1 - 0.47) * 0.7 * sc * sc;
	float demi = (0.16 + 0.75 * smoothstep(0.0, 0.45, sc)) * pow(1.0 - sc, 0.75) * (0.7 + 0.6 * b1) + 0.02;
	float corps = 1.0 - smoothstep(demi * 0.15, demi, abs(axe));
	// langues de feu : le bord est déchiqueté par le bruit fin
	corps *= smoothstep(0.0, 0.5, corps + (b2 - 0.5) * 0.9 * sc);
	float long_ = 1.0 - smoothstep(0.45 + 0.4 * b2, 1.0, s);
	float i = corps * long_ * smoothstep(0.0, 0.04, y) * force;
	// cœur dense près de la tuyère
	i *= 0.42 + 0.5 * pow(1.0 - sc, 2.0) + 0.45 * b2;
	// le cœur clair reste étroit : il suit l'axe
	i *= 0.6 + 0.4 * (1.0 - smoothstep(0.0, demi * 0.6, abs(axe)));
	i = clamp(i, 0.0, 1.0);
	// cœur presque blanc, légèrement bleuté à la tuyère ; puis jaune, orange, rouge sombre au bord
	vec3 c = mix(vec3(0.9, 0.16, 0.02), vec3(1.0, 0.55, 0.1), smoothstep(0.05, 0.35, i));
	c = mix(c, vec3(1.0, 0.86, 0.45), smoothstep(0.35, 0.7, i));
	c = mix(c, vec3(0.85, 0.92, 1.0), smoothstep(0.72, 1.0, i) * (1.0 - 0.6 * sc));
	COLOR = vec4(c, clamp(i * 1.6, 0.0, 1.0));
}
