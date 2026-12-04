class_name TerrenoTeste
extends RefCounted
## O chão (doc §14.1, §22 e §31): 1 km de lado no Terrain3D, com a base plana no meio e a serra em volta. O relevo
## e as cores são do planeta (`Mundo.atual`, doc §30); sem ele, o relevo de sempre. O mesmo relevo vai para o
## Terrain3D (desenho e colisão), para o `Mapa` (altura do robô, pela função `altura`) e para o enxame e a base
## (pela `altura_rapida`, que lê a grade já calculada).

const LADO := 1024.0
const ORIGEM := -512.0
const PASSO := 1.0  # metros entre vértices do Terrain3D
const BASE_RAIO := 45.0  # a clareira plana da base

static var terreno: Node3D
## O relevo e as cores calculados antes (`preparar`, numa thread, durante a descida): [mundo, alt, cor].
static var _pronto: Array = []
static var _tarefa := -1
## As alturas do Terrain3D (um ponto por metro) do mundo em `_hs_mundo`, para a `altura_rapida`.
static var _hs := PackedFloat32Array()
static var _hs_mundo: Mundo


static func mundo() -> Mundo:
	if Mundo.atual == null:
		Mundo.atual = Mundo.padrao()
	return Mundo.atual


static func altura(x: float, z: float) -> float:
	return mundo().altura(x, z)


## A altura lida da grade do Terrain3D (bilinear): bem mais rápida que a `altura`, para quem pergunta o mapa todo
## (o enxame, a base, os lagos). Fora da grade, ou antes dela, pergunta ao relevo.
static func altura_rapida(x: float, z: float) -> float:
	if _hs_mundo != mundo():
		return altura(x, z)
	var n := int(LADO / PASSO)
	var fx := (x - ORIGEM) / PASSO
	var fz := (z - ORIGEM) / PASSO
	var i := floori(fx)
	var j := floori(fz)
	if i < 0 or j < 0 or i >= n - 1 or j >= n - 1:
		return altura(x, z)
	var tx := fx - i
	var tz := fz - j
	var a := lerpf(_hs[j * n + i], _hs[j * n + i + 1], tx)
	var b := lerpf(_hs[(j + 1) * n + i], _hs[(j + 1) * n + i + 1], tx)
	return lerpf(a, b, tz)


## Calcula as imagens de altura e de cor do `Mundo.atual` numa thread (a descida chama). `montar` espera por ela.
static func preparar() -> void:
	var m := mundo()
	if _tarefa >= 0 or (not _pronto.is_empty() and _pronto[0] == m):
		return
	_pronto = []
	_tarefa = WorkerThreadPool.add_task(func() -> void: _pronto = _calcular(m), false, "relevo")
	Longe.preparar(m)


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
	return [m, alt, cor, hs]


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
	_hs = _pronto[3]
	_hs_mundo = mundo()
	var t := ClassDB.instantiate("Terrain3D") as Node3D
	t.name = "Terrain3D"
	t.set("vertex_spacing", PASSO)
	# as texturas são feitas aqui, sem arquivo: liberar as do editor só avisa (como no exemplo do próprio Terrain3D)
	t.set("free_editor_textures", false)
	pai.add_child(t)
	t.set("region_size", 512)
	t.set("collision_mode", 3)  # colisão do mapa todo, já no jogo
	t.set("collision_layer", 1)
	var mat: Object = t.get("material")
	mat.set("world_background", 0)
	_texturas(t, mat)
	t.get("data").call("import_images", [alt, _controle(alt.get_width()), cor], Vector3(ORIGEM, 0, ORIGEM), 0.0, 1.0)
	if camera:
		t.call("set_camera", camera)
	terreno = t
	print("TERRENO: Terrain3D de %d m montado em %d ms" % [int(LADO), Time.get_ticks_msec() - t0])
	return t


## O mapa de controle do Terrain3D com só o bit do autoshader ligado em todo ponto: a textura do chão e a da rocha se
## misturam sozinhas pela inclinação. O controle é um inteiro de 32 bits guardado num float (bit 0 = auto).
static func _controle(n: int) -> Image:
	var b := PackedByteArray([1, 0, 0, 0])
	while b.size() < n * n * 4:
		b.append_array(b)
	b.resize(n * n * 4)
	return Image.create_from_data(n, n, false, Image.FORMAT_RF, b)


## As texturas do chão (doc §31, feitas por `tools/texturas_chao.gd`): o grão no plano e a rocha nas encostas, que
## o autoshader do Terrain3D mistura pela inclinação (no autoshader, o "overlay" é o plano e a "base", a encosta).
## Por cima, a cor do bioma (o mapa de cor) e manchas grandes de variação. Sem os arquivos, um branco liso.
static func _texturas(t: Node3D, mat: Object) -> void:
	var lista := [["Grao", "grao", 0.18], ["Rocha", "rocha", 0.06]]
	for k in lista.size():
		var d: Array = lista[k]
		var ta: Object = ClassDB.instantiate("Terrain3DTextureAsset")
		ta.set("name", d[0])
		var alb := "res://assets/chao/%s_albedo.png" % d[1]
		var nor := "res://assets/chao/%s_normal.png" % d[1]
		if ResourceLoader.exists(alb) and ResourceLoader.exists(nor):
			ta.set("albedo_texture", load(alb))
			ta.set("normal_texture", load(nor))
		else:
			ta.set("albedo_texture", _liso(Color(1, 1, 1, 0.6)))
			ta.set("normal_texture", _liso(Color(0.5, 0.5, 1.0, 0.9)))
		ta.set("uv_scale", d[2])
		ta.set("detiling_rotation", 0.25)
		ta.set("detiling_shift", 0.35)
		t.get("assets").call("set_texture_asset", k, ta)
	mat.set("auto_shader_enabled", true)
	mat.call("set_shader_param", "auto_base_texture", 1)
	mat.call("set_shader_param", "auto_overlay_texture", 0)
	mat.call("set_shader_param", "auto_slope", 2.2)
	mat.call("set_shader_param", "blend_sharpness", 0.75)
	var manchas := NoiseTexture2D.new()
	manchas.width = 256
	manchas.height = 256
	manchas.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.seed = mundo().semente
	manchas.noise = fn
	mat.call("set_shader_param", "noise_texture", manchas)
	mat.call("set_shader_param", "macro_variation_enabled", true)
	mat.call("set_shader_param", "macro_variation1", Color(0.92, 0.9, 0.88))
	mat.call("set_shader_param", "macro_variation2", Color(1.0, 0.97, 0.95))


static func _liso(c: Color) -> ImageTexture:
	var img := Image.create_empty(64, 64, true, Image.FORMAT_RGBA8)
	img.fill(c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
