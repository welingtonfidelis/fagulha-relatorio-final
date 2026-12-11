// O corpo dos insetos (doc §28): as peças vêm do Blender (tools/insetos.py) com a cor da casca nos vértices; o
// C++ monta cada peça e escreve o dado livre do MultiMesh:
// INSTANCE_CUSTOM = (golpe levado 0..1, elite 0/1, morto 0/1, tom 0..1).
// A elite (doc §78): a casca mais escura e puxada para o vinho, e as frestas acesas em roxo, pulsando mais depressa,
// para ser lida no meio da massa.
// `tipo` diz o material da superfície: 0 a casca (quitina), 1 as frestas acesas (brasa), 2 o ácido do cuspidor, 3 a
// couraça em alta (relatório §257): quatro fotos CC0 por bioma num pacote só (o brilho da carne, do casco, da poeira e
// do osso, um em cada canal; e o relevo e a aspereza do casco), em caixa no espaço da peça, tingidas pela cor do bioma
// e misturadas pela cor dos vértices: R a carne→casco, G a poeira, B a oclusão, A o osso (tools/aliens_alta.py).
// 4 a foto: a cor do modelo pelo UV, numa textura da espécie (o rastejador feito por ele, relatório §262;
// tools/rastejador_tripo.py).
shader_type spatial;
render_mode cull_back;

uniform int tipo = 0;
uniform vec3 brasa : source_color = vec3(1.0, 0.36, 0.06);
uniform vec3 acido : source_color = vec3(0.35, 1.0, 0.15);
uniform vec3 roxo : source_color = vec3(0.78, 0.3, 1.0);
// a casca pelo estágio do planeta (doc §127, a K4): a cor dos vértices puxada para uma tinta (rgb; a, quanto), com a
// mesma luminância, e escurecida; a brasa muda junto (`EnxameNo`)
uniform vec4 casca_tom = vec4(1.0, 1.0, 1.0, 0.0);
uniform float casca_escuro = 1.0;
// a couraça (o tipo 3), pelo bioma do planeta (`PelesInsetos`, gerado pelo tools/aliens_alta.py -- pele)
uniform sampler2D pele_cor : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D pele_rel : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 pele_media = vec4(0.2, 0.34, 0.56, 0.55);
uniform vec4 pele_contraste = vec4(1.3, 1.6, 1.1, 1.1);
uniform vec3 pele_a : source_color = vec3(0.11, 0.04, 0.03);
uniform vec3 pele_b : source_color = vec3(0.24, 0.1, 0.07);
uniform vec3 pele_c : source_color = vec3(0.72, 0.58, 0.37);
uniform vec3 pele_pe : source_color = vec3(0.92, 0.88, 0.78);
uniform float pele_ladrilho = 1.25;  // metros da peça por ladrilho do pacote
uniform float pele_aspero = 0.6;
uniform float pele_relevo = 0.9;
// a foto (o tipo 4): a cor do modelo pelo UV
uniform sampler2D foto_cor : source_color, hint_default_white, filter_linear_mipmap, repeat_disable;

const vec3 PISO = vec3(0.028, 0.018, 0.011);  // a cor mais escura da casca, linear (doc §109)
const vec2 CONTORNO = vec2(18.0, 70.0);  // m da câmera em que a luz de contorno começa a crescer e fica inteira

varying float v_golpe;
varying vec3 v_local;  // o canto na malha: as brasas da carcaça queimada andam com ela
varying float v_morto;
varying float v_tom;
varying float v_elite;
varying vec3 v_po;  // a posição na peça antes de encolher (a caixa da couraça)
varying vec3 v_no;
varying vec3 v_ex;  // os eixos da peça na vista (o relevo da couraça volta da peça para a vista)
varying vec3 v_ey;
varying vec3 v_ez;

// perto da câmera (doc §107, a G10): a peça a menos de 1,5 m encolhe até sumir (a 0,7 m), para um bicho colado na
// lente não tapar a tela. No vértice, sem `discard` no fragmento (que pesaria em todos os insetos).
const float PERTO_SOME = 0.7;
const float PERTO_INTEIRO = 1.5;

// um ruído de valor 3D, suave (as brasas da carcaça queimada, doc §112)
float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	vec3 centro = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float k = smoothstep(PERTO_SOME, PERTO_INTEIRO, distance(centro, CAMERA_POSITION_WORLD));
	v_po = VERTEX / pele_ladrilho;
	v_no = NORMAL;
	v_ex = (MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz;
	v_ey = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	v_ez = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
	VERTEX *= k;
	v_golpe = INSTANCE_CUSTOM.x;
	v_local = VERTEX;
	v_morto = INSTANCE_CUSTOM.z;
	v_tom = INSTANCE_CUSTOM.w;
	v_elite = INSTANCE_CUSTOM.y;
}

