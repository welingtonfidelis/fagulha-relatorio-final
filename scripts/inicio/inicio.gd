class_name Inicio
extends Node3D
## A primeira cena (doc §30): a nave na órbita do planeta e o menu ao lado. Novo jogo sorteia o planeta e corta para
## a página do relatório dele, a tela de carga (`Carga` e `PaginaCarga`, relatório §228; a descida saiu): o jogo da
## sonda (`ModoSonda`) carrega e monta por trás dela.
## Continuar desce no planeta do save e volta à partida da sonda (relatório §166); sem save, fica apagado. O Arquivo
## da Terra (P4) mostra o que as sondas mandaram até aqui (`TelaArquivo`).
##
##   godot --path .                               abre aqui
##   godot --path . -- --foto-orbita              fotos do menu, da página da carga e do jogo (tools/capturas/inicio_*)
##   godot --path . -- --foto-orbita --sem-nave   só o fundo da órbita, sem a nave (as folhas, relatório §229)
##   godot --path . -- --foto-ajustes             fotos da tela dos ajustes, uma por aba (tools/capturas/ajustes_*)
##   godot --path . -- --foto-arquivo             fotos do arquivo da Terra, vazio e cheio (tools/capturas/arquivo_*)
## `--sonda`, `--foto-sonda` e `--bioma=` vão direto para o jogo, sem passar pela órbita.

const JOGO := "res://scenes/jogo.tscn"
const PARA_JOGO := ["--sonda", "--foto-sonda"]
const RAIO := 100.0  # o planeta
const CENTRO := Vector3(62.0, -92.0, -150.0)  # embaixo e à direita de quem olha
const SOL := Vector3(-0.55, 0.45, 0.55)  # para onde está o sol
const NAVE := Vector3(4.2, -0.6, -11.0)
const CAM := Vector3(0.0, 0.0, 0.0)

## Da tela do fim da partida (P4, `Jogo.proximo_planeta`): o menu abre com o planeta que acabou na órbita e salta
## sozinho para o próximo, de outro bioma.
static var proximo := false

var mundo: Mundo
var salvo := {}
var nave: Nave
var cam: Camera3D
var env: Environment
var ceu: ShaderMaterial
var sol: DirectionalLight3D
var planeta: Node3D
var tela: CanvasLayer
var carga: Carga  # a carga do jogo novo ou do Continuar, com a página do relatório (§228)
var ajustes: MenuAjustes  # a tela dos ajustes, aberta no lugar do menu (doc §91)
var arquivo: TelaArquivo  # o arquivo da Terra, aberto no lugar do menu (P4)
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
var _saltando := false  # o jogo novo já começou (o Enter repetido não começa dois)
var _t := 0.0
var _parada := true  # a câmera e a nave balançam devagar
var _args: PackedStringArray
var _rodape: Label  # "✕ escolhe · ○ volta" ou "Enter escolhe · Esc volta", pelo aparelho em uso (doc §99)
var _rodape_trocas := -1


func _ready() -> void:
	Letras.aplicar()  # (antes de qualquer tela pegar a letra)
	Som.limitador()
	var anterior := Mundo.atual if proximo else null
	var saltar := proximo
	proximo = false
	ModoSonda.ultimo_bioma = ""
	Mundo.atual = null
	_args = OS.get_cmdline_user_args()
	for a in _args:
		if not saltar and (a in PARA_JOGO or a.begins_with("--horda=") or a.begins_with("--bioma=")):
			get_tree().change_scene_to_file.call_deferred(JOGO)
			return
	Controles.configurar()
	Botoes.comecar()
	Engine.time_scale = 1.0
	get_tree().paused = false
	if "--foto-orbita" in _args or "--foto-ajustes" in _args or "--foto-arquivo" in _args or "--foto-prologo" in _args \
			or "--pular-prologo" in _args:
		Salvo.arquivo = "user://teste_inicio.save"
		ArquivoTerra.usar_bot()  # (o arquivo da Terra dos bots, zerado)
	Preferencias.iniciar()  # os ajustes do jogador (doc §91)
	salvo = Salvo.ler()
	mundo = Mundo.de_retrato(salvo["mundo"]) if not salvo.is_empty() else Mundo.sortear()
	if anterior != null:
		mundo = anterior  # (o salto evita o bioma dele)
	_montar_espaco()
	_montar_planeta()
	_montar_nave()
	_montar_menu()
	if saltar:
		_comecar_novo()
	elif "--foto-orbita" in _args:
		_fotografar()
	elif "--foto-ajustes" in _args:
		_fotografar_ajustes()
	elif "--foto-arquivo" in _args:
		_fotografar_arquivo()
	elif "--foto-prologo" in _args:
		_fotografar_prologo()
	elif "--pular-prologo" in _args:
		_pular_prologo()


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
	Mundo.ceu_sol(ceu, sol)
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
	# sem sombra no planeta (ele, 2026-12-10): uma nave de uns metros não escurece um pedaço do planeta visível da
	# órbita; a sombra dela era a mancha em forma de nave embaixo, à direita
	for g: GeometryInstance3D in nave.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	var arquivo_b := Estilo.botao("Arquivo da Terra")
	arquivo_b.pressed.connect(_arquivo)
	_lista.add_child(arquivo_b)
	var ajustes_b := Estilo.botao("Ajustes")
	ajustes_b.pressed.connect(_ajustes)
	_lista.add_child(ajustes_b)
	var sair := Estilo.botao("Sair")
	sair.pressed.connect(func() -> void: get_tree().quit())
	_lista.add_child(sair)
	_botoes = [continuar, novo, arquivo_b, ajustes_b, sair]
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
	_atualizar_menu()


