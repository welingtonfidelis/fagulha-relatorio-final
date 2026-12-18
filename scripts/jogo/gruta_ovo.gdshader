shader_type spatial;
// Os casulos da colônia, dentro dos túneis dos cortes (relatório §351): a casca escura e molhada, que brilha no farol
// da sonda, o miolo morno aparecendo pouco no meio, a rede de veias e o pulso de cada um no seu tempo
// (INSTANCE_CUSTOM.r). A colônia acordada (`acorda`, o estudo do cofre) pulsa mais forte.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 casca : source_color = vec3(0.13, 0.065, 0.04);
uniform vec3 miolo : source_color = vec3(0.36, 0.15, 0.06);
uniform vec3 brasa : source_color = vec3(0.85, 0.32, 0.09);
uniform float acorda = 0.0;

varying float fase;
varying vec3 l_pos;

void vertex() {
	fase = INSTANCE_CUSTOM.r * 6.2832;
	l_pos = VERTEX;
}

void fragment() {
	float frente = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float pulso = 0.62 + 0.38 * sin(TIME * (1.0 + 1.8 * acorda) + fase);

	// Veias celulares orgânicas torcidas no espaço local do ovo (zero linhas retas)
	vec3 q = l_pos * 7.5 + vec3(sin(l_pos.y * 5.0 + fase), cos(l_pos.z * 5.0), sin(l_pos.x * 5.0));
	float r1 = abs(sin(q.x + 0.7 * cos(q.y * 1.2 + fase)) + cos(q.z - 0.6 * sin(q.y)));
	float r2 = abs(cos(q.y * 1.1 + 0.8 * sin(q.z + fase)) - sin(q.x * 1.3));
	float veia = 1.0 - smoothstep(0.06, 0.36, min(r1, r2));

	// Centro translúcido aceso, borda de casca caramelizada mais escura
	float translucido = pow(frente, 1.45);
	float brilho = (0.05 + 0.95 * pow(translucido, 2.0)) * pulso * mix(0.35, 1.6, acorda);

	ALBEDO = mix(casca, miolo, translucido * (1.0 - 0.55 * veia));
	EMISSION = brasa * brilho * (1.0 - 0.8 * veia) * 0.5;
	ROUGHNESS = mix(0.16, 0.5, veia);
	SPECULAR = 0.60;
}
