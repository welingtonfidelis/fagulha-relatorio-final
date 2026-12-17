shader_type spatial;
// O fundo das tocas no salão da gruta do cofre (relatório §349): o escuro de um túnel que segue, preto no meio e
// pardo nas bordas, onde ele encontra a rocha.
render_mode unshaded, cull_back, shadows_disabled;

uniform vec3 borda : source_color = vec3(0.07, 0.035, 0.025);

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;  // 0 no alto, 1 no chão
	float fundo = (1.0 - smoothstep(0.45, 1.0, x)) * smoothstep(0.0, 0.55, y);
	ALBEDO = mix(borda, vec3(0.0), fundo);
}
