// A casca impressa dos prédios da base (docs/VISUAL-BASE.md §9): o chão do planeta depositado em camadas pelos
// drones. As camadas são do shader (a malha é um prisma liso): uma faixa de cor sim, outra não, com o sulco entre
// elas e a massa variando ao longo da volta. Acima de `nivel` (a altura local, em m) ainda não há nada: o corte mostra
// o oco escuro lá dentro (as faces de trás) e, na obra (`fresco`), a camada de cima úmida com a borda acesa do bico.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 cor_a : source_color = vec3(0.6, 0.55, 0.48);
uniform vec3 cor_b : source_color = vec3(0.53, 0.48, 0.41);
uniform float camada = 0.32;  // m
instance uniform float nivel = 1000.0;
instance uniform float fresco = 0.0;

varying vec3 local;
varying vec3 mundo;

void vertex() {
	local = VERTEX;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (local.y > nivel) {
		discard;
	}
	float k = local.y / camada;
	float f = fract(k);
	float sulco = smoothstep(0.0, 0.22, f) * smoothstep(1.0, 0.72, f);
	vec3 c = mix(cor_a, cor_b, step(0.5, fract(k * 0.5)));
	float v = 0.5 + 0.5 * sin(mundo.x * 1.7 + mundo.z * 2.3 + floor(k) * 1.31);
	c *= mix(0.9, 1.05, v);
	c *= mix(0.7, 1.0, sulco);
	float topo = smoothstep(nivel - 0.7, nivel, local.y) * fresco;
	c = mix(c, c * 0.62, topo);
	ALBEDO = FRONT_FACING ? c : vec3(0.03, 0.026, 0.024);
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
	float borda = smoothstep(nivel - 0.14, nivel, local.y) * fresco;
	EMISSION = vec3(1.0, 0.42, 0.1) * borda * 3.0;
}
