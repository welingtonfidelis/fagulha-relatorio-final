// O inseto do enxame (doc §20.3). Uma instância do MultiMesh por inseto; o C++ escreve o dado livre:
// INSTANCE_CUSTOM = (fase das patas em voltas, golpe 0..1, espécie, morto 0/1).
// A malha (InsetoMalha) traz no UV2 a pata e o peso, e no UV.x o tom da peça. As asas (pata 6 e 7) batem aqui.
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
varying float v_esp;

void vertex() {
	float pata = UV2.x;
	float peso = UV2.y;
	v_tom = UV.x;
	v_golpe = INSTANCE_CUSTOM.y;
	v_esp = INSTANCE_CUSTOM.z;
	v_morto = INSTANCE_CUSTOM.w;
	if (pata > 5.5) {
		// Asa: gira em volta da junta, no eixo do corpo. Morto, fica dobrada para trás.
		float lado = pata < 6.5 ? 1.0 : -1.0;
		float a = v_morto > 0.5 ? -0.5 : sin(TIME * 70.0 + INSTANCE_CUSTOM.x * 13.0) * 0.8 + 0.2;
		vec2 p = VERTEX.xy - vec2(0.07 * lado, 0.66);
		float ca = cos(a * lado);
		float sa = sin(a * lado);
		VERTEX.xy = vec2(p.x * ca - p.y * sa, p.x * sa + p.y * ca) + vec2(0.07 * lado, 0.66);
	} else if (pata >= 0.0) {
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
	// Cada espécie com a sua cor, para ser lida no meio da massa (doc §12.1).
	vec3 c_casco = casco;
	vec3 c_placa = placa;
	if (v_esp > 0.5 && v_esp < 1.5) {
		c_casco = vec3(0.085, 0.08, 0.035); // saltador: oliva
		c_placa = vec3(0.34, 0.33, 0.1);
	} else if (v_esp > 1.5 && v_esp < 2.5) {
		c_casco = vec3(0.045, 0.035, 0.025); // zumbidor: âmbar e preto
		c_placa = vec3(0.66, 0.42, 0.06);
	} else if (v_esp > 2.5 && v_esp < 3.5) {
		c_casco = vec3(0.03, 0.035, 0.045); // couraçado: preto azulado, escudo cor de osso
		c_placa = vec3(0.42, 0.38, 0.3);
	} else if (v_esp > 3.5 && v_esp < 4.5) {
		c_casco = vec3(0.16, 0.14, 0.09); // cuspidor: pardo pálido
		c_placa = vec3(0.3, 0.32, 0.12);
	}
	vec3 cor = mix(c_casco, c_placa, clamp(v_tom, 0.0, 1.0));
	cor *= 1.0 + min(v_tom, 0.0) * 0.6;
	ALBEDO = cor * COLOR.rgb;
	ROUGHNESS = 0.32;
	SPECULAR = 0.6;
	if (v_tom > 3.5) {
		// O ácido aceso do cuspidor (o saco e a boca); morto, apaga quase todo.
		ALBEDO = vec3(0.1, 0.26, 0.05);
		ROUGHNESS = 0.18;
		SPECULAR = 0.8;
		EMISSION = vec3(0.35, 0.95, 0.12) * (1.1 - 0.9 * v_morto);
	} else if (v_tom > 2.5) {
		// Asa: fina e brilhante.
		ALBEDO = vec3(0.5, 0.46, 0.38);
		ROUGHNESS = 0.15;
		SPECULAR = 0.9;
	} else if (v_tom > 1.5) {
		ALBEDO = vec3(0.02);
		EMISSION = olho * 3.0 * (1.0 - v_morto);
	}
	EMISSION += vec3(1.0, 0.55, 0.25) * v_golpe * 0.7;
	if (v_morto > 0.5) {
		ALBEDO *= 0.55;
		ROUGHNESS = 0.6;
	}
}
