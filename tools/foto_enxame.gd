extends SceneTree
## Fotos do enxame sozinho, com janela (doc §25, §28 e §29): confere os corpos do Blender, as patas por IK, o
## golpe e o cerco em volta de uma presa, e a massa misturada chegando aberta.
##   godot --path . -s tools/foto_enxame.gd
## Salva em tools/capturas/: enxame_perfil.png (as sete espécies andando de lado), enxame_golpe.png (o cerco
## em volta de uma presa parada) e enxame_longe.png (uma onda chegando, do alto).

var _no: EnxameNo
var _cam: Camera3D
var _t := 0.0
var _fase := 0
var _presa := Vector3(0, 0, 60)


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
	sol.rotation_degrees = Vector3(-40, 140, 0)
	sol.shadow_enabled = true
	raiz.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.5, 0.38, 0.26)
	chao.material_override = mc
	raiz.add_child(chao)
	# a presa: um poste do tamanho do robô (1,2 m)
	var robo := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.4
	cm.height = 1.2
	robo.mesh = cm
	robo.position = _presa + Vector3(0, 0.6, 0)
	raiz.add_child(robo)
	_cam = Camera3D.new()
	raiz.add_child(_cam)
	_cam.look_at_from_position(Vector3(0, 2.6, -21), Vector3(0, 1.3, 0))
	_no = EnxameNo.new()
	raiz.add_child(_no)
	if not _no.montar(Vector2(-200, -200), 2.0, 200, 200, func(_x: float, _z: float) -> float: return 0.0):
		quit(1)
		return
	_no.presas = [robo]  # a presa 0 (o EnxameNo manda a posição dela a cada passo)
	# de lado: cada espécie na sua faixa, andando para +X (o alvo está longe, a leste)
	_no.sim.definir_alvos(PackedVector3Array([Vector3(300, 0, 0)]))
	# [espécie, onde estará na foto (x), velocidade]: todos na mesma faixa, uns 5 m um do outro
	var fila := [[3, -16.0, 3.8], [0, -10.0, 7.0], [6, -4.5, 6.0], [4, 1.0, 5.0], [1, 6.0, 8.5], [5, 10.5, 9.5], [2, 15.5, 11.0]]
	for f: Array in fila:
		_no.sim.soltar(1, Vector3(float(f[1]) - float(f[2]) * 2.3, 0, 0), 0.1, int(f[0]))

func _process(delta: float) -> bool:
	_t += delta
	if _fase == 0 and _t > 2.6:
		_salvar("enxame_perfil")
		# o cerco: corredores, uma matilha de rastejadores, dois ferrões e uns saltadores em volta da presa
		_no.sim.limpar()
		_no.sim.definir_alvos(PackedVector3Array([_presa]))
		_no.sim.soltar(9, _presa + Vector3(0, 0, -14), 5.0, 0)
		_no.sim.soltar(8, _presa + Vector3(-10, 0, -8), 3.0, 5)
		_no.sim.soltar(2, _presa + Vector3(6, 0, -12), 2.0, 6)
		_no.sim.soltar(3, _presa + Vector3(10, 0, -6), 2.0, 1)
		_cam.look_at_from_position(_presa + Vector3(0, 15, -9), _presa + Vector3(0, 0.5, 0))
		_fase = 1
		_t = 0.0
	elif _fase == 1 and _t > 5.5:
		_salvar("enxame_golpe")
		# a onda: uma frente larga chegando à base (o alvo no meio), vista do alto
		_no.sim.limpar()
		_no.sim.definir_alvos(PackedVector3Array([Vector3.ZERO]))
		_no.sim.definir_espera(30.0, 600.0)
		_no.sim.nova_onda(Vector3(0, 0, -150))
		_no.sim.soltar_frente(40, Vector3(0, 0, -150), Vector3(1, 0, 0), 70.0, 18.0, 0)
		_no.sim.soltar_frente(30, Vector3(0, 0, -150), Vector3(1, 0, 0), 70.0, 18.0, 5)
		_no.sim.soltar_frente(10, Vector3(0, 0, -150), Vector3(1, 0, 0), 70.0, 18.0, 6)
		_no.sim.soltar_frente(12, Vector3(0, 0, -150), Vector3(1, 0, 0), 70.0, 18.0, 1)
		_no.sim.soltar_frente(5, Vector3(0, 0, -150), Vector3(1, 0, 0), 70.0, 18.0, 3)
		_cam.look_at_from_position(Vector3(0, 70, 25), Vector3(0, 0, -30))
		_fase = 2
		_t = 0.0
	elif _fase == 2 and _t > 26.0:
		_salvar("enxame_longe")
		print("FOTO OK vivos=%d esperando=%d desenhados=%d" % [_no.sim.vivos(), _no.sim.esperando(), _no.sim.desenhados()])
		return true
	return false


func _salvar(nome: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas"))
	root.get_texture().get_image().save_png("res://tools/capturas/%s.png" % nome)
