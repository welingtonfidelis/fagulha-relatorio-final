extends SceneTree
## As texturas do chão (doc §31), feitas por código, sem nada baixado:
##   godot --headless --path . -s tools/texturas_chao.gd
## Grava em assets/chao/, no formato do Terrain3D (512 x 512, todas iguais):
## - grao_albedo.png: o chão plano, quase branco (o mapa de cor do bioma pinta por cima), com grão fino e pedrinhas;
##   a altura vai no alfa;
## - grao_normal.png: a normal (OpenGL, verde para cima) e, no alfa, a aspereza;
## - rocha_albedo.png e rocha_normal.png: a rocha das encostas, em camadas, com rachaduras.
## Tudo repete sem emenda (o ruído é o "seamless" da Godot).

const N := 512
const PASTA := "res://assets/chao/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	_grao()
	_rocha()
	print("TEXTURAS OK")
	quit()


func _ruido(semente: int, freq: float, oitavas := 4, tipo := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = semente
	n.noise_type = tipo
	n.frequency = freq
	n.fractal_octaves = oitavas
	return n


## Os valores de um ruído que repete sem emenda, de 0 a 1.
func _mapa(n: FastNoiseLite) -> PackedFloat32Array:
	var img := n.get_seamless_image(N, N, false, false, 0.1, true)
	img.convert(Image.FORMAT_RF)
	return img.get_data().to_float32_array()


func _grao() -> void:
	var fino := _mapa(_ruido(1, 0.09, 3))
	var medio := _mapa(_ruido(2, 0.012, 4))
	# as pedrinhas: a distância ao ponto mais perto de cada célula, e um tom por célula
	var cel := _ruido(3, 0.035, 1, FastNoiseLite.TYPE_CELLULAR)
	cel.fractal_type = FastNoiseLite.FRACTAL_NONE
	cel.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	cel.cellular_jitter = 0.9
	var dist := _mapa(cel)
	cel.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	var tom := _mapa(cel)
	var hs := PackedFloat32Array()
	hs.resize(N * N)
	var alb := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for k in N * N:
		var raio := 0.12 + 0.12 * tom[k]
		# a borda torta (o ruído fino mexe na distância) e o topo achatado: pedrinha, não bolha
		var d := dist[k] * (1.0 + 0.7 * (fino[k] - 0.5) + 0.4 * (medio[k] - 0.5))
		var pedra := pow(maxf(0.0, 1.0 - pow(d / raio, 2.0)), 0.35)
		var tem := 1.0 if tom[k] > 0.6 else 0.0  # nem toda célula tem pedrinha
		pedra *= tem
		var h := 0.42 * pedra + 0.3 * medio[k] + 0.12 * fino[k]
		hs[k] = h
		var v := 0.9 + 0.09 * (medio[k] - 0.5) + 0.07 * (fino[k] - 0.5)
		# a pedrinha tem tom próprio, e a borda dela é mais escura (a sombra no chão)
		var borda := smoothstep(0.0, 0.25, pedra) * (1.0 - smoothstep(0.25, 0.7, pedra)) * tem
		v = lerpf(v, v * (0.9 + 0.25 * (tom[k] - 0.6)), smoothstep(0.15, 0.5, pedra)) - 0.06 * borda
		alb.set_pixel(k % N, k / N, Color(v, v * 0.985, v * 0.97, clampf(h * 1.6, 0.0, 1.0)))
	_gravar(alb, "grao_albedo")
	_gravar(_normal(hs, 2.2, func(k: int) -> float: return 0.92 - 0.2 * clampf(hs[k] * 2.0, 0.0, 1.0)), "grao_normal")


func _rocha() -> void:
	var torce := _mapa(_ruido(11, 0.006, 3))
	var medio := _mapa(_ruido(12, 0.02, 4))
	var fino := _mapa(_ruido(13, 0.1, 3))
	var cel := _ruido(14, 0.02, 1, FastNoiseLite.TYPE_CELLULAR)
	cel.fractal_type = FastNoiseLite.FRACTAL_NONE
	cel.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var racha := _mapa(cel)
	var hs := PackedFloat32Array()
	hs.resize(N * N)
	var alb := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for k in N * N:
		var y := float(k / N) / N
		# camadas deitadas, entortadas pelo ruído (12 voltas inteiras: repete sem emenda)
		var camada := 0.5 + 0.5 * sin(TAU * (y * 12.0 + 1.4 * torce[k]))
		var degrau := smoothstep(0.35, 0.65, camada)
		var fenda := 1.0 - smoothstep(0.0, 0.08, racha[k])
		var h := 0.35 * degrau + 0.35 * medio[k] + 0.12 * fino[k] - 0.2 * fenda
		hs[k] = h
		var v := 0.84 + 0.1 * (degrau - 0.5) + 0.08 * (medio[k] - 0.5) + 0.05 * (fino[k] - 0.5) - 0.16 * fenda
		alb.set_pixel(k % N, k / N, Color(v, v * 0.97, v * 0.95, clampf(0.3 + h, 0.0, 1.0)))
	_gravar(alb, "rocha_albedo")
	_gravar(_normal(hs, 4.5, func(k: int) -> float: return 0.78 + 0.15 * fino[k]), "rocha_normal")


## A normal (OpenGL: verde para cima) tirada da altura, que repete nas bordas; a aspereza vai no alfa.
func _normal(hs: PackedFloat32Array, forca: float, aspereza: Callable) -> Image:
	var img := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for j in N:
		for i in N:
			var dx := hs[j * N + (i + 1) % N] - hs[j * N + (i + N - 1) % N]
			var dy := hs[((j + 1) % N) * N + i] - hs[((j + N - 1) % N) * N + i]
			var n := Vector3(-dx * forca, dy * forca, 1.0).normalized()
			img.set_pixel(i, j, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, float(aspereza.call(j * N + i))))
	return img


func _gravar(img: Image, nome: String) -> void:
	var caminho := ProjectSettings.globalize_path(PASTA + nome + ".png")
	print("%s %s" % [caminho, "ok" if img.save_png(caminho) == OK else "erro"])
