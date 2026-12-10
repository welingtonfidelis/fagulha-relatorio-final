// A casca impressa dos prédios da base (docs/VISUAL-BASE.md §9): regolito/minério sinterizado em camadas finas
// pelos drones e cabeçotes. Acima de `nivel` ainda não há nada: o corte mostra o padrão interno de preenchimento
// (infill em treliça) e, em obra (`fresco`), a borda quente da sinterização a laser.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform vec3 cor_a : source_color = vec3(0.56, 0.52, 0.47);
uniform vec3 cor_b : source_color = vec3(0.49, 0.45, 0.40);
uniform vec4 poeira : source_color = vec4(0.5, 0.38, 0.3, 1.0);
uniform float camada = 0.14;  // m: camadas finas de impressão avançada
instance uniform float nivel = 1000.0;
instance uniform float fresco = 0.0;

varying vec3 local;
varying vec3 mundo;
varying vec3 norm_local;

void vertex() {
	local = VERTEX;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	norm_local = normalize(NORMAL);
}

void fragment() {
	if (local.y > nivel) {
		discard;
	}
	float k = local.y / camada;
	float f = fract(k);
	// Perfil arredondado de cordão impresso (sulco fino entre camadas)
	float sulco = smoothstep(0.0, 0.18, f) * smoothstep(1.0, 0.82, f);
	vec3 c = mix(cor_a, cor_b, step(0.5, fract(k * 0.5)));
	// Variação sutil mineral ao longo do cordão (sem parecer bloco pintado)
	float v = 0.5 + 0.5 * sin(mundo.x * 2.9 + mundo.z * 3.7 + floor(k) * 1.73);
	float grao = 0.5 + 0.5 * sin(mundo.x * 17.0 - mundo.z * 19.0 + local.y * 23.0);
	c *= mix(0.92, 1.06, v) * mix(0.95, 1.04, grao);
	c *= mix(0.68, 1.0, sulco);

	// Poeira do bioma assentando na base e nos topos planos
	float po_baixo = 1.0 - smoothstep(0.0, 1.1 + 0.35 * v, local.y);
	float po_topo = step(0.65, norm_local.y) * 0.55;
	float po = clamp(po_baixo * 0.72 + po_topo * 0.5, 0.0, 0.8);
	c = mix(c, poeira.rgb * 0.82, po * 0.65);

	// Lado interno do corte (infill estrutural em treliça diagonal durante a impressão)
	float grade_a = abs(fract((local.x + local.z) * 1.8 + local.y * 0.6) - 0.5);
	float grade_b = abs(fract((local.x - local.z) * 1.8 - local.y * 0.6) - 0.5);
	float infill = 1.0 - smoothstep(0.06, 0.13, min(grade_a, grade_b));
	vec3 cor_dentro = mix(vec3(0.04, 0.042, 0.046), vec3(0.14, 0.13, 0.12), infill * 0.85);

	// Zona fresca logo abaixo do bico
	float topo = smoothstep(nivel - 0.55, nivel, local.y) * fresco;
	c = mix(c, c * 0.65, topo);

	ALBEDO = FRONT_FACING ? c : cor_dentro;
	ROUGHNESS = FRONT_FACING ? mix(0.88, 0.58, topo) : 0.78;
	METALLIC = FRONT_FACING ? mix(0.18, 0.35, sulco) : 0.35;
	SPECULAR = 0.35;

	// Borda de sinterização: brilho laranja quente na camada fresca + fio ciano fino no limite exato
	float brasa = smoothstep(nivel - 0.14, nivel, local.y) * fresco;
	float laser = smoothstep(nivel - 0.035, nivel, local.y) * fresco;
	vec3 em = vec3(1.0, 0.42, 0.10) * brasa * 2.6 + vec3(0.32, 0.88, 1.0) * laser * 2.8;
	EMISSION = FRONT_FACING ? em : em * 0.7;
}
