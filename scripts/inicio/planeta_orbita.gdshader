// O planeta visto da órbita (doc §30): continentes de três tons, mares (quando há), gelo nos polos e um relevo
// fino na luz. As cores vêm do `Mundo.orbita`.
shader_type spatial;

uniform vec3 terra_a : source_color = vec3(0.6, 0.4, 0.25);
uniform vec3 terra_b : source_color = vec3(0.4, 0.25, 0.18);
uniform vec3 terra_c : source_color = vec3(0.7, 0.5, 0.35);
uniform vec3 mar_cor : source_color = vec3(0.05, 0.12, 0.18);
uniform float mar = 0.0;
uniform float gelo_polar = 0.15;
uniform float semente = 7.0;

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
	for (int i = 0; i < 6; i++) {
		s += a * ruido3(p);
		p = p * 2.07 + vec3(1.7, 9.2, 4.1);
		a *= 0.5;
	}
	return s;
}

float altura(vec3 p) {
	vec3 q = p * 2.2 + semente;
	// torção: continentes de borda recortada
	q += vec3(fbm(q * 0.8), fbm(q * 0.8 + 5.2), fbm(q * 0.8 + 9.7)) * 0.9;
	return fbm(q);
}

void vertex() {
	v_local = normalize(VERTEX);
}

void fragment() {
	vec3 p = normalize(v_local);
	float h = altura(p);
	float limiar = mix(0.3, 0.62, mar);
	float lat = abs(p.y);
	float tom = fbm(p * 7.0 + semente * 1.3);
	vec3 cor;
	float aspero = 0.9;
	if (mar > 0.0 && h < limiar) {
		float fundo = smoothstep(limiar, limiar - 0.12, h);
		cor = mix(mar_cor * 1.6, mar_cor, fundo);
		aspero = 0.3;
	} else {
		float k = smoothstep(limiar, limiar + 0.25, h);
		cor = mix(terra_a, terra_b, smoothstep(0.35, 0.65, tom));
		cor = mix(cor, terra_c, smoothstep(0.55, 0.8, k) * 0.7);
		// rios de sombra e cristas
		cor *= 0.8 + 0.4 * fbm(p * 18.0 + semente);
	}
	float gelo = smoothstep(1.0 - gelo_polar, 1.0 - gelo_polar + 0.06, lat + (tom - 0.5) * 0.12);
	cor = mix(cor, vec3(0.92, 0.95, 1.0), gelo);
	ALBEDO = cor;
	ROUGHNESS = mix(aspero, 0.6, gelo);
	SPECULAR = mar > 0.0 && h < limiar ? 0.6 : 0.2;
	// relevo: a normal inclina com o gradiente da altura (só na terra)
	if (!(mar > 0.0 && h < limiar)) {
		vec3 t1 = normalize(cross(p, vec3(0.0, 1.0, 0.0) + vec3(0.001)));
		vec3 t2 = cross(p, t1);
		float e = 0.004;
		float dx = altura(normalize(p + t1 * e)) - h;
		float dy = altura(normalize(p + t2 * e)) - h;
		vec3 n = normalize(p - (t1 * dx + t2 * dy) * 9.0);
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	}
}
