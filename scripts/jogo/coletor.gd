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

## SAINDO: a porta da garagem sobe e ele sai até a soleira. DESCARREGANDO: espera a tremonha, vira de costas, dá
## ré, vira a caçamba e despeja. ENTRANDO: espera a garagem, vira para ela e entra (doc §39).
enum Estado { EM_CASA, SAINDO, INDO, CARREGANDO, VOLTANDO, DESCARREGANDO, ENTRANDO, MORTO }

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
## O depósito (doc §72): `casa`, onde ele fica guardado (o módulo ou um posto avançado), e `destino`, para onde está
## voltando (a tremonha, com carga, ou a garagem, vazio). Null é o módulo.
var casa: Predio
var destino: Predio
var _caminho: PackedVector3Array = []
var _passo := 0
var _re := false  # andando de ré (encostando na tremonha, voltando para a garagem)
var _fase := 0  # o passo dentro de DESCARREGANDO e ENTRANDO
var _fase_t := 0.0
var _espera := 0.0
var _morto_t := 0.0
var _visual: Node3D
var _corpo: Node3D  # o que balança em cima das rodas
var _luz: OmniLight3D
var _rodas: Array[Node3D] = []
var _mordido := 0.0
var _carga_metal: Node3D
var _carga_bio: Node3D
var _cacamba: Node3D  # gira na dobradiça de trás para despejar
var _tampa: Node3D  # a parede de trás da caçamba, pendurada em cima: abre sozinha quando a caçamba vira
var _jorro: CPUParticles3D  # o minério (ou a biomassa) caindo na tremonha
var _jorro_mat: StandardMaterial3D
var _tombo := 0.0  # 0 a caçamba deitada, 1 virada
var _braco: Node3D
var _antebraco: Node3D
var _mastro: StandardMaterial3D
var _poeira: CPUParticles3D
var _t := 0.0
var _andando := false
var _incl := Vector2.ZERO  # o chão embaixo: inclinação para a frente e para o lado
var _corpo_fisico: AnimatableBody3D  # o robô bate nele (doc §36); ligado só quando o coletor está à vista

const CAMADA := 8  # a camada 4 da física, "coletores": o robô colide com ela, os tiros não
const VEL_RE := 2.0  # de ré, encostando
const GIRO := 3.2  # rad/s, virando no lugar
const TOMBO := 0.95  # rad: o quanto a caçamba vira


func _ready() -> void:
	_desenhar()
	_corpo_fisico = AnimatableBody3D.new()
	# sem o sync: com ele, o corpo só segue mudanças dele mesmo, não as do coletor (o pai), e ficava parado onde o
	# coletor nasceu (no meio do módulo); o robô atravessava os coletores
	_corpo_fisico.sync_to_physics = false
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


## A casa dele, se ainda está de pé; senão, o módulo.
func _casa() -> Predio:
	if is_instance_valid(casa) and not casa.caido and casa.pronto:
		return casa
	return base.modulo


func _destino() -> Predio:
	if is_instance_valid(destino) and not destino.caido and destino.pronto:
		return destino
	return base.modulo


## Fora da garagem (ou saindo por ela).
func fora() -> bool:
	return estado != Estado.EM_CASA and estado != Estado.MORTO


## Com a caçamba virada em cima da tremonha (a luz dela acende).
func despejando() -> bool:
	return estado == Estado.DESCARREGANDO and _fase == 3


