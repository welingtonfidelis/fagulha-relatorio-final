class_name MenuAjustes
extends CanvasLayer
## A tela dos ajustes (doc §91), aberta da órbita e da pausa: quatro abas (Áudio, Vídeo, Controle, Leitura), uma
## linha por ajuste (`Preferencias.ITENS`), no jeito dos outros menus (`Estilo`). Cada mudança vale na hora; ao
## fechar, grava.
## No controle: cima e baixo escolhem a linha, esquerda e direita mudam o valor (segurando, as barras correm), L1 e
## R1 trocam a aba, ○ volta. No teclado: as setas, Q e E (ou Tab) e Esc. No mouse: clicar na linha passa à próxima
## escolha, clicar ou arrastar na barra põe o valor ali, clicar na aba vai para ela.

signal fechou

const LARGURA := 900.0
const BARRA := Vector2(240, 10)
const REPETE_ESPERA := 0.4
const REPETE_A_CADA := 0.08

var aba := 0
var _painel: Control
var _abas: Array[Button] = []
var _rolo: ScrollContainer
var _lista: VBoxContainer
var _linhas: Array[Button] = []  # as dos ajustes (a meta "chave" diz qual), depois "Voltar ao padrão" e "Voltar"
var _valores := {}  # chave -> [Label do valor, ColorRect cheio da barra ou null]
var _dica: Label
var _rodape: Label
var _rodape_trocas := -1
var _segura := 0.0
var _segura_dir := 0


## Abre por cima de `pai` (a pausa ou a órbita). Quem abriu esconde o seu menu e volta a ele no `fechou`.
static func abrir(pai: Node) -> MenuAjustes:
	var m := MenuAjustes.new()
	m.name = "MenuAjustes"
	pai.add_child(m)
	return m


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_painel = Control.new()
	_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.theme = Estilo.tema()
	add_child(_painel)
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.015, 0.03, 0.8)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.add_child(fundo)
	# o título e as abas em cima; a lista rola atrás do foco quando não cabe (o texto em 150%, doc §91)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = 110
	caixa.offset_top = 70
	caixa.offset_bottom = -76
	caixa.add_theme_constant_override("separation", 4)
	_painel.add_child(caixa)
	caixa.add_child(Estilo.rotulo("AJUSTES", 44, Estilo.LARANJA))
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 6)
	caixa.add_child(abas)
	for k in Preferencias.ABAS.size():
		var b := Button.new()
		b.text = Preferencias.ABAS[k]
		b.focus_mode = Control.FOCUS_NONE  # o foco fica nas linhas; a aba troca com L1/R1 ou o clique
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func() -> void: ir_aba(k))
		abas.add_child(b)
		_abas.append(b)
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(0, 8)
	caixa.add_child(vao)
	_rolo = ScrollContainer.new()
	_rolo.follow_focus = true
	_rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolo.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rolo.custom_minimum_size = Vector2(LARGURA, 0)
	caixa.add_child(_rolo)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 2)
	_rolo.add_child(_lista)
	_dica = Estilo.rotulo("", 17, Estilo.APAGADO)
	_dica.custom_minimum_size = Vector2(LARGURA, 52)
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	caixa.add_child(_dica)
	_rodape = Estilo.rotulo("", 15, Estilo.APAGADO)
	_rodape.anchor_top = 1.0
	_rodape.anchor_bottom = 1.0
	_rodape.offset_left = 110
	_rodape.offset_top = -56
	_painel.add_child(_rodape)
	ir_aba(0)


