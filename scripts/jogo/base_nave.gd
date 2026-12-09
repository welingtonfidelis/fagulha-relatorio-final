class_name BaseNave
extends Node3D
## A base A3 (docs/VISUAL-BASE.md §8–§9; relatório §182): a nave que se abre e os prédios impressos em volta. Tudo
## é só visual (GDD §2: a base nunca é atacada), no relógio do planeta (`relogio`, o tempo da sonda, que o save
## guarda), e cada coisa sai do tempo, sem estado: o Continuar volta a obra onde ela estava.
##
## A obra: a nave desce com os jatos, pousa, abre as pétalas (os painéis solares) e sobe o mastro; a rampa desce,
## saem os extratores e os drones; os extratores abrem as trilhas até as jazidas e despejam na tremonha; estacas
## acesas marcam os prédios; os drones imprimem, um prédio por vez, a refinaria, o hangar, a fábrica e a torre extra.
## As peças brancas e laranja de cada prédio entram com a casca pronta.
##
## O corpo novo da sonda nasce no pé da rampa e, com a fábrica pronta, no berço dela (`vaga`). Os drones da base
## (manutenção, carga) saem do hangar pronto, ou do alto da nave (`saida_drones`).

const NAVE := preload("res://assets/base/nave.glb")
const FABRICA := preload("res://assets/base/fabrica.glb")
const HANGAR := preload("res://assets/base/hangar.glb")
const REFINARIA := preload("res://assets/base/refinaria.glb")
const EXTRA := preload("res://assets/base/extra.glb")
const EXTRATOR := preload("res://assets/base/extrator.glb")
const IMPRESSO := preload("res://scripts/jogo/impresso.gdshader")

## A obra no relógio do planeta (s).
const DESCE := Vector2(1.0, 10.0)  # a nave desce
const ALTO_DESCIDA := 90.0  # m: de onde ela vem
const ABRE := Vector2(10.5, 16.0)  # as pétalas abrem
const MASTRO := Vector2(14.0, 18.0)  # o mastro sobe
const RAMPA := Vector2(17.0, 20.0)  # a rampa desce
const SAEM := 20.5  # saem os extratores (um a cada `SAEM_PASSO` s) e os drones
const SAEM_PASSO := 3.5
const ESTACAS := 26.0  # as estacas acendem
## Cada prédio: [onde (do meio da nave), giro (graus), começa, acaba]. Um por vez, na ordem.
const OBRAS := {
	"refinaria": [Vector3(13.0, 0, -17.0), 0.0, 40.0, 160.0],
	"hangar": [Vector3(22.0, 0, 4.0), 180.0, 170.0, 350.0],
	"fabrica": [Vector3(-18.0, 0, 4.0), 180.0, 360.0, 600.0],
	"extra": [Vector3(24.0, 0, -9.0), 0.0, 610.0, 1150.0],
}
const ORDEM := ["refinaria", "hangar", "fabrica", "extra"]
## As cascas de cada prédio, na ordem em que sobem, com a parte da obra de cada uma.
const CASCAS := {
	"refinaria": [["Casca_Chamine", 0.0, 1.0]],
	"hangar": [["Casca_1", 0.0, 0.45], ["Casca_2", 0.45, 0.76], ["Casca_3", 0.76, 1.0]],
	"fabrica": [["Casca_Salao", 0.0, 0.56], ["Casca_Torre1", 0.56, 0.72], ["Casca_Torre2", 0.72, 0.86],
			["Casca_Vestibulo", 0.86, 1.0]],
	"extra": [["Casca_Torre", 0.0, 1.0]],
}
## O chão que cada prédio ocupa (meia largura em x e z, do meio dele, já girado): o enxame e a sonda contornam.
const PISO := {"refinaria": Vector2(4.0, 4.0), "hangar": Vector2(5.0, 5.5), "fabrica": Vector2(7.5, 7.5),
		"extra": Vector2(3.0, 3.0)}
const VOO := 7.0  # m/s: os drones da obra
const DRONES := 3
const PASSO_EXTRATOR := 1.9  # m/s
const MINERA := 7.0  # s na jazida
const DESPEJA := 3.0  # s na tremonha
const PISADO_CHEIO := 240.0  # s: o chão em volta e as trilhas ficam batidos de todo

## O relógio do planeta (o `_t` da sonda); sem ele, o próprio. `forcado` (>= 0): o bot põe a obra num instante.
var relogio := Callable()
var forcado := -1.0

var base: Base
var nave: Node3D
var corpo_nave: Node3D
var petalas: Array[Node3D] = []
var rampa: Node3D
var mastro: Node3D
var predios := {}  # nome -> {no, cascas: [[mi, topo, de, ate, raio, meio]], pecas, outros, corpo, estacas, f}
var drones: Array[Dictionary] = []  # {raiz: Node3D, modelo: DronePadrao, feixe: MeshInstance3D}
var extratores: Array[Dictionary] = []

