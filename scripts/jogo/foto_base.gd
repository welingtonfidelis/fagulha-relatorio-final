class_name FotoBase
extends Node
## Fotos da base (doc §32): `godot --path . -- --foto-base [--bioma=<nome> --semente=N]` monta a base das baterias
## com os prédios da Etapa 2, uma fila de postes e um extrator longe, põe os coletores para trabalhar e tira
## vistas de perto de cada coisa em tools/capturas/base_<n>_<nome>.png, e fecha.

var j: Jogo
var cam: Camera3D
var _n := 0


func fotografar(jogo: Jogo) -> void:
	j = jogo
	var b := j.base
	var tj := TesteJogo.new()
	add_child(tj)
	tj.montar_base(j)
	var t2 := TesteEtapa2.new()
	add_child(t2)
	t2.j = j
	var m := b.cel(b.modulo.centro())
	j.partida.metal = 100000
	j.partida.tempo = 99999.0
	j.partida.biomassa = 300
	for nome: String in Num.PROJETOS_ORDEM:
		if not j.partida.pesquisa.abertos.has(nome):
			j.partida.pesquisa.abertos.append(nome)
	var antena := t2._por("antena", m + Vector2i(-17, -8))
	var cilindro := t2._por("cilindro", m + Vector2i(16, -9))
	var forja := t2._por("forja", m + Vector2i(17, 4))
	var digestor := t2._por("digestor", m + Vector2i(-17, 5))
	# a fila de postes até a jazida de 900 do leste (86, 40), com um extrator nela
	for k in 4:
		t2._por("poste", m + Vector2i(18 + k * 8, 6 + k * 2))
	var longe: Dictionary = b.jazida_perto(Vector3(86, 0, 40), 6.0)
	var ext_longe: Predio = null
	if not longe.is_empty():
		ext_longe = b.colocar("extrator", longe["cel"], Vector2i(2, 2))
		if ext_longe:
			ext_longe.avancar(10000.0)
	t2._por("poste", m + Vector2i(-26, -12))
	var f: Dictionary = b.fissuras[0]
	var g := b.colocar("geotermico", f["cel"], Vector2i(2, 2))
	if g:
		g.avancar(10000.0)
	# os extratores cheios: os coletores saem logo
	for p in b.extratores():
		p.deposito = Num.EXTRATOR_DEPOSITO
	j.partida.metal = 5000

	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 55.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	Engine.time_scale = 1.0
	await _esperar(60)

	var mc := b.modulo.centro()
	await _vista("geral", mc + Vector3(34, 40, 52), mc + Vector3(0, 0, 2))
	# o peso da base na vista geral: com e sem ela
	var com := _peso()
	b.visible = false
	await _esperar(4)
	var sem := _peso()
	b.visible = true
	# as malhas de cada tipo de prédio, das jazidas e dos coletores
	var cont := {}
	for no in b.find_children("*", "MeshInstance3D", true, false):
		var dono := no.get_parent()
		var chave := "outro"
		while dono and dono != b:
			if dono is Predio:
				chave = (dono as Predio).tipo
				break
			if dono is Coletor:
				chave = "coletor"
				break
			dono = dono.get_parent()
		if chave == "outro":
			for jz: Dictionary in b.jazidas:
				if (jz["visual"] as Node).is_ancestor_of(no):
					chave = "jazida"
		cont[chave] = cont.get(chave, 0) + 1
	print("FOTO BASE: malhas por tipo ", cont)
	print("FOTO BASE: a vista geral com %d chamadas de desenho e %d objetos; sem a base, %d e %d" % [com.x, com.y, sem.x, sem.y])
	await _vista("drone", b._drone.global_position + Vector3(2.5, 0.8, 3.0), b._drone.global_position)
	await _vista("modulo", mc + Vector3(9, 3.5, 13), mc + Vector3(0, 3, 0))
	# o portão e o muro, de fora, com a torre atrás
	var portao := _primeiro("portao")
	if portao:
		await _vista("portao", portao.centro() + Vector3(7, 2.5, 13), portao.centro() + Vector3(-1, 1.5, 0))
	var torre := _primeiro("torre")
	if torre:
		await _vista("torre", torre.centro() + Vector3(4, 4.5, 5), torre.centro() + Vector3(0, 3, 0))
	var paineis := b.prontos("painel")
	if not paineis.is_empty():
		var p0: Predio = paineis[0]
		await _vista("painel", p0.centro() + Vector3(5, 3, 6), p0.centro())
	# a jazida livre (a de 900 do sudoeste) e o extrator longe
	var livre: Dictionary = b.jazida_perto(Vector3(-70, 0, -76), 6.0)
	if not livre.is_empty():
		var jp: Vector3 = livre["pos"]
		await _vista("jazida", jp + Vector3(4, 2.2, 5), jp + Vector3(0, 0.6, 0))
	var rica: Dictionary = b.jazida_perto(Vector3(160, 0, -60), 6.0)
	if not rica.is_empty():
		var rp: Vector3 = rica["pos"]
		await _vista("jazida_rica", rp + Vector3(6, 3, 7), rp + Vector3(0, 1.0, 0))
	if ext_longe:
		await _vista("extrator", ext_longe.centro() + Vector3(7, 4, 8), ext_longe.centro() + Vector3(0, 2.5, 0))
		await _vista("postes", ext_longe.centro() + Vector3(-12, 7, 18), mc + Vector3(10, 2, 0))
	# de cima, como o robô voando: os brilhos pequenos (cristais, água, metal) viram focos com o glow
	var ext0: Predio = null
	for p in b.extratores():
		if p != ext_longe:
			ext0 = p
			break
	if ext0:
		var ec := ext0.centro()
		var para_base := (mc - ec).normalized()
		await _vista("voo_1", ec - para_base * 30.0 + Vector3(0, 22, 0), ec + Vector3(0, 2, 0))
		await _vista("voo_2", ec + Vector3(para_base.z, 0, -para_base.x) * 35.0 + Vector3(0, 30, 0), ec + Vector3(0, 2, 0))
		await _vista("voo_3", ec + para_base * 45.0 + Vector3(0, 40, 0), ec)
	for p: Predio in [antena, digestor, forja, cilindro, g]:
		if p:
			var para := (mc - p.centro()).normalized()
			await _vista(p.tipo, p.centro() + para * 9.0 + Vector3(3, 4, 0), p.centro() + Vector3(0, 1.5, 0))

	# os coletores trabalhando: espera um sair e chegar perto de um extrator
	Engine.time_scale = 3.0
	var achou: Coletor = null
	for i in 900:
		await get_tree().process_frame
		for c in b.coletores:
			if is_instance_valid(c) and c.estado == Coletor.Estado.CARREGANDO:
				achou = c
				break
		if achou:
			break
	Engine.time_scale = 1.0
	if achou:
		var cp := achou.global_position
		var frente := achou.global_transform.basis.z
		await _vista("coletor_doca", cp + frente * 3.0 + achou.global_transform.basis.x * 2.0 + Vector3(0, 1.6, 0), cp + Vector3(0, 0.5, 0))
		Engine.time_scale = 2.0
		for i in 600:
			await get_tree().process_frame
			if achou.estado == Coletor.Estado.VOLTANDO and achou.global_position.distance_to(cp) > 6.0:
				break
		Engine.time_scale = 1.0
		cp = achou.global_position
		var lado := achou.global_transform.basis.x
		await _vista("coletor_andando", cp + lado * 2.6 + achou.global_transform.basis.z * 1.5 + Vector3(0, 1.0, 0), cp + Vector3(0, 0.5, 0))
	else:
		print("FOTO BASE: nenhum coletor carregou")
	# a entrega (doc §39): a caçamba virada na tremonha, e um coletor passando pela porta da garagem
	var tm := b.tremonha_doca()
	if await _esperar_coletor(func(c: Coletor) -> bool: return c.despejando() and c._fase_t > 1.0):
		await _vista("coletor_tremonha", tm + Vector3(2.2, 1.9, 3.6), tm + Vector3(-0.8, 0.5, 0))
		await _vista("tremonha_de_cima", tm + Vector3(0.4, 3.2, 1.6), tm + Vector3(-1.0, 0.3, 0))
	else:
		print("FOTO BASE: nenhum coletor despejou")
	# sem metal nos extratores, quem despeja volta para a garagem
	for p in b.extratores():
		p.deposito = 0.0
	var gp := b.garagem_porta()
	var na_porta := func(c: Coletor) -> bool:
		var p := c.global_position
		return c.visible and p.x > gp.x + 0.15 and p.x < gp.x + 1.4 and absf(p.z - gp.z) < 0.4 and b.modulo.garagem > 0.9
	if await _esperar_coletor(na_porta):
		await _vista("coletor_garagem", gp + Vector3(-3.2, 1.7, 3.4), gp + Vector3(0.8, 0.6, 0))
	else:
		print("FOTO BASE: nenhum coletor passou pela garagem")
	await _esperar_coletor(func(_c: Coletor) -> bool: return b.modulo.garagem <= 0.0 and b.livre_tremonha(null))
	await _vista("garagem_fechada", gp + Vector3(-4.0, 2.0, 3.0), gp + Vector3(0.9, 0.7, 0))
	await _vista("tremonha_vazia", tm + Vector3(1.6, 2.4, 2.6), tm + Vector3(-1.1, 0.3, 0))

	# a solda do drone numa obra, vista de onde fica a câmera do robô: três quadros seguidos
	j.partida.metal = 5000
	var obra: Predio = null
	for d in [Vector2i(5, 4), Vector2i(-6, 5), Vector2i(4, -6), Vector2i(-5, -6)]:
		obra = b.colocar("torre", b.cel(mc) + d, Vector2i.ONE)
		if obra:
			break
	if obra:
		for i in 600:
			await get_tree().process_frame
			if b._drone.global_position.distance_to(obra.centro() + Vector3(0, Num.DRONE_ALTURA, 0)) < 0.5:
				break
		var oc := obra.centro()
		var de_robo := (oc - mc).normalized()
		for k in 3:
			await _vista("solda_%d" % (k + 1), oc + de_robo * 6.0 + Vector3(1.5, 3.6, 0), oc + Vector3(0, 0.6, 0))
	else:
		print("FOTO BASE: não deu para pôr a obra da solda")

	# o estrago: um trecho do muro e uma torre mordidos
	var muros := b.prontos("muro")
	for k in mini(6, muros.size()):
		var mu: Predio = muros[k]
		j.enxame.sim.definir_vida_estrutura(mu.estr_id, mu.vida_max * (0.15 + 0.14 * k))
	if not muros.is_empty():
		await _esperar(10)
		var m0: Predio = muros[2]
		var fora := (m0.centro() - mc).normalized()
		await _vista("estrago", m0.centro() + fora * 7.0 + Vector3(2, 2.5, 0), m0.centro() + Vector3(0, 1.4, 0))
	# o menu do drone (doc §33): as cartas com as miniaturas, a torre escolhida e o quadro dela
	var d := j.drone
	j.hud_jogo.visible = true
	d.abrir()
	d.usando_mouse = false
	d.yaw = 0.6
	d.dist = 70.0
	d.foco = mc + Vector3(4, 0, 10)
	d.escolha = VistaDrone.OPCOES.find("torre")
	await _esperar(20)
	await _foto_drone("menu")
	# a reciclagem: um retângulo arrastado num canto do muro
	if muros.size() > 12:
		var alvo: Predio = muros[12]
		d.escolha = VistaDrone.OPCOES.find("reciclar")
		d.foco = alvo.centro()
		d.dist = 55.0
		d.recicla_de = alvo.cel + Vector2i(4, 3)
		await _esperar(20)
		await _foto_drone("reciclar")
		print("FOTO BASE: a reciclagem marcou %d prédios, volta %d de metal" % [d.selecao.size(), d.volta])
		# solta: desmonta, com as faíscas e o metal subindo
		d._soltar()
		await _esperar(14)
		await _foto_drone("reciclando")
	d.fechar()
	print("FOTO BASE OK (%d fotos)" % _n)
	j.fechar(0)


func _peso() -> Vector2i:
	return Vector2i(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))


func _primeiro(tipo: String) -> Predio:
	var l := j.base.prontos(tipo)
	return l[0] if not l.is_empty() else null


## Acelera o tempo até um coletor cumprir `cond` (no máximo uns 90 s de jogo); true se achou.
func _esperar_coletor(cond: Callable) -> bool:
	var b: Base = j.base
	Engine.time_scale = 2.0
	for i in 2700:
		await get_tree().process_frame
		for c in b.coletores:
			if is_instance_valid(c) and c.estado != Coletor.Estado.MORTO and cond.call(c):
				Engine.time_scale = 1.0
				return true
	Engine.time_scale = 1.0
	return false


func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	_n += 1
	var chao := TerrenoTeste.altura(de.x, de.z) + 0.6
	de.y = maxf(de.y, chao)
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _esperar(12)
	await j.foto("base_%d_%s" % [_n, nome])


func _foto_drone(nome: String) -> void:
	_n += 1
	await j.foto("base_%d_%s" % [_n, nome])


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