## Na sirene (ou na horda, sem o recolher): volta para o módulo com o que tiver.
func recolher() -> void:
	match estado:
		Estado.INDO, Estado.CARREGANDO:
			_soltar_reserva()
			_voltar()
		Estado.SAINDO:
			_soltar_reserva()
			campo = Vector3.INF
			if not visible:
				_guardar()  # ainda atrás da porta: nem sai
			else:
				estado = Estado.ENTRANDO  # na porta: dá ré e entra de novo
				destino = _casa()
				_fase = 2
				_caminho = PackedVector3Array([base.garagem_dentro(destino)])
				_passo = 0
				_re = true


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
	if (estado == Estado.VOLTANDO or estado == Estado.DESCARREGANDO or estado == Estado.ENTRANDO) and _destino_caiu():
		# o posto para onde ia caiu (doc §72): refaz a volta para o depósito mais perto
		_soltar_garagem()
		_soltar_tremonha()
		_voltar()
	match estado:
		Estado.EM_CASA:
			if _casa_caiu():
				_fugir_da_casa()
			else:
				_espera -= delta
				if _espera <= 0.0:
					_espera = 1.5
					_sair()
		Estado.SAINDO:
			if not visible:
				if _casa().garagem >= 0.95:  # a porta subiu: aparece lá dentro e vem
					visible = true
					presa_ativa = true
			else:
				_andar(delta, Num.COLETOR_VEL)
				if _passo >= 1:  # passou a soleira: a porta pode descer
					_soltar_garagem()
					estado = Estado.INDO
		Estado.INDO:
			if not campo.is_finite() and (alvo == null or not is_instance_valid(alvo) or alvo.caido or alvo.reservado != self):
				_voltar()  # o extrator caiu, ou um coletor mais perto tomou a vez
			elif _andar(delta, Num.COLETOR_VEL):
				estado = Estado.CARREGANDO
				_espera = Num.COLETOR_CARREGA
		Estado.CARREGANDO:
			_espera -= delta
			if _espera <= 0.0:
				if campo.is_finite():
					carga_bio = RegraPlaneta.carga_bio(int(base.sim.recolher_carcacas(campo, Num.CARCACA_JUNTA, Num.CARCACA_CARGA)))
					campo = Vector3.INF
				elif alvo and is_instance_valid(alvo):
					var leva := mini(Num.COLETOR_CARGA, floori(alvo.deposito))
					alvo.deposito -= leva
					carga = leva
				_soltar_reserva()
				_voltar()
		Estado.VOLTANDO:
			if _andar(delta, Num.COLETOR_VEL_CHEIO if _carregado() else Num.COLETOR_VEL):
				estado = Estado.DESCARREGANDO if _carregado() else Estado.ENTRANDO
				_fase = 0
				_fase_t = 0.0
		Estado.DESCARREGANDO:
			_descarregar(delta)
		Estado.ENTRANDO:
			_entrar(delta)
		Estado.MORTO:
			_morto_t += delta
			if _morto_t > 25.0:
				queue_free()
	_animar(delta)


func _carregado() -> bool:
	return carga > 0 or carga_bio > 0


## Na tremonha (doc §39): espera a vez na célula da frente, vira de costas para o módulo, dá ré até encostar,
## vira a caçamba (o minério cai na tremonha e entra na conta no meio do jorro), desvira e vai embora: direto a
## outro extrator, se há trabalho e pode sair, ou para a garagem.
func _descarregar(delta: float) -> void:
	var dep := _destino()
	match _fase:
		0:
			if base.livre_tremonha(self, dep):
				dep.tremonha_de = self
				_fase = 1
		1:
			if _virar(PI * 0.5, delta):
				_caminho = PackedVector3Array([base.tremonha_doca(dep)])
				_passo = 0
				_re = true
				_fase = 2
		2:
			if _andar(delta, VEL_RE):
				_re = false
				_fase = 3
				_fase_t = 0.0
				_jorro_mat.albedo_color = Color(0.22, 0.2, 0.12) if carga_bio > 0 else Color(0.55, 0.62, 0.68)
				_jorro_mat.emission = Color(0.4, 0.7, 0.15) * 0.25 if carga_bio > 0 else Color(0.3, 0.75, 1.0) * 0.5
		3:
			_fase_t += delta
			if _fase_t >= 0.85 and _carregado():
				_entregar()
			if _fase_t >= 1.7:
				_fase = 4
				_fase_t = 0.0
		4:
			_fase_t += delta
			if _fase_t >= 0.5:
				_soltar_tremonha()
				_depois_da_entrega()


## Na garagem (doc §39): espera a porta livre na célula de espera, vira para ela, vai até a soleira (a porta sobe
## enquanto isso), entra e some lá dentro; a porta desce atrás.
func _entrar(delta: float) -> void:
	var dep := _destino()
	match _fase:
		0:
			if base.livre_garagem(self, dep):
				dep.garagem_de = self
				_fase = 1
		1:
			if _virar(PI * 0.5, delta):
				_caminho = PackedVector3Array([base.garagem_porta(dep), base.garagem_dentro(dep)])
				_passo = 0
				_fase = 2
		2:
			if _passo >= 1 and not _re and dep.garagem < 0.95:
				return  # na soleira, com a porta ainda subindo
			if _andar(delta, VEL_RE if _re else Num.COLETOR_VEL * 0.7):
				_guardar()


