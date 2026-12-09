shader_type spatial;
// O chão dos lugares dos biomas (docs/VISUAL-LUGARES.md §10, `tools/lugares_glb.py`): as manchas e os regos deitados
// no relevo (`LugaresVisual.deitar`). A cor dos vértices é a razão, na luz linear, entre a cor da mancha e o chão da
// folha, dividida por `escala` (relatório §213): a mancha tinge o chão do planeta (`base`), mais escura ou mais clara,
// até `escala` vezes ele. O alfa dos vértices some na borda. Puxado `puxa` m para
// a câmera, acima do relevo fino do Terrain3D (como as marcas de bala, `mancha.gdshader`).
// A água pintada (`agua`, as poças e os regos, relatório §214) brilha como a água dos lagos: as mesmas marolas, os
// anéis da chuva e o reflexo; o que a folha afunda nela (a ossada, os monólitos, a nave) fica cortado no espelho.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base : source_color = vec4(0.6, 0.4, 0.28, 1.0);
uniform float puxa = 0.16;
uniform float escala = 12.0;  // o `CHAO_ESCALA` de tools/lugares_glb.py
uniform float aspero = 0.95;
uniform vec4 brilho : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float brilho_forca = 0.0;
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float agua = 0.0;
uniform float chuva = 0.0;

#include "res://scripts/mundo/agua_ondas.gdshaderinc"

varying vec3 pw;

void vertex() {
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v += normalize(-v) * min(puxa, length(v) * 0.5);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	// presa entre 0 e 1: com MSAA a cor de um triângulo fino é lida fora dele (doc §40.1)
	vec4 cv = clamp(COLOR, 0.0, 1.0);
	float n = texture(ruido, pw.xz * 0.35).r;
	ALBEDO = min(base.rgb * cv.rgb * escala, vec3(1.0)) * (0.92 + 0.16 * n);
	// a borda some com um pouco de ruído (não um círculo liso)
	ALPHA = clamp(cv.a * (1.15 - 0.3 * n), 0.0, 1.0);
	ROUGHNESS = aspero;
	SPECULAR = 0.3;
	if (agua > 0.5) {
		vec2 p = pw.xz;
		float e = 0.15;
		float h0 = ondas(p);
		vec2 grad = vec2(ondas(p + vec2(e, 0.0)) - h0, ondas(p + vec2(0.0, e)) - h0) / e;
		if (chuva > 0.0) {
			vec2 q = p * 1.6;
			float a0 = aneis(q);
			grad += vec2(aneis(q + vec2(0.05, 0.0)) - a0, aneis(q + vec2(0.0, 0.05)) - a0) * 8.0 * chuva;
		}
		vec3 n_mundo = normalize(vec3(-grad.x * 0.35, 1.0, -grad.y * 0.35));
		NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
		ALBEDO *= 0.8;  // (a água escurece o fundo; o brilho vem do reflexo)
		ROUGHNESS = 0.06;
		SPECULAR = 0.55;
	}
	EMISSION = brilho.rgb * brilho_forca;
}
