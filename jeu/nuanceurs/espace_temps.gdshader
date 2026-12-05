// Ergosphère — ce que voit le pilote : chaque pixel est un rayon lumineux remonté vers sa source
// à travers l'espace-temps de Kerr (coordonnées de Kerr-Schild, unités de GM/c²).
//
// Les équations de Hamilton ci-dessous sont, ligne pour ligne, celles de
// crates/ergosphere-coeur/src/rayon_lumiere.rs, contrôlées là-bas en double précision.
// Aberration, effet Doppler et décalage gravitationnel ne sont pas des effets ajoutés : ils
// découlent du repère du vaisseau (covecteurs fournis par le cœur) et de la conservation de p_t.
shader_type canvas_item;

uniform vec3 cam_pos;
uniform vec4 cov_u;
uniform vec4 cov_droite;
uniform vec4 cov_haut;
uniform vec4 cov_avant;
uniform float rot_a = 0.0;
uniform float horizon = 2.0;          // 0 pour un astre à surface
uniform float r_surface = 0.0;        // 0 pour un trou noir
uniform float t_surface = 0.0;
uniform bool disque = false;
uniform float disque_rin = 6.0;
uniform float disque_rout = 26.0;
uniform float disque_t = 1.0e7;
uniform float phase_disque = 0.0;
// Ciel diffus rangé en cube (six faces côte à côte, chacune avec sa marge) : pas de pôle, donc pas d'éventail.
uniform sampler2D ciel : filter_linear_mipmap;
uniform float ciel_face = 1280.0;
uniform float ciel_marge = 32.0;
uniform mat3 ciel_rot = mat3(1.0);
// Étoiles ponctuelles (catalogue) rangées dans les cases d'un cube : (u, v sur la face, flux, température).
uniform sampler2D etoiles : filter_nearest;
uniform int etoiles_n = 128;
uniform float expo_etoiles = 25.0;
uniform float angle_pixel = 0.001;    // angle sous-tendu par un pixel au centre de l'image
uniform sampler2D table : filter_nearest;
uniform int table_n = 256;
uniform float log_expo = 0.0;         // log10 de la luminance rendue à 1
uniform float expo_ciel = 2.5;
// Lumières diffuses en unités absolues : table (poussières, radio) par log₁₀ du décalage, carte de l'opacité
// des poussières, et luminance rendue à 1 (log₁₀, unité de la table), filtre compris.
uniform sampler2D table_diffus : filter_nearest;
uniform int diffus_n = 256;
uniform sampler2D poussiere : repeat_enable, filter_linear;
uniform float log_ref_diffus = -10.5;
// Voile d'éblouissement de l'œil (Stiles-Holladay, repris par la CIE) : une source qui éclaire l'œil de E lux
// ajoute, à θ degrés d'elle, une luminance de 10·E/θ². `voile` vaut 10·E déjà ramené à l'échelle de l'écran.
uniform vec3 voile = vec3(0.0);
uniform float tan_demi_champ = 0.7;
uniform float aspect = 1.7778;
uniform int pas_max = 220;
uniform float t_fond = 2.7255;
uniform bool vue_arriere = false;
// Croisière rectiligne loin de toute masse : aberration et Doppler en formules fermées, valables à tout γ
// (le chemin général soustrait des covecteurs de l'ordre de γ, ce qui n'a plus de sens en simple précision).
uniform bool croisiere = false;
uniform vec3 cr_vitesse = vec3(0.0, 0.0, 1.0);   // sens de la vitesse (unitaire)
uniform vec3 cr_droite = vec3(1.0, 0.0, 0.0);    // orientation du vaisseau, telle qu'à l'arrêt
uniform vec3 cr_haut = vec3(0.0, 1.0, 0.0);
uniform vec3 cr_avant = vec3(0.0, 0.0, 1.0);
uniform float cr_inv_gamma = 1.0;
uniform float cr_un_moins_beta = 1.0;
uniform float cr_beta = 0.0;

const float LOG10 = 2.302585093;

