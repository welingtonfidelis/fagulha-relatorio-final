class_name Estilo
extends RefCounted
## O jeito dos menus (a órbita e a pausa, doc §30): letras claras com sombra, a opção escolhida com uma barra
## laranja à esquerda e um fundo escuro translúcido. Funciona com o controle (o foco) e com o mouse.

const LARANJA := Color(1.0, 0.62, 0.3)
const AZUL := Color(0.5, 0.9, 1.0)
const TEXTO := Color(0.92, 0.94, 0.96)
const APAGADO := Color(0.6, 0.64, 0.7)

static var _tema: Theme


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	var fonte := FontVariation.new()
	fonte.base_font = ThemeDB.fallback_font
	t.default_font = fonte
	t.default_font_size = 22
	var nada := StyleBoxEmpty.new()
	nada.content_margin_left = 22.0
	nada.content_margin_right = 22.0
	nada.content_margin_top = 8.0
	nada.content_margin_bottom = 8.0
	var foco := StyleBoxFlat.new()
	foco.bg_color = Color(0.02, 0.03, 0.05, 0.55)
	foco.border_color = LARANJA
	foco.border_width_left = 4
	foco.content_margin_left = 22.0
	foco.content_margin_right = 22.0
	foco.content_margin_top = 8.0
	foco.content_margin_bottom = 8.0
	foco.corner_radius_top_right = 3
	foco.corner_radius_bottom_right = 3
	# o destaque é só o do foco: o mouse por cima já dá o foco (`botao`). Com o mouse por cima também destacando, o
	# ponteiro parado num botão (no Modo Jogo da Steam ele some, mas fica lá) o deixava aceso enquanto o foco andava
	# pelo controle: "Arquivo da Terra" ficava sempre destacado no menu (PLANO-SONDA §8)
	for estado in ["normal", "disabled", "hover"]:
		t.set_stylebox(estado, "Button", nada)
	for estado in ["pressed", "focus", "hover_pressed"]:
		t.set_stylebox(estado, "Button", foco)
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", TEXTO)
	t.set_color("font_focus_color", "Button", Color(1, 1, 1))
	t.set_color("font_pressed_color", "Button", LARANJA)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.47, 0.5))
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.7))
	t.set_constant("outline_size", "Button", 4)
	t.set_constant("h_separation", "Button", 12)
	t.set_font_size("font_size", "Button", 26)
	t.set_color("font_color", "Label", TEXTO)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.75))
	t.set_constant("outline_size", "Label", 4)
	t.set_font_size("font_size", "Label", 18)
	_tema = t
	return t


static func rotulo(texto: String, tam: int, cor := TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


static func botao(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	return b


## Liga o foco em fila (cima e baixo dão a volta) e foca o primeiro habilitado.
static func encadear(botoes: Array) -> void:
	var vivos: Array = botoes.filter(func(b: Button) -> bool: return b.visible and not b.disabled)
	for k in vivos.size():
		var b: Button = vivos[k]
		b.focus_neighbor_top = b.get_path_to(vivos[(k - 1 + vivos.size()) % vivos.size()])
		b.focus_neighbor_bottom = b.get_path_to(vivos[(k + 1) % vivos.size()])
	if not vivos.is_empty():
		# no quadro seguinte (o botão acabou de entrar), se ainda estiver na tela: a troca de aba dos ajustes e a de
		# cena tiram os botões antes disso
		var primeiro: Button = vivos[0]
		(func() -> void:
			if is_instance_valid(primeiro) and primeiro.is_inside_tree():
				primeiro.grab_focus()).call_deferred()
