class_name TropaVisual
extends Node3D
## A tropa (doc §9.2 e §41): os robôs do Fagulha, a pedido do usuário (2026-12-04), no lugar dos rascunhos feitos de
## caixas. Três são os robôs de combate de lá (o nosso robô com outras peças e outra pintura,
## `assets/vale/robos_inimigos/`) e dois são o nosso robô com um conjunto de armadura (`assets/vale/corpo/`, o mesmo
## `Corpo` do robô do jogador). Todos se mexem pelo `ArmaduraVisual`, como o robô do jogador, dirigidos por um
## `PoseTropa` (o `PoseInimigo` do Fagulha):
## - atirador: a Sentinela, de fuzil; o grosso da tropa;
## - chama: o nosso robô de Caldeira (a cabeça é a caldeira, com chaminé) e um lança-chamas no punho;
## - antiaereo: o Artilheiro, com os casulos de mísseis nas costas;
## - pesado: a Couraça, de canhão, que aguenta mais;
## - reparador: o nosso robô de Enfermeira, com um maçarico de solda no punho.
## O robô do jogador tem 1,2 m; os de combate ficam um pouco maiores e os de armadura, do tamanho dele.
##
## Desde a §135 a tropa é o `TropaPatas` (o chassi de quatro patas com a carga); este fica para o nosso robô ("robo")
## nas fotos de escala e sentado nas máquinas, e guarda os `TIPOS` e os `NOMES` da tropa.

const TIPOS := ["atirador", "chama", "antiaereo", "pesado", "reparador"]
const NOMES := {"atirador": "Atirador", "chama": "Chama", "antiaereo": "Antiaéreo", "pesado": "Pesado",
	"reparador": "Reparador"}
## "modelo": um robô de combate do Fagulha; "corpo": o conjunto de armadura vestido no nosso robô. "altura" em
## metros (0: a do nosso robô).
const FICHAS := {
	"atirador": {"modelo": "sentinela", "altura": 1.4},
	"chama": {"corpo": "caldeira", "altura": 0.0},
	"antiaereo": {"modelo": "artilheiro", "altura": 1.45},
	"pesado": {"modelo": "couraca", "altura": 1.55},
	"reparador": {"corpo": "enfermeira", "altura": 0.0},
	"robo": {"altura": 0.0},  # o nosso robô sem nada (as fotos de escala, como a dos rascunhos da armadura)
}
const ROBO := ArmaduraVisual.RECON  # o robô do jogador (doc §136)
const COMBATE := "res://assets/vale/robos_inimigos/%s.glb"
const SEM_CHAO := -1000.0  # a chapa sem a poeira que sobe do chão (é dos prédios parados)

var tipo := "atirador"
var corpo: ArmaduraVisual
var pose := PoseTropa.new()
var altura := 1.2  # em metros, já na escala
var escala := 1.0
var mirando := false  # o braço da arma estendido para a frente
# quem dirige (o `Soldado`) enche estes: a velocidade no mundo, para onde o corpo olha (giro, no espaço da tropa),
# a inclinação da mira e se caiu
var vel := Vector3.ZERO
var rumo := 0.0
var mira_pitch := 0.0
var caido := false
## Posturas que ele não usa andando (doc §46: caber no andador): "" (a de sempre), "abaixado" (a do jogador),
## "sentado" e "deitado". Muda com `posar`.
var postura := ""

## As juntas de cada postura, em graus (como o `sobrepor` do ArmaduraVisual). Nas juntas dos dois lados vai o
## esquerdo e o direito espelha o z.
const POSTURAS := {
	# sentado com as pernas esticadas à frente (como nos móveis do Fagulha) e as mãos nos comandos: uns 0,8 m
	"sentado": {"quadril": Vector3(-97, 0, 4), "joelho": Vector3(8, 0, 0), "tornozelo": Vector3(8, 0, 0),
		"tronco": Vector3(-4, 0, 0), "cabeca": Vector3(-6, 0, 0), "ombro": Vector3(-46, 0, 10),
		"cotovelo": Vector3(-44, 0, 0)},
	# reto, os braços ao longo do corpo (quem deita é o nó, de costas)
	"deitado": {"quadril": Vector3(0, 0, 2), "joelho": Vector3(4, 0, 0), "tornozelo": Vector3(0, 0, 0),
		"tronco": Vector3(0, 0, 0), "cabeca": Vector3(-8, 0, 0), "ombro": Vector3(4, 0, 5),
		"cotovelo": Vector3(-10, 0, 0)},
}
const SEM_LADO := ["raiz", "tronco", "cabeca"]


