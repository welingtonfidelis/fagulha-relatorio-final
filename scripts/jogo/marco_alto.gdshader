shader_type spatial;
// Os marcos em alta (relatório §238–§239): o modelo denso do Blender (tools/ossada_alta.py, tools/kit_alta.py) vestido
// com texturas de foto (CC0, assets/lugares/texturas), projetadas pelos três eixos no espaço do modelo, sem UV, como a
// caixa do Blender que fez a folha. Cada pele (scripts/jogo/peles_alto.gd) junta quatro texturas; a cor dos vértices
// traz as máscaras feitas no Blender:
//   R: a mistura das duas do corpo (a `b` onde o ruído grande sobe);
//   G: a terceira, as manchas (o osso encardido, o musgo, o limo, a geada);
//   B: a oclusão (a sombra de contato);
//   A: a do pé (a areia, a lama, a neve), na cor do chão do planeta.
// Cada textura é tingida pela cor do jogo: o brilho dela dividido pela média (o desenho em volta de 1) vezes a cor.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_a_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_a_r : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_pe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_pe_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float escala_a = 0.22; // vezes por metro
uniform float escala_b = 0.3;
uniform float escala_c = 0.22;
uniform float escala_pe = 0.5;
uniform float media_a = 0.6;
uniform float media_b = 0.6;
uniform float media_c = 0.6;
uniform float media_pe = 0.45;
uniform vec4 cor_a : source_color = vec4(0.85, 0.8, 0.69, 1.0);
uniform vec4 cor_b : source_color = vec4(0.79, 0.72, 0.59, 1.0);
uniform vec4 cor_c : source_color = vec4(0.65, 0.54, 0.4, 1.0);
uniform vec4 cor_pe : source_color = vec4(0.65, 0.4, 0.25, 1.0);
uniform float contraste_a = 1.3;
uniform float contraste_b = 1.5;
uniform float contraste_c = 1.2;
uniform float contraste_pe = 1.0;
uniform float clareia = 1.0; // o brilho do corpo todo (a luz do jogo não é a do Cycles)
uniform float relevo = 1.0; // a força do relevo das texturas
uniform float oclusao = 1.0;
uniform float aspero_escala = 1.0; // a aspereza da textura `a` vezes isto (a quitina, o gelo: mais lisos)
uniform float aspero_pe = 0.95;
uniform float morto = 0.0; // o ninho caído (relatório §243): tudo carvão

varying vec3 po;
varying vec3 no;

void vertex() {
	po = VERTEX;
	no = NORMAL;
}

const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);

vec3 tri(sampler2D t, vec3 p, vec3 w, float s) {
	return texture(t, p.zy * s).rgb * w.x + texture(t, p.xz * s).rgb * w.y + texture(t, p.xy * s).rgb * w.z;
}

// o relevo da textura nos três eixos, juntado pela normal (o "whiteout" do Ben Golus), no espaço do modelo; o z de
// cada amostra é refeito do xy (a normal comprimida só guarda dois canais)
vec3 tri_n(sampler2D t, vec3 p, vec3 n, vec3 w, float s, float forca) {
	vec2 ax = (texture(t, p.zy * s).rg * 2.0 - 1.0) * forca;
	vec2 ay = (texture(t, p.xz * s).rg * 2.0 - 1.0) * forca;
	vec2 az = (texture(t, p.xy * s).rg * 2.0 - 1.0) * forca;
	vec3 tx = vec3(ax, sqrt(max(0.0, 1.0 - dot(ax, ax))));
	vec3 ty = vec3(ay, sqrt(max(0.0, 1.0 - dot(ay, ay))));
	vec3 tz = vec3(az, sqrt(max(0.0, 1.0 - dot(az, az))));
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}

void fragment() {
	vec3 n = normalize(no);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	// presa entre 0 e 1: com MSAA a cor de um triângulo fino é lida fora dele (doc §40.1)
	vec4 cv = clamp(COLOR, 0.0, 1.0);
	float la = dot(tri(tex_a, po, w, escala_a), LUM) / media_a;
	float lb = dot(tri(tex_b, po, w, escala_b), LUM) / media_b;
	float lc = dot(tri(tex_c, po, w, escala_c), LUM) / media_c;
	float lp = dot(tri(tex_pe, po, w, escala_pe), LUM) / media_pe;
	vec3 corpo = mix(pow(la, contraste_a) * cor_a.rgb, pow(lb, contraste_b) * cor_b.rgb, cv.r);
	corpo = mix(corpo, pow(lc, contraste_c) * cor_c.rgb, cv.g) * clareia;
	vec3 pe = pow(lp, contraste_pe) * cor_pe.rgb;
	float s = cv.a;
	ALBEDO = mix(mix(corpo, pe, s) * mix(1.0, cv.b, oclusao), vec3(0.03, 0.024, 0.02), morto * 0.9);
	ROUGHNESS = mix(mix(clamp(tri(tex_a_r, po, w, escala_a).r * aspero_escala, 0.0, 1.0), aspero_pe, s), 0.95, morto);
	SPECULAR = 0.4;
	vec3 na = tri_n(tex_a_n, po, n, w, escala_a, relevo);
	vec3 np = tri_n(tex_pe_n, po, n, w, escala_pe, relevo);
	vec3 nm = normalize(mix(na, np, s));
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(nm, 0.0))).xyz);
}
