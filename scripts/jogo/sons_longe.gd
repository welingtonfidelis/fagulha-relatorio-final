class_name SonsLonge
extends Node
## Os sons de longe (docs/PLANO-SONDA.md, P5, passo 3; relatório §165). Na calma (`ModoSonda.calma`: sem luta, sem
## bando, o drone guardado), de `A_CADA` em `A_CADA` s um som de inseto vem do rumo do lugar não lido ou do ninho vivo
## mais perto (até `ALCANCE` m): de dia, um estalo ou um zumbido fraco; de noite, um grito baixo. O som nasce a
## `LONGE` m da sonda nesse rumo (ou no próprio alvo, se ele está mais perto), e é só o ouvido que aponta: a tela não
## diz nada. Na luta, nada.

const A_CADA := Vector2(25.0, 50.0)  # s de calma entre um som e o próximo
const ALCANCE := 350.0  # m: o alvo mais longe que conta
const PERTO := 30.0  # m: um alvo mais perto que isto não conta (a sonda já está nele)
const LONGE := 70.0  # m da sonda: onde o som nasce

var modo: ModoSonda
var tocados := 0  # as contas do bot
var ultimo := {}  # o último som: {som, pos, alvo, nome, rumo_som, rumo_alvo, dist}
var _espera := -1.0


func comecar(m: ModoSonda) -> void:
	modo = m


func _physics_process(delta: float) -> void:
	if modo == null or modo.jogo.partida.fase == Partida.Fase.FIM:
		return
	if _espera < 0.0:
		_espera = randf_range(A_CADA.x, A_CADA.y)
	if not modo.calma():
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = randf_range(A_CADA.x, A_CADA.y)
		tocar()


## O alvo do som: o lugar não lido ou o ninho vivo mais perto da sonda, entre `PERTO` e `ALCANCE` m. Vazio se não há.
func alvo() -> Dictionary:
	var c := modo.onde()
	var melhor := {}
	var dm := ALCANCE
	for l: Dictionary in modo.jogo.planeta.lugares:
		if modo.jogo.partida.pesquisa.lugares.has(int(l["id"])):
			continue
		var p: Vector3 = l["pos"]
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		if d >= PERTO and d < dm:
			dm = d
			melhor = {"pos": p, "nome": "o lugar %s" % String(l.get("nome", "?"))}
	var ninhos := modo.jogo.ninhos
	if ninhos:
		for k in ninhos.vivos():
			var p := ninhos.pos(k)
			var d := Vector2(p.x - c.x, p.z - c.z).length()
			if d >= PERTO and d < dm:
				dm = d
				melhor = {"pos": p, "nome": "o ninho %d" % k}
	return melhor


## Um som de longe agora (se há alvo). Devolve o `ultimo` (vazio se não tocou).
func tocar() -> Dictionary:
	var a := alvo()
	if a.is_empty():
		return {}
	var c := modo.onde()
	var p: Vector3 = a["pos"]
	var dir := Vector3(p.x - c.x, 0, p.z - c.z)
	var dist := dir.length()
	dir /= dist
	var onde := c + dir * minf(LONGE, dist)
	onde.y = TerrenoTeste.altura(onde.x, onde.z) + 1.0
	var noite := modo.dia_noite != null and modo.dia_noite.noite()
	var som := ""
	var s: AudioStreamPlayer3D = null
	if noite:
		som = "grito"  # baixo e grave, longe
		s = Som.toque3d(modo, Som.variacao("inseto_grito", 2), onde, -4.0, 22.0, 220.0)
		if s:
			s.pitch_scale = randf_range(0.7, 0.8)
	elif randf() < 0.6:
		som = "estalo"  # a mordida bem grave vira o estalo das garras
		s = Som.toque3d(modo, Som.variacao("mordida", 3), onde, 2.0, 22.0, 200.0)
		if s:
			s.pitch_scale = randf_range(0.5, 0.65)
	else:
		som = "zumbido"
		s = Som.toque3d(modo, "zumbido_loop", onde, -8.0, 18.0, 180.0)
		if s:
			s.pitch_scale = randf_range(0.8, 0.95)
	tocados += 1
	var rumo_som := _rumo(onde - c)
	var rumo_alvo := _rumo(p - c)
	ultimo = {"som": som, "pos": onde, "alvo": p, "nome": a["nome"], "rumo_som": rumo_som, "rumo_alvo": rumo_alvo, "dist": dist}
	print("SONDA: som de longe (%s, %s) a %d m, rumo %d°; o alvo: %s a %d m, rumo %d°" % [som, "noite" if noite else "dia",
		roundi(minf(LONGE, dist)), roundi(rumo_som), a["nome"], roundi(dist), roundi(rumo_alvo)])
	return ultimo


## O rumo de uma direção no chão, em graus de 0 a 360 (0 é o norte, -z; 90 é o leste, +x).
static func _rumo(d: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(d.x, -d.z)), 360.0)
