class_name Pilotagem
extends Node3D
## A máquina pilotável da sonda (relatório §149): o andador de seis patas (doc §50), o corpo da `ModoSonda`. Ele
## nasce na vaga ao lado do módulo com o robô já dentro (`entrar_ja`), escondido e travado: as armas do robô não
## atiram (todas checam `travado`) e a câmera segue ele, que vai junto com o andador. Pilotando:
##   o analógico esquerdo / WASD anda (`Andador.comando`, como um tanque);
##   a mira (mouse / analógico direito) gira a torre e as armas, à parte do casco;
##   R2 / botão esquerdo é a metralhadora (os canos giram antes da primeira bala; ela esquenta e, fervendo, para);
##   R1 / G solta os foguetes, um de cada caixa por vez; vazias, as caixas recarregam, e sem atirar por um instante
##   elas voltam a encher um foguete por vez (doc §52);
##   □ / X é a pancada (doc §67); com a marcha de corrida (`Andador.vel_potencia`), ele corre;
##   os pés esmagam os insetos embaixo deles (o sinal `pisou`).
## O enxame morde o andador (ele entra nas presas, com o raio dele) e a vida é dele. Sem vida, ele vira sucata onde
## caiu (agachado, queimado, soltando fumaça e faísca) e avisa a `ModoSonda` (`destruida`). As granadas do canhão e
## os morteiros das armas da sonda voam e estouram por aqui (`lancar_obus`).

enum Estado { FORA, DENTRO }

## Sem vida, a máquina vira sucata com o robô dentro, e avisa a `ModoSonda` aqui.
signal destruida
## A munição contada da sonda acabou (relatório §157): "metralhadora" ou "foguetes".
signal sem_municao(arma: String)

const AFASTA := 2.0  # `CameraVoo.afasta` pilotando: a câmera sobe e recua (1 é a da granada)
const ANCORA := Vector3(0, 0.75, 0.2)  # o robô escondido, no espaço do andador (a câmera segue ele)
const COR_BALA := Color(1.0, 0.72, 0.35)
const COLISAO := 0.95  # o raio do casco que esbarra nos prédios, muros, ninhos e pedras
const CASCO_ALTO := 1.9  # o meio dessas esferas, acima da origem
const CASCO_PONTAS := 0.7  # m à frente e atrás do meio: o casco de seis patas é comprido (doc §57), são duas

var jogo: Jogo
var andador: Andador  # a máquina
var nome := "andador"  # na tela
var vida_max := Num.ANDADOR_VIDA
var estado := Estado.FORA
var vida := Num.ANDADOR_VIDA
var destruido := false
var foguetes := Num.ANDADOR_FOGUETES
var sem_foguetes := false  # a sonda sem a melhoria dos foguetes (relatório §149): as caixas não saem
var recarga := 0.0  # s até as caixas encherem de novo
var _sem_foguete := 0.0  # s desde o último foguete (parado de atirar, as caixas enchem aos poucos)
var _repoe_t := 0.0
## A munição contada (relatório §157): o estoque, reposto pelos drones de manutenção (`SondaArmas`); -1 é sem fim.
var balas_estoque := -1  # a metralhadora (as duas somam no mesmo cofre)
var reserva_foguetes := -1  # além dos que estão nas caixas
var mira := Vector3.INF  # o ponto mirado agora, no mundo

## Os testes pilotam por aqui (`auto`), no lugar do controle.
var auto := false
var auto_comando := Vector2.ZERO
var auto_mira := Vector3.INF
var auto_metralha := false
var auto_foguete := false

## As contagens (testes e doc).
var balas := 0
var acertos := 0
var mortos_bala := 0
var foguetes_soltos := 0
var mortos_foguete := 0
var pisoes := 0
var tiros_canhao := 0  # (as armas da sonda contam aqui o canhão e o morteiro delas)
var mortos_canhao := 0
var morteiros_soltos := 0
var mortos_morteiro := 0
var mortos_pisao := 0
var mordido := 0.0
var esbarroes := 0