func _atualizar_menu() -> void:
	_info.text = "Em órbita de %s · %s" % [mundo.nome, mundo.nome_bioma()]
	# o Continuar fica sempre na lista; sem save, apagado
	var tem := not salvo.is_empty()
	_botoes[0].disabled = not tem
	_botoes[0].focus_mode = Control.FOCUS_ALL if tem else Control.FOCUS_NONE
	if tem:
		var quando := String(salvo.get("quando", "")).replace("T", " ")
		_sub_continuar.text = "salvo em %s/%s %s" % [quando.substr(8, 2), quando.substr(5, 2), quando.substr(11, 5)] if quando.length() >= 16 else ""
	else:
		_sub_continuar.text = "nenhum jogo salvo ainda"
	Estilo.encadear(_botoes)


func _continuar() -> void:
	if carga or salvo.is_empty():
		return
	_descer(mundo, true)


## Sem save, salta direto para um planeta sorteado; com save, primeiro avisa que ele se perde.
func _novo() -> void:
	if carga:
		return
	if salvo.is_empty():
		_comecar_novo()
		return
	_lista.visible = false
	_confirma.visible = true
	var est := int(salvo.get("estudos", 0))
	_confirma_texto.text = "O jogo salvo em %s (%d estudo%s) será perdido.\nO planeta novo é sorteado." % [String(salvo.get("nome", mundo.nome)), est, "" if est == 1 else "s"]
	Estilo.encadear(_confirma.get_meta("botoes"))


## Os ajustes (doc §91) no lugar do menu; fechando, volta a ele, no botão Ajustes.
func _ajustes() -> void:
	if carga or ajustes:
		return
	_menu.visible = false
	ajustes = MenuAjustes.abrir(self)
	ajustes.fechou.connect(func() -> void:
		ajustes = null
		sol.shadow_enabled = Preferencias.valor("sombras") != "desligadas"
		_menu.visible = true
		Estilo.encadear(_botoes)
		_botoes[3].grab_focus.call_deferred())


## O arquivo da Terra (P4) no lugar do menu; fechando, volta a ele, no botão do arquivo.
func _arquivo() -> void:
	if carga or arquivo or ajustes:
		return
	_menu.visible = false
	arquivo = TelaArquivo.abrir(self)
	arquivo.pode_rever = true
	arquivo.rever_prologo.connect(_rever_prologo)
	arquivo.fechou.connect(func() -> void:
		arquivo = null
		_menu.visible = true
		Estilo.encadear(_botoes)
		_botoes[2].grab_focus.call_deferred())


func _fechar_confirma() -> void:
	_confirma.visible = false
	_lista.visible = true
	Estilo.encadear(_botoes)


## Um planeta novo, sorteado (nunca o mesmo bioma do que está na tela): o menu some e a página do relatório dele
## cobre a órbita (§228; antes, a nave saltava com um letreiro "NOVO DESTINO" e descia). O save de antes se perde (o
## Novo jogo avisou; o próximo planeta vem de uma partida que acabou).
func _comecar_novo() -> void:
	if carga or _saltando:
		return
	_saltando = true
	Salvo.apagar()
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	# os botões morrem já: um ✕ a mais (ou o mouse parado em cima de "Sair") no meio do salto não escolhe nada
	var todos: Array = _botoes + (_confirma.get_meta("botoes") as Array)
	for b: Button in todos:
		b.disabled = true
	var m := Mundo.sortear(mundo.bioma)
	# o prólogo em todo Novo jogo (relatório §288; na §280, só no primeiro); segurar ✕ pula
	if not "--foto-orbita" in _args:
		_prologo(m)
		return
	_descer(m, false)


