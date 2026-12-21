class_name Pegadas
extends MultiMeshInstance3D
## As pegadas da sonda (relatório §359; o pedido dele, 2026-12-18: "é um veículo pesado, deveria deixar marcas e se
## possível, algumas variam mais profundas ou rasas conforme o tipo de solo"): cada pé que crava deixa a marca do pé
## tripé (o cubo, o dedo grande para fora e os dois de trás abertos 130°) no chão. O quanto ela afunda vem das camadas
## que o Terrain3D pinta ali (`Mundo.pegada`): funda na areia, na neve e na lama, rasa no cascalho, nenhuma na rocha,
## no gelo liso dos lagos e embaixo d'água. A funda dura mais e tem a beira de chão empurrado em volta.
##
## Barato: uma MultiMesh só, de até `MAX` marcas (a mais velha dá lugar à nova), sem sombra e sem luz. A marca
## multiplica a cor do chão já desenhado (`blend_mul`): escurece o fundo e clareia a beira, de dia, de noite e com os
## faróis, sem saber a cor do chão. A parede do lado do sol fica na sombra e a do outro lado clareia (o sol baixo
## faz a sombra maior), e o fundo escurece pouco: um buraco no chão, não um carimbo. A idade e a distância apagam no
## shader.

const MAX := 900  # marcas; andando, uns 6 pés cravam por segundo (2,5 min de caminho)
const TAM := 1.0  # m: o lado do quadrado de cada marca (o pé mede 51 × 43 cm, mais a beira)
const MIN_FUNDO := 0.12  # menos que isto, nenhuma marca
const VIDA := Vector2(45.0, 150.0)  # s: a marca rasa e a funda somem de todo (começam a sumir na metade)
const SOME := Vector2(40.0, 65.0)  # m: começam a sumir e somem de todo, longe da câmera
const ACIMA := 0.045  # m acima do chão, pela normal
const MESMO_LUGAR := 0.12  # m: o pé que crava de novo quase no mesmo lugar (acertando, parado) não marca outra vez
const TORNOZELO := 0.28  # m do tornozelo ao chão
const NO_CHAO := 0.2  # m: o pé a mais que isto acima do relevo pisou em outra coisa (uma pedra, um prédio)
## A cor que o fundo da marca multiplica e o quanto a beira clareia, por bioma.
const TOM := {
	"deserto": [Color(0.78, 0.68, 0.6), 1.0],
	"gelo": [Color(0.8, 0.86, 0.95), 1.0],
	"alagado": [Color(0.6, 0.55, 0.5), 1.0],
	"floresta": [Color(0.7, 0.67, 0.62), 1.0],
}

const SHADER := """
shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tom : source_color = vec3(0.6);
uniform float borda = 1.08;
uniform float agora = 0.0;
uniform vec2 vida = vec2(45.0, 150.0);
uniform vec2 some = vec2(40.0, 65.0);
uniform vec3 luz_dir = vec3(0.0, 1.0, 0.0);  // para onde fica o sol, no mundo
uniform float luz_forca = 1.0;
varying vec2 lp;
varying vec3 luz_l;
varying float fundo;
varying float forca;
varying float semente;

float capsula(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

// o pé tripé: o cubo no meio, o dedo grande para fora (+z) e os dois de trás abertos 130°
float forma(vec2 p) {
	float d = length(p) - 0.085;
	d = min(d, capsula(p, vec2(0.0, 0.04), vec2(0.0, 0.29), 0.058));
	vec2 a = vec2(0.906, -0.423) * 0.19;
	d = min(d, capsula(p, vec2(0.0), a, 0.045));
	d = min(d, capsula(p, vec2(0.0), vec2(-a.x, a.y), 0.045));
	return d;
}

void vertex() {
	lp = VERTEX.xz;
	luz_l = normalize(transpose(mat3(MODEL_MATRIX)) * luz_dir);
	fundo = INSTANCE_CUSTOM.r;
	semente = INSTANCE_CUSTOM.b;
	float idade = agora - INSTANCE_CUSTOM.g;
	float v = mix(vida.x, vida.y, fundo);
	forca = (1.0 - smoothstep(v * 0.5, v, idade)) * smoothstep(-0.05, 0.2, idade);
	forca *= 1.0 - smoothstep(some.x, some.y, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

float borda_de(vec2 p) {
	// a beira quebrada, de chão que esfarela
	return forma(p) + sin(p.x * 37.0 + semente * 17.0) * sin(p.y * 31.0 - semente * 11.0) * 0.006
		+ sin(p.x * 83.0 - p.y * 71.0 + semente * 5.0) * 0.0025;
}

// a altura pela distância à borda: o fundo em -1, a parede numa faixa de 5 cm, a beira de chão empurrado em volta
float altura(float d) {
	// (smoothstep só com a borda de baixo antes da de cima: ao contrário, o resultado é indefinido e muda de placa)
	return smoothstep(-0.035, 0.02, d) - 1.0 + 0.22 * smoothstep(0.0, 0.03, d) * (1.0 - smoothstep(0.035, 0.1, d));
}

void fragment() {
	vec2 p = lp;
	float e = 0.004;
	float d = borda_de(p);
	float h0 = altura(d);
	float hx = altura(borda_de(p + vec2(e, 0.0)));
	float hz = altura(borda_de(p + vec2(0.0, e)));
	float fundo_m = 0.11 * fundo;  // m: a neve, a areia e a lama, 11 cm; o cascalho, uns 3
	vec3 n = normalize(vec3(-(hx - h0) / e * fundo_m, 1.0, -(hz - h0) / e * fundo_m));
	// a luz sobre a marca dividida pela do chão plano em volta, as duas com um pouco de céu: o quanto ela escurece ou
	// clareia ali. Fora do pé o chão é plano e dá 1 certinho; antes (sem o céu e com o divisor preso em 0,25), com o sol
	// baixo o quadrado todo escurecia: os quadrados que ele viu no PC perto do pôr do sol (relatório §360.3)
	float razao = (max(dot(n, luz_l), 0.0) + 0.2) / (max(luz_l.y, 0.0) + 0.2);
	float alto = smoothstep(0.0, 0.15, luz_dir.y);  // com a luz no horizonte, a marca fica só na cor
	float sombra = mix(1.0, clamp(razao, 0.3, 1.7), 0.9 * luz_forca * alto);
	float dentro = 1.0 - smoothstep(-0.02, 0.01, d);
	float k = forca * (0.3 + 0.7 * fundo);
	vec3 f = mix(vec3(1.0), tom, dentro * k);
	f *= mix(1.0, sombra, forca);
	f *= 1.0 - 0.1 * dentro * k;  // menos céu no fundo do buraco
	ALBEDO = f;
}
"""

