class_name TelaArquivo
extends CanvasLayer
## O arquivo da Terra no menu (P4, relatório §163; `ArquivoTerra`), aberto no lugar dele pelo botão "Arquivo da Terra":
## as sondas mandadas e os planetas, as dez espécies (as lidas com a vida e o ponto fraco, as outras como
## "desconhecida"), os lugares estudados por tipo e os projetos da Terra, abertos e fechados. Só se lê: ○ (Esc) ou
## Voltar fecha.

signal fechou

const ESQUERDA := 760.0  # a coluna das espécies
const DIREITA := 560.0  # a dos lugares, dos projetos e dos planetas
const PLANETAS := 3  # os últimos, na lista

var _rodape: Label
var _rodape_trocas := -1


## Abre por cima de `pai` (a órbita), que esconde o seu menu e volta a ele no `fechou`.
static func abrir(pai: Node) -> TelaArquivo:
	var t := TelaArquivo.new()
	t.name = "TelaArquivo"
	pai.add_child(t)
	return t


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	ArquivoTerra.ler()
	var d := ArquivoTerra.dados
	var painel := Control.new()
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.theme = Estilo.tema()
	add_child(painel)
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.015, 0.03, 0.86)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.add_child(fundo)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = 110
	caixa.offset_top = 56
	caixa.offset_right = -110
	caixa.offset_bottom = -80
	caixa.add_theme_constant_override("separation", 4)
	painel.add_child(caixa)
	caixa.add_child(Estilo.rotulo("ARQUIVO DA TERRA", 44, Estilo.LARANJA))
	var sondas := int(d["sondas"])
	var planetas: Array = d["planetas"]
	var caixas := int(d.get("caixas", 0))
	caixa.add_child(Estilo.rotulo("%d sonda%s mandada%s · %d planeta%s · %d estudado%s até o último estudo · %d caixa%s-preta%s lida%s" % [sondas,
		_s(sondas), _s(sondas), planetas.size(), _s(planetas.size()), ArquivoTerra.vencidos(), _s(ArquivoTerra.vencidos()), caixas, _s(caixas),
		_s(caixas), _s(caixas)], 20, Estilo.APAGADO))
	_vao(caixa, 14)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 60)
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	caixa.add_child(colunas)
	colunas.add_child(_especies())
	colunas.add_child(_direita(planetas))
	# embaixo, fora das colunas: o Voltar e o rodapé lado a lado (as dez espécies enchem a coluna da esquerda)
	var baixo := HBoxContainer.new()
	baixo.anchor_top = 1.0
	baixo.anchor_bottom = 1.0
	baixo.offset_left = 110
	baixo.offset_top = -72
	baixo.offset_bottom = -20
	baixo.add_theme_constant_override("separation", 40)
	painel.add_child(baixo)
	var voltar := Estilo.botao("Voltar")
	voltar.pressed.connect(fechar)
	baixo.add_child(voltar)
	_rodape = Estilo.rotulo("", 16, Estilo.APAGADO)
	_rodape.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	baixo.add_child(_rodape)
	Estilo.encadear([voltar])


static func _s(n: int) -> String:
	return "" if n == 1 else "s"


func _vao(pai: Control, alto: float) -> void:
	var v := Control.new()
	v.custom_minimum_size = Vector2(0, alto)
	pai.add_child(v)


func _titulo(pai: Control, texto: String) -> void:
	pai.add_child(Estilo.rotulo(texto, 18, Estilo.LARANJA))