func ir_aba(k: int) -> void:
	aba = wrapi(k, 0, Preferencias.ABAS.size())
	for i in _abas.size():
		_abas[i].add_theme_color_override("font_color", Estilo.LARANJA if i == aba else Estilo.APAGADO)
		_abas[i].add_theme_color_override("font_hover_color", Estilo.LARANJA if i == aba else Estilo.TEXTO)
	for f in _lista.get_children():
		_lista.remove_child(f)
		f.queue_free()
	_linhas.clear()
	_valores.clear()
	for it: Dictionary in Preferencias.ITENS:
		if it["aba"] == Preferencias.ABAS[aba]:
			_linha(it)
	var padrao := Estilo.botao("Voltar ao padrão (%s)" % Preferencias.ABAS[aba].to_lower())
	padrao.pressed.connect(_voltar_ao_padrao)
	padrao.focus_entered.connect(func() -> void: _dica.text = "Volta os ajustes desta aba aos de fábrica.")
	_lista.add_child(padrao)
	_linhas.append(padrao)
	var voltar := Estilo.botao("Voltar")
	voltar.pressed.connect(fechar)
	voltar.focus_entered.connect(func() -> void: _dica.text = "")
	_lista.add_child(voltar)
	_linhas.append(voltar)
	for b in _linhas:
		b.custom_minimum_size = Vector2(LARGURA, 0)
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_right = NodePath(".")
	Estilo.encadear(_linhas)


func _linha(it: Dictionary) -> void:
	var chave: String = it["chave"]
	var b := Estilo.botao(it["nome"])
	b.set_meta(&"chave", chave)
	b.gui_input.connect(func(ev: InputEvent) -> void:
		if ev.is_action_pressed("ui_left"):  # (segurando, as barras correm pelo `_process`)
			passo(chave, -1)
			b.accept_event()
		elif ev.is_action_pressed("ui_right"):
			passo(chave, 1)
			b.accept_event())
	b.pressed.connect(func() -> void:
		if not it.has("barra"):
			passo(chave, 1, true))
	b.focus_entered.connect(func() -> void: _dica.text = String(it.get("dica", "")))
	# o valor, encostado à direita da linha
	var lado := HBoxContainer.new()
	lado.anchor_left = 1.0
	lado.anchor_right = 1.0
	lado.anchor_top = 0.5
	lado.anchor_bottom = 0.5
	lado.offset_left = -440
	lado.offset_right = -22
	lado.offset_top = -16
	lado.offset_bottom = 16
	lado.alignment = BoxContainer.ALIGNMENT_END
	lado.add_theme_constant_override("separation", 14)
	lado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lado)
	var cheio: ColorRect = null
	if it.has("barra"):
		var fundo := ColorRect.new()
		fundo.color = Color(1, 1, 1, 0.14)
		fundo.custom_minimum_size = BARRA
		fundo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fundo.mouse_filter = Control.MOUSE_FILTER_STOP
		fundo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		fundo.mouse_entered.connect(b.grab_focus)
		fundo.gui_input.connect(func(ev: InputEvent) -> void: _barra_mouse(chave, fundo, ev))
		lado.add_child(fundo)
		cheio = ColorRect.new()
		cheio.color = Estilo.LARANJA
		cheio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cheio.size = Vector2(0, BARRA.y)
		fundo.add_child(cheio)
	var texto := Estilo.rotulo("", 22)
	texto.custom_minimum_size = Vector2(84 if it.has("barra") else 260, 0)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lado.add_child(texto)
	_valores[chave] = [texto, cheio]
	_lista.add_child(b)
	_linhas.append(b)
	_mostrar(chave)


## Muda um ajuste um passo para um lado. `volta`: depois da última escolha vem a primeira (o clique e o ✕).
func passo(chave: String, dir: int, volta := false) -> void:
	var it := Preferencias.item(chave)
	var v: Variant = Preferencias.valor(chave)
	if it.has("barra"):
		var br: Array = it["barra"]
		Preferencias.mudar(chave, clampf(snappedf(float(v) + dir * float(br[2]), float(br[2])), br[0], br[1]))
	else:
		var es: Array = it["escolhas"]
		var i := maxi(Preferencias.indice(chave, v), 0) + dir
		i = wrapi(i, 0, es.size()) if volta else clampi(i, 0, es.size() - 1)
		Preferencias.mudar(chave, es[i][0])
	_mostrar(chave)
	if chave == "tela":
		_mostrar("resolucao")