var _t_proprio := 0.0
var _mat_impresso: ShaderMaterial
var _jatos: Array[MeshInstance3D] = []
var _poeira: CPUParticles3D
var _vapor: CPUParticles3D
var _farol: OmniLight3D
var _luz_porta: OmniLight3D
var _faisca: OmniLight3D
var _mastro_y := 0.0
var _mastro_fundo := 8.4  # m: recolhido, o farol fica logo acima da tampa
var _rampa_fechada := deg_to_rad(124.4)
var _petala_fechada := deg_to_rad(99.5)
var _ultimo_t := -1.0
var _prontos := {}  # nome -> true: o som de pronto já tocou
var _queimado: ShaderMaterial  # o chão do pouso
var _pisado: ShaderMaterial  # o chão batido em volta
var _trilhas: Array[ShaderMaterial] = []  # uma por extrator


func montar(base_: Base) -> void:
	base = base_
	name = "Nave"
	_mat_impresso = ShaderMaterial.new()
	_mat_impresso.shader = IMPRESSO
	var m := base.modulo.centro()
	global_position = m
	nave = NAVE.instantiate()
	nave.rotation.y = PI  # a rampa para +Z (onde ficava a porta do módulo)
	add_child(nave)
	_vestir(nave)
	corpo_nave = nave.find_child("Corpo", true, false)
	for k in 4:
		petalas.append(nave.find_child("Petala_%d" % k, true, false))
	rampa = nave.find_child("Rampa", true, false)
	mastro = nave.find_child("Mastro", true, false)
	_mastro_y = mastro.position.y
	for k in 4:
		var jato := _cone_jato()
		(nave.find_child("Jato_%d" % k, true, false) as Node3D).add_child(jato)
		_jatos.append(jato)
	_poeira = _particulas_poeira()
	add_child(_poeira)
	_farol = OmniLight3D.new()
	_farol.light_color = Color(1.0, 0.25, 0.12)
	_farol.omni_range = 14.0
	(nave.find_child("Farol", true, false) as Node3D).add_child(_farol)
	_luz_porta = _luz(nave.find_child("Luz_Porta", true, false), Color(1.0, 0.72, 0.42), 14.0)
	_corpo_estatico(nave, [[CylinderShape3D, Vector3(0, 5.5, 0), Vector2(4.6, 11.0)]])
	for nome: String in ORDEM:
		_predio(nome)
	_vapor = _particulas_vapor()
	(predios["refinaria"]["no"].find_child("Vapor", true, false) as Node3D).add_child(_vapor)
	_faisca = OmniLight3D.new()
	_faisca.light_color = Color(1.0, 0.55, 0.2)
	_faisca.omni_range = 7.0
	_faisca.light_energy = 0.0
	add_child(_faisca)
	for k in DRONES:
		_novo_drone(k)
	_extratores()
	_chao()
	_bloquear()
	_aplicar(agora(), 0.0)


func agora() -> float:
	if forcado >= 0.0:
		return forcado
	if relogio.is_valid():
		return float(relogio.call())
	return _t_proprio


func _process(delta: float) -> void:
	_t_proprio += delta
	_aplicar(agora(), delta)


# ---------------------------------------------------------------- consultas

## Onde o corpo novo nasce: no berço da fábrica pronta, ou no pé da rampa; virado para +Z.
func vaga() -> Transform3D:
	var p: Vector3
	if fracao("fabrica") >= 1.0:
		p = (predios["fabrica"]["no"].find_child("Vaga", true, false) as Node3D).global_position
	else:
		p = (nave.find_child("Saida", true, false) as Node3D).global_position + Vector3(0, 0, 8.0)  # (longe da rampa: a câmera atrás da sonda e o drone esperando ficam fora das pétalas)
	p.y = base.altura(p.x, p.z)
	return Transform3D(Basis(Vector3.UP, PI), p)


## De onde saem (e para onde voltam) os drones da base: o pouso do hangar pronto, ou o alto da nave.
func saida_drones() -> Vector3:
	if fracao("hangar") >= 1.0:
		return (predios["hangar"]["no"].find_child("Pouso_1", true, false) as Node3D).global_position + Vector3(0, 1.5, 0)
	return global_position + Vector3(0, 14.0, 0)


## Quanto da obra de um prédio já foi (0 a 1).
func fracao(nome: String, t := -1.0) -> float:
	var o: Array = OBRAS[nome]
	if t < 0.0:
		t = agora()
	return clampf((t - float(o[2])) / (float(o[3]) - float(o[2])), 0.0, 1.0)


