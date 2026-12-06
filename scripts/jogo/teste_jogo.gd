class_name TesteJogo
extends Node
## A bateria da Etapa 1 (`--teste-jogo`, sem janela): monta uma base pronta (um anel de muro com portão ao sul,
## quatro torres, extratores nas jazidas de perto e dois coletores a mais), acelera o tempo e joga 5 ciclos
## sozinha. Confere que os ciclos fecham, o módulo aguenta, o metal chega, as torres atiram, as três espécies
## aparecem, o robô cai e volta, a visão do drone abre e fecha, e que a derrota volta ao começo da última calma.
## No fim: "JOGO OK" (código 0) ou a lista do que falhou (código 1).
## `fotografar` (`--foto-jogo`, com janela) usa a mesma base: a horda no muro, a bússola e a visão do drone.

const CICLOS := 5
const LIMITE := 2400.0  # segundos de jogo: passou disso, travou em algum lugar
const ACELERA := 4.0
const ANEL := 12  # o muro fica a 12 células (24 m) do meio do módulo

var j: Jogo
var _falhas: Array[String] = []
var _max_esp := [0, 0, 0, 0, 0, 0, 0]
var _t := 0.0
var _tiros_soma := 0  # os prédios da volta da derrota são novos: a conta das torres recomeça neles
var _muro_min := 1.0  # a menor vida de muro ou portão vista numa horda (a pressão no muro)
var perguntas := 0  # as vezes que a base ferida perguntou do conserto (doc §51)


## Quantos toques de um grupo de som saíram (todas as variações: "metralha" soma metralha_1 a metralha_3).
func _soou(grupo: String) -> int:
	var n := 0
	for nome in Som.contagem:
		if Som.grupo(nome) == grupo:
			n += int(Som.contagem[nome])
	return n


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
		print("  FALHOU: " + falha)


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


## A base de teste: o que um jogador faria nos primeiros minutos, mas pronto na hora.
func montar_base(jogo: Jogo) -> void:
	j = jogo
	var b := j.base
	var metal := j.partida.metal
	j.partida.metal = 100000
	var m := b.cel(b.modulo.centro())
	var portao := m + Vector2i(-1, ANEL)
	_por("portao", portao, Vector2i(3, 1))
	var anel: Array[Vector2i] = []
	for i in range(-ANEL, ANEL + 1):
		anel.append(m + Vector2i(i, -ANEL))
		anel.append(m + Vector2i(i, ANEL))
	for k in range(-ANEL + 1, ANEL):
		anel.append(m + Vector2i(-ANEL, k))
		anel.append(m + Vector2i(ANEL, k))
	for c in anel:
		if c.y == portao.y and c.x >= portao.x and c.x < portao.x + 3:
			continue
		_por("muro", c, Vector2i.ONE)
	for d in [Vector2i(-8, -8), Vector2i(8, -8), Vector2i(-8, 8), Vector2i(8, 8)]:
		_por("torre", m + d, Vector2i.ONE)
	# dois painéis (Etapa 2): com eles a rede rende 24 e as torres e os extratores gastam 17, como antes da energia
	for d in [Vector2i(-7, -1), Vector2i(5, -1)]:
		_por("painel", m + d, Vector2i(2, 2))
	for jz in b.jazidas:
		if int(jz["estoque"]) <= 400:
			_por("extrator", jz["cel"], Vector2i(2, 2))
	for k in 2:
		_ok(b.pedir_coletor() == "", "o módulo não aceitou imprimir um coletor")
	j.partida.metal = metal
	print("TESTE JOGO: base com %d prédios, %d de metal" % [b.predios.size(), j.partida.metal])


func _por(tipo: String, c: Vector2i, tam: Vector2i) -> void:
	var motivo := j.base.cabe(tipo, c, tam)
	var p := j.base.colocar(tipo, c, tam)
	if p == null:
		_ok(false, "não deu para pôr %s em %s: %s" % [tipo, c, motivo])
		return
	p.avancar(10000.0)  # a obra acaba na hora


