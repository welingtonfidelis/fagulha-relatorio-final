extends SceneTree
## Foto do enxame sozinho, com janela (doc §25): confere a malha, o shader, o rumo e as carcaças.
##   godot --path . -s tools/foto_enxame.gd
## Salva tools/capturas/enxame_perto.png e enxame_longe.png.

var _no: EnxameNo
var _cam: Camera3D
var _t := 0.0
var _fase := 0


func _initialize() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.5, 0.45)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.55, 0.5)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.environment = env
	raiz.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	sol.shadow_enabled = true
	raiz.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.46, 0.33, 0.2)
	chao.material_override = mc
	raiz.add_child(chao)
	_cam = Camera3D.new()
	raiz.add_child(_cam)
	_cam.look_at_from_position(Vector3(0, 4, 14), Vector3(0, 0.5, 0))
	_no = EnxameNo.new()
	_no.max_insetos = 6000
	raiz.add_child(_no)
	if not _no.montar(Vector2(-200, -200), 2.0, 200, 200, func(_x: float, _z: float) -> float: return 0.0):
		quit(1)
		return
	_no.sim.definir_alvos(PackedVector3Array([Vector3(0, 0, 0)]))
	_no.sim.soltar(3000, Vector3(0, 0, -60), 30.0, 0)


func _process(delta: float) -> bool:
	_t += delta
	if _fase == 0 and _t > 6.0:
		# Mata uns de perto para ver as carcaças.
		_no.sim.area(Vector3(2, 0.5, 4), 3.0, 10.0)
		_fase = 1
	elif _fase == 1 and _t > 6.6:
		_salvar("enxame_perto")
		_cam.look_at_from_position(Vector3(0, 40, 60), Vector3(0, 0, -10))
		_fase = 2
	elif _fase == 2 and _t > 7.2:
		_salvar("enxame_longe")
		print("FOTO OK vivos=%d mortos=%d perto=%d" % [_no.sim.vivos(), _no.sim.mortos(), _no.sim.desenhados_perto()])
		return true
	return false


func _salvar(nome: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas"))
	root.get_texture().get_image().save_png("res://tools/capturas/%s.png" % nome)
