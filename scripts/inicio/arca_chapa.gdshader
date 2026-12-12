shader_type spatial;
// As chapas da Arca (relatório §286): a cor do kit com o desenho de uma foto de chapa pintada (CC0, a mesma da
// sonda, `assets/armaduras/texturas`) projetada pelos três eixos no espaço do modelo, sem UV; os frisos das placas
// do casco, com o tom de cada placa variando um pouco; e, na folha dourada (`folha`), o amassado do isolamento.
// `cilindro`: os frisos correm em volta do eixo Z (a ponte, o tanque), e não pelos três planos.

uniform vec4 cor : source_color = vec4(0.74, 0.75, 0.77, 1.0);
uniform float metalico = 0.35;
uniform float aspero = 0.55;
uniform sampler2D tex_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_asp : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float escala = 0.45;  // quantas vezes a foto cabe numa unidade (10 m)
uniform float detalhe = 0.35;  // o quanto o desenho da foto escurece e clareia a cor
uniform float relevo = 0.6;
uniform float cor_media = 0.0456;  // o brilho médio da foto, linear (o mesmo da pele da sonda, §248)
uniform float asp_media = 0.2845;  // a aspereza média dela
uniform vec2 painel = vec2(1.2, 1.65);  // as placas: ao longo do Z e de través
uniform float friso = 0.05;  // a largura do friso entre as placas
uniform float friso_escuro = 0.45;
uniform float variacao = 0.07;  // o tom de cada placa
uniform bool cilindro = false;
uniform bool folha = false;

varying vec3 p_obj;
varying vec3 n_obj;

void vertex() {
	p_obj = VERTEX;
	n_obj = NORMAL;
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float amassado(vec3 p) {
	return ruido(p) * 0.65 + ruido(p * 2.7 + 13.1) * 0.35;
}

// o friso numa projeção: 1 no friso, 0 na placa; `id` é o sorteio da placa
float frisos(vec2 uv, out float id) {
	vec2 c = uv / painel;
	c.x += floor(c.y) * 0.5;  // (as placas desencontradas, como tijolos)
	vec2 f = fract(c);
	vec2 d = min(f, 1.0 - f) * painel;
	float m = min(d.x, d.y);
	float aa = fwidth(m) * 1.2 + 0.0001;
	id = hash2(floor(c));
	return 1.0 - smoothstep(friso * 0.5, friso * 0.5 + aa, m);
}

void fragment() {
	vec3 n = normalize(n_obj);
	vec3 w = pow(abs(n), vec3(6.0));
	w /= (w.x + w.y + w.z);
	vec3 p = p_obj * escala;
	// a foto pelos três eixos
	const vec3 L = vec3(0.2126, 0.7152, 0.0722);
	float lum = dot(texture(tex_cor, p.zy).rgb, L) * w.x + dot(texture(tex_cor, p.xz).rgb, L) * w.y
		+ dot(texture(tex_cor, p.xy).rgb, L) * w.z;
	float asp = texture(tex_asp, p.zy).r * w.x + texture(tex_asp, p.xz).r * w.y + texture(tex_asp, p.xy).r * w.z;
	vec3 tx = texture(tex_nor, p.zy).xyz * 2.0 - 1.0;
	vec3 ty = texture(tex_nor, p.xz).xyz * 2.0 - 1.0;
	vec3 tz = texture(tex_nor, p.xy).xyz * 2.0 - 1.0;
	tx.xy *= relevo;
	ty.xy *= relevo;
	tz.xy *= relevo;
	// (a mistura "whiteout": cada normal da foto no espaço do modelo)
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	vec3 nb = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
	// os frisos das placas
	float id = 0.0;
	float l = 0.0;
	if (cilindro) {
		float r = length(p_obj.xy);
		l = frisos(vec2(p_obj.z, atan(p_obj.y, p_obj.x) * r), id);
	} else {
		float ix;
		float iy;
		float iz;
		float lx = frisos(vec2(p_obj.z, p_obj.y), ix);
		float ly = frisos(vec2(p_obj.z, p_obj.x), iy);
		float lz = frisos(vec2(p_obj.x, p_obj.y), iz);
		l = lx * w.x + ly * w.y + lz * w.z;
		id = ix * w.x + iy * w.y + iz * w.z;
	}
	vec3 c = cor.rgb * mix(1.0, clamp(lum / cor_media, 0.0, 2.5), detalhe);
	c *= 1.0 + (id - 0.5) * 2.0 * variacao;
	float a = clamp(aspero * mix(1.0, asp / asp_media, detalhe) + (id - 0.5) * 0.12, 0.05, 1.0);
	if (folha) {
		// o isolamento dourado: amassado, com o brilho mudando de dobra em dobra
		vec3 q = p_obj * 2.2;
		float h0 = amassado(q);
		float e = 0.08;
		vec3 g = vec3(amassado(q + vec3(e, 0, 0)) - h0, amassado(q + vec3(0, e, 0)) - h0, amassado(q + vec3(0, 0, e)) - h0) / e;
		g -= n * dot(g, n);
		nb = normalize(nb - g * 0.18);
		c *= 0.72 + 0.55 * h0;
		a = mix(0.16, 0.42, ruido(q * 1.7));
	}
	c = mix(c, c * (1.0 - friso_escuro), l);
	a = mix(a, min(a + 0.25, 1.0), l * step(0.001, friso_escuro));
	ALBEDO = c;
	METALLIC = metalico;
	ROUGHNESS = a;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nb, 0.0)).xyz);
}
