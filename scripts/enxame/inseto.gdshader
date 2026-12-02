// O inseto do enxame (doc §20.3). Uma instância do MultiMesh por inseto; o C++ escreve o dado livre:
// INSTANCE_CUSTOM = (fase das patas em voltas, golpe 0..1, espécie, morto 0/1).
// A malha (InsetoMalha) traz no UV2 a pata e o peso, e no UV.x o tom da peça.
shader_type spatial;
render_mode cull_back;

uniform vec3 casco : source_color = vec3(0.075, 0.06, 0.05);
uniform vec3 placa : source_color = vec3(0.32, 0.24, 0.14);
uniform vec3 olho : source_color = vec3(1.0, 0.32, 0.08);
uniform float passada = 0.3; // quanto o pé vai para a frente e para trás (m)
uniform float ergue = 0.2; // quanto o pé sobe no passo (m)

varying float v_tom;
varying float v_golpe;
varying float v_morto;

void vertex() {
	float pata = UV2.x;
	float peso = UV2.y;
	v_tom = UV.x;
	v_golpe = INSTANCE_CUSTOM.y;
	v_morto = INSTANCE_CUSTOM.w;
	if (pata >= 0.0) {
		if (v_morto > 0.5) {
			// Morto: as patas se encolhem para o corpo.
			VERTEX.x *= 1.0 - 0.5 * peso;
			VERTEX.y += 0.3 * peso;
		} else {
			// Tripé: as patas 0, 2 e 4 vão juntas; 1, 3 e 5, meia volta depois.
			float t = INSTANCE_CUSTOM.x * TAU + mod(pata, 2.0) * PI;
			VERTEX.z += sin(t) * passada * peso;
			VERTEX.y += max(0.0, cos(t)) * ergue * peso * peso;
		}
	}
	if (v_morto > 0.5) {
		// De barriga para cima.
		VERTEX = vec3(-VERTEX.x, 0.62 - VERTEX.y, VERTEX.z);
		NORMAL = vec3(-NORMAL.x, -NORMAL.y, NORMAL.z);
	}
}

void fragment() {
	vec3 cor = mix(casco, placa, clamp(v_tom, 0.0, 1.0));
	cor *= 1.0 + min(v_tom, 0.0) * 0.6;
	ALBEDO = cor * COLOR.rgb;
	ROUGHNESS = 0.32;
	SPECULAR = 0.6;
	if (v_tom > 1.5) {
		ALBEDO = vec3(0.02);
		EMISSION = olho * 3.0 * (1.0 - v_morto);
	}
	EMISSION += vec3(1.0, 0.55, 0.25) * v_golpe * 0.7;
	if (v_morto > 0.5) {
		ALBEDO *= 0.55;
		ROUGHNESS = 0.6;
	}
}
