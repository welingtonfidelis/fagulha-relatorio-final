class_name Ninhos
extends Node3D
## Os ninhos de onde a horda sai (doc §37). Cinco em volta da base, a uns 200 m, onde o `Mundo` sorteou; de três
## jeitos, conforme o planeta:
## - a toca: um buraco fundo no chão, com a cratera de terra revirada e espinhos de quitina por cima da boca;
## - a colmeia: um monte torto de carne e resina, com três bocas no pé e respiros acesos no alto;
## - a planta gigante: um tronco torcido de 20 m com sacos de ovos na copa e tocas entre as raízes.
## Os modelos em alta (relatório §243, tools/ninhos_alta.py): `assets/ninhos/<tipo>_<v>.glb`, duas variações por tipo
## (`v` = k % 2), do Blender, com as texturas de foto (`marco_alto.gdshader`, as peles tingidas pelo bioma) e a brasa
## que acorda (`ninho_brasa.gdshader`). Sem o glb, o desenho por código de antes.
## A sonda pode destruir um ninho: mexido, ele acorda (as bocas acendem e soltam esporos) e solta guardas que caçam
## longe e rondam a boca; caído, rende biomassa. O ciclo antigo (a sirene, a horda saindo de um ninho e o ninho
## caído crescendo de novo) saiu na limpeza do relatório §162.

signal caiu(k: int)

const VIDA := 180.0
const GUARDAS := 5  # os guardas que saem quando mexem no ninho (e outra leva na metade da vida)
const GUARDA_RITMO := 3.0  # por segundo
const EXPLOSAO := 3.0  # o que estoura (granada, míssil, morteiro, canhão) fere o ninho 3× (doc §37)
const GOLPE_MAX := 0.5  # um golpe só tira até metade da vida: o canhão do cerco não derruba um ninho inteiro (doc §66)
const BIOMASSA := 25
const COR_BRILHO := Color(1.0, 0.38, 0.12)
## O quanto a cor do bioma (`_cores`) entra nas peles dos ninhos em alta (o resto é a cor da folha).
const TINTA := 0.6
## O raio de acerto em volta do meio (os tiros na cratera contam) e a altura de cada tipo.
const RAIO := {"toca": 8.0, "colmeia": 6.5, "planta": 4.0}
const ALTO := {"toca": 6.0, "colmeia": 12.0, "planta": 24.0}

var mundo: Mundo
var sim: Object
var partida: Partida
var base: Base
## Um por ninho: {k, tipo, pos (o chão no meio), bocas: Array[Vector3], vida, morto, guardas (levas soltas),
## acorda (0..1, o alvo), brilho (o de agora), mat, mat_folha, visual, corpo, luzes, esporos, alvo}
var lista: Array[Dictionary] = []
var _ruido: FastNoiseLite
var _shader: Shader
var _shader_folha: Shader
var _shader_brasa: Shader
var _som_t := 0.0
var _t := 0.0


func montar(m: Mundo, sim_: Object, partida_: Partida, base_: Base) -> void:
	mundo = m
	sim = sim_
	partida = partida_
	base = base_
	_ruido = FastNoiseLite.new()
	_ruido.seed = m.semente + 5
	_ruido.frequency = 0.9
	_ruido.fractal_octaves = 3
	_shader = load("res://scripts/jogo/ninho.gdshader")
	_shader_brasa = load("res://scripts/jogo/ninho_brasa.gdshader")
	_shader_folha = Shader.new()
	_shader_folha.code = _shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
	for k in m.ninhos.size():
		_montar_ninho(k, m.ninhos[k])


func _montar_ninho(k: int, d: Dictionary) -> void:
	var p2: Vector2 = d["pos"]
	var chao := mundo.altura(p2.x, p2.y) - mundo.cratera(p2.x, p2.y)
	var raiz := Node3D.new()
	raiz.name = "Ninho%d" % k
	add_child(raiz)
	raiz.position = Vector3(p2.x, chao, p2.y)
	var visual := Node3D.new()
	visual.name = "Visual"
	raiz.add_child(visual)
	var bocas: Array[Vector3] = []
	for b: Vector2 in d["bocas"]:
		bocas.append(Vector3(b.x, mundo.altura(b.x, b.y), b.y))
	var n := {"k": k, "tipo": String(d["tipo"]), "pos": raiz.position, "ang": float(d["ang"]), "bocas": bocas,
		"vida": VIDA, "morto": false, "guardas": 0, "acorda": 0.0, "brilho": 0.1, "acorda_t": 0.0,
		"raiz": raiz, "visual": visual, "luzes": [], "dano_t": 0.0}
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	raiz.add_child(corpo)
	n["corpo"] = corpo
	var glb := "res://assets/ninhos/%s_%d.glb" % [n["tipo"], k % 2]
	if ResourceLoader.exists(glb):
		_alto(n, glb, corpo)
	else:
		n["mat"] = _material(_shader)
		n["mat_folha"] = _material(_shader_folha)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var folhas := SurfaceTool.new()
		folhas.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cores := _cores()
		match n["tipo"]:
			"toca":
				_toca(st, n, cores)
			"colmeia":
				_colmeia(st, n, cores, corpo)
			"planta":
				_planta(st, folhas, n, cores, corpo)
		_malha(visual, st, n["mat"])
		if n["tipo"] == "planta":
			_malha(visual, folhas, n["mat_folha"])
	# uma luz em cada boca (e na copa da planta), apagada até o ninho acordar
	for b in bocas:
		n["luzes"].append(_luz(raiz, b - raiz.position + Vector3(0, 1.0, 0), 10.0))
	if n["tipo"] == "planta":
		n["luzes"].append(_luz(raiz, Vector3(n["copa"]), 16.0))
	n["esporos"] = _esporos(raiz, n)
	var alvo := Alvo.new()
	alvo.name = "Alvo"
	alvo.dono = self
	alvo.k = k
	raiz.add_child(alvo)
	alvo.position = Vector3(0, 2.0 if n["tipo"] != "planta" else 4.0, 0)
	n["alvo"] = alvo
	lista.append(n)
	# a base não constrói em cima do ninho; o enxame não atravessa o miolo do monte e do tronco
	if base:
		base.fechar_chao(p2.x - 15.0, p2.y - 15.0, p2.x + 15.0, p2.y + 15.0)
	var miolo := 4.2 if n["tipo"] == "colmeia" else (1.8 if n["tipo"] == "planta" else 0.0)
	if sim and miolo > 0.0:
		sim.bloquear(p2.x - miolo, p2.y - miolo, p2.x + miolo, p2.y + miolo, true)


