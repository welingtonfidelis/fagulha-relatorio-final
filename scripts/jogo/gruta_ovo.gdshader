shader_type spatial;
// Os casulos da colônia na gruta do cofre (relatório §349): a casca escura e molhada, a brasa de dentro aparecendo
// mais no meio (onde a casca está de frente), as veias escuras pelo comprido e o pulso de cada um no seu tempo
// (INSTANCE_CUSTOM.r). A colônia acordada (`acorda`, o estudo do cofre) pulsa mais rápido e mais forte.
render_mode cull_back;

uniform vec3 casca : source_color = vec3(0.2, 0.08, 0.035);
uniform vec3 brasa : source_color = vec3(1.0, 0.45, 0.12);
uniform float acorda = 0.0;

varying float fase;
varying vec3 l_pos;

void vertex() {
	fase = INSTANCE_CUSTOM.r * 6.2832;
	l_pos = VERTEX;
}

void fragment() {
	float frente = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float pulso = 0.5 + 0.5 * sin(TIME * (1.0 + 1.8 * acorda) + fase);
	float veia = smoothstep(0.86, 0.98, abs(sin(atan(l_pos.z, l_pos.x) * 3.0 + l_pos.y * 2.4 + fase)));
	float brilho = pow(frente, 1.4) * mix(0.3, 1.0, pulso) * mix(0.8, 2.4, acorda);
	ALBEDO = casca;
	EMISSION = brasa * brilho * (1.0 - 0.8 * veia) * 1.3;
	ROUGHNESS = 0.32;
	SPECULAR = 0.45;
}
