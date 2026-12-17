shader_type spatial;
// Os veios acesos da gruta do cofre (relatório §349): as rachaduras de resina no chão e no teto, com a brasa no meio
// e a borda escura. A brasa corre pelo comprido (UV.y, em metros) para o fundo do salão; a colônia acordada
// (`acorda`, o estudo do cofre) corre e brilha mais.
render_mode unshaded, cull_back, shadows_disabled;

uniform vec3 brasa : source_color = vec3(1.0, 0.42, 0.12);
uniform vec3 escuro : source_color = vec3(0.09, 0.035, 0.02);
uniform float acorda = 0.0;

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float miolo = 1.0 - smoothstep(0.05, 0.6, x);
	float onda = 0.5 + 0.5 * sin(UV.y * 0.45 - TIME * (1.1 + 2.2 * acorda));
	float forca = mix(0.5, 1.0, onda) * mix(1.0, 2.0, acorda);
	ALBEDO = mix(escuro, brasa * forca * 1.5, miolo);
}