func _init(t := "atirador") -> void:
	tipo = t
	name = NOMES.get(t, t)


func _ready() -> void:
	var f: Dictionary = FICHAS[tipo]
	corpo = ArmaduraVisual.new()
	corpo.name = "Corpo"
	corpo.caminho_modelo = (COMBATE % f["modelo"]) if f.has("modelo") else ROBO
	corpo.preparar()
	corpo.yaw_forcado = 0.0  # quem vira é o nó da tropa; o corpo fica de frente para onde ele olha
	add_child(corpo)
	if f.has("corpo"):
		corpo._guardar_fabrica()
		var pedido := {}
		for parte: String in Corpo.PARTES:
			pedido[parte] = f["corpo"]
		corpo.vestir_corpo(pedido)
	var alto := _medir()
	pose.altura = alto
	altura = alto
	if float(f["altura"]) > 0.0:
		escala = float(f["altura"]) / maxf(0.01, alto)
		corpo.scale = Vector3.ONE * escala
		altura = float(f["altura"])
	match tipo:
		"chama":
			_lanca_chamas()
		"reparador":
			_macarico()
	for i in 8:  # as juntas chegam na pose de parado
		corpo.atualizar(0.2, pose)
	_juntar_pecas()


## As peças presas na mesma junta viram uma malha por material (doc §85): o soldado tinha de 72 a 116 malhas, e
## os 16 da tropa eram o grosso das chamadas de desenho da vista do drone. As juntas e o que o `ArmaduraVisual` mexe
## sozinho (os olhos, os dedos, as luvas, as chamas) ficam soltos.
const PECAS_SOLTAS := ["olho", "dedos", "luva", "boca", "punho", "chama", "lamina", "rabo", "aleta", "pod"]


func _juntar_pecas() -> void:
	if corpo.esqueleto != null:
		return
	var fora: Array = corpo.j.values()
	fora.append_array(corpo.chamas)
	fora.append_array(corpo.chamas_pequenas)
	if corpo.chama_tiro:
		fora.append(corpo.chama_tiro)
	Acabamento.juntar_nas_juntas(corpo, fora, PECAS_SOLTAS, "tropa:" + tipo)
	corpo._malhas.clear()  # as peças medidas para abaixar e sentar: mede de novo nas juntadas
	corpo._pontos.clear()
	corpo._perna.clear()


func _process(delta: float) -> void:
	pose.estado = Armadura.Estado.CHAO
	pose.velocity = vel / maxf(escala, 0.01)  # no espaço do modelo: a passada não escorrega
	pose.atirando = 0.6 if mirando and not caido else 0.0
	pose.camera.yaw = rumo
	pose.camera.pitch = mira_pitch
	pose.em_pane = caido
	pose.postura = 1 if postura == "abaixado" else 0
	corpo.yaw_forcado = rumo
	corpo.atualizar(minf(delta, 0.1), pose)


## Muda a postura (veja `POSTURAS`) e já chega nela, sem esperar as juntas (as fotos param o tempo).
func posar(p: String) -> void:
	postura = p
	corpo.sobrepor.clear()
	var juntas: Dictionary = POSTURAS.get(p, {})
	for k: String in juntas:
		var g: Vector3 = juntas[k]
		if k in SEM_LADO:
			corpo.sobrepor[k] = g
		else:
			corpo.sobrepor[k + "E"] = g
			corpo.sobrepor[k + "D"] = Vector3(g.x, -g.y, -g.z)
	for i in 16:
		_process(0.1)


## Põe o ponto mais baixo do corpo (as malhas visíveis) na altura `y` do mundo: para sentar ou deitar em cima de
## alguma coisa.
func assentar(y: float) -> void:
	var baixo := INF
	for mi: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var c := mi.global_transform * mi.mesh.get_aabb()
		baixo = minf(baixo, c.position.y)
	if baixo < INF:
		global_position.y += y - baixo


## De onde sai o tiro: um pouco além do punho direito, na linha do antebraço (no chama, a boca do lança-chamas).
func boca() -> Vector3:
	var punho := corpo.j.get("punhoD") as Node3D
	var cotovelo := corpo.j.get("cotoveloD") as Node3D
	if punho == null or cotovelo == null:
		return global_position + Vector3(0, altura * 0.6, 0)
	var d := (punho.global_position - cotovelo.global_position).normalized()
	return punho.global_position + d * (0.36 if tipo == "chama" else 0.22) * maxf(escala, 0.5)


