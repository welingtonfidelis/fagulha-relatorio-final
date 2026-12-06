extends SceneTree
## Os insetos presos (doc §90, a C1): `godot --headless --path . -s tools/teste_presos.gd`. Num chão plano de 256 m
## com o módulo no meio, confere que todos chegam ao módulo:
##   - a baía: um lago em U aberto para longe do módulo, com a horda dentro (antes ela oscilava a uns 6 m da beira:
##     a reta mandava ir, o campo mandava voltar);
##   - a ilha: um anel de água sem caminho, com insetos dentro (antes ficavam parados, o campo sem direção);
##   - o caçador com o alvo numa ilha: sem caminho no campo da caça, vai para a base;
## e que a fila atrás de um muro em volta da base (mordendo, esperando a vez) não cava por baixo dele.
## Imprime "PRESOS OK" ou o que falhou.

const CORREDOR := 0
var _falhas: Array[String] = []


func _initialize() -> void:
	if not ClassDB.class_exists("Enxame"):
		print("PRESOS FALHOU: a extensão Enxame não carregou")
		quit(1)
		return
	_baia()
	_ilha()
	_caca_na_ilha()
	_muro_em_volta()
	if _falhas.is_empty():
		print("PRESOS OK")
		quit(0)
	else:
		for f in _falhas:
			print("PRESOS FALHOU: " + f)
		quit(1)


func _novo() -> Object:
	var e: Object = ClassDB.instantiate("Enxame")
	e.configurar(600, 2000)
	var alt := PackedFloat32Array()
	alt.resize(128 * 128)
	e.definir_chao(-128.0, -128.0, 2.0, 128, 128, alt)
	e.definir_alvos(PackedVector3Array([Vector3.ZERO]))
	return e


## Água em volta de um quadrado (o anel), deixando o meio livre.
func _anel(e: Object, c: Vector2, dentro: float, fora: float) -> void:
	e.bloquear(c.x - fora, c.y - fora, c.x + fora, c.y - dentro, true)
	e.bloquear(c.x - fora, c.y + dentro, c.x + fora, c.y + fora, true)
	e.bloquear(c.x - fora, c.y - fora, c.x - dentro, c.y + fora, true)
	e.bloquear(c.x + dentro, c.y - fora, c.x + fora, c.y + fora, true)


## Roda até todos os `n` estarem mordendo o módulo ou até `limite` segundos. Devolve quanto levou (INF se não deu).
func _ate_chegar(e: Object, n: int, limite: float) -> float:
	var t := 0.0
	while t < limite:
		for k in 10:
			e.passo(0.05)
		t += 0.5
		if e.contar(Vector3.ZERO, 8.0) >= n:
			return t
	return INF


func _baia() -> void:
	var e := _novo()
	# o fundo do U entre a horda e o módulo, e os braços indo para longe dele
	e.bloquear(-34.0, -24.0, 34.0, -20.0, true)
	e.bloquear(-34.0, -80.0, -30.0, -20.0, true)
	e.bloquear(30.0, -80.0, 34.0, -20.0, true)
	e.soltar(12, Vector3(0, 0, -50), 6.0, CORREDOR)
	var t := _ate_chegar(e, 12, 90.0)
	print("  baía: %s (%d de 12 no módulo; %d cavaram)" % ["%.0f s" % t if t < INF else "não chegaram", e.contar(Vector3.ZERO, 8.0), _cavadas(e)])
	_ok(t < INF, "a horda dentro da baía não chegou ao módulo em 90 s")


func _ilha() -> void:
	var e := _novo()
	_anel(e, Vector2(70, 70), 6.0, 16.0)
	e.soltar(5, Vector3(70, 0, 70), 3.0, CORREDOR)
	var t := _ate_chegar(e, 5, 90.0)
	print("  ilha: %s (%d de 5 no módulo; %d cavaram)" % ["%.0f s" % t if t < INF else "não chegaram", e.contar(Vector3.ZERO, 8.0), _cavadas(e)])
	_ok(t < INF, "os insetos da ilha não saíram dela em 90 s")


func _caca_na_ilha() -> void:
	var e := _novo()
	_anel(e, Vector2(70, -70), 6.0, 16.0)
	var campo: int = e.novo_campo(PackedVector3Array([Vector3(70, 0, -70)]), Vector3(70, 0, -70), 6.0)
	var onda: int = e.nova_onda(Vector3(-80, 0, 80), campo)
	e.soltar_ninho(8, Vector3(-80, 0, 80), 4.0, CORREDOR, 0.0)
	e.investir(onda)
	var t := _ate_chegar(e, 8, 90.0)
	print("  caça na ilha: %s (%d de 8 no módulo)" % ["%.0f s" % t if t < INF else "não chegaram", e.contar(Vector3.ZERO, 8.0)])
	_ok(t < INF, "os caçadores sem caminho até o alvo não foram para a base em 90 s")



func _muro_em_volta() -> void:
	var e := _novo()
	# um anel de muro duro a 16–18 m do módulo: ninguém passa em 45 s, e quem está atrás espera a vez de morder
	var muros: Array[int] = []
	for r in [[-18.0, -18.0, 18.0, -16.0], [-18.0, 16.0, 18.0, 18.0], [-18.0, -16.0, -16.0, 16.0], [16.0, -16.0, 18.0, 16.0]]:
		muros.append(e.estrutura(r[0], r[1], r[2], r[3], 1e6, 0))
	e.soltar(80, Vector3(0, 0, -70), 10.0, CORREDOR)
	for k in 900:
		e.passo(0.05)
	var dentro: int = e.contar(Vector3.ZERO, 12.0)
	var fugas: int = e.fugas()
	var caidos := muros.filter(func(m: int) -> bool: return e.vida_estrutura(m) <= 0.0).size()
	print("  muro em volta: %d cavaram, %d passaram, %d vivos, %d muros caídos, o do norte com %.0f de vida" % [
		fugas, dentro, e.vivos(), caidos, e.vida_estrutura(muros[0])])
	_ok(fugas == 0, "%d da fila do muro cavaram por baixo dele" % fugas)
	_ok(dentro == 0, "%d passaram o muro sem derrubar" % dentro)


func _cavadas(e: Object) -> int:
	var n := 0
	if e.has_method("tirar_eventos"):
		var ev: PackedFloat32Array = e.tirar_eventos()
		for k in range(0, ev.size(), 4):
			if int(ev[k + 3]) == 1:
				n += 1
	return n


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
