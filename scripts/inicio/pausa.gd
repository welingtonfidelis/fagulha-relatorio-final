class_name Pausa
extends CanvasLayer
## A pausa (doc §30.1): Options no controle, Esc no teclado. Voltar ao jogo, os ajustes (doc §91), voltar à órbita (o
## menu) ou sair. Sair na calma grava o save (relatório §166); fora dela, volta ao último, e a pausa diz de quando ele
## é. Com o planeta estudado e a sonda ficando nele (relatório §164), aparece também "Partir para o próximo planeta".
## Os botões da sonda (doc §94, a D2) ficam numa tela própria, aberta pelo botão Controles (relatório §211; antes
## ocupavam a direita da pausa). Com a pausa aberta, o HUD some: atrás fica só o mundo escurecido. Embaixo do nome
## do planeta, a ficha da colônia (relatório §215): as seis perguntas em ícones, as respondidas acesas. O botão "Arquivo
## da Terra" abre a mesma tela do arquivo da órbita (relatório §217). Em duas colunas (relatório §284): os botões do
## alto à esquerda, e o planeta (o nome, a ficha, a rede e o save) num cartão à direita; a sonda fica no meio, à vista.

## Os botões da sonda, no mapa da pausa (GDD §14).
const BOTOES := [
	"{mover} andar e virar", "{olhar} câmera e mira", "{atirar} metralhadoras", "{mirar} canhão", "{granada} foguetes",
	"{roda} morteiro (segure: onde cai)", "{espada} descarga", "{soltar} lança-chamas", "{correr} corrida",
	"{zoom} zoom: ver longe",
	"{agir} solta e chama o drone escaneador", "{sonda_pulso} pulso", "{sonda_apoio} drones de apoio",
	"{sonda_aranha} aranha", "{sonda_mina} minas", "{drone} conserto e melhorias", "{menu} pausa",
]
const CONTROLES_LARGURA := 760.0  # a largura das linhas na tela dos controles
const CONTROLES_TAM := 18

