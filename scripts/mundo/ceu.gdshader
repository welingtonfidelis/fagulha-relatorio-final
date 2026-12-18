// O céu dos planetas (doc §30): o degradê do ProceduralSkyMaterial, o sol, até três luas (uma pode ser um
// gigante gasoso de faixas, com anel) e as estrelas, que aparecem quando o céu escurece (no alto da descida e na
// órbita, onde `espaco` = 1 tira o ar).
shader_type sky;
render_mode use_debanding;

uniform vec3 topo : source_color = vec3(0.24, 0.3, 0.42);
uniform vec3 horizonte : source_color = vec3(0.74, 0.66, 0.56);
uniform vec3 chao_horizonte : source_color = vec3(0.74, 0.66, 0.56);
uniform vec3 chao_fundo : source_color = vec3(0.25, 0.22, 0.2);
uniform float curva = 0.14;
uniform float energia = 1.0;
uniform float sol_tamanho = 0.03;
// O sol vem por estes três, não pela LIGHT0 (relatório §354): um céu que lê a luz é refeito a cada quadro em que ela
// gira, e o sol agora anda a cada quadro (as sombras não pulam). Quem tem o sol os preenche (`Mundo.ceu_sol`).
uniform vec3 sol_dir = vec3(0.0, 1.0, 0.0); // para onde está o sol, visto daqui
uniform vec3 sol_cor : source_color = vec3(1.0);
uniform float sol_energia = 0.0;
uniform float disco : hint_range(0.0, 1.0) = 1.0; // o disco e o halo do sol: 0 à noite, quando a luz é o luar (relatório §161)
uniform float eclipse : hint_range(0.0, 1.0) = 0.0; // a lua escura na frente do sol (relatório §356): 1 cobre tudo
uniform float espaco : hint_range(0.0, 1.0) = 0.0;
uniform float estrelas : hint_range(0.0, 1.0) = 0.0;
uniform int luas = 0;
uniform vec3 lua_dir[3];
uniform vec4 lua_cor[3]; // rgb e as faixas (0 lua de pedra, 1 gigante gasoso)
uniform float lua_raio[3];
uniform float anel = 0.0; // inclinação do anel da lua 0; 0 sem anel
uniform vec3 nebulosa : source_color = vec3(0.25, 0.12, 0.3);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash13(i), b = hash13(i + vec3(1, 0, 0)), c = hash13(i + vec3(0, 1, 0)), d = hash13(i + vec3(1, 1, 0));
	float e = hash13(i + vec3(0, 0, 1)), g = hash13(i + vec3(1, 0, 1)), h = hash13(i + vec3(0, 1, 1)), k = hash13(i + vec3(1, 1, 1));
	return mix(mix(mix(a, b, f.x), mix(c, d, f.x), f.y), mix(mix(e, g, f.x), mix(h, k, f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * ruido3(p);
		p *= 2.03;
		a *= 0.5;
	}
	return s;
}

vec3 estrelas_em(vec3 d) {
	vec3 c = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		float escala = k == 0 ? 220.0 : 480.0;
		vec3 p = d * escala;
		vec3 i = floor(p);
		float h = hash13(i + float(k) * 17.0);
		if (h > 0.985) {
			vec3 centro = i + 0.5 + (vec3(hash13(i + 3.1), hash13(i + 5.7), hash13(i + 9.2)) - 0.5) * 0.6;
			float dist = length(p - centro);
			float brilho = smoothstep(0.42, 0.0, dist) * (h - 0.985) / 0.015;
			vec3 tom = mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.85, 0.7), hash13(i + 1.3));
			c += tom * brilho * (k == 0 ? 2.2 : 1.0);
		}
	}
	// uma faixa de nebulosa fraca
	float faixa = exp(-pow(dot(d, normalize(vec3(0.3, 0.8, -0.5))) * 3.0, 2.0));
	c += nebulosa * fbm(d * 3.0) * faixa * 0.35;
	return c;
}

