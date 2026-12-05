shader_type spatial;
// A resina dos lugares (doc §51): âmbar meio transparente e liso, que deixa ver os insetos presos; de lado fica mais
// fechada (a borda), e por dentro brilha um pouco, devagar. A cor dos vértices (a oclusão) escurece as dobras.
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 cor : source_color = vec4(0.44, 0.17, 0.02, 1.0);
uniform float alfa = 0.55;

varying vec3 pw;

void vertex() {
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float ao = clamp(COLOR.r, 0.0, 1.0);
	ALBEDO = cor.rgb * mix(0.5, 1.0, ao);
	ALPHA = mix(alfa, 0.97, fr);
	ROUGHNESS = 0.05;
	SPECULAR = 0.75;
	EMISSION = cor.rgb * (0.06 + 0.18 * fr) * (0.85 + 0.15 * sin(TIME * 0.6 + pw.x * 0.8 + pw.z * 0.5));
}
