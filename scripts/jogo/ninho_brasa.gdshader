shader_type spatial;
// A brasa dos ninhos em alta (relatório §243, tools/ninhos_alta.py): as bocas, as veias e os sacos de ovos. Escura de
// dia, com uma brasa fraca; o `Ninhos` acorda (`brilho`, 0 dormindo e 1 soltando a horda) e queima (`morto`), com a
// mesma conta do ninho.gdshader.

uniform vec3 brilho_cor : source_color = vec3(1.0, 0.38, 0.12);
uniform vec3 escuro : source_color = vec3(0.07, 0.03, 0.025);
uniform float brilho = 0.12;
uniform float morto = 0.0;

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float pulso = 0.65 + 0.35 * sin(TIME * 3.2 + w_pos.x * 0.35 + w_pos.z * 0.27 + w_pos.y * 0.5);
	// dormindo, só uma brasa; acordado, acende de vez (a curva guarda o brilho forte para a horda)
	float aceso = 0.02 + 3.4 * pow(brilho, 1.6) * pulso;
	ALBEDO = escuro * (1.0 - morto * 0.4);
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
	EMISSION = brilho_cor * aceso * (1.0 - morto);
}