var total := 0  # testes: as marcas postas desde o começo
var ultima := Vector3.INF  # testes: onde foi a última
var fundo_soma := 0.0  # testes: a soma do fundo delas
var _mm: MultiMesh
var _mat: ShaderMaterial
var _prox := 0
var _agora := 0.0
var _ultimo := {}  # a pata -> onde ela marcou por último (x, z)
var _rng := RandomNumberGenerator.new()
var sol: DirectionalLight3D  # (quem monta dá o do jogo: a sombra dentro da marca segue ele)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1200.0, -300.0, -1200.0), Vector3(2400.0, 900.0, 2400.0))
	var malha := PlaneMesh.new()
	malha.size = Vector2(TAM, TAM)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = malha
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	multimesh = _mm
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	var tom: Array = TOM.get(TerrenoTeste.mundo().bioma, [Color(0.6, 0.6, 0.6), 1.06])
	_mat.set_shader_parameter("tom", tom[0])
	_mat.set_shader_parameter("borda", tom[1])
	_mat.set_shader_parameter("vida", VIDA)
	_mat.set_shader_parameter("some", SOME)
	material_override = _mat
	_rng.randomize()


func _process(delta: float) -> void:
	_agora += delta
	_mat.set_shader_parameter("agora", _agora)
	if sol and is_instance_valid(sol):
		_mat.set_shader_parameter("luz_dir", sol.global_basis.z)
		_mat.set_shader_parameter("luz_forca", clampf(sol.light_energy, 0.25, 1.0) if sol.visible else 0.25)


## O pé `pata` cravou com o tornozelo em `onde`; `fora`: para onde o dedo grande aponta (do quadril para o pé).
func pisou(pata: String, onde: Vector3, fora: Vector3) -> void:
	var m := TerrenoTeste.mundo()
	var x := onde.x
	var z := onde.z
	var h := TerrenoTeste.altura_rapida(x, z)
	if absf(onde.y - TORNOZELO - h) > NO_CHAO:
		return
	if _ultimo.has(pata) and (_ultimo[pata] as Vector2).distance_to(Vector2(x, z)) < MESMO_LUGAR:
		return
	var fundo := m.pegada(x, z)
	if fundo < MIN_FUNDO:
		return
	_ultimo[pata] = Vector2(x, z)
	var d := 0.35
	var n := Vector3(TerrenoTeste.altura_rapida(x - d, z) - TerrenoTeste.altura_rapida(x + d, z), 2.0 * d,
		TerrenoTeste.altura_rapida(x, z - d) - TerrenoTeste.altura_rapida(x, z + d)).normalized()
	var f := Vector3(fora.x, 0.0, fora.z).rotated(Vector3.UP, _rng.randf_range(-0.14, 0.14))
	f = (f - n * f.dot(n)).normalized()
	if not f.is_finite() or f.length_squared() < 0.5:
		return
	var b := Basis(n.cross(f), n, f)
	_mm.set_instance_transform(_prox, Transform3D(b, Vector3(x, h, z) + n * ACIMA))
	_mm.set_instance_custom_data(_prox, Color(clampf(fundo, 0.0, 1.0), _agora, _rng.randf(), 0.0))
	_prox = (_prox + 1) % MAX
	_mm.visible_instance_count = mini(MAX, maxi(_mm.visible_instance_count, _prox if _prox > 0 else MAX))
	total += 1
	fundo_soma += fundo
	ultima = Vector3(x, h, z)
