class_name AranhaGuarda
extends Node3D
## A torre de guarda aranha da sonda (ideia dele, relatório §153; feita na §155): uma aranha pequena de seis patas
## guardada na traseira do corpo. Na seta → ela desce, anda até a mira e crava as patas; cravada, gira a torre e
## atira sozinha no inseto mais perto. Na seta → de novo, descrava, volta andando e sobe. Os insetos do chão a mordem;
## caída, fica como sucata e a base põe outra no conserto. O corpo é a aranha A da folha (a RECON-02 pequena, com o
## cano no meio da torre e a caixa de munição do lado: docs/VISUAL-SONDA.md §11.3, tools/destacavel.py); as patas
## seguem os pés pela conta das duas peças (a coxa curta e a canela comprida, o joelho para cima e para fora). Quem
## manda é a `SondaArmas`.

enum E { GUARDADA, DESCENDO, ANDANDO, CRAVANDO, CRAVADA, VOLTANDO, SUBINDO, CAIU }

const VIDA := 260.0
const MORDIDA := 0.4  # quanto de cada mordida passa para a vida (o mesmo do corpo da sonda)
const VEL := 5.0  # m/s andando (a sonda anda a 3,4)
const CENA := preload("res://assets/armaduras/aranha.glb")
## O tamanho dela (relatório §298): 70 % do modelo, para caber dobrada no teto da torre da sonda da folha dele. As
## medidas das patas (`ALTO`, `PASSADA`, os pés) seguem as do modelo; no mundo valem vezes isto.
const ESCALA := 0.77  # (a da sonda do refino, relatório §304: a torre cresceu 10 %; era 0,7)
const ALTO := 0.55  # m do chão ao corpo, andando (o da folha), no modelo
const ALTO_CRAVADA := 0.34
const PULO := 0.7  # s descendo do corpo (ou subindo)
const CRAVA := 0.8  # s cravando as patas
const ALCANCE := 35.0
const CADENCIA := 6.0
## 30 % da bala da sonda (pedido dele, relatório §173; era a metade, §160, "pra nao facilitar demais"): 3,6 de dano
## por segundo, 18 % de uma metralhadora da sonda (9,8 balas de 2 por segundo).
const DANO := Num.ANDADOR_DANO * 0.3
const GIRO := 3.5  # rad/s da torre
const FOLGA := 0.15  # rad: atira com a torre a menos disto do alvo
const COR_BALA := Color(1.0, 0.72, 0.35)
const PASSADA := 0.17  # m que o pé vai para a frente e para trás andando
const PATAS := [Vector3(-1, 0, -0.5), Vector3(1, 0, -0.5), Vector3(-1, 0, 0.0), Vector3(1, 0, 0.0), Vector3(-1, 0, 0.5), Vector3(1, 0, 0.5)]

# o que o `EnxameNo` procura numa presa
var presa_ativa := false
var raio_presa := 0.6
var no_ar := false

## As balas acabaram (relatório §157): ela segue cravada, mas não atira até a base repor.
signal sem_balas

var estado := E.GUARDADA
var vida := VIDA
var balas := SondaArmas.ARANHA_BALAS
var alvo_chao := Vector3.INF  # aonde ela vai (ou volta)
var tiros := 0  # (as contas do bot)
var mortos := 0
var cravadas := 0
var _t := 0.0
var _passo := 0.0  # a fase do andar
var _de := Vector3.ZERO  # o começo do pulo
var _de_rumo := 0.0
var _de_giro := Quaternion.IDENTITY  # como ela estava guardada, saindo
var _torre: Node3D
var _boca: Node3D
var _corpo: Node3D
var _coxas: Array[Node3D] = []
var _canelas: Array[Node3D] = []
var _l1: Array[float] = []  # o comprimento de cada coxa (do quadril ao joelho) e de cada canela (do joelho ao pé)
var _l2: Array[float] = []
var _pes: Array[Vector3] = []  # onde cada pé está, no mundo
var _espera := 0.0
var _alvo := Vector3.INF
var _busca_t := 0.0
var _mat_luz: StandardMaterial3D
var _caiu_t := 0.0
var _abre := 0.0  # 0 guardada (patas dobradas), 1 andando, 1,35 cravada
var _alto := ALTO