var _camera_longe := false
var _gira := 0.0  # 0 a 1: a metralhadora pegando velocidade
## O calor da metralhadora (doc §95): 0 a 1. Cheia, ferve e para até esfriar (`Num.METRALHA_*`).
var calor := 0.0
var fervendo := false
var fervidas := 0  # testes: as vezes que ferveu
var _sem_bala := 0.0  # s desde a última bala
var _fogo := false  # neste quadro a metralhadora atira (o laço do som toca)
var _som_fogo: AudioStreamPlayer3D  # o miolo do som contínuo (doc §95)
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
var _faisca_t := 0.0
var _motor: AudioStreamPlayer3D  # o ronco da máquina pilotada (doc §66)
var _servo: AudioStreamPlayer3D  # a torre girando
var _rumo_antes := 0.0
var _sons_feitos := false
## A marcha de corrida (relatório §151): o motor no máximo.
var potencias := 0  # testes: as vezes que foi ao máximo
var auto_potencia := false  # testes: segura o Shift
var _no_maximo := false
var pancada_espera := 0.0  # s até a próxima pancada (□ / X, doc §67)
var pancadas := 0  # testes
var mortos_pancada := 0  # testes
var jogados_pancada := 0  # testes: os que estavam em volta e voaram para fora
var auto_pancada := false  # testes: pede uma pancada (fica pedindo até sair)
var _pancada_t := -1.0  # s desde o começo da pancada (< 0: nenhuma)
var _pontos_colisao: Array[Vector3] = []  # os meios das esferas do casco, no espaço da máquina

static var _malha_foguete: Mesh
static var _malha_chama: Mesh
static var _malha_obus: Mesh


func montar(j: Jogo) -> void:
	jogo = j
	process_priority = -1  # antes da câmera: a `afasta` daqui vale no mesmo quadro
	process_physics_priority = -1  # antes do robô (ele guarda a posição que a câmera segue)
	andador = Andador.new()
	andador.name = "Andador"
	andador.process_physics_priority = -2  # anda primeiro; depois a pilotagem lê onde ele ficou
	_esfera = SphereShape3D.new()
	_esfera.radius = COLISAO
	andador.raio_presa = Num.ANDADOR_RAIO
	_pontos_colisao = [Vector3(0, CASCO_ALTO, -CASCO_PONTAS), Vector3(0, CASCO_ALTO, CASCO_PONTAS)]
	vida = vida_max
	foguetes = foguetes_max()
	add_child(andador)
	if jogo.armadura:
		andador.excluir = [jogo.armadura.get_rid()]
	andador.mordido.connect(_mordido)
	andador.pisou.connect(_pisou)
	estacionar()


## Na vaga, inteiro e parado.
func estacionar() -> void:
	andador.global_transform = vaga()
	andador.potencia = 0.0
	andador.comando = Vector2.ZERO
	andador.vel = Vector3.ZERO
	andador.giro = 0.0
	andador.agacha = 0.0
	andador.abrir(0.0)
	_rumo = 0.0
	_pitch = 0.0
	andador.mirar(0.0, 0.0)
	andador.cravar()


func dentro() -> bool:
	return estado != Estado.FORA


## O robô já dentro, sem andar até a porta (relatório §149); a máquina parada onde está.
func entrar_ja() -> void:
	var a := jogo.armadura
	a.travado = true
	a.mirando = false
	a.postura = 0
	estado = Estado.DENTRO
	andador.agacha = 0.0
	andador.abrir(0.0)
	_esconder_robo()
	a.global_position = _ancora()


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
	if estado == Estado.DENTRO:
		_pilotando(delta)
	else:
		andador.comando = Vector2.ZERO
		andador.girar_canos(0.0, delta)
	_esfriar_metralha(delta)
	_pancada(delta)
	_potencia(delta)
	_sons(delta)
	_sucata(delta)
	if recarga > 0.0:
		recarga -= delta
		if recarga <= 0.0:
			recarga = 0.0
			foguetes += _da_reserva(foguetes_max() - foguetes)
	# sem atirar por um instante, as caixas pela metade enchem um foguete por vez (antes só enchiam vazias)
	_sem_foguete += delta
	if recarga <= 0.0 and foguetes < foguetes_max() and reserva_foguetes != 0 and _sem_foguete >= Num.ANDADOR_REPOE_APOS:
		_repoe_t += delta
		if _repoe_t >= Num.ANDADOR_REPOE:
			_repoe_t = 0.0
			foguetes += _da_reserva(1)
	else:
		_repoe_t = 0.0


## Tira `n` foguetes da reserva (os que houver); sem conta (-1), dá todos.
func _da_reserva(n: int) -> int:
	if reserva_foguetes < 0:
		return n
	var k := mini(n, reserva_foguetes)
	reserva_foguetes -= k
	return k


