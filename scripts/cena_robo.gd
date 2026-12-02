class_name CenaRobo
extends Node3D
## O que a cena de teste (`teste.gd`) e o jogo (`jogo/jogo.gd`) montam igual: o robô do Fagulha, a câmera, o
## tiro com a roda de armas, a tela mínima, os sons, a vibração, o céu e o sol. Quem herda monta o chão (o
## `mapa`) antes de chamar `_montar_robo`.

var mapa: Mapa
var armadura: Armadura
var camera: CameraVoo
var tiro: Tiro
var roda: RodaArmas
var hud: HudTeste
var tela: CanvasLayer
var sons: Sons
var vibra: Vibra
var sol: DirectionalLight3D
var _args: PackedStringArray
var _sem_janela := false


func _input(event: InputEvent) -> void:
	Botoes.observar(event)  # qual aparelho o jogador está usando: as imagens de botão acompanham


## O começo comum: controles, figuras dos botões, nada de save do Fagulha, as armas de teste e o robô pequeno.
func _preparar(espera: bool) -> void:
	_args = OS.get_cmdline_user_args()
	_sem_janela = DisplayServer.get_name() == "headless"
	Controles.configurar()
	Botoes.comecar()
	# o robô é desenhado entre dois passos da física (Armadura.pos_suave): sem o ajuste de tremor do motor
	Engine.physics_jitter_fix = 0.0
	# o save do Fagulha não vale aqui
	Guardado.ativo = false
	Guardado.carregar()
	# as animações de espera mudam a pose de quem fica parado: nas baterias e fotos ficam desligadas
	Espera.ligada = espera
	Melhorias.tudo = "--melhorias" in _args
	Melhorias.achadas = []
	Melhorias.instaladas = []
	Arsenal.zerar()
	Arsenal.ligar_teste()  # todas as armas da roda e os lançadores cheios
	Corpo.zerar()
	_configurar_robo()


## O robô como ele é no jogo do Fagulha (o robô pequeno do vale, `robo_v2`), com 1,2 m.
## O doc (§4) chegou a pedir 2,6 m (porte 1,0), mas o modelo e o desenho dele (o balanço, as peças das
## melhorias) são medidos neste porte. Crescer o robô pede uma passada no ArmaduraVisual e no MelhoriasVisual.
func _configurar_robo() -> void:
	Armadura.porte = 0.48
	Armadura.vel_chao = 0.7
	Armadura.vel_andar = 3.0
	Armadura.vel_correr = 7.5
	ArmaduraVisual.MODELO = "res://assets/vale/robo_v2.glb"
	ArmaduraVisual.toon = false  # o estilo pintado do vale depende dos shaders da ilha, que não vieram


func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var ceu := ProceduralSkyMaterial.new()
	# um céu de planeta estranho, mas simples: alto cinza-azulado, horizonte de poeira quente
	ceu.sky_top_color = Color(0.24, 0.3, 0.42)
	ceu.sky_horizon_color = Color(0.74, 0.66, 0.56)
	ceu.ground_horizon_color = Color(0.74, 0.66, 0.56)
	ceu.ground_bottom_color = Color(0.25, 0.22, 0.2)
	ceu.sky_curve = 0.14
	ceu.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = ceu
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true  # névoa leve: some o fim do chão
	env.fog_light_color = Color(0.72, 0.65, 0.57)
	env.fog_density = 0.0025
	env.fog_aerial_perspective = 0.5
	env.fog_sky_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.03
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-38.0, 35.0, 0.0)  # por trás e à direita de quem olha para -Z
	sol.light_color = Color(1.0, 0.92, 0.8)
	sol.light_energy = 1.6
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sol.directional_shadow_max_distance = 250.0
	sol.directional_shadow_blend_splits = true
	add_child(sol)


func _montar_robo() -> void:
	armadura = Armadura.new()
	armadura.name = "Armadura"
	armadura.ilha = mapa
	add_child(armadura)
	armadura.ponto_inicio = mapa.spawn
	armadura.yaw_inicio = mapa.spawn_yaw
	armadura.global_position = mapa.spawn
	camera = CameraVoo.new()
	camera.name = "Camera"
	camera.alvo = armadura
	camera.ilha = mapa
	camera.yaw = mapa.spawn_yaw
	add_child(camera)
	armadura.camera = camera
	tela = CanvasLayer.new()
	tela.name = "Tela"
	add_child(tela)
	hud = HudTeste.new()
	hud.alvo = armadura
	tela.add_child(hud)
	sons = Sons.new()
	sons.armadura = armadura
	add_child(sons)
	sons.iniciar()
	vibra = Vibra.new()
	vibra.armadura = armadura
	add_child(vibra)
	vibra.iniciar()
	tiro = Tiro.new()
	tiro.name = "Tiro"
	tiro.armadura = armadura
	tiro.hud = hud
	add_child(tiro)
	hud.tiro = tiro
	roda = RodaArmas.new()
	roda.name = "RodaArmas"
	roda.armadura = armadura
	roda.hud = hud
	add_child(roda)
	tiro.disparou.connect(sons.ao_atirar)
	tiro.disparou.connect(vibra.ao_atirar)
	# o mergulho com impacto: no Fagulha, as máquinas perto levavam o tranco (`levar_impacto`)
	armadura.golpe_chao.connect(func(onde: Vector3) -> void: get_tree().call_group("maquinas", "levar_impacto", onde))


## Fecha o jogo com `codigo`, calando os sons antes: fechando com um som tocando, a Godot avisa na saída que
## ele vazou (o áudio só solta o que tocava no passo seguinte dele).
func fechar(codigo: int) -> void:
	for tipo in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for p in get_tree().root.find_children("*", tipo, true, false):
			p.call("stop")
			p.queue_free()
	await get_tree().create_timer(0.3, true, false, true).timeout
	get_tree().quit(codigo)


## Salva a tela em tools/capturas/<nome>.png (no editor) ou em user://capturas (numa build). Devolve o caminho.
func foto(nome: String) -> String:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var pasta := "user://capturas"
	if OS.has_feature("editor"):
		pasta = "res://tools/capturas"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta))
	var caminho := ProjectSettings.globalize_path(pasta.path_join(nome + ".png"))
	var erro := img.save_png(caminho)
	print("FOTO %s (%dx%d) %s" % [caminho, img.get_width(), img.get_height(), "ok" if erro == OK else "erro %d" % erro])
	return caminho if erro == OK else ""


## Esc solta o mouse; um clique na janela prende de novo. Quem herda decide quando isso vale.
func _prender_mouse(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
