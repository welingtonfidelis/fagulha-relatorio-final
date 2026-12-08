class_name DroneEstudo
extends Node3D
## O drone escaneador da sonda (docs/PLANO-SONDA.md, relatório §149): a mente da sonda, a "fagulha". Sai do corpo
## para estudar um lugar e voa em volta dele; quando o corpo cai, volta à base e entra num corpo novo; quando ele
## cai, a sonda acaba. Quem manda onde ele vai é a `ModoSonda`; aqui ficam o corpo dele (a mente A da prancha, de
## chapas, com o olho num tubo de lente: docs/VISUAL-SONDA.md §8, `tools/recon02_glb.py`), o raio do estudo e a vida.
##
## Fora do corpo ele é presa do enxame (as quatro propriedades que o `EnxameNo` procura): perto do chão, qualquer
## inseto que chega nele morde.

signal mordido(dano: float)

const CENA := preload("res://assets/armaduras/mente.glb")
const VIDA := 100.0
const DANO := 0.3  # quanto de cada mordida passa para a vida dele (a do andador é inteira)

var presa_ativa := false
var raio_presa := 0.45
var no_ar := false
var sem_grudar := true  # o saltador não sobe nele (doc §150): morde de baixo, como os outros
var vida := VIDA
var vida_max := VIDA  # o drone reforçado (relatório §151) tem mais
var mordidas := 0  # (as contas das fotos)

var raio_ligado := false  # o raio do estudo, do drone até `alvo`
var voando := false  # fora do encaixe: os jatos acesos
var pulso := false  # a melhoria do pulso: a faixa da cintura acesa
var alvo := Vector3.ZERO
## Voando solto, o corpo visível vai entre os dois últimos passos da física, como o foco da câmera
## (`CameraSonda.foco_suave`): quem move o drone (`ModoSonda`) só o move nos passos, e desenhado onde o último passo o
## deixou ele pulava na frente da câmera lisa (PLANO-SONDA §8, a câmera tremendo atrás dele voltando à base). Guardado
## no corpo, fica preso ao casco, que é desenhado nos passos.
var suave := false
var _vis: Node3D
var _fis := Vector3.ZERO
var _fis_ant := Vector3.ZERO
var _suave_ant := false
var _chamas: Node3D
var _luz: OmniLight3D
var _raio: MeshInstance3D
var _mat_olho: StandardMaterial3D
var _mat_olho_fundo: StandardMaterial3D
var _mat_pupila: StandardMaterial3D
var _mat_pulso: StandardMaterial3D
var _mat_raio: StandardMaterial3D
var _t := 0.0
var _pisca := 0.0


func _ready() -> void:
	process_physics_priority = 10  # depois de quem o move, como a câmera
	_vis = Node3D.new()
	_vis.name = "Visivel"
	add_child(_vis)
	# o corpo: as chapas na chapa da máquina, sem a poeira do chão; o olho, o fundo dele, a pupila e a faixa do pulso
	# em materiais deste drone, que mudam de cor
	var modelo: Node3D = CENA.instantiate()
	_vis.add_child(modelo)
	Andador.vestir(modelo, Transform3D.IDENTITY, true)
	_chamas = modelo.find_child("Chamas", true, false)
	_mat_olho = _brilho(Color(0.35, 0.85, 1.0), 3.0, Color(0.1, 0.1, 0.1))
	_mat_olho_fundo = _brilho(Color(0.18, 0.6, 0.8), 2.2, Color(0.05, 0.1, 0.12))
	_mat_pupila = _brilho(Color(0.03, 0.12, 0.16), 1.0, Color(0.03, 0.06, 0.08))
	_mat_pulso = _brilho(Color(0.35, 0.85, 1.0), 2.4, Color(0.1, 0.1, 0.1))
	for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			match m.resource_name if m else "":
				"olho":
					mi.set_surface_override_material(k, _mat_olho)
				"olho_fundo":
					mi.set_surface_override_material(k, _mat_olho_fundo)
				"pupila":
					mi.set_surface_override_material(k, _mat_pupila)
				"pulso":
					mi.set_surface_override_material(k, _mat_pulso)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(0.4, 0.85, 1.0)
	_luz.light_energy = 1.2
	_luz.omni_range = 5.0
	_luz.position = Vector3(0, -0.2, 0)
	_vis.add_child(_luz)
	# o raio: um cone fino da barriga até o lugar, que pulsa (a P2 troca pela grade do estudo)
	_mat_raio = StandardMaterial3D.new()
	_mat_raio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_raio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_raio.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_raio.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_raio.albedo_color = Color(0.3, 0.8, 1.0, 0.22)
	_raio = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 0.6
	cone.height = 1.0
	cone.radial_segments = 12
	cone.cap_top = false
	cone.cap_bottom = false
	_raio.mesh = cone
	_raio.material_override = _mat_raio
	_raio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raio.top_level = true
	_raio.visible = false
	add_child(_raio)


