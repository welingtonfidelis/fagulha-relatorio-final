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
	if "--torre" in OS.get_cmdline_user_args():
		await _torre_atirando()
		print("FOTO TORRE OK (%d fotos)" % _n)
		j.fechar(0)
		return
	if "--gosma" in OS.get_cmdline_user_args():
		await _gosma()
		print("FOTO GOSMA OK (%d fotos)" % _n)
		j.fechar(0)
		return
	if "--lugares" in OS.get_cmdline_user_args():  # os lugares de pesquisa de perto e de longe (doc §51)
		var fl := FotoLugares.new()
		add_child(fl)
		await fl.fotografar(j, cam)
		j.fechar(0)
		return
	if "--pouso" in OS.get_cmdline_user_args():  # o drone pousado nas costas do módulo e decolando (doc §53)
		await _pouso()
		print("FOTO POUSO OK (%d fotos)" % _n)
		j.fechar(0)
		return
	if "--estudo" in OS.get_cmdline_user_args():  # o robô estudando um lugar e o conserto pelo drone (doc §51)
		var fe := FotoEstudo.new()
		add_child(fe)
		await fe.fotografar(j, cam)
		j.fechar(0)
		return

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
	var olho := Vector3(2.2, 1.4, -3.4) if b.pousado else Vector3(2.5, 0.8, 3.0)  # pousado, ele fica nas costas do módulo
	await _vista("drone", b._drone.global_position + olho, b._drone.global_position)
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


## A torre atirando de perto (doc §48), com `--foto-base --torre`: o clarão na ponta do cano, as cápsulas
## saindo pelo lado e as que já estão no chão. Logo depois de um tiro o tempo quase para, para o clarão durar.
func _torre_atirando() -> void:
	var b := j.base
	var mc := b.modulo.centro()
	var torre: Predio = null
	var melhor := -INF
	for t in b.prontos("torre"):  # a do lado mais aberto para a câmera (sul da base)
		if t.global_position.z - mc.z > melhor:
			melhor = t.global_position.z - mc.z
			torre = t
	if torre == null:
		push_error("FOTO TORRE: nenhuma torre")
		return
	var tp := torre.global_position
	var fora := Vector3(tp.x - mc.x, 0, tp.z - mc.z).normalized()
	var sim: Object = j.enxame.sim
	sim.soltar(60, tp + fora * 17.0, 4.0, 0)
	await _ate_tiros(torre, 6)
	var cab: Node3D = torre._cabeca
	await _no_tiro(torre)
	await _vista("torre_clarao", cab.to_global(Vector3(1.7, 0.45, 2.6)), cab.to_global(Vector3(0, 0.05, 1.5)))
	await _no_tiro(torre)
	await _vista("torre_capsulas_saindo", cab.to_global(Vector3(3.4, 0.9, 2.2)), cab.to_global(Vector3(0.9, -1.0, 0.3)))
	await _no_tiro(torre)
	await _vista("torre_de_tras", cab.to_global(Vector3(1.7, 1.2, -3.2)), cab.to_global(Vector3(-0.3, -0.4, 6.0)))
	Engine.time_scale = 1.0
	sim.soltar(60, tp + fora * 17.0, 4.0, 0)
	await _ate_tiros(torre, 30)
	var caps := get_tree().current_scene.get_node_or_null("Capsulas") as Capsulas
	var meio := tp
	if caps:
		var soma := Vector3.ZERO
		var n := 0
		for k in caps._usadas:
			if caps._estado[k] == Capsulas.NO_CHAO and caps._pos[k].distance_to(tp) < 6.0:
				soma += caps._pos[k]
				n += 1
		if n > 0:
			meio = soma / float(n)
		print("  cápsulas: %d soltas, %d no chão perto da torre" % [caps.soltas, n])
	var lado := (meio - tp)
	lado.y = 0.0
	lado = lado.normalized() if lado.length() > 0.1 else Vector3.RIGHT
	await _vista("torre_capsulas_chao", meio + lado * 1.6 + lado.cross(Vector3.UP) * 0.9 + Vector3(0, 1.1, 0), meio)
	Engine.time_scale = 1.0


