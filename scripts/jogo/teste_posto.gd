class_name TestePosto
extends Node
## A bateria dos anéis e do posto avançado (doc §72, `--teste-posto`, sem janela):
## - as jazidas e as fissuras do anel de fora, sorteadas pelo planeta, e o teor (o ritmo do extrator) por anel;
## - as regras de pôr o posto (a pesquisa, a distância do módulo e de outro posto) e o muro em volta dele;
## - a rede própria do posto, que liga um extrator longe sem fila de postes;
## - o arco de espera da horda, que não cresce com o posto longe (o C++ conta só as estruturas até 120 m);
## - o coletor que entrega na tremonha do posto, se guarda na garagem dele e sai de lá;
## - a munição do robô reposta no posto;
## - o posto que cai: o coletor guardado foge para o módulo e o extrator sai da rede.
## No fim: "POSTO OK" (código 0) ou a lista do que falhou (código 1).
## `fotografar` (`--foto-posto`, com janela): o posto de perto, os coletores nele e a visão do drone:
## tools/capturas/posto_<n>_<nome>.png.

const ACELERA := 4.0

var j: Jogo
var cam: Camera3D
var _falhas: Array[String] = []
var _n := 0


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
		_diz("  FALHOU: " + falha)
		_coletores()


## No stderr (sai na hora; o stdout só sai no fim) e no stdout.
func _diz(t: String) -> void:
	print(t)
	printerr(t)


## Onde está cada coletor, para achar o que travou.
func _coletores() -> void:
	if j == null or j.base == null:
		return
	for c in j.base.coletores:
		if is_instance_valid(c):
			var casa := "posto" if is_instance_valid(c.casa) and c.casa.tipo == "posto" else "módulo"
			var dest := "posto" if is_instance_valid(c.destino) and c.destino.tipo == "posto" else "módulo"
			_diz("    %s: %s, em %s, casa %s, destino %s, carga %d, visível %s" % [c.nome(), Coletor.Estado.keys()[c.estado], c.global_position.snapped(Vector3.ONE * 0.1), casa, dest, c.carga, c.visible])


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


## Espera (em segundos de jogo) até `cond` dar certo ou passar `limite`. Devolve o tempo que levou (INF se não deu).
func _ate(cond: Callable, limite: float) -> float:
	var t := 0.0
	while t < limite:
		if cond.call():
			return t
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return INF


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## O canto de um posto perto da jazida `jz`, do lado do módulo, com a jazida dentro da rede dele. (-1, -1) se não achou.
func _lugar_do_posto(jz: Dictionary) -> Vector2i:
	var b := j.base
	var p: Vector3 = jz["pos"]
	var u := -Vector3(p.x, 0, p.z).normalized()
	var lado := Vector3(-u.z, 0, u.x)
	for d in range(10, 26, 2):
		for s in [0, 2, -2, 4, -4, 6, -6, 8, -8]:
			var c: Vector3 = p + u * float(d) + lado * float(s)
			var c0 := b.cel(c) - Vector2i(1, 1)
			if b.cabe("posto", c0, Vector2i(3, 3)) == "" and _plano(b.meio(c0, Vector2i(3, 3)), p) < Num.PREDIOS["posto"]["rede"] - 4.0:
				return c0
	return Vector2i(-1, -1)


