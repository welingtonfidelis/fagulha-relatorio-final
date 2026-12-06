class_name TesteEtapa2
extends Node
## A bateria da Etapa 2 (`--teste-etapa2`, sem janela). No jogo de verdade, com o tempo acelerado e a calma
## segurada, confere em ordem:
##   a rede de energia (o que rende e o que gasta, o poste que estende a rede, a torre fora dela parada);
##   os sensores e o estudo (um lugar do planeta e três espécies);
##   os relatórios na antena (pelo terminal), os créditos e os projetos (a pesquisa que tranca prédio);
##   o geotérmico na fissura;
##   o digestor (os coletores trazem carcaça e sai biomassa);
##   a regra de cada planeta, ligada uma a uma no relevo de sempre (doc §125);
##   o cilindro (o robô no berço; chassi e encaixes);
##   a Forja (fabricar, a roda cheia, a munição);
##   as três armas da massa nos insetos (lança-chamas, arco elétrico e morteiro);
##   o ácido contra a blindagem;
##   o marco 1 (o estágio 2, com o couraçado e o cuspidor na horda);
##   a volta da derrota, com a montagem e o arsenal do começo da calma.
## No fim: "ETAPA2 OK" (código 0) ou a lista do que falhou (código 1).
## `fotografar` (`--foto-etapa2`, com janela): a base nova na visão do drone, a antena, o cilindro
## por dentro, a Forja, o lança-chamas, o arco e o estágio 2 (tools/capturas/etapa2_*.png).

const ACELERA := 4.0

var j: Jogo
var m := Vector2i.ZERO  # a célula do meio do módulo
var antena: Predio
var cilindro: Predio
var digestor: Predio
var forja: Predio
var _falhas: Array[String] = []


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
		print("  FALHOU: " + falha)


## Segundos de jogo (andam com o `Engine.time_scale`).
func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


