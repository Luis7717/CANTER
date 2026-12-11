// Assi di legno del box: tavole orizzontali (o verticali) con fughe scure, venatura e un po' di usura in basso.
shader_type spatial;
render_mode diffuse_burley;

uniform vec3 colore : source_color = vec3(0.50, 0.33, 0.19);
uniform float altezza_asse = 0.16;   // metri
uniform bool verticali = false;
uniform float seme = 0.0;

varying vec3 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float h(float x) {
	return fract(sin(x * 91.17 + seme) * 43758.5453);
}

void fragment() {
	float lungo = verticali ? p.y : p.x + p.z;
	float trasv = verticali ? p.x + p.z : p.y;
	float riga = trasv / altezza_asse;
	float indice = floor(riga);
	float fuga = smoothstep(0.0, 0.06, fract(riga)) * smoothstep(1.0, 0.94, fract(riga));
	float tono = 0.82 + 0.3 * h(indice);
	float vena = 0.5 + 0.5 * sin(lungo * 9.0 + sin(lungo * 2.1 + indice) * 2.0 + fract(riga) * 6.0);
	vec3 c = colore * tono * mix(0.88, 1.05, vena);
	c *= mix(0.45, 1.0, fuga);
	c *= mix(0.78, 1.0, smoothstep(0.0, 0.5, p.y));  // più scuro e consumato vicino alla paglia
	ALBEDO = c;
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
}
