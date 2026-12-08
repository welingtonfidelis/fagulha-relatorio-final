class_name DronePadrao
extends RefCounted
## O drone padrão (docs/VISUAL-SONDA.md §11.3; a escolha dele: o B, de braços dobráveis): um corpo só para todo drone
## que voa, mudando a ferramenta no engate da barriga e o tamanho. O de apoio leva a arma, o de manutenção e o
## construtor da base a solda, e o de carga, 1,5 vez maior, a caixa de munição nos cabos (os cabos são dele). Os
## modelos vêm de tools/destacavel.py (exportados por tools/recon02_glb.py); aqui eles são montados, vestidos com a
## chapa da sonda e a faixa de luz da espinha ganha um material deste drone, que muda de cor.

const CORPO := preload("res://assets/armaduras/drone.glb")
const ARMA := preload("res://assets/armaduras/drone_arma.glb")
const SOLDA := preload("res://assets/armaduras/drone_solda.glb")
const CAIXA := preload("res://assets/armaduras/caixa_municao.glb")
const CIANO := Color(0.35, 0.85, 1.0)
## Do centro do drone 1× até a face do engate, onde a ferramenta encosta (tools/destacavel.py, `engate`).
const ENGATE := 0.072

var raiz: Node3D  # o modelo inteiro, já na escala
var helices: Array[Node3D] = []
var arma: Node3D  # a junta que sobe e desce o cano (só com a arma)
var ponta: Node3D  # a boca da arma ou o bico da solda
var luz: StandardMaterial3D  # a faixa da espinha


## Monta o drone em `pai`, com a `ferramenta` (ARMA, SOLDA ou nada) e o tamanho `escala`.
static func montar(pai: Node3D, ferramenta: PackedScene = null, escala := 1.0) -> DronePadrao:
	var d := DronePadrao.new()
	d.raiz = Node3D.new()
	d.raiz.name = "Modelo"
	d.raiz.scale = Vector3.ONE * escala
	pai.add_child(d.raiz)
	var corpo: Node3D = CORPO.instantiate()
	d.raiz.add_child(corpo)
	if ferramenta:
		var f: Node3D = ferramenta.instantiate()
		(corpo.find_child("Engate", true, false) as Node3D).add_child(f)
		d.arma = f.find_child("Arma", true, false) as Node3D
		d.ponta = f.find_child("Boca", true, false) as Node3D
		if d.ponta == null:
			d.ponta = f.find_child("Bico", true, false) as Node3D
	Andador.vestir(d.raiz, Transform3D.IDENTITY, true)
	d.luz = Acabamento.luz(CIANO, 2.5)
	DronePadrao.pintar(d.raiz, "luz_drone", d.luz)
	for h in corpo.find_children("Helice_*", "Node3D", true, false):
		d.helices.append(h as Node3D)
	return d


## Troca, em tudo abaixo de `no`, as superfícies do material `nome` (do glb) por `mat`.
static func pintar(no: Node, nome: String, mat: Material) -> void:
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m != null and m.resource_name == nome:
				mi.set_surface_override_material(s, mat)


## Gira as hélices (rad/s; as do mesmo lado em sentidos opostos, como num quadricóptero).
func girar(delta: float, vel: float) -> void:
	for k in helices.size():
		helices[k].rotation.y += delta * vel * (1.0 if k % 2 == 0 else -1.0)


## A cor da faixa (a carga, a vida).
func cor(c: Color) -> void:
	luz.emission = c
