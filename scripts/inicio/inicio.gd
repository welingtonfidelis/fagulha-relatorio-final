class_name Inicio
extends Node3D
## A primeira cena (doc §30): a nave na órbita do planeta e o menu ao lado. Continuar (só com save) desce no
## planeta do save e volta à calma guardada; Novo jogo sorteia o planeta (doc §93: a escolha do bioma da §40.2 saiu;
## com save, antes avisa que ele se perde), salta até ele e desce. A descida (`Descida`) é a tela de carga: o jogo
## carrega por trás dela.
##
##   godot --path .                               abre aqui
##   godot --path . -- --foto-orbita              fotos do menu, da descida e do pouso (tools/capturas/inicio_*)
##   godot --path . -- --foto-ajustes             fotos da tela dos ajustes, uma por aba (tools/capturas/ajustes_*)
##   godot --path . -- --teste-inicio             bateria: novo jogo, save, volta à órbita, continuar ("INICIO OK")
## As opções das baterias e fotos do jogo (e `--bioma=`) vão direto para o jogo, sem passar pela órbita.

const JOGO := "res://scenes/jogo.tscn"
const PARA_JOGO := ["--teste", "--medir", "--foto", "--teste-robo", "--caixas", "--teste-jogo", "--teste-etapa2", "--teste-tropa",
	"--foto-jogo", "--foto-etapa2", "--foto-mundo", "--foto-base", "--foto-ninhos", "--foto-tropa", "--foto-etapa3", "--foto-armadura", "--teste-andador", "--foto-andador", "--video-andador", "--foto-pilotado", "--foto-cerco", "--foto-hangar", "--teste-posto", "--foto-posto", "--teste-caca", "--foto-caca", "--teste-estagio3", "--foto-estagio3", "--teste-estagio4", "--foto-estagio4", "--teste-veiculos", "--foto-veiculos", "--foto-telas", "--foto-robo", "--filme-robo", "--sonda-horda", "--prova-carga", "--direto", "--missao", "--foto-missao", "--sonda", "--foto-sonda"]
const RAIO := 100.0  # o planeta
const CENTRO := Vector3(62.0, -92.0, -150.0)  # embaixo e à direita de quem olha
const SOL := Vector3(-0.55, 0.45, 0.55)  # para onde está o sol
const NAVE := Vector3(4.2, -0.6, -11.0)
const CAM := Vector3(0.0, 0.0, 0.0)

var mundo: Mundo
var salvo := {}
var nave: Nave
var cam: Camera3D
var env: Environment
var ceu: ShaderMaterial
var sol: DirectionalLight3D
var planeta: Node3D
var tela: CanvasLayer
var descida: Descida
var ajustes: MenuAjustes  # a tela dos ajustes, aberta no lugar do menu (doc §91)
var _chao: MeshInstance3D
var _nuvens: MeshInstance3D
var _ar: MeshInstance3D
var _menu: Control
var _lista: VBoxContainer
var _botoes: Array[Button] = []
var _info: Label
var _sub_continuar: Label
var _confirma: VBoxContainer
var _confirma_texto: Label
var _destino: Label
var _saltando := false  # o salto do jogo novo já começou (o Enter repetido não salta duas vezes)
var _preto: ColorRect
var _t := 0.0
var _parada := true  # a câmera e a nave balançam devagar até a descida tomar conta
var _args: PackedStringArray
var _rodape: Label  # "✕ escolhe · ○ volta" ou "Enter escolhe · Esc volta", pelo aparelho em uso (doc §99)
var _rodape_trocas := -1


