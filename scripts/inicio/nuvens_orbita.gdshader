// As nuvens do planeta na órbita: uma casca um pouco maior, que gira mais rápido que o chão.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform float quantas = 0.5;
uniform float semente = 3.0;
uniform vec3 cor : source_color = vec3(1.0);

varying vec3 v_local;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash13(i), b = hash13(i + vec3(1, 0, 0)), c = hash13(i + vec3(0, 1, 0)), d = hash13(i + vec3(1, 1, 0));
	float e = hash13(i + vec3(0, 0, 1)), g = hash13(i + vec3(1, 0, 1)), h = hash13(i + vec3(0, 1, 1)), k = hash13(i + vec3(1, 1, 1));
	return mix(mix(mix(a, b, f.x), mix(c, d, f.x), f.y), mix(mix(e, g, f.x), mix(h, k, f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * ruido3(p);
		p = p * 2.11 + vec3(3.1, 1.3, 7.7);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	v_local = normalize(VERTEX);
}

void fragment() {
	vec3 p = normalize(v_local);
	// faixas de vento: as nuvens esticam na direção da latitude
	vec3 q = vec3(p.x * 2.0, p.y * 5.0, p.z * 2.0) + semente;
	q += vec3(fbm(q + TIME * 0.004), 0.0, fbm(q + 4.0 - TIME * 0.003)) * 1.2;
	float n = fbm(q);
	float corte = mix(0.68, 0.38, quantas);
	float a = smoothstep(corte, corte + 0.18, n);
	ALBEDO = cor;
	ALPHA = a * 0.92;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
