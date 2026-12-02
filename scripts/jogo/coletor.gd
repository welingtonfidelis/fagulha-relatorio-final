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
var alvo: Predio  # o extrator
var _caminho: PackedVector3Array = []
var _passo := 0
var _espera := 0.0
var _morto_t := 0.0
var _visual: Node3D
var _caixa: MeshInstance3D
var _luz: OmniLight3D
var _rodas: Array[Node3D] = []
var _mordido := 0.0
var _mat_minerio: StandardMaterial3D
var _mat_bio: StandardMaterial3D


func _ready() -> void:
	_desenhar()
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
	if vida <= 0.0:
		_morrer()


func _process(delta: float) -> void:
	_mordido = maxf(0.0, _mordido - delta)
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
	if _caixa:
		_caixa.visible = carga > 0 or carga_bio > 0
		_caixa.material_override = _mat_bio if carga_bio > 0 else _mat_minerio
	if _luz:
		_luz.light_color = Color(1, 0.15, 0.1) if _mordido > 0.0 else Color(1.0, 0.7, 0.3)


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
	global_position.y = base.altura(global_position.x, global_position.z)
	for r in _rodas:
		r.rotation.x += anda / 0.25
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


## Um carrinho de 1 m: chassi, quatro rodas, a caçamba e um farol.
func _desenhar() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var corpo := StandardMaterial3D.new()
	corpo.albedo_color = Color(0.85, 0.62, 0.2)
	corpo.metallic = 0.4
	corpo.roughness = 0.5
	var escuro := StandardMaterial3D.new()
	escuro.albedo_color = Color(0.12, 0.12, 0.13)
	escuro.roughness = 0.8
	var chassi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.7, 0.35, 1.0)
	chassi.mesh = b
	chassi.material_override = corpo
	chassi.position.y = 0.42
	_visual.add_child(chassi)
	var cab := MeshInstance3D.new()
	var bc := BoxMesh.new()
	bc.size = Vector3(0.5, 0.3, 0.35)
	cab.mesh = bc
	cab.material_override = corpo
	cab.position = Vector3(0, 0.72, 0.3)
	_visual.add_child(cab)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var r := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.2
		cm.bottom_radius = 0.2
		cm.height = 0.14
		cm.radial_segments = 10
		r.mesh = cm
		r.material_override = escuro
		var eixo := Node3D.new()
		eixo.position = Vector3(s.x * 0.4, 0.2, s.y * 0.33)
		r.rotation.z = PI * 0.5
		eixo.add_child(r)
		_visual.add_child(eixo)
		_rodas.append(eixo)
	_caixa = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.25, 0.45)
	_caixa.mesh = bm
	var minerio := StandardMaterial3D.new()
	minerio.albedo_color = Color(0.5, 0.7, 0.85)
	minerio.metallic = 0.9
	minerio.roughness = 0.2
	minerio.emission_enabled = true
	minerio.emission = Color(0.3, 0.6, 0.9) * 0.4
	_caixa.material_override = minerio
	_mat_minerio = minerio
	_mat_bio = StandardMaterial3D.new()
	_mat_bio.albedo_color = Color(0.2, 0.17, 0.1)
	_mat_bio.roughness = 0.4
	_mat_bio.emission_enabled = true
	_mat_bio.emission = Color(0.4, 0.7, 0.15) * 0.25
	_caixa.position = Vector3(0, 0.72, -0.2)
	_visual.add_child(_caixa)
	_luz = OmniLight3D.new()
	_luz.omni_range = 4.0
	_luz.light_energy = 0.8
	_luz.position = Vector3(0, 0.95, 0.4)
	_visual.add_child(_luz)
