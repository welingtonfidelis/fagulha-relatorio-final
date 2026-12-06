// A asa do zumbidor (doc §28): membrana fina, meio transparente, com o brilho das nervuras. Mesmo dado livre do
// corpo: INSTANCE_CUSTOM = (golpe levado, espécie, morto, tom).
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;

uniform vec3 cor : source_color = vec3(0.5, 0.33, 0.12);

varying vec4 v_dado;
varying float v_perto;

void vertex() {
	v_dado = INSTANCE_CUSTOM;
	// perto da câmera a asa some aos poucos (doc §107, a G10): numa foto, uma asa tapava a tela
	vec3 centro = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	v_perto = smoothstep(0.6, 1.6, distance(centro, CAMERA_POSITION_WORLD));
}

void fragment() {
	float morto = v_dado.z;
	ALBEDO = cor * (0.85 + 0.3 * v_dado.w) * mix(1.0, 0.45, morto);
	// a asa grande (§29) deitada para o sol virava um espelho branco: o brilho é contido, e a asa morta é fosca
	ROUGHNESS = mix(0.3, 0.75, morto);
	SPECULAR = mix(0.5, 0.15, morto);
	RIM = mix(0.35, 0.0, morto);
	RIM_TINT = 0.3;
	ALPHA = mix(0.45, 0.8, morto) * v_perto;
	EMISSION = vec3(1.0, 0.55, 0.25) * v_dado.x * 0.5;
}