func rodar(jogo: Jogo) -> void:
	j = jogo
	var b := j.base
	var pa := j.partida
	var sim: Object = j.enxame.sim
	pa.metal = 100000
	pa.biomassa = 500
	pa.tempo = 99999.0
	_diz("TESTE POSTO")

	# ---- os anéis
	var longe: Array[Dictionary] = []
	for jz in b.jazidas:
		if int(jz["max"]) == Num.JAZIDA_LONGE:
			longe.append(jz)
	_ok(longe.size() == Num.JAZIDAS_LONGE, "o anel de fora tem %d jazidas, eram para ser %d" % [longe.size(), Num.JAZIDAS_LONGE])
	_ok(b.fissuras.size() == Base.FISSURAS.size() + Num.FISSURAS_LONGE, "as fissuras são %d, eram para ser %d" % [b.fissuras.size(), Base.FISSURAS.size() + Num.FISSURAS_LONGE])
	var dists: Array[String] = []
	for jz in longe:
		var d := _plano(jz["pos"], b.modulo.centro())
		dists.append("%d" % roundi(d))
		_ok(d > Num.ANEL_FORA.x - 4.0 and d < Num.ANEL_FORA.y + 4.0, "uma jazida do anel de fora está a %d m" % roundi(d))
		_ok(is_equal_approx(float(jz["teor"]), 2.25), "a jazida do anel de fora tem teor %.2f" % float(jz["teor"]))
	var aneis := {}
	for jz in b.jazidas:
		var k := "%d (×%s)" % [int(jz["max"]), String.num(float(jz["teor"]), 2)]
		aneis[k] = int(aneis.get(k, 0)) + 1
	_diz("  anéis: %s; o de fora a %s m" % [aneis, ", ".join(dists)])
	_ok(is_equal_approx(Num.teor(400), 1.0) and is_equal_approx(Num.teor(900), 1.25) and is_equal_approx(Num.teor(2000), 1.5), "o teor dos anéis de dentro mudou")

	# ---- as regras de pôr o posto
	var alvo: Dictionary = longe[0] if not longe.is_empty() else {}
	if alvo.is_empty():
		_fim()
		return
	var m := b.cel(b.modulo.centro())
	var sem := b.cabe("posto", m + Vector2i(30, 0), Vector2i(3, 3))
	_ok(sem.begins_with("pede a pesquisa"), "sem o projeto, o posto devia pedir a pesquisa: \"%s\"" % sem)
	pa.pesquisa.abertos.append("posto")
	var perto := b.cabe("posto", m + Vector2i(30, 0), Vector2i(3, 3))
	_ok(perto.begins_with("perto demais do módulo"), "a 60 m, o posto devia estar perto demais do módulo: \"%s\"" % perto)
	var ext_antes := b.cabe("extrator", alvo["cel"], Vector2i(2, 2))
	_ok(ext_antes.begins_with("fora da rede"), "o extrator longe, sem posto, devia estar fora da rede: \"%s\"" % ext_antes)
	var c0 := _lugar_do_posto(alvo)
	_ok(c0.x >= 0, "não achou lugar para o posto perto da jazida de %s" % alvo["pos"])
	if c0.x < 0:
		_fim()
		return
	var metal0 := pa.metal
	var posto := b.colocar("posto", c0, Vector2i(3, 3))
	_ok(posto != null and pa.metal == metal0 - int(Num.PREDIOS["posto"]["custo"]), "o posto não foi posto ou custou errado")
	if posto == null:
		_fim()
		return
	posto.avancar(10000.0)
	await _segundos(0.5)
	_diz("  posto a %d m do módulo, a %d m da jazida" % [roundi(_plano(posto.centro(), b.modulo.centro())), roundi(_plano(posto.centro(), alvo["pos"]))])
	var outro := b.cabe("posto", c0 + Vector2i(8, 8), Vector2i(3, 3))
	_ok(outro == "perto demais de outro posto" or outro.begins_with("o chão") or outro.begins_with("chão torto"), "um segundo posto a 23 m devia ser recusado: \"%s\"" % outro)
	# o muro em volta do posto, sim; longe dele e do módulo, não
	var muro_ok := ""
	var muro_achou := false
	for dz in range(-12, 13, 3):
		var cm := c0 + Vector2i(1, 1) + Vector2i(-6, dz)
		muro_ok = b.cabe("muro", cm, Vector2i.ONE)
		if muro_ok == "":
			muro_achou = true
			break
	_ok(muro_achou, "o muro perto do posto foi recusado: \"%s\"" % muro_ok)
	var cm_longe := b.cel(posto.centro() + (posto.centro() - b.modulo.centro()).normalized() * -45.0)
	var muro_longe := b.cabe("muro", cm_longe, Vector2i.ONE)
	_ok(muro_longe.begins_with("longe demais"), "o muro a 45 m do posto devia ser recusado: \"%s\"" % muro_longe)

	# ---- a rede do posto e o extrator longe
	var ext := b.colocar("extrator", alvo["cel"], Vector2i(2, 2))
	_ok(ext != null, "o extrator longe não entrou com o posto: \"%s\"" % b.cabe("extrator", alvo["cel"], Vector2i(2, 2)))
	if ext == null:
		_fim()
		return
	ext.avancar(10000.0)
	var no_posto := false
	for n: Array in b.nos_rede():
		if _plano(n[0], posto.centro()) < 0.1 and bool(n[2]):
			no_posto = true
	_ok(no_posto, "o posto não virou um nó da rede")
	# um extrator de perto, para comparar o ritmo
	var jp := b.jazida_perto(Vector3(28, 0, -22), 6.0)
	var ext_perto := b.colocar("extrator", jp["cel"], Vector2i(2, 2)) if not jp.is_empty() else null
	if ext_perto:
		ext_perto.avancar(10000.0)
	await _segundos(0.6)
	_ok(ext.na_rede and ext.fator > 0.99, "o extrator longe não ficou na rede do posto (na rede %s, fator %.2f)" % [ext.na_rede, ext.fator])
	var raio := float(sim.raio_base())
	_diz("  o arco de espera da horda: a base mede %.0f m (o posto está a %.0f m)" % [raio, _plano(posto.centro(), b.modulo.centro())])
	_ok(raio < Num.POSTO_LONGE + 10.0, "o posto empurrou o arco de espera da horda: a base mede %.0f m" % raio)

	# ---- o teor: o extrator longe tira 2,25 vezes o de perto
	Engine.time_scale = ACELERA
	if ext_perto:
		ext.deposito = 0.0
		ext_perto.deposito = 0.0
		await _segundos(10.0)
		var razao := ext.deposito / maxf(0.01, ext_perto.deposito)
		_diz("  teor: em 10 s, o de longe juntou %.1f e o de perto %.1f (×%.2f)" % [ext.deposito, ext_perto.deposito, razao])
		_ok(absf(razao - 2.25) < 0.15, "o extrator longe não rendeu 2,25 vezes o de perto: ×%.2f" % razao)
		b.demolir(ext_perto)  # daqui em diante, só o extrator longe dá trabalho aos coletores
		ext_perto = null

	# ---- o coletor entrega no posto e se guarda nele
	var metal1 := b.metal_entregue
	ext.deposito = Num.EXTRATOR_DEPOSITO
	var viu_tremonha := [false]
	var t_entrega := await _ate(func() -> bool:
		for c in b.coletores:
			if is_instance_valid(c) and c.estado == Coletor.Estado.DESCARREGANDO and c.destino == posto and c.despejando():
				viu_tremonha[0] = true
		return viu_tremonha[0] and b.metal_entregue > metal1, 300.0)
	_ok(t_entrega < INF, "nenhum coletor despejou na tremonha do posto")
	_diz("  o coletor saiu do módulo, carregou no extrator longe e despejou no posto em %.0f s" % t_entrega)
	ext.deposito = 0.0
	var t_guarda := await _ate(func() -> bool:
		for c in b.coletores:
			if is_instance_valid(c) and c.casa == posto and c.estado == Coletor.Estado.EM_CASA:
				return true
		return false, 120.0)
	_ok(t_guarda < INF, "o coletor sem trabalho não se guardou na garagem do posto")
	ext.deposito = Num.EXTRATOR_DEPOSITO
	var saiu_do_posto := [false]
	var t_sai := await _ate(func() -> bool:
		for c in b.coletores:
			if is_instance_valid(c) and c.casa == posto and c.estado == Coletor.Estado.SAINDO and c.visible:
				saiu_do_posto[0] = _plano(c.global_position, b.garagem_dentro(posto)) < 3.0
				return true
		return false, 60.0)
	_ok(t_sai < INF and saiu_do_posto[0], "o coletor guardado no posto não saiu pela garagem dele")
	_diz("  guardou na garagem do posto em %.0f s; saiu por ela de novo: %s" % [t_guarda, saiu_do_posto[0]])
	# o extrator longe enche de novo: quem vai é o do posto, não o do módulo, que atravessaria o mapa (doc §72.7)
	ext.deposito = Num.EXTRATOR_DEPOSITO
	var do_modulo := [0]
	var entregas_posto := [0]
	var t_de_novo := await _ate(func() -> bool:
		for c in b.coletores:
			if not is_instance_valid(c):
				continue
			if c._casa() == b.modulo and c.fora():
				do_modulo[0] += 1
			if c.destino == posto and c.despejando():
				entregas_posto[0] += 1
		return entregas_posto[0] > 0, 300.0)
	_ok(t_de_novo < INF and do_modulo[0] == 0, "com o do posto parado ao lado, o do módulo foi ao extrator longe")
	_diz("  o extrator longe encheu de novo: foi o do posto (o do módulo ficou: %s), e despejou em %.0f s" % [do_modulo[0] == 0, t_de_novo])
	# o extrator acaba: o do posto se guarda nele
	ext.jazida["estoque"] = 0
	ext.deposito = 0.0
	var t_um := await _ate(func() -> bool:
		for c in b.coletores:
			if is_instance_valid(c) and c.casa == posto and c.estado == Coletor.Estado.EM_CASA:
				return true
		return false, 200.0)
	_ok(t_um < INF, "o coletor do posto não se guardou nele com o extrator vazio")
	# o do módulo, solto perto do posto (como na sirene, longe de casa), vai à garagem do posto: o depósito mais perto
	var c1: Coletor = null
	for c in b.coletores:
		if is_instance_valid(c) and c._casa() == b.modulo and c.estado == Coletor.Estado.EM_CASA:
			c1 = c
	if c1:
		c1.global_position = b.garagem_porta(posto) + Vector3(-12.0, 0.0, 6.0)
		c1.visible = true
		c1.presa_ativa = true
		c1._voltar()
	var t_dois := await _ate(func() -> bool:
		var n := 0
		for c in b.coletores:
			if is_instance_valid(c) and c.casa == posto and c.estado == Coletor.Estado.EM_CASA:
				n += 1
		return n >= 2, 200.0)
	_ok(c1 != null and t_dois < INF, "o coletor solto perto do posto não se guardou na garagem dele")
	_diz("  solto perto do posto, o do módulo se guardou na garagem do posto em %.0f s (dois guardados lá)" % t_dois)

	# ---- a munição no posto
	if Arsenal.municao_max("granadas") > 0:
		Arsenal.por_municao("granadas", 0)
		j.armadura.global_position = posto.centro() + Vector3(0, 1.0, 5.0)
		j.armadura.velocity = Vector3.ZERO
		var t_mun := await _ate(func() -> bool: return Arsenal.municao("granadas") >= 2, 10.0)
		_ok(t_mun < INF and j.repondo_de == "o posto", "o posto não repôs as granadas (repõe: %s, granadas %d)" % [j.repondo_de, Arsenal.municao("granadas")])
		_diz("  o posto repôs 2 granadas em %.1f s" % t_mun)
		j.armadura.global_position = b.porta_modulo() + Vector3(0, 1.0, 3.0)
	else:
		_diz("  (sem granadas nesta partida: a munição no posto não foi conferida)")

	# ---- o posto cai: um coletor guardado nele e outro voltando para ele com carga
	ext.jazida["estoque"] = 15
	ext.deposito = 15.0
	var indo := [null]
	var t_volta := await _ate(func() -> bool:
		for c in b.coletores:
			if is_instance_valid(c) and c.estado == Coletor.Estado.VOLTANDO and c.destino == posto and c.carga > 0:
				indo[0] = c
				return true
		return false, 120.0)
	_ok(t_volta < INF, "nenhum coletor voltou com carga para o posto")
	var guardados: Array[Coletor] = []
	for c in b.coletores:
		if is_instance_valid(c) and c.casa == posto and c.estado == Coletor.Estado.EM_CASA:
			guardados.append(c)
	b._ao_cair(posto)
	await _segundos(1.0)
	var fugiram := 0
	for c in guardados:
		if c.estado != Coletor.Estado.MORTO and c.visible and c.destino == b.modulo:
			fugiram += 1
	_ok(not guardados.is_empty() and fugiram == guardados.size(), "o posto caiu com %d coletores guardados e %d saíram para o módulo" % [guardados.size(), fugiram])
	var refez: bool = indo[0] != null and (indo[0] as Coletor).destino == b.modulo
	_ok(refez, "o coletor que voltava para o posto não refez a volta para o módulo")
	await _segundos(0.6)
	_ok(not ext.na_rede, "o extrator longe continuou na rede depois que o posto caiu")
	var t_casa := await _ate(func() -> bool:
		for c in b.coletores:
			if is_instance_valid(c) and c.estado != Coletor.Estado.MORTO and c.estado != Coletor.Estado.EM_CASA:
				return false
		return true, 400.0)
	_ok(t_casa < INF, "os coletores do posto caído não chegaram ao módulo")
	var metal_fim := b.metal_entregue
	_diz("  o posto caiu: %d guardado(s) fugiu(ram), o que voltava com carga refez a volta: %s; todos no módulo em %.0f s" % [fugiram, refez, t_casa])
	_ok(metal_fim > 0, "o metal não entrou")
	_fim()


