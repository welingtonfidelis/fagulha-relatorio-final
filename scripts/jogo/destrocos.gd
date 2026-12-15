class_name Destrocos
extends Node3D
## Os destroços das sondas que vieram antes (docs/PLANO-SONDA.md, P5, passo 1; relatório §165). A Terra já mandou
## sondas a este planeta, e elas caíram: `QUANTOS` por planeta, pela semente, entre os lugares, a mais de `BASE` m da
## base e a mais de `LONGE_DE` m dos lugares e dos ninhos.
##
## - O corpo é o da própria sonda (o `Andador`, parado), escuro de ferrugem, tombado e meio enterrado, com patas
##   dobradas e quebradas. Uma luz vermelha pisca devagar em cima dele: de dia, um ponto fraco; de noite, ela se vê de
##   longe (uma marca de tamanho fixo na tela, sem névoa) e chama a explorar.
## - Na bússola (`HudJogo`), só depois de visto (a sonda a menos de `VISTO` m), apagado e com o desenho da sonda.
## - A caixa-preta: △ a até `LER_PERTO` m, com o drone guardado, sem estudo e sem lugar perto; o drone a lê em `LER`
##   s, sem horda (`ModoSonda`, `Drone.LENDO`), uma vez por destroço. Ela dá o diário da sonda (uma linha do
##   `DIARIO`), o que sobrou nela (a munição e o resto, repostos na hora) e o lugar para onde ela ia: o mais perto
##   dela que a sonda ainda não conhece aparece na bússola, de qualquer distância.

const QUANTOS := 4
const BASE := 150.0  # m da base, no mínimo
const LONGE_DE := 60.0  # m dos lugares e dos ninhos, no mínimo
const ENTRE := 120.0  # m entre dois destroços, no mínimo
const VISTO := 80.0  # m: mais perto que isto, o destroço entra na bússola
const LER_PERTO := 10.0
const LER := 5.0  # s da leitura da caixa-preta
const LER_ALTO := 1.4  # m do drone acima do topo do destroço
const PISCA := 2.6  # s de uma piscada da luz
const LUZ := 2.6  # a energia da luz vermelha acesa
const LUZ_ALCANCE := 9.0
const MARCA := 0.045  # o tamanho da marca da luz na tela (como vista a 1 m)
const MARCA_LONGE := 520.0  # m: até onde a marca se vê
const VISTA := 320.0  # m: até onde o corpo se desenha
const CARTAO := 14.0  # s do alerta do diário na tela (em cima à esquerda, VISUAL-HUD §9)
## O diário das sondas que vieram antes: uma linha por caixa-preta, as não lidas primeiro (`ArquivoTerra`).
const DIARIO := [
	"Pousei de manhã. Nada se mexia. Os sensores diziam outra coisa: o chão inteiro respira.",
	"Eles não vieram quando cheguei. Vieram quando o drone saiu. É o estudo que os acorda.",
	"Contei quarenta no primeiro estudo. No terceiro, parei de contar e só atirei.",
	"O drone voltou com a asa mordida. Passei a noite parada em cima dele, com as patas cravadas no chão.",
	"Há trilhas saindo dos ninhos, sempre para os mesmos lugares. Eles guardam o que eu vim ler.",
	"Um deles ficou na crista, me olhando. Não atirei. Quando cheguei perto, ele gritou. De noite, vieram muitos.",
	"A munição acaba antes deles. O que sobrou está aqui, para a próxima.",
	"Perdi o corpo duas vezes. O drone sempre voltou. Não sei quantas vezes mais ele volta.",
	"De noite eles não precisam de luz. Eu preciso. E eles vêm para onde a luz está.",
	"Transmiti tudo o que li. A Terra não respondeu. Sigo transmitindo.",
	"As carcaças secam e ficam ocas, como se alguma coisa tivesse levado o que havia dentro.",
	"Se o drone cair, não sobra nada de mim. O corpo é só o que o carrega.",
]

