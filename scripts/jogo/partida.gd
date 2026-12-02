class_name Partida
extends Node
## O ciclo da partida (doc §5.2): calma → aviso → horda → rescaldo (o começo da calma seguinte). Guarda o
## metal, conta os ciclos, escolhe o lado de cada horda e a solta em bandos. A partida acaba quando o módulo
## cai ou quando o robô morre sem metal para um corpo novo (§16).

enum Fase { CALMA, AVISO, HORDA, FIM }

signal mudou(fase: int)
signal acabou(motivo: String)

var fase := Fase.CALMA
var tempo := Num.CALMA_PRIMEIRA  # o que falta da fase (na horda, o tempo dela)
var ciclo := 0  # quantas hordas já vieram (a próxima é a `ciclo`)
var metal := Num.METAL_INICIAL
var lado := 0.0  # de onde a horda vem: o ângulo, a partir do módulo (0 é +X; -PI/2 é o norte, -Z)
var horda_total := 0
var horda_mortos := 0  # da horda atual
var motivo := ""
var rapido := false  # testes: calmas e avisos curtos
var ultima_calma := 0.0  # quanto durou a calma em curso, para a tela mostrar o rescaldo

var sim: Object  # o Enxame
var centro := Vector3.ZERO  # o módulo
var _bandos: Array = []  # [quando, quantos, onde, espécie]
var _recuou := false
var _mortos_antes := 0
var _sorteio := RandomNumberGenerator.new()


func _ready() -> void:
	_sorteio.seed = 7
	_sortear_lado()


func calma_total() -> float:
	if rapido:
		return 45.0 if ciclo == 0 else 35.0
	return Num.CALMA_PRIMEIRA if ciclo == 0 else Num.CALMA


func aviso_total() -> float:
	return 20.0 if rapido else Num.AVISO


## Recomeça a calma do ciclo atual (o começo da partida e a volta depois da derrota).
func comecar_calma() -> void:
	fase = Fase.CALMA
	tempo = calma_total()
	ultima_calma = tempo
	motivo = ""
	_bandos.clear()
	mudou.emit(fase)


## O jogador chama a horda agora (pela visão do drone): a calma acaba e o aviso começa.
func antecipar() -> void:
	if fase == Fase.CALMA:
		tempo = 0.0


func gastar(custo: int) -> bool:
	if metal < custo:
		return false
	metal -= custo
	return true


func perder(por: String) -> void:
	if fase == Fase.FIM:
		return
	fase = Fase.FIM
	motivo = por
	mudou.emit(fase)
	acabou.emit(por)


## Quantos insetos faltam na horda (vivos e na fila).
func restam() -> int:
	if sim == null or fase != Fase.HORDA:
		return 0
	return int(sim.vivos()) + int(sim.na_fila())


## O lado da horda em palavras, para a tela: "norte", "nordeste"...
func nome_lado() -> String:
	# 0 rad é +X (leste); -Z é o norte.
	var graus := fposmod(rad_to_deg(lado) + 90.0, 360.0)  # 0 = norte, 90 = leste
	var nomes := ["norte", "nordeste", "leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste"]
	return nomes[roundi(graus / 45.0) % 8]


func saida() -> Vector3:
	return centro + Vector3(cos(lado), 0.0, sin(lado)) * Num.SAIDA_RAIO


func _sortear_lado() -> void:
	lado = _sorteio.randf() * TAU


func _process(delta: float) -> void:
	match fase:
		Fase.CALMA:
			tempo -= delta
			if tempo <= 0.0:
				_aviso()
		Fase.AVISO:
			tempo -= delta
			if tempo <= 0.0:
				_horda()
		Fase.HORDA:
			tempo += delta
			_soltar_bandos()
			if sim:
				horda_mortos = int(sim.mortos()) - _mortos_antes
			if _bandos.is_empty() and restam() == 0:
				_fim_da_horda()
			elif tempo > Num.HORDA_MAX and not _recuou and sim:
				# a horda desiste: quem sobrou volta para a borda (doc §5.2)
				_recuou = true
				sim.recuar(saida())


func _aviso() -> void:
	fase = Fase.AVISO
	tempo = aviso_total()
	_sortear_lado()
	mudou.emit(fase)


func _horda() -> void:
	fase = Fase.HORDA
	tempo = 0.0
	_recuou = false
	_mortos_antes = int(sim.mortos()) if sim else 0
	horda_mortos = 0
	var m := Num.mistura(ciclo)
	horda_total = m[0] + m[1] + m[2]
	# Os bandos saem do mesmo lado, num leque de uns 50°, um depois do outro (doc §12.2).
	_bandos.clear()
	for b in Num.BANDOS:
		var a := lado + (b - (Num.BANDOS - 1) * 0.5) * 0.4 + _sorteio.randf_range(-0.1, 0.1)
		var onde := centro + Vector3(cos(a), 0.0, sin(a)) * (Num.SAIDA_RAIO + _sorteio.randf_range(-10.0, 10.0))
		var quando := b * Num.BANDO_INTERVALO
		for esp in 3:
			var n := floori(m[esp] / float(Num.BANDOS)) + (m[esp] % Num.BANDOS if b == 0 else 0)
			if n > 0:
				_bandos.append([quando, n, onde, esp])
	mudou.emit(fase)
	_soltar_bandos()


func _soltar_bandos() -> void:
	if sim == null:
		_bandos.clear()
		return
	var fica: Array = []
	for b: Array in _bandos:
		if tempo >= float(b[0]):
			sim.soltar(int(b[1]), b[2], 14.0, int(b[3]))
		else:
			fica.append(b)
	_bandos = fica


func _fim_da_horda() -> void:
	ciclo += 1
	comecar_calma()


## O que a volta depois da derrota precisa (o começo da última calma).
func retrato() -> Dictionary:
	return {"ciclo": ciclo, "metal": metal, "semente": _sorteio.state}


func restaurar(r: Dictionary) -> void:
	ciclo = int(r["ciclo"])
	metal = int(r["metal"])
	_sorteio.state = int(r["semente"])
	comecar_calma()
	ultima_calma = tempo + Num.RESCALDO  # a volta da derrota não mostra o rescaldo da horda perdida
