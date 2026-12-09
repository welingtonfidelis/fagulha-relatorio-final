// As marolas e os anéis de gota da água dos lagos (`agua.gdshader`), também na água pintada dos lugares
// (`lugar_chao.gdshader`, relatório §214).

float agua_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float agua_ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(agua_hash(i), agua_hash(i + vec2(1, 0)), f.x), mix(agua_hash(i + vec2(0, 1)), agua_hash(i + vec2(1, 1)), f.x), f.y);
}

float ondas(vec2 p) {
	float t = TIME;
	return agua_ruido(p * 0.35 + vec2(t * 0.12, t * 0.05)) * 0.6 + agua_ruido(p * 0.9 - vec2(t * 0.1, -t * 0.17)) * 0.3
		+ agua_ruido(p * 2.3 + vec2(t * 0.3, t * 0.21)) * 0.1;
}

// anéis de gota: uma gota por célula, que se abre e some
float aneis(vec2 p) {
	vec2 c = floor(p);
	float s = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 k = c + vec2(float(x), float(y));
			float h = agua_hash(k);
			vec2 centro = k + vec2(agua_hash(k + 7.1), agua_hash(k + 3.3));
			float fase = fract(TIME * (0.9 + h) + h * 10.0);
			float r = fase * 0.9;
			float d = length(p - centro);
			s += sin(clamp((d - r) * 30.0, -3.1416, 3.1416)) * smoothstep(0.08, 0.0, abs(d - r)) * (1.0 - fase);
		}
	}
	return s;
}