# ---------------------------------------------------------------- consultas

## Os ninhos vivos (os índices).
func vivos() -> Array[int]:
	var r: Array[int] = []
	for n in lista:
		if not n["morto"]:
			r.append(int(n["k"]))
	return r


func pos(k: int) -> Vector3:
	return lista[k]["pos"]


func bocas(k: int) -> Array[Vector3]:
	return lista[k]["bocas"]


func tipo(k: int) -> String:
	return lista[k]["tipo"]


## O raio em volta de cada boca de onde os insetos saem.
func raio_boca(k: int) -> float:
	return 1.6 if lista[k]["tipo"] == "toca" else 1.1


func morto(k: int) -> bool:
	return lista[k]["morto"]


## O ninho acorda: `forca` 1 soltando os guardas (por `segundos`; depois volta a meio acordado até a horda acabar).
func acordar(k: int, forca: float, segundos := 0.0) -> void:
	if k < 0 or k >= lista.size():
		return
	var n: Dictionary = lista[k]
	n["acorda"] = maxf(float(n["acorda"]), forca) if segundos <= 0.0 else forca
	n["acorda_t"] = segundos


# ---------------------------------------------------------------- o dano

## Um tiro, um estouro ou um golpe em `ponto` (pelo grupo "maquinas", via `Alvo`): conta se cai no ninho `k`.
func ferir(k: int, ponto: Vector3, dano: float, area: float) -> void:
	var n: Dictionary = lista[k]
	if n["morto"] or dano <= 0.0:
		return
	var p: Vector3 = n["pos"]
	var r: float = RAIO[n["tipo"]] + area
	if Vector2(ponto.x - p.x, ponto.z - p.z).length() > r:
		return
	if ponto.y < p.y - 7.0 or ponto.y > p.y + float(ALTO[n["tipo"]]) + 2.0:
		return
	n["vida"] = float(n["vida"]) - minf(dano * (EXPLOSAO if area > 0.0 else 1.0), VIDA * GOLPE_MAX)
	n["dano_t"] = 0.25
	if _som_t <= 0.0:
		_som_t = 0.35
		var s := Som.toque3d(self, "acido", ponto, -6.0, 10.0, 120.0)
		if s:
			s.pitch_scale = randf_range(0.45, 0.6)
	if float(n["vida"]) <= 0.0:
		_cair(k)
		return
	# mexeram no ninho: os guardas saem (de novo na metade da vida)
	var levas := 1 if float(n["vida"]) > VIDA * 0.5 else 2
	if int(n["guardas"]) < levas and partida and partida.fase != Partida.Fase.HORDA:
		n["guardas"] = levas
		_soltar_guardas(k)


func _soltar_guardas(k: int) -> void:
	if sim == null:
		return
	var n: Dictionary = lista[k]
	var bs: Array[Vector3] = n["bocas"]
	for b in bs.size():  # os corredores (espécie 0)
		var aqui := GUARDAS / bs.size() + (1 if b < GUARDAS % bs.size() else 0)
		if aqui > 0:
			sim.soltar_guarda(aqui, bs[b], raio_boca(k), 0, k, GUARDA_RITMO / bs.size())
	acordar(k, 1.0, 6.0)


func _cair(k: int) -> void:
	var n: Dictionary = lista[k]
	n["morto"] = true
	n["vida"] = 0.0
	n["acorda"] = 0.0
	(n["alvo"] as Alvo).desligada = true
	var p: Vector3 = n["pos"]
	Som.toque3d(self, "explosao_2", p + Vector3(0, 2, 0), 2.0, 25.0, 300.0)
	EfeitosTiro.explosao(self, p + Vector3(0, 1.5, 0), 5.0)
	_queimar(n, true)
	if partida:
		partida.biomassa += BIOMASSA
	caiu.emit(k)