func _ready() -> void:
	Som.limitador()
	Missao.ligada = false
	ModoSonda.ligada = false
	ModoSonda.ultimo_bioma = ""
	CameraVoo.no_muro = 0.0  # de volta ao menu, o jogo grande volta a ser o de sempre (a missão liga pelo botão)
	_args = OS.get_cmdline_user_args()
	if FileAccess.file_exists(ProvaCarga.PEDIDO):  # a prova de carga no PC, aberto pela Steam (doc §83)
		ProvaCarga.opcoes = FileAccess.get_file_as_string(ProvaCarga.PEDIDO).strip_edges()  # `--vivos=1000`, doc §86
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ProvaCarga.PEDIDO))
		ProvaCarga.pedida = true
		get_tree().change_scene_to_file.call_deferred(JOGO)
		return
	for a in _args:
		if a in PARA_JOGO or a.begins_with("--horda=") or a.begins_with("--bioma="):
			get_tree().change_scene_to_file.call_deferred(JOGO)
			return
	Controles.configurar()
	Botoes.comecar()
	Engine.time_scale = 1.0
	get_tree().paused = false
	if "--teste-inicio" in _args or "--foto-orbita" in _args or "--foto-ajustes" in _args:
		Salvo.arquivo = "user://teste_inicio.save"
	ProvaPouso.ligar(_args)  # a prova do pouso (doc §87): um save só dela, apagado
	Preferencias.iniciar()  # os ajustes do jogador (doc §91)
	salvo = Salvo.ler()
	mundo = Mundo.de_retrato(salvo["mundo"]) if not salvo.is_empty() else Mundo.sortear()
	_montar_espaco()
	_montar_planeta()
	_montar_nave()
	_montar_menu()
	if ProvaPouso.ativa:
		var pp := ProvaPouso.new()
		pp.name = "ProvaPouso"
		add_child(pp)
		pp.rodar(self)
	elif "--foto-orbita" in _args:
		_fotografar()
	elif "--foto-ajustes" in _args:
		_fotografar_ajustes()
	elif "--teste-inicio" in _args and not TesteInicio.ativo:
		var t := TesteInicio.new()
		add_child(t)
		t.rodar(self)


func _process(delta: float) -> void:
	_t += delta
	if _rodape and _rodape_trocas != Botoes.trocas:
		_rodape_trocas = Botoes.trocas
		_rodape.text = Botoes.um("✕ escolhe · ○ volta", "Enter escolhe · Esc volta")
	if planeta:
		_chao.rotate_object_local(Vector3.UP, delta * 0.006)
		_nuvens.rotate_object_local(Vector3.UP, delta * 0.009)
	if _parada and nave:
		nave.position = NAVE + Vector3(sin(_t * 0.31) * 0.12, sin(_t * 0.47) * 0.08, 0.0)
		nave.rotation = Vector3(0.35 + sin(_t * 0.2) * 0.03, -0.9 + _t * 0.01, 1.2 + sin(_t * 0.25) * 0.04)
		cam.position = CAM + Vector3(sin(_t * 0.13) * 0.25, sin(_t * 0.17) * 0.15, 0.0)
		cam.look_at(Vector3(1.2, -2.2, -14.0), Vector3.UP)


# ---------------------------------------------------------------- a cena

func _montar_espaco() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	ceu = mundo.material_ceu(1.0)
	ceu.set_shader_parameter("luas", 0)
	var sky := Sky.new()
	sky.sky_material = ceu
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.08, 0.09, 0.12)
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.light_energy = 2.2
	sol.light_color = Color(1.0, 0.96, 0.9)
	sol.shadow_enabled = Preferencias.valor("sombras") != "desligadas"
	add_child(sol)
	sol.look_at_from_position(Vector3.ZERO, -SOL.normalized(), Vector3.UP)
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.near = 0.05
	cam.far = 30000.0
	add_child(cam)
	cam.position = CAM
	cam.make_current()


func _montar_planeta() -> void:
	planeta = Node3D.new()
	planeta.name = "Planeta"
	add_child(planeta)
	planeta.position = CENTRO
	planeta.rotation = Vector3(0.35, 0.0, -0.25)  # o eixo inclinado
	_chao = _esfera(RAIO, 192, 96)
	planeta.add_child(_chao)
	_nuvens = _esfera(RAIO * 1.012, 128, 64)
	planeta.add_child(_nuvens)
	_ar = _esfera(RAIO * 1.045, 128, 64)
	planeta.add_child(_ar)
	aplicar_planeta(mundo)


