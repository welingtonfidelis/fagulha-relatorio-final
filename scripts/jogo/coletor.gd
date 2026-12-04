class_name Coletor
extends Node3D
## O coletor (doc §9.1): um robozinho de carga que anda sozinho entre o módulo e os extratores. Sai pela porta
## do módulo, vai pelo caminho da grade (passa pelos portões, não pelo muro), carrega e volta com o metal.
## Na sirene, larga o trabalho e volta. Fora do muro ele é presa do enxame (`EnxameNo.presas`): os insetos
## vêm nele e mordem, e ele não corre mais que um corredor. A aposta do Outpost 7 (a rolagem de pânico) virou
## perseguição de verdade aqui.
## Na Etapa 2, com um digestor pronto e lugar no tanque, o coletor também sai para os montes de carcaça que a
## horda deixou (`Base.campos`), junta as de perto e traz a biomassa para o digestor (doc §9.1 e §10).

signal morreu(c: Coletor)
signal entregou(metal: int)
signal entregou_bio(quanto: int)

enum Estado { EM_CASA, INDO, CARREGANDO, VOLTANDO, MORTO }

var estado := Estado.EM_CASA
var base: Base
var numero := 1
var vida := Num.COLETOR_VIDA
var carga := 0
var carga_bio := 0
var entregas := 0  # testes
var viagens_bio := 0  # testes
var campo := Vector3.INF  # o monte de carcaça para onde está indo (INF: vai a um extrator)
var raio_presa := 0.4
var presa_ativa := false  # fora do módulo e vivo: o enxame o vê
var perigo := 0.0  # segundos desde a última mordida contados para trás: a bússola mostra quem está apanhando
var alvo: Predio  # o extrator
var _caminho: PackedVector3Array = []
var _passo := 0
var _espera := 0.0
var _morto_t := 0.0
var _visual: Node3D
var _corpo: Node3D  # o que balança em cima das rodas
var _luz: OmniLight3D
var _rodas: Array[Node3D] = []
var _mordido := 0.0
var _carga_metal: Node3D
var _carga_bio: Node3D
var _braco: Node3D
var _antebraco: Node3D
var _mastro: StandardMaterial3D
var _poeira: CPUParticles3D
var _t := 0.0
var _andando := false
var _incl := Vector2.ZERO  # o chão embaixo: inclinação para a frente e para o lado
var _corpo_fisico: AnimatableBody3D  # o robô bate nele (doc §36); ligado só quando o coletor está à vista

const CAMADA := 8  # a camada 4 da física, "coletores": o robô colide com ela, os tiros não


func _ready() -> void:
	_desenhar()
	_corpo_fisico = AnimatableBody3D.new()
	_corpo_fisico.collision_layer = 0
	_corpo_fisico.collision_mask = 0
	var cs := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1.05, 0.85, 1.25)
	cs.shape = caixa
	cs.position.y = 0.48
	_corpo_fisico.add_child(cs)
	add_child(_corpo_fisico)
	visible = false
	_espera = 1.0 + numero * 1.3  # não saem todos juntos


func nome() -> String:
	return "C-%d" % numero


func fora() -> bool:
	return estado == Estado.INDO or estado == Estado.CARREGANDO or estado == Estado.VOLTANDO


## Na sirene (ou na horda, sem o recolher): volta para o módulo com o que tiver.
func recolher() -> void:
	if estado == Estado.INDO or estado == Estado.CARREGANDO:
		_soltar_reserva()
		_voltar()


func levar_mordida(dano: float) -> void:
	if estado == Estado.MORTO:
		return
	vida -= dano
	_mordido = 0.3
	perigo = 4.0
	if vida <= 0.0:
		_morrer()


func _process(delta: float) -> void:
	_mordido = maxf(0.0, _mordido - delta)
	perigo = maxf(0.0, perigo - delta)
	_t += delta
	_corpo_fisico.collision_layer = CAMADA if visible else 0
	_andando = false
	match estado:
		Estado.EM_CASA:
			_espera -= delta
			if _espera <= 0.0:
				_espera = 1.5
				_sair()
		Estado.INDO:
			if not campo.is_finite() and (alvo == null or not is_instance_valid(alvo) or alvo.caido):
				_voltar()
			elif _andar(delta, Num.COLETOR_VEL):
				estado = Estado.CARREGANDO
				_espera = Num.COLETOR_CARREGA
		Estado.CARREGANDO:
			_espera -= delta
			if _espera <= 0.0:
				if campo.is_finite():
					carga_bio = int(base.sim.recolher_carcacas(campo, Num.CARCACA_JUNTA, Num.CARCACA_CARGA))
					campo = Vector3.INF
				elif alvo and is_instance_valid(alvo):
					var leva := mini(Num.COLETOR_CARGA, floori(alvo.deposito))
					alvo.deposito -= leva
					carga = leva
				_soltar_reserva()
				_voltar()
		Estado.VOLTANDO:
			if _andar(delta, Num.COLETOR_VEL_CHEIO if (carga > 0 or carga_bio > 0) else Num.COLETOR_VEL):
				_chegar()
		Estado.MORTO:
			_morto_t += delta
			if _morto_t > 25.0:
				queue_free()
	_animar(delta)


