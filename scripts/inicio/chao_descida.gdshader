shader_type spatial;
// O chão visto na descida (doc §30.1) e a paisagem ao longe (doc §31): a cor de cada vértice (`Mundo.cor`) com grão em três escalas, do mesmo
// ruído, no espaço do mundo (manchas de ~100 m, de ~12 m e de ~1,5 m), e a escala fina mexendo a normal, para o
// chão não ficar liso quando o módulo chega perto.
render_mode cull_back, diffuse_burley;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float forca = 1.0;
uniform float relevo_fino = 1.0;

varying vec3 p_mundo;
varying vec3 n_mundo;

void vertex() {
	p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// nas paredes (as bordas das mesas) o grão vai de lado, para não esticar
	vec2 de_lado = abs(n_mundo.x) > abs(n_mundo.z) ? p_mundo.zy : p_mundo.xy;
	vec2 p = n_mundo.y < 0.6 ? de_lado : p_mundo.xz;
	float a = texture(ruido, p * 0.0021).r;
	float b = texture(ruido, p * 0.017 + vec2(0.37, 0.11)).r;
	float c = texture(ruido, p * 0.13 + vec2(0.71, 0.53)).r;
	float v = 1.0 + forca * (0.34 * (a - 0.5) + 0.22 * (b - 0.5) + 0.1 * (c - 0.5));
	// a cor do vértice é sRGB, como o mapa de cor do Terrain3D: assim os dois chãos batem
	vec3 s = clamp(COLOR.rgb, 0.0, 1.0); // presa: negativo daria NaN no pow (doc §40.1)
	vec3 c_lin = mix(s / 12.92, pow((s + 0.055) / 1.055, vec3(2.4)), step(0.04045, s));
	ALBEDO = c_lin * v;
	ROUGHNESS = 0.95;
	// a normal: as diferenças do ruído fino e do médio em x e em z
	float e = 0.25;
	float cx = texture(ruido, (p + vec2(e, 0.0)) * 0.13 + vec2(0.71, 0.53)).r;
	float cz = texture(ruido, (p + vec2(0.0, e)) * 0.13 + vec2(0.71, 0.53)).r;
	float bx = texture(ruido, (p + vec2(e * 4.0, 0.0)) * 0.017 + vec2(0.37, 0.11)).r;
	float bz = texture(ruido, (p + vec2(0.0, e * 4.0)) * 0.017 + vec2(0.37, 0.11)).r;
	float perto = 1.0 - smoothstep(60.0, 400.0, length(VERTEX));
	vec3 inclina = (vec3(c - cx, 0.0, c - cz) * 0.9 * perto + vec3(b - bx, 0.0, b - bz) * 1.5) * relevo_fino;
	vec3 n = normalize(n_mundo + inclina);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
