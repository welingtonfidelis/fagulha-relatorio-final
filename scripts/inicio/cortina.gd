class_name Cortina
extends CanvasLayer
## A poeira do pouso (doc §30.1, §87): cobre a tela no fim da descida, fica enquanto o jogo monta embaixo dela e abre
## sobre o módulo já pousado. Fica na raiz da árvore, fora das duas cenas, e se apaga sozinha no fim. Enquanto o jogo
## monta, mostra o que está sendo montado e uma barra (`progresso`, ligado ao sinal `etapa` do jogo).

const BARRA := 320.0  # a largura da barra do andamento

var cor := Color(0.85, 0.8, 0.75)
var _rect: ColorRect
var _texto: Label
var _barra: ColorRect
var _trilho: ColorRect
var _fechada := false


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = cor
	_rect.modulate.a = 0.0
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	# o andamento da montagem, no meio da tela: só aparece quando o jogo começa a montar
	_texto = Estilo.rotulo("", 20)
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	_texto.add_theme_constant_override("outline_size", 5)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.set_anchors_preset(Control.PRESET_CENTER)
	_texto.offset_left = -400.0
	_texto.offset_right = 400.0
	_texto.offset_top = -34.0
	_texto.offset_bottom = -6.0
	_rect.add_child(_texto)
	_trilho = ColorRect.new()
	_trilho.color = Color(0.0, 0.0, 0.0, 0.3)
	_trilho.set_anchors_preset(Control.PRESET_CENTER)
	_trilho.offset_left = -BARRA * 0.5
	_trilho.offset_right = BARRA * 0.5
	_trilho.offset_top = 4.0
	_trilho.offset_bottom = 8.0
	_trilho.visible = false
	_rect.add_child(_trilho)
	_barra = ColorRect.new()
	_barra.color = Estilo.LARANJA
	_barra.size = Vector2(0.0, 4.0)
	_trilho.add_child(_barra)


func fechar(segundos: float) -> void:
	var tw := create_tween()
	tw.tween_property(_rect, "modulate:a", 1.0, segundos)
	tw.tween_callback(func() -> void: _fechada = true)


func fechada() -> bool:
	return _fechada


## O jogo avisou a parte que vai montar agora (`nome`; vazio no fim) e quanto já foi (0 a 1).
func progresso(nome: String, parte: float) -> void:
	_texto.text = ("montando %s" % nome) if nome != "" else "pronto"
	_trilho.visible = true
	_barra.size = Vector2(BARRA * clampf(parte, 0.0, 1.0), 4.0)


## Abre quando o `jogo` termina de montar (o sinal `montado`).
func abrir_quando(jogo: Jogo, quadros: int, segundos: float, fotografar := false) -> void:
	if not jogo.pronto:
		await jogo.montado
	abrir(quadros, segundos, fotografar)


## Espera uns quadros (o jogo monta e compila os shaders por baixo) e abre. Nas fotos, fotografa o pouso e fecha.
func abrir(quadros: int, segundos: float, fotografar := false) -> void:
	for i in quadros:
		await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(_rect, "modulate:a", 0.0, segundos)
	await tw.finished
	if fotografar and "--foto-orbita" in OS.get_cmdline_user_args() and not bool(Descida.ultima.get("volta", false)):
		await get_tree().create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var caminho := ProjectSettings.globalize_path("res://tools/capturas/inicio_9_pouso.png")
		print("FOTO %s %s" % [caminho, "ok" if img.save_png(caminho) == OK else "erro"])
		TerrenoTeste.esperar()
		get_tree().quit()
	queue_free()