var modo: ModoSonda
## Um por destroço: {k, pos (o chão no meio), topo (onde o drone lê), raiz, luz, marca, fase, visto, lido, sonda}
var lista: Array[Dictionary] = []
var conhecidos := {}  # id do lugar -> true: os que já entraram na bússola (a sonda passou a menos de `HudJogo.LUGARES_PERTO`)
var fixa := -1.0  # testes: a luz parada neste ponto da piscada (s), para as fotos
var _t := 0.0
var _olhar_t := 0.0
static var _ferrugem := {}  # o material do andador -> o mesmo enferrujado (os destroços dividem)
static var _mat_marca: StandardMaterial3D
static var _quedas := {}  # o glb do chão da queda (relatório §243) -> a cena


func comecar(m: ModoSonda) -> void:
	modo = m
	var t0 := Time.get_ticks_usec()
	var ps := _sortear()
	var rng := RandomNumberGenerator.new()
	rng.seed = TerrenoTeste.mundo().semente * 271 + 3
	# os números das sondas de antes: menores que o desta (a primeira partida é a sonda 9, relatório §279)
	var teto := maxi(6, Historia.numero() - 1)
	var numeros: Array[int] = []
	for k in ps.size():
		var n := rng.randi_range(1, teto)
		while numeros.has(n):
			n = n % teto + 1
		numeros.append(n)
		_montar(k, ps[k], rng, n)
	# a queda de uma sonda do jogador neste bioma vira um destes destroços (docs/HISTORIA.md §5)
	var q := Historia.queda_no(TerrenoTeste.mundo().bioma, Historia.numero())
	if not q.is_empty() and not lista.is_empty():
		lista[0]["minha_queda"] = q
		lista[0]["sonda"] = int(q.get("sonda", 0))
		print("SONDA: o destroço 0 é a queda da sonda %d" % int(q.get("sonda", 0)))
	var txt: Array[String] = []
	for d in lista:
		var p: Vector3 = d["pos"]
		txt.append("(%d, %d) a %d m da base" % [roundi(p.x), roundi(p.z), roundi(Vector2(p.x, p.z).length())])
	print("SONDA: %d destroços em %.1f ms (as sondas mortas fundidas em %.1f ms desde o começo, %d moldes): %s" % [
		lista.size(), (Time.get_ticks_usec() - t0) / 1000.0, _fundir_us / 1000.0, _moldes.size(), "; ".join(txt)])


# ---------------------------------------------------------------- onde

## Os pontos dos destroços, pela semente: entre dois lugares (um ponto da reta entre eles, com um desvio) e, se não
## couberem, soltos no anel dos lugares.
func _sortear() -> Array[Vector3]:
	var m := TerrenoTeste.mundo()
	var rng := RandomNumberGenerator.new()
	rng.seed = m.semente * 389 + 23
	var lugares := modo.jogo.planeta.lugares
	var ninhos: Array[Vector3] = []
	if modo.jogo.ninhos:
		for n in modo.jogo.ninhos.lista:
			ninhos.append(n["pos"])
	var r: Array[Vector3] = []
	for tentativa in 900:
		if r.size() >= QUANTOS:
			break
		var p := Vector3.ZERO
		if lugares.size() >= 2 and tentativa < 700:
			var a: Vector3 = lugares[rng.randi() % lugares.size()]["pos"]
			var b: Vector3 = lugares[rng.randi() % lugares.size()]["pos"]
			var d := Vector2(a.x - b.x, a.z - b.z).length()
			if d < LONGE_DE * 2.0 or d > 340.0:
				continue
			p = a.lerp(b, rng.randf_range(0.3, 0.7)) + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * 30.0
		else:
			var ang := rng.randf() * TAU
			p = Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(BASE + 10.0, ModoSonda.LONGE_MAX - 20.0)
		if _serve(p, r, lugares, ninhos):
			p.y = TerrenoTeste.altura(p.x, p.z)
			r.append(p)
	return r


func _serve(p: Vector3, feitos: Array[Vector3], lugares: Array[Dictionary], ninhos: Array[Vector3]) -> bool:
	var m := TerrenoTeste.mundo()
	var d := Vector2(p.x, p.z).length()
	if d < BASE or d > minf(m.raio_serra(p.x, p.z) - 40.0, Num.TERRITORIO - 25.0):
		return false
	if m.agua(p.x, p.z) > -INF:
		return false
	for l in lugares:
		if Vector2(l["pos"].x - p.x, l["pos"].z - p.z).length() < LONGE_DE:
			return false
	for n in ninhos:
		if Vector2(n.x - p.x, n.z - p.z).length() < LONGE_DE:
			return false
	for f in feitos:
		if Vector2(f.x - p.x, f.z - p.z).length() < ENTRE:
			return false
	# nem numa encosta: o corpo tombado ficaria no ar
	var h := m.altura(p.x, p.z)
	for k in 6:
		var a := TAU * k / 6.0
		if absf(m.altura(p.x + cos(a) * 4.0, p.z + sin(a) * 4.0) - h) > 1.6:
			return false
	return true


