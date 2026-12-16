class_name MusicaTravessia
extends Node
## A música de travessia (relatório §345, pedido dele de 2026-12-16, inspirada no Death Stranding): na calma não toca
## música, só o planeta. A sonda precisa passar `SOSSEGO` s na calma, andando ou parada (§345.1). Depois disso, a
## música entra quando chega um momento:
##   - o alto de um morro com vista: `VISTA` m acima do chão em volta, a `VOLTA` m;
##   - ou um lugar novo, nos últimos `NOVO` s: um que entrou na bússola (`Planeta.ACHA`) ou que o zoom prendeu.
## Sem momento nenhum até `SEM_MOMENTO` s de calma, ela entra assim mesmo.
##
## Ela toca inteira e entra devagar (`ENTRA` s). Se a horda vier, ou o bando da noite, ou se o corpo cair, sai em
## `SAI` s. No máximo uma a cada `INTERVALO` s, do começo de uma ao começo da próxima. A cortada antes de `CORTADA`
## do fim volta para o saco, e a espera fica em `ESPERA_CORTADA`. Nenhuma repete antes de todas tocarem, e não aparece
## título na tela.
##
## As seis são do Scott Buckley (CC-BY 4.0), escolhidas por ele. Os MP3 vêm de tools/musica_travessia.py, que mede o
## volume delas e dá o `ganho` de cada uma; os créditos estão em CREDITOS.md.

const PASTA := "res://assets/musica/%s.mp3"
## Nome do arquivo -> dB para as seis soarem com a mesma força (tools/musica_travessia.py).
const MUSICAS := {
	"memories_of_stone": -0.7,
	"hymn_to_the_dawn": -0.3,
	"the_distant_sun": 18.6,  # (gravada bem mais baixa que as outras: pico a -17 dB)
	"hiraeth": 0.0,
	"shadows_and_dust": 1.2,
	"permafrost": 0.9,
}
const DB := -4.0  # 1 dB abaixo de como a calma velha soava (ela, a -5 dB, era 3 dB mais forte que estas)
const SOSSEGO := 60.0  # s na calma, andando ou parada (pedido dele: era 1 min e meio andando, ficou 1 min)
const VISTA := 8.0  # m acima do chão em volta
const VOLTA := 150.0  # m: o raio do chão em volta (o mesmo do mapa, `Exploracao.MORRO_VOLTA`)
const NOVO := 20.0  # s em que um lugar novo ainda conta como momento
const SEM_MOMENTO := 240.0  # s de calma sem morro nem lugar novo: entra assim mesmo
const INTERVALO := Vector2(720.0, 900.0)  # s entre o começo de uma e o da outra (12 a 15 min)
const CORTADA := 0.33
const ESPERA_CORTADA := 240.0
const ENTRA := 8.0
const SAI := 3.0
const OLHA_A_CADA := 0.5
const MUDA := -60.0

var modo: ModoSonda
var calma_t := 0.0  # s na calma desde a última música ou a última luta
var espera := 0.0  # s até a próxima poder entrar
var tocando := ""  # a que toca agora ("" nenhuma)
var motivo := ""  # por que a última entrou: "morro", "lugar" ou "tempo"
var tocadas: Array[String] = []  # as que já entraram, na ordem (testes)
var cortadas := 0
var acima := 0.0  # m acima do chão em volta, na última olhada
var _saco: Array[String] = []
var _p: AudioStreamPlayer
var _nivel := 0.0  # 0 muda, 1 inteira
var _saindo := false
var _vistos := -1  # os lugares conhecidos (bússola e zoom), na última olhada
var _novo_t := INF
var _olha_t := 0.0


func comecar(m: ModoSonda) -> void:
	modo = m
	_p = AudioStreamPlayer.new()
	_p.name = "Travessia"
	_p.volume_db = MUDA
	_p.bus = Preferencias.bus("musica")
	add_child(_p)


