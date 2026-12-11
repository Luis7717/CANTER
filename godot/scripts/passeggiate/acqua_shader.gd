extends RefCounted
## Acqua animata di lago, mare e ruscelli: onde calcolate nel frammento (niente vertici in più), creste di schiuma
## che corrono verso riva (mare), riflesso del cielo. Shader semplice, adatto al renderer Mobile.

const CODICE := """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec3 profondo : source_color = vec3(0.10, 0.28, 0.36);
uniform vec3 chiaro : source_color = vec3(0.32, 0.58, 0.64);
uniform vec3 cielo : source_color = vec3(0.6, 0.75, 0.9);
uniform vec3 schiuma : source_color = vec3(0.96, 0.97, 0.95);
uniform vec2 direzione = vec2(1.0, 0.0);
uniform float forza = 1.0;
uniform float frequenza = 0.55;
uniform float velocita = 1.6;

varying vec3 mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mondo.xz;
	float k = dot(p, direzione) * frequenza - TIME * velocita;
	vec2 d2 = vec2(0.37, -0.21);
	vec2 d3 = vec2(-0.19, 0.43);
	float a = sin(k);
	float b = sin(dot(p, d2) * 1.7 + TIME * 1.1);
	float c = sin(dot(p, d3) * 2.3 - TIME * 1.7);
	vec2 g = direzione * frequenza * cos(k) * 0.6 * forza + d2 * 1.7 * cos(dot(p, d2) * 1.7 + TIME * 1.1) * 0.22
		+ d3 * 2.3 * cos(dot(p, d3) * 2.3 - TIME * 1.7) * 0.18;
	vec3 n = normalize(vec3(-g.x * 0.16, 1.0, -g.y * 0.16));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float h = a * 0.6 * forza + (b + c) * 0.25;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 col = mix(profondo, chiaro, clamp(h * 0.3 + 0.5, 0.0, 1.0));
	col = mix(col, cielo, fresnel * 0.55);
	float cresta = smoothstep(0.82, 0.99, a) * forza * (0.6 + 0.4 * b);
	col = mix(col, schiuma, clamp(cresta, 0.0, 1.0) * 0.75);
	ALBEDO = col;
	ROUGHNESS = 0.08 + cresta * 0.6;
	SPECULAR = 0.6;
}
"""

static var _shader: Shader


static func materiale(mare: bool, cielo: Color, orizzonte: Color) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODICE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("cielo", cielo.lerp(orizzonte, 0.5))
	if mare:
		m.set_shader_parameter("profondo", Color(0.08, 0.30, 0.42))
		m.set_shader_parameter("chiaro", Color(0.22, 0.62, 0.66))
		m.set_shader_parameter("forza", 1.0)
	else:
		m.set_shader_parameter("profondo", Color(0.12, 0.24, 0.26))
		m.set_shader_parameter("chiaro", Color(0.30, 0.46, 0.44))
		m.set_shader_parameter("forza", 0.12)
		m.set_shader_parameter("frequenza", 0.9)
		m.set_shader_parameter("velocita", 0.6)
	return m


static func ruscello(cielo: Color) -> ShaderMaterial:
	## Acqua che scorre (ruscelli, cascate): onde fitte e veloci lungo `direzione`.
	var m := materiale(false, cielo, cielo)
	m.set_shader_parameter("forza", 0.7)
	m.set_shader_parameter("frequenza", 3.2)
	m.set_shader_parameter("velocita", 5.0)
	m.set_shader_parameter("chiaro", Color(0.45, 0.66, 0.70))
	return m
