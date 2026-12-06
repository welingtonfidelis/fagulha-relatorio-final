class_name Acabamento
## O acabamento da base (doc §32): os materiais dos corpos (`chapa.gdshader`, com juntas, poeira do planeta e
## estrago), as listras de aviso e as caixas chanfradas, que pegam luz nas quinas. As malhas iguais são
## guardadas e repartidas (o muro se repete muito).

const LARANJA := Color(0.95, 0.45, 0.12)

static var poeira := Color(0.5, 0.38, 0.3)  # a cor do chão do planeta em volta da base (a `Base` acerta)
static var _shader: Shader
static var _shader_maquina: Shader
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


## Junta as peças de um corpo que mexe (a tropa, doc §85): debaixo de cada nó, as malhas filhas dele que não mexem
## sozinhas viram uma malha por material, presa no mesmo nó. As juntas seguem mexendo as peças delas; só o número
## de malhas cai (o soldado tinha de 72 a 116, e cada uma ia para a tela e para as quatro faixas da sombra).
## Ficam como estão: o que está em `fora`, os nomes que começam com um de `prefixos_fora` (as peças que o código
## acha pelo nome e mexe sozinhas, como os olhos e os dedos), as malhas com filhos, as escondidas, as com material
## por cima e as com ossos. `chave`: os corpos com a mesma chave são iguais, e as malhas juntadas são repartidas
## entre eles (o material vem de cada um: o calor e a chama são de cada soldado). Devolve quantas malhas sumiram.
static var _juntas_feitas := {}  # chave -> {caminho do pai: [{"nomes", "malha", "ref"}]}


static func juntar_nas_juntas(raiz: Node3D, fora: Array, prefixos_fora: Array, chave := "") -> int:
	var feito: Dictionary = _juntas_feitas.get(chave, {}) if chave != "" else {}
	if not feito.is_empty():
		var tirou := _juntar_de_novo(raiz, feito)
		if tirou >= 0:
			return tirou
	var novo := {}
	var tirou := 0
	var pais: Array = [raiz]
	pais.append_array(raiz.find_children("*", "Node3D", true, false))
	for pai: Node3D in pais:
		if not is_instance_valid(pai) or pai is GeometryInstance3D and pai.get_child_count() == 0:
			continue
		var grupos := {}
		for f in pai.get_children():
			var mi := f as MeshInstance3D
			if mi == null or not _junta_serve(mi, fora, prefixos_fora):
				continue
			var mats := []
			var listas := []
			var serve := true
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				mats.append(_mat_efetivo(mi, s))
				listas.append(arr)
				if mats[s] == null or _formato(arr) == "x" or mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
					serve = false
			if not serve:
				continue
			for s in mi.mesh.get_surface_count():
				var arr: Array = listas[s]
				var k := "%d/%d/%d/%s" % [(mats[s] as Material).get_instance_id(), mi.cast_shadow, mi.layers, _formato(arr)]
				if not grupos.has(k):
					grupos[k] = {"arrays": [], "nos": [], "ref": [String(mi.name), s], "mat": mats[s], "sombra": mi.cast_shadow, "camadas": mi.layers}
				var g: Dictionary = grupos[k]
				(g["arrays"] as Array).append([arr, mi.transform])
				if not (g["nos"] as Array).has(mi):
					(g["nos"] as Array).append(mi)
		# só vale juntar o grupo com duas ou mais partes; e a malha só sai se todas as superfícies dela entraram
		var entram := {}
		var conta := {}
		for k: String in grupos:
			var g: Dictionary = grupos[k]
			if (g["arrays"] as Array).size() < 2:
				continue
			for mi: MeshInstance3D in g["nos"]:
				conta[mi] = int(conta.get(mi, 0)) + 1
		for k: String in grupos:
			var g: Dictionary = grupos[k]
			if (g["arrays"] as Array).size() < 2:
				continue
			var todos := true
			for mi: MeshInstance3D in g["nos"]:
				if int(conta.get(mi, 0)) != mi.mesh.get_surface_count():
					todos = false
			if todos:
				entram[k] = g
		if entram.is_empty():
			continue
		var saem := {}
		var lista := []
		for k: String in entram:
			var g: Dictionary = entram[k]
			var malha := _somar_superficies(g["arrays"])
			var mi := _por_juntada(pai, malha, g["mat"], g["sombra"], g["camadas"])
			var nomes := []
			for n: MeshInstance3D in g["nos"]:
				nomes.append(String(n.name))
				saem[n] = true
			lista.append({"nomes": nomes, "malha": malha, "ref": g["ref"], "sombra": g["sombra"], "camadas": g["camadas"], "no": mi})
		for n: Node in saem:
			pai.remove_child(n)
			n.queue_free()
			tirou += 1
		tirou -= lista.size()
		for e: Dictionary in lista:
			e.erase("no")
		novo[String(raiz.get_path_to(pai))] = lista
	if chave != "":
		_juntas_feitas[chave] = novo
	return tirou


