shader_type spatial;
// O chão dos lugares dos biomas (docs/VISUAL-LUGARES.md §10, `tools/lugares_glb.py`): as manchas e os regos deitados
// no relevo (`LugaresVisual.deitar`). A cor dos vértices é relativa ao chão da folha (0,5 é a cor do chão do planeta,
// `base`): a mancha tinge o chão, mais escura ou mais clara. O alfa dos vértices some na borda. Puxado `puxa` m para
// a câmera, acima do relevo fino do Terrain3D (como as marcas de bala, `mancha.gdshader`).
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base : source_color = vec4(0.6, 0.4, 0.28, 1.0);
uniform float puxa = 0.16;
uniform float aspero = 0.95;
uniform vec4 brilho : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float brilho_forca = 0.0;
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;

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
	ALBEDO = base.rgb * cv.rgb * 2.0 * (0.92 + 0.16 * n);
	// a borda some com um pouco de ruído (não um círculo liso)
	ALPHA = clamp(cv.a * (1.15 - 0.3 * n), 0.0, 1.0);
	ROUGHNESS = aspero;
	SPECULAR = 0.3;
	EMISSION = brilho.rgb * brilho_forca;
}
