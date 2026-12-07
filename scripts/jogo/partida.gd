class_name Partida
extends Node
## O ciclo da partida (doc §5.2): calma → aviso → horda → rescaldo (o começo da calma seguinte). Guarda os
## recursos (metal, biomassa e dados; a energia é da rede, na `Base`), a pesquisa e o estágio do planeta, conta
## os ciclos, escolhe o lado de cada horda (puxado pelo barulho da base, §13) e a solta em ondas (§28): cada onda
## para fora do alcance das torres e investe junta; as seguintes vêm por outros lados. Desde a §37 a horda sai dos
## ninhos (`Ninhos`): a sirene escolhe um ninho vivo, e cada onda sai das bocas de um deles, aos poucos. Sem ninhos
## (as cenas de teste), ela aparece numa frente larga a `SAIDA_RAIO` do módulo, como antes.
## A partida acaba quando o módulo cai ou quando o robô morre sem metal para um corpo novo (§16).

enum Fase { CALMA, AVISO, HORDA, FIM }

signal mudou(fase: int)
signal acabou(motivo: String)
signal ganhou_dados(quantos: int, de_onde: String)
signal transmitiu(qual: String)  # "relatorio" ou "marco"
signal estagio_subiu(estagio: int)
signal onda_mudou(qual: int, estado: int, de_onde: String)  # estado: 1 parou e espera, 2 investe
## Os caçadores (doc §73): 0 saíram, 1 pararam perto do alvo, 2 investem, 3 derrubaram o alvo e vêm para a base.
signal caca_mudou(estado: int, alvo: String)

var fase := Fase.CALMA
var tempo := Num.CALMA_PRIMEIRA  # o que falta da fase (na horda, o tempo dela)
var ciclo := 0  # quantas hordas já vieram (a próxima é a `ciclo`)
var metal := Num.METAL_INICIAL
var biomassa := 0
var dados := 0
var gasto := {"metal": 0, "biomassa": 0, "dados": 0}  # o que já se gastou, para a `Renda` (doc §101); fora do save
var estagio := 1
var ciclo_estagio := 0  # o ciclo em que o estágio atual começou
var pesquisa := Pesquisa.new()
var ruido := 0.0  # o barulho da base (a `Base` atualiza)
var ruido_centro := Vector3.ZERO  # de onde vem o barulho
var pressao := 1.0  # a da horda atual (§13)
var antena_fator := 0.0  # a melhor antena pronta, pela rede (a `Base` atualiza): 0 sem antena
const PORTA := PI * 0.5  # o lado da porta do módulo, o sul (+Z)
var lado := 0.0  # de onde a horda vem: o ângulo, a partir do módulo (0 é +X; -PI/2 é o norte, -Z)
var horda_total := 0
var horda_mortos := 0  # da horda atual
var motivo := ""
var rapido := false  # testes: calmas e avisos curtos
## A missão da defesa do posto (relatório §147): a `Missao` solta as ondas e muda a fase; o ciclo de calma, aviso e
## horda fica parado.
var missao := false
var sonda := false  # o jogo da sonda (relatório §149): sem o ciclo de calma, aviso e horda
var ultima_calma := 0.0  # quanto durou a calma em curso, para a tela mostrar o rescaldo

var sim: Object  # o Enxame
var ninhos: Ninhos  # de onde a horda sai (doc §37)
var ninho := -1  # o ninho da sirene (o da primeira onda); -1 sem ninhos
var centro := Vector3.ZERO  # o módulo
var base: Base  # os prédios (a Base põe): os alvos dos caçadores
var caca := {}  # o alvo dos caçadores desta horda (`Base.alvos_de_caca`); vazio, sem caçadores
var _cacas: Array = []  # as caçadas soltas: {"campo", "predios" (os de pé), "alvo" (o nome, com o lado)}
var _ondas: Array = []  # as que ainda vão sair: [quando, ângulo, [quantos de cada espécie], ninho]
var _soltas: Array = []  # as que saíram: [id no Enxame, ângulo, último estado] (+ o nome do alvo, nos caçadores)
var _recuou := false
var _mortos_antes := 0
var _sorteio := RandomNumberGenerator.new()