## Pinta o planeta da órbita com as cores de `m` (o do save, ou o novo sorteado).
func aplicar_planeta(m: Mundo) -> void:
	mundo = m
	var o := m.orbita
	var chao := ShaderMaterial.new()
	chao.shader = load("res://scripts/inicio/planeta_orbita.gdshader")
	for k in ["terra_a", "terra_b", "terra_c", "mar_cor"]:
		chao.set_shader_parameter(k, o[k])
	chao.set_shader_parameter("mar", o["mar"])
	chao.set_shader_parameter("gelo_polar", o["gelo_polar"])
	chao.set_shader_parameter("semente", o["semente"])
	_chao.material_override = chao
	var nuvens := ShaderMaterial.new()
	nuvens.shader = load("res://scripts/inicio/nuvens_orbita.gdshader")
	nuvens.set_shader_parameter("quantas", o["nuvens"])
	nuvens.set_shader_parameter("semente", float(o["semente"]) * 0.37)
	nuvens.set_shader_parameter("cor", Color(1, 1, 1).lerp(m.nevoa, 0.25))
	_nuvens.material_override = nuvens
	var ar := ShaderMaterial.new()
	ar.shader = load("res://scripts/inicio/atmosfera_orbita.gdshader")
	ar.set_shader_parameter("cor", o["atmosfera"])
	ar.set_shader_parameter("sol_dir", SOL.normalized())
	_ar.material_override = ar
	if ceu:
		ceu.set_shader_parameter("nebulosa", (o["atmosfera"] as Color).darkened(0.6))


func _esfera(r: float, lados: int, aneis: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = lados
	s.rings = aneis
	mi.mesh = s
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _montar_nave() -> void:
	nave = Nave.new()
	nave.name = "Nave"
	add_child(nave)
	nave.position = NAVE
	nave.scale = Vector3.ONE * 1.4


# ---------------------------------------------------------------- o menu

func _montar_menu() -> void:
	tela = CanvasLayer.new()
	tela.layer = 10
	add_child(tela)
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.theme = Estilo.tema()
	tela.add_child(_menu)
	# um véu escuro à esquerda, para o texto ler bem em cima do espaço
	var veu := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.55))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	veu.texture = gt
	veu.stretch_mode = TextureRect.STRETCH_SCALE
	veu.anchor_bottom = 1.0
	veu.offset_right = 760
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(veu)
	var caixa := VBoxContainer.new()
	caixa.position = Vector2(110, 0)
	caixa.anchor_top = 0.5
	caixa.anchor_bottom = 0.5
	caixa.offset_top = -250
	caixa.add_theme_constant_override("separation", 4)
	_menu.add_child(caixa)
	var marca := Estilo.rotulo("FAGULHA", 24, Estilo.LARANJA)
	var espaco := FontVariation.new()
	espaco.base_font = ThemeDB.fallback_font
	espaco.spacing_glyph = 9
	marca.add_theme_font_override("font", espaco)
	caixa.add_child(marca)
	var titulo := Estilo.rotulo("RELATÓRIO FINAL", 60)
	var grosso := FontVariation.new()
	grosso.base_font = ThemeDB.fallback_font
	grosso.variation_embolden = 0.6
	grosso.spacing_glyph = 2
	titulo.add_theme_font_override("font", grosso)
	caixa.add_child(titulo)
	_info = Estilo.rotulo("", 18, Estilo.APAGADO)
	caixa.add_child(_info)
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(0, 40)
	caixa.add_child(vao)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 2)
	caixa.add_child(_lista)
	var continuar := Estilo.botao("Continuar")
	continuar.pressed.connect(_continuar)
	_lista.add_child(continuar)
	_sub_continuar = Estilo.rotulo("", 16, Estilo.APAGADO)
	_sub_continuar.add_theme_constant_override("outline_size", 3)
	var recuo := MarginContainer.new()
	recuo.add_theme_constant_override("margin_left", 26)
	recuo.add_child(_sub_continuar)
	_lista.add_child(recuo)
	var novo := Estilo.botao("Novo jogo")
	novo.pressed.connect(_novo)
	_lista.add_child(novo)
	# o jogo da sonda (relatório §149): o protótipo em cinza do ciclo novo, sem save, num planeta sorteado
	var sonda := Estilo.botao("Sonda: o protótipo")
	sonda.pressed.connect(_sonda)
	_lista.add_child(sonda)
	# a missão da defesa do posto (relatório §147): à parte do jogo grande, sem save
	var missao := Estilo.botao("Missão: a defesa do posto")
	missao.pressed.connect(_missao)
	_lista.add_child(missao)
	var ajustes := Estilo.botao("Ajustes")
	ajustes.pressed.connect(_ajustes)
	_lista.add_child(ajustes)
	var sair := Estilo.botao("Sair")
	sair.pressed.connect(func() -> void: get_tree().quit())
	_lista.add_child(sair)
	_botoes = [continuar, novo, sonda, missao, ajustes, sair]
	# o jogo novo com save, no lugar da lista: o aviso de que o save se perde (sem save, Novo jogo já salta)
	_confirma = VBoxContainer.new()
	_confirma.visible = false
	_confirma.add_theme_constant_override("separation", 4)
	caixa.add_child(_confirma)
	_confirma.add_child(Estilo.rotulo("Começar um jogo novo?", 26))
	_confirma_texto = Estilo.rotulo("", 17, Estilo.LARANJA)
	_confirma.add_child(_confirma_texto)
	var vao2 := Control.new()
	vao2.custom_minimum_size = Vector2(0, 14)
	_confirma.add_child(vao2)
	var sim := Estilo.botao("Saltar para um planeta novo")
	sim.pressed.connect(_comecar_novo)
	_confirma.add_child(sim)
	var nao := Estilo.botao("Voltar")
	nao.pressed.connect(_fechar_confirma)
	_confirma.add_child(nao)
	_confirma.set_meta("botoes", [sim, nao])
	# o rodapé
	_rodape = Estilo.rotulo("", 16, Estilo.APAGADO)
	_rodape.anchor_top = 1.0
	_rodape.anchor_bottom = 1.0
	_rodape.offset_left = 110
	_rodape.offset_top = -56
	_menu.add_child(_rodape)
	var versao := Estilo.rotulo("v%s" % ProjectSettings.get_setting("application/config/version", "0"), 16, Estilo.APAGADO)
	versao.anchor_left = 1.0
	versao.anchor_right = 1.0
	versao.anchor_top = 1.0
	versao.anchor_bottom = 1.0
	versao.offset_left = -110
	versao.offset_top = -56
	_menu.add_child(versao)
	# o destino novo (no salto) e o preto do salto
	_destino = Estilo.rotulo("", 30)
	_destino.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_destino.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_destino.offset_left = -500
	_destino.offset_right = 500
	_destino.offset_top = -190
	_destino.modulate.a = 0.0
	tela.add_child(_destino)
	_preto = ColorRect.new()
	_preto.color = Color(0, 0, 0)
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.modulate.a = 0.0
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(_preto)
	_atualizar_menu()


