class_name Migracao
extends Node
## A horda migrando (relatório §358; o último dos eventos da lista, pedido por ele em 2026-12-18): um bando grande
## atravessa a região de um lado ao outro, passando a `PASSA` m da sonda. Quem vem por `Eventos`, com o aviso 40 s
## antes, de que lado ela vem e quantos são.
##
## - **Longe, ela passa.** O caminho é reto, de `LONGE` m de um lado da sonda a `LONGE` m do outro, e fica a mais de
##   `BASE_LIVRE` m da base. Os insetos só caçam a menos de 22 m (o `persegue_` do enxame), então a sonda parada vê a
##   horda passar sem ser mordida. No enxame, é uma onda que já investe, num campo cujo alvo é um ponto da reta `FRENTE`
##   m à frente do meio dela, que anda com ela (`GUIA` s): o campo contorna o morro ou a água de agora e ela volta à
##   reta. (Indo ao arco de espera, como numa onda de estudo, eles abriam até 23 m para os lados, e um preso numa pedra
##   fazia a onda "chegar" no meio do caminho; com o campo direto em `para`, o caminho mais curto contornava um morro
##   colado na sonda, no deserto, ou a água por mais de 130 m, no alagado.)
## - **Perto ou no tiro, ela vira.** Um inseto morto com ela a menos de `OUVE` m da sonda, ou uma mordida na sonda com
##   um inseto colado nela: daí em diante o campo segue a sonda (`SEGUE`), como num bando da noite, e a horda inteira
##   vem atrás dela. Acaba quando não sobra nenhum inseto perto por `SOME` s ou depois de `VIRADA_DURA` s.
## - **No fim**, os que sobraram recuam para o lado aonde iam e somem (`Enxame.recuar`, que vale para todos: com um bando
##   da noite ou uma luta em volta, quem recua depois é ele).
## - O tamanho e as espécies seguem o nível da área, como nos bandos da noite, mais cheios (`TAMANHO`). Com o cheiro de
##   ninho (P4), vem com metade.
## - Ouve-se de longe: o chiado da massa andando, no meio dela, e um grito de vez em quando.
## - Com ela passando, não sai bando da noite (`BandoNoite.pode`). Se um estudo começa no meio, ela fica com a luta.

enum Estado { PARADA, PASSANDO, VIROU }

const LONGE := 130.0  # m da sonda, em linha: onde ela nasce e onde acaba
const PASSA := 55.0  # m: o mais perto da sonda que o caminho passa (o arco do fim abre os insetos uns 20 m para os lados)
const BASE_LIVRE := 130.0  # m: o caminho inteiro fica mais longe que isso da base
const TAMANHO := [20, 28, 36, 44]  # pelo nível da área
const SEGUE := 3.0  # s entre uma atualização do campo e a próxima, virada
const SOME := 8.0  # s sem inseto perto da sonda: a virada acabou
const PERTO := 150.0  # m: o que conta como perto da sonda, virada (ela vira a até `OUVE` m: dá tempo de chegar)
const DURA := 150.0  # s: passando, ela acaba de qualquer jeito
const VIRADA_DURA := 120.0
const OUVE := 130.0  # m: um inseto morto com o meio dela mais perto que isso da sonda a faz virar
const CHEGOU := 25.0  # m: o meio dela tão perto de `para`, ou
const FOI := 120.0  # m: tão longe da sonda depois de passar perto, ela passou
const FRENTE := 50.0  # m à frente do meio dela, na reta: o alvo do campo
const GUIA := 2.5  # s entre uma volta do alvo e a próxima
const GRITO := Vector2(4.0, 8.0)  # s entre um grito de longe e o próximo
const VOZES := {"corredor": 3, "rastejador": 2, "couracado": 2, "cuspidor": 2, "zumbidor": 2}

var modo: ModoSonda
var estado := Estado.PARADA
var de := Vector3.INF  # onde ela nasce
var para := Vector3.INF  # aonde vai
var n := 0  # quantos
var nivel := 1
var como_acabou := ""  # "passou", "dispersou" (depois de virar), "luta"
var meio := Vector3.INF  # o meio da massa agora (o som e os testes)
var soltas := 0  # testes
var viradas := 0
var _onda := -1
var _campo := -1
var _t := 0.0
var _perto_ja := false  # o meio dela já passou a menos de `FOI` m da sonda
var _mortos := 0
var _vida := 0.0
var _vazio_t := 0.0
var _segue_t := 0.0
var _meio_t := 0.0
var _grito_t := 0.0
var _vindas: Array[int] = []
var _contas: Array[int] = []  # quantos de cada espécie (na ordem do `EnxameNo.NOMES`)
var _guia_t := 0.0
var _som: Node3D
var _chiado: AudioStreamPlayer3D


func comecar(m: ModoSonda) -> void:
	modo = m
	_som = Node3D.new()
	_som.name = "SomMigracao"
	add_child(_som)


