class_name DroneCarga
extends DroneManutencao
## O drone de carga (relatório §159; o pedido dele: "se tiver munição pra repor, envia um drone extra com uma caixa ou
## algo grande que parece estar carregando munição"). Vem da base junto com os drones de manutenção quando há o que
## repor: a munição, as minas, a aranha ou os drones de apoio. Leva a caixa pendurada em quatro cabos, desce sobre a
## traseira da sonda parada, entrega e volta vazio. Quem manda aonde ele vai é a `ModoSonda`. Em cinza: a cara é da P6.

const CABO := 0.9  # m de cabo entre o corpo e a tampa da caixa
const CAIXA_ALTO := 0.6
const CAIXA := Vector3(1.25, CAIXA_ALTO, 0.8)
const EM_CIMA := 0.2  # m do centro do drone até onde os cabos saem
## Do centro do drone até o fundo da caixa: o drone fica isto acima de onde a caixa encosta.
const ALTURA := EM_CIMA + CABO + CAIXA_ALTO

var cheia := true  # ainda leva a caixa
var _caixa: Node3D
var _cabos: Array[MeshInstance3D] = []
var _balanco := 0.0


func _escala() -> float:
	return 1.15


func _ready() -> void:
	super._ready()
	var verde := Acabamento.chapa(Color(0.25, 0.29, 0.18), 0.35, 0.65, 0.0, 0.0, 0.0)
	var escuro := Acabamento.chapa(Color(0.14, 0.15, 0.12), 0.6, 0.5, 0.0, 0.0, 0.0)
	var amarelo := Acabamento.chapa(Color(0.92, 0.72, 0.16), 0.2, 0.55, 0.0, 0.0, 0.0)
	var cabo := Acabamento.chapa(Color(0.1, 0.1, 0.1), 0.7, 0.4, 0.0, 0.0, 0.0)
	_caixa = Node3D.new()
	_caixa.name = "CaixaMunicao"
	_caixa.position = Vector3(0, -(EM_CIMA + CABO + CAIXA.y * 0.5), 0)
	add_child(_caixa)
	_peca(Acabamento.caixa(CAIXA, 0.05), verde, Vector3.ZERO, _caixa)
	# a tampa, as cintas escuras e a faixa amarela de munição
	_peca(Acabamento.caixa(Vector3(CAIXA.x + 0.04, 0.08, CAIXA.z + 0.04), 0.02), escuro, Vector3(0, CAIXA.y * 0.5 - 0.02, 0), _caixa)
	for x in [-0.46, 0.46]:
		_peca(Acabamento.caixa(Vector3(0.07, CAIXA.y + 0.02, CAIXA.z + 0.03), 0.01), escuro, Vector3(x, 0, 0), _caixa)
	_peca(Acabamento.caixa(Vector3(0.62, 0.09, CAIXA.z + 0.02), 0.005), amarelo, Vector3(0, 0.06, 0), _caixa)
	# as alças dos lados
	for x in [-1.0, 1.0]:
		_peca(Acabamento.caixa(Vector3(0.05, 0.07, 0.3), 0.01), escuro, Vector3(x * (CAIXA.x * 0.5 + 0.03), 0.06, 0), _caixa)
	# o nome, dos dois lados compridos
	for z in [-1.0, 1.0]:
		var nome := Label3D.new()
		nome.text = "MUNIÇÃO"
		nome.font_size = 44
		nome.pixel_size = 0.0035
		nome.modulate = Color(0.95, 0.78, 0.25)
		nome.outline_size = 0
		nome.position = Vector3(0, -0.12, z * (CAIXA.z * 0.5 + 0.03))
		nome.rotation.y = 0.0 if z > 0.0 else PI
		_caixa.add_child(nome)
	# os quatro cabos, dos cantos do corpo aos cantos da tampa
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := _peca(Acabamento.cilindro(0.012, 0.012, 1.0, 5), cabo, Vector3.ZERO, self)
		c.set_meta("de", Vector3(s.x * 0.3, -EM_CIMA * 0.5, s.y * 0.25))
		c.set_meta("ate", Vector3(s.x * (CAIXA.x * 0.5 - 0.08), -(EM_CIMA + CABO), s.y * (CAIXA.z * 0.5 - 0.08)))
		_cabos.append(c)
	_esticar_cabos()


func _peca(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


func _process(delta: float) -> void:
	super._process(delta)
	if not cheia or _caixa == null:
		return
	# a caixa balança um pouco atrás do voo (a inclinação do corpo, ao contrário)
	_balanco = lerpf(_balanco, -rotation.x * 0.8, minf(1.0, 3.0 * delta))
	_caixa.rotation.x = _balanco + sin(_t * 1.7) * 0.03
	_caixa.rotation.z = sin(_t * 1.3) * 0.025
	_esticar_cabos()


## Cada cabo vai do canto do corpo ao canto da tampa, seguindo o balanço da caixa.
func _esticar_cabos() -> void:
	for c in _cabos:
		var a: Vector3 = c.get_meta("de")
		var b: Vector3 = _caixa.transform * (Vector3(c.get_meta("ate")) - Vector3(0, _caixa.position.y, 0))
		var d := b - a
		var l := maxf(0.05, d.length())
		var base := Basis.looking_at(d / l, Vector3.FORWARD if absf(d.normalized().y) > 0.98 else Vector3.UP)
		c.transform = Transform3D(base * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, l, 1.0)), (a + b) * 0.5)


## A caixa desce na traseira da sonda e some dentro dela; os cabos sobem. Depois disto o drone volta vazio.
func entregar() -> void:
	if not cheia:
		return
	cheia = false
	Som.toque3d(get_parent(), "municao_repor", _caixa.global_position, -2.0, 8.0, 60.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_caixa, "position:y", _caixa.position.y - 0.55, 0.5).set_ease(Tween.EASE_IN)
	tw.tween_property(_caixa, "scale", Vector3(0.9, 0.05, 0.9), 0.5).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		_caixa.visible = false
		for c in _cabos:
			c.visible = false)
