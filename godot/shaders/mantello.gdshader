// Mantello del cavallo 3D: colore e motivi della genetica (Genetica.mantello) disegnati sulla posizione "a riposo"
// del vertice (CUSTOM0, vedi MeshCavallo), così segni e macchie restano attaccati al corpo anche in movimento.
// Unità modello: x lato (+ sinistra, ±7), y lunghezza (testa −34 … coda +22), z altezza (0 zoccoli … 48 orecchie).
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 corpo : source_color = vec3(0.45, 0.24, 0.12);
uniform vec3 crini : source_color = vec3(0.08, 0.07, 0.07);
uniform bool punti_neri = true;
uniform float grigio : hint_range(0.0, 1.0) = 0.0;
uniform bool dun = false;
uniform bool tobiano = false;
uniform int leopard = 0;          // 0 niente, 1 leopardato, 2 coperta, 3 fewspot
uniform int testa = 0;            // 0 niente, 1 stella, 2 lista, 3 lista larga, 4 fiore, 5 muso bianco
uniform vec4 calze = vec4(0.0);   // per gamba (0 post. sx, 1 post. dx, 2 ant. sx, 3 ant. dx): 0 niente, 1 balzana, 2 calza alta
uniform float sporco : hint_range(0.0, 1.0) = 0.0;
uniform float seme = 0.0;
uniform int parte = 0;            // 0 corpo, 1 faccia, 2 fronte, 3 muso, 4 zoccoli

const vec3 BIANCO = vec3(0.95, 0.94, 0.91);
const vec3 PELLE_ROSA = vec3(0.86, 0.71, 0.66);
const vec3 PELLE_SCURA = vec3(0.16, 0.14, 0.13);
const vec3 ZOCCOLO_SCURO = vec3(0.20, 0.19, 0.18);
const vec3 ZOCCOLO_CHIARO = vec3(0.66, 0.59, 0.47);
const vec3 FANGO = vec3(0.30, 0.22, 0.14);

varying vec3 rp;

void vertex() {
	rp = CUSTOM0.xyz;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

float worley(vec3 p) {
	// distanza dal punto più vicino di una griglia di punti casuali (macchie tonde)
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d = 9.0;
	for (int x = -1; x <= 1; x++)
	for (int y = -1; y <= 1; y++)
	for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 o = vec3(hash(i + g), hash(i + g + 7.1), hash(i + g + 13.7));
		d = min(d, length(g + o - f));
	}
	return d;
}

float gamba_bianca() {
	// 1 dove la calza della gamba di questo punto lo copre
	if (rp.z > 14.0) return 0.0;
	int g = (rp.y > 0.0 ? 0 : 2) + (rp.x > 0.0 ? 0 : 1);
	float livello = calze[g];
	if (livello < 0.5) return 0.0;
	float h = livello < 1.5 ? 4.2 : 9.5;
	h += (vnoise(vec3(rp.x * 1.3, rp.y * 1.3, seme)) - 0.5) * 1.6; // bordo irregolare
	return 1.0 - smoothstep(h - 0.3, h + 0.3, rp.z);
}

float segno_testa() {
	if (testa == 0 || rp.y > -24.0) return 0.0;
	float y_fronte = -34.5 + (rp.z - 34.0) * (4.5 / 11.0); // linea del profilo frontale della testa
	float davanti = 1.0 - smoothstep(0.8, 1.8, rp.y - y_fronte);
	float ax = abs(rp.x);
	float m = 0.0;
	if (testa == 1) m = 1.0 - smoothstep(0.9, 1.2, length(vec2(ax, (rp.z - 42.6) * 0.7)));
	if (testa == 4) m = 1.0 - smoothstep(0.45, 0.7, length(vec2(ax, (rp.z - 42.8) * 0.8)));
	if (testa == 2) m = (1.0 - smoothstep(0.45, 0.65, ax)) * step(34.6, rp.z) * step(rp.z, 44.2);
	if (testa >= 3 && testa != 4) m = (1.0 - smoothstep(1.2, 1.5, ax)) * step(rp.z, 44.4);
	if (testa == 5 && rp.z < 37.6) m = 1.0;
	return m * davanti;
}

