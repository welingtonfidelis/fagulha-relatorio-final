class_name Pilotagem
extends Node3D
## Uma máquina pilotável: o andador pesado (doc §50) ou o cerco (doc §57, §61), conforme o `tipo` de `montar`.
## Cada uma fica estacionada na vaga dela ao lado do módulo desde o começo, de graça (o `Jogo` monta as duas).
##
## Perto dele (`Num.ANDADOR_PERTO`), △ / E entra: ele agacha e abre a porta (a capota da cápsula, na frente, doc
## §59), o robô vai até ela (contornando por fora dos pés, se estava do outro lado), abaixa e entra (sentado, doc
## §46.1), a porta fecha e a câmera vai para mais longe e mais alto. Pilotando:
##   o analógico esquerdo / WASD anda (`Andador.comando`, como um tanque);
##   a mira (mouse / analógico direito) gira a torre e as armas, à parte do casco;
##   R2 / botão esquerdo é a metralhadora dupla (os canos giram antes da primeira bala);
##   L2 / botão direito solta os foguetes, um de cada caixa por vez; vazias, as caixas recarregam, e sem atirar
##   por um instante elas voltam a encher um foguete por vez (doc §52);
##   os pés esmagam os insetos embaixo deles (o sinal `pisou`).
## O cerco entra pela escotilha de trás e anda igual, com a torre mais lenta. Nele:
##   X / espaço ancora (as patas abrem, os pés cravam, o casco desce e os morteiros levantam) e desancora;
##   R2 / botão esquerdo é o canhão: devagar e forte, de longe, andando ou ancorado (quase não desce: perto do
##   pé, ele passa por cima);
##   L2 / botão direito solta os morteiros, só ancorado: um tubo por vez, em arco até a mira, espalhando um pouco;
##   vazios, os seis tubos recarregam, e sem atirar por um instante eles voltam a encher um por vez.
## O enxame morde o andador enquanto ele é pilotado (ele entra nas presas, com o raio dele) e a vida é dele. △ / E
## de novo sai pela porta; sem vida, o robô ejeta sozinho e o andador fica destruído, parado (a sucata e o
## conserto ficam para depois). Enquanto pilota, o robô fica travado e escondido dentro dele: as armas dele não
## atiram (todas checam `travado`) e a câmera continua seguindo ele, que vai junto com o andador.

enum Estado { FORA, ENTRANDO, DENTRO, SAINDO }

const CHEGA_MIN := 0.7  # s: o robô vai até a frente da porta (enquanto o andador agacha e abre)
const CHEGA_VEL := 3.2  # m/s, indo até lá
const ENTRA := 0.8  # s: abaixado, da soleira até o banco
const FECHA := 0.9  # s: a porta fecha e o andador levanta
const SAI_ABRE := 0.7
const SAI_ROBO := 0.7
const SAI_FECHA := 0.7
const ATRAS := 0.9  # m para fora da soleira: onde o robô para antes de entrar e onde ele sai
const RODEIA := 0.6  # m além dos pés: o círculo por onde o robô contorna o andador até a porta
const AFASTA := 2.0  # `CameraVoo.afasta` pilotando: a câmera sobe e recua (1 é a da granada)
const ANCORA := Vector3(0, 0.75, 0.2)  # o robô escondido, no espaço do andador (a câmera segue ele)
const COR_BALA := Color(1.0, 0.72, 0.35)
const COLISAO := 0.95  # o raio do casco que esbarra nos prédios, muros, ninhos e pedras
const CASCO_ALTO := 1.9  # o meio dessas esferas, acima da origem
const CASCO_PONTAS := 0.7  # m à frente e atrás do meio: o casco de seis patas é comprido (doc §57), são duas
const COR_CANHAO := Color(1.0, 0.82, 0.5)
## O cerco com os morteiros de pé (ancorando ou ancorado): a torre vira até 155° para cada lado, e o cano não entra
## nos tubos atrás dela (de cima, ele passa a mais de 0,8 m do meio do caixote; doc §61). Deitados, ela dá a volta.
const CERCO_TORRE_LIMITE := 2.7

var jogo: Jogo
var andador: Andador  # a máquina (o `Andador` também faz o cerco)
var tipo := "andador"  # "andador" ou "cerco"
var nome := "andador"  # na tela
var vida_max := Num.ANDADOR_VIDA
var estado := Estado.FORA
var vida := Num.ANDADOR_VIDA
var destruido := false
var foguetes := Num.ANDADOR_FOGUETES
var recarga := 0.0  # s até as caixas encherem de novo
var _sem_foguete := 0.0  # s desde o último foguete (parado de atirar, as caixas enchem aos poucos)
var _repoe_t := 0.0
var mira := Vector3.INF  # o ponto mirado agora, no mundo
## O cerco: o canhão e os morteiros.
var canhao_espera := 0.0  # s até o canhão atirar de novo
var morteiros := Num.CERCO_MORTEIROS
var recarga_morteiros := 0.0  # s até os tubos encherem de novo
var _sem_morteiro := 0.0
var _repoe_morteiro_t := 0.0
var _espera_morteiro := 0.0
var _tubo := 0

## Os testes pilotam por aqui (`auto`), no lugar do controle.
var auto := false
var auto_comando := Vector2.ZERO
var auto_mira := Vector3.INF
var auto_metralha := false
var auto_foguete := false
var auto_canhao := false
var auto_morteiro := false