var jogo: Jogo
var _painel: Control
var _info: Label
var _save: Label  # de quando é o save e o que sair agora faz (relatório §166)
var _botoes: Array[Button] = []
var _partir: Button  # só com o planeta estudado
var _b_ajustes: Button
var _b_controles: Button
var ajustes: MenuAjustes  # a tela dos ajustes, aberta por cima
var arquivo: TelaArquivo  # a tela do arquivo da Terra, aberta por cima
var _b_arquivo: Button
var mapa: TelaMapa  # o mapa do planeta, aberto por cima (relatório §326)
var _b_mapa: Button
var _caixa: VBoxContainer  # a pausa: o título e os botões, à esquerda
var _cartao: PanelContainer  # o planeta, à direita
var _nome: Label
var _controles: VBoxContainer  # a tela dos controles (relatório §211), no lugar da caixa
var _linhas: VBoxContainer  # as linhas dos botões da sonda, refeitas a cada abertura
var _b_voltar: Button  # o "Voltar" da tela dos controles
var _ficha_titulo: Label
var _ficha: FichaColonia
var _rede_titulo: Label  # a rede, no depois do fim (relatório §282)
var _rede: FileiraRede


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_painel = Control.new()
	_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.theme = Estilo.tema()
	add_child(_painel)
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.015, 0.03, 0.62)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.add_child(fundo)
	# à esquerda, do alto: o título e os botões
	var caixa := VBoxContainer.new()
	_caixa = caixa
	caixa.position = Vector2(110, 96)
	caixa.add_theme_constant_override("separation", 6)
	_painel.add_child(caixa)
	caixa.add_child(Estilo.rotulo("PAUSA", 44, Estilo.LARANJA))
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(0, 14)
	caixa.add_child(vao)
	# à direita: o cartão do planeta (o mesmo jeito do card do arquivo da Terra)
	_cartao = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.055, 0.063, 0.07, 0.86)
	estilo.border_width_left = 3
	estilo.border_color = Estilo.LARANJA
	estilo.content_margin_left = 28.0
	estilo.content_margin_right = 28.0
	estilo.content_margin_top = 20.0
	estilo.content_margin_bottom = 22.0
	_cartao.add_theme_stylebox_override("panel", estilo)
	_cartao.anchor_left = 1.0
	_cartao.anchor_right = 1.0
	_cartao.offset_left = -110.0 - 560.0
	_cartao.offset_right = -110.0
	_cartao.offset_top = 110.0
	_painel.add_child(_cartao)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 6)
	_cartao.add_child(dentro)
	_nome = Estilo.rotulo("", 30, Estilo.TEXTO)
	dentro.add_child(_nome)
	_info = Estilo.rotulo("", 18, Estilo.APAGADO)
	dentro.add_child(_info)
	var vao_f := Control.new()
	vao_f.custom_minimum_size = Vector2(0, 6)
	dentro.add_child(vao_f)
	_ficha_titulo = Estilo.rotulo("", 16, Estilo.APAGADO)
	dentro.add_child(_ficha_titulo)
	_ficha = FichaColonia.new()
	dentro.add_child(_ficha)
	_rede_titulo = Estilo.rotulo("", 16, Estilo.APAGADO)
	dentro.add_child(_rede_titulo)
	_rede = FileiraRede.new()
	dentro.add_child(_rede)
	var vao_s := Control.new()
	vao_s.custom_minimum_size = Vector2(0, 4)
	dentro.add_child(vao_s)
	_save = Estilo.rotulo("", 15, Estilo.APAGADO)
	_save.custom_minimum_size = Vector2(500, 0)
	_save.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dentro.add_child(_save)
	for par in [["Voltar ao jogo", fechar], ["Partir para o próximo planeta", _partir_agora], ["Mapa", _mapa], ["Ajustes", _ajustes],
			["Controles", _abrir_controles], ["Arquivo da Terra", _arquivo], ["Voltar à órbita", _orbita], ["Sair do jogo", _sair]]:
		var b := Estilo.botao(par[0])
		b.pressed.connect(func() -> void: Som.ui("ui_clique", -8.0))  # doc §117
		b.pressed.connect(par[1])
		caixa.add_child(b)
		_botoes.append(b)
	_partir = _botoes[1]
	_b_mapa = _botoes[2]
	_b_ajustes = _botoes[3]
	_b_controles = _botoes[4]
	_b_arquivo = _botoes[5]
	# a tela dos controles: no meio, com o título, as linhas, a nota do aparelho e o Voltar
	_controles = VBoxContainer.new()
	_controles.anchor_left = 0.5
	_controles.anchor_right = 0.5
	_controles.anchor_top = 0.5
	_controles.anchor_bottom = 0.5
	_controles.offset_left = -CONTROLES_LARGURA * 0.5
	_controles.offset_right = CONTROLES_LARGURA * 0.5
	_controles.offset_top = -230.0
	_controles.add_theme_constant_override("separation", 6)
	_controles.visible = false
	_painel.add_child(_controles)
	_controles.add_child(Estilo.rotulo("CONTROLES · a sonda", 36, Estilo.LARANJA))
	var vao2 := Control.new()
	vao2.custom_minimum_size = Vector2(0, 10)
	_controles.add_child(vao2)
	_linhas = VBoxContainer.new()
	_linhas.add_theme_constant_override("separation", 4)
	_controles.add_child(_linhas)
	var nota := Estilo.rotulo("as imagens seguem o último aparelho usado: controle ou teclado e mouse", 16, Estilo.APAGADO)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controles.add_child(nota)
	var vao3 := Control.new()
	vao3.custom_minimum_size = Vector2(0, 18)
	_controles.add_child(vao3)
	_b_voltar = Estilo.botao("Voltar")
	_b_voltar.pressed.connect(func() -> void: Som.ui("ui_clique", -8.0))
	_b_voltar.pressed.connect(_fechar_controles)
	_controles.add_child(_b_voltar)