## O desenho do ninho caído (queimado, afundado) ou vivo de novo.
func _queimar(n: Dictionary, sim_: bool, na_hora := false) -> void:
	var visual: Node3D = n["visual"]
	var mats: Array = n.get("mats", [n["mat"], n["mat_folha"]])
	var afunda := 0.0 if not sim_ else (-1.4 if n["tipo"] == "colmeia" else (-0.6 if n["tipo"] == "planta" else -0.3))
	var inclina := 0.0 if not sim_ else (0.12 if n["tipo"] == "planta" else 0.0)
	if na_hora:
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("morto", 1.0 if sim_ else 0.0)
		visual.position.y = afunda
		visual.rotation.z = inclina
		return
	var tw := create_tween().set_parallel(true)
	for m: ShaderMaterial in mats:
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("morto", v), 0.0 if sim_ else 1.0, 1.0 if sim_ else 0.0, 2.5 if sim_ else 6.0)
	tw.tween_property(visual, "position:y", afunda, 3.0 if sim_ else 6.0).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(visual, "rotation:z", inclina, 3.0 if sim_ else 6.0)


# ---------------------------------------------------------------- o save (relatório §166)

func retrato() -> Array:
	var r := []
	for n in lista:
		r.append({"vida": n["vida"], "morto": n["morto"], "guardas": n["guardas"]})
	return r


## Os ninhos como estavam: os caídos voltam já queimados (sem a explosão).
func restaurar(r: Array) -> void:
	for k in mini(r.size(), lista.size()):
		var n: Dictionary = lista[k]
		var d: Dictionary = r[k]
		n["vida"] = float(d.get("vida", VIDA))
		n["morto"] = bool(d.get("morto", false))
		n["guardas"] = int(d.get("guardas", 0))
		n["acorda"] = 0.0
		(n["alvo"] as Alvo).desligada = n["morto"]
		if n["morto"]:
			_queimar(n, true, true)


# ---------------------------------------------------------------- o laço

func _process(delta: float) -> void:
	_t += delta
	_som_t -= delta
	for n in lista:
		if float(n["acorda_t"]) > 0.0:
			n["acorda_t"] = float(n["acorda_t"]) - delta
			if float(n["acorda_t"]) <= 0.0:
				n["acorda"] = 0.35 if partida and partida.fase == Partida.Fase.HORDA else 0.0
		var alvo: float = 0.0 if n["morto"] else maxf(0.08, float(n["acorda"]))
		if float(n["dano_t"]) > 0.0:
			n["dano_t"] = float(n["dano_t"]) - delta
			alvo = maxf(alvo, 0.9)
		var b := move_toward(float(n["brilho"]), alvo, delta * 0.8)
		if absf(b - float(n["brilho"])) > 0.0005:
			n["brilho"] = b
			(n["mat"] as ShaderMaterial).set_shader_parameter("brilho", b)
			(n["mat_folha"] as ShaderMaterial).set_shader_parameter("brilho", b)
		var pulso := 0.75 + 0.25 * sin(_t * 3.2 + float(n["k"]) * 1.7)
		for l: OmniLight3D in n["luzes"]:
			l.light_energy = b * 2.4 * pulso
			l.visible = b > 0.05
		(n["esporos"] as GPUParticles3D).emitting = b > 0.45


# ---------------------------------------------------------------- o desenho

## O ninho em alta (relatório §243, tools/ninhos_alta.py): o modelo do Blender girado pelo ângulo do ninho e deitado no
## relevo (a cratera das bocas já vem desenhada nele, com a mesma conta do `Mundo.cratera`), as peles tingidas pelo
## bioma e a brasa (a das bocas, das veias e dos sacos) que acorda. O corpo sólido sai da `Colisao` do modelo (a toca
## não tem: a cratera é do relevo, e os espinhos ficam no alto).
func _alto(n: Dictionary, caminho: String, corpo: StaticBody3D) -> void:
	var visual: Node3D = n["visual"]
	var cena := (load(caminho) as PackedScene).instantiate() as Node3D
	cena.name = "Modelo"
	visual.add_child(cena)
	cena.rotation.y = -float(n["ang"])
	var brasa := ShaderMaterial.new()
	brasa.shader = _shader_brasa
	brasa.set_shader_parameter("brilho_cor", COR_BRILHO)
	n["mat"] = brasa
	n["mat_folha"] = brasa
	var mats: Array = [brasa]
	var tintas := _tintas()
	var feitos := {}
	var col: MeshInstance3D = null
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Colisao"):
			col = mi
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			var nome: String = m.resource_name if m != null else ""
			if nome.begins_with("luz_"):
				mi.set_surface_override_material(s, brasa)
			elif PelesAlto.D.has(nome):
				if not feitos.has(nome):
					var pm := LugaresVisual._material_alto(nome).duplicate() as ShaderMaterial
					if tintas.has(nome):
						pm.set_shader_parameter("cor_a", tintas[nome][0])
						pm.set_shader_parameter("cor_b", tintas[nome][1])
					feitos[nome] = pm
					mats.append(pm)
				mi.set_surface_override_material(s, feitos[nome])
	n["mats"] = mats
	var raiz: Node3D = n["raiz"]
	LugaresVisual.deitar(raiz, func(x: float, z: float) -> float: return mundo.altura(x, z) - mundo.cratera(x, z), true)
	if col:
		if n["tipo"] != "toca":
			var xf := Solido._relativo(col, raiz)
			var faces := col.mesh.get_faces()
			for i in faces.size():
				faces[i] = xf * faces[i]
			var forma := ConcavePolygonShape3D.new()
			forma.set_faces(faces)
			var cs := CollisionShape3D.new()
			cs.shape = forma
			corpo.add_child(cs)
		col.get_parent().remove_child(col)
		col.queue_free()
	if n["tipo"] == "planta":  # a copa, onde fica a luz (a linha do tronco do tools/ninhos_alta.espinha_planta)
		var torce := Vector3(cos(-0.8), 0.0, sin(-0.8))
		var topo := torce * (sin(2.4) * 2.6 + 1.2) + Vector3(-torce.z, 0.0, torce.x) * sin(4.0) * 0.8 + Vector3(0, 21.0, 0)
		n["copa"] = (topo + Vector3(0, -2.0, 0)).rotated(Vector3.UP, -float(n["ang"]))


