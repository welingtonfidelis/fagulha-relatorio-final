class_name Visceral
extends Node3D
## O impacto visceral dos tiros (doc §49), um nó por cena:
## - a bala na carne: um esguicho de gosma na cor da espécie, para a frente e um pouco para trás, e às vezes uma
##   mancha no chão adiante; na couraça do tanque, só faísca;
## - a morte (de qualquer jeito: bala, granada, chama, pisão), lida da fila do enxame: o esguicho para cima,
##   pedaços de casca que voam, quicam e ficam um tempo, e uma mancha grande no chão com respingos em volta;
## - a bala que não pegou em inseto: no chão, um tufo de terra com torrões e a marca; no muro e nos prédios,
##   faíscas e uma marca escura com trincas; a explosão deixa uma mancha queimada.
## As manchas, as marcas e os pedaços ficam em MultiMesh com limite (o mais velho dá lugar ao novo) e as
## partículas têm um teto por quadro, para não pesar com centenas de insetos.
##
## O impacto dos tiros (P6, pedido dele em 2026-12-08: "a bala quase não deixa marca onde bate"): tudo cresceu para
## ser lido na distância da luta (25 a 60 m), pela força do calibre (`forca`: 1 na metralhadora da sonda, menos na
## aranha e nos drones de apoio). No chão, o jato de terra mais alto que a sonda, a poeira que fica no ar e engrossa
## no fogo contínuo, os torrões que voam e ficam, o estalo claro e a marca maior; na pedra, as faíscas, as lascas e
## o pó; no inseto, o esguicho maior e o estalo na cor do sangue; na morte, o estouro de gosma e mais cacos; nas
## explosões perto do chão, a coluna de terra, os torrões e a poeira que demora a baixar.

const MANCHAS := 360
const MARCAS := 240
const PEDACOS := 480  # (os torrões dos tiros no chão também são pedaços)
const MANCHA_VIDA := 45.0
const MARCA_VIDA := 40.0
const PEDACO_VIDA := 18.0
const SOME := 6.0  # os últimos segundos de uma mancha ou marca, apagando
const CRESCE := 0.18  # a mancha nasce pequena e abre neste tempo
const ESGUICHOS_POR_QUADRO := 6  # as partículas são nós: no máximo tantas levas por quadro
const PEDACOS_POR_QUADRO := 60
const MANCHAS_POR_QUADRO := 60
const PERTO := 110.0  # mais longe que isso da câmera, só a mancha e os pedaços (as gotas nem se veem)

## A gosma de cada espécie (corredor, saltador, zumbidor, couraçado, cuspidor, rastejador, ferrão), em sRGB.
const GOSMA := [Color(0.62, 0.66, 0.16), Color(0.55, 0.64, 0.14), Color(0.76, 0.6, 0.15), Color(0.42, 0.46, 0.12),
		Color(0.45, 0.95, 0.2), Color(0.58, 0.6, 0.18), Color(0.62, 0.32, 0.1)]
## A casca dos pedaços (as cores do `tools/insetos.py`).
const CASCA := [Color(0.46, 0.29, 0.13), Color(0.68, 0.5, 0.27), Color(0.46, 0.29, 0.13), Color(0.17, 0.1, 0.06),
		Color(0.46, 0.29, 0.13), Color(0.46, 0.29, 0.13), Color(0.5, 0.22, 0.09)]
const ESCURA := Color(0.17, 0.1, 0.06)

## Para os testes: quantas vezes cada coisa saiu.
static var contagem := {}
## O quanto as partículas claras (a poeira, o respingo da água) acendem: elas não pegam luz, e de noite brilhavam
## no escuro. O `DiaNoite` põe: 1 de dia, menos à noite.
static var claro := 1.0

var altura: Callable  # (x, z) -> o chão, quando o raio não acha nada embaixo
var ultimo_acerto := Vector3.INF  # para as fotos
var ultima_morte := Vector3.INF

var _t := 0.0
var _varrer := 0.0
var _esguichos := 0  # neste quadro
var _pedacos_q := 0
var _manchas_q := 0
var _quadro := -1
var _manchas: Lote
var _marcas: Lote
var _crateras: Lote  # os buracos das balas e das explosões no chão (P6); as marcas ficam para a pedra e os muros
var _pedacos: MultiMeshInstance3D
var _pd_estado := PackedByteArray()  # 0 livre, 1 no ar, 2 no chão
var _pd_pos := PackedVector3Array()
var _pd_vel := PackedVector3Array()
var _pd_giro := PackedVector3Array()
var _pd_base: Array[Basis] = []
var _pd_idade := PackedFloat32Array()
## Os torrões e as lascas de pedra (P6) andam com os cacos, no mesmo lote, mas são desenhados em outro MultiMesh:
## um caroço fosco em vez da lasca brilhante da casca. Cada pedaço aparece só no seu (no outro, fica de escala 0).
var _pd_torrao := PackedByteArray()
var _torroes_mmi: MultiMeshInstance3D
var _pd_prox := 0
var _pd_usados := 0


