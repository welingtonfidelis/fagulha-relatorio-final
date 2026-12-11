shader_type spatial;
// O gelo liso dos lagos do gelo (o mesmo do StandardMaterial3D de antes), com os furos nas crateras das bocas dos
// ninhos: a cratera desce abaixo do nível dos lagos, e o gelo tampava a boca da toca (relatório §243).

uniform vec3 cor : source_color = vec3(0.62, 0.78, 0.9);
uniform vec4 furos[12]; // x, z, raio², 0
uniform int n_furos = 0;

#include "res://scripts/mundo/fendas.gdshaderinc"

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (na_fenda(w_pos.xz)) {
		discard;
	}
	for (int i = 0; i < n_furos; i++) {
		vec2 d = w_pos.xz - furos[i].xy;
		if (dot(d, d) < furos[i].z) {
			discard;
		}
	}
	ALBEDO = cor;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	CLEARCOAT = 0.8;
	CLEARCOAT_ROUGHNESS = 0.5;
}
