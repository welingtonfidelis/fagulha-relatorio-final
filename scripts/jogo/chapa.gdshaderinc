// O corpo da chapa (doc §32), repartido entre `chapa.gdshader` (os prédios, no espaço do mundo) e
// `chapa_maquina.gdshader` (o andador, doc §45, no espaço da máquina).
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 cor : source_color = vec4(0.75, 0.75, 0.76, 1.0);
uniform float metal : hint_range(0.0, 1.0) = 0.3;
uniform float aspero : hint_range(0.0, 1.0) = 0.6;
uniform float placa = 1.0; // o lado da placa, em metros (0: sem juntas)
uniform float junta = 0.02; // a largura da junta, em metros
uniform float sujeira : hint_range(0.0, 2.0) = 1.0;
uniform vec4 poeira : source_color = vec4(0.5, 0.38, 0.3, 1.0);
uniform float chao_y = 0.0; // a altura do chão embaixo do prédio
uniform float estrago : hint_range(0.0, 1.0) = 0.0;
uniform float queimado : hint_range(0.0, 1.0) = 0.0; // caído: tudo carvão
uniform float listras = 0.0; // 1: listras de aviso (a cor e o preto)
uniform float cor_vertice = 0.0; // 1: a cor vem dos vértices e a aspereza do alfa deles (peças juntadas, como o muro)
uniform float ferrugem = 0.0; // 0 a 1: a cor puxa para a ferrugem, guardando o claro e o escuro (os destroços da sonda)
uniform vec4 brilho : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float brilho_forca = 0.0;
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 pm;
varying vec3 nm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

#ifdef MAQUINA
// a máquina que mexe (o andador): as placas e a poeira no espaço dela, na pose parada, para não escorregarem
// quando a peça gira; `repouso` é onde a peça fica na máquina parada (cada peça tem a origem na própria junta)
instance uniform vec3 repouso = vec3(0.0);
// as fotos em corte (doc §46): some o que fica do lado -x deste plano, no espaço da máquina (-100: nada some)
instance uniform float corte = -100.0;
// em obra (doc §71): a máquina nasce de baixo para cima; some o que fica acima desta altura, no espaço da máquina
// parada (100: inteira), e a beira do corte brilha como a solda
instance uniform float sobe = 100.0;
// a sujeira que a sonda pega jogando (relatório §227): o barro sobe dos pés (0 limpa, 1 até a barriga e respingos
// no casco) na cor da poeira do planeta, mais escura; a gosma dos insetos em manchas molhadas, mais embaixo
uniform float barro : hint_range(0.0, 1.0) = 0.0;
uniform float gosma : hint_range(0.0, 1.0) = 0.0;
uniform vec4 gosma_cor : source_color = vec4(0.5, 0.56, 0.14, 1.0);
#endif

void vertex() {
#ifdef MAQUINA
	pm = VERTEX + repouso;
	nm = normalize(NORMAL);
#else
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
#endif
}