## Um conjunto de quadros deitados (manchas ou marcas) num MultiMesh: nasce pequeno, apaga no fim e some.
class Lote:
	var mmi: MultiMeshInstance3D
	var vida := 40.0
	var base: Array[Transform3D] = []
	var nasce := PackedFloat32Array()
	var cor := PackedColorArray()
	var prox := 0
	var usados := 0
	var frescos: Array[int] = []

	func _init(maximo: int, imagem: String, aspero: float, especular: float, vida_: float) -> void:
		vida = vida_
		base.resize(maximo)
		nasce.resize(maximo)
		cor.resize(maximo)
		var quadro := PlaneMesh.new()
		quadro.size = Vector2.ONE
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/jogo/mancha.gdshader")
		m.set_shader_parameter("folha", load("res://assets/fx/visceral/%s.png" % imagem))
		m.set_shader_parameter("aspero", aspero)
		m.set_shader_parameter("especular", especular)
		quadro.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = quadro
		mm.instance_count = maximo
		mm.visible_instance_count = 0
		mmi = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1000, 8000))

	func por(t: Transform3D, c: Color, agora: float) -> void:
		var k := prox
		prox = (prox + 1) % base.size()
		usados = mini(base.size(), usados + 1)
		var mm := mmi.multimesh
		mm.visible_instance_count = usados
		base[k] = t
		nasce[k] = agora
		cor[k] = c
		mm.set_instance_custom_data(k, Color(float(randi() % 4), 0, 0, 0))
		mm.set_instance_color(k, c.srgb_to_linear())
		mm.set_instance_transform(k, _encolhido(t, 0.35))
		frescos.append(k)

	## Os que acabaram de nascer abrem; os velhos apagam e somem. `tudo` passa por todos (a cada meio segundo).
	func andar(agora: float, tudo: bool) -> void:
		var mm := mmi.multimesh
		var ainda: Array[int] = []
		for k in frescos:
			var f := clampf((agora - nasce[k]) / Visceral.CRESCE, 0.0, 1.0)
			mm.set_instance_transform(k, _encolhido(base[k], lerpf(0.35, 1.0, 1.0 - (1.0 - f) * (1.0 - f))))
			if f < 1.0:
				ainda.append(k)
		frescos = ainda
		if not tudo:
			return
		for k in usados:
			var idade := agora - nasce[k]
			if idade < vida - Visceral.SOME or nasce[k] < -1e8:
				continue
			if idade >= vida:
				nasce[k] = -1e9
				mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -1000, 0)))
				continue
			var c := cor[k]
			c.a *= clampf((vida - idade) / Visceral.SOME, 0.0, 1.0)
			mm.set_instance_color(k, c.srgb_to_linear())

	static func _encolhido(t: Transform3D, f: float) -> Transform3D:
		return Transform3D(t.basis * Basis.from_scale(Vector3(f, 1.0, f)), t.origin)


## A cena tem um; quem atira chama os estáticos abaixo, que o criam na primeira vez.
static func da_cena(no: Node) -> Visceral:
	if no == null or not no.is_inside_tree():
		return null
	var raiz := no.get_tree().current_scene
	if raiz == null:
		return null
	var v := raiz.get_node_or_null("Visceral") as Visceral
	if v == null:
		v = Visceral.new()
		v.name = "Visceral"
		raiz.add_child(v)
	return v


static func _contar(nome: String) -> void:
	contagem[nome] = int(contagem.get(nome, 0)) + 1


## A bala entrou num inseto (o dicionário do `segmento`); `de` é de onde ela veio.
static func acerto(pai: Node, r: Dictionary, de := Vector3.INF, forca := 1.0) -> void:
	var v := da_cena(pai)
	if v and r.has("ponto"):
		v._acerto(r, de, forca)


## As mortes da fila do enxame (`tirar_mortes`: x, y, z, espécie de quatro em quatro).
static func mortes(pai: Node, fila: PackedFloat32Array) -> void:
	var v := da_cena(pai)
	if v == null:
		return
	for k in range(0, fila.size() - 3, 4):
		v._morte(Vector3(fila[k], fila[k + 1], fila[k + 2]), int(fila[k + 3]))


