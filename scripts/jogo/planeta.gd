class_name Planeta
extends Node3D
## Os lugares do planeta que rendem dados ao escâner (doc §10: "os dados só vêm de ir lá"). Cada um tem um farol
## fraco, uma coluna de luz, até ser escaneado; ela só se vê com o robô a uns 500 m (doc §37). Perto rendem pouco;
## longe, mais. Os tipos são só desenho por enquanto: a sonda antiga, a ossada, o cristal de veio, o ninho
## abandonado, a pedra marcada e a poça de resina (a história de cada um é da §24, em aberto). Onde ficam é do
## planeta (`Mundo.lugares`, sorteados pelo mapa todo).

const FAROL_ATE := 500.0  # o farol some com o robô mais longe que isso
const FAROL_SUMINDO := 70.0  # e vai sumindo nesse tanto antes
const NOMES := {
	"sonda": "uma sonda antiga", "ossada": "uma ossada grande", "cristal": "um cristal de veio",
	"ninho": "um ninho abandonado", "pedra": "uma pedra marcada", "resina": "uma poça de resina",
}

var lugares: Array[Dictionary] = []  # {id, pos, tipo, dados, nome, visual, farol, lido}
var funcao_altura := Callable()
var robo: Node3D  # de onde se mede a distância dos faróis
var _farois_t := 0.0


func altura(x: float, z: float) -> float:
	return float(funcao_altura.call(x, z)) if funcao_altura.is_valid() else 0.0


func montar(altura_: Callable, m: Mundo) -> void:
	funcao_altura = altura_
	for k in m.lugares.size():
		var l: Array = m.lugares[k]
		var p := Vector3(l[0], 0.0, l[1])
		p.y = altura(p.x, p.z)
		var v := Node3D.new()
		v.name = "Lugar%d" % k
		add_child(v)
		v.global_position = p
		var rng := RandomNumberGenerator.new()
		rng.seed = k * 131 + 7
		v.rotation.y = rng.randf() * TAU
		match String(l[2]):
			"sonda":
				_sonda(v)
			"ossada":
				_ossada(v, rng)
			"cristal":
				_cristal(v, rng)
			"ninho":
				_ninho(v, rng)
			"pedra":
				_pedra(v)
			"resina":
				_resina(v, rng)
		var farol := _farol()
		v.add_child(farol)
		lugares.append({"id": k, "pos": p, "tipo": String(l[2]), "dados": int(l[3]), "nome": NOMES[String(l[2])], "visual": v,
			"farol": farol, "lido": false})


## Os lugares não lidos a até `raio` de `p`, do mais perto ao mais longe.
func perto(p: Vector3, raio: float, lidos: Array[int]) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for l in lugares:
		if lidos.has(int(l["id"])):
			continue
		if Vector2(l["pos"].x - p.x, l["pos"].z - p.z).length() <= raio:
			r.append(l)
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector3).distance_to(p) < (b["pos"] as Vector3).distance_to(p))
	return r


## O lugar não lido mais perto (a bússola dos sensores), ou vazio.
func mais_perto(p: Vector3, lidos: Array[int]) -> Dictionary:
	var l := perto(p, INF, lidos)
	return l[0] if not l.is_empty() else {}


## Acende ou apaga os faróis pelo que já foi lido (a volta da derrota também chama).
func atualizar(lidos: Array[int]) -> void:
	for l in lugares:
		l["lido"] = lidos.has(int(l["id"]))
	_acender()


func _process(delta: float) -> void:
	_farois_t -= delta
	if _farois_t <= 0.0:
		_farois_t = 0.2
		_acender()


## O farol de cada lugar não lido, mais forte quanto mais perto do robô, e apagado a mais de `FAROL_ATE` (doc §37).
func _acender() -> void:
	var de := robo.global_position if robo else Vector3.ZERO
	for l in lugares:
		var f: Node3D = l["farol"]
		var p: Vector3 = l["pos"]
		var d := Vector2(p.x - de.x, p.z - de.z).length()
		var forca := 0.0 if l["lido"] else 1.0 - smoothstep(FAROL_ATE - FAROL_SUMINDO, FAROL_ATE, d)
		f.visible = forca > 0.01
		if not f.visible:
			continue
		var coluna: MeshInstance3D = f.get_child(0)
		var mat: StandardMaterial3D = coluna.material_override
		mat.albedo_color.a = 0.09 * forca
		mat.emission_energy_multiplier = 0.6 * forca
		(f.get_child(1) as OmniLight3D).light_energy = 0.8 * forca


