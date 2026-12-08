class_name AranhaGuarda
extends Node3D
## A torre de guarda aranha da sonda (ideia dele, relatório §153; feita na §155): uma aranha pequena de seis patas
## guardada na traseira do corpo. Na seta → ela desce, anda até a mira e crava as patas; cravada, gira a torre e
## atira sozinha no inseto mais perto. Na seta → de novo, descrava, volta andando e sobe. Os insetos do chão a mordem;
## caída, fica como sucata e a base põe outra no conserto. Em cinza: as patas são barras, o passo é uma onda simples
## (a arte é a P6). Quem manda é a `SondaArmas`.

enum E { GUARDADA, DESCENDO, ANDANDO, CRAVANDO, CRAVADA, VOLTANDO, SUBINDO, CAIU }

const VIDA := 260.0
const MORDIDA := 0.4  # quanto de cada mordida passa para a vida (o mesmo do corpo da sonda)
const VEL := 5.0  # m/s andando (a sonda anda a 3,4)
const ALTO := 0.55  # m do chão ao corpo, andando
const ALTO_CRAVADA := 0.32
const PULO := 0.7  # s descendo do corpo (ou subindo)
const CRAVA := 0.8  # s cravando as patas
const ALCANCE := 35.0
const CADENCIA := 6.0
## Metade da bala da sonda (pedido dele, relatório §160): 6 de dano por segundo, um terço de uma metralhadora da sonda.
const DANO := Num.ANDADOR_DANO * 0.5
const GIRO := 3.5  # rad/s da torre
const FOLGA := 0.15  # rad: atira com a torre a menos disto do alvo
const COR_BALA := Color(1.0, 0.72, 0.35)
const PATAS := [Vector3(-1, 0, -0.5), Vector3(1, 0, -0.5), Vector3(-1, 0, 0.0), Vector3(1, 0, 0.0), Vector3(-1, 0, 0.5), Vector3(1, 0, 0.5)]

# o que o `EnxameNo` procura numa presa
var presa_ativa := false
var raio_presa := 0.9
var no_ar := false
var sem_grudar := true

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
var _torre: Node3D
var _corpo: Node3D
var _coxas: Array[MeshInstance3D] = []
var _canelas: Array[MeshInstance3D] = []
var _pes: Array[Vector3] = []  # onde cada pé está, no mundo
var _espera := 0.0
var _alvo := Vector3.INF
var _busca_t := 0.0
var _mat_luz: StandardMaterial3D
var _caiu_t := 0.0
var _abre := 0.0  # 0 guardada (patas dobradas), 1 andando, 1,35 cravada
var _alto := ALTO


func _ready() -> void:
	var cinza := Acabamento.chapa(Color(0.5, 0.51, 0.53), 0.45, 0.5, 0.0, 0.0, 0.0)
	var escuro := Acabamento.chapa(Color(0.15, 0.15, 0.16), 0.6, 0.45, 0.0, 0.0, 0.0)
	_corpo = Node3D.new()
	add_child(_corpo)
	_peca(Acabamento.caixa(Vector3(0.7, 0.26, 0.95), 0.06), cinza, Vector3.ZERO, _corpo)
	_peca(Acabamento.caixa(Vector3(0.72, 0.05, 0.3), 0.01), Acabamento.luz(Acabamento.LARANJA, 0.4, Acabamento.LARANJA), Vector3(0, 0.0, 0.25), _corpo)
	_torre = Node3D.new()
	_torre.position = Vector3(0, 0.2, -0.05)
	_corpo.add_child(_torre)
	_peca(Acabamento.cilindro(0.2, 0.24, 0.12, 14), escuro, Vector3.ZERO, _torre)
	_peca(Acabamento.caixa(Vector3(0.28, 0.18, 0.4), 0.04), cinza, Vector3(0, 0.14, 0.02), _torre)
	var cano := _peca(Acabamento.cilindro(0.04, 0.04, 0.6, 8), escuro, Vector3(0, 0.15, -0.45), _torre)
	cano.rotation.x = PI * 0.5
	_mat_luz = Acabamento.luz(Color(0.35, 0.85, 1.0), 2.5, Color(0.35, 0.85, 1.0))
	_peca(Acabamento.caixa(Vector3(0.12, 0.05, 0.03), 0.01), _mat_luz, Vector3(0, 0.18, -0.19), _torre)
	for k in PATAS.size():
		var coxa := MeshInstance3D.new()
		coxa.mesh = Acabamento.caixa(Vector3(0.07, 0.07, 1.0), 0.015)
		coxa.material_override = cinza
		coxa.top_level = true
		add_child(coxa)
		var canela := MeshInstance3D.new()
		canela.mesh = Acabamento.caixa(Vector3(0.05, 0.05, 1.0), 0.012)
		canela.material_override = escuro
		canela.top_level = true
		add_child(canela)
		_coxas.append(coxa)
		_canelas.append(canela)
		_pes.append(Vector3.INF)


