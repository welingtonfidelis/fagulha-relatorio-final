class_name EspecieFauna
extends RefCounted
## Uma espécie da fauna (relatório §310, a lista dele: em cada bioma, três bichos comuns em bandos e um gigante raro).
## A `Fauna` cuida do que é de todos: onde ficam as casas dos bandos, o corte pela distância da câmera, o susto da
## sonda e o das ondas, o ninho caído e os raios da física. A espécie diz onde mora (`casa_boa`), como cada bicho
## nasce (`vestir`), anda (`mover`), fica no mundo (`pousar`) e foge (`espantar`). O padrão daqui é o de um bicho de
## chão: passeia perto da casa, para um pouco, e corre para longe de quem o assustou.
##
## O modelo é `assets/fauna/<bioma>/<id>.glb` (coordenadas do Godot: Y para cima, -Z a frente, o pivô no chão, embaixo
## do meio do corpo, em metros de verdade). Cada parte que mexe é um nó com nome; `b.partes` tem todos pelo nome.
## Os materiais saem do kit orgânico (`pecas`, `luz_<cor>`, `noite_<cor>`) e o jogo os veste pelo bioma.

enum {CALMO, ANDA, FOGE, ESCONDIDO, EXTRA}

var fauna: Fauna
var id := ""
var bioma := ""
var cena: PackedScene
## Os bandos e o tamanho de cada um. O gigante é um bicho só no planeta inteiro (`gigante`).
var bandos := 4
var por_bando := Vector2i(4, 7)
var espalha := 4.5  # m: o raio do bando em volta da casa
var gigante := false
var espanta := 15.0  # m da sonda que assustam o bando (0: não se assusta com ela)
var foge_da_onda := true  # foge quando uma onda nasce perto (avisa quem joga de que lado ela vem)
var anima := 120.0  # m da câmera: mais longe, o bando fica parado
var desenho := 140.0  # m: a distância de desenho das malhas
var sombra: Array = ["Corpo"]  # as malhas que fazem sombra
var passo := Vector2(1.2, 6.0)  # m/s: passeando e fugindo (o padrão)
var fuga := Vector2(16.0, 26.0)  # m que cada um corre
var sossego := 6.0  # s sem susto até sair do esconderijo
var rampa_max := 22.0  # graus: a encosta mais forte da casa
var confere_solido := true  # o bot confere que nenhum fica dentro de algo sólido (os de chão; não os que sobem nas
# árvores, voam ou nadam)


## Um bicho do bando. `dados` guarda o que for só da espécie.
class Bicho:
	var no: Node3D
	var partes := {}
	var pos := Vector3.ZERO  # no chão (x, z; o y é da espécie)
	var rumo := 0.0  # rad em volta de Y (0: olhando para -Z)
	var alvo := Vector3.ZERO
	var vel := 0.0
	var estado := 0
	var t := 0.0
	var fase := 0.0
	var dados := {}


func _init(nome: String, b: String) -> void:
	id = nome
	bioma = b


## O arquivo do modelo.
func modelo() -> String:
	return "res://assets/fauna/%s/%s.glb" % [bioma, id]


## A casa de um bando pode ficar em `q` (x, z)? O padrão: chão seco, sem encosta forte e sem nada sólido em pé.
func casa_boa(q: Vector3) -> bool:
	return fauna.chao_bom(q.x, q.z, rampa_max) and fauna.livre(q)


## Onde mora o gigante: um ponto do território ou INF. O padrão: chão aberto, bem longe da base.
func casa_gigante() -> Vector3:
	for t in 60:
		var a := fauna.rng.randf() * TAU
		var r := fauna.rng.randf_range(150.0, fauna.mundo.raio_serra(cos(a) * 200.0, sin(a) * 200.0) - 60.0)
		var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if casa_boa(q):
			return q
	return Vector3.INF


## O ponto de um bicho novo no bando de `casa`.
func lugar_no_bando(casa: Vector3) -> Vector3:
	for t in 8:
		var q := casa + Vector3(fauna.rng.randf_range(-1.0, 1.0), 0.0, fauna.rng.randf_range(-1.0, 1.0)) * espalha
		if casa_boa(q):
			return Vector3(q.x, 0.0, q.z)
	return casa


## Logo depois de o bicho nascer (as partes já estão em `b.partes`).
func vestir(_b: Bicho) -> void:
	pass


## Um quadro do bicho: o estado, o passo e as poses. `s` é a sonda.
func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	match b.estado:
		CALMO:
			b.vel = move_toward(b.vel, 0.0, 3.0 * dt)
			b.t -= dt
			if b.t <= 0.0:
				b.alvo = fauna.perto_da_casa(bd, b.pos, self)
				b.estado = ANDA
		ANDA:
			ir(b, passo.x, dt)
			if Fauna._xz(b.alvo - b.pos).length() < 0.3:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(5.0, 14.0)
		FOGE:
			var falta := Fauna._xz(b.alvo - b.pos).length()
			ir(b, passo.y * clampf(falta / 6.0, 0.35, 1.0), dt, 8.0)
			if falta < 0.4:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(4.0, 9.0)
		ESCONDIDO:
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(3.0, 8.0)


## O bicho no mundo: o padrão é no chão, deitado no relevo.
func pousar(b: Bicho) -> void:
	var chao := fauna.chao(b.pos.x, b.pos.z)
	b.no.global_transform = Transform3D(fauna.assentar(Basis(Vector3.UP, b.rumo), b.pos, 1.0), Vector3(b.pos.x, chao, b.pos.z))


## O bando levou um susto vindo de `de`: o padrão é cada um correr para longe, num rumo um pouco torto.
func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b in bd.bichos:
		b.alvo = fauna.destino(b.pos, fauna.fugir_de(b.pos, de), fauna.rng.randf_range(fuga.x, fuga.y), self)
		b.estado = FOGE
		b.t = 0.0


## O som do susto (vazio: nenhum), tocado no meio do bando.
func som_susto() -> String:
	return "fauna_" + id


## Anda em linha reta até `b.alvo`, com aceleração `acel` e no máximo `v_max` m/s, virando para onde vai.
func ir(b: Bicho, v_max: float, dt: float, acel := 3.0) -> float:
	var d := Fauna._xz(b.alvo - b.pos)
	var dist := d.length()
	if dist < 0.01:
		return 0.0
	b.vel = move_toward(b.vel, v_max, acel * dt)
	var anda := minf(b.vel * dt, dist)
	b.pos += d / dist * anda
	b.rumo = lerp_angle(b.rumo, atan2(-d.x, -d.z), minf(1.0, 6.0 * dt))
	return anda