## O prédio em obra agora ("" sem nenhum).
func em_obra(t: float) -> String:
	for nome: String in ORDEM:
		var f := fracao(nome, t)
		if f > 0.0 and f < 1.0:
			return nome
	return ""


# ---------------------------------------------------------------- montar

func _vestir(no: Node3D) -> void:
	Andador.vestir(no, Transform3D.IDENTITY)
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m != null and m.resource_name == "impresso":
				mi.set_surface_override_material(s, _mat_impresso)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _predio(nome: String) -> void:
	var o: Array = OBRAS[nome]
	var cena: PackedScene = {"fabrica": FABRICA, "hangar": HANGAR, "refinaria": REFINARIA, "extra": EXTRA}[nome]
	var no: Node3D = cena.instantiate()
	no.name = nome.capitalize()
	add_child(no)
	var p: Vector3 = global_position + (o[0] as Vector3)
	p.y = base.altura(p.x, p.z)
	no.global_position = p
	no.rotation.y = deg_to_rad(float(o[1]))
	_vestir(no)
	var cascas: Array = []
	for c: Array in CASCAS[nome]:
		var mi: MeshInstance3D = no.find_child(c[0], true, false)
		var caixa := mi.get_aabb()
		cascas.append([mi, caixa.end.y, float(c[1]), float(c[2]), maxf(caixa.size.x, caixa.size.z) * 0.5,
				Vector3(caixa.get_center().x, 0.0, caixa.get_center().z)])
	var pecas: Node3D = no.find_child("Pecas", true, false)
	var outros: Array[Node3D] = []
	for n in ["Berco", "Maquinas"]:
		var x: Node3D = no.find_child(n, true, false)
		if x:
			outros.append(x)
	var formas: Array = []
	for c: Array in cascas:
		var meio: Vector3 = c[5]
		formas.append([CylinderShape3D, meio + Vector3(0, float(c[1]) * 0.5, 0), Vector2(float(c[4]) * 0.9, float(c[1]))])
	var corpo := _corpo_estatico(no, formas)
	var estacas := _estacas(no, nome)
	var luz: OmniLight3D = null
	var marca: Node3D = no.find_child("Luz_Porta", true, false)
	if marca:
		luz = _luz(marca, Color(0.55, 0.85, 1.0) if nome != "refinaria" else Color(1.0, 0.7, 0.4), 10.0)
	predios[nome] = {"no": no, "cascas": cascas, "pecas": pecas, "outros": outros, "corpo": corpo, "estacas": estacas,
			"luz": luz, "f": -1.0}


## As estacas acesas em volta do prédio por vir.
func _estacas(no: Node3D, nome: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Estacas"
	no.add_child(raiz)
	var haste := CylinderMesh.new()
	haste.top_radius = 0.05
	haste.bottom_radius = 0.07
	haste.height = 1.3
	haste.radial_segments = 6
	var bola := SphereMesh.new()
	bola.radius = 0.13
	bola.height = 0.26
	bola.radial_segments = 8
	bola.rings = 4
	var escuro := Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, 0.0, 0.7)
	var aceso := Acabamento.luz(Color(0.35, 0.85, 1.0), 3.0)
	var piso: Vector2 = PISO[nome]
	var n := 8
	for k in n:
		var a := k * TAU / n
		var q := Vector3(cos(a) * piso.x, 0.0, sin(a) * piso.y)
		var h := MeshInstance3D.new()
		h.mesh = haste
		h.material_override = escuro
		h.position = q + Vector3(0, 0.65, 0)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(h)
		var b := MeshInstance3D.new()
		b.mesh = bola
		b.material_override = aceso
		b.position = q + Vector3(0, 1.38, 0)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(b)
	return raiz


func _corpo_estatico(no: Node3D, formas: Array) -> StaticBody3D:
	var c := StaticBody3D.new()
	c.name = "Solido"
	c.collision_layer = 0
	c.collision_mask = 0
	no.add_child(c)
	for f: Array in formas:
		var cs := CollisionShape3D.new()
		var forma := CylinderShape3D.new()
		var tam: Vector2 = f[2]
		forma.radius = tam.x
		forma.height = tam.y
		cs.shape = forma
		cs.position = f[1]
		c.add_child(cs)
	return c


## O chão dos prédios fica fechado desde o pouso: o enxame e os coletores contornam.
func _bloquear() -> void:
	for nome: String in ORDEM:
		var o: Array = OBRAS[nome]
		var c: Vector3 = global_position + (o[0] as Vector3)
		var piso: Vector2 = PISO[nome]
		if base.sim:
			base.sim.bloquear(c.x - piso.x, c.z - piso.y, c.x + piso.x, c.z + piso.y, true)
		base.fechar_chao(c.x - piso.x, c.z - piso.y, c.x + piso.x, c.z + piso.y)
	var m := global_position
	if base.sim:
		base.sim.bloquear(m.x - 5.0, m.z - 5.0, m.x + 5.0, m.z + 5.0, true)