func _atualizar_menu() -> void:
	_info.text = "Em órbita de %s · %s" % [mundo.nome, mundo.nome_bioma()]
	if RegraPlaneta.nome_de(mundo.bioma) != "":  # a regra do planeta (doc §125)
		_info.text += " · " + RegraPlaneta.nome_de(mundo.bioma)
	var tem := not salvo.is_empty()
	_botoes[0].visible = tem
	_sub_continuar.get_parent().visible = tem
	if tem:
		var quando := String(salvo.get("quando", "")).replace("T", " ")
		var data := ""
		if quando.length() >= 16:
			data = " · salvo em %s/%s %s" % [quando.substr(8, 2), quando.substr(5, 2), quando.substr(11, 5)]
		_sub_continuar.text = "horda %d · estágio %d%s" % [int(salvo.get("ciclo", 0)) + 1, int(salvo.get("estagio", 1)), data]
	Estilo.encadear(_botoes)


func _continuar() -> void:
	if descida:
		return
	_descer(mundo, true)


## Sem save, salta direto para um planeta sorteado; com save, primeiro avisa que ele se perde.
func _novo() -> void:
	if descida:
		return
	if salvo.is_empty():
		_comecar_novo()
		return
	_lista.visible = false
	_confirma.visible = true
	_confirma_texto.text = "O jogo salvo em %s (horda %d) será perdido.\nO planeta novo é sorteado." % [String(salvo.get("nome", mundo.nome)), int(salvo.get("ciclo", 0)) + 1]
	Estilo.encadear(_confirma.get_meta("botoes"))