## Some dentro da garagem (o que ainda tiver na caçamba entra também).
func _guardar() -> void:
	if _carregado():
		_entregar()
	_soltar_garagem()
	if estado == Estado.ENTRANDO:
		casa = _destino()
	campo = Vector3.INF
	estado = Estado.EM_CASA
	visible = false
	presa_ativa = false
	_re = false
	_espera = 0.8


func _entregar() -> void:
	if carga > 0:
		entregas += 1
		entregou.emit(carga)
		carga = 0
	if carga_bio > 0:
		viagens_bio += 1
		entregou_bio.emit(carga_bio)
		carga_bio = 0


## Da tremonha, sai reto para a célula da frente e de lá vai: a outro extrator (ou monte), se há trabalho e pode
## sair, ou à garagem.
func _depois_da_entrega() -> void:
	var dep := _destino()
	var de := base.tremonha_espera(dep)
	if base.pode_sair():
		var c := _escolher(de)
		if not c.is_empty():
			_caminho = c
			_passo = 0
			estado = Estado.INDO
			return
	# sem trabalho: se guarda na garagem do mesmo depósito
	var g := base.caminho(de, base.garagem_espera(dep))
	if g.is_empty():
		g = PackedVector3Array([de, base.garagem_espera(dep)])
	_caminho = g
	_passo = 0
	estado = Estado.VOLTANDO


## O que fazer agora, saindo de `de`: o extrator com mais metal esperando (sem outro coletor indo) ou, sem
## extrator para esvaziar, o maior monte de carcaça que ninguém está buscando (com digestor pronto). Devolve o
## caminho (vazio: nada a fazer, ou não há caminho) e já marca o alvo.
func _escolher(de: Vector3) -> PackedVector3Array:
	var melhor: Predio = null
	for p in base.extratores():
		if p.reservado != null and is_instance_valid(p.reservado) and p.reservado != self and not _toma_a_vez(p, de):
			continue
		if _outro_mais_perto(p.centro(), de):
			continue
		var tem := p.deposito
		var acabando := int(p.jazida.get("estoque", 0)) <= 0
		if tem < Num.COLETOR_CARGA * 0.6 and not (acabando and tem >= 1.0):
			continue
		if melhor == null or tem > melhor.deposito:
			melhor = p
	if melhor:
		var c := base.caminho(de, base.doca(melhor))
		if not c.is_empty():
			alvo = melhor
			campo = Vector3.INF
			melhor.reservado = self
		return c
	if not base.quer_carcaca():
		return PackedVector3Array()
	var f := base.campo_livre(self)
	if f.is_empty():
		return PackedVector3Array()
	var c := base.caminho(de, f["pos"])
	if not c.is_empty():
		alvo = null
		campo = f["pos"]
	return c


## Outro coletor guardado bem mais perto de `p` que `de` (doc §72), ou voltando para um depósito bem mais perto (fica
## livre logo, ali)? Ele vai: o que está no módulo não atravessa o mapa para o extrator do lado de um posto com
## coletor.
func _outro_mais_perto(p: Vector3, de: Vector3) -> bool:
	var minha := Vector2(p.x - de.x, p.z - de.z).length()
	for c in base.coletores:
		if c == self or not is_instance_valid(c):
			continue
		var dep: Predio
		match c.estado:
			Estado.EM_CASA:
				dep = c._casa()
			Estado.VOLTANDO, Estado.DESCARREGANDO, Estado.ENTRANDO:
				dep = c._destino()
			_:
				continue
		var g := base.garagem_porta(dep)
		if Vector2(p.x - g.x, p.z - g.z).length() < minha - 30.0:
			return true
	return false


## Quem reservou `p` ainda está indo, e de bem mais longe que `de` (doc §72)? Então este toma a vez, e o outro volta.
func _toma_a_vez(p: Predio, de: Vector3) -> bool:
	var o := p.reservado as Coletor
	if o == null or o.estado != Estado.INDO:
		return false
	var c := p.centro()
	return Vector2(c.x - de.x, c.z - de.z).length() < Vector2(c.x - o.global_position.x, c.z - o.global_position.z).length() - 30.0


