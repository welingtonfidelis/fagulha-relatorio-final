class_name Predio
extends Node3D
## Um prédio da base (doc §8.2): o módulo, o muro (uma célula de 2 m), o portão, a torre leve e o extrator
## (Etapa 1); o painel solar, o poste, o gerador geotérmico, o digestor, a antena, o cilindro de montagem e a
## Forja (Etapa 2). O desenho é provisório, feito de peças simples por código (a arte é da Etapa 7). A vida mora
## no enxame (C++), que morde: aqui ela só é lida para mostrar o estrago. O `fator` é o da rede de energia (a
## `Base` dá): a torre atira e o extrator tira metal nesse ritmo; sem rede, param.
##
## Em obra, o prédio aparece como um holograma que sobe; o drone construtor (`Base`) chama `avancar`. Pronto,
## ele vira estrutura no enxame e ganha colisão. Caído, vira entulho e some.

signal caiu(p: Predio)

const COR_TORRE := Color(1.0, 0.62, 0.28)

var tipo := ""
var cel := Vector2i.ZERO  # a célula do canto (menor x, menor z)
var tam := Vector2i.ONE  # em células, já girado
var estr_id := -1
var vida := 1.0
var vida_max := 1.0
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
var _boca: Node3D
var _espera := 0.0
var _som := 0

var _visual: Node3D
var _corpo: StaticBody3D
var _porta: Node3D
var _porta_corpo: StaticBody3D
var _broca: Node3D
var _minerio: MeshInstance3D
var _farol: OmniLight3D
var _mats: Array[StandardMaterial3D] = []  # os do corpo, que escurecem com o estrago
var _cores: Array[Color] = []
var _holo: StandardMaterial3D
var _caido_t := 0.0
var _t := 0.0
var _prato: Node3D  # a antena
var _feixe: MeshInstance3D  # a antena transmitindo
var _lampada: StandardMaterial3D  # o poste
var _janela: StandardMaterial3D  # o digestor
var _boca_forja: StandardMaterial3D
var _sem_energia: OmniLight3D  # pisca vermelho no prédio parado por falta de rede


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
	if caido:
		_caido_t += delta
		_visual.position.y = -minf(_caido_t * 0.4, 1.2)
		if _caido_t > 8.0 and base and base.modulo != self:  # o módulo caído fica: a volta da derrota o tira
			queue_free()
		return
	if not pronto or base == null or base.sim == null:
		return
	if estr_id >= 0:
		var v: float = base.sim.vida_estrutura(estr_id)
		if v != vida:
			vida = v
			_estrago()
	if _sem_energia:
		_sem_energia.light_energy = 1.6 if (fator <= 0.0 and fmod(_t, 1.2) < 0.3) else 0.0
	match tipo:
		"torre":
			_atirar(delta)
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
		"portao":
			_porta.position.y = move_toward(_porta.position.y, -2.9 if aberto else 0.0, delta * 3.0)
			_porta_corpo.collision_layer = 0 if aberto else 1
		"modulo":
			_farol.light_energy = 2.0 if fmod(_t, 1.6) < 0.2 else 0.0


## Quanto falta de vida, em metal, para o drone consertar.
func custo_conserto() -> int:
	if not pronto or caido:
		return 0
	return ceili((vida_max - vida) * Num.CONSERTO)


func consertar() -> void:
	if pronto and not caido and estr_id >= 0 and base:
		base.sim.definir_vida_estrutura(estr_id, vida_max)
		vida = vida_max
		_estrago()


## O enxame derrubou: vira entulho, afunda e some.
func cair() -> void:
	if caido:
		return
	caido = true
	_corpo.collision_layer = 0
	if _porta_corpo:
		_porta_corpo.collision_layer = 0
	for m in _mats:
		m.albedo_color = Color(0.12, 0.11, 0.1)
	_visual.rotation = Vector3(randf_range(-0.12, 0.12), 0.0, randf_range(-0.12, 0.12))
	_visual.scale.y = 0.35
	EfeitosTiro.estouro(get_parent(), global_position + Vector3(0, 1.0, 0), 1.5 + tam.x * 0.5)
	Som.toque3d(get_parent(), "golpe_chao", global_position, -2.0, 12.0, 160.0)
	caiu.emit(self)


