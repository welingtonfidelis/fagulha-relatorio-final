// A grade do escâner por cima do lugar estudado (doc §51), como `material_overlay` em cada malha dele: quadrados
// no espaço do mundo (projetados pelo lado de cada face), fracos no objeto inteiro e fortes numa faixa que sobe e
// desce. O que já foi lido (`progresso`) fica com a grade um pouco mais acesa.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float forca = 1.0;
uniform float escala = 2.6;  // quadrados por metro
uniform float faixa_y = 0.0;  // a altura do meio da faixa (mundo)
uniform float faixa_larg = 0.55;
uniform float progresso = 0.0;

varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float linhas(vec2 p) {
	vec2 g = abs(fract(p) - 0.5);
	vec2 d = fwidth(p) * 1.3;
	vec2 l = smoothstep(vec2(0.5) - 0.04 - d, vec2(0.5) - 0.04, g);
	return max(l.x, l.y);
}

void fragment() {
	vec3 n = abs(normal_mundo);
	n /= max(n.x + n.y + n.z, 0.001);
	vec3 p = mundo * escala;
	float g = linhas(p.yz) * n.x + linhas(p.xz) * n.y + linhas(p.xy) * n.z;
	float faixa = 1.0 - smoothstep(0.0, faixa_larg, abs(mundo.y - faixa_y));
	float borda = 1.0 - smoothstep(0.0, 0.06, abs(mundo.y - faixa_y));
	float a = g * (0.10 + 0.25 * progresso + 0.9 * faixa) + faixa * 0.07 + borda * 0.35;
	ALBEDO = cor.rgb * 1.5;
	ALPHA = clamp(a * forca, 0.0, 1.0);
}