func _mostrar(chave: String) -> void:
	if not _valores.has(chave):
		return
	var it := Preferencias.item(chave)
	var v: Variant = Preferencias.valor(chave)
	var texto: Label = _valores[chave][0]
	var cheio: ColorRect = _valores[chave][1]
	if it.has("barra"):
		var br: Array = it["barra"]
		texto.text = "%d%%" % roundi(float(v) * 100.0)
		cheio.size = Vector2(BARRA.x * inverse_lerp(br[0], br[1], float(v)), BARRA.y)
		return
	var es: Array = it["escolhas"]
	var i := Preferencias.indice(chave, v)
	var nome: String = es[i][1] if i >= 0 else str(v)
	if chave == "resolucao" and Preferencias.valor("tela") == "cheia":
		nome = "a da tela"
	texto.text = "%s  %s  %s" % ["‹" if i > 0 else " ", nome, "›" if i < es.size() - 1 else " "]
	texto.add_theme_color_override("font_color", Estilo.APAGADO if nome == "a da tela" else Estilo.TEXTO)


func _barra_mouse(chave: String, fundo: Control, ev: InputEvent) -> void:
	var aperta := ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	var arrasta := ev is InputEventMouseMotion and ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if not (aperta or arrasta):
		return
	var br: Array = Preferencias.item(chave)["barra"]
	var k := clampf((ev as InputEventMouse).position.x / fundo.size.x, 0.0, 1.0)
	Preferencias.mudar(chave, snappedf(lerpf(br[0], br[1], k), float(br[2])))
	_mostrar(chave)
	fundo.accept_event()


func _voltar_ao_padrao() -> void:
	for it: Dictionary in Preferencias.ITENS:
		if it["aba"] == Preferencias.ABAS[aba]:
			Preferencias.mudar(it["chave"], Preferencias.PADROES[it["chave"]])
			_mostrar(it["chave"])
	_mostrar("resolucao")


func fechar() -> void:
	Preferencias.gravar()
	fechou.emit()
	queue_free()


## Segurando esquerda ou direita numa barra (o direcional do controle não repete sozinho).
func _process(delta: float) -> void:
	if _rodape_trocas != Botoes.trocas:  # o rodapé só com os botões do aparelho em uso (doc §99)
		_rodape_trocas = Botoes.trocas
		_rodape.text = Botoes.um("↑ e ↓ escolhem · ← e → mudam · L1 e R1 trocam a aba · ○ volta",
			"cima e baixo escolhem · esquerda e direita mudam · Q e E (ou Tab) trocam a aba · Esc volta")
	var dir := int(Input.is_action_pressed("ui_right")) - int(Input.is_action_pressed("ui_left"))
	var foco := _painel.get_viewport().gui_get_focus_owner() if _painel.is_inside_tree() else null
	var chave := String(foco.get_meta(&"chave", "")) if foco and foco.has_meta(&"chave") else ""
	if dir == 0 or chave == "" or not Preferencias.item(chave).has("barra"):
		_segura = 0.0
		_segura_dir = dir
		return
	if dir != _segura_dir:
		_segura = 0.0
		_segura_dir = dir
	_segura += delta
	if _segura >= REPETE_ESPERA:
		_segura -= REPETE_A_CADA
		passo(chave, dir)


func _input(ev: InputEvent) -> void:
	Botoes.observar(ev)
	if ev.is_echo():
		return
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("menu"):
		fechar()
	elif _tecla_ou_botao(ev, [KEY_Q, KEY_PAGEUP], JOY_BUTTON_LEFT_SHOULDER) or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_TAB and ev.shift_pressed):
		ir_aba(aba - 1)
	elif _tecla_ou_botao(ev, [KEY_E, KEY_PAGEDOWN, KEY_TAB], JOY_BUTTON_RIGHT_SHOULDER):
		ir_aba(aba + 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _tecla_ou_botao(ev: InputEvent, teclas: Array, botao: JoyButton) -> bool:
	if ev is InputEventKey and ev.pressed and not ev.shift_pressed:
		return (ev as InputEventKey).keycode in teclas
	if ev is InputEventJoypadButton and ev.pressed:
		return (ev as InputEventJoypadButton).button_index == botao
	return false
