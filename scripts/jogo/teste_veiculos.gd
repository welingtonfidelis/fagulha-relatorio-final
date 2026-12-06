class_name TesteVeiculos
extends Node
## O caça C1 na partida (doc §80; o buggy saiu na §82).
##
## `--teste-veiculos` (sem janela):
##   a compra: a partida começa sem nenhuma máquina; a carta Máquina começa no leve (aberto desde o começo, doc §82)
##   e troca de linha (a fila dos mechas, o caça); o caça pede o marco 3; com o marco, o caça comprado é montado na
##   vaga dele pelo drone e pelo guindaste, e a fila dos mechas não anda; as quatro vagas não se encostam;
##   o caça: o robô entra pela rampa; decola, sobe, anda, cruza (os rotores deitam e ele corre), o nariz segue o rumo
##   pedido; no ar, o enxame do chão não morde e o zumbidor morde; pairando esquenta e, fervendo, desce e não sobe;
##   o canhão e os mísseis matam; △ no ar pousa e sai pela rampa; sem vida no ar, ele cai e vira sucata; tentar
##   de novo o devolve à vaga.
## No fim "VEICULOS OK" (código 0) ou a lista do que falhou (código 1).
##
## `--foto-veiculos` (com janela): as vagas, o robô subindo a rampa do caça, o caça pairando e atirando (pela câmera
## do jogo, com a tela), o caça cruzando e a carta Máquina: tools/capturas/veiculos_<n>_<nome>.png e
## veiculos_folha.png.

const ACELERA := 3.0

var j: Jogo
var cam: Camera3D
var _falhas: Array[String] = []
var _n := 0
var _fotos: Array[String] = []
var _maq: Pilotagem


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
		print("  FALHOU: " + falha)