static func _brilho(cor: Color, forca: float, base: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = forca
	return m


func _physics_process(_delta: float) -> void:
	var p := global_position
	# saindo do corpo, ou num pulo grande (o corpo novo, o save), não há de onde alisar
	_fis_ant = _fis if suave and _suave_ant and p.distance_to(_fis) < 3.0 else p
	_fis = p
	_suave_ant = suave


## Onde o drone aparece neste quadro.
func pos_suave() -> Vector3:
	if not suave:
		return global_position
	return _fis_ant.lerp(_fis, Engine.get_physics_interpolation_fraction())


func _process(delta: float) -> void:
	_t += delta
	_vis.position = global_basis.inverse() * (pos_suave() - global_position) if suave else Vector3.ZERO
	_pisca = maxf(0.0, _pisca - delta * 3.0)
	var vermelho := Color(1.0, 0.25, 0.15)
	var azul := Color(0.35, 0.85, 1.0)
	var ferido := 1.0 - clampf(vida / vida_max, 0.0, 1.0)
	# ferido, o olho pisca vermelho; mordido agora, acende vermelho
	var cor := azul.lerp(vermelho, maxf(_pisca, ferido * (0.5 + 0.5 * sin(_t * 9.0)) if ferido > 0.5 else 0.0))
	_mat_olho.emission = cor
	_mat_olho_fundo.emission = cor * 0.55
	_mat_pupila.emission = cor * 0.12
	_luz.light_color = cor
	# a faixa da cintura: acesa com o pulso, pulsando devagar; sem ele, escura
	_mat_pulso.emission_energy_multiplier = (1.8 + 0.8 * sin(_t * 3.0)) if pulso else 0.0
	_mat_pulso.albedo_color = Color(0.1, 0.1, 0.1) if pulso else Color(0.07, 0.075, 0.08)
	if _chamas:
		_chamas.visible = voando
	_raio.visible = raio_ligado and visible
	if _raio.visible:
		var de := _vis.global_position + Vector3(0, -0.29, 0)  # o escâner embaixo
		var d := alvo - de
		var l := maxf(0.1, d.length())
		var b := Basis.looking_at(d / l, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.FORWARD)
		# o cilindro cresce em y: deita ele na direção do alvo, com a ponta fina (o +y) no drone
		b = b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, l, 1.0))
		_raio.global_transform = Transform3D(b, de + d * 0.5)
		_mat_raio.albedo_color.a = 0.14 + 0.1 * (0.5 + 0.5 * sin(_t * 7.0))


## O `EnxameNo` chama a cada mordida.
func levar_mordida(dano: float) -> void:
	if not presa_ativa or vida <= 0.0:
		return
	var d := dano * DANO
	vida = maxf(0.0, vida - d)
	mordidas += 1
	_pisca = 1.0
	mordido.emit(d)