## As contagens (testes e doc).
var balas := 0
var acertos := 0
var mortos_bala := 0
var foguetes_soltos := 0
var mortos_foguete := 0
var pisoes := 0
var tiros_canhao := 0
var mortos_canhao := 0
var morteiros_soltos := 0
var mortos_morteiro := 0
var ancoragens := 0
var mortos_pisao := 0
var mordido := 0.0
var entradas := 0
var saidas := 0
var ejecoes := 0
var esbarroes := 0

var _t := 0.0
var _de := Vector3.ZERO  # onde o robô estava quando começou a entrar
var _chega := CHEGA_MIN
var _rota := PackedVector3Array()  # o caminho até a porta, no espaço do andador (`_rota_ate_porta`)
var _rota_m := 0.0  # o comprimento dele
var _camera_longe := false
var _gira := 0.0  # 0 a 1: a metralhadora pegando velocidade
var _espera_bala := 0.0
var _cano := 0
var _caixa := 0
var _espera_foguete := 0.0
var _voando: Array[Dictionary] = []  # os foguetes no ar
var _rumo := 0.0  # a torre no casco
var _pitch := 0.0
var _estrago_visto := 0.0
var _fumaca: CPUParticles3D
var _livre := Vector3.INF  # a última posição sem esbarrar
var _comecou_preso := false
var _esfera: SphereShape3D
var _perto := Num.ANDADOR_PERTO
var _torre_giro := Num.ANDADOR_TORRE_GIRO
var _pontas := CASCO_PONTAS
var _alto := CASCO_ALTO

static var _malha_foguete: Mesh
static var _malha_chama: Mesh
static var _malha_obus: Mesh


func montar(j: Jogo, qual := "andador") -> void:
	jogo = j
	tipo = qual
	process_priority = -1  # antes da câmera: a `afasta` daqui vale no mesmo quadro
	process_physics_priority = -1  # antes do robô (ele guarda a posição que a câmera segue)
	andador = Andador.new(tipo)
	andador.name = "Andador" if tipo == "andador" else "Cerco"
	andador.process_physics_priority = -2  # anda primeiro; depois a pilotagem lê onde ele ficou
	_esfera = SphereShape3D.new()
	_esfera.radius = COLISAO
	if tipo == "cerco":
		nome = "cerco"
		vida_max = Num.CERCO_VIDA
		andador.raio_presa = Num.CERCO_RAIO
		_perto = Num.CERCO_PERTO
		_torre_giro = Num.CERCO_TORRE_GIRO
		_pontas = 0.9  # o casco do cerco tem 3,7 m
		_alto = 1.6  # e é mais baixo
		_esfera.radius = 1.05
	else:
		andador.raio_presa = Num.ANDADOR_RAIO
	vida = vida_max
	add_child(andador)
	andador.mordido.connect(_mordido)
	andador.pisou.connect(_pisou)
	estacionar()


## Na vaga, inteiro e parado.
func estacionar() -> void:
	andador.global_transform = jogo.base.vaga_andador() if tipo == "andador" else jogo.base.vaga_cerco()
	andador.ancora = 0.0
	andador.comando = Vector2.ZERO
	andador.vel = Vector3.ZERO
	andador.giro = 0.0
	andador.agacha = 0.0
	andador.abrir(0.0)
	_rumo = 0.0
	_pitch = 0.0
	andador.mirar(0.0, 0.0)
	andador.cravar()


## Tentar de novo (`Jogo._restaurar`): o robô sai na hora, e o andador volta inteiro para a vaga.
func restaurar() -> void:
	for f in _voando:
		(f["no"] as Node3D).queue_free()
	_voando.clear()
	if estado != Estado.FORA:
		_soltar_robo(jogo.armadura.global_position, Armadura.Estado.CHAO, Vector3.ZERO)
	estado = Estado.FORA
	destruido = false
	vida = vida_max
	foguetes = Num.ANDADOR_FOGUETES
	recarga = 0.0
	morteiros = Num.CERCO_MORTEIROS
	recarga_morteiros = 0.0
	canhao_espera = 0.0
	_estrago_visto = 0.0
	andador.estragar(0.0, 0.0)
	_fumegar(false)
	estacionar()


func dentro() -> bool:
	return estado != Estado.FORA


## O robô pode entrar agora (a tela convida)?
func pode_entrar() -> bool:
	if estado != Estado.FORA or destruido or jogo.morto or jogo.drone.ativa or jogo.terminal.aberto:
		return false
	var a := jogo.armadura
	if a.estado != Armadura.Estado.CHAO or a.em_pane or a.travado or a.escaneando:
		return false
	return distancia_robo() <= _perto


## O robô até o meio da máquina, no chão.
func distancia_robo() -> float:
	var a := jogo.armadura
	return Vector2(a.global_position.x - andador.global_position.x, a.global_position.z - andador.global_position.z).length()


## △ / E: entra, ou sai. Devolve se fez alguma coisa.
func agir() -> bool:
	if pode_entrar():
		entrar()
		return true
	if estado == Estado.DENTRO:
		sair()
		return true
	return false


func entrar() -> void:
	var a := jogo.armadura
	estado = Estado.ENTRANDO
	_t = 0.0
	_de = a.global_position
	_rota = _rota_ate_porta(andador.global_transform.affine_inverse() * _de)
	_rota_m = 0.0
	for i in _rota.size() - 1:
		_rota_m += _rota[i].distance_to(_rota[i + 1])
	_chega = maxf(CHEGA_MIN, _rota_m / CHEGA_VEL)
	entradas += 1
	a.travado = true
	a.mirando = false
	a.postura = 0


