// Criniera e coda a ciocche (Criniera3D). La mesh è "skinnata" sulle ossa del cavallo: qui sopra la posa delle ossa
// si aggiunge il ritardo delle molle (spinta_*) e un ondeggiare leggero, più forte verso la punta di ogni ciocca.
// COLOR della mesh: r = posizione lungo la ciocca (0 radice … 1 punta), g = 0 criniera / 1 coda, b = caso della ciocca,
// a = 1 dove un tobiano può avere ciocche bianche.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 colore : source_color = vec3(0.08, 0.07, 0.07);
uniform float bianco : hint_range(0.0, 1.0) = 0.0;  // quota di ciocche bianche (tobiano)
uniform float seme = 0.0;
uniform vec3 spinta_criniera = vec3(0.0);  // spostamento delle punte, spazio della mesh
uniform vec3 spinta_coda = vec3(0.0);
uniform vec3 lato = vec3(0.0);             // un metro verso il lato del cavallo, spazio della mesh
uniform float ondeggio = 0.01;             // metri, alla punta
uniform float frequenza = 1.6;

const vec3 BIANCO = vec3(0.95, 0.94, 0.90);

varying float v_t;
varying float v_r;
varying float v_bianco;

void vertex() {
	float t = COLOR.r;
	float coda = COLOR.g;
	float r = COLOR.b;
	float w = t * t;
	vec3 spinta = mix(spinta_criniera, spinta_coda, coda);
	float onda = sin(TIME * frequenza * (0.8 + 0.4 * r) + r * 6.2831 + t * 2.2);
	VERTEX += spinta * w + lato * onda * ondeggio * w * mix(0.6, 1.8, coda);
	v_t = t;
	v_r = r;
	v_bianco = step(fract(r * 7.31 + seme * 0.618), bianco) * COLOR.a;
}

void fragment() {
	vec3 c = colore * mix(0.80, 1.12, v_r) * mix(0.82, 1.06, v_t);
	c = mix(c, BIANCO * mix(0.92, 1.0, v_r), v_bianco);
	ALBEDO = c;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;  // ciocche viste dal retro (da sopra, in sella): illuminate come il davanti
	}
	ROUGHNESS = 0.52;
	SPECULAR = 0.42;
	RIM = 0.22;
	RIM_TINT = 0.5;
}
