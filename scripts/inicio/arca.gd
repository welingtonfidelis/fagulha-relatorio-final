class_name Arca
extends Node3D
## A Arca, a nave-colônia (docs/HISTORIA.md; forma C, o escudo e o trem; relatório §280), feita no kit
## (tools/arca_blender.py): o modelo vem com os nomes de material do kit, e aqui cada um vira a chapa da Arca. Escala
## de 1 unidade = 10 m, a mesma do módulo da órbita (`Nave`); frente para -Z.
##
## A Arca acompanha a história (`capitulo`): o gelo do escudo gasta a cada planeta, e o vagão 14 apaga no 3º.
##
## O acabamento (relatório §286): as chapas levam a foto de chapa pintada da sonda pelos três eixos e os frisos das
## placas (`arca_chapa.gdshader`); o motor está em cruzeiro, sem chama: só o brilho dentro do bocal e um halo fraco
## na boca (`arca_brilho.gdshader`); as luzes de navegação, vermelha a bombordo, verde a boreste e os piscas brancos.

const MODELO := "res://assets/arca/arca.glb"
const GASTA := 0.14  # o tanto do escudo que vai embora a cada planeta
const APAGA := 14  # o vagão que falha no 3º planeta (o da vigia)

const CHAPA := "res://scripts/inicio/arca_chapa.gdshader"
const BRILHO := "res://scripts/inicio/arca_brilho.gdshader"
const FOTO := "res://assets/armaduras/texturas/blue_metal_plate_%s_1k.jpg"
const PISCA := 1.7  # s entre duas piscadas dos estrobos
const HALO := 22.0  # o lado do halo do motor (unidades de 10 m)

var _raiz: Node3D
var _estrobos: Node3D
var _t := 0.0


func _ready() -> void:
	var cena := load(MODELO) as PackedScene
	_raiz = cena.instantiate() as Node3D
	add_child(_raiz)
	var chapas := {
		"casco": _chapa(Color(0.74, 0.75, 0.77), 0.35, 0.55, 0.45),
		"grafite": _chapa(Color(0.2, 0.21, 0.24), 0.55, 0.5, 0.3),
		"escuro": _chapa(Color(0.1, 0.1, 0.12), 0.5, 0.6, 0.0),
		"metal": _chapa(Color(0.46, 0.47, 0.5), 0.8, 0.35, 0.0),
		"laranja": _chapa(Color(0.92, 0.45, 0.14), 0.25, 0.5, 0.0),
		"ouro": _chapa(Color(0.85, 0.62, 0.22), 0.9, 0.3, 0.0),
		"cristal": _gelo(),
		"vidro": _luz(Color(0.9, 0.93, 1.0), 0.9),
		"luz_fogo": _luz(Color(1.0, 0.62, 0.22), 5.0),
	}
	chapas["ouro"].set_shader_parameter("folha", true)
	# nos cilindros (a ponte, o tanque) as placas correm em volta do eixo
	var redondas := {"casco": _chapa(Color(0.74, 0.75, 0.77), 0.35, 0.55, 0.45)}
	redondas["casco"].set_shader_parameter("cilindro", true)
	var por_no := {
		"_fraca": {"vidro": _luz(Color(1.0, 0.72, 0.42), 0.3)},
		"nav_vermelha": {"luz_fogo": _luz(Color(1.0, 0.12, 0.08), 6.0)},
		"nav_verde": {"luz_fogo": _luz(Color(0.15, 1.0, 0.3), 6.0)},
		"estrobos": {"luz_fogo": _luz(Color(1.0, 1.0, 1.0), 9.0)},
		"chama": {"luz_azul": _brilho()},
		"ponte": redondas,
		"motor": redondas,
	}
	for mi: MeshInstance3D in _raiz.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var deste := {}
		for chave: String in por_no:
			if mi.name.ends_with(chave):
				deste = por_no[chave]
		for s in mi.mesh.get_surface_count():
			var nome := String(mi.mesh.surface_get_material(s).resource_name) if mi.mesh.surface_get_material(s) else ""
			if deste.has(nome):
				mi.set_surface_override_material(s, deste[nome])
			elif chapas.has(nome):
				mi.set_surface_override_material(s, chapas[nome])
	_estrobos = _raiz.find_child("estrobos", true, false) as Node3D
	_halo()


## O estado da Arca no capítulo `c` da história (os planetas vencidos).
func capitulo(c: int) -> void:
	var e := _raiz.find_child("escudo", true, false) as Node3D
	if e:
		e.scale.z = maxf(1.0 - GASTA * c, 0.4)
	var j := _raiz.find_child("janelas_%02d" % APAGA, true, false) as Node3D
	if j:
		j.visible = c < 2


## Onde o módulo de pouso viaja preso (no espaço do mundo).
func doca() -> Vector3:
	var d := _raiz.find_child("doca_ponto", true, false) as Node3D
	return d.global_position if d else global_position


func _process(delta: float) -> void:
	_t += delta
	if _estrobos:
		# duas piscadas curtas, como nos aviões
		var f := fmod(_t, PISCA)
		_estrobos.visible = f < 0.07 or (f > 0.2 and f < 0.27)


## O halo fraco na boca do bocal: o brilho do cruzeiro visto de lado.
func _halo() -> void:
	var chama := _raiz.find_child("chama", true, false) as Node3D
	if chama == null:
		return
	var q := QuadMesh.new()
	q.size = Vector2(HALO, HALO)
	var m := _brilho()
	m.set_shader_parameter("halo", true)
	m.set_shader_parameter("forca", 0.3)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 0.0, 7.0)  # (logo depois da boca: dentro do bocal ele virava uma tampa)
	chama.add_child(mi)


func _brilho() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(BRILHO)
	return m


## A chapa: `friso` é o quanto escurecem os frisos entre as placas (0: sem placas, nos canos e nas vigas).
func _chapa(cor: Color, metal: float, aspero: float, friso: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(CHAPA)
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("metalico", metal)
	m.set_shader_parameter("aspero", aspero)
	m.set_shader_parameter("friso_escuro", friso)
	m.set_shader_parameter("tex_cor", load(FOTO % "diff"))
	m.set_shader_parameter("tex_nor", load(FOTO % "nor_gl"))
	m.set_shader_parameter("tex_asp", load(FOTO % "rough"))
	return m


func _gelo() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.85, 0.93)
	m.metallic = 0.0
	m.roughness = 0.22
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.3
	m.emission_enabled = true
	m.emission = Color(0.35, 0.55, 0.7)
	m.emission_energy_multiplier = 0.15
	return m


func _luz(cor: Color, brilho: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = brilho
	return m
