class_name Pesquisa
extends RefCounted
## Os dados viram relatórios na antena (doc §11). Cada relatório enviado dá um crédito, e cada crédito abre um
## projeto da lista (`Num.PROJETOS`): um prédio, uma linha do cilindro ou uma arma da Forja. O marco 1, que pede
## dados, espécies lidas e relatórios enviados, conta a primeira parte da história e sobe o planeta para o
## estágio 2. O jogador escolhe quando mandar o marco: é o controle de ritmo dele.

var enviados := 0  # relatórios
var creditos := 0
var abertos: Array[String] = []  # projetos
var especies: Array[int] = []  # as espécies que o escâner já leu
var lugares: Array[int] = []  # os lugares já escaneados
var marco_feito := false
var transmitindo := ""  # "", "relatorio" ou "marco"
var transmissao := 0.0  # 0 a 1


func aberto(projeto: String) -> bool:
	return projeto == "" or abertos.has(projeto)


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


## "" se o marco pode ir agora; senão, o que falta.
func falta_marco(dados: int, tem_antena: bool) -> String:
	if marco_feito:
		return "o marco 1 já foi"
	if not tem_antena:
		return "construa uma antena (com energia)"
	if transmitindo != "":
		return "a antena já está transmitindo"
	var faltas: Array[String] = []
	if especies.size() < int(Num.MARCO["especies"]):
		faltas.append("espécies lidas %d de %d" % [especies.size(), int(Num.MARCO["especies"])])
	if enviados < int(Num.MARCO["relatorios"]):
		faltas.append("relatórios %d de %d" % [enviados, int(Num.MARCO["relatorios"])])
	if dados < int(Num.MARCO["dados"]):
		faltas.append("dados %d de %d" % [dados, int(Num.MARCO["dados"])])
	return ", ".join(faltas)


## Começa a transmitir. Quem chama já pagou os dados.
func comecar(qual: String) -> void:
	transmitindo = qual
	transmissao = 0.0


## Anda a transmissão com a antena a `fator` (0 parada, 1 cheia). Devolve o que acabou de ir ("" se nada).
func avancar(delta: float, fator: float) -> String:
	if transmitindo == "":
		return ""
	var total := float(Num.MARCO["tempo"]) if transmitindo == "marco" else Num.RELATORIO_TEMPO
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
		marco_feito = true
	return foi


## Abre um projeto com um crédito. Devolve se abriu.
func abrir(projeto: String) -> bool:
	if creditos <= 0 or aberto(projeto) or not Num.PROJETOS.has(projeto):
		return false
	creditos -= 1
	abertos.append(projeto)
	return true


func retrato() -> Dictionary:
	return {"enviados": enviados, "creditos": creditos, "abertos": abertos.duplicate(), "especies": especies.duplicate(),
		"lugares": lugares.duplicate(), "marco": marco_feito}


## A volta da derrota: o que estava no começo da calma. A transmissão em curso se perde (os dados voltam com a
## partida).
func restaurar(r: Dictionary) -> void:
	enviados = int(r["enviados"])
	creditos = int(r["creditos"])
	abertos.assign(r["abertos"])
	especies.assign(r["especies"])
	lugares.assign(r["lugares"])
	marco_feito = bool(r["marco"])
	transmitindo = ""
	transmissao = 0.0