func _luz(marca: Node3D, cor: Color, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = alcance
	l.light_energy = 0.0
	l.shadow_enabled = false
	marca.add_child(l)
	return l


func _cone_jato() -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.75
	cone.bottom_radius = 0.05
	cone.height = 7.0
	cone.radial_segments = 10
	cone.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.55, 0.2, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position.y = -3.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	return mi


func _particulas_poeira() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Poeira"
	p.emitting = false
	p.amount = 90
	p.lifetime = 3.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 6.0
	p.emission_ring_inner_radius = 3.0
	p.emission_ring_height = 0.4
	p.direction = Vector3(1, 0.25, 0)
	p.spread = 180.0
	p.flatness = 0.85
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 11.0
	p.damping_min = 2.5
	p.damping_max = 4.0
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.4))
	curva.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curva
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 8
	esfera.rings = 4
	p.mesh = esfera
	var m := StandardMaterial3D.new()
	m.albedo_color = Acabamento.poeira.lightened(0.1)
	m.albedo_color.a = 0.45
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	p.material_override = m
	var cor := Gradient.new()
	cor.set_color(0, Color(1, 1, 1, 0.9))
	cor.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = cor
	return p


func _particulas_vapor() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Vapor"
	p.emitting = false
	p.amount = 18
	p.lifetime = 5.0
	p.direction = Vector3(0.15, 1, 0)
	p.spread = 12.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0.25, 0.15, 0)
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.5))
	curva.add_point(Vector2(1, 2.4))
	p.scale_amount_curve = curva
	var esfera := SphereMesh.new()
	esfera.radius = 0.6
	esfera.height = 1.2
	esfera.radial_segments = 8
	esfera.rings = 4
	p.mesh = esfera
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.85, 0.82, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	p.material_override = m
	var cor := Gradient.new()
	cor.set_color(0, Color(1, 1, 1, 0.8))
	cor.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = cor
	return p


func _novo_drone(k: int) -> void:
	var raiz := Node3D.new()
	raiz.name = "DroneObra%d" % k
	add_child(raiz)
	var virado := Node3D.new()
	virado.rotation.y = PI
	raiz.add_child(virado)
	var modelo := DronePadrao.montar(virado, DronePadrao.SOLDA, 1.0)
	var feixe := MeshInstance3D.new()
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.05
	tubo.bottom_radius = 0.05
	tubo.height = 1.0
	tubo.radial_segments = 6
	tubo.rings = 1
	feixe.mesh = tubo
	feixe.material_override = Acabamento.luz(Color(1.0, 0.5, 0.15), 4.0)
	feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	feixe.visible = false
	add_child(feixe)
	raiz.visible = false
	drones.append({"raiz": raiz, "modelo": modelo, "feixe": feixe, "k": k})


## Os três extratores: cada um com a sua jazida (das três mais perto) e o caminho dela até a tremonha.
func _extratores() -> void:
	var trem: Vector3 = (predios["refinaria"]["no"].find_child("Tremonha", true, false) as Node3D).global_position
	var perto: Array = base.jazidas.duplicate()
	perto.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector3).distance_squared_to(global_position) < (b["pos"] as Vector3).distance_squared_to(global_position))
	var porta: Vector3 = nave.to_global(Vector3(0, 3.4, -4.3))
	var pe: Vector3 = (nave.find_child("Saida", true, false) as Node3D).global_position
	for k in mini(3, perto.size()):
		var j: Vector3 = perto[k]["pos"]
		var no: Node3D = EXTRATOR.instantiate()
		no.name = "Extrator%d" % k
		add_child(no)
		_vestir(no)
		no.visible = false
		var patas: Array[Node3D] = []
		for i in 4:
			patas.append(no.find_child("Pata_%d" % i, true, false))
		var ida := _caminho(trem, j)
		# do fundo da porta, rampa abaixo, e por fora da nave até a tremonha (de onde a lida começa)
		var sair := PackedVector3Array([porta, pe])
		sair.append_array(_caminho(pe + Vector3(0, 0, 3.0), trem))
		extratores.append({"no": no, "patas": patas, "carga": no.find_child("Carga", true, false), "jazida": j,
				"ida": ida, "sair": sair, "fase": "dentro", "i": 0, "t": 0.0, "passo": randf() * TAU, "k": k,
				"lado": trem})


