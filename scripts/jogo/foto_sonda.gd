class_name FotoSonda
extends Node
## Fotos do jogo da sonda (relatório §149): `godot --path . -- --foto-sonda [--bioma=deserto]`, em
## tools/capturas/sonda/NN_nome.png (a folha: python3 tools/folha_telas.py sonda).
##
## A sonda joga sozinha o ciclo inteiro, com as contas no caminho:
##   - o começo: o andador pilotado, o drone guardado nas costas, as pontas das patas novas;
##   - o estudo de um lugar de nível 1: o drone sai e circula; a horda vem e a sonda atira sozinha no inseto mais
##     perto do drone; no fim, a experiência; longe do lugar, a horda desiste;
##   - o conserto (relatório §150): o corpo ferido não sara sozinho; pedido, os drones de manutenção vêm da base,
##     não soldam com a sonda andando e soldam com ela parada;
##   - as melhorias (relatório §151): a lista aberta e as sete pedidas; os drones de manutenção trazem e instalam
##     uma a uma com a sonda parada; uma luta no meio manda os drones de volta e a base os manda de novo na calma;
##     a corrida e as pernas rápidas medidas;
##   - a morte do corpo: a sucata, o drone voando para a base e o corpo novo, com as melhorias;
##   - a morte do drone: a tela do fim.

var j: Jogo
var so: ModoSonda
var cam: Camera3D
var _n := 0
var _sim: Object
var _atirando := false
var _sem_tiro := false
var _grudados_max := 0  # o mais de insetos grudados no drone num quadro (relatório §150: tem de ser 0)


func fotografar(jogo: Jogo) -> void:
	j = jogo
	so = j.sonda_no
	_sim = j.enxame.sim
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/sonda"))
	await _segundos(2.5)
	var c := so.corpo
	print("SONDA FOTO: pilotando %s, estado %d, vida %d, metralhadoras %d, foguetes %s" % [j.pilotando(), c.estado,
		int(c.vida), c.andador.metralhas.size(), "não" if c.sem_foguetes else "sim"])
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.fov = 45.0
	j.add_child(cam)
	await _tela("comeco")
	var a := c.andador.global_position
	var fr := -c.andador.global_basis.z
	await _vista("sonda_de_lado", a + c.andador.global_basis.x * 7.5 + Vector3(0, 2.6, 0) + fr * 2.0, a + Vector3(0, 1.4, 0))
	await _vista("sonda_de_tras", a - fr * 7.0 + Vector3(0, 4.0, 0), a + Vector3(0, 1.6, 0))
	await _vista("pe_de_perto", a + c.andador.global_basis.x * 3.6 + fr * 2.4 + Vector3(0, 0.7, 0), c.andador.pes["FD"].global_position + Vector3(0, -0.2, 0))
	# o lugar de nível 1 mais perto da base, com uma metralhadora só
	var l := _lugar_nivel(1)
	if l.is_empty():
		print("SONDA FOTO: nenhum lugar de nível 1")
		j.fechar(1)
		return
	if "--sem-tiro" in OS.get_cmdline_user_args():
		# a prova do drone: a sonda parada sem atirar, a 20 m do lugar; quem morde o drone?
		_sem_tiro = true
		await _estudo(l, false)
		print("SONDA FOTO OK (sem tiro)")
		j.fechar(0)
		return
	if not await _estudo(l, true):
		return
	# longe do lugar: a horda desiste
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	await _segundos(2.0)
	if so.luta:
		_por_sonda(lp - de_onde * (ModoSonda.DESISTE + 20.0), lp - de_onde * 200.0)
		await _segundos(1.0)
		print("SONDA FOTO: longe do lugar: a horda segue? %s (vivos %d)" % [so.luta, int(_sim.vivos())])
	# as melhorias (com o drone guardado e a horda longe)
	var t1 := Time.get_ticks_msec()
	while (so.estado != ModoSonda.Drone.GUARDADO or so.luta) and Time.get_ticks_msec() - t1 < 15000:
		await get_tree().process_frame
	# o conserto no campo: 60 m além do lugar, do lado de fora da base
	_por_sonda(lp + de_onde * 60.0, lp + de_onde * 200.0)
	await _segundos(1.0)
	await _conserto()
	print("SONDA FOTO: pode abrir as melhorias? %s" % ("sim" if so._pode_menu() == "" else so._pode_menu()))
	so.xp += 1400
	so.abrir_menu()
	await _segundos(0.4)
	await _tela("melhorias")
	for i in ModoSonda.MELHORIAS.size():
		so.sel = i + 1  # (a linha 0 é o conserto)
		so.comprar()
	so.fechar_menu()
	await _entrega()
	var an := so.corpo.andador
	print("SONDA FOTO: melhorias %s: metralhadoras %d, foguetes %s, vida %d de %d, drone %d de %d, estudo de nível 3 em %d s" % [
		so.compradas, an.metralhas.size(), "não" if so.corpo.sem_foguetes else "sim", int(so.corpo.vida), int(so.corpo.vida_max),
		int(so.drone.vida), int(so.drone.vida_max), int(so.tempo_estudo(3))])
	await _correr()
	a = an.global_position
	fr = -an.global_basis.z
	await _segundos(0.5)
	await _vista("sonda_melhorada", a + an.global_basis.x * 6.5 + fr * 4.5 + Vector3(0, 3.2, 0), a + Vector3(0, 1.8, 0))
	# um lugar de nível 3, com as melhorias
	var l3 := _lugar_nivel(3)
	if not l3.is_empty():
		so.corpo.vida = so.corpo.vida_max
		so.drone.vida = so.drone.vida_max
		if not await _estudo(l3, false):
			return
		await _segundos(1.0)
		if so.luta:
			var p3: Vector3 = l3["pos"]
			_por_sonda(p3 - Vector3(p3.x, 0, p3.z).normalized() * (ModoSonda.DESISTE + 20.0), Vector3.ZERO)
			await _segundos(1.0)
	# a morte do corpo
	so.corpo.vida = 1.0
	so.corpo._mordido(10.0)
	await _segundos(1.5)
	print("SONDA FOTO: corpo destruído: estado do drone %d" % so.estado)
	await _tela("corpo_caiu")
	Engine.time_scale = 4.0
	var t0 := Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.PARA_BASE and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _segundos(0.5)
	await _tela("drone_na_base")
	Engine.time_scale = 4.0
	t0 = Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.NA_BASE and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _segundos(2.0)
	an = so.corpo.andador
	print("SONDA FOTO: corpo novo %d: pilotando %s, metralhadoras %d, foguetes %s, vida %d, drone estado %d" % [so.corpos,
		j.pilotando(), an.metralhas.size(), "não" if so.corpo.sem_foguetes else "sim", int(so.corpo.vida_max), so.estado])
	await _tela("corpo_novo")
	# a morte do drone
	l = _lugar_nivel(1)
	if l.is_empty():
		l = so.lugar_mais_perto()
	lp = l["pos"]
	de_onde = Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
	await _segundos(1.0)
	so._comecar_estudo(so.lugar_perto())
	await _segundos(2.0)
	so.drone.vida = 1.0
	so.drone.levar_mordida(10.0)
	await _segundos(1.5)
	print("SONDA FOTO: o drone caiu: fase %d, %s" % [j.partida.fase, j.partida.motivo])
	await _tela("fim")
	print("SONDA FOTO OK (%d fotos)" % _n)
	j.fechar(0)


