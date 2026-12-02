extends Node3D
## A cena de teste da Etapa 0 (doc §22): o robô do Fagulha no chão do Terrain3D, com a base no meio, o enxame
## em C++ e hordas chegando (`HordaTeste`); a câmera, o tiro com a roda de armas e a tela mínima. Tudo é montado
## por código, como o `main.gd` do Fagulha. A bateria do robô usa o chão antigo, plano com blocos e rampas.
##
##   godot --path .                               joga (teclado e mouse ou DualSense; Esc solta o mouse)
##   godot --path . -- --horda=20000              a horda grande da tecla H com 20 mil (padrão 10 mil)
##   godot --path . -- --medir                    solta a horda grande na frente do robô, mede 60 s e fecha
##   godot --headless --path . -- --teste-robo    bateria do robô (`TesteRobo`), no chão de blocos: "ROBO OK"
##   godot --path . -- --foto                     insetos em volta do robô: salva tools/capturas/teste.png e fecha
##   godot --path . -- --caixas                   joga no chão de blocos, sem enxame
##   godot --path . -- --melhorias                o robô com todas as melhorias do Fagulha (radiador, asas...)

## Caixas de teste com o pé no chão: [centro (x, z), tamanho (x, y, z)]. O meio (x de -6 a 6, para -Z) fica
## livre, para a bateria andar e voar reto.
const BLOCOS := [
	[Vector2(-9.0, -8.0), Vector3(3.0, 0.3, 3.0)],  # degrau baixo: o robô sobe andando
	[Vector2(-9.0, -13.0), Vector3(3.0, 0.45, 3.0)],  # degrau no limite (Ajustes.DEGRAU é 0,48)
	[Vector2(-9.0, -19.0), Vector3(3.0, 1.2, 3.0)],  # alto demais para andar: só pulando
	[Vector2(14.0, -22.0), Vector3(8.0, 3.0, 8.0)],  # plataforma
	[Vector2(26.0, -48.0), Vector3(6.0, 12.0, 6.0)],  # torre, para pousar de cima e para a câmera bater
	[Vector2(-22.0, -60.0), Vector3(30.0, 5.0, 2.0)],  # muro comprido
]
## Rampas: [centro (x, z), comprimento, altura, largura, rumo em graus]. Sobem no sentido do rumo (0: para -Z).
const RAMPAS := [
	[Vector2(14.0, -13.0), 10.0, 3.0, 5.0, 0.0],  # sobe até a plataforma (17°)
	[Vector2(-20.0, -25.0), 7.0, 4.0, 5.0, 90.0],  # íngreme (30°), mas ainda dá para subir
]

var mapa: Mapa
var armadura: Armadura
var camera: CameraVoo
var tiro: Tiro
var roda: RodaArmas
var hud: HudTeste
var sons: Sons
var vibra: Vibra
var sol: DirectionalLight3D
var horda: HordaTeste
var _args: PackedStringArray
var _sem_janela := false
var _caixas := false  # o chão antigo de blocos e rampas, sem o enxame (a bateria do robô roda nele)


func _input(event: InputEvent) -> void:
	Botoes.observar(event)  # qual aparelho o jogador está usando: as imagens de botão acompanham


func _ready() -> void:
	_args = OS.get_cmdline_user_args()
	_sem_janela = DisplayServer.get_name() == "headless"
	var bateria := "--teste-robo" in _args
	var foto := "--foto" in _args
	Controles.configurar()
	Botoes.comecar()
	# o robô é desenhado entre dois passos da física (Armadura.pos_suave): sem o ajuste de tremor do motor
	Engine.physics_jitter_fix = 0.0
	# nada é lido nem gravado: a cena de teste não tem save
	Guardado.ativo = false
	Guardado.carregar()
	# as animações de espera mudam a pose de quem fica parado: na bateria e na foto ficam desligadas
	Espera.ligada = not (bateria or foto)
	Melhorias.tudo = "--melhorias" in _args
	Melhorias.achadas = []
	Melhorias.instaladas = []
	Arsenal.zerar()
	Arsenal.ligar_teste()  # todas as armas da roda e os lançadores cheios
	Corpo.zerar()
	_configurar_robo()
	_ambiente()
	_caixas = bateria or "--caixas" in _args
	if _caixas:
		_chao()
	else:
		_chao_terreno()
	_montar_robo()
	if not _caixas:
		_montar_enxame()
	if bateria:
		var t := TesteRobo.new()
		add_child(t)
		t.rodar(self)
	elif foto:
		_foto()
	elif not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## O robô como ele é no jogo do Fagulha (o robô pequeno do vale, `robo_v2`).