## Do arquivo da Terra (a conversa, relatório §282): o prólogo de novo, com a Arca do capítulo de agora; no fim, o
## arquivo volta.
func _rever_prologo() -> void:
	if arquivo:
		arquivo.queue_free()
		arquivo = null
	_menu.visible = false
	var p := Prologo.new()
	p.name = "Prologo"
	p.inicio = self
	p.mundo = mundo
	p.rever = true
	p.acabou.connect(func() -> void:
		aplicar_planeta(mundo)
		_arquivo())
	add_child(p)


## O prólogo da Arca (`Prologo`); no fim, a página do relatório cobre a órbita, como sempre.
func _prologo(m: Mundo, fotografar := false) -> void:
	var tw := create_tween()
	tw.tween_property(_menu, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void: _menu.visible = false)
	var p := Prologo.new()
	p.name = "Prologo"
	p.inicio = self
	p.mundo = m
	p.fotografar = fotografar
	p.acabou.connect(func() -> void: _descer(m, false))
	add_child(p)


## Vai para o planeta `m`: o menu some e a página do relatório cobre a órbita enquanto o jogo carrega (§228).
func _descer(m: Mundo, continuar: bool) -> void:
	Mundo.atual = m
	Salvo.continuar = continuar
	var tw := create_tween()
	tw.tween_property(_menu, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void: _menu.visible = false)
	carga = Carga.new()
	carga.name = "Carga"
	carga.inicio = self
	add_child(carga)
	carga.comecar(continuar, "--foto-orbita" in _args)


func _input(ev: InputEvent) -> void:
	Botoes.observar(ev)  # o rodapé e os ajustes seguem o aparelho em uso (doc §99)


func _unhandled_input(ev: InputEvent) -> void:
	if carga or _menu == null or not _menu.visible:  # antes do menu montado (os bots vão direto ao jogo)
		return
	if (ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("menu")) and _confirma.visible:
		_fechar_confirma()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- fotos

func _fotografar() -> void:
	await _esperar(60)
	if "--sem-nave" in _args:  # o fundo das folhas da órbita (relatório §229): sem a nave, com e sem o menu
		nave.visible = false
		await _esperar(2)
		await foto("inicio_0_sem_nave")
		_menu.visible = false
		await _esperar(2)
		await foto("inicio_0_vazio")
		get_tree().quit()
		return
	await foto("inicio_1_orbita")
	if not salvo.is_empty():
		_novo()
		await _esperar(20)
		await foto("inicio_1_destino")
		_fechar_confirma()
		_descer(mundo, true)
	else:
		_comecar_novo()


## O prólogo da Arca (relatório §280): uma foto no meio de cada plano; fecha quando a página do relatório entra.
func _fotografar_prologo() -> void:
	await _esperar(30)
	_saltando = true
	_prologo(Mundo.sortear(mundo.bioma), true)
	var p := get_node("Prologo") as Prologo
	await p.acabou
	await _esperar(20)
	await foto("prologo_6_pagina")
	var certo := Historia.vista("prologo")
	print("PROLOGO FOTO " + ("OK" if certo else "ERRADO"))
	get_tree().quit(0 if certo else 1)


## (bot, relatório §288) O prólogo passa em todo Novo jogo, mesmo já visto, e segurar ✕ pula: um toque curto não
## pula, segurar 1 s pula. Fotografa a dica no começo e o anel pela metade.
func _pular_prologo() -> void:
	await _esperar(30)
	Historia.marcar("prologo")
	Botoes.controle = true
	Botoes.trocas += 1
	_comecar_novo()
	var p := get_node_or_null("Prologo") as Prologo
	var certo := p != null
	print("PULAR: o prólogo %s no Novo jogo já visto" % ("começou" if certo else "NÃO começou"))
	if not certo:
		get_tree().quit(1)
		return
	var acabou := [false]
	p.acabou.connect(func() -> void: acabou[0] = true)
	await get_tree().create_timer(2.5).timeout
	await foto("prologo_dica")
	# um toque curto (0,3 s) não pula
	Input.action_press("ui_accept")
	await get_tree().create_timer(0.3).timeout
	Input.action_release("ui_accept")
	await get_tree().create_timer(0.8).timeout
	var curto: bool = not acabou[0]
	print("PULAR: toque curto %s" % ("não pulou" if curto else "PULOU"))
	# segurar: no meio, o anel pela metade; com 1 s, pula
	Input.action_press("ui_accept")
	await get_tree().create_timer(0.5).timeout
	await foto("prologo_segurando")
	await get_tree().create_timer(0.9).timeout
	Input.action_release("ui_accept")
	var longo: bool = acabou[0]
	print("PULAR: segurando %s" % ("pulou" if longo else "NÃO pulou"))
	certo = curto and longo
	print("PULAR PROLOGO " + ("OK" if certo else "ERRADO"))
	get_tree().quit(0 if certo else 1)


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