void fragment() {
	vec3 c = corpo;
	float bianco = 0.0;

	// grigio pomellato: rete più scura tra le pomellature finché il cavallo non è tutto bianco
	if (grigio > 0.0) {
		float rete = smoothstep(0.35, 0.65, worley(rp * 0.28 + seme));
		c *= mix(1.0, 0.80, rete * sin(grigio * 3.14159));
	}
	// parti nere (baio, isabella, falbo…): gambe basse e punte delle orecchie
	if (punti_neri) {
		float g = 1.0 - smoothstep(8.5 + vnoise(rp * 0.7) * 2.0, 13.0, rp.z);
		float orecchie = smoothstep(45.2, 46.6, rp.z) * step(rp.y, -22.0);
		c = mix(c, crini, max(g, orecchie));
	}
	// geni diluiti falbo: riga mulina sulla schiena e zebrature sulle gambe
	if (dun) {
		float riga = (1.0 - smoothstep(0.45, 1.0, abs(rp.x))) * step(21.0, rp.z) * step(-17.0, rp.y) * (1.0 - smoothstep(19.0, 21.5, rp.y));
		float zebra = step(rp.z, 12.0) * step(5.0, rp.z) * smoothstep(0.3, 0.9, sin(rp.z * 2.4));
		c = mix(c, c * 0.42, max(riga * 0.9, zebra * 0.35));
	}
	// muso: pelle scura (rosa sotto il bianco)
	if (parte == 3) c = mix(PELLE_SCURA, c, 0.25);

	// motivi bianchi
	if (tobiano) {
		float n = fbm(vec3(rp.y * 0.085, rp.z * 0.075, seme));
		float spinta = (1.0 - smoothstep(9.0, 14.0, rp.z)) * 0.45 - (1.0 - smoothstep(-26.0, -21.0, rp.y)) * 0.6;
		bianco = max(bianco, smoothstep(0.50, 0.535, n + spinta));
	}
	if (leopard > 0) {
		float macchie = 1.0 - smoothstep(0.22, 0.30, worley(rp * 0.42 + seme * 3.0));
		float zona = 1.0;
		if (leopard == 2) zona = smoothstep(2.0, 8.0, rp.y) * smoothstep(16.0, 21.0, rp.z);        // coperta sui fianchi
		if (leopard == 3) macchie *= step(rp.z, 13.0) + step(rp.y, -24.0);                          // fewspot: poche macchie
		bianco = max(bianco, zona * (1.0 - macchie));
	}
	bianco = max(bianco, gamba_bianca());
	bianco = max(bianco, segno_testa());

	vec3 sotto_bianco = (parte == 3) ? PELLE_ROSA : BIANCO;
	c = mix(c, sotto_bianco, clamp(bianco, 0.0, 1.0));

	// zoccoli: chiari sotto una calza bianca, scuri altrimenti
	if (parte == 4) {
		float chiaro = step(0.5, calze[(rp.y > 0.0 ? 0 : 2) + (rp.x > 0.0 ? 0 : 1)]);
		c = mix(ZOCCOLO_SCURO, ZOCCOLO_CHIARO, chiaro);
	}

	// fango: gambe e pancia
	float f = 0.0;
	if (sporco > 0.0) {
		float n = fbm(rp * 0.35 + seme);
		float gambe = 1.0 - smoothstep(5.0, 15.0, rp.z + n * 6.0);
		float pancia = step(rp.z, 21.0) * step(13.0, rp.z) * smoothstep(0.55, 0.7, n);
		f = clamp((gambe + pancia) * sporco * 1.4, 0.0, 0.92);
		c = mix(c, FANGO, f);
	}

	ALBEDO = c;
	ROUGHNESS = mix(0.48, 0.9, f);
	SPECULAR = 0.35;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