func sair() -> void:
	if estado != Estado.DENTRO:
		return
	estado = Estado.SAINDO
	_t = 0.0
	saidas += 1


# ---------------------------------------------------------------- o quadro

func _process(_delta: float) -> void:
	# só quem está sendo pilotada mexe na câmera e na tela (a outra máquina não desliga o que esta ligou)
	if _camera_longe:
		CameraVoo.afasta = AFASTA  # o tiro do robô zera a cada quadro de física; aqui é depois dele
		HudTeste.so_mira = true


func _exit_tree() -> void:
	# os dois são estáticos: saindo da partida pilotando, o próximo jogo não pode começar com eles
	if _camera_longe:
		HudTeste.so_mira = false
		CameraVoo.afasta = 0.0


func _physics_process(delta: float) -> void:
	if jogo == null or delta <= 0.0:
		return
	_voar(delta)
	_esbarrar()
	match estado:
		Estado.ENTRANDO:
			_entrando(delta)
		Estado.DENTRO:
			_pilotando(delta)
		Estado.SAINDO:
			_saindo(delta)
		_:
			andador.comando = Vector2.ZERO
			andador.girar_canos(0.0, delta)
	canhao_espera = maxf(0.0, canhao_espera - delta)
	_recarregar_morteiros(delta)
	if recarga > 0.0:
		recarga -= delta
		if recarga <= 0.0:
			recarga = 0.0
			foguetes = Num.ANDADOR_FOGUETES
	# sem atirar por um instante, as caixas pela metade enchem um foguete por vez (antes só enchiam vazias)
	_sem_foguete += delta
	if recarga <= 0.0 and foguetes < Num.ANDADOR_FOGUETES and _sem_foguete >= Num.ANDADOR_REPOE_APOS:
		_repoe_t += delta
		if _repoe_t >= Num.ANDADOR_REPOE:
			_repoe_t = 0.0
			foguetes += 1
	else:
		_repoe_t = 0.0


func _entrando(delta: float) -> void:
	var a := jogo.armadura
	if jogo.morto:
		# caiu no caminho (o enxame ainda morde o robô até ele entrar): desiste
		_soltar_robo(a.global_position, a.estado, a.velocity)
		estado = Estado.FORA
		andador.agacha = 0.0
		andador.abrir(0.0)
		return
	_t += delta
	andador.comando = Vector2.ZERO
	var t1 := _chega
	var t2 := t1 + ENTRA
	var antes := a.global_position
	var p: Vector3
	if _t < t2:
		andador.agacha = 1.0
		andador.abrir(smoothstep(0.0, CHEGA_MIN, _t))
	if _t < t1:
		var k := clampf(_t / t1, 0.0, 1.0)
		p = andador.global_transform * _na_rota(k * k * (3.0 - 2.0 * k) * _rota_m)
		p.y = TerrenoTeste.altura_rapida(p.x, p.z)
		a.postura = 0
		_virar_robo(_para_dentro() if p.distance_to(_fora()) < 0.3 else p - antes)
	elif _t < t2:
		var k := (_t - t1) / ENTRA
		a.postura = 1
		p = _fora().lerp(_soleira(), smoothstep(0.0, 1.0, k / 0.45)) if k < 0.45 else _soleira().lerp(_banco(), smoothstep(0.0, 1.0, (k - 0.45) / 0.55))
		_virar_robo(_para_dentro())
	else:
		if a.visible:
			_esconder_robo()
		andador.agacha = 0.0
		andador.abrir(1.0 - smoothstep(t2, t2 + FECHA * 0.7, _t))
		p = _ancora()
		if _t >= t2 + FECHA:
			estado = Estado.DENTRO
	a.global_position = p
	a.velocity = (p - antes) / delta if a.visible else andador.vel


func _pilotando(delta: float) -> void:
	var a := jogo.armadura
	andador.comando = auto_comando if auto else Input.get_vector("esquerda", "direita", "tras", "frente")
	_mirar(delta)
	if tipo == "cerco":
		if not auto and Input.is_action_just_pressed("pular"):
			ancorar(andador.ancora < 0.5)
		_canhao()
		_morteiros(delta)
	else:
		_metralha(delta)
		_foguetes(delta)
	a.global_position = _ancora()
	a.velocity = andador.vel


func _saindo(delta: float) -> void:
	var a := jogo.armadura
	_t += delta
	andador.comando = Vector2.ZERO
	andador.girar_canos(0.0, delta)
	var t1 := SAI_ABRE
	var t2 := t1 + SAI_ROBO
	var t3 := t2 + SAI_FECHA
	if _t < t1:
		andador.agacha = 1.0
		andador.abrir(smoothstep(0.0, t1, _t))
		a.global_position = _ancora()
		a.velocity = andador.vel
	elif _t < t2:
		andador.abrir(1.0)
		if not a.visible:
			a.visible = true
			a.postura = 1
		var antes := a.global_position
		var k := (_t - t1) / SAI_ROBO
		var p := _banco().lerp(_soleira(), smoothstep(0.0, 1.0, k / 0.5)) if k < 0.5 else _soleira().lerp(_fora(), smoothstep(0.0, 1.0, (k - 0.5) / 0.5))
		a.global_position = p
		a.velocity = (p - antes) / delta
		_virar_robo(-_para_dentro())
	else:
		if a.travado:
			_soltar_robo(_fora(), Armadura.Estado.CHAO, Vector3.ZERO)
		andador.agacha = 0.0
		andador.abrir(1.0 - smoothstep(t2, t3, _t))
		if _t >= t3:
			andador.abrir(0.0)
			estado = Estado.FORA


