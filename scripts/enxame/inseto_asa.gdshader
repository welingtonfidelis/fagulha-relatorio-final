// A asa do zumbidor (doc §28): membrana fina, meio transparente, com o brilho das nervuras. Mesmo dado livre do
// corpo: INSTANCE_CUSTOM = (golpe levado, espécie, morto, tom).
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;

uniform vec3 cor : source_color = vec3(0.5, 0.33, 0.12);

varying vec4 v_dado;

void vertex() {
	v_dado = INSTANCE_CUSTOM;
}

void fragment() {
	float morto = v_dado.z;
	ALBEDO = cor * (0.85 + 0.3 * v_dado.w);
	ROUGHNESS = 0.18;
	SPECULAR = 0.9;
	RIM = 0.6;
	RIM_TINT = 0.3;
	ALPHA = mix(0.45, 0.8, morto);
	EMISSION = vec3(1.0, 0.55, 0.25) * v_dado.x * 0.5;
}