// o pacote nos três eixos (a caixa), pelo peso da normal
vec4 tri4(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}

// o relevo do casco nos três eixos, juntado pela normal (o "whiteout"), no espaço da peça (como o marco_alto)
vec3 tri_relevo(vec4 ax4, vec4 ay4, vec4 az4, vec3 n, vec3 w, float forca) {
	vec2 ax = (ax4.rg * 2.0 - 1.0) * forca;
	vec2 ay = (ay4.rg * 2.0 - 1.0) * forca;
	vec2 az = (az4.rg * 2.0 - 1.0) * forca;
	vec3 tx = vec3(ax, sqrt(max(0.0, 1.0 - dot(ax, ax))));
	vec3 ty = vec3(ay, sqrt(max(0.0, 1.0 - dot(ay, ay))));
	vec3 tz = vec3(az, sqrt(max(0.0, 1.0 - dot(az, az))));
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}

void fragment() {
	// cada bicho com um tom um pouco diferente, para a massa não parecer carimbada
	float t = v_tom - 0.5;
	if (tipo == 0) {
		// a cor dos vértices já chega linear (doc §109, a H1): o tools/insetos.py grava a cor elevada a 2,2, o glTF
		// guarda linear e o importador do Godot não converte (conferido no .glb e na malha importada). Antes ela
		// passava de sRGB para linear outra vez, e a casca ocre da folha do Blender virava uma massa preta no jogo.
		vec3 c = clamp(COLOR.rgb, 0.0, 1.0);
		c = max(c, PISO);  // nem a junta mais funda fica preto puro
		c *= 1.0 + t * 0.35;
		c = mix(c, c.gbr, abs(t) * 0.08);
		vec3 lum_peso = vec3(0.2126, 0.7152, 0.0722);
		vec3 tinta = casca_tom.rgb / max(dot(casca_tom.rgb, lum_peso), 0.01);
		c = max(mix(c, dot(c, lum_peso) * tinta, casca_tom.a) * casca_escuro, PISO);
		c = mix(c, c * vec3(0.7, 0.36, 0.46), v_elite);
		ALBEDO = c;
		ROUGHNESS = 0.38;
		SPECULAR = 0.55;
		CLEARCOAT = 0.45;
		CLEARCOAT_ROUGHNESS = 0.22;
		// de longe, a luz de contorno cresce na cor da casca (doc §109): a 60 m de cima o bicho ainda se separa do chão
		float longe = smoothstep(CONTORNO.x, CONTORNO.y, length(VERTEX));
		RIM = mix(0.25, 0.65, longe);
		RIM_TINT = mix(0.6, 0.9, longe);
		if (v_elite > 0.5) {
			RIM = 0.45;
			EMISSION = roxo * 0.012;  // um fio de roxo na casca escura: de longe a massa se lê; de perto, as frestas
		}
	} else if (tipo == 3) {
		vec3 n = normalize(v_no);
		if (UV.x > 0.5) {
			// a face chapada (as facetas da armadura): a normal refeita pela derivada da posição na peça; a malha vem
			// lisa, com os vértices divididos entre as faces (tools/aliens_alta.py, `para_objeto`)
			vec3 nf = normalize(cross(dFdx(v_po), dFdy(v_po)));
			n = dot(nf, n) < 0.0 ? -nf : nf;
		}
		vec3 w = pow(abs(n), vec3(4.0));
		w /= max(w.x + w.y + w.z, 0.0001);
		vec4 cv = clamp(COLOR, 0.0, 1.0);  // (presa: com MSAA a cor de um triângulo fino é lida fora dele, doc §40.1)
		vec4 lum = tri4(pele_cor, v_po, w) / max(pele_media, vec4(0.02));
		lum = pow(max(lum, vec4(0.0)), pele_contraste);
		vec3 c = mix(lum.r * pele_a, lum.g * pele_b, cv.r);
		c = mix(c, lum.b * pele_c, cv.g);
		c = mix(c, lum.a * pele_pe, cv.a) * mix(0.4, 1.0, cv.b);
		c *= 1.0 + t * 0.3;
		c = mix(c, c.gbr, abs(t) * 0.06);
		vec3 lum_peso = vec3(0.2126, 0.7152, 0.0722);
		vec3 tinta = casca_tom.rgb / max(dot(casca_tom.rgb, lum_peso), 0.01);
		c = mix(c, dot(c, lum_peso) * tinta, casca_tom.a) * casca_escuro;
		c = mix(c, c * vec3(0.7, 0.36, 0.46), v_elite);
		ALBEDO = c;
		vec4 rx = texture(pele_rel, v_po.zy);
		vec4 ry = texture(pele_rel, v_po.xz);
		vec4 rz = texture(pele_rel, v_po.xy);
		ROUGHNESS = mix(clamp((rx.b * w.x + ry.b * w.y + rz.b * w.z) * pele_aspero, 0.05, 1.0), 0.5, cv.a);
		SPECULAR = 0.5;
		CLEARCOAT = 0.15 * (1.0 - cv.a);
		CLEARCOAT_ROUGHNESS = 0.3;
		vec3 nm = tri_relevo(rx, ry, rz, n, w, pele_relevo * (1.0 - 0.6 * cv.a));
		NORMAL = normalize(nm.x * normalize(v_ex) + nm.y * normalize(v_ey) + nm.z * normalize(v_ez));
		float longe = smoothstep(CONTORNO.x, CONTORNO.y, length(VERTEX));
		RIM = mix(0.25, 0.65, longe);
		RIM_TINT = mix(0.6, 0.9, longe);
		if (v_elite > 0.5) {
			RIM = 0.45;
			EMISSION = roxo * 0.012;
		}
	} else if (tipo == 4) {
		vec3 c = texture(foto_cor, UV).rgb * 0.8;  // (a foto já traz um pouco de luz)
		c *= 1.0 + t * 0.3;
		c = mix(c, c.gbr, abs(t) * 0.06);
		vec3 lum_peso = vec3(0.2126, 0.7152, 0.0722);
		vec3 tinta = casca_tom.rgb / max(dot(casca_tom.rgb, lum_peso), 0.01);
		c = mix(c, dot(c, lum_peso) * tinta, casca_tom.a) * casca_escuro;
		c = mix(c, c * vec3(0.7, 0.36, 0.46), v_elite);
		ALBEDO = c;
		ROUGHNESS = 0.58;
		SPECULAR = 0.35;
		CLEARCOAT = 0.1;
		CLEARCOAT_ROUGHNESS = 0.35;
		float longe = smoothstep(CONTORNO.x, CONTORNO.y, length(VERTEX));
		RIM = mix(0.25, 0.65, longe);
		RIM_TINT = mix(0.6, 0.9, longe);
		if (v_elite > 0.5) {
			RIM = 0.45;
			EMISSION = roxo * 0.012;
		}
	} else if (tipo == 1) {
		ALBEDO = vec3(0.08, 0.03, 0.01);
		ROUGHNESS = 0.5;
		float pulso = 0.8 + 0.2 * sin(TIME * mix(2.3, 5.5, v_elite) + v_tom * 40.0);
		EMISSION = mix(brasa, roxo, v_elite) * mix(3.2, 4.2, v_elite) * pulso * (1.0 - 0.92 * v_morto);
	} else {
		ALBEDO = vec3(0.1, 0.28, 0.05);
		ROUGHNESS = 0.16;
		SPECULAR = 0.8;
		EMISSION = acido * (1.0 + 0.25 * sin(TIME * 3.0 + v_tom * 20.0)) * (1.0 - 0.85 * v_morto);
	}
	// (o golpe levado acendia o bicho de laranja por um instante, doc §28; tirado a pedido, doc §53: o acerto se
	// vê pela gosma da §49. O `v_golpe` segue chegando, sem uso.)
	if (v_morto > 0.5) {
		ALBEDO *= 0.5;
		ROUGHNESS = 0.7;
		CLEARCOAT = 0.0;
		// a carcaça queimada pelo lança-chamas (doc §112, a H3): carvão, com brasas em pontos que apagam em 6 s
		if (v_golpe > 0.4) {
			ALBEDO = mix(ALBEDO, vec3(0.012, 0.01, 0.009), 0.85);
			// veios de brasa: um ruído suave em duas escalas, só o alto dele acende
			float n = ruido3(v_local * 9.0) * 0.65 + ruido3(v_local * 23.0 + 7.3) * 0.35;
			float veio = smoothstep(0.6, 0.72, n);
			float acesa = (v_golpe - 0.5) * 2.0;
			EMISSION = brasa * veio * acesa * (1.3 + 0.5 * sin(TIME * 4.0 + n * 25.0));
		}
	}
}