# ---------------------------------------------------------------- o robô entrando e saindo

## Na frente da porta, por fora, no chão (no mundo).
func _fora() -> Vector3:
	var p := andador.global_transform * Vector3(0, 0, andador.soleira.z + andador.entrada * ATRAS)
	p.y = TerrenoTeste.altura_rapida(p.x, p.z)
	return p


## A soleira da porta, onde ela estiver (o casco agacha, inclina e sobe com os pés).
func _soleira() -> Vector3:
	return andador.casco.global_transform * (andador.soleira - Vector3(0, andador.casco_y, 0))


func _banco() -> Vector3:
	return andador.casco.global_transform * andador.banco


func _ancora() -> Vector3:
	return andador.global_transform * ANCORA


## Para onde o robô olha entrando: de fora da porta para dentro do andador.
func _para_dentro() -> Vector3:
	return -andador.global_basis.z * andador.entrada


## O caminho do robô até a frente da porta, no espaço do andador (no chão): reto se ele já está do lado dela; se
## não, ele vai até um círculo por fora dos pés (abertos, se o cerco está ancorado), contorna por ele (pelo lado
## mais curto) e chega.
func _rota_ate_porta(de: Vector3) -> PackedVector3Array:
	var fora := Vector3(0, 0, andador.soleira.z + andador.entrada * ATRAS)
	var r := PackedVector3Array([Vector3(de.x, 0, de.z)])
	var a0 := atan2(de.x, de.z)
	var da := wrapf(atan2(fora.x, fora.z) - a0, -PI, PI)
	if absf(da) > 0.7:
		var raio := andador.raio_pes_agora() + RODEIA
		var n := ceili(absf(da) / 0.25)
		for i in n + 1:
			var ang := a0 + da * i / n
			r.append(Vector3(sin(ang), 0, cos(ang)) * raio)
	r.append(fora)
	return r


## O ponto a `s` m do começo do caminho (no espaço do andador).
func _na_rota(s: float) -> Vector3:
	for i in _rota.size() - 1:
		var l := _rota[i].distance_to(_rota[i + 1])
		if s <= l or i == _rota.size() - 2:
			return _rota[i].lerp(_rota[i + 1], clampf(s / maxf(l, 0.001), 0.0, 1.0))
		s -= l
	return _rota[_rota.size() - 1]


