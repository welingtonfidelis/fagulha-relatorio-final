class_name TerrenoTeste
extends RefCounted
## O chão (doc §14.1, §22 e §31): 1 km de lado no Terrain3D, com a base plana no meio e a serra em volta. O relevo
## e as cores são do planeta (`Mundo.atual`, doc §30); sem ele, o relevo de sempre. O mesmo relevo vai para o
## Terrain3D (desenho e colisão), para quem pergunta a altura de um ponto (a função `altura`) e para o enxame e a
## base (pela `altura_rapida`, que lê a grade já calculada).

const LADO := 2048.0  # o mapa de 2 km (doc §37); a grade da base e a do enxame ficam em 1,44 km (`Base.LADO`)
const ORIGEM := -1024.0
const PASSO := 1.0  # metros entre vértices do Terrain3D
const BASE_RAIO := 45.0  # a clareira plana da base

static var terreno: Node3D
## O relevo e as cores calculados antes (`preparar`, numa thread, durante a descida): [mundo, alt, cor].
static var _pronto: Array = []
static var _tarefa: Thread
## Quanto do relevo a thread já calculou (0 a 1), só para mostrar (a página da carga, relatório §228).
static var feito := 0.0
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
## A altura do mapa numa textura (meio float, 1 m), para o que o shader deita no relevo: o vento rente ao chão
## (relatório §245). O texel `i` é o vértice `ORIGEM + i`: o shader lê com a origem meio passo antes.
static var _tex_altura: Texture2D
static var _tex_altura_mundo: Mundo


static func textura_altura() -> Texture2D:
	if _tex_altura != null and _tex_altura_mundo == _hs_mundo:
		return _tex_altura
	if _hs.is_empty():
		return null
	var n := int(LADO / PASSO)
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RF, _hs.to_byte_array())
	img.convert(Image.FORMAT_RH)
	_tex_altura = ImageTexture.create_from_image(img)
	_tex_altura_mundo = _hs_mundo
	return _tex_altura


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


## Na saída (um teste que acaba na descida, antes do pouso): espera a thread do relevo, para ela não vazar.
static func esperar() -> void:
	if _tarefa != null:
		_tarefa.wait_to_finish()
		_tarefa = null


## O relevo da thread já está pronto (ou não há thread): a carga (§228) espera por isto antes de montar o jogo, com
## a página andando, em vez de a montagem esperar parada.
static func preparado() -> bool:
	return _tarefa == null or not _tarefa.is_alive()


## Calcula as imagens de altura e de cor do `Mundo.atual` numa thread (a carga chama). `montar` espera por ela.
static func preparar() -> void:
	var m := mundo()
	if _tarefa != null or (not _pronto.is_empty() and _pronto[0] == m):
		feito = 1.0
		return
	_pronto = []
	feito = 0.0
	# uma thread só: o GDScript não ganhou nada repartindo as linhas pelo pool (doc §37). Prioridade normal desde a
	# §228: a descida precisava da linha principal livre; a página da carga não, e a espera é o relevo
	_tarefa = Thread.new()
	_tarefa.start(func() -> void: _pronto = _calcular(m), Thread.PRIORITY_NORMAL)
	Longe.preparar(m)


static var fendas_furos := 0  # (os pontos furados nas fendas, para o log)


## O relevo e as cores do mapa todo (doc §37). Com 2 km de lado são 4 milhões de pontos, e o GDScript não fica mais
## rápido em várias threads. Então perto da base (a `FINO` metros) cada metro é calculado; fora, um ponto a cada 2 m
## e os do meio pela média dos vizinhos. São 1,4 milhão de cálculos em vez de 4.
const FINO := 320.0