## A carga na caçamba, o braço na doca, o balanço, a poeira e as luzes (doc §32).
func _animar(delta: float) -> void:
	if _carga_metal == null or estado == Estado.MORTO:
		return
	_carga_metal.visible = carga > 0
	_carga_metal.position.y = lerpf(0.58, 0.68, clampf(float(carga) / Num.COLETOR_CARGA, 0.0, 1.0))
	_carga_bio.visible = carga_bio > 0
	# o braço: dobrado em cima da caçamba; carregando, vai à doca e volta despejando
	var alvo_giro := PI
	var alvo_dobra := 0.9
	if estado == Estado.CARREGANDO:
		var ida := 0.5 + 0.5 * sin(_t * 2.6)
		alvo_giro = lerpf(PI, PI * 0.5, ida)
		alvo_dobra = lerpf(1.2, 0.25, ida)
	_braco.rotation.y = lerp_angle(_braco.rotation.y, alvo_giro, minf(1.0, delta * 5.0))
	_antebraco.rotation.x = lerpf(_antebraco.rotation.x, alvo_dobra, minf(1.0, delta * 5.0))
	_corpo.position.y = 0.0 + (0.012 * sin(_t * 19.0) if _andando else 0.0)
	_visual.rotation.x = lerpf(_visual.rotation.x, -atan(_incl.x), minf(1.0, delta * 8.0))
	_visual.rotation.z = lerpf(_visual.rotation.z, atan(_incl.y), minf(1.0, delta * 8.0))
	_poeira.emitting = _andando
	var mordido := _mordido > 0.0
	_luz.light_color = Color(1, 0.15, 0.1) if mordido else Color(1.0, 0.7, 0.3)
	_mastro.emission = Color(1, 0.15, 0.1) if mordido else Color(1.0, 0.6, 0.15)
	_mastro.emission_energy_multiplier = 3.0 if (mordido or fmod(_t, 1.2) < 0.25) else 0.3


## Escolhe o extrator com mais metal esperando (sem outro coletor indo) e sai, se houver caminho.
func _sair() -> void:
	if base == null or not base.pode_sair():
		return
	var melhor: Predio = null
	for p in base.extratores():
		if p.reservado != null and is_instance_valid(p.reservado) and p.reservado != self:
			continue
		var tem := p.deposito
		var acabando := int(p.jazida.get("estoque", 0)) <= 0
		if tem < Num.COLETOR_CARGA * 0.6 and not (acabando and tem >= 1.0):
			continue
		if melhor == null or tem > melhor.deposito:
			melhor = p
	if melhor == null:
		_sair_carcaca()
		return
	var de := base.porta_modulo()
	var ate := base.doca(melhor)
	var c := base.caminho(de, ate)
	if c.is_empty():
		return
	alvo = melhor
	campo = Vector3.INF
	melhor.reservado = self
	_caminho = c
	_passo = 0
	global_position = de
	visible = true
	presa_ativa = true
	estado = Estado.INDO


## Sem extrator para esvaziar: vai ao maior monte de carcaça que ninguém está buscando (com digestor pronto).
func _sair_carcaca() -> void:
	if not base.quer_carcaca():
		return
	var f := base.campo_livre(self)
	if f.is_empty():
		return
	var de := base.porta_modulo()
	var c := base.caminho(de, f["pos"])
	if c.is_empty():
		return
	alvo = null
	campo = f["pos"]
	_caminho = c
	_passo = 0
	global_position = de
	visible = true
	presa_ativa = true
	estado = Estado.INDO


func _voltar() -> void:
	var c := base.caminho(global_position, base.porta_modulo())
	if c.is_empty():
		c = PackedVector3Array([base.porta_modulo()])  # sem caminho (cercado): tenta reto
	_caminho = c
	_passo = 0
	estado = Estado.VOLTANDO


func _chegar() -> void:
	if carga > 0:
		entregas += 1
		entregou.emit(carga)
		carga = 0
	if carga_bio > 0:
		viagens_bio += 1
		entregou_bio.emit(carga_bio)
		carga_bio = 0
	campo = Vector3.INF
	estado = Estado.EM_CASA
	visible = false
	presa_ativa = false
	_espera = 2.0


