class_name Capsulas
extends MultiMeshInstance3D
## As cápsulas que as torres cospem a cada tiro (doc §48): o latão sai do lado da cabeça girando, quica no chão
## tilintando e fica deitado um tempo antes de afundar e sumir. Todas num MultiMesh só, uma por cena; quando
## enche, a mais velha dá lugar à nova.

const MAX := 400
const GRAVIDADE := 9.8
const DEITADA := 24.0  # segundos no chão
const SOME := 1.5  # os últimos, afundando
const RAIO := 0.022
const COMP := 0.13
const LIVRE := 0
const NO_AR := 1
const NO_CHAO := 2

var altura: Callable  # (x, z) -> o chão ali

var _estado := PackedByteArray()
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _giro := PackedVector3Array()  # eixo * rad/s
var _base: Array[Basis] = []
var _idade := PackedFloat32Array()
var _quiques := PackedByteArray()
var _prox := 0
var _usadas := 0
var _tilim_t := 0.0
## Para os testes: quantas saíram e quantas tocaram no chão.
var soltas := 0
var tilins := 0


## A cena tem uma; quem atira pega por aqui (cria na primeira).
static func da_cena(no: Node, chao: Callable) -> Capsulas:
	var raiz := no.get_tree().current_scene if no.is_inside_tree() else null
	if raiz == null:
		return null
	var c := raiz.get_node_or_null("Capsulas") as Capsulas
	if c == null:
		c = Capsulas.new()
		c.name = "Capsulas"
		c.altura = chao
		raiz.add_child(c)
	return c


func _init() -> void:
	_estado.resize(MAX)
	_pos.resize(MAX)
	_vel.resize(MAX)
	_giro.resize(MAX)
	_base.resize(MAX)
	_idade.resize(MAX)
	_quiques.resize(MAX)
	var cil := CylinderMesh.new()
	cil.top_radius = RAIO * 0.8  # o gargalo, mais fino
	cil.bottom_radius = RAIO
	cil.height = COMP
	cil.radial_segments = 7
	cil.rings = 0
	var latao := StandardMaterial3D.new()
	latao.albedo_color = Color(0.86, 0.64, 0.27)
	latao.metallic = 0.9
	latao.roughness = 0.3
	latao.emission_enabled = true
	latao.emission = Color(0.25, 0.16, 0.05)  # um brilho de latão, para não sumir na sombra do chão
	cil.material = latao
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cil
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1000, 8000))
	top_level = true


## Uma cápsula nova em `onde`, com a velocidade da ejeção.
func lancar(onde: Vector3, vel: Vector3) -> void:
	if not onde.is_finite():
		return
	var k := _prox
	_prox = (_prox + 1) % MAX
	_usadas = mini(MAX, _usadas + 1)
	multimesh.visible_instance_count = _usadas
	_estado[k] = NO_AR
	_pos[k] = onde
	_vel[k] = vel
	_giro[k] = Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)).normalized() * randf_range(14.0, 26.0)
	_base[k] = Basis(Vector3(randf(), randf(), randf()).normalized(), randf() * TAU)
	_idade[k] = 0.0
	_quiques[k] = 0
	soltas += 1


func _process(delta: float) -> void:
	_tilim_t -= delta
	if delta <= 0.0:
		return
	var mm := multimesh
	for k in _usadas:
		var e := _estado[k]
		if e == NO_AR:
			_voar(k, delta)
			mm.set_instance_transform(k, Transform3D(_base[k], _pos[k]))
		elif e == NO_CHAO:
			_idade[k] += delta
			var falta := DEITADA - _idade[k]
			if falta <= 0.0:
				_estado[k] = LIVRE
				mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -1000, 0)))
			elif falta < SOME:
				mm.set_instance_transform(k, Transform3D(_base[k], _pos[k] - Vector3(0, RAIO * 2.5 * (1.0 - falta / SOME), 0)))


func _voar(k: int, delta: float) -> void:
	var v := _vel[k]
	v.y -= GRAVIDADE * delta
	v *= 1.0 - 0.25 * delta  # o ar segura um pouco
	var p := _pos[k] + v * delta
	var w := _giro[k]
	_base[k] = (Basis(w.normalized(), w.length() * delta) * _base[k]).orthonormalized()
	var chao := float(altura.call(p.x, p.z)) if altura.is_valid() else 0.0
	if p.y <= chao + RAIO and v.y < 0.0:
		p.y = chao + RAIO
		if v.y < -1.3 and _quiques[k] < 3:
			# quica: perde quase tudo para cima, metade para o lado, e o giro troca
			v = Vector3(v.x * 0.55, -v.y * 0.3, v.z * 0.55)
			_giro[k] = Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)).normalized() * w.length() * 0.6
			_quiques[k] += 1
			_tilintar(p, _quiques[k])
		else:
			# deita de lado, na direção em que o corpo estava
			var eixo := _base[k].y
			var giro := atan2(eixo.x, eixo.z) if Vector2(eixo.x, eixo.z).length() > 0.05 else randf() * TAU
			_base[k] = Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, PI * 0.5)
			_estado[k] = NO_CHAO
			_idade[k] = 0.0
	_vel[k] = v
	_pos[k] = p


## O tlim do latão no chão: o primeiro quique mais alto; no máximo uns 14 por segundo na cena.
func _tilintar(onde: Vector3, quique: int) -> void:
	tilins += 1
	if _tilim_t > 0.0:
		return
	_tilim_t = 0.07
	Som.toque3d(self, Som.variacao("capsula", 4), onde, -15.0 - 5.0 * float(quique - 1), 3.0, 40.0)


## Quantas estão no chão agora (testes e fotos).
func no_chao() -> int:
	var n := 0
	for k in _usadas:
		if _estado[k] == NO_CHAO:
			n += 1
	return n
