class_name Vigia
extends Node
## O vigia na crista (docs/PLANO-SONDA.md, P5, passo 4; relatório §165). De vez em quando, na calma, um inseto sozinho
## aparece num ponto alto a `LONGE` m da sonda e fica olhando: um estalo do lado dele avisa, e a tela não diz nada.
## Um a cada `A_CADA` s de calma andando pelo mapa (à noite, o relógio anda `NOITE` vezes mais rápido), da espécie do
## nível da área.
##
## - A sonda chegando a `FOGE` m, ou um tiro passando a `TIRO_PERTO` m dele sem matá-lo (em `SUSTO` s), ele grita e
##   some. De noite, o grito chama um bando do lado dele `BANDO_DEPOIS` s depois (`BandoNoite.chamar`).
## - Morto antes de gritar, não chama ninguém, e a carcaça fica para ler como as outras.
## - Depois de `DURA` s, ou com a sonda a mais de `LARGA` m, vai embora calado.
##
## No enxame ele é um guarda sozinho (`soltar_guarda`, numa casa só dele a partir de `CASA0`): fica rondando o ponto
## alto e só caça quem chega a 55 m (o `GUARDA_CACA` do C++); por isso o `FOGE` é 58 m, e não menos. Para sumir, o
## enxame inteiro recua (`recuar`), e por isso ele só grita e some na calma: na luta, ele é mais um guarda.

const A_CADA := Vector2(180.0, 300.0)  # s de calma andando entre um vigia e o próximo
const NOITE := 2.0  # à noite, eles vêm este tanto mais
const LONGE := Vector2(65.0, 110.0)  # m da sonda: onde ele aparece
const FOGE := 58.0  # m: a sonda mais perto que isto, ele grita e some
const TIRO_PERTO := 15.0  # m: um tiro que passa a isto dele o assusta
const SUSTO := 2.0  # s entre o susto e o grito: morto antes disso, não grita (um foguete a 80 m chega antes)
const ESTALO := Vector2(9.0, 15.0)  # s entre um estalo e o próximo, enquanto ele olha
const DURA := 120.0  # s olhando; depois vai embora calado
const LARGA := 170.0  # m: a sonda mais longe que isto, ele vai embora calado
const BANDO_DEPOIS := 10.0  # s depois do grito, de noite, o bando vem do lado dele
const SOME := 150.0  # m além dele, para longe da sonda: para onde ele corre
const BASE_LIVRE := 120.0  # m da base: mais perto, não vem vigia (como o bando)
const LIVRE := 120.0  # m: com um inseto vivo mais perto que isto da sonda, não vem vigia
const CASA0 := 100  # as casas do enxame dos vigias (as dos ninhos são o número deles)
const VOA := 2  # o zumbidor voa: não fica na crista
const DE_NOVO := 20.0  # s: sem crista à vista aqui, tenta de novo depois disto

enum Fase { NADA, OLHANDO, SUSTO }

var modo: ModoSonda
var fase := Fase.NADA
var pos := Vector3.INF  # onde ele está (seguido pelo enxame)
var esp := 0
var casa := -1
var ultimo := {}  # o que aconteceu com o último: {como, por, dist, noite, esp, pos}
## As contas do bot.
var vistos := 0
var fugidos := 0
var chamados := 0  # os gritos de noite que chamaram um bando
var calados := 0  # os mortos antes de gritar
var _t := 0.0
var _espera := -1.0
var _estalo := 0.0
var _susto := 0.0
var _tiros := 0
var _bando_t := INF
var _bando_de := Vector3.ZERO
var _sem_t := 0.0  # s sem ele no enxame (a carcaça só conta depois de cair no chão)


func comecar(m: ModoSonda) -> void:
	modo = m


func _sim() -> Object:
	var j := modo.jogo
	return j.enxame.sim if j.enxame and j.enxame.sim else null


func _physics_process(delta: float) -> void:
	if modo == null or modo.jogo.partida.fase == Partida.Fase.FIM:
		return
	var sim := _sim()
	if sim == null:
		return
	if _bando_t < INF:
		_bando_t -= delta
		if _bando_t <= 0.0:
			_bando_t = INF
			var veio := modo.bando.chamar(_bando_de)
			print("SONDA: o grito do vigia chamou um bando? %s" % veio)
	if fase != Fase.NADA:
		_vigiar(delta, sim)
		return
	if _espera < 0.0:
		_espera = randf_range(A_CADA.x, A_CADA.y)
	if not pode():
		return
	var noite := modo.dia_noite != null and modo.dia_noite.noite()
	_espera -= delta * (NOITE if noite else 1.0)
	if _espera <= 0.0:
		_espera = randf_range(A_CADA.x, A_CADA.y) if aparecer() else DE_NOVO


## Pode vir um vigia agora? A calma, longe da base e sem inseto vivo em volta.
func pode() -> bool:
	if not modo.calma():
		return false
	var c := modo.onde()
	if Vector2(c.x, c.z).length() <= BASE_LIVRE:
		return false
	var sim := _sim()
	return sim != null and int(sim.contar(c, LIVRE)) == 0