static func _calcular(m: Mundo) -> Array:
	var n := int(LADO / PASSO)
	var f0 := int((-FINO - ORIGEM) / PASSO)
	var f1 := int((FINO - ORIGEM) / PASSO)
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for j in n:
		var z := ORIGEM + j * PASSO
		for i: int in _colunas(j, n, f0, f1):
			hs[j * n + i] = m.altura(ORIGEM + i * PASSO, z)
		feito = 0.5 * j / n
	for j in n:
		_preencher(hs, n, j, f0, f1)
	# a gruta do cofre (relatório §348) de metro em metro: as paredes do túnel sobem em 3 m, e de 2 em 2 m saíam em
	# degraus
	var cx := m.gruta_caixa()
	if not m.gruta.is_empty():
		for j in range(maxi(0, int((cx.position.y - ORIGEM) / PASSO)), mini(n, int((cx.end.y - ORIGEM) / PASSO) + 2)):
			var z := ORIGEM + j * PASSO
			for i in range(maxi(0, int((cx.position.x - ORIGEM) / PASSO)), mini(n, int((cx.end.x - ORIGEM) / PASSO) + 2)):
				hs[j * n + i] = m.altura(ORIGEM + i * PASSO, z)
	var bc := PackedByteArray()
	bc.resize(n * n * 4)
	# o controle (relatório §244): as camadas do chão em alta, onde o bioma tem; sem elas, o autoshader
	var alto := chao_alto(m.bioma)
	var ct := PackedInt32Array()
	ct.resize(n * n)
	if not alto:
		ct.fill(1)
	for j in n:
		var z := ORIGEM + j * PASSO
		var j0 := maxi(j - 1, 0) * n
		var j1 := mini(j + 1, n - 1) * n
		for i: int in _colunas(j, n, f0, f1):
			var h := hs[j * n + i]
			var e := hs[j * n + mini(i + 1, n - 1)] - hs[j * n + maxi(i - 1, 0)]
			var s := hs[j1 + i] - hs[j0 + i]
			var ny := 1.0 / sqrt(1.0 + (e * e + s * s) / (4.0 * PASSO * PASSO))
			var mv := m.manchas(ORIGEM + i * PASSO, z)
			var c := m.cor(ORIGEM + i * PASSO, z, h, ny, mv)
			var k := (j * n + i) * 4
			bc[k] = clampi(roundi(c.r * 255.0), 0, 255)
			bc[k + 1] = clampi(roundi(c.g * 255.0), 0, 255)
			bc[k + 2] = clampi(roundi(c.b * 255.0), 0, 255)
			bc[k + 3] = 217  # 0,85
			if alto and (i & 1) == 0 and (j & 1) == 0:  # (de 2 em 2 m: a camada não pede mais, e custa)
				ct[j * n + i] = m.textura(ORIGEM + i * PASSO, z, h, ny, mv)
		feito = 0.5 + 0.48 * j / n
	for j in n:
		_preencher_cor(bc, n, j, f0, f1)
		if alto:
			_preencher_controle(ct, n, j)
	# o furo das fendas (relatório §251): o bit 2 do controle (o buraco do Terrain3D) nos pontos em cima da boca; o
	# modelo da fenda traz as paredes, o chão em volta e a tampa sólida
	var furos := 0
	for f: Array in m.fendas:
		var i0 := maxi(0, int((float(f[0]) - Mundo.FENDA_R - ORIGEM) / PASSO))
		var i1 := mini(n - 1, int((float(f[0]) + Mundo.FENDA_R - ORIGEM) / PASSO) + 1)
		for j in range(maxi(0, int((float(f[1]) - Mundo.FENDA_R - ORIGEM) / PASSO)),
				mini(n - 1, int((float(f[1]) + Mundo.FENDA_R - ORIGEM) / PASSO) + 1)):
			for i in range(i0, i1):
				var x := ORIGEM + i * PASSO
				var z := ORIGEM + j * PASSO
				if alto and m.fenda_degelo(x, z) > 0.0:
					# o cascalho em volta, de metro em metro (de 2 em 2 m a borda saía em degraus)
					var e := hs[j * n + mini(i + 1, n - 1)] - hs[j * n + maxi(i - 1, 0)]
					var s := hs[mini(j + 1, n - 1) * n + i] - hs[maxi(j - 1, 0) * n + i]
					ct[j * n + i] = m.textura(x, z, hs[j * n + i], 1.0 / sqrt(1.0 + (e * e + s * s) / (4.0 * PASSO * PASSO)))
				if m.fenda_furo(x, z):
					ct[j * n + i] |= 4
					furos += 1
	fendas_furos = furos
	var alt := Image.create_from_data(n, n, false, Image.FORMAT_RF, hs.to_byte_array())
	var cor := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, bc)
	var controle := Image.create_from_data(n, n, false, Image.FORMAT_RF, ct.to_byte_array())
	feito = 1.0
	return [m, alt, cor, hs, controle]


