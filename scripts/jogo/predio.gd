class_name Predio
extends Node3D
## Um prédio da base (doc §8.2): o módulo, o muro (uma célula de 2 m), o portão, a torre leve e o extrator
## (Etapa 1); o painel solar, o poste, o gerador geotérmico, o digestor, a antena, o cilindro de montagem e a
## Forja (Etapa 2). O desenho é feito de peças por código, com o acabamento da §32 (`Acabamento`: placas, poeira
## do planeta, estrago queimando). A vida mora no enxame (C++), que morde: aqui ela só é lida para mostrar o
## estrago. O `fator` é o da rede de energia (a
## `Base` dá): a torre atira e o extrator tira metal nesse ritmo; sem rede, param.
##
## Em obra, o prédio aparece como um holograma que sobe; o drone construtor (`Base`) chama `avancar`. Pronto,
## ele vira estrutura no enxame e ganha colisão. Caído, vira entulho e some.

signal caiu(p: Predio)

const COR_TORRE := Color(1.0, 0.62, 0.28)
# as cores da base (doc §32)
const BRANCO := Color(0.8, 0.81, 0.82)
const CINZA := Color(0.5, 0.51, 0.52)
const GRAFITE := Color(0.2, 0.205, 0.215)
const CONCRETO := Color(0.42, 0.41, 0.39)
const LAMPADA := Color(1.0, 0.86, 0.62)

var tipo := ""
var cel := Vector2i.ZERO  # a célula do canto (menor x, menor z)
var tam := Vector2i.ONE  # em células, já girado
var estr_id := -1
var vida := 1.0
var vida_max := 1.0
var apanhou := INF  # s de jogo desde a última perda de vida (o trilho de alertas, doc §102)
var _vida_lida := false  # a primeira leitura da vida (a de um retrato) não é estrago
var obra := 0.0  # 0 a 1
var pronto := false
var caido := false
var custo := 0
var base: Base
var na_rede := true
var fator := 1.0  # a rede: 1 cheia, 0 parado

# o cilindro de montagem
var interior: InteriorCilindro

# extrator
var jazida: Dictionary = {}
var deposito := 0.0
var reservado: Node = null  # o coletor que está vindo buscar

# portão
var aberto := true

# torre
var tiros := 0  # testes
var _cabeca: Node3D
var _alvo_torre := Vector3.INF  # o inseto que a torre segue agora (doc §53)
var _busca_t := 0.0
var _boca: Node3D
var _espera := 0.0

var _visual: Node3D
var _corpo: StaticBody3D
var _porta: Node3D
var _porta_corpo: StaticBody3D
var _broca: Node3D
var _minerio: Node3D
var _cabecote: Node3D  # o extrator: a cabeça da broca, que desce furando e sobe
var _ciclo := 0.0
var _farol_ext: StandardMaterial3D
var _poeira_ext: CPUParticles3D
var _fumaca_ext: CPUParticles3D
var _estoque_visto := -1
var _farol: OmniLight3D
var garagem := 0.0  # a porta da garagem dos coletores (doc §39): 0 fechada, 1 aberta
var garagem_de: Coletor  # o módulo e o posto (doc §72): quem está passando pela porta da garagem, um de cada vez
var tremonha_de: Coletor  # e quem está de ré na tremonha, despejando
var _porta_garagem: Node3D
var _luz_garagem: StandardMaterial3D
var _brilho_garagem: OmniLight3D
var _luz_tremonha: StandardMaterial3D
var _brilho_tremonha: OmniLight3D
var _mats: Array[ShaderMaterial] = []  # os do corpo, que queimam com o estrago
var _canos: Array[Node3D] = []  # a torre: os dois canos, que recuam no tiro
# a torre antiaérea e o sensor sísmico (doc §76)
var _ergue: Node3D  # a antiaérea: o berço dos canos, que ergue até o alto
var _radar: Node3D
var ouvindo := 0.0  # o sensor: ouve um túnel agora (a `Base` acende)
var _onda_sensor: MeshInstance3D
var _luz_sensor: StandardMaterial3D
# a torre pesada (doc §78): as granadas no ar, o bando que ela segue (para adiantar a mira) e as contas dos testes
var _granadas: Array[Dictionary] = []
var _bando_antes := Vector3.INF
var _bando_vel := Vector3.ZERO
var granadas := 0  # testes
var estouros := 0
var mortos_area := 0
var ultimo_estouro := Vector3.INF
static var _malha_granada: Mesh
var _sinal: StandardMaterial3D  # o portão: verde aberto, vermelho fechado
var _holo: StandardMaterial3D
var _caido_t := 0.0
var _t := 0.0
var _prato: Node3D  # a antena
var _feixe: MeshInstance3D  # a antena transmitindo
var _lampada: StandardMaterial3D  # o poste
var _janela: StandardMaterial3D  # o digestor
var _boca_forja: StandardMaterial3D
var _sem_energia: OmniLight3D  # pisca vermelho no prédio parado por falta de rede
# a fábrica de combate (doc §41): a fila de robôs da tropa e quanto do primeiro já saiu
var fila: Array[String] = []
var fila_t := 0.0
var feitos := 0  # testes
var _porta_fabrica: Node3D
var _porta_t := 0.0  # quanto falta com a porta aberta (um robô saindo)
var _solda_fabrica: OmniLight3D
var _luz_fila: StandardMaterial3D
var miniatura := false  # a miniatura do menu do drone (doc §33): sem base, sem interior, o muro em linha
var _reciclado := 0.0  # o drone desmontando (doc §33): o tempo da animação, em segundos de verdade


## Monta o prédio parado, em obra (ou pronto, com `pronto_ja`). `cel` e `tam` já vêm girados.
func montar(tipo_: String, cel_: Vector2i, tam_: Vector2i, base_: Base, pronto_ja := false) -> void:
	tipo = tipo_
	cel = cel_
	tam = tam_
	base = base_
	var d: Dictionary = Num.PREDIOS[tipo]
	vida_max = float(d["vida"])
	vida = vida_max
	custo = int(d["custo"])
	name = "%s_%d_%d" % [tipo, cel.x, cel.y]
	_visual = Node3D.new()
	add_child(_visual)
	_corpo = StaticBody3D.new()
	_corpo.collision_layer = 1
	_corpo.collision_mask = 0
	add_child(_corpo)
	match tipo:
		"modulo":
			_modulo()
		"muro":
			_muro()
		"portao":
			_portao()
		"torre":
			_torre()
		"extrator":
			_extrator()
		"painel":
			_painel()
		"poste":
			_poste()
		"geotermico":
			_geotermico()
		"digestor":
			_digestor()
		"antena":
			_antena()
		"cilindro":
			_cilindro_montagem()
		"forja":
			_forja()
		"fabrica":
			_fabrica()
		"posto":
			_posto()
		"antiaerea":
			_antiaerea()
		"sensor":
			_sensor()
		"torre_pesada":
			_torre_pesada()
	_juntar_pecas()
	if int(d.get("energia", 0)) < 0:
		_sem_energia = OmniLight3D.new()
		_sem_energia.light_color = Color(1.0, 0.15, 0.1)
		_sem_energia.omni_range = 4.0
		_sem_energia.light_energy = 0.0
		_sem_energia.position = Vector3(0, 3.5, 0)
		add_child(_sem_energia)
	if pronto_ja:
		obra = 1.0
		concluir()
	else:
		_holo = StandardMaterial3D.new()
		_holo.albedo_color = Color(0.35, 0.85, 1.0, 0.35)
		_holo.emission_enabled = true
		_holo.emission = Color(0.3, 0.8, 1.0)
		_holo.emission_energy_multiplier = 0.8
		_holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_holo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sobre(_visual, _holo)
		_corpo.process_mode = Node.PROCESS_MODE_DISABLED
		_corpo.collision_layer = 0
		_visual.scale.y = 0.05


func nome() -> String:
	return String(Num.PREDIOS[tipo]["nome"])


## O meio do prédio no chão.
func centro() -> Vector3:
	return global_position


var _topo := -1.0


## Quantos metros o desenho do prédio sobe acima do chão (o drone conserta por cima dele, doc §51). Medido uma vez.
func topo() -> float:
	if _topo >= 0.0 or _visual == null:
		return maxf(_topo, 2.0)
	var alto := 0.0
	for n in _visual.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var a: AABB = mi.global_transform * mi.get_aabb()
		alto = maxf(alto, a.end.y - global_position.y)
	_topo = clampf(alto, 1.0, 14.0)
	return _topo


## O drone constrói: `segundos` de obra.
func avancar(segundos: float) -> void:
	if pronto or caido:
		return
	var total: float = Num.PREDIOS[tipo]["obra"]
	obra = minf(1.0, obra + segundos / maxf(total, 0.01))
	_visual.scale.y = lerpf(0.05, 1.0, obra)
	if obra >= 1.0:
		concluir()


## A obra acabou: tira o holograma, liga a colisão e vira estrutura no enxame.
func concluir() -> void:
	pronto = true
	_visual.scale.y = 1.0
	if _holo:
		_sobre(_visual, null)
		_holo = null
	_corpo.process_mode = Node.PROCESS_MODE_INHERIT
	_corpo.collision_layer = 1
	if base:
		base.ao_concluir(self)


func _process(delta: float) -> void:
	_t += delta
	if _reciclado > 0.0:
		_reciclado += delta / maxf(Engine.time_scale, 0.05)
		var k := clampf(_reciclado / 0.7, 0.0, 1.0)
		_visual.scale = Vector3(1.0 - 0.2 * k, lerpf(1.0, 0.02, k * k), 1.0 - 0.2 * k)
		if _reciclado >= 1.0:
			queue_free()
		return
	if caido:
		_caido_t += delta
		_visual.position.y = -minf(_caido_t * 0.4, 1.2)
		if _caido_t > 8.0 and base and base.modulo != self:  # o módulo caído fica: a volta da derrota o tira
			queue_free()
		return
	if not pronto or base == null or base.sim == null:
		return
	apanhou += delta
	if estr_id >= 0:
		var v: float = base.sim.vida_estrutura(estr_id)
		if v != vida:
			if v < vida and _vida_lida:
				apanhou = 0.0
			vida = v
			_estrago()
		_vida_lida = true
	if _sem_energia:
		_sem_energia.light_energy = 1.6 if (fator <= 0.0 and fmod(_t, 1.2) < 0.3) else 0.0
	match tipo:
		"torre":
			_atirar(delta)
			for c in _canos:
				c.position.z = move_toward(c.position.z, 0.0, delta * 1.4)
		"antiaerea":
			_atirar_aa(delta)
			for c in _canos:
				c.position.z = move_toward(c.position.z, 0.0, delta * 2.0)
			_radar.rotation.y += delta * 2.2 * maxf(fator, 0.1)
		"sensor":
			_escutar(delta)
		"torre_pesada":
			_atirar_pesada(delta)
			for c in _canos:
				c.position.z = move_toward(c.position.z, 0.0, delta * 0.9)
			_voar_granadas(delta)
		"extrator":
			_extrair(delta)
		"digestor":
			if fator > 0.0:
				base.digerir(Num.DIGESTOR_RITMO * fator * delta)
			var cheio := clampf(base.tanque_bio / maxf(1.0, Num.DIGESTOR_TANQUE), 0.0, 1.0)
			_janela.emission_energy_multiplier = (0.3 + 1.4 * cheio) * (0.4 + 0.6 * fator)
		"antena":
			_prato.rotation.y += delta * 0.35 * fator
			var vai := fator > 0.0 and base.partida and base.partida.pesquisa.transmitindo != ""
			_feixe.visible = vai
			if vai:
				(_feixe.material_override as StandardMaterial3D).albedo_color.a = 0.25 + 0.15 * sin(_t * 9.0)
		"poste":
			var cor := Color(0.4, 0.9, 1.0) if na_rede else Color(1.0, 0.25, 0.15)
			_lampada.emission = cor
			_lampada.albedo_color = cor
		"forja":
			_boca_forja.emission_energy_multiplier = (1.2 + 0.4 * sin(_t * 7.0) + 0.3 * sin(_t * 13.0)) * maxf(fator, 0.15)
		"fabrica":
			_produzir(delta)
		"portao":
			_porta.position.y = move_toward(_porta.position.y, -2.9 if aberto else 0.0, delta * 3.0)
			_porta_corpo.collision_layer = 0 if aberto else 1
			var cor_sinal := Color(0.3, 1.0, 0.45) if aberto else Color(1.0, 0.2, 0.12)
			if fmod(_t, 1.0) < 0.5 and absf(_porta.position.y + (2.9 if aberto else 0.0)) > 0.05:
				cor_sinal = Color(1.0, 0.6, 0.1)  # mexendo: pisca laranja
			_sinal.emission = cor_sinal
		"modulo":
			_farol.light_energy = 2.0 if fmod(_t, 1.6) < 0.2 else 0.0
			_garagem_e_tremonha(delta)
		"posto":
			_farol.light_energy = 1.6 if fmod(_t + 0.8, 1.6) < 0.2 else 0.0
			_garagem_e_tremonha(delta)
			# o relé: a luz do prato pisca azul ligado à rede do módulo
			_lampada.emission_energy_multiplier = 2.5 if fmod(_t, 0.9) < 0.12 else 0.6


## Quanto falta de vida, em metal, para o drone consertar.
func custo_conserto() -> int:
	return ceili(conserto_exato() - 0.0001)


## O mesmo, sem arredondar (a base soma assim, doc §96).
func conserto_exato() -> float:
	if not pronto or caido:
		return 0.0
	return (vida_max - vida) * metal_por_vida()


## O metal de um ponto de vida: o `Num.CONSERTO`, mas a vida inteira não passa de metade do custo (doc §96).
func metal_por_vida() -> float:
	if custo <= 0:
		return Num.CONSERTO
	return minf(Num.CONSERTO, custo * Num.CONSERTO_TETO / vida_max)


func consertar() -> void:
	if pronto and not caido and estr_id >= 0 and base:
		base.sim.definir_vida_estrutura(estr_id, vida_max)
		vida = vida_max
		_estrago()


## Conserta o quanto der com `metal` (inteiro, se der; senão, a parte que o metal paga). Devolve o que gastou (doc §38.4).
func consertar_com(metal: int) -> int:
	var custo := custo_conserto()
	if custo <= 0 or metal <= 0 or estr_id < 0 or base == null:
		return 0
	if metal >= custo:
		consertar()
		return custo
	vida = minf(vida_max, vida + metal / metal_por_vida())
	base.sim.definir_vida_estrutura(estr_id, vida)
	_estrago()
	return metal


## O enxame derrubou: vira entulho, afunda e some.
func cair() -> void:
	if caido:
		return
	caido = true
	_corpo.collision_layer = 0
	if _porta_corpo:
		_porta_corpo.collision_layer = 0
	for m in _mats:
		m.set_shader_parameter("queimado", 1.0)
	_visual.rotation = Vector3(randf_range(-0.12, 0.12), 0.0, randf_range(-0.12, 0.12))
	_visual.scale.y = 0.35
	EfeitosTiro.estouro(get_parent(), global_position + Vector3(0, 1.0, 0), 1.5 + tam.x * 0.5)
	Som.toque3d(get_parent(), "golpe_chao", global_position, -2.0, 12.0, 160.0)
	caiu.emit(self)


