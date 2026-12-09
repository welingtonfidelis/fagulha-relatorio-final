class_name FichaColonia
extends Control
## A ficha da colônia na pausa (docs/VISUAL-LUGARES.md §10, L7; relatório §215): as seis perguntas do planeta em
## ícones, com o nome embaixo. As respondidas acesas em ciano; as outras apagadas. A difícil do bioma (a que move a
## história dele) tem o nome em laranja enquanto não é respondida.

const CELULA := 80.0  # px de largura de cada pergunta
const ICONE := 30.0
const ALTO := 66.0

var todas: Array[String] = []
var respondidas: Array[String] = []
var dificil := ""
var _fonte: Font


func _ready() -> void:
	_fonte = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## As perguntas do planeta (`ModoSonda.perguntas`), as já respondidas (`ModoSonda.ficha`) e a difícil do bioma.
func mostrar(todas_: Array[String], respondidas_: Array[String], dificil_: String) -> void:
	todas = todas_
	respondidas = respondidas_
	dificil = dificil_
	custom_minimum_size = Vector2(CELULA * todas.size(), ALTO)
	queue_redraw()


func _draw() -> void:
	for k in todas.size():
		var t := todas[k]
		var lida := respondidas.has(t)
		var cx := CELULA * (k + 0.5)
		var cor := HudJogo.CIANO if lida else Color(Estilo.APAGADO, 0.45)
		Icones.desenhar(self, t, Vector2(cx, ICONE * 0.5 + 2.0), ICONE, cor, 1.7 if lida else 1.4)
		var nome := String(Planeta.PERGUNTA.get(t, t))
		var cor_nome := cor
		if not lida and t == dificil:
			cor_nome = Color(HudJogo.LAR, 0.85)
		var w := _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(_fonte, Vector2(cx - w * 0.5, ALTO - 6.0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cor_nome)