## A bala terminou em `ponto` sem pegar em inseto, vindo na direção `dir`: chão ou muro.
static func bateu(pai: Node, ponto: Vector3, dir: Vector3, forca := 1.0) -> void:
	var v := da_cena(pai)
	if v and ponto.is_finite():
		v._bateu(ponto, dir, forca)


## Se `p` está embaixo da água de um lago, o ponto na superfície acima dele; senão, o próprio `p` (P6): a explosão
## que pega no fundo do lago sai na água, não no fundo.
static func na_superficie(p: Vector3) -> Vector3:
	var m := Mundo.atual
	if m == null or not p.is_finite() or m.agua_nivel == -INF or p.y >= m.agua_nivel:
		return p
	if m.agua(p.x, p.z) == -INF:
		return p
	return Vector3(p.x, m.agua_nivel, p.z)


## Onde o segmento de `a` a `b` (um passo de uma granada ou de um foguete) entra na água de um lago; INF se não
## entra (P6): a espoleta pega na água, e o estouro sai nela, não no fundo.
static func cruza_agua(a: Vector3, b: Vector3) -> Vector3:
	var m := Mundo.atual
	if m == null or m.agua_nivel == -INF or not (a.y >= m.agua_nivel and b.y < m.agua_nivel):
		return Vector3.INF
	var c := a.lerp(b, (a.y - m.agua_nivel) / maxf(1e-4, a.y - b.y))
	c.y = m.agua_nivel
	return c if m.agua(c.x, c.z) > -INF else Vector3.INF


## Uma explosão perto do chão deixa a terra queimada.
static func cratera(pai: Node, ponto: Vector3, raio: float) -> void:
	var v := da_cena(pai)
	if v and ponto.is_finite():
		v._cratera(ponto, raio)


func _init() -> void:
	top_level = true
	_manchas = Lote.new(MANCHAS, "gosma", 0.22, 0.65, MANCHA_VIDA)
	_marcas = Lote.new(MARCAS, "marca", 0.9, 0.2, MARCA_VIDA)
	_crateras = Lote.new(MARCAS, "cratera", 0.95, 0.15, MARCA_VIDA)
	_pd_estado.resize(PEDACOS)
	_pd_pos.resize(PEDACOS)
	_pd_vel.resize(PEDACOS)
	_pd_giro.resize(PEDACOS)
	_pd_base.resize(PEDACOS)
	_pd_idade.resize(PEDACOS)
	_pd_torrao.resize(PEDACOS)
	var lasca := PrismMesh.new()  # um caco de casca: triângulo torto e fino
	lasca.size = Vector3(0.22, 0.05, 0.16)
	lasca.left_to_right = 0.25
	var casca := StandardMaterial3D.new()
	casca.vertex_color_use_as_albedo = true
	casca.vertex_color_is_srgb = true
	casca.roughness = 0.38
	casca.clearcoat_enabled = true
	casca.clearcoat = 0.5
	casca.clearcoat_roughness = 0.25
	lasca.material = casca
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = lasca
	mm.instance_count = PEDACOS
	mm.visible_instance_count = 0
	_pedacos = MultiMeshInstance3D.new()
	_pedacos.multimesh = mm
	_pedacos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pedacos.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1000, 8000))
	var caroco := SphereMesh.new()  # um torrão: uma bola de poucas faces, achatada pela escala de cada um
	caroco.radius = 0.09
	caroco.height = 0.13
	caroco.radial_segments = 5
	caroco.rings = 3
	var fosco := StandardMaterial3D.new()
	fosco.vertex_color_use_as_albedo = true
	fosco.vertex_color_is_srgb = true
	fosco.roughness = 0.95
	caroco.material = fosco
	var mt := MultiMesh.new()
	mt.transform_format = MultiMesh.TRANSFORM_3D
	mt.use_colors = true
	mt.mesh = caroco
	mt.instance_count = PEDACOS
	mt.visible_instance_count = 0
	_torroes_mmi = MultiMeshInstance3D.new()
	_torroes_mmi.multimesh = mt
	_torroes_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torroes_mmi.custom_aabb = _pedacos.custom_aabb


func _ready() -> void:
	add_child(_manchas.mmi)
	add_child(_marcas.mmi)
	add_child(_crateras.mmi)
	add_child(_pedacos)
	add_child(_torroes_mmi)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	_varrer -= delta
	var tudo := _varrer <= 0.0
	if tudo:
		_varrer = 0.5
	_manchas.andar(_t, tudo)
	_marcas.andar(_t, tudo)
	_crateras.andar(_t, tudo)
	_andar_pedacos(delta)


