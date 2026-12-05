class_name SondaHorda
extends Node
## Uma sonda (não é bateria: não dá OK nem falha) para os insetos que param atrás da horda (lista da §53.4).
##
## `--sonda-horda` (sem janela), de preferência com o planeta do jogo em questão:
##   godot --headless --path . -- --sonda-horda --bioma=alagado --semente=1290896978
## Pula a calma, deixa o robô no módulo e roda a primeira horda acelerada, sem torres. A cada 15 s de horda
## escreve quantos ainda vivem, quantos esperam no arco e, de cada um, a distância ao módulo, o quanto andou nos
## últimos 15 s e a água embaixo (o nível do lago). No fim (a horda acabou, ou 330 s), a lista dos que ficaram
## parados longe do módulo.
## Com `--ninhos`: em vez da horda, solta 10 insetos na boca de cada ninho, de uma vez, com o módulo sem cair, e
## depois de 120 s conta quantos de cada ninho chegaram a 40 m do módulo. Escreve "SONDA NINHOS OK" se todos
## chegaram, ou "SONDA NINHOS PRESOS" com os ninhos de onde alguém não saiu.

const ACELERA := 4.0
const JANELA := 15.0  # s de horda entre uma linha e outra
const FIM := 330.0  # s de horda: passou disso, para

var j: Jogo
var _antes := {}  # índice -> posição na linha anterior


func rodar(jogo: Jogo) -> void:
	j = jogo
	await get_tree().process_frame
	var m := TerrenoTeste.mundo()
	print("SONDA HORDA: %s (%s), água no nível %.2f, lagos de gelo %s" % [m.nome, m.bioma, m.agua_nivel, m.lagos_de_gelo])
	if "--ninhos" in OS.get_cmdline_user_args():
		await _ninhos()
		return
	Engine.time_scale = ACELERA
	j.partida.tempo = 1.0  # a calma acaba já
	while j.partida.fase != Partida.Fase.HORDA:
		await get_tree().physics_frame
	var sim: Object = j.enxame.sim
	var centro := j.base.modulo.centro()
	var t := 0.0
	var proxima := 0.0
	while j.partida.fase == Partida.Fase.HORDA and t < FIM:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t >= proxima:
			proxima += JANELA
			_linha(sim, centro, t)
	print("SONDA FIM: fase %d aos %.0f s de horda; vivos %d, na fila %d, mortos %d; módulo %d" % [j.partida.fase, t, int(sim.vivos()), int(sim.na_fila()), int(sim.mortos()), roundi(j.base.modulo.vida)])
	Engine.time_scale = 1.0
	j.fechar(0)


func _linha(sim: Object, centro: Vector3, t: float) -> void:
	var m := TerrenoTeste.mundo()
	var lista: PackedInt32Array = sim.perto(centro, 2000.0, 600)
	var partes: Array[String] = []
	var parados := 0
	for i in lista:
		var p: Vector3 = sim.posicao(i)
		var d := Vector2(p.x - centro.x, p.z - centro.z).length()
		var andou := -1.0
		if _antes.has(i):
			andou = Vector2(p.x - _antes[i].x, p.z - _antes[i].z).length()
		_antes[i] = p
		var chao := TerrenoTeste.altura_rapida(p.x, p.z)
		var agua := chao - m.agua_nivel  # negativo: debaixo d'água
		var rumo := rad_to_deg(atan2(p.x - centro.x, -(p.z - centro.z)))  # 0 norte, 90 leste
		if andou >= 0.0 and andou < 1.0 and d > 20.0:
			parados += 1
		partes.append("#%d %.0fm@%.0f° andou %s água %+.1f" % [i, d, wrapf(rumo, 0.0, 360.0), "%.1f" % andou if andou >= 0.0 else "-", agua])
	print("  %3.0f s: vivos %d, esperando %d, na fila %d, parados longe %d" % [t, int(sim.vivos()), int(sim.esperando()), int(sim.na_fila()), parados])
	for k in range(0, partes.size(), 4):
		print("      " + "   ".join(partes.slice(k, k + 4)))


## Dez insetos na boca de cada ninho, todos de uma vez; 120 s depois, quantos de cada um chegaram perto do módulo.
func _ninhos() -> void:
	var sim: Object = j.enxame.sim
	var centro := j.base.modulo.centro()
	j.partida.tempo = 99999.0
	j.base.modulo.vida_max = 1.0e9
	j.base.modulo.vida = 1.0e9
	Engine.time_scale = ACELERA
	await get_tree().physics_frame
	var n := j.ninhos.lista.size()
	for k in n:
		var boca: Vector3 = j.ninhos.bocas(k)[0]
		sim.soltar(10, boca, 2.5, 0)
		await get_tree().physics_frame
	var t := 0.0
	while t < 120.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	var presos: Array[String] = []
	for k in n:
		var chegou := 0
		var longe := 0.0
		for i in range(k * 10, k * 10 + 10):
			var p: Vector3 = sim.posicao(i)
			var d := Vector2(p.x - centro.x, p.z - centro.z).length()
			longe = maxf(longe, d)
			if d < 40.0:
				chegou += 1
		var pn := j.ninhos.pos(k)
		print("  ninho %d (%s) a %.0f m: %d de 10 chegaram; o mais longe a %.0f m" % [k, String(j.ninhos.lista[k].get("tipo", "?")), Vector2(pn.x - centro.x, pn.z - centro.z).length(), chegou, longe])
		if chegou < 10:
			presos.append(str(k))
	if presos.is_empty():
		print("SONDA NINHOS OK")
	else:
		print("SONDA NINHOS PRESOS: " + ", ".join(presos))
	Engine.time_scale = 1.0
	j.fechar(0)
