class_name Pilotagem
extends Node3D
## O corpo da sonda (relatório §149): o andador de seis patas (doc §50), pilotado pela `ModoSonda`. Ele nasce na vaga
## ao lado do módulo, já pilotado, e a câmera (`CameraSonda`) segue um ponto no meio do casco (`FOCO`). Pilotando:
##   o analógico esquerdo / WASD anda (`Andador.comando`, como um tanque; ou, com `andar_livre`, para onde ele
##   aponta olhando pela câmera, relatório §321);
##   a mira (mouse / analógico direito) gira a torre e as armas, à parte do casco;
##   R2 / botão esquerdo é a metralhadora (os canos giram antes da primeira bala; ela esquenta e, fervendo, para);
##   R1 / G solta os foguetes, um de cada caixa por vez; vazias, as caixas recarregam, e sem atirar por um instante
##   elas voltam a encher um foguete por vez (doc §52);
##   □ / X é a pancada (doc §67); com a marcha de corrida (`Andador.vel_potencia`), ✕ / Shift segurado corre;
##   os pés esmagam os insetos embaixo deles (o sinal `pisou`).
## O enxame morde o andador (ele entra nas presas, com o raio dele) e a vida é dele. Sem vida, ele vira sucata onde
## caiu (agachado, queimado, soltando fumaça e faísca) e avisa a `ModoSonda` (`destruida`), que passa a câmera ao
## drone. As granadas do canhão e os morteiros das armas da sonda voam e estouram por aqui (`lancar_obus`).

## Sem vida, a máquina vira sucata e avisa a `ModoSonda` aqui.
signal destruida
## A munição contada da sonda acabou (relatório §157): "metralhadora" ou "foguetes".
signal sem_municao(arma: String)

const FOCO := Vector3(0, 0.6, 0.15)  # o ponto que a câmera segue, no espaço do andador
const COR_BALA := Color(1.0, 0.72, 0.35)
## A marcha de corrida (relatório §317): a carga cheia dá `CORRIDA_DURA` s correndo; solta, ela enche em
## `CORRIDA_RECARGA` s (do vazio). Esvaziou, a corrida trava até encher de novo.
const CORRIDA_DURA := 5.0
const CORRIDA_RECARGA := 8.0
const COLISAO := 0.65  # o raio do casco que esbarra nos prédios, muros, ninhos e pedras
## O meio dessas esferas, acima da origem. Era 1,9: elas desciam até 0,95 m, 35 cm abaixo da barriga de verdade (1,3 m,
## os tambores do quadril), e a sonda prendia em cima do mastro caído da nave do deserto, de 1,03 m (relatório §226).
## Agora descem até 1,25 m: o que for mais baixo que a barriga fica entre as patas.
## A sonda do refino (relatório §304): o corpo vai de 0,80 m (a camada da barriga) a 1,80 m, com 1,36 m de comprido e
## 1,15 m nos ombros; as duas esferas, no meio da altura dele, vão a 0,95 m do meio para a frente e para trás.
const CASCO_ALTO := 1.45
const CASCO_PONTAS := 0.3  # m à frente e atrás do meio, são duas: o casco é comprido (VISUAL-SONDA §9)
const COLISAO_FOLGA := 0.08  # m: o ponto livre fica pelo menos isto longe de um sólido (relatório §219)
## O som da metralhadora dela (relatório §343: na cena das vozes, mais baixa ficou mais confortável; era 0 dB).
const METRALHA_DB := -4.0
## O som da torre girando, do giro mais lento ao mais rápido (relatório §344: "abaixa um pouco"; era de -22 a -9 dB).
const SERVO_DB := Vector2(-27.0, -14.0)
const PEDRA_AFUNDA := 0.1  # m: o meio da esfera do casco pode ficar isto abaixo do topo de uma pedra (relatório §340)
const PEDRA_SOBRA := 0.15  # m: e o ponto livre em cima dela, pelo menos isto acima (relatório §340)
const RENTE_SOLTA := 1.0  # s voltando ao ponto livre pela altura de lá antes de deixar sair andando (relatório §219)
## A soltura (relatório §341): presa, a sonda pula de volta pelo rastro dela. Só depois de `SOLTA_ESPERA` s esbarrando
## sem sair `SOLTA_SAIU` m do lugar, e com `SOLTA_CONTRA` esbarrões para um lado a mais de 120° de um de antes
## (`SOLTA_LADOS`, o cosseno; a frente e a ré): empurrando uma pedra de frente, ela nunca pula. Sem esbarrar por
## `SOLTA_ESQUECE` s, as tentativas somem.
const SOLTA_ESPERA := 1.0
const SOLTA_SAIU := 0.6
const SOLTA_LADOS := -0.5
const SOLTA_ESQUECE := 2.5
const SOLTA_CONTRA := 5  # esbarrões para o lado oposto a um de antes (um só, dando ré de cima de uma pedra, ela já sai)
const SOLTA_PERTO := 0.8  # m: o lugar do rastro para onde ela pula fica pelo menos isto longe de onde prendeu
const SOLTA_LONGE := 2.0  # e, havendo, pelo menos isto (o mais novo do rastro assim)
const SALTO_DURA := 0.5  # s do pulo
const RASTRO_PASSO := 0.35  # m entre dois lugares do rastro
const RASTRO_MAX := 30

var jogo: Jogo
var andador: Andador  # a máquina
var nome := "andador"  # na tela
var vida_max := Num.ANDADOR_VIDA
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
## Os projetos da Terra (P4, `ModoSonda._aplicar`): o dano de cada bala das metralhadoras (os pontos fracos) e o quanto
## de cada mordida passa para o corpo, por cima do `Num.SONDA_MORDIDA` (o tripé firme).
var dano_bala := Num.ANDADOR_DANO
var mordida_parte := 1.0
var calor_folga := 1.0  # a água de cascata (relatório §215): o tempo de fogo até ferver vezes isto