## As cores do bioma nas peles dos ninhos em alta: [a, b] de cada pele, a da folha puxada `TINTA` para a do bioma.
func _tintas() -> Dictionary:
	var c := _cores()
	var barro: Color = (c["quitina"] as Color).lerp(c["carne"], 0.45)
	var casca: Color = (c["carne"] as Color).lerp(Color(0.24, 0.18, 0.14), 0.4)
	var r := {}
	for par: Array in [["alto_ninho_carne", c["carne"]], ["alto_ninho_quitina", c["quitina"]], ["alto_ninho_barro", barro],
			["alto_ninho_casca", casca], ["alto_ninho_folha", c["folha"]]]:
		var d: Dictionary = PelesAlto.D.get(par[0], {})
		var cor: Color = par[1]
		var a0: Color = d.get("cor_a", cor)
		var b0: Color = d.get("cor_b", cor)
		r[par[0]] = [a0.lerp(cor.lightened(0.12), TINTA), b0.lerp(cor.darkened(0.05), TINTA)]
	return r


func _material(sh: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ruido", Acabamento.ruido())
	m.set_shader_parameter("brilho_cor", COR_BRILHO)
	m.set_shader_parameter("molhado", 0.8 if mundo.bioma in ["alagado", "floresta"] else 0.45)
	return m


## As cores do ninho, puxadas do chão do planeta: carne, quitina, folha, a boca escura.
func _cores() -> Dictionary:
	var carne := mundo.cor_encosta.lerp(Color(0.34, 0.2, 0.15), 0.6)
	var quitina := mundo.cor_plano.lerp(Color(0.72, 0.64, 0.5), 0.4).darkened(0.15)
	var folha := Color(0.3, 0.24, 0.17)
	match mundo.bioma:
		"floresta":
			carne = carne.lerp(Color(0.3, 0.16, 0.24), 0.4)
			folha = Color(0.2, 0.16, 0.26)
		"alagado":
			carne = carne.lerp(Color(0.22, 0.24, 0.16), 0.35)
			folha = Color(0.18, 0.25, 0.15)
		"gelo":
			carne = carne.lerp(Color(0.5, 0.56, 0.64), 0.3)
			quitina = quitina.lerp(Color(0.8, 0.86, 0.92), 0.3)
			folha = Color(0.3, 0.34, 0.4)
		"deserto":
			quitina = quitina.lerp(Color(0.8, 0.68, 0.48), 0.3)
	var boca := Color(0.06, 0.03, 0.025)
	boca.a = 0.0  # brilha inteira
	return {"carne": carne, "quitina": quitina, "folha": folha, "boca": boca, "veia": Color(carne.r, carne.g, carne.b, 0.55)}


func _malha(pai: Node3D, st: SurfaceTool, mat: Material) -> void:
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	pai.add_child(mi)


func _luz(pai: Node3D, onde: Vector3, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = COR_BRILHO
	l.omni_range = alcance
	l.light_energy = 0.0
	l.shadow_enabled = false
	l.position = onde
	l.visible = false
	pai.add_child(l)
	return l


## Os esporos que sobem das bocas quando o ninho acorda.
func _esporos(pai: Node3D, n: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 4.0
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-14, -6, -14), Vector3(28, 30, 28))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	var bs: Array[Vector3] = n["bocas"]
	var raiz: Node3D = n["raiz"]
	var meio := Vector3.ZERO
	for b in bs:
		meio += b - raiz.position
	meio /= maxf(1.0, bs.size())
	var abre := 2.0 if bs.size() == 1 else 6.0
	pm.emission_box_extents = Vector3(abre, 0.5, abre)
	pm.direction = Vector3.UP
	pm.spread = 30.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3(0, 0.25, 0)
	pm.damping_min = 0.3
	pm.damping_max = 0.6
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1.0, 0.55, 0.25, 0.0))
	rampa.set_color(1, Color(0.4, 0.25, 0.15, 0.0))
	rampa.add_point(0.15, Color(1.0, 0.5, 0.2, 0.55))
	rampa.add_point(0.7, Color(0.5, 0.3, 0.18, 0.3))
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	pm.color_ramp = gt
	p.process_material = pm
	var q := SphereMesh.new()  # bolinhas (um quadrado sem textura aparecia como quadradinho)
	q.radius = 0.09
	q.height = 0.18
	q.radial_segments = 6
	q.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = COR_BRILHO
	mat.emission_energy_multiplier = 0.8
	q.material = mat
	p.draw_pass_1 = q
	p.position = meio + Vector3(0, 0.6, 0)
	pai.add_child(p)
	return p