func _virar_robo(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length() > 0.01:
		jogo.armadura.visual.yaw_forcado = atan2(-dir.x, -dir.z)


func _esconder_robo() -> void:
	var a := jogo.armadura
	a.visible = false
	a.postura = 0
	a.velocity = Vector3.ZERO
	jogo.enxame.soltar_grudados()
	jogo.enxame.robo_ativo = false
	andador.presa_ativa = true
	_camera_longe = true


## O robô volta a ser dele: no chão (ou no ar, ejetado), destravado, e o enxame volta a vir nele.
func _soltar_robo(onde: Vector3, como: int, vel: Vector3) -> void:
	var a := jogo.armadura
	a.visible = true
	a.postura = 0
	a.visual.yaw_forcado = NAN
	a.travado = false
	a.teleportar(onde + Vector3(0, 0.05, 0), como, vel)
	jogo.enxame.robo_ativo = not jogo.morto
	andador.presa_ativa = false
	if _camera_longe:
		HudTeste.so_mira = false
		CameraVoo.afasta = 0.0
	_camera_longe = false


# ---------------------------------------------------------------- a mira e as armas

## O ponto no meio da tela: o chão, um prédio ou o primeiro inseto na linha (os que estão entre a câmera e o
## andador não contam).
func _ponto_mirado() -> Vector3:
	var cam := jogo.camera
	var de := cam.global_position
	var dir := cam.mira()
	var ate := de + dir * 160.0
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1 | 2, [jogo.armadura.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var fim: Vector3 = ate if hit.is_empty() else hit["position"]
	var sim := _sim()
	if sim != null:
		var de_andador := de + dir * maxf(0.0, (andador.global_position - de).dot(dir))
		var inseto: Vector3 = sim.primeiro(de_andador, fim, 0.2)
		if inseto.is_finite():
			fim = inseto
	return fim


## A torre segue a mira devagar (é pesada); as armas sobem e descem até ela.
func _mirar(delta: float) -> void:
	mira = auto_mira if auto else _ponto_mirado()
	if not mira.is_finite():
		return
	var l := andador.casco.global_transform.affine_inverse() * mira - andador.torre.position
	if tipo == "cerco" and (andador.ancora > 0.5 or andador.morteiros.rotation.x > 0.05):
		# sem passar pelas costas: vai pelo lado de dentro do limite até o rumo mais perto que ele deixa
		var quer := wrapf(atan2(-l.x, -l.z), -PI, PI) if Vector2(l.x, l.z).length() > 0.5 else wrapf(_rumo, -PI, PI)
		_rumo = move_toward(wrapf(_rumo, -PI, PI), clampf(quer, -CERCO_TORRE_LIMITE, CERCO_TORRE_LIMITE), _torre_giro * delta)
	elif Vector2(l.x, l.z).length() > 0.5:
		_rumo = rotate_toward(_rumo, atan2(-l.x, -l.z), _torre_giro * delta)
	var g := Vector3.ZERO
	for arma in andador.armas:
		g += arma.global_position / andador.armas.size()
	var d := mira - g
	_pitch = move_toward(_pitch, atan2(d.y, Vector2(d.x, d.z).length()), 1.8 * delta)
	andador.mirar(_rumo, _pitch)


func _metralha(delta: float) -> void:
	var quer := auto_metralha if auto else Input.is_action_pressed("atirar")
	_gira = move_toward(_gira, 1.0 if quer else 0.0, delta / Num.ANDADOR_GIRA)
	andador.girar_canos(30.0 if quer else 0.0, delta)
	_espera_bala -= delta
	if not quer or _gira < 1.0:
		_espera_bala = maxf(_espera_bala, 0.0)
		return
	while _espera_bala <= 0.0:
		_bala()
		_espera_bala += 1.0 / Num.ANDADOR_CADENCIA


## Uma bala de um dos canos (eles se revezam): vai da boca para a mira (ou reto pelo cano, se a mira está fora do
## que a torre já alcançou), para no primeiro inseto ou no que for sólido.
func _bala() -> void:
	var k := _cano
	_cano = 1 - _cano
	var de := andador.ponta(k)
	var cano := andador.rumo_cano(k)
	var dir := (mira - de).normalized() if mira.is_finite() else cano
	if dir.dot(cano) < 0.96:
		dir = cano
	dir = (dir + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.012).normalized()
	var fim := de + dir * Num.ANDADOR_ALCANCE
	var q := PhysicsRayQueryParameters3D.create(de, fim, 1 | 2, [jogo.armadura.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		fim = hit["position"]
	var sim := _sim()
	var r: Dictionary = sim.segmento(de, fim + dir * 0.3, 0.22, Num.ANDADOR_DANO) if sim != null else {}
	var ponto: Vector3 = r.get("ponto", fim)
	EfeitosTiro.risco(self, de, ponto, COR_BALA, 0.5)
	EfeitosTiro.clarao_metralha(self, de, dir, 1.35)
	if balas % 2 == 0:
		EfeitosTiro.fumaca_boca(self, de, dir, 0.8)
	if r.has("ponto"):
		acertos += 1
		if bool(r.get("morreu", false)):
			mortos_bala += 1
	elif not hit.is_empty():
		Visceral.bateu(self, fim, dir)  # no chão ou no muro: a terra, as faíscas e a marca (doc §49)
	SonsJogo.acerto(self, r, de)  # na carne: a gosma sai de dentro dela (doc §49)
	_capsula(k)
	Som.toque3d(self, Som.variacao("metralha", 3), de, -2.0, 16.0, 180.0)
	balas += 1
	jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.05)


## A cápsula sai pelo lado de fora de cada arma, para o lado e para cima, girando.
func _capsula(k: int) -> void:
	var c := Capsulas.da_cena(self, jogo.base.altura)
	if c == null:
		return
	var s := -1.0 if k == 0 else 1.0
	var arma := andador.armas[k]
	var b := arma.global_basis
	c.lancar(arma.to_global(Vector3(s * 0.16, 0.06, -0.12)), b * Vector3(s * randf_range(2.0, 3.2), randf_range(1.4, 2.4), randf_range(-0.4, 0.6)))


func _foguetes(delta: float) -> void:
	_espera_foguete -= delta
	var quer := auto_foguete if auto else Input.is_action_pressed("mirar")
	if not quer or foguetes <= 0 or recarga > 0.0 or _espera_foguete > 0.0:
		return
	_lancar()
	_espera_foguete = Num.ANDADOR_FOGUETE_ESPERA
	if foguetes <= 0:
		recarga = Num.ANDADOR_RECARGA


## Um foguete de uma das caixas (elas se revezam): sai para a frente e um pouco para cima e faz a curva até a mira.
func _lancar() -> void:
	var k := _caixa
	_caixa = 1 - _caixa
	var n := ((Num.ANDADOR_FOGUETES - foguetes) / 2) % 6
	foguetes -= 1
	foguetes_soltos += 1
	_sem_foguete = 0.0
	var de := andador.boca_foguete(k, n)
	var frente := -andador.foguetes[k].global_basis.z.normalized()
	var alvo := mira if mira.is_finite() else de + frente * 60.0
	var dist := de.distance_to(alvo)
	var lance := (frente + Vector3.UP * 0.35).normalized()
	var meio := de + lance * clampf(dist * 0.35, 3.0, 14.0)
	var corpo := _corpo_foguete()
	add_child(corpo)
	corpo.global_position = de
	_voando.append({"no": corpo, "de": de, "meio": meio, "fim": alvo, "t": 0.0, "dur": maxf(0.3, (dist + 4.0) / Num.ANDADOR_FOGUETE_VEL), "pos": de})
	EfeitosTiro.clarao(self, de, frente, 0.7, "muzzle_01", Color(1.0, 0.7, 0.35))
	EfeitosTiro.fumaca_boca(self, de, frente, 1.6)
	Som.toque3d(self, "missil_sai", de, -2.0, 12.0, 150.0)
	jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.12)


## O cerco: ancora (as patas abrem, o casco desce e os morteiros levantam) ou desancora.
func ancorar(sim: bool) -> void:
	if tipo != "cerco" or (andador.ancora > 0.5) == sim:
		return
	andador.ancora = 1.0 if sim else 0.0
	if sim:
		ancoragens += 1
	Som.toque3d(self, "trava", andador.casco.global_position, -2.0, 10.0, 90.0)
	jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.08)


## O canhão do cerco: um tiro a cada `CERCO_CANHAO_ESPERA` s. A granada vai reta da boca para a mira (ou reto pelo
## cano, se a mira está fora do que ele alcança: perto do pé, mais baixo do que ele desce) e estoura no primeiro
## inseto ou no que for sólido.
func _canhao() -> void:
	var quer := auto_canhao if auto else Input.is_action_pressed("atirar")
	if not quer or canhao_espera > 0.0:
		return
	canhao_espera = Num.CERCO_CANHAO_ESPERA
	tiros_canhao += 1
	var de := andador.boca_canhao()
	var cano := andador.rumo_canhao()
	var dir := (mira - de).normalized() if mira.is_finite() else cano
	if dir.dot(cano) < 0.97:
		dir = cano
	var dist := Num.CERCO_CANHAO_ALCANCE
	if mira.is_finite() and dir != cano:
		dist = minf(dist, de.distance_to(mira) + 2.0)  # passa um pouco da mira: o que estiver lá é atingido
	var fim := de + dir * dist
	var corpo := _corpo_obus(1.0)
	add_child(corpo)
	corpo.global_position = de
	_voando.append({"no": corpo, "de": de, "meio": de.lerp(fim, 0.5), "fim": fim, "t": 0.0, "dur": maxf(0.05, dist / Num.CERCO_CANHAO_VEL), "pos": de, "tipo": "canhao"})
	EfeitosTiro.clarao(self, de, dir, 1.6, "muzzle_01", Color(1.0, 0.75, 0.4))
	EfeitosTiro.fumaca_boca(self, de, dir, 2.6)
	EfeitosTiro.fumaca_boca(self, de - dir * 1.2, Vector3.UP, 1.4)
	Som.toque3d(self, "canhao_tiro", de, 4.0, 24.0, 260.0)
	jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.35)


