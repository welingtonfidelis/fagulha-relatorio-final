class_name Acabamento
## O acabamento da base (doc §32): os materiais dos corpos (`chapa.gdshader`, com juntas, poeira do planeta e
## estrago), as listras de aviso e as caixas chanfradas, que pegam luz nas quinas. As malhas iguais são
## guardadas e repartidas (o muro se repete muito).

const LARANJA := Color(0.95, 0.45, 0.12)

static var poeira := Color(0.5, 0.38, 0.3)  # a cor do chão do planeta em volta da base (a `Base` acerta)
static var _shader: Shader
static var _shader_maquina: Shader
static var _shader_pele: Shader
static var _ruido: NoiseTexture2D
static var _malhas := {}


static func ruido() -> NoiseTexture2D:
	if _ruido == null:
		_ruido = NoiseTexture2D.new()
		_ruido.width = 256
		_ruido.height = 256
		_ruido.seamless = true
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.012
		fn.fractal_octaves = 4
		fn.seed = 91
		_ruido.noise = fn
	return _ruido


## O material de um corpo: `placa` é o lado da placa em metros (0 para peças redondas, sem juntas).
static func chapa(cor: Color, metal := 0.3, aspero := 0.6, placa := 1.0, chao_y := 0.0, sujeira := 1.0) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://scripts/jogo/chapa.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("aspero", aspero)
	m.set_shader_parameter("placa", placa)
	m.set_shader_parameter("chao_y", chao_y)
	m.set_shader_parameter("sujeira", sujeira)
	m.set_shader_parameter("poeira", poeira)
	m.set_shader_parameter("ruido", ruido())
	return m


## A mesma chapa para uma máquina que mexe (o andador, doc §45): as placas e a poeira ficam no espaço da máquina
## parada (`chapa_maquina.gdshader`), e cada peça diz onde fica nela com o parâmetro de instância `repouso`.
static func maquina(m: ShaderMaterial) -> ShaderMaterial:
	if _shader_maquina == null:
		_shader_maquina = load("res://scripts/jogo/chapa_maquina.gdshader")
	var params := {}
	for u in m.shader.get_shader_uniform_list():
		params[u.name] = m.get_shader_parameter(u.name)
	m.shader = _shader_maquina
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


## A chapa da máquina com a pele (relatório §248, `chapa_pele.gdshader`): a foto de chapa pintada por cima da cor das
## peças e a tinta gasta nas quinas (o modelo traz a distância a elas no UV: tools/recon02_glb.py, `QUINAS`).
static func pele(m: ShaderMaterial) -> ShaderMaterial:
	if _shader_pele == null:
		_shader_pele = load("res://scripts/jogo/chapa_pele.gdshader")
	var params := {}
	for u in m.shader.get_shader_uniform_list():
		params[u.name] = m.get_shader_parameter(u.name)
	m.shader = _shader_pele
	for k in params:
		m.set_shader_parameter(k, params[k])
	const T := "res://assets/armaduras/texturas/blue_metal_plate_%s_1k.jpg"
	m.set_shader_parameter("pele_cor", load(T % "diff"))
	m.set_shader_parameter("pele_n", load(T % "nor_gl"))
	m.set_shader_parameter("pele_r", load(T % "rough"))
	return m


## As listras de aviso, laranja e preto.
static func listras(chao_y := 0.0, cor := LARANJA) -> ShaderMaterial:
	var m := chapa(cor, 0.2, 0.55, 0.0, chao_y, 0.6)
	m.set_shader_parameter("listras", 1.0)
	return m


