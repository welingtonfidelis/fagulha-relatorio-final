// O corpo dos insetos (doc §28): as peças vêm do Blender (tools/insetos.py) com a cor da casca nos vértices; o
// C++ monta cada peça e escreve o dado livre do MultiMesh:
// INSTANCE_CUSTOM = (golpe levado 0..1, elite 0/1, morto 0/1, tom 0..1).
// A elite (doc §78): a casca mais escura e puxada para o vinho, e as frestas acesas em roxo, pulsando mais depressa,
// para ser lida no meio da massa.
// `tipo` diz o material da superfície: 0 a casca (quitina), 1 as frestas acesas (brasa), 2 o ácido do cuspidor.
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

const vec3 PISO = vec3(0.028, 0.018, 0.011);  // a cor mais escura da casca, linear (doc §109)
const vec2 CONTORNO = vec2(18.0, 70.0);  // m da câmera em que a luz de contorno começa a crescer e fica inteira

varying float v_golpe;
varying vec3 v_local;  // o canto na malha: as brasas da carcaça queimada andam com ela
varying float v_morto;
varying float v_tom;
varying float v_elite;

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
	VERTEX *= k;
	v_golpe = INSTANCE_CUSTOM.x;
	v_local = VERTEX;
	v_morto = INSTANCE_CUSTOM.z;
	v_tom = INSTANCE_CUSTOM.w;
	v_elite = INSTANCE_CUSTOM.y;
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
