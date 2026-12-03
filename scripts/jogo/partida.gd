class_name Partida
extends Node
## O ciclo da partida (doc §5.2): calma → aviso → horda → rescaldo (o começo da calma seguinte). Guarda os
## recursos (metal, biomassa e dados; a energia é da rede, na `Base`), a pesquisa e o estágio do planeta, conta
## os ciclos, escolhe o lado de cada horda (puxado pelo barulho da base, §13) e a solta em ondas (§28): cada onda
## chega numa frente larga, para fora do alcance das torres e investe junta; as seguintes vêm por outros lados.
## A partida acaba quando o módulo cai ou quando o robô morre sem metal para um corpo novo (§16).

enum Fase { CALMA, AVISO, HORDA, FIM }

signal mudou(fase: int)
signal acabou(motivo: String)
signal ganhou_dados(quantos: int, de_onde: String)
signal transmitiu(qual: String)  # "relatorio" ou "marco"
signal estagio_subiu(estagio: int)
signal onda_mudou(qual: int, estado: int, de_onde: String)  # estado: 1 parou e espera, 2 investe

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
var _ondas: Array = []  # as que ainda vão sair: [quando, ângulo, [quantos de cada espécie]]
var _soltas: Array = []  # as que saíram: [id no Enxame, ângulo, último estado]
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
	_ondas.clear()
	_soltas.clear()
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
func nome_lado(a := INF) -> String:
	if a == INF:
		a = lado
	# 0 rad é +X (leste); -Z é o norte.
	var graus := fposmod(rad_to_deg(a) + 90.0, 360.0)  # 0 = norte, 90 = leste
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
			_soltar_ondas()
			if sim:
				horda_mortos = int(sim.mortos()) - _mortos_antes
			if _ondas.is_empty() and restam() == 0:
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
	# A horda em ondas (§28): a primeira do lado sorteado; as outras, uns segundos depois, de um flanco.
	_ondas.clear()
	_soltas.clear()
	var n := Num.ondas(ciclo)
	for k in n:
		var a := lado
		if k > 0:
			a += (1.0 if k % 2 == 1 else -1.0) * _sorteio.randf_range(1.0, 1.9)
		var parte: Array[int] = []
		for esp in m.size():
			parte.append(floori(m[esp] / float(n)) + (m[esp] % n if k == 0 else 0))
		_ondas.append([k * Num.ONDA_INTERVALO, a, parte])
	if sim:
		sim.definir_espera(Num.ESPERA_DIST, Num.ESPERA_MAX)
	mudou.emit(fase)
	_soltar_ondas()


func _soltar_ondas() -> void:
	if sim == null:
		_ondas.clear()
		return
	var fica: Array = []
	for o: Array in _ondas:
		if tempo < float(o[0]):
			fica.append(o)
			continue
		var a := float(o[1])
		var dir := Vector3(cos(a), 0.0, sin(a))
		var onde := centro + dir * Num.SAIDA_RAIO
		var id: int = sim.nova_onda(onde)
		var lateral := Vector3(-dir.z, 0.0, dir.x)
		var parte: Array = o[2]
		for esp in parte.size():
			if int(parte[esp]) > 0:
				sim.soltar_frente(int(parte[esp]), onde, lateral, Num.FRENTE_LARGURA, Num.FRENTE_FUNDO, esp)
		_soltas.append([id, a, 0])
	_ondas = fica
	# avisa quando uma onda para e quando investe
	for s: Array in _soltas:
		var e: int = sim.onda_estado(int(s[0]))
		if e > int(s[2]):
			s[2] = e
			onda_mudou.emit(int(s[0]), e, nome_lado(float(s[1])))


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