func _ready() -> void:
	scale = Vector3.ONE * ESCALA
	_corpo = Node3D.new()
	add_child(_corpo)
	var modelo: Node3D = CENA.instantiate()
	_corpo.add_child(modelo)
	Andador.vestir(modelo, Transform3D.IDENTITY, true)
	_mat_luz = Acabamento.luz(Color(0.35, 0.85, 1.0), 2.5)
	DronePadrao.pintar(modelo, "luz_drone", _mat_luz)
	_torre = modelo.find_child("Torre", true, false) as Node3D
	_boca = _torre.find_child("Boca", true, false) as Node3D
	for k in PATAS.size():
		var coxa := modelo.find_child("Ar_Coxa_%d" % k, true, false) as Node3D
		var canela := modelo.find_child("Ar_Canela_%d" % k, true, false) as Node3D
		var pe := canela.find_child("Ar_Pe_%d" % k, true, false) as Node3D
		_coxas.append(coxa)
		_canelas.append(canela)
		_l1.append(coxa.position.distance_to(canela.position) * ESCALA)
		_l2.append(pe.position.length() * ESCALA)
		_pes.append(Vector3.INF)


func guardada() -> bool:
	return estado == E.GUARDADA


func ativa() -> bool:
	return estado != E.GUARDADA and estado != E.CAIU


## Manda descer e ir até `onde` (no chão); já fora, troca o destino.
func ir(onde: Vector3) -> void:
	alvo_chao = onde
	match estado:
		E.GUARDADA:
			estado = E.DESCENDO
			_t = 0.0
			_de = global_position
			# (guardada ela fica de pé na nuca da torre, relatório §304: sai virada para trás da torre e deita no pulo)
			_de_giro = global_basis.orthonormalized().get_rotation_quaternion()
			var costas := global_basis.y
			_de_rumo = atan2(-costas.x, -costas.z)
		E.CRAVANDO, E.CRAVADA, E.VOLTANDO, E.ANDANDO:
			estado = E.ANDANDO


## Descrava e volta para o corpo.
func voltar() -> void:
	if estado == E.ANDANDO or estado == E.CRAVANDO or estado == E.CRAVADA:
		estado = E.VOLTANDO


## Um passo. `doca`: onde ela fica guardada no corpo; `atras`: o chão atrás da sonda, aonde ela volta antes de subir.
func passo(delta: float, doca: Transform3D, atras: Vector3, sim: Object) -> void:
	_t += delta
	presa_ativa = ativa() and estado != E.DESCENDO and estado != E.SUBINDO
	var quer_abre := 1.0
	var quer_alto := ALTO
	match estado:
		E.GUARDADA:
			global_transform = doca.scaled_local(Vector3.ONE * ESCALA)
			quer_abre = 0.0
		E.DESCENDO:
			var k := clampf(_t / PULO, 0.0, 1.0)
			var chao := _no_chao(atras, ALTO * ESCALA)
			global_position = _de.lerp(chao, k) + Vector3(0, sin(k * PI) * 0.8, 0)
			var no_chao := Basis(Vector3.UP, lerp_angle(_de_rumo, _rumo_para(alvo_chao, _de_rumo), k))
			global_basis = Basis(_de_giro.slerp(no_chao.get_rotation_quaternion(), smoothstep(0.0, 0.6, k))).scaled(
				Vector3.ONE * ESCALA)
			quer_abre = k
			if k >= 1.0:
				estado = E.ANDANDO
		E.ANDANDO:
			if _andar(alvo_chao, delta):
				estado = E.CRAVANDO
				_t = 0.0
				Som.toque3d(self, "ancora", global_position, -8.0, 8.0, 70.0)
		E.CRAVANDO:
			quer_abre = 1.35
			quer_alto = ALTO_CRAVADA
			if _t >= CRAVA:
				estado = E.CRAVADA
				cravadas += 1
				Som.toque3d(self, "trava", global_position, -6.0, 8.0, 70.0)
		E.CRAVADA:
			quer_abre = 1.35
			quer_alto = ALTO_CRAVADA
			_atirar(delta, sim)
		E.VOLTANDO:
			if _andar(atras, delta, 1.0):
				estado = E.SUBINDO
				_t = 0.0
				_de = global_position
				_de_rumo = rotation.y
		E.SUBINDO:
			var k := clampf(_t / PULO, 0.0, 1.0)
			global_position = _de.lerp(doca.origin, k) + Vector3(0, sin(k * PI) * 0.8, 0)
			# (sobe deitada e fica de pé chegando na nuca da torre)
			global_basis = Basis(Basis(Vector3.UP, _de_rumo).get_rotation_quaternion().slerp(
				doca.basis.orthonormalized().get_rotation_quaternion(), smoothstep(0.4, 1.0, k))).scaled(Vector3.ONE * ESCALA)
			quer_abre = 1.0 - k
			if k >= 1.0:
				estado = E.GUARDADA
		E.CAIU:
			_caiu_t += delta
			quer_abre = 1.6
			quer_alto = 0.12
			if _caiu_t > 25.0:
				visible = false
	_abre = move_toward(_abre, quer_abre, delta * 2.5)
	_alto = move_toward(_alto, quer_alto, delta * 0.8)
	if estado == E.CRAVANDO or estado == E.CRAVADA or estado == E.CAIU:
		global_position.y = TerrenoTeste.altura(global_position.x, global_position.z) + _alto * ESCALA
	if estado != E.CRAVADA and estado != E.CAIU:
		_torre.rotation.y = rotate_toward(_torre.rotation.y, 0.0, GIRO * delta)
	_mexer_patas(delta)
	var cor := Color(0.35, 0.85, 1.0)
	var q := vida / VIDA
	if estado == E.CAIU:
		cor = Color(0.08, 0.08, 0.08)
	elif q < 0.35:
		cor = Color(1.0, 0.3, 0.2) if fmod(_t, 0.5) < 0.3 else Color(0.4, 0.1, 0.05)
	_mat_luz.emission = cor


