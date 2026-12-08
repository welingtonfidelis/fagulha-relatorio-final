class_name Partida
extends Node
## A partida da sonda (relatório §149): a fase (a `ModoSonda` põe a horda enquanto a luta de um estudo dura e a
## calma depois; o fim quando o drone escaneador ou o módulo caem, `perder`, ou com o último estudo, `vencer`), o metal e a biomassa que os coletores
## e os ninhos rendem (a sonda não gasta) e os lugares já estudados (`pesquisa`). O ciclo de calma, aviso e horda do jogo antigo saiu na
## limpeza do relatório §162.

enum Fase { CALMA, HORDA, FIM }

signal acabou(motivo: String)

var fase := Fase.CALMA
var metal := Num.METAL_INICIAL
var biomassa := 0
var pesquisa := Pesquisa.new()
var motivo := ""
var venceu := false  # o fim foi o planeta estudado (P4), não o sinal perdido
var estudado := false  # o planeta foi estudado e a sonda ficou nele (relatório §164): a partida segue
var sim: Object  # o Enxame


func perder(por: String) -> void:
	if fase == Fase.FIM:
		return
	fase = Fase.FIM
	motivo = por
	acabou.emit(por)


## O último estudo transmitido (P4): o planeta está estudado.
func vencer(por: String) -> void:
	if fase == Fase.FIM:
		return
	venceu = true
	perder(por)


## Da tela da vitória (relatório §164): a sonda fica no planeta estudado e a partida volta a correr. No arquivo da
## Terra o planeta segue vencido; se o drone cair depois, a tela é a do sinal perdido.
func ficar() -> void:
	if fase != Fase.FIM or not venceu:
		return
	estudado = true
	venceu = false
	motivo = ""
	fase = Fase.CALMA


## O lado de um ângulo visto do módulo, em palavras, para a tela: "norte", "nordeste"...
func nome_lado(a: float) -> String:
	# 0 rad é +X (leste); -Z é o norte.
	var graus := fposmod(rad_to_deg(a) + 90.0, 360.0)  # 0 = norte, 90 = leste
	var nomes := ["norte", "nordeste", "leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste"]
	return nomes[roundi(graus / 45.0) % 8]