## Os ajustes (doc §91) no lugar do menu; fechando, volta a ele, no botão Ajustes.
func _ajustes() -> void:
	if descida or ajustes:
		return
	_menu.visible = false
	ajustes = MenuAjustes.abrir(self)
	ajustes.fechou.connect(func() -> void:
		ajustes = null
		sol.shadow_enabled = Preferencias.valor("sombras") != "desligadas"
		_menu.visible = true
		Estilo.encadear(_botoes)
		_botoes[4].grab_focus.call_deferred())


## O jogo da sonda (relatório §149): direto para o jogo, sem órbita nem descida; o planeta é sorteado lá.
func _sonda() -> void:
	if descida or _saltando:
		return
	ModoSonda.ligada = true
	get_tree().change_scene_to_file.call_deferred(JOGO)


## A missão da defesa do posto (relatório §147): direto para o jogo, sem órbita nem descida.
func _missao() -> void:
	if descida or _saltando:
		return
	Missao.ligada = true
	get_tree().change_scene_to_file.call_deferred(JOGO)


func _fechar_confirma() -> void:
	_confirma.visible = false
	_lista.visible = true
	Estilo.encadear(_botoes)


## Salta até um planeta novo, sorteado (nunca o mesmo bioma do que está na tela), e desce.
func _comecar_novo() -> void:
	if descida or _saltando:
		return
	_saltando = true
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	var novo := Mundo.sortear(mundo.bioma)
	var tw := create_tween()
	tw.tween_property(_menu, "modulate:a", 0.0, 0.35)
	tw.tween_property(_preto, "modulate:a", 1.0, 0.45)
	await tw.finished
	_menu.visible = false
	aplicar_planeta(novo)
	_destino.text = "NOVO DESTINO\n%s · %s" % [novo.nome, novo.nome_bioma()]
	if RegraPlaneta.nome_de(novo.bioma) != "":
		_destino.text += "\n" + RegraPlaneta.nome_de(novo.bioma)
	var tw2 := create_tween()
	tw2.tween_property(_preto, "modulate:a", 0.0, 0.8)
	tw2.parallel().tween_property(_destino, "modulate:a", 1.0, 0.6)
	tw2.tween_interval(1.3)
	tw2.tween_property(_destino, "modulate:a", 0.0, 0.6)
	await tw2.finished
	_descer(novo, false)


func _descer(m: Mundo, continuar: bool) -> void:
	Mundo.atual = m
	Salvo.continuar = continuar
	_parada = false
	var tw := create_tween()
	tw.tween_property(_menu, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: _menu.visible = false)
	descida = Descida.new()
	descida.name = "Descida"
	descida.inicio = self
	add_child(descida)
	descida.comecar("--foto-orbita" in _args)


func _input(ev: InputEvent) -> void:
	Botoes.observar(ev)  # o rodapé e os ajustes seguem o aparelho em uso (doc §99)


func _unhandled_input(ev: InputEvent) -> void:
	if descida or not _menu.visible:
		return
	if (ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("menu")) and _confirma.visible:
		_fechar_confirma()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- fotos

func _fotografar() -> void:
	await _esperar(60)
	await foto("inicio_1_orbita")
	if not salvo.is_empty():
		_novo()
		await _esperar(20)
		await foto("inicio_1_destino")
		_fechar_confirma()
		_descer(mundo, true)
	else:
		_comecar_novo()


## A tela dos ajustes (doc §91), o menu e cada aba: `--foto-ajustes` (e `--ajuste=texto:1.5` para o texto maior).
func _fotografar_ajustes() -> void:
	await _esperar(40)
	var sufixo := "_%d" % roundi(float(Preferencias.valor("texto")) * 100.0)
	await foto("ajustes_0_menu" + sufixo)
	_ajustes()
	for k in Preferencias.ABAS.size():
		ajustes.ir_aba(k)
		await _esperar(6)
		await foto("ajustes_%d_%s%s" % [k + 1, Preferencias.ABAS[k].to_lower().replace("á", "a").replace("í", "i"), sufixo])
	get_tree().quit()


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var pasta := "res://tools/capturas" if OS.has_feature("editor") else "user://capturas"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta))
	var caminho := ProjectSettings.globalize_path(pasta.path_join(nome + ".png"))
	print("FOTO %s %s" % [caminho, "ok" if img.save_png(caminho) == OK else "erro"])


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