## O conserto pedido (relatório §150): o corpo ferido não sara sozinho; os drones vêm da base; andando, não soldam;
## parada, soldam até o fim e voltam.
func _conserto() -> void:
	var c := so.corpo
	c.vida = c.vida_max * 0.5 + 10.0
	c._mordido(10.0)  # (as marcas do estrago)
	var v0 := c.vida
	await _segundos(3.0)
	print("SONDA FOTO: conserto: corpo ferido %d de %d; sarou sozinho em 3 s? %s" % [int(v0), int(c.vida_max), "sim" if c.vida > v0 + 0.5 else "não"])
	so.sel = 0
	so.comprar()
	print("SONDA FOTO: conserto pedido: drones %d, estado %d, a %d m" % [so._manut.size(), so.manut, roundi(so._falta_manut())])
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 3.0
	while so.manut == ModoSonda.Manut.INDO and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA FOTO: os drones chegaram em %.1f s de jogo (estado %d)" % [(Time.get_ticks_msec() - t0) / 1000.0 * 3.0, so.manut])
	# andando: não soldam
	c.auto = true
	c.auto_comando = Vector2(0, 1)
	await _segundos(0.6)
	var v1 := c.vida
	await _segundos(1.5)
	print("SONDA FOTO: andando: parada %s, soldou? %s" % [so.parada, "sim" if c.vida > v1 + 0.5 else "não"])
	await _tela("conserto_andando")
	c.auto_comando = Vector2.ZERO
	await _segundos(1.5)
	var a := c.andador.global_position
	var fr := -c.andador.global_basis.z
	await _vista("consertando", a + c.andador.global_basis.x * 6.0 + fr * 5.0 + Vector3(0, 3.5, 0), a + Vector3(0, 2.0, 0))
	await _tela("conserto_tela")
	t0 = Time.get_ticks_msec()
	while so.manut == ModoSonda.Manut.CONSERTANDO and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	c.auto = false
	print("SONDA FOTO: conserto: corpo %d de %d em %.1f s, %d devolvidos, consertos %d, estado %d" % [int(c.vida), int(c.vida_max),
		(Time.get_ticks_msec() - t0) / 1000.0, roundi(so.conserto_feito), so.consertos, so.manut])
	Engine.time_scale = 3.0
	t0 = Time.get_ticks_msec()
	while so.manut != ModoSonda.Manut.NADA and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA FOTO: os drones de manutenção voltaram: estado %d, drones %d" % [so.manut, so._manut.size()])