## Um material que brilha (luzes, telas, faixas acesas).
static func luz(cor: Color, forca := 1.6, base := Color(0.1, 0.1, 0.1)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = forca
	m.roughness = 0.4
	return m


## Uma caixa de tamanho `t` com as quinas chanfradas em `k` metros, sombreada reta em cada face. Com `cor`, ela
## leva a cor nos vértices (e a aspereza no alfa), para juntar peças de cores diferentes num material só.
static func caixa(t: Vector3, k := 0.06, cor := Color(0, 0, 0, 0)) -> ArrayMesh:
	var chave := "c%s%.3f%s" % [t, k, cor.to_html()]
	if _malhas.has(chave):
		return _malhas[chave]
	var a := t * 0.5
	k = minf(k, minf(a.x, minf(a.y, a.z)) * 0.45)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if cor.a > 0.0:
		st.set_color(cor)
	# as faces
	for eixo in 3:
		for s in [-1.0, 1.0]:
			var q: Array[Vector3] = []
			for u in [-1.0, 1.0]:
				for v in [-1.0, 1.0]:
					var p := Vector3.ZERO
					p[eixo] = s * a[eixo]
					p[(eixo + 1) % 3] = u * (a[(eixo + 1) % 3] - k)
					p[(eixo + 2) % 3] = v * (a[(eixo + 2) % 3] - k)
					q.append(p)
			_quad(st, q[0], q[1], q[3], q[2])
	# as quinas (faixas chanfradas) e os cantos
	for eixo in 3:
		var e1 := (eixo + 1) % 3
		var e2 := (eixo + 2) % 3
		for s1 in [-1.0, 1.0]:
			for s2 in [-1.0, 1.0]:
				var q: Array[Vector3] = []
				for u in [-1.0, 1.0]:
					var p1 := Vector3.ZERO
					p1[eixo] = u * (a[eixo] - k)
					p1[e1] = s1 * a[e1]
					p1[e2] = s2 * (a[e2] - k)
					var p2 := Vector3.ZERO
					p2[eixo] = u * (a[eixo] - k)
					p2[e1] = s1 * (a[e1] - k)
					p2[e2] = s2 * a[e2]
					q.append(p1)
					q.append(p2)
				_quad(st, q[0], q[1], q[3], q[2])
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_tri(st, Vector3(sx * a.x, sy * (a.y - k), sz * (a.z - k)), Vector3(sx * (a.x - k), sy * a.y, sz * (a.z - k)), Vector3(sx * (a.x - k), sy * (a.y - k), sz * a.z))
	var malha := st.commit()
	_malhas[chave] = malha
	return malha


## Um cilindro (com cache).
static func cilindro(r_cima: float, r_baixo: float, h: float, lados := 16) -> CylinderMesh:
	var chave := "y%.3f/%.3f/%.3f/%d" % [r_cima, r_baixo, h, lados]
	if _malhas.has(chave):
		return _malhas[chave]
	var c := CylinderMesh.new()
	c.top_radius = r_cima
	c.bottom_radius = r_baixo
	c.height = h
	c.radial_segments = lados
	c.rings = 1
	_malhas[chave] = c
	return c


## O material dos cristais de metal (repartido: o brilho pulsa igual em todos).
static var _mat_cristal: ShaderMaterial


static func mat_cristal() -> ShaderMaterial:
	if _mat_cristal == null:
		_mat_cristal = ShaderMaterial.new()
		_mat_cristal.shader = load("res://scripts/jogo/cristal.gdshader")
	return _mat_cristal


## Um punhado de `n` cristais de metal saindo de `pos` (prismas de seis lados com a ponta), abertos em leque, do
## tamanho `tam`. Devolve o nó do punhado (a jazida encolhe ele).
static func cristais(pai: Node3D, pos: Vector3, rng: RandomNumberGenerator, n: int, tam: float) -> Node3D:
	var punhado := Node3D.new()
	punhado.position = pos
	pai.add_child(punhado)
	var mat := mat_cristal()
	for k in n:
		var h := snappedf(tam * rng.randf_range(0.55, 1.35) * (1.25 if k == 0 else 1.0), 0.02)
		var r := snappedf(maxf(0.03, h * rng.randf_range(0.11, 0.17)), 0.01)
		var c := Node3D.new()
		var inclina := 0.12 if k == 0 else rng.randf_range(0.35, 0.75)
		c.rotation = Vector3(inclina, rng.randf() * TAU, 0.0)
		c.rotation_order = EULER_ORDER_YXZ
		punhado.add_child(c)
		var corpo := MeshInstance3D.new()
		corpo.mesh = cilindro(r, r * 1.05, h, 6)
		corpo.material_override = mat
		corpo.position.y = h * 0.5
		c.add_child(corpo)
		var ponta := MeshInstance3D.new()
		ponta.mesh = cilindro(0.0, r, r * 1.7, 6)
		ponta.material_override = mat
		ponta.position.y = h + r * 0.85
		c.add_child(ponta)
	juntar(punhado)
	return punhado


## Uma pedra (esfera deformada pelo ruído, achatada em Y) num SurfaceTool com cor nos vértices. A ordem dos
## triângulos sai certa sozinha (a pedra é "estrelada" em volta do meio); `generate_normals` acerta a luz depois.
static func pedra(st: SurfaceTool, centro: Vector3, raio: float, achata: float, ruido: FastNoiseLite, cor: Color, poeira := Color.WHITE) -> void:
	var lat := 5
	var lon := 8
	var estica := Vector3(1.0 + 0.35 * ruido.get_noise_1d(centro.x * 7.0), 1.0, 1.0 + 0.35 * ruido.get_noise_1d(centro.z * 7.0 + 3.0))
	var pts: Array[Vector3] = []
	var cores: Array[Color] = []
	for i in lat + 1:
		var th := PI * i / lat
		for k in lon:
			var ph := TAU * k / lon
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var r := raio * (1.0 + 0.5 * ruido.get_noise_3dv(d * 1.3 + centro))
			var topo := minf(d.y, 0.55 + 0.2 * ruido.get_noise_3dv(d * 2.0 + centro))  # o alto cortado: pedra, não bolha
			pts.append(centro + Vector3(d.x * r * estica.x, topo * r * achata, d.z * r * estica.z))
			cores.append(cor.darkened(0.25 * (1.0 - d.y)).lerp(poeira, maxf(0.0, d.y - 0.45) * 0.6))
	for i in lat:
		for k in lon:
			var a0 := i * lon + k
			var a1 := i * lon + (k + 1) % lon
			var b0 := (i + 1) * lon + k
			var b1 := (i + 1) * lon + (k + 1) % lon
			for t: Array in [[a0, a1, b0], [a1, b1, b0]]:
				var p0 := pts[t[0]]
				var p1 := pts[t[1]]
				var p2 := pts[t[2]]
				var n := (p1 - p0).cross(p2 - p0)
				var ordem: Array = t if n.dot((p0 + p1 + p2) / 3.0 - centro) < 0.0 else [t[0], t[2], t[1]]
				for q: int in ordem:
					st.set_color(cores[q])
					st.add_vertex(pts[q])


## Junta as malhas paradas debaixo de `raiz` (doc §32): as peças com o mesmo material viram uma malha só, com a
## posição de cada uma assada nos vértices, e a placa de vídeo desenha bem menos vezes. Entra só nos `Node3D` sem
## script; o que está em `fora` (as peças que mexem) e o resto (luzes, partículas, corpos) ficam como estão.
static func juntar(raiz: Node3D, fora: Array = []) -> void:
	var grupos := {}
	var tirar: Array[Node] = []
	_juntar(raiz, Transform3D.IDENTITY, fora, grupos, tirar)
	for chave: String in grupos:
		var g: Array = grupos[chave]
		if (g[3] as int) < 2:
			continue  # uma peça só: não ganha nada
		var mi := MeshInstance3D.new()
		mi.mesh = (g[0] as SurfaceTool).commit()
		mi.material_override = g[1]
		mi.cast_shadow = g[2]
		raiz.add_child(mi)
		for no: Node in g[4]:
			tirar.append(no)
	for no in tirar:
		var pai := no.get_parent()
		if pai:
			pai.remove_child(no)
		no.queue_free()


static func _juntar(no: Node3D, xf: Transform3D, fora: Array, grupos: Dictionary, tirar: Array[Node]) -> void:
	for f in no.get_children():
		if fora.has(f) or not (f is Node3D) or not (f as Node3D).visible:
			continue
		var t := xf * (f as Node3D).transform
		if f is MeshInstance3D:
			var mi := f as MeshInstance3D
			# só as peças simples: uma superfície, com material, sem filhos, sem espelho
			if mi.mesh == null or mi.mesh.get_surface_count() != 1 or mi.get_child_count() > 0 or mi.material_overlay != null:
				continue
			if t.basis.determinant() <= 1e-6:
				continue
			var mat: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
			if mat == null:
				continue
			var chave := "%d/%d" % [mat.get_instance_id(), mi.cast_shadow]
			if not grupos.has(chave):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				grupos[chave] = [st, mat, mi.cast_shadow, 0, []]
			var g: Array = grupos[chave]
			(g[0] as SurfaceTool).append_from(_solta(mi.mesh), 0, t)
			g[3] = (g[3] as int) + 1
			(g[4] as Array).append(mi)
		elif f.get_class() == "Node3D" and f.get_script() == null:
			_juntar(f as Node3D, t, fora, grupos, tirar)


## A malha `m` sem índices, para `append_from` poder misturar com as outras. As repartidas
## ficam guardadas.
static var _soltas := {}


static func _solta(m: Mesh) -> Mesh:
	var id := m.get_instance_id()
	if _soltas.has(id):
		return _soltas[id]
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.deindex()
	var solta := st.commit()
	if _malhas.values().has(m):
		_soltas[id] = solta
	return solta


## Um triângulo de um sólido convexo em volta da origem: a ordem sai certa sozinha e a normal é a da face.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	var fora := (a + b + c) / 3.0
	if n.dot(fora) > 0.0:  # na Godot a frente é horária: o produto aponta para dentro
		var t := b
		b = c
		c = t
		n = -n
	var normal := -n.normalized()
	for p in [a, b, c]:
		st.set_normal(normal)
		st.add_vertex(p)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)