void sky() {
	vec3 d = EYEDIR;
	float ang = acos(clamp(d.y, -1.0, 1.0));
	vec3 cor;
	if (d.y >= 0.0) {
		float c = 1.0 - ang / (PI * 0.5);
		cor = mix(horizonte, topo, clamp(1.0 - pow(1.0 - c, 1.0 / curva), 0.0, 1.0));
	} else {
		float c = (ang - PI * 0.5) / (PI * 0.5);
		cor = mix(chao_horizonte, chao_fundo, clamp(1.0 - pow(1.0 - c, 1.0 / 0.02), 0.0, 1.0));
	}
	cor *= (1.0 - espaco);
	// o quanto o ar apaga o que está atrás dele: no horizonte, tudo; no alto, pouco
	float ar = (1.0 - espaco) * mix(0.25, 1.0, pow(1.0 - clamp(d.y, 0.0, 1.0), 4.0));
	// as estrelas entram depois das luas, tapadas pelo disco e pelo anel (antes entravam primeiro, e o disco deixava
	// passar o que estava atrás dele: brilhavam através da lua, relatório §246)
	vec3 est = vec3(0.0);
	if (!AT_CUBEMAP_PASS) {
		float vis = max(estrelas, espaco) * (1.0 - ar);
		// no chão, abaixo do horizonte não há céu; no espaço (a órbita) há estrelas para todo lado (doc §37)
		if (vis > 0.001 && (d.y > -0.05 || espaco > 0.5)) {
			est = estrelas_em(d) * vis;
		}
	}
	float tapa = 0.0;
	for (int k = 0; k < 3; k++) {
		if (k >= luas) {
			break;
		}
		vec3 m = normalize(lua_dir[k]);
		float r = lua_raio[k];
		vec3 eixo_x = normalize(cross(abs(m.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), m));
		vec3 eixo_y = cross(m, eixo_x);
		float frente = dot(d, m);
		if (frente <= 0.0) {
			continue;
		}
		vec2 uv = vec2(dot(d, eixo_x), dot(d, eixo_y)) / (frente * tan(r));
		float q = dot(uv, uv);
		vec3 tom = lua_cor[k].rgb;
		// o anel: uma elipse em volta do disco; a metade de cima passa por trás dele
		float anel_m = 0.0;
		bool atras = false;
		if (k == 0 && anel > 0.0) {
			vec2 ua = vec2(uv.x * cos(0.4) - uv.y * sin(0.4), uv.x * sin(0.4) + uv.y * cos(0.4));
			float rr = length(vec2(ua.x, ua.y / anel));
			anel_m = smoothstep(1.35, 1.42, rr) * smoothstep(2.3, 2.2, rr) * (0.55 + 0.45 * sin(rr * 40.0));
			atras = ua.y > 0.0;
		}
		float some = 1.0 - ar * 0.85; // o ar apaga a lua perto do horizonte
		vec3 anel_tom = tom * energia * max(dot(sol_dir, -m) * 0.5 + 0.5, 0.15);
		if (anel_m > 0.0 && q >= 1.0) {
			cor = mix(cor, anel_tom, anel_m * 0.6 * some);
			tapa = max(tapa, anel_m * 0.6);
		}
		if (q < 1.0) {
			vec3 n = normalize(eixo_x * uv.x + eixo_y * uv.y - m * sqrt(1.0 - q));
			float luz = clamp(dot(n, sol_dir) * 0.9 + 0.1, 0.03, 1.0);
			vec3 sup = tom;
			if (lua_cor[k].a > 0.5) {
				float f = sin(uv.y * 14.0 + fbm(vec3(uv * 3.0, 1.7)) * 4.0);
				sup = mix(tom, tom * vec3(0.7, 0.55, 0.45), 0.5 + 0.5 * f);
			} else {
				sup *= 0.75 + 0.35 * fbm(vec3(uv * 4.0, float(k) * 3.3));
			}
			float borda = smoothstep(1.0, 0.96, q);
			cor = mix(cor, sup * luz * energia + cor * 0.35, borda * some);
			tapa = max(tapa, borda);
			if (anel_m > 0.0 && !atras) {
				cor = mix(cor, anel_tom, anel_m * 0.6 * some);
			}
		}
	}
	cor += est * (1.0 - tapa);
	if (sol_energia > 0.0) {
		float s = dot(d, normalize(sol_dir));
		float sol_disco = smoothstep(cos(sol_tamanho), cos(sol_tamanho * 0.85), s);
		float halo = pow(max(s, 0.0), 220.0) * 1.2 + pow(max(s, 0.0), 10.0) * 0.18 * (1.0 - espaco);
		if (eclipse > 0.0) {
			// o eclipse (relatório §356): o disco escuro de uma lua vem de lado e cobre o sol; o brilho em volta some
			// com ele e, perto do fim, sobra a coroa (um anel fino de luz) em volta do disco preto
			vec3 sd = normalize(sol_dir);
			vec3 lado = cross(sd, vec3(0.0, 1.0, 0.0));
			lado = length(lado) > 0.01 ? normalize(lado) : vec3(1.0, 0.0, 0.0);
			vec3 lua_c = normalize(sd + lado * tan(sol_tamanho) * 2.3 * (1.0 - eclipse));
			float lua = smoothstep(cos(sol_tamanho * 1.03), cos(sol_tamanho * 0.97), dot(d, lua_c));
			float a = acos(clamp(s, -1.0, 1.0)) / sol_tamanho;  // 1 na borda do sol
			float coroa = smoothstep(0.8, 1.0, eclipse) * exp(-max(a - 1.0, 0.0) * 2.2) * smoothstep(0.96, 1.03, a);
			sol_disco *= 1.0 - lua;
			halo *= 1.0 - eclipse * 0.97;
			cor = mix(cor, cor * 0.08, lua * disco);
			cor += sol_cor * sol_energia * disco * coroa * 1.6;
		}
		cor += sol_cor * sol_energia * disco * (sol_disco * 14.0 + halo);
	}
	COLOR = cor * energia;
}