## O jeito de andar (relatório §321, a opção "Jeito de andar" dos ajustes): falso, o tanque de sempre (o esquerdo
## anda e vira); verdadeiro, o livre: o esquerdo aponta para onde ir, olhando pela câmera (para cima é para onde ela
## olha), e a sonda vira para lá e anda. As patas só andam para a frente: de lado ou de costas, ela primeiro gira no
## lugar e vai saindo conforme se alinha (anda inteira até `LIVRE_INTEIRA`, nada a partir de `LIVRE_PARADA`). O giro
## freia a tempo de parar no rumo (a raiz de 2 × aceleração × ângulo), sem passar e voltar.
static var andar_livre := false
const LIVRE_INTEIRA := deg_to_rad(25.0)
const LIVRE_PARADA := deg_to_rad(100.0)
const LIVRE_FREIO := 0.85  # do giro que daria para frear bem no rumo
var _livre_lado := 0.0  # de costas (quase 180°), o lado em que ela já está girando, para não trocar a cada quadro

## Os testes pilotam por aqui (`auto`), no lugar do controle.
var auto := false
var auto_comando := Vector2.ZERO
var auto_mira := Vector3.INF
var auto_metralha := false
var auto_foguete := false

## As contagens (testes e doc).
var balas := 0
var acertos := 0
## A mira (relatório §195): o meio da tela está num inseto (a cruz fecha e fica laranja) e quando o último tiro pegou
## um (o X do acerto).
var mira_inseto := false
## Até onde a linha da mira acha o chão, da câmera (relatório §338: o inseto só até onde a bala chega).
const MIRA_LONGE := 160.0
var acerto_ms := -100000
var mortos_bala := 0
var foguetes_soltos := 0
var mortos_foguete := 0
var pisoes := 0
var tiros_canhao := 0  # (as armas da sonda contam aqui o canhão e o morteiro delas)
var mortos_canhao := 0
var morteiros_soltos := 0
var mortos_morteiro := 0
var mortos_pisao := 0
var pisao := Vector2(Num.ANDADOR_PISAO_RAIO, Num.ANDADOR_PISAO_DANO)  # raio e dano do pé (o bot compara com o de antes)
var mordido := 0.0
var esbarroes := 0
var pedras_antigas := false  # testes: as pedras barram como antes da §340 (o bot `--pedras`)
var toque: Array = []  # o último sólido que o casco tocou: [o corpo, a forma, o meio da esfera] (o bot `--pedras`)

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
var _inclina := 0.0  # o canhão no munhão, para cima e para baixo (relatório §298)
var _estrago_visto := 0.0
var _fumaca: CPUParticles3D
var _livre := Vector3.INF  # a última posição sem esbarrar
var _livre_base := Basis()  # e o giro dela (relatório §199: o giro também esbarra)
var _comecou_preso := false
var _esfera: SphereShape3D
var _esfera_folga: SphereShape3D
var _rente_t := 0.0  # s seguidos voltando ao ponto livre pela altura de lá
var soltas := 0  # os pulos de soltura (relatório §341)
var _rastro: Array[Transform3D] = []  # os últimos pontos livres por onde ela passou (do mais velho ao mais novo)
var _presa_desde := -1.0  # s (o relógio) do primeiro esbarrão das tentativas de agora; < 0: nenhuma
var _presa_ultimo := 0.0
var _presa_ancora := Vector3.ZERO
var _presa_rumos: Array[Vector2] = []  # para onde ela tentou ir, em cada esbarrão
var _presa_contra := 0  # esbarrões para um lado oposto a um de antes
var _no_salto := false
var _faisca_t := 0.0
var _motor: AudioStreamPlayer3D  # o ronco da máquina pilotada (doc §66)
var _servo: AudioStreamPlayer3D  # a torre girando
var _rumo_antes := 0.0
var _sons_feitos := false
## A marcha de corrida (relatório §151): o motor no máximo.
var potencias := 0  # testes: as vezes que foi ao máximo
var auto_potencia := false  # testes: segura o Shift
var _no_maximo := false
var corrida_carga := 1.0  # de 0 a 1 (o corpo novo nasce cheio)
var corrida_travada := false  # esvaziou: só volta cheia
var corrida_esgotou := 0  # testes: as vezes que esvaziou
var pancada_espera := 0.0  # s até a próxima descarga (□ / X, relatório §225; era a pancada do doc §67)
var pancadas := 0  # testes
var mortos_pancada := 0  # testes
var jogados_pancada := 0  # testes: os que estavam em volta e voaram para fora
var auto_pancada := false  # testes: pede uma descarga (fica pedindo até sair)
var _cravada := 0.0  # s que a sonda ainda fica cravada pela descarga (não anda)
## A sujeira (relatório §227): de 0 a 1; o corpo novo nasce limpo.
var barro := 0.0
var gosma := 0.0
var _sujeira_posta := Vector2(-1.0, -1.0)
var _sujo_de := Vector3.INF  # onde ela estava no quadro de antes (o quanto andou)
var _pancada_t := -1.0  # s desde o começo da pancada (< 0: nenhuma)
var _pontos_colisao: Array[Vector3] = []  # os meios das esferas do casco, no espaço da máquina

static var _malha_foguete: Mesh
static var _malha_chama: Mesh
static var _malha_obus: Mesh


var pegadas: Pegadas  # as marcas dos pés no chão (relatório §359)