func _ready() -> void:
	# os lados da horda saem da semente do planeta (doc §83): antes era sempre a 7, e toda partida via a mesma
	# sequência. O relevo de sempre (baterias e fotos) tem a semente 7, então os testes não mudam. O save guarda o
	# estado do sorteio e o devolve em `restaurar`.
	_sorteio.seed = Mundo.atual.semente if Mundo.atual != null else 7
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
	_cacas.clear()
	caca = {}
	if ninhos:
		ninhos.dormir()
		ninhos.crescer()
	mudou.emit(fase)


## O jogador chama a horda agora (pela visão do drone): a calma acaba e o aviso começa.
func antecipar() -> void:
	if fase == Fase.CALMA:
		tempo = 0.0


func gastar(custo: int) -> bool:
	if metal < custo:
		return false
	metal -= custo
	gasto["metal"] += custo
	return true


## Gasta metal e biomassa juntos (os dois ou nenhum).
func pagar(custo_metal: int, custo_bio: int) -> bool:
	if metal < custo_metal or biomassa < custo_bio:
		return false
	metal -= custo_metal
	biomassa -= custo_bio
	gasto["metal"] += custo_metal
	gasto["biomassa"] += custo_bio
	return true


func ganhar_dados(n: int, de_onde: String) -> void:
	if n <= 0:
		return
	dados += n
	ganhou_dados.emit(n, de_onde)


## Os dados pagos pela transmissão em curso (0 sem ela): o save do meio da calma os devolve (doc §89), porque a
## volta perde a transmissão.
func dados_transmitindo() -> int:
	match pesquisa.transmitindo:
		"marco":
			return int(pesquisa.proximo_marco()["dados"])
		"relatorio":
			return pesquisa.custo_relatorio()
	return 0


## Começa um relatório (ou o marco) na antena, pagando os dados. Devolve "" ou o motivo de não dar.
func transmitir(qual: String) -> String:
	var tem := antena_fator > 0.0
	var falta := pesquisa.falta_marco(dados, tem) if qual == "marco" else pesquisa.falta_relatorio(dados, tem)
	if falta != "":
		return falta
	var custo := int(pesquisa.proximo_marco()["dados"]) if qual == "marco" else pesquisa.custo_relatorio()
	dados -= custo
	gasto["dados"] += custo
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
	if ninhos and ninho >= 0:
		return ninhos.pos(ninho)
	return centro + Vector3(cos(lado), 0.0, sin(lado)) * Num.SAIDA_RAIO


## O ângulo de um ninho visto do módulo.
func angulo_ninho(k: int) -> float:
	var p := ninhos.pos(k)
	return atan2(p.z - centro.z, p.x - centro.x)


## O ninho vivo mais perto do ângulo `a` (fora `menos`, se houver outro), ou -1.
func ninho_no_angulo(a: float, menos := -1) -> int:
	if ninhos == null:
		return -1
	var melhor := -1
	var dmin := INF
	var vivos := ninhos.vivos()
	for k in vivos:
		if k == menos and vivos.size() > 1:
			continue
		var d := absf(angle_difference(a, angulo_ninho(k)))
		if d < dmin:
			dmin = d
			melhor = k
	return melhor


## Para os testes e as fotos: a horda sai do ninho mais perto do ângulo `a`.
func forcar_lado(a: float) -> void:
	lado = a
	ninho = ninho_no_angulo(a)
	if ninho >= 0:
		lado = angulo_ninho(ninho)
		ninhos.dormir()
		ninhos.acordar(ninho, 0.6)


func _sortear_lado() -> void:
	lado = _sorteio.randf() * TAU


