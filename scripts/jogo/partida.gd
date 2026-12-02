class_name Partida
extends Node
## O ciclo da partida (doc §5.2): calma → aviso → horda → rescaldo (o começo da calma seguinte). Guarda os
## recursos (metal, biomassa e dados; a energia é da rede, na `Base`), a pesquisa e o estágio do planeta, conta
## os ciclos, escolhe o lado de cada horda (puxado pelo barulho da base, §13) e a solta em bandos. A partida
## acaba quando o módulo cai ou quando o robô morre sem metal para um corpo novo (§16).

enum Fase { CALMA, AVISO, HORDA, FIM }

signal mudou(fase: int)
signal acabou(motivo: String)
signal ganhou_dados(quantos: int, de_onde: String)
signal transmitiu(qual: String)  # "relatorio" ou "marco"
signal estagio_subiu(estagio: int)

var fase := Fase.CALMA
var tempo := Num.CALMA_PRIMEIRA  # o que falta da fase (na horda, o tempo dela)
var ciclo := 0  # quantas hordas já vieram (a próxima é a `ciclo`)
var metal := Num.METAL_INICIAL
var biomassa := 0
var dados := 0
var estagio := 1
var ciclo_estagio := 0  # o ciclo em que o estágio atual começou
var pesquisa := Pesquisa.new()
var ruido := 0.0  # o barulho da base (a `Base` atualiza)
var ruido_centro := Vector3.ZERO  # de onde vem o barulho
var pressao := 1.0  # a da horda atual (§13)
var antena_fator := 0.0  # a melhor antena pronta, pela rede (a `Base` atualiza): 0 sem antena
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


## Gasta metal e biomassa juntos (os dois ou nenhum).
func pagar(custo_metal: int, custo_bio: int) -> bool:
	if metal < custo_metal or biomassa < custo_bio:
		return false
	metal -= custo_metal
	biomassa -= custo_bio
	return true


func ganhar_dados(n: int, de_onde: String) -> void:
	if n <= 0:
		return
	dados += n
	ganhou_dados.emit(n, de_onde)


## Começa um relatório (ou o marco) na antena, pagando os dados. Devolve "" ou o motivo de não dar.
func transmitir(qual: String) -> String:
	var tem := antena_fator > 0.0
	var falta := pesquisa.falta_marco(dados, tem) if qual == "marco" else pesquisa.falta_relatorio(dados, tem)
	if falta != "":
		return falta
	dados -= int(Num.MARCO["dados"]) if qual == "marco" else pesquisa.custo_relatorio()
	pesquisa.comecar(qual)
	return ""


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
	if fase != Fase.FIM and pesquisa.transmitindo != "":
		var foi := pesquisa.avancar(delta, antena_fator)
		if foi != "":
			if foi == "marco":
				estagio = 2
				ciclo_estagio = ciclo
				estagio_subiu.emit(estagio)
			transmitiu.emit(foi)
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
	pressao = Num.pressao(ruido)
	_sortear_lado()
	# o barulho puxa a horda: quanto mais barulho, mais vezes ela vem do lado de onde ele sai (§13)
	if ruido > 0.0 and _sorteio.randf() < minf(0.7, ruido * 0.08):
		var d := ruido_centro - centro
		if Vector2(d.x, d.z).length() > 4.0:
			lado = atan2(d.z, d.x) + _sorteio.randf_range(-0.5, 0.5)
	mudou.emit(fase)


func _horda() -> void:
	fase = Fase.HORDA
	tempo = 0.0
	_recuou = false
	_mortos_antes = int(sim.mortos()) if sim else 0
	horda_mortos = 0
	var m := mistura()
	horda_total = 0
	for n in m:
		horda_total += n
	# Os bandos saem do mesmo lado, num leque de uns 50°, um depois do outro (doc §12.2).
	_bandos.clear()
	for b in Num.BANDOS:
		var a := lado + (b - (Num.BANDOS - 1) * 0.5) * 0.4 + _sorteio.randf_range(-0.1, 0.1)
		var onde := centro + Vector3(cos(a), 0.0, sin(a)) * (Num.SAIDA_RAIO + _sorteio.randf_range(-10.0, 10.0))
		var quando := b * Num.BANDO_INTERVALO
		for esp in m.size():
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
	ganhar_dados(Num.DADOS_HORDA + Num.DADOS_HORDA_CICLO * ciclo, "a horda %d vencida" % (ciclo + 1))
	ciclo += 1
	comecar_calma()


## A mistura da horda deste ciclo, com o estágio e a pressão.
func mistura() -> Array[int]:
	return Num.mistura(ciclo, estagio, ciclo_estagio, pressao)


## O que a volta depois da derrota precisa (o começo da última calma).
func retrato() -> Dictionary:
	return {"ciclo": ciclo, "metal": metal, "semente": _sorteio.state, "biomassa": biomassa, "dados": dados,
		"estagio": estagio, "ciclo_estagio": ciclo_estagio, "pesquisa": pesquisa.retrato()}


func restaurar(r: Dictionary) -> void:
	ciclo = int(r["ciclo"])
	metal = int(r["metal"])
	_sorteio.state = int(r["semente"])
	biomassa = int(r["biomassa"])
	dados = int(r["dados"])
	estagio = int(r["estagio"])
	ciclo_estagio = int(r["ciclo_estagio"])
	pesquisa.restaurar(r["pesquisa"])
	comecar_calma()
	ultima_calma = tempo + Num.RESCALDO  # a volta da derrota não mostra o rescaldo da horda perdida