func montar(j: Jogo) -> void:
	jogo = j
	process_physics_priority = -1  # antes da câmera (ela guarda o ponto que segue, `CameraSonda.seguir`)
	andador = Andador.new()
	andador.name = "Andador"
	andador.process_physics_priority = -2  # anda primeiro; depois a pilotagem lê onde ele ficou
	_esfera = SphereShape3D.new()
	_esfera.radius = COLISAO
	_esfera_folga = SphereShape3D.new()
	_esfera_folga.radius = COLISAO + COLISAO_FOLGA
	andador.raio_presa = Num.ANDADOR_RAIO
	_pontos_colisao = [Vector3(0, CASCO_ALTO, -CASCO_PONTAS), Vector3(0, CASCO_ALTO, CASCO_PONTAS)]
	vida = vida_max
	foguetes = foguetes_max()
	andador.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON  # (alisada entre os passos, §320)
	add_child(andador)
	andador.mordido.connect(_mordido)
	andador.pisou.connect(_pisou)
	pegadas = Pegadas.new()
	pegadas.name = "Pegadas"
	pegadas.sol = jogo.sol
	add_child(pegadas)
	estacionar()
	andador.presa_ativa = true  # o enxame vem nele, com o raio dele
	jogo.camera.seguir(_foco(), Vector3.ZERO)


## Na vaga, inteiro e parado.
func estacionar() -> void:
	andador.global_transform = vaga()
	andador.reset_physics_interpolation()  # (um salto: sem deslizar até a vaga, §320)
	andador.potencia = 0.0
	andador.comando = Vector2.ZERO
	andador.vel = Vector3.ZERO
	andador.giro = 0.0
	andador.agacha = 0.0
	andador.abrir(0.0)
	_rumo = 0.0
	_pitch = 0.0
	_inclina = 0.0
	andador.mirar(0.0, 0.0)
	andador.cravar()


# ---------------------------------------------------------------- o quadro

func _physics_process(delta: float) -> void:
	if jogo == null or delta <= 0.0:
		return
	_voar(delta)
	_esbarrar()
	if not destruido:
		_pilotando(delta)
	else:
		andador.comando = Vector2.ZERO
		andador.girar_canos(0.0, delta)
	_esfriar_metralha(delta)
	_pancada(delta)
	_potencia(delta)
	_sons(delta)
	_sucata(delta)
	_sujar(delta)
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


## O jeito livre de andar (`andar_livre`): de `s`, o analógico esquerdo (x: direita, y: frente), o comando de tanque
## que leva a sonda para onde ele aponta, olhando pela câmera.
func _comando_livre(s: Vector2) -> Vector2:
	var m := minf(1.0, s.length())
	if m < 0.01:
		_livre_lado = 0.0
		return Vector2.ZERO
	var yaw := jogo.camera.yaw
	var quer := (Vector3(cos(yaw), 0.0, -sin(yaw)) * s.x + Vector3(-sin(yaw), 0.0, -cos(yaw)) * s.y).normalized()
	var frente := -andador.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var ang := frente.signed_angle_to(quer, Vector3.UP)  # + : o rumo está à esquerda
	if absf(ang) > deg_to_rad(165.0) and _livre_lado != 0.0:
		ang = absf(ang) * _livre_lado  # (de costas: segue girando para o mesmo lado)
	else:
		_livre_lado = signf(ang)
	var giro_quer := minf(andador.giro_max, sqrt(2.0 * andador.giro_acelera * absf(ang)) * LIVRE_FREIO)
	var vira := -signf(ang) * giro_quer / andador.giro_max  # (o comando de tanque: + vira para a direita)
	var anda := m * clampf((LIVRE_PARADA - absf(ang)) / (LIVRE_PARADA - LIVRE_INTEIRA), 0.0, 1.0)
	return Vector2(vira, anda)


## Tira `n` foguetes da reserva (os que houver); sem conta (-1), dá todos.
func _da_reserva(n: int) -> int:
	if reserva_foguetes < 0:
		return n
	var k := mini(n, reserva_foguetes)
	reserva_foguetes -= k
	return k


func _pilotando(delta: float) -> void:
	if auto:
		andador.comando = auto_comando
	elif andar_livre:
		andador.comando = _comando_livre(Input.get_vector("esquerda", "direita", "tras", "frente"))
	else:
		andador.comando = Input.get_vector("esquerda", "direita", "tras", "frente")
	if _cravada > 0.0:
		andador.comando = Vector2.ZERO  # cravada pela descarga
	_mirar(delta)
	_foguetes(delta)
	_metralha(delta)
	jogo.camera.seguir(_foco(), andador.vel)


func _foco() -> Vector3:
	return andador.global_transform * FOCO


# ---------------------------------------------------------------- a mira e as armas

## O ponto no meio da tela: o chão, um prédio ou o primeiro inseto na linha (os que estão entre a câmera e o
## andador não contam). O chão vale até `MIRA_LONGE` da câmera (os foguetes vão até lá); o inseto, só até onde a bala
## chega (`Num.ANDADOR_ALCANCE` além do andador): mais longe, a mira não fecha nele (relatório §338).
func _ponto_mirado() -> Vector3:
	var cam := jogo.camera
	var de := cam.global_position
	var dir := cam.mira()
	var atras := maxf(0.0, (andador.global_position - de).dot(dir))  # da câmera até o andador, na linha
	var bala := atras + Num.ANDADOR_ALCANCE
	var ate := de + dir * maxf(MIRA_LONGE, bala)
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1 | 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var fim: Vector3 = ate if hit.is_empty() else hit["position"]
	var sim := _sim()
	if sim != null:
		var de_andador := de + dir * atras
		var inseto: Vector3 = sim.primeiro(de_andador, de + dir * minf(bala, de.distance_to(fim)), 0.2)
		mira_inseto = inseto.is_finite()
		if mira_inseto:
			fim = inseto
	return fim


