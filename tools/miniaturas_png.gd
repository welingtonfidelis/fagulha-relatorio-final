extends SceneTree
## Salva as miniaturas do menu do drone (as do jogo, `Miniaturas`) em tools/capturas/minis/<tipo>.png, para as
## folhas 2D (a da G6, `tools/rascunhos_menu.py`). Precisa de tela: godot --path . -s tools/miniaturas_png.gd


func _init() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var mini := Miniaturas.new()
	root.add_child(mini)
	var tipos: Array = VistaDrone.OPCOES.filter(func(t: String) -> bool: return t != "reciclar" and t != "consertar" and t != "maquina")
	await mini.gerar(tipos + ["maq_leve"])
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/minis")
	DirAccess.make_dir_recursive_absolute(pasta)
	for t: String in Miniaturas.texturas:
		(Miniaturas.texturas[t] as Texture2D).get_image().save_png(pasta.path_join(t + ".png"))
	print("MINIATURAS ", Miniaturas.texturas.size(), " em ", pasta)
	quit()
