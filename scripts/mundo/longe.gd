class_name Longe
extends MeshInstance3D
## A paisagem ao longe (doc §31): o relevo do planeta de fora do Terrain3D até 8 km, numa malha em anéis em volta
## da base (mais fina perto, mais larga longe). Atrás da serra vêm vales e outras serras, sumindo na névoa: o mundo
## não acaba na borda do mapa. Por dentro do quadrado do Terrain3D ela afunda e fica escondida por baixo dele,
## então a emenda não abre fresta. É só desenho: a sonda não passa da serra.
##
## O cálculo vai numa thread durante a descida (`preparar`, chamado pelo `TerrenoTeste.preparar`); `montar` espera
## por ele, ou calcula na hora.

const DE := 970.0  # o primeiro anel, já por baixo do Terrain3D (de 2 km, doc §37)
const ATE := 8000.0
const VOLTAS := 384  # pontos em cada anel
const AFUNDA := 8.0  # quanto ela desce por dentro do quadrado do Terrain3D

static var _pronto: Array = []  # [mundo, vértices, normais, cores, índices]
static var _tarefa := -1


static func preparar(m: Mundo) -> void:
	if _tarefa >= 0 or (not _pronto.is_empty() and _pronto[0] == m):
		return
	_pronto = []
	_tarefa = WorkerThreadPool.add_task(func() -> void: _pronto = _calcular(m), false, "paisagem ao longe")


static func _calcular(m: Mundo) -> Array:
	var raios := PackedFloat32Array()
	var r := DE
	while r < ATE:
		raios.append(r)
		r += maxf(6.0, r * 0.015)
	raios.append(ATE)
	var nr := raios.size()
	var na := VOLTAS
	var meia := TerrenoTeste.LADO * 0.5
	var vs := PackedVector3Array()
	var hs := PackedFloat32Array()
	vs.resize(nr * na)
	hs.resize(nr * na)
	for j in nr:
		for i in na:
			var a := i * TAU / na
			var x := cos(a) * raios[j]
			var z := sin(a) * raios[j]
			var h := m.altura(x, z)
			hs[j * na + i] = h
			var dentro := smoothstep(meia - 1.0, meia - 25.0, maxf(absf(x), absf(z)))
			vs[j * na + i] = Vector3(x, h - dentro * AFUNDA, z)
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	ns.resize(nr * na)
	cs.resize(nr * na)
	for j in nr:
		var j0 := maxi(j - 1, 0)
		var j1 := mini(j + 1, nr - 1)
		for i in na:
			var k := j * na + i
			# as tangentes no anel e no raio, com a altura de verdade (sem o afundar)
			var pa := _ponto(vs, hs, j * na + (i + 1) % na) - _ponto(vs, hs, j * na + (i + na - 1) % na)
			var pr := _ponto(vs, hs, j1 * na + i) - _ponto(vs, hs, j0 * na + i)
			var n := pa.cross(pr).normalized()
			if n.y < 0.0:
				n = -n
			ns[k] = n
			cs[k] = m.cor(vs[k].x, vs[k].z, hs[k], n.y)
	var ids := PackedInt32Array()
	ids.resize((nr - 1) * na * 6)
	var q := 0
	for j in nr - 1:
		for i in na:
			var a := j * na + i
			var b := j * na + (i + 1) % na
			var c := a + na
			var d := b + na
			ids[q] = a
			ids[q + 1] = c
			ids[q + 2] = b
			ids[q + 3] = b
			ids[q + 4] = c
			ids[q + 5] = d
			q += 6
	return [m, vs, ns, cs, ids]


static func _ponto(vs: PackedVector3Array, hs: PackedFloat32Array, k: int) -> Vector3:
	return Vector3(vs[k].x, hs[k], vs[k].z)


## Monta a paisagem ao longe embaixo de `pai`.
static func montar(pai: Node, m: Mundo) -> Longe:
	var t0 := Time.get_ticks_msec()
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
	if _pronto.is_empty() or _pronto[0] != m:
		_pronto = _calcular(m)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _pronto[1]
	arr[Mesh.ARRAY_NORMAL] = _pronto[2]
	arr[Mesh.ARRAY_COLOR] = _pronto[3]
	arr[Mesh.ARRAY_INDEX] = _pronto[4]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var l := Longe.new()
	l.name = "Longe"
	l.mesh = malha
	l.material_override = material_chao(m)
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(l)
	print("LONGE: paisagem até %d km montada em %d ms" % [int(ATE / 1000.0), Time.get_ticks_msec() - t0])
	return l


## O material do chão de vértices coloridos com grão (`chao_descida.gdshader`): a descida e a paisagem ao longe.
static func material_chao(m: Mundo) -> ShaderMaterial:
	var grao := NoiseTexture2D.new()
	grao.width = 256
	grao.height = 256
	grao.seamless = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.02
	fn.fractal_octaves = 4
	fn.seed = m.semente
	grao.noise = fn
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/inicio/chao_descida.gdshader")
	mat.set_shader_parameter("ruido", grao)
	return mat