func abrir() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var m := TerrenoTeste.mundo()
	_nome.text = m.nome
	_info.text = m.nome_bioma()
	_partir.visible = jogo.partida.estudado and jogo.partida.fase != Partida.Fase.FIM
	if _partir.visible:
		_info.text += " · estudado"
	_save.text = _texto_save()
	_mostrar_ficha(m)
	_mostrar_rede()
	_caixa.visible = true
	_cartao.visible = true
	_controles.visible = false
	_hud(false)
	Estilo.encadear(_botoes)  # (só os botões à mostra entram na corrente)


## A rede (relatório §282): só no depois do fim, com as sondas trazidas e as ainda ligadas neste planeta.
func _mostrar_rede() -> void:
	var h: Historia = jogo.historia if jogo else null
	var ve := h != null and Historia.pos_jogo()
	_rede_titulo.visible = ve
	_rede.visible = ve
	if not ve:
		return
	var aqui: Array = []
	for l in h.vivas:
		if not bool(l.get("lido", false)):
			aqui.append(int(l["sonda"]))
	_rede_titulo.text = "a rede · %d de %d" % [Historia.rede().size(), Historia.REDE.size()]
	_rede.mostrar(Historia.rede(), aqui)


## A ficha da colônia (relatório §215): só na sonda, com as perguntas do planeta.
func _mostrar_ficha(m: Mundo) -> void:
	var so := jogo.sonda_no if jogo else null
	var todas: Array[String] = so.perguntas() if so else []
	_ficha_titulo.visible = not todas.is_empty()
	_ficha.visible = not todas.is_empty()
	if todas.is_empty():
		return
	var lidas := so.ficha()
	_ficha_titulo.text = "ficha da colônia · %d de %d" % [lidas.size(), todas.size()]
	_ficha.mostrar(todas, lidas, String(Mundo.DIFICIL.get(m.bioma_lugares(), "")))


## O HUD do jogo (a `HudJogo` e a mira, na camada `Jogo.tela`) some com a pausa aberta e volta com ela fechada.
func _hud(mostrar: bool) -> void:
	if jogo and jogo.tela:
		jogo.tela.visible = mostrar


## O que a pausa diz do save: de quando ele é e o que sair agora faz.
func _texto_save() -> String:
	if not Salvo.ligado:
		return "Esta partida não grava (aberta direto, sem passar pela órbita)."
	var ha := Pausa.ha(Salvo.idade())
	if jogo.partida.fase == Partida.Fase.FIM:
		return "Salvo %s, com a sonda ficando no planeta estudado." % ha if jogo.partida.venceu else "A partida acabou: o save foi apagado."
	if jogo.sonda_no and jogo.sonda_no.calma():
		return "Salvo %s. Sair agora grava de novo." % ha if ha != "" else "Sair agora grava a partida."
	if ha == "":
		return "Ainda sem save: ele grava na calma. Sair agora perde a partida."
	return "Salvo %s, na calma. Sair agora volta a ele: o que veio depois se perde." % ha


## "agora há pouco", "há 4 min", "há 1 h 05 min" (ou "" sem save).
static func ha(segundos: float) -> String:
	if segundos < 0.0:
		return ""
	if segundos < 60.0:
		return "agora há pouco"
	var m := int(segundos / 60.0)
	if m < 60:
		return "há %d min" % m
	return "há %d h %02d min" % [floori(m / 60.0), m % 60]


## A tela dos controles (relatório §211): a caixa da pausa sai e as linhas são refeitas no aparelho em uso.
func _abrir_controles() -> void:
	for f in _linhas.get_children():
		_linhas.remove_child(f)
		f.queue_free()
	for linha: String in botoes_agora():
		var tb := TextoBotoes.new()
		tb.tamanho = CONTROLES_TAM
		tb.cor = Estilo.TEXTO
		tb.texto = linha
		_linhas.add_child(tb)
	_caixa.visible = false
	_cartao.visible = false
	_controles.visible = true
	Estilo.encadear([_b_voltar])