## Os tetos por quadro voltam a zero no quadro seguinte.
func _novo_quadro() -> void:
	var q := Engine.get_process_frames()
	if q != _quadro:
		_quadro = q
		_esguichos = 0
		_pedacos_q = 0
		_manchas_q = 0


func _perto(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam == null or cam.global_position.distance_to(p) < PERTO


func _pode_esguicho(p: Vector3) -> bool:
	_novo_quadro()
	if _esguichos >= ESGUICHOS_POR_QUADRO or not _perto(p):
		return false
	_esguichos += 1
	return true


# ---------------------------------------------------------------- a carne

func _acerto(r: Dictionary, de: Vector3, f := 1.0) -> void:
	var p: Vector3 = r["ponto"]
	var dir := Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)).normalized()
	if de.is_finite() and de.distance_to(p) > 0.05:
		dir = (p - de).normalized()
	if bool(r.get("blindado", false)):
		# na couraça a bala bate e salta (doc §110, a H2): faísca de metal, branca e azulada, e o risco da bala
		# ricocheteando para cima e para o lado, sem gosma. Ensina a atirar nas costas.
		_contar("couraca")
		if _pode_esguicho(p):
			EfeitosTiro.impacto(self, p, 0.6 * f)
			EfeitosTiro._leva(self, p, "spark_06", Color(0.85, 0.92, 1.0), true, 10, 0.3, 0.42 * f, Vector2(5.0, 11.0), Vector3(0, -12.0, 0),
					55.0, 0.3, (-dir + Vector3(0, 0.6, 0)).normalized())
			var lado := Vector3(-dir.z, 0.0, dir.x) * (1.0 if randf() < 0.5 else -1.0)
			var ric := (-dir * 0.5 + Vector3.UP * 0.6 + lado * randf_range(0.4, 0.9)).normalized()
			EfeitosTiro.risco(self, p, p + ric * randf_range(3.0, 5.0), Color(1.0, 0.92, 0.75), 0.7)
		return
	_contar("acerto")
	ultimo_acerto = p
	var cor: Color = GOSMA[clampi(int(r.get("especie", 0)), 0, GOSMA.size() - 1)]
	if _pode_esguicho(p):
		# a faísca do acerto (doc §110, a H2): um clarão curto na cor do sangue da espécie, que se lê de longe
		EfeitosTiro._leva(self, p - dir * 0.1, "light_02", cor.lightened(0.35), true, 1, 0.09, 1.5 * f, Vector2.ZERO, Vector3.ZERO, 0.0, 1.7)
		EfeitosTiro._leva(self, p, "spark_06", cor.lightened(0.5), true, 5, 0.22, 0.36 * f, Vector2(4.0, 8.0), Vector3(0, -10.0, 0), 60.0,
				0.3, (-dir + Vector3(0, 0.4, 0)).normalized())
		# o grosso sai para a frente, pelo outro lado do corpo; um pouco volta pela entrada; e uma névoa que se vê de
		# longe (P6: antes, a 30 m, o acerto quase não aparecia)
		var saida := p + dir * 0.35
		EfeitosTiro._leva(self, saida, "visceral/gota", cor, false, 14, 0.65, 0.22 * f, Vector2(3.0, 7.5), Vector3(0, -13, 0), 26.0,
				0.8, (dir + Vector3(0, 0.25, 0)).normalized())
		EfeitosTiro._leva(self, p - dir * 0.05, "visceral/gota", cor, false, 6, 0.45, 0.16 * f, Vector2(1.2, 3.5), Vector3(0, -13, 0),
				45.0, 0.8, (-dir + Vector3(0, 0.7, 0)).normalized())
		EfeitosTiro._leva(self, saida, "smoke_07", Color(cor.r, cor.g, cor.b, 0.6), false, 3, 0.7, 1.0 * f, Vector2(0.6, 2.0),
				Vector3(0, -1.5, 0), 30.0, 2.0, dir)
	if randf() < 0.6:
		var plano := Vector3(dir.x, 0.0, dir.z)
		var chao := p + plano.normalized() * randf_range(0.4, 1.6) if plano.length() > 0.05 else p
		_mancha(chao, cor, randf_range(0.7, 1.3))