## Uma linha de texto que quebra na largura `w`.
func _quebra(texto: String, tam: int, cor: Color, w: float) -> Label:
	var l := Estilo.rotulo(texto, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(w, 0)
	return l


## As dez espécies: o nome, a vida e onde foi lida, e o ponto fraco; as não lidas, "desconhecida".
func _especies() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(ESQUERDA, 0)
	col.add_theme_constant_override("separation", 2)
	_titulo(col, "ESPÉCIES · %d de %d lidas" % [ArquivoTerra.especies_lidas(), ArquivoTerra.ESPECIES.size()])
	_vao(col, 4)
	var lidas: Dictionary = ArquivoTerra.dados["especies"]
	for e in ArquivoTerra.ESPECIES.size():
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 16)
		col.add_child(linha)
		var nome_esp := String(EnxameNo.NOMES[e])
		if lidas.has(nome_esp):
			var info: Dictionary = lidas[nome_esp]
			var esp: Dictionary = ArquivoTerra.ESPECIES[e]
			linha.add_child(Estilo.rotulo(String(esp["nome"]), 20))
			var onde := Estilo.rotulo("%s · lida em %s, %s" % [ArquivoTerra.vida_texto(e), info.get("planeta", "?"), _data(String(info.get("data", "")))], 16, Estilo.AZUL)
			onde.size_flags_vertical = Control.SIZE_SHRINK_END
			linha.add_child(onde)
			col.add_child(_quebra(String(esp["fraco"]), 16, Estilo.APAGADO, ESQUERDA))
		else:
			linha.add_child(Estilo.rotulo("Desconhecida", 20, Color(Estilo.APAGADO, 0.7)))
			col.add_child(_quebra("leia uma carcaça com o drone escaneador", 16, Color(Estilo.APAGADO, 0.6), ESQUERDA))
		_vao(col, 1)
	return col


## Os lugares estudados por tipo, os projetos da Terra e os últimos planetas.
func _direita(planetas: Array) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(DIREITA, 0)
	col.add_theme_constant_override("separation", 2)
	_titulo(col, "LUGARES ESTUDADOS")
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 40)
	col.add_child(grade)
	for tipo: String in ArquivoTerra.TIPOS:
		var n := ArquivoTerra.lugares_do_tipo(tipo)
		var l := Estilo.rotulo("%s   %d" % [ArquivoTerra.TIPOS[tipo], n], 19, Estilo.TEXTO if n > 0 else Color(Estilo.APAGADO, 0.7))
		l.custom_minimum_size = Vector2(DIREITA * 0.5 - 20.0, 0)
		grade.add_child(l)
	_vao(col, 16)
	var abertos := (ArquivoTerra.dados["projetos"] as Array).size()
	_titulo(col, "PROJETOS DA TERRA · %d de %d" % [abertos, ArquivoTerra.PROJETOS.size()])
	for p: Dictionary in ArquivoTerra.PROJETOS:
		var aberto := ArquivoTerra.projeto_aberto(String(p["id"]))
		col.add_child(Estilo.rotulo(String(p["nome"]), 20, Estilo.TEXTO if aberto else Color(Estilo.APAGADO, 0.7)))
		var sub := "%s · %d de experiência por partida" % [p["texto"], int(p["custo"])] if aberto \
			else "fechado · abre com o primeiro estudo de %s" % Planeta.NOMES[String(p["tipo"])]
		col.add_child(Estilo.rotulo(sub, 16, Color(1.0, 0.8, 0.35) if aberto else Color(Estilo.APAGADO, 0.6)))
	_vao(col, 16)
	_titulo(col, "PLANETAS")
	if planetas.is_empty():
		col.add_child(Estilo.rotulo("nenhuma sonda chegou a um planeta ainda", 17, Estilo.APAGADO))
	for k in mini(PLANETAS, planetas.size()):
		var p: Dictionary = planetas[planetas.size() - 1 - k]
		var fim := "estudado" if bool(p.get("venceu", false)) else ("sinal perdido" if bool(p.get("acabou", false)) else "em curso")
		var est := int(p.get("estudos", 0))
		col.add_child(Estilo.rotulo("%s · %s · %d estudo%s · %d de experiência · %s" % [p.get("nome", "?"), Mundo.NOMES_BIOMA.get(p.get("bioma", ""), p.get("bioma", "")),
			est, _s(est), int(p.get("xp", 0)), fim], 17, Color(1.0, 0.8, 0.35) if fim == "estudado" else Estilo.TEXTO))
	return col


## "2026-12-07" -> "07/12/2026"
static func _data(iso: String) -> String:
	var p := iso.split("-")
	return "%s/%s/%s" % [p[2], p[1], p[0]] if p.size() == 3 else iso


func fechar() -> void:
	fechou.emit()
	queue_free()


func _process(_delta: float) -> void:
	if _rodape_trocas != Botoes.trocas:  # o rodapé só com os botões do aparelho em uso (doc §99)
		_rodape_trocas = Botoes.trocas
		_rodape.text = Botoes.um("○ volta", "Esc volta")


func _input(ev: InputEvent) -> void:
	Botoes.observar(ev)
	if ev.is_echo():
		return
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("menu"):
		fechar()
		get_viewport().set_input_as_handled()