## A toca: a cratera é do relevo (`Mundo.cratera`); aqui vão a boca escura no fundo, os lábios em volta e os
## espinhos de quitina que se curvam por cima.
func _toca(st: SurfaceTool, n: Dictionary, c: Dictionary) -> void:
	var raiz: Node3D = n["raiz"]
	var b: Vector3 = n["bocas"][0] - raiz.position
	_boca_funda(st, b, 2.3, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = mundo.semente + int(n["k"]) * 17
	var esp := 9
	for k in esp:
		var a := float(n["ang"]) + k * TAU / esp + rng.randf_range(-0.15, 0.15)
		var dir := Vector3(cos(a), 0, sin(a))
		var r0 := rng.randf_range(6.6, 7.6)
		var p0 := _chao_local(raiz, dir * r0) - Vector3(0, 0.4, 0)
		var alto := rng.randf_range(3.6, 5.6)
		var p1 := p0 + dir * -1.2 + Vector3(0, alto * 0.75, 0)
		var p2 := Vector3(dir.x * rng.randf_range(2.4, 3.6), p0.y + alto, dir.z * rng.randf_range(2.4, 3.6))
		var grosso := rng.randf_range(0.45, 0.65)
		_tubo(st, _bezier(p0, p1, p2, 9), _afina(grosso, 0.04, 9, 1.4), c["quitina"], 7, c["quitina"].darkened(0.5), 0.08)
	# cascas e restos em volta da borda
	for k in 7:
		var a := rng.randf() * TAU
		var p := _chao_local(raiz, Vector3(cos(a), 0, sin(a)) * rng.randf_range(8.0, 11.5))
		_bolha(st, p, Vector3(0.6, 0.25, 0.9) * rng.randf_range(0.7, 1.3), 0.25, c["quitina"].darkened(0.3), 5, 8, k * 3.1)


## A colmeia: um cupinzeiro de torres de barro com caneluras, coladas num pé largo; três bocas em arco no pé
## (viradas para fora, entre as torres) e respiros acesos nas torres.
func _colmeia(st: SurfaceTool, n: Dictionary, c: Dictionary, corpo: StaticBody3D) -> void:
	var raiz: Node3D = n["raiz"]
	var barro: Color = (c["quitina"] as Color).lerp(c["carne"], 0.45)
	var a0 := float(n["ang"])
	var rng := RandomNumberGenerator.new()
	rng.seed = mundo.semente + int(n["k"]) * 31
	# o pé: um monte baixo e largo, meio enterrado
	_bolha(st, Vector3(0, -0.5, 0), Vector3(5.0, 2.7, 4.8), 0.18, barro.darkened(0.1), 12, 18, 1.7)
	# as torres: a do meio, a mais alta, e uma entre cada par de bocas, abertas para fora; mais duas baixinhas
	var torres: Array = [[Vector3.ZERO, 13.5, 2.2, Vector3.ZERO]]
	for k in 3:
		var a := a0 + PI / 3.0 + k * TAU / 3.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		torres.append([d * rng.randf_range(2.4, 2.9), rng.randf_range(7.0, 10.5), rng.randf_range(1.35, 1.65), d])
	for k in 2:
		var a := a0 + PI / 3.0 + (k * 2 + 1) * TAU / 6.0 + rng.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a))
		torres.append([d * 3.4, rng.randf_range(4.0, 5.5), rng.randf_range(0.8, 1.0), d])
	var respiros: Array = []
	for k in torres.size():
		var tr: Array = torres[k]
		var p0: Vector3 = tr[0]
		var alto: float = tr[1]
		var grosso: float = tr[2]
		var fora: Vector3 = tr[3]
		var pts: Array[Vector3] = []
		var rs: Array[float] = []
		var m := 11
		for i in m:
			var t := float(i) / (m - 1)
			var torto := Vector3(sin(t * 4.0 + k * 1.3), 0, cos(t * 3.3 + k * 2.1)) * 0.18 * t
			pts.append(p0 + fora * (1.1 * t * t) + torto + Vector3(0, 0.6 + t * alto, 0))
			rs.append(lerpf(grosso, 0.22, pow(t, 0.85)) * (1.0 + 0.09 * sin(i * 1.9 + k * 0.7)))
		_tubo(st, pts, rs, barro, 12, barro.lightened(0.14), 0.13)
		# o respiro: uma boca pequena virada para fora, a dois terços da torre
		if k < 4:
			var i := int(m * 0.62)
			var para := fora if fora != Vector3.ZERO else Vector3(cos(a0 + PI), 0, sin(a0 + PI))
			respiros.append([pts[i] + para * rs[i] * 0.92, para, rs[i]])
	# contrafortes entre a torre do meio e as outras
	for k in range(1, 4):
		var tr: Array = torres[k]
		var meio: Vector3 = (tr[0] as Vector3) * 0.5 + Vector3(0, 2.6, 0)
		_bolha(st, meio, Vector3(1.6, 2.4, 1.6), 0.2, barro.darkened(0.05), 8, 12, 5.0 + k)
	# as bocas no pé: um capuz de barro e a boca escura em arco, com o lábio em volta
	for b: Vector3 in n["bocas"]:
		var dir := Vector3(b.x - raiz.position.x, 0, b.z - raiz.position.z).normalized()
		var lado := dir.cross(Vector3.UP).normalized()
		var giro := Basis(lado, Vector3.UP, dir)
		_bolha(st, dir * 4.3 + Vector3(0, 0.9, 0), Vector3(2.1, 2.0, 2.1), 0.15, barro.darkened(0.05), 9, 14, dir.x * 7.0)
		var meio := dir * 6.15 + Vector3(0, 1.05, 0)
		_bolha(st, meio, Vector3(1.15, 1.05, 0.4), 0.06, c["boca"], 9, 14, meio.x, giro, true)
		var anel: Array[Vector3] = []
		var rs: Array[float] = []
		for i in 13:
			var a := TAU * i / 12.0
			anel.append(meio + dir * 0.1 + lado * cos(a) * 1.22 + Vector3.UP * sin(a) * 1.12)
			rs.append(0.3)
		_tubo(st, anel, rs, barro.darkened(0.3), 6, Color(), 0.0, false)
	for r: Array in respiros:
		var para: Vector3 = r[1]
		var lado := para.cross(Vector3.UP).normalized()
		_bolha(st, r[0], Vector3(0.5, 0.42, 0.2) * clampf(float(r[2]) / 1.1, 0.7, 1.2), 0.05, c["boca"], 6, 8, float(r[2]), Basis(lado, Vector3.UP, para), true)
	var forma := CylinderShape3D.new()
	forma.radius = 4.8
	forma.height = 4.4
	_forma(corpo, forma, Vector3(0, 1.2, 0))
	for k in 4:
		var tr: Array = torres[k]
		var f := CylinderShape3D.new()
		f.radius = float(tr[2]) * 0.85
		f.height = float(tr[1]) - 1.5
		_forma(corpo, f, (tr[0] as Vector3) + (tr[3] as Vector3) * 0.4 + Vector3(0, 0.6 + (float(tr[1]) - 1.5) * 0.5 + 1.0, 0))