# ---------------------------------------------------------------- o corpo

## O destroço `k` em `p`: o andador parado, com a pose quebrada, a ferrugem, a luz que pisca e um corpo sólido.
func _montar(k: int, p: Vector3, rng: RandomNumberGenerator, numero: int) -> void:
	var raiz := Node3D.new()
	raiz.name = "Destroco%d" % k
	add_child(raiz)
	# tombado para um lado, de nariz um pouco para baixo, e meio enterrado
	var rumo := rng.randf() * TAU
	var lado := rng.randf_range(0.5, 0.85) * (1.0 if rng.randf() < 0.5 else -1.0)
	var nariz := rng.randf_range(-0.3, 0.1)
	raiz.global_transform = Transform3D(Basis(Vector3.UP, rumo) * Basis(Vector3.FORWARD, lado) * Basis(Vector3.RIGHT, nariz),
		p + Vector3(0, -rng.randf_range(0.42, 0.56), 0))
	var an := corpo_morto(raiz, rng, k)
	var queda := _queda(k, p, rumo)
	# a luz vermelha em cima do casco, e a marca dela que se vê de longe
	var luz := OmniLight3D.new()
	luz.name = "Luz"
	luz.light_color = Color(1.0, 0.1, 0.06)
	luz.omni_range = LUZ_ALCANCE
	luz.shadow_enabled = false
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 160.0
	luz.distance_fade_length = 40.0
	an.casco.add_child(luz)
	luz.position = Vector3(0, 0.85, 0.1)
	var marca := MeshInstance3D.new()
	marca.name = "Marca"
	var q := QuadMesh.new()
	q.size = Vector2(MARCA, MARCA)
	marca.mesh = q
	marca.material_override = _material_marca()
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.visibility_range_end = MARCA_LONGE
	marca.top_level = true
	raiz.add_child(marca)
	var topo := an.casco.to_global(Vector3(0, 0.8, 0))
	marca.global_position = luz.global_position + Vector3(0, 0.25, 0)
	lista.append({"k": k, "pos": p, "topo": topo, "raiz": raiz, "luz": luz, "marca": marca, "fase": rng.randf() * PISCA,
		"visto": false, "lido": false, "sonda": numero, "queda": queda})


## O chão da queda em alta (relatório §243, tools/quedas_alta.py) em volta do destroço `k`: o sulco que ela raspou
## vindo de trás, a terra e as lajes levantadas, o monte da frente, o chão queimado e os pedaços pelo caminho. Duas
## variações por bioma (`k % 2`), giradas no rumo da sonda e deitadas no relevo; sem corpo sólido (as lajes e as
## pedras são baixas). Some de longe com o corpo.
func _queda(k: int, p: Vector3, rumo: float) -> Node3D:
	var caminho := "res://assets/destrocos/%s_%d.glb" % [TerrenoTeste.mundo().bioma, k % 2]
	if not ResourceLoader.exists(caminho):
		return null
	if not _quedas.has(caminho):
		_quedas[caminho] = load(caminho)
	var no := Node3D.new()
	no.name = "Queda%d" % k
	add_child(no)
	no.global_transform = Transform3D(Basis(Vector3.UP, rumo), p)
	var cena := (_quedas[caminho] as PackedScene).instantiate() as Node3D
	no.add_child(cena)
	LugaresVisual._vestir_bioma(cena)
	var col := cena.find_child("Colisao", true, false)
	if col:
		col.get_parent().remove_child(col)
		col.queue_free()
	var m := TerrenoTeste.mundo()
	LugaresVisual.deitar(no, func(x: float, z: float) -> float: return m.altura(x, z), true)
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = VISTA
		mi.visibility_range_end_margin = 30.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return no


