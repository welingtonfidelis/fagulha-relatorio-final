shader_type spatial;
// Os lugares de pesquisa (doc §51): o osso, a rocha, o barro, o casco da sonda, o cristal e os sinais. A cor dos
// vértices traz a oclusão feita no Blender (`tools/lugares.py`); um ruído no espaço do mundo, de três lados, varia o
// tom; a poeira do planeta sobe do chão (a altura é a do modelo: a origem fica no chão) e assenta em cima.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 cor : source_color = vec4(0.8, 0.75, 0.64, 1.0);
uniform float aspero : hint_range(0.0, 1.0) = 0.7;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float especular : hint_range(0.0, 1.0) = 0.5;
uniform float detalhe = 0.3; // o quanto o ruído mexe no tom
uniform float escala = 0.45; // o ruído grande, por metro
uniform float oclusao = 1.0; // o peso da oclusão dos vértices
uniform vec4 poeira : source_color = vec4(0.5, 0.38, 0.3, 1.0);
uniform float sujeira = 1.0;
uniform vec4 brilho : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float brilho_forca = 0.0;
uniform float pulso = 0.0; // > 0: o brilho respira nessa velocidade
uniform float borda = 0.0; // o brilho na borda (o cristal, de lado)
uniform float pisca = 0.0; // > 0: pisca uma vez a cada tantos segundos (a luz da sonda)
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;
// 1: os modelos dos biomas (tools/lugares_glb.py, VISUAL-LUGARES §10): a cor vem dos vértices e a aspereza do alfa
// deles; sem oclusão nos vértices
uniform float cor_vertice = 0.0;

varying vec3 pw;
varying vec3 nw;
varying float alto;

void vertex() {
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	alto = VERTEX.y;
}

float tri(vec3 p, vec3 w) {
	return texture(ruido, p.zy).r * w.x + texture(ruido, p.xz).r * w.y + texture(ruido, p.xy).r * w.z;
}

void fragment() {
	vec3 w = abs(nw);
	w /= max(w.x + w.y + w.z, 0.001);
	float n1 = tri(pw * escala, w);
	float n2 = tri(pw * escala * 4.3 + vec3(0.37, 0.11, 0.71), w);
	// presa entre 0 e 1: com MSAA a cor de um triângulo fino é lida fora dele, e pow de negativo dá NaN (doc §40.1)
	vec4 cv = clamp(COLOR, 0.0, 1.0);
	float ao = cor_vertice > 0.5 ? 1.0 : mix(1.0, cv.r, oclusao);
	vec3 base = cor_vertice > 0.5 ? pow(cv.rgb, vec3(2.2)) : cor.rgb;
	vec3 c = base * (1.0 + detalhe * ((n1 - 0.5) * 1.3 + (n2 - 0.5) * 0.7)) * ao;
	float r = clamp((cor_vertice > 0.5 ? cv.a : aspero) + 0.12 * (n2 - 0.5), 0.0, 1.0);
	float m = metal;
	// a poeira: no pé de tudo e assentada no que olha para cima
	float baixo = 1.0 - smoothstep(0.0, 0.3 + 0.55 * n1, alto);
	float topo = step(0.72, nw.y) * smoothstep(0.42, 0.78, n1) * 0.65;
	float p = clamp((baixo * 0.8 + topo) * sujeira, 0.0, 1.0);
	c = mix(c, poeira.rgb * (0.72 + 0.35 * n1) * mix(1.0, ao, 0.5), p * 0.78);
	r = mix(r, 0.96, p);
	m = mix(m, 0.0, p);
	vec3 e = brilho.rgb * brilho_forca;
	if (pulso > 0.0) {
		e *= 0.65 + 0.35 * sin(TIME * pulso + pw.y * 0.9 + pw.x * 0.3);
	}
	if (pisca > 0.0) {
		e *= step(0.84, fract(TIME / pisca));
	}
	if (borda > 0.0) {
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		e += brilho.rgb * borda * fr;
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = especular;
	EMISSION = e;
}