# ---------------------------------------------------------------- desenho

func _mat(cor: Color, metal := 0.2, aspero := 0.7, brilho := Color(0, 0, 0), forca := 1.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metal
	m.roughness = aspero
	if brilho != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = brilho
		m.emission_energy_multiplier = forca
	return m


func _peca(pai: Node3D, malha: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


func _caixa(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


## A coluna de luz que se vê de longe, com uma luz no pé.
func _farol() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.9
	cm.height = 40.0
	cm.radial_segments = 10
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.95, 1.0, 0.09)
	m.emission_enabled = true
	m.emission = Color(0.45, 0.9, 1.0)
	m.emission_energy_multiplier = 0.6
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 20.0
	n.add_child(mi)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.5, 0.9, 1.0)
	luz.light_energy = 0.8
	luz.omni_range = 8.0
	luz.position.y = 2.0
	n.add_child(luz)
	return n


## A sonda antiga: a cápsula meio enterrada, torta, com a antena quebrada e a luzinha que ainda pisca.
func _sonda(v: Node3D) -> void:
	var casco := _mat(Color(0.55, 0.52, 0.46), 0.6, 0.55)
	var queimado := _mat(Color(0.14, 0.12, 0.1), 0.4, 0.8)
	var corpo := Node3D.new()
	corpo.rotation = Vector3(0.5, 0, 0.25)
	corpo.position.y = 0.6
	v.add_child(corpo)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 1.4
	cm.height = 2.0
	cm.radial_segments = 16
	_peca(corpo, cm, casco, Vector3(0, 0.6, 0))
	var esc := CylinderMesh.new()
	esc.top_radius = 1.5
	esc.bottom_radius = 1.5
	esc.height = 0.4
	esc.radial_segments = 16
	_peca(corpo, esc, queimado, Vector3(0, -0.5, 0))
	var haste := CylinderMesh.new()
	haste.top_radius = 0.03
	haste.bottom_radius = 0.03
	haste.height = 1.4
	_peca(corpo, haste, queimado, Vector3(0.3, 2.0, 0), Vector3(0, 0, 0.6))
	var luz := SphereMesh.new()
	luz.radius = 0.08
	luz.height = 0.16
	_peca(corpo, luz, _mat(Color(1, 0.3, 0.2), 0.0, 0.4, Color(1.0, 0.25, 0.1), 3.0), Vector3(-0.3, 1.65, 0.3))
	for k in 3:
		_peca(v, _caixa(Vector3(0.8, 0.2, 0.5)), queimado, Vector3(2.0 + k * 0.7, 0.05, -1.0 + k * 0.9), Vector3(0.2, k * 1.3, 0.1))


## A ossada grande: costelas em arco saindo do chão e uma vértebra.
func _ossada(v: Node3D, rng: RandomNumberGenerator) -> void:
	var osso := _mat(Color(0.78, 0.74, 0.64), 0.0, 0.7)
	for k in 6:
		var z := -4.0 + k * 1.6
		var h := 3.5 + sin(k * 0.6) * 1.2
		for s in [-1.0, 1.0]:
			var tm := TorusMesh.new()
			tm.inner_radius = h - 0.18
			tm.outer_radius = h
			tm.rings = 18
			tm.ring_segments = 6
			var mi := _peca(v, tm, osso, Vector3(s * 0.4, 0.0, z), Vector3(0, 0, PI * 0.5))
			mi.scale = Vector3(1.0, 1.0, 0.55)
			mi.rotation.x = s * rng.randf_range(0.05, 0.2)
	var vert := _caixa(Vector3(1.1, 0.7, 10.0))
	_peca(v, vert, osso, Vector3(0, 0.2, -0.1), Vector3(0.02, 0, 0))


## O cristal de veio: pontas violeta, altas, que brilham por dentro (diferente do metal azul das jazidas).
func _cristal(v: Node3D, rng: RandomNumberGenerator) -> void:
	var m := _mat(Color(0.5, 0.3, 0.7), 0.3, 0.15, Color(0.6, 0.3, 0.95), 0.9)
	for k in 7:
		var pm := PrismMesh.new()
		var h := rng.randf_range(2.0, 5.5)
		pm.size = Vector3(rng.randf_range(0.6, 1.2), h, rng.randf_range(0.6, 1.2))
		_peca(v, pm, m, Vector3(rng.randf_range(-2.0, 2.0), h * 0.4, rng.randf_range(-2.0, 2.0)),
			Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.7, 0.4, 1.0)
	luz.omni_range = 9.0
	luz.position.y = 2.0
	v.add_child(luz)


## O ninho abandonado: um monte de terra endurecida, furado, com cascas velhas em volta.
func _ninho(v: Node3D, rng: RandomNumberGenerator) -> void:
	var terra := _mat(Color(0.3, 0.24, 0.17), 0.0, 0.95)
	var furo := _mat(Color(0.03, 0.025, 0.02), 0.0, 1.0)
	var monte := SphereMesh.new()
	monte.radius = 4.0
	monte.height = 4.0
	monte.is_hemisphere = true
	var mi := _peca(v, monte, terra, Vector3(0, -0.3, 0))
	mi.scale = Vector3(1.0, 0.8, 1.0)
	for k in 6:
		var a := k * TAU / 6.0 + rng.randf() * 0.4
		var r := rng.randf_range(1.6, 2.8)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.45
		cm.bottom_radius = 0.45
		cm.height = 0.3
		_peca(v, cm, furo, Vector3(cos(a) * r, 2.6 - r * 0.6, sin(a) * r), Vector3(cos(a) * 0.6, 0, -sin(a) * 0.6))
	var casca := _mat(Color(0.12, 0.1, 0.06), 0.3, 0.4)
	for k in 8:
		_peca(v, _caixa(Vector3(0.5, 0.15, 0.9)), casca, Vector3(rng.randf_range(-6, 6), 0.05, rng.randf_range(-6, 6)), Vector3(0, rng.randf() * TAU, 0.3))


## A pedra marcada: uma laje alta, escura, com riscos retos acesos de leve (feitos por alguém?).
func _pedra(v: Node3D) -> void:
	var pedra := _mat(Color(0.2, 0.2, 0.22), 0.1, 0.85)
	_peca(v, _caixa(Vector3(2.2, 7.0, 0.9)), pedra, Vector3(0, 3.2, 0), Vector3(0.06, 0, 0.04))
	var risco := _mat(Color(0.3, 0.6, 0.6), 0.0, 0.5, Color(0.35, 0.8, 0.75), 0.7)
	for k in 5:
		_peca(v, _caixa(Vector3(1.4 - k * 0.15, 0.06, 0.05)), risco, Vector3(0, 1.8 + k * 0.9, 0.47), Vector3(0.06, 0, 0.04))
	_peca(v, _caixa(Vector3(0.06, 3.2, 0.05)), risco, Vector3(-0.5, 3.4, 0.47), Vector3(0.06, 0, 0.04))


## A poça de resina: um disco âmbar brilhante no chão, com bolhas, e insetos pequenos presos dentro.
func _resina(v: Node3D, rng: RandomNumberGenerator) -> void:
	var resina := _mat(Color(0.65, 0.35, 0.05), 0.2, 0.08, Color(0.6, 0.3, 0.05), 0.5)
	var cm := CylinderMesh.new()
	cm.top_radius = 4.0
	cm.bottom_radius = 4.3
	cm.height = 0.25
	cm.radial_segments = 28
	_peca(v, cm, resina, Vector3(0, 0.05, 0))
	var bolha := SphereMesh.new()
	bolha.radius = 0.3
	bolha.height = 0.4
	bolha.is_hemisphere = true
	for k in 9:
		_peca(v, bolha, resina, Vector3(rng.randf_range(-3, 3), 0.15, rng.randf_range(-3, 3)))
	var preso := _mat(Color(0.05, 0.04, 0.03), 0.3, 0.5)
	for k in 5:
		_peca(v, _caixa(Vector3(0.25, 0.08, 0.5)), preso, Vector3(rng.randf_range(-2.5, 2.5), 0.12, rng.randf_range(-2.5, 2.5)), Vector3(0, rng.randf() * TAU, 0))