## De volta à pausa, no botão Controles.
func _fechar_controles() -> void:
	_controles.visible = false
	_caixa.visible = true
	_cartao.visible = true
	Estilo.encadear(_botoes)
	_b_controles.grab_focus.call_deferred()


## Os botões da sonda (doc §94), em linhas que cabem na tela dos controles.
func botoes_agora() -> Array[String]:
	var itens: Array = BOTOES.duplicate()
	if Pilotagem.andar_livre:  # (o jeito livre de andar, relatório §321)
		itens[0] = "{mover} andar para onde aponta"
	var fonte := ThemeDB.fallback_font
	var linhas: Array[String] = []
	var atual := ""
	for item: String in itens:
		var junto := item if atual == "" else atual + "     " + item
		# a largura maior dos dois aparelhos: trocar de aparelho não muda as linhas
		if atual != "" and maxf(Botoes.largura(junto, fonte, CONTROLES_TAM, 1), Botoes.largura(junto, fonte, CONTROLES_TAM, 0)) > CONTROLES_LARGURA:
			linhas.append(atual)
			atual = item
		else:
			atual = junto
	if atual != "":
		linhas.append(atual)
	return linhas


## Os ajustes (doc §91) por cima da pausa; fechando, volta a ela, no botão Ajustes.
func _ajustes() -> void:
	_painel.visible = false
	ajustes = MenuAjustes.abrir(self)
	ajustes.fechou.connect(func() -> void:
		ajustes = null
		_painel.visible = true
		Estilo.encadear(_botoes)
		_b_ajustes.grab_focus.call_deferred())


## O mapa do planeta (relatório §326) por cima da pausa; fechando, volta ao botão dele.
func _mapa() -> void:
	if jogo.sonda_no == null or jogo.sonda_no.exploracao == null:
		return
	_painel.visible = false
	mapa = TelaMapa.abrir(self, jogo.sonda_no)
	mapa.fechou.connect(func() -> void:
		mapa = null
		_painel.visible = true
		Estilo.encadear(_botoes)
		_b_mapa.grab_focus.call_deferred())


## O arquivo da Terra (relatório §217) por cima da pausa, com o da partida na memória; fechando, volta ao botão dele.
func _arquivo() -> void:
	_painel.visible = false
	arquivo = TelaArquivo.abrir(self, false)
	arquivo.fechou.connect(func() -> void:
		arquivo = null
		_painel.visible = true
		Estilo.encadear(_botoes)
		_b_arquivo.grab_focus.call_deferred())


func fechar() -> void:
	if not visible or ajustes or arquivo or mapa:
		return
	visible = false
	get_tree().paused = false
	_hud(true)
	if jogo.partida.fase != Partida.Fase.FIM:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## O planeta estudado (relatório §164): a sonda o deixa; a tela do fim volta, e dela sai o próximo planeta.
func _partir_agora() -> void:
	visible = false
	get_tree().paused = false
	_hud(true)
	jogo.partir()


func _orbita() -> void:
	get_tree().paused = false
	jogo.gravar_agora()
	jogo.voltar_a_orbita()


func _sair() -> void:
	get_tree().paused = false
	jogo.gravar_agora()
	jogo.fechar(0)


func _input(ev: InputEvent) -> void:
	if visible:
		Botoes.observar(ev)  # com o jogo pausado, a cena não vê os toques: a coluna dos botões segue o aparelho (doc §99)


func _unhandled_input(ev: InputEvent) -> void:
	if not visible or ajustes or arquivo or mapa:
		return
	if ev.is_action_pressed("menu") or ev.is_action_pressed("ui_cancel"):
		if _controles.visible:
			_fechar_controles()  # (dos controles, volta à pausa)
		else:
			fechar()
		get_viewport().set_input_as_handled()