## O doc (§4) pede uma sonda de 2,6 m (porte 1,0), mas o modelo tem 1,2 m e o desenho dele (o balanço, as peças
## das melhorias) é medido nesse porte: com o porte 1,0 a colisão e a câmera ficam de 2,6 m e o corpo continua
## de 1,2 m. Crescer o robô pede uma passada no ArmaduraVisual e no MelhoriasVisual.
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


# ---------------------------------------------------------------- o chão de teste

## A altura do chão em (x, z): 0, ou o alto do bloco ou da rampa que estiver ali. O `Mapa` pergunta aqui.
func altura(x: float, z: float) -> float:
	var h := 0.0
	for b: Array in BLOCOS:
		var c: Vector2 = b[0]
		var t: Vector3 = b[1]
		if absf(x - c.x) <= t.x * 0.5 and absf(z - c.y) <= t.z * 0.5:
			h = maxf(h, t.y)
	for r: Array in RAMPAS:
		var local := _na_rampa(r, x, z)
		var comp: float = r[1]
		var larg: float = r[3]
		if absf(local.x) <= comp * 0.5 and absf(local.y) <= larg * 0.5:
			h = maxf(h, float(r[2]) * (local.x + comp * 0.5) / comp)
	return h


## O ponto (x, z) no referencial da rampa: x ao longo da subida (de -comp/2 embaixo a +comp/2 em cima), y de lado.
func _na_rampa(r: Array, x: float, z: float) -> Vector2:
	var c: Vector2 = r[0]
	var giro := _giro_rampa(r)
	var p := Basis(Vector3.UP, -giro) * Vector3(x - c.x, 0.0, z - c.y)
	return Vector2(p.x, p.z)


## A rampa é um `PrismMesh` com a aresta de cima à direita (+X local): girada para subir no rumo pedido.
func _giro_rampa(r: Array) -> float:
	return deg_to_rad(float(r[4])) + PI * 0.5


func _chao() -> void:
	mapa = Mapa.new()
	mapa.name = "Mapa"
	mapa.funcao_altura = altura
	add_child(mapa)
	var grade := _textura_grade()
	var mat_chao := _material(grade, Color(0.62, 0.55, 0.47))
	var mat_bloco := _material(grade, Color(0.6, 0.63, 0.68))
	# o chão: um plano grande para ver e uma caixa grossa para pisar (o topo em 0)
	var plano := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3000.0, 3000.0)
	plano.mesh = pm
	plano.material_override = mat_chao
	plano.name = "Chao"
	mapa.add_child(plano)
	var corpo := _corpo_terreno(mapa)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3000.0, 2.0, 3000.0)
	cs.shape = bs
	cs.position = Vector3(0.0, -1.0, 0.0)
	corpo.add_child(cs)
	for b: Array in BLOCOS:
		var c: Vector2 = b[0]
		var t: Vector3 = b[1]
		var bm := BoxMesh.new()
		bm.size = t
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mat_bloco
		mi.position = Vector3(c.x, t.y * 0.5, c.y)
		mapa.add_child(mi)
		var cb := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = t
		cb.shape = forma
		cb.position = mi.position
		_corpo_terreno(mapa).add_child(cb)
	for r: Array in RAMPAS:
		var c: Vector2 = r[0]
		var prisma := PrismMesh.new()
		prisma.size = Vector3(float(r[1]), float(r[2]), float(r[3]))
		prisma.left_to_right = 1.0  # a aresta de cima fica sobre a de baixo da direita: um calço
		var mi := MeshInstance3D.new()
		mi.mesh = prisma
		mi.material_override = mat_bloco
		mi.position = Vector3(c.x, float(r[2]) * 0.5, c.y)
		mi.rotation.y = _giro_rampa(r)
		mapa.add_child(mi)
		var cr := CollisionShape3D.new()
		cr.shape = prisma.create_convex_shape()
		var cr_corpo := _corpo_terreno(mapa)
		cr_corpo.transform = mi.transform
		cr_corpo.add_child(cr)


## Um corpo parado na camada 1 ("terreno"), filho de `pai`.
func _corpo_terreno(pai: Node) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	pai.add_child(corpo)
	return corpo


