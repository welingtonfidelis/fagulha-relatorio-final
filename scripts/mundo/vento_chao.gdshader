// O que o vento arrasta rente ao chão (relatório §245): a areia que corre em fios pelo deserto, a neve solta pelo gelo,
// a névoa baixa do alagado e da floresta. É uma grade em volta da câmera, deitada no relevo pela altura do mapa
// (`altura`), com os fios de um ruído esticado na direção do vento, torcidos de lado e correndo com ele; as frentes
// das rajadas passam devagar por cima, e a borda some em volta de quem olha. Encosta no chão sem corte (a
// profundidade da tela) e é iluminada como o chão, com as sombras dele (de noite, escura).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, diffuse_lambert_wrap, world_vertex_coords;

uniform sampler2D altura : filter_linear, repeat_disable;
uniform vec2 alt_origem = vec2(-1024.0, -1024.0);
uniform float alt_lado = 2048.0;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D tela_prof : hint_depth_texture, filter_nearest;

uniform vec3 centro = vec3(0.0);  // quem olha
uniform float raio = 45.0;  // m: some até aqui
uniform float sobre = 0.1;  // m acima do chão
uniform vec2 vento = vec2(1.0, 0.0);
uniform float velocidade = 9.0;  // m/s dos fios
uniform float forca = 1.0;  // a rajada de agora, de 0 a 1
uniform float calma = 0.25;  // o que fica fora das frentes da rajada
uniform vec4 cor : source_color = vec4(0.85, 0.7, 0.55, 1.0);
uniform float alfa = 0.5;
uniform float escala = 1.0;  // o tamanho dos fios (maior: mais finos e mais juntos)
uniform float alonga = 8.0;  // o quanto o fio é mais comprido que largo
uniform float fios = 0.55;  // o corte do ruído: mais alto, fios mais raros e mais finos
uniform float macio = 0.18;  // a borda do fio
uniform float torce = 5.0;  // m: o quanto os fios serpenteiam de lado
uniform float torce_escala = 1.0;  // o tamanho da serpenteada (maior: mais curta)
uniform bool linhas = false;  // fios finos (a areia, a neve: as cristas do ruído) ou manchas macias (a névoa)
uniform float espessura = 0.1;  // a grossura dos fios (o quanto da crista fica)
uniform float fase = 0.0;  // (cada camada anda num ponto do ruído)
uniform float encosta = 0.35;  // m: some encostando no chão e no que está nele

varying vec3 mundo;

float alt(vec2 xz) {
	return texture(altura, (xz - alt_origem) / alt_lado).r;
}

void vertex() {
	float h = alt(VERTEX.xz);
	float hx = alt(VERTEX.xz + vec2(1.0, 0.0)) - alt(VERTEX.xz - vec2(1.0, 0.0));
	float hz = alt(VERTEX.xz + vec2(0.0, 1.0)) - alt(VERTEX.xz - vec2(0.0, 1.0));
	VERTEX.y = h + sobre;
	NORMAL = normalize(vec3(-hx, 2.0, -hz));
	mundo = VERTEX;
}

void fragment() {
	vec2 p = mundo.xz;
	vec2 d = normalize(vento);
	vec2 s = vec2(-d.y, d.x);
	float u = dot(p, d);
	float v = dot(p, s);
	float t = TIME + fase * 37.0;
	// os fios serpenteiam: o lado anda por um ruído largo e lento
	float w = texture(ruido, vec2((u - t * velocidade * 0.5) * 0.011, v * 0.017) * torce_escala + fase).r - 0.5;
	v += w * torce;
	float k = 0.045 * escala;
	vec2 q1 = vec2((u - t * velocidade) * k / alonga, v * k) + fase;
	vec2 q2 = vec2((u - t * velocidade * 1.35) * k * 1.7 / alonga, v * k * 1.7) + vec2(0.37, 0.61) + fase;
	float fio;
	if (linhas) {
		// as cristas do ruído esticado são fios compridos que serpenteiam; os de duas escalas se cruzam e correm em
		// velocidades diferentes, e um ruído mais largo diz onde há fios (as manchas da areia que corre)
		float r1 = 1.0 - abs(texture(ruido, q1).r - 0.5) * 2.0;
		float r2 = 1.0 - abs(texture(ruido, q2).r - 0.5) * 2.0;
		float l = max(smoothstep(1.0 - espessura, 1.0, r1), smoothstep(1.0 - espessura * 0.8, 1.0, r2) * 0.75);
		float dn = texture(ruido, vec2((u - t * velocidade * 0.7) * k * 0.3 / alonga, v * k * 0.3) + vec2(0.53, 0.19) + fase).r;
		fio = l * smoothstep(fios - macio, fios + macio, dn);
	} else {
		float n = texture(ruido, q1).r * 0.62 + texture(ruido, q2).r * 0.38;
		fio = smoothstep(fios, fios + macio, n);
	}
	// as frentes da rajada: manchas grandes que passam com o vento, mais devagar que os fios
	float g = texture(ruido, (p - d * t * velocidade * 0.3) * 0.0035 + vec2(fase * 0.5)).r;
	float rajada = mix(calma, 1.0, smoothstep(0.38, 0.68, g)) * forca;
	float borda = 1.0 - smoothstep(raio * 0.55, raio, length(p - centro.xz));
	// encosta no chão sem corte
	float z = texture(tela_prof, SCREEN_UV).r;
	vec4 fundo = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	fundo.xyz /= fundo.w;
	float junto = smoothstep(0.0, encosta, VERTEX.z - fundo.z);
	// nos paredões (o da serra, o da gruta do cofre) o véu some: deitado num triângulo em pé, ele virava listas
	// riscadas na parede e, no túnel, panos no ar entre o chão e o alto do paredão (relatório §348)
	vec3 face = normalize(cross(dFdx(mundo), dFdy(mundo)));
	float plano = smoothstep(0.6, 0.8, abs(face.y));
	ALBEDO = cor.rgb;
	ROUGHNESS = 1.0;
	ALPHA = clamp(alfa * fio * rajada * borda * junto * plano, 0.0, 1.0);
}