## O caminho da tremonha até a jazida, contornando a nave e os prédios por fora (um ponto no meio, empurrado para fora
## de tudo que fica a menos de 10 m da reta).
func _caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array([de])
	var obst: Array = [[global_position, 11.0]]
	for nome: String in ORDEM:
		var o: Array = OBRAS[nome]
		var piso: Vector2 = PISO[nome]
		obst.append([global_position + (o[0] as Vector3), maxf(piso.x, piso.y) + 3.0])
	var a := de
	for _volta in 3:
		var pior := -1
		var pior_d := 0.0
		for i in obst.size():
			var c: Vector3 = obst[i][0]
			var r: float = obst[i][1]
			var q := Geometry3D.get_closest_point_to_segment(c, a, ate)
			var d := Vector2(q.x - c.x, q.z - c.z).length()
			if d < r and (r - d) > pior_d and q.distance_to(a) > 1.0 and q.distance_to(ate) > 1.0:
				pior = i
				pior_d = r - d
		if pior < 0:
			break
		var c: Vector3 = obst[pior][0]
		var r: float = obst[pior][1]
		var q := Geometry3D.get_closest_point_to_segment(c, a, ate)
		var fora := Vector3(q.x - c.x, 0, q.z - c.z)
		if fora.length() < 0.1:
			fora = Vector3((ate - a).z, 0, -(ate - a).x)
		var desvio := c + fora.normalized() * (r + 1.5)
		pts.append(desvio)
		a = desvio
	pts.append(ate)
	return pts


## O chão: o queimado do pouso embaixo da nave, o batido em volta dela e dos prédios e as trilhas dos extratores
## (as manchas largas e as pegadas), na mesma marca dos rastros dos insetos (`Rastros`), cada parte aparecendo com
## o tempo.
func _chao() -> void:
	var sh := Shader.new()
	sh.code = Rastros.SHADER.replace("uniform vec2 some;", "uniform vec2 some;\nuniform float geral = 0.0;").replace(
			"ALPHA = a;", "ALPHA = a * geral;")
	var malha := PlaneMesh.new()
	malha.size = Vector2.ONE
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	_queimado = _mat_chao(sh, Color(0.025, 0.018, 0.014))
	var q: Array = [_marca(global_position, Vector2(16.0, 16.0), 0.0, 0.7, 1.0)]
	for k in 6:
		var a := rng.randf() * TAU
		q.append(_marca(global_position + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, 8.0), Vector2.ONE * rng.randf_range(5.0, 8.0),
				a, rng.randf_range(0.35, 0.6), 1.0))
	_mm(q, malha, _queimado, "Queimado")
	_pisado = _mat_chao(sh, Rastros.COR)
	var p: Array = []
	for k in 26:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 24.0
		p.append(_marca(global_position + Vector3(cos(a), 0, sin(a)) * d, Vector2(rng.randf_range(6.0, 11.0), rng.randf_range(5.0, 9.0)),
				rng.randf() * TAU, rng.randf_range(0.14, 0.26), 1.0))
	for nome: String in ORDEM:
		var o: Array = OBRAS[nome]
		var piso: Vector2 = PISO[nome]
		p.append(_marca(global_position + (o[0] as Vector3), piso * 3.0, 0.0, 0.3, 1.0))
	_mm(p, malha, _pisado, "Pisado")
	for e: Dictionary in extratores:
		var mat := _mat_chao(sh, Rastros.COR)
		var pts := PackedVector3Array()
		var sair: PackedVector3Array = e["sair"]
		for i in range(1, sair.size()):
			pts.append(sair[i])
		var marcas := _trilha(pts, rng) + _trilha(e["ida"], rng)
		_mm(marcas, malha, mat, "Trilha%d" % int(e["k"]))
		_trilhas.append(mat)