## Segundos de verdade (a instalação no cilindro conta assim).
func _real(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


## Espera até `cond` valer, por no máximo `limite` segundos de jogo. Devolve se valeu.
func _ate(cond: Callable, limite: float) -> bool:
	var t := 0.0
	while t < limite:
		if cond.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return bool(cond.call())


func _apertar(acao: String) -> void:
	Input.action_press(acao)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(acao)


## A célula mais perto de `perto` (em espiral) onde o `tipo` cabe; (-1, -1) se nenhuma.
func _lugar(tipo: String, tam: Vector2i, perto: Vector2i) -> Vector2i:
	for r in 10:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := perto + Vector2i(dx, dy)
				if j.base.cabe(tipo, c, tam) == "":
					return c
	return Vector2i(-1, -1)


## Põe um prédio perto de `perto`, pagando, e acaba a obra na hora (o drone fica para o jogo).
func _por(tipo: String, perto: Vector2i) -> Predio:
	var tam: Vector2i = Num.PREDIOS[tipo]["tam"]
	var c := _lugar(tipo, tam, perto)
	if c.x < 0:
		_ok(false, "não achei lugar para %s perto de %s: %s" % [tipo, perto, j.base.cabe(tipo, perto, tam)])
		return null
	var p := j.base.colocar(tipo, c, tam)
	if p == null:
		_ok(false, "não deu para pôr %s em %s (metal %d)" % [tipo, c, j.partida.metal])
		return null
	p.avancar(10000.0)
	return p


## Um ponto no chão a uns `perto` m do robô, `lado` m para o lado da mira.
func _chao(frente: float, lado := 0.0) -> Vector3:
	var a := j.armadura.global_position
	var f := j.camera.mira()
	f.y = 0.0
	f = f.normalized()
	var p := a + f * frente + Vector3(-f.z, 0.0, f.x) * lado
	p.y = TerrenoTeste.altura(p.x, p.z)
	return p


func rodar(jogo: Jogo) -> void:
	j = jogo
	m = j.base.cel(j.base.modulo.centro())
	j.partida.metal = 5000
	j.repor_municao = false  # esta bateria conta o metal e o arsenal; a munição pelo módulo só no `_municao`
	j.partida.tempo = 99999.0  # a calma fica até a bateria chamar a horda
	Engine.time_scale = ACELERA
	await _segundos(1.0)
	print("TESTE ETAPA 2")
	await _sucata()
	await _ordens()
	_renda()
	_alertas()
	_mapa()
	_feixes()
	await _energia()
	await _conserto_drone()
	await _drone_pousa()
	await _municao()
	await _reciclar()
	await _escaner()
	await _relatorios()
	await _geotermico()
	await _digestor()
	await _regras()
	await _cilindro()
	await _forja()
	await _armas()
	await _acido()
	await _marco()
	await _volta()
	Engine.time_scale = 1.0
	if _falhas.is_empty():
		print("ETAPA2 OK (%d dados, %d relatórios, estágio %d, chassi %d, %d armas na roda)" % [j.partida.dados, j.partida.pesquisa.enviados,
			j.partida.estagio, Montagem.nivel("chassi"), Arsenal.roda.size()])
		j.fechar(0)
	else:
		print("ETAPA2 FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			print("  - " + f)
		j.fechar(1)


# ---------------------------------------------------------------- a sucata (doc §37)

## Sem extrator e sem metal, o módulo raspa até dar um extrator e para.
func _sucata() -> void:
	var b := j.base
	var pt := j.partida
	var custo := int(Num.PREDIOS["extrator"]["custo"])
	_ok(b.falta_para_sair() == custo, "sem extrator, devia faltar %d: %d" % [custo, b.falta_para_sair()])
	pt.metal = custo - 4
	var ok := await _ate(func() -> bool: return pt.metal >= custo, 4.0 / Num.SUCATA_RITMO + 3.0)
	_ok(ok, "o módulo não raspou até %d: metal %d" % [custo, pt.metal])
	await _segundos(4.0)
	_ok(pt.metal == custo and b.raspa_ate == 0, "o módulo devia parar em %d: metal %d, raspando até %d" % [custo, pt.metal, b.raspa_ate])
	print("  sucata: o módulo raspou até %d e parou" % pt.metal)
	# o conserto com pouco metal: o módulo primeiro, em parte (doc §38.4)
	var mod := b.modulo
	j.enxame.sim.definir_vida_estrutura(mod.estr_id, mod.vida_max - 1000.0)
	await _segundos(0.2)
	pt.metal = 10
	var gasto := b.consertar_tudo()
	var esperada := mod.vida_max - 1000.0 + 10.0 / Num.CONSERTO
	_ok(gasto == 10 and pt.metal == 0 and absf(mod.vida - esperada) < 1.0,
		"o conserto em parte devia pôr o módulo em %.0f com 10 de metal: %.0f, gastou %d" % [esperada, mod.vida, gasto])
	await _segundos(0.2)
	_ok(absf(mod.vida - esperada) < 1.0, "o enxame não ficou com a vida do conserto em parte: %.0f" % mod.vida)
	pt.metal = 5000
	b.consertar_tudo()
	_ok(is_equal_approx(mod.vida, mod.vida_max), "o conserto inteiro não fechou o módulo: %.0f" % mod.vida)
	print("  conserto: 10 de metal deram +%.0f ao módulo; com metal, ele fechou" % (10.0 / Num.CONSERTO))
	pt.metal = 5000
	# o teto do conserto (doc §96): o muro do zero sai por metade do custo; a torre segue no preço por vida
	var muro := _por("muro", m + Vector2i(9, 9))
	var torre := _por("torre", m + Vector2i(-9, 9))
	if muro and torre:
		muro.vida = 0.5
		torre.vida = 0.5
		var cm := int(Num.PREDIOS["muro"]["custo"])
		_ok(muro.custo_conserto() == ceili(cm * Num.CONSERTO_TETO), "o muro do zero custa %d de conserto (o teto é %d)" % [muro.custo_conserto(), ceili(cm * Num.CONSERTO_TETO)])
		_ok(torre.custo_conserto() == ceili((torre.vida_max - 0.5) * Num.CONSERTO), "a torre mudou de preço de conserto: %d" % torre.custo_conserto())
		_ok(muro.consertar_com(1) == 1 and absf(muro.vida - (0.5 + muro.vida_max / (cm * Num.CONSERTO_TETO))) < 1.0,
			"1 de metal no muro deu %.0f de vida" % muro.vida)
		print("  teto do conserto: o muro do zero por %d, a torre por %d" % [ceili(cm * Num.CONSERTO_TETO), torre.custo_conserto()])
	for q in [muro, torre]:  # fora daqui: a torre gasta energia e o teste da rede começa do zero
		if q:
			b.demolir(q)


# ---------------------------------------------------------------- o drone consertando (doc §51)

## Depois da horda, com a base ferida e sem reparador, a tela pergunta; o sim manda o drone, que solda o módulo
## primeiro e depois o resto, pagando aos poucos. Obra nova passa na frente; acabada, ele volta aos consertos.
func _conserto_drone() -> void:
	var b := j.base
	var pt := j.partida
	var mod := b.modulo
	var outro: Predio = null
	for p in b.predios:
		if p != mod and p.pronto and not p.caido and p.estr_id >= 0:
			outro = p
			break
	_ok(outro != null, "não há prédio pronto para ferir")
	if outro == null:
		return
	var sim: Object = j.enxame.sim
	sim.definir_vida_estrutura(mod.estr_id, mod.vida_max - 1000.0)
	sim.definir_vida_estrutura(outro.estr_id, outro.vida_max * 0.5)
	await _segundos(0.3)
	# o drone paga a soma exata (o resto passa de um prédio ao outro), e a tela arredonda a soma uma vez só (doc §96)
	var falta := b.custo_conserto()
	var exato := 0.0
	var det := []
	for p in b.predios:
		if p.custo_conserto() > 0:
			exato += (p.vida_max - p.vida) * p.metal_por_vida()
			det.append("%s %d (%.0f/%.0f)" % [p.tipo, p.custo_conserto(), p.vida, p.vida_max])
	for mq in b.maquinas_feridas():
		exato += mq.custo_conserto()
		det.append("%s %d" % [mq.tipo, mq.custo_conserto()])
	# o fim da horda: a pergunta
	var ciclo0 := pt.ciclo
	pt.ciclo = 1
	j._ao_mudar(Partida.Fase.CALMA)
	pt.ciclo = ciclo0
	_ok(j.pergunta_conserto > 0.0, "a base ferida não perguntou do conserto")
	_ok(not b.consertando, "o drone saiu sem o sim")
	j.aceitar_conserto()
	_ok(b.consertando and j.pergunta_conserto <= 0.0, "o sim não mandou o drone")
	var ok := await _ate(func() -> bool: return mod.vida >= mod.vida_max - 0.01, 40.0)
	_ok(ok, "o drone não fechou o módulo: %.0f/%.0f" % [mod.vida, mod.vida_max])
	_ok(outro.vida < outro.vida_max, "o drone soldou %s antes do módulo" % outro.nome())
	ok = await _ate(func() -> bool: return not b.consertando, 30.0)
	_ok(ok and outro.vida >= outro.vida_max - 0.01, "o drone não terminou %s: %.0f/%.0f" % [outro.nome(), outro.vida, outro.vida_max])
	var gasto := b.conserto_gasto  # o que o drone pagou (o metal da partida também recebe dos coletores no meio)
	_ok(absi(gasto - floori(exato)) <= 1 and absi(falta - ceili(exato)) <= 1, "o conserto custou %d, devia custar %.1f (a tela disse %d): %s" % [gasto, exato, falta, det])
	var tempo_modulo := 1000.0 / Num.DRONE_CONSERTA
	# obra no meio do conserto: o drone vai construir e volta
	sim.definir_vida_estrutura(mod.estr_id, mod.vida_max - 3000.0)
	await _segundos(0.3)
	_ok(b.pedir_conserto() == "", "o drone não aceitou o segundo conserto")
	ok = await _ate(func() -> bool: return b.conserto_alvo == mod and mod.vida > mod.vida_max - 2900.0, 15.0)
	_ok(ok, "o drone não começou a soldar o módulo de novo")
	var tam_p: Vector2i = Num.PREDIOS["painel"]["tam"]
	var c_p := _lugar("painel", tam_p, m + Vector2i(8, 9))
	var painel: Predio = b.colocar("painel", c_p, tam_p) if c_p.x >= 0 else null
	_ok(painel != null, "não deu para pôr a obra do meio do conserto")
	await _segundos(0.5)
	_ok(b.consertando and b.conserto_alvo == null, "com a obra nova, o drone não largou o conserto")
	var vida_na_obra := mod.vida
	if painel:
		ok = await _ate(func() -> bool: return painel.pronto, 30.0)
		_ok(ok, "o drone não terminou a obra do meio do conserto")
		_ok(mod.vida - vida_na_obra < 1.0 or b.conserto_alvo == mod, "o módulo sarou sem o drone")
	ok = await _ate(func() -> bool: return mod.vida >= mod.vida_max - 0.01 and not b.consertando, 40.0)
	_ok(ok, "depois da obra, o drone não voltou a consertar o módulo: %.0f/%.0f" % [mod.vida, mod.vida_max])
	# o "não" (a pergunta some sozinha) avisa onde consertar depois
	sim.definir_vida_estrutura(mod.estr_id, mod.vida_max - 2000.0)
	await _segundos(0.3)
	j.pergunta_conserto = 0.05
	await _segundos(0.3)
	var avisou := false
	for n: Array in j.hud_jogo._noticias:
		avisou = avisou or String(n[0]).begins_with("a base ficou com estragos")
	_ok(avisou and not b.consertando, "o fim da pergunta não avisou da carta Consertar")
	# a carta Consertar da visão do drone: manda, para e manda de novo
	var d := j.drone
	d.abrir()
	d._escolher(VistaDrone.OPCOES.find("consertar"))
	_ok(d.tipo() == "consertar" and not d.fechada(d.escolha), "a carta Consertar não está no menu")
	await _segundos(0.2)
	_ok(d.motivo == "" and d.custo == b.custo_conserto(), "a carta Consertar mostra %d de metal e '%s'" % [d.custo, d.motivo])
	var metal_c := pt.metal
	d._apertar()
	_ok(b.consertando, "a carta Consertar não mandou o drone")
	d.fechar()
	ok = await _ate(func() -> bool: return mod.vida > mod.vida_max - 1500.0, 15.0)
	_ok(ok, "com a carta, o drone não soldou o módulo")
	d.abrir()
	d._escolher(VistaDrone.OPCOES.find("consertar"))
	d._apertar()
	_ok(not b.consertando and b.conserto_alvo == null, "o segundo clique na carta não parou o conserto")
	var vida_parou := mod.vida
	d.fechar()
	await _segundos(1.0)
	_ok(absf(mod.vida - vida_parou) < 1.0 and pt.metal < metal_c, "parado, o drone continuou soldando (ou não cobrou)")
	d.abrir()
	sim.definir_vida_estrutura(mod.estr_id, mod.vida_max)
	await _segundos(0.3)
	d._escolher(VistaDrone.OPCOES.find("consertar"))
	await _segundos(0.2)
	_ok(d.motivo == "a base não tem estragos", "sem estrago, a carta devia dizer: '%s'" % d.motivo)
	d._apertar()
	_ok(not b.consertando, "sem estrago, a carta mandou o drone")
	d.fechar()
		# sem metal, ele para e avisa
	sim.definir_vida_estrutura(mod.estr_id, mod.vida_max - 1000.0)
	await _segundos(0.3)
	pt.metal = 5
	b.pedir_conserto()
	ok = await _ate(func() -> bool: return not b.consertando, 20.0)
	_ok(ok and pt.metal == 0 and mod.vida < mod.vida_max, "sem metal, o drone devia parar: metal %d, módulo %.0f" % [pt.metal, mod.vida])
	pt.metal = 5000
	b.consertar_tudo()
	print("  conserto pelo drone: a pergunta, o módulo em %.1f s e %s depois, %d de metal; a obra passou na frente e ele voltou; a carta Consertar manda e para; sem metal, parou" % [
		tempo_modulo, outro.nome().to_lower(), gasto])


# ---------------------------------------------------------------- o drone que pousa

## Doc §53: sem obra nem conserto o drone desce na plataforma do módulo e as hélices param; com obra, sobe reto
## (sem atravessar o módulo), monta e volta a pousar.
func _drone_pousa() -> void:
	var b := j.base
	var ok := await _ate(func() -> bool: return b.pousado, 20.0)
	_ok(ok, "o drone sem trabalho não pousou")
	_ok(b._drone.global_position.distance_to(b.modulo.pouso()) < 0.5, "o drone pousou longe da plataforma: %.1f m" % b._drone.global_position.distance_to(b.modulo.pouso()))
	await _segundos(2.5)
	_ok(b._giro < 0.01, "as hélices do drone pousado não pararam: %.2f" % b._giro)
	var pad := b.modulo.pouso()
	var c := _lugar("poste", Vector2i(1, 1), b.cel(b.modulo.centro()) + Vector2i(6, 6))
	var obra := b.colocar("poste", c, Vector2i(1, 1))
	_ok(obra != null, "não deu para pôr o poste do teste do drone")
	if obra == null:
		return
	# a lambda copia as variáveis locais: o que ela mede vai num dicionário
	var m := {"torto": 0.0, "alto": 0.0, "volta": 0.0}  # torto: quanto saiu de lado ainda baixo (atravessaria o módulo)
	var saiu := await _ate(func() -> bool:
		var d := b._drone.global_position
		m["alto"] = maxf(m["alto"], d.y - pad.y)
		if d.y < pad.y + Num.DRONE_SOBE - 0.5:
			m["torto"] = maxf(m["torto"], Vector2(d.x - pad.x, d.z - pad.z).length())
		return Vector2(d.x - pad.x, d.z - pad.z).length() > 3.0, 8.0)
	_ok(saiu and not b.pousado, "o drone não decolou para a obra")
	_ok(m["torto"] < 0.4 and m["alto"] > Num.DRONE_SOBE - 0.5, "o drone saiu do pad de lado, baixo: %.1f m de lado, %.1f m de altura" % [m["torto"], m["alto"]])
	ok = await _ate(func() -> bool: return obra.pronto, 20.0)
	_ok(ok, "o drone não montou a obra depois de decolar")
	ok = await _ate(func() -> bool:
		m["volta"] += get_process_delta_time()
		return b.pousado, 20.0)
	_ok(ok, "o drone não voltou a pousar depois da obra")
	print("  drone: pousado na plataforma, hélices paradas; decolou reto (subiu %.1f m antes, %.1f m de lado), montou o poste e pousou de novo em %.1f s" % [m["alto"], m["torto"], m["volta"]])


# ---------------------------------------------------------------- a munição pelo módulo e o ○ que fecha a tela

## Doc §52: perto do módulo o robô repõe os lançadores, uma unidade por vez, pagando metal; longe, nada; sem metal,
## espera. E o ○ que fecha uma tela (a antena, a fábrica) não vira esquiva.
func _municao() -> void:
	var pt := j.partida
	var a := j.armadura
	var mc := j.base.modulo.centro()
	var metal0 := pt.metal
	var gran0 := Arsenal.granadas
	j.repor_municao = true
	_ok(Arsenal.granadas_max() > 0, "o robô do começo não tem lançador de granadas")
	var longe := mc + Vector3(0, 0, Num.MUNICAO_RAIO + 10.0)
	longe.y = TerrenoTeste.altura(longe.x, longe.z) + 0.2
	a.teleportar(longe, Armadura.Estado.CHAO)
	Arsenal.granadas = 1
	pt.metal = 200
	await _segundos(1.0)
	_ok(Arsenal.granadas == 1 and j.repondo == "" and pt.metal == 200, "longe do módulo, a munição foi reposta")
	var perto := mc + Vector3(0, 0, Num.MUNICAO_RAIO - 4.0)
	perto.y = TerrenoTeste.altura(perto.x, perto.z) + 0.2
	a.teleportar(perto, Armadura.Estado.CHAO)
	var cheio := Arsenal.granadas_max()
	var ok := await _ate(func() -> bool: return Arsenal.granadas >= cheio, 3.0 + Num.MUNICAO_PASSO * cheio)
	var pago := 200 - pt.metal
	_ok(ok and pago == (cheio - 1) * int(Num.MUNICAO_PRECO["granadas"]),
		"perto do módulo: granadas %d/%d, pagou %d (devia %d)" % [Arsenal.granadas, cheio, pago, (cheio - 1) * int(Num.MUNICAO_PRECO["granadas"])])
	await _segundos(0.6)
	_ok(j.repondo == "" and Arsenal.granadas == cheio, "cheio, o módulo seguiu repondo")
	Arsenal.granadas = 0
	pt.metal = 3
	await _segundos(1.2)
	_ok(Arsenal.granadas == 0 and pt.metal == 3 and j.repondo_sem_metal, "sem metal, o módulo repôs (ou não avisou)")
	pt.metal = Montagem.corpo_custo() + 2
	await _segundos(1.2)
	_ok(Arsenal.granadas == 0 and j.repondo_reserva, "o módulo gastou o metal de um corpo novo na munição")
	print("  munição: perto do módulo, %d granadas em %.1f s por %d de metal; longe e sem metal, nada" % [
		cheio - 1, Num.MUNICAO_PASSO * (cheio - 1), pago])
	# o ○ (o botão B) que fecha a antena não vira esquiva; solto e apertado de novo, esquiva
	pt.metal = 5000
	a.teleportar(longe, Armadura.Estado.CHAO)
	await _segundos(0.8)
	if antena and is_instance_valid(antena):
		j.terminal.abrir(antena)
		await _segundos(0.3)
		_ok(j.terminal.aberto, "a antena não abriu")
		# como no jogo: o ○ chega entre dois passos de física e fecha a tela; o passo seguinte do robô vê o aperto
		await get_tree().process_frame
		Input.action_press("soltar")
		j.terminal.fechar()
		var esquivou_ao_fechar := await _ate(func() -> bool: return a.esquivando > 0.0, 0.5)  # a esquiva é curta: vigia
		_ok(not j.terminal.aberto, "a antena não fechou")
		_ok(not esquivou_ao_fechar, "o ○ que fechou a antena virou esquiva")
		Input.action_release("soltar")
		await _segundos(0.6)
		await get_tree().physics_frame
		Input.action_press("soltar")
		var esquivou := await _ate(func() -> bool: return a.esquivando > 0.0, 0.5)
		Input.action_release("soltar")
		_ok(esquivou, "solto e apertado de novo, o ○ não deu a esquiva")
		print("  ○: fechou a antena sem esquivar; o aperto seguinte esquivou")
	j.repor_municao = false
	pt.metal = metal0
	Arsenal.granadas = gran0
	await _segundos(0.6)


# ---------------------------------------------------------------- as ordens da nave (doc §97)

## A lista de pouso: no começo a ordem é o drone; cada uma se marca pelo que há no jogo, fora de ordem também; a
## cumprida fica marcada um pouco antes da próxima; o save leva; o marco 1 acaba com ela; a pausa esconde e mostra.
## Os prédios daqui saem no fim (a energia começa do zero).
## A G9 (doc §106): o feixe de um lugar não lido some de longe e volta por 20 s quando os sensores chegam nele.
func _feixes() -> void:
	var f := Node3D.new()
	var faixa := MeshInstance3D.new()
	faixa.name = "Faixa"
	f.add_child(faixa)
	var marca := MeshInstance3D.new()
	marca.name = "Marca"
	f.add_child(marca)
	add_child(f)
	LugaresVisual.acender(f, false, 80.0)
	_ok(f.visible, "o feixe a 80 m apagou")
	LugaresVisual.acender(f, false, 400.0)
	_ok(not f.visible, "o feixe a 400 m ficou aceso")
	LugaresVisual.acender(f, false, 400.0, true)
	_ok(f.visible, "o feixe realçado pelos sensores a 400 m ficou apagado")
	LugaresVisual.acender(f, true, 80.0, true)
	_ok(not f.visible, "o feixe do lugar lido acendeu")
	f.queue_free()
	var pl := j.planeta
	var l: Dictionary = pl.lugares[0]
	pl.realcar(l["pos"], 5.0)
	_ok(pl.realcado(l), "os sensores não realçaram o lugar")
	l["realce_ate"] = -1.0
	_ok(not pl.realcado(l), "o realce não acabou")
	print("  feixes: apagado a 400 m, aceso pelos sensores, apagado no lugar lido")


## A G8 (doc §108): o mapa guarda o que o robô viu, as últimas hordas e a marca; a tela abre pelo drone e marca o
## ponto do cursor; chegando à marca, ela sai.
func _mapa() -> void:
	var m := MapaPlaneta.new()
	m.ver(Vector3.ZERO)
	_ok(m.viu(Vector3(100, 0, 0)) and not m.viu(Vector3(400, 0, 0)), "o mapa não ficou só com o que está a 150 m")
	for a: float in [0.1, 0.2, 0.3, 0.4]:
		m.horda(a)
	_ok(m.hordas.size() == MapaPlaneta.HORDAS and is_equal_approx(m.hordas[0], 0.2), "o mapa não ficou só com as 3 últimas hordas")
	m.marca = Vector3(300, 0, -200)
	var r: Dictionary = JSON.parse_string(JSON.stringify(m.retrato()))
	var n := MapaPlaneta.new()
	n.restaurar(r)
	_ok(n.visto == m.visto and n.vistas == m.vistas, "o retrato do mapa não guardou o visto")
	_ok(n.marca.is_equal_approx(Vector3(300, 0, -200)) and n.hordas.size() == 3, "o retrato do mapa não guardou a marca e as hordas")
	_ok(j.mapa_planeta.viu(j.armadura.global_position), "o jogo não pôs no mapa o lugar do robô")
	# a tela, pelo drone
	var d := j.drone
	d.abrir()
	d.abrir_mapa()
	_ok(d.mapa.aberto and d.mapa.visible, "a tela do mapa não abriu")
	d.mapa.cursor = Vector3(60, 0, 40)
	d.mapa.marcar()
	_ok(j.mapa_planeta.marca.is_equal_approx(Vector3(60, 0, 40)), "o mapa não marcou o ponto do cursor")
	d.fechar()
	_ok(not d.mapa.aberto, "fechar o drone não fechou o mapa")
	# chegar perto da marca tira ela
	j.mapa_planeta.marca = j.armadura.global_position + Vector3(3, 0, 0)
	j._ver_mapa()
	_ok(not j.mapa_planeta.marca.is_finite(), "a marca não saiu com o robô em cima dela")
	print("  mapa: 150 m em volta do robô, 3 hordas, retrato, marca pela tela e tirada na chegada")


## A G3 (doc §102): o módulo apanhando e a rede curta entram no trilho com o som; saem quando a causa acaba; o
## retrato não conta como estrago.
func _alertas() -> void:
	var al := Alertas.new()
	var m := j.base.modulo
	var v0 := m.vida
	m.apanhou = INF  # (o passo de antes da bateria feriu o módulo de propósito)
	al.conferir(j, 0.25)
	_ok(not al.ativos.has("modulo"), "o módulo inteiro já no trilho")
	m.apanhou = 0.0
	var novos := al.conferir(j, 0.25)
	_ok(al.ativos.has("modulo") and novos.has("modulo"), "o módulo apanhando não entrou no trilho: %s" % [al.ativos.keys()])
	novos = al.conferir(j, 0.25)
	_ok(novos.is_empty(), "o alerta do módulo tocou de novo sem sair")
	m.apanhou = Alertas.APANHANDO + 0.1
	al.conferir(j, 0.25)
	_ok(not al.ativos.has("modulo"), "o alerta do módulo ficou depois de o módulo parar de apanhar")
	m.apanhou = 0.0
	_ok(al.conferir(j, 0.25).is_empty(), "o alerta do módulo tocou de novo logo depois de sair")
	m.apanhou = INF
	# a rede curta: um prédio que gasta e nada que dê
	var f0 := j.base.fator_rede
	j.base.fator_rede = 0.5
	var c0 := j.base.energia_cons
	j.base.energia_cons = maxi(c0, 10)
	al.conferir(j, 0.25)
	_ok(al.ativos.has("energia") and String(al.ativos["energia"]["sub"]).contains("50%"), "a rede a 50%% não entrou no trilho: %s" % [al.ativos])
	j.base.fator_rede = f0
	j.base.energia_cons = c0
	al.conferir(j, 0.25)
	_ok(not al.ativos.has("energia") or f0 < 1.0, "o alerta da energia ficou com a rede cheia")
	# o retrato devolve a vida do módulo sem estrago
	j.base.sim.definir_vida_estrutura(m.estr_id, v0)
	m.vida = v0
	print("  alertas: o módulo e a energia entram, tocam uma vez e saem com a causa")


## A G2 (doc §101): a renda conta o que entrou, mesmo com um gasto no mesmo passo, e só depois de 10 s de conta.
func _renda() -> void:
	var r := Renda.new()
	var pa := j.partida
	var m0 := pa.metal
	pa.metal = maxi(pa.metal, 100)
	r.amostrar(pa, Renda.PASSO)
	pa.metal += 30
	_ok(pa.gastar(20), "a renda: não gastou")
	r.amostrar(pa, Renda.PASSO)
	_ok(r.por_minuto("metal") == -1, "a renda mostrou a conta com 4 s")
	for i in 3:
		r.amostrar(pa, Renda.PASSO)
	_ok(r.por_minuto("metal") == 180, "a renda: 30 em 10 s deviam ser 180/min, deu %d" % r.por_minuto("metal"))
	_ok(r.por_minuto("biomassa") == 0, "a renda: biomassa sem entrada deu %d" % r.por_minuto("biomassa"))
	r.zerar()
	_ok(r.por_minuto("metal") == -1, "a renda não zerou")
	pa.metal = m0
	print("  renda: 30 de metal entregues com 20 gastos no mesmo passo contaram 180/min")


func _ordens() -> void:
	var o := j.ordens
	var pt := j.partida
	var pq := pt.pesquisa
	var b := j.base
	o.restaurar({})
	o.conferir(b, pt, 0.0)
	var tipos := []
	for p in b.predios:
		if p != b.modulo:
			tipos.append(p.tipo)
	_ok(o.feitas.is_empty() and o.atual(pq) == 0 and o.na_tela(pq) == 0, "no pouso a ordem devia ser o drone: feitas %s, prédios %s" % [o.feitas, tipos])
	j.drone.abrir()
	await _segundos(0.1)
	j.drone.fechar()
	o.conferir(b, pt, 0.0)
	_ok(o.feitas == [0] and o.na_tela(pq) == 0 and o.atual(pq) == 1, "abrir o drone não cumpriu a primeira ordem: %s" % [o.feitas])
	o.conferir(b, pt, OrdensNave.MOSTRA_FEITA)
	_ok(o.na_tela(pq) == 1, "a ordem cumprida não deu lugar à próxima: %d" % o.na_tela(pq))
	var postos: Array[Predio] = []
	# fora de ordem: o painel e o poste antes do extrator
	postos.append(_por("painel", m + Vector2i(-9, 9)))
	postos.append(_por("poste", m + Vector2i(-13, 9)))
	o.conferir(b, pt, 0.0)
	_ok(o.feitas.has(2) and not o.feitas.has(1) and o.atual(pq) == 1 and o.na_tela(pq) == 2,
		"o painel e o poste não cumpriram a terceira ordem fora de ordem: %s" % [o.feitas])
	var jz := {}
	var tam_ex: Vector2i = Num.PREDIOS["extrator"]["tam"]
	for z in b.jazidas:
		if b.cabe("extrator", z["cel"], tam_ex) == "":
			jz = z
			break
	_ok(not jz.is_empty(), "nenhuma jazida livre para o extrator")
	if not jz.is_empty():
		var ex := b.colocar("extrator", jz["cel"], tam_ex)
		if ex:
			ex.avancar(10000.0)
			postos.append(ex)
	o.conferir(b, pt, 0.0)
	_ok(o.feitas.has(1) and o.atual(pq) == 3, "o extrator não cumpriu a segunda ordem: %s" % [o.feitas])
	# a torre sozinha não basta; com o portão (vale por 4 muros), basta
	postos.append(_por("torre", m + Vector2i(9, 9)))
	o.conferir(b, pt, 0.0)
	_ok(not o.feitas.has(3), "a torre sem muros cumpriu a ordem dos muros")
	postos.append(_por("portao", m + Vector2i(9, 13)))
	o.conferir(b, pt, 0.0)
	_ok(o.feitas.has(3) and o.atual(pq) == 4, "a torre e o portão não cumpriram a quarta ordem: %s" % [o.feitas])
	_ok(OrdensNave.como(3, pt).contains(pt.nome_lado(Partida.PORTA)), "antes da primeira horda, a ordem dos muros sem o lado da porta: " + OrdensNave.como(3, pt))
	# o relatório e o lugar (só os números: a antena e o estudo têm os testes deles)
	var env0 := pq.enviados
	pq.enviados = 1
	o.conferir(b, pt, 0.0)
	pq.enviados = env0
	_ok(o.feitas.has(4) and o.atual(pq) == 5, "o relatório enviado não cumpriu a quinta ordem: %s" % [o.feitas])
	var lug0 := pq.lugares.duplicate()
	pq.lugares.append(0)
	o.conferir(b, pt, 0.0)
	pq.lugares.assign(lug0)
	_ok(o.feitas.size() == OrdensNave.ORDENS.size() and o.atual(pq) == -1 and o.na_tela(pq) == 5, "o lugar estudado não fechou a lista: %s" % [o.feitas])
	o.conferir(b, pt, OrdensNave.MOSTRA_FEITA)
	_ok(o.na_tela(pq) == -1, "a lista acabou e o canto ainda mostra a ordem %d" % o.na_tela(pq))
	var reguas := OrdensNave.reguas(pt)
	_ok(reguas.size() == 4 and not bool(reguas[0][1]), "depois da lista, o canto devia ter as réguas do marco 1: %s" % [reguas])
	# o save (o JSON troca os inteiros por reais: a volta tem que aguentar)
	var o2 := OrdensNave.new()
	o2.restaurar(JSON.parse_string(JSON.stringify(o.retrato())))
	_ok(o2.feitas == o.feitas and o2.abriu_drone and not o2.escondida, "o retrato das ordens não voltou igual: %s" % [o2.retrato()])
	_ok(j._tirar_retrato().has("ordens"), "o save não leva as ordens")
	# o marco 1 acaba com a lista, mesmo pela metade
	o.restaurar({"feitas": [0, 1]})
	var marcos0 := pq.marcos
	pq.marcos = 1
	_ok(o.atual(pq) == -1 and o.na_tela(pq) == -1 and not o.conferir(b, pt, 0.0), "depois do marco 1 a lista seguiu")
	pq.marcos = marcos0
	# a pausa esconde e mostra o canto
	j.pausa.abrir()
	_ok(j.pausa._botoes[2].text == "Esconder as ordens da nave", "a pausa sem o botão das ordens: " + j.pausa._botoes[2].text)
	j.pausa._botoes[2].pressed.emit()
	_ok(o.escondida and j.pausa._botoes[2].text == "Mostrar as ordens da nave", "o botão não escondeu as ordens")
	j.pausa._botoes[2].pressed.emit()
	_ok(not o.escondida, "o botão não mostrou as ordens de novo")
	j.pausa.fechar()
	print("  ordens da nave: o drone, o painel e o poste antes do extrator, a torre e o portão, o relatório e o lugar; o save, o marco 1 e a pausa")
	for p in postos:
		if p:
			b.demolir(p)
	o.restaurar({})
	await _segundos(0.5)


# ---------------------------------------------------------------- a energia

func _energia() -> void:
	var b := j.base
	var sim: Object = j.enxame.sim
	await _segundos(0.3)
	_ok(b.energia_prod == 12 and b.energia_cons == 0 and is_equal_approx(b.fator_rede, 1.0),
		"a rede do começo devia ser 12/0 a 100%%: %d/%d a %d%%" % [b.energia_prod, b.energia_cons, roundi(b.fator_rede * 100.0)])
	var trancado := b.cabe("forja", m + Vector2i(10, 7), Vector2i(2, 2))
	_ok(trancado.begins_with("pede a pesquisa"), "a Forja coube sem a pesquisa: '%s'" % trancado)
	antena = _por("antena", m + Vector2i(-10, -10))
	cilindro = _por("cilindro", m + Vector2i(9, -10))
	var t1 := _por("torre", m + Vector2i(-12, 5))
	_por("torre", m + Vector2i(12, 5))
	await _segundos(0.4)
	_ok(b.energia_prod == 12 and b.energia_cons == 13, "a antena, o cilindro e duas torres deviam gastar 13 de 12: %d/%d" % [b.energia_prod, b.energia_cons])
	_ok(is_equal_approx(b.fator_rede, 12.0 / 13.0) and t1 != null and is_equal_approx(t1.fator, b.fator_rede),
		"com 12 de 13 tudo devia andar a 92%%: rede %.2f, torre %.2f" % [b.fator_rede, t1.fator if t1 else -1.0])
	_por("painel", m + Vector2i(-8, 8))
	await _segundos(0.4)
	_ok(b.energia_prod == 18 and is_equal_approx(b.fator_rede, 1.0), "o painel não deu energia: %d/%d" % [b.energia_prod, b.energia_cons])
	# o poste estende a rede; sem ele, a torre de longe para
	var longe := m + Vector2i(30, -2)
	var motivo := b.cabe("torre", longe, Vector2i.ONE)
	_ok(motivo.begins_with("fora da rede"), "a torre a 60 m do módulo coube sem poste: '%s'" % motivo)
	var poste := _por("poste", m + Vector2i(20, -2))
	await _segundos(0.4)
	var t3 := _por("torre", longe)
	await _segundos(0.4)
	_ok(t3 != null and t3.na_rede and t3.fator > 0.0, "a torre que o poste alcança ficou fora da rede")
	if t3 == null:
		return
	b.demolir(poste)
	await _segundos(0.4)
	_ok(not t3.na_rede and t3.fator == 0.0, "sem o poste a torre de longe continuou na rede (fator %.2f)" % t3.fator)
	# a dica da primeira vez (doc §98, a F2): o primeiro prédio parado sem energia
	var vistas0 := j.dicas.retrato()
	j.dicas.restaurar([])
	j._conferir_dicas()
	_ok(j.dicas.vistas.has("sem_energia") and String(j.hud_jogo._noticias[0][0]) == String(Dicas.TEXTOS["sem_energia"][0]),
		"a torre parada sem energia não deu a dica: %s" % [j.dicas.vistas])
	var n_noticias := j.hud_jogo._noticias.size()
	j._conferir_dicas()
	_ok(j.hud_jogo._noticias.size() == n_noticias, "a dica da energia saiu duas vezes")
	j.dicas.restaurar(vistas0 + ["sem_energia"])
	var tiros0 := t3.tiros
	sim.soltar(10, t3.centro() + Vector3(6, 0, 0), 2.0, 0)
	await _segundos(1.5)
	_ok(t3.tiros == tiros0, "a torre fora da rede atirou %d vezes" % (t3.tiros - tiros0))
	_por("poste", m + Vector2i(20, -2))
	sim.soltar(10, t3.centro() + Vector3(6, 0, 0), 2.0, 0)
	await _segundos(2.0)
	_ok(t3.tiros > tiros0, "a torre que voltou à rede não atirou")
	sim.limpar()
	print("  energia: %d/%d; a torre de longe parada sem o poste, %d tiros com ele" % [b.energia_prod, b.energia_cons, t3.tiros - tiros0])


# ---------------------------------------------------------------- a reciclagem (doc §33)

## A reciclagem pela visão do drone: o módulo não entra; um retângulo pega dois painéis, um deles mordido; o metal
## volta pela regra (metade, menos o estrago) e eles saem da base na hora, e da cena logo depois.
func _reciclar() -> void:
	var b := j.base
	var d := j.drone
	var p1 := _por("painel", m + Vector2i(-14, 12))
	var p2 := _por("painel", m + Vector2i(-11, 12))
	if p1 == null or p2 == null:
		return
	j.enxame.sim.definir_vida_estrutura(p2.estr_id, p2.vida_max * 0.5)
	await _segundos(0.3)
	_ok(b.volta_de(p1) == roundi(p1.custo * Num.DEMOLIR_VOLTA), "o painel inteiro não devolve a metade: %d" % b.volta_de(p1))
	_ok(b.volta_de(p2) < b.volta_de(p1), "o painel mordido devolve como novo: %d" % b.volta_de(p2))
	d.abrir()
	d.usando_mouse = false
	d.escolha = VistaDrone.OPCOES.find("reciclar")
	# o módulo sob o cursor: nada marcado
	d.foco = b.modulo.centro()
	d._cursor()
	d._previa()
	_ok(d.selecao.is_empty() and d.motivo == "o módulo não se recicla", "o módulo entrou na reciclagem (%d, '%s')" % [d.selecao.size(), d.motivo])
	# o retângulo dos dois painéis
	var de := Vector2i(mini(p1.cel.x, p2.cel.x), mini(p1.cel.y, p2.cel.y))
	var ate := Vector2i(maxi(p1.cel.x + p1.tam.x, p2.cel.x + p2.tam.x) - 1, maxi(p1.cel.y + p1.tam.y, p2.cel.y + p2.tam.y) - 1)
	d.recicla_de = de
	d.foco = b.meio(ate, Vector2i.ONE)
	d._cursor()
	d._previa()
	var tipos := d.selecao.map(func(p: Predio) -> String: return p.tipo)
	_ok(d.selecao.size() == 2 and d.selecao.has(p1) and d.selecao.has(p2), "o retângulo marcou %s" % [tipos])
	var esperado := b.volta_de(p1) + b.volta_de(p2)
	_ok(d.volta == esperado, "a reciclagem mostra %d de volta, e devolve %d" % [d.volta, esperado])
	var metal0 := j.partida.metal
	d._soltar()
	_ok(j.partida.metal == metal0 + esperado, "o metal foi de %d a %d (esperava +%d)" % [metal0, j.partida.metal, esperado])
	_ok(not b.predios.has(p1) and not b.predios.has(p2) and b.predio_em(p1.cel) == null, "os painéis reciclados continuam na base")
	_ok(d.flutuantes.size() == 2, "o metal que volta não subiu dos dois painéis (%d)" % d.flutuantes.size())
	d.fechar()
	Engine.time_scale = ACELERA
	await _real(1.3)
	_ok(not is_instance_valid(p1) and not is_instance_valid(p2), "os painéis reciclados não saíram da cena")
	print("  reciclagem: 2 painéis, um mordido, +%d de metal; o módulo fica" % esperado)


# ---------------------------------------------------------------- os sensores e o estudo

func _escaner() -> void:
	var pt := j.partida
	var sim: Object = j.enxame.sim
	var lugar: Dictionary = j.planeta.lugares[0]
	var caixa := j.estudo.medida(lugar)
	var perto := Vector3(caixa.end.x + 2.5, 0.0, caixa.get_center().z)
	perto.y = TerrenoTeste.altura(perto.x, perto.z) + 0.2
	j.armadura.teleportar(perto, Armadura.Estado.CHAO)
	await _segundos(0.5)
	# os sensores não leem o lugar (doc §51): só apontam, sozinhos, sem botão (doc §133)
	var dados0 := pt.dados
	var leituras0 := j.escaner.leituras
	await _segundos(Escaner.INTERVALO + 0.3)
	_ok(j.escaner.leituras > leituras0, "os sensores não leram sozinhos")
	_ok(j.planeta.realcado(lugar), "os sensores não acenderam o feixe de %s" % lugar["nome"])
	_ok(not pt.pesquisa.lugares.has(0) and pt.dados == dados0, "os sensores leram %s (é de perto)" % lugar["nome"])
	_ok(not InputMap.has_action("scanner"), "o botão do escâner antigo continua no mapa de entradas")
	# o estudo: perto, ele convida; mexendo, perde
	await _segundos(0.3)
	_ok(j.estudo.perto.get("id", -1) == 0, "a %.1f m, o estudo não convidou para %s" % [j.estudo.distancia(lugar, j.armadura.global_position), lugar["nome"]])
	_ok(j.estudo.comecar(), "o estudo não começou")
	_ok(j.armadura.estudo_alvo.is_finite(), "o robô não apontou para o lugar")
	await _segundos(j.estudo.total * 0.5)
	_ok(j.estudo.ativo() and j.estudo.t > 0.0, "o estudo parou sozinho no meio")
	j.armadura.teleportar(perto + Vector3(1.5, 0, 0), Armadura.Estado.CHAO)
	await _segundos(0.2)
	_ok(not j.estudo.ativo() and j.estudo.perdidos == 1, "mexendo o robô, o estudo não se perdeu")
	_ok(not pt.pesquisa.lugares.has(0) and pt.dados == dados0, "o estudo perdido rendeu dados")
	_ok(not j.armadura.estudo_alvo.is_finite(), "o braço ficou apontando depois de perder o estudo")
	# de novo, parado até o fim
	await _segundos(0.3)
	_ok(j.estudo.comecar(), "o estudo não começou de novo")
	var demora := j.estudo.total
	await _segundos(demora + 0.4)
	_ok(j.estudo.feitos == 1 and pt.pesquisa.lugares.has(0), "o estudo de %s não terminou" % lugar["nome"])
	_ok(pt.dados - dados0 == int(lugar["dados"]), "o lugar rendeu %d dados, devia render %d" % [pt.dados - dados0, int(lugar["dados"])])
	_ok(not (lugar["farol"] as Node3D).visible, "o farol do lugar lido continuou aceso")
	var com_grade := 0
	for g in (lugar["visual"] as Node3D).find_children("*", "GeometryInstance3D", true, false):
		if (g as GeometryInstance3D).material_overlay != null:
			com_grade += 1
	_ok(com_grade == 0, "a grade do estudo ficou em %d malhas" % com_grade)
	var lugar_dados := pt.dados - dados0
	dados0 = pt.dados
	await _segundos(0.3)
	_ok(j.estudo.perto.is_empty() and not j.estudo.comecar(), "deu para estudar o mesmo lugar de novo")
	_ok(pt.dados == dados0, "o lugar lido rendeu de novo")
	# as espécies (doc §134): os sensores só apontam; cada uma se estuda de perto numa carcaça
	var bando := perto + Vector3(10, 0, 0)
	for esp in 3:
		sim.soltar(3, bando + Vector3(0, 0, 4 * (esp - 1)), 1.5, esp)
	dados0 = pt.dados
	await _segundos(Escaner.INTERVALO + 0.4)
	_ok(pt.pesquisa.especies.is_empty() and pt.dados == dados0, "os sensores catalogaram %d espécies sozinhos" % pt.pesquisa.especies.size())
	sim.area(bando, 14.0, 500.0)
	await _segundos(3.0)  # as carcaças voam e pousam
	for volta in 5:
		if pt.pesquisa.especies.size() >= 3:
			break
		var cs: PackedFloat32Array = sim.carcacas_perto(bando, 40.0)
		var alvo := Vector3.INF
		for k in range(0, cs.size(), 4):
			if not pt.pesquisa.especies.has(int(cs[k + 3])):
				alvo = Vector3(cs[k], cs[k + 1], cs[k + 2])
				break
		if not alvo.is_finite():
			_ok(false, "faltou carcaça das espécies %s no chão" % str(pt.pesquisa.especies))
			break
		var junto := alvo + Vector3(1.6, 0, 0)
		junto.y = TerrenoTeste.altura(junto.x, junto.z) + 0.2
		j.armadura.teleportar(junto, Armadura.Estado.CHAO)
		await _segundos(0.4)
		var c := j.estudo.perto
		_ok(c.get("carcaca", false), "junto da carcaça o estudo não convidou")
		if not c.get("carcaca", false):
			break
		_ok(j.estudo.comecar(), "o estudo da %s não começou" % c["nome"])
		await _segundos(j.estudo.total + 0.4)
		_ok(pt.pesquisa.especies.has(int(c["esp"])), "o estudo da %s não catalogou a espécie" % c["nome"])
	_ok(pt.pesquisa.especies.size() == 3, "o estudo catalogou %d espécies, eram 3" % pt.pesquisa.especies.size())
	_ok(pt.dados - dados0 == 3 * Num.DADOS_ESPECIE, "as três espécies renderam %d dados, deviam render %d" % [pt.dados - dados0, 3 * Num.DADOS_ESPECIE])
	# uma carcaça que some no meio do estudo perde o estudo
	sim.soltar(1, bando, 0.5, 3)
	await _segundos(0.2)
	sim.area(bando, 6.0, 500.0)
	await _segundos(3.0)
	var cs4: PackedFloat32Array = sim.carcacas_perto(bando, 40.0)
	var c4 := Vector3.INF
	for k in range(0, cs4.size(), 4):
		if int(cs4[k + 3]) == 3:
			c4 = Vector3(cs4[k], cs4[k + 1], cs4[k + 2])
	if c4.is_finite():
		var p4 := c4 + Vector3(1.6, 0, 0)
		p4.y = TerrenoTeste.altura(p4.x, p4.z) + 0.2
		j.armadura.teleportar(p4, Armadura.Estado.CHAO)
		await _segundos(0.4)
		var perdidos0 := j.estudo.perdidos
		_ok(j.estudo.comecar() and j.estudo.lugar.get("carcaca", false), "o estudo da carcaça do couraçado não começou")
		sim.recolher_carcacas(c4, 2.0, 99)
		await _segundos(0.3)
		_ok(j.estudo.perdidos == perdidos0 + 1 and j.estudo.ultimo_motivo == "a carcaça sumiu", "a carcaça recolhida não perdeu o estudo (%s)" % j.estudo.ultimo_motivo)
	else:
		_ok(false, "o couraçado não deixou carcaça")
	sim.limpar()
	print("  estudo: %s rendeu %d dados em %.1f s (um perdido ao mexer); as três espécies pelas carcaças, %d" % [lugar["nome"], lugar_dados, demora, pt.dados - dados0])


# ---------------------------------------------------------------- relatórios e projetos

func _relatorios() -> void:
	var pt := j.partida
	var pq := pt.pesquisa
	var t := j.terminal
	if antena == null:
		_ok(false, "sem antena, não deu para testar os relatórios")
		return
	t.abrir(antena)
	_ok(t.aberto and is_equal_approx(Engine.time_scale, Num.DRONE_TEMPO), "o terminal da antena não abriu (ou não desacelerou o tempo)")
	_ok(j.armadura.process_mode == Node.PROCESS_MODE_DISABLED, "o terminal não parou o robô")
	var i := t.achar("Mandar o MARCO")
	_ok(i >= 0 and t.fazer(i) != "", "o marco foi sem os relatórios")
	var dados0 := pt.dados
	i = t.achar("Mandar um relatório")
	var motivo := t.fazer(i) if i >= 0 else "não achei o item"
	_ok(motivo == "", "o primeiro relatório não foi: " + motivo)
	_ok(pq.transmitindo == "relatorio" and pt.dados == dados0 - Num.custo_relatorio(0), "o relatório não começou a transmitir (ou cobrou errado)")
	t.fechar()
	_ok(is_equal_approx(Engine.time_scale, 1.0) and j.armadura.process_mode == Node.PROCESS_MODE_INHERIT, "fechar o terminal não devolveu o tempo e o robô")
	Engine.time_scale = ACELERA
	var foi := await _ate(func() -> bool: return pq.enviados >= 1, Num.RELATORIO_TEMPO * 1.5)
	_ok(foi and pq.creditos == 1, "o relatório não chegou (parou em %d%%)" % roundi(pq.transmissao * 100.0))
	# os outros três direto, com os dados que o jogador acharia andando pelo planeta
	pt.dados += 300
	for k in 3:
		var mot := pt.transmitir("relatorio")
		_ok(mot == "", "o relatório %d não foi: %s" % [k + 2, mot])
		await _ate(func() -> bool: return pq.transmitindo == "", Num.RELATORIO_TEMPO * 1.5)
	_ok(pq.enviados == 4 and pq.creditos == 4, "quatro relatórios deviam dar quatro créditos: %d enviados, %d créditos" % [pq.enviados, pq.creditos])
	_ok(int(Som.contagem.get("vinheta_relatorio", 0)) >= 4, "a vinheta do relatório não tocou a cada relatório (%d)" % int(Som.contagem.get("vinheta_relatorio", 0)))
	t.abrir(antena)
	# a pesquisa em faixas (doc §126, a K3): três projetos de um crédito, e a Forja, de dois, não cabe no que sobra
	for nome in ["Digestor", "Gerador geotérmico", "Chassi"]:
		i = t.achar("Abrir: " + nome)
		var mot2 := t.fazer(i) if i >= 0 else "não achei o item"
		_ok(mot2 == "", "o projeto %s não abriu: %s" % [nome, mot2])
	i = t.achar("Abrir: Forja")
	_ok(i >= 0 and t.fazer(i).begins_with("faltam créditos") and pq.creditos == 1, "a Forja (%d créditos) abriu com %d" % [Num.creditos_de("forja"), pq.creditos])
	pq.creditos += 1  # o quinto relatório
	i = t.achar("Abrir: Forja")
	var mot3 := t.fazer(i) if i >= 0 else "não achei o item"
	_ok(mot3 == "" and pq.creditos == 0, "a Forja não abriu com dois créditos: " + mot3)
	i = t.achar("Abrir: Motor")
	_ok(i >= 0 and t.fazer(i) != "", "um projeto abriu sem crédito")
	# os pares: o lança-chamas tranca o arco elétrico até o fim da partida
	pq.creditos += 2
	i = t.achar("Abrir: Lança-chamas")
	var mot4 := t.fazer(i) if i >= 0 else "não achei o item"
	_ok(mot4 == "", "o lança-chamas não abriu: " + mot4)
	_ok(t.achar("Abrir: Arco elétrico") < 0 and pq.trancado_por("arco") == "lanca_chamas" and not pq.abrir("arco") and pq.creditos == 1,
		"o arco elétrico abriu com o lança-chamas aberto (créditos %d)" % pq.creditos)
	t.fechar()
	Engine.time_scale = ACELERA
	_ok(pq.abertos.size() == 5 and pq.creditos == 1, "os créditos não viraram os cinco projetos (%s, sobram %d)" % [pq.abertos, pq.creditos])
	_ok(j.base.cabe("forja", m + Vector2i(10, 7), Vector2i(2, 2)) == "", "a Forja continuou trancada com o projeto aberto")
	pq.creditos = 0
	# os projetos que o resto da bateria usa, com créditos dados; o arco entra por fora do par, porque a bateria
	# confere as três armas do bando
	for nome in ["encaixes", "morteiro"]:
		pq.creditos += Num.creditos_de(nome)
		_ok(pq.abrir(nome), "não abriu " + nome)
	pq.abertos.append("arco")
	print("  antena: %d relatórios, %d projetos abertos, %d dados sobrando" % [pq.enviados, pq.abertos.size(), pt.dados])


func _geotermico() -> void:
	var b := j.base
	var f: Dictionary = b.fissuras[1]  # a de (46, 14), que o poste alcança
	var c: Vector2i = f["cel"]
	var fora := b.cabe("geotermico", c + Vector2i(4, 0), Vector2i(2, 2))
	_ok(fora == "o gerador vai numa fissura", "o geotérmico coube fora da fissura: '%s'" % fora)
	var em_cima := b.cabe("torre", c, Vector2i.ONE)
	_ok(em_cima == "em cima de uma fissura", "uma torre coube na fissura: '%s'" % em_cima)
	var prod0 := b.energia_prod
	var ruido0 := b.ruido
	var motivo := b.cabe("geotermico", c, Vector2i(2, 2))
	var g := b.colocar("geotermico", c, Vector2i(2, 2))
	_ok(g != null, "o geotérmico não entrou na fissura: " + motivo)
	if g == null:
		return
	g.avancar(10000.0)
	await _segundos(0.4)
	_ok(b.energia_prod == prod0 + 30, "o geotérmico devia render 30: %d → %d" % [prod0, b.energia_prod])
	_ok(is_equal_approx(b.ruido, ruido0 + 4.0) and is_equal_approx(j.partida.ruido, b.ruido), "o barulho do geotérmico não chegou à partida (%.1f)" % j.partida.ruido)
	_ok(b.cabe("geotermico", c, Vector2i(2, 2)) == "a fissura já tem gerador", "a fissura aceitou dois geradores")
	print("  geotérmico: energia %d/%d, barulho %.0f (pressão %.2f)" % [b.energia_prod, b.energia_cons, b.ruido, Num.pressao(b.ruido)])


# ---------------------------------------------------------------- a biomassa

func _digestor() -> void:
	var b := j.base
	var pt := j.partida
	var sim: Object = j.enxame.sim
	_ok(not b.quer_carcaca(), "sem digestor a base quis carcaça")
	digestor = _por("digestor", m + Vector2i(-14, -1))
	await _segundos(0.4)
	_ok(b.quer_carcaca(), "com o digestor pronto a base não quis carcaça")
	var onde := b.modulo.centro() + Vector3(-6, 0, 26)
	onde.y = TerrenoTeste.altura(onde.x, onde.z)
	sim.soltar(30, onde, 3.0, 0)
	await _segundos(0.3)
	sim.area(onde, 14.0, 50.0)
	await _segundos(0.2)
	sim.area(onde, 24.0, 50.0)
	await _segundos(0.2)
	var carcacas := int(sim.carcacas())
	_ok(carcacas >= 10, "as carcaças não ficaram no chão (%d)" % carcacas)
	var bio0 := pt.biomassa
	var ok := await _ate(func() -> bool: return pt.biomassa > bio0, 150.0)
	var viagens := 0
	for c in b.coletores:
		if is_instance_valid(c):
			viagens += c.viagens_bio
	_ok(ok, "a biomassa não veio: entregue %d, tanque %.1f, montes %d, viagens %d" % [b.bio_entregue, b.tanque_bio, b.campos.size(), viagens])
	print("  digestor: %d carcaças, %d viagens, %d entregue, biomassa %d" % [carcacas, viagens, b.bio_entregue, pt.biomassa])


# ---------------------------------------------------------------- a regra de cada planeta (doc §125, a K2)

func _regras() -> void:
	var b := j.base
	var sim: Object = j.enxame.sim
	var rg := j.regra
	_ok(rg != null and RegraPlaneta.atual == rg, "a partida ficou sem a regra do planeta")
	_ok(RegraPlaneta.qual() == "padrao" and RegraPlaneta.alcance() == 1.0 and RegraPlaneta.sara() == 1.0, "o relevo de sempre ganhou uma regra")
	# o alagado: os painéis rendem menos e o geotérmico mais
	var paineis := 0
	var geos := 0
	for p in b.predios:
		if is_instance_valid(p) and p.pronto and not p.caido and p.na_rede:
			if p.tipo == "painel":
				paineis += 1
			elif p.tipo == "geotermico":
				geos += 1
	b._rede()
	var prod0 := b.energia_prod
	RegraPlaneta.forcar = "alagado"
	b._rede()
	var e_p := int(Num.PREDIOS["painel"]["energia"])
	var e_g := int(Num.PREDIOS["geotermico"]["energia"])
	var esperado := prod0 + paineis * (RegraPlaneta.energia("painel", e_p) - e_p) + geos * (RegraPlaneta.energia("geotermico", e_g) - e_g)
	_ok(paineis > 0 and geos > 0 and b.energia_prod == esperado and esperado != prod0,
		"no alagado a rede rendeu %d (eram %d; esperado %d, com %d painéis e %d geotérmicos)" % [b.energia_prod, prod0, esperado, paineis, geos])
	print("  alagado: %d painéis e %d geotérmicos rendem %d de energia (eram %d)" % [paineis, geos, b.energia_prod, prod0])
	# a floresta: a carcaça rende mais, e o cheiro das que ficam no chão conta como barulho
	RegraPlaneta.forcar = ""
	var onde := b.modulo.centro() + Vector3(8, 0, 30)
	onde.y = TerrenoTeste.altura(onde.x, onde.z)
	sim.soltar(40, onde, 3.0, 0)
	await _segundos(0.3)
	sim.area(onde, 24.0, 50.0)
	await _segundos(0.2)
	b._rede()
	var ru0 := b.ruido
	RegraPlaneta.forcar = "floresta"
	b._rede()
	var n := int(sim.carcacas_em(b.modulo.centro(), Num.CHEIRO_RAIO))
	var cheiro := minf(Num.CHEIRO_MAX, n * Num.CHEIRO_POR_CARCACA)
	_ok(n >= 10 and is_equal_approx(b.ruido, ru0 + cheiro) and is_equal_approx(j.partida.ruido, b.ruido),
		"na floresta o cheiro de %d carcaças não virou barulho (%.2f, era %.2f)" % [n, b.ruido, ru0])
	_ok(RegraPlaneta.carga_bio(Num.CARCACA_CARGA) == roundi(Num.CARCACA_CARGA * Num.FLORESTA_CARGA), "na floresta a carcaça não rendeu mais")
	print("  floresta: %d carcaças perto da base, barulho %.2f → %.2f (pressão %.2f → %.2f); uma viagem leva %d de biomassa" % [
		n, ru0, b.ruido, Num.pressao(ru0), Num.pressao(b.ruido), RegraPlaneta.carga_bio(Num.CARCACA_CARGA)])
	# o gelo: longe de um prédio ligado o robô sara a um terço
	RegraPlaneta.forcar = "gelo"
	var pos0 := j.armadura.global_position
	var junto := b.modulo.centro() + Vector3(0, 0, 14)
	junto.y = TerrenoTeste.altura(junto.x, junto.z) + 0.5
	j.armadura.global_position = junto
	await _segundos(0.6)
	var perto := rg.sara_fator
	var longe := Vector3(-260, 0, 300)
	longe.y = TerrenoTeste.altura(longe.x, longe.z) + 0.5
	j.armadura.global_position = longe
	await _segundos(0.6)
	var la := rg.sara_fator
	j.armadura.global_position = junto
	await _segundos(0.6)
	_ok(is_equal_approx(perto, 1.0) and is_equal_approx(la, Num.GELO_SARA) and is_equal_approx(rg.sara_fator, 1.0),
		"no gelo o robô sarou a %.2f perto da base, %.2f longe e %.2f de volta" % [perto, la, rg.sara_fator])
	print("  gelo: o robô sara a %.2f junto do módulo e a %.2f a 400 m dele" % [perto, la])
	j.armadura.global_position = pos0
	# o deserto: a tempestade de duas em duas hordas, que fecha a névoa e encurta as torres
	RegraPlaneta.forcar = "deserto"
	var com_7: Array[int] = []
	var com_8: Array[int] = []
	for c in 6:
		if RegraPlaneta.tem_tempestade(c, 7):
			com_7.append(c)
		if RegraPlaneta.tem_tempestade(c, 8):
			com_8.append(c)
	_ok(com_7 == [1, 3, 5] and com_8 == [2, 4], "as tempestades caíram nas hordas %s e %s" % [com_7, com_8])
	rg.comecar_tempestade()
	await _segundos(Num.TEMPESTADE_SOBE + 1.0)
	var alc := RegraPlaneta.alcance()
	var nevoa_cheia := rg._env.fog_density if rg._env else 0.0
	_ok(is_equal_approx(alc, Num.TEMPESTADE_ALCANCE), "na tempestade as torres alcançaram %.2f" % alc)
	_ok(rg._env == null or is_equal_approx(nevoa_cheia, rg._nevoa0 * Num.TEMPESTADE_NEVOA), "na tempestade a névoa ficou em %.5f" % nevoa_cheia)
	rg.parar_tempestade()
	await _segundos(Num.TEMPESTADE_SOBE + 1.0)
	_ok(RegraPlaneta.alcance() == 1.0 and (rg._env == null or is_equal_approx(rg._env.fog_density, rg._nevoa0)),
		"a tempestade não passou: alcance %.2f" % RegraPlaneta.alcance())
	print("  deserto: tempestades nas hordas %s (semente 7) e %s (semente 8); com ela as torres alcançam %d%%, a névoa %.4f → %.4f" % [
		com_7, com_8, roundi(alc * 100.0), rg._nevoa0, nevoa_cheia])
	RegraPlaneta.forcar = ""
	b._rede()


# ---------------------------------------------------------------- o cilindro

func _cilindro() -> void:
	var pt := j.partida
	var t := j.terminal
	if cilindro == null:
		_ok(false, "sem cilindro, não deu para testar a montagem")
		return
	# o interior fica dentro do tubo, e o chão não fura o piso
	var no_tubo := Vector2(cilindro.interior.global_position.x - cilindro.global_position.x, cilindro.interior.global_position.z - cilindro.global_position.z).length()
	_ok(no_tubo < 0.5, "o interior do cilindro ficou a %.1f m do prédio" % no_tubo)
	var piso := cilindro.interior.to_global(Vector3(0, InteriorCilindro.PISO, 0)).y
	var chao := -INF
	for a in 7:
		for k in 5:
			var q := cilindro.interior.to_global(Vector3(lerpf(InteriorCilindro.X0, InteriorCilindro.X1, a / 6.0), 0.0, lerpf(-1.8, 1.8, k / 4.0)))
			chao = maxf(chao, TerrenoTeste.altura(q.x, q.z))
	_ok(chao < piso, "o chão fura o piso do cilindro: chão a %.2f, piso a %.2f" % [chao, piso])
	print("  cilindro em %s: piso a %.2f, o chão mais alto embaixo a %.2f" % [cilindro.global_position.snapped(Vector3.ONE * 0.01), piso, chao])
	t.abrir(cilindro)
	await _real(0.3)
	_ok(j.armadura.travado, "o robô não ficou preso no berço")
	_ok(j.armadura.global_position.distance_to(cilindro.berco().origin) < 1.0, "o robô não foi para o berço (%.1f m)" % j.armadura.global_position.distance_to(cilindro.berco().origin))
	var i := t.achar("Motor")
	_ok(i >= 0 and t.fazer(i).begins_with("pede a pesquisa"), "o motor subiu sem o projeto")
	var metal0 := pt.metal
	var vida0 := j.vida
	i = t.achar("Chassi")
	var mot := t.fazer(i) if i >= 0 else "não achei o chassi"
	_ok(mot == "" and t.instalando > 0.0, "o chassi não começou a instalar: " + mot)
	_ok(pt.metal == metal0 - int(Num.LINHA_CUSTO[0]["metal"]), "o chassi cobrou %d de metal" % (metal0 - pt.metal))
	_ok(t.fazer(t.achar("Encaixes")) == "nada", "o terminal aceitou outra instalação no meio da primeira")
	await _real(Terminal.INSTALA_REAL + 0.5)
	_ok(Montagem.nivel("chassi") == 1, "o chassi não subiu")
	_ok(is_equal_approx(Montagem.vida_max(), 145.0) and is_equal_approx(j.blindagem, 25.0), "o chassi 1 devia dar vida 145 e blindagem 25: %.0f e %.0f" % [Montagem.vida_max(), j.blindagem])
	_ok(j.vida > vida0 or is_equal_approx(j.vida, Montagem.vida_max()), "a vida não acompanhou o chassi novo")
	# a morte mais cara (doc §128, a K5): o chassi 1 encarece o corpo novo em 40 de metal e 2 s; a cópia tira uma parte
	_ok(Montagem.corpo_custo() == Num.COPIA_BASE + 40 and is_equal_approx(Montagem.corpo_tempo(), 17.0),
		"com o chassi 1 o corpo novo devia custar 90 em 17 s: %d em %.0f s" % [Montagem.corpo_custo(), Montagem.corpo_tempo()])
	var niveis0: Dictionary = Montagem.niveis.duplicate()
	var tabela: Array[String] = []
	for ch in 4:
		var fila: Array[String] = []
		for co in 4:
			Montagem.niveis["chassi"] = ch
			Montagem.niveis["copia"] = co
			fila.append(str(Montagem.corpo_custo()))
		tabela.append("/".join(fila))
	Montagem.niveis = niveis0
	_ok(tabela[0] == "50/40/30/20" and tabela[3] == "200/160/120/80", "o preço do corpo novo pelo chassi e pela cópia saiu %s" % [tabela])
	print("  o corpo novo (chassi 0 a 3, cada um com a cópia de 0 a 3): %s" % " · ".join(tabela))
	i = t.achar("Encaixes")
	mot = t.fazer(i) if i >= 0 else "não achei os encaixes"
	_ok(mot == "", "os encaixes não começaram a instalar: " + mot)
	await _real(Terminal.INSTALA_REAL + 0.5)
	_ok(Montagem.encaixes() == 3, "os encaixes deviam ir a 3: %d" % Montagem.encaixes())
	t.fechar()
	Engine.time_scale = ACELERA
	await _segundos(0.3)
	_ok(not j.armadura.travado, "o robô ficou preso no berço depois de sair")
	_ok(j.armadura.global_position.distance_to(cilindro.frente_boca()) < 2.5, "o robô não saiu pela boca do cilindro")
	print("  cilindro: chassi %d (vida %.0f, blindagem %.0f), %d encaixes, metal %d" % [Montagem.nivel("chassi"), Montagem.vida_max(), j.blindagem, Montagem.encaixes(), pt.metal])


# ---------------------------------------------------------------- a Forja

func _forja() -> void:
	var pt := j.partida
	var t := j.terminal
	forja = _por("forja", m + Vector2i(10, 7))
	if forja == null:
		return
	await _segundos(0.3)
	pt.biomassa = maxi(pt.biomassa, 200)  # o digestor já mostrou que a biomassa vem; aqui é a Forja
	t.abrir(forja)
	var metal0 := pt.metal
	var bio0 := pt.biomassa
	var i := t.achar("Lança-chamas ·")
	var mot := t.fazer(i) if i >= 0 else "não achei o item"
	_ok(mot == "" and Arsenal.fabricados.has("lanca_chamas") and Arsenal.roda.has("lanca_chamas"), "o lança-chamas não saiu na roda: " + mot)
	var c: Dictionary = Num.FORJA_ARMAS["lanca_chamas"]
	_ok(pt.metal == metal0 - int(c["metal"]) and pt.biomassa == bio0 - int(c["bio"]), "o lança-chamas cobrou errado")
	# a roda cheia (doc §92, a C8): a arma nova entra no lugar da última, e essa fica guardada
	var cheia := Arsenal.roda.size()
	var ultima: String = Arsenal.roda[Arsenal.roda.size() - 1]
	i = t.achar("Arco elétrico ·")
	mot = t.fazer(i) if i >= 0 else "não achei o item"
	_ok(mot == "" and Arsenal.roda.has("arco") and not Arsenal.roda.has(ultima) and Arsenal.roda.size() == cheia,
		"com a roda cheia, o arco não entrou no lugar da última (%s): %s %s" % [ultima, Arsenal.roda, mot])
	_ok(Arsenal.guardadas() == [ultima], "a que saiu não ficou guardada: %s" % [Arsenal.guardadas()])
	# pôr a guardada troca com a última de novo, sem passar dos encaixes
	i = t.achar("○ " + String(Arsenal.MODOS[ultima]["titulo"]))
	_ok(i >= 0 and t.fazer(i) == "" and Arsenal.roda.has(ultima) and not Arsenal.roda.has("arco") and Arsenal.roda.size() == cheia,
		"pôr a guardada na roda cheia não trocou com a última: %s" % [Arsenal.roda])
	i = t.achar("● Rajada")
	_ok(i >= 0 and t.fazer(i) == "" and not Arsenal.roda.has("rajada"), "a rajada não saiu da roda")
	i = t.achar("○ Arco elétrico")
	_ok(i >= 0 and t.fazer(i) == "" and Arsenal.roda.has("arco") and Arsenal.roda.size() == cheia, "o arco não entrou na roda")
	i = t.achar("Morteiro ·")
	mot = t.fazer(i) if i >= 0 else "não achei o item"
	_ok(mot == "" and Arsenal.morteiros == int(Num.FORJA_MUNICAO["morteiros"]["leva"]), "o morteiro não veio com a primeira leva: " + mot)
	i = t.achar("Morteiros +")
	mot = t.fazer(i) if i >= 0 else "não achei o item"
	_ok(mot == "" and Arsenal.morteiros == 2 * int(Num.FORJA_MUNICAO["morteiros"]["leva"]), "a munição do morteiro não veio: " + mot)
	t.fechar()
	Engine.time_scale = ACELERA
	print("  Forja: na roda %s, guardadas %s, %d morteiros, metal %d, biomassa %d" % [Arsenal.roda, Arsenal.guardadas(), Arsenal.morteiros, pt.metal, pt.biomassa])


# ---------------------------------------------------------------- as armas da massa

## Põe `nome` na roda no lugar da última arma (a bateria troca direto, sem o terminal).
func _na_roda(nome: String) -> void:
	if not Arsenal.roda.has(nome):
		if Arsenal.roda.size() >= Montagem.encaixes():
			Arsenal.roda.remove_at(Arsenal.roda.size() - 1)
		Arsenal.roda.append(nome)
	Arsenal.modo = nome


## Abaixa a mira até ela bater no chão a até `longe` m do robô. Devolve onde bate.
func _mirar_chao(longe := 20.0) -> Vector3:
	var p := Vector3.ZERO
	for k in 18:
		j.camera.pitch = -0.04 - 0.025 * k
		await get_tree().process_frame
		await get_tree().process_frame
		p = j.tiro._ponto_de_impacto()
		var d := Vector2(p.x - j.armadura.global_position.x, p.z - j.armadura.global_position.z).length()
		if d <= longe:
			break
	return p


func _armas() -> void:
	var sim: Object = j.enxame.sim
	var tiro := j.tiro
	Engine.time_scale = 1.0
	sim.limpar()
	var robo := j.base.modulo.centro() + Vector3(0, 0, 32)
	robo.y = TerrenoTeste.altura(robo.x, robo.z) + 0.2
	j.armadura.teleportar(robo, Armadura.Estado.CHAO)
	j.camera.yaw = PI  # olhando para o sul, de costas para a base
	j.camera.pitch = -0.12
	await _segundos(0.8)
	# o lança-chamas: segurando, o cone queima quem está a uns 6 m
	_na_roda("lanca_chamas")
	sim.soltar(14, _chao(6.0), 1.0, 0)
	await _segundos(0.15)
	Input.action_press("atirar")
	await _segundos(1.6)  # o guerreiro da §28 tem 8 de vida: o fogo leva quase um segundo
	Input.action_release("atirar")
	_ok(tiro.chamas_mortos > 0, "o lança-chamas não queimou nenhum inseto")
	_ok(tiro.calor_chamas > 0.0, "o lança-chamas não esquentou")
	var chamas := tiro.chamas_mortos
	sim.limpar()
	await _segundos(0.6)
	# o arco elétrico: o raio pega o primeiro e pula
	_na_roda("arco")
	var alvo := await _mirar_chao()
	var d_arco := Vector2(alvo.x - robo.x, alvo.z - robo.z).length()
	sim.soltar(20, alvo, 3.0, 0)
	await _segundos(0.2)
	await _apertar("atirar")
	await _segundos(0.3)
	_ok(tiro.arcos > 0 and tiro.arco_saltos >= 2, "o arco não pulou de inseto em inseto (%d raios, %d tocados, mira a %.0f m)" % [tiro.arcos, tiro.arco_saltos, d_arco])
	sim.limpar()
	await _segundos(0.6)
	# o morteiro: o estouro grande onde a mira bate
	_na_roda("morteiro")
	alvo = await _mirar_chao()
	var mortos0 := tiro.insetos_mortos
	var n0 := Arsenal.morteiros
	sim.soltar(20, alvo, 3.0, 0)
	await _segundos(0.2)
	await _apertar("atirar")
	await _segundos(1.8)
	_ok(tiro.morteiros_lancados == 1 and Arsenal.morteiros == n0 - 1, "o morteiro não saiu (lançados %d, sobram %d de %d)" % [tiro.morteiros_lancados, Arsenal.morteiros, n0])
	_ok(tiro.insetos_mortos > mortos0, "o estouro do morteiro não matou ninguém")
	print("  armas: lança-chamas %d mortos; arco %d tocados num raio (mira a %.0f m); morteiro %d mortos" % [chamas, tiro.arco_saltos, d_arco, tiro.insetos_mortos - mortos0])
	sim.limpar()
	j.camera.pitch = -0.12


# ---------------------------------------------------------------- o ácido

func _acido() -> void:
	var sim: Object = j.enxame.sim
	Engine.time_scale = 1.0
	sim.limpar()
	await _segundos(0.3)
	var bmax := Montagem.blindagem_max()
	var vmax := Montagem.vida_max()
	j.blindagem = bmax
	j.vida = vmax
	j.enxame.dano_robo = 10.0
	j.enxame.acido_robo = 10.0
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(is_equal_approx(j.blindagem, bmax - 10.0 * Num.ACIDO_BLINDAGEM) and is_equal_approx(j.vida, vmax),
		"10 de ácido deviam comer 20 de blindagem e nada da vida: blindagem %.1f, vida %.1f" % [j.blindagem, j.vida])
	j.enxame.dano_robo = 10.0
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(is_equal_approx(j.blindagem, 0.0) and is_equal_approx(j.vida, vmax - 5.0),
		"10 de mordida com 5 de blindagem deviam passar 5 para a vida: blindagem %.1f, vida %.1f" % [j.blindagem, j.vida])
	# cuspidores de verdade, a 14 m
	j.blindagem = bmax
	j.vida = vmax
	var acido0 := j.acido_total
	var gorgolejos0 := j.enxame.avisos_cuspe
	sim.soltar(6, _chao(14.0), 2.0, 4)
	var ok := await _ate(func() -> bool: return j.acido_total > acido0, 15.0)
	_ok(ok, "nenhum cuspe de ácido acertou o robô em 15 s")
	# o gorgolejo antes do cuspe (doc §116, a I2)
	_ok(j.enxame.avisos_cuspe > gorgolejos0 and Som.contagem.has("cuspidor_gorgolejo"), "o cuspidor cuspiu sem gorgolejar antes")
	_ok(j.blindagem < bmax, "o ácido não comeu a blindagem")
	print("  ácido: %.1f de dano de ácido, blindagem %.0f de %.0f, vida %.0f; %d gorgolejos antes dos cuspes" % [j.acido_total - acido0, j.blindagem, bmax, j.vida, j.enxame.avisos_cuspe - gorgolejos0])
	sim.limpar()


# ---------------------------------------------------------------- o marco e o estágio 2

func _marco() -> void:
	var pt := j.partida
	var pq := pt.pesquisa
	var sim: Object = j.enxame.sim
	Engine.time_scale = ACELERA
	pt.dados = maxi(pt.dados, int(Num.MARCO["dados"]))
	var falta := pq.falta_marco(pt.dados, true)
	_ok(falta == "", "o marco ainda pede: " + falta)
	var mot := pt.transmitir("marco")
	_ok(mot == "", "o marco não foi: " + mot)
	var ok := await _ate(func() -> bool: return pt.estagio == 2, float(Num.MARCO["tempo"]) * 1.5)
	_ok(ok and pq.marco_feito and pt.ciclo_estagio == pt.ciclo, "o marco não subiu o estágio")
	_ok(int(Som.contagem.get("vinheta_estagio", 0)) >= 1, "a vinheta do estágio não tocou")  # doc §117
	var mix := Num.mistura(pt.ciclo, pt.estagio, pt.ciclo_estagio, Num.pressao(pt.ruido))
	_ok(mix[3] > 0 and mix[4] > 0, "a horda do estágio 2 não tem couraçado e cuspidor: %s" % [mix])
	pt.antecipar()
	ok = await _ate(func() -> bool: return pt.fase == Partida.Fase.HORDA, 60.0)
	_ok(ok, "a horda não veio depois da sirene")
	var maior := [0, 0, 0, 0, 0, 0, 0]
	# a primeira onda leva todas as espécies; ela sai das bocas do ninho aos poucos (doc §37), então espera a saída toda
	while pt.fase == Partida.Fase.HORDA and pt.tempo < Num.SAIDA_TEMPO + 4.0:
		for e in 7:
			maior[e] = maxi(maior[e], int(sim.vivos_especie(e)))
		await get_tree().process_frame
	_ok(maior[3] > 0 and maior[4] > 0, "nenhum couraçado ou cuspidor na horda do estágio 2 (%s)" % [maior])
	var esperado := 0
	for n in Num.mistura(pt.ciclo, 2, pt.ciclo_estagio, pt.pressao):
		esperado += n
	_ok(pt.horda_total == esperado, "a horda do estágio 2 tem %d, devia ter %d" % [pt.horda_total, esperado])
	var mix2 := Num.mistura(pt.ciclo, 2, pt.ciclo_estagio, pt.pressao)
	_ok(maior[5] > 0 and (maior[6] > 0) == (mix2[6] > 0), "os comuns da §29 não vieram como a mistura manda: vivos %s, mistura %s" % [maior, mix2])
	var ciclo0 := pt.ciclo
	var dados0 := pt.dados
	print("  estágio 2: horda de %d (pressão %.2f), máximo vivo por espécie %s" % [pt.horda_total, pt.pressao, maior])
	sim.limpar()  # a bateria vence a horda na hora
	ok = await _ate(func() -> bool: return pt.fase == Partida.Fase.CALMA, 10.0)
	var premio := Num.DADOS_HORDA + Num.DADOS_HORDA_CICLO * ciclo0
	_ok(ok and pt.ciclo == ciclo0 + 1 and pt.dados == dados0 + premio, "vencer a horda devia dar %d dados e fechar o ciclo (dados %d → %d)" % [premio, dados0, pt.dados])
	pt.tempo = 99999.0


# ---------------------------------------------------------------- a volta da derrota

func _volta() -> void:
	var pt := j.partida
	var b := j.base
	# o retrato é o do começo desta calma; muda tudo depois dele e perde
	var chassi := Montagem.nivel("chassi")
	var morteiros := Arsenal.morteiros
	var roda := Arsenal.roda.duplicate()
	var predios := b.predios.size()
	var abertos := pt.pesquisa.abertos.size()
	Montagem.subir("chassi")
	j.aplicar_montagem()
	Arsenal.fabricados.append("duplo")
	Arsenal.morteiros = 0
	pt.pesquisa.lugares.append(5)
	pt.perder("a bateria derrubou a base")
	await _segundos(1.0)
	j.tentar_de_novo()
	await _segundos(1.0)
	_ok(pt.fase == Partida.Fase.CALMA and pt.estagio == 2 and pt.pesquisa.marco_feito, "a volta perdeu o estágio 2")
	_ok(Montagem.nivel("chassi") == chassi and is_equal_approx(Montagem.vida_max(), float(Num.CHASSI_VIDA[chassi])), "a volta não devolveu o chassi do começo da calma (%d, era %d)" % [Montagem.nivel("chassi"), chassi])
	_ok(not Arsenal.fabricados.has("duplo") and Arsenal.morteiros == morteiros and Arsenal.roda == roda, "a volta não devolveu o arsenal (morteiros %d, era %d; roda %s)" % [Arsenal.morteiros, morteiros, Arsenal.roda])
	_ok(not pt.pesquisa.lugares.has(5) and not bool(j.planeta.lugares[5]["lido"]), "a volta não devolveu os lugares lidos")
	_ok(pt.pesquisa.abertos.size() == abertos, "a volta mudou os projetos abertos")
	_ok(b.predios.size() == predios, "a volta refez %d prédios, eram %d" % [b.predios.size(), predios])
	var cil := b.prontos("cilindro")
	_ok(cil.size() == 1 and cil[0].interior != null, "o cilindro refeito veio sem o interior")
	_ok(not j.morto and j.vida <= Montagem.vida_max() + 0.01, "o corpo da volta passou da vida do chassi")
	await _segundos(1.0)
	_ok(b.prontos("digestor").size() == 1 and b.prontos("forja").size() == 1 and b.prontos("geotermico").size() == 1, "a volta não refez os prédios novos")
	print("  volta: chassi %d, %d morteiros, %d prédios, estágio %d" % [Montagem.nivel("chassi"), Arsenal.morteiros, b.predios.size(), pt.estagio])


# ---------------------------------------------------------------- as fotos

## As fotos da Etapa 2, sobre a base da Etapa 1 com os prédios novos em volta.
func fotografar(jogo: Jogo) -> void:
	j = jogo
	m = j.base.cel(j.base.modulo.centro())
	var tj := TesteJogo.new()
	add_child(tj)
	tj.montar_base(j)
	var pt := j.partida
	var sim: Object = j.enxame.sim
	pt.metal = 5000
	pt.tempo = 99999.0
	pt.biomassa = 300
	pt.dados = 140
	for nome: String in Num.PROJETOS_ORDEM:
		if not pt.pesquisa.abertos.has(nome):
			pt.pesquisa.abertos.append(nome)
	antena = _por("antena", m + Vector2i(-17, -8))
	cilindro = _por("cilindro", m + Vector2i(16, -9))
	forja = _por("forja", m + Vector2i(17, 4))
	digestor = _por("digestor", m + Vector2i(-17, 5))
	_por("painel", m + Vector2i(-6, -17))
	_por("painel", m + Vector2i(3, -17))
	_por("poste", m + Vector2i(-26, -12))
	var f: Dictionary = j.base.fissuras[0]  # a de (-46, -30)
	var g := j.base.colocar("geotermico", f["cel"], Vector2i(2, 2))
	if g:
		g.avancar(10000.0)
	Engine.time_scale = 1.0
	await _segundos(1.0)

	# a visão do drone: a base nova com os anéis da rede
	j.drone.abrir()
	j.drone.usando_mouse = false
	j.drone.escolha = VistaDrone.OPCOES.find("poste")
	j.drone.yaw = PI * 0.85
	j.drone.dist = 95.0
	j.drone.foco = j.base.modulo.centro() + Vector3(-8, 0, -4)
	for i in 40:
		await get_tree().process_frame
	await j.foto("etapa2_drone")
	# o mapa do planeta (doc §108): um passeio do robô em espiral, três hordas e a marca (que fica na bússola das
	# fotos seguintes)
	for k in 24:
		var a := k * 0.4
		j.mapa_planeta.ver(Vector3(cos(a), 0.0, sin(a)) * (60.0 + k * 9.0))
	for a: float in [0.6, 2.4, -1.2]:
		j.mapa_planeta.horda(a)
	j.mapa_planeta.marca = Vector3(140, 0, -90)
	j.drone.abrir_mapa()
	j.drone.mapa.usando_mouse = false
	j.drone.mapa.cursor = j.base.jazidas[0]["pos"] as Vector3
	for i in 10:
		await get_tree().process_frame
	await j.foto("etapa2_mapa")
	j.drone.mapa.fechar()
	j.drone.fechar()
	Engine.time_scale = 1.0

	# a antena: o terminal com os relatórios e os projetos, transmitindo
	pt.pesquisa.abertos.clear()
	pt.pesquisa.abertos.append_array(["digestor", "lanca_chamas"])  # o lança-chamas tranca o arco (doc §126)
	pt.pesquisa.creditos = 2
	pt.pesquisa.enviados = 3
	pt.antena_fator = 1.0
	pt.transmitir("relatorio")
	pt.pesquisa.transmissao = 0.4
	_frente_de(antena, 7.0)
	for i in 30:
		await get_tree().process_frame
	j.terminal.abrir(antena)
	for i in 20:
		await get_tree().process_frame
	await j.foto("etapa2_antena")
	j.terminal.fechar()
	for nome: String in Num.PROJETOS_ORDEM:
		if not pt.pesquisa.abertos.has(nome):
			pt.pesquisa.abertos.append(nome)

	# o cilindro por dentro, no meio de uma instalação
	j.terminal.abrir(cilindro)
	for i in 20:
		await get_tree().process_frame
	await j.foto("etapa2_cilindro")
	j.terminal.fazer(j.terminal.achar("Chassi"))
	await _real(Terminal.INSTALA_REAL * 0.45)
	await j.foto("etapa2_cilindro_instalando")
	await _real(Terminal.INSTALA_REAL * 0.7)
	j.terminal.fechar()

	# a Forja: o terminal com as armas da massa
	_frente_de(forja, 7.0)
	for i in 30:
		await get_tree().process_frame
	j.terminal.abrir(forja)
	j.terminal.fazer(j.terminal.achar("Lança-chamas ·"))
	for i in 20:
		await get_tree().process_frame
	await j.foto("etapa2_forja")
	j.terminal.fazer(j.terminal.achar("Arco elétrico ·"))
	j.terminal.fazer(j.terminal.achar("Morteiro ·"))
	j.terminal.fechar()
	Engine.time_scale = 1.0
	# a roda aberta, com as fabricadas que não couberam escritas embaixo (doc §92)
	Input.action_press("roda")
	j.roda._abrir()
	for i in 8:
		await get_tree().process_frame
	await j.foto("etapa2_roda")
	Input.action_release("roda")
	await get_tree().process_frame
	await get_tree().process_frame
	Engine.time_scale = 1.0
	# a pausa útil (doc §94): o que fazer agora e os botões
	j.pausa.abrir()
	for i in 6:
		await get_tree().process_frame
	await j.foto("etapa2_pausa")
	j.pausa.fechar()
	await get_tree().process_frame

	# as armas, fora do muro, para o sul
	var robo := j.base.modulo.centro() + Vector3(4, 0, 40)
	robo.y = TerrenoTeste.altura(robo.x, robo.z) + 0.2
	j.armadura.teleportar(robo, Armadura.Estado.CHAO)
	j.camera.yaw = PI + 0.25
	j.camera.pitch = -0.1
	await _segundos(0.8)
	Arsenal.roda = ["pistola", "lanca_chamas", "arco", "morteiro"]
	Arsenal.modo = "lanca_chamas"
	sim.soltar(30, _chao(9.0), 3.0, 0)
	await _segundos(0.4)
	Input.action_press("atirar")
	await _segundos(0.45)
	await j.foto("etapa2_chamas")
	Input.action_release("atirar")
	sim.limpar()
	await _segundos(0.8)
	Arsenal.modo = "arco"
	var alvo := await _mirar_chao(18.0)
	sim.soltar(26, alvo, 4.0, 0)
	await _segundos(0.35)
	Input.action_press("atirar")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("atirar")
	await get_tree().process_frame
	await j.foto("etapa2_arco")
	sim.limpar()
	await _segundos(1.6)
	Arsenal.modo = "morteiro"
	alvo = await _mirar_chao(24.0)
	sim.soltar(40, alvo, 4.0, 0)
	await _segundos(0.3)
	await _apertar("atirar")
	await _segundos(1.25)
	await j.foto("etapa2_morteiro")
	sim.limpar()

	# o estágio 2: couraçados e cuspidores vindo, o ácido no ar
	j.camera.pitch = -0.08
	await _segundos(0.5)
	sim.soltar(12, _chao(22.0, -4.0), 3.0, 3)
	sim.soltar(10, _chao(26.0, 5.0), 3.0, 4)
	sim.soltar(20, _chao(30.0), 5.0, 0)
	j.vida = 9999.0
	await _segundos(3.2)
	var caminho: String = await j.foto("etapa2_estagio2")
	j.fechar(0 if caminho != "" else 1)


## O robô a `dist` m do prédio, do lado do módulo, olhando para ele.
func _frente_de(p: Predio, dist: float) -> void:
	if p == null:
		return
	var c := p.centro()
	var dir := j.base.modulo.centro() - c
	dir.y = 0.0
	dir = dir.normalized()
	var pos := c + dir * dist
	pos.y = TerrenoTeste.altura(pos.x, pos.z) + 0.2
	j.armadura.teleportar(pos, Armadura.Estado.CHAO)
	var olhar := c - pos
	j.camera.yaw = atan2(-olhar.x, -olhar.z)
	j.camera.pitch = -0.15
