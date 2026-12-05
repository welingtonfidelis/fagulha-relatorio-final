shader_type spatial;
// A marca que flutua em cima de um lugar de pesquisa não lido (doc §51): um losango aceso com um miolo, virado para
// a câmera, que sobe e desce devagar. De longe ele mantém um tamanho de tela que dá para ler, e a névoa não o apaga.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;

uniform vec4 cor : source_color = vec4(0.5, 0.92, 1.0, 1.0);
uniform float tam = 1.3; // m, de perto
uniform float pixel = 0.016; // o tamanho mínimo, em fração da distância (uns 20 px numa tela de 1080)
instance uniform float forca = 1.0;
instance uniform float fase = 0.0;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float d = max(length(CAMERA_POSITION_WORLD - base), 0.01);
	float s = max(tam, d * pixel);
	vec3 dir = INV_VIEW_MATRIX[0].xyz;
	vec3 cima = INV_VIEW_MATRIX[1].xyz;
	base.y += sin(TIME * 1.3 + fase) * 0.25 + s * 0.6;
	VERTEX = base + (dir * (UV.x - 0.5) + cima * (0.5 - UV.y)) * s;
}

float losango(vec2 p, float r) {
	return abs(p.x) + abs(p.y) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y *= 0.8;
	float fora = losango(p, 0.78);
	float contorno = 1.0 - smoothstep(0.0, 0.07, abs(fora));
	float pulso = 0.5 + 0.5 * sin(TIME * 2.2 + fase);
	float miolo = 1.0 - smoothstep(-0.02, 0.03, losango(p, 0.26 + 0.06 * pulso));
	float brilho = exp(-max(fora, 0.0) * 9.0) * 0.35 * step(0.0, fora);
	float a = max(max(contorno, miolo * 0.9), brilho);
	ALBEDO = cor.rgb * (1.2 + 0.4 * pulso);
	ALPHA = clamp(a * forca, 0.0, 1.0);
}