## Os morteiros do cerco, só ancorado: segurando, sai um tubo a cada `CERCO_MORTEIRO_ESPERA` s, em arco alto até
## a mira (entre o mínimo e o máximo do alcance), espalhando em volta dela.
func _morteiros(delta: float) -> void:
	_espera_morteiro -= delta
	var quer := auto_morteiro if auto else Input.is_action_pressed("mirar")
	if not quer or not andador.ancorado() or morteiros <= 0 or recarga_morteiros > 0.0 or _espera_morteiro > 0.0:
		return
	_espera_morteiro = Num.CERCO_MORTEIRO_ESPERA
	var n := _tubo
	_tubo = (_tubo + 1) % Num.CERCO_MORTEIROS
	morteiros -= 1
	morteiros_soltos += 1
	_sem_morteiro = 0.0
	if morteiros <= 0:
		recarga_morteiros = Num.CERCO_MORTEIRO_RECARGA
	var de := andador.boca_morteiro(n)
	var meio_c := andador.global_position
	var alvo := mira if mira.is_finite() else meio_c - andador.global_basis.z * 60.0
	var plano := Vector2(alvo.x - meio_c.x, alvo.z - meio_c.z)
	var longe := clampf(plano.length(), Num.CERCO_MORTEIRO_MIN, Num.CERCO_MORTEIRO_MAX)
	plano = (plano.normalized() if plano.length() > 0.01 else Vector2(-andador.global_basis.z.x, -andador.global_basis.z.z).normalized()) * longe
	var ang := randf() * TAU
	plano += Vector2(cos(ang), sin(ang)) * sqrt(randf()) * Num.CERCO_MORTEIRO_ESPALHA
	var fim := Vector3(meio_c.x + plano.x, 0.0, meio_c.z + plano.y)
	fim.y = TerrenoTeste.altura_rapida(fim.x, fim.z)
	var dist := Vector2(fim.x - de.x, fim.z - de.z).length()
	var topo := clampf(dist * 0.55, 14.0, 55.0)  # quanto o arco sobe acima da linha (o dobro do controle da curva)
	var meio := de.lerp(fim, 0.5) + Vector3.UP * topo * 2.0
	var corpo := _corpo_obus(0.85)
	add_child(corpo)
	corpo.global_position = de
	_voando.append({"no": corpo, "de": de, "meio": meio, "fim": fim, "t": 0.0, "dur": 1.6 + dist / 45.0, "pos": de, "tipo": "morteiro"})
	var sai := andador.rumo_morteiros()
	EfeitosTiro.clarao(self, de, sai, 0.9, "muzzle_01", Color(1.0, 0.7, 0.35))
	EfeitosTiro.fumaca_boca(self, de, sai, 1.8)
	Som.toque3d(self, "morteiro", de, 0.0, 16.0, 200.0)
	jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.15)


## Vazios, os tubos recarregam inteiros; pela metade e sem atirar por um instante, enchem um por vez.
func _recarregar_morteiros(delta: float) -> void:
	if tipo != "cerco":
		return
	if recarga_morteiros > 0.0:
		recarga_morteiros -= delta
		if recarga_morteiros <= 0.0:
			recarga_morteiros = 0.0
			morteiros = Num.CERCO_MORTEIROS
		return
	_sem_morteiro += delta
	if morteiros < Num.CERCO_MORTEIROS and _sem_morteiro >= Num.CERCO_MORTEIRO_REPOE_APOS:
		_repoe_morteiro_t += delta
		if _repoe_morteiro_t >= Num.CERCO_MORTEIRO_REPOE:
			_repoe_morteiro_t = 0.0
			morteiros += 1
	else:
		_repoe_morteiro_t = 0.0


