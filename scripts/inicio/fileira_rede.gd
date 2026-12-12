class_name FileiraRede
extends Control
## A rede na pausa (o depois do fim, relatório §282): uma fileira com as sondas antigas, uma por ícone. As trazidas
## acesas em ciano; as ainda ligadas neste planeta em vermelho; as outras apagadas. Sem texto além do título.

const CELULA := 34.0
const ICONE := 24.0

var trazidas: Array = []
var aqui: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(CELULA * Historia.REDE.size(), ICONE + 6.0)


func mostrar(trazidas_: Array, aqui_: Array) -> void:
	trazidas = trazidas_
	aqui = aqui_
	queue_redraw()


func _draw() -> void:
	for k in Historia.REDE.size():
		var n := int(Historia.REDE[k]["n"])
		var cor := Color(Estilo.APAGADO, 0.35)
		if trazidas.any(func(x: Variant) -> bool: return int(x) == n):
			cor = HudJogo.CIANO
		elif aqui.has(n):
			cor = HudJogo.VERMELHO
		Icones.desenhar(self, "sonda", Vector2(CELULA * (k + 0.5), ICONE * 0.5 + 2.0), ICONE, cor, 1.6, false)