func _process(delta: float) -> void:
	if Jogo.tudo_liberado:  # o modo de teste: sempre sobra para comprar
		metal = maxi(metal, Jogo.TESTE_METAL)
		biomassa = maxi(biomassa, Jogo.TESTE_BIO)
	if fase != Fase.FIM and pesquisa.transmitindo != "":
		var foi := pesquisa.avancar(delta, antena_fator)
		if foi != "":
			if foi == "marco":
				estagio = 1 + pesquisa.marcos  # o marco 1 sobe para o 2, o 2 para o 3 (doc §76)
				ciclo_estagio = ciclo
				estagio_subiu.emit(estagio)
			transmitiu.emit(foi)
	if missao or sonda:
		return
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
	if ciclo == 0:
		# a primeira horda vem pelo lado da porta do módulo, o sul (doc §98, a F3): o robô sai por ela e vê as
		# primeiras espécies chegarem. O sorteio acima roda igual, para as hordas seguintes não mudarem.
		lado = PORTA
	# com ninhos, a horda sai do ninho vivo mais perto desse lado (sem nenhum vivo, um cresce de novo já)
	ninho = -1
	if ninhos:
		ninhos.garantir_um()
		ninho = ninho_no_angulo(lado)
		if ninho >= 0:
			lado = angulo_ninho(ninho)
			ninhos.acordar(ninho, 0.6)
	caca = _escolher_caca()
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
	# os caçadores (doc §73): uma parte de cada espécie vai atrás do alvo de mais barulho fora da base
	caca = _escolher_caca()
	_cacas.clear()
	var parte_caca: Array[int] = []
	if not caca.is_empty():
		var f := Num.caca_parte(float(caca["ruido"]))
		var soma := 0
		for esp in m.size():
			parte_caca.append(floori(m[esp] * f))
			soma += parte_caca[esp]
		# o que o arredondamento comeu vai para as espécies com mais bichos sobrando
		var falta := roundi(horda_total * f) - soma
		while falta > 0:
			var mais := -1
			for esp in m.size():
				if m[esp] - parte_caca[esp] > 0 and (mais < 0 or m[esp] - parte_caca[esp] > m[mais] - parte_caca[mais]):
					mais = esp
			if mais < 0:
				break
			parte_caca[mais] += 1
			soma += 1
			falta -= 1
		if soma >= Num.CACA_MIN:
			for esp in m.size():
				m[esp] -= parte_caca[esp]
		else:
			parte_caca.clear()
			caca = {}
	# A horda em ondas (§28): a primeira do lado sorteado; as outras, uns segundos depois, de um flanco. Com ninhos,
	# cada onda sai do ninho vivo mais perto do lado dela (o da sirene, se caiu no aviso, passa a outro).
	_ondas.clear()
	_soltas.clear()
	if ninhos:
		ninhos.garantir_um()
		if ninho < 0 or ninhos.morto(ninho):
			ninho = ninho_no_angulo(lado)
			if ninho >= 0:
				lado = angulo_ninho(ninho)
	var n := Num.ondas(ciclo)
	var antes := ninho
	for k in n:
		var a := lado
		var kn := ninho
		if k > 0:
			a += (1.0 if k % 2 == 1 else -1.0) * _sorteio.randf_range(1.0, 1.9)
			kn = ninho_no_angulo(a, antes)
			if kn >= 0:
				a = angulo_ninho(kn)
				antes = kn
		var parte: Array[int] = []
		for esp in m.size():
			parte.append(floori(m[esp] / float(n)) + (m[esp] % n if k == 0 else 0))
		_ondas.append([k * Num.ONDA_INTERVALO, a, parte, kn])
	if not parte_caca.is_empty():
		var cc: Vector3 = caca["centro"]
		_ondas.append([Num.CACA_ATRASO, atan2(cc.z - centro.z, cc.x - centro.x), parte_caca, ninho_perto(cc), caca])
	if sim:
		sim.apagar_campos()
		sim.definir_espera(Num.ESPERA_DIST, Num.ESPERA_MAX)
		sim.definir_elites(Num.elites(ciclo, estagio, ciclo_estagio, pressao))  # do estágio 4 (doc §78)
		sim.guardas_investem()  # os guardas dos ninhos mexidos vão junto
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
		var parte: Array = o[2]
		var kn: int = o[3]
		if o.size() > 4:
			_soltar_caca(o[4], parte, kn)
			continue
		if ninhos and (kn < 0 or ninhos.morto(kn)):
			kn = ninho_no_angulo(a)  # o ninho desta onda caiu antes dela sair
		var id := -1
		if ninhos and kn >= 0:
			a = angulo_ninho(kn)
			id = _soltar_do_ninho(kn, parte)
		else:
			var dir := Vector3(cos(a), 0.0, sin(a))
			var onde := centro + dir * Num.SAIDA_RAIO
			id = sim.nova_onda(onde)
			var lateral := Vector3(-dir.z, 0.0, dir.x)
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
			if s.size() > 3:
				caca_mudou.emit(e, String(s[3]))
			else:
				onda_mudou.emit(int(s[0]), e, nome_lado(float(s[1])))
	_cuidar_cacas()