## A planta gigante: o tronco torcido, as raízes em arco (as tocas ficam entre elas), os sacos de ovos e as folhas
## caídas na copa.
func _planta(st: SurfaceTool, folhas: SurfaceTool, n: Dictionary, c: Dictionary, corpo: StaticBody3D) -> void:
	var raiz: Node3D = n["raiz"]
	var a0 := float(n["ang"])
	var torce := Vector3(cos(a0 - 0.8), 0, sin(a0 - 0.8))
	var casca: Color = c["carne"].lerp(Color(0.24, 0.18, 0.14), 0.4)
	var pts: Array[Vector3] = []
	var rs: Array[float] = []
	for i in 14:
		var t := i / 13.0
		var lado := torce * (sin(t * 2.4) * 2.6 + t * 1.2) + torce.cross(Vector3.UP) * sin(t * 4.0) * 0.8
		pts.append(lado + Vector3(0, -1.0 + 22.0 * t, 0))
		rs.append(lerpf(2.1, 0.85, t) * (1.0 + 0.8 * pow(1.0 - t, 6.0)))
	_tubo(st, pts, rs, casca, 14, casca.darkened(0.2), 0.12)
	var topo := pts[pts.size() - 1]
	n["copa"] = topo + Vector3(0, -2.0, 0)
	# as raízes, fora das bocas
	var rng := RandomNumberGenerator.new()
	rng.seed = mundo.semente + int(n["k"]) * 29
	var angs_bocas: Array[float] = []
	for b: Vector3 in n["bocas"]:
		angs_bocas.append(atan2(b.z - raiz.position.z, b.x - raiz.position.x))
	for k in 8:
		var a := a0 + k * TAU / 8.0 + rng.randf_range(-0.1, 0.1)
		var longe_da_boca := true
		for ab in angs_bocas:
			if absf(angle_difference(a, ab)) < 0.42:
				longe_da_boca = false
		if not longe_da_boca:
			continue
		var d := Vector3(cos(a), 0, sin(a))
		var p0 := d * 1.4 + Vector3(0, rng.randf_range(2.2, 3.4), 0)
		var p1 := d * 4.2 + Vector3(0, rng.randf_range(2.6, 3.6), 0)
		var p2 := _chao_local(raiz, d * rng.randf_range(7.0, 8.6)) - Vector3(0, 0.8, 0)
		_tubo(st, _bezier(p0, p1, p2, 8), _afina(rng.randf_range(0.8, 1.0), 0.3, 8, 0.8), casca.darkened(0.1), 8)
		var forma := CylinderShape3D.new()
		forma.radius = 0.6
		forma.height = 3.0
		_forma(corpo, forma, (p1 + p2) * 0.5)
	# as tocas entre as raízes
	for b: Vector3 in n["bocas"]:
		_boca_funda(st, b - raiz.position, 1.3, c)
	# os sacos de ovos pendurados na copa, com veias acesas
	_bolha(st, topo + Vector3(0, 0.3, 0), Vector3(1.6, 1.3, 1.6), 0.2, casca, 10, 14, 3.3)
	for k in 5:
		var a := a0 + k * TAU / 5.0 + 0.3
		var p := topo + Vector3(cos(a) * 2.0, -1.4 - (k % 2) * 1.1, sin(a) * 2.0)
		var s := rng.randf_range(0.8, 1.15)
		_bolha(st, p, Vector3(1.2, 1.8, 1.2) * s, 0.18, c["veia"], 10, 12, 5.0 + k)
		var haste: Array[Vector3] = [topo + Vector3(cos(a) * 0.6, 0.2, sin(a) * 0.6), p + Vector3(0, 1.4 * s, 0)]
		var hr: Array[float] = [0.25, 0.18]
		_tubo(st, haste, hr, casca, 5)
	# as folhas caídas
	for k in 7:
		var a := a0 + k * TAU / 7.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var comp := rng.randf_range(8.5, 12.0)
		var fpts: Array[Vector3] = []
		var larg: Array[float] = []
		for i in 9:
			var t := i / 8.0
			fpts.append(topo + d * (0.6 + t * comp) + Vector3(0, 1.0 + 2.6 * sin(t * PI * 0.7) - 5.5 * t * t, 0))
			larg.append(2.1 * sin(PI * minf(t * 1.15 + 0.08, 1.0)) + 0.1)
		_folha(folhas, fpts, larg, d.cross(Vector3.UP), c["folha"])
	var tronco := CylinderShape3D.new()
	tronco.radius = 2.0
	tronco.height = 20.0
	_forma(corpo, tronco, Vector3(torce.x * 1.5, 9.0, torce.z * 1.5))