## Sai pela garagem, se pode, se a porta está livre e se há o que fazer.
func _sair() -> void:
	var dep := _casa()
	if base == null or not base.pode_sair() or not base.livre_garagem(self, dep):
		return
	var c := _escolher(base.garagem_porta(dep))
	if c.is_empty():
		return
	casa = dep
	dep.garagem_de = self
	_caminho = c  # começa na soleira
	_passo = 0
	_re = false
	global_position = base.garagem_dentro(dep)
	rotation.y = -PI * 0.5  # de frente para a porta, a oeste
	_incl = Vector2.ZERO
	estado = Estado.SAINDO


## De volta: com carga, para a frente da tremonha; vazio, para a frente da garagem. Do depósito mais perto: o
## módulo ou um posto avançado (doc §72).
func _voltar() -> void:
	_re = false
	destino = base.deposito_perto(global_position)
	var ate := base.tremonha_espera(destino) if _carregado() else base.garagem_espera(destino)
	var c := base.caminho(global_position, ate)
	if c.is_empty():
		c = PackedVector3Array([ate])  # sem caminho (cercado): tenta reto
	_caminho = c
	_passo = 0
	estado = Estado.VOLTANDO


func _soltar_reserva() -> void:
	if alvo and is_instance_valid(alvo) and alvo.reservado == self:
		alvo.reservado = null


func _soltar_garagem() -> void:
	for d in [casa, destino, base.modulo]:
		if is_instance_valid(d) and d.garagem_de == self:
			d.garagem_de = null


func _soltar_tremonha() -> void:
	for d in [destino, base.modulo]:
		if is_instance_valid(d) and d.tremonha_de == self:
			d.tremonha_de = null


func _destino_caiu() -> bool:
	if destino == null or destino == base.modulo:
		return false
	return not is_instance_valid(destino) or destino.caido


func _casa_caiu() -> bool:
	if casa == null or casa == base.modulo:
		return false
	return not is_instance_valid(casa) or casa.caido


## O posto onde ele estava guardado caiu (doc §72): sai pela garagem quebrada e volta para o depósito mais perto.
func _fugir_da_casa() -> void:
	var de := base.garagem_porta(casa) if is_instance_valid(casa) else base.garagem_porta()
	casa = null
	global_position = de
	visible = true
	presa_ativa = true
	_voltar()


## Segue o caminho; devolve true ao chegar no fim. O que sobra do passo ao alcançar um ponto continua para o
## próximo (antes ele parava em cada ponto e pulava os últimos 30 cm: o "pulo" do doc §39). Com o rumo muito
## fora, anda devagar enquanto vira; de ré, anda de costas.
func _andar(delta: float, vel: float) -> bool:
	if _passo >= _caminho.size():
		return true
	var alvo_p := _caminho[_passo]
	var d := Vector2(alvo_p.x - global_position.x, alvo_p.z - global_position.z)
	if d.length() > 0.05:
		var rumo := atan2(d.x, d.y) + (PI if _re else 0.0)
		var erro := absf(angle_difference(rotation.y, rumo))
		rotation.y = lerp_angle(rotation.y, rumo, minf(1.0, delta * 7.0))
		vel *= clampf(1.2 - erro / 2.0, 0.25, 1.0)
	var resta := vel * delta
	var andou := 0.0
	while resta > 0.0 and _passo < _caminho.size():
		alvo_p = _caminho[_passo]
		d = Vector2(alvo_p.x - global_position.x, alvo_p.z - global_position.z)
		var l := d.length()
		if l <= resta:
			global_position.x = alvo_p.x
			global_position.z = alvo_p.z
			resta -= l
			andou += l
			_passo += 1
		else:
			global_position += Vector3(d.x, 0.0, d.y) / l * resta
			andou += resta
			resta = 0.0
	_pisar()
	_andando = andou > 0.0
	for r in _rodas:
		r.rotation.x += (-andou if _re else andou) / 0.17
	return _passo >= _caminho.size()