func _pilotando(delta: float) -> void:
	var a := jogo.armadura
	andador.comando = auto_comando if auto else Input.get_vector("esquerda", "direita", "tras", "frente")
	_mirar(delta)
	_foguetes(delta)
	_metralha(delta)
	a.global_position = _ancora()
	a.velocity = andador.vel


# ---------------------------------------------------------------- o robô escondido

func _ancora() -> Vector3:
	return andador.global_transform * ANCORA


func _esconder_robo() -> void:
	var a := jogo.armadura
	a.visible = false
	a.postura = 0
	a.velocity = Vector3.ZERO
	_passar_ao_enxame()


## O enxame deixa o robô e passa a vir na máquina; a câmera vai para mais longe.
func _passar_ao_enxame() -> void:
	jogo.enxame.soltar_grudados()
	jogo.enxame.robo_ativo = false
	andador.presa_ativa = true
	_camera_longe = true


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
	if Vector2(l.x, l.z).length() > 0.5:
		_rumo = rotate_toward(_rumo, atan2(-l.x, -l.z), Num.ANDADOR_TORRE_GIRO * delta)
	var g := Vector3.ZERO
	for arma in andador.armas:
		g += arma.global_position / andador.armas.size()
	var d := mira - g
	_pitch = move_toward(_pitch, atan2(d.y, Vector2(d.x, d.z).length()), 1.8 * delta)
	andador.mirar(_rumo, _pitch)


## A metralhadora, no R2 / clique: uma ou as duas (a segunda é melhoria). Ela esquenta e, fervendo, para até esfriar
## (doc §95). O som é contínuo: o começo com os canos girando, o miolo em laço e a cauda ao soltar.
func _metralha(delta: float) -> void:
	var quer := auto_metralha if auto else Input.is_action_pressed("atirar")
	if fervendo:
		quer = false
	if quer and balas_estoque == 0:
		quer = false
		if not auto and Input.is_action_just_pressed("atirar"):
			sem_municao.emit("metralhadora")
	if quer and _gira <= 0.0:
		Som.toque3d(self, "metralha_gira", andador.ponta(0), -4.0, 12.0, 120.0)
	_gira = move_toward(_gira, 1.0 if quer else 0.0, delta / Num.ANDADOR_GIRA)
	andador.girar_canos(30.0 if quer else 0.0, delta)
	_espera_bala -= delta
	if not quer or _gira < 1.0:
		_espera_bala = maxf(_espera_bala, 0.0)
		return
	_fogo = true
	_sem_bala = 0.0
	calor = minf(1.0, calor + delta / Num.METRALHA_CALOR)
	if calor >= 1.0:
		fervendo = true
		fervidas += 1
		Som.toque3d(self, "metralha_ferve", andador.ponta(0), -2.0, 10.0, 90.0)
	# cada metralhadora com a sua cadência, e a segunda (melhoria) dobra o fogo (relatório §149)
	var cadencia := Num.ANDADOR_CADENCIA * Num.SONDA_CADENCIA * andador.canos.size()
	while _espera_bala <= 0.0:
		if balas_estoque == 0:
			_espera_bala = 0.0
			sem_municao.emit("metralhadora")
			break
		_bala()
		if balas_estoque > 0:
			balas_estoque -= 1
		_espera_bala += 1.0 / cadencia


## Depois de cada quadro: a metralhadora esfria parada, e o som contínuo liga ou solta a cauda (doc §95).
func _esfriar_metralha(delta: float) -> void:
	_sem_bala += delta
	if _sem_bala >= Num.METRALHA_PAUSA:
		calor = maxf(0.0, calor - delta / Num.METRALHA_ESFRIA)
		if fervendo and calor <= Num.METRALHA_VOLTA:
			fervendo = false
	var toca := _fogo and not destruido
	_fogo = false
	if toca and (_som_fogo == null or not _som_fogo.playing):
		if _som_fogo == null:
			_som_fogo = AudioStreamPlayer3D.new()
			_som_fogo.stream = Som.laco_stream("metralha_loop")
			_som_fogo.bus = Preferencias.bus_de("metralha_loop")
			_som_fogo.unit_size = 16.0
			_som_fogo.max_distance = 180.0
			andador.casco.add_child(_som_fogo)
		_som_fogo.play()
	elif not toca and _som_fogo != null and _som_fogo.playing:
		_som_fogo.stop()
		Som.toque3d(self, "metralha_cauda", andador.casco.global_position, -3.0, 14.0, 160.0)