## O corpo de uma sonda morta debaixo de `raiz` (que já diz onde e como ele tomba): o andador parado, as patas
## dobradas de qualquer jeito e uma ou duas arrancadas, a ferrugem e as luzes apagadas. A nave de quem veio antes
## (`LugaresVisual`, VISUAL-LUGARES §10) também tem uma no pé.
static func corpo_morto(raiz: Node3D, rng: RandomNumberGenerator, k := 0) -> Andador:
	var an := Andador.new()
	an.name = "Corpo"
	an.andando = false
	an.pes_desviam = false
	raiz.add_child(an)
	var arrancadas := rng.randi_range(1, 2)
	for i in an.patas.size():
		var pt: Andador.Pata = an.patas[(i + k) % an.patas.size()]
		if i < arrancadas:
			pt.quadril.visible = false
			continue
		pt.quadril.basis = Basis(Vector3.UP, rng.randf_range(-0.5, 0.5))
		pt.coxa.basis = Basis(pt.lado, rng.randf_range(-0.9, 0.75))
		pt.canela.basis = Basis(pt.lado, rng.randf_range(-1.3, 0.9))
	an.ajustar_pistoes()
	an.mirar(rng.randf_range(-PI, PI), Andador.ARMA_BAIXO, Andador.TORRE_BAIXO)  # as armas e o canhão caídos
	an.mostrar("foguetes", rng.randf() < 0.5)
	an.luz_mente(false)
	for mi: MeshInstance3D in an.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = VISTA
		mi.visibility_range_end_margin = 30.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		for s in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(s) as ShaderMaterial
			if mat:
				mi.set_surface_override_material(s, _enferrujar(mat))
	# o corpo sólido: a caixa de cada peça, as patas também (relatório §219; antes, uma bola de 1,5 m no casco, e a
	# sonda entrava no resto do corpo tombado). Antes de fundir: depois, as peças não têm mais malha.
	Solido.caixas(an)
	_fundir(an)
	return an


## A sonda morta numa malha só, uma superfície por material (L8, relatório §220). Inteira, ela tinha de 70 a 85
## peças, cada uma uma chamada de desenho (e outra na sombra), nos quatro destroços e na nave de quem veio antes.
## As peças ficam (o Andador e a luz do casco as usam), sem malha.
##
## O `SurfaceTool` levava uns 50 ms por sonda. Agora a primeira sonda faz o molde (os índices, as cores e o UV de
## cada peça, que não mudam com a pose) e, em cada sonda, só as posições e as normais passam pela pose dela. As
## peças escondidas (as patas arrancadas, os foguetes) ficam nos vértices, sem os índices: a placa não as desenha, e
## todas as sondas usam o mesmo molde.
static func _fundir(an: Node3D) -> MeshInstance3D:
	var t0 := Time.get_ticks_usec()
	var pecas: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in an.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			pecas.append(mi)
	var xfs: Array[Transform3D] = []
	var chave := PackedStringArray()
	for mi in pecas:
		var xf := Solido._relativo(mi, an)
		xfs.append(xf)
		var t := "%d/%d" % [mi.mesh.get_instance_id(), int(xf.basis.determinant() < 0.0)]
		for sup in mi.mesh.get_surface_count():
			var mat := _mat_de(mi, sup)
			t += "/%d" % (mat.get_instance_id() if mat else 0)
		chave.append(t)
	var k := "|".join(chave)
	if not _moldes.has(k):
		_moldes[k] = _molde(pecas, xfs)
	var molde: Array = _moldes[k]
	var mostra: Array[bool] = []
	for mi in pecas:
		mostra.append(_a_mostra(mi, an))
	var m := ArrayMesh.new()
	for g: Dictionary in molde:
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		var ix := PackedInt32Array()
		for item: Array in g["itens"]:
			var i: int = item[0]
			var vi: PackedVector3Array = item[1]
			var ni: PackedVector3Array = item[2]
			var xf := xfs[i]
			if mostra[i] and absf(xf.basis.determinant()) > 1e-9:
				vs.append_array(xf * vi)
				ns.append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * ni)
				ix.append_array(item[3])
			else:
				vs.append_array(vi)
				ns.append_array(ni)
		if ix.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		if g["tem_cor"]:
			arr[Mesh.ARRAY_COLOR] = g["cores"]
		if g["tem_uv"]:
			arr[Mesh.ARRAY_TEX_UV] = g["uv"]
		arr[Mesh.ARRAY_INDEX] = ix
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, g["mat"])
	var junta := MeshInstance3D.new()
	junta.name = "Junta"
	junta.mesh = m
	junta.visibility_range_end = VISTA
	junta.visibility_range_end_margin = 30.0
	junta.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	an.add_child(junta)
	for mi in pecas:
		mi.mesh = null
	_fundir_us += Time.get_ticks_usec() - t0
	return junta