## A torre segue a mira devagar (é pesada): gira, e o canhão sobe e desce no munhão (relatório §298; antes a torre
## inteira inclinava na bola, §202). As armas sobem e descem nos berços até a mira; a altura delas é medida na torre,
## que inclina com o casco (relatório §200: medida no horizonte, numa encosta de 30° o cano errava a mira em até 30°).
func _mirar(delta: float) -> void:
	if auto:
		mira_inseto = false
	mira = auto_mira if auto else _ponto_mirado()
	if not mira.is_finite():
		return
	var l := andador.casco.global_transform.affine_inverse() * mira - andador.torre.position
	if Vector2(l.x, l.z).length() > 0.5:
		_rumo = rotate_toward(_rumo, atan2(-l.x, -l.z), Num.ANDADOR_TORRE_GIRO * delta)
	var alto := clampf(atan2(l.y - andador.canhao_alto, Vector2(l.x, l.z).length()), Andador.TORRE_BAIXO,
		Andador.TORRE_CIMA)
	_inclina = move_toward(_inclina, alto, Num.ANDADOR_TORRE_INCLINA * delta)
	var g := Vector3.ZERO  # o meio das metralhadoras instaladas (com uma só, a da direita)
	for arma in andador.metralhas:
		g += arma.global_position / maxf(1.0, andador.metralhas.size())
	var d := andador.torre.global_basis.orthonormalized().inverse() * (mira - g)
	_pitch = move_toward(_pitch, atan2(d.y, Vector2(d.x, d.z).length()), 1.8 * delta)
	andador.mirar(_rumo, _pitch, _inclina)


