class_name Cortina
extends CanvasLayer
## A poeira do pouso (doc §30.1): cobre a tela no fim da descida, fica enquanto o jogo entra embaixo dela e abre
## sobre o módulo já pousado. Fica na raiz da árvore, fora das duas cenas, e se apaga sozinha no fim.

var cor := Color(0.85, 0.8, 0.75)
var _rect: ColorRect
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


func fechar(segundos: float) -> void:
	var tw := create_tween()
	tw.tween_property(_rect, "modulate:a", 1.0, segundos)
	tw.tween_callback(func() -> void: _fechada = true)


func fechada() -> bool:
	return _fechada


## Espera uns quadros (o jogo monta e compila os shaders por baixo) e abre. Nas fotos, fotografa o pouso e fecha.
func abrir(quadros: int, segundos: float, fotografar := false) -> void:
	for i in quadros:
		await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(_rect, "modulate:a", 0.0, segundos)
	await tw.finished
	if fotografar and "--foto-orbita" in OS.get_cmdline_user_args():
		await get_tree().create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var caminho := ProjectSettings.globalize_path("res://tools/capturas/inicio_9_pouso.png")
		print("FOTO %s %s" % [caminho, "ok" if img.save_png(caminho) == OK else "erro"])
		TerrenoTeste.esperar()
		get_tree().quit()
	queue_free()
