class_name TesteTropa
extends Node
## A bateria da Etapa 3 (`--teste-tropa`, sem janela; doc §41). Na base da bateria da Etapa 1 (o muro com o portão,
## as torres), com o tempo acelerado, confere em ordem:
##   a fábrica (o terminal, pagar, o teto contando a fila, tirar da fila devolve, a pesquisa que tranca tipo);
##   a produção (o robô sai pela porta e vai para a ordem "voltar à base");
##   as ordens rápidas (seguir o robô, segurar aqui), marcar ("ataquem aqui") e as da visão do drone (defender um
##   prédio, voltar à base); o prédio defendido que cai;
##   a luta: atirador, chama, pesado e antiaéreo matando insetos de verdade; a tropa como presa (é mordida);
##   o reparador (solda um prédio pagando metal e cura a tropa);
##   o robô caído (some), o portão que abre para a tropa, o save (o retrato e a volta da derrota);
##   uma horda de verdade com a tropa em volta da base.
## No fim: "TROPA OK" (código 0) ou a lista do que falhou (código 1).

const ACELERA := 4.0

var j: Jogo
var tropa: Tropa
var fab: Predio
var fab2: Predio
var m := Vector2i.ZERO
var _falhas: Array[String] = []


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
		print("  FALHOU: " + falha)


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


func _ate(cond: Callable, limite: float) -> bool:
	var t := 0.0
	while t < limite:
		if cond.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return bool(cond.call())


func _apertar(acao: String) -> void:
	var ev := InputEventAction.new()
	ev.action = acao
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var solta := InputEventAction.new()
	solta.action = acao
	solta.pressed = false
	Input.parse_input_event(solta)
	await get_tree().process_frame


func _lugar(tipo: String, tam: Vector2i, perto: Vector2i) -> Vector2i:
	for r in 12:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := perto + Vector2i(dx, dy)
				if j.base.cabe(tipo, c, tam) == "":
					return c
	return Vector2i(-1, -1)


func _por(tipo: String, perto: Vector2i) -> Predio:
	var tam: Vector2i = Num.PREDIOS[tipo]["tam"]
	var c := _lugar(tipo, tam, perto)
	if c.x < 0:
		_ok(false, "não achei lugar para %s perto de %s" % [tipo, perto])
		return null
	var p := j.base.colocar(tipo, c, tam)
	if p == null:
		_ok(false, "não deu para pôr %s em %s" % [tipo, c])
		return null
	p.avancar(10000.0)
	return p


func _robo_em(p: Vector3, yaw := PI) -> void:
	p.y = TerrenoTeste.altura(p.x, p.z) + 0.2
	j.armadura.teleportar(p, Armadura.Estado.CHAO)
	j.camera.yaw = yaw
	j.camera.pitch = -0.1


func _mortos() -> int:
	var n := 0
	for s in tropa.soldados:
		if is_instance_valid(s):
			n += s.mortos
	return n


func _do_tipo(t: String) -> Soldado:
	for s in tropa.vivos():
		if s.tipo == t:
			return s
	return null


## Todos os vivos a até `r` de `p`?
func _todos_perto(p: Vector3, r: float) -> bool:
	for s in tropa.vivos():
		if Vector2(s.global_position.x - p.x, s.global_position.z - p.z).length() > r:
			return false
	return not tropa.vivos().is_empty()


func _longe_max(p: Vector3) -> float:
	var d := 0.0
	for s in tropa.vivos():
		d = maxf(d, Vector2(s.global_position.x - p.x, s.global_position.z - p.z).length())
	return d


