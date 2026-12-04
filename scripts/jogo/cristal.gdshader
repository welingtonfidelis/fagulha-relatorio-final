shader_type spatial;
// O metal das jazidas (doc §32): cristal escuro e liso, com a borda acesa (de lado brilha mais) e um pulso lento.
render_mode specular_schlick_ggx;

uniform vec4 cor : source_color = vec4(0.3, 0.42, 0.55, 1.0);
uniform vec4 brilho : source_color = vec4(0.3, 0.65, 1.0, 1.0);
uniform float forca = 1.0;

varying vec3 pm;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float pulso = 0.75 + 0.25 * sin(TIME * 1.4 + pm.x * 0.7 + pm.z * 0.5);
	ALBEDO = cor.rgb;
	METALLIC = 0.7;
	ROUGHNESS = 0.14;
	EMISSION = brilho.rgb * forca * (0.15 + 1.1 * fr) * pulso;
}
