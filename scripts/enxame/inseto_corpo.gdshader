// O corpo dos insetos (doc §28): as peças vêm do Blender (tools/insetos.py) com a cor da casca nos vértices; o
// C++ monta cada peça e escreve o dado livre do MultiMesh:
// INSTANCE_CUSTOM = (golpe levado 0..1, espécie, morto 0/1, tom 0..1).
// `tipo` diz o material da superfície: 0 a casca (quitina), 1 as frestas acesas (brasa), 2 o ácido do cuspidor.
shader_type spatial;
render_mode cull_back;

uniform int tipo = 0;
uniform vec3 brasa : source_color = vec3(1.0, 0.36, 0.06);
uniform vec3 acido : source_color = vec3(0.35, 1.0, 0.15);

varying float v_golpe;
varying float v_morto;
varying float v_tom;

void vertex() {
	v_golpe = INSTANCE_CUSTOM.x;
	v_morto = INSTANCE_CUSTOM.z;
	v_tom = INSTANCE_CUSTOM.w;
}

void fragment() {
	// cada bicho com um tom um pouco diferente, para a massa não parecer carimbada
	float t = v_tom - 0.5;
	if (tipo == 0) {
		// a cor dos vértices chega em sRGB (o importador converte a do Blender); o ALBEDO quer linear
		vec3 c = clamp(COLOR.rgb, 0.0, 1.0);
		c = mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
		c *= 1.0 + t * 0.35;
		c = mix(c, c.gbr, abs(t) * 0.08);
		ALBEDO = c;
		ROUGHNESS = 0.38;
		SPECULAR = 0.55;
		CLEARCOAT = 0.45;
		CLEARCOAT_ROUGHNESS = 0.22;
		RIM = 0.25;
		RIM_TINT = 0.6;
	} else if (tipo == 1) {
		ALBEDO = vec3(0.08, 0.03, 0.01);
		ROUGHNESS = 0.5;
		float pulso = 0.8 + 0.2 * sin(TIME * 2.3 + v_tom * 40.0);
		EMISSION = brasa * 3.2 * pulso * (1.0 - 0.92 * v_morto);
	} else {
		ALBEDO = vec3(0.1, 0.28, 0.05);
		ROUGHNESS = 0.16;
		SPECULAR = 0.8;
		EMISSION = acido * (1.0 + 0.25 * sin(TIME * 3.0 + v_tom * 20.0)) * (1.0 - 0.85 * v_morto);
	}
	// (o golpe levado acendia o bicho de laranja por um instante, doc §28; tirado a pedido, doc §53: o acerto se
	// vê pela gosma da §49. O `v_golpe` segue chegando, sem uso.)
	if (v_morto > 0.5) {
		ALBEDO *= 0.5;
		ROUGHNESS = 0.7;
		CLEARCOAT = 0.0;
	}
}