func _sim() -> Object:
	var j := modo.jogo
	return j.enxame.sim if j.enxame and j.enxame.sim else null


func ativa() -> bool:
	return estado != Estado.PARADA


## Acha o caminho dela em volta da sonda de agora: reto, passando a `PASSA` m, com as pontas dentro do território e
## o caminho todo longe da base. Devolve se achou (sem caminho, o evento não vem).
func planejar() -> bool:
	if modo.corpo == null or modo.corpo.destruido:
		return false
	var c := modo.onde()
	var m := TerrenoTeste.mundo()
	for tentativa in 24:
		var a := randf() * TAU
		var dir := Vector3(sin(a), 0.0, cos(a))
		var lat := Vector3(-dir.z, 0.0, dir.x) * (1.0 if randf() < 0.5 else -1.0)
		var perto := c + lat * PASSA
		var s := perto - dir * LONGE
		var e := perto + dir * LONGE
		if not (_cabe(m, s) and _cabe(m, e)):
			continue
		if _dist_reta(Vector2.ZERO, Vector2(s.x, s.z), Vector2(e.x, e.z)) < BASE_LIVRE:
			continue
		de = Vector3(s.x, TerrenoTeste.altura(s.x, s.z), s.z)
		para = Vector3(e.x, TerrenoTeste.altura(e.x, e.z), e.z)
		nivel = modo.bando.nivel_aqui()
		var base_n: int = TAMANHO[nivel - 1]
		if modo.compradas.has("cheiro"):
			base_n = maxi(4, roundi(base_n * ModoSonda.CHEIRO))
		var mist: Array = ModoSonda.mistura(BandoNoite.MISTURA[nivel - 1])
		_contas.clear()
		n = 0
		for esp in mist.size():
			_contas.append(roundi(base_n * float(mist[esp])))
			n += _contas[esp]
		return true
	return false


static func _cabe(m: Mundo, p: Vector3) -> bool:
	var r := Vector2(p.x, p.z).length()
	return r < minf(m.raio_serra(p.x, p.z) - 15.0, Num.TERRITORIO - 20.0) and not m.dentro_da_gruta(p.x, p.z)


static func _dist_reta(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * k)


## "pela esquerda", "de trás"... visto da câmera agora: de que lado ela vem.
func lado() -> String:
	var cam := modo.jogo.camera.cam if modo.jogo.camera else null
	var frente := -cam.global_basis.z if cam else Vector3.FORWARD
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var c := modo.onde()
	var dir := Vector3(de.x - c.x, 0.0, de.z - c.z).normalized()
	return BandoNoite._lado(dir, frente)


## Ela nasce em `de` e anda para `para`. Devolve se nasceu (no meio de uma luta, não).
func soltar() -> bool:
	var sim := _sim()
	if sim == null or not de.is_finite() or modo.luta or modo.corpo == null or modo.corpo.destruido:
		return false
	var dir := Vector3(para.x - de.x, 0.0, para.z - de.z).normalized()
	_campo = sim.novo_campo(PackedVector3Array([_guia(de)]), para, 6.0)
	_onda = sim.nova_onda(de, _campo)
	_vindas.clear()
	soltas = 0
	for esp in _contas.size():
		var k := _contas[esp]
		if k > 0:
			sim.soltar_frente(k, de, Vector3(-dir.z, 0.0, dir.x), 18.0, 22.0, esp)
			soltas += k
			_vindas.append(esp)
	sim.investir(_onda)
	estado = Estado.PASSANDO
	como_acabou = ""
	_t = 0.0
	_perto_ja = false
	_mortos = int(sim.mortos())
	_vida = modo.corpo.vida
	_vazio_t = 0.0
	_guia_t = GUIA
	_meio_t = 0.0
	_grito_t = randf_range(1.0, 3.0)
	meio = de
	_som.global_position = de
	if _chiado == null:
		_chiado = Som.laco3d(_som, "enxame_loop", -2.0, 30.0, 240.0)
	_chiado.volume_db = -2.0
	_chiado.play(randf() * _chiado.stream.get_length())
	print("SONDA: migração: %d insetos (nível %d), de %s para %s, a %d m da sonda" % [soltas, nivel, _xz(de), _xz(para),
		roundi(_dist_reta(Vector2(modo.onde().x, modo.onde().z), Vector2(de.x, de.z), Vector2(para.x, para.z)))])
	return true


static func _xz(p: Vector3) -> String:
	return "(%d, %d)" % [roundi(p.x), roundi(p.z)]