## O alvo dos caçadores desta horda (doc §73): o grupo de mais barulho fora da base, ou {} (sem nenhum).
func _escolher_caca() -> Dictionary:
	if base == null:
		return {}
	var gs := base.alvos_de_caca()
	return gs[0] if not gs.is_empty() else {}


## O nome do alvo com o lado dele: "o posto do nordeste".
func nome_caca(c: Dictionary) -> String:
	if c.is_empty():
		return ""
	var cc: Vector3 = c["centro"]
	return "%s do %s" % [c["nome"], nome_lado(atan2(cc.z - centro.z, cc.x - centro.x))]


## "de" junto do nome do alvo: "do posto do nordeste", "da forja do sul".
static func com_de(alvo: String) -> String:
	if alvo.begins_with("o "):
		return "do " + alvo.substr(2)
	if alvo.begins_with("a "):
		return "da " + alvo.substr(2)
	return "de " + alvo


## Os caçadores saem do ninho vivo mais perto do alvo, com o campo de caça deles (o C++ leva até os alvos). Se o
## alvo já caiu, vão para a base como uma onda comum.
func _soltar_caca(c: Dictionary, parte: Array, kn: int) -> void:
	var de_pe: Array[Predio] = []
	var pts := PackedVector3Array()
	for p in c["predios"]:  # sem tipo: um prédio que já saiu da cena não pode ir numa variável tipada
		if is_instance_valid(p) and not (p as Predio).caido:
			de_pe.append(p)
			pts.append((p as Predio).centro())
	var campo: int = sim.novo_campo(pts, c["centro"], float(c["raio"])) if not de_pe.is_empty() else 0
	var cc: Vector3 = c["centro"]
	var id := -1
	if ninhos:
		if kn < 0 or ninhos.morto(kn):
			kn = ninho_perto(cc)
		if kn >= 0:
			id = _soltar_do_ninho(kn, parte, campo)
	if id < 0:
		# sem ninhos (as cenas de teste): uma frente a 70 m do alvo, de lado para o módulo
		var u := Vector3(cc.x - centro.x, 0.0, cc.z - centro.z).normalized()
		var onde := cc + Vector3(-u.z, 0.0, u.x) * 70.0
		id = sim.nova_onda(onde, campo)
		for esp in parte.size():
			if int(parte[esp]) > 0:
				sim.soltar_frente(int(parte[esp]), onde, u, 20.0, 10.0, esp)
	var nome := nome_caca(c)
	_soltas.append([id, atan2(cc.z - centro.z, cc.x - centro.x), 0, nome])
	if campo > 0:
		_cacas.append({"campo": campo, "predios": de_pe, "alvo": nome, "onda": id})
	caca_mudou.emit(0, nome)