## A metralhadora, no R2 / clique: uma ou as duas (a segunda é melhoria). Ela esquenta e, fervendo, para até esfriar
## (doc §95). O som é contínuo: o começo com os canos girando, o miolo em laço e a cauda ao soltar.
func _metralha(delta: float) -> void:
	var quer := auto_metralha if auto else Controles.segurando(&"atirar")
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
	calor = minf(1.0, calor + delta / (Num.METRALHA_CALOR * calor_folga))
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
			_som_fogo.volume_db = METRALHA_DB
			_som_fogo.unit_size = 16.0
			_som_fogo.max_distance = 180.0
			andador.casco.add_child(_som_fogo)
		_som_fogo.play()
	elif not toca and _som_fogo != null and _som_fogo.playing:
		_som_fogo.stop()
		Som.toque3d(self, "metralha_cauda", andador.casco.global_position, METRALHA_DB - 3.0, 14.0, 160.0)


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
	var q := PhysicsRayQueryParameters3D.create(de, fim, 1 | 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		fim = hit["position"]
	var sim := _sim()
	var r: Dictionary = sim.segmento(de, fim + dir * 0.3, 0.22, dano_bala) if sim != null else {}
	var ponto: Vector3 = r.get("ponto", fim)
	EfeitosTiro.risco(self, de, ponto, COR_BALA, 0.5)
	EfeitosTiro.clarao_metralha(self, de, dir, 1.35)
	if balas % 2 == 0:
		EfeitosTiro.fumaca_boca(self, de, dir, 0.8)
	if r.has("ponto"):
		acertos += 1
		acerto_ms = Time.get_ticks_msec()
		if bool(r.get("morreu", false)):
			mortos_bala += 1
	elif not hit.is_empty():
		Visceral.bateu(self, fim, dir)  # no chão ou no muro: a terra, as faíscas e a marca (doc §49)
		get_tree().call_group("maquinas", "levar_tiro", fim, dano_bala, 0.0)  # o ninho (doc §66)
	SonsJogo.acerto(self, r, de)  # na carne: a gosma sai de dentro dela (doc §49)
	_capsula(k)
	balas += 1  # (o som é o laço contínuo, doc §95; o estampido solto ficou para as torres)
	jogo.camera.tremer(0.05)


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
	var quer := auto_foguete if auto else (Controles.segurando(&"granada") and not Medidor.acorde())  # R1 / G (doc §67)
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
	jogo.camera.tremer(0.12)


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
		var q := PhysicsRayQueryParameters3D.create(antes, p, 1 | 2)
		var hit := espaco.intersect_ray(q)
		if not hit.is_empty() and (not bate.is_finite() or antes.distance_to(hit["position"]) < antes.distance_to(bate)):
			bate = hit["position"]
		var agua := Visceral.cruza_agua(antes, p)  # (a espoleta pega na água, P6)
		if agua.is_finite() and (not bate.is_finite() or antes.distance_to(agua) < antes.distance_to(bate)):
			bate = agua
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
		if n > 0:
			acerto_ms = Time.get_ticks_msec()
	# os ninhos e o que mais estiver no grupo (doc §66)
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
	var c := jogo.camera
	c.tremer(clampf(0.9 - c.foco.distance_to(p) * 0.03, 0.0, 0.6))


## O pé que cai crava no chão e esmaga o que estiver embaixo; um baque grave e a poeira.
func _pisou(pata: String, onde: Vector3) -> void:
	pisoes += 1
	pegadas.pisou(pata, onde, onde - andador.quadris[pata].global_position)
	var chao := Vector3(onde.x, TerrenoTeste.altura_rapida(onde.x, onde.z), onde.z)
	var sim := _sim()
	if sim != null:
		var n := int(sim.area(chao, pisao.x, pisao.y))
		if n > 0:
			mortos_pisao += n
			gosma += n * Num.GOSMA_PISAO
			SonsJogo.mortes(self, chao, n)
	# (o mesmo pisão em todo chão: a garra da §272, com o baque mais seco e mais poeira, saiu na §316.2)
	var s := Som.toque3d(self, "pouso_pesado", chao, -8.0, 9.0, 80.0)
	if s:
		s.pitch_scale = randf_range(0.55, 0.68)
	EfeitosTiro.fumaca_boca(self, chao + Vector3.UP * 0.05, Vector3.UP, 1.5)
	_esforco(pata, chao)
	if not destruido:
		jogo.camera.tremer(0.06)


## O esforço no morro (relatório §360; a garra da folha da §271): de `VAPOR_DE` graus para cima, o pé que crava solta
## um sopro de vapor do pistão do joelho e espirra o chão (onde ele marca: areia, neve, lama), mais forte até
## `VAPOR_ATE`. No plano, nada.
const VAPOR_DE := 25.0
const VAPOR_ATE := 50.0
const VAPOR_PAUSA := 1.2  # s: o mesmo joelho não sopra de novo antes disto (no morro os pés cravam a cada meio segundo)
var vapores := 0  # testes
var _vapor_t := {}  # a pata -> quando soprou


func _esforco(pata: String, chao: Vector3) -> void:
	if destruido or andador.rampa < VAPOR_DE:
		return
	var forca := clampf((andador.rampa - VAPOR_DE) / (VAPOR_ATE - VAPOR_DE), 0.0, 1.0)
	var pistao := andador.pistao_joelho(pata)
	var agora := Time.get_ticks_msec() / 1000.0
	if pistao and agora - float(_vapor_t.get(pata, -9.0)) >= VAPOR_PAUSA:
		_vapor_t[pata] = agora
		var p := pistao.global_position
		var fora := p - andador.casco.global_position
		fora.y = 0.0
		EfeitosTiro.vapor(self, p, fora.normalized() + Vector3.UP * 0.6, 0.4 + 0.6 * forca)
		vapores += 1
	var m := TerrenoTeste.mundo()
	var fundo := m.pegada(chao.x, chao.z)
	if fundo > Pegadas.MIN_FUNDO:
		# morro abaixo e para fora da pata
		var d := 0.6
		var desce := Vector3(TerrenoTeste.altura_rapida(chao.x - d, chao.z) - TerrenoTeste.altura_rapida(chao.x + d, chao.z), 0.0,
			TerrenoTeste.altura_rapida(chao.x, chao.z - d) - TerrenoTeste.altura_rapida(chao.x, chao.z + d))
		var fora_pe := chao - andador.global_position
		fora_pe.y = 0.0
		var dir := desce.normalized() + fora_pe.normalized() * 0.5 + Vector3.UP * 0.8
		var cor := m.cor(chao.x, chao.z, chao.y, 0.7)
		EfeitosTiro.espirro(self, chao, dir, cor, fundo * (0.5 + 0.5 * forca))


## A sonda se suja (relatório §227, P6): o barro sobe com o que ela anda (o bioma e a corrida mudam o quanto), a gosma
## com os insetos esmagados, mortos pela descarga e mordendo; com os pés na água, os dois descem. As chapas só mudam
## quando a sujeira anda 1%.
func _sujar(delta: float) -> void:
	var p := andador.global_position
	if not destruido and _sujo_de.is_finite():
		var d := Vector2(p.x - _sujo_de.x, p.z - _sujo_de.z).length()
		if d < 3.0:  # (um salto de lugar, do bot ou do Continuar, não conta)
			var k := float(Num.BARRO_BIOMA.get(TerrenoTeste.mundo().bioma, 1.0))
			if andador.potencia > 0.5:
				k *= Num.BARRO_CORRENDO
			barro += d * Num.BARRO_POR_METRO * k
	_sujo_de = p
	if TerrenoTeste.mundo().agua(p.x, p.z) != -INF:
		barro -= Num.AGUA_LIMPA.x * delta
		gosma -= Num.AGUA_LIMPA.y * delta
	barro = clampf(barro, 0.0, 1.0)
	gosma = clampf(gosma, 0.0, 1.0)
	if absf(barro - _sujeira_posta.x) >= 0.01 or absf(gosma - _sujeira_posta.y) >= 0.01:
		_sujeira_posta = Vector2(barro, gosma)
		andador.sujar(barro, gosma)


## A marcha de corrida (relatório §151, a melhoria): com o ✕ / Shift / espaço segurado andando para a frente, a
## `potencia` sobe e ele corre até `vel_potencia`, com o motor mais agudo. Soltou, ela desce. Correr gasta a carga
## (relatório §317, o pedido dele: "limitado por um tempo de uso e recarga"); vazia, a corrida trava até encher. O
## analógico até o fim não corre mais: andando com ele todo para a frente, a sonda corria sempre e o ✕ não mudava nada.
func _potencia(delta: float) -> void:
	if andador.vel_potencia <= 0.0:  # sem a melhoria
		return
	var segura := false
	var correr := Controles.segurando(&"correr")  # (as duas a cada quadro: segurar o ✕ e depois empurrar o analógico vale)
	var pular := Controles.segurando(&"pular")
	if not destruido and andador.comando.y > 0.5:
		if auto:
			segura = auto_potencia
		else:
			segura = correr or pular
	var quer := segura and not corrida_travada
	if quer:
		corrida_carga = maxf(0.0, corrida_carga - delta / CORRIDA_DURA)
		if corrida_carga <= 0.0:
			corrida_travada = true
			corrida_esgotou += 1
			quer = false
			var s := Som.toque3d(self, "religar", andador.global_position, -8.0, 6.0, 50.0)
			if s:
				s.pitch_scale = 0.7  # (o motor cai)
	else:
		corrida_carga = minf(1.0, corrida_carga + delta / CORRIDA_RECARGA)
		if corrida_carga >= 1.0:
			corrida_travada = false
	if quer and not _no_maximo:
		potencias += 1
		var s := Som.toque3d(self, "religar", andador.global_position, -10.0, 6.0, 50.0)
		if s:
			s.pitch_scale = 1.4
	_no_maximo = quer
	andador.potencia = move_toward(andador.potencia, 1.0 if quer else 0.0, delta * (2.5 if quer else 1.6))
	andador.acender_juntas(andador.potencia)
	if quer:
		jogo.camera.tremer(0.03 * andador.potencia)


## A descarga (□ / X, relatório §225; no lugar da pancada do doc §67): a defesa de última linha, para quando o
## bando cola na sonda. Os pés cravam, um raio desce pelas patas e corre pelo chão até `DESCARGA_RAIO`: quem anda
## ali leva o choque (só o rastejador morre), pula, fica tonto 1,2 s e se afasta um pouco (`Enxame.empurrar`). Não
## fere ninho. A sonda fica cravada `Andador.DESCARGA_SOLTA` s. Depois,
## `DESCARGA_ESPERA` s.
func _pancada(delta: float) -> void:
	pancada_espera = maxf(0.0, pancada_espera - delta)
	_cravada = maxf(0.0, _cravada - delta)
	if _pancada_t >= 0.0:
		_pancada_t += delta
		if _pancada_t >= Andador.DESCARGA_BATE:
			_pancada_t = -1.0
			_descarregar()
		return
	if destruido or pancada_espera > 0.0:
		return
	var quer := auto_pancada if auto else Input.is_action_just_pressed("espada")
	if not quer:
		return
	auto_pancada = false
	pancadas += 1
	pancada_espera = Num.DESCARGA_ESPERA
	_pancada_t = 0.0
	_cravada = Andador.DESCARGA_SOLTA
	andador.pancada()
	var s := Som.toque3d(self, "ancora", andador.casco.global_position, -2.0, 10.0, 80.0)  # os pistões cravando
	if s:
		s.pitch_scale = 1.15


## O raio da descarga: o choque em roda (quem anda; quem voa não sente), os raios nas patas e no chão, o som e o
## tranco.
func _descarregar() -> void:
	var c := andador.global_position
	c.y = TerrenoTeste.altura_rapida(c.x, c.z)
	var raio := Num.DESCARGA_RAIO
	var sim := _sim()
	var alvos: Array[Vector3] = []
	if sim != null:
		for i in (sim.perto(c, raio, 10) as PackedInt32Array):
			alvos.append(sim.posicao(i))
		var n := int(sim.area(c + Vector3(0, 0.6, 0), raio, Num.DESCARGA_DANO))
		mortos_pancada += n
		gosma += n * Num.GOSMA_DESCARGA
		SonsJogo.mortes(self, c, n)
		jogados_pancada += int(sim.empurrar(c, raio, Num.DESCARGA_FORCA, 0.0))  # pulam com o choque, tontos
	get_tree().call_group("bichos", "assustar", c)
	EfeitosTiro.descarga(self, c, raio, andador.pontos_patas(), alvos)
	for som in [["drone_dano_2", 6.0, 0.7], ["drone_dano_1", 2.0, 0.55], ["golpe_chao", -6.0, 0.45]]:
		var s := Som.toque3d(self, som[0], c, som[1], 16.0, 160.0)
		if s:
			s.pitch_scale = som[2]
	jogo.camera.tremer(0.22)
	Vibra.tranco("descarga")


## Os foguetes cheios: seis em cada caixa.
func foguetes_max() -> int:
	return Num.ANDADOR_FOGUETES


# ---------------------------------------------------------------- a vida

func _mordido(dano: float) -> void:
	if destruido or not andador.presa_ativa:
		return
	dano *= Num.SONDA_MORDIDA * mordida_parte  # a sonda luta sozinha (relatório §149)
	vida -= dano
	gosma += Num.GOSMA_MORDIDA
	mordido += dano
	jogo.hud_jogo.mordida(dano * 0.5)
	var e := 0.85 * (1.0 - clampf(vida / vida_max, 0.0, 1.0))
	if e - _estrago_visto > 0.04:
		_estrago_visto = e
		andador.estragar(e)
	_fumegar(vida < vida_max * 0.3)
	if vida <= 0.0:
		_destruir()


## Um golpe de fora que não é mordida (o raio da tempestade elétrica, relatório §357): tira `dano` da vida, sem a regra
## da mordida nem a gosma.
func atingir(dano: float) -> void:
	if destruido:
		return
	vida -= dano
	jogo.hud_jogo.mordida(dano * 0.5)
	var e := 0.85 * (1.0 - clampf(vida / vida_max, 0.0, 1.0))
	if e - _estrago_visto > 0.04:
		_estrago_visto = e
		andador.estragar(e)
	_fumegar(vida < vida_max * 0.3)
	if vida <= 0.0:
		_destruir()


## Sem vida: um estouro no casco e a sucata onde está, agachada, queimada e soltando fumaça. A `ModoSonda` cuida do
## resto (a câmera vai com o drone).
func _destruir() -> void:
	vida = 0.0
	_virar_sucata()
	var meio := andador.casco.global_position
	EfeitosTiro.explosao(self, meio, 2.2)
	Som.toque3d(self, Som.variacao("explosao", 2), meio, 4.0, 20.0, 240.0)
	destruida.emit()


## Agachada, aberta, queimada e soltando fumaça: a sucata (doc §66). O enxame não a vê mais.
func _virar_sucata() -> void:
	destruido = true
	andador.comando = Vector2.ZERO
	andador.vel = Vector3.ZERO
	andador.agacha = 1.0
	andador.pes_quietos = true  # (relatório §347: a sucata não pisa mais no lugar)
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
	andador.pes_quietos = false
	andador.abrir(0.0)
	_fumegar(false)
	Som.toque3d(self, "religar", andador.casco.global_position, -2.0, 10.0, 90.0)


## O motor ronca com alguém dentro (mais alto e mais agudo andando) e a torre assobia girando (doc §66).
func _sons(delta: float) -> void:
	if not _sons_feitos:
		_sons_feitos = true
		_motor = _laco("maquina_motor_loop")
		_servo = _laco("torre_giro_loop")
		_motor.bus = Preferencias.bus_sonda()  # (baixam com a música de travessia, relatório §345.2)
		_servo.bus = Preferencias.bus_sonda()
	if not is_instance_valid(_motor) or not is_instance_valid(_servo):
		return  # (o `fechar` dos testes solta todos os sons antes de sair)
	var ligado := not destruido
	var corre := clampf(andador.vel.length() / andador.vel_frente + absf(andador.giro) / andador.giro_max * 0.5, 0.0, 1.0)
	var pot := andador.potencia  # no máximo, o motor sobe
	_ajustar(_motor, ligado, lerpf(-15.0, -5.0, corre) + 3.0 * pot, lerpf(0.85, 1.15, corre) + 0.3 * pot, delta)
	var gira := absf(wrapf(_rumo - _rumo_antes, -PI, PI)) / maxf(delta, 0.001) / Num.ANDADOR_TORRE_GIRO
	_rumo_antes = _rumo
	_ajustar(_servo, ligado and gira > 0.08, lerpf(SERVO_DB.x, SERVO_DB.y, clampf(gira, 0.0, 1.0)), lerpf(0.8, 1.1, clampf(gira, 0.0, 1.0)), delta)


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
## andador não atravessa; esbarrando, ele volta ao último ponto livre, com o giro de lá (relatório §199: só o lugar
## voltava, e girando ele enfiava a ponta do casco num cristal; dali, todo passo esbarrava e ele não saía mais). Se
## nem o ponto livre está livre (começou encostado), ele sai andando para qualquer lado.
##
## Relatório §219: o ponto livre fica pelo menos `COLISAO_FOLGA` longe dos sólidos, e, se na altura de agora do casco
## ele encosta (as patas pisam um chão desigual em volta do sólido, e o casco sobe ou desce uns centímetros), a volta é
## com a altura de lá. Só depois de `RENTE_SOLTA` s assim, sem um quadro livre, ele sai andando (o casco subiu com os
## pés embaixo de algo). Antes, forçando contra um lugar de estudo, a sonda soltava e o atravessava.
func _esbarrar() -> void:
	if andador.saltando():
		_no_salto = true
		return
	if _no_salto:
		_no_salto = false
		Som.toque3d(self, "pouso_pesado", andador.global_position, -4.0, 9.0, 80.0)
	var p := andador.global_position
	var r := Vector2(p.x, p.z).length()
	if r > Mundo.SERRA_MIN - 20.0:
		# até o pé da serra, ou no chão da gruta do cofre (relatório §348)
		var q := TerrenoTeste.mundo().prender(Vector2(p.x, p.z))
		if q.distance_squared_to(Vector2(p.x, p.z)) > 0.000001:
			andador.global_position = Vector3(q.x, p.y, q.y)
			andador.vel = Vector3.ZERO
			p = andador.global_position
	if destruido:
		_livre = Vector3.INF
		return
	if not _livre.is_finite():
		_livre = p
		_livre_base = andador.global_basis
		_comecou_preso = _bate(p)  # já encostado em algo: deixa sair dali antes de voltar a esbarrar
		return
	_presa_vigia(p)
	if _bate(p, false, _livre):
		if not _comecou_preso:
			var volta := Vector3(_livre.x, p.y, _livre.z)
			var base := andador.global_basis
			andador.global_basis = _livre_base
			if not _bate(volta):
				esbarroes += 1
				_presa_tentou()
				andador.global_position = volta
				andador.vel = Vector3.ZERO
				andador.giro = 0.0
				if _presa_pronta():
					_soltar()
				return
			_rente_t += get_physics_process_delta_time()
			if _rente_t < RENTE_SOLTA and not _bate(_livre):
				esbarroes += 1
				_presa_tentou()
				andador.global_position = _livre
				andador.vel = Vector3.ZERO
				andador.giro = 0.0
				if _presa_pronta():
					_soltar()
				return
			andador.global_basis = base
			if _soltar():
				return  # (relatório §341: com rastro, pula de volta em vez de atravessar o que a prende)
			_comecou_preso = true  # nem lá está livre: deixa sair
	else:
		_comecou_preso = false
		_rente_t = 0.0
		if _bate(p, true):
			return  # (perto demais do sólido para ser o ponto livre: ele fica onde estava)
	_livre = p
	_livre_base = andador.global_basis
	_guardar_rastro()


# ---------------------------------------------------------------- a soltura (relatório §341)

## O ponto livre entra no rastro a cada `RASTRO_PASSO` m. Um salto de mais de 6 m (a vaga, o Continuar, os bots) começa
## um rastro novo.
func _guardar_rastro() -> void:
	if not _rastro.is_empty():
		var d := _rastro[-1].origin.distance_to(_livre)
		if d < RASTRO_PASSO:
			return
		if d > 6.0:
			_rastro.clear()
		elif _rastro.size() >= RASTRO_MAX:
			_rastro.pop_front()
	_rastro.append(Transform3D(_livre_base, _livre))


func _relogio() -> float:
	return Time.get_ticks_msec() / 1000.0


## Esquece as tentativas se ela saiu do lugar ou ficou um tempo sem esbarrar.
func _presa_vigia(p: Vector3) -> void:
	if _presa_desde < 0.0:
		return
	if Vector2(p.x - _presa_ancora.x, p.z - _presa_ancora.z).length() > SOLTA_SAIU or _relogio() - _presa_ultimo > SOLTA_ESQUECE:
		_presa_desde = -1.0


## Um esbarrão: para onde ela tentou ir, pelo comando (frente ou ré, no rumo de onde estava livre). Não pelo quanto
## andou: presa em cima de uma pedra, ela encosta com menos de 4 mm de passo. Girando no lugar não conta: encostada
## de frente numa pedra, girar para um lado e para o outro não a solta.
func _presa_tentou() -> void:
	var agora := _relogio()
	if _presa_desde < 0.0:
		_presa_desde = agora
		_presa_ancora = _livre
		_presa_rumos.clear()
		_presa_contra = 0
	_presa_ultimo = agora
	var anda := andador.comando.y
	if absf(anda) < 0.2:
		return
	var f := -_livre_base.z
	var d := Vector2(f.x, f.z)
	if d.length() < 0.01:
		return
	d = d.normalized() * signf(anda)
	for r in _presa_rumos:
		if r.dot(d) < SOLTA_LADOS:
			_presa_contra += 1
			break
	_presa_rumos.append(d)
	if _presa_rumos.size() > 40:
		_presa_rumos.pop_front()


func _presa_pronta() -> bool:
	return _presa_desde >= 0.0 and _presa_contra >= SOLTA_CONTRA and _relogio() - _presa_desde >= SOLTA_ESPERA


## Pula de volta para o lugar mais novo do rastro a pelo menos `SOLTA_LONGE` m (senão, o mais velho a pelo menos
## `SOLTA_PERTO` m) em que o casco não encosta em nada. O rastro dali para a frente sai: presa de novo, ela pula mais
## para trás. Também no lugar do "deixa sair" da §219 (nem o ponto livre na altura de lá está livre por
## `RENTE_SOLTA` s): antes ela atravessava o que a prendia; com rastro, agora pula de volta. Devolve se pulou.
func _soltar() -> bool:
	_presa_desde = -1.0
	var aqui := andador.global_position
	var base := andador.global_basis
	var alvo := -1
	for i in range(_rastro.size() - 1, -1, -1):
		var xf := _rastro[i]
		var longe := xf.origin.distance_to(aqui)
		if longe < SOLTA_PERTO:
			continue
		andador.global_basis = xf.basis
		var livre := not _bate(xf.origin, true)
		andador.global_basis = base
		if livre:
			alvo = i
			if longe >= SOLTA_LONGE:
				break
	if alvo < 0:
		print("SONDA: presa em %s, sem rastro livre para pular de volta" % aqui)
		return false
	var para := _rastro[alvo]
	_rastro.resize(alvo)
	soltas += 1
	print("SONDA: presa em (%.1f, %.1f, %.1f); pulou de volta %.1f m pelo rastro" % [aqui.x, aqui.y, aqui.z, para.origin.distance_to(aqui)])
	andador.saltar(para, SALTO_DURA)
	_livre = para.origin
	_livre_base = para.basis
	_comecou_preso = false
	_rente_t = 0.0
	return true


## Se o casco em `p` encosta em algo sólido (o chão não conta). Com `folga`, as esferas um pouco maiores
## (`COLISAO_FOLGA`): o ponto livre só é guardado com essa folga (relatório §219). Sem ela, forçando contra um sólido, a
## sonda chegava a milímetros dele; dali, uns milímetros a mais na altura do casco encostavam o ponto livre, e ela
## passava a atravessar o sólido como se tivesse começado presa.
##
## Com `de` (o ponto livre, com o giro de lá), uma pedra que o casco já deixa para trás não conta (`_pedra_solta`).
func _bate(p: Vector3, folga := false, de := Vector3.INF) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _esfera_folga if folga else _esfera
	q.collision_mask = 1 | 2
	var xf := Transform3D(andador.global_basis, p)
	var xf_de := Transform3D(_livre_base, de) if de.is_finite() else Transform3D()
	for ponto in _pontos_colisao:
		var meio := xf * ponto
		q.transform = Transform3D(Basis(), meio)
		for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
			var c: Object = h.get("collider")
			if c == null or c.is_class("Terrain3D"):
				continue  # o chão
			if _pedra_solta(c, int(h.get("shape")), meio, xf_de * ponto if de.is_finite() else Vector3.INF, folga):
				continue
			toque = [c, int(h.get("shape")), meio]
			return true
	return false


## Relatório §340: as colunas das pedras (`Flora._fechar`) têm o topo reto da largura toda, e a pedra é redonda; numa
## encosta, a sonda que vinha de cima passava com a barriga logo acima do topo, e no pé de baixo dela o topo ficava
## quase um metro acima do chão, sem pedra à vista. Dali, qualquer passo abaixava o casco uns centímetros (a altura
## segue a média dos pés), o casco encostava no topo, voltava ao ponto livre e ela não saía mais para lado nenhum.
## Agora, numa coluna da flora, não é esbarrão:
## - com `antes` (a mesma esfera no ponto livre), a esfera que se afasta do eixo, em qualquer altura: numa encosta
##   forte, o casco que sai de cima dela cai e inclina mais rápido do que se afasta;
## - a esfera por cima do topo: o meio dela dentro da coluna e até `PEDRA_AFUNDA` abaixo do topo. O ponto livre
##   (`folga`) só fica com o meio pelo menos `PEDRA_SOBRA` acima dele, para os passos não a prenderem.
## Chegar perto do eixo continua barrado: entrar de lado numa pedra, e afundar nela andando por cima.
func _pedra_solta(c: Object, forma: int, meio: Vector3, antes: Vector3, folga: bool) -> bool:
	var sb := c as StaticBody3D
	if pedras_antigas or sb == null or not sb.get_parent() is Flora:
		return false
	var cs := sb.shape_owner_get_owner(sb.shape_find_owner(forma)) as CollisionShape3D
	if cs == null or not cs.shape is CylinderShape3D:
		return false
	var cil := cs.shape as CylinderShape3D
	var eixo := cs.global_position
	var acima := meio.y - (eixo.y + cil.height * 0.5)
	var d := Vector2(meio.x - eixo.x, meio.z - eixo.z).length()
	if antes.is_finite() and d > Vector2(antes.x - eixo.x, antes.z - eixo.z).length() + 0.001:
		return true  # saindo de perto dela
	return d < cil.radius and acima > (PEDRA_SOBRA if folga else -PEDRA_AFUNDA)  # por cima dela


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
