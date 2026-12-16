class_name SonsJogo
extends Node
## O som do mundo em volta (doc §48): a música, o chiado do enxame perto de quem ouve, o zumbido dos voadores e as
## mordidas. E os atalhos dos acertos (estáticos, para quem atira chamar): a bala na carne e o inseto que morre.
## Os WAV são sintetizados por tools/sons_etapa4.py e tools/sons_bloco_i.py.
##
## A música em camadas (doc §118, a I4), todas a 120 bpm: a calma (64 s); na horda, a música dela e a camada que sobe
## com os insetos perto (32 s, um AudioStreamSynchronized), que entra no compasso da calma. Quando a horda acaba, um
## acorde de alívio, e a calma volta do começo, devagar. A percussão do aviso (a sirene do ciclo antigo) saiu na
## limpeza do relatório §162.
##
## **Desligada desde 2026-12-08** (`COM_MUSICA`, pedido dele; docs/SONS.md §11): nenhuma das três toca nem carrega. As
## músicas novas (o menu e a noite, §8 de lá) vêm depois; para a velha voltar, basta ligar a chave.

const COM_MUSICA := false  # a calma, a horda e o alívio (desligadas a pedido dele em 2026-12-08)
const MUSICA_DB := -5.0  # a música por baixo dos tiros, da sirene e das transmissões; a -11 sumia junto do motor (doc §53)
const TROCA := 4.0  # segundos para a calma dar lugar à horda
const VOLTA := 10.0  # segundos para a calma voltar depois da horda, por baixo do alívio
const COMPASSO := 2.0  # 4 tempos a 120 bpm: a horda entra na mesma fase do compasso da calma
const CAMADA_RAIO := 60.0  # m em volta de quem ouve em que os insetos contam para a camada da horda
const CAMADA_CHEIA := 70  # insetos nesse raio para a camada soar inteira
const CAMADA_DB := 1.0
const CAMADA_MUDA := 2.5  # segundos para a camada ir de muda a inteira
const OUVE := 32.0  # raio (m) em que o enxame é ouvido
const OLHA_A_CADA := 0.12  # segundos entre as olhadas no enxame (perto e posicao custam)
const SILENCIO := -60.0
## As vozes dos insetos (relatório §343; tools/vozes_insetos.py, gravações CC0 do Freesound escolhidas por ele): cada
## espécie tem o grito de longe, a ameaça de perto e o ganido, e soam no máximo VOZES_MAX juntas.
const VOZ := {EnxameNo.CORREDOR: "corredor", EnxameNo.ZUMBIDOR: "zumbidor", EnxameNo.COURACADO: "couracado",
		EnxameNo.CUSPIDOR: "cuspidor", EnxameNo.RASTEJADOR: "rastejador", EnxameNo.MATRIZ: "matriz"}
const VOZ_VARIACOES := {"voz_corredor_longe": 3}  # as outras têm 2
const VOZES_MAX := 3
## O grito de longe: um dos que vêm correndo para quem ouve (chegou LONGE_CHEGA m mais perto em LONGE_OLHA s), entre
## LONGE_DE e LONGE_ATE m, o mais perto deles (o primeiro do bando); no mapa todo, um a cada LONGE_ESPERA s.
const LONGE_DE := 18.0
const LONGE_ATE := 130.0
const LONGE_OLHA := 0.5
const LONGE_CHEGA := 1.2
const LONGE_ESPERA := Vector2(3.5, 5.5)
const LONGE_DB := 6.0
## A ameaça de perto: um dos dois mais perto de quem ouve, a até PERTO_ATE m, um a cada PERTO_ESPERA s.
const PERTO_ATE := 12.0
const PERTO_ESPERA := Vector2(2.0, 3.0)
const PERTO_DB := 4.0
## O ganido: às vezes, na bala que entra (a que mata também, no lugar do grito de antes).
const GANIDO_CHANCE := 0.2
const GANIDO_MS := 900
const GANIDO_DB := 0.0
const MATRIZ_PASSO := 0.75  # segundos entre dois passos da matriz (doc §116)
const MATRIZ_OUVE := 90.0

var partida: Partida
var enxame: EnxameNo