## Desmontado pelo jogador: some sem entulho.
func desmontar() -> void:
	caido = true
	queue_free()


## Com o estrago o corpo escurece e treme um pouco.
func _estrago() -> void:
	var f := clampf(vida / vida_max, 0.0, 1.0)
	var escuro := 1.0 - 0.55 * smoothstep(0.8, 0.1, f)
	for k in _mats.size():
		_mats[k].albedo_color = _cores[k] * escuro
	_visual.rotation.z = (1.0 - f) * 0.04 * sin(float(cel.x * 7 + cel.y * 3))


# ---------------------------------------------------------------- torre e extrator

func _atirar(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0 or fator <= 0.0:
		return
	var sim: Object = base.sim
	var boca := _boca.global_position
	var alvo: Vector3 = sim.mais_perto(boca, Num.TORRE_ALCANCE)
	if not alvo.is_finite():
		_espera = 0.2
		return
	var plano := Vector2(alvo.x - global_position.x, alvo.z - global_position.z)
	_cabeca.rotation.y = atan2(plano.x, plano.y)
	var dir := (alvo - boca).normalized()
	var r: Dictionary = sim.segmento(boca, alvo + dir * 1.5, 0.2, Num.TORRE_DANO)
	var fim: Vector3 = r.get("ponto", alvo)
	EfeitosTiro.risco(get_parent(), boca, fim, COR_TORRE, 0.6)
	if r.has("ponto") and tiros % 2 == 0:
		EfeitosTiro.impacto_laser(get_parent(), fim, COR_TORRE, 0.5)
	tiros += 1
	_som += 1
	if _som >= 2:
		_som = 0
		Som.toque3d(self, "torre_tiro", boca, -10.0, 8.0, 90.0)
	_espera = 1.0 / (Num.TORRE_CADENCIA * fator)


func _extrair(delta: float) -> void:
	var estoque := int(jazida.get("estoque", 0))
	var cheio := deposito >= Num.EXTRATOR_DEPOSITO
	if estoque > 0 and not cheio and fator > 0.0:
		var antes := floori(deposito)
		deposito = minf(Num.EXTRATOR_DEPOSITO, deposito + Num.EXTRATOR_RITMO * fator * delta)
		jazida["estoque"] = maxi(0, estoque - (floori(deposito) - antes))
		_broca.rotation.y += delta * 6.0 * fator
	_minerio.scale = Vector3.ONE * lerpf(0.2, 1.0, deposito / Num.EXTRATOR_DEPOSITO)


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


## Um material do corpo: escurece com o estrago.
func _mat_corpo(cor: Color, metal := 0.3, aspero := 0.6) -> StandardMaterial3D:
	var m := _mat(cor, metal, aspero)
	_mats.append(m)
	_cores.append(cor)
	return m


func _peca(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	(pai if pai else _visual).add_child(mi)
	return mi


func _caixa(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


func _cilindro(r_cima: float, r_baixo: float, h: float, lados := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_cima
	c.bottom_radius = r_baixo
	c.height = h
	c.radial_segments = lados
	return c


func _colisao(forma: Shape3D, pos: Vector3, corpo: StaticBody3D = null) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = pos
	(corpo if corpo else _corpo).add_child(cs)


func _caixa_colisao(t: Vector3, pos: Vector3, corpo: StaticBody3D = null) -> void:
	var b := BoxShape3D.new()
	b.size = t
	_colisao(b, pos, corpo)


## Põe (ou tira, com null) um material por cima de todas as malhas.
func _sobre(no: Node, mat: Material) -> void:
	for f in no.get_children():
		if f is MeshInstance3D:
			(f as MeshInstance3D).material_overlay = mat
		_sobre(f, mat)


## O módulo de pouso: 8 m de lado, com pernas, o corpo branco com uma faixa laranja, a antena e a porta para o
## sul (+Z), de onde saem o robô e os coletores.
func _modulo() -> void:
	var branco := _mat_corpo(Color(0.78, 0.79, 0.8), 0.55, 0.35)
	var escuro := _mat_corpo(Color(0.2, 0.21, 0.23), 0.6, 0.45)
	var laranja := _mat(Color(0.95, 0.45, 0.12), 0.2, 0.5, Color(0.9, 0.35, 0.05))
	_peca(_cilindro(3.7, 3.9, 0.6), escuro, Vector3(0, 0.3, 0))
	_peca(_cilindro(2.9, 3.5, 4.4), branco, Vector3(0, 2.8, 0))
	_peca(_cilindro(3.52, 3.52, 0.28, 24), laranja, Vector3(0, 1.4, 0))
	_peca(_cilindro(0.9, 2.9, 1.6), branco, Vector3(0, 5.8, 0))
	_peca(_cilindro(0.05, 0.05, 3.2, 6), escuro, Vector3(0.5, 8.0, 0))
	var prato := SphereMesh.new()
	prato.radius = 0.5
	prato.height = 0.35
	_peca(prato, branco, Vector3(-0.6, 7.0, 0.3), null, Vector3(0.6, 0, 0.3))
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var dir := Vector3(sin(a), 0, cos(a))
		_peca(_caixa(Vector3(0.35, 3.2, 0.35)), escuro, dir * 3.4 + Vector3(0, 1.3, 0), null, Vector3(0, a, 0) + Vector3(-0.35, 0, 0).rotated(Vector3.UP, a))
		_peca(_cilindro(0.5, 0.6, 0.2), escuro, dir * 3.8 + Vector3(0, 0.1, 0))
	# a porta e a rampa, para o sul
	_peca(_caixa(Vector3(1.8, 2.4, 0.3)), _mat(Color(0.1, 0.1, 0.12), 0.5, 0.4, Color(0.9, 0.5, 0.15) * 0.25), Vector3(0, 1.9, 3.45))
	_peca(_caixa(Vector3(1.8, 0.15, 2.4)), escuro, Vector3(0, 0.45, 4.3), null, Vector3(0.35, 0, 0))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.72, 0.4)
	luz.light_energy = 1.4
	luz.omni_range = 14.0
	luz.position = Vector3(0, 3.6, 4.2)
	_visual.add_child(luz)
	_farol = OmniLight3D.new()
	_farol.light_color = Color(1.0, 0.2, 0.1)
	_farol.omni_range = 10.0
	_farol.position = Vector3(0.5, 9.7, 0)
	_visual.add_child(_farol)
	var cf := CylinderShape3D.new()
	cf.radius = 3.6
	cf.height = 6.6
	_colisao(cf, Vector3(0, 3.3, 0))


## Uma célula de muro: um bloco de 2 × 3 × 2 m com tampa. Lado a lado, viram um muro contínuo.
func _muro() -> void:
	var tom := 0.04 * sin(float(cel.x * 13 + cel.y * 7))
	_peca(_caixa(Vector3(2.0, 2.8, 2.0)), _mat_corpo(Color(0.33 + tom, 0.32 + tom, 0.31 + tom), 0.1, 0.85), Vector3(0, 1.4, 0))
	_peca(_caixa(Vector3(2.04, 0.22, 2.04)), _mat_corpo(Color(0.5, 0.49, 0.46), 0.3, 0.6), Vector3(0, 2.9, 0))
	_caixa_colisao(Vector3(2.0, 3.0, 2.0), Vector3(0, 1.5, 0))


## O portão: dois pilares e uma folha que desce no chão para abrir. 6 m de largura.
func _portao() -> void:
	var largo := tam.x > tam.y
	var comp := float(maxi(tam.x, tam.y)) * Num.CELULA
	var ao_longo := Vector3(1, 0, 0) if largo else Vector3(0, 0, 1)
	var pilar := _mat_corpo(Color(0.3, 0.31, 0.33), 0.4, 0.6)
	var t_pilar := Vector3(0.8, 3.6, 2.0) if largo else Vector3(2.0, 3.6, 0.8)
	for s in [-1.0, 1.0]:
		var p: Vector3 = ao_longo * (comp * 0.5 - 0.4) * s + Vector3(0, 1.8, 0)
		_peca(_caixa(t_pilar), pilar, p)
		_peca(_caixa(t_pilar * Vector3(1.1, 0.06, 1.1)), _mat(Color(0.95, 0.45, 0.12), 0.2, 0.5, Color(0.9, 0.35, 0.05)), p + Vector3(0, 1.85, 0))
		_caixa_colisao(t_pilar, p)
	_porta = Node3D.new()
	_visual.add_child(_porta)
	var t_folha := Vector3(comp - 1.6, 2.8, 0.4) if largo else Vector3(0.4, 2.8, comp - 1.6)
	_peca(_caixa(t_folha), _mat_corpo(Color(0.45, 0.42, 0.36), 0.5, 0.5), Vector3(0, 1.4, 0), _porta)
	var faixa := t_folha * Vector3(1.0, 0.1, 1.05) if largo else t_folha * Vector3(1.05, 0.1, 1.0)
	_peca(_caixa(faixa), _mat(Color(0.95, 0.45, 0.12), 0.2, 0.5, Color(0.9, 0.35, 0.05) * 0.5), Vector3(0, 2.2, 0), _porta)
	_porta_corpo = StaticBody3D.new()
	_porta_corpo.collision_layer = 0
	_porta_corpo.collision_mask = 0
	add_child(_porta_corpo)
	_caixa_colisao(t_folha, Vector3(0, 1.4, 0), _porta_corpo)


## A torre leve: um pé de 3,2 m e a cabeça que gira com o cano, acima do muro.
func _torre() -> void:
	var pe := _mat_corpo(Color(0.36, 0.37, 0.4), 0.5, 0.5)
	_peca(_cilindro(0.55, 0.85, 3.2, 10), pe, Vector3(0, 1.6, 0))
	_cabeca = Node3D.new()
	_cabeca.position = Vector3(0, 3.5, 0)
	_visual.add_child(_cabeca)
	_peca(_caixa(Vector3(0.9, 0.6, 1.1)), _mat_corpo(Color(0.62, 0.6, 0.56), 0.5, 0.4), Vector3.ZERO, _cabeca)
	_peca(_cilindro(0.07, 0.07, 1.3, 8), _mat(Color(0.15, 0.15, 0.16), 0.7, 0.3), Vector3(0, 0.05, 0.9), _cabeca, Vector3(PI * 0.5, 0, 0))
	_peca(_caixa(Vector3(0.25, 0.1, 0.1)), _mat(Color(1, 0.5, 0.2), 0, 0.5, Color(1.0, 0.45, 0.1)), Vector3(0, 0.33, 0.3), _cabeca)
	_boca = Node3D.new()
	_boca.position = Vector3(0, 0.05, 1.6)
	_cabeca.add_child(_boca)
	var cf := CylinderShape3D.new()
	cf.radius = 0.8
	cf.height = 3.8
	_colisao(cf, Vector3(0, 1.9, 0))


## O extrator: plataforma, armação, a broca girando e a caçamba com o minério que brilha conforme enche.
func _extrator() -> void:
	var estrut := _mat_corpo(Color(0.55, 0.5, 0.4), 0.5, 0.55)
	var escuro := _mat_corpo(Color(0.18, 0.18, 0.2), 0.6, 0.5)
	_peca(_caixa(Vector3(3.6, 0.5, 3.6)), escuro, Vector3(0, 0.25, 0))
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_peca(_caixa(Vector3(0.22, 4.4, 0.22)), estrut, Vector3(s.x * 1.4, 2.4, s.y * 1.4))
	_peca(_caixa(Vector3(3.2, 0.3, 3.2)), estrut, Vector3(0, 4.6, 0))
	_broca = Node3D.new()
	_broca.position = Vector3(0, 2.4, 0)
	_visual.add_child(_broca)
	_peca(_cilindro(0.08, 0.45, 3.4, 8), _mat(Color(0.3, 0.3, 0.32), 0.8, 0.3), Vector3.ZERO, _broca)
	_peca(_caixa(Vector3(1.2, 1.0, 1.2)), escuro, Vector3(1.0, 1.0, 1.0))
	_minerio = _peca(_caixa(Vector3(1.0, 0.5, 1.0)), _mat(Color(0.5, 0.7, 0.85), 0.9, 0.2, Color(0.3, 0.6, 0.9) * 0.6), Vector3(1.0, 1.55, 1.0))
	_caixa_colisao(Vector3(3.6, 1.4, 3.6), Vector3(0, 0.7, 0))


# ---------------------------------------------------------------- os prédios da Etapa 2

## O painel solar: duas placas azul-escuras inclinadas para o sol, numa armação baixa (4 × 4 m).
func _painel() -> void:
	var armacao := _mat_corpo(Color(0.5, 0.52, 0.55), 0.6, 0.45)
	var placa := _mat_corpo(Color(0.07, 0.11, 0.22), 0.7, 0.2)
	for s in [-1.0, 1.0]:
		var z: float = s * 0.95
		_peca(_caixa(Vector3(3.6, 0.08, 1.7)), placa, Vector3(0, 1.15, z), null, Vector3(-0.42, 0, 0))
		_peca(_caixa(Vector3(3.7, 0.05, 0.06)), armacao, Vector3(0, 1.5, z - 0.72), null, Vector3(-0.42, 0, 0))
		for x in [-1.6, 1.6]:
			_peca(_caixa(Vector3(0.1, 1.2, 0.1)), armacao, Vector3(x, 0.6, z))
	var mat_linha := _mat(Color(0.3, 0.45, 0.7), 0.5, 0.3)
	for x in [-0.9, 0.0, 0.9]:
		for s in [-1.0, 1.0]:
			_peca(_caixa(Vector3(0.03, 0.09, 1.65)), mat_linha, Vector3(x, 1.16, s * 0.95), null, Vector3(-0.42, 0, 0))
	_caixa_colisao(Vector3(3.6, 1.6, 3.6), Vector3(0, 0.8, 0))


## O poste: um mastro de 4,5 m com a travessa, os isoladores e a lâmpada no alto (azul na rede, vermelha fora).
func _poste() -> void:
	var ferro := _mat_corpo(Color(0.32, 0.33, 0.35), 0.6, 0.5)
	_peca(_cilindro(0.09, 0.14, 4.5, 8), ferro, Vector3(0, 2.25, 0))
	_peca(_caixa(Vector3(1.4, 0.1, 0.1)), ferro, Vector3(0, 4.1, 0))
	var isol := _mat(Color(0.85, 0.8, 0.7), 0.0, 0.4)
	for x in [-0.6, 0.6]:
		_peca(_cilindro(0.06, 0.08, 0.25, 8), isol, Vector3(x, 4.28, 0))
	_lampada = _mat(Color(0.4, 0.9, 1.0), 0.0, 0.3, Color(0.4, 0.9, 1.0))
	var bola := SphereMesh.new()
	bola.radius = 0.16
	bola.height = 0.32
	_peca(bola, _lampada, Vector3(0, 4.65, 0))
	_peca(_cilindro(0.35, 0.45, 0.25, 10), ferro, Vector3(0, 0.12, 0))
	var cf := CylinderShape3D.new()
	cf.radius = 0.35
	cf.height = 4.6
	_colisao(cf, Vector3(0, 2.3, 0))


## O gerador geotérmico: um tambor baixo sobre a fissura, a faixa acesa e a chaminé soltando vapor.
func _geotermico() -> void:
	var corpo := _mat_corpo(Color(0.42, 0.4, 0.37), 0.5, 0.55)
	var escuro := _mat_corpo(Color(0.16, 0.16, 0.17), 0.6, 0.5)
	_peca(_cilindro(1.75, 1.85, 0.5, 20), escuro, Vector3(0, 0.25, 0))
	_peca(_cilindro(1.45, 1.6, 2.2, 20), corpo, Vector3(0, 1.6, 0))
	_peca(_cilindro(1.62, 1.62, 0.22, 24), _mat(Color(1.0, 0.45, 0.12), 0.2, 0.5, Color(1.0, 0.4, 0.1)), Vector3(0, 1.2, 0))
	_peca(_cilindro(1.0, 1.45, 0.5, 20), corpo, Vector3(0, 2.95, 0))
	_peca(_cilindro(0.35, 0.42, 2.0, 12), escuro, Vector3(0.6, 3.9, 0.3))
	for k in 6:
		var a := k * TAU / 6.0
		_peca(_caixa(Vector3(0.2, 2.0, 0.2)), escuro, Vector3(cos(a) * 1.55, 1.4, sin(a) * 1.55))
	var vp := Base.vapor(30, Vector3(0.2, 0.1, 0.2), 0.18)
	vp.position = Vector3(0.6, 4.9, 0.3)
	vp.initial_velocity_min = 3.0
	vp.initial_velocity_max = 4.5
	_visual.add_child(vp)
	var cf := CylinderShape3D.new()
	cf.radius = 1.7
	cf.height = 3.3
	_colisao(cf, Vector3(0, 1.65, 0))


## O digestor: um tanque redondo com cúpula, a faixa de vidro verde que acende com o tanque cheio e os canos.
func _digestor() -> void:
	var corpo := _mat_corpo(Color(0.5, 0.48, 0.42), 0.4, 0.6)
	var escuro := _mat_corpo(Color(0.18, 0.19, 0.17), 0.6, 0.5)
	_peca(_cilindro(1.7, 1.8, 0.4, 20), escuro, Vector3(0, 0.2, 0))
	_peca(_cilindro(1.5, 1.55, 2.4, 20), corpo, Vector3(0, 1.6, 0))
	var cupula := SphereMesh.new()
	cupula.radius = 1.5
	cupula.height = 1.6
	cupula.is_hemisphere = true
	_peca(cupula, corpo, Vector3(0, 2.8, 0))
	_janela = _mat(Color(0.2, 0.45, 0.1), 0.0, 0.2, Color(0.45, 0.95, 0.2))
	_peca(_cilindro(1.57, 1.57, 0.35, 24), _janela, Vector3(0, 1.9, 0))
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		_peca(_cilindro(0.16, 0.16, 2.6, 8), escuro, Vector3(cos(a) * 1.75, 1.4, sin(a) * 1.75))
	_peca(_cilindro(0.22, 0.22, 1.0, 10), escuro, Vector3(0, 3.6, 0))
	var cf := CylinderShape3D.new()
	cf.radius = 1.7
	cf.height = 3.6
	_colisao(cf, Vector3(0, 1.8, 0))


## A antena: o mastro de treliça, o prato que gira devagar, a luz no alto e o feixe quando transmite.
func _antena() -> void:
	var ferro := _mat_corpo(Color(0.62, 0.63, 0.65), 0.6, 0.4)
	var escuro := _mat_corpo(Color(0.2, 0.2, 0.22), 0.6, 0.5)
	_peca(_caixa(Vector3(3.4, 0.4, 3.4)), escuro, Vector3(0, 0.2, 0))
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var de := Vector3(s.x * 1.1, 0.4, s.y * 1.1)
		var ate := Vector3(s.x * 0.25, 7.2, s.y * 0.25)
		var meio_ := (de + ate) * 0.5
		var mi := _peca(_caixa(Vector3(0.12, de.distance_to(ate), 0.12)), ferro, meio_)
		mi.look_at_from_position(meio_, ate, Vector3.FORWARD)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	for h in [2.0, 3.8, 5.6]:
		var w := lerpf(2.2, 0.6, (h - 0.4) / 6.8)
		_peca(_caixa(Vector3(w, 0.08, 0.08)), ferro, Vector3(0, h, w * 0.5))
		_peca(_caixa(Vector3(w, 0.08, 0.08)), ferro, Vector3(0, h, -w * 0.5))
		_peca(_caixa(Vector3(0.08, 0.08, w)), ferro, Vector3(w * 0.5, h, 0))
		_peca(_caixa(Vector3(0.08, 0.08, w)), ferro, Vector3(-w * 0.5, h, 0))
	_prato = Node3D.new()
	_prato.position = Vector3(0, 7.4, 0)
	_visual.add_child(_prato)
	var prato := SphereMesh.new()
	prato.radius = 1.3
	prato.height = 0.7
	prato.is_hemisphere = true
	var pm := _peca(prato, ferro, Vector3(0, 0.3, 0.2), _prato, Vector3(-2.3, 0, 0))
	pm.scale = Vector3(1, 0.5, 1)
	_peca(_cilindro(0.03, 0.03, 1.2, 6), escuro, Vector3(0, 0.9, -0.3), _prato, Vector3(0.7, 0, 0))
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
	_caixa_colisao(Vector3(2.4, 7.0, 2.4), Vector3(0, 3.5, 0))


## O cilindro de montagem: o tubo deitado, enferrujado por fora, com a boca para +X; por dentro, a sala do
## Fagulha (`InteriorCilindro`), onde o robô é preso no berço e os braços do teto trocam as peças.
const CILINDRO_ALTO := 2.5  # o meio do tubo, acima do chão (mais, se o chão embaixo sobe)

func _cilindro_montagem() -> void:
	var ferrugem := _mat_corpo(Color(0.46, 0.27, 0.16), 0.35, 0.85)
	var escuro := _mat_corpo(Color(0.16, 0.15, 0.15), 0.6, 0.5)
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
	for x in [-2.2, 2.2]:
		_peca(_caixa(Vector3(0.5, pe, 4.2)), escuro, Vector3(x, pe * 0.5, 0), eixo)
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


## A Forja: o bloco escuro, a boca acesa na frente, a chaminé soltando faíscas e fumaça.
func _forja() -> void:
	var corpo := _mat_corpo(Color(0.24, 0.22, 0.21), 0.5, 0.6)
	var ferro := _mat_corpo(Color(0.45, 0.44, 0.42), 0.7, 0.4)
	_peca(_caixa(Vector3(3.6, 2.4, 3.4)), corpo, Vector3(0, 1.2, 0))
	_peca(_caixa(Vector3(3.8, 0.25, 3.6)), ferro, Vector3(0, 2.5, 0))
	_boca_forja = _mat(Color(0.3, 0.1, 0.02), 0.0, 0.5, Color(1.0, 0.45, 0.1))
	_peca(_caixa(Vector3(1.6, 1.0, 0.1)), _boca_forja, Vector3(0, 1.0, 1.72))
	_peca(_cilindro(0.4, 0.5, 2.6, 12), corpo, Vector3(-1.0, 3.6, -0.9))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.5, 0.18)
	luz.light_energy = 1.2
	luz.omni_range = 7.0
	luz.position = Vector3(0, 1.0, 2.6)
	_visual.add_child(luz)
	var fumo := Base.vapor(18, Vector3(0.2, 0.1, 0.2), 0.22, Color(0.25, 0.23, 0.22))
	fumo.position = Vector3(-1.0, 5.0, -0.9)
	_visual.add_child(fumo)
	_caixa_colisao(Vector3(3.6, 2.6, 3.4), Vector3(0, 1.3, 0))