func _no_chao(p: Vector3, alto: float) -> Vector3:
	return Vector3(p.x, TerrenoTeste.altura(p.x, p.z) + alto, p.z)


func _rumo_para(p: Vector3, se_nao: float) -> float:
	if not p.is_finite():
		return se_nao
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.2:
		return se_nao
	return atan2(-d.x, -d.z)


## Anda pelo chão até `p` (vira para ele andando). Devolve se chegou.
func _andar(p: Vector3, delta: float, chega := 0.5) -> bool:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z)
	var l := d.length()
	if l < chega:
		return true
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y), minf(1.0, 6.0 * delta))
	var anda := minf(l, VEL * delta)
	global_position += Vector3(d.x, 0, d.y) / l * anda
	global_position.y = TerrenoTeste.altura(global_position.x, global_position.z) + _alto * ESCALA
	_passo += anda * 9.0 / ESCALA  # a aranha é pequena: passos curtos e rápidos
	return false


## As patas: dois tripés que se revezam andando; cravada, abrem e enfiam a ponta no chão; guardada, dobram debaixo
## do corpo. Os pés da folha (tools/destacavel.py, `pes`): andando a 0,66 m para o lado e 0,40 m para a frente e para
## trás; cravada, 0,16 m mais abertas e 0,12 m mais compridas.
func _mexer_patas(_delta: float) -> void:
	var anda := estado == E.ANDANDO or estado == E.VOLTANDO
	var b := global_transform.basis.orthonormalized()
	var frente := -b.z
	var abre := clampf(_abre, 0.0, 1.6)
	var crava := clampf((abre - 1.0) / 0.35, 0.0, 1.0)
	for k in PATAS.size():
		var r: Vector3 = PATAS[k]
		var fase := _passo + (0.0 if k in [0, 3, 4] else PI)
		# dobrada (0) → andando (1) → cravada (1,35)
		var local := Vector3(r.x * 0.36, -0.40, r.z * 0.52).lerp(Vector3(r.x * 0.66, -ALTO, r.z * 0.80), minf(abre, 1.0))
		local = local.lerp(Vector3(r.x * 0.82, -ALTO_CRAVADA - 0.04, r.z * 1.04), crava)
		if anda:
			local.z += -sin(fase) * PASSADA
		var pe := global_transform * local
		if abre > 0.05:
			var chao := TerrenoTeste.altura(pe.x, pe.z)
			var sobe := maxf(0.0, cos(fase)) * 0.12 * ESCALA if anda else 0.0
			if estado == E.CRAVANDO or estado == E.CRAVADA:
				chao -= 0.04 * crava
			pe.y = lerpf(global_position.y + local.y, chao + sobe, clampf(abre, 0.0, 1.0))
		_pes[k] = pe
		var quadril := _coxas[k].global_position
		var polo := quadril + b.y * 0.4 + b.x * signf(r.x) * 0.25
		var joelho := _joelho(quadril, pe, _l1[k], _l2[k], polo)
		_coxas[k].look_at(joelho, frente)
		_canelas[k].global_position = joelho
		_canelas[k].look_at(pe, frente)