## As colunas calculadas na linha `j`: na parte fina todas; fora dela, as pares das linhas pares.
static func _colunas(j: int, n: int, f0: int, f1: int) -> PackedInt32Array:
	var r := PackedInt32Array()
	if j % 2 == 1 and (j < f0 or j >= f1):
		return r
	if j >= f0 and j < f1:
		var par := j % 2 == 0  # nas ímpares, as de fora vêm da média
		if par:
			for i in range(0, f0, 2):
				r.append(i)
		for i in range(f0, f1):
			r.append(i)
		if par:
			for i in range(f1 + (f1 % 2), n, 2):
				r.append(i)
		return r
	for i in range(0, n, 2):
		r.append(i)
	return r


## Os pontos de fora da parte fina que não foram calculados: a média dos vizinhos calculados (a cada 2 m). Numa linha
## par faltam os ímpares (esquerda e direita); numa ímpar, os pares vêm de cima e de baixo e os ímpares das diagonais.
static func _preencher(hs: PackedFloat32Array, n: int, j: int, f0: int, f1: int) -> void:
	var fina := j >= f0 and j < f1
	var o := j * n
	if j % 2 == 0:
		for i in range(1, n, 2):
			if fina and i >= f0 and i < f1:
				continue
			hs[o + i] = (hs[o + i - 1] + hs[o + i + 1]) * 0.5 if i + 1 < n else hs[o + i - 1]
		return
	var a := o - n
	var b := o + n if j + 1 < n else o - n
	for i in n:
		if fina and i >= f0 and i < f1:
			continue
		if i % 2 == 0:
			hs[o + i] = (hs[a + i] + hs[b + i]) * 0.5
		else:
			var i1 := i + 1 if i + 1 < n else i - 1
			hs[o + i] = (hs[a + i - 1] + hs[a + i1] + hs[b + i - 1] + hs[b + i1]) * 0.25


## O controle dos pontos não calculados (o controle vai de 2 em 2 m): a camada do vizinho calculado (um inteiro não
## se mistura pela média).
static func _preencher_controle(ct: PackedInt32Array, n: int, j: int) -> void:
	var o := j * n
	if j % 2 == 0:
		for i in range(1, n, 2):
			ct[o + i] = ct[o + i - 1]
		return
	for i in n:
		ct[o + i] = ct[o - n + i]


static func _preencher_cor(bc: PackedByteArray, n: int, j: int, f0: int, f1: int) -> void:
	var fina := j >= f0 and j < f1
	var o := j * n * 4
	if j % 2 == 0:
		for i in range(1, n, 2):
			if fina and i >= f0 and i < f1:
				continue
			var k := o + i * 4
			for c in 4:
				bc[k + c] = (bc[k - 4 + c] + bc[k + 4 + c] + 1) / 2 if i + 1 < n else bc[k - 4 + c]
		return
	var a := o - n * 4
	var b := o + n * 4 if j + 1 < n else o - n * 4
	for i in n:
		if fina and i >= f0 and i < f1:
			continue
		var k := i * 4
		if i % 2 == 0:
			for c in 4:
				bc[o + k + c] = (bc[a + k + c] + bc[b + k + c] + 1) / 2
		else:
			var k1 := (i + 1) * 4 if i + 1 < n else (i - 1) * 4
			for c in 4:
				bc[o + k + c] = (bc[a + k - 4 + c] + bc[a + k1 + c] + bc[b + k - 4 + c] + bc[b + k1 + c] + 2) / 4


