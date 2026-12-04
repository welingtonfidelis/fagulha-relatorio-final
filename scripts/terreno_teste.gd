class_name TerrenoTeste
extends RefCounted
## O chão (doc §14.1 e §22): 512 m de lado no Terrain3D, com a base plana no meio. O relevo e as cores são do
## planeta (`Mundo.atual`, doc §30); sem ele, o relevo de sempre. O mesmo relevo vai para o Terrain3D (desenho e
## colisão), para o `Mapa` (altura do robô) e para o enxame (grade de alturas), todos pela função `altura`.

const LADO := 512.0
const ORIGEM := -256.0
const PASSO := 1.0  # metros entre vértices do Terrain3D
const BASE_RAIO := 45.0  # a clareira plana da base

static var terreno: Node3D
## O relevo e as cores calculados antes (`preparar`, numa thread, durante a descida): [mundo, alt, cor].
static var _pronto: Array = []
static var _tarefa := -1


static func mundo() -> Mundo:
	if Mundo.atual == null:
		Mundo.atual = Mundo.padrao()
	return Mundo.atual


static func altura(x: float, z: float) -> float:
	return mundo().altura(x, z)


## Calcula as imagens de altura e de cor do `Mundo.atual` numa thread (a descida chama). `montar` espera por ela.
static func preparar() -> void:
	var m := mundo()
	if _tarefa >= 0 or (not _pronto.is_empty() and _pronto[0] == m):
		return
	_pronto = []
	_tarefa = WorkerThreadPool.add_task(func() -> void: _pronto = _calcular(m), false, "relevo")


static func _calcular(m: Mundo) -> Array:
	var n := int(LADO / PASSO)
	var alt := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var cor := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for j in n:
		for i in n:
			hs[j * n + i] = m.altura(ORIGEM + i * PASSO, ORIGEM + j * PASSO)
	for j in n:
		for i in n:
			var h := hs[j * n + i]
			alt.set_pixel(i, j, Color(h, 0, 0, 1))
			var e := hs[j * n + mini(i + 1, n - 1)] - hs[j * n + maxi(i - 1, 0)]
			var s := hs[mini(j + 1, n - 1) * n + i] - hs[maxi(j - 1, 0) * n + i]
			var ny := 1.0 / sqrt(1.0 + (e * e + s * s) / (4.0 * PASSO * PASSO))
			var c := m.cor(ORIGEM + i * PASSO, ORIGEM + j * PASSO, h, ny)
			cor.set_pixel(i, j, Color(c.r, c.g, c.b, 0.85))
	return [m, alt, cor]


## Monta o Terrain3D com colisão própria (camada 1, "terreno"). Devolve o nó, ou null se a extensão faltar.
static func montar(pai: Node3D, camera: Camera3D) -> Node3D:
	if not ClassDB.class_exists("Terrain3D"):
		push_error("TerrenoTeste: o Terrain3D não carregou (addons/terrain_3d)")
		return null
	var t0 := Time.get_ticks_msec()
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
	if _pronto.is_empty() or _pronto[0] != mundo():
		_pronto = _calcular(mundo())
	var alt: Image = _pronto[1]
	var cor: Image = _pronto[2]
	var t := ClassDB.instantiate("Terrain3D") as Node3D
	t.name = "Terrain3D"
	t.set("vertex_spacing", PASSO)
	# as texturas são feitas aqui, sem arquivo: liberar as do editor só avisa (como no exemplo do próprio Terrain3D)
	t.set("free_editor_textures", false)
	pai.add_child(t)
	t.set("region_size", 256)
	t.set("collision_mode", 3)  # colisão do mapa todo, já no jogo
	t.set("collision_layer", 1)
	var mat: Object = t.get("material")
	mat.set("world_background", 0)
	mat.set("auto_shader_enabled", false)
	var branco := Image.create_empty(64, 64, true, Image.FORMAT_RGBA8)
	branco.fill(Color(1, 1, 1, 0.6))
	branco.generate_mipmaps()
	var liso := Image.create_empty(64, 64, true, Image.FORMAT_RGBA8)
	liso.fill(Color(0.5, 0.5, 1.0, 0.9))
	liso.generate_mipmaps()
	var ta: Object = ClassDB.instantiate("Terrain3DTextureAsset")
	ta.set("name", "Chao")
	ta.set("albedo_texture", ImageTexture.create_from_image(branco))
	ta.set("normal_texture", ImageTexture.create_from_image(liso))
	t.get("assets").call("set_texture_asset", 0, ta)
	t.get("data").call("import_images", [alt, null, cor], Vector3(ORIGEM, 0, ORIGEM), 0.0, 1.0)
	if camera:
		t.call("set_camera", camera)
	terreno = t
	print("TERRENO: Terrain3D de %d m montado em %d ms" % [int(LADO), Time.get_ticks_msec() - t0])
	return t