## Um vigia aparece no ponto alto que `_crista` achar (ou em `onde`), da espécie `e` (ou da área). Devolve se veio.
func aparecer(onde := Vector3.INF, e := -1) -> bool:
	var sim := _sim()
	if sim == null or fase != Fase.NADA:
		return false
	var p := onde if onde.is_finite() else _crista()
	if not p.is_finite():
		return false
	p.y = TerrenoTeste.altura(p.x, p.z)
	esp = e if e >= 0 else _especie()
	casa = CASA0 + vistos % 1000
	sim.soltar_guarda(1, p, 0.5, esp, casa, 10.0)
	pos = p
	fase = Fase.OLHANDO
	_t = 0.0
	_sem_t = 0.0
	_estalo = 0.8  # o primeiro estalo, logo depois de aparecer
	_tiros = _tiros_agora()
	vistos += 1
	var c := modo.onde()
	print("SONDA: um vigia (%s) na crista a %d m da sonda, rumo %d°, %.1f m acima da sonda e %.1f m acima da volta" % [
		EnxameNo.NOMES[esp], roundi(Vector2(p.x - c.x, p.z - c.z).length()), roundi(SonsLonge._rumo(p - c)), p.y - c.y, _acima(p)])
	return true


## O ponto alto: entre os pontos a `LONGE` m da sonda que servem e que ela vê (de preferência na frente da câmera), o
## que mais sobe acima da volta dele. INF se nenhum serve.
func _crista() -> Vector3:
	var c := modo.onde()
	var cam := modo.jogo.camera.cam if modo.jogo.camera else null
	var frente := -cam.global_basis.z if cam else Vector3.FORWARD
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var melhor := Vector3.INF
	var nota := -INF
	for k in 60:
		var giro := randf_range(-1.3, 1.3) if k < 36 else randf_range(-PI, PI)  # na frente, e depois em qualquer lado
		var p := c + frente.rotated(Vector3.UP, giro) * randf_range(LONGE.x, LONGE.y)
		if not _serve(p):
			continue
		p.y = TerrenoTeste.altura(p.x, p.z)
		var longe := Vector3(p.x - c.x, 0, p.z - c.z).normalized() * 4.0  # (e o lado de trás, por onde ele ronda)
		if not _a_vista(c, p) or not _a_vista(c, p + longe + Vector3(0, TerrenoTeste.altura(p.x + longe.x, p.z + longe.z) - p.y, 0)):
			continue
		var n := _acima(p) + 0.25 * (p.y - c.y) - (0.0 if k < 36 else 3.0)
		if n > nota:
			nota = n
			melhor = p
	return melhor


## Dá para ver um inseto em pé em `p` do alto da sonda em `c`? O chão no meio não passa da linha.
static func _a_vista(c: Vector3, p: Vector3) -> bool:
	var a := c + Vector3(0, 2.5, 0)
	var b := p + Vector3(0, 0.8, 0)
	for k in range(1, 24):
		var q := a.lerp(b, k / 24.0)
		if TerrenoTeste.altura_rapida(q.x, q.z) > q.y - 0.2:
			return false
	return true


## Quanto `p` está acima da volta dele (a média de oito pontos a 14 m).
static func _acima(p: Vector3) -> float:
	var h := 0.0
	for k in 8:
		var a := TAU * k / 8.0
		h += TerrenoTeste.altura(p.x + cos(a) * 14.0, p.z + sin(a) * 14.0)
	return TerrenoTeste.altura(p.x, p.z) - h / 8.0


func _serve(p: Vector3) -> bool:
	var m := TerrenoTeste.mundo()
	var r := Vector2(p.x, p.z).length()
	if r < BASE_LIVRE - 30.0 or r > minf(m.raio_serra(p.x, p.z) - 15.0, Num.TERRITORIO - 20.0):
		return false
	if m.agua(p.x, p.z) > -INF:
		return false
	for l: Dictionary in modo.jogo.planeta.lugares:
		if Vector2(l["pos"].x - p.x, l["pos"].z - p.z).length() < 25.0:
			return false
	if modo.jogo.ninhos:
		for n: Dictionary in modo.jogo.ninhos.lista:
			if Vector2(n["pos"].x - p.x, n["pos"].z - p.z).length() < 40.0:
				return false
	if modo.destrocos:
		for d: Dictionary in modo.destrocos.lista:
			if Vector2(d["pos"].x - p.x, d["pos"].z - p.z).length() < 15.0:
				return false
	return true


## A espécie do nível da área: a mistura do bando da noite, sem os que voam.
func _especie() -> int:
	var mist: Array = BandoNoite.MISTURA[modo.bando.nivel_aqui() - 1]
	var soma := 0.0
	for e in mist.size():
		soma += 0.0 if e == VOA else float(mist[e])
	var x := randf() * soma
	for e in mist.size():
		if e == VOA:
			continue
		x -= float(mist[e])
		if x <= 0.0:
			return e
	return 0