## As peças pedidas chegando (relatório §151): os drones vêm, instalam uma a uma com a sonda parada; uma luta no
## meio os manda de volta, e a base os manda de novo na calma.
func _entrega() -> void:
	print("SONDA FOTO: entrega: %d peças pedidas, drones %d, estado %d, a %d m" % [so.pendentes.size(), so._manut.size(), so.manut, roundi(so._falta_manut())])
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 3.0
	while so.instaladas < 1 and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _segundos(1.5)
	await _tela("instalando")
	# a luta no meio: os drones voltam, o pedido fica
	so.luta = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	so.luta = false
	var parou := so.manut == ModoSonda.Manut.VOLTANDO
	print("SONDA FOTO: entrega: a luta no meio: os drones voltaram? %s; faltam %d peças; retomar em %.1f s" % [parou, so.pendentes.size(), so._retomar_t])
	Engine.time_scale = 3.0
	t0 = Time.get_ticks_msec()
	while (not so.pendentes.is_empty() or so.manut != ModoSonda.Manut.NADA) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA FOTO: entrega: %d instaladas, %d retomadas, faltam %d, estado %d (%.1f s reais)" % [so.instaladas, so.retomadas,
		so.pendentes.size(), so.manut, (Time.get_ticks_msec() - t0) / 1000.0])


## A velocidade andando e correndo (as pernas rápidas e a marcha de corrida, relatório §151).
func _correr() -> void:
	var c := so.corpo
	c.auto = true
	c.auto_comando = Vector2(0, 1)
	await _segundos(2.5)
	var anda := Vector2(c.andador.vel.x, c.andador.vel.z).length()
	c.auto_potencia = true
	await _segundos(2.5)
	var corre := Vector2(c.andador.vel.x, c.andador.vel.z).length()
	c.auto_potencia = false
	c.auto_comando = Vector2.ZERO
	await _segundos(1.5)
	c.auto = false
	print("SONDA FOTO: andando %.1f m/s, correndo %.1f m/s (antes 3,4 sem corrida)" % [anda, corre])


func _physics_process(_delta: float) -> void:
	if not _atirando or _sem_tiro or so == null or so.corpo == null or so.corpo.destruido:
		return
	# como um jogador: primeiro o inseto mais perto do drone (a até 15 m dele), depois o que morde a sonda, depois
	# o mais perto do drone que vem vindo. Com insetos colados, a pancada
	var corpo_p := so.corpo.andador.global_position
	var melhor := _mais_perto(so.drone.global_position, 15.0)
	if not melhor.is_finite():
		melhor = _mais_perto(corpo_p, 10.0)
	if not melhor.is_finite():
		melhor = _mais_perto(so.drone.global_position, 45.0)
	so.corpo.auto_mira = melhor + Vector3(0, 0.3, 0) if melhor.is_finite() else Vector3.INF
	so.corpo.auto_metralha = melhor.is_finite()
	if (_sim.perto(corpo_p, 4.0, 8) as PackedInt32Array).size() >= 3 and so.corpo.pancada_espera <= 0.0:
		so.corpo.auto_pancada = true
	so.corpo.auto_foguete = not so.corpo.sem_foguetes and (_sim.perto(corpo_p, 25.0, 32) as PackedInt32Array).size() >= 10


func _mais_perto(de: Vector3, raio: float) -> Vector3:
	var ids: PackedInt32Array = _sim.perto(de, raio, 64)
	var melhor := Vector3.INF
	var d2 := INF
	for i in ids:
		var p: Vector3 = _sim.posicao(i)
		var d := p.distance_squared_to(de)
		if d < d2:
			d2 = d
			melhor = p
	return melhor


func _lugar_nivel(n: int) -> Dictionary:
	var melhor := {}
	var dm := INF
	for l in j.planeta.lugares:
		if j.partida.pesquisa.lugares.has(int(l["id"])) or so.nivel_de(l) != n:
			continue
		var d := Vector2(l["pos"].x, l["pos"].z).length()
		if d < dm:
			dm = d
			melhor = l
	return melhor


## Põe a sonda em `p` olhando para `olha`.
func _por_sonda(p: Vector3, olha: Vector3) -> void:
	var an := so.corpo.andador
	p.y = TerrenoTeste.altura(p.x, p.z)
	var d := olha - p
	an.global_transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), p)
	an.vel = Vector3.ZERO
	an.cravar()
	j.camera.yaw = atan2(-d.x, -d.z)
	j.camera.pitch = -0.2