## O impacto visceral (doc §49), com `--foto-base --gosma`: a bala entrando num inseto e um morrendo (o tempo quase
## para no instante), o chão depois da luta, e as marcas de bala no chão e no muro.
func _gosma() -> void:
	var b := j.base
	var mc := b.modulo.centro()
	var torre: Predio = null
	var melhor := -INF
	for t in b.prontos("torre"):
		if t.global_position.z - mc.z > melhor:
			melhor = t.global_position.z - mc.z
			torre = t
	if torre == null:
		push_error("FOTO GOSMA: nenhuma torre")
		return
	var tp := torre.global_position
	var fora := Vector3(tp.x - mc.x, 0, tp.z - mc.z).normalized()
	var lado := fora.cross(Vector3.UP).normalized()
	var campo := tp + fora * 13.0  # o chão aberto na frente da torre, fora do muro
	campo.y = TerrenoTeste.altura(campo.x, campo.z)
	var sim: Object = j.enxame.sim
	var v := Visceral.da_cena(self)
	# um corredor sozinho longe da torre (fora do alcance), no chão aberto
	var longe := campo + fora * 15.0
	sim.soltar(1, longe, 0.5, 0)
	sim.soltar(1, longe + lado * 9.0, 0.5, 0)
	await _segundos(0.4)
	# o acerto: um tiro nosso, fraco; o tempo quase para quando o brilho do golpe (que já existia) apagou
	var q := _inseto_perto(sim, longe)
	var de := q - fora * 5.0 + lado * 1.5 + Vector3(0, 0.6, 0)
	var r: Dictionary = sim.segmento(de, q + (q - de).normalized() * 1.5, 0.3, 0.01)
	SonsJogo.acerto(self, r, de)
	await _segundos(0.3)
	Engine.time_scale = 0.03
	var p: Vector3 = r.get("ponto", q)
	var vem := (p - de).normalized()
	var de_lado := Vector3(vem.x, 0, vem.z).normalized().cross(Vector3.UP)
	await _vista("gosma_acerto", p + de_lado * 4.2 + vem * 0.6 + Vector3(0, 1.0, 0), p + vem * 0.6)
	# a morte: o outro, de uma vez; o esguicho para cima e os pedaços saindo
	Engine.time_scale = 1.0
	q = _inseto_perto(sim, longe + lado * 9.0)
	sim.area(q, 0.3, 99999.0)
	await _segundos(0.12)
	Engine.time_scale = 0.03
	await _vista("gosma_morte", q + fora * 3.8 - lado * 2.6 + Vector3(0, 1.6, 0), q + Vector3(0, 0.5, 0))
	Engine.time_scale = 1.0
	await _segundos(2.0)
	await _vista("gosma_morte_depois", q + fora * 3.0 - lado * 2.0 + Vector3(0, 2.2, 0), q)
	# uma leva maior: as torres atiram um pouco e o resto cai, uns por quadro, como numa granada
	Engine.time_scale = 1.0
	for esp in [0, 0, 1, 5, 6, 4]:
		sim.soltar(5, campo + fora * 5.0 + lado * randf_range(-4, 4), 2.5, esp)
	await _segundos(2.5)
	var ids: PackedInt32Array = sim.perto(campo, 40.0, 200)
	var onde: Array[Vector3] = []
	for i in ids:
		onde.append(sim.posicao(i))
	for n in onde.size():
		sim.area(onde[n], 0.4, 99999.0)
		if n % 6 == 5:
			await get_tree().process_frame
	sim.area(campo, 40.0, 99999.0)
	await _segundos(3.0)
	var meio := v.meio_das_manchas(60)
	if not meio.is_finite():
		meio = campo
	print("  gosma: %s, %d mortes, %d pedaços" % [v.numeros(), int(Visceral.contagem.get("morte", 0)), int(Visceral.contagem.get("pedaco", 0))])
	await _vista("gosma_chao", meio + fora * 7.0 + lado * 2.0 + Vector3(0, 4.5, 0), meio)
	await _vista("gosma_chao_perto", meio + lado * 2.2 + fora * 1.0 + Vector3(0, 1.5, 0), meio)
	# as marcas de bala: uma rajada no chão aberto e outra no muro (a mesma `Visceral.bateu` do tiro do robô)
	var alvo_chao := campo - lado * 6.0
	alvo_chao.y = TerrenoTeste.altura(alvo_chao.x, alvo_chao.z)
	de = alvo_chao - fora * 9.0 + Vector3(0, 2.5, 0)
	for n in 7:
		var pt := alvo_chao + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
		pt.y = TerrenoTeste.altura(pt.x, pt.z)
		Visceral.bateu(self, pt, pt - de)
	await _segundos(0.08)
	Engine.time_scale = 0.03
	await _vista("bala_chao_tufo", alvo_chao + fora * 3.4 - lado * 1.5 + Vector3(0, 1.5, 0), alvo_chao + Vector3(0, 0.3, 0))
	Engine.time_scale = 1.0
	await _segundos(2.0)
	await _vista("bala_chao_marcas", alvo_chao + fora * 1.8 - lado * 1.0 + Vector3(0, 1.8, 0), alvo_chao)
	# o muro: um raio de fora para o módulo acha a parede
	var olho := campo - lado * 3.0 + Vector3(0, 1.4, 0)
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(olho, Vector3(mc.x, olho.y, mc.z), 1 | 2))
	if not hit.is_empty():
		var parede: Vector3 = hit["position"]
		var normal: Vector3 = hit["normal"]
		var vai := (parede - olho).normalized()
		for n in 9:
			var pt := parede + (lado * randf_range(-1.0, 1.0) + Vector3(0, randf_range(-0.6, 0.7), 0)).slide(normal)
			Visceral.bateu(self, pt, vai)
		await _segundos(0.05)
		Engine.time_scale = 0.03
		await _vista("bala_muro", parede + normal * 3.2 + lado * 1.0 + Vector3(0, 0.3, 0), parede)
		Engine.time_scale = 1.0
		await _segundos(1.5)
		await _vista("bala_muro_marcas", parede + normal * 2.2 + lado * 0.5 + Vector3(0, 0.2, 0), parede)
	Engine.time_scale = 1.0