func _morte(p: Vector3, esp: int) -> void:
	_contar("morte")
	ultima_morte = p
	esp = clampi(esp, 0, GOSMA.size() - 1)
	var cor: Color = GOSMA[esp]
	if _pode_esguicho(p):
		# o estouro (P6): o estalo na cor do sangue, a gosma para cima e em roda, e a névoa que abre
		EfeitosTiro._leva(self, p, "light_02", cor.lightened(0.4), true, 1, 0.1, 2.2, Vector2.ZERO, Vector3.ZERO, 0.0, 1.6)
		EfeitosTiro._leva(self, p, "visceral/gota", cor, false, 26, 0.9, 0.24, Vector2(3.0, 8.0), Vector3(0, -13, 0), 75.0,
				0.8, Vector3.UP)
		EfeitosTiro._leva(self, p, "smoke_07", Color(cor.r, cor.g, cor.b, 0.6), false, 4, 0.9, 1.4, Vector2(0.6, 2.0),
				Vector3(0, -1.0, 0), 70.0, 2.1, Vector3.UP)
	_novo_quadro()
	var quantos := randi_range(5, 9) if _pedacos_q < PEDACOS_POR_QUADRO else 0
	for k in quantos:
		var casca: Color = CASCA[esp].lerp(ESCURA, randf() * 0.5).lightened(randf() * 0.2)
		var vel := Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)).normalized() * randf_range(1.2, 3.5)
		vel.y = randf_range(2.5, 5.5)
		_pedaco(p + Vector3(randf_range(-0.15, 0.15), 0.0, randf_range(-0.15, 0.15)), vel, casca)
	_pedacos_q += quantos
	_mancha(p, cor, randf_range(1.8, 2.8))
	for k in randi_range(1, 3):
		var a := randf() * TAU
		_mancha(p + Vector3(cos(a), 0.0, sin(a)) * randf_range(0.9, 1.8), cor, randf_range(0.5, 1.0))


# ---------------------------------------------------------------- o chão e o muro

func _bateu(ponto: Vector3, dir: Vector3, f := 1.0) -> void:
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.DOWN
	var agua := _superficie_no_caminho(ponto, dir)
	if agua.is_finite():
		_agua(agua, dir, f)
		return
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(ponto - dir * 0.6, ponto + dir * 0.6, 1 | 2 | 4))
	var pos := ponto
	var n := Vector3.UP
	if hit.is_empty() or hit["collider"] is CharacterBody3D or hit["collider"] is RigidBody3D:
		if absf(ponto.y - _chao(ponto.x, ponto.z)) > 0.3:
			return  # no ar (passou do alcance) ou em algo que anda: nada fica
		pos.y = _chao(ponto.x, ponto.z)
		n = _normal(pos.x, pos.z)
	else:
		pos = hit["position"]
		n = hit["normal"]
	var no_chao := n.y > 0.65 and absf(pos.y - _chao(pos.x, pos.z)) < 0.35
	var sobe := (n + (-dir).slide(n) * 0.5).normalized()
	if no_chao:
		_contar("chao")
		var terra := Acabamento.poeira
		if _pode_esguicho(pos):
			# o estalo, o jato de terra (mais alto que a sonda na metralhadora dela), os respingos e a poeira que
			# fica no ar: no fogo contínuo ela engrossa e mostra onde a rajada está batendo
			EfeitosTiro._leva(self, pos + n * 0.15, "light_02", Color(1.0, 0.86, 0.62), true, 1, 0.06, 1.0 * f, Vector2.ZERO,
					Vector3.ZERO, 0.0, 1.4)
			# (a poeira é mais clara que o chão: pega sol e se destaca dele; o jato é mais escuro, a terra de baixo)
			var clara := terra.lightened(0.3) * claro
			EfeitosTiro._leva(self, pos, "dirt_02", Color(terra.r, terra.g, terra.b, 1.0).darkened(0.15), false, 6, 0.85, 1.7 * f,
					Vector2(6.0, 12.0) * sqrt(f), Vector3(0, -10.0, 0), 12.0, 2.0, sobe)
			EfeitosTiro._leva(self, pos + n * 0.2, "smoke_02", Color(clara.r, clara.g, clara.b, 0.75), false, 3, 1.2, 1.4 * f,
					Vector2(1.5, 3.5), Vector3(0, -1.0, 0), 35.0, 2.2, sobe)
			EfeitosTiro._leva(self, pos, "visceral/gota", terra.darkened(0.4), false, 10, 0.6, 0.09 * f, Vector2(3.0, 7.0),
					Vector3(0, -14, 0), 40.0, 1.0, sobe)
			if randf() < 0.5:  # (a poeira que fica dura 3 s: uma bala sim, outra não, para não juntar nós demais)
				EfeitosTiro._leva(self, pos + n * 0.3, "smoke_07", Color(clara.r, clara.g, clara.b, 0.5), false, 2, 3.0, 2.2 * f,
						Vector2(0.3, 1.0), Vector3(0, 0.15, 0), 70.0, 2.4, sobe)
		_torroes(pos + n * 0.1, sobe, terra.darkened(0.3), 2 + int(randf() < 0.5 * f), f)
		_cratera_no_chao(pos, n, terra.darkened(0.35), randf_range(0.75, 1.05) * f)
	else:
		_contar("muro")
		var pedra := Color(0.46, 0.43, 0.4)
		if _pode_esguicho(pos):
			EfeitosTiro.impacto(self, pos, 0.9 * f)
			EfeitosTiro._leva(self, pos, "smoke_07", Color(0.62, 0.6, 0.57, 0.55), false, 2, 1.6, 1.1 * f, Vector2(0.5, 1.6),
					Vector3(0, 0.3, 0), 50.0, 2.2, sobe)
		_torroes(pos + n * 0.1, sobe, pedra, 2 + int(randf() < 0.5 * f), f * 0.8)
		_marca(pos, n, Color(0.16, 0.15, 0.14), randf_range(0.45, 0.6) * f, 2 + randi() % 2)