func _voar(delta: float) -> void:
	if _voando.is_empty():
		return
	var sim := _sim()
	var espaco := get_world_3d().direct_space_state
	for f in _voando.duplicate():
		var no := f["no"] as Node3D
		f["t"] = float(f["t"]) + delta / float(f["dur"])
		var k := minf(1.0, float(f["t"]))
		var de: Vector3 = f["de"]
		var meio: Vector3 = f["meio"]
		var fim: Vector3 = f["fim"]
		var p := de.lerp(meio, k).lerp(meio.lerp(fim, k), k)
		var antes: Vector3 = f["pos"]
		var bate := Vector3.INF
		if sim != null:
			bate = sim.primeiro(antes, p, 0.35)
		var q := PhysicsRayQueryParameters3D.create(antes, p, 1 | 2, [jogo.armadura.get_rid()])
		var hit := espaco.intersect_ray(q)
		if not hit.is_empty() and (not bate.is_finite() or antes.distance_to(hit["position"]) < antes.distance_to(bate)):
			bate = hit["position"]
		if bate.is_finite() or k >= 1.0:
			_voando.erase(f)
			no.queue_free()
			_estourar(bate if bate.is_finite() else p, String(f.get("tipo", "foguete")))
			continue
		var para := p - antes
		if para.length() > 0.001 and absf(para.normalized().y) < 0.995:
			no.look_at_from_position(p, p + para, Vector3.UP)
		else:
			no.global_position = p
		f["pos"] = p


## O estouro de um foguete, de uma granada do canhão ou de um morteiro (cada um com a área e o dano dele).
func _estourar(p: Vector3, qual := "foguete") -> void:
	var area := Num.ANDADOR_FOGUETE_AREA
	var dano := Num.ANDADOR_FOGUETE_DANO
	if qual == "canhao":
		area = Num.CERCO_CANHAO_AREA
		dano = Num.CERCO_CANHAO_DANO
	elif qual == "morteiro":
		area = Num.CERCO_MORTEIRO_AREA
		dano = Num.CERCO_MORTEIRO_DANO
	var n := 0
	var sim := _sim()
	if sim != null:
		n = int(sim.area(p, area, dano))
	match qual:
		"canhao":
			mortos_canhao += n
		"morteiro":
			mortos_morteiro += n
		_:
			mortos_foguete += n
	SonsJogo.mortes(self, p, n)
	EfeitosTiro.explosao(self, p, area * 0.75)
	Visceral.cratera(self, p, area)
	Som.toque3d(self, Som.variacao("explosao", 2), p, 3.0 if qual == "foguete" else 5.0, 20.0, 240.0)
	get_tree().call_group("bichos", "assustar", p)
	var a := jogo.armadura
	a.tremor = maxf(a.tremor, clampf(0.9 - a.global_position.distance_to(p) * 0.03, 0.0, 0.6))


## O pé que cai crava no chão e esmaga o que estiver embaixo; um baque grave e a poeira.
func _pisou(_pata: String, onde: Vector3) -> void:
	pisoes += 1
	var chao := Vector3(onde.x, TerrenoTeste.altura_rapida(onde.x, onde.z), onde.z)
	var sim := _sim()
	if sim != null:
		var n := int(sim.area(chao, Num.ANDADOR_PISAO_RAIO, Num.ANDADOR_PISAO_DANO))
		if n > 0:
			mortos_pisao += n
			SonsJogo.mortes(self, chao, n)
	var s := Som.toque3d(self, "pouso_pesado", chao, -8.0, 9.0, 80.0)
	if s:
		s.pitch_scale = randf_range(0.55, 0.68)
	EfeitosTiro.fumaca_boca(self, chao + Vector3.UP * 0.05, Vector3.UP, 1.5)
	if estado == Estado.DENTRO:
		jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.06)


# ---------------------------------------------------------------- a vida

func _mordido(dano: float) -> void:
	if destruido or not andador.presa_ativa:
		return
	vida -= dano
	mordido += dano
	jogo.hud_jogo.mordida(dano * 0.5)
	var e := 0.85 * (1.0 - clampf(vida / vida_max, 0.0, 1.0))
	if e - _estrago_visto > 0.04:
		_estrago_visto = e
		andador.estragar(e)
	_fumegar(vida < vida_max * 0.3)
	if vida <= 0.0:
		_destruir()


## Sem vida: um estouro no casco, a porta voa aberta e o robô é jogado para fora dela e para cima. O andador fica
## onde está, agachado, queimado e soltando fumaça.
func _destruir() -> void:
	vida = 0.0
	destruido = true
	ejecoes += 1
	andador.comando = Vector2.ZERO
	andador.agacha = 1.0
	andador.abrir(1.0)
	andador.estragar(0.95, 0.6)
	andador.presa_ativa = false
	_fumegar(true)
	var meio := andador.casco.global_position
	EfeitosTiro.explosao(self, meio, 2.2)
	Som.toque3d(self, Som.variacao("explosao", 2), meio, 4.0, 20.0, 240.0)
	var fora := andador.global_basis.z.normalized() * andador.entrada
	var de := _soleira() + fora * 0.7 + Vector3.UP * 0.4
	estado = Estado.FORA
	_soltar_robo(de, Armadura.Estado.AR, fora * 5.5 + Vector3.UP * 6.5)
	jogo.hud_jogo.noticia(nome + " destruído", "o robô ejetou pela " + ("capota" if tipo == "andador" else "escotilha"))