## Vira no lugar (as rodas de um lado para a frente, as do outro para trás); true quando já está no rumo.
func _virar(rumo: float, delta: float) -> bool:
	var falta := angle_difference(rotation.y, rumo)
	rotation.y = rotate_toward(rotation.y, rumo, delta * GIRO)
	var giro := minf(absf(falta), delta * GIRO) * signf(falta) * 0.46 / 0.17
	for k in _rodas.size():
		_rodas[k].rotation.x += giro if k < 3 else -giro
	_pisar()
	return absf(angle_difference(rotation.y, rumo)) < 0.03


## A altura do chão (ou do piso do portão) e o quanto o corpo inclina com ele.
func _pisar() -> void:
	global_position.y = base.altura_piso(global_position.x, global_position.z)
	var f := global_transform.basis.z * 0.55
	var l := global_transform.basis.x * 0.45
	var p := global_position
	_incl.x = (base.altura_piso(p.x + f.x, p.z + f.z) - base.altura_piso(p.x - f.x, p.z - f.z)) / 1.1
	_incl.y = (base.altura_piso(p.x + l.x, p.z + l.z) - base.altura_piso(p.x - l.x, p.z - l.z)) / 0.9


func _morrer() -> void:
	_soltar_reserva()
	_soltar_garagem()
	_soltar_tremonha()
	estado = Estado.MORTO
	presa_ativa = false
	carga = 0
	carga_bio = 0
	campo = Vector3.INF
	_jorro.emitting = false
	_visual.rotation = Vector3(0.0, 0.0, 1.9)  # de lado
	_visual.position.y = 0.3
	if _luz:
		_luz.visible = false
	EfeitosTiro.impacto(get_parent(), global_position + Vector3(0, 0.6, 0), 1.2)
	morreu.emit(self)