## Onde a bala que terminou em `ponto` (no fundo de um lago) cruzou a água; INF se ela não passou por água.
func _superficie_no_caminho(ponto: Vector3, dir: Vector3) -> Vector3:
	var m := Mundo.atual
	if m == null or m.agua_nivel == -INF or ponto.y >= m.agua_nivel - 0.02:
		return Vector3.INF
	var s := Vector3(ponto.x, m.agua_nivel, ponto.z)
	if dir.y < -0.02:
		s = ponto - dir * ((m.agua_nivel - ponto.y) / -dir.y)
		s.y = m.agua_nivel
	if m.agua(s.x, s.z) == -INF:
		return Vector3.INF
	return s


## A bala na água (P6, pedido dele): a coluna branca do respingo, as gotas, a névoa baixa e o anel que abre na
## superfície. Nada fica: sem buraco e sem torrões.
func _agua(s: Vector3, dir: Vector3, f: float) -> void:
	_contar("agua")
	if not _pode_esguicho(s):
		return
	var branca := Color(0.86, 0.93, 0.97) * claro
	var sobe := (Vector3.UP + (-dir).slide(Vector3.UP) * 0.35).normalized()
	EfeitosTiro._leva(self, s, "dirt_02", Color(branca.r, branca.g, branca.b, 0.8), false, 6, 0.75, 1.2 * f,
			Vector2(5.0, 10.0) * sqrt(f), Vector3(0, -12.0, 0), 8.0, 1.7, sobe)
	EfeitosTiro._leva(self, s, "visceral/gota", Color(branca.r, branca.g, branca.b, 1.0), false, 14, 0.7, 0.08 * f,
			Vector2(3.0, 8.0), Vector3(0, -14, 0), 30.0, 1.0, sobe)
	EfeitosTiro._leva(self, s + Vector3(0, 0.3, 0), "smoke_07", Color(branca.r, branca.g, branca.b, 0.35), false, 2, 1.3,
			1.4 * f, Vector2(0.3, 1.2), Vector3(0, -0.3, 0), 50.0, 2.0, Vector3.UP)
	EfeitosTiro.anel_agua(self, s, 1.6 * f, 0.9, claro)


## A explosão na água: a coluna alta, a chuva de gotas, a névoa que fica e dois anéis que correm pela superfície.
func _agua_grande(s: Vector3, raio: float) -> void:
	_contar("agua_grande")
	if not _perto(s):
		return
	var branca := Color(0.86, 0.93, 0.97) * claro
	EfeitosTiro._leva(self, s, "dirt_02", Color(branca.r, branca.g, branca.b, 0.85), false, 14, 1.6, clampf(raio * 0.6, 1.0, 3.5),
			Vector2(8.0, 16.0), Vector3(0, -12.0, 0), 15.0, 1.8, Vector3.UP)
	EfeitosTiro._leva(self, s, "visceral/gota", Color(branca.r, branca.g, branca.b, 1.0), false, 30, 1.4, 0.14,
			Vector2(5.0, 12.0), Vector3(0, -14, 0), 35.0, 1.0, Vector3.UP)
	EfeitosTiro._leva(self, s + Vector3(0, 0.6, 0), "smoke_10", Color(branca.r, branca.g, branca.b, 0.45), false, 4, 3.0,
			clampf(raio * 1.4, 1.6, 7.0), Vector2(0.4, 1.6), Vector3(0, -0.2, 0), 80.0, 2.2, Vector3.UP)
	EfeitosTiro.anel_agua(self, s, raio * 2.5, 1.4, claro)
	EfeitosTiro.anel_agua(self, s, raio * 4.0, 2.4, claro * 0.7)