func _soltar_reserva() -> void:
	if alvo and is_instance_valid(alvo) and alvo.reservado == self:
		alvo.reservado = null


## Segue o caminho; devolve true ao chegar no fim.
func _andar(delta: float, vel: float) -> bool:
	if _passo >= _caminho.size():
		return true
	var alvo_p := _caminho[_passo]
	var d := Vector2(alvo_p.x - global_position.x, alvo_p.z - global_position.z)
	var anda := vel * delta
	if d.length() <= maxf(anda, 0.3):
		global_position = Vector3(alvo_p.x, global_position.y, alvo_p.z)
		_passo += 1
	else:
		var u := d.normalized()
		global_position += Vector3(u.x, 0, u.y) * anda
		var rumo := atan2(u.x, u.y)
		rotation.y = lerp_angle(rotation.y, rumo, minf(1.0, delta * 8.0))
	global_position.y = base.altura_piso(global_position.x, global_position.z)
	_andando = true
	# o chão embaixo (ou o piso do portão): o corpo inclina com ele
	var f := global_transform.basis.z * 0.55
	var l := global_transform.basis.x * 0.45
	var p := global_position
	_incl.x = (base.altura_piso(p.x + f.x, p.z + f.z) - base.altura_piso(p.x - f.x, p.z - f.z)) / 1.1
	_incl.y = (base.altura_piso(p.x + l.x, p.z + l.z) - base.altura_piso(p.x - l.x, p.z - l.z)) / 0.9
	for r in _rodas:
		r.rotation.x += anda / 0.17
	return _passo >= _caminho.size()


func _morrer() -> void:
	_soltar_reserva()
	estado = Estado.MORTO
	presa_ativa = false
	carga = 0
	carga_bio = 0
	campo = Vector3.INF
	_visual.rotation = Vector3(0.0, 0.0, 1.9)  # de lado
	_visual.position.y = 0.3
	if _luz:
		_luz.visible = false
	EfeitosTiro.impacto(get_parent(), global_position + Vector3(0, 0.6, 0), 1.2)
	morreu.emit(self)