## Desmontado pelo jogador: some sem entulho.
## Reciclado (doc §33): o prédio já saiu da grade, da rede e do enxame; aqui o corpo fica laranja, solta faíscas e
## afunda em menos de um segundo (de verdade, mesmo com o tempo lento da visão do drone).
func desmontar() -> void:
	caido = true
	_reciclado = 0.001
	_corpo.collision_layer = 0
	_corpo.process_mode = Node.PROCESS_MODE_DISABLED
	if _sem_energia:
		_sem_energia.visible = false
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.55, 0.15, 0.4)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.12)
	m.emission_energy_multiplier = 1.2
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sobre(_visual, m)
	var f := CPUParticles3D.new()
	f.amount = 24 + 12 * tam.x * tam.y
	f.one_shot = true
	f.explosiveness = 0.7
	f.lifetime = 0.9
	f.speed_scale = 1.0 / maxf(Engine.time_scale, 0.05)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(tam.x * Num.CELULA * 0.45, 1.2, tam.y * Num.CELULA * 0.45)
	f.position.y = 1.4
	f.direction = Vector3.UP
	f.spread = 35.0
	f.initial_velocity_min = 2.5
	f.initial_velocity_max = 6.0
	f.gravity = Vector3(0, -9.0, 0)
	f.scale_amount_min = 0.6
	f.scale_amount_max = 1.3
	var faisca := BoxMesh.new()
	faisca.size = Vector3(0.07, 0.07, 0.07)
	faisca.material = Acabamento.luz(Color(1.0, 0.62, 0.2), 3.0)
	f.mesh = faisca
	add_child(f)
	f.emitting = true


## A marca da reciclagem na visão do drone (doc §33): um material por cima do corpo todo (null tira).
func realcar(mat: Material) -> void:
	if caido or _visual == null:
		return
	_sobre(_visual, mat if mat else _holo)


## O drone soldando (doc §51): o desenho do estrago acompanha a vida que volta.
func atualizar_estrago() -> void:
	if not caido and _visual:
		_estrago()


## Com o estrago o corpo queima em manchas e entorta um pouco.
func _estrago() -> void:
	var f := clampf(vida / vida_max, 0.0, 1.0)
	var e := smoothstep(0.97, 0.08, f)
	for m in _mats:
		m.set_shader_parameter("estrago", e)
	_visual.rotation.z = (1.0 - f) * 0.04 * sin(float(cel.x * 7 + cel.y * 3))


# ---------------------------------------------------------------- torre e extrator

## A torre (doc §53): segue um alvo, girando a cabeça com velocidade (antes ela pulava para o inseto mais perto a
## cada tiro e trocava de lado o tempo todo); só atira com o cano apontado. O alvo de agora fica enquanto existir,
## a não ser que outro chegue bem mais perto.
func _atirar(delta: float) -> void:
	_espera -= delta
	if fator <= 0.0:
		return
	var sim: Object = base.sim
	var boca := _boca.global_position
	_busca_t -= delta
	if _busca_t <= 0.0:
		_busca_t = 0.05
		var perto: Vector3 = sim.mais_perto(boca, Num.TORRE_ALCANCE * RegraPlaneta.alcance())
		if not perto.is_finite():
			_alvo_torre = Vector3.INF
		elif not _alvo_torre.is_finite():
			_alvo_torre = perto
		else:
			# o de agora (ele andou: o mais perto do ponto onde estava) ou um bem mais perto da torre
			var segue: Vector3 = sim.mais_perto(_alvo_torre, 1.5)
			if not segue.is_finite() or segue.distance_to(boca) > Num.TORRE_ALCANCE * RegraPlaneta.alcance() or perto.distance_to(boca) < segue.distance_to(boca) - Num.TORRE_TROCA:
				_alvo_torre = perto
			else:
				_alvo_torre = segue
	if not _alvo_torre.is_finite():
		return
	var alvo := _alvo_torre
	var plano := Vector2(alvo.x - global_position.x, alvo.z - global_position.z)
	var falta := wrapf(atan2(plano.x, plano.y) - _cabeca.rotation.y, -PI, PI)
	var passo := Num.TORRE_GIRO * delta * maxf(fator, 0.4)
	_cabeca.rotation.y = wrapf(_cabeca.rotation.y + clampf(falta, -passo, passo), -PI, PI)
	if _espera > 0.0 or absf(falta) > deg_to_rad(Num.TORRE_FOLGA):
		return
	# os canos se revezam: o tiro sai da ponta do da vez (doc §48), com clarão, fumaça, estampido e cápsula
	var lado := 0.0
	var cano: Node3D = null
	if not _canos.is_empty():
		cano = _canos[tiros % _canos.size()]
		lado = signf(cano.position.x)
	var ponta := _cabeca.to_global(Vector3(lado * 0.17, 0.02, 1.5)) if cano else boca  # a ponta do cano já recuado
	var dir := (alvo - ponta).normalized()
	var r: Dictionary = sim.segmento(ponta, alvo + dir * 1.5, 0.2, Num.TORRE_DANO)
	var fim: Vector3 = r.get("ponto", alvo)
	EfeitosTiro.risco(get_parent(), ponta, fim, COR_TORRE, 0.42)
	EfeitosTiro.clarao_metralha(get_parent(), ponta, dir, 1.05)
	if tiros % 2 == 0:
		EfeitosTiro.fumaca_boca(get_parent(), ponta, dir, 0.7)
	if cano:
		cano.position.z = -0.14
	SonsJogo.acerto(self, r, ponta)  # o som e a gosma (na couraça, a faísca), doc §49
	_cuspir_capsula(lado)
	tiros += 1
	Som.toque3d(self, Som.variacao("metralha", 3), ponta, -5.0, 14.0, 160.0)
	_espera = 1.0 / (Num.TORRE_CADENCIA * fator)


## A cápsula do tiro sai pela janelinha do lado direito da cabeça (a munição entra pela esquerda), para o lado
## e um pouco para cima e para trás, girando.
func _cuspir_capsula(lado: float) -> void:
	var c := Capsulas.da_cena(self, base.altura if base else Callable())
	if c == null:
		return
	var b := _cabeca.global_transform.basis
	var sai := _cabeca.to_global(Vector3(0.64, 0.08, 0.12 + 0.1 * lado))
	var vel := b * Vector3(randf_range(2.2, 3.3), randf_range(1.6, 2.6), randf_range(-0.9, 0.1))
	c.lancar(sai, vel)


func _extrair(delta: float) -> void:
	var estoque := int(jazida.get("estoque", 0))
	var cheio := deposito >= Num.EXTRATOR_DEPOSITO
	var trabalha := estoque > 0 and not cheio and fator > 0.0
	if trabalha:
		var antes := floori(deposito)
		deposito = minf(Num.EXTRATOR_DEPOSITO, deposito + Num.EXTRATOR_RITMO * float(jazida.get("teor", 1.0)) * fator * delta)
		jazida["estoque"] = maxi(0, estoque - (floori(deposito) - antes))
		_broca.rotation.y += delta * 7.0 * fator
		_ciclo = fmod(_ciclo + delta * fator / 16.0, 1.0)
	# a cabeça desce furando em 90% do ciclo e sobe depressa no resto; trabalhando, bate
	var desce := smoothstep(0.0, 0.9, _ciclo) if _ciclo < 0.9 else 1.0 - (_ciclo - 0.9) / 0.1
	_cabecote.position.y = lerpf(5.1, 1.75, desce) + (0.045 * sin(_t * 38.0) if trabalha else 0.0)
	_poeira_ext.emitting = trabalha
	_fumaca_ext.emitting = trabalha
	_farol_ext.emission_energy_multiplier = 3.0 if (trabalha and fmod(_t, 0.9) < 0.45) else (0.25 if trabalha else 0.0)
	var f := deposito / Num.EXTRATOR_DEPOSITO
	_minerio.visible = deposito >= 1.0
	_minerio.position.y = lerpf(0.62, 1.12, f)
	var e := int(jazida.get("estoque", 0))
	if e != _estoque_visto and base:
		_estoque_visto = e
		base.ajustar_jazida(jazida)


# ---------------------------------------------------------------- desenho