## Uma bala de um dos canos (eles se revezam): vai da boca para a mira (ou reto pelo cano, se a mira está fora do
## que a torre já alcançou), para no primeiro inseto ou no que for sólido.
func _bala() -> void:
	var k := _cano % andador.canos.size()
	_cano = (k + 1) % andador.canos.size()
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
		get_tree().call_group("maquinas", "levar_tiro", fim, Num.ANDADOR_DANO, 0.0)  # o ninho (doc §66)
	SonsJogo.acerto(self, r, de)  # na carne: a gosma sai de dentro dela (doc §49)
	_capsula(k)
	balas += 1  # (o som é o laço contínuo, doc §95; o estampido solto ficou para as torres)
	jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.05)


## A cápsula sai pelo lado de fora de cada arma, para o lado e para cima, girando.
func _capsula(k: int) -> void:
	var c := Capsulas.da_cena(self, jogo.base.altura)
	if c == null:
		return
	var arma := andador.metralhas[k]
	var s := -1.0 if arma.position.x < 0.0 else 1.0
	var b := arma.global_basis
	c.lancar(arma.to_global(Vector3(s * 0.16, 0.06, -0.12)), b * Vector3(s * randf_range(2.0, 3.2), randf_range(1.4, 2.4), randf_range(-0.4, 0.6)))


func _foguetes(delta: float) -> void:
	_espera_foguete -= delta
	var quer := auto_foguete if auto else Input.is_action_pressed("granada")  # R1 / G (doc §67)
	if quer and not auto and not sem_foguetes and foguetes <= 0 and reserva_foguetes == 0 and recarga <= 0.0 and Input.is_action_just_pressed("granada"):
		sem_municao.emit("foguetes")
	if not quer or sem_foguetes or foguetes <= 0 or recarga > 0.0 or _espera_foguete > 0.0:
		return
	_lancar()
	_espera_foguete = Num.ANDADOR_FOGUETE_ESPERA
	if foguetes <= 0:
		if reserva_foguetes == 0:
			sem_municao.emit("foguetes")  # as caixas vazias e nada na reserva: só a base repõe
		else:
			recarga = Num.ANDADOR_RECARGA


## Um foguete de uma das caixas (elas se revezam): sai para a frente e um pouco para cima e faz a curva até a mira.
func _lancar() -> void:
	var k := _caixa
	_caixa = 1 - _caixa
	var n := ((foguetes_max() - foguetes) / 2) % (foguetes_max() / 2)
	foguetes -= 1
	foguetes_soltos += 1
	_sem_foguete = 0.0
	var de := andador.boca_foguete(k, n)
	var frente := andador.rumo_foguete(k)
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


## Uma granada do canhão ou um morteiro das armas da sonda (relatório §155): voa pela curva de `de` até `fim`
## (puxada por `meio`) em `dur` s e estoura (`_estourar`; `qual`: "canhao" ou "morteiro").
func lancar_obus(de: Vector3, meio: Vector3, fim: Vector3, dur: float, qual: String, escala := 1.0) -> void:
	var no := _corpo_obus(escala)
	add_child(no)
	no.global_position = de
	_voando.append({"no": no, "de": de, "meio": meio, "fim": fim, "t": 0.0, "dur": maxf(0.05, dur), "pos": de, "tipo": qual})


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
	# os ninhos e o que mais estiver no grupo, como nas armas do robô (`Tiro._estouro`; doc §66)
	get_tree().call_group("maquinas", "levar_tiro", p, dano, area)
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


## A marcha de corrida (relatório §151, a melhoria): com o analógico todo para a frente (o mesmo do robô correr), ou
## com o Shift / espaço segurado andando para a frente, a `potencia` sobe e ele corre até `vel_potencia`, com o motor
## mais agudo. Não gasta nada: é só a marcha alta. Soltou, ela desce.
func _potencia(delta: float) -> void:
	if andador.vel_potencia <= 0.0:  # sem a melhoria
		return
	var quer := false
	if estado == Estado.DENTRO and not destruido and andador.comando.y > 0.5:
		if auto:
			quer = auto_potencia
		else:
			quer = Input.is_action_pressed("correr") or Input.is_action_pressed("pular") \
					or jogo.armadura.analogico().length() > Armadura.ANALOGICO_CHEIO
	if quer and not _no_maximo:
		potencias += 1
		var s := Som.toque3d(self, "religar", andador.global_position, -10.0, 6.0, 50.0)
		if s:
			s.pitch_scale = 1.4
	_no_maximo = quer
	andador.potencia = move_toward(andador.potencia, 1.0 if quer else 0.0, delta * (2.5 if quer else 1.6))
	if quer:
		jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.03 * andador.potencia)


