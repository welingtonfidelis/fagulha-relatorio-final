class_name AvisosSom
extends Node
## Os avisos pelo ouvido (docs/SONS.md §8 a §10, pedido dele de 2026-12-08: o que atrapalhava jogar sem som):
##
## - **o drone mordido:** uma faísca ou um golpe elétrico vindo dele, baixo e espaçado (no máximo um a cada
##   `DANO_A_CADA` s): ele luta longe da sonda, e o mesmo som repetido demais cansa (palavras dele);
## - **o drone ferido:** abaixo de metade da vida, um aviso curto, uma vez a cada descida;
## - **o drone quase caindo:** abaixo de um quarto, o alarme; repete a cada `ALARME_DRONE_A_CADA` s só se ele
##   levou mordida desde o último (parado e sem levar dano, não insiste);
## - **a sonda quase caindo:** abaixo de 30% da vida, o alarme de nave, com a mesma regra, a cada
##   `ALARME_SONDA_A_CADA` s;
## - **a onda que chega:** o coro dos insetos no ponto onde ela nasce (a 85 m do lugar), para o ouvido saber o lado.
##
## Os WAV saem de tools/sons_de_fora.py (gravações do OpenGameArt; créditos em CREDITOS.md).

const DANO_A_CADA := 1.2  # s
const DANO_DB := -12.0
const FERIDO := 0.5  # fração da vida do drone
const FERIDO_DB := -12.0
const QUASE := 0.25
const ALARME_DRONE_A_CADA := 5.0
const ALARME_DRONE_DB := -14.0
const SONDA_QUASE := 0.3
const ALARME_SONDA_A_CADA := 8.0
const ALARME_SONDA_DB := -12.0
const ONDA_DB := 6.0
const ONDA_CHEIO := 35.0  # m: o coro nasce a 85 m do lugar, e a sonda fica a até 25 m dele
const ONDA_ALCANCE := 320.0

var modo: ModoSonda
var _dano_t := 0.0
var _ferido := false
var _drone_t := 0.0  # s desde o último alarme do drone
var _mordido_desde := false  # levou mordida desde o último alarme
var _alarme_drone := false  # está abaixo de `QUASE` (o primeiro alarme da descida já tocou)
var _corpo: Pilotagem
var _vida_corpo := -1.0
var _sonda_t := 0.0
var _sonda_ferida := false  # levou dano desde o último alarme
var _alarme_sonda := false
## As contas dos testes.
var danos := 0
var feridos := 0
var alarmes_drone := 0
var alarmes_sonda := 0
var ondas := 0


func comecar(m: ModoSonda) -> void:
	modo = m
	modo.drone.mordido.connect(_drone_mordido)
	modo.onda_nasceu.connect(_onda)


func _physics_process(delta: float) -> void:
	if modo == null or modo.drone == null or modo.jogo.partida.fase == Partida.Fase.FIM:
		return
	_dano_t -= delta
	_drone_t += delta
	_sonda_t += delta
	_drone()
	_sonda()


func _fracao_drone() -> float:
	return modo.drone.vida / maxf(modo.drone.vida_max, 1.0)


func _drone_mordido(_dano: float) -> void:
	if modo.drone.vida <= 0.0:
		return  # caiu: a explosão e o sinal perdido falam por ele
	_mordido_desde = true
	if _dano_t <= 0.0:
		_dano_t = DANO_A_CADA
		danos += 1
		Som.toque3d(modo, Som.variacao("drone_dano", 4), modo.drone.global_position, DANO_DB, 6.0, 60.0)


func _drone() -> void:
	var f := _fracao_drone()
	if modo.drone.vida <= 0.0:
		return
	# ferido: uma vez por descida (volta a valer quando ele sara acima de 60%)
	if f < FERIDO and not _ferido:
		_ferido = true
		feridos += 1
		Som.ui("drone_ferido", FERIDO_DB)
		print("SONDA: aviso: o drone ferido (%d%% da vida)" % roundi(f * 100.0))
	elif f > FERIDO + 0.1:
		_ferido = false
	# quase caindo: o alarme na hora e de novo a cada `ALARME_DRONE_A_CADA` s, enquanto as mordidas seguem
	if f < QUASE:
		if not _alarme_drone or (_mordido_desde and _drone_t >= ALARME_DRONE_A_CADA):
			_alarme_drone = true
			_mordido_desde = false
			_drone_t = 0.0
			alarmes_drone += 1
			Som.ui("drone_alarme", ALARME_DRONE_DB)
			print("SONDA: aviso: o alarme do drone (%d%% da vida, %d danos soaram)" % [roundi(f * 100.0), danos])
	else:
		_alarme_drone = false


func _sonda() -> void:
	var c := modo.corpo
	if c != _corpo:
		# um corpo novo (ou o primeiro): começa do zero, sem alarme
		_corpo = c
		_vida_corpo = c.vida if c else -1.0
		_alarme_sonda = false
		_sonda_ferida = false
		return
	if c == null or c.destruido:
		return
	if c.vida < _vida_corpo - 0.01:
		_sonda_ferida = true
	_vida_corpo = c.vida
	if c.vida / maxf(c.vida_max, 1.0) < SONDA_QUASE:
		if not _alarme_sonda or (_sonda_ferida and _sonda_t >= ALARME_SONDA_A_CADA):
			_alarme_sonda = true
			_sonda_ferida = false
			_sonda_t = 0.0
			alarmes_sonda += 1
			Som.ui("sonda_alarme", ALARME_SONDA_DB)
			print("SONDA: aviso: o alarme da sonda (%d%% da vida)" % roundi(c.vida / maxf(c.vida_max, 1.0) * 100.0))
	else:
		_alarme_sonda = false


## Uma onda nasceu em `de`: o coro de lá.
func _onda(de: Vector3) -> void:
	ondas += 1
	var s := Som.toque3d(modo, Som.variacao("onda_chega", 2), de + Vector3(0, 2.0, 0), ONDA_DB, ONDA_CHEIO, ONDA_ALCANCE)
	print("SONDA: aviso: o coro da onda a %d m da sonda%s" % [roundi(de.distance_to(modo.onde())), "" if s else " (não soou)"])