## Os moldes da sonda morta, um por modelo (na prática, um só).
static var _moldes := {}
## Quanto tempo as sondas mortas levaram para fundir, desde o começo (µs), para o log.
static var _fundir_us := 0


## O molde: por material, [{mat, itens: [[peça, vértices, normais, índices]], cores, uv, tem_cor, tem_uv}]. Os
## índices de cada peça já vêm com o deslocamento dela na malha junta, e os das peças espelhadas (escala negativa)
## com os triângulos ao contrário, que senão viram do avesso.
static func _molde(pecas: Array[MeshInstance3D], xfs: Array[Transform3D]) -> Array:
	var grupos := {}
	var ordem: Array = []
	for i in pecas.size():
		var mi := pecas[i]
		var espelho := xfs[i].basis.determinant() < 0.0
		for sup in mi.mesh.get_surface_count():
			var mat := _mat_de(mi, sup)
			var id := mat.get_instance_id() if mat else 0
			if not grupos.has(id):
				grupos[id] = {"mat": mat, "itens": [], "cores": PackedColorArray(), "uv": PackedVector2Array(), "n": 0,
					"tem_cor": false, "tem_uv": false}
				ordem.append(id)
			var g: Dictionary = grupos[id]
			var arr := mi.mesh.surface_get_arrays(sup)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n := vs.size()
			var ns: PackedVector3Array
			if arr[Mesh.ARRAY_NORMAL] != null:
				ns = arr[Mesh.ARRAY_NORMAL]
			else:
				ns.resize(n)
				ns.fill(Vector3.UP)
			var cs: PackedColorArray
			if arr[Mesh.ARRAY_COLOR] != null:
				cs = arr[Mesh.ARRAY_COLOR]
				g["tem_cor"] = true
			else:
				cs.resize(n)
				cs.fill(Color.WHITE)  # (o que o shader lê quando a malha não tem cor)
			var gc: PackedColorArray = g["cores"]  # (os Packed vêm copiados: guarda de volta)
			gc.append_array(cs)
			g["cores"] = gc
			var uv: PackedVector2Array
			if arr[Mesh.ARRAY_TEX_UV] != null:
				uv = arr[Mesh.ARRAY_TEX_UV]
				g["tem_uv"] = true
			else:
				uv.resize(n)
			var gu: PackedVector2Array = g["uv"]
			gu.append_array(uv)
			g["uv"] = gu
			var idx: PackedInt32Array
			if arr[Mesh.ARRAY_INDEX] != null:
				idx = arr[Mesh.ARRAY_INDEX]
			else:
				idx.resize(n)
				for t in n:
					idx[t] = t
			var base: int = g["n"]
			var fora := PackedInt32Array()
			fora.resize(idx.size())
			for t in range(0, idx.size() - 2, 3):
				fora[t] = idx[t] + base
				fora[t + 1] = idx[t + (2 if espelho else 1)] + base
				fora[t + 2] = idx[t + (1 if espelho else 2)] + base
			g["itens"].append([i, vs, ns, fora])
			g["n"] = base + n
	var r: Array = []
	for id in ordem:
		r.append(grupos[id])
	return r


## O material que a superfície `sup` de `mi` desenha.
static func _mat_de(mi: MeshInstance3D, sup: int) -> Material:
	var mat := mi.get_surface_override_material(sup)
	if mat == null:
		mat = mi.material_override
	if mat == null:
		mat = mi.mesh.surface_get_material(sup)
	return mat


## Se `n` e os pais dele até `raiz` estão à mostra (vale também fora da árvore).
static func _a_mostra(n: Node, raiz: Node) -> bool:
	var p := n
	while p != null and p != raiz:
		if p is Node3D and not (p as Node3D).visible:
			return false
		p = p.get_parent()
	return true