func _mat_chao(sh: Shader, cor: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("some", Rastros.SOME * 1.6)
	m.set_shader_parameter("geral", 0.0)
	return m


## Uma marca no chão: [Transform3D, força, macia].
func _marca(p: Vector3, tam: Vector2, ang: float, forca: float, mole: float) -> Array:
	var y := base.altura(p.x, p.z) + 0.04
	return [Transform3D(Basis(Vector3.UP, ang).scaled(Vector3(tam.x, 1.0, tam.y)), Vector3(p.x, y, p.z)), forca, mole]


## As marcas de uma trilha pela linha `pts`: a mancha larga a cada 2 m e as pegadas das quatro patas.
func _trilha(pts: PackedVector3Array, rng: RandomNumberGenerator) -> Array:
	var r: Array = []
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var reta := Vector3(b.x - a.x, 0, b.z - a.z)
		var l := reta.length()
		if l < 0.5:
			continue
		var dir := reta / l
		var lado := Vector3(-dir.z, 0, dir.x)
		var ang := atan2(dir.x, dir.z)
		var n := int(l / 0.9)
		for k in n:
			var c := a + reta * ((k + 0.5) / n)
			if k % 2 == 0:
				r.append(_marca(c + lado * rng.randf_range(-0.3, 0.3), Vector2(2.6, 3.4), ang, rng.randf_range(0.22, 0.32), 1.0))
			for s in [-1.0, 1.0]:
				var pe: Vector3 = c + lado * s * 0.95 + dir * (0.3 if (k % 2 == 0) == (s > 0) else -0.3)
				r.append(_marca(pe, Vector2(0.3, 0.34), ang, rng.randf_range(0.55, 0.8), 0.0))
	return r


func _mm(xf: Array, malha: Mesh, mat: ShaderMaterial, nome: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i][0])
		mm.set_instance_custom_data(i, Color(float(xf[i][1]), float(xf[i][2]), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D.IDENTITY


# ---------------------------------------------------------------- o tempo

func _aplicar(t: float, delta: float) -> void:
	_aplicar_nave(t)
	var obra := em_obra(t)
	for nome: String in ORDEM:
		_aplicar_predio(nome, t, nome == obra)
	_aplicar_drones(t, obra, delta)
	_aplicar_extratores(t, delta)
	_queimado.set_shader_parameter("geral", smoothstep(DESCE.y - 1.5, DESCE.y + 1.0, t))
	_pisado.set_shader_parameter("geral", smoothstep(SAEM, PISADO_CHEIO, t))
	for k in _trilhas.size():
		var de := SAEM + k * SAEM_PASSO + 15.0
		_trilhas[k].set_shader_parameter("geral", smoothstep(de, de + PISADO_CHEIO * 0.6, t))
	_luz_porta.light_energy = 1.6 if t > RAMPA.x else 0.0
	_farol.light_energy = (2.4 if fmod(t, 1.6) < 0.2 else 0.0) if t > MASTRO.y else 0.0
	if _ultimo_t >= 0.0 and _ultimo_t < DESCE.y and t >= DESCE.y and t < DESCE.y + 1.0:
		Som.toque3d(self, "pouso_pesado", global_position, 4.0, 30.0, 260.0)
	_ultimo_t = t


func _aplicar_nave(t: float) -> void:
	var s := clampf((t - DESCE.x) / (DESCE.y - DESCE.x), 0.0, 1.0)
	var y := ALTO_DESCIDA * pow(1.0 - s, 2.2)
	nave.position.y = y
	nave.visible = t >= DESCE.x - 0.5
	var empuxo := 0.0
	if t >= DESCE.x and t < DESCE.y + 0.6:
		empuxo = clampf(0.45 + 0.55 * s, 0.0, 1.0) * (1.0 - smoothstep(DESCE.y, DESCE.y + 0.6, t))
	for k in _jatos.size():
		var j := _jatos[k]
		j.visible = empuxo > 0.02
		var tremor := 1.0 + 0.12 * sin(t * 37.0 + k * 1.7)
		j.scale = Vector3(1.0, maxf(0.05, empuxo * tremor), 1.0)
		j.position.y = -3.5 * j.scale.y
	_poeira.emitting = empuxo > 0.05 and y < 22.0
	_poeira.global_position = global_position
	var abre := smoothstep(ABRE.x, ABRE.y, t)
	for p in petalas:
		var fora := Vector3(p.position.x, 0, p.position.z).normalized()
		p.basis = Basis(fora.cross(Vector3.UP).normalized(), _petala_fechada * (1.0 - abre))
	mastro.position.y = _mastro_y - _mastro_fundo * (1.0 - smoothstep(MASTRO.x, MASTRO.y, t))
	var desce := smoothstep(RAMPA.x, RAMPA.y, t)
	var fora_r := Vector3(rampa.position.x, 0, rampa.position.z).normalized()
	rampa.basis = Basis(fora_r.cross(Vector3.UP).normalized(), _rampa_fechada * (1.0 - desce))
	var solido: StaticBody3D = nave.get_node("Solido") if nave.has_node("Solido") else null
	if solido:
		solido.collision_layer = 1 if t >= DESCE.y else 0


func _aplicar_predio(nome: String, t: float, ativo: bool) -> void:
	var d: Dictionary = predios[nome]
	var f := fracao(nome, t)
	var mudou := absf(f - float(d["f"])) > 1e-5
	d["f"] = f
	(d["estacas"] as Node3D).visible = t >= ESTACAS and f <= 0.0
	for o: Node3D in d["outros"]:
		o.visible = (f >= 1.0) if o.name == "Berco" else (t >= SAEM)
	if not mudou:
		return
	for c: Array in d["cascas"]:
		var mi: MeshInstance3D = c[0]
		var sub := clampf((f - float(c[2])) / (float(c[3]) - float(c[2])), 0.0, 1.0)
		mi.visible = sub > 0.0
		var topo: float = c[1]
		mi.set_instance_shader_parameter("nivel", 1000.0 if sub >= 1.0 else lerpf(0.02, topo, sub))
		mi.set_instance_shader_parameter("fresco", 1.0 if (sub > 0.0 and sub < 1.0) else 0.0)
	(d["pecas"] as Node3D).visible = f >= 1.0
	var corpo: StaticBody3D = d["corpo"]
	corpo.collision_layer = 1 if f >= 0.25 else 0
	if d["luz"]:
		(d["luz"] as OmniLight3D).light_energy = 1.4 if f >= 1.0 else 0.0
	if nome == "refinaria":
		_vapor.emitting = f >= 1.0
	if f >= 1.0 and not _prontos.has(nome):
		_prontos[nome] = true
		if _ultimo_t >= 0.0 and _ultimo_t < float(OBRAS[nome][3]):
			Som.toque3d(self, "obra_pronta", (d["no"] as Node3D).global_position, 0.0, 20.0, 160.0)


## A casca em obra agora num prédio: [mi, nivel (m, local), raio no nível, meio (local)], ou [] sem nenhuma.
func _casca_em_obra(nome: String, t: float) -> Array:
	var f := fracao(nome, t)
	for c: Array in predios[nome]["cascas"]:
		var sub := clampf((f - float(c[2])) / (float(c[3]) - float(c[2])), 0.0, 1.0)
		if sub > 0.0 and sub < 1.0:
			var topo: float = c[1]
			var nivel := lerpf(0.02, topo, sub)
			var raio: float = float(c[4]) * (1.0 - 0.1 * nivel / maxf(topo, 0.1))
			return [c[0], nivel, raio, c[5]]
	return []


func _aplicar_drones(t: float, obra: String, delta: float) -> void:
	var casca := _casca_em_obra(obra, t) if obra != "" else []
	var faisca_em := Vector3.INF
	for d: Dictionary in drones:
		var raiz: Node3D = d["raiz"]
		var k: int = d["k"]
		var saiu := t >= SAEM + 1.0 + k * 1.2
		var feixe: MeshInstance3D = d["feixe"]
		if not saiu:
			raiz.visible = false
			feixe.visible = false
			raiz.global_position = nave.to_global(Vector3(0, 5.0, -3.0))
			continue
		raiz.visible = true
		var alvo: Vector3
		var bico := Vector3.INF
		if not casca.is_empty():
			var no: Node3D = predios[obra]["no"]
			var nivel: float = casca[1]
			var raio: float = casca[2]
			var meio: Vector3 = casca[3]
			var a := t * 0.32 + k * TAU / DRONES
			var dir := Vector3(cos(a), 0, sin(a))
			bico = no.to_global(meio + dir * raio * 0.97 + Vector3(0, nivel, 0))
			alvo = no.to_global(meio + dir * (raio + 0.6) + Vector3(0, nivel + 2.1, 0))
		else:
			alvo = _descanso(k)
		var p := raiz.global_position
		var falta := alvo - p
		var passo := VOO * delta
		if delta <= 0.0 or falta.length() > 40.0 and delta > 0.2:
			raiz.global_position = alvo
		elif falta.length() > passo:
			raiz.global_position = p + falta.normalized() * passo
		else:
			raiz.global_position = alvo
		var plano := Vector2(falta.x, falta.z)
		if bico.is_finite():
			var olha := bico - raiz.global_position
			raiz.rotation.y = lerp_angle(raiz.rotation.y, atan2(-olha.x, -olha.z), minf(1.0, delta * 5.0))
		elif plano.length() > 0.3:
			raiz.rotation.y = lerp_angle(raiz.rotation.y, atan2(-falta.x, -falta.z), minf(1.0, delta * 4.0))
		(d["modelo"] as DronePadrao).girar(delta, 40.0)
		var perto := bico.is_finite() and raiz.global_position.distance_to(alvo) < 1.2
		feixe.visible = perto
		if perto:
			var de := raiz.global_position + Vector3(0, -0.35, 0)
			var l := de.distance_to(bico)
			feixe.global_transform = Transform3D(Basis(), (de + bico) * 0.5)
			feixe.look_at_from_position((de + bico) * 0.5, bico, Vector3.FORWARD if absf((bico - de).normalized().y) > 0.9 else Vector3.UP)
			feixe.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			feixe.scale = Vector3(1.0, l, 1.0)
			if not faisca_em.is_finite():
				faisca_em = bico
	_faisca.visible = faisca_em.is_finite()
	if faisca_em.is_finite():
		_faisca.global_position = faisca_em + Vector3(0, 0.4, 0)
		_faisca.light_energy = 1.2 + 0.8 * sin(t * 31.0) * sin(t * 17.0)


## Onde um drone da obra espera: nos pousos do hangar pronto, ou em volta do alto da nave.
func _descanso(k: int) -> Vector3:
	if fracao("hangar") >= 1.0:
		var m: Node3D = predios["hangar"]["no"].find_child("Pouso_%d" % (k % 3 + 1), true, false)
		return m.global_position + Vector3(0, 0.35, 0)
	var a := k * TAU / DRONES + 0.6
	return global_position + Vector3(cos(a) * 2.2, 12.6, sin(a) * 2.2)


# ---------------------------------------------------------------- os extratores

func _aplicar_extratores(t: float, delta: float) -> void:
	for e: Dictionary in extratores:
		var no: Node3D = e["no"]
		var k: int = e["k"]
		var sai := SAEM + k * SAEM_PASSO
		if t < sai:
			no.visible = false
			e["fase"] = "dentro"
			continue
		no.visible = true
		if e["fase"] == "dentro":
			if delta <= 0.0 or t > sai + 12.0:
				# (o Continuar, o bot: já está na lida, num ponto do caminho)
				e["fase"] = "ida"
				var ida: PackedVector3Array = e["ida"]
				e["i"] = 1 + k % maxi(1, ida.size() - 1)
				no.global_position = _no_chao(ida[int(e["i"]) - 1])
			else:
				e["fase"] = "sair"
				e["i"] = 1
				no.global_position = (e["sair"] as PackedVector3Array)[0]
		_passo_extrator(e, delta)


func _passo_extrator(e: Dictionary, delta: float) -> void:
	var no: Node3D = e["no"]
	var andando := true
	match e["fase"]:
		"sair":
			var sair: PackedVector3Array = e["sair"]
			if _andar(e, sair[int(e["i"])], delta, int(e["i"]) <= 1):
				e["i"] = int(e["i"]) + 1
				if int(e["i"]) >= sair.size():
					e["fase"] = "ida"
					e["i"] = 1
		"ida":
			var ida: PackedVector3Array = e["ida"]
			if _andar(e, ida[int(e["i"])], delta):
				e["i"] = int(e["i"]) + 1
				if int(e["i"]) >= ida.size():
					e["fase"] = "minera"
					e["t"] = MINERA
		"volta":
			var ida: PackedVector3Array = e["ida"]
			if _andar(e, ida[int(e["i"])], delta):
				e["i"] = int(e["i"]) - 1
				if int(e["i"]) < 0:
					e["fase"] = "despeja"
					e["t"] = DESPEJA
		"minera":
			andando = false
			e["t"] = float(e["t"]) - delta
			if float(e["t"]) <= 0.0:
				e["fase"] = "volta"
				e["i"] = (e["ida"] as PackedVector3Array).size() - 2
		"despeja":
			andando = false
			e["t"] = float(e["t"]) - delta
			if float(e["t"]) <= 0.0:
				e["fase"] = "ida"
				e["i"] = 1
	(e["carga"] as Node3D).visible = e["fase"] == "volta" or e["fase"] == "minera" and float(e["t"]) < MINERA * 0.4
	var patas: Array[Node3D] = e["patas"]
	if andando:
		e["passo"] = float(e["passo"]) + delta * 7.5
	var fase := float(e["passo"])
	for i in patas.size():
		var em_par := 0.0 if (i == 0 or i == 3) else PI
		patas[i].rotation.x = sin(fase + em_par) * (0.38 if andando else 0.0)


## Um passo do extrator até `alvo`; devolve se chegou. `livre`: segue o y do alvo (a rampa), senão o chão.
func _andar(e: Dictionary, alvo: Vector3, delta: float, livre := false) -> bool:
	var no: Node3D = e["no"]
	var p := no.global_position
	var q := alvo if livre else _no_chao(alvo)
	var falta := q - p
	if not livre:
		falta.y = 0.0
	var l := falta.length()
	var passo := PASSO_EXTRATOR * delta
	var chegou := l <= passo
	var novo := q if chegou else p + falta / l * passo
	if not livre:
		novo.y = base.altura(novo.x, novo.z) + absf(sin(float(e["passo"]))) * 0.05
	no.global_position = novo
	if Vector2(falta.x, falta.z).length() > 0.05:
		no.rotation.y = lerp_angle(no.rotation.y, atan2(-falta.x, -falta.z), minf(1.0, delta * 5.0))
	return chegou


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, base.altura(p.x, p.z), p.z)