## O joelho de uma pata de duas peças (coxa `l1`, canela `l2`) do quadril `a` ao pé `p`, dobrado para o lado do
## `polo`; longe demais, a pata estica na direção do pé.
static func _joelho(a: Vector3, p: Vector3, l1: float, l2: float, polo: Vector3) -> Vector3:
	var d := p - a
	var l := clampf(d.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := d.normalized()
	var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	var lado := (polo - a) - dir * (polo - a).dot(dir)
	if lado.length_squared() < 0.000001:
		lado = Vector3.UP
	return a + dir * x + lado.normalized() * h


## Cravada: segue o inseto mais perto, girando a torre, e atira com ela apontada (como as torres da base).
func _atirar(delta: float, sim: Object) -> void:
	_espera -= delta
	if sim == null:
		return
	var boca0 := _boca.global_position
	_busca_t -= delta
	if _busca_t <= 0.0:
		_busca_t = 0.1
		_alvo = sim.mais_perto(boca0, ALCANCE)
	if not _alvo.is_finite():
		return
	var local := (_torre.get_parent() as Node3D).to_local(_alvo) - _torre.position
	var quer := atan2(-local.x, -local.z)
	_torre.rotation.y = rotate_toward(_torre.rotation.y, quer, GIRO * delta)
	if _espera > 0.0 or absf(wrapf(quer - _torre.rotation.y, -PI, PI)) > FOLGA or balas <= 0:
		return
	_espera = 1.0 / CADENCIA
	balas -= 1
	if balas == 0:
		sem_balas.emit()
	var boca := _boca.global_position
	var dir := (_alvo - boca).normalized()
	dir = (dir + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.015).normalized()
	var fim := boca + dir * (boca.distance_to(_alvo) + 1.5)
	var r: Dictionary = sim.segmento(boca, fim, 0.2, DANO)
	var ponto: Vector3 = r.get("ponto", fim)
	EfeitosTiro.risco(get_parent(), boca, ponto, COR_BALA, 0.4)
	EfeitosTiro.clarao_metralha(get_parent(), boca, dir, 0.8)
	if tiros % 3 == 0:
		EfeitosTiro.fumaca_boca(get_parent(), boca, dir, 0.5)
	if bool(r.get("morreu", false)):
		mortos += 1
	SonsJogo.acerto(self, r, boca, 0.55)  # (o calibre dela, P6)
	tiros += 1
	if tiros % 2 == 0:
		var s := Som.toque3d(self, Som.variacao("metralha", 3), boca, -9.0, 10.0, 120.0)
		if s:
			s.pitch_scale = 1.2


## O `EnxameNo` chama a cada mordida.
func levar_mordida(dano: float) -> void:
	if not presa_ativa or vida <= 0.0:
		return
	vida = maxf(0.0, vida - dano * MORDIDA)
	if vida <= 0.0:
		cair()


func cair() -> void:
	if estado == E.CAIU:
		return
	var estava := estado
	estado = E.CAIU
	presa_ativa = false
	_caiu_t = 0.0
	if estava == E.GUARDADA:
		# caiu com o corpo: vai para o chão junto
		global_position = _no_chao(global_position, 0.3 * ESCALA)
	EfeitosTiro.explosao(get_parent(), global_position, 1.6)
	Som.toque3d(self, Som.variacao("explosao", 2), global_position, -3.0, 12.0, 150.0)


## A base pôs outra no corpo (o conserto).
## Do save (relatório §166): já caída, sem a queda nem a explosão, esperando o conserto.
func ja_caida() -> void:
	estado = E.CAIU
	presa_ativa = false
	_caiu_t = 100.0
	visible = false


func repor() -> void:
	estado = E.GUARDADA
	vida = VIDA
	balas = SondaArmas.ARANHA_BALAS
	visible = true
	presa_ativa = false
	_abre = 0.0
	_alto = ALTO
	_t = 0.0