## A pancada (□ / X, doc §67): para quem cerca a máquina de perto. O casco sobe e desce batendo as patas no
## chão; na batida, a onda fere tudo em volta até um pouco além dos pés (os pequenos morrem), joga para fora,
## tontos, os que sobraram (`Enxame.empurrar`) e fere um ninho perto. Depois, `MAQUINA_PANCADA_ESPERA` s.
func _pancada(delta: float) -> void:
	pancada_espera = maxf(0.0, pancada_espera - delta)
	if _pancada_t >= 0.0:
		_pancada_t += delta
		if _pancada_t >= Andador.PANCADA_BATE:
			_pancada_t = -1.0
			_bater()
		return
	if estado != Estado.DENTRO or destruido or pancada_espera > 0.0:
		return
	var quer := auto_pancada if auto else Input.is_action_just_pressed("espada")
	if not quer:
		return
	auto_pancada = false
	pancadas += 1
	pancada_espera = Num.MAQUINA_PANCADA_ESPERA
	_pancada_t = 0.0
	andador.pancada()
	var s := Som.toque3d(self, "trava", andador.casco.global_position, -4.0, 10.0, 80.0)
	if s:
		s.pitch_scale = 0.6


## A batida da pancada: o dano em roda, quem sobrou voa para fora, a poeira, o som e o tranco.
func _bater() -> void:
	var c := andador.global_position
	c.y = TerrenoTeste.altura_rapida(c.x, c.z)
	var raio := andador.raio_pes + Num.MAQUINA_PANCADA_FOLGA
	var sim := _sim()
	if sim != null:
		var n := int(sim.area(c + Vector3(0, 0.6, 0), raio, Num.MAQUINA_PANCADA_DANO))
		mortos_pancada += n
		SonsJogo.mortes(self, c, n)
		jogados_pancada += int(sim.empurrar(c, raio, Num.MAQUINA_PANCADA_FORCA, 0.0))  # os que sobraram voam para fora
	get_tree().call_group("maquinas", "levar_tiro", c, Num.MAQUINA_PANCADA_DANO, raio)  # um ninho perto
	get_tree().call_group("bichos", "assustar", c)
	EfeitosTiro.onda_poeira(self, c, raio)
	for som in [["golpe_chao", 4.0, 0.62], ["pouso_pesado", 2.0, 0.5]]:
		var s := Som.toque3d(self, som[0], c, som[1], 22.0, 220.0)
		if s:
			s.pitch_scale = som[2]
	jogo.armadura.tremor = maxf(jogo.armadura.tremor, 0.55)
	var vibra: Variant = jogo.get("vibra")
	if vibra != null:
		vibra.call("tranco", "golpe_chao")


## Os foguetes cheios: seis em cada caixa.
func foguetes_max() -> int:
	return Num.ANDADOR_FOGUETES


# ---------------------------------------------------------------- a vida

func _mordido(dano: float) -> void:
	if destruido or not andador.presa_ativa:
		return
	dano *= Num.SONDA_MORDIDA  # a sonda luta sozinha (relatório §149)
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


## Sem vida: um estouro no casco e a sucata onde está, agachada, queimada e soltando fumaça. O robô segue escondido
## (a câmera vai com o drone) e a `ModoSonda` cuida do resto.
func _destruir() -> void:
	vida = 0.0
	_virar_sucata()
	var meio := andador.casco.global_position
	EfeitosTiro.explosao(self, meio, 2.2)
	Som.toque3d(self, Som.variacao("explosao", 2), meio, 4.0, 20.0, 240.0)
	estado = Estado.FORA
	destruida.emit()


## Agachada, aberta, queimada e soltando fumaça: a sucata (doc §66). O enxame não a vê mais.
func _virar_sucata() -> void:
	destruido = true
	andador.comando = Vector2.ZERO
	andador.vel = Vector3.ZERO
	andador.agacha = 1.0
	andador.abrir(1.0)
	andador.estragar(0.95, 0.6)
	andador.presa_ativa = false
	_fumegar(true)


# ---------------------------------------------------------------- a vaga, a sucata e o conserto