## O robô de extração (doc §32): 1,2 m, seis rodas em balancins, o chassi amarelo, a cabeça com as duas lentes,
## o mastro com a luz que pisca, a caçamba atrás (com o minério ou a biomassa à mostra), o braço de carga dobrado
## em cima dela e a poeira que sobe atrás das rodas. Anda para +Z.
func _desenhar() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var amarelo := Acabamento.chapa(Color(0.86, 0.6, 0.18), 0.4, 0.5, 0.5, 0.0, 0.0)
	var escuro := Acabamento.chapa(Color(0.17, 0.17, 0.18), 0.5, 0.6, 0.0, 0.0, 0.0)
	var cinza := Acabamento.chapa(Color(0.5, 0.5, 0.51), 0.6, 0.4, 0.0, 0.0, 0.0)
	var pneu := StandardMaterial3D.new()
	pneu.albedo_color = Color(0.09, 0.09, 0.1)
	pneu.roughness = 0.9
	# as rodas e os balancins
	for sx in [-1.0, 1.0]:
		_peca(Acabamento.caixa(Vector3(0.06, 0.07, 0.95), 0.015), escuro, Vector3(sx * 0.38, 0.27, 0.0))
		_peca(Acabamento.caixa(Vector3(0.06, 0.18, 0.06), 0.015), escuro, Vector3(sx * 0.38, 0.34, 0.0))
		for z in [-0.42, 0.0, 0.42]:
			var eixo := Node3D.new()
			eixo.position = Vector3(sx * 0.46, 0.17, z)
			_visual.add_child(eixo)
			_peca(Acabamento.cilindro(0.17, 0.17, 0.13, 14), pneu, Vector3.ZERO, eixo, Vector3(0, 0, PI * 0.5))
			_peca(Acabamento.cilindro(0.08, 0.08, 0.15, 8), cinza, Vector3.ZERO, eixo, Vector3(0, 0, PI * 0.5))
			for k in 3:
				_peca(Acabamento.caixa(Vector3(0.14, 0.04, 0.3), 0.01), pneu, Vector3(0, 0, 0), eixo, Vector3(k * PI / 3.0, 0, 0))
			_rodas.append(eixo)
	_corpo = Node3D.new()
	_visual.add_child(_corpo)
	_peca(Acabamento.caixa(Vector3(0.6, 0.1, 1.0), 0.02), escuro, Vector3(0, 0.33, 0), _corpo)
	_peca(Acabamento.caixa(Vector3(0.72, 0.24, 1.12), 0.05), amarelo, Vector3(0, 0.48, 0.02), _corpo)
	# a cabeça com as lentes, na frente
	_peca(Acabamento.caixa(Vector3(0.1, 0.12, 0.1), 0.02), escuro, Vector3(0, 0.65, 0.42), _corpo)
	_peca(Acabamento.caixa(Vector3(0.42, 0.2, 0.22), 0.04), escuro, Vector3(0, 0.79, 0.44), _corpo)
	var lente := Acabamento.luz(Color(0.4, 0.85, 1.0), 1.8, Color(0.05, 0.1, 0.12))
	for sx in [-1.0, 1.0]:
		_peca(Acabamento.cilindro(0.045, 0.045, 0.05, 10), lente, Vector3(sx * 0.11, 0.8, 0.56), _corpo, Vector3(PI * 0.5, 0, 0))
	# o mastro com a luz
	_peca(Acabamento.cilindro(0.018, 0.022, 0.5, 6), escuro, Vector3(-0.27, 0.85, 0.3), _corpo)
	_mastro = Acabamento.luz(Color(1.0, 0.6, 0.15), 0.3, Color(0.3, 0.15, 0.05))
	_peca(Acabamento.cilindro(0.04, 0.04, 0.07, 8), _mastro, Vector3(-0.27, 1.12, 0.3), _corpo)
	# a caçamba e a carga
	_peca(Acabamento.caixa(Vector3(0.62, 0.05, 0.56), 0.01), cinza, Vector3(0, 0.62, -0.26), _corpo)
	for k in 4:
		var a := k * PI * 0.5
		var w := 0.62 if k % 2 == 0 else 0.56
		var lado := _peca(Acabamento.caixa(Vector3(w, 0.26, 0.04), 0.01), escuro, Vector3(0, 0.75, -0.26) + Vector3(sin(a) * 0.3, 0, cos(a) * 0.27), _corpo)
		lado.rotation.y = a
	_carga_metal = Node3D.new()
	_carga_metal.position = Vector3(0, 0.6, -0.26)
	_corpo.add_child(_carga_metal)
	var rng := RandomNumberGenerator.new()
	rng.seed = numero * 17
	for k in 4:
		Acabamento.cristais(_carga_metal, Vector3(rng.randf_range(-0.16, 0.16), 0.0, rng.randf_range(-0.14, 0.14)), rng, 2, 0.17)
	_carga_bio = Node3D.new()
	_carga_bio.position = Vector3(0, 0.66, -0.26)
	_corpo.add_child(_carga_bio)
	var bio := StandardMaterial3D.new()
	bio.albedo_color = Color(0.2, 0.17, 0.1)
	bio.roughness = 0.4
	bio.emission_enabled = true
	bio.emission = Color(0.4, 0.7, 0.15) * 0.3
	for k in 5:
		var bola := SphereMesh.new()
		bola.radius = 0.11
		bola.height = 0.18
		_peca(bola, bio, Vector3(rng.randf_range(-0.18, 0.18), 0.12, rng.randf_range(-0.15, 0.15)), _carga_bio)
	# o braço de carga: gira no ombro, dobra no cotovelo
	_braco = Node3D.new()
	_braco.position = Vector3(0.2, 0.66, 0.12)
	_corpo.add_child(_braco)
	_peca(Acabamento.cilindro(0.07, 0.08, 0.1, 10), cinza, Vector3.ZERO, _braco)
	_peca(Acabamento.caixa(Vector3(0.06, 0.06, 0.42), 0.01), amarelo, Vector3(0, 0.06, 0.2), _braco)
	_antebraco = Node3D.new()
	_antebraco.position = Vector3(0, 0.06, 0.4)
	_antebraco.rotation.x = 0.9
	_braco.add_child(_antebraco)
	_peca(Acabamento.caixa(Vector3(0.05, 0.05, 0.36), 0.01), amarelo, Vector3(0, 0, 0.18), _antebraco)
	_peca(Acabamento.caixa(Vector3(0.16, 0.08, 0.1), 0.02), escuro, Vector3(0, -0.02, 0.38), _antebraco)
	_braco.rotation.y = PI
	_luz = OmniLight3D.new()
	_luz.omni_range = 4.0
	_luz.light_energy = 0.8
	_luz.position = Vector3(0, 0.95, 0.5)
	_visual.add_child(_luz)
	_poeira = Base.vapor(12, Vector3(0.35, 0.03, 0.05), 0.3, Acabamento.poeira.lightened(0.15))
	_poeira.position = Vector3(0, 0.08, -0.6)
	_poeira.initial_velocity_min = 0.4
	_poeira.initial_velocity_max = 0.9
	_poeira.lifetime = 1.4
	_poeira.emitting = false
	_visual.add_child(_poeira)


func _peca(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	(pai if pai else _visual).add_child(mi)
	return mi
