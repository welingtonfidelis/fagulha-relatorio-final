class_name DroneApoio
extends Node3D
## Um dos dois drones de apoio da sonda (ideia dele, relatório §153; feito na §155). Fica num encaixe de carga na
## lateral de trás do corpo. Na seta ↑ ele sai e luta no alto, em volta do drone escaneador se ele estiver estudando
## (senão, da sonda), com uma metralhadora leve no inseto mais perto. A energia acaba e ele volta sozinho para
## carregar. No alto, só quem voa o alcança. Caído, a base põe outro no conserto. Quem manda é a `SondaArmas`.

enum E { GUARDADO, SAINDO, LUTANDO, VOLTANDO, CAIU }

const VIDA := 60.0
const MORDIDA := 0.5  # quanto de cada mordida passa para a vida
const ENERGIA := 35.0  # s lutando com a carga cheia
const CARGA := 18.0  # s para encher de vazio, no encaixe
const SAI_MIN := 0.25  # a carga mínima para sair
const VEL := 14.0  # m/s
const ALTO := 4.0  # m acima do chão: lá só quem voa morde
const ORBITA := 7.0  # m do meio da luta
const ORBITA_GIRO := 0.55  # rad/s
const ALCANCE := 30.0
const CADENCIA := 5.0  # balas por segundo
## Metade da bala da sonda (pedido dele, relatório §160: as armas que andam sozinhas batem no máximo 50%): 5 de dano
## por segundo, um quarto de uma metralhadora da sonda.
const DANO := Num.ANDADOR_DANO * 0.5
const COR_BALA := Color(1.0, 0.8, 0.45)

# o que o `EnxameNo` procura numa presa
var presa_ativa := false
var raio_presa := 0.4
var no_ar := true
var sem_grudar := true

## As balas acabaram (relatório §157): ele volta ao encaixe e só sai de novo depois que a base repuser.
signal sem_balas

var estado := E.GUARDADO
var vida := VIDA
var balas := SondaArmas.APOIO_BALAS
var energia := 1.0  # 0 a 1
var lado := -1.0  # -1 o da esquerda, 1 o da direita
var tiros := 0  # (as contas do bot)
var mortos := 0
var _ang := 0.0
var _espera := 0.0
var _alvo := Vector3.INF
var _busca_t := 0.0
var _helices: Array[Node3D] = []
var _arma: Node3D
var _luz: MeshInstance3D
var _mat_luz: StandardMaterial3D
var _caiu_t := 0.0
var _cai_vel := 0.0


func _ready() -> void:
	var corpo := Acabamento.chapa(Color(0.55, 0.56, 0.58), 0.5, 0.4, 0.0, 0.0, 0.0)
	var escuro := Acabamento.chapa(Color(0.16, 0.16, 0.17), 0.6, 0.45, 0.0, 0.0, 0.0)
	var pa := StandardMaterial3D.new()
	pa.albedo_color = Color(0.1, 0.1, 0.11, 0.55)
	pa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pa.cull_mode = BaseMaterial3D.CULL_DISABLED
	_peca(Acabamento.caixa(Vector3(0.42, 0.16, 0.5), 0.05), corpo, Vector3.ZERO, self)
	_mat_luz = Acabamento.luz(Color(0.35, 0.85, 1.0), 2.5, Color(0.35, 0.85, 1.0))
	_luz = _peca(Acabamento.caixa(Vector3(0.44, 0.04, 0.12), 0.01), _mat_luz, Vector3(0, 0.02, -0.2), self)
	_arma = Node3D.new()
	_arma.position = Vector3(0, -0.13, -0.05)
	add_child(_arma)
	_peca(Acabamento.caixa(Vector3(0.1, 0.08, 0.14), 0.02), escuro, Vector3.ZERO, _arma)
	var cano := _peca(Acabamento.cilindro(0.025, 0.025, 0.36, 8), escuro, Vector3(0, 0, -0.22), _arma)
	cano.rotation.x = PI * 0.5
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var ponta := Vector3(s.x * 0.4, 0.04, s.y * 0.4)
		var braco := _peca(Acabamento.caixa(Vector3(0.05, 0.04, 0.42), 0.01), escuro, ponta * 0.55, self)
		braco.rotation.y = atan2(s.x, s.y)
		var helice := Node3D.new()
		helice.position = ponta + Vector3(0, 0.05, 0)
		add_child(helice)
		_peca(Acabamento.caixa(Vector3(0.38, 0.01, 0.04), 0.004), pa, Vector3.ZERO, helice)
		_peca(Acabamento.caixa(Vector3(0.04, 0.01, 0.38), 0.004), pa, Vector3.ZERO, helice)
		_helices.append(helice)


