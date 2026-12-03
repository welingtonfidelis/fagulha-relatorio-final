extends CenaRobo
## A cena de teste da Etapa 0 (doc §22): o robô do Fagulha no chão do Terrain3D, com a base no meio, o enxame
## em C++ e hordas chegando (`HordaTeste`); a câmera, o tiro com a roda de armas e a tela mínima. Tudo é montado
## por código, como o `main.gd` do Fagulha. A bateria do robô usa o chão antigo, plano com blocos e rampas.
##
## O jogo de verdade é a cena `jogo.tscn` (Etapa 1); ela passa para esta quando vê uma das opções abaixo.
##   godot --path . -- --teste                    joga esta cena (teclado e mouse ou DualSense; Esc solta o mouse)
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

var horda: HordaTeste
var _caixas := false  # o chão antigo de blocos e rampas, sem o enxame (a bateria do robô roda nele)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var bateria := "--teste-robo" in args
	var fotografar := "--foto" in args
	_preparar(not (bateria or fotografar))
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
	elif fotografar:
		_foto()
	elif not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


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
		sim.soltar(22, mapa.spawn + Vector3(0.0, 0.0, -20.0), 8.0, EnxameNo.CORREDOR)
		sim.soltar(12, mapa.spawn + Vector3(-6.0, 0.0, -18.0), 5.0, EnxameNo.RASTEJADOR)
		sim.soltar(6, mapa.spawn + Vector3(6.0, 0.0, -22.0), 4.0, EnxameNo.FERRAO)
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
	var caminho: String = await foto("teste")
	fechar(0 if caminho != "" else 1)


func _unhandled_input(event: InputEvent) -> void:
	if _sem_janela or "--foto" in _args or "--teste-robo" in _args:
		return
	_prender_mouse(event)
