class_name Partida
extends Node
## A partida da sonda (relatório §149): a fase (a `ModoSonda` põe a horda enquanto a luta de um estudo dura e a
## calma depois; o fim quando o drone escaneador ou o módulo caem, `perder`), o metal e a biomassa que os coletores
## trazem para a base e os lugares já estudados (`pesquisa`). O ciclo de calma, aviso e horda do jogo antigo saiu na
## limpeza do relatório §162.

enum Fase { CALMA, HORDA, FIM }

signal acabou(motivo: String)

var fase := Fase.CALMA
var metal := Num.METAL_INICIAL
var biomassa := 0
var pesquisa := Pesquisa.new()
var motivo := ""
var sim: Object  # o Enxame
var centro := Vector3.ZERO  # o módulo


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
	acabou.emit(por)


## O lado de um ângulo visto do módulo, em palavras, para a tela: "norte", "nordeste"...
func nome_lado(a: float) -> String:
	# 0 rad é +X (leste); -Z é o norte.
	var graus := fposmod(rad_to_deg(a) + 90.0, 360.0)  # 0 = norte, 90 = leste
	var nomes := ["norte", "nordeste", "leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste"]
	return nomes[roundi(graus / 45.0) % 8]


## "de" junto do nome: "do posto", "da forja".
static func com_de(alvo: String) -> String:
	if alvo.begins_with("o "):
		return "do " + alvo.substr(2)
	if alvo.begins_with("a "):
		return "da " + alvo.substr(2)
	return "de " + alvo