## A ferrugem: a cor de cada peça escurecida para o marrom, áspera, suja, com as manchas do estrago e as luzes
## apagadas. Os destroços dividem os mesmos materiais.
static func _enferrujar(m: ShaderMaterial) -> ShaderMaterial:
	if _ferrugem.has(m):
		return _ferrugem[m]
	var f := m.duplicate() as ShaderMaterial
	var c: Color = m.get_shader_parameter("cor")
	var claro := (c.r + c.g + c.b) / 3.0
	var cv: Variant = m.get_shader_parameter("cor_vertice")  # (nulo nos materiais que ficam no padrão do shader, 0)
	if cv != null and float(cv) > 0.5:
		f.set_shader_parameter("ferrugem", 0.85)  # a cor de cada peça está nos vértices: o shader enferruja
	else:
		f.set_shader_parameter("cor", Color(0.4, 0.19, 0.08) * (0.45 + 0.75 * claro))
	f.set_shader_parameter("metal", 0.1)
	f.set_shader_parameter("aspero", 0.95)
	f.set_shader_parameter("sujeira", 1.8)
	f.set_shader_parameter("estrago", 0.5)
	f.set_shader_parameter("queimado", 0.08)
	f.set_shader_parameter("brilho_forca", 0.0)
	_ferrugem[m] = f
	return f


## A marca da luz: um brilho vermelho do mesmo tamanho na tela a qualquer distância, sem névoa (de noite chama de
## longe).
static func _material_marca() -> StandardMaterial3D:
	if _mat_marca:
		return _mat_marca
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.fixed_size = true
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.25, Color(1, 1, 1, 0.75))
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	tx.width = 64
	tx.height = 64
	m.albedo_texture = tx
	m.albedo_color = Color(1.0, 0.18, 0.1, 1.0)
	m.disable_fog = true
	_mat_marca = m
	return m


# ---------------------------------------------------------------- o laço

func _process(delta: float) -> void:
	if modo == null or modo.jogo == null:
		return
	_t += delta
	var noite := 1.0
	if modo.dia_noite:
		noite = smoothstep(0.6, 0.1, modo.dia_noite.luz)
	for d in lista:
		var k := _pisca(_t + float(d["fase"]) if fixa < 0.0 else fixa)
		if bool(d.get("viva", false)):
			k = _pisca_viva(_t + float(d["fase"]))
		var luz: OmniLight3D = d["luz"]
		luz.light_energy = LUZ * k * (0.3 + 0.7 * noite)
		luz.visible = k > 0.01
		var marca: MeshInstance3D = d["marca"]
		marca.visible = k > 0.01
		marca.transparency = 1.0 - k * (0.3 + 0.7 * noite)
	_olhar_t -= delta
	if _olhar_t <= 0.0:
		_olhar_t = 0.25
		_olhar()


## A luz: acende depressa, fica um pouco e apaga devagar, uma vez a cada `PISCA` s.
static func _pisca(t: float) -> float:
	var f := fmod(t, PISCA)
	return smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.5, 0.95, f))


## A sonda ainda ligada (o depois do fim, `Historia`): três piscadas curtas e uma pausa, a cada 2 s.
static func _pisca_viva(t: float) -> float:
	var f := fmod(t, 2.0)
	if f > 1.05:
		return 0.0
	var g := fmod(f, 0.35)
	return 1.4 * smoothstep(0.0, 0.04, g) * (1.0 - smoothstep(0.14, 0.24, g))


## Os destroços que a sonda vê (a menos de `VISTO` m) entram na bússola; os lugares que ela passa perto ficam
## conhecidos (a caixa-preta não aponta para eles).
func _olhar() -> void:
	var o := modo.onde()
	for d in lista:
		if bool(d["visto"]):
			continue
		var p: Vector3 = d["pos"]
		if Vector2(p.x - o.x, p.z - o.z).length() < VISTO:
			d["visto"] = true
			print("SONDA: destroço %d visto, a %d m" % [int(d["k"]), roundi(Vector2(p.x - o.x, p.z - o.z).length())])
	for l in modo.jogo.planeta.lugares:
		var q: Vector3 = l["pos"]
		if Vector2(q.x - o.x, q.z - o.z).length() <= HudJogo.LUGARES_PERTO:
			conhecidos[int(l["id"])] = true


# ---------------------------------------------------------------- a caixa-preta