## Os torrões (ou as lascas de pedra) que um tiro arranca: voam em leque para o lado de `sobe` e ficam no chão como
## os cacos de casca.
func _torroes(p: Vector3, sobe: Vector3, cor: Color, quantos: int, f: float) -> void:
	_novo_quadro()
	if _pedacos_q >= PEDACOS_POR_QUADRO or not _perto(p):
		return
	_pedacos_q += quantos
	for k in quantos:
		var lado := Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)) * randf_range(1.0, 2.8)
		var vel := sobe * randf_range(3.0, 6.0) * sqrt(f) + lado
		_pedaco(p, vel, cor.lightened(randf() * 0.15), true)


func _cratera(ponto: Vector3, raio: float) -> void:
	var sup := na_superficie(Vector3(ponto.x, minf(ponto.y, _chao(ponto.x, ponto.z)), ponto.z))
	var m := Mundo.atual
	# (a altura no Vector3 tem menos casas que o nível: comparar com folga)
	if m != null and m.agua_nivel > -INF and absf(sup.y - m.agua_nivel) < 0.01 and ponto.y - m.agua_nivel < raio * 0.8:
		_agua_grande(sup, raio)
		return
	var h := _chao(ponto.x, ponto.z)
	if ponto.y - h > raio * 0.8:
		return  # estourou no ar
	_contar("cratera")
	var pos := Vector3(ponto.x, h, ponto.z)
	var n := _normal(pos.x, pos.z)
	var terra := Acabamento.poeira
	# a terra que a explosão joga para cima (P6): a coluna, os torrões em roda e a poeira que demora a baixar; no chão,
	# a marca escura com a terra espalhada em volta
	if _perto(pos):
		EfeitosTiro._leva(self, pos, "dirt_02", Color(terra.r, terra.g, terra.b, 0.95), false, 10, 1.3, clampf(raio * 0.55, 0.8, 3.0),
				Vector2(6.0, 12.0), Vector3(0, -12.0, 0), 28.0, 1.6, n)
		EfeitosTiro._leva(self, pos + Vector3(0, 0.5, 0), "smoke_10", Color(terra.r, terra.g, terra.b, 0.55), false, 4, 4.0,
				clampf(raio * 1.2, 1.5, 6.0), Vector2(0.4, 1.4), Vector3(0, 0.2, 0), 80.0, 2.2, n)
		_novo_quadro()
		var quantos := mini(10, 4 + roundi(raio)) if _pedacos_q < PEDACOS_POR_QUADRO else 0
		_pedacos_q += quantos
		for k in quantos:
			var a := randf() * TAU
			var vel := Vector3(cos(a), 0.0, sin(a)) * randf_range(2.0, 5.0) + Vector3.UP * randf_range(4.0, 9.0)
			_pedaco(pos + Vector3(0, 0.2, 0), vel, terra.darkened(randf_range(0.4, 0.6)), true)
	_cratera_no_chao(pos, n, terra.darkened(0.12), clampf(raio * 2.0, 1.6, 9.0))  # (mais clara: grande e escura, era óleo)


# ---------------------------------------------------------------- manchas, marcas e pedaços

## Uma mancha de gosma deitada no que houver embaixo de `p` (chão ou piso), virada para a cara dele.
func _mancha(p: Vector3, cor: Color, tam: float) -> void:
	_novo_quadro()
	if _manchas_q >= MANCHAS_POR_QUADRO:
		return
	_manchas_q += 1
	var pos := Vector3(p.x, _chao(p.x, p.z), p.z)
	var n := _normal(p.x, p.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p - Vector3(0, 4.0, 0), 1 | 2))
	if not hit.is_empty() and not (hit["collider"] is CharacterBody3D or hit["collider"] is RigidBody3D):
		pos = hit["position"]
		n = hit["normal"]
	var c := cor.darkened(randf_range(0.0, 0.25))
	c.a = randf_range(0.82, 0.95)
	_manchas.por(_deitado(pos, n, tam, 0.035), c, _t)


func _marca(pos: Vector3, n: Vector3, cor: Color, tam: float, cel: int) -> void:
	var c := cor
	c.a = 0.92
	_marcas.por(_deitado(pos, n, tam, 0.02), c, _t)
	_marcas.mmi.multimesh.set_instance_custom_data((_marcas.prox - 1 + MARCAS) % MARCAS, Color(float(cel), 0, 0, 0))


## O quadro deitado na superfície de normal `n`, girado ao acaso, um fio acima dela.
## Um buraco no chão (a folha `cratera`): o fundo escuro, a borda revirada e a terra jogada em volta.
func _cratera_no_chao(pos: Vector3, n: Vector3, cor: Color, tam: float) -> void:
	var c := cor
	c.a = 0.95
	_crateras.por(_deitado(pos, n, tam, 0.02), c, _t)