func _perto_do_lugar(lp: Vector3, r: float) -> int:
	return (_sim.perto(lp, r, 200) as PackedInt32Array).size()


func _medir(s: float) -> float:
	var t0 := Time.get_ticks_usec()
	var q := 0
	while Time.get_ticks_usec() - t0 < int(s * 1e6):
		await get_tree().process_frame
		q += 1
	return q / ((Time.get_ticks_usec() - t0) / 1e6)


func _tela(nome: String) -> void:
	j.camera.cam.make_current()
	await _segundos(0.6)
	_n += 1
	await j.foto("sonda/%02d_%s" % [_n, nome])


func _tela_olhando(nome: String, alvo: Vector3) -> void:
	var d := alvo - so.corpo.andador.global_position
	j.camera.yaw = atan2(-d.x, -d.z)
	j.camera.pitch = -0.25
	await _tela(nome)


func _vista(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	_n += 1
	await j.foto("sonda/%02d_%s" % [_n, nome])


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


## Um estudo inteiro em `l`, com a sonda atirando sozinha: as fotos de perto, do drone, da horda e da tela da luta
## (só no primeiro). Devolve false se a partida acabou (o drone caiu): aí a foto do fim já saiu.
func _estudo(l: Dictionary, fotos: bool) -> bool:
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()  # do lado da base
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
	await _segundos(1.2)
	print("SONDA FOTO: perto de %s (nível %d, a %d m da base): pode soltar o drone? %s" % [l["nome"], so.nivel_de(l),
		roundi(Vector2(lp.x, lp.z).length()), not so.lugar_perto().is_empty()])
	if fotos:
		await _tela("perto_do_lugar")
	so._comecar_estudo(so.lugar_perto())
	await _segundos(2.5)
	if fotos:
		var meio := lp + Vector3(0, 2.0, 0)
		await _vista("drone_estudando", meio + (so.corpo.andador.global_position - lp).normalized() * -9.0 + Vector3(0, 4.0, 0), meio)
	_atirando = true
	_grudados_max = 0
	so.corpo.auto = true
	Engine.time_scale = 2.0
	var fotos_luta := 0 if fotos else 1
	var t0 := Time.get_ticks_msec()
	var pior_fps := 999.0
	while so.estado == ModoSonda.Drone.SAINDO or so.estado == ModoSonda.Drone.ESTUDANDO:
		await get_tree().process_frame
		var ip := j.enxame.indice_presa(so.drone)
		if ip >= 0:
			_grudados_max = maxi(_grudados_max, int(_sim.presos(ip)))
		var vivos := int(_sim.vivos())
		if fotos_luta == 0 and vivos > 20 and _perto_do_lugar(lp, 30.0) > 6:
			fotos_luta += 1
			Engine.time_scale = 1.0
			print("SONDA FOTO: a horda chegou: %d vivos, drone %d%%, corpo %d; fps %.1f" % [vivos, roundi(so.drone.vida), int(so.corpo.vida), await _medir(2.0)])
			await _vista("horda_de_cima", lp + Vector3(24.0, 26.0, 24.0), lp)
			await _tela_olhando("tela_luta", lp)
			Engine.time_scale = 2.0
		if Engine.get_physics_frames() % 600 == 0:
			pior_fps = minf(pior_fps, Engine.get_frames_per_second())
			print("SONDA FOTO: estado %d, %d de %d s, longe %s, drone %d%%, corpo %d, vivos %d, fps %d" % [so.estado, int(so.progresso), int(so.total),
				so.longe, roundi(so.drone.vida), int(so.corpo.vida), int(_sim.vivos()), int(Engine.get_frames_per_second())])
		if Time.get_ticks_msec() - t0 > 150000:
			print("SONDA FOTO: o estudo não acabou em 150 s")
			break
	Engine.time_scale = 1.0
	_atirando = false
	so.corpo.auto = false
	print("SONDA FOTO: fim do estudo de nível %d: estado %d, estudados %d, experiência %d, drone %d%%, corpo %d de %d, %d ondas, %d insetos, %d mortos, pior fps %d, grudados no drone %d, mordidas no drone %d" % [
		so.nivel, so.estado, so.estudados, so.xp, roundi(so.drone.vida / so.drone.vida_max * 100.0), int(so.corpo.vida), int(so.corpo.vida_max), so.ondas, so.insetos, so.mortos(), int(pior_fps),
		_grudados_max, so.drone.mordidas])
	await _tela("estudo_acabou_nivel_%d" % so.nivel)
	if j.partida.fase == Partida.Fase.FIM:
		await _segundos(1.0)
		await _tela("fim")
		print("SONDA FOTO OK (%d fotos; o drone caiu no estudo)" % _n)
		j.fechar(0)
		return false
	return true