var _calma: AudioStreamPlayer
var _horda: AudioStreamPlayer  # a horda e a camada dos insetos perto
var _horda_sync: AudioStreamSynchronized
var _mistura := 0.0  # 0 calma, 1 horda
var _na_horda := false
## O nível da camada da horda (0 a 1), e o máximo dele, para os testes.
var camada_nivel := 0.0
var camada_max := 0.0
var alivios := 0  # quantas vezes o acorde de alívio tocou
var perto_musica := 0  # os insetos a até CAMADA_RAIO de quem ouve, na última olhada
var _chiado: AudioStreamPlayer3D
var _zumbido: AudioStreamPlayer3D
var _chiado_db := SILENCIO
var _zumbido_db := SILENCIO
var _olhar_t := 0.0
var _mordidas_vistas := 0
var _mordida_t := 0.0
## Para os testes e o painel: quantos o chiado e o zumbido ouviram na última olhada.
var no_chao := 0
var no_ar := 0
var hordas_tocadas := 0  # quantas vezes a música da horda entrou
var passos_matriz := 0  # testes: os passos da matriz que soaram (doc §116)
var _matriz_t := 0.0
var mais_no_chao := 0  # o máximo que o chiado já ouviu de uma vez
var mais_no_ar := 0

static var _ultimo := {}  # grupo -> Time.get_ticks_msec() do último toque
static var _vozes: Array = []  # as vozes de inseto soando (AudioStreamPlayer3D)
static var vozes_max_juntas := 0  # testes: o máximo de vozes que já soaram juntas
var vozes_longe := 0  # testes: os gritos de longe e as ameaças que saíram
var vozes_perto := 0
var _longe_t := 0.0
var _longe_olha_t := 0.0
var _longe_antes := {}  # id -> a distância dele a quem ouve, na última olhada
var _perto_t := 0.0


func montar(p: Partida, e: EnxameNo) -> void:
	partida = p
	enxame = e
	if COM_MUSICA:
		_horda_sync = _camadas(["musica_horda", "musica_horda_mais"])
		_calma = _musica("Calma", Som.laco_stream("musica_calma"))
		_horda = _musica("Horda", _horda_sync)
		_calma.volume_db = MUSICA_DB
		_calma.play()
	_chiado = _laco("enxame_loop")
	_zumbido = _laco("zumbido_loop")


## Laços do mesmo tamanho (ou que dividem o maior) tocando juntos, amostra a amostra; a primeira inteira e as
## outras mudas, até o jogo subir.
func _camadas(nomes: Array) -> AudioStreamSynchronized:
	var s := AudioStreamSynchronized.new()
	s.stream_count = nomes.size()
	for k in nomes.size():
		s.set_sync_stream(k, Som.laco_stream(nomes[k]))
		s.set_sync_stream_volume(k, 0.0 if k == 0 else SILENCIO)
	return s


func _musica(nome: String, s: AudioStream) -> AudioStreamPlayer:
	var m := AudioStreamPlayer.new()
	m.name = nome
	m.stream = s
	m.volume_db = SILENCIO
	m.bus = Preferencias.bus("musica")
	add_child(m)
	return m