// Au-delà de LOIN2 (r > 10⁶ GM/c²) l'espace est traité comme plat : la déviation de la lumière y est
// inférieure à 4·10⁻⁶ rad, et les puissances de r dépasseraient la capacité des nombres de la carte graphique
// (ciel entièrement noir pendant un voyage, départ à 10¹¹ GM/c²).
const float LOIN2 = 1.0e12;

float rayon_bl(vec3 x) {
	float a2 = rot_a * rot_a;
	float w = dot(x, x) - a2;
	if (w > LOIN2) {
		return sqrt(w);
	}
	return sqrt(0.5 * (w + sqrt(w * w + 4.0 * a2 * x.z * x.z)));
}

void derivees(vec3 x, vec3 p, float pt, out vec3 dx, out vec3 dp) {
	float a = rot_a;
	float a2 = a * a;
	float w = dot(x, x) - a2;
	if (w > LOIN2) {
		dx = p;
		dp = vec3(0.0);
		return;
	}
	float r2 = 0.5 * (w + sqrt(w * w + 4.0 * a2 * x.z * x.z));
	float r = sqrt(r2);
	float s = r2 * r2 + a2 * x.z * x.z;
	float d = r2 + a2;
	float f = 2.0 * r2 * r / s;
	vec3 l = vec3((r * x.x + a * x.y) / d, (r * x.y - a * x.x) / d, x.z / r);
	vec3 dr = vec3(r2 * r * x.x / s, r2 * r * x.y / s, r * x.z * d / s);
	float pp = -pt + dot(l, p);
	float xy = x.x * p.x + x.y * p.y;
	float lxy = l.x * p.x + l.y * p.y;
	dx = p - f * pp * l;
	vec3 df = f * (3.0 / r - 4.0 * r2 * r / s) * dr;
	df.z -= f * 2.0 * a2 * x.z / s;
	vec3 dlp = (dr * xy - 2.0 * r * dr * lxy) / d - x.z * p.z * dr / r2;
	dlp.x += (r * p.x - a * p.y) / d;
	dlp.y += (r * p.y + a * p.x) / d;
	dlp.z += p.z / r;
	dp = 0.5 * df * pp * pp + f * pp * dlp;
}

// Corps noir : teinte (rvb) et log10 de la luminance visible (a).
vec4 corps_noir(float temperature) {
	float lt = log(max(temperature, 1.0)) / LOG10;
	float x = clamp((lt - 2.0) / 6.0, 0.0, 1.0) * float(table_n - 1);
	int i = min(int(floor(x)), table_n - 2);
	vec4 c = mix(texelFetch(table, ivec2(i, 0), 0), texelFetch(table, ivec2(i + 1, 0), 0), x - float(i));
	// Au-delà de la table : régime de Rayleigh-Jeans, luminance proportionnelle à T.
	c.a += max(lt - 8.0, 0.0);
	if (lt < 2.0) {
		c.a = -1000.0;
	}
	return c;
}

vec3 emission(float temperature) {
	vec4 c = corps_noir(temperature);
	return c.rgb * pow(10.0, clamp(c.a - log_expo, -30.0, 6.0));
}

// Température de couleur d'un point du ciel, d'après son indice (R − B)/(R + B).
float temperature_de_couleur(vec3 c) {
	float q = (c.r - c.b) / (c.r + c.b + 1.0e-6);
	float x = clamp((q + 0.3) / 1.3, 0.0, 1.0) * float(table_n - 1);
	int i = min(int(floor(x)), table_n - 2);
	float lt = mix(texelFetch(table, ivec2(i, 1), 0).r, texelFetch(table, ivec2(i + 1, 1), 0).r, x - float(i));
	return pow(10.0, lt);
}