## A vaga do andador, ao lado do módulo: onde o corpo novo nasce.
func vaga() -> Transform3D:
	return jogo.base.vaga_andador()


func ferida() -> bool:
	return vida < vida_max - 0.01


## Quem solda (os drones de manutenção) devolve `q` de vida. A sucata clareia aos poucos e, inteira, levanta.
func consertar(q: float) -> void:
	if not ferida() or q <= 0.0:
		return
	vida = minf(vida_max, vida + q)
	var falta := 1.0 - clampf(vida / vida_max, 0.0, 1.0)
	if destruido:
		andador.estragar(0.3 + 0.65 * falta, 0.6 * falta)
		if not ferida():
			_reerguer()
		return
	var e := 0.85 * falta
	if absf(e - _estrago_visto) > 0.04 or not ferida():
		_estrago_visto = e
		andador.estragar(e)
	_fumegar(vida < vida_max * 0.3)


## A sucata consertada: o casco limpa, a porta fecha e ela levanta, de pé onde estava.
func _reerguer() -> void:
	destruido = false
	_estrago_visto = 0.0
	andador.estragar(0.0, 0.0)
	andador.agacha = 0.0
	andador.abrir(0.0)
	_fumegar(false)
	Som.toque3d(self, "religar", andador.casco.global_position, -2.0, 10.0, 90.0)


## O motor ronca com alguém dentro (mais alto e mais agudo andando) e a torre assobia girando (doc §66).
func _sons(delta: float) -> void:
	if not _sons_feitos:
		_sons_feitos = true
		_motor = _laco("maquina_motor_loop")
		_servo = _laco("torre_giro_loop")
	if not is_instance_valid(_motor) or not is_instance_valid(_servo):
		return  # (o `fechar` dos testes solta todos os sons antes de sair)
	var ligado := estado != Estado.FORA and not destruido
	var corre := clampf(andador.vel.length() / andador.vel_frente + absf(andador.giro) / andador.giro_max * 0.5, 0.0, 1.0)
	var pot := andador.potencia  # no máximo, o motor sobe
	_ajustar(_motor, ligado, lerpf(-15.0, -5.0, corre) + 3.0 * pot, lerpf(0.85, 1.15, corre) + 0.3 * pot, delta)
	var gira := absf(wrapf(_rumo - _rumo_antes, -PI, PI)) / maxf(delta, 0.001) / Num.ANDADOR_TORRE_GIRO
	_rumo_antes = _rumo
	_ajustar(_servo, ligado and gira > 0.08, lerpf(-22.0, -9.0, clampf(gira, 0.0, 1.0)), lerpf(0.8, 1.1, clampf(gira, 0.0, 1.0)), delta)


func _laco(nome_som: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = Som.laco_stream(nome_som)
	p.bus = Preferencias.bus_de(nome_som)
	p.unit_size = 10.0
	p.max_distance = 120.0
	p.volume_db = -60.0
	andador.casco.add_child(p)
	return p


## Liga, desliga (devagar) e acerta o volume e o tom de um laço.
func _ajustar(p: AudioStreamPlayer3D, ligado: bool, db: float, tom: float, delta: float) -> void:
	if ligado and not p.playing:
		p.volume_db = -40.0
		p.play()
	if not p.playing:
		return
	var alvo := db if ligado else -60.0
	p.volume_db = move_toward(p.volume_db, alvo, 40.0 * delta)
	p.pitch_scale = lerpf(p.pitch_scale, maxf(0.3, tom), minf(1.0, 6.0 * delta))
	if not ligado and p.volume_db <= -59.0:
		p.stop()


## A sucata solta uma faísca de vez em quando, para ser vista de longe.
func _sucata(delta: float) -> void:
	if not destruido:
		return
	_faisca_t -= delta
	if _faisca_t > 0.0:
		return
	_faisca_t = randf_range(1.0, 2.6)
	var p := andador.casco.global_position + Vector3(randf_range(-0.9, 0.9), randf_range(0.3, 0.9), randf_range(-0.9, 0.9))
	EfeitosTiro.impacto(self, p, 0.45)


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
	if r > Mundo.SERRA_MIN - 20.0:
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
	var xf := Transform3D(andador.global_basis, p)
	for ponto in _pontos_colisao:
		q.transform = Transform3D(Basis(), xf * ponto)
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


## A granada do canhão e o morteiro: uma ogiva escura com o brilho atrás, deixando fumaça.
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