## O arquivo da Terra (P4): o menu com o botão, o arquivo vazio e o arquivo com três partidas (`--foto-arquivo`).
func _fotografar_arquivo() -> void:
	await _esperar(40)
	await foto("arquivo_0_menu")
	# o mouse parado no "Arquivo da Terra" e o foco indo pelo controle até "Ajustes": só "Ajustes" destacado
	var parado := _botoes[2]
	var ev := InputEventMouseMotion.new()
	ev.position = parado.get_global_rect().get_center()
	ev.global_position = ev.position
	ev.relative = Vector2(1, 0)
	get_viewport().push_input(ev)
	await _esperar(2)
	_botoes[3].grab_focus()
	await _esperar(4)
	print("ARQUIVO FOTO: mouse parado no Arquivo: por cima %s, foco %s; o foco em Ajustes %s" % [parado.is_hovered(),
		parado.has_focus(), _botoes[3].has_focus()])
	await foto("arquivo_0b_mouse_parado")
	_arquivo()
	await _esperar(6)
	await foto("arquivo_1_vazio")
	arquivo.fechar()
	await _esperar(2)
	_arquivo_de_exemplo()
	_arquivo()
	arquivo.escolher(EnxameNo.COURACADO)
	await _esperar(6)
	await foto("arquivo_2_cheio")
	# as outras duas páginas (relatório §217): o vidro de raio do deserto e o projeto dele
	arquivo.trocar_aba(1)
	arquivo.escolher(["deserto", "vidro"])
	await _esperar(4)
	await foto("arquivo_3_lugares")
	arquivo.trocar_aba(2)
	arquivo.escolher(ArquivoTerra.projeto("vidro"))
	await _esperar(4)
	await foto("arquivo_4_projetos")
	# uma espécie desconhecida e um projeto fechado
	arquivo.escolher(ArquivoTerra.projeto("ovo"))
	await _esperar(4)
	await foto("arquivo_5_fechado")
	arquivo.trocar_aba(0)
	arquivo.escolher(EnxameNo.ZUMBIDOR)
	await _esperar(4)
	await foto("arquivo_6_desconhecida")
	# a conversa (relatório §282): o prólogo, que se revê daqui (com a dica do ✕, §288: já visto)
	arquivo.trocar_aba(3)
	arquivo.escolher("prologo")
	await _esperar(4)
	await foto("arquivo_7_conversa")
	Historia.marcar("prologo")
	Botoes.controle = true
	Botoes.trocas += 1
	arquivo.escolher("prologo")
	await _esperar(4)
	await foto("arquivo_8_conversa_dica")
	print("ARQUIVO FOTO OK")
	get_tree().quit()


## Um arquivo de três partidas, no dos bots, para a foto.
func _arquivo_de_exemplo() -> void:
	var d := ArquivoTerra.dados
	d["sondas"] = 3
	for e: int in [EnxameNo.CORREDOR, EnxameNo.CUSPIDOR, EnxameNo.RASTEJADOR, EnxameNo.COURACADO, EnxameNo.MATRIZ]:
		d["especies"][EnxameNo.NOMES[e]] = {"planeta": "Poeira" if e < 4 else "Vidro", "data": "2026-12-07"}
	d["lugares"] = {"nave": 4, "ossada": 2, "cristal": 3, "pedra": 1, "vidro": 1, "preso": 2, "colosso": 1}
	d["por_bioma"] = {"deserto": {"nave": 3, "ossada": 1, "cristal": 2, "vidro": 1, "colosso": 1},
		"gelo": {"nave": 1, "ossada": 1, "cristal": 1, "pedra": 1, "preso": 2}}
	d["projetos"] = ["casco", "pontos_fracos", "bateria", "tripe", "vidro", "preso"]
	d["planetas"] = [
		{"nome": "Poeira", "bioma": "deserto", "estudos": 3, "xp": 450, "venceu": false, "acabou": true},
		{"nome": "Vidro", "bioma": "gelo", "estudos": 9, "xp": 2600, "venceu": true, "acabou": true},
		{"nome": "Musgo", "bioma": "floresta", "estudos": 2, "xp": 300, "venceu": false, "acabou": false},
	]
	ArquivoTerra.gravar()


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
