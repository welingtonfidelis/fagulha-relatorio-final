class_name DroneManutencao
extends Node3D
## Um drone de manutenção da base (relatório §150): o jogador pede o conserto, ele voa da base até a sonda, solda o
## corpo enquanto ela está parada e volta. Quem manda aonde ele vai é a `ModoSonda`; aqui ficam o corpo (o do drone
## construtor da base, menor), o voo e o feixe da solda com as faíscas.

const ESCALA := 0.8

var soldando := false
var ponto_solda := Vector3.ZERO  # onde o feixe encosta no casco
var _helices: Array[Node3D] = []
var _feixe: MeshInstance3D
var _mat_feixe: StandardMaterial3D
var _faisca_t := 0.0
var _t := 0.0


func _ready() -> void:
	var corpo := Acabamento.chapa(Color(0.85, 0.86, 0.88), 0.5, 0.35, 0.0, 0.0, 0.0)
	var escuro := Acabamento.chapa(Color(0.16, 0.16, 0.17), 0.6, 0.45, 0.0, 0.0, 0.0)
	var pa := StandardMaterial3D.new()
	pa.albedo_color = Color(0.1, 0.1, 0.11, 0.55)
	pa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pa.cull_mode = BaseMaterial3D.CULL_DISABLED
	var raiz := Node3D.new()
	raiz.scale = Vector3.ONE * _escala()
	add_child(raiz)
	var peca := func(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = malha
		mi.material_override = mat
		mi.position = pos
		pai.add_child(mi)
		return mi
	peca.call(Acabamento.caixa(Vector3(0.62, 0.22, 0.75), 0.07), corpo, Vector3.ZERO, raiz)
	peca.call(Acabamento.caixa(Vector3(0.64, 0.05, 0.77), 0.01), Acabamento.luz(Acabamento.LARANJA, 0.4, Acabamento.LARANJA), Vector3(0, 0.02, 0), raiz)
	peca.call(Acabamento.caixa(Vector3(0.3, 0.12, 0.3), 0.04), escuro, Vector3(0, -0.15, 0.05), raiz)
	# o bico da solda embaixo, laranja
	peca.call(Acabamento.cilindro(0.05, 0.03, 0.16, 8), escuro, Vector3(0, -0.27, 0.1), raiz)
	peca.call(Acabamento.cilindro(0.03, 0.03, 0.03, 8), Acabamento.luz(Acabamento.LARANJA, 3.0, Acabamento.LARANJA), Vector3(0, -0.36, 0.1), raiz)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var ponta := Vector3(s.x * 0.62, 0.06, s.y * 0.62)
		var braco := peca.call(Acabamento.caixa(Vector3(0.07, 0.05, 0.6), 0.01), escuro, ponta * 0.55, raiz) as MeshInstance3D
		braco.rotation.y = atan2(s.x, s.y)
		peca.call(Acabamento.cilindro(0.06, 0.07, 0.12, 10), escuro, ponta, raiz)
		var helice := Node3D.new()
		helice.position = ponta + Vector3(0, 0.08, 0)
		raiz.add_child(helice)
		peca.call(Acabamento.caixa(Vector3(0.56, 0.01, 0.06), 0.004), pa, Vector3.ZERO, helice)
		peca.call(Acabamento.caixa(Vector3(0.06, 0.01, 0.56), 0.004), pa, Vector3.ZERO, helice)
		_helices.append(helice)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.7, 0.4)
	luz.light_energy = 0.8
	luz.omni_range = 4.0
	luz.position.y = -0.3
	add_child(luz)
	_feixe = MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.025
	fm.bottom_radius = 0.07
	fm.height = 1.0
	fm.radial_segments = 8
	fm.cap_top = false
	fm.cap_bottom = false
	_feixe.mesh = fm
	_mat_feixe = StandardMaterial3D.new()
	_mat_feixe.albedo_color = Color(1.0, 0.75, 0.4, 0.55)
	_mat_feixe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_feixe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_feixe.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_feixe.cull_mode = BaseMaterial3D.CULL_DISABLED
	_feixe.material_override = _mat_feixe
	_feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe.top_level = true
	_feixe.visible = false
	add_child(_feixe)


## O tamanho do corpo (o drone de carga é maior).
func _escala() -> float:
	return ESCALA


## Um passo até `alvo` a `vel` m/s; `alto`: pelo menos 6 m acima do chão (o caminho da base). Devolve se chegou.
func voar(alvo: Vector3, vel: float, delta: float, alto := false, chega := 0.3) -> bool:
	var p := global_position
	var d := alvo - p
	var l := d.length()
	if l < chega:
		global_position = global_position.lerp(alvo, 1.0 - exp(-4.0 * delta))
		return true
	var q := p + d / l * minf(l, vel * delta * clampf(l / 4.0, 0.25, 1.0))
	if alto and Vector2(d.x, d.z).length() > 12.0:
		q.y = maxf(q.y, TerrenoTeste.altura(q.x, q.z) + 6.0)
	global_position = q
	if Vector2(d.x, d.z).length() > 0.5:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, 5.0 * delta))
	# inclina para a frente quando voa rápido
	rotation.x = lerpf(rotation.x, -0.25 * clampf(l / 6.0, 0.0, 1.0), minf(1.0, 4.0 * delta))
	return false


func _process(delta: float) -> void:
	_t += delta
	for h in _helices:
		h.rotation.y += delta * 40.0
	_feixe.visible = soldando
	if not soldando:
		return
	var de := global_position + Vector3(0, -0.3, 0)
	var d := ponto_solda - de
	var l := maxf(0.05, d.length())
	var b := Basis.looking_at(d / l, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.FORWARD)
	b = b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, l, 1.0))
	_feixe.global_transform = Transform3D(b, de + d * 0.5)
	_mat_feixe.albedo_color.a = 0.35 + 0.3 * absf(sin(_t * 23.0))
	_faisca_t -= delta
	if _faisca_t <= 0.0:
		_faisca_t = randf_range(0.18, 0.3)
		var onde := ponto_solda + Vector3(randf_range(-0.25, 0.25), randf_range(-0.1, 0.15), randf_range(-0.25, 0.25))
		EfeitosTiro.impacto(get_parent(), onde, 0.5)
		Som.toque3d(get_parent(), "solda", onde, -15.0, 6.0, 40.0)
