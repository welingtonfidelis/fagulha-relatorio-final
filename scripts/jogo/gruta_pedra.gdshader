shader_type spatial;
// Rocha da gruta e dos contrafortes de entrada: triplanar em espaço do mundo usando a mesma textura
// (rocha_albedo + rocha_normal) e cor exata de `Mundo.cor` (em COLOR.rgb na malha do teto, ou em
// INSTANCE_CUSTOM.rgb nos contrafortes do MultiMesh), igualando o tom e brilho do paredão do Terrain3D.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float escala = 0.167;
uniform vec3 cor_padrao : source_color = vec3(0.42, 0.22, 0.14);
uniform float usar_cor_vertice = 1.0;
// o brilho fraco da pedra no escuro: o tom de cada bioma, na mesma força (o do deserto é este; relatório §352)
uniform vec3 brilho = vec3(0.030, 0.014, 0.008);

varying vec3 pos_mundo;
varying vec3 norm_mundo;
varying vec3 cor_inst;

vec4 tri_sample(sampler2D tex, vec3 p, vec3 w, float sc) {
	vec4 x = texture(tex, p.zy * sc);
	vec4 y = texture(tex, p.xz * sc);
	vec4 z = texture(tex, p.xy * sc);
	return x * w.x + y * w.y + z * w.z;
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	norm_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	cor_inst = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec3 nw = normalize(norm_mundo);
	vec3 w = pow(abs(nw), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);

	vec3 alb1 = tri_sample(tex_albedo, pos_mundo, w, escala).rgb;
	vec3 alb2 = tri_sample(tex_albedo, pos_mundo + vec3(17.3, 5.1, -11.7), w, escala * 0.43).rgb;
	vec3 tex_c = mix(alb1, alb2, 0.36);

	// Estratificação suave de arenito horizontal nas faces inclinadas e verticais
	float encosta = 1.0 - abs(nw.y);
	float estrato = 0.5 + 0.5 * sin(pos_mundo.y * 2.1 + 0.55 * sin(pos_mundo.x * 0.18 + pos_mundo.z * 0.19));
	tex_c *= mix(1.0, mix(0.86, 1.14, estrato), encosta * 0.65);

	// `COLOR.rgb` na malha vem em sRGB linearizado na mão ou próximo do albedo do terreno;
	// nos contrafortes (`usar_cor_vertice < 0.5`), `INSTANCE_CUSTOM.rgb` traz a cor exata da encosta.
	vec3 c_vert = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	vec3 c_inst = dot(cor_inst, cor_inst) > 0.0001 ? pow(clamp(cor_inst, vec3(0.0), vec3(1.0)), vec3(2.2)) : cor_padrao;
	vec3 cor_base = mix(c_inst, c_vert, usar_cor_vertice);

	float cavidade = mix(1.0, clamp(COLOR.a, 0.55, 1.0), usar_cor_vertice);
	ALBEDO = tex_c * cor_base * cavidade * 1.45;

	// Normal map triplanar em espaço do mundo -> espaço da câmera
	vec3 nm_raw = tri_sample(tex_normal, pos_mundo, w, escala).xyz * 2.0 - 1.0;
	vec3 up_ref = abs(nw.y) < 0.92 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 tx = normalize(cross(up_ref, nw));
	vec3 ty = cross(nw, tx);
	vec3 n_perturb = normalize(nw + (tx * nm_raw.x + ty * nm_raw.y) * 0.7);
	NORMAL = normalize((VIEW_MATRIX * vec4(n_perturb, 0.0)).xyz);

	// Leve leitura atmosférica das paredes/teto internos no breu (rebate tênue dos casulos/veios sem iluminar a cena)
	float interno = usar_cor_vertice * (1.0 - smoothstep(0.55, 0.98, COLOR.a));
	EMISSION = tex_c * brilho * mix(0.75, 1.25, estrato) * interno;

	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.12;
}
