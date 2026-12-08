class_name DroneManutencao
extends Node3D
## Um drone de manutenção da base (relatório §150): o jogador pede o conserto, ele voa da base até a sonda, solda o
## corpo enquanto ela está parada e volta. Quem manda aonde ele vai é a `ModoSonda`; aqui ficam o corpo (o drone
## padrão com a solda no engate, docs/VISUAL-SONDA.md §11.3), o voo e o feixe da solda com as faíscas.

const ESCALA := 1.0

var soldando := false
var ponto_solda := Vector3.ZERO  # onde o feixe encosta no casco
var _modelo: DronePadrao
var _feixe: MeshInstance3D
var _mat_feixe: StandardMaterial3D
var _faisca_t := 0.0
var _t := 0.0


func _ready() -> void:
	_modelo = DronePadrao.montar(self, _ferramenta(), _escala())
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


## O que vai no engate (o de carga leva a caixa nos cabos, não no engate).
func _ferramenta() -> PackedScene:
	return DronePadrao.SOLDA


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
	_modelo.girar(delta, 40.0)
	_feixe.visible = soldando
	if not soldando:
		return
	var de := _modelo.ponta.global_position if _modelo.ponta else global_position + Vector3(0, -0.3, 0)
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
