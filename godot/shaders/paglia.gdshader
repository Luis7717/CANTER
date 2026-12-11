// Paglia del box (pavimento e balle): fili corti in tutte le direzioni, toni dal giallo grano al bruno, senza texture.
shader_type spatial;
render_mode diffuse_burley;

uniform vec3 chiaro : source_color = vec3(0.80, 0.68, 0.45);
uniform vec3 scuro : source_color = vec3(0.50, 0.40, 0.25);
uniform float scala = 9.0;   // fili per metro (circa)
uniform bool mondo = true;   // coordinate del mondo (pavimento) o della mesh (balle)

varying vec3 p;

void vertex() {
	p = mondo ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX;
}

float h(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float fili(vec2 q, float ang) {
	// strisce sottili e corte ruotate di `ang`, spezzate a celle
	vec2 r = vec2(cos(ang) * q.x - sin(ang) * q.y, sin(ang) * q.x + cos(ang) * q.y);
	vec2 cella = floor(r * vec2(1.0, 6.0));
	float caso = h(cella);
	float riga = abs(fract(r.y * 6.0) - 0.5);
	float pezzo = step(0.25, fract(r.x * 1.3 + caso * 3.0));
	return (1.0 - smoothstep(0.08, 0.2, riga)) * pezzo * step(0.35, caso);
}

void fragment() {
	vec2 q = (mondo ? p.xz : p.xz + p.yy) * scala;
	float f = max(max(fili(q, 0.3), fili(q * 1.3 + 7.0, 1.9)), fili(q * 0.8 + 3.0, 2.8));
	float macchia = h(floor(q * 0.35));
	vec3 c = mix(scuro, chiaro, 0.35 + 0.45 * macchia);
	c = mix(c * 0.84, chiaro * 1.04, f * 0.8);
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