## A carga na caçamba, o braço na doca, a caçamba virando na tremonha, o balanço, a poeira e as luzes (doc §32
## e §39).
func _animar(delta: float) -> void:
	if _carga_metal == null or estado == Estado.MORTO:
		return
	# a caçamba: vira na tremonha e desvira; a tampa de trás fica pendurada (abre sozinha)
	var quer := 0.0
	if estado == Estado.DESCARREGANDO and _fase == 3:
		quer = smoothstep(0.0, 0.5, _fase_t)
	elif estado == Estado.DESCARREGANDO and _fase == 4:
		quer = 1.0 - smoothstep(0.0, 0.5, _fase_t)
	_tombo = quer
	_cacamba.rotation.x = -TOMBO * _tombo
	_tampa.rotation.x = TOMBO * _tombo
	var sai := 0.0  # a carga escorrega para trás e some no jorro
	if estado == Estado.DESCARREGANDO and _fase == 3:
		sai = clampf((_fase_t - 0.4) / 0.45, 0.0, 1.0)
	_jorro.emitting = estado == Estado.DESCARREGANDO and _fase == 3 and _fase_t > 0.4 and _fase_t < 1.35
	_carga_metal.visible = carga > 0
	_carga_metal.position = Vector3(0.0, lerpf(-0.04, 0.06, clampf(float(carga) / Num.COLETOR_CARGA, 0.0, 1.0)), 0.28 - 0.3 * sai)
	_carga_metal.scale = Vector3.ONE * (1.0 - 0.85 * sai)
	_carga_bio.visible = carga_bio > 0
	_carga_bio.position = Vector3(0.0, 0.04, 0.28 - 0.3 * sai)
	_carga_bio.scale = Vector3.ONE * (1.0 - 0.85 * sai)
	# o braço: dobrado em cima da caçamba; carregando, vai à doca e volta despejando; na tremonha, sai de lado
	var alvo_giro := PI
	var alvo_dobra := 0.9
	if estado == Estado.CARREGANDO:
		var ida := 0.5 + 0.5 * sin(_t * 2.6)
		alvo_giro = lerpf(PI, PI * 0.5, ida)
		alvo_dobra = lerpf(1.2, 0.25, ida)
	elif estado == Estado.DESCARREGANDO and _fase >= 2:
		alvo_giro = PI * 0.5
		alvo_dobra = 0.3
	_braco.rotation.y = lerp_angle(_braco.rotation.y, alvo_giro, minf(1.0, delta * 5.0))
	_antebraco.rotation.x = lerpf(_antebraco.rotation.x, alvo_dobra, minf(1.0, delta * 5.0))
	_corpo.position.y = 0.0 + (0.012 * sin(_t * 19.0) if _andando else 0.0)
	_visual.rotation.x = lerpf(_visual.rotation.x, -atan(_incl.x), minf(1.0, delta * 8.0))
	_visual.rotation.z = lerpf(_visual.rotation.z, atan(_incl.y), minf(1.0, delta * 8.0))
	_poeira.emitting = _andando and not _re
	var mordido := _mordido > 0.0
	_luz.light_color = Color(1, 0.15, 0.1) if mordido else Color(1.0, 0.7, 0.3)
	_mastro.emission = Color(1, 0.15, 0.1) if mordido else Color(1.0, 0.6, 0.15)
	_mastro.emission_energy_multiplier = 3.0 if (mordido or fmod(_t, 1.2) < 0.25) else 0.3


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
	# a caçamba e a carga (doc §39): gira na dobradiça de trás, embaixo; a parede de trás é a tampa, pendurada
	_cacamba = Node3D.new()
	_cacamba.position = Vector3(0, 0.62, -0.54)
	_corpo.add_child(_cacamba)
	_peca(Acabamento.caixa(Vector3(0.62, 0.05, 0.56), 0.01), cinza, Vector3(0, 0, 0.28), _cacamba)
	for k in 4:
		var a := k * PI * 0.5
		var w := 0.62 if k % 2 == 0 else 0.56
		var pos := Vector3(sin(a) * 0.3, 0.13, 0.28 + cos(a) * 0.27)
		var pai := _cacamba
		if k == 2:
			_tampa = Node3D.new()
			_tampa.position = Vector3(0, 0.26, pos.z)
			_cacamba.add_child(_tampa)
			pai = _tampa
			pos = Vector3(0, -0.13, 0)
		var lado := _peca(Acabamento.caixa(Vector3(w, 0.26, 0.04), 0.01), escuro, pos, pai)
		lado.rotation.y = a
	_peca(Acabamento.caixa(Vector3(0.66, 0.05, 0.06), 0.01), amarelo, Vector3(0, -0.02, 0.0), _cacamba)  # a dobradiça
	_carga_metal = Node3D.new()
	_carga_metal.position = Vector3(0, -0.02, 0.28)
	_cacamba.add_child(_carga_metal)
	var rng := RandomNumberGenerator.new()
	rng.seed = numero * 17
	for k in 4:
		Acabamento.cristais(_carga_metal, Vector3(rng.randf_range(-0.16, 0.16), 0.0, rng.randf_range(-0.14, 0.14)), rng, 2, 0.17)
	_carga_bio = Node3D.new()
	_carga_bio.position = Vector3(0, 0.04, 0.28)
	_cacamba.add_child(_carga_bio)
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
	# o jorro: pedrinhas que saem pela tampa e caem (no mundo, não presas ao coletor)
	_jorro = CPUParticles3D.new()
	_jorro.amount = 36
	_jorro.lifetime = 0.45
	_jorro.local_coords = false
	_jorro.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_jorro.emission_box_extents = Vector3(0.24, 0.03, 0.03)
	_jorro.direction = Vector3(0, 0.15, -1)
	_jorro.spread = 14.0
	_jorro.initial_velocity_min = 0.7
	_jorro.initial_velocity_max = 1.3
	_jorro.gravity = Vector3(0, -9.8, 0)
	_jorro.scale_amount_min = 0.6
	_jorro.scale_amount_max = 1.4
	_jorro.angle_min = 0.0
	_jorro.angle_max = 180.0
	var pedra := BoxMesh.new()
	pedra.size = Vector3(0.07, 0.06, 0.08)
	_jorro.mesh = pedra
	_jorro_mat = StandardMaterial3D.new()
	_jorro_mat.roughness = 0.5
	_jorro_mat.metallic = 0.4
	_jorro_mat.emission_enabled = true
	_jorro_mat.emission_energy_multiplier = 0.8
	_jorro.material_override = _jorro_mat
	_jorro.position = Vector3(0, 0.06, -0.03)
	_jorro.emitting = false
	_cacamba.add_child(_jorro)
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
