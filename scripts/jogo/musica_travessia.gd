class_name MusicaTravessia
extends Node
## A música de travessia (relatório §345, pedido dele de 2026-12-16, inspirada no Death Stranding): na calma não toca
## música, só o planeta. Com `SOSSEGO` s de calma, andando ou parada, entra uma música inteira, devagar (`ENTRA` s).
## A luta, o bando da noite ou o corpo caído a tiram em `SAI` s e zeram a conta. É a única regra (§345.2, pedido dele:
## o alto do morro, o lugar novo e a espera de 12 a 15 min entre uma e outra saíram). Quando uma acaba, a conta
## recomeça: com mais `SOSSEGO` s de calma, vem a próxima. Nenhuma repete antes de todas tocarem; a cortada antes de
## `CORTADA` volta para o começo do saco. Não aparece título na tela.
##
## Enquanto ela toca, o corpo da sonda (o motor e a torre, no barramento `Preferencias.SONDA`) baixa até `ABAFO_DB`,
## junto com ela e na proporção da barra da música: com a música a zero nos ajustes, não baixa nada.
##
## As seis são do Scott Buckley (CC-BY 4.0), escolhidas por ele. Os MP3 vêm de tools/musica_travessia.py, que mede o
## volume delas e dá o ganho de cada uma; os créditos estão em CREDITOS.md.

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
const CORTADA := 0.33
const ENTRA := 8.0
const SAI := 3.0
const ABAFO_DB := 4.0  # o quanto o motor e a torre baixam com a música inteira e a barra dela no máximo
const MUDA := -60.0

var modo: ModoSonda
var calma_t := 0.0  # s na calma desde a última música ou a última luta
var tocando := ""  # a que toca agora ("" nenhuma)
var tocadas: Array[String] = []  # as que já entraram, na ordem (testes)
var cortadas := 0
var abafo := 0.0  # dB no barramento do corpo da sonda agora (0 sem música)
var _saco: Array[String] = []
var _p: AudioStreamPlayer
var _nivel := 0.0  # 0 muda, 1 inteira
var _saindo := false


func comecar(m: ModoSonda) -> void:
	modo = m
	_p = AudioStreamPlayer.new()
	_p.name = "Travessia"
	_p.volume_db = MUDA
	_p.bus = Preferencias.bus("musica")
	add_child(_p)


func _exit_tree() -> void:
	_abafar(0.0)


func _process(delta: float) -> void:
	if modo == null or modo.jogo == null or not is_instance_valid(_p):
		return
	var perigo := _perigo() or _na_gruta()
	if tocando != "":
		_tocar(delta, perigo)
	elif perigo:
		calma_t = 0.0
	elif modo.calma():  # (um inseto perto ou o drone fora: a conta para, mas não zera)
		calma_t += delta
		if calma_t >= SOSSEGO:
			_entrar()
	var barra := clampf(float(Preferencias.valor("musica")), 0.0, 1.0)
	_abafar(-ABAFO_DB * _nivel * barra if tocando != "" else 0.0)


## A luta, o bando da noite em volta, o corpo caído ou o fim: a música sai e a conta da calma zera.
func _perigo() -> bool:
	var c := modo.corpo
	return modo.luta or modo.jogo.partida.fase != Partida.Fase.CALMA or c == null or c.destruido \
		or (modo.bando != null and modo.bando.ativo)


## Dentro da gruta do cofre, o silêncio do ninho (relatório §349): a música sai como na luta, e a calma não conta.
func _na_gruta() -> bool:
	var c := modo.corpo
	if c == null:
		return false
	var p := c.andador.global_position
	return TerrenoTeste.mundo().dentro_da_gruta(p.x, p.z)


func _abafar(db: float) -> void:
	if absf(db - abafo) < 0.01 and (db != 0.0 or abafo == 0.0):
		return
	abafo = db
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(Preferencias.bus_sonda()), abafo)


func _entrar() -> void:
	if _saco.is_empty():
		_saco.assign(MUSICAS.keys())
		_saco.shuffle()
		if _saco.size() > 1 and not tocadas.is_empty() and _saco[0] == tocadas[-1]:
			_saco.reverse()  # (a última do saco de antes não abre o saco novo)
	var nome: String = _saco.pop_front()
	calma_t = 0.0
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
	tocadas.append(nome)
	print("SONDA: travessia: entrou %s" % nome)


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
		print("SONDA: travessia: %s saiu com %d%% tocada" % [tocando, roundi(feito * 100.0)])
		tocando = ""
		_nivel = 0.0
		calma_t = 0.0
	elif not _p.playing:
		print("SONDA: travessia: %s acabou" % tocando)
		tocando = ""
		_nivel = 0.0
		calma_t = 0.0


## Para o medidor.
func estado() -> String:
	if tocando != "":
		return "música: %s, %d%%%s · sonda %.1f dB" % [tocando, roundi(_p.get_playback_position() / maxf(_p.stream.get_length(), 1.0) * 100.0),
			" saindo" if _saindo else "", abafo]
	return "música: calma %d de %d s" % [roundi(calma_t), roundi(SOSSEGO)]
