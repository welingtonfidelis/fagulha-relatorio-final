class_name TerrenoTeste
extends RefCounted
## O chão da Etapa 0 (doc §14.1 e §22): 512 m de lado no Terrain3D, com a base plana no meio e morros em
## volta. O mesmo relevo vai para o Terrain3D (desenho e colisão), para o `Mapa` (altura do robô) e para o
## enxame (grade de alturas), todos pela função `altura`.

const LADO := 512.0
const ORIGEM := -256.0
const PASSO := 1.0  # metros entre vértices do Terrain3D
const BASE_RAIO := 45.0  # a clareira plana da base

static var _ruido: FastNoiseLite
static var terreno: Node3D


static func altura(x: float, z: float) -> float:
	if _ruido == null:
		_ruido = FastNoiseLite.new()
		_ruido.seed = 7
		_ruido.frequency = 0.012
		_ruido.fractal_octaves = 4
	var d := Vector2(x, z).length()
	# Fora da base o chão sobe em morros; perto da borda, paredões.
	var morros := (_ruido.get_noise_2d(x, z) * 0.5 + 0.5) * 16.0 + 3.0 * sin(x * 0.021) * cos(z * 0.017)
	var sobe := smoothstep(BASE_RAIO, BASE_RAIO + 60.0, d)
	var borda := smoothstep(LADO * 0.5 - 40.0, LADO * 0.5 - 5.0, maxf(absf(x), absf(z))) * 30.0
	return morros * sobe + borda


## Monta o Terrain3D com colisão própria (camada 1, "terreno"). Devolve o nó, ou null se a extensão faltar.
static func montar(pai: Node3D, camera: Camera3D) -> Node3D:
	if not ClassDB.class_exists("Terrain3D"):
		push_error("TerrenoTeste: o Terrain3D não carregou (addons/terrain_3d)")
		return null
	var t0 := Time.get_ticks_msec()
	var n := int(LADO / PASSO)
	var alt := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var cor := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for j in n:
		for i in n:
			hs[j * n + i] = altura(ORIGEM + i * PASSO, ORIGEM + j * PASSO)
	for j in n:
		for i in n:
			var h := hs[j * n + i]
			alt.set_pixel(i, j, Color(h, 0, 0, 1))
			var e := hs[j * n + mini(i + 1, n - 1)] - hs[j * n + maxi(i - 1, 0)]
			var s := hs[mini(j + 1, n - 1) * n + i] - hs[maxi(j - 1, 0) * n + i]
			var ny := 1.0 / sqrt(1.0 + (e * e + s * s) / (4.0 * PASSO * PASSO))
			# Poeira ocre no plano, rocha escura nas encostas, ferrugem no fundo dos vales.
			var c := Color(0.46, 0.33, 0.2)
			c = c.lerp(Color(0.36, 0.2, 0.13), 1.0 - smoothstep(0.5, 6.0, h))
			c = c.lerp(Color(0.15, 0.12, 0.11), smoothstep(0.9, 0.7, ny))
			cor.set_pixel(i, j, Color(c.r, c.g, c.b, 0.85))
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
