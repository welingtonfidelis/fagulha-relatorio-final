class_name Arca
extends Node3D
## A Arca, a nave-colônia (docs/HISTORIA.md; forma C, o escudo e o trem; relatório §280), feita no kit
## (tools/arca_blender.py): o modelo vem com os nomes de material do kit, e aqui cada um vira a chapa da Arca. Escala
## de 1 unidade = 10 m, a mesma do módulo da órbita (`Nave`); frente para -Z.
##
## A Arca acompanha a história (`capitulo`): o gelo do escudo gasta a cada planeta, e o vagão 14 apaga no 3º.

const MODELO := "res://assets/arca/arca.glb"
const GASTA := 0.14  # o tanto do escudo que vai embora a cada planeta
const APAGA := 14  # o vagão que falha no 3º planeta (o da vigia)

var _raiz: Node3D
var _plumas: Array[MeshInstance3D] = []
var _t := 0.0


func _ready() -> void:
	var cena := load(MODELO) as PackedScene
	_raiz = cena.instantiate() as Node3D
	add_child(_raiz)
	var chapas := {
		"casco": _chapa(Color(0.74, 0.75, 0.77), 0.35, 0.55),
		"grafite": _chapa(Color(0.2, 0.21, 0.24), 0.55, 0.5),
		"escuro": _chapa(Color(0.1, 0.1, 0.12), 0.5, 0.6),
		"metal": _chapa(Color(0.46, 0.47, 0.5), 0.8, 0.35),
		"laranja": _chapa(Color(0.92, 0.45, 0.14), 0.25, 0.5),
		"ouro": _chapa(Color(0.85, 0.62, 0.22), 0.9, 0.3),
		"cristal": _gelo(),
		"vidro": _luz(Color(0.86, 0.9, 1.0), 1.2),
		"luz_fogo": _luz(Color(1.0, 0.62, 0.22), 5.0),
		"luz_azul": _luz(Color(0.55, 0.82, 1.0), 7.0),
	}
	for mi: MeshInstance3D in _raiz.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var nome := String(mi.mesh.surface_get_material(s).resource_name) if mi.mesh.surface_get_material(s) else ""
			if chapas.has(nome):
				mi.set_surface_override_material(s, chapas[nome])
	_plumas_do_motor()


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
	for k in _plumas.size():
		var p := _plumas[k]
		p.scale = Vector3(1.0, 1.0 + 0.05 * sin(_t * 23.0 + k), 1.0)


## A chama do motor: dois cones somados, o de dentro mais curto e mais claro.
func _plumas_do_motor() -> void:
	var chama := _raiz.find_child("chama", true, false) as Node3D
	if chama == null:
		return
	for k in 2:
		var cone := CylinderMesh.new()
		cone.top_radius = 6.8 if k == 0 else 4.2
		cone.bottom_radius = 0.6
		cone.height = 70.0 if k == 0 else 34.0
		cone.radial_segments = 24
		cone.cap_top = false
		cone.cap_bottom = false
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.albedo_color = Color(0.45, 0.7, 1.0, 0.16) if k == 0 else Color(0.85, 0.95, 1.0, 0.3)
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# o cone em pé (Y) deitado para trás (+Z), com a boca larga no bocal
		mi.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		mi.position = Vector3(0.0, 0.0, cone.height * 0.5)
		chama.add_child(mi)
		_plumas.append(mi)


func _chapa(cor: Color, metal: float, aspero: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metal
	m.roughness = aspero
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
