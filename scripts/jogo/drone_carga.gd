class_name DroneCarga
extends DroneManutencao
## O drone de carga (relatório §159; o pedido dele: "se tiver munição pra repor, envia um drone extra com uma caixa ou
## algo grande que parece estar carregando munição"). Vem da base junto com os drones de manutenção quando há o que
## repor: a munição, as minas, a aranha ou os drones de apoio. Leva a caixa pendurada em quatro cabos, desce sobre a
## traseira da sonda parada, entrega e volta vazio. Quem manda aonde ele vai é a `ModoSonda`. O corpo é o drone
## padrão 1,5 vez maior, sem nada no engate; a caixa é a da folha (docs/VISUAL-SONDA.md §11.3, tools/destacavel.py).

const K := 1.5  # o tamanho dele (o drone padrão é 1×)
const CABO := 0.22 * K  # m de cabo entre o engate e a tampa da caixa
const CAIXA_ALTO := 0.26 * K
const CAIXA := Vector3(0.50 * K, CAIXA_ALTO, 0.34 * K)
const EM_CIMA := DronePadrao.ENGATE * K  # m do centro do drone até onde os cabos saem (o engate)
## Do centro do drone até o fundo da caixa: o drone fica isto acima de onde a caixa encosta.
const ALTURA := EM_CIMA + CABO + CAIXA_ALTO

var cheia := true  # ainda leva a caixa
var _caixa: Node3D
var _cabos: Array[MeshInstance3D] = []
var _balanco := 0.0


func _escala() -> float:
	return K


func _ferramenta() -> PackedScene:
	return null


func _ready() -> void:
	super._ready()
	var cabo := Acabamento.chapa(Color(0.1, 0.1, 0.1), 0.7, 0.4, 0.0, 0.0, 0.0)
	_caixa = Node3D.new()
	_caixa.name = "CaixaMunicao"
	_caixa.position = Vector3(0, -(EM_CIMA + CABO + CAIXA.y * 0.5), 0)
	add_child(_caixa)
	var modelo: Node3D = DronePadrao.CAIXA.instantiate()
	modelo.scale = Vector3.ONE * K
	_caixa.add_child(modelo)
	Andador.vestir(modelo, Transform3D.IDENTITY, true)
	# os quatro cabos, do engate aberto em cruz aos cantos da tampa (os olhais)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := _peca(Acabamento.cilindro(0.009, 0.009, 1.0, 5), cabo, Vector3.ZERO, self)
		c.set_meta("de", Vector3(s.x * 0.05, 0.005, s.y * 0.04) * K - Vector3(0, EM_CIMA, 0))
		c.set_meta("ate", Vector3(s.x * (CAIXA.x * 0.5 - 0.06 * K), -(EM_CIMA + CABO) + 0.03 * K, s.y * (CAIXA.z * 0.5 - 0.06 * K)))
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