func _fumegar(liga: bool) -> void:
	if not liga:
		if _fumaca:
			_fumaca.emitting = false
		return
	if _fumaca == null:
		_fumaca = CPUParticles3D.new()
		_fumaca.amount = 26
		_fumaca.lifetime = 3.2
		_fumaca.local_coords = false
		_fumaca.direction = Vector3.UP
		_fumaca.spread = 18.0
		_fumaca.initial_velocity_min = 0.8
		_fumaca.initial_velocity_max = 1.6
		_fumaca.gravity = Vector3(0.3, 0.6, 0.0)
		_fumaca.angle_max = 360.0
		_fumaca.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_fumaca.emission_sphere_radius = 0.5
		var curva := Curve.new()
		curva.add_point(Vector2(0, 0.4))
		curva.add_point(Vector2(1, 1.0))
		_fumaca.scale_amount_curve = curva
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.2, 0.19, 0.19, 0.0), Color(0.16, 0.15, 0.15, 0.75), Color(0.3, 0.3, 0.31, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
		_fumaca.color_ramp = g
		var q := QuadMesh.new()
		q.size = Vector2(1.4, 1.4)
		q.material = EfeitosTiro.mat("smoke_07", Color(1, 1, 1, 1), false, true)
		_fumaca.mesh = q
		_fumaca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		andador.casco.add_child(_fumaca)
		_fumaca.position = Vector3(0, 0.6, 0.2)
	_fumaca.emitting = true


# ---------------------------------------------------------------- o mundo em volta

## A serra (o sinal do módulo não passa dela, doc §31) e o que for sólido (prédios, muros, ninhos e pedras): o
## andador não atravessa; esbarrando, ele para ali.
func _esbarrar() -> void:
	var p := andador.global_position
	var r := Vector2(p.x, p.z).length()
	if r > Mundo.SERRA_R - Mundo.SERRA_VAR - 20.0:
		var lim := TerrenoTeste.mundo().limite(p.x, p.z)
		if r > lim:
			andador.global_position = Vector3(p.x / r * lim, p.y, p.z / r * lim)
			andador.vel = Vector3.ZERO
			p = andador.global_position
	if estado == Estado.FORA:
		_livre = Vector3.INF
		return
	if not _livre.is_finite():
		_livre = p
		_comecou_preso = _bate(p)  # já encostado em algo: deixa sair dali antes de voltar a esbarrar
		return
	if _bate(p):
		if not _comecou_preso:
			esbarroes += 1
			andador.global_position = Vector3(_livre.x, p.y, _livre.z)
			andador.vel = Vector3.ZERO
			return
	else:
		_comecou_preso = false
	_livre = p


func _bate(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _esfera
	q.collision_mask = 1 | 2
	q.exclude = [jogo.armadura.get_rid()]
	var frente := -andador.global_basis.z
	for ponta in [-_pontas, _pontas]:
		q.transform = Transform3D(Basis(), p + Vector3.UP * _alto + frente * ponta)
		for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
			var c: Object = h.get("collider")
			if c == null or c.is_class("Terrain3D"):
				continue  # o chão
			return true
	return false


func _sim() -> Object:
	if jogo.enxame == null or jogo.enxame.sim == null:
		return null
	return jogo.enxame.sim


## A granada do canhão e o morteiro do cerco: uma ogiva escura com o brilho atrás, deixando fumaça.
func _corpo_obus(escala: float) -> Node3D:
	if _malha_obus == null:
		var c := CapsuleMesh.new()
		c.radius = 0.08
		c.height = 0.42
		c.radial_segments = 10
		c.rings = 2
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.22, 0.22, 0.23)
		m.metallic = 0.7
		m.roughness = 0.35
		c.material = m
		_malha_obus = c
	if _malha_chama == null:
		_corpo_foguete().free()  # monta a chama (e o foguete) uma vez
	var no := Node3D.new()
	var ogiva := MeshInstance3D.new()
	ogiva.mesh = _malha_obus
	ogiva.rotation.x = -PI * 0.5
	no.add_child(ogiva)
	var brilho := MeshInstance3D.new()
	brilho.mesh = _malha_chama
	brilho.position = Vector3(0, 0, 0.24)
	brilho.scale = Vector3.ONE * 0.7
	brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(brilho)
	no.scale = Vector3.ONE * escala
	EfeitosTiro.rastro_fumaca(no)
	return no


## O foguete: um tubo cinza com a ponta laranja e o fogo atrás, deixando fumaça.
func _corpo_foguete() -> Node3D:
	if _malha_foguete == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.045
		c.bottom_radius = 0.06
		c.height = 0.65
		c.radial_segments = 8
		c.rings = 1
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.55, 0.57)
		m.metallic = 0.6
		m.roughness = 0.4
		c.material = m
		_malha_foguete = c
		var s := SphereMesh.new()
		s.radius = 0.1
		s.height = 0.28
		s.radial_segments = 8
		s.rings = 4
		s.material = Acabamento.luz(Color(1.0, 0.6, 0.2), 6.0)
		_malha_chama = s
	var no := Node3D.new()
	var tubo := MeshInstance3D.new()
	tubo.mesh = _malha_foguete
	tubo.rotation.x = -PI * 0.5  # o cilindro em pé deita no eixo z
	no.add_child(tubo)
	var chama := MeshInstance3D.new()
	chama.mesh = _malha_chama
	chama.position = Vector3(0, 0, 0.38)
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(chama)
	EfeitosTiro.rastro_fumaca(no)
	return no