func rodar(jogo: Jogo) -> void:
	j = jogo
	tropa = j.tropa
	var tj := TesteJogo.new()
	add_child(tj)
	tj.montar_base(j)
	m = j.base.cel(j.base.modulo.centro())
	j.partida.metal = 5000
	j.partida.biomassa = 300
	j.partida.tempo = 99999.0  # a calma fica até a bateria chamar a horda
	Engine.time_scale = ACELERA
	await _segundos(1.0)
	print("TESTE TROPA")
	await _fabrica()
	await _producao()
	await _ordens()
	await _luta()
	await _reparador()
	await _queda()
	await _save()
	await _horda()
	Engine.time_scale = 1.0
	if _falhas.is_empty():
		print("TROPA OK (%d feitos, %d caídos, %d insetos mortos pela tropa, %d ordens)" % [tropa.feitos, tropa.caidos, _mortos(), tropa.ordens])
		j.fechar(0)
	else:
		print("TROPA FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			print("  - " + f)
		j.fechar(1)


# ---------------------------------------------------------------- a fábrica

func _fabrica() -> void:
	fab = _por("fabrica", m + Vector2i(1, 6))
	fab2 = _por("fabrica", m + Vector2i(-6, 6))
	if fab == null or fab2 == null:
		return
	await _segundos(0.5)
	_ok(fab.pronto and fab.fator > 0.0, "a fábrica não ficou pronta com energia (fator %.2f)" % fab.fator)
	# o robô na porta: o triângulo / E abre a fábrica
	_robo_em(fab.porta_fabrica(2.0))
	await _segundos(0.4)
	_ok(j.perto_uso == fab, "o robô na porta da fábrica não pode usá-la (perto_uso %s)" % [j.perto_uso])
	j.terminal.abrir(fab)
	await get_tree().process_frame
	var metal0 := j.partida.metal
	var i := j.terminal.achar("Atirador")
	_ok(i >= 0, "a fábrica não lista o atirador")
	_ok(j.terminal.fazer(i) == "", "não deu para pôr um atirador na fila")
	_ok(fab.fila.size() == 1 and j.partida.metal == metal0 - int(Num.TROPA["atirador"]["metal"]), "o atirador não foi para a fila pago (fila %d, metal %d de %d)" % [fab.fila.size(), j.partida.metal, metal0])
	# o chama e o antiaéreo pedem pesquisa
	_ok(tropa.cabe("chama") != "" and tropa.cabe("antiaereo") != "", "o chama e o antiaéreo deviam pedir pesquisa")
	_ok(j.terminal.fazer(j.terminal.achar("Chama")) != "", "a fábrica aceitou um chama sem a pesquisa")
	# tirar da fila devolve tudo
	var antes := j.partida.metal
	_ok(j.terminal.fazer(j.terminal.achar("Tirar da fila")) == "" and fab.fila.is_empty() and j.partida.metal == antes + int(Num.TROPA["atirador"]["metal"]),
		"tirar da fila não devolveu o metal (fila %d, metal %d)" % [fab.fila.size(), j.partida.metal])
	j.terminal.fechar()
	# o teto conta a fila: 5 numa fábrica, 3 na outra, e o 9º não cabe
	for k in 5:
		_ok(tropa.pedir(fab, "atirador") == "", "a fábrica 1 não aceitou o %dº" % (k + 1))
	_ok(tropa.pedir(fab, "atirador") != "", "a fila da fábrica passou de %d" % Num.TROPA_FILA)
	for k in 3:
		_ok(tropa.pedir(fab2, ["pesado", "reparador", "atirador"][k]) == "", "a fábrica 2 não aceitou o %dº" % (k + 1))
	var cheio := tropa.pedir(fab2, "atirador")
	_ok(cheio.begins_with("a tropa está cheia"), "o 9º robô devia esbarrar no teto de 8: '%s'" % cheio)
	print("  fábrica: fila %d + %d, teto %d ('%s')" % [fab.fila.size(), fab2.fila.size(), tropa.teto(), cheio])


# ---------------------------------------------------------------- a produção

func _producao() -> void:
	if fab == null:
		return
	var ok := await _ate(func() -> bool: return tropa.vivos().size() >= 1, Num.TROPA["atirador"]["tempo"] + 3.0)
	_ok(ok, "a fábrica não fez o primeiro robô em %d s" % int(Num.TROPA["atirador"]["tempo"] + 3.0))
	if not ok:
		return
	var s := tropa.vivos()[0]
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(s.presa_ativa and j.enxame.presas.has(s), "o robô da tropa não virou presa do enxame")
	# sai pela porta e vai para o posto dele na frente do módulo (a ordem do começo)
	var base_p := tropa.ponto
	# o trote (doc §135): andando, os pés sobem; o corpo é o de quatro patas
	_ok(s.visual is TropaPatas and s.visual.patas.size() == 4, "o robô da tropa não tem o corpo de quatro patas")
	var subiu := [0.0]
	var amostra := func() -> void:
		if is_instance_valid(s):
			subiu[0] = maxf(subiu[0], _pe_fora(s.visual, true))
	get_tree().process_frame.connect(amostra)
	ok = await _ate(func() -> bool: return s.andou > 2.0 and Vector2(s.global_position.x - s.posto.x, s.global_position.z - s.posto.z).length() < 1.0, 25.0)
	get_tree().process_frame.disconnect(amostra)
	_ok(ok, "o primeiro robô não chegou ao posto na frente do módulo (andou %.1f m, a %.1f m do posto)" % [s.andou, Vector2(s.global_position.x - s.posto.x, s.global_position.z - s.posto.z).length()])
	_ok(subiu[0] > 0.03, "andando, as patas do robô não subiram (%.3f m)" % subiu[0])
	await _segundos(1.5)
	var fora := _pe_fora(s.visual, false)
	_ok(fora < 0.1, "parado no posto, um pé ficou %.2f m fora do chão" % fora)
	print("  trote: os pés subiram até %.2f m andando; parado, o mais longe do chão a %.3f m" % [subiu[0], fora])
	_ok(Vector2(s.posto.x - base_p.x, s.posto.z - base_p.z).length() < 6.0, "o posto do primeiro robô não fica na frente do módulo")
	# o resto da fila sai (o pesado leva 24 s)
	ok = await _ate(func() -> bool: return tropa.vivos().size() >= 8, 75.0)
	_ok(ok, "a fila não acabou: %d vivos, %d na fila" % [tropa.vivos().size(), tropa.na_fila()])
	_ok(fab.feitos + fab2.feitos == tropa.feitos, "a conta das fábricas não bate com a da tropa")
	print("  produção: %d robôs, o primeiro andou %.0f m, todos a até %.1f m da frente do módulo" % [tropa.vivos().size(), s.andou, _longe_max(base_p)])


## O pé mais longe do chão (só para cima, com `acima`), em metros: o tornozelo fica a 0,09 m (vezes o tamanho).
func _pe_fora(v: TropaPatas, acima: bool) -> float:
	var m := 0.0
	for p: TropaPatas.Pata in v.patas:
		var q := p.pe.global_position
		var d := q.y - TropaPatas.TORNOZELO * v.k - v._chao(q.x, q.z)
		m = maxf(m, d if acima else absf(d))
	return m


# ---------------------------------------------------------------- as ordens

func _ordens() -> void:
	if tropa.vivos().is_empty():
		return
	var c := j.base.modulo.centro()
	# seguir o robô (a seta para cima / Z), fora do muro: a tropa passa pelo portão
	_robo_em(c + Vector3(0, 0, 36), PI)
	await _segundos(0.2)
	await _apertar("ordem_seguir")
	_ok(tropa.ordem == Tropa.Ordem.SEGUIR, "a seta para cima não mandou seguir (ordem %d)" % tropa.ordem)
	var robo := j.armadura.global_position
	var ok := await _ate(func() -> bool: return _todos_perto(robo, 10.0), 30.0)
	_ok(ok, "a tropa não chegou perto do robô fora do muro (o mais longe a %.1f m)" % _longe_max(robo))
	# o portão abriu para ela na calma (sempre aberto na calma); na horda, só com a tropa perto
	for p in j.base.prontos("portao"):
		_ok(tropa.perto_de(p.centro(), 40.0), "a tropa não passou perto do portão")
	print("  seguir: todos a até %.1f m do robô" % _longe_max(robo))
	# parado, a câmera girando: a tropa fica onde está (doc §53: antes ela dava a volta no robô a cada giro).
	# Antes de girar, cada um chega ao posto (os 10 m de cima ainda são o caminho).
	ok = await _ate(func() -> bool:
		for s in tropa.vivos():
			if Vector2(s.global_position.x - s.posto.x, s.global_position.z - s.posto.z).length() > 1.2:
				return false
		return true, 20.0)
	_ok(ok, "a tropa seguindo não parou nos postos atrás do robô")
	await _segundos(1.0)
	var onde_antes: Array[Vector3] = []
	for s in tropa.vivos():
		onde_antes.append(s.global_position)
	var refeitos := tropa.distribuicoes
	for k in 6:
		j.camera.yaw = wrapf(j.camera.yaw + 1.4, -PI, PI)
		await _segundos(0.5)
	var andou := 0.0
	var vivos_agora := tropa.vivos()
	for k in mini(onde_antes.size(), vivos_agora.size()):
		andou = maxf(andou, Vector2(vivos_agora[k].global_position.x - onde_antes[k].x, vivos_agora[k].global_position.z - onde_antes[k].z).length())
	_ok(tropa.distribuicoes == refeitos and andou < 1.5, "girando a câmera parado, a tropa se mexeu (%.1f m, %d postos refeitos)" % [andou, tropa.distribuicoes - refeitos])
	print("  seguir: a câmera girou 6 vezes com o robô parado e a tropa andou no máximo %.1f m" % andou)
	# o robô anda mais 20 m e ela vai atrás
	_robo_em(c + Vector3(18, 0, 46), PI)
	robo = j.armadura.global_position
	ok = await _ate(func() -> bool: return _todos_perto(robo, 10.0), 20.0)
	_ok(ok, "a tropa não acompanhou o robô (o mais longe a %.1f m)" % _longe_max(robo))
	# segurar aqui (a seta para a esquerda / B)
	await _apertar("ordem_segurar")
	_ok(tropa.ordem == Tropa.Ordem.SEGURAR and tropa.ponto.distance_to(robo) < 3.0, "a seta para a esquerda não mandou segurar onde o robô está")
	_robo_em(c + Vector3(-10, 0, 40), PI)
	await _segundos(6.0)
	_ok(_todos_perto(robo, 8.0), "segurando, a tropa saiu do ponto atrás do robô (o mais longe a %.1f m)" % _longe_max(robo))
	# marcar: "ataquem aqui"
	var marca := c + Vector3(-12, 0, 52)
	marca.y = TerrenoTeste.altura(marca.x, marca.z)
	j.armadura.marcador = marca
	j.armadura.tem_marcador = true
	await _segundos(0.3)
	_ok(tropa.ordem == Tropa.Ordem.SEGURAR and tropa.ponto.distance_to(marca) < 0.5, "marcar com a tropa perto não mandou a tropa para a marca")
	ok = await _ate(func() -> bool: return _todos_perto(marca, 8.0), 20.0)
	_ok(ok, "a tropa não foi para a marca (o mais longe a %.1f m)" % _longe_max(marca))
	j.armadura.tem_marcador = false
	# a visão do drone: defender um prédio (a torre do sudeste), depois voltar à base
	var torre: Predio = null
	for p in j.base.prontos("torre"):
		if torre == null or p.centro().distance_to(c + Vector3(16, 0, 16)) < torre.centro().distance_to(c + Vector3(16, 0, 16)):
			torre = p
	j.drone.abrir()
	j.drone._escolher(VistaDrone.OPCOES.find("tropa"))
	j.drone.foco = torre.centro()
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(j.drone.em_cima == torre, "a vista do drone não achou a torre sob o cursor")
	j.drone._apertar()
	_ok(tropa.ordem == Tropa.Ordem.DEFENDER and tropa.predio == torre, "o clique na torre com a carta Tropa não mandou defender")
	j.drone.fechar()
	Engine.time_scale = ACELERA
	var tc := torre.centro()
	ok = await _ate(func() -> bool: return _todos_perto(tc, 9.0), 30.0)
	_ok(ok, "a tropa não chegou à torre defendida (o mais longe a %.1f m)" % _longe_max(tc))
	var dentro := 0
	for s in tropa.vivos():
		if j.base.predio_em(j.base.cel(s.global_position)) != null:
			dentro += 1
	_ok(dentro == 0, "%d robôs da tropa pararam dentro de um prédio" % dentro)
	print("  defender: todos a até %.1f m da torre" % _longe_max(tc))
	# os postos de guarda pela visão do drone (doc §114): dois robôs escolhidos no clique, o posto marcado no chão
	var vivos_g := tropa.vivos()
	if vivos_g.size() >= 2:
		var ga := vivos_g[0]
		var gb := vivos_g[1]
		j.drone.abrir()
		j.drone._escolher(VistaDrone.OPCOES.find("tropa"))
		for s: Soldado in [ga, gb]:
			j.drone.foco = s.global_position
			await get_tree().process_frame
			await get_tree().process_frame
			_ok(j.drone.soldado_cursor == s, "a vista do drone não achou o robô da tropa sob o cursor")
			j.drone._apertar()
		_ok(j.drone.escolhidos.size() == 2, "o clique nos dois robôs não escolheu os dois (%d)" % j.drone.escolhidos.size())
		var guarda_em := j.base.livre_perto(tc + (c - tc).normalized() * 12.0)
		j.drone.foco = guarda_em
		await get_tree().process_frame
		await get_tree().process_frame
		j.drone._apertar()
		_ok(tropa.de_guarda() == 2 and j.drone.escolhidos.is_empty(), "o clique no chão não pôs os dois de guarda (%d)" % tropa.de_guarda())
		_ok(tropa.ordem == Tropa.Ordem.DEFENDER, "os postos de guarda mudaram a ordem da tropa")
		j.drone.fechar()
		Engine.time_scale = ACELERA
		ok = await _ate(func() -> bool: return ga.global_position.distance_to(ga.guarda) < 2.5 and gb.global_position.distance_to(gb.guarda) < 2.5, 25.0)
		_ok(ok, "os dois robôs não chegaram aos postos de guarda (a %.1f e %.1f m)" % [ga.global_position.distance_to(ga.guarda), gb.global_position.distance_to(gb.guarda)])
		var no_resto := 0
		for s in tropa.vivos():
			if not s.guarda.is_finite() and s.global_position.distance_to(tc) < 9.0:
				no_resto += 1
		_ok(no_resto == tropa.vivos().size() - 2, "os outros saíram da torre (%d de %d perto dela)" % [no_resto, tropa.vivos().size() - 2])
		# o save guarda os postos
		tropa.restaurar(tropa.retrato())
		_ok(tropa.de_guarda() == 2, "o save perdeu os postos de guarda (%d)" % tropa.de_guarda())
		# soltar a guarda de um: escolher e X
		var g1: Soldado = null
		for s in tropa.vivos():
			if s.guarda.is_finite():
				g1 = s
				break
		j.drone.abrir()
		j.drone._escolher(VistaDrone.OPCOES.find("tropa"))
		j.drone.foco = g1.global_position
		await get_tree().process_frame
		await get_tree().process_frame
		j.drone._apertar()
		j.drone._alternar_reciclar()
		_ok(tropa.de_guarda() == 1 and j.drone.tipo() == "tropa", "o X com um robô escolhido não soltou a guarda dele (%d de guarda)" % tropa.de_guarda())
		j.drone.fechar()
		print("  guarda: dois postos marcados pelo drone, guardados no save, um solto pelo X")
	# voltar à base, pela vista do drone (V / seta para baixo)
	j.drone.abrir()
	j.drone._escolher(VistaDrone.OPCOES.find("tropa"))
	j.drone._ordem(Tropa.Ordem.BASE)
	j.drone.fechar()
	Engine.time_scale = ACELERA
	_ok(tropa.ordem == Tropa.Ordem.BASE, "a vista do drone não mandou voltar à base")
	_ok(tropa.de_guarda() == 0, "a ordem de voltar à base não soltou os postos de guarda (%d)" % tropa.de_guarda())
	var pb := tropa.ponto
	ok = await _ate(func() -> bool: return _todos_perto(pb, 8.0), 25.0)
	_ok(ok, "a tropa não voltou à base (o mais longe a %.1f m)" % _longe_max(pb))


# ---------------------------------------------------------------- a luta

func _luta() -> void:
	var sim: Object = j.enxame.sim
	var c := j.base.modulo.centro()
	var pq := j.partida.pesquisa
	for nome in ["lanca_chamas", "antiaereo", "comando"]:
		if not pq.abertos.has(nome):
			pq.abertos.append(nome)
	_ok(tropa.teto() == int(Num.TROPA_TETO[1]), "o projeto Comando não subiu o teto (%d)" % tropa.teto())
	# um de cada tipo novo, direto da fábrica (sem esperar a fila)
	for t in ["chama", "antiaereo", "pesado"]:
		tropa.nascer(t, fab)
	# a tropa segura um ponto fora do muro, ao sul; o robô fica longe, do outro lado
	_robo_em(c + Vector3(0, 0, -16), 0.0)
	var ponto := c + Vector3(0, 0, 44)
	ponto.y = TerrenoTeste.altura(ponto.x, ponto.z)
	tropa.mandar(Tropa.Ordem.SEGURAR, ponto)
	await _ate(func() -> bool: return _todos_perto(ponto, 9.0), 30.0)
	sim.limpar()
	await _segundos(0.3)
	var mortos0 := _mortos()
	var tiros0 := {}
	for s in tropa.vivos():
		tiros0[s] = s.tiros
	# corredores vindo do sul, a 20 m da tropa
	sim.soltar(14, ponto + Vector3(0, 0, 20), 4.0, 0)
	await _segundos(14.0)
	var por_tipo := {}
	for s in tropa.vivos():
		por_tipo[s.tipo] = int(por_tipo.get(s.tipo, 0)) + (s.tiros - int(tiros0.get(s, 0)))
	_ok(int(por_tipo.get("atirador", 0)) > 0, "os atiradores não atiraram")
	_ok(int(por_tipo.get("pesado", 0)) > 0, "o pesado não atirou")
	_ok(int(por_tipo.get("chama", 0)) > 0, "o chama não queimou")
	_ok(_mortos() > mortos0, "a tropa não matou nenhum corredor")
	var mordidos := 0
	for s in tropa.vivos():
		if s.vida < s.vida_max - 0.5:
			mordidos += 1
	print("  luta no chão: %d mortos pela tropa; tiros %s; %d mordidos; %d vivos no enxame" % [_mortos() - mortos0, por_tipo, mordidos, int(sim.vivos())])
	sim.limpar()
	await _segundos(0.5)
	# os voadores: o antiaéreo (só ele olha para cima)
	var aa := _do_tipo("antiaereo")
	_ok(aa != null, "o antiaéreo não nasceu")
	if aa:
		var m0 := aa.mortos
		var t0 := aa.tiros
		var tm0 := _mortos()
		# a 27 m: fora do alcance dos atiradores (20 m), dentro do antiaéreo (32 m); eles chegam voando
		sim.soltar(8, ponto + Vector3(0, 0, 27), 3.0, 2)
		await _segundos(12.0)
		print("  zumbidores: %d mortos pela tropa toda" % (_mortos() - tm0))
		_ok(aa.tiros > t0, "o antiaéreo não lançou míssil nos zumbidores")
		_ok(aa.mortos > m0, "os mísseis do antiaéreo não mataram nenhum zumbidor (%d lançados)" % (aa.tiros - t0))
		print("  antiaéreo: %d mísseis, %d zumbidores mortos" % [aa.tiros - t0, aa.mortos - m0])
	sim.limpar()
	await _segundos(0.5)


# ---------------------------------------------------------------- o reparador

func _reparador() -> void:
	var rep := _do_tipo("reparador")
	_ok(rep != null, "o reparador não nasceu")
	if rep == null:
		return
	var c := j.base.modulo.centro()
	for s in tropa.vivos():  # a tropa inteira, para o reparador ir ao prédio
		s.vida = s.vida_max
	# um painel ferido: a tropa defende ele; o reparador solda, pagando o conserto
	var alvo: Predio = null
	for p in j.base.prontos("painel"):
		alvo = p
	j.base.sim.definir_vida_estrutura(alvo.estr_id, alvo.vida_max * 0.4)
	await get_tree().process_frame
	await get_tree().process_frame
	var v0 := alvo.vida
	tropa.mandar(Tropa.Ordem.DEFENDER, alvo.centro(), alvo)
	var ok := await _ate(func() -> bool: return alvo.vida > v0 + 75.0, 40.0)  # 75 de vida: 1,5 de metal
	_ok(ok, "o reparador não soldou o painel (vida %.0f, era %.0f)" % [alvo.vida, v0])
	_ok(rep.metal_pago > 0, "a solda do prédio não custou metal")
	print("  reparador: painel de %.0f para %.0f (%.0f soldados, %d de metal)" % [v0, alvo.vida, rep.soldou, rep.metal_pago])
	# e cura a tropa (de graça)
	var ferido := _do_tipo("atirador")
	ferido.vida = ferido.vida_max * 0.3
	ferido._sem_mordida = 0.0
	var cur0 := rep.curou
	ok = await _ate(func() -> bool: return rep.curou > cur0 + 5.0, 20.0)
	_ok(ok, "o reparador não curou o atirador ferido (curou %.1f)" % (rep.curou - cur0))
	# o prédio defendido some (reciclado): a tropa segura o lugar
	j.base.demolir(alvo)
	await _segundos(0.3)
	_ok(tropa.ordem == Tropa.Ordem.SEGURAR, "o prédio defendido sumiu e a tropa não passou a segurar o lugar")
	# o mutirão depois da horda (doc §51): com reparador, ninguém pergunta; ele sai soldando um prédio longe da ordem
	j.base.consertar_tudo()
	var longe: Predio = null
	var dl := 0.0
	for p in j.base.predios:
		if p == j.base.modulo or not p.pronto or p.caido or p.estr_id < 0:
			continue
		var d := Vector2(p.centro().x - rep.centro.x, p.centro().z - rep.centro.z).length()
		if d > dl:
			dl = d
			longe = p
	_ok(longe != null and dl > Num.TROPA_COLEIRA + 6.0, "não há prédio longe da ordem para o mutirão (%.0f m)" % dl)
	if longe:
		j.base.sim.definir_vida_estrutura(longe.estr_id, longe.vida_max * 0.5)
		await _segundos(0.3)
		var ciclo0 := j.partida.ciclo
		j.partida.ciclo = maxi(ciclo0, 1)
		j._ao_mudar(Partida.Fase.CALMA)
		j.partida.ciclo = ciclo0
		_ok(tropa.mutirao and j.pergunta_conserto <= 0.0, "com reparador, a base ferida devia mandar ele (mutirão %s, pergunta %.1f)" % [tropa.mutirao, j.pergunta_conserto])
		var s0 := rep.soldou
		ok = await _ate(func() -> bool: return longe.vida >= longe.vida_max - 0.01, 90.0)
		_ok(ok, "o mutirão não soldou %s a %.0f m da ordem (vida %.0f/%.0f)" % [longe.nome(), dl, longe.vida, longe.vida_max])
		await _segundos(0.6)
		_ok(not tropa.mutirao, "o mutirão não acabou com a base inteira")
		print("  mutirão: o reparador foi a %s, a %.0f m da ordem, e soldou %.0f" % [longe.nome().to_lower(), dl, rep.soldou - s0])
	_robo_em(c + Vector3(0, 0, 8), PI)


# ---------------------------------------------------------------- o robô caído

func _queda() -> void:
	var s := _do_tipo("atirador")
	if s == null:
		return
	var n0 := tropa.vivos().size()
	var c0 := tropa.caidos
	s.levar_mordida(9999.0)
	_ok(s.morto and not s.presa_ativa, "o robô sem vida não caiu")
	_ok(tropa.caidos == c0 + 1 and tropa.vivos().size() == n0 - 1, "a tropa não contou o caído")
	await _segundos(0.2)
	_ok(not j.enxame.presas.has(s) or not s.presa_ativa, "o caído continuou presa")
	var w: WeakRef = weakref(s)
	var ok := await _ate(func() -> bool: return w.get_ref() == null, Num.TROPA_SOME + 3.0)
	_ok(ok, "o caído não sumiu em %d s" % int(Num.TROPA_SOME + 3.0))


# ---------------------------------------------------------------- o save

func _save() -> void:
	var n := tropa.vivos().size()
	var tipos: Array[String] = []
	for s in tropa.vivos():
		tipos.append(s.tipo)
	tipos.sort()
	# a fila de uma fábrica também
	tropa.pedir(fab2, "atirador")
	var r := tropa.retrato()
	_ok((r["soldados"] as Array).size() == n, "o retrato da tropa não tem os %d robôs" % n)
	# o começo da calma guarda o retrato; perder e voltar devolve a tropa, a ordem e a fila
	tropa.mandar(Tropa.Ordem.SEGUIR)
	j._ao_mudar(Partida.Fase.CALMA)
	var fila := fab.fila.size() + fab2.fila.size()
	var rt: Dictionary = j._retrato
	_ok(rt.has("tropa") and ((rt["tropa"] as Dictionary)["soldados"] as Array).size() == n, "o retrato da calma não guardou a tropa")
	j.partida.perder("a bateria derrubou a base")
	await _segundos(1.0)
	j.tentar_de_novo()
	await _segundos(1.0)
	var depois: Array[String] = []
	for s in tropa.vivos():
		depois.append(s.tipo)
	depois.sort()
	_ok(depois == tipos, "a volta da derrota não devolveu a tropa (%s, era %s)" % [depois, tipos])
	_ok(tropa.ordem == Tropa.Ordem.SEGUIR, "a volta não devolveu a ordem (%d)" % tropa.ordem)
	var fabs := j.base.prontos("fabrica")
	var filas := 0
	for f in fabs:
		filas += f.fila.size()
	_ok(fabs.size() == 2 and filas == fila, "a volta não devolveu as fábricas e a fila (%d fábricas, %d na fila, era %d)" % [fabs.size(), filas, fila])
	# as fábricas novas (a volta refez os prédios)
	for f in fabs:
		if f.fila.size() > 0:
			fab2 = f
		else:
			fab = f
	_ok(j.partida.fase == Partida.Fase.CALMA, "a volta não voltou para a calma")
	print("  save: %d robôs (%s), ordem %s, %d na fila" % [depois.size(), ", ".join(depois), tropa.texto_ordem(), filas])


# ---------------------------------------------------------------- uma horda de verdade

func _horda() -> void:
	var pt := j.partida
	var c := j.base.modulo.centro()
	_robo_em(c + Vector3(0, 0, 6), PI)
	tropa.mandar(Tropa.Ordem.BASE)
	var mortos0 := _mortos()
	pt.antecipar()
	var ok := await _ate(func() -> bool: return pt.fase == Partida.Fase.HORDA, 120.0)
	_ok(ok, "a horda não veio")
	# a tropa vai para o muro do lado de onde a horda vem (o jogador faria isso pela visão do drone)
	var muro := c + Vector3(cos(pt.lado), 0.0, sin(pt.lado)) * 17.0
	muro.y = TerrenoTeste.altura(muro.x, muro.z)
	tropa.mandar(Tropa.Ordem.SEGURAR, muro)
	ok = await _ate(func() -> bool: return pt.fase != Partida.Fase.HORDA, Num.HORDA_MAX + 30.0)
	_ok(ok, "a horda não acabou")
	_ok(pt.fase == Partida.Fase.CALMA, "a base caiu na horda com a tropa (fase %d)" % pt.fase)
	_ok(_mortos() > mortos0, "na horda, a tropa no muro do lado dela não matou nenhum inseto")
	print("  horda %d (do %s): %d insetos, %d mortos pela tropa, %d da tropa vivos, %d caídos" % [pt.ciclo, pt.nome_lado(), pt.horda_total, _mortos() - mortos0, tropa.vivos().size(), tropa.caidos])


# ---------------------------------------------------------------- as fotos (`--foto-etapa3`, com janela)

var _cam: Camera3D


## As fotos da Etapa 3 (tools/capturas/etapa3_*.png): a fábrica com um robô saindo, a tela da fábrica, a tropa
## seguindo o robô fora do muro (com a tela do jogo), a tropa segurando um ponto contra corredores, o chama, o
## antiaéreo nos zumbidores, o reparador soldando e a visão do drone com a carta Tropa.
func fotografar(jogo: Jogo) -> void:
	j = jogo
	tropa = j.tropa
	var tj := TesteJogo.new()
	add_child(tj)
	tj.montar_base(j)
	m = j.base.cel(j.base.modulo.centro())
	var pt := j.partida
	var sim: Object = j.enxame.sim
	pt.metal = 5000
	pt.biomassa = 300
	pt.tempo = 99999.0
	for nome in ["lanca_chamas", "antiaereo", "comando"]:
		pt.pesquisa.abertos.append(nome)
	fab = _por("fabrica", m + Vector2i(1, 6))
	var c := j.base.modulo.centro()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 3000.0
	j.add_child(_cam)
	Engine.time_scale = 1.0
	await _segundos(1.0)

	# a fábrica: a porta sobe e um atirador sai
	for t in ["pesado", "chama"]:
		tropa.nascer(t, fab)
	await _segundos(6.0)
	tropa.pedir(fab, "atirador")
	tropa.pedir(fab, "antiaereo")
	tropa.pedir(fab, "reparador")
	fab.fila_t = float(Num.TROPA["atirador"]["tempo"]) - 0.6
	var porta := fab.porta_fabrica(0.0)
	var fora := (porta - fab.centro())
	fora.y = 0.0
	fora = fora.normalized()
	var lado := Vector3(-fora.z, 0, fora.x)
	await _segundos(1.6)
	await _vista("etapa3_fabrica", porta + fora * 7.5 + lado * 4.0 + Vector3(0, 2.4, 0), fab.centro() + Vector3(0, 1.2, 0))
	# a tela da fábrica
	_cam.current = false
	_robo_em(porta + fora * 2.0, atan2(fora.x, fora.z))
	await _segundos(0.5)
	j.terminal.abrir(fab)
	for i in 20:
		await get_tree().process_frame
	await j.foto("etapa3_terminal")
	j.terminal.fechar()
	# a mesma tela no começo do jogo: o chama e o antiaéreo trancados, o teto em 8, o pesado sem biomassa
	var abertos: Array = pt.pesquisa.abertos.duplicate()
	var bio := pt.biomassa
	pt.pesquisa.abertos.clear()
	pt.biomassa = 5
	j.terminal.abrir(fab)
	for i in 20:
		await get_tree().process_frame
	j.terminal._botoes()[j.terminal.achar("Chama")].grab_focus()  # o quadro do chama, com o aviso
	j.terminal.fazer(j.terminal.achar("Chama"))
	await get_tree().process_frame
	await j.foto("etapa3_terminal_comeco")
	j.terminal.fechar()
	pt.pesquisa.abertos.assign(abertos)
	pt.biomassa = bio

	# a tropa toda seguindo o robô, fora do muro (com a tela do jogo)
	for t in ["atirador", "atirador", "atirador", "atirador", "antiaereo", "reparador"]:
		tropa.nascer(t, fab)
	fab.fila.clear()
	_robo_em(c + Vector3(6, 0, 42), PI + 0.3)
	tropa.mandar(Tropa.Ordem.SEGUIR)
	Engine.time_scale = 4.0
	var robo := j.armadura.global_position
	await _ate(func() -> bool: return _todos_perto(robo, 10.0), 40.0)
	Engine.time_scale = 1.0
	_robo_em(robo, 0.35)  # a câmera vira para a tropa atrás do robô (sem refazer os postos)
	tropa._ancora_yaw = 0.35
	j.camera.pitch = -0.22
	await _segundos(1.5)
	await j.foto("etapa3_seguindo")

	# segurando um ponto: corredores vindo do sul
	var ponto := c + Vector3(0, 0, 46)
	ponto.y = TerrenoTeste.altura(ponto.x, ponto.z)
	tropa.mandar(Tropa.Ordem.SEGURAR, ponto)
	_robo_em(c + Vector3(-14, 0, 36), PI)
	Engine.time_scale = 4.0
	await _ate(func() -> bool: return _todos_perto(ponto, 8.0), 30.0)
	Engine.time_scale = 1.0
	sim.limpar()
	sim.soltar(26, ponto + Vector3(-3, 0, 24), 6.0, 0)
	sim.soltar(10, ponto + Vector3(6, 0, 22), 4.0, 5)
	await _segundos(2.6)
	await _vista("etapa3_luta", ponto + Vector3(-9, 4.5, -7), ponto + Vector3(0, 0.5, 12))
	await _segundos(1.6)
	var ch := _do_tipo("chama")
	if ch:
		var q := ch.global_position
		await _vista("etapa3_chama", q + Vector3(-3.2, 1.8, -2.5), q + Vector3(0, 0.6, 4.0))
	await _segundos(4.0)
	sim.limpar()
	# o antiaéreo: zumbidores em cima da tropa
	var aa := _do_tipo("antiaereo")
	sim.soltar(12, ponto + Vector3(0, 0, 26), 5.0, 2)
	if aa:  # a foto sai com o segundo míssil no ar
		var t0 := aa.tiros
		await _ate(func() -> bool: return aa.tiros >= t0 + 2, 10.0)
		await _segundos(0.25)
		var q := aa.global_position
		await _vista("etapa3_antiaereo", q + Vector3(-5.0, 2.2, -5.0), q + Vector3(1.5, 4.5, 6.0))
	sim.limpar()

	# o reparador soldando um painel ferido
	var painel: Predio = j.base.prontos("painel")[0]
	j.base.sim.definir_vida_estrutura(painel.estr_id, painel.vida_max * 0.3)
	tropa.mandar(Tropa.Ordem.DEFENDER, painel.centro(), painel)
	Engine.time_scale = 4.0
	var rep := _do_tipo("reparador")
	await _ate(func() -> bool: return rep.soldou > 4.0, 40.0)
	Engine.time_scale = 1.0
	await _segundos(0.3)
	var r := rep.global_position
	var para := painel.centro() - r
	para.y = 0.0
	para = para.normalized()
	await _vista("etapa3_reparador", r - para * 2.2 + Vector3(para.z, 0, -para.x) * 2.0 + Vector3(0, 1.6, 0), r + para * 0.8 + Vector3(0, 0.7, 0))

	# a visão do drone com a carta Tropa: os pontos da tropa e o anel do prédio defendido
	_cam.current = false
	_robo_em(c + Vector3(0, 0, 8), PI)
	j.drone.abrir()
	j.drone.usando_mouse = false
	j.drone.escolha = VistaDrone.OPCOES.find("tropa")
	j.drone.yaw = PI * 0.15
	j.drone.dist = 62.0
	j.drone.foco = painel.centro() + Vector3(4, 0, 8)
	for i in 40:
		await get_tree().process_frame
	var caminho: String = await j.foto("etapa3_drone")
	j.drone.fechar()
	print("FOTO ETAPA3 OK")
	j.fechar(0 if caminho != "" else 1)


func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	de.y = maxf(de.y, TerrenoTeste.altura(de.x, de.z) + 0.6)
	_cam.global_position = de
	_cam.look_at(para, Vector3.UP)
	_cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	for i in 4:
		await get_tree().process_frame
	await j.foto(nome)
	j.hud.visible = true
	j.hud_jogo.visible = true
	_cam.current = false
	j.camera.cam.make_current()