func _peca(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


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
			_de_rumo = rotation.y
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
			global_transform = doca
			quer_abre = 0.0
		E.DESCENDO:
			var k := clampf(_t / PULO, 0.0, 1.0)
			var chao := _no_chao(atras, ALTO)
			global_position = _de.lerp(chao, k) + Vector3(0, sin(k * PI) * 0.8, 0)
			rotation.y = lerp_angle(_de_rumo, _rumo_para(alvo_chao, _de_rumo), k)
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
			rotation.y = lerp_angle(_de_rumo, doca.basis.get_euler().y, k)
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
		global_position.y = TerrenoTeste.altura(global_position.x, global_position.z) + _alto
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
	_mat_luz.albedo_color = cor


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
	global_position.y = TerrenoTeste.altura(global_position.x, global_position.z) + _alto
	_passo += anda * 2.6
	return false


## As patas: dois tripés que se revezam andando; cravada, abrem e descem; guardada, dobram junto do corpo.
func _mexer_patas(_delta: float) -> void:
	var anda := estado == E.ANDANDO or estado == E.VOLTANDO
	var b := global_transform.basis.orthonormalized()
	for k in PATAS.size():
		var r: Vector3 = PATAS[k]
		var quadril := global_transform * Vector3(r.x * 0.33, 0.0, r.z * 0.8)
		var fase := _passo + (0.0 if k in [0, 3, 4] else PI)
		var pe: Vector3
		if _abre < 0.05:
			pe = global_transform * Vector3(r.x * 0.45, -0.22, r.z * 0.85)
		else:
			var abre := clampf(_abre, 0.0, 1.6)
			var local := Vector3(r.x * (0.45 + 0.55 * abre), 0.0, r.z * (0.85 + 0.35 * abre))
			if anda:
				local.z += -sin(fase) * 0.22
			pe = global_transform * local
			var chao := TerrenoTeste.altura(pe.x, pe.z)
			var sobe := maxf(0.0, cos(fase)) * 0.18 if anda else 0.0
			if estado == E.CRAVANDO or estado == E.CRAVADA:
				chao -= 0.06 * minf(1.0, abre - 1.0 + 0.3)
			pe.y = lerpf(global_position.y - 0.22, chao + sobe, clampf(abre, 0.0, 1.0))
		_pes[k] = pe
		var meio := (quadril + pe) * 0.5
		var joelho := meio + Vector3.UP * (0.28 + 0.12 * clampf(_abre, 0.0, 1.0)) + b.x * signf(r.x) * 0.12
		_barra(_coxas[k], quadril, joelho)
		_barra(_canelas[k], joelho, pe)


static func _barra(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := maxf(0.02, d.length())
	var cima := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.FORWARD
	var bas := Basis.looking_at(d / l, cima) * Basis.from_scale(Vector3(1.0, 1.0, l))
	mi.global_transform = Transform3D(bas, (a + b) * 0.5)


## Cravada: segue o inseto mais perto, girando a torre, e atira com ela apontada (como as torres da base).
func _atirar(delta: float, sim: Object) -> void:
	_espera -= delta
	if sim == null:
		return
	var boca0 := _torre.global_position + Vector3(0, 0.15, 0)
	_busca_t -= delta
	if _busca_t <= 0.0:
		_busca_t = 0.1
		_alvo = sim.mais_perto(boca0, ALCANCE)
	if not _alvo.is_finite():
		return
	var local := _corpo.global_transform.affine_inverse() * _alvo - _torre.position
	var quer := atan2(-local.x, -local.z)
	_torre.rotation.y = rotate_toward(_torre.rotation.y, quer, GIRO * delta)
	if _espera > 0.0 or absf(wrapf(quer - _torre.rotation.y, -PI, PI)) > FOLGA or balas <= 0:
		return
	_espera = 1.0 / CADENCIA
	balas -= 1
	if balas == 0:
		sem_balas.emit()
	var boca := _torre.to_global(Vector3(0, 0.15, -0.78))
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
		global_position = _no_chao(global_position, 0.3)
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