func _physics_process(delta: float) -> void:
	if estado == Estado.PARADA or modo == null:
		return
	var sim := _sim()
	if sim == null:
		terminar("sem enxame")
		return
	_t += delta
	_meio_t -= delta
	if _meio_t <= 0.0:
		_meio_t = 0.5
		var p: Vector3 = sim.mais_denso(meio, 60.0, 3, 14.0)
		if p.is_finite():
			meio = p
		_som.global_position = meio
	_gritos(delta)
	if modo.luta:
		# um estudo começou com ela em volta: ela fica com a luta (o recuo do fim da luta cuida dela)
		terminar("luta", false)
		return
	if modo.corpo == null or modo.corpo.destruido:
		terminar("o corpo caiu")
		return
	var c := modo.onde()
	if estado == Estado.PASSANDO:
		var longe := Vector2(meio.x - c.x, meio.z - c.z).length()
		var mortos := int(sim.mortos())
		var mordida := modo.corpo.vida < _vida - 0.5 and int(sim.contar(c, 6.0)) > 0
		if (mortos > _mortos and longe < OUVE) or mordida:
			_virar()
			return
		_mortos = mortos
		_vida = modo.corpo.vida
		_guia_t -= delta
		if _guia_t <= 0.0:
			_guia_t = GUIA
			sim.definir_campo(_campo, PackedVector3Array([_guia(meio)]))
		if longe < FOI:
			_perto_ja = true
		if (_perto_ja and longe > FOI) or Vector2(meio.x - para.x, meio.z - para.z).length() < CHEGOU or _t >= DURA:
			terminar("passou")
		return
	# virada: o campo segue a sonda
	_segue_t -= delta
	if _segue_t <= 0.0:
		_segue_t = SEGUE
		sim.definir_campo(_campo, PackedVector3Array([c]))
	if int(sim.contar(c, PERTO)) == 0:
		_vazio_t += delta
	else:
		_vazio_t = 0.0
	if _vazio_t >= SOME or _t >= VIRADA_DURA:
		terminar("dispersou")


## O alvo do campo: o ponto da reta `FRENTE` m à frente de onde `p` está nela (no fim, `para`).
func _guia(p: Vector3) -> Vector3:
	var ab := Vector2(para.x - de.x, para.z - de.z)
	var l := ab.length()
	var k := clampf(Vector2(p.x - de.x, p.z - de.z).dot(ab) / maxf(l * l, 1e-6) + FRENTE / maxf(l, 1.0), 0.0, 1.0)
	var g := de.lerp(para, k)
	g.y = TerrenoTeste.altura(g.x, g.z)
	return g


## Mexeram com ela: a horda inteira vem atrás da sonda.
func _virar() -> void:
	var sim := _sim()
	estado = Estado.VIROU
	viradas += 1
	_t = 0.0
	_vazio_t = 0.0
	_segue_t = 0.0
	sim.definir_campo(_campo, PackedVector3Array([modo.onde()]))
	modo.apresentar(_vindas)
	Som.toque3d(modo, Som.variacao("inseto_grito", 2), meio, 6.0, 40.0, 300.0)
	modo.jogo.hud_jogo.noticia("a migração virou", "vem atrás de você", "inseto", Eventos.COR_MIGRACAO)
	print("SONDA: a migração virou para a sonda")


## Um grito de longe de vez em quando, no meio dela.
func _gritos(delta: float) -> void:
	_grito_t -= delta
	if _grito_t > 0.0:
		return
	_grito_t = randf_range(GRITO.x, GRITO.y) * (0.5 if estado == Estado.VIROU else 1.0)
	var quem: String = VOZES.keys().pick_random()
	Som.toque3d(modo, "voz_%s_longe_%d" % [quem, randi_range(1, int(VOZES[quem]))], meio + Vector3(0, 1.0, 0), 0.0, 30.0, 260.0)


## Ela acaba: os que sobraram recuam para o lado aonde iam e somem. Com `recuar` falso (uma luta começou), ficam.
func terminar(por: String, recuar := true) -> void:
	if estado == Estado.PARADA:
		return
	var virada := estado == Estado.VIROU
	estado = Estado.PARADA
	como_acabou = "luta" if por == "luta" else ("dispersou" if virada else "passou")
	if _chiado:
		_chiado.stop()
	var sim := _sim()
	if sim and recuar and not modo.luta:
		var dir := Vector3(para.x - de.x, 0.0, para.z - de.z).normalized()
		var fora := para + dir * 40.0  # (somem lá, a uns 180 m da sonda, ou em 40 s)
		if modo.bando and modo.bando.ativo:
			sim.definir_campo(_campo, PackedVector3Array([fora]))  # (o recuo do bando leva ela junto)
		else:
			sim.recuar(fora)
	_campo = -1
	_onda = -1
	print("SONDA: a migração acabou (%s)" % por)


## O que o medidor mostra.
func texto() -> String:
	if estado == Estado.PARADA:
		return ""
	var c := modo.onde()
	return " · %d insetos, %s, o meio a %d m" % [soltas, "passando" if estado == Estado.PASSANDO else "virada",
		roundi(Vector2(meio.x - c.x, meio.z - c.z).length())]