## Monta o Terrain3D com colisão própria (camada 1, "terreno"). Devolve o nó, ou null se a extensão faltar.
static func montar(pai: Node3D, camera: Camera3D) -> Node3D:
	if not ClassDB.class_exists("Terrain3D"):
		push_error("TerrenoTeste: o Terrain3D não carregou (addons/terrain_3d)")
		return null
	var t0 := Time.get_ticks_msec()
	if _tarefa != null:
		_tarefa.wait_to_finish()
		_tarefa = null
	var esperou := Time.get_ticks_msec() - t0
	var calculou := false
	if _pronto.is_empty() or _pronto[0] != mundo():
		_pronto = _calcular(mundo())
		calculou = true
	var t1 := Time.get_ticks_msec()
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
	var controle: Image = _pronto[4] if _pronto.size() > 4 else _controle(alt.get_width())
	t.get("data").call("import_images", [alt, controle, cor], Vector3(ORIGEM, 0, ORIGEM), 0.0, 1.0)
	if camera:
		t.call("set_camera", camera)
	terreno = t
	print("TERRENO: Terrain3D de %d m montado em %d ms (esperou a thread %d, %s %d, o Terrain3D %d; %d pontos furados nas fendas)" % [int(LADO),
		Time.get_ticks_msec() - t0, esperou, "calculou aqui" if calculou else "relevo pronto", t1 - t0 - esperou,
		Time.get_ticks_msec() - t1, fendas_furos])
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
## O chão em alta (relatório §244) vale para o bioma que tem as camadas no `ChaoAlto`; `--antes` volta ao antigo
## (para o bot medir a diferença).
static func chao_alto(bioma: String) -> bool:
	return ChaoAlto.D.has(bioma) and not "--antes" in OS.get_cmdline_user_args()


static func _texturas(t: Node3D, mat: Object) -> void:
	var lista := [["Grao", "grao", 0.18], ["Rocha", "rocha", 0.06]]
	var bioma := mundo().bioma
	var alto := chao_alto(bioma)
	if alto:
		# o chão em alta (relatório §244): as quatro camadas do bioma, escolhidas ponto a ponto pelo mapa de controle
		lista = []
		for d: Array in ChaoAlto.D[bioma]:
			lista.append([d[0], "%s/%s" % [bioma, d[0]], d[2]])
	for k in lista.size():
		var d: Array = lista[k]
		var ta: Object = ClassDB.instantiate("Terrain3DTextureAsset")
		ta.set("name", d[0])
		var alb := "res://assets/chao/%s_albedo.%s" % [d[1], "webp" if alto else "png"]
		var nor := "res://assets/chao/%s_normal.%s" % [d[1], "webp" if alto else "png"]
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
	if alto:
		mat.set("auto_shader_enabled", false)
		mat.set("projection_enabled", true)
		mat.call("set_shader_param", "height_blending", true)
		mat.call("set_shader_param", "blend_sharpness", 0.6)
		_variacao(mat)
		return
	mat.set("auto_shader_enabled", true)
	# nas encostas fortes a textura vai de lado, e não esticada de cima (doc §121, a J5): o paredão do gelo e da serra
	# era uma mancha riscada
	mat.set("projection_enabled", true)
	mat.call("set_shader_param", "auto_base_texture", 1)
	mat.call("set_shader_param", "auto_overlay_texture", 0)
	mat.call("set_shader_param", "auto_slope", 2.2)
	mat.call("set_shader_param", "blend_sharpness", 0.75)
	_variacao(mat)


## As manchas grandes de variação por cima de tudo.
static func _variacao(mat: Object) -> void:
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