func _peca(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


func pode_sair() -> bool:
	return estado == E.GUARDADO and energia >= SAI_MIN and balas > 0


func sair() -> void:
	if pode_sair():
		estado = E.SAINDO
		_ang = randf() * TAU


func voltar() -> void:
	if estado == E.SAINDO or estado == E.LUTANDO:
		estado = E.VOLTANDO


func fora() -> bool:
	return estado == E.SAINDO or estado == E.LUTANDO or estado == E.VOLTANDO


## Um passo: `doca` é o encaixe no corpo (no mundo), `meio` o centro da luta. Devolve se a energia acabou agora.
func passo(delta: float, doca: Vector3, rumo_doca: float, meio: Vector3, sim: Object) -> bool:
	for h in _helices:
		h.rotation.y += delta * (40.0 if estado != E.GUARDADO and estado != E.CAIU else 0.0)
	presa_ativa = estado == E.SAINDO or estado == E.LUTANDO or estado == E.VOLTANDO
	var acabou := false
	match estado:
		E.GUARDADO:
			global_position = doca
			rotation = Vector3(0, rumo_doca, 0)
			energia = minf(1.0, energia + delta / CARGA)
		E.SAINDO, E.LUTANDO:
			energia = maxf(0.0, energia - delta / ENERGIA)
			_ang = wrapf(_ang + ORBITA_GIRO * delta, -PI, PI)
			var a := _ang + (0.0 if lado < 0.0 else PI)
			var alvo := meio + Vector3(cos(a), 0, sin(a)) * ORBITA
			alvo.y = TerrenoTeste.altura(alvo.x, alvo.z) + ALTO
			if _voar(alvo, VEL, delta) and estado == E.SAINDO:
				estado = E.LUTANDO
			_atirar(delta, sim)
			if energia <= 0.0:
				estado = E.VOLTANDO
				acabou = true
		E.VOLTANDO:
			if _voar(doca + Vector3(0, 0.6, 0), VEL, delta) or global_position.distance_to(doca) < 0.8:
				estado = E.GUARDADO
		E.CAIU:
			_caiu_t += delta
			var chao := TerrenoTeste.altura(global_position.x, global_position.z) + 0.1
			if global_position.y > chao:
				_cai_vel += 9.8 * delta
				global_position.y = maxf(chao, global_position.y - _cai_vel * delta)
				rotation.z += delta * 4.0
			if _caiu_t > 12.0:
				visible = false
	var cor := Color(0.35, 0.85, 1.0) if energia > 0.3 else Color(1.0, 0.55, 0.2)
	if estado == E.CAIU:
		cor = Color(0.1, 0.1, 0.1)
	_mat_luz.emission = cor
	_mat_luz.albedo_color = cor
	return acabou


func _voar(alvo: Vector3, vel: float, delta: float) -> bool:
	var d := alvo - global_position
	var l := d.length()
	if l < 0.3:
		global_position = global_position.lerp(alvo, 1.0 - exp(-6.0 * delta))
		return true
	global_position += d / l * minf(l, vel * delta * clampf(l / 3.0, 0.3, 1.0))
	if _alvo.is_finite() and estado == E.LUTANDO:
		var para := _alvo - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-para.x, -para.z), minf(1.0, 8.0 * delta))
	elif Vector2(d.x, d.z).length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, 6.0 * delta))
	return false


## O inseto mais perto, até `ALCANCE`, a `CADENCIA` balas por segundo.
func _atirar(delta: float, sim: Object) -> void:
	_espera -= delta
	if sim == null:
		return
	_busca_t -= delta
	if _busca_t <= 0.0:
		_busca_t = 0.15
		_alvo = sim.mais_perto(global_position, ALCANCE)
	if not _alvo.is_finite() or _espera > 0.0 or balas <= 0:
		return
	_espera = 1.0 / CADENCIA
	balas -= 1
	if balas == 0:
		estado = E.VOLTANDO
		sem_balas.emit()
	var boca := _arma.to_global(Vector3(0, 0, -0.42))
	var dir := (_alvo - boca).normalized()
	dir = (dir + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.02).normalized()
	var fim := boca + dir * (boca.distance_to(_alvo) + 1.5)
	var r: Dictionary = sim.segmento(boca, fim, 0.2, DANO)
	var ponto: Vector3 = r.get("ponto", fim)
	EfeitosTiro.risco(get_parent(), boca, ponto, COR_BALA, 0.3)
	EfeitosTiro.clarao_metralha(get_parent(), boca, dir, 0.5)
	if bool(r.get("morreu", false)):
		mortos += 1
	SonsJogo.acerto(self, r, boca, 0.45)  # (o calibre dele, P6)
	tiros += 1
	if tiros % 2 == 0:
		var s := Som.toque3d(self, Som.variacao("metralha", 3), boca, -14.0, 8.0, 90.0)
		if s:
			s.pitch_scale = 1.45


## O `EnxameNo` chama a cada mordida (só quem voa chega no alto).
func levar_mordida(dano: float) -> void:
	if not presa_ativa or vida <= 0.0:
		return
	vida = maxf(0.0, vida - dano * MORDIDA)
	if vida <= 0.0:
		cair()


func cair() -> void:
	if estado == E.CAIU:
		return
	estado = E.CAIU
	presa_ativa = false
	_caiu_t = 0.0
	_cai_vel = 0.0
	EfeitosTiro.explosao(get_parent(), global_position, 1.2)
	Som.toque3d(self, Som.variacao("explosao", 2), global_position, -6.0, 10.0, 120.0)


## Do save (relatório §166): já caído, sem a queda nem a explosão, esperando o conserto.
func ja_caida() -> void:
	estado = E.CAIU
	presa_ativa = false
	_caiu_t = 100.0
	visible = false


## A base pôs outro no encaixe (o conserto).
func repor() -> void:
	estado = E.GUARDADO
	vida = VIDA
	energia = 1.0
	balas = SondaArmas.APOIO_BALAS
	visible = true
	rotation = Vector3.ZERO
	presa_ativa = false