func _laco(nome: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = nome
	p.stream = Som.laco_stream(nome)
	p.volume_db = SILENCIO
	p.bus = Preferencias.bus_de(nome)
	p.unit_size = 10.0
	p.max_distance = OUVE + 25.0
	p.top_level = true
	add_child(p)
	return p


func _process(delta: float) -> void:
	if partida == null:
		return
	var musica_ok := not COM_MUSICA or (is_instance_valid(_calma) and is_instance_valid(_horda))
	if not (musica_ok and is_instance_valid(_chiado) and is_instance_valid(_zumbido)):
		set_process(false)  # o `fechar` das baterias solta todos os tocadores antes de sair
		return
	if COM_MUSICA:
		_tocar_musica(delta)
	if enxame == null or enxame.sim == null:
		return
	_olhar_t -= delta
	if _olhar_t <= 0.0:
		_olhar_t = OLHA_A_CADA
		_olhar_enxame()
	_chiado.volume_db = move_toward(_chiado.volume_db, _chiado_db, delta * 30.0)
	_zumbido.volume_db = move_toward(_zumbido.volume_db, _zumbido_db, delta * 40.0)
	_ligar(_chiado)
	_ligar(_zumbido)
	_mordidas(delta)
	_passos_matriz(delta)
	_vozes_de_longe(delta)
	_vozes_de_perto(delta)


## Uma voz de inseto (`papel`: "longe", "perto" ou "ganido") onde ele está. Não sai se a espécie não tem voz ou se já
## soam VOZES_MAX.
static func voz(pai: Node, especie: int, papel: String, onde: Vector3, db: float, cheio: float, alcance: float) -> bool:
	if not VOZ.has(especie):
		return false
	_vozes = _vozes.filter(func(p: Variant) -> bool: return is_instance_valid(p) and (p as AudioStreamPlayer3D).playing)
	if _vozes.size() >= VOZES_MAX:
		return false
	var base := "voz_%s_%s" % [VOZ[especie], papel]
	var s := Som.toque3d(pai, Som.variacao(base, int(VOZ_VARIACOES.get(base, 2))), onde, db, cheio, alcance)
	if s == null:
		return false
	_vozes.append(s)
	vozes_max_juntas = maxi(vozes_max_juntas, _vozes.size())
	return true


## O ouvido no chão (debaixo da câmera), ou INF.
func _ouvido_chao() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.INF
	var o := cam.global_position
	o.y = float(enxame.sim.altura(o.x, o.z))
	return o


func _vozes_de_longe(delta: float) -> void:
	_longe_t -= delta
	_longe_olha_t -= delta
	if _longe_olha_t > 0.0:
		return
	_longe_olha_t = LONGE_OLHA
	var ouvido := _ouvido_chao()
	if not ouvido.is_finite():
		return
	var sim: Object = enxame.sim
	var ids: PackedInt32Array = sim.perto(ouvido, LONGE_ATE, 240)
	var antes := _longe_antes
	_longe_antes = {}
	var melhor := -1
	var melhor_d := INF
	for i in ids:
		var p: Vector3 = sim.posicao(i)
		var d := Vector2(p.x - ouvido.x, p.z - ouvido.z).length()
		_longe_antes[i] = d
		if d >= LONGE_DE and d < melhor_d and antes.has(i) and float(antes[i]) - d >= LONGE_CHEGA:
			melhor = i
			melhor_d = d
	if melhor < 0 or _longe_t > 0.0:
		return
	var onde: Vector3 = sim.posicao(melhor)
	if voz(self, int(sim.especie(melhor)), "longe", onde + Vector3(0, 0.8, 0), LONGE_DB, 22.0, 230.0):
		vozes_longe += 1
		_longe_t = randf_range(LONGE_ESPERA.x, LONGE_ESPERA.y)


func _vozes_de_perto(delta: float) -> void:
	_perto_t -= delta
	if _perto_t > 0.0:
		return
	_perto_t = 0.25
	var ouvido := _ouvido_chao()
	if not ouvido.is_finite():
		return
	var sim: Object = enxame.sim
	var ids: PackedInt32Array = sim.perto(ouvido, PERTO_ATE, 24)
	if ids.is_empty():
		return
	var dois := [-1, -1]
	var dd := [INF, INF]
	for i in ids:
		var d := (sim.posicao(i) as Vector3).distance_squared_to(ouvido)
		if d < dd[0]:
			dois = [i, dois[0]]
			dd = [d, dd[0]]
		elif d < dd[1]:
			dois[1] = i
			dd[1] = d
	var k: int = dois[1] if dois[1] >= 0 and randf() < 0.4 else dois[0]
	var onde: Vector3 = sim.posicao(k)
	if voz(self, int(sim.especie(k)), "perto", onde + Vector3(0, 0.5, 0), PERTO_DB, 9.0, 70.0):
		vozes_perto += 1
		_perto_t = randf_range(PERTO_ESPERA.x, PERTO_ESPERA.y)


## O passo pesado da matriz (doc §116, a I2): a cada 0,75 s, um baque em cada uma das duas mais perto de quem ouve,
## a até `MATRIZ_OUVE` m. Só olha quando há matriz viva.
func _passos_matriz(delta: float) -> void:
	_matriz_t -= delta
	if _matriz_t > 0.0:
		return
	_matriz_t = MATRIZ_PASSO
	var sim: Object = enxame.sim
	if int(sim.vivos_especie(EnxameNo.MATRIZ)) <= 0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var ids: PackedInt32Array = sim.perto(cam.global_position, MATRIZ_OUVE, 160)
	var tocou := 0
	for i in ids:
		if int(sim.especie(i)) != EnxameNo.MATRIZ:
			continue
		var p: Vector3 = sim.posicao(i)
		Som.toque3d(self, Som.variacao("matriz_passo", 3), p, 2.0, 14.0, MATRIZ_OUVE + 20.0)
		passos_matriz += 1
		tocou += 1
		if tocou >= 2:
			break


## Na calma (e no fim) a calma; na horda, a música da horda, com a camada pelos insetos perto; quando a horda acaba, o alívio e a calma de volta (doc §118).
func _tocar_musica(delta: float) -> void:
	var horda := partida.fase == Partida.Fase.HORDA
	if horda and not _na_horda:
		_na_horda = true
		hordas_tocadas += 1
		if not _horda.playing:
			# do começo da horda, na mesma fase do compasso em que a calma está: o tempo não tropeça na troca
			var fase := fmod(_calma.get_playback_position(), COMPASSO) if _calma.playing else 0.0
			_horda.play(fase)
	elif not horda and _na_horda:
		_na_horda = false
		if partida.fase == Partida.Fase.CALMA:
			_alivio()
		if not _calma.playing:
			_calma.play(0.0)
	_mistura = move_toward(_mistura, 1.0 if horda else 0.0, delta / (TROCA if horda else VOLTA))
	_calma.volume_db = MUSICA_DB + linear_to_db(maxf(1.0 - _mistura, 0.001))
	_horda.volume_db = MUSICA_DB + 1.5 + linear_to_db(maxf(_mistura, 0.001))
	if _mistura >= 1.0 and _calma.playing:
		_calma.stop()
	if _mistura <= 0.0 and _horda.playing:
		_horda.stop()
	# a camada da horda: sobe com os insetos perto de quem ouve
	var alvo := 0.0
	if horda:
		alvo = clampf(log(1.0 + float(perto_musica)) / log(1.0 + float(CAMADA_CHEIA)), 0.0, 1.0)
	camada_nivel = move_toward(camada_nivel, alvo, delta / CAMADA_MUDA)
	camada_max = maxf(camada_max, camada_nivel)
	_horda_sync.set_sync_stream_volume(1, CAMADA_DB + _db(camada_nivel))


static func _db(nivel: float) -> float:
	return maxf(SILENCIO, linear_to_db(maxf(nivel, 0.0001)))


## O acorde de alívio, quando a horda acaba e a calma começa (doc §118).
func _alivio() -> void:
	alivios += 1
	var p := AudioStreamPlayer.new()
	p.stream = Som.stream("musica_alivio")
	p.volume_db = MUSICA_DB + 1.0
	p.bus = Preferencias.bus("musica")
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## Quem está perto de quem ouve: os do chão fazem o chiado (no meio deles), os que voam o zumbido (no mais perto).
func _olhar_enxame() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var ouvido := cam.global_position
	var sim: Object = enxame.sim
	var chao := ouvido
	chao.y = float(sim.altura(ouvido.x, ouvido.z))
	perto_musica = (sim.perto(chao, CAMADA_RAIO, CAMADA_CHEIA) as PackedInt32Array).size()
	var ids: PackedInt32Array = sim.perto(chao, OUVE, 80)
	var soma := Vector3.ZERO
	var voa_perto := Vector3.INF
	var voa_d := INF
	no_chao = 0
	no_ar = 0
	for i in ids:
		var p: Vector3 = sim.posicao(i)
		if p.y - float(sim.altura(p.x, p.z)) > 1.5:
			no_ar += 1
			var d := p.distance_squared_to(ouvido)
			if d < voa_d:
				voa_d = d
				voa_perto = p
		else:
			no_chao += 1
			soma += p
	mais_no_chao = maxi(mais_no_chao, no_chao)
	mais_no_ar = maxi(mais_no_ar, no_ar)
	if no_chao > 0:
		var meio := soma / float(no_chao)
		# o meio da massa, puxado um pouco para quem ouve (cercado, o som vem de todo lado)
		_chiado.global_position = meio.lerp(chao, clampf(float(no_chao) / 60.0, 0.0, 0.6))
		_chiado_db = -14.0 + 11.0 * clampf(log(float(no_chao)) / log(60.0), 0.0, 1.0)
	else:
		_chiado_db = SILENCIO
	if no_ar > 0:
		_zumbido.global_position = voa_perto
		_zumbido_db = -10.0 + 8.0 * clampf(float(no_ar) / 12.0, 0.0, 1.0)
	else:
		_zumbido_db = SILENCIO


## O laço só roda enquanto se ouve (parado, não gasta), e volta de um ponto sorteado.
func _ligar(p: AudioStreamPlayer3D) -> void:
	if p.volume_db > SILENCIO + 1.0 and not p.playing:
		p.play(randf() * p.stream.get_length())
	elif p.volume_db <= SILENCIO + 1.0 and p.playing:
		p.stop()


## Uma mordida a cada leva de dentes nas presas (a sonda, o drone, os coletores), no máximo umas 8 por segundo.
func _mordidas(delta: float) -> void:
	_mordida_t -= delta
	if enxame.mordidas == _mordidas_vistas:
		return
	var novas := enxame.mordidas - _mordidas_vistas
	_mordidas_vistas = enxame.mordidas
	if _mordida_t > 0.0 or novas <= 0:
		return
	_mordida_t = 0.12
	var db := -9.0 + minf(6.0, float(novas))
	Som.toque3d(self, Som.variacao("mordida", 3), enxame.mordida_onde, db, 6.0, 60.0)


# ---------------------------------------------------------------- os acertos (estáticos)

## Depois de um `segmento`: pegou num inseto, a bala na carne; matou, o estalo da morte (às vezes um grito).
## Na couraça (o tanque de frente) a bala bate e não entra: só a carne quando ela fura. `de` é de onde o tiro
## veio (a ponta do cano): o esguicho de gosma (`Visceral`, doc §49) sai na direção dele.
static func acerto(pai: Node, r: Dictionary, de := Vector3.INF, forca := 1.0) -> void:
	if not r.has("ponto"):
		return
	Visceral.acerto(pai, r, de, forca)  # (`forca`: o tamanho do esguicho pelo calibre, P6)
	var onde: Vector3 = r["ponto"]
	if bool(r.get("morreu", false)):
		morte(pai, onde, 0.0, 0.12, int(r.get("especie", -1)))
	elif bool(r.get("blindado", false)):
		# na couraça, o ricochete (doc §110, a H2): o tique do metal e o assobio da bala indo embora
		if _pode("ricochete", 70):
			Som.toque3d(pai, Som.variacao("ricochete", 3), onde, -5.0, 8.0, 80.0)
	else:
		if _pode("carne", 45):
			Som.toque3d(pai, Som.variacao("carne", 4), onde, -7.0, 7.0, 70.0)
		# às vezes ele gane (relatório §343)
		if randf() < GANIDO_CHANCE and _pode("ganido", GANIDO_MS):
			voz(pai, int(r.get("especie", -1)), "ganido", onde, GANIDO_DB, 8.0, 80.0)


## Os que morreram de uma vez num tiro de área (granada, canhão, chama, espada): uma morte, mais alta se foram
## muitos, e a chance de um grito.
static func mortes(pai: Node, onde: Vector3, quantos: int) -> void:
	if quantos <= 0:
		return
	morte(pai, onde, minf(6.0, 2.0 * log(float(quantos))), 0.12 + 0.04 * minf(float(quantos), 8.0))


## `especie`: a de quem morreu, se é um só (o grito é o ganido dela, relatório §343); -1, o grito de antes.
static func morte(pai: Node, onde: Vector3, mais_db := 0.0, chance_grito := 0.12, especie := -1) -> void:
	if _pode("morte", 55):
		Som.toque3d(pai, Som.variacao("inseto_morre", 4), onde, -6.0 + mais_db, 7.0, 80.0)
	if randf() >= chance_grito:
		return
	if VOZ.has(especie):
		if _pode("ganido", GANIDO_MS):
			voz(pai, especie, "ganido", onde, GANIDO_DB, 8.0, 110.0)
	elif _pode("grito", 900):
		Som.toque3d(pai, Som.variacao("inseto_grito", 2), onde, -8.0, 8.0, 110.0)


## No máximo um toque do grupo a cada `ms` milissegundos (tirando os testes, que contam todos).
static func _pode(grupo: String, ms: int) -> bool:
	var agora := Time.get_ticks_msec()
	if agora - int(_ultimo.get(grupo, -100000)) < ms:
		return false
	_ultimo[grupo] = agora
	return true