## Uma grade de teste: linha fina a cada metro e grossa a cada 4 m (a imagem cobre 4 m).
func _textura_grade() -> ImageTexture:
	var n := 128
	var img := Image.create_empty(n, n, true, Image.FORMAT_RGB8)
	img.fill(Color(1, 1, 1))
	var fina := Color(0.86, 0.86, 0.86)
	var grossa := Color(0.7, 0.7, 0.7)
	for i in n:
		for k in [0, 32, 64, 96]:
			img.set_pixel(k, i, fina)
			img.set_pixel(i, k, fina)
		for k in [0, 1, n - 1]:
			img.set_pixel(k, i, grossa)
			img.set_pixel(i, k, grossa)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _material(grade: Texture2D, cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = grade
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.25  # a imagem cobre 4 m
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


# ---------------------------------------------------------------- o robô, a câmera, o tiro e a tela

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
	var camada := CanvasLayer.new()
	camada.name = "Tela"
	add_child(camada)
	hud = HudTeste.new()
	hud.alvo = armadura
	camada.add_child(hud)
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


# ---------------------------------------------------------------- o enxame (Etapa 0)

## O chão da Etapa 0: o relevo do `TerrenoTeste` (o Terrain3D em si é montado pela `HordaTeste`, que também
## precisa da câmera). O robô nasce na base, a 12 m do módulo, de costas para ele.
func _chao_terreno() -> void:
	mapa = Mapa.new()
	mapa.name = "Mapa"
	mapa.funcao_altura = TerrenoTeste.altura
	mapa.spawn = Vector3(0.0, TerrenoTeste.altura(0.0, -12.0) + 0.1, -12.0)
	mapa.spawn_yaw = 0.0  # olhando para -Z, para fora da base
	add_child(mapa)


## O enxame (doc §20 e §22): o Terrain3D, o módulo, o muro, os insetos e as hordas. O tiro acha o enxame por
## `EnxameNo.atual`; os números vão para a tela por `HudTeste.linhas`.
func _montar_enxame() -> void:
	horda = HordaTeste.new()
	horda.name = "Horda"
	add_child(horda)
	horda.montar(self, armadura, camera.cam)
	if horda.enxame and horda.enxame.sim:
		horda.enxame.sim.definir_raio_robo(0.45)  # o robô de 1,2 m tem uns 0,9 m de largura


# ---------------------------------------------------------------- foto e mouse

## Espera o robô assentar e a câmera chegar, salva a tela em tools/capturas/teste.png e fecha.
func _foto() -> void:
	# uma turma de insetos a 18 m na frente do robô: dentro do raio em que eles largam o caminho e vêm nele
	var sim: Object = horda.enxame.sim if horda and horda.enxame else null
	if sim:
		horda.automatico = false
		sim.soltar(1500, mapa.spawn + Vector3(0.0, 0.0, -20.0), 8.0, 0)
	for i in 140:
		await get_tree().process_frame
	# uns tiros e um estouro para conferir que acertam os insetos (o `Tiro` conta)
	for i in 8:
		tiro.call("_disparar")
		for k in 4:
			await get_tree().process_frame
	tiro.call("_estouro", mapa.spawn + Vector3(3.0, 0.0, -6.0), 3.0, 3.0)
	for i in 20:
		await get_tree().process_frame
	if sim:
		print("FOTO enxame: vivos %d, mortos %d, tiros que acertaram %d, mortos no estouro %d" % [sim.vivos(), sim.mortos(), tiro.insetos_acertados, tiro.insetos_mortos])
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var pasta := ProjectSettings.globalize_path("res://tools/capturas")
	DirAccess.make_dir_recursive_absolute(pasta)
	var caminho := pasta.path_join("teste.png")
	var erro := img.save_png(caminho)
	print("FOTO %s (%dx%d) %s" % [caminho, img.get_width(), img.get_height(), "ok" if erro == OK else "erro %d" % erro])
	fechar(0 if erro == OK else 1)


## Fecha o jogo com `codigo`, calando os sons antes: fechando com um som tocando, a Godot avisa na saída que
## ele vazou (o áudio só solta o que tocava no passo seguinte dele).
func fechar(codigo: int) -> void:
	for tipo in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for p in get_tree().root.find_children("*", tipo, true, false):
			p.call("stop")
			p.queue_free()
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(codigo)


func _unhandled_input(event: InputEvent) -> void:
	if _sem_janela or "--foto" in _args or "--teste-robo" in _args:
		return
	# Esc solta o mouse; um clique na janela prende de novo
	if event.is_action_pressed("menu"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