## Os tiros que a sonda deu até agora (a metralhadora, os foguetes, o canhão e o morteiro).
func _tiros_agora() -> int:
	var c := modo.corpo
	if c == null:
		return 0
	return c.balas + c.foguetes_soltos + c.tiros_canhao + c.morteiros_soltos


func _vigiar(delta: float, sim: Object) -> void:
	_t += delta
	if int(sim.guardas(casa)) == 0:
		# não está mais lá: morto (a carcaça) ou levado pelo recuo de outra coisa
		_sem_t += delta
		var morto := (sim.carcacas_perto(pos, 10.0) as PackedFloat32Array).size() >= 4
		if not morto and _sem_t < 2.5:
			return  # (a carcaça ainda voando do tiro)
		var antes := fase == Fase.OLHANDO or fase == Fase.SUSTO
		if morto and antes:
			calados += 1
		_acabar("morto antes de gritar" if morto and antes else "sumiu", "")
		return
	var q: Vector3 = sim.mais_perto(pos, 8.0)
	if q.is_finite():
		pos = q
	var c := modo.onde()
	var d := Vector2(pos.x - c.x, pos.z - c.z).length()
	# a calma, sem contar ele mesmo; fora dela, é mais um guarda (caça quem chegar a 55 m)
	var outros := int(sim.contar(c, ModoSonda.CALMA_LIVRE)) - (1 if d <= ModoSonda.CALMA_LIVRE else 0)
	var calmo := modo.calma(0.0) and outros <= 0
	var tiros := _tiros_agora()
	var atirou := tiros != _tiros
	_tiros = tiros
	if fase == Fase.SUSTO:
		_susto -= delta
		if _susto <= 0.0:
			if calmo:
				gritar("um tiro passou perto")
			else:
				fase = Fase.OLHANDO
		return
	if not calmo:
		return
	if atirou and _tiro_perto():
		fase = Fase.SUSTO
		_susto = SUSTO
		return
	if d < FOGE:
		gritar("a sonda chegou a %d m" % roundi(d))
		return
	if d > LARGA or _t > DURA:
		_sumir(c)
		_acabar("foi embora calado", "longe" if d > LARGA else "tempo")
		return
	_estalo -= delta
	if _estalo <= 0.0:
		_estalo = randf_range(ESTALO.x, ESTALO.y)
		var s := Som.toque3d(modo, Som.variacao("mordida", 3), pos + Vector3(0, 0.5, 0), 4.0, 25.0, 200.0)
		if s:
			s.pitch_scale = randf_range(0.5, 0.6)


## O último tiro passou a `TIRO_PERTO` m dele? (da sonda até o ponto mirado, onde as balas, os foguetes e os
## morteiros vão)
func _tiro_perto() -> bool:
	var mira := modo.corpo.mira
	if not mira.is_finite():
		return false
	var de := modo.corpo.andador.global_position + Vector3(0, 1.5, 0)
	return Geometry3D.get_closest_point_to_segment(pos, de, mira).distance_to(pos) < TIRO_PERTO


## O grito: ele some correndo para longe da sonda e, de noite, chama um bando do lado dele.
func gritar(por: String) -> void:
	var c := modo.onde()
	var noite := modo.dia_noite != null and modo.dia_noite.noite()
	Som.toque3d(modo, Som.variacao("inseto_grito", 2), pos + Vector3(0, 1.0, 0), 6.0, 30.0, 300.0)
	_sumir(c)
	fugidos += 1
	if noite:
		chamados += 1
		_bando_t = BANDO_DEPOIS
		_bando_de = pos
	_acabar("gritou e fugiu", por, noite)


## Ele corre para longe da sonda e some (o enxame inteiro recua: só na calma).
func _sumir(c: Vector3) -> void:
	var sim := _sim()
	if sim == null:
		return
	var fora := Vector3(pos.x - c.x, 0, pos.z - c.z)
	fora = fora.normalized() if fora.length() > 0.1 else Vector3.FORWARD
	var m := TerrenoTeste.mundo()
	var para := pos
	for giro in [0.0, 1.0, -1.0, 2.0, -2.0]:
		var p := pos + fora.rotated(Vector3.UP, giro) * SOME
		if Vector2(p.x, p.z).length() < minf(m.raio_serra(p.x, p.z) - 15.0, Num.TERRITORIO - 20.0):
			para = p
			break
	sim.recuar(para)


func _acabar(como: String, por: String, noite := false) -> void:
	var c := modo.onde()
	var d := Vector2(pos.x - c.x, pos.z - c.z).length()
	ultimo = {"como": como, "por": por, "dist": d, "noite": noite, "esp": esp, "pos": pos}
	fase = Fase.NADA
	casa = -1
	print("SONDA: o vigia %s%s, a %d m da sonda%s" % [como, " (%s)" % por if por != "" else "", roundi(d),
		"; de noite: um bando vem do lado dele em %d s" % roundi(BANDO_DEPOIS) if noite else ""])