func _deitado(pos: Vector3, n: Vector3, tam: float, folga: float) -> Transform3D:
	n = n.normalized() if n.length() > 0.01 else Vector3.UP
	var b := Basis(Quaternion(Vector3.UP, n)) if n.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	b = b * Basis(Vector3.UP, randf() * TAU) * Basis.from_scale(Vector3(tam, 1.0, tam))
	return Transform3D(b, pos + n * folga)


func _pedaco(p: Vector3, vel: Vector3, cor: Color, torrao := false) -> void:
	var k := _pd_prox
	_pd_prox = (_pd_prox + 1) % PEDACOS
	_pd_usados = mini(PEDACOS, _pd_usados + 1)
	_pedacos.multimesh.visible_instance_count = _pd_usados
	_torroes_mmi.multimesh.visible_instance_count = _pd_usados
	_pd_estado[k] = 1
	_pd_pos[k] = p
	_pd_vel[k] = vel
	_pd_giro[k] = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(8.0, 18.0)
	_pd_base[k] = Basis(Vector3(randf(), randf(), randf()).normalized(), randf() * TAU) * Basis.from_scale(Vector3.ONE * randf_range(0.6, 1.4))
	_pd_idade[k] = 0.0
	_pd_torrao[k] = 1 if torrao else 0
	var desenha := _torroes_mmi.multimesh if torrao else _pedacos.multimesh
	var esconde := _pedacos.multimesh if torrao else _torroes_mmi.multimesh
	esconde.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -1000, 0)))
	desenha.set_instance_color(k, cor)
	_contar("pedaco")


func _andar_pedacos(delta: float) -> void:
	var cacos := _pedacos.multimesh
	var torroes := _torroes_mmi.multimesh
	for k in _pd_usados:
		var e := _pd_estado[k]
		var mm := torroes if _pd_torrao[k] else cacos
		if e == 1:
			var v := _pd_vel[k]
			v.y -= 9.8 * delta
			var p := _pd_pos[k] + v * delta
			var w := _pd_giro[k]
			var escala := _pd_base[k].get_scale()
			_pd_base[k] = (Basis(w.normalized(), w.length() * delta) * _pd_base[k].orthonormalized()) * Basis.from_scale(escala)
			var chao := _chao(p.x, p.z)
			if p.y <= chao + 0.02 and v.y < 0.0:
				p.y = chao + 0.02
				if v.y < -2.0:
					v = Vector3(v.x * 0.45, -v.y * 0.25, v.z * 0.45)
					_pd_giro[k] = w * 0.5
				else:
					# deita de chapa, virado ao acaso
					_pd_base[k] = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-0.25, 0.25)) * Basis.from_scale(escala)
					_pd_estado[k] = 2
			_pd_vel[k] = v
			_pd_pos[k] = p
			mm.set_instance_transform(k, Transform3D(_pd_base[k], _pd_pos[k]))
		elif e == 2:
			_pd_idade[k] += delta
			var falta := PEDACO_VIDA - _pd_idade[k]
			if falta <= 0.0:
				_pd_estado[k] = 0
				mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -1000, 0)))
			elif falta < 1.5:
				mm.set_instance_transform(k, Transform3D(_pd_base[k], _pd_pos[k] - Vector3(0, 0.06 * (1.0 - falta / 1.5), 0)))


# ---------------------------------------------------------------- o chão

func _chao(x: float, z: float) -> float:
	if altura.is_valid():
		return float(altura.call(x, z))
	var e := EnxameNo.atual
	if e and is_instance_valid(e) and e.sim:
		return float(e.sim.altura(x, z))
	return TerrenoTeste.altura_rapida(x, z)


func _normal(x: float, z: float) -> Vector3:
	const D := 0.4
	return Vector3(_chao(x - D, z) - _chao(x + D, z), 2.0 * D, _chao(x, z - D) - _chao(x, z + D)).normalized()


## O meio das últimas `n` manchas (fotos).
func meio_das_manchas(n: int) -> Vector3:
	var soma := Vector3.ZERO
	var c := 0
	for i in mini(n, _manchas.usados):
		soma += _manchas.base[(_manchas.prox - 1 - i + MANCHAS) % MANCHAS].origin
		c += 1
	return soma / float(c) if c > 0 else Vector3.INF


## Quantos pedaços estão no chão e quantas manchas e marcas existem (testes e fotos).
func numeros() -> Dictionary:
	var chao := 0
	for k in _pd_usados:
		if _pd_estado[k] == 2:
			chao += 1
	return {"manchas": _manchas.usados, "marcas": _marcas.usados, "crateras": _crateras.usados, "pedacos_no_chao": chao}
