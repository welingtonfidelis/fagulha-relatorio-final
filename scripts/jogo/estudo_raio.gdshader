// O raio do escâner estudando um lugar (doc §51): uma pirâmide aberta do cano da luva até a janela que varre o
// objeto. UV.x dá a volta (0 a 4, um lado por unidade) e UV.y vai da mão (0) ao objeto (1). A grade corre da mão
// para o objeto, e as quatro arestas brilham mais.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float forca = 1.0;
uniform float celulas_volta = 4.0;  // linhas ao longo, por lado
uniform float celulas_comp = 7.0;  // anéis da mão ao objeto

float grade(vec2 p, float largura) {
	vec2 g = abs(fract(p) - 0.5);
	vec2 d = fwidth(p) * 1.2;
	vec2 l = smoothstep(vec2(0.5) - largura - d, vec2(0.5) - largura, g);
	return max(l.x, l.y);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float linhas = grade(vec2(u * celulas_volta, v * celulas_comp - TIME * 2.6), 0.025);
	float aresta = 1.0 - smoothstep(0.0, 0.03, abs(fract(u + 0.5) - 0.5));
	float pisca = 0.85 + 0.15 * sin(TIME * 37.0 + v * 9.0);
	float a = (0.035 + 0.32 * linhas + 0.5 * aresta) * smoothstep(0.0, 0.15, v) * (0.5 + 0.5 * v) * pisca;
	ALBEDO = cor.rgb * forca * 1.6;
	ALPHA = clamp(a * forca, 0.0, 1.0);
}
