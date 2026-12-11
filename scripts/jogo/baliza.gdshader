shader_type spatial;
// A luz das balizas das trilhas da base (relatório §247): acende em fila, da jazida para a tremonha. A fase de cada
// baliza vem no INSTANCE_CUSTOM.r (o quanto ela está longe da tremonha).
render_mode specular_disabled;

uniform vec3 cor : source_color = vec3(0.35, 0.8, 1.0);
uniform float forca = 10.0;
uniform float ritmo = 0.45;

varying float fase;

void vertex() {
	fase = INSTANCE_CUSTOM.r;
}

void fragment() {
	float t = fract(TIME * ritmo + fase);
	float pisca = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.06, 0.28, t));
	ALBEDO = cor * 0.12;
	ROUGHNESS = 0.4;
	EMISSION = cor * (0.8 + pisca * forca);
}