## O fundo de uma toca: uma bolha escura e acesa por dentro, com lábios de carne em volta.
func _boca_funda(st: SurfaceTool, b: Vector3, r: float, c: Dictionary) -> void:
	_bolha(st, b + Vector3(0, -0.25, 0), Vector3(r * 0.95, r * 0.95, r * 0.28), 0.12, c["boca"], 8, 14, b.x, Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), true)
	var anel: Array[Vector3] = []
	var rs: Array[float] = []
	for i in 15:
		var a := TAU * i / 14.0
		anel.append(b + Vector3(cos(a) * r, 0.05 + 0.15 * sin(a * 3.0), sin(a) * r))
		rs.append(r * 0.2)
	_tubo(st, anel, rs, (c["carne"] as Color).darkened(0.2), 7, Color(), 0.1, false)


func _forma(corpo: StaticBody3D, forma: Shape3D, onde: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = onde
	corpo.add_child(cs)


## O chão em `p` (relativo ao meio do ninho), em coordenadas do ninho.
func _chao_local(raiz: Node3D, p: Vector3) -> Vector3:
	var x := raiz.position.x + p.x
	var z := raiz.position.z + p.z
	return Vector3(p.x, mundo.altura(x, z) - raiz.position.y, p.z)


func _bezier(a: Vector3, b: Vector3, c: Vector3, n: int) -> Array[Vector3]:
	var r: Array[Vector3] = []
	for i in n:
		var t := float(i) / (n - 1)
		r.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return r


func _afina(de: float, ate: float, n: int, curva := 1.0) -> Array[float]:
	var r: Array[float] = []
	for i in n:
		r.append(lerpf(de, ate, pow(float(i) / (n - 1), curva)))
	return r


# ---------------------------------------------------------------- as peças (SurfaceTool, cor nos vértices)

## Um triângulo virado para `fora` (na Godot a frente é horária: o produto aponta para dentro).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, fora: Vector3) -> void:
	if (b - a).cross(c - a).dot(fora) > 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


## Uma bolha torta: um elipsoide de raios `r` (girado por `giro`) deformado pelo ruído, mais escura embaixo. Com `meio`,
## só o meio da frente (+z) brilha e a borda fica escura: a boca funda.
func _bolha(st: SurfaceTool, c: Vector3, r: Vector3, amp: float, cor: Color, lat := 10, lon := 16, semente := 0.0, giro := Basis(), meio := false) -> void:
	var pts: Array[Vector3] = []
	var cores: Array[Color] = []
	var s := Vector3(semente * 1.3, semente * 0.7, semente * 2.1)
	for i in lat + 1:
		var th := PI * i / lat
		for k in lon:
			var ph := TAU * k / lon
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var f := 1.0 + amp * _ruido.get_noise_3dv(d * 1.6 + s)
			pts.append(c + giro * (Vector3(d.x * r.x, d.y * r.y, d.z * r.z) * f))
			var cc := cor.darkened(0.35 * (0.5 - d.y * 0.5))
			cc.a = lerpf(1.0, cor.a, smoothstep(0.25, 0.92, d.z)) if meio else cor.a
			cores.append(cc)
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
				_tri(st, p0, p1, p2, cores[t[0]], cores[t[1]], cores[t[2]], (p0 + p1 + p2) / 3.0 - c)


## Um tubo pelos `pts`, com o raio `rs` em cada um. `sulcos` enruga a volta; `tampa` fecha a ponta.
func _tubo(st: SurfaceTool, pts: Array[Vector3], rs: Array[float], cor: Color, lados := 10, ponta := Color(), sulcos := 0.0, tampa := true) -> void:
	var n := pts.size()
	if n < 2:
		return
	var t0 := (pts[1] - pts[0]).normalized()
	var u := t0.cross(Vector3.UP if absf(t0.y) < 0.9 else Vector3.RIGHT).normalized()
	var aneis: Array = []
	for i in n:
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		u = (u - t * u.dot(t)).normalized()
		var v := t.cross(u)
		var anel: Array[Vector3] = []
		for k in lados:
			var a := TAU * k / lados
			var rr := rs[i] * (1.0 + sulcos * sin(a * 5.0 + i * 0.5))
			anel.append(pts[i] + (u * cos(a) + v * sin(a)) * rr)
		aneis.append(anel)
	var com_ponta := ponta != Color()
	for i in n - 1:
		var c0 := cor.lerp(ponta, float(i) / (n - 1)) if com_ponta else cor
		var c1 := cor.lerp(ponta, float(i + 1) / (n - 1)) if com_ponta else cor
		c0.a = cor.a
		c1.a = cor.a
		for k in lados:
			var k1 := (k + 1) % lados
			var a: Vector3 = aneis[i][k]
			var b: Vector3 = aneis[i][k1]
			var c: Vector3 = aneis[i + 1][k]
			var d: Vector3 = aneis[i + 1][k1]
			var fora := (a + b + c + d) * 0.25 - (pts[i] + pts[i + 1]) * 0.5
			_tri(st, a, b, c, c0, c0, c1, fora)
			_tri(st, b, d, c, c0, c1, c1, fora)
	if tampa:
		var dir := (pts[n - 1] - pts[n - 2]).normalized()
		var fim := pts[n - 1] + dir * rs[n - 1]
		var cf := ponta if com_ponta else cor
		cf.a = cor.a
		for k in lados:
			var a: Vector3 = aneis[n - 1][k]
			var b: Vector3 = aneis[n - 1][(k + 1) % lados]
			_tri(st, a, b, fim, cf, cf, cf, (a + b + fim) / 3.0 - pts[n - 1] + dir * 0.01)


## Uma folha: uma fita pelos `pts`, larga `larg`, com a nervura no meio levantada (desenhada dos dois lados).
func _folha(st: SurfaceTool, pts: Array[Vector3], larg: Array[float], lado: Vector3, cor: Color) -> void:
	var n := pts.size()
	for i in n - 1:
		var c0 := cor.lerp(cor.lightened(0.2), float(i) / n)
		var e0 := pts[i] - lado * larg[i] * 0.5 - Vector3(0, larg[i] * 0.12, 0)
		var m0 := pts[i]
		var d0 := pts[i] + lado * larg[i] * 0.5 - Vector3(0, larg[i] * 0.12, 0)
		var e1 := pts[i + 1] - lado * larg[i + 1] * 0.5 - Vector3(0, larg[i + 1] * 0.12, 0)
		var m1 := pts[i + 1]
		var d1 := pts[i + 1] + lado * larg[i + 1] * 0.5 - Vector3(0, larg[i + 1] * 0.12, 0)
		for q: Array in [[e0, m0, e1], [m0, m1, e1], [m0, d0, m1], [d0, d1, m1]]:
			_tri(st, q[0], q[1], q[2], c0, c0, c0, Vector3.UP)


## O que o grupo "maquinas" vê do ninho: as armas e a trava dos mísseis o acham por aqui.
class Alvo extends Node3D:
	var dono: Ninhos
	var k := 0
	var desligada := false  # morto: a trava (`ponto_de_trava`) não o acha mais

	func _ready() -> void:
		add_to_group("maquinas")

	func ponto_de_trava() -> Vector3:
		return Vector3.INF if desligada else global_position

	func raio_acerto() -> float:
		return float(Ninhos.RAIO[dono.tipo(k)])

	func levar_tiro(ponto: Vector3, dano: float, area: float) -> void:
		dono.ferir(k, ponto, dano, area)

	func levar_impacto(onde: Vector3) -> void:
		dono.ferir(k, onde, 3.0, 3.0)