## `s` segundos do jogo (com o Mac ocupado, o relógio corre mais que a física: conta a física).
func _segundos(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func rodar(jogo: Jogo) -> void:
	j = jogo
	j.partida.tempo = 99999.0
	Engine.time_scale = ACELERA
	await _segundos(0.5)
	print("TESTE VEICULOS")
	await _compra()
	j.dar_maquinas()
	await _segundos(0.5)
	await _caca()
	Engine.time_scale = 1.0
	if _falhas.is_empty():
		print("VEICULOS OK (caça: %d decolagens, %d mortos pelo canhão)" % [j.caca.veiculo.decolagens, j.caca.mortos_aa])
		j.fechar(0)
	else:
		print("VEICULOS FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			print("  - " + f)
		j.fechar(1)


# ---------------------------------------------------------------- a compra

func _compra() -> void:
	print("  compra")
	var pt := j.partida
	var pq := pt.pesquisa
	_ok(j.maquinas().is_empty() and j.caca == null, "a partida começou com máquinas")
	_ok(j.hangar.gruas.size() == 4, "o hangar não tem as quatro vagas (%d)" % j.hangar.gruas.size())
	# as vagas não se encostam (as placas, com folga para o robô passar entre elas)
	var vagas := {}
	for t: String in Num.MAQUINAS:
		vagas[t] = j.hangar.vaga_de(t).origin
	var perto := INF
	for a: String in Num.MAQUINAS:
		for b: String in Num.MAQUINAS:
			if a < b:
				perto = minf(perto, Vector2(vagas[a].x - vagas[b].x, vagas[a].z - vagas[b].z).length())
	_ok(perto > 8.0, "duas vagas estão a %.1f m uma da outra" % perto)
	var linhas := j.linhas_maquina()
	_ok(linhas == (["leve", "caca"] as Array[String]), "a carta Máquina oferece %s (esperado leve e caça)" % str(linhas))
	_ok(j.maquina_aberta("leve") and not j.maquina_aberta("caca"), "o leve pede pesquisa, ou o caça não pede")
	_ok(not ("leve" in Num.PROJETOS_ORDEM), "o leve ainda está na lista da pesquisa")
	_ok(j.falta_maquina("caca").contains("marco 3"), "o caça não diz que chega com o marco 3: %s" % j.falta_maquina("caca"))
	_ok("caca" in Num.MARCOS[2]["abre"], "o marco 3 não abre o caça")
	pt.metal = 1000
	pt.biomassa = 200
	var d := j.drone
	var carta := VistaDrone.OPCOES.find("maquina")
	d.abrir()
	d._escolher(carta)
	var comeca := d.maquina_escolhida()
	var aberta := not d.fechada(carta)
	d.trocar_maquina()
	var depois := d.maquina_escolhida()
	var caca_fechada := d.fechada(carta)
	d.trocar_maquina()
	var volta := d.maquina_escolhida()
	print("    a carta começa no %s; troca para o %s (fechada %s) e volta para o %s" % [comeca, depois, caca_fechada, volta])
	_ok(comeca == "leve" and aberta, "a carta Máquina não começou no leve aberto (%s)" % comeca)
	_ok(depois == "caca" and caca_fechada, "trocando, a carta não foi ao caça fechado (%s)" % depois)
	_ok(volta == "leve", "trocando de novo, a carta não voltou ao leve (%s)" % volta)
	d.maquina_vez = "caca"
	d._apertar()
	_ok(j.caca == null and pt.metal == 1000, "a carta comprou o caça sem o marco 3")
	# o marco 3 abre o caça: a carta o paga (uma vez) e o drone o monta na vaga
	pq.abertos.append("caca")
	d.maquina_vez = "caca"
	d._apertar()
	d._apertar()
	d.fechar()
	var m := j.caca
	var custo: Dictionary = Num.MAQUINA_CUSTO["caca"]
	_ok(m != null and pt.metal == 1000 - int(custo["metal"]) and pt.biomassa == 200 - int(custo["bio"]),
		"a carta não pagou o caça (uma vez): metal %d, biomassa %d" % [pt.metal, pt.biomassa])
	if m == null:
		pq.abertos.erase("caca")
		return
	_ok(j.proxima_maquina() == "leve" and j.leve == null, "comprar o caça mexeu na fila dos mechas")
	_ok(not m.pronta() and j.base.maquina_obra == m, "o caça comprado não ficou em obra")
	_ok(m.andador.global_position.distance_to(j.base.vaga_caca().origin) < 0.3, "o caça não nasceu na vaga dele")
	_ok(j.linhas_maquina() == (["leve"] as Array[String]), "com o caça comprado, a carta ainda oferece %s" % str(j.linhas_maquina()))
	var t := 0.0
	var guindaste := false
	while t < 150.0 and not m.pronta():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		guindaste = guindaste or m.guindaste_pronto
	print("    o caça montado em %.0f s, com o guindaste %s" % [t, "baixado" if guindaste else "em pé"])
	_ok(m.pronta() and guindaste, "o caça não ficou pronto com o guindaste (obra %.0f%%, guindaste %s)" % [m.obra * 100.0, guindaste])
	# o retrato de antes tira o caça comprado depois
	j.restaurar_maquinas({})
	await get_tree().physics_frame
	_ok(j.caca == null and j.maquinas().is_empty(), "o retrato de antes não tirou o caça")
	pq.abertos.erase("caca")


# ---------------------------------------------------------------- o caça

func _caca() -> void:
	print("  caça")
	var pl := j.caca
	var v := pl.veiculo
	var arm := j.armadura
	var sim: Object = j.enxame.sim
	sim.limpar()
	var vaga := j.base.vaga_caca()
	_ok(v.global_position.distance_to(vaga.origin) < 0.3, "o caça não está na vaga")
	_na_porta(pl)
	await _segundos(0.3)
	_ok(j.maquina_perto() == pl and j._agir_maquina(), "atrás do caça, △ / E não entrou")
	var abriu := 0.0
	var fim := Time.get_ticks_msec() + int(8000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim and pl.estado != Pilotagem.Estado.DENTRO:
		await get_tree().physics_frame
		abriu = maxf(abriu, v.porta.rotation.x)
	await _segundos(0.3)
	_ok(pl.estado == Pilotagem.Estado.DENTRO and not arm.visible and arm.travado, "não entrou no caça (estado %d)" % pl.estado)
	_ok(abriu > float(Andador.ABRE["caca"]) - 0.05 and absf(v.porta.rotation.x) < 0.05, "a rampa não desceu e subiu (%.2f rad)" % abriu)
	# decola com um toque e para a uns 7 m
	pl.auto = true
	pl.auto_subir = 1.0
	await _segundos(0.2)
	pl.auto_subir = 0.0
	await _segundos(3.5)
	var alto := v.altura_chao()
	var esqui := v.pernas[0].position.y - v._esqui_y[0]
	print("    decolou: %.1f m (pedido %.0f), esquis %.2f m acima, no ar %s, motor %.2f" % [alto, Num.CACA_DECOLA, esqui, v.no_ar, v.motor])
	_ok(absf(alto - Num.CACA_DECOLA) < 0.8, "um toque não decolou até uns %.0f m (%.1f m)" % [Num.CACA_DECOLA, alto])
	_ok(esqui > Veiculo.CACA_ESQUI_SOBE - 0.05 and v.no_ar, "no ar, os esquis não recolheram ou ele não está no ar para o enxame")
	pl.auto_subir = 1.0
	await _segundos(2.0)
	pl.auto_subir = 0.0
	await _segundos(1.0)
	var subiu := v.altura_chao()
	_ok(subiu > alto + 6.0, "segurando, não subiu (%.1f → %.1f m)" % [alto, subiu])
	# anda pairando e depois cruza
	var p0 := v.global_position
	pl.auto_comando = Vector2(0, 1)
	await _segundos(2.0)
	var pairando := v.vel.length()
	var rotor_paira := v.rotores[0].rotation.x
	pl.auto_cruzeiro = true
	await _segundos(4.0)
	var cruzando := v.vel.length()
	var rotor_cruza := v.rotores[0].rotation.x
	var esfriou := v.calor
	pl.auto_cruzeiro = false
	pl.auto_comando = Vector2.ZERO
	await _segundos(3.0)
	print("    pairando a %.1f m/s (rotor %.2f); cruzando a %.1f m/s (rotor %.2f); %.0f m andados" % [pairando, rotor_paira, cruzando, rotor_cruza, Vector2(v.global_position.x - p0.x, v.global_position.z - p0.z).length()])
	_ok(absf(pairando - Num.CACA_VEL) < 0.6, "pairando, ele anda a %.1f m/s (esperado %.0f)" % [pairando, Num.CACA_VEL])
	_ok(cruzando > Num.CACA_CRUZEIRO - 3.0 and rotor_cruza < -1.2 and rotor_paira > -0.6, "o cruzeiro não deitou os rotores ou não correu (%.1f m/s, rotor %.2f)" % [cruzando, rotor_cruza])
	# o nariz segue o rumo pedido
	var r0 := v.global_rotation.y
	pl.auto_rumo = wrapf(r0 + PI * 0.5, -PI, PI)
	await _segundos(2.5)
	var falta := absf(wrapf(v.global_rotation.y - pl.auto_rumo, -PI, PI))
	pl.auto_rumo = NAN
	_ok(falta < 0.1, "o nariz não virou para o rumo pedido (faltam %.2f rad)" % falta)
	# desce perto do chão (de onde o bando alcança, se não estivesse no ar) e espera com corredores embaixo
	pl.auto_subir = -1.0
	while v.altura_chao() > 4.6:  # soltando a 5 m/s, ele ainda desce uns 1,4 m
		await get_tree().physics_frame
	pl.auto_subir = 0.0
	await _segundos(1.5)
	var mordido0 := pl.mordido
	sim.soltar(20, _no_chao(v.global_position + v.global_basis.x * 4.0), 3.0, 0)
	await _segundos(6.0)
	var do_chao := pl.mordido - mordido0
	print("    a %.1f m do chão, os corredores morderam %.0f" % [v.altura_chao(), do_chao])
	_ok(v.no_ar and do_chao <= 0.01, "no ar, os insetos do chão morderam o caça (%.0f)" % do_chao)
	sim.limpar()
	sim.soltar(6, v.global_position + v.global_basis.x * 12.0 + Vector3.UP * 2.0, 2.0, EnxameNo.ZUMBIDOR)
	var mordido1 := pl.mordido
	await _segundos(8.0)
	print("    os zumbidores morderam %.0f" % (pl.mordido - mordido1))
	_ok(pl.mordido - mordido1 > 0.0, "no ar, os zumbidores não morderam o caça")
	sim.limpar()
	pl.vida = pl.vida_max
	# o canhão duplo num bando no chão, de cima
	var frente := -v.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var bando := _no_chao(v.global_position + frente * 22.0)
	sim.soltar(16, bando, 3.0, 0)
	pl.auto_metralha = true
	await _mirando(3.0, bando, pl)
	pl.auto_metralha = false
	print("    canhão: %d tiros, %d mortos" % [pl.tiros_aa, pl.mortos_aa])
	_ok(pl.tiros_aa > Num.CACA_CADENCIA * 3.0 * 0.7 and pl.mortos_aa > 0, "o canhão do caça não atirou ou não matou (%d tiros, %d mortos)" % [pl.tiros_aa, pl.mortos_aa])
	# os mísseis
	sim.soltar(16, bando, 3.0, 0)
	pl.auto_foguete = true
	await _mirando(4.0, bando, pl)
	pl.auto_foguete = false
	await _segundos(1.5)
	print("    mísseis: %d soltos, %d mortos, recarga %.1f s" % [pl.foguetes_soltos, pl.mortos_foguete, pl.recarga])
	_ok(pl.foguetes_soltos == Num.CACA_MISSEIS and pl.recarga > 0.0, "os casulos não esvaziaram (%d mísseis)" % pl.foguetes_soltos)
	_ok(pl.mortos_foguete > 0, "os mísseis não mataram nada")
	sim.limpar()
	# pairando esquenta; fervendo desce e não sobe
	v.calor = 0.97
	await _segundos(2.0)
	var ferve := v.fervendo
	pl.auto_subir = 1.0
	await _segundos(4.0)
	pl.auto_subir = 0.0
	var ferve_alto := v.altura_chao()
	print("    fervendo %s: a %.1f m (o teto fervendo é %.1f)" % [ferve, ferve_alto, Num.CACA_FERVE_ALTO])
	_ok(ferve and ferve_alto < Num.CACA_FERVE_ALTO + 0.6, "fervendo, ele não desceu ou subiu (%.1f m)" % ferve_alto)
	# cruzando esfria
	pl.auto_comando = Vector2(0, 1)
	pl.auto_cruzeiro = true
	await _segundos(4.0)
	pl.auto_cruzeiro = false
	pl.auto_comando = Vector2.ZERO
	print("    cruzando, o calor foi a %.2f (fervendo %s); antes, cruzando, %.2f" % [v.calor, v.fervendo, esfriou])
	_ok(v.calor < 0.97, "cruzando, ele não esfriou (%.2f)" % v.calor)
	v.calor = 0.0
	v.fervendo = false
	await _segundos(1.0)
	# △ no ar: pousa e sai pela rampa
	pl.auto = false
	_ok(j._agir_maquina(), "△ / E no ar não fez nada")
	fim = Time.get_ticks_msec() + int(12000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim and pl.estado != Pilotagem.Estado.FORA:
		await get_tree().physics_frame
	await _segundos(0.3)
	var atras := (v.global_transform.affine_inverse() * arm.global_position).z
	print("    pousou e saiu: %.2f m atrás, %d pousos" % [atras, v.pousos])
	_ok(v.pousos > 0, "△ no ar: não contou o pouso")
	_ok(pl.estado == Pilotagem.Estado.FORA and arm.visible and not arm.travado and v.altura_chao() < 0.1, "△ no ar não pousou e saiu")
	_ok(atras > 1.5, "o robô não saiu pela rampa de trás (%.2f m)" % atras)
	_ok(j.enxame.robo_ativo and not v.presa_ativa, "saindo do caça, o enxame não voltou para o robô")
	# de novo: decola e, sem vida no ar, cai e vira sucata
	await _segundos(0.6)
	_ok(j.maquina_perto() == pl and j._agir_maquina(), "não entrou de novo no caça")
	await _ate_dentro(pl)
	pl.auto = true
	pl.auto_subir = 1.0
	await _segundos(0.2)
	pl.auto_subir = 0.0
	await _segundos(3.0)
	pl.vida = 5.0
	v.levar_mordida(10.0)
	_ok(pl.destruido and pl.estado == Pilotagem.Estado.FORA and arm.visible and not arm.travado, "sem vida no ar, o robô não ejetou do caça")
	await _segundos(3.0)
	print("    derrubado: a %.2f m do chão" % v.altura_chao())
	_ok(v.altura_chao() < 0.1 and v.derrubado, "a sucata do caça não caiu no chão (%.1f m)" % v.altura_chao())
	pl.restaurar()
	await _segundos(0.3)
	_ok(not pl.destruido and not v.derrubado and pl.vida == Num.CACA_VIDA and v.global_position.distance_to(vaga.origin) < 0.5 and v.altura_chao() < 0.05,
		"tentar de novo não devolveu o caça inteiro à vaga")


# ---------------------------------------------------------------- ajudas

## O robô na frente da porta (no caça, a rampa).
func _na_porta(pl: Pilotagem) -> void:
	var an := pl.andador
	var p := an.global_transform * (Vector3(an.soleira.x, 0, an.soleira.z) + an.saida * 0.85)
	p.y = TerrenoTeste.altura(p.x, p.z) + 0.1
	j.armadura.teleportar(p, Armadura.Estado.CHAO)


func _ate_dentro(pl: Pilotagem) -> void:
	var fim := Time.get_ticks_msec() + int(8000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim and pl.estado != Pilotagem.Estado.DENTRO:
		await get_tree().physics_frame
	await _segundos(0.3)


## Por `s` segundos, a máquina mira no inseto mais perto de `onde` (ou em `onde`).
func _mirando(s: float, onde: Vector3, pl: Pilotagem) -> void:
	var sim: Object = j.enxame.sim
	var t := 0.0
	while t < s:
		var alvo: Vector3 = sim.mais_perto(onde, 15.0)
		pl.auto_mira = alvo + Vector3(0, 0.3, 0) if alvo.is_finite() else onde
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, TerrenoTeste.altura(p.x, p.z), p.z)


# ---------------------------------------------------------------- as fotos

func fotografar(jogo: Jogo) -> void:
	j = jogo
	j.partida.tempo = 99999.0
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 40.0
	j.add_child(cam)
	j.dar_maquinas()
	await _esperar(5)
	var c := j.base.modulo.centro()
	var sim: Object = j.enxame.sim
	# as quatro vagas, de cima: o caça a nordeste, atrás do módulo
	j.armadura.teleportar(_no_chao(c + Vector3(-3.0, 0, 10.0)), Armadura.Estado.CHAO)
	await _segundos(0.5)
	await _mundo(c + Vector3(2.0, 24.0, 30.0), c + Vector3(1.0, 0.0, -3.0), "vagas")
	# o caça: o robô subindo a rampa
	var k := j.caca
	_maq = k
	_na_porta(k)
	await _segundos(0.3)
	j._agir_maquina()
	while k.estado == Pilotagem.Estado.ENTRANDO and k._t < k._chega + Pilotagem.ENTRA * 0.35:
		await get_tree().physics_frame
	await _externa(Vector3(3.6, 1.8, 5.4) * Veiculo.CACA_ESCALA, Vector3(0, 0.8, 0.6) * Veiculo.CACA_ESCALA, "caca_rampa")
	await _ate_dentro(k)
	# decola, sai da base e paira atirando no bando (pela câmera do jogo)
	k.auto = true
	k.auto_subir = 1.0
	await _segundos(0.2)
	k.auto_subir = 0.0
	await _segundos(3.0)
	k.auto_comando = Vector2(0, 1)
	await _segundos(3.0)
	k.auto_comando = Vector2.ZERO
	await _segundos(1.5)
	var fk := -k.andador.global_basis.z
	fk.y = 0.0
	fk = fk.normalized()
	var bando := _no_chao(k.andador.global_position + fk * 24.0)
	sim.soltar(16, bando, 3.0, 0)
	j.camera.yaw = k.andador.global_rotation.y
	j.camera.pitch = -0.32
	k.auto_metralha = true
	var t := 0.0
	while t < 1.2:
		var alvo: Vector3 = sim.mais_perto(bando, 15.0)
		k.auto_mira = alvo if alvo.is_finite() else bando
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	await _do_jogo("caca_atirando")
	await _externa(Vector3(5.5, 1.0, 4.5) * Veiculo.CACA_ESCALA, Vector3(0, 1.0, -2.5) * Veiculo.CACA_ESCALA, "caca_pairando")
	k.auto_metralha = false
	# cruzando
	sim.limpar()
	k.auto_comando = Vector2(0, 1)
	k.auto_cruzeiro = true
	await _segundos(3.0)
	await _externa(Vector3(-7.0, 1.5, -2.0) * Veiculo.CACA_ESCALA, Vector3(0, 1.3, 0) * Veiculo.CACA_ESCALA, "caca_cruzando")
	k.auto_cruzeiro = false
	k.auto_comando = Vector2.ZERO
	await _segundos(1.0)
	# a carta Máquina, numa partida nova (sem máquinas), no leve
	for t2: String in Num.MAQUINAS:
		j._tirar_maquina(t2)
	j.armadura.teleportar(_no_chao(c + Vector3(-3.0, 0, 10.0)), Armadura.Estado.CHAO)
	await _segundos(0.5)
	j.partida.metal = 400
	j.partida.biomassa = 60
	var d := j.drone
	d.abrir()
	d._escolher(VistaDrone.OPCOES.find("maquina"))
	d.foco = j.base.vaga_leve().origin
	await _segundos(1.0)
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _foto("carta_maquina")
	d.fechar()
	_folha()
	print("FOTOS VEICULOS OK")
	j.fechar(0)


func _mundo(de: Vector3, para: Vector3, nome: String) -> void:
	Engine.time_scale = 0.0005
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _foto(nome)
	j.camera.cam.make_current()
	Engine.time_scale = 1.0


## Uma foto de fora, sem a tela: a câmera em `de` olhando para `para`, os dois no espaço da máquina.
func _externa(de: Vector3, para: Vector3, nome: String) -> void:
	Engine.time_scale = 0.0005
	var xf := _maq.andador.global_transform
	cam.global_position = xf * de
	cam.look_at(xf * para, Vector3.UP)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _foto(nome)
	j.camera.cam.make_current()
	Engine.time_scale = 1.0


## Uma foto pela câmera do jogo, com a tela.
func _do_jogo(nome: String) -> void:
	Engine.time_scale = 0.0005
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _foto(nome)
	Engine.time_scale = 1.0


func _foto(nome: String) -> void:
	_n += 1
	await _esperar(10)
	var caminho := await j.foto("veiculos_%d_%s" % [_n, nome])
	if caminho != "":
		_fotos.append(caminho)


## Três por linha.
func _folha() -> void:
	if _fotos.is_empty():
		return
	var larg := 640
	var imgs: Array[Image] = []
	for f in _fotos:
		var img := Image.load_from_file(f)
		if img == null:
			return
		img.resize(larg, int(img.get_height() * float(larg) / img.get_width()), Image.INTERPOLATE_LANCZOS)
		imgs.append(img)
	var alt := imgs[0].get_height()
	var linhas := (imgs.size() + 2) / 3
	var folha := Image.create(larg * 3, alt * linhas, false, imgs[0].get_format())
	folha.fill(Color(0.08, 0.08, 0.09))
	for k in imgs.size():
		folha.blit_rect(imgs[k], Rect2i(Vector2i.ZERO, imgs[k].get_size()), Vector2i((k % 3) * larg, (k / 3) * alt))
	var caminho := _fotos[0].get_base_dir().path_join("veiculos_folha.png")
	folha.save_png(caminho)
	print("FOLHA %s" % caminho)


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