## Um alvo dos caçadores caiu: o campo deles fica com os que sobraram. Sem nenhum, o C++ manda a onda para a base.
func _cuidar_cacas() -> void:
	for h: Dictionary in _cacas:
		if int(h["campo"]) <= 0:
			continue
		var antes: Array = h["predios"]
		var de_pe: Array[Predio] = []
		var pts := PackedVector3Array()
		for p in antes:
			if is_instance_valid(p) and not (p as Predio).caido:
				de_pe.append(p)
				pts.append((p as Predio).centro())
		if de_pe.size() == antes.size():
			continue
		h["predios"] = de_pe
		sim.definir_campo(int(h["campo"]), pts)
		if de_pe.is_empty():
			h["campo"] = 0
			caca_mudou.emit(3, String(h["alvo"]))


## Os prédios que os caçadores desta horda ainda caçam (para a bússola).
func cacados() -> Array[Predio]:
	var r: Array[Predio] = []
	for h: Dictionary in _cacas:
		if int(h["campo"]) > 0:
			for p in h["predios"]:
				if is_instance_valid(p):
					r.append(p)
	return r


## O ninho vivo mais perto do ponto `p` (em linha reta), ou -1.
func ninho_perto(p: Vector3) -> int:
	if ninhos == null:
		return -1
	var melhor := -1
	var dmin := INF
	for k in ninhos.vivos():
		var q := ninhos.pos(k)
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < dmin:
			dmin = d
			melhor = k
	return melhor


## Uma onda saindo das bocas do ninho `k`, aos poucos: a onda toda leva uns `SAIDA_TEMPO` segundos para sair, com
## as bocas repartindo os insetos (doc §37).
func _soltar_do_ninho(k: int, parte: Array, campo := 0) -> int:
	var id: int = sim.nova_onda(ninhos.pos(k), campo)
	var bs := ninhos.bocas(k)
	var total := 0
	for q in parte:
		total += int(q)
	var ritmo := maxf(Num.SAIDA_RITMO_MIN, total / Num.SAIDA_TEMPO)
	for esp in parte.size():
		var quantos := int(parte[esp])
		if quantos <= 0:
			continue
		for b in bs.size():
			var aqui := quantos / bs.size() + (1 if b < quantos % bs.size() else 0)
			if aqui > 0:
				sim.soltar_ninho(aqui, bs[b], ninhos.raio_boca(k), esp, ritmo * aqui / float(total))
	ninhos.acordar(k, 1.0, Num.SAIDA_TEMPO + 6.0)
	return id


func _fim_da_horda() -> void:
	_cacas.clear()
	if sim:
		sim.apagar_campos()
		sim.definir_elites(0.0)
	ganhar_dados(Num.DADOS_HORDA + Num.DADOS_HORDA_CICLO * ciclo, "a horda %d vencida" % (ciclo + 1))
	ciclo += 1
	comecar_calma()


## A mistura da horda deste ciclo, com o estágio e a pressão.
func mistura() -> Array[int]:
	return Num.mistura(ciclo, estagio, ciclo_estagio, pressao)


## O que a volta depois da derrota precisa (o começo da última calma).
func retrato() -> Dictionary:
	return {"ciclo": ciclo, "metal": metal, "semente": _sorteio.state, "biomassa": biomassa, "dados": dados,
		"estagio": estagio, "ciclo_estagio": ciclo_estagio, "pesquisa": pesquisa.retrato(), "calma_resta": tempo}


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
	# o save do meio da calma (doc §89) volta com o que faltava dela, nunca com menos que CALMA_VOLTA
	if r.has("calma_resta"):
		tempo = clampf(float(r["calma_resta"]), minf(Num.CALMA_VOLTA, calma_total()), calma_total())
	ultima_calma = tempo + Num.RESCALDO  # a volta da derrota não mostra o rescaldo da horda perdida