## O corpo igual a um já juntado: troca as mesmas peças pelas mesmas malhas, com os materiais dele. -1 se ele não
## bate (aí junta do zero).
static func _juntar_de_novo(raiz: Node3D, feito: Dictionary) -> int:
	var planos := []
	for caminho: String in feito:
		var pai := raiz.get_node_or_null(caminho) as Node3D
		if pai == null:
			return -1
		for e: Dictionary in feito[caminho]:
			var nos := []
			for nome: String in e["nomes"]:
				var n := pai.get_node_or_null(NodePath(nome)) as MeshInstance3D
				if n == null:
					return -1
				nos.append(n)
			var ref: Array = e["ref"]
			var r := pai.get_node_or_null(NodePath(String(ref[0]))) as MeshInstance3D
			if r == null or r.mesh == null or int(ref[1]) >= r.mesh.get_surface_count():
				return -1
			var mat := _mat_efetivo(r, int(ref[1]))
			if mat == null:
				return -1
			planos.append([pai, nos, e, mat])
	var tirou := 0
	for p: Array in planos:
		var e: Dictionary = p[2]
		_por_juntada(p[0], e["malha"], p[3], e["sombra"], e["camadas"])
		for n: Node in p[1]:
			if n.get_parent():
				n.get_parent().remove_child(n)
				n.queue_free()
				tirou += 1
		tirou -= 1
	return tirou


static func _por_juntada(pai: Node3D, malha: Mesh, mat: Material, sombra: int, camadas: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "juntada"
	mi.mesh = malha
	mi.material_override = mat
	mi.cast_shadow = sombra as GeometryInstance3D.ShadowCastingSetting
	mi.layers = camadas
	pai.add_child(mi, true)
	return mi


static func _junta_serve(mi: MeshInstance3D, fora: Array, prefixos_fora: Array) -> bool:
	if mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or mi.material_overlay != null or fora.has(mi):
		return false
	if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0 or mi.skin != null:
		return false
	var nome := String(mi.name)
	for p: String in prefixos_fora:
		if nome.begins_with(p):
			return false
	return absf(mi.transform.basis.determinant()) > 1e-9


static func _mat_efetivo(mi: MeshInstance3D, s: int) -> Material:
	if mi.material_override:
		return mi.material_override
	var m := mi.get_surface_override_material(s)
	return m if m else mi.mesh.surface_get_material(s)


## Quais listas a superfície tem (as que se juntam precisam ter as mesmas). Com ossos, pesos ou listas próprias,
## "x" (não junta).
static func _formato(arr: Array) -> String:
	if arr[Mesh.ARRAY_BONES] != null or arr[Mesh.ARRAY_WEIGHTS] != null:
		return "x"
	for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		if arr[c] != null:
			return "x"
	var f := ""
	for c in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		f += "1" if arr[c] != null else "0"
	return f


## As superfícies `partes` ([arrays, transformação]) numa malha só, cada uma com a posição assada. As espelhadas
## (determinante negativo) viram a ordem dos triângulos, para a face da frente seguir de fora.
static func _somar_superficies(partes: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var tg := PackedFloat32Array()
	var cor := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var tem: Array = partes[0][0]
	for p: Array in partes:
		var arr: Array = p[0]
		var xf: Transform3D = p[1]
		var nb := xf.basis.inverse().transposed()
		var espelho := xf.basis.determinant() < 0.0
		var base := v.size()
		var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for q in pv:
			v.append(xf * q)
		if tem[Mesh.ARRAY_NORMAL] != null:
			for q: Vector3 in (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array):
				n.append((nb * q).normalized())
		if tem[Mesh.ARRAY_TANGENT] != null:
			var t: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for i in range(0, t.size(), 4):
				var d := (xf.basis * Vector3(t[i], t[i + 1], t[i + 2])).normalized()
				tg.append(d.x)
				tg.append(d.y)
				tg.append(d.z)
				tg.append(-t[i + 3] if espelho else t[i + 3])
		if tem[Mesh.ARRAY_COLOR] != null:
			cor.append_array(arr[Mesh.ARRAY_COLOR])
		if tem[Mesh.ARRAY_TEX_UV] != null:
			uv.append_array(arr[Mesh.ARRAY_TEX_UV])
		if tem[Mesh.ARRAY_TEX_UV2] != null:
			uv2.append_array(arr[Mesh.ARRAY_TEX_UV2])
		var pi: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pv.size()))
		for i in range(0, pi.size() - 2, 3):
			idx.append(base + pi[i])
			idx.append(base + (pi[i + 2] if espelho else pi[i + 1]))
			idx.append(base + (pi[i + 1] if espelho else pi[i + 2]))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_INDEX] = idx
	if tem[Mesh.ARRAY_NORMAL] != null:
		out[Mesh.ARRAY_NORMAL] = n
	if tem[Mesh.ARRAY_TANGENT] != null:
		out[Mesh.ARRAY_TANGENT] = tg
	if tem[Mesh.ARRAY_COLOR] != null:
		out[Mesh.ARRAY_COLOR] = cor
	if tem[Mesh.ARRAY_TEX_UV] != null:
		out[Mesh.ARRAY_TEX_UV] = uv
	if tem[Mesh.ARRAY_TEX_UV2] != null:
		out[Mesh.ARRAY_TEX_UV2] = uv2
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return am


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