## O destroço não lido mais perto da sonda, a até `LER_PERTO` m (a dica e o △), ou vazio.
func perto() -> Dictionary:
	if modo.corpo == null or modo.corpo.destruido:
		return {}
	var o := modo.onde()
	var melhor := {}
	var dm := LER_PERTO
	for d in lista:
		if bool(d["lido"]) or bool(d.get("viva", false)):  # (a ligada se resgata com um estudo)
			continue
		var p: Vector3 = d["pos"]
		var dist := Vector2(p.x - o.x, p.z - o.z).length()
		if dist <= dm:
			dm = dist
			melhor = d
	return melhor


## A caixa-preta do destroço `k` foi lida: marca e devolve a linha do diário (as que o arquivo da Terra ainda não
## tem primeiro, pela semente do planeta).
func ler(k: int) -> String:
	var d: Dictionary = lista[k]
	d["lido"] = true
	d["visto"] = true
	# a história (relatório §279): a queda do jogador, ou uma das sondas de antes que diz quem era
	var h: Historia = modo.jogo.historia if modo and modo.jogo else null
	if h:
		var s := h.linha_caixa(d)
		if not s.is_empty():
			d["historia"] = String(s["id"])
			d["sonda"] = int(s["n"])
			ArquivoTerra.contar_caixa()
			return String(s["t"])
	var lidas: Array = ArquivoTerra.diarios()
	var semente := TerrenoTeste.mundo().semente
	var i := posmod(semente * 7 + k * 5, DIARIO.size())
	for passo in DIARIO.size():
		var j := (i + passo) % DIARIO.size()
		if not lidas.has(j) and not _diario_aqui(j):
			i = j
			break
	d["diario"] = i
	ArquivoTerra.ler_caixa(i)
	return DIARIO[i]


## A linha `i` já saiu de outro destroço deste planeta?
func _diario_aqui(i: int) -> bool:
	for d in lista:
		if int(d.get("diario", -1)) == i:
			return true
	return false


## Para onde a sonda do destroço `k` ia: o lugar não lido mais perto dele que a sonda ainda não conhece (nem viu na
## bússola, nem outra caixa-preta mostrou); sem nenhum assim, o não lido mais perto ainda não mostrado. Ele entra na
## bússola de qualquer distância e o feixe dele acende. Devolve o lugar, ou vazio.
func revelar(k: int) -> Dictionary:
	var p: Vector3 = lista[k]["pos"]
	var lidos := modo.jogo.partida.pesquisa.lugares
	var melhor := {}
	var dm := INF
	for passo in 2:
		for l in modo.jogo.planeta.lugares:
			var id := int(l["id"])
			if lidos.has(id) or bool(l.get("revelado", false)) or (passo == 0 and conhecidos.has(id)):
				continue
			var d := Vector2(l["pos"].x - p.x, l["pos"].z - p.z).length()
			if d < dm:
				dm = d
				melhor = l
		if not melhor.is_empty():
			break
	if melhor.is_empty():
		return {}
	melhor["revelado"] = true
	modo.jogo.planeta.realcar_lugar(melhor)
	if modo.exploracao:
		modo.exploracao.ver(int(melhor["id"]), "caixa")  # (o mapa diz de onde ele veio, relatório §326)
	return melhor


## O save (relatório §166): os vistos, os lidos e a linha do diário de cada um, e os lugares conhecidos.
func retrato() -> Dictionary:
	var r := []
	for d in lista:
		r.append({"visto": d["visto"], "lido": d["lido"], "diario": int(d.get("diario", -1))})
	return {"lista": r, "conhecidos": conhecidos.keys()}


func restaurar(r: Dictionary) -> void:
	var l: Array = r.get("lista", [])
	for k in mini(l.size(), lista.size()):
		var d: Dictionary = l[k]
		lista[k]["visto"] = bool(d.get("visto", false))
		lista[k]["lido"] = bool(d.get("lido", false))
		if int(d.get("diario", -1)) >= 0:
			lista[k]["diario"] = int(d["diario"])
	for id in r.get("conhecidos", []):
		conhecidos[int(id)] = true


## Quantos foram lidos.
func lidos() -> int:
	return lista.filter(func(d: Dictionary) -> bool: return bool(d["lido"])).size()