## De onde sai o míssil do antiaéreo: os casulos das costas.
func costas() -> Vector3:
	return global_position + Vector3(0, altura * 0.85, 0) + corpo.global_basis.z.normalized() * 0.2


## A altura do corpo (as malhas visíveis, no espaço da tropa), antes da escala.
func _medir() -> float:
	var caixa := AABB()
	var primeiro := true
	var inv := global_transform.affine_inverse()
	for mi: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var c := inv * mi.global_transform * mi.mesh.get_aabb()
		caixa = c if primeiro else caixa.merge(c)
		primeiro = false
	return caixa.size.y if not primeiro else 1.2


# ------------------------------------------------------------------ as ferramentas no punho

## Um nó preso no punho direito, com o Y apontando para fora do punho (na direção do antebraço).
func _no_punho() -> Node3D:
	var punho := corpo.j.get("punhoD") as Node3D
	var cotovelo := corpo.j.get("cotoveloD") as Node3D
	var no := Node3D.new()
	if punho == null or cotovelo == null:
		corpo.add_child(no)
		return no
	punho.add_child(no)
	var dir := punho.global_position - cotovelo.global_position
	var local := (punho.global_basis.inverse() * dir).normalized()
	no.basis = _apontar(local)
	no.position = local * 0.06
	return no


func _lanca_chamas() -> void:
	var no := _no_punho()
	var escuro := Acabamento.chapa(Color(0.16, 0.15, 0.15), 0.5, 0.55, 0.0, SEM_CHAO, 0.3)
	var latao := Acabamento.chapa(Color(0.78, 0.6, 0.3), 0.7, 0.35, 0.0, SEM_CHAO, 0.2)
	var vermelho := Acabamento.chapa(Color(0.75, 0.2, 0.12), 0.3, 0.5, 0.0, SEM_CHAO, 0.3)
	_cano(no, Vector3(0, -0.04, 0), Vector3(0, 0.26, 0), 0.032, escuro)
	_cano(no, Vector3(0, 0.08, 0), Vector3(0, 0.16, 0), 0.042, latao)  # o anel do meio
	_cano(no, Vector3(0, 0.24, 0), Vector3(0, 0.33, 0), 0.05, latao)  # o bocal largo
	_cano(no, Vector3(0.0, 0.0, 0.055), Vector3(0.0, 0.17, 0.055), 0.03, vermelho)  # o tanquinho de baixo
	var piloto := MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.022
	bola.height = 0.044
	piloto.mesh = bola
	piloto.material_override = Acabamento.luz(Color(0.4, 0.6, 1.0), 4.0)
	piloto.position = Vector3(0, 0.345, 0.02)
	no.add_child(piloto)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.55, 0.2)
	luz.light_energy = 0.5
	luz.omni_range = 1.0
	luz.position = Vector3(0, 0.4, 0)
	no.add_child(luz)


func _macarico() -> void:
	var no := _no_punho()
	var escuro := Acabamento.chapa(Color(0.16, 0.15, 0.15), 0.5, 0.55, 0.0, SEM_CHAO, 0.3)
	var cinza := Acabamento.chapa(Color(0.6, 0.6, 0.62), 0.7, 0.35, 0.0, SEM_CHAO, 0.2)
	_cano(no, Vector3(0, -0.02, 0), Vector3(0, 0.1, 0), 0.03, escuro)  # o cabo
	_cano(no, Vector3(0, 0.1, 0), Vector3(0, 0.24, 0.03), 0.011, cinza)  # o bico, um pouco torto
	var ponta := MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.02
	bola.height = 0.04
	ponta.mesh = bola
	ponta.material_override = Acabamento.luz(Color(0.6, 0.8, 1.0), 6.0)
	ponta.position = Vector3(0, 0.25, 0.032)
	no.add_child(ponta)
	var faisca := OmniLight3D.new()
	faisca.light_color = Color(0.6, 0.8, 1.0)
	faisca.light_energy = 0.6
	faisca.omni_range = 0.9
	faisca.position = Vector3(0, 0.28, 0.04)
	no.add_child(faisca)


## Um cano redondo de `a` até `b`, dentro de `pai`.
func _cano(pai: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var dir := b - a
	var mi := MeshInstance3D.new()
	mi.mesh = Acabamento.cilindro(r, r, dir.length(), 12)
	mi.material_override = mat
	pai.add_child(mi)
	mi.position = (a + b) * 0.5
	mi.basis = _apontar(dir.normalized())


## Uma base com o Y em `y`.
static func _apontar(y: Vector3) -> Basis:
	var x := Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	return Basis(x, y, z)
