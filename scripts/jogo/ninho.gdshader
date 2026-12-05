shader_type spatial;
// Os ninhos (doc §37): carne, quitina e resina. A cor vem dos vértices; o alfa dos vértices marca o que brilha por
// dentro (as bocas, os sacos, as veias). `brilho` acorda o ninho (0 dormindo, 1 soltando a horda) e `morto` queima.

uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 brilho_cor : source_color = vec3(1.0, 0.38, 0.12);
uniform float brilho = 0.12;
uniform float morto = 0.0;
uniform float molhado = 0.5; // a resina brilha

varying vec3 w_pos;
varying vec3 w_nor;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float triplanar(vec3 p, vec3 n, float esc) {
	vec3 b = abs(n);
	b /= (b.x + b.y + b.z + 1e-4);
	return texture(ruido, p.zy * esc).r * b.x + texture(ruido, p.xz * esc).r * b.y + texture(ruido, p.xy * esc).r * b.z;
}

void fragment() {
	float n = triplanar(w_pos, w_nor, 0.32);
	float fino = triplanar(w_pos + vec3(7.1), w_nor, 1.6);
	vec3 s = clamp(COLOR.rgb, 0.0, 1.0); // as cores dos vértices são sRGB (presas: negativo daria NaN, doc §40.1)
	vec3 base = mix(s / 12.92, pow((s + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), s));
	vec3 c = base * (0.72 + 0.56 * n);
	// sulcos escuros e manchas de resina
	float sulco = smoothstep(0.5, 0.72, fino);
	c = mix(c, c * 0.45, sulco * 0.6);
	float resina = smoothstep(0.62, 0.78, n) * molhado;
	c = mix(c, vec3(0.42, 0.2, 0.05), resina * 0.35);
	c = mix(c, vec3(0.045, 0.035, 0.03), morto * 0.8);
	ALBEDO = c;
	ROUGHNESS = clamp(0.75 - resina * 0.45 - (1.0 - sulco) * 0.1, 0.15, 0.95);
	SPECULAR = 0.55;
	// alfa 1: não brilha; menos que 1: brilha tanto. Preso também: lido fora do triângulo, um alfa muito negativo
	// acendia um ponto forte demais, que o glow faz virar bola (doc §40.1)
	float ca = clamp(COLOR.a, 0.0, 1.0);
	float g = ca < 0.99 ? 1.0 - ca : 0.0;
	float pulso = 0.65 + 0.35 * sin(TIME * 3.2 + w_pos.x * 0.35 + w_pos.z * 0.27 + w_pos.y * 0.5);
	float veia = smoothstep(0.58, 0.66, fino) * smoothstep(0.7, 0.6, fino) * 0.35;
	// dormindo, só uma brasa; acordado, a boca acende de vez (a curva guarda o brilho forte para a horda)
	float aceso = 0.04 + 3.4 * pow(brilho, 1.6) * pulso;
	EMISSION = brilho_cor * (g * aceso + veia * brilho * 1.4 * pulso) * (1.0 - morto);
}