## O inseto vivo mais perto de `p` (onde ele está agora).
func _inseto_perto(sim: Object, p: Vector3) -> Vector3:
	var ids: PackedInt32Array = sim.perto(p, 25.0, 64)
	var melhor := p
	var d := INF
	for i in ids:
		var q: Vector3 = sim.posicao(i)
		if q.distance_to(p) < d:
			d = q.distance_to(p)
			melhor = q
	return melhor + Vector3(0, 0.45, 0)


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Espera a torre dar mais `n` tiros (no máximo uns 20 s).
func _ate_tiros(torre: Predio, n: int) -> void:
	Engine.time_scale = 1.0
	var antes := torre.tiros
	for i in 1200:
		await get_tree().process_frame
		if torre.tiros >= antes + n:
			return


## Espera o próximo tiro e quase para o tempo logo depois dele.
func _no_tiro(torre: Predio) -> void:
	Engine.time_scale = 1.0
	var antes := torre.tiros
	for i in 300:
		await get_tree().process_frame
		if torre.tiros > antes:
			break
	Engine.time_scale = 0.03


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


## Doc §53: o drone pousado na plataforma (de perto e com o módulo inteiro) e subindo reto para uma obra.
func _pouso() -> void:
	var b := j.base
	var t := 0.0
	while t < 20.0 and not (b.pousado and b._giro < 0.01):
		await get_tree().process_frame
		t += get_process_delta_time()
	var pad := b.modulo.pouso()
	var mc := b.modulo.centro()
	await _vista("pousado", pad + Vector3(2.6, 1.5, -3.2), pad + Vector3(0, 0.2, 0))
	await _vista("pousado_modulo", mc + Vector3(-9, 5.5, -13), mc + Vector3(0, 3.0, -2.0))
	var c := b.cel(mc) + Vector2i(-8, -8)
	for r in 6:
		if b.cabe("poste", c, Vector2i(1, 1)) == "":
			break
		c += Vector2i(-1, 0)
	b.colocar("poste", c, Vector2i(1, 1))
	t = 0.0
	while t < 5.0 and b._drone.global_position.y < pad.y + Num.DRONE_SOBE * 0.6:
		await get_tree().process_frame
		t += get_process_delta_time()
	await _vista("decolando", mc + Vector3(-9, 5.5, -13), b._drone.global_position + Vector3(0, -1.5, 0))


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