void fragment() {
#ifdef MAQUINA
	if (pm.x < corte || pm.y > sobe) {
		discard;
	}
#endif
	vec3 an = abs(nm);
	// o plano da placa: o eixo para onde a face aponta fica de fora
	vec2 uv = an.y > max(an.x, an.z) ? pm.xz : (an.x > an.z ? pm.zy : pm.xy);
	vec3 c = cor.rgb;
	float r = aspero;
	float m = metal;
	if (cor_vertice > 0.5) {
		// presa entre 0 e 1: com MSAA a cor de um triângulo fino é lida fora dele e pode sair negativa, e pow de
		// negativo dá NaN, que o glow espalha numa bola branca (doc §40.1)
		vec4 cv = clamp(COLOR, 0.0, 1.0);
		c = pow(cv.rgb, vec3(2.2));
		r = cv.a;
		m = clamp(1.05 - cv.a, 0.0, 1.0); // o concreto áspero quase sem metal, a chapa lisa mais metálica
	}
	if (ferrugem > 0.0) {
		float claro = dot(c, vec3(0.333));
		c = mix(c, vec3(0.13, 0.032, 0.008) * (0.4 + 2.5 * claro), ferrugem);
		r = mix(r, 0.95, ferrugem);
		m = mix(m, 0.1, ferrugem);
	}
	if (listras > 0.5) {
		c = mix(vec3(0.03), c, step(0.5, fract((uv.x + uv.y) * 1.4)));
	}
	if (placa > 0.0) {
		vec2 q = uv / placa;
		vec2 borda = 0.5 * placa - abs(fract(q) - 0.5) * placa; // a distância à borda da placa, em metros
		float d = min(borda.x, borda.y);
		float j = 1.0 - smoothstep(junta * 0.4, junta, d);
		c *= 1.0 + 0.09 * (hash(floor(q)) - 0.5);
		// os parafusos, perto dos cantos
		float paraf = 1.0 - smoothstep(0.012, 0.022, length(borda - vec2(0.07)));
		c *= 1.0 - 0.5 * j;
		c = mix(c, c * 0.6 + 0.08, paraf * step(0.4, placa));
		r = mix(r, 0.92, j);
	}
	// a poeira: sobe do chão, escorre pela parede e assenta em cima
	float h = pm.y - chao_y;
	float n1 = texture(ruido, uv * 0.3).r;
	float n2 = texture(ruido, vec2(uv.x * 1.3, pm.y * 0.07)).r;
	float baixo = 1.0 - smoothstep(0.0, 0.9 + 1.1 * n1, h);
	float escorre = smoothstep(0.58, 0.82, n2) * (1.0 - smoothstep(0.5, 7.0, h)) * (1.0 - step(0.7, an.y));
	float topo = step(0.7, nm.y) * smoothstep(0.35, 0.75, n1) * 0.7;
	float p = clamp((baixo * 0.9 + escorre * 0.4 + topo) * sujeira, 0.0, 1.0);
	c = mix(c, poeira.rgb * (0.7 + 0.35 * n1), p * 0.8);
	r = mix(r, 0.96, p);
	m = mix(m, 0.0, p);
#ifdef MAQUINA
	if (barro > 0.002) {
		float nb = texture(ruido, uv * 0.8 + vec2(0.13, 0.57)).r;
		float nb2 = texture(ruido, uv * 2.6 + vec2(0.41, 0.07)).r;
		// a linha do barro: de 0,15 m (pouco) a 1,7 m (tudo, a barriga é 1,3 m), torta pelo ruído; os pés sempre primeiro
		float linha = mix(0.15, 1.7, barro) * (0.65 + 0.45 * nb + 0.25 * nb2);
		float b = 1.0 - smoothstep(linha - 0.25, linha + 0.03, h);
		// os respingos acima da linha, em pingos, e o barro escorrendo pelos lados
		float resp = smoothstep(0.83 - 0.2 * barro, 0.86 - 0.2 * barro, nb2) * (1.0 - smoothstep(linha, linha + 1.4, h));
		float esc = smoothstep(0.62, 0.8, n2) * (1.0 - smoothstep(linha, linha + 0.9, h)) * (1.0 - step(0.7, an.y));
		b = clamp(b + (resp + esc * 0.6) * barro, 0.0, 1.0) * clamp(barro * 3.0, 0.0, 1.0);
		// embaixo molhado (escuro, brilha um pouco); em cima seco, da cor da poeira
		float molhado = 1.0 - smoothstep(0.0, linha * 0.55, h);
		c = mix(c, poeira.rgb * mix(0.62 + 0.22 * nb, 0.36 + 0.12 * nb2, molhado), b * 0.9);
		r = mix(r, mix(0.92, 0.55, molhado), b);
		m = mix(m, 0.0, b);
	}
	if (gosma > 0.002) {
		float ng = texture(ruido, uv * 1.5 + vec2(0.77, 0.29)).r;
		float ng2 = texture(ruido, uv * 5.0 + vec2(0.19, 0.83)).r;
		// pingos pequenos (o ruído fino pesa mais), mais nas patas: some subindo de 0,6 a 2,2 m
		float lim = 0.8 - 0.22 * gosma;
		float g = smoothstep(lim, lim + 0.025, ng * 0.4 + ng2 * 0.6) * (1.0 - smoothstep(0.6, 2.2, h));
		c = mix(c, gosma_cor.rgb * (0.55 + 0.5 * ng2), g * 0.9);
		r = mix(r, 0.3, g);  // molhada: brilha
		m = mix(m, 0.0, g);
	}
#endif
	// o estrago: manchas queimadas que crescem, com a borda ainda em brasa quando é grande
	vec3 e = brilho.rgb * brilho_forca;
	if (estrago > 0.0) {
		float nq = texture(ruido, uv * 0.18 + vec2(0.37, 0.11)).r * 0.7 + texture(ruido, uv * 0.9).r * 0.3;
		float limiar = 0.8 - estrago * 0.3;
		float q = smoothstep(limiar, limiar + 0.06, nq);
		// a fuligem em volta da mancha, e a brasa só na borda dela, quando o estrago é grande
		float fuligem = smoothstep(limiar - 0.12, limiar, nq) * (1.0 - q);
		float brasa = smoothstep(limiar - 0.012, limiar, nq) * (1.0 - smoothstep(limiar, limiar + 0.012, nq));
		c = mix(c, c * 0.55, fuligem * 0.7);
		c = mix(c, vec3(0.1, 0.09, 0.082), q * 0.85);
		r = mix(r, 0.97, q);
		m = mix(m, 0.0, q);
		brasa *= smoothstep(0.45, 0.7, texture(ruido, uv * 0.45 + vec2(0.71, 0.19)).r); // a brasa em pedaços, não em contorno
		e += vec3(1.0, 0.32, 0.06) * brasa * 1.2 * smoothstep(0.55, 0.85, estrago);
	}
	c = mix(c, vec3(0.045, 0.04, 0.036), queimado);
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = m;
#ifdef MAQUINA
	// a solda na beira da obra, laranja e quente
	e += vec3(1.0, 0.45, 0.12) * 4.0 * (1.0 - smoothstep(0.0, 0.07, sobe - pm.y)) * step(sobe, 99.0);
#endif
	EMISSION = e * (1.0 - queimado);
}
