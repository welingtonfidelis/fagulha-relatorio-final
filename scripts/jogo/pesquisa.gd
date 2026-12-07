class_name Pesquisa
extends RefCounted
## Os dados viram relatórios na antena (doc §11). Cada relatório enviado dá um crédito, e os créditos abrem os
## projetos da lista (`Num.PROJETOS`): um prédio, uma linha do cilindro ou uma arma da Forja. Desde a §126 (a K3), em
## faixas de 1, 2 e 3 créditos, e com pares de escolha: abrir um tranca o outro na partida (`Num.PARES`). Os marcos
## (`Num.MARCOS`), que pedem dados, espécies lidas e relatórios enviados, contam a história e sobem o planeta um
## estágio cada: o 1 para o 2, o 2 para o 3 (doc §76). O jogador escolhe quando mandar o marco: é o controle de
## ritmo dele.

var enviados := 0  # relatórios
var creditos := 0
var abertos: Array[String] = []  # projetos
var especies: Array[int] = []  # as espécies que o escâner já leu
var lugares: Array[int] = []  # os lugares já escaneados
var marcos := 0  # os marcos enviados
var marco_feito: bool:  # o marco 1 já foi (a Etapa 2)
	get:
		return marcos >= 1
var transmitindo := ""  # "", "relatorio" ou "marco"
var transmissao := 0.0  # 0 a 1


func aberto(projeto: String) -> bool:
	return projeto == "" or Jogo.tudo_liberado or abertos.has(projeto)  # (o modo de teste abre todos)


func custo_relatorio() -> int:
	return Num.custo_relatorio(enviados)


## "" se dá para começar um relatório agora; senão, o que falta.
func falta_relatorio(dados: int, tem_antena: bool) -> String:
	if not tem_antena:
		return "construa uma antena (com energia)"
	if transmitindo != "":
		return "a antena já está transmitindo"
	if dados < custo_relatorio():
		return "faltam dados (%d de %d)" % [dados, custo_relatorio()]
	return ""


## O próximo marco (o dicionário de `Num.MARCOS`), ou {} se já foram todos.
func proximo_marco() -> Dictionary:
	return Num.MARCOS[marcos] if marcos < Num.MARCOS.size() else {}


## "" se o marco pode ir agora; senão, o que falta.
func falta_marco(dados: int, tem_antena: bool) -> String:
	var m := proximo_marco()
	if m.is_empty():
		return "o marco %d já foi" % marcos
	if not tem_antena:
		return "construa uma antena (com energia)"
	if transmitindo != "":
		return "a antena já está transmitindo"
	var faltas: Array[String] = []
	if especies.size() < int(m["especies"]):
		faltas.append("espécies lidas %d de %d" % [especies.size(), int(m["especies"])])
	if enviados < int(m["relatorios"]):
		faltas.append("relatórios %d de %d" % [enviados, int(m["relatorios"])])
	if dados < int(m["dados"]):
		faltas.append("dados %d de %d" % [dados, int(m["dados"])])
	return ", ".join(faltas)


## Começa a transmitir. Quem chama já pagou os dados.
func comecar(qual: String) -> void:
	transmitindo = qual
	transmissao = 0.0


## Anda a transmissão com a antena a `fator` (0 parada, 1 cheia). Devolve o que acabou de ir ("" se nada).
func avancar(delta: float, fator: float) -> String:
	if transmitindo == "":
		return ""
	var total := float(proximo_marco().get("tempo", 40.0)) if transmitindo == "marco" else Num.RELATORIO_TEMPO
	transmissao = minf(1.0, transmissao + delta * fator / total)
	if transmissao < 1.0:
		return ""
	var foi := transmitindo
	transmitindo = ""
	transmissao = 0.0
	if foi == "relatorio":
		enviados += 1
		creditos += 1
	else:
		# o marco: a colônia responde com os projetos dele, sem crédito (o 2 abre a antiaérea e o sensor)
		for pr: String in proximo_marco().get("abre", []):
			if not abertos.has(pr):
				abertos.append(pr)
		marcos += 1
	return foi


## Abre um projeto com os créditos dele. Devolve se abriu.
func abrir(projeto: String) -> bool:
	return falta_abrir(projeto) == ""


## "" se abriu o projeto (pagando os créditos dele); senão, o que impede.
func falta_abrir(projeto: String) -> String:
	if not Num.PROJETOS.has(projeto) or aberto(projeto):
		return "já está aberto"
	var por := trancado_por(projeto)
	if por != "":
		return "só um dos dois por partida: ficou %s" % Num.PROJETOS[por]["titulo"]
	var c := Num.creditos_de(projeto)
	if creditos < c:
		return "faltam créditos (%d de %d): mande um relatório" % [creditos, c]
	creditos -= c
	abertos.append(projeto)
	return ""


## O projeto do par que já foi aberto e tranca este (doc §126), ou "".
func trancado_por(projeto: String) -> String:
	var outro := Num.par_de(projeto)
	return outro if outro != "" and abertos.has(outro) else ""


func retrato() -> Dictionary:
	return {"enviados": enviados, "creditos": creditos, "abertos": abertos.duplicate(), "especies": especies.duplicate(),
		"lugares": lugares.duplicate(), "marco": marcos}


## A volta da derrota: o que estava no começo da calma. A transmissão em curso se perde (os dados voltam com a
## partida).
func restaurar(r: Dictionary) -> void:
	enviados = int(r["enviados"])
	creditos = int(r["creditos"])
	abertos.assign(r["abertos"])
	especies.assign(r["especies"])
	lugares.assign(r["lugares"])
	marcos = int(r["marco"])  # o save de antes guardava "já foi" (true vira 1)
	transmitindo = ""
	transmissao = 0.0