// Bruit lisse à deux dimensions (valeurs entre 0 et 1), pour l'habillage du disque.
float hasard2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard2(i), hasard2(i + vec2(1.0, 0.0)), f.x), mix(hasard2(i + vec2(0.0, 1.0)), hasard2(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Direction → face du cube et coordonnées sur la face (même convention que principal.gd).
void face_uv(vec3 e, out int face, out vec2 uv) {
	vec3 a = abs(e);
	if (a.x >= a.y && a.x >= a.z) {
		face = e.x > 0.0 ? 0 : 1;
		uv = e.yz / a.x;
	} else if (a.y >= a.z) {
		face = e.y > 0.0 ? 2 : 3;
		uv = e.xz / a.y;
	} else {
		face = e.z > 0.0 ? 4 : 5;
		uv = e.xy / a.z;
	}
	uv = uv * 0.5 + 0.5;
}

// Ciel lointain dans la direction d, vu avec le décalage g = ν_reçue / ν_émise.
const vec3 CIEL_MOYEN = vec3(0.186, 0.177, 0.168);

vec3 couleur_ciel(vec3 d, float g, float lissage) {
	vec3 e = ciel_rot * d;
	vec2 uv = vec2(0.5 - atan(e.y, e.x) / 6.283185307, 0.5 - asin(clamp(e.z, -1.0, 1.0)) / 3.141592654);
	int face;
	vec2 fuv;
	face_uv(e, face, fuv);
	vec2 dans = (ciel_marge + fuv * ciel_face) / (ciel_face + 2.0 * ciel_marge);
	vec3 c = pow(textureLod(ciel, vec2((float(face) + dans.x) / 6.0, dans.y), lissage).rgb, vec3(2.2));
	// Très étirée, la carte ne montre plus que ses nuages changés en anneaux : on la fond dans la lueur moyenne
	// du ciel (valeur moyenne de la carte, donnée par outils/ciel_cube.py).
	c = mix(c, pow(CIEL_MOYEN, vec3(2.2)), smoothstep(1.0, 4.0, lissage)) * expo_ciel;
	// Chaque point est traité comme un corps noir : décalé de g, il reste un corps noir de température g·T.
	float t0 = temperature_de_couleur(c);
	vec4 avant = corps_noir(t0);
	vec4 apres = corps_noir(t0 * g);
	c *= apres.rgb / max(avant.rgb, vec3(0.02)) * pow(10.0, clamp(apres.a - avant.a, -12.0, 5.0));
	// Fond diffus cosmologique : 2,7 K au repos, mais g·2,7 K pour qui fonce.
	vec4 fond = corps_noir(t_fond * g);
	c += fond.rgb * pow(10.0, clamp(fond.a - log_ref_diffus, -30.0, 4.0));
	if (g > 1.0) {
		// Poussières de la Galaxie (infrarouge lointain) et rayonnement radio, décalés vers le visible.
		float x = clamp(log(g) / LOG10 / 12.0, 0.0, 1.0) * float(diffus_n - 1);
		int i = min(int(floor(x)), diffus_n - 2);
		float f = x - float(i);
		vec4 p = mix(texelFetch(table_diffus, ivec2(i, 0), 0), texelFetch(table_diffus, ivec2(i + 1, 0), 0), f);
		float tau = max(textureLod(poussiere, uv, 0.0).r, 1.0e-12);
		c += p.rgb * pow(10.0, clamp(p.a + log(tau) / LOG10 - log_ref_diffus, -30.0, 4.0));
		vec4 r = mix(texelFetch(table_diffus, ivec2(i, 1), 0), texelFetch(table_diffus, ivec2(i + 1, 1), 0), f);
		c += r.rgb * pow(10.0, clamp(r.a - log_ref_diffus, -30.0, 4.0));
	}
	return c;
}

vec3 direction_face(int face, vec2 uv) {
	vec2 q = uv * 2.0 - 1.0;
	vec3 v;
	if (face == 0) { v = vec3(1.0, q.x, q.y); }
	else if (face == 1) { v = vec3(-1.0, q.x, q.y); }
	else if (face == 2) { v = vec3(q.x, 1.0, q.y); }
	else if (face == 3) { v = vec3(q.x, -1.0, q.y); }
	else if (face == 4) { v = vec3(q.x, q.y, 1.0); }
	else { v = vec3(q.x, q.y, -1.0); }
	return normalize(v);
}

// Étoiles ponctuelles autour de la direction e du ciel. ex, ey : variation de e d'un pixel à l'autre.
// Une étoile reste un point : son image n'est pas étirée, c'est son éclat qui change, du rapport
// entre l'angle solide d'un pixel au repos et celui que ce pixel couvre réellement sur le ciel
// (amplification gravitationnelle et aberration), et du décalage g de sa température.
vec3 etoiles_ponctuelles(vec3 e, vec3 ex, vec3 ey, float g) {
	float exx = dot(ex, ex);
	float eyy = dot(ey, ey);
	float exy = dot(ex, ey);
	float det = exx * eyy - exy * exy;
	if (det <= 0.0 || exx > 0.0025 || eyy > 0.0025) {
		return vec3(0.0);
	}
	float amplification = min(angle_pixel * angle_pixel / sqrt(det), 60.0);
	int face;
	vec2 uv;
	face_uv(e, face, uv);
	ivec2 c = ivec2(floor(uv * float(etoiles_n)));
	vec3 somme = vec3(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 cc = c + ivec2(i, j);
			if (cc.x < 0 || cc.y < 0 || cc.x >= etoiles_n || cc.y >= etoiles_n) {
				continue;
			}
			vec4 s = texelFetch(etoiles, ivec2(face * etoiles_n + cc.x, cc.y), 0);
			if (s.z <= 0.0) {
				continue;
			}
			// Écart à l'étoile, exprimé en pixels d'écran.
			vec3 ecart = direction_face(face, s.xy) - e;
			float da = dot(ecart, ex);
			float db = dot(ecart, ey);
			vec2 px = vec2(eyy * da - exy * db, exx * db - exy * da) / det;
			float d2 = dot(px, px);
			if (d2 < 20.0) {
				vec4 avant = corps_noir(s.w);
				vec4 apres = corps_noir(s.w * g);
				somme += apres.rgb * s.z * amplification * exp(-d2 / 1.6)
					* pow(10.0, clamp(apres.a - avant.a, -12.0, 5.0));
			}
		}
	}
	return somme * expo_etoiles;
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	vec3 n = normalize(vec3(q.x * tan_demi_champ * aspect, -q.y * tan_demi_champ, 1.0));
	if (vue_arriere) {
		n = vec3(-n.x, n.y, -n.z);
	}
	// Photon reçu de la direction n : k = u − nᵢeᵢ (voir rayon_lumiere.rs::photon_recu).
	vec4 pc = cov_u - (n.x * cov_droite + n.y * cov_haut + n.z * cov_avant);
	float pt = pc.x;
	vec3 p = pc.yzw;
	// Décalage vers une source immobile à l'infini : g = 1/(−p_t), l'énergie à bord valant 1.
	float g_inf = pt < 0.0 ? -1.0 / pt : 1.0e6;
	float echelle = 1.0 / max(length(p), 1.0e-20);
	p *= echelle;
	pt *= echelle;

	vec3 x = cam_pos;
	float r = rayon_bl(x);
	// Un photon d'énergie à l'infini négative ou nulle n'a pas pu venir du dehors : noir.
	// (Cela n'arrive que sous l'horizon ou dans l'ergosphère.)
	int pas = pc.x < 0.0 ? pas_max : 0;
	if (croisiere) {
		pas = 0;
	}
	float r_loin = max(200.0, 2.5 * r);
	bool dehors = horizon > 0.0 && r > horizon + 0.03;
	vec3 couleur = vec3(0.0);
	// Lumière du bord diffus du disque déjà recueillie, et part du fond qui la traverse.
	vec3 devant = vec3(0.0);
	float passe = 1.0;
	vec3 dir_ciel = vec3(0.0);
	bool est_ciel = false;
	float angle_voile = -1.0;

	for (int i = 0; i < pas; i++) {
		vec3 dx1; vec3 dp1; vec3 dx2; vec3 dp2; vec3 dx3; vec3 dp3; vec3 dx4; vec3 dp4;
		derivees(x, p, pt, dx1, dp1);
		// Pas proportionnel à la distance à l'horizon, mesuré en longueur parcourue : près de
		// l'horizon l'impulsion grandit, et un pas fixé en paramètre affine sauterait par-dessus le trou.
		float h = -(0.02 + 0.1 * abs(r - horizon)) / max(length(dx1), 1.0);
		derivees(x + 0.5 * h * dx1, p + 0.5 * h * dp1, pt, dx2, dp2);
		derivees(x + 0.5 * h * dx2, p + 0.5 * h * dp2, pt, dx3, dp3);
		derivees(x + h * dx3, p + h * dp3, pt, dx4, dp4);
		vec3 xn = x + h / 6.0 * (dx1 + 2.0 * dx2 + 2.0 * dx3 + dx4);
		vec3 pn = p + h / 6.0 * (dp1 + 2.0 * dp2 + 2.0 * dp3 + dp4);
		float rn = rayon_bl(xn);

		// Surface de l'astre : intersection du segment [x, xn] avec la sphère.
		if (r_surface > 0.0) {
			vec3 v = xn - x;
			float aa = dot(v, v);
			float bb = dot(x, v);
			float cc = dot(x, x) - r_surface * r_surface;
			float disc = bb * bb - aa * cc;
			if (disc > 0.0) {
				float t = (-bb - sqrt(disc)) / aa;
				if (t >= 0.0 && t <= 1.0) {
					vec3 ph = mix(p, pn, t);
					vec3 xh = x + t * v;
					// Angle d'émission exact (Schwarzschild) : cos²θ = 1 − b²(1 − 2M/R)/R², b = L/E.
					float un_moins = 1.0 - 2.0 / r_surface;
					vec3 mom = cross(xh, ph);
					float b2 = dot(mom, mom) / (pt * pt);
					float mu = sqrt(clamp(1.0 - b2 * un_moins / (r_surface * r_surface), 0.0, 1.0));
					// Assombrissement centre-bord d'Eddington, et décalage gravitationnel × Doppler du vaisseau.
					float g = sqrt(un_moins) * g_inf;
					couleur = emission(t_surface * g) * (0.4 + 0.6 * mu);
					break;
				}
			}
		}

		// Disque d'accrétion mince dans le plan équatorial, opaque sauf vers son bord extérieur.
		if (disque && x.z * xn.z < 0.0) {
			float t = x.z / (x.z - xn.z);
			vec3 xc = mix(x, xn, t);
			float rc = sqrt(max(dot(xc.xy, xc.xy) - rot_a * rot_a, 0.0));
			if (rc > disque_rin && rc < disque_rout) {
				vec3 ph = mix(p, pn, t);
				// Matière en orbite circulaire : u = uᵗ(1, −Ωy, Ωx, 0), Ω = 1/(r^{3/2} + a).
				float om = 1.0 / (pow(rc, 1.5) + rot_a);
				vec3 vit = vec3(-om * xc.y, om * xc.x, 0.0);
				float d = rc * rc + rot_a * rot_a;
				vec3 l = vec3((rc * xc.x + rot_a * xc.y) / d, (rc * xc.y - rot_a * xc.x) / d, 0.0);
				float lv = 1.0 + dot(l, vit);
				float norme = -1.0 + dot(vit, vit) + (2.0 / rc) * lv * lv;
				float ut = inversesqrt(max(-norme, 1.0e-6));
				float g = -echelle / (ut * (pt + dot(ph, vit)));
				float xr = rc / disque_rin;
				float profil = pow(max((1.0 - inversesqrt(xr)) / (xr * xr * xr) / 0.0567, 0.0), 0.25);
				// Grain du gaz : simple habillage, pas un calcul de turbulence. Des filaments étirés le long des
				// orbites, entraînés par la rotation différentielle, modulent la brillance (de 0,45 à 1,5 environ).
				float phi = atan(xc.y, xc.x) - om * phase_disque;
				float lr = log(rc);
				float grain = 0.0;
				float poids = 0.5;
				vec2 echelle_g = vec2(7.0, 3.0);
				for (int o = 0; o < 4; o++) {
					// Raccord en angle : on mélange deux lectures décalées d'un tour.
					float tour = echelle_g.y * 6.283185307;
					vec2 q1 = vec2(lr * echelle_g.x + float(o) * 3.7, (phi + 3.141592654) * echelle_g.y);
					float f = (phi + 3.141592654) / 6.283185307;
					grain += poids * mix(bruit(q1), bruit(q1 - vec2(0.0, tour)), smoothstep(0.85, 1.0, f));
					poids *= 0.5;
					echelle_g *= vec2(2.1, 2.0);
				}
				float strie = clamp(0.45 + 1.15 * grain, 0.3, 1.6);
				// Bord extérieur (habillage) : le gaz se raréfie, le disque devient peu à peu transparent et l'on
				// voit le ciel au travers. Opaque en deçà de 60 % du rayon extérieur.
				float opacite = smoothstep(disque_rout, disque_rout * 0.6, rc) * clamp(0.35 + 1.3 * grain, 0.0, 1.0);
				opacite = max(opacite, smoothstep(disque_rout * 0.7, disque_rout * 0.5, rc));
				devant += passe * opacite * emission(disque_t * profil * max(g, 0.0)) * strie;
				passe *= 1.0 - opacite;
				if (passe < 0.02) {
					break;
				}
			}
		}

		// Horizon : remonté dans le passé, un rayon venu du trou s'en approche sans fin.
		// Parti de l'extérieur, il ne peut que s'y coller ; parti de l'intérieur, il ressort ou s'épuise.
		if (dehors && rn < horizon + 0.03) {
			break;
		}
		// Impulsion qui diverge : le rayon s'enroule contre l'horizon (décalage vers le bleu infini), noir.
		if (rn < 0.1 || dot(pn, pn) > 1.0e6) {
			break;
		}
		// Ciel lointain atteint.
		if (rn > r_loin && rn > r) {
			dir_ciel = normalize(xn - x);
			est_ciel = true;
			break;
		}
		x = xn;
		p = pn;
		r = rn;
	}

	if (croisiere) {
		// Direction d'où vient la lumière, vue à bord, exprimée dans l'orientation au repos.
		vec3 vu = n.x * cr_droite + n.y * cr_haut + n.z * cr_avant;
		vec3 ecart = vu - cr_vitesse;
		float un_moins_cos = 0.5 * dot(ecart, ecart);                  // 1 − cos θ′, exact près de l'axe
		float denom = cr_un_moins_beta + cr_beta * un_moins_cos;       // 1 − β cos θ′
		g_inf = cr_inv_gamma / denom;                                  // Doppler D = 1/(γ(1 − β cos θ′))
		// Aberration inverse : 1 − cos θ = (1 + β)(1 − cos θ′)/(1 − β cos θ′), sin θ = D sin θ′.
		float cos_repos = 1.0 - (1.0 + cr_beta) * un_moins_cos / denom;
		vec3 travers = vu - (1.0 - un_moins_cos) * cr_vitesse;
		dir_ciel = normalize(cos_repos * cr_vitesse + g_inf * travers);
		est_ciel = true;
		angle_voile = degrees(2.0 * asin(clamp(sqrt(0.5 * un_moins_cos), 0.0, 1.0)));
	}

	// Hors de la boucle : les écarts entre pixels voisins y sont bien définis.
	vec3 ex = ciel_rot * dFdx(dir_ciel);
	vec3 ey = ciel_rot * dFdy(dir_ciel);
	if (est_ciel) {
		// Là où le mirage étire le ciel (près de l'anneau d'Einstein), le grain de la photographie serait étiré
		// en traînées qui n'existent pas : on lit alors une version lissée de la carte (jusqu'à 32 points, la largeur de la marge des faces).
		// Les étoiles du catalogue, elles, restent des points.
		float pas_ciel = min(length(dFdx(dir_ciel)), length(dFdy(dir_ciel)));
		float lissage = croisiere ? 0.0 : clamp(2.4 * log2(max(angle_pixel / max(pas_ciel, 1.0e-9), 1.0)), 0.0, 5.0);
		couleur = couleur_ciel(dir_ciel, g_inf, lissage) + etoiles_ponctuelles(ciel_rot * dir_ciel, ex, ey, g_inf);
	}

	couleur = devant + passe * couleur;

	if (angle_voile >= 0.0) {
		couleur += voile / max(angle_voile * angle_voile, 0.04);
	}

	// Rendu : compression des hautes lumières puis codage gamma.
	couleur = 1.0 - exp(-max(couleur, vec3(0.0)));
	COLOR = vec4(pow(couleur, vec3(1.0 / 2.2)), 1.0);
}