func rodar(jogo: Jogo) -> void:
	montar_base(jogo)
	var b := j.base
	var sim: Object = j.enxame.sim
	Engine.time_scale = ACELERA
	await _segundos(2.0)

	# o robô cai e o módulo imprime outro corpo
	var metal_antes := j.partida.metal
	var entregue_antes := b.metal_entregue
	var municao_antes := j.municao_gasta
	j.vida = 0.0
	await _segundos(1.0)
	_ok(j.morto and j.armadura.morto, "o robô não caiu com a vida a zero")
	await _segundos(Num.CORPO_TEMPO + 1.0)
	_ok(not j.morto and not j.armadura.morto, "o corpo novo não saiu do módulo")
	_ok(j.vida >= Num.ROBO_VIDA - 1.0, "o corpo novo não veio com a vida cheia")
	# (o corpo novo sai no módulo, e perto dele o robô repõe as granadas: doc §52)
	var esperado := metal_antes + (b.metal_entregue - entregue_antes) - Num.CORPO_CUSTO - (j.municao_gasta - municao_antes)
	_ok(j.partida.metal == esperado, "o corpo novo custou errado: metal %d, esperado %d" % [j.partida.metal, esperado])
	_ok(j.armadura.global_position.distance_to(b.porta_modulo()) < 3.0, "o corpo novo não saiu pela porta do módulo")

	# a visão do drone: na calma o tempo segue normal; na sirene e na horda, desacelera (doc §96)
	_ok(j.partida.fase == Partida.Fase.CALMA, "o teste do drone devia ser na calma")
	j.drone.abrir()
	_ok(is_equal_approx(Engine.time_scale, 1.0), "na calma, a visão do drone mexeu no tempo (%.2f)" % Engine.time_scale)
	j.partida.fase = Partida.Fase.AVISO
	j.drone._ao_mudar_fase(Partida.Fase.AVISO)
	_ok(is_equal_approx(Engine.time_scale, Num.DRONE_TEMPO), "com a sirene, a visão do drone não desacelerou o tempo")
	j.partida.fase = Partida.Fase.CALMA
	j.drone._ao_mudar_fase(Partida.Fase.CALMA)
	_ok(is_equal_approx(Engine.time_scale, 1.0), "de volta à calma, a visão do drone não devolveu o tempo")
	_ok(j.armadura.process_mode == Node.PROCESS_MODE_DISABLED, "a visão do drone não parou o robô")
	j.drone.fechar()
	_ok(is_equal_approx(Engine.time_scale, 1.0), "a visão do drone não devolveu o tempo")
	_ok(j.armadura.process_mode == Node.PROCESS_MODE_INHERIT, "a visão do drone não soltou o robô")
	Engine.time_scale = ACELERA

	# a mordida soa (doc §48): uns corredores soltos do lado do robô, que depois some com eles
	var mordidas0 := j.enxame.mordidas
	var som0 := _soou("mordida")
	var perto := j.armadura.global_position + Vector3(4, 0, 0)
	sim.soltar(5, perto, 1.0, 0)
	var t_mordida := _t
	while j.enxame.mordidas == mordidas0 and _t - t_mordida < 15.0:
		await get_tree().process_frame
		_t += get_process_delta_time()
	await _segundos(0.3)
	_ok(j.enxame.mordidas > mordidas0, "os corredores soltos do lado do robô não morderam")
	_ok(_soou("mordida") > som0, "a mordida no robô não soou")
	sim.area(j.armadura.global_position, 12.0, 99999.0)
	j.vida = Num.ROBO_VIDA
	await _segundos(1.0)

	# cinco ciclos
	var ciclo := j.partida.ciclo
	var fase := j.partida.fase
	var inicio_horda := 0.0
	var caidos_antes := b.caidos
	var tiros_antes := 0
	var amb_calma := -99.0  # o som do planeta (doc §115): o mais alto na calma e na horda
	var amb_horda := -99.0
	while j.partida.ciclo < CICLOS and j.partida.fase != Partida.Fase.FIM and _t < LIMITE:
		await get_tree().process_frame
		_t += get_process_delta_time()
		for esp in 7:
			_max_esp[esp] = maxi(_max_esp[esp], int(sim.vivos_especie(esp)))
		var muro_min := _menor_muro()
		_muro_min = minf(_muro_min, muro_min)
		if j.ambiente:
			if j.partida.fase == Partida.Fase.HORDA and _t - inicio_horda > 8.0:
				amb_horda = maxf(amb_horda, j.ambiente.db)
			elif j.partida.fase == Partida.Fase.CALMA:
				amb_calma = maxf(amb_calma, j.ambiente.db)
		if j.partida.fase != fase:
			fase = j.partida.fase
			if fase == Partida.Fase.HORDA:
				inicio_horda = _t
				var mix := j.partida.mistura()
				if j.partida.ciclo == 0:
					# a primeira horda vem pelo lado da porta do módulo e as espécies dela se apresentam (doc §98, a F3)
					var pela_porta := j.partida.ninho == j.partida.ninho_no_angulo(Partida.PORTA) if j.partida.ninho >= 0 else is_equal_approx(j.partida.lado, Partida.PORTA)
					_ok(pela_porta, "a primeira horda não veio pelo lado da porta: %s (ninho %d)" % [j.partida.nome_lado(), j.partida.ninho])
					_ok(j.dicas.vistas.has("especie_0") and j.dicas.vistas.has("especie_5") and j.hud_jogo._especies.size() == 2,
						"o corredor e o rastejador não se apresentaram: %s, na tela %d" % [j.dicas.vistas, j.hud_jogo._especies.size()])
				print("  horda %d: %d insetos (%d corredores, %d rastejadores, %d ferrões, %d saltadores, %d zumbidores) pelo %s" % [j.partida.ciclo + 1, j.partida.horda_total, mix[0], mix[5], mix[6], mix[1], mix[2], j.partida.nome_lado()])
		if j.partida.ciclo != ciclo:
			ciclo = j.partida.ciclo
			var tiros := _tiros()
			_tiros_soma += tiros - tiros_antes
			print("  ciclo %d fechado: horda de %d s, %d mortos, %d prédios caídos, muro a %d%% no pior trecho, %d tiros das torres, metal %d (entregue %d), módulo %d/%d, coletores %d, robô caiu %d vez(es), saltos de muro %d" % [
				ciclo, roundi(_t - inicio_horda), j.partida.horda_mortos, b.caidos - caidos_antes, roundi(_muro_min * 100.0), tiros - tiros_antes,
				j.partida.metal, b.metal_entregue, roundi(b.modulo.vida), roundi(b.modulo.vida_max), b.coletores_vivos(), j.mortes, j.enxame.saltos_muro])
			caidos_antes = b.caidos
			tiros_antes = tiros
			_muro_min = 1.0
			# a base ferida pergunta se o drone conserta (doc §51); a bateria conserta na hora, para não depender do voo
			if b.custo_conserto() > 0:
				_ok(j.pergunta_conserto > 0.0 or b.consertando or j.tropa.mutirao, "a base ferida não perguntou do conserto no ciclo %d" % ciclo)
				perguntas += 1
			b.consertar_tudo()
	_ok(j.partida.ciclo >= CICLOS, "só %d ciclos em %d s de jogo (fase %d)" % [j.partida.ciclo, roundi(_t), j.partida.fase])
	_ok(j.partida.fase != Partida.Fase.FIM, "a partida acabou: " + j.partida.motivo)
	_ok(is_instance_valid(b.modulo) and not b.modulo.caido, "o módulo caiu")
	_ok(b.metal_entregue > 0, "os coletores não entregaram metal")
	_ok(_tiros_soma > 0, "as torres não atiraram")
	_ok(_max_esp[1] > 0, "nenhum saltador apareceu")
	_ok(_max_esp[2] > 0, "nenhum zumbidor apareceu")
	_ok(_max_esp[5] > 0, "nenhum rastejador apareceu")
	_ok(_max_esp[6] > 0, "nenhum ferrão apareceu")
	print("  espécies (máximo vivo ao mesmo tempo): corredor %d, saltador %d, zumbidor %d, rastejador %d, ferrão %d" % [
		_max_esp[0], _max_esp[1], _max_esp[2], _max_esp[5], _max_esp[6]])
	# o som e as cápsulas (doc §48)
	var caps := get_tree().current_scene.get_node_or_null("Capsulas") as Capsulas
	var sj := j.sons_jogo
	_ok(_soou("metralha") >= _tiros_soma, "as torres deram %d tiros e só %d estampidos" % [_tiros_soma, _soou("metralha")])
	_ok(_soou("inseto_morre") > 0, "nenhum inseto morreu com som")
	_ok(caps != null and caps.soltas >= _tiros_soma, "as torres não cuspiram uma cápsula por tiro")
	_ok(caps != null and caps.tilins > 0, "nenhuma cápsula quicou no chão")
	_ok(sj != null and sj.hordas_tocadas >= CICLOS, "a música da horda não entrou a cada horda")
	# a música em camadas (doc §118, a I4)
	if sj:
		_ok(sj.aviso_max > 0.9, "a percussão do aviso não cresceu até a horda (%.2f)" % sj.aviso_max)
		_ok(sj.camada_max > 0.2, "a camada da horda não subiu com os insetos perto (%.2f)" % sj.camada_max)
		_ok(sj.alivios >= CICLOS - 1, "o acorde de alívio tocou %d vezes em %d hordas" % [sj.alivios, CICLOS])
		print("  música em camadas: a percussão do aviso chegou a %.0f%%, a camada da horda a %.0f%%, %d alívios" % [
			sj.aviso_max * 100.0, sj.camada_max * 100.0, sj.alivios])
	var amb := j.ambiente
	_ok(amb != null and amb.lugares.size() == Ambiente.LUGARES, "o som do planeta não montou")
	_ok(amb_calma > Ambiente.PERTO_DB - 1.0, "na calma o som do planeta não tocou (%.1f dB)" % amb_calma)
	_ok(amb_horda <= Ambiente.CALADO_DB + 1.0, "na horda o som do planeta não se calou (%.1f dB)" % amb_horda)
	_ok(amb != null and amb.soltos_tocados > 0, "nenhum som solto do planeta tocou")
	if amb:
		print("  som do planeta (%s): até %.0f dB na calma, %.0f na horda, %d sons soltos" % [amb.bioma, amb_calma, amb_horda, amb.soltos_tocados])
	# o impacto visceral (doc §49): a fila de mortes do C++ chega inteira, e cada morte e acerto deixa gosma
	# as dicas da primeira vez (doc §98, a F2): a morte (o robô caiu no começo) e a primeira carcaça; e as espécies
	# que chegaram depois (o saltador e o ferrão no segundo ciclo)
	_ok(j.dicas.vistas.has("morte") and j.dicas.vistas.has("carcaca"), "faltou a dica da morte ou da carcaça: %s" % [j.dicas.vistas])
	_ok(j.dicas.vistas.has("especie_1") and j.dicas.vistas.has("especie_6"), "o saltador e o ferrão não se apresentaram: %s" % [j.dicas.vistas])
	_ok(j._tirar_retrato().get("dicas", []) == j.dicas.vistas, "o save não leva as dicas")
	print("  dicas da primeira vez e espécies apresentadas: %s" % [j.dicas.vistas])
	var vis := get_tree().current_scene.get_node_or_null("Visceral") as Visceral
	var vn := vis.numeros() if vis else {}
	_ok(j.enxame.mortos_vistos > 0 and abs(j.enxame.mortos_vistos - int(sim.mortos())) <= 1,
			"a fila de mortes deu %d, o enxame contou %d" % [j.enxame.mortos_vistos, int(sim.mortos())])
	_ok(int(Visceral.contagem.get("morte", 0)) == j.enxame.mortos_vistos, "nem toda morte virou gosma")
	_ok(int(Visceral.contagem.get("acerto", 0)) > 0, "nenhum acerto esguichou")
	_ok(int(Visceral.contagem.get("pedaco", 0)) > 0, "nenhum pedaço de casca voou")
	_ok(int(vn.get("manchas", 0)) > 0, "nenhuma mancha de gosma no chão")
	print("  conserto: a base ferida perguntou %d vezes depois da horda" % perguntas)
	print("  presos (doc §90): %d insetos cavaram para sair de onde não andavam" % int(sim.fugas()))
	print("  gosma: %d mortes, %d acertos na carne, %d na couraça, %d pedaços (%d no chão agora), %d manchas" % [
		int(Visceral.contagem.get("morte", 0)), int(Visceral.contagem.get("acerto", 0)), int(Visceral.contagem.get("couraca", 0)),
		int(Visceral.contagem.get("pedaco", 0)), int(vn.get("pedacos_no_chao", 0)), int(vn.get("manchas", 0))])
	print("  som: %d estampidos, %d balas na carne, %d mortes, %d gritos, %d mordidas (%d levas), música da horda %d vezes, enxame ouvido até %d no chão e %d no ar; cápsulas %d soltas, %d quiques, %d no chão agora" % [
		_soou("metralha"), _soou("carne"), _soou("inseto_morre"), _soou("inseto_grito"), _soou("mordida"), j.enxame.mordidas,
		sj.hordas_tocadas if sj else 0, sj.mais_no_chao if sj else 0, sj.mais_no_ar if sj else 0,
		caps.soltas if caps else 0, caps.tilins if caps else 0, caps.no_chao() if caps else 0])

	# o alarme de prédio caído (doc §117): os ciclos derrubaram muro, e o alarme tocou (no máximo um a cada 3 s)
	if b.caidos > 0:
		_ok(int(Som.contagem.get("alarme_predio", 0)) > 0, "%d prédios caíram e o alarme não tocou" % b.caidos)
	print("  interface (doc §117): %d alarmes de prédio caído para %d caídos" % [int(Som.contagem.get("alarme_predio", 0)), b.caidos])
	# a derrota: insetos dentro do muro, o módulo quase sem vida
	var predios_antes := b.predios.size()
	var ciclo_antes := j.partida.ciclo
	var metal_retrato := j.partida.metal
	sim.definir_vida_estrutura(b.modulo.estr_id, 5.0)
	sim.soltar(40, b.modulo.centro() + Vector3(0, 0, -9), 3.0, 0)
	var t0 := _t
	while j.partida.fase != Partida.Fase.FIM and _t - t0 < 40.0:
		await get_tree().process_frame
		_t += get_process_delta_time()
	_ok(j.partida.fase == Partida.Fase.FIM and j.partida.motivo == "O módulo caiu.", "o módulo não caiu sob os insetos (fase %d, motivo '%s')" % [j.partida.fase, j.partida.motivo])
	await _segundos(10.0)  # o módulo caído fica até a volta
	j.tentar_de_novo()
	await _segundos(1.0)
	_ok(j.partida.fase == Partida.Fase.CALMA, "a volta não começou pela calma")
	_ok(j.partida.ciclo == ciclo_antes, "a volta mudou o ciclo: %d, era %d" % [j.partida.ciclo, ciclo_antes])
	_ok(is_instance_valid(b.modulo) and not b.modulo.caido and b.modulo.pronto, "a volta não refez o módulo")
	_ok(b.predios.size() == predios_antes, "a volta refez %d prédios, eram %d" % [b.predios.size(), predios_antes])
	_ok(int(sim.vivos()) == 0, "a volta deixou %d insetos vivos" % int(sim.vivos()))
	_ok(not j.morto, "a volta não trouxe o robô")
	_ok(j.partida.metal >= metal_retrato - 1, "a volta não devolveu o metal: %d, era %d" % [j.partida.metal, metal_retrato])
	await _segundos(2.0)
	_ok(is_instance_valid(b.modulo) and b.modulo.vida > 100.0, "o módulo refeito está sem vida")

	Engine.time_scale = 1.0
	if _falhas.is_empty():
		print("JOGO OK (%d ciclos em %d s de jogo, %d de metal entregue, %d tiros das torres)" % [j.partida.ciclo, roundi(_t), b.metal_entregue, _tiros_soma])
		j.fechar(0)
	else:
		print("JOGO FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			print("  - " + f)
		j.fechar(1)


func _menor_muro() -> float:
	var m := 1.0
	for p in j.base.predios:
		if (p.tipo == "muro" or p.tipo == "portao") and p.pronto and not p.caido:
			m = minf(m, p.vida / p.vida_max)
	return m


func _tiros() -> int:
	var n := 0
	for p in j.base.predios:
		if p.tipo == "torre":
			n += p.tiros
	return n


## As fotos: a onda parada fora do alcance das torres (do alto), a investida no muro sul (vista do robô, na
## porta do módulo) e a visão do drone.
func fotografar(jogo: Jogo) -> void:
	montar_base(jogo)
	var sim: Object = j.enxame.sim
	# a horda vem do sul (+Z), de frente para o robô: do ninho mais perto de lá
	j.partida.mudou.connect(func(f: int) -> void:
		if f == Partida.Fase.AVISO:
			j.partida.forcar_lado(PI * 0.5))
	Engine.time_scale = ACELERA
	await _segundos(1.0)
	j.partida.ciclo = 6  # com as três espécies e a horda em três ondas
	j.partida.antecipar()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
		if j.partida.fase == Partida.Fase.HORDA and int(sim.esperando()) >= 8:
			break
	Engine.time_scale = 1.0
	j.drone.abrir()
	j.drone.usando_mouse = false
	j.drone.escolha = 0
	j.drone.yaw = 0.0
	j.drone.dist = 120.0
	j.drone.foco = j.base.modulo.centro() + Vector3(0, 0, 25)
	for i in 40:
		await get_tree().process_frame
	await j.foto("jogo_espera")
	j.drone.fechar()
	# a bússola (doc §36): o robô a 16 m do módulo, olhando para sudoeste; a casa fica à direita, a horda à esquerda
	var ao_lado := j.base.modulo.centro() + Vector3(16, 0, 0)
	ao_lado.y = j.base.altura(ao_lado.x, ao_lado.z) + 0.2
	j.armadura.teleportar(ao_lado, Armadura.Estado.CHAO)
	j.camera.yaw = PI * 0.75
	for i in 40:
		await get_tree().process_frame
	await j.foto("jogo_bussola")
	Engine.time_scale = ACELERA
	var muro := j.base.modulo.centro() + Vector3(0, 0, ANEL * Num.CELULA)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
		if j.partida.fase == Partida.Fase.HORDA and int(sim.contar(muro, 18.0)) > 8:
			break
	Engine.time_scale = 1.0
	for i in 50:
		await get_tree().process_frame
	await j.foto("jogo_horda")
	j.drone.abrir()
	j.drone.usando_mouse = false
	j.drone.escolha = 2  # a torre: o fantasma aparece no meio da vista
	j.drone.yaw = PI
	j.drone.dist = 75.0
	j.drone.foco = j.base.modulo.centro() + Vector3(6, 0, 12)
	for i in 30:
		await get_tree().process_frame
	var caminho: String = await j.foto("jogo_drone")
	j.drone.fechar()
	j.fechar(0 if caminho != "" else 1)