func _process(delta: float) -> void:
	if modo == null or modo.jogo == null or not is_instance_valid(_p):
		return
	espera = maxf(espera - delta, 0.0)
	_novo_t += delta
	_olha_t -= delta
	if _olha_t <= 0.0:
		_olha_t = OLHA_A_CADA
		_olhar()
	var perigo := _perigo()
	if tocando != "":
		_tocar(delta, perigo)
		return
	if perigo:
		calma_t = 0.0
		return
	if not modo.calma():
		return  # (um inseto perto ou o drone fora: o tempo para, mas não zera)
	calma_t += delta
	if espera > 0.0 or calma_t < SOSSEGO:
		return
	if acima >= VISTA:
		_entrar("morro")
	elif _novo_t <= NOVO:
		_entrar("lugar")
	elif calma_t >= SEM_MOMENTO:
		_entrar("tempo")


## A luta, o bando da noite em volta, o corpo caído ou o fim: a música sai e o tempo de calma zera.
func _perigo() -> bool:
	var c := modo.corpo
	return modo.luta or modo.jogo.partida.fase != Partida.Fase.CALMA or c == null or c.destruido \
		or (modo.bando != null and modo.bando.ativo)


func _olhar() -> void:
	var p := modo.onde()
	var soma := 0.0
	for k in 8:
		var a := k * TAU / 8.0
		soma += TerrenoTeste.altura_rapida(p.x + cos(a) * VOLTA, p.z + sin(a) * VOLTA)
	acima = TerrenoTeste.altura_rapida(p.x, p.z) - soma / 8.0
	var n := modo.exploracao.vistos.size() if modo.exploracao else 0
	for l in modo.jogo.planeta.lugares:
		if bool(l.get("revelado", false)) and not (modo.exploracao and modo.exploracao.vistos.has(int(l["id"]))):
			n += 1
	if _vistos >= 0 and n > _vistos:
		_novo_t = 0.0
	_vistos = n


func _entrar(por: String) -> void:
	if _saco.is_empty():
		_saco.assign(MUSICAS.keys())
		_saco.shuffle()
		if _saco.size() > 1 and not tocadas.is_empty() and _saco[0] == tocadas[-1]:
			_saco.reverse()  # (a última do saco de antes não abre o saco novo)
	var nome: String = _saco.pop_front()
	var s := load(PASTA % nome) as AudioStream
	if s == null:
		push_warning("travessia: sem %s" % nome)
		return
	_p.stream = s
	_nivel = 0.0
	_saindo = false
	_p.volume_db = MUDA
	_p.play()
	tocando = nome
	motivo = por
	tocadas.append(nome)
	espera = randf_range(INTERVALO.x, INTERVALO.y)
	calma_t = 0.0
	print("SONDA: travessia: entrou %s (%s, %.0f m acima do chão em volta; a próxima daqui a %d min)" % [nome, por,
		acima, roundi(espera / 60.0)])


func _tocar(delta: float, perigo: bool) -> void:
	if perigo:
		_saindo = true
	_nivel = move_toward(_nivel, 0.0 if _saindo else 1.0, delta / (SAI if _saindo else ENTRA))
	_p.volume_db = DB + float(MUSICAS.get(tocando, 0.0)) + linear_to_db(maxf(_nivel, 0.001))
	if _saindo and _nivel <= 0.0:
		var feito := _p.get_playback_position() / maxf(_p.stream.get_length(), 1.0)
		_p.stop()
		cortadas += 1
		if feito < CORTADA:
			_saco.push_front(tocando)
			espera = ESPERA_CORTADA
		print("SONDA: travessia: %s saiu com %d%% tocada (a próxima daqui a %d min)" % [tocando, roundi(feito * 100.0),
			roundi(espera / 60.0)])
		tocando = ""
		calma_t = 0.0
	elif not _p.playing:
		print("SONDA: travessia: %s acabou" % tocando)
		tocando = ""
		calma_t = 0.0


## Para o medidor.
func estado() -> String:
	if tocando != "":
		return "música: %s (%s), %d%%%s" % [tocando, motivo, roundi(_p.get_playback_position() / maxf(_p.stream.get_length(), 1.0) * 100.0),
			" saindo" if _saindo else ""]
	return "música: calma %d de %d s · %.0f m acima do chão (vista a %d) · próxima %s" % [roundi(calma_t), roundi(SOSSEGO),
		acima, roundi(VISTA), "pode" if espera <= 0.0 else "em %d:%02d" % [floori(espera / 60.0), int(espera) % 60]]