func _fim() -> void:
	Engine.time_scale = 1.0
	if _falhas.is_empty():
		print("POSTO OK (%d jazidas, %d no anel de fora, %d fissuras)" % [j.base.jazidas.size(), Num.JAZIDAS_LONGE, j.base.fissuras.size()])
		j.fechar(0)
	else:
		print("POSTO FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			_diz("  - " + f)
		j.fechar(1)


# ---------------------------------------------------------------- fotos

func fotografar(jogo: Jogo) -> void:
	j = jogo
	var b := j.base
	var pa := j.partida
	pa.metal = 100000
	pa.biomassa = 500
	pa.tempo = 99999.0
	pa.pesquisa.abertos.append("posto")
	var longe: Array[Dictionary] = []
	for jz in b.jazidas:
		if int(jz["max"]) == Num.JAZIDA_LONGE:
			longe.append(jz)
	var alvo: Dictionary = longe[0]
	var c0 := _lugar_do_posto(alvo)
	var posto := b.colocar("posto", c0, Vector2i(3, 3))
	posto.avancar(10000.0)
	var ext := b.colocar("extrator", alvo["cel"], Vector2i(2, 2))
	if ext:
		ext.avancar(10000.0)
		ext.deposito = Num.EXTRATOR_DEPOSITO
	# um trecho de muro do lado de fora do posto
	var fora := (posto.centro() - b.modulo.centro()).normalized()
	for k in range(-5, 6):
		var lado := Vector3(-fora.z, 0, fora.x)
		var c := b.cel(posto.centro() + fora * 14.0 + lado * k * 2.0)
		var mu := b.colocar("muro", c, Vector2i.ONE)
		if mu:
			mu.avancar(10000.0)
	for k in 2:
		b.pedir_coletor()
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 55.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	Engine.time_scale = 1.0
	await _esperar(60)
	var p := posto.centro()
	var para_modulo := (b.modulo.centro() - p).normalized()
	await _vista("de_frente", p + Vector3(7.5, 4.0, 9.5), p + Vector3(0, 1.6, 0))
	await _vista("garagem", p + Vector3(-9.0, 2.6, 3.5), p + Vector3(-2.6, 1.0, 0))
	await _vista("tremonha", p + Vector3(8.5, 2.4, -4.0), p + Vector3(3.2, 0.6, 0))
	await _vista("rele", p + Vector3(5.0, 7.0, -6.5) - para_modulo * 2.0, p + Vector3(1.95, 5.6, -1.95))
	await _vista("de_cima", p + Vector3(0.5, 22.0, 14.0), p)
	await _vista("com_a_jazida", p + Vector3(0, 30.0, 0) - para_modulo * 34.0, (p + alvo["pos"]) * 0.5)
	# os coletores trabalhando: acelera até um despejar no posto
	Engine.time_scale = 6.0
	var viu := await _ate(func() -> bool:
		for c in b.coletores:
			if is_instance_valid(c) and c.destino == posto and c.despejando():
				return true
		return false, 400.0)
	Engine.time_scale = 1.0
	if viu < INF:
		await _vista("despejando", p + Vector3(9.0, 3.0, -3.0), p + Vector3(4.2, 0.6, 0))
	# a visão do drone com o muro: os anéis do módulo e do posto
	j.drone.abrir()
	j.drone.escolha = VistaDrone.OPCOES.find("muro")
	j.drone.foco = p
	await _esperar(30)
	_n += 1
	await j.foto("posto_%d_drone_muro" % _n)
	j.drone.fechar()
	j.fechar(0)


func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	_n += 1
	var chao := TerrenoTeste.altura(de.x, de.z) + 0.6
	de.y = maxf(de.y, chao)
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _esperar(12)
	await j.foto("posto_%d_%s" % [_n, nome])


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
