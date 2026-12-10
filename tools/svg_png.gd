extends SceneTree
## Passa SVG para PNG pela Godot (o ThorVG dela), sem programa de fora (relatório §228, `tools/icone_jogo.py`).
##
##   godot --headless --path . --script res://tools/svg_png.gd -- entrada.svg saida.png [entrada2.svg saida2.png ...]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i + 1 < a.size():
		var texto := FileAccess.get_file_as_string(a[i])
		var img := Image.new()
		var erro := img.load_svg_from_string(texto, 1.0)
		if erro != OK:
			printerr("SVG_PNG: não leu %s (%d)" % [a[i], erro])
		else:
			erro = img.save_png(ProjectSettings.globalize_path(a[i + 1]))
			print("SVG_PNG: %s -> %s (%dx%d) %s" % [a[i], a[i + 1], img.get_width(), img.get_height(), "ok" if erro == OK else "erro"])
		i += 2
	quit()