func _mat(cor: Color, metal := 0.3, aspero := 0.6, brilho := Color(0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metal
	m.roughness = aspero
	if brilho != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = brilho
		m.emission_energy_multiplier = 1.6
	return m


## Um material do corpo (doc §32): placas de `placa` metros (0 nas peças redondas), poeira do planeta embaixo, e
## queima com o estrago.
func _mat_corpo(cor: Color, metal := 0.3, aspero := 0.6, placa := 1.0) -> ShaderMaterial:
	var m := Acabamento.chapa(cor, metal, aspero, placa, global_position.y if is_inside_tree() else 0.0)
	_mats.append(m)
	return m


## As listras de aviso, que também queimam.
func _mat_listras() -> ShaderMaterial:
	var m := Acabamento.listras(global_position.y if is_inside_tree() else 0.0)
	_mats.append(m)
	return m


func _peca(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	(pai if pai else _visual).add_child(mi)
	return mi


## Uma caixa com as quinas chanfradas (`k` metros), repartida entre os prédios iguais.
func _caixa(t: Vector3, k := 0.05) -> Mesh:
	return Acabamento.caixa(t, k)


func _cilindro(r_cima: float, r_baixo: float, h: float, lados := 16) -> CylinderMesh:
	return Acabamento.cilindro(r_cima, r_baixo, h, lados)


## Uma viga de `de` até `ate`, de grossura `g`.
func _viga(de: Vector3, ate: Vector3, g: float, mat: Material, pai: Node3D = null) -> MeshInstance3D:
	var d := ate - de
	var mi := _peca(_caixa(Vector3(g, d.length(), g), g * 0.2), mat, (de + ate) * 0.5, pai)
	mi.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	return mi


## Um cano redondo de `de` até `ate`.
func _cano(de: Vector3, ate: Vector3, r: float, mat: Material, pai: Node3D = null) -> MeshInstance3D:
	var d := ate - de
	var mi := _peca(_cilindro(r, r, d.length(), 10), mat, (de + ate) * 0.5, pai)
	mi.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	return mi


## Uma luzinha acesa (sem luz de verdade: só brilha).
func _luzinha(pos: Vector3, cor: Color, tam := 0.14, pai: Node3D = null) -> StandardMaterial3D:
	var m := Acabamento.luz(cor, 2.2, cor * 0.4)
	_peca(_caixa(Vector3(tam, tam * 0.6, tam), tam * 0.2), m, pos, pai)
	return m


func _colisao(forma: Shape3D, pos: Vector3, corpo: StaticBody3D = null) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = pos
	(corpo if corpo else _corpo).add_child(cs)


func _caixa_colisao(t: Vector3, pos: Vector3, corpo: StaticBody3D = null) -> void:
	var b := BoxShape3D.new()
	b.size = t
	_colisao(b, pos, corpo)


static var _formas := {}  # a casca convexa de cada malha: as peças repetem muito as mesmas malhas

## A colisão do jeito da peça `mi` (doc §36): a casca convexa da malha dela, no mesmo lugar. Vai nas partes que o
## robô toca (o corpo, as sapatas, as pernas, a rampa, as chaminés); as miudezas (parafusos, luzes, canos finos)
## ficam sem, para o robô não enganchar nelas.
func _solido(mi: MeshInstance3D) -> MeshInstance3D:
	var chave := mi.mesh.get_instance_id()
	var forma: Shape3D = _formas.get(chave)
	if forma == null:
		forma = mi.mesh.create_convex_shape(true, mi.mesh is SphereMesh)
		_formas[chave] = forma
	var t := mi.transform
	var n := mi.get_parent()
	while n != null and n != _visual:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.transform = t
	_corpo.add_child(cs)
	return mi


## O piso do portão (doc §36): a laje e as duas rampas. A altura dele no ponto (x, z) do mundo, ou -INF fora.
## Os coletores andam por ela (o robô tem a colisão).
const PISO_TOPO := 0.3  # o alto da laje
const RAMPA := 0.6  # o comprimento de cada rampa
const RAMPA_PE := -0.1  # onde a rampa encontra o chão (um pouco enterrada)

func piso(x: float, z: float) -> float:
	if tipo != "portao" or caido:
		return -INF
	var largo := tam.x > tam.y
	var comp := float(maxi(tam.x, tam.y)) * Num.CELULA
	var dx := x - global_position.x
	var dz := z - global_position.z
	var ao_longo := dx if largo else dz
	var atravessa := absf(dz if largo else dx)
	if absf(ao_longo) > comp * 0.5 or atravessa > 1.0 + RAMPA:
		return -INF
	var y := PISO_TOPO if atravessa <= 1.0 else lerpf(PISO_TOPO, RAMPA_PE, (atravessa - 1.0) / RAMPA)
	return global_position.y + y


## Junta as peças paradas (doc §32): as do corpo numa malha por material, e dentro de cada parte que mexe (a
## cabeça da torre, a folha do portão, a broca, o prato da antena...) as que mexem junto com ela.
func _juntar_pecas() -> void:
	var mexem: Array = [_cabeca, _boca, _porta, _broca, _minerio, _cabecote, _prato, _feixe, _porta_garagem, _porta_fabrica, _ergue, _radar, _onda_sensor]
	mexem.append_array(_canos)
	mexem = mexem.filter(func(n: Node) -> bool: return n != null)
	Acabamento.juntar(_visual, mexem)
	for m: Node in mexem:
		if m.get_class() == "Node3D":
			Acabamento.juntar(m as Node3D, mexem)


## Põe (ou tira, com null) um material por cima de todas as malhas.
func _sobre(no: Node, mat: Material) -> void:
	for f in no.get_children():
		if f is MeshInstance3D:
			(f as MeshInstance3D).material_overlay = mat
		_sobre(f, mat)


## O módulo de pouso: 8 m de lado. O corpo branco em placas sobre a saia escura, a faixa laranja, a fileira de
## janelas, a cúpula com a escotilha, quatro pernas de pouso com amortecedor, dois tanques, os blocos de manobra,
## o mastro com o prato e o farol, a porta com a rampa para o sul (+Z), de onde sai o robô, a garagem dos
## coletores a oeste e a tremonha a leste (doc §39).
func _modulo() -> void:
	var branco := _mat_corpo(BRANCO, 0.5, 0.38, 1.4)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	var cinza := _mat_corpo(CINZA, 0.6, 0.4, 0.0)
	var laranja := _mat(Acabamento.LARANJA, 0.2, 0.5, Color(0.9, 0.35, 0.05))
	_solido(_peca(_cilindro(3.7, 3.95, 1.0, 24), escuro, Vector3(0, 0.2, 0)))
	_solido(_peca(_cilindro(3.0, 3.45, 4.4, 28), branco, Vector3(0, 2.9, 0)))
	_peca(_cilindro(3.47, 3.47, 0.3, 32), laranja, Vector3(0, 1.4, 0))
	_peca(_cilindro(3.19, 3.21, 0.2, 32), Acabamento.luz(Color(0.45, 0.85, 1.0), 1.2, Color(0.05, 0.07, 0.09)), Vector3(0, 3.55, 0))
	_peca(_cilindro(3.08, 3.08, 0.12, 32), escuro, Vector3(0, 5.05, 0))
	_solido(_peca(_cilindro(1.0, 3.0, 1.6, 28), branco, Vector3(0, 5.9, 0)))
	_solido(_peca(_cilindro(1.08, 1.08, 0.3, 20), escuro, Vector3(0, 6.75, 0)))
	_peca(_cilindro(0.6, 0.7, 0.18, 16), cinza, Vector3(0, 6.98, 0))
	# os blocos de manobra, com dois bocais cada
	for k in 4:
		var a := k * PI * 0.5
		var fora := Vector3(sin(a), 0, cos(a))
		var bloco := _peca(_caixa(Vector3(0.6, 0.5, 0.4), 0.06), cinza, fora * 3.05 + Vector3(0, 4.7, 0))
		bloco.rotation.y = a
		for s in [-1.0, 1.0]:
			_peca(_cilindro(0.05, 0.09, 0.16, 8), escuro, Vector3(s * 0.18, 0, 0.26), bloco, Vector3(PI * 0.5, 0, 0))
	# as pernas: o suporte no corpo, a perna com o amortecedor, a escora e o pé
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var fora := Vector3(sin(a), 0, cos(a))
		var lado := Vector3(cos(a), 0, -sin(a))
		var topo := fora * 3.25 + Vector3(0, 2.6, 0)
		var pe := fora * 4.15 + Vector3(0, 0.2, 0)
		_peca(_caixa(Vector3(0.7, 0.6, 0.5), 0.06), escuro, fora * 3.2 + Vector3(0, 2.6, 0), null, Vector3(0, a, 0))
		_solido(_viga(topo, topo.lerp(pe, 0.55), 0.26, escuro))
		_solido(_cano(topo.lerp(pe, 0.5), pe + Vector3(0, 0.15, 0), 0.08, cinza))
		for s in [-1.0, 1.0]:
			_viga(fora * 3.35 + lado * s * 0.5 + Vector3(0, 0.9, 0), pe + Vector3(0, 0.3, 0), 0.1, escuro)
		_solido(_peca(_cilindro(0.45, 0.6, 0.18, 14), escuro, pe))
	# os tanques, entre as pernas de trás
	for s in [-1.0, 1.0]:
		var p := Vector3(s * 2.45, 1.75, -2.45)
		_solido(_peca(_cilindro(0.48, 0.48, 1.7, 14), _mat_corpo(Color(0.86, 0.84, 0.78), 0.3, 0.45, 0.0), p))
		var tampa := SphereMesh.new()
		tampa.radius = 0.48
		tampa.height = 0.5
		tampa.is_hemisphere = true
		_peca(tampa, cinza, p + Vector3(0, 0.85, 0))
		_peca(_cilindro(0.5, 0.5, 0.12, 14), laranja, p + Vector3(0, 0.3, 0))
	# o mastro, o prato e o farol
	_solido(_peca(_cilindro(0.05, 0.07, 3.2, 8), escuro, Vector3(0.5, 8.4, 0)))
	var prato := SphereMesh.new()
	prato.radius = 0.55
	prato.height = 0.38
	prato.is_hemisphere = true
	_peca(prato, branco, Vector3(-0.55, 7.55, 0.3), null, Vector3(2.4, 0, 0.3))
	_cano(Vector3(-0.55, 7.25, 0.3), Vector3(0.0, 7.05, 0.0), 0.04, escuro)
	# a porta com o batente, as luzes dos lados e a rampa listrada
	_solido(_peca(_caixa(Vector3(2.3, 2.9, 0.4), 0.08), escuro, Vector3(0, 2.0, 3.35)))
	_peca(_caixa(Vector3(1.7, 2.4, 0.2), 0.04), _mat(Color(0.12, 0.12, 0.14), 0.5, 0.4, Color(0.9, 0.5, 0.15) * 0.25), Vector3(0, 1.9, 3.52))
	for s in [-1.0, 1.0]:
		_luzinha(Vector3(s * 1.0, 3.3, 3.58), LAMPADA, 0.16)
	_solido(_peca(_caixa(Vector3(1.8, 0.15, 2.4), 0.03), _mat_listras(), Vector3(0, 0.45, 4.3), null, Vector3(0.35, 0, 0)))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.72, 0.4)
	luz.light_energy = 1.4
	luz.omni_range = 14.0
	luz.position = Vector3(0, 3.6, 4.2)
	_visual.add_child(luz)
	_garagem_coletores(escuro, cinza, branco, laranja)
	_tremonha(escuro, cinza)
	_plataforma_drone(escuro, cinza, laranja)
	_farol = OmniLight3D.new()
	_farol.light_color = Color(1.0, 0.2, 0.1)
	_farol.omni_range = 10.0
	_farol.position = Vector3(0.5, 10.1, 0)
	_visual.add_child(_farol)
	_luzinha(Vector3(0.5, 10.05, 0), Color(1.0, 0.25, 0.15), 0.12)


## A garagem dos coletores (doc §39), colada no lado oeste do módulo (a soleira em `Base.garagem_porta`): o escuro
## lá dentro, os batentes, a caixa da porta de enrolar em cima com a faixa laranja, a lâmpada, a luz que acende
## lá dentro com a porta aberta e a soleira listrada no chão. O coletor entra no escuro e some.
func _garagem_coletores(escuro: Material, cinza: Material, branco: Material, laranja: Material, dx := 0.0, gz := 1.0) -> void:
	var breu := _mat(Color(0.025, 0.025, 0.03), 0.0, 1.0, Color(0.035, 0.022, 0.01))
	_solido(_peca(_caixa(Vector3(1.15, 1.5, 1.52), 0.02), breu, Vector3(-3.43 + dx, 0.72, gz)))
	for s in [-1.0, 1.0]:
		_solido(_peca(_caixa(Vector3(0.36, 1.62, 0.24), 0.04), escuro, Vector3(-4.02 + dx, 0.8, gz + s * 0.87)))
	_solido(_peca(_caixa(Vector3(0.44, 0.38, 2.0), 0.05), cinza, Vector3(-4.0 + dx, 1.69, gz)))
	_peca(_caixa(Vector3(0.02, 0.09, 1.72), 0.0), laranja, Vector3(-4.225 + dx, 1.69, gz))
	_solido(_peca(_caixa(Vector3(0.9, 0.12, 2.12), 0.03), branco, Vector3(-3.6 + dx, 1.93, gz)))
	_peca(_caixa(Vector3(0.75, 0.05, 1.5), 0.02), _mat_listras(), Vector3(-4.5 + dx, 0.04, gz))
	_porta_garagem = Node3D.new()
	_porta_garagem.position = Vector3(-4.06 + dx, 1.5, gz)
	_visual.add_child(_porta_garagem)
	var ripa := _caixa(Vector3(0.05, 0.155, 1.48), 0.015)
	for k in 10:
		_peca(ripa, cinza, Vector3(0, -0.075 - k * 0.15, 0), _porta_garagem)
	_peca(_caixa(Vector3(0.07, 0.06, 1.5), 0.01), escuro, Vector3(0, -1.48, 0), _porta_garagem)  # a barra de baixo
	_luz_garagem = _luzinha(Vector3(-4.24 + dx, 1.69, gz - 0.72), Color(0.3, 1.0, 0.45), 0.12)
	_brilho_garagem = OmniLight3D.new()
	_brilho_garagem.light_color = Color(1.0, 0.68, 0.35)
	_brilho_garagem.omni_range = 4.5
	_brilho_garagem.light_energy = 0.0
	_brilho_garagem.position = Vector3(-4.6 + dx, 1.3, gz)
	_visual.add_child(_brilho_garagem)


## A tremonha (doc §39), no lado leste: um funil quadrado baixo (a borda listrada a 0,57 m, abaixo da dobradiça da
## caçamba do coletor que encosta de ré em `Base.tremonha_doca`), o escuro do fundo, o pé, o cano que leva o
## minério para dentro do módulo e o poste com a lâmpada e a luz do jorro.
## Onde o drone pousa quando não tem obra nem conserto (doc §53): em cima da plataforma nas costas do módulo.
const POUSO := Vector3(0, 3.2, -4.05)

func pouso() -> Vector3:
	return global_position + POUSO + Vector3(0, 0.07, 0)


## A plataforma do drone (doc §53): o disco escuro com a borda laranja e a cruz clara, preso ao casco por duas
## escoras, por cima do vão entre os tanques.
func _plataforma_drone(escuro: Material, cinza: Material, laranja: Material) -> void:
	_peca(_cilindro(0.98, 0.98, 0.1, 28), laranja, POUSO + Vector3(0, -0.01, 0))
	_solido(_peca(_cilindro(0.86, 0.9, 0.13, 28), escuro, POUSO))
	var risco := _mat(Color(0.82, 0.83, 0.84), 0.3, 0.5)
	_peca(_caixa(Vector3(0.12, 0.01, 1.1), 0.0), risco, POUSO + Vector3(0, 0.07, 0))
	_peca(_caixa(Vector3(1.1, 0.01, 0.12), 0.0), risco, POUSO + Vector3(0, 0.07, 0))
	for s in [-1.0, 1.0]:
		_viga(POUSO + Vector3(s * 0.55, -0.05, -0.35), Vector3(s * 0.55, 1.75, -3.2), 0.14, escuro)
		_viga(POUSO + Vector3(s * 0.55, -0.05, 0.5), Vector3(s * 0.55, 3.15, -3.05), 0.12, cinza)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		_luzinha(POUSO + Vector3(sin(a) * 0.78, 0.08, cos(a) * 0.78), Color(0.4, 0.85, 1.0), 0.08)


func _tremonha(escuro: Material, cinza: Material, dx := 0.0, tz := 1.0) -> void:
	var tx := 4.5 + dx
	_solido(_peca(_caixa(Vector3(0.5, 0.18, 0.5), 0.03), escuro, Vector3(tx, 0.07, tz)))
	var funil := CylinderMesh.new()
	funil.top_radius = 0.45 * sqrt(2.0)
	funil.bottom_radius = 0.2 * sqrt(2.0)
	funil.height = 0.42
	funil.radial_segments = 4
	funil.rings = 1
	funil.cap_top = false
	funil.cap_bottom = false
	var aco := _mat(Color(0.46, 0.46, 0.47), 0.6, 0.45)
	aco.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := _peca(funil, aco, Vector3(tx, 0.36, tz), null, Vector3(0, PI * 0.25, 0))
	_solido(mi)
	_peca(_caixa(Vector3(0.4, 0.02, 0.4), 0.0), _mat(Color(0.02, 0.02, 0.02), 0.0, 1.0), Vector3(tx, 0.16, tz))
	var listras := _mat_listras()
	for k in 4:
		var a := k * PI * 0.5
		var borda := _peca(_caixa(Vector3(0.96, 0.05, 0.05), 0.01), listras, Vector3(tx, 0.585, tz) + Vector3(sin(a), 0, cos(a)) * 0.455)
		borda.rotation.y = a
	_solido(_peca(_caixa(Vector3(0.7, 0.34, 0.4), 0.04), cinza, Vector3(3.85 + dx, 0.25, tz)))  # a caixa da esteira
	_cano(Vector3(tx - 0.1, 0.2, tz), Vector3(3.6 + dx, 0.32, tz), 0.1, escuro)
	_cano(Vector3(tx - 0.12, 0.0, tz - 0.66), Vector3(tx - 0.12, 1.15, tz - 0.66), 0.035, escuro)
	_luz_tremonha = _luzinha(Vector3(tx - 0.12, 1.2, tz - 0.66), Color(0.3, 1.0, 0.45), 0.14)
	_brilho_tremonha = OmniLight3D.new()
	_brilho_tremonha.light_color = Color(1.0, 0.72, 0.35)
	_brilho_tremonha.omni_range = 4.0
	_brilho_tremonha.light_energy = 0.0
	_brilho_tremonha.position = Vector3(tx + 0.3, 1.2, tz)
	_visual.add_child(_brilho_tremonha)


## A porta de enrolar da garagem sobe enquanto um coletor passa por ela; a lâmpada dela fica verde fechada, pisca
## laranja mexendo e fica laranja aberta. A da tremonha: verde livre, laranja com um coletor encostando, e acende
## a luz em cima dela no jorro (doc §39).
func _garagem_e_tremonha(delta: float) -> void:
	var quer := 0.0 if base.livre_garagem(null, self) else 1.0
	garagem = move_toward(garagem, quer, delta * 2.2)
	_porta_garagem.scale.y = lerpf(1.0, 0.05, garagem)
	var mexendo := garagem > 0.0 and garagem < 1.0
	var cor := Color(0.3, 1.0, 0.45)
	if garagem >= 1.0 or (mexendo and fmod(_t, 0.5) < 0.25):
		cor = Color(1.0, 0.6, 0.1)
	_luz_garagem.emission = cor
	_luz_garagem.albedo_color = cor
	_brilho_garagem.light_energy = 1.2 * garagem
	var despeja := false
	var cor_t := Color(0.3, 1.0, 0.45)
	if not base.livre_tremonha(null, self):
		despeja = tremonha_de.despejando()
		cor_t = Color(1.0, 0.6, 0.1) if (not despeja or fmod(_t, 0.4) < 0.2) else Color(1.0, 0.85, 0.3)
	_luz_tremonha.emission = cor_t
	_luz_tremonha.albedo_color = cor_t
	_brilho_tremonha.light_energy = move_toward(_brilho_tremonha.light_energy, 1.8 if despeja else 0.0, delta * 5.0)


## O posto avançado (doc §72): uma base menor longe do módulo, no mesmo branco dele. A sapata de concreto com a borda
## listrada; o casulo de oito lados com a faixa laranja, a faixa acesa e a cúpula; a garagem dos coletores a oeste e a
## tremonha a leste (as mesmas do módulo, mais perto do meio); o mastro do relé com o prato virado para o módulo (a rede
## sem cabo) e a luz vermelha no alto; o gerador de aletas atrás; a estante de munição na frente, com a lâmpada verde,
## e o poste do holofote.
func _posto() -> void:
	var branco := _mat_corpo(BRANCO, 0.5, 0.38, 1.4)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	var cinza := _mat_corpo(CINZA, 0.6, 0.4, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	var laranja := _mat(Acabamento.LARANJA, 0.2, 0.5, Color(0.9, 0.35, 0.05))
	var listras := _mat_listras()
	_solido(_peca(_caixa(Vector3(5.7, 0.5, 5.7), 0.06), concreto, Vector3(0, -0.05, 0)))
	for k in 4:
		var a := k * PI * 0.5
		var borda := _peca(_caixa(Vector3(5.5, 0.04, 0.16), 0.0), listras, Vector3(sin(a), 0, cos(a)) * 2.74 + Vector3(0, 0.215, 0))
		borda.rotation.y = a
	# o casulo
	var oito := Vector3(0, PI / 8.0, 0)
	_solido(_peca(_cilindro(1.95, 2.05, 0.45, 8), escuro, Vector3(0, 0.42, 0), null, oito))
	_solido(_peca(_cilindro(1.72, 1.86, 2.3, 8), branco, Vector3(0, 1.78, 0), null, oito))
	_peca(_cilindro(1.85, 1.85, 0.22, 8), laranja, Vector3(0, 1.05, 0), null, oito)
	_peca(_cilindro(1.74, 1.74, 0.14, 8), Acabamento.luz(Color(0.45, 0.85, 1.0), 1.2, Color(0.05, 0.07, 0.09)), Vector3(0, 2.45, 0), null, oito)
	_solido(_peca(_cilindro(1.5, 1.74, 0.36, 8), escuro, Vector3(0, 3.1, 0), null, oito))
	var cupula := SphereMesh.new()
	cupula.radius = 1.2
	cupula.height = 0.9
	cupula.is_hemisphere = true
	_solido(_peca(cupula, branco, Vector3(0, 3.28, 0)))
	_peca(_cilindro(0.45, 0.5, 0.16, 12), cinza, Vector3(0, 4.15, 0))
	# a porta do robô, ao sul, com as luzinhas
	_peca(_caixa(Vector3(1.1, 1.75, 0.2), 0.05), _mat(Color(0.12, 0.12, 0.14), 0.5, 0.4, Color(0.9, 0.5, 0.15) * 0.25), Vector3(0, 1.35, 1.66))
	for sx in [-1.0, 1.0]:
		_luzinha(Vector3(sx * 0.68, 2.05, 1.7), LAMPADA, 0.12)
	# a garagem (oeste) dentro de um anexo, e a tremonha (leste) com a caixa da esteira até o casulo
	_solido(_peca(_caixa(Vector3(1.5, 2.05, 2.3), 0.06), branco, Vector3(-2.18, 1.0, 0)))
	_peca(_caixa(Vector3(1.56, 0.12, 2.36), 0.02), escuro, Vector3(-2.18, 2.06, 0))
	_garagem_coletores(escuro, cinza, branco, laranja, 1.0, 0.0)
	_solido(_peca(_caixa(Vector3(1.0, 0.55, 0.62), 0.04), escuro, Vector3(2.05, 0.45, 0)))
	_tremonha(escuro, cinza, -1.0, 0.0)
	# o mastro do relé, a nordeste, com o prato virado para o módulo e a luz vermelha
	var pe := Vector3(1.95, 0.2, -1.95)
	_solido(_peca(_cilindro(0.09, 0.16, 6.4, 8), escuro, pe + Vector3(0, 3.2, 0)))
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		_viga(pe + Vector3(cos(a) * 0.75, 0.0, sin(a) * 0.75), pe + Vector3(0, 2.4, 0), 0.07, cinza)
	var rele := Node3D.new()
	rele.position = pe + Vector3(0, 5.6, 0)
	var rumo := 0.8
	if base and is_instance_valid(base.modulo) and base.modulo != self:
		var para := base.modulo.global_position - global_position
		rumo = atan2(para.x, para.z)
	rele.rotation.y = rumo
	_visual.add_child(rele)
	var prato := SphereMesh.new()
	prato.radius = 0.62
	prato.height = 0.4
	prato.is_hemisphere = true
	var pr := _peca(prato, branco, Vector3(0, 0, 0.12), rele, Vector3(-PI * 0.5 - 0.15, 0, 0))
	pr.scale = Vector3(1, 0.6, 1)
	_peca(_cilindro(0.1, 0.1, 0.1, 10), escuro, Vector3(0, 0, 0.12), rele, Vector3(PI * 0.5, 0, 0))
	var foco := Vector3(0, 0.08, 0.62)
	_cano(Vector3(0, 0.0, 0.16), foco, 0.025, escuro, rele)
	_lampada = _luzinha(foco, Color(0.4, 0.85, 1.0), 0.09, rele)
	_luzinha(pe + Vector3(0, 6.48, 0), Color(1.0, 0.25, 0.15), 0.12)
	_farol = OmniLight3D.new()
	_farol.light_color = Color(1.0, 0.2, 0.1)
	_farol.omni_range = 8.0
	_farol.position = pe + Vector3(0, 6.55, 0)
	_visual.add_child(_farol)
	# o gerador de aletas, a noroeste (a energia própria do posto)
	var g := Vector3(-1.75, 0.2, -2.05)
	_solido(_peca(_cilindro(0.42, 0.46, 1.25, 12), escuro, g + Vector3(0, 0.62, 0)))
	for k in 8:
		var a := k * TAU / 8.0
		var aleta := _peca(_caixa(Vector3(0.05, 1.0, 0.36), 0.01), cinza, g + Vector3(cos(a) * 0.55, 0.62, sin(a) * 0.55))
		aleta.rotation.y = -a
	_peca(_cilindro(0.47, 0.47, 0.1, 12), _mat(Color(0.9, 0.4, 0.1), 0.0, 0.5, Color(1.0, 0.45, 0.1) * 0.9), g + Vector3(0, 1.0, 0))
	_peca(_cilindro(0.3, 0.42, 0.18, 12), escuro, g + Vector3(0, 1.32, 0))
	_cano(g + Vector3(0.45, 0.35, 0.2), Vector3(-1.2, 0.5, -1.2), 0.07, escuro)
	# a estante de munição, a sudeste da porta: as caixas com a faixa e a lâmpada verde de repor
	var est := Vector3(1.75, 0.2, 1.95)
	_solido(_peca(_caixa(Vector3(1.3, 0.08, 0.7), 0.01), cinza, est + Vector3(0, 0.62, 0)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_peca(_caixa(Vector3(0.06, 1.3, 0.06), 0.0), escuro, est + Vector3(sx * 0.6, 0.65, sz * 0.3))
	var oliva := _mat_corpo(Color(0.36, 0.38, 0.27), 0.2, 0.7, 0.0)
	for k in 3:
		var cx := est + Vector3(-0.42 + k * 0.42, 0.0, 0.0)
		_solido(_peca(_caixa(Vector3(0.36, 0.42, 0.55), 0.03), oliva, cx + Vector3(0, 0.21, 0)))
		_peca(_caixa(Vector3(0.37, 0.06, 0.56), 0.0), laranja, cx + Vector3(0, 0.3, 0))
		_peca(_caixa(Vector3(0.32, 0.3, 0.5), 0.03), oliva, cx + Vector3(0, 0.84, 0))
	_peca(_caixa(Vector3(1.34, 0.06, 0.74), 0.01), escuro, est + Vector3(0, 1.3, 0))
	_luzinha(est + Vector3(0.55, 1.4, 0.3), Color(0.3, 1.0, 0.45), 0.1)
	# o poste do holofote, a sudoeste
	var ph := Vector3(-2.35, 0.2, 2.35)
	_solido(_peca(_cilindro(0.06, 0.09, 4.2, 8), escuro, ph + Vector3(0, 2.1, 0)))
	var hol := _peca(_caixa(Vector3(0.5, 0.3, 0.3), 0.04), cinza, ph + Vector3(0.25, 4.15, -0.25), null, Vector3(-0.5, PI * 0.75, 0))
	_peca(_caixa(Vector3(0.4, 0.22, 0.02), 0.0), _mat(Color(1.0, 0.9, 0.7), 0.0, 0.3, LAMPADA * 2.0), Vector3(0, 0, -0.16), hol)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.78, 0.5)
	luz.light_energy = 1.5
	luz.omni_range = 15.0
	luz.position = ph + Vector3(1.6, 3.2, -1.6)
	_visual.add_child(luz)


## O muro que liga com o vizinho (muro, portão ou torre) daquele lado.
func _liga(d: Vector2i) -> bool:
	if miniatura:
		return d.y == 0  # a miniatura do muro: um trecho em linha
	if base == null:
		return false
	var p := base.predio_em(cel + d)
	return p != null and p != self and not p.caido and (p.tipo == "muro" or p.tipo == "portao" or p.tipo == "torre")


## Uma célula de muro (doc §32): a sapata de concreto meio enterrada e, em cima, o painel blindado do trecho reto
## (com a nervura e o trilho) ou, nas pontas, quinas e a cada quatro células, o pilar com a lâmpada e os braços
## que encostam nos vizinhos. Lado a lado vira um muro contínuo; `refazer_muro` refaz quando um vizinho chega
## ou cai.
func _muro() -> void:
	# um material só por célula, com a cor de cada peça nos vértices (o alfa é a aspereza): juntado, o trecho reto
	# vira uma malha
	var corpo := _mat_corpo(Color.WHITE)
	corpo.set_shader_parameter("cor_vertice", 1.0)
	var tom := 0.03 * snappedf(sin(float(cel.x * 13 + cel.y * 7)), 0.5)
	var concreto := Color(CONCRETO.r + tom, CONCRETO.g + tom, CONCRETO.b + tom, 0.92)
	var placa := Color(0.56, 0.56, 0.54, 0.5)
	var escuro := Color(GRAFITE.r, GRAFITE.g, GRAFITE.b, 0.45)
	var nervura := Color(0.42, 0.42, 0.41, 0.52)
	_solido(_peca(Acabamento.caixa(Vector3(2.0, 1.0, 2.0), 0.04, concreto), corpo, Vector3(0, -0.2, 0)))
	var l := _liga(Vector2i(1, 0))
	var o := _liga(Vector2i(-1, 0))
	var n := _liga(Vector2i(0, -1))
	var s := _liga(Vector2i(0, 1))
	var em_x := l and o and not n and not s
	var em_z := n and s and not l and not o
	# na missão (relatório §147) o alto do muro é uma passarela: sem os pilares no meio do trecho reto, com um
	# parapeito de 0,85 m do lado de fora e uma lâmpada nele a cada 8 m
	var passarela := Missao.ligada and not miniatura
	if (em_x or em_z) and (passarela or posmod(cel.x + cel.y, 4) != 0):
		var t := Vector3(2.0, 2.5, 1.5) if em_x else Vector3(1.5, 2.5, 2.0)
		_solido(_peca(Acabamento.caixa(t, 0.05, placa), corpo, Vector3(0, 1.55, 0)))
		_peca(Acabamento.caixa(Vector3(0.16, 2.3, 1.58) if em_x else Vector3(1.58, 2.3, 0.16), 0.03, nervura), corpo, Vector3(0, 1.45, 0))
		_solido(_peca(Acabamento.caixa(Vector3(2.0, 0.18, 1.7) if em_x else Vector3(1.7, 0.18, 2.0), 0.03, escuro), corpo, Vector3(0, 2.86, 0)))
		if passarela:
			var w := base.meio(cel, Vector2i.ONE) if base else global_position
			var fora := Vector3(0, 0, signf(w.z)) if em_x else Vector3(signf(w.x), 0, 0)
			_solido(_peca(Acabamento.caixa(Vector3(2.0, 0.85, 0.3) if em_x else Vector3(0.3, 0.85, 2.0), 0.03, placa), corpo, fora * 0.7 + Vector3(0, 3.375, 0)))
			_peca(Acabamento.caixa(Vector3(2.0, 0.1, 0.4) if em_x else Vector3(0.4, 0.1, 2.0), 0.02, escuro), corpo, fora * 0.7 + Vector3(0, 3.83, 0))
			if posmod(cel.x + cel.y, 4) == 0:
				_luzinha(fora * 0.85 + Vector3(0, 3.6, 0), LAMPADA, 0.12)  # do lado de fora: ilumina o pé do muro
		return
	_solido(_peca(Acabamento.caixa(Vector3(1.8, 3.0, 1.8), 0.09, placa), corpo, Vector3(0, 1.8, 0)))
	_solido(_peca(Acabamento.caixa(Vector3(1.95, 0.2, 1.95), 0.05, escuro), corpo, Vector3(0, 3.35, 0)))
	_peca(Acabamento.caixa(Vector3(1.86, 0.3, 1.86), 0.03, escuro), corpo, Vector3(0, 0.55, 0))
	_luzinha(Vector3(0, 3.5, 0), LAMPADA, 0.32)
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not _liga(d):
			continue
		var x := d.x != 0
		_solido(_peca(Acabamento.caixa(Vector3(0.12, 2.5, 1.5) if x else Vector3(1.5, 2.5, 0.12), 0.01, placa), corpo, Vector3(d.x, 0, d.y) * 0.95 + Vector3(0, 1.55, 0)))
		_peca(Acabamento.caixa(Vector3(0.12, 0.18, 1.7) if x else Vector3(1.7, 0.18, 0.12), 0.01, escuro), corpo, Vector3(d.x, 0, d.y) * 0.95 + Vector3(0, 2.86, 0))


## Refaz o desenho do muro com os vizinhos de agora (um vizinho chegou ou caiu).
func refazer_muro() -> void:
	if tipo != "muro" or caido:
		return
	for f in _visual.get_children():
		f.free()
	for f in _corpo.get_children():
		f.free()
	_mats.clear()
	_muro()
	_juntar_pecas()
	if _holo:
		_sobre(_visual, _holo)
	if pronto:
		_estrago()


## O portão: dois pilares com a lâmpada de sinal (verde aberto, vermelho fechado, laranja mexendo), a viga de
## cima listrada, os trilhos e a folha blindada que desce no chão para abrir. 6 m de largura.
func _portao() -> void:
	var largo := tam.x > tam.y
	var comp := float(maxi(tam.x, tam.y)) * Num.CELULA
	var ao_longo := Vector3(1, 0, 0) if largo else Vector3(0, 0, 1)
	var pilar := _mat_corpo(Color(0.52, 0.52, 0.5), 0.45, 0.5, 1.0)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	var gira := Vector3(0, 0, 0) if largo else Vector3(0, PI * 0.5, 0)
	_solido(_peca(_caixa(Vector3(comp, 1.0, 2.0), 0.04), concreto, Vector3(0, -0.2, 0), null, gira))
	# as rampas dos dois lados da laje (doc §36): o robô e os coletores sobem nela sem bater no degrau
	for s in [-1.0, 1.0]:
		var rampa := PrismMesh.new()
		rampa.size = Vector3(RAMPA, PISO_TOPO - RAMPA_PE, comp)
		rampa.left_to_right = 0.0 if s > 0.0 else 1.0  # o lado em pé encosta na laje
		var onde := Basis(Vector3.UP, gira.y) * Vector3(0, (PISO_TOPO + RAMPA_PE) * 0.5, s * (1.0 + RAMPA * 0.5))
		_solido(_peca(rampa, concreto, onde, null, Vector3(0, gira.y - PI * 0.5, 0)))
	_sinal = Acabamento.luz(Color(0.3, 1.0, 0.45), 2.4, Color(0.1, 0.1, 0.1))
	for s in [-1.0, 1.0]:
		var p: Vector3 = ao_longo * (comp * 0.5 - 0.5) * s
		_solido(_peca(_caixa(Vector3(1.0, 3.8, 1.9), 0.09), pilar, p + Vector3(0, 2.2, 0), null, gira))
		_solido(_peca(_caixa(Vector3(1.1, 0.22, 2.0), 0.05), escuro, p + Vector3(0, 4.2, 0), null, gira))
		_peca(_caixa(Vector3(0.12, 3.0, 0.5), 0.02), escuro, p - ao_longo * s * 0.52 + Vector3(0, 1.7, 0), null, gira)
		_peca(_caixa(Vector3(0.3, 0.3, 0.3), 0.05), _sinal, p + Vector3(0, 4.45, 0))
	_solido(_peca(_caixa(Vector3(comp - 2.0, 0.45, 1.3), 0.04), _mat_listras(), Vector3(0, 3.95, 0), null, gira))
	_porta = Node3D.new()
	_visual.add_child(_porta)
	var folha := comp - 1.9
	_peca(_caixa(Vector3(folha, 2.8, 0.4), 0.05), _mat_corpo(Color(0.46, 0.44, 0.4), 0.5, 0.5, 1.0), Vector3(0, 1.4, 0), _porta, gira)
	for h in [0.95, 1.9]:
		_peca(_caixa(Vector3(folha, 0.14, 0.5), 0.03), escuro, Vector3(0, h, 0), _porta, gira)
	_peca(_caixa(Vector3(folha, 0.35, 0.46), 0.03), _mat_listras(), Vector3(0, 2.55, 0), _porta, gira)
	_porta_corpo = StaticBody3D.new()
	_porta_corpo.collision_layer = 0
	_porta_corpo.collision_mask = 0
	add_child(_porta_corpo)
	var t_folha := Vector3(comp - 1.6, 2.8, 0.4) if largo else Vector3(0.4, 2.8, comp - 1.6)
	_caixa_colisao(t_folha, Vector3(0, 1.4, 0), _porta_corpo)


## A torre leve: a base de concreto com a saia blindada, a coluna, o anel listrado e a cabeça que gira, com a
## blindagem dos lados, o olho, a caixa de munição e dois canos que se revezam (e recuam no tiro).
func _torre() -> void:
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	var placa := _mat_corpo(Color(0.55, 0.55, 0.53), 0.5, 0.45, 0.6)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	_solido(_peca(_caixa(Vector3(1.9, 0.9, 1.9), 0.05), concreto, Vector3(0, -0.05, 0)))
	_solido(_peca(_caixa(Vector3(1.5, 0.55, 1.5), 0.12), placa, Vector3(0, 0.65, 0)))
	_solido(_peca(_cilindro(0.4, 0.52, 2.4, 12), escuro, Vector3(0, 2.1, 0)))
	_peca(_cilindro(0.62, 0.62, 0.18, 18), _mat_listras(), Vector3(0, 3.28, 0))
	_cabeca = Node3D.new()
	_cabeca.position = Vector3(0, 3.62, 0)
	_visual.add_child(_cabeca)
	_peca(_caixa(Vector3(0.95, 0.62, 1.15), 0.12), placa, Vector3.ZERO, _cabeca)
	for s in [-1.0, 1.0]:
		_peca(_caixa(Vector3(0.12, 0.5, 0.95), 0.03), escuro, Vector3(s * 0.54, 0.0, -0.05), _cabeca)
	_peca(_caixa(Vector3(0.3, 0.36, 0.52), 0.04), _mat_corpo(Color(0.34, 0.36, 0.26), 0.3, 0.6, 0.0), Vector3(-0.72, -0.05, -0.1), _cabeca)
	_peca(_caixa(Vector3(0.34, 0.16, 0.22), 0.03), escuro, Vector3(0.18, 0.39, 0.32), _cabeca)
	_luzinha(Vector3(0.18, 0.39, 0.44), Color(1.0, 0.45, 0.1), 0.1, _cabeca)
	_peca(_caixa(Vector3(0.05, 0.12, 0.3), 0.01), _mat(Color(0.05, 0.05, 0.05), 0.2, 0.7), Vector3(0.6, 0.08, 0.12), _cabeca)
	_canos.clear()
	for s in [-1.0, 1.0]:
		var cano := Node3D.new()
		cano.position = Vector3(s * 0.17, 0.02, 0)
		_cabeca.add_child(cano)
		_peca(_cilindro(0.065, 0.065, 1.2, 8), _mat(Color(0.14, 0.14, 0.15), 0.8, 0.3), Vector3(0, 0, 0.95), cano, Vector3(PI * 0.5, 0, 0))
		_peca(_cilindro(0.1, 0.1, 0.18, 8), escuro, Vector3(0, 0, 1.5), cano, Vector3(PI * 0.5, 0, 0))
		_canos.append(cano)
	_boca = Node3D.new()
	_boca.position = Vector3(0, 0.05, 1.6)
	_cabeca.add_child(_boca)
	var cf := CylinderShape3D.new()  # a cabeça gira: a colisão é a volta dela
	cf.radius = 0.75
	cf.height = 0.8
	_colisao(cf, Vector3(0, 3.62, 0))


## A torre antiaérea (doc §76): a base de concreto de 4 m com a saia blindada, o anel que gira e a cabeça em forquilha;
## no meio, o berço que ergue os quatro canos (dois pares que se revezam) até o alto; atrás, o radar que gira sem
## parar. Só vê quem voa (`Enxame.mais_perto_voa`).
func _antiaerea() -> void:
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	var placa := _mat_corpo(Color(0.5, 0.52, 0.47), 0.5, 0.45, 0.7)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	var cano_m := _mat(Color(0.12, 0.12, 0.13), 0.8, 0.3)
	_solido(_peca(_caixa(Vector3(3.7, 0.7, 3.7), 0.06), concreto, Vector3(0, 0.0, 0)))
	_solido(_peca(_caixa(Vector3(3.0, 0.5, 3.0), 0.14), placa, Vector3(0, 0.55, 0)))
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		_peca(_caixa(Vector3(0.5, 0.3, 0.5), 0.05), escuro, Vector3(sin(a) * 1.45, 0.45, cos(a) * 1.45))
	_solido(_peca(_cilindro(0.75, 0.9, 0.9, 16), escuro, Vector3(0, 1.2, 0)))
	_peca(_cilindro(1.0, 1.0, 0.16, 24), _mat_listras(), Vector3(0, 1.72, 0))
	_cabeca = Node3D.new()
	_cabeca.position = Vector3(0, 1.85, 0)
	_visual.add_child(_cabeca)
	_peca(_cilindro(0.95, 0.95, 0.22, 20), placa, Vector3(0, 0.05, 0), _cabeca)
	for s in [-1.0, 1.0]:
		_peca(_caixa(Vector3(0.16, 1.2, 1.1), 0.04), placa, Vector3(s * 0.72, 0.7, 0), _cabeca)
		_peca(_cilindro(0.2, 0.2, 0.2, 12), escuro, Vector3(s * 0.82, 0.95, 0), _cabeca, Vector3(0, 0, PI * 0.5))
	# o radar atrás, num mastrinho
	_peca(_caixa(Vector3(0.12, 0.9, 0.12), 0.02), escuro, Vector3(0, 0.6, -0.85), _cabeca)
	_radar = Node3D.new()
	_radar.position = Vector3(0, 1.1, -0.85)
	_cabeca.add_child(_radar)
	_peca(_caixa(Vector3(0.9, 0.36, 0.06), 0.02), _mat(Color(0.75, 0.76, 0.74), 0.6, 0.35), Vector3(0, 0, 0.05), _radar, Vector3(-0.3, 0, 0))
	_luzinha(Vector3(0, 0.25, 0), Color(1.0, 0.2, 0.1), 0.08, _radar)
	# o berço: ergue os canos
	_ergue = Node3D.new()
	_ergue.position = Vector3(0, 0.95, 0)
	_cabeca.add_child(_ergue)
	_peca(_caixa(Vector3(1.2, 0.55, 0.9), 0.08), placa, Vector3(0, 0, -0.05), _ergue)
	_peca(_caixa(Vector3(0.5, 0.2, 0.5), 0.04), escuro, Vector3(0, 0.35, -0.2), _ergue)
	_luzinha(Vector3(0, 0.12, 0.42), Color(1.0, 0.45, 0.1), 0.09, _ergue)
	_canos.clear()
	for s in [-1.0, 1.0]:
		for k in 2:
			var cano := Node3D.new()
			cano.position = Vector3(s * (0.32 + 0.16 * k), 0.08 - 0.12 * k, 0.2)
			_ergue.add_child(cano)
			_peca(_cilindro(0.05, 0.05, 1.9, 8), cano_m, Vector3(0, 0, 0.95), cano, Vector3(PI * 0.5, 0, 0))
			_peca(_cilindro(0.08, 0.08, 0.26, 8), escuro, Vector3(0, 0, 1.85), cano, Vector3(PI * 0.5, 0, 0))
			_canos.append(cano)
	_boca = Node3D.new()
	_boca.position = Vector3(0, 0.0, 2.0)
	_ergue.add_child(_boca)
	var cf := CylinderShape3D.new()
	cf.radius = 1.05
	cf.height = 1.6
	_colisao(cf, Vector3(0, 2.6, 0))


## A antiaérea atira (doc §76): segue o voador mais perto, gira a cabeça e ergue os canos; com o cano apontado,
## solta uma rajada de estilhaço que estoura no alvo e fere quem estiver a até `ANTIAEREA_AREA` dele.
func _atirar_aa(delta: float) -> void:
	_espera -= delta
	if fator <= 0.0:
		return
	var sim: Object = base.sim
	var meio := _ergue.global_position
	_busca_t -= delta
	if _busca_t <= 0.0:
		_busca_t = 0.1
		var perto: Vector3 = sim.mais_perto_voa(meio, Num.ANTIAEREA_ALCANCE * RegraPlaneta.alcance())
		if not perto.is_finite():
			_alvo_torre = Vector3.INF
		elif not _alvo_torre.is_finite():
			_alvo_torre = perto
		else:
			var segue: Vector3 = sim.mais_perto_voa(_alvo_torre, 3.0)
			_alvo_torre = segue if segue.is_finite() and segue.distance_to(meio) <= Num.ANTIAEREA_ALCANCE * RegraPlaneta.alcance() else perto
	if not _alvo_torre.is_finite():
		_ergue.rotation.x = move_toward(_ergue.rotation.x, -0.35, delta * 0.6)  # em guarda, meio erguida
		return
	var alvo := _alvo_torre
	var plano := Vector2(alvo.x - global_position.x, alvo.z - global_position.z)
	var falta := wrapf(atan2(plano.x, plano.y) - _cabeca.rotation.y, -PI, PI)
	var passo := Num.ANTIAEREA_GIRO * delta * maxf(fator, 0.4)
	_cabeca.rotation.y = wrapf(_cabeca.rotation.y + clampf(falta, -passo, passo), -PI, PI)
	var ergue := -atan2(alvo.y - meio.y, maxf(plano.length(), 0.5))
	_ergue.rotation.x = move_toward(_ergue.rotation.x, clampf(ergue, -1.45, 0.1), passo)
	if _espera > 0.0 or absf(falta) > deg_to_rad(Num.TORRE_FOLGA):
		return
	var cano: Node3D = _canos[tiros % _canos.size()]
	var ponta := cano.to_global(Vector3(0, 0, 2.0))
	var dir := (alvo - ponta).normalized()
	sim.area(alvo, Num.ANTIAEREA_AREA, Num.ANTIAEREA_DANO)
	EfeitosTiro.risco(get_parent(), ponta, alvo, Color(1.0, 0.8, 0.45), 0.5)
	EfeitosTiro.clarao_metralha(get_parent(), ponta, dir, 0.8)
	EfeitosTiro.impacto(get_parent(), alvo, 1.1)
	cano.position.z = -0.18
	tiros += 1
	Som.toque3d(self, "torre_tiro", ponta, -7.0, 14.0, 170.0)
	_espera = 1.0 / (Num.ANTIAEREA_CADENCIA * fator)


## A torre pesada (doc §78): a laje de concreto de 4 m com a saia blindada, o pedestal de oito lados com as escoras,
## o anel listrado e a casamata que gira devagar, de chapa grossa e frente inclinada; atrás, a caixa das granadas e o periscópio do apontador. Na frente,
## o berço com o canhão curto e grosso (a luva de recuo, o tubo e o freio de boca com as fendas), que ergue para
## jogar a granada em arco. Atira no meio do bando (`Enxame.mais_denso`), não no mais perto.
func _torre_pesada() -> void:
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	var placa := _mat_corpo(Color(0.46, 0.47, 0.43), 0.55, 0.45, 0.8)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	var cano_m := _mat(Color(0.13, 0.13, 0.14), 0.85, 0.3)
	_solido(_peca(_caixa(Vector3(3.8, 0.7, 3.8), 0.06), concreto, Vector3(0, 0.0, 0)))
	_solido(_peca(_caixa(Vector3(3.3, 0.5, 3.3), 0.14), placa, Vector3(0, 0.55, 0)))
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		_peca(_caixa(Vector3(0.6, 0.34, 0.6), 0.05), escuro, Vector3(sin(a) * 1.5, 0.45, cos(a) * 1.5))
	# o pedestal blindado, com quatro escoras
	_solido(_peca(_cilindro(1.1, 1.35, 1.3, 8), escuro, Vector3(0, 1.4, 0)))
	for k in 4:
		var a := TAU * k / 4.0
		_peca(_caixa(Vector3(0.22, 1.0, 0.7), 0.03), placa, Vector3(sin(a) * 1.25, 1.25, cos(a) * 1.25), null, Vector3(0, a, 0))
	_peca(_cilindro(1.42, 1.42, 0.16, 28), _mat_listras(), Vector3(0, 2.1, 0))
	_cabeca = Node3D.new()
	_cabeca.position = Vector3(0, 2.2, 0)
	_visual.add_child(_cabeca)
	# a casamata: o corpo largo, a frente inclinada e as chapas dos lados
	_peca(_caixa(Vector3(2.6, 1.3, 2.3), 0.12), placa, Vector3(0, 0.65, -0.25), _cabeca)
	_peca(_caixa(Vector3(2.6, 0.95, 1.05), 0.08), placa, Vector3(0, 0.85, 0.95), _cabeca, Vector3(-0.55, 0, 0))
	for s in [-1.0, 1.0]:
		_peca(_caixa(Vector3(0.16, 1.05, 2.6), 0.03), escuro, Vector3(s * 1.38, 0.6, -0.15), _cabeca)
		for k in 4:
			_peca(_caixa(Vector3(0.05, 0.13, 0.13), 0.01), placa, Vector3(s * 1.47, 0.9, -1.0 + 0.6 * k), _cabeca)
	_peca(_caixa(Vector3(2.0, 0.1, 0.16), 0.02), _mat_listras(), Vector3(0, 1.32, 0.42), _cabeca)
	# atrás: a caixa das granadas e as aletas da ventilação
	_peca(_caixa(Vector3(2.0, 0.85, 0.65), 0.06), _mat_corpo(Color(0.34, 0.36, 0.26), 0.3, 0.6, 0.0), Vector3(0, 0.6, -1.7), _cabeca)
	for k in 4:
		_peca(_caixa(Vector3(1.6, 0.05, 0.08), 0.01), escuro, Vector3(0, 0.3 + 0.16 * k, -2.04), _cabeca)
	# o periscópio do apontador, com a luz
	_peca(_cilindro(0.22, 0.26, 0.42, 12), escuro, Vector3(0.7, 1.48, -0.55), _cabeca)
	_peca(_caixa(Vector3(0.34, 0.18, 0.26), 0.03), escuro, Vector3(0.7, 1.74, -0.47), _cabeca)
	_luzinha(Vector3(0.7, 1.74, -0.33), Color(1.0, 0.45, 0.1), 0.1, _cabeca)
	_luzinha(Vector3(-0.9, 1.33, 0.25), Color(1.0, 0.2, 0.1), 0.08, _cabeca)
	# o berço do canhão: ergue
	_ergue = Node3D.new()
	_ergue.position = Vector3(0, 0.75, 1.2)
	_cabeca.add_child(_ergue)
	_peca(_caixa(Vector3(1.1, 0.9, 0.6), 0.08), placa, Vector3(0, 0, 0.05), _ergue)
	for s in [-1.0, 1.0]:
		_peca(_cilindro(0.26, 0.26, 0.22, 12), escuro, Vector3(s * 0.64, 0, 0.0), _ergue, Vector3(0, 0, PI * 0.5))
	_canos.clear()
	var cano := Node3D.new()
	_ergue.add_child(cano)
	_peca(_cilindro(0.31, 0.31, 1.1, 14), escuro, Vector3(0, 0, 0.85), cano, Vector3(PI * 0.5, 0, 0))
	_peca(_cilindro(0.2, 0.23, 2.6, 14), cano_m, Vector3(0, 0, 2.3), cano, Vector3(PI * 0.5, 0, 0))
	_peca(_cilindro(0.25, 0.25, 0.12, 14), _mat_listras(), Vector3(0, 0, 2.0), cano, Vector3(PI * 0.5, 0, 0))
	_peca(_caixa(Vector3(0.6, 0.44, 0.6), 0.04), cano_m, Vector3(0, 0, 3.75), cano)
	for s in [-1.0, 1.0]:
		for z in [3.62, 3.86]:
			_peca(_caixa(Vector3(0.04, 0.34, 0.09), 0.0), _mat(Color(0.03, 0.03, 0.03), 0.2, 0.9), Vector3(s * 0.31, 0, z), cano)
	_canos.append(cano)
	_boca = Node3D.new()
	_boca.position = Vector3(0, 0, 4.1)
	cano.add_child(_boca)
	var cf := CylinderShape3D.new()
	cf.radius = 1.5
	cf.height = 2.2
	_colisao(cf, Vector3(0, 2.9, 0))


## A torre pesada atira (doc §78): a cada 0,3 s procura o meio do bando mais denso no chão entre `TORRE_PESADA_MIN`
## e `TORRE_PESADA_ALCANCE` e segue ele (a diferença de uma busca para a outra dá o andar do bando, para adiantar a
## mira). Gira devagar; apontada, ergue o canhão pela distância e joga a granada em arco, que estoura no chão.
func _atirar_pesada(delta: float) -> void:
	_espera -= delta
	if fator <= 0.0:
		return
	var sim: Object = base.sim
	var meio := _cabeca.global_position
	_busca_t -= delta
	if _busca_t <= 0.0:
		var dt := 0.3 - _busca_t
		_busca_t = 0.3
		var c: Vector3 = sim.mais_denso(meio, Num.TORRE_PESADA_ALCANCE * RegraPlaneta.alcance(), Num.TORRE_PESADA_MIN, Num.TORRE_PESADA_AREA)
		if not c.is_finite():
			_alvo_torre = Vector3.INF
			_bando_antes = Vector3.INF
			_bando_vel = Vector3.ZERO
		else:
			if _bando_antes.is_finite() and c.distance_to(_bando_antes) < 5.0:
				var v := (c - _bando_antes) / maxf(dt, 0.05)
				v.y = 0.0
				_bando_vel = _bando_vel.lerp(v.limit_length(9.0), 0.5)
			else:
				_bando_vel = Vector3.ZERO
			_bando_antes = c
			_alvo_torre = c
	if not _alvo_torre.is_finite():
		_ergue.rotation.x = move_toward(_ergue.rotation.x, -0.08, delta * 0.4)
		return
	var de := _boca.global_position
	var longe := Vector2(_alvo_torre.x - de.x, _alvo_torre.z - de.z).length()
	var voo := _voo_granada(longe)
	var alvo := _alvo_torre + _bando_vel * voo
	alvo.y = float(sim.altura(alvo.x, alvo.z))
	var plano := Vector2(alvo.x - global_position.x, alvo.z - global_position.z)
	var falta := wrapf(atan2(plano.x, plano.y) - _cabeca.rotation.y, -PI, PI)
	var passo := Num.TORRE_PESADA_GIRO * delta * maxf(fator, 0.4)
	_cabeca.rotation.y = wrapf(_cabeca.rotation.y + clampf(falta, -passo, passo), -PI, PI)
	var ergue := -lerpf(0.1, 0.5, clampf(plano.length() / Num.TORRE_PESADA_ALCANCE, 0.0, 1.0))
	_ergue.rotation.x = move_toward(_ergue.rotation.x, ergue, delta * 0.6)
	if _espera > 0.0 or absf(falta) > deg_to_rad(Num.TORRE_FOLGA) or absf(_ergue.rotation.x - ergue) > 0.05:
		return
	if plano.length() < Num.TORRE_PESADA_MIN:
		return
	de = _boca.global_position
	var dir := _boca.global_basis.z.normalized()
	var dist := Vector2(alvo.x - de.x, alvo.z - de.z).length()
	var topo := 1.0 + dist * 0.16
	var corpo := _corpo_granada()
	add_child(corpo)
	corpo.global_position = de
	_granadas.append({"no": corpo, "de": de, "meio": de.lerp(alvo, 0.5) + Vector3.UP * topo * 2.0, "fim": alvo, "t": 0.0, "dur": _voo_granada(dist), "pos": de})
	_canos[0].position.z = -0.5
	tiros += 1
	granadas += 1
	EfeitosTiro.clarao(get_parent(), de, dir, 1.7, "muzzle_01", Color(1.0, 0.72, 0.38))
	EfeitosTiro.fumaca_boca(get_parent(), de, dir, 2.4)
	EfeitosTiro.fumaca_boca(get_parent(), global_position + Vector3.UP * 0.4, Vector3.UP, 1.6)
	Som.toque3d(self, "cerco_canhao", de, 0.0, 20.0, 260.0)
	_espera = Num.TORRE_PESADA_ESPERA / fator


## Quanto a granada leva no ar até `dist` metros.
func _voo_granada(dist: float) -> float:
	return maxf(0.25, (dist + 3.0) / Num.TORRE_PESADA_VEL)


## A granada da torre pesada: o corpo escuro com o brilho atrás, uma malha só para todas.
func _corpo_granada() -> Node3D:
	if _malha_granada == null:
		var c := CapsuleMesh.new()
		c.radius = 0.13
		c.height = 0.55
		c.radial_segments = 10
		c.rings = 2
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.2, 0.21)
		m.metallic = 0.7
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission = Color(1.0, 0.5, 0.15)
		m.emission_energy_multiplier = 0.6
		c.material = m
		_malha_granada = c
	var no := Node3D.new()
	var ogiva := MeshInstance3D.new()
	ogiva.mesh = _malha_granada
	ogiva.rotation.x = -PI * 0.5
	ogiva.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(ogiva)
	return no


## As granadas no ar, na curva de Bézier da boca ao alvo; no fim, estouram no chão.
func _voar_granadas(delta: float) -> void:
	for g in _granadas.duplicate():
		var no := g["no"] as Node3D
		g["t"] = float(g["t"]) + delta / float(g["dur"])
		var k := minf(1.0, float(g["t"]))
		var de: Vector3 = g["de"]
		var meio: Vector3 = g["meio"]
		var fim: Vector3 = g["fim"]
		var p := de.lerp(meio, k).lerp(meio.lerp(fim, k), k)
		if k >= 1.0:
			_granadas.erase(g)
			no.queue_free()
			_estourar_granada(fim)
			continue
		var para := p - Vector3(g["pos"])
		if para.length() > 0.001 and absf(para.normalized().y) < 0.995:
			no.look_at_from_position(p, p + para, Vector3.UP)
		else:
			no.global_position = p
		g["pos"] = p


## O estouro da granada (doc §78): a área fere todos do bando, de couraça ou não (a couraça só segura o tiro reto).
func _estourar_granada(p: Vector3) -> void:
	estouros += 1
	var n := 0
	if base and base.sim:
		n = int(base.sim.area(p + Vector3.UP * 0.5, Num.TORRE_PESADA_AREA, Num.TORRE_PESADA_DANO))
	mortos_area += n
	ultimo_estouro = p
	var pai := get_parent()
	SonsJogo.mortes(pai, p, n)
	EfeitosTiro.explosao(pai, p, Num.TORRE_PESADA_AREA * 0.75)
	Visceral.cratera(pai, p, Num.TORRE_PESADA_AREA)
	Som.toque3d(pai, Som.variacao("explosao", 2), p, 2.0, 18.0, 220.0)


## O sensor sísmico (doc §76): a sapata enterrada com os quatro espetos, o disco do geofone rente ao chão, o mastro
## com a caixa e a antena, e a luz que pisca devagar (verde) ou depressa (vermelha, ouvindo um túnel). Em volta, a
## onda que corre pelo chão, mais forte quando ouve.
func _sensor() -> void:
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	var ferro := _mat_corpo(Color(0.4, 0.41, 0.42), 0.6, 0.45, 0.0)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	_solido(_peca(_cilindro(0.75, 0.85, 0.3, 16), concreto, Vector3(0, 0.05, 0)))
	_peca(_cilindro(0.55, 0.55, 0.08, 20), _mat_listras(), Vector3(0, 0.24, 0))
	for k in 4:
		var a := TAU * k / 4.0
		_viga(Vector3(sin(a) * 0.35, 0.25, cos(a) * 0.35), Vector3(sin(a) * 0.85, -0.3, cos(a) * 0.85), 0.07, ferro)
	_solido(_peca(_cilindro(0.08, 0.11, 2.3, 10), ferro, Vector3(0, 1.4, 0)))
	_peca(_caixa(Vector3(0.42, 0.5, 0.3), 0.04), escuro, Vector3(0, 1.3, 0.12))
	_peca(_cilindro(0.18, 0.18, 0.06, 12), _mat(Color(0.7, 0.72, 0.7), 0.6, 0.35), Vector3(0, 2.58, 0))
	_peca(_cilindro(0.015, 0.015, 0.9, 6), ferro, Vector3(0.1, 3.0, 0))
	_luz_sensor = Acabamento.luz(Color(0.35, 1.0, 0.45), 2.2, Color(0.35, 1.0, 0.45) * 0.4)
	_peca(_cilindro(0.09, 0.09, 0.14, 10), _luz_sensor, Vector3(0, 2.7, 0))
	_onda_sensor = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.95
	toro.outer_radius = 1.05
	toro.rings = 32
	toro.ring_segments = 4
	_onda_sensor.mesh = toro
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 1.0, 0.45, 0.5)
	m.emission_enabled = true
	m.emission = Color(0.35, 1.0, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_onda_sensor.material_override = m
	_onda_sensor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_onda_sensor.position = Vector3(0, 0.1, 0)
	_visual.add_child(_onda_sensor)
	var cf := CylinderShape3D.new()
	cf.radius = 0.5
	cf.height = 2.6
	_colisao(cf, Vector3(0, 1.3, 0))


func _escutar(delta: float) -> void:
	ouvindo = maxf(0.0, ouvindo - delta)
	var ouve := ouvindo > 0.0 and fator > 0.0
	var cor := Color(1.0, 0.2, 0.12) if ouve else Color(0.35, 1.0, 0.45)
	var pisca := fmod(_t, 0.35 if ouve else 2.0) < (0.17 if ouve else 0.15)
	_luz_sensor.emission = cor
	_luz_sensor.albedo_color = cor
	_luz_sensor.emission_energy_multiplier = (4.0 if pisca else 0.4) * maxf(fator, 0.05)
	# a onda no chão: corre de 1 a 6 m e some (ouvindo, mais depressa e vermelha)
	var ciclo := fmod(_t, 0.9 if ouve else 2.4) / (0.9 if ouve else 2.4)
	var r := lerpf(1.0, 6.0, ciclo)
	_onda_sensor.visible = fator > 0.0
	_onda_sensor.scale = Vector3(r, 1.0, r)
	var m := _onda_sensor.material_override as StandardMaterial3D
	m.emission = cor
	m.albedo_color = Color(cor, 0.5 * (1.0 - ciclo))


## O extrator (doc §32): uma sonda de perfuração sobre a jazida. A plataforma com os macacos e a faixa listrada, a
## torre de treliça amarela com a polia e o farol, a cabeça da broca (desce furando, batendo, e sobe), o motor com o
## escape, a esteira e a caçamba que enche de minério. Trabalhando, solta poeira na boca do furo.
const AMARELO := Color(0.86, 0.6, 0.18)

func _extrator() -> void:
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	var amarelo := _mat_corpo(AMARELO, 0.4, 0.5, 0.0)
	var deck := _mat_corpo(Color(0.5, 0.5, 0.49), 0.5, 0.5, 0.8)
	var cinza := _mat_corpo(CINZA, 0.6, 0.4, 0.0)
	_solido(_peca(_caixa(Vector3(3.8, 0.42, 3.8), 0.06), escuro, Vector3(0, 0.3, 0)))
	_peca(_caixa(Vector3(3.9, 0.12, 3.9), 0.02), _mat_listras(), Vector3(0, 0.18, 0))
	_solido(_peca(_caixa(Vector3(3.5, 0.08, 3.5), 0.02), deck, Vector3(0, 0.55, 0)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_peca(_cilindro(0.13, 0.13, 0.8, 10), cinza, Vector3(sx * 1.9, 0.2, sz * 1.9))
			_peca(_caixa(Vector3(0.55, 0.1, 0.55), 0.02), escuro, Vector3(sx * 1.9, -0.15, sz * 1.9))
	# a torre de treliça
	var topo := 6.2
	var cantos: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var em := func(c: Vector2, h: float) -> Vector3:
		var w := lerpf(1.3, 0.38, h / topo)
		return Vector3(c.x * w, h + 0.55, c.y * w)
	for k in 4:
		var c := cantos[k]
		var c2 := cantos[(k + 1) % 4]
		_viga(em.call(c, 0.0), em.call(c, topo), 0.15, amarelo)
		for h in [1.6, 3.2, 4.8]:
			_viga(em.call(c, h), em.call(c2, h), 0.08, amarelo)
		for faixa in 2:
			var h0 := faixa * 1.6
			_viga(em.call(c, h0), em.call(c2, h0 + 1.6), 0.06, amarelo)
	# a torre de treliça é sólida por fora (a casca dos quatro cantos até a caixa da polia)
	var casca := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for c in cantos:
		pts.append(em.call(c, 0.0) + Vector3(c.x, 0, c.y) * 0.08)
		pts.append(Vector3(c.x * 0.55, topo + 1.03, c.y * 0.55))
	casca.points = pts
	_colisao(casca, Vector3.ZERO)
	_peca(_caixa(Vector3(1.1, 0.45, 1.1), 0.06), amarelo, Vector3(0, topo + 0.8, 0))
	_peca(_cilindro(0.34, 0.34, 0.14, 16), escuro, Vector3(0, topo + 1.2, 0), null, Vector3(PI * 0.5, 0, 0))
	_farol_ext = Acabamento.luz(Color(1.0, 0.55, 0.1), 0.0, Color(0.35, 0.18, 0.05))
	_peca(_cilindro(0.1, 0.12, 0.18, 10), _farol_ext, Vector3(0.38, topo + 1.12, 0.38))
	# a mesa da broca e a broca, que entra no chão
	_peca(_caixa(Vector3(0.9, 0.3, 0.9), 0.05), escuro, Vector3(0, 0.74, 0))
	_cabecote = Node3D.new()
	_cabecote.position.y = 5.1
	_visual.add_child(_cabecote)
	_peca(_caixa(Vector3(0.8, 0.6, 0.8), 0.08), amarelo, Vector3.ZERO, _cabecote)
	_peca(_cilindro(0.2, 0.2, 0.55, 12), cinza, Vector3(0.52, 0.05, 0), _cabecote, Vector3(0, 0, PI * 0.5))
	_cano(Vector3(-0.3, 0.3, 0.2), Vector3(-0.9, 0.9, 0.5), 0.05, escuro, _cabecote)
	_broca = Node3D.new()
	_cabecote.add_child(_broca)
	_peca(_cilindro(0.1, 0.1, 7.0, 8), _mat(Color(0.3, 0.3, 0.32), 0.85, 0.3), Vector3(0, -3.8, 0), _broca)
	for k in 3:
		var a := k * TAU / 3.0
		_peca(_caixa(Vector3(0.1, 0.32, 0.2), 0.02), escuro, Vector3(cos(a) * 0.16, -0.45, sin(a) * 0.16), _broca, Vector3(0, -a, 0))
	# o motor, com o escape soltando fumaça
	_solido(_peca(_caixa(Vector3(1.0, 0.8, 0.75), 0.08), cinza, Vector3(-1.15, 1.0, 1.15)))
	for k in 5:
		_peca(_caixa(Vector3(0.85, 0.08, 0.04), 0.01), escuro, Vector3(-1.15, 1.44, 0.93 + 0.11 * k))
	_cano(Vector3(-1.3, 1.4, 0.95), Vector3(-1.3, 2.4, 0.95), 0.07, escuro)
	_fumaca_ext = Base.vapor(14, Vector3(0.05, 0.05, 0.05), 0.22, Color(0.3, 0.28, 0.26))
	_fumaca_ext.position = Vector3(-1.3, 2.5, 0.95)
	_fumaca_ext.emitting = false
	_visual.add_child(_fumaca_ext)
	# a esteira e a caçamba, com o minério que sobe conforme enche
	_viga(Vector3(0.35, 0.8, 0.35), Vector3(1.05, 1.35, 1.05), 0.12, escuro)
	var cacamba := Node3D.new()
	cacamba.position = Vector3(1.2, 0.6, -1.2)
	_visual.add_child(cacamba)
	_peca(_caixa(Vector3(1.1, 0.08, 1.1), 0.02), cinza, Vector3(0, 0.62, 0), cacamba)
	for k in 4:
		var a := k * PI * 0.5
		var lado := _peca(_caixa(Vector3(1.1, 0.75, 0.06), 0.02), amarelo, Vector3(sin(a), 0, cos(a)) * 0.53 + Vector3(0, 0.98, 0), cacamba)
		lado.rotation.y = a
	_minerio = Node3D.new()
	cacamba.add_child(_minerio)
	var rng := RandomNumberGenerator.new()
	rng.seed = cel.x * 31 + cel.y
	for k in 5:
		Acabamento.cristais(_minerio, Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3)), rng, 2, 0.28)
	_poeira_ext = _particulas_poeira(10)
	_poeira_ext.position = Vector3(0, 0.75, 0)
	_visual.add_child(_poeira_ext)
	_caixa_colisao(Vector3(1.16, 1.37, 1.16), Vector3(1.2, 1.27, -1.2))  # a caçamba, do piso até a borda


## A poeira do planeta levantando (a boca da broca).
func _particulas_poeira(quantos: int) -> CPUParticles3D:
	var pp := Base.vapor(quantos, Vector3(0.35, 0.05, 0.35), 0.35, Acabamento.poeira.lightened(0.15))
	pp.initial_velocity_min = 0.6
	pp.initial_velocity_max = 1.4
	pp.spread = 70.0
	pp.lifetime = 1.6
	pp.emitting = false
	return pp


# ---------------------------------------------------------------- os prédios da Etapa 2

## O painel solar (doc §32): duas placas de células (a grade das juntas é a das células) inclinadas para o sol,
## com moldura, em cima de uma armação com escoras, e a caixa do inversor com a luz verde (4 × 4 m).
func _painel() -> void:
	var armacao := _mat_corpo(Color(0.55, 0.56, 0.58), 0.6, 0.45, 0.0)
	var celulas := _mat_corpo(Color(0.1, 0.16, 0.32), 0.75, 0.18, 0.42)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.45, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	for s in [-1.0, 1.0]:
		var z: float = s * 0.95
		var placa := Node3D.new()
		placa.position = Vector3(0, 1.25, z)
		placa.rotation.x = -0.42
		_visual.add_child(placa)
		_peca(_caixa(Vector3(3.6, 0.06, 1.7), 0.01), celulas, Vector3.ZERO, placa)
		_peca(_caixa(Vector3(3.7, 0.1, 0.06), 0.01), armacao, Vector3(0, 0.0, -0.86), placa)
		_peca(_caixa(Vector3(3.7, 0.1, 0.06), 0.01), armacao, Vector3(0, 0.0, 0.86), placa)
		for x in [-1.83, 1.83]:
			_peca(_caixa(Vector3(0.06, 0.1, 1.76), 0.01), armacao, Vector3(x, 0.0, 0), placa)
		_peca(_caixa(Vector3(3.5, 0.08, 0.1), 0.01), escuro, Vector3(0, -0.08, 0), placa)
		for x in [-1.5, 1.5]:
			_peca(_caixa(Vector3(0.36, 0.3, 0.36), 0.03), concreto, Vector3(x, 0.05, z))
			_peca(_caixa(Vector3(0.1, 1.15, 0.1), 0.02), armacao, Vector3(x, 0.72, z))
			_viga(Vector3(x, 0.2, z + 0.5 * s), Vector3(x, 1.05, z), 0.06, armacao)
	_peca(_caixa(Vector3(0.5, 0.6, 0.3), 0.04), escuro, Vector3(-1.9, 0.5, 0))
	_luzinha(Vector3(-1.9, 0.72, 0.16), Color(0.35, 1.0, 0.45), 0.06)
	_caixa_colisao(Vector3(3.6, 1.6, 3.6), Vector3(0, 0.8, 0))


## O poste (doc §32): a sapata, o mastro com a faixa listrada, a caixa de ligação com a luz, a travessa com os
## isoladores (onde chegam os cabos da rede) e a lâmpada (azul na rede, vermelha fora).
const POSTE_CABO := 4.42  # a altura onde o cabo encosta

func _poste() -> void:
	var ferro := _mat_corpo(Color(0.36, 0.37, 0.39), 0.6, 0.5, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	_peca(_caixa(Vector3(0.8, 0.5, 0.8), 0.05), concreto, Vector3(0, 0.0, 0))
	_peca(_cilindro(0.09, 0.15, 4.5, 10), ferro, Vector3(0, 2.45, 0))
	_peca(_cilindro(0.16, 0.16, 0.4, 12), _mat_listras(), Vector3(0, 0.6, 0))
	_peca(_caixa(Vector3(0.3, 0.4, 0.2), 0.03), _mat_corpo(GRAFITE, 0.5, 0.5, 0.0), Vector3(0, 1.7, 0.18))
	_luzinha(Vector3(0.08, 1.82, 0.29), Color(0.35, 1.0, 0.45), 0.05)
	_peca(_caixa(Vector3(1.5, 0.12, 0.12), 0.02), ferro, Vector3(0, 4.1, 0))
	var isol := _mat(Color(0.88, 0.85, 0.78), 0.0, 0.35)
	for x in [-0.6, 0.6]:
		for k in 3:
			_peca(_cilindro(0.08, 0.08, 0.05, 10), isol, Vector3(x, 4.2 + k * 0.08, 0))
	_peca(_caixa(Vector3(0.12, 0.12, 0.55), 0.02), ferro, Vector3(0, 4.62, 0.22))
	_lampada = _mat(Color(0.4, 0.9, 1.0), 0.0, 0.3, Color(0.4, 0.9, 1.0))
	_peca(_caixa(Vector3(0.26, 0.1, 0.36), 0.03), _lampada, Vector3(0, 4.55, 0.48))
	var cf := CylinderShape3D.new()
	cf.radius = 0.35
	cf.height = 4.6
	_colisao(cf, Vector3(0, 2.3, 0))


## Uma escada de mão de `alto` metros, encostada em `pos` e virada para `dir` (doc §32).
func _escada(pos: Vector3, alto: float, dir: float, mat: Material) -> void:
	var e := Node3D.new()
	e.position = pos
	e.rotation.y = dir
	_visual.add_child(e)
	for x in [-0.2, 0.2]:
		_peca(_caixa(Vector3(0.04, alto, 0.04), 0.008), mat, Vector3(x, alto * 0.5, 0), e)
	var degraus := int(alto / 0.3)
	for k in degraus:
		_peca(_caixa(Vector3(0.4, 0.03, 0.03), 0.005), mat, Vector3(0, 0.25 + k * 0.3, 0), e)


## O gerador geotérmico: a sapata de concreto listrada sobre a fissura, o tambor com a faixa acesa, as escoras,
## os canos que descem para o chão com o volante, o painel dos mostradores, a escada e a chaminé soltando vapor.
func _geotermico() -> void:
	var corpo := _mat_corpo(Color(0.46, 0.44, 0.41), 0.5, 0.55, 0.0)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.5, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	_solido(_peca(_caixa(Vector3(3.8, 0.6, 3.8), 0.05), concreto, Vector3(0, -0.05, 0)))
	_peca(_caixa(Vector3(3.9, 0.12, 3.9), 0.02), _mat_listras(), Vector3(0, 0.1, 0))
	_solido(_peca(_cilindro(1.75, 1.85, 0.5, 24), escuro, Vector3(0, 0.45, 0)))
	_solido(_peca(_cilindro(1.45, 1.6, 2.2, 24), corpo, Vector3(0, 1.8, 0)))
	for h in [1.0, 2.6]:
		_peca(_cilindro(1.62 - (h - 1.0) * 0.06, 1.62 - (h - 1.0) * 0.06, 0.1, 24), escuro, Vector3(0, h, 0))
	_peca(_cilindro(1.6, 1.6, 0.22, 28), _mat(Color(1.0, 0.45, 0.12), 0.2, 0.5, Color(1.0, 0.4, 0.1)), Vector3(0, 1.4, 0))
	_solido(_peca(_cilindro(1.0, 1.45, 0.5, 24), corpo, Vector3(0, 3.15, 0)))
	_solido(_peca(_cilindro(0.35, 0.42, 2.0, 12), escuro, Vector3(0.6, 4.1, 0.3)))
	_peca(_cilindro(0.44, 0.44, 0.14, 12), _mat(Color(1.0, 0.45, 0.12), 0.2, 0.5, Color(0.9, 0.35, 0.05) * 0.4), Vector3(0.6, 4.6, 0.3))
	for k in 6:
		var a := k * TAU / 6.0
		_peca(_caixa(Vector3(0.2, 2.0, 0.2), 0.03), escuro, Vector3(cos(a) * 1.55, 1.6, sin(a) * 1.55))
	# os canos para o chão, com o volante
	for s in [-1.0, 1.0]:
		_cano(Vector3(s * 1.2, 2.2, -1.0), Vector3(s * 1.75, 2.2, -1.5), 0.12, escuro)
		_cano(Vector3(s * 1.75, 2.25, -1.5), Vector3(s * 1.75, -0.2, -1.5), 0.12, escuro)
	var volante := TorusMesh.new()
	volante.inner_radius = 0.16
	volante.outer_radius = 0.22
	volante.rings = 12
	volante.ring_segments = 6
	_peca(volante, _mat(Color(0.8, 0.15, 0.1), 0.3, 0.5), Vector3(1.75, 1.3, -1.32), null, Vector3(PI * 0.5, 0, 0))
	# os mostradores
	_peca(_caixa(Vector3(0.7, 0.5, 0.12), 0.02), escuro, Vector3(-0.6, 1.4, 1.62))
	for x in [-0.75, -0.45]:
		_luzinha(Vector3(x, 1.45, 1.69), Color(1.0, 0.75, 0.2), 0.12)
	_escada(Vector3(0.9, 0.3, 1.38), 3.2, 0.55, escuro)
	var vp := Base.vapor(30, Vector3(0.2, 0.1, 0.2), 0.18)
	vp.position = Vector3(0.6, 5.1, 0.3)
	vp.initial_velocity_min = 3.0
	vp.initial_velocity_max = 4.5
	_visual.add_child(vp)


## O digestor: a sapata, o tanque com as cintas e a cúpula, a faixa de vidro verde que acende com o tanque cheio,
## os canos de entrada, o respiro, a escada e a portinhola.
func _digestor() -> void:
	var corpo := _mat_corpo(Color(0.52, 0.5, 0.44), 0.4, 0.6, 0.0)
	var escuro := _mat_corpo(Color(0.18, 0.19, 0.17), 0.6, 0.5, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	_solido(_peca(_caixa(Vector3(3.7, 0.6, 3.7), 0.05), concreto, Vector3(0, -0.05, 0)))
	_solido(_peca(_cilindro(1.7, 1.8, 0.4, 24), escuro, Vector3(0, 0.4, 0)))
	_solido(_peca(_cilindro(1.5, 1.55, 2.4, 24), corpo, Vector3(0, 1.8, 0)))
	for h in [1.0, 2.75]:
		_peca(_cilindro(1.58, 1.58, 0.1, 24), escuro, Vector3(0, h, 0))
	var cupula := SphereMesh.new()
	cupula.radius = 1.5
	cupula.height = 1.6
	cupula.is_hemisphere = true
	_solido(_peca(cupula, corpo, Vector3(0, 3.0, 0)))
	_janela = _mat(Color(0.2, 0.45, 0.1), 0.0, 0.2, Color(0.45, 0.95, 0.2))
	_peca(_cilindro(1.57, 1.57, 0.35, 28), _janela, Vector3(0, 2.1, 0))
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		_solido(_peca(_cilindro(0.16, 0.16, 2.6, 8), escuro, Vector3(cos(a) * 1.75, 1.6, sin(a) * 1.75)))
	_solido(_peca(_cilindro(0.22, 0.22, 1.0, 10), escuro, Vector3(0, 3.8, 0)))
	_peca(_cilindro(0.3, 0.3, 0.12, 10), escuro, Vector3(0, 4.3, 0))
	# a boca de entrada da biomassa, com a portinhola listrada
	_peca(_caixa(Vector3(0.9, 0.7, 0.5), 0.05), escuro, Vector3(0, 1.0, 1.62))
	_peca(_caixa(Vector3(0.7, 0.5, 0.06), 0.02), _mat_listras(), Vector3(0, 1.0, 1.89))
	_cano(Vector3(-1.1, 2.6, -1.1), Vector3(-1.75, 2.6, -1.75), 0.1, escuro)
	_cano(Vector3(-1.75, 2.65, -1.75), Vector3(-1.75, -0.2, -1.75), 0.1, escuro)
	_escada(Vector3(1.2, 0.3, -1.0), 3.0, PI * 0.7, escuro)


## A antena: a sapata, a casinha do rádio com a porta e a luz, o mastro de treliça, o prato com a corneta e as
## hastes, que gira devagar, a luz no alto e o feixe quando transmite.
func _antena() -> void:
	var ferro := _mat_corpo(Color(0.66, 0.67, 0.69), 0.6, 0.4, 0.0)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.5, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	var casa := _mat_corpo(BRANCO, 0.4, 0.45, 0.6)
	_solido(_peca(_caixa(Vector3(3.6, 0.5, 3.6), 0.05), concreto, Vector3(0, 0.0, 0)))
	_solido(_peca(_caixa(Vector3(1.5, 1.2, 1.1), 0.08), casa, Vector3(0, 0.85, 0)))
	_peca(_caixa(Vector3(1.6, 0.1, 1.2), 0.02), escuro, Vector3(0, 1.5, 0))
	_peca(_caixa(Vector3(0.5, 0.85, 0.06), 0.02), escuro, Vector3(0.3, 0.7, 0.56))
	_luzinha(Vector3(-0.45, 1.15, 0.57), Color(0.4, 0.85, 1.0), 0.08)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_viga(Vector3(s.x * 1.1, 0.25, s.y * 1.1), Vector3(s.x * 0.25, 7.2, s.y * 0.25), 0.12, ferro)
	for h in [2.0, 3.8, 5.6]:
		var w := lerpf(2.2, 0.6, (h - 0.4) / 6.8)
		_peca(_caixa(Vector3(w, 0.08, 0.08), 0.01), ferro, Vector3(0, h, w * 0.5))
		_peca(_caixa(Vector3(w, 0.08, 0.08), 0.01), ferro, Vector3(0, h, -w * 0.5))
		_peca(_caixa(Vector3(0.08, 0.08, w), 0.01), ferro, Vector3(w * 0.5, h, 0))
		_peca(_caixa(Vector3(0.08, 0.08, w), 0.01), ferro, Vector3(-w * 0.5, h, 0))
	_cano(Vector3(0.4, 1.5, 0.0), Vector3(0.2, 7.0, 0.0), 0.04, escuro)
	_prato = Node3D.new()
	_prato.position = Vector3(0, 7.4, 0)
	_visual.add_child(_prato)
	var prato := SphereMesh.new()
	prato.radius = 1.3
	prato.height = 0.7
	prato.is_hemisphere = true
	var pm := _peca(prato, _mat_corpo(BRANCO, 0.4, 0.4, 0.0), Vector3(0, 0.3, 0.2), _prato, Vector3(-2.3, 0, 0))
	pm.scale = Vector3(1, 0.5, 1)
	_peca(_cilindro(0.16, 0.16, 0.12, 12), escuro, Vector3(0, 0.3, 0.2), _prato, Vector3(-2.3, 0, 0))
	var foco := Vector3(0, 1.05, -0.55)
	_peca(_cilindro(0.06, 0.1, 0.25, 8), escuro, foco, _prato, Vector3(0.75, 0, 0))
	for k in 3:
		var a := k * TAU / 3.0
		var borda := Vector3(cos(a) * 1.0, 0.3 + sin(a) * 0.3, 0.2 + sin(a) * 0.9)
		_cano(borda, foco, 0.02, escuro, _prato)
	var topo := _mat(Color(1, 0.3, 0.2), 0.0, 0.4, Color(1.0, 0.25, 0.15))
	var bola := SphereMesh.new()
	bola.radius = 0.1
	bola.height = 0.2
	_peca(bola, topo, Vector3(0, 8.4, 0))
	_feixe = MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.6
	fm.bottom_radius = 0.15
	fm.height = 120.0
	fm.radial_segments = 10
	_feixe.mesh = fm
	var mf := StandardMaterial3D.new()
	mf.albedo_color = Color(0.45, 0.9, 1.0, 0.3)
	mf.emission_enabled = true
	mf.emission = Color(0.4, 0.85, 1.0)
	mf.emission_energy_multiplier = 1.5
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_feixe.material_override = mf
	_feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe.position = Vector3(0, 8.4 + 60.0, 0)
	_feixe.visible = false
	_visual.add_child(_feixe)
	var casca := ConvexPolygonShape3D.new()  # a treliça, sólida por fora
	var pts := PackedVector3Array()
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		pts.append(Vector3(c.x * 1.16, 0.25, c.y * 1.16))
		pts.append(Vector3(c.x * 0.31, 7.26, c.y * 0.31))
	casca.points = pts
	_colisao(casca, Vector3.ZERO)
	var volta := CylinderShape3D.new()  # o prato gira: a colisão é a volta dele
	volta.radius = 1.25
	volta.height = 1.5
	_colisao(volta, Vector3(0, 7.75, 0))


## O cilindro de montagem: o tubo deitado, enferrujado por fora, com a boca para +X; por dentro, a sala do
## Fagulha (`InteriorCilindro`), onde o robô é preso no berço e os braços do teto trocam as peças.
const CILINDRO_ALTO := 2.5  # o meio do tubo, acima do chão (mais, se o chão embaixo sobe)

func _cilindro_montagem() -> void:
	var ferrugem := _mat_corpo(Color(0.46, 0.27, 0.16), 0.35, 0.85, 1.2)
	var escuro := _mat_corpo(Color(0.16, 0.15, 0.15), 0.6, 0.5, 0.0)
	var largo := tam.x >= tam.y  # o eixo do tubo vai no lado comprido
	var giro := 0.0 if largo else PI * 0.5
	var eixo := Node3D.new()
	eixo.rotation.y = giro
	_visual.add_child(eixo)
	# o piso de dentro fica acima do chão mais alto embaixo do tubo (o terreno não fura o piso)
	var alto := CILINDRO_ALTO
	if base:
		var meia := Vector2(tam.x, tam.y) * Num.CELULA * 0.5 + Vector2(0.5, 0.5)
		var mais := -INF
		for i in 9:
			for k in 9:
				var x := global_position.x - meia.x + meia.x * 2.0 * i / 8.0
				var z := global_position.z - meia.y + meia.y * 2.0 * k / 8.0
				mais = maxf(mais, base.altura(x, z) - global_position.y)
		alto = maxf(CILINDRO_ALTO, mais - InteriorCilindro.PISO + 0.12)
	_peca(_cilindro(2.24, 2.24, 6.0, 28), ferrugem, Vector3(0, alto, 0), eixo, Vector3(0, 0, PI * 0.5))
	for x in [-2.6, -0.9, 0.9, 2.6]:
		var anel := TorusMesh.new()
		anel.inner_radius = 2.2
		anel.outer_radius = 2.42
		anel.rings = 28
		anel.ring_segments = 8
		_peca(anel, escuro, Vector3(x, alto, 0), eixo, Vector3(0, 0, PI * 0.5))
	var boca := TorusMesh.new()
	boca.inner_radius = 1.95
	boca.outer_radius = 2.35
	boca.rings = 28
	boca.ring_segments = 8
	_peca(boca, _mat(Color(0.05, 0.05, 0.06), 0.3, 0.6), Vector3(3.02, alto, 0), eixo, Vector3(0, 0, PI * 0.5))
	_peca(_caixa(Vector3(0.6, 0.3, 4.6)), _mat(Color(0.95, 0.45, 0.12), 0.2, 0.5, Color(0.9, 0.35, 0.05) * 0.4), Vector3(3.3, alto - 2.15, 0), eixo)
	var pe := alto - 1.7  # os pés do tubo (0,8 m na altura de sempre)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	for x in [-2.2, 2.2]:
		_peca(_caixa(Vector3(0.5, pe, 4.2)), escuro, Vector3(x, pe * 0.5, 0), eixo)
		_peca(_caixa(Vector3(0.9, 0.6, 4.6), 0.04), concreto, Vector3(x, 0.0, 0), eixo)
	_cano(Vector3(-2.0, alto + 2.1, 0.6), Vector3(2.0, alto + 2.1, 0.6), 0.1, escuro, eixo)
	_cano(Vector3(-2.0, alto + 2.0, -0.6), Vector3(2.0, alto + 2.0, -0.6), 0.08, escuro, eixo)
	for k in 3:
		_luzinha(Vector3(3.08, alto + 1.0 - k * 0.5, 2.0), LAMPADA if k > 0 else Color(0.3, 1.0, 0.45), 0.1, eixo)
	if not miniatura:
		interior = InteriorCilindro.montar(eixo, eixo.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, alto, 0)))  # pede o transform global
	var alto_col := alto + 2.1
	_caixa_colisao(Vector3(6.0, alto_col, 4.0) if largo else Vector3(4.0, alto_col, 6.0), Vector3(0, alto_col * 0.5, 0))


## Onde o robô fica no berço e para onde ele olha (a boca), no mundo.
func berco() -> Transform3D:
	if interior == null:
		return global_transform
	return interior.global_transform * Transform3D(Basis.IDENTITY, InteriorCilindro.PARADA)


## Na frente da boca do cilindro, do lado de fora (de onde o robô entra e para onde sai).
func frente_boca() -> Vector3:
	if interior == null:
		return global_position
	var p := interior.global_transform * Vector3(5.2, 0, 0)
	p.y = base.altura(p.x, p.z) if base else p.y
	return p


## A Forja: a sapata listrada, o bloco escuro em placas com o teto de ferro, a boca acesa na frente com a luz,
## os dois tanques do lado, a calha de entrada atrás e a chaminé com a cinta soltando fumaça.
func _forja() -> void:
	var corpo := _mat_corpo(Color(0.27, 0.25, 0.24), 0.5, 0.6, 0.9)
	var ferro := _mat_corpo(Color(0.47, 0.46, 0.44), 0.7, 0.4, 0.0)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.5, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	_solido(_peca(_caixa(Vector3(3.9, 0.6, 3.7), 0.05), concreto, Vector3(0, -0.05, 0)))
	_peca(_caixa(Vector3(4.0, 0.12, 3.8), 0.02), _mat_listras(), Vector3(0, 0.1, 0))
	_solido(_peca(_caixa(Vector3(3.6, 2.4, 3.4), 0.1), corpo, Vector3(0, 1.45, 0)))
	_solido(_peca(_caixa(Vector3(3.8, 0.25, 3.6), 0.05), ferro, Vector3(0, 2.75, 0)))
	_peca(_caixa(Vector3(2.0, 1.3, 0.2), 0.04), escuro, Vector3(0, 1.25, 1.72))
	_boca_forja = _mat(Color(0.3, 0.1, 0.02), 0.0, 0.5, Color(1.0, 0.45, 0.1))
	_peca(_caixa(Vector3(1.6, 1.0, 0.1), 0.02), _boca_forja, Vector3(0, 1.25, 1.8))
	for s in [-1.0, 1.0]:
		_solido(_peca(_cilindro(0.38, 0.38, 1.6, 14), ferro, Vector3(s * 2.0, 1.1, -0.7)))
		_peca(_cilindro(0.4, 0.4, 0.1, 14), _mat(Acabamento.LARANJA, 0.2, 0.5), Vector3(s * 2.0, 1.5, -0.7))
		_cano(Vector3(s * 2.0, 1.7, -0.7), Vector3(s * 1.8, 1.7, -0.7), 0.06, escuro)
	_solido(_viga(Vector3(0.6, 0.4, -3.0), Vector3(0.6, 2.2, -1.75), 0.45, escuro))
	_solido(_peca(_cilindro(0.4, 0.5, 2.6, 12), corpo, Vector3(-1.0, 3.95, -0.9)))
	_peca(_cilindro(0.52, 0.52, 0.16, 12), escuro, Vector3(-1.0, 4.7, -0.9))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.5, 0.18)
	luz.light_energy = 1.2
	luz.omni_range = 7.0
	luz.position = Vector3(0, 1.0, 2.6)
	_visual.add_child(luz)
	var fumo := Base.vapor(18, Vector3(0.2, 0.1, 0.2), 0.22, Color(0.25, 0.23, 0.22))
	fumo.position = Vector3(-1.0, 5.3, -0.9)
	_visual.add_child(fumo)


# ---------------------------------------------------------------- a fábrica de combate (doc §41)

## A fábrica de combate: a sapata listrada, o galpão em arco (placas em leque sobre as paredes baixas), a porta de
## enrolar listrada no lado comprido com a luz laranja em cima, as janelas altas do lado, os dois tanques e o
## guindaste atrás. Produzindo, a solda pisca lá dentro; quando um robô sai, a porta sobe.
func _fabrica() -> void:
	var corpo := _mat_corpo(Color(0.36, 0.38, 0.36), 0.5, 0.55, 1.1)
	var arco := _mat_corpo(Color(0.62, 0.63, 0.6), 0.6, 0.45, 1.3)
	var escuro := _mat_corpo(GRAFITE, 0.6, 0.5, 0.0)
	var concreto := _mat_corpo(CONCRETO, 0.05, 0.92, 1.0)
	var laranja := _mat(Acabamento.LARANJA, 0.2, 0.5, Color(0.9, 0.35, 0.05) * 0.5)
	var largo := tam.x >= tam.y  # a porta vai no lado comprido
	var eixo := Node3D.new()
	eixo.rotation.y = 0.0 if largo else PI * 0.5
	_visual.add_child(eixo)
	_solido(_peca(_caixa(Vector3(5.9, 0.6, 3.9), 0.05), concreto, Vector3(0, -0.05, 0), eixo))
	_peca(_caixa(Vector3(6.0, 0.12, 4.0), 0.02), _mat_listras(), Vector3(0, 0.1, 0), eixo)
	# as paredes baixas e o arco do teto, em placas
	_solido(_peca(_caixa(Vector3(5.6, 1.5, 3.5), 0.08), corpo, Vector3(0, 1.0, 0), eixo))
	var r := 1.75
	for k in 7:
		var a := lerpf(-PI * 0.5, PI * 0.5, (k + 0.5) / 7.0)
		var placa := _peca(_caixa(Vector3(5.5, 0.14, r * PI / 7.0 + 0.04), 0.03), arco, Vector3(0, 1.75 + cos(a) * r, sin(a) * r), eixo)
		placa.rotation.x = a
	_caixa_colisao(Vector3(5.5, 1.7, 3.0) if largo else Vector3(3.0, 1.7, 5.5), Vector3(0, 2.5, 0))  # o arco, por dentro
	for x in [-2.8, 2.8]:  # as tampas do arco
		_peca(_cilindro(r + 0.05, r + 0.05, 0.16, 16), escuro, Vector3(x, 1.75, 0), eixo, Vector3(0, 0, PI * 0.5))
	for x in [-1.4, 0.0, 1.4]:  # as nervuras
		var nervura := TorusMesh.new()
		nervura.inner_radius = r - 0.02
		nervura.outer_radius = r + 0.12
		nervura.rings = 24
		nervura.ring_segments = 6
		_peca(nervura, escuro, Vector3(x, 1.75, 0), eixo, Vector3(0, 0, PI * 0.5))
	# a porta de enrolar, na frente (+Z), com a moldura, a luz laranja e as listras
	_peca(_caixa(Vector3(2.9, 2.45, 0.3), 0.04), escuro, Vector3(0, 1.32, 1.68), eixo)
	_peca(_caixa(Vector3(2.4, 2.1, 0.1), 0.0), _mat(Color(0.03, 0.03, 0.035), 0.0, 0.9), Vector3(0, 1.2, 1.78), eixo)
	_porta_fabrica = Node3D.new()  # presa em cima: abrindo, enrola para dentro da moldura (a escala em y encolhe)
	_porta_fabrica.position = Vector3(0, 2.24, 1.86)
	eixo.add_child(_porta_fabrica)
	_peca(_caixa(Vector3(2.36, 2.08, 0.08), 0.02), _mat_corpo(Color(0.55, 0.56, 0.55), 0.6, 0.45, 2.2), Vector3(0, 1.2 - 2.24, 0), _porta_fabrica)
	for k in 4:
		_peca(_caixa(Vector3(2.38, 0.05, 0.1), 0.0), escuro, Vector3(0, 0.45 + k * 0.5 - 2.24, 0.01), _porta_fabrica)
	_peca(_caixa(Vector3(2.38, 0.22, 0.1), 0.02), _mat_listras(), Vector3(0, 0.27 - 2.24, 0.02), _porta_fabrica)
	_peca(_cilindro(0.16, 0.16, 2.5, 12), escuro, Vector3(0, 2.36, 1.9), eixo, Vector3(0, 0, PI * 0.5))  # o rolo
	_peca(_caixa(Vector3(2.6, 0.16, 0.2), 0.03), laranja, Vector3(0, 2.62, 1.82), eixo)
	_luz_fila = _luzinha(Vector3(1.6, 2.2, 1.86), Color(0.3, 1.0, 0.45), 0.16, eixo)
	_luzinha(Vector3(-1.6, 2.2, 1.86), LAMPADA, 0.16, eixo)
	# a rampa da porta
	_solido(_peca(_caixa(Vector3(2.6, 0.12, 1.0), 0.03), escuro, Vector3(0, 0.12, 2.35), eixo, Vector3(-0.12, 0, 0)))
	# as janelas altas do lado de trás e dos lados
	var vidro := Acabamento.luz(Color(0.55, 0.85, 1.0), 0.9, Color(0.05, 0.07, 0.09))
	for x in [-1.9, -0.65, 0.65, 1.9]:
		_peca(_caixa(Vector3(0.7, 0.3, 0.06), 0.0), vidro, Vector3(x, 1.45, -1.77), eixo)
	# os tanques e o guindaste, no lado de trás
	for x in [-2.2, -1.5]:
		_solido(_peca(_cilindro(0.3, 0.3, 1.3, 12), _mat_corpo(Color(0.75, 0.2, 0.12), 0.3, 0.5, 0.0), Vector3(x, 0.9, -2.15), eixo))
		_peca(_cilindro(0.32, 0.32, 0.08, 12), escuro, Vector3(x, 1.2, -2.15), eixo)
	_solido(_viga(Vector3(2.2, 0.2, -2.1), Vector3(2.2, 3.9, -2.1), 0.22, laranja, eixo))
	_viga(Vector3(2.2, 3.8, -2.1), Vector3(0.6, 3.9, -0.6), 0.16, laranja, eixo)
	_cano(Vector3(0.6, 3.9, -0.6), Vector3(0.6, 3.1, -0.6), 0.02, escuro, eixo)
	_peca(_caixa(Vector3(0.22, 0.14, 0.22), 0.03), escuro, Vector3(0.6, 3.05, -0.6), eixo)
	_cano(Vector3(-2.8, 0.7, 0.8), Vector3(-2.8, 2.2, 0.8), 0.07, escuro, eixo)
	_cano(Vector3(-2.8, 2.2, 0.8), Vector3(-2.2, 2.9, 0.8), 0.07, escuro, eixo)
	# a solda lá dentro: pisca azul quando produz (passa pela porta aberta e pelas janelas)
	_solda_fabrica = OmniLight3D.new()
	_solda_fabrica.light_color = Color(0.6, 0.8, 1.0)
	_solda_fabrica.light_energy = 0.0
	_solda_fabrica.omni_range = 4.5
	_solda_fabrica.position = Vector3(0.3, 1.4, 0.2)
	eixo.add_child(_solda_fabrica)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.6, 0.25)
	luz.light_energy = 0.8
	luz.omni_range = 5.0
	luz.position = Vector3(0, 2.5, 2.6)
	eixo.add_child(luz)


## Na frente da porta da fábrica, do lado de fora (onde o robô da tropa aparece andando).
func porta_fabrica(fora := 1.4) -> Vector3:
	var frente := Vector3(0, 0, 1) if tam.x >= tam.y else Vector3(1, 0, 0)
	var p := global_position + frente * (tam.y if tam.x >= tam.y else tam.x) * Num.CELULA * 0.5 + frente * fora
	p.y = base.altura_piso(p.x, p.z) if base else p.y
	return p


## Põe um robô na fila (já pago). Devolve "" ou o motivo.
func pedir_tropa(t: String) -> String:
	if fila.size() >= Num.TROPA_FILA:
		return "a fila está cheia (%d)" % Num.TROPA_FILA
	fila.append(t)
	return ""


## Tira o último da fila; devolve o tipo (vazio se não havia).
func tirar_da_fila() -> String:
	if fila.is_empty():
		return ""
	if fila.size() == 1:
		fila_t = 0.0
	return fila.pop_back()


## Quanto falta (0 a 1) do robô que está saindo agora.
func progresso() -> float:
	if fila.is_empty():
		return 0.0
	return clampf(fila_t / float(Num.TROPA[fila[0]]["tempo"]), 0.0, 1.0)


func _produzir(delta: float) -> void:
	_porta_t = maxf(0.0, _porta_t - delta)
	_porta_fabrica.scale.y = move_toward(_porta_fabrica.scale.y, 0.05 if _porta_t > 0.0 else 1.0, delta * (1.4 if _porta_t > 0.0 else 0.7))
	var faz := not fila.is_empty() and fator > 0.0
	_solda_fabrica.light_energy = (1.4 if fmod(_t * 7.3, 1.0) < 0.35 else 0.15) if faz else 0.0
	_luz_fila.emission = Color(0.3, 1.0, 0.45) if faz else (Color(1.0, 0.25, 0.15) if not fila.is_empty() else Color(0.25, 0.3, 0.3))
	if not faz:
		return
	fila_t += delta * fator
	var tempo := float(Num.TROPA[fila[0]]["tempo"])
	if fila_t < tempo:
		return
	var t := fila[0]
	if base and base.tropa and base.tropa.nascer(t, self):
		fila.pop_front()
		fila_t = 0.0
		feitos += 1
		_porta_t = 3.0
	else:
		fila_t = tempo  # não coube agora: tenta de novo no próximo quadro
