class_name FotoTelas
extends TesteEtapa2
## As fotos de todas as telas e do HUD, para ele desenhar os menus novos (doc §134): `godot --path . --
## --foto-telas`, em tools/capturas/telas/NN_nome.png, na ordem em que o jogador as vê. A base da foto da Etapa 2
## (os prédios em volta do módulo, tudo pesquisado), com a fábrica de combate e as quatro máquinas nas vagas:
## o HUD na calma, os convites, a antena, o cilindro, a Forja, a fábrica, a roda, a pausa e os ajustes, a visão do
## drone (construção, máquina, tropa, consertar), o mapa, o estudo, as máquinas pilotadas, a sirene, a horda, a
## pergunta do conserto, o corpo destruído e a derrota. A órbita, a descida, o pouso e os ajustes de fora do jogo
## saem do `--foto-orbita` e do `--foto-ajustes` (tools/fotos_telas.sh junta tudo na mesma pasta).

var _n := 0
var fab: Predio


func fotografar(jogo: Jogo) -> void:
	j = jogo
	m = j.base.cel(j.base.modulo.centro())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/telas"))
	var tj := TesteJogo.new()
	add_child(tj)
	tj.montar_base(j)
	var pt := j.partida
	pt.metal = 2400
	pt.tempo = 99999.0
	pt.biomassa = 180
	pt.dados = 140
	for nome: String in Num.PROJETOS_ORDEM:
		if not pt.pesquisa.abertos.has(nome):
			pt.pesquisa.abertos.append(nome)
	antena = _por("antena", m + Vector2i(-17, -8))
	cilindro = _por("cilindro", m + Vector2i(16, -9))
	forja = _por("forja", m + Vector2i(17, 4))
	digestor = _por("digestor", m + Vector2i(-17, 5))
	fab = _por("fabrica", m + Vector2i(1, 9))
	_por("painel", m + Vector2i(-6, -17))
	_por("painel", m + Vector2i(3, -17))
	_por("poste", m + Vector2i(-26, -12))
	j.dar_maquinas()
	for t in ["atirador", "atirador", "pesado", "reparador"]:
		j.tropa.nascer(t, fab)
	Engine.time_scale = 1.0
	await _segundos(1.5)

	# o HUD na calma: o robô perto do módulo, olhando para a base
	var mc := j.base.modulo.centro()
	var p := mc + Vector3(10, 0, 14)
	p.y = TerrenoTeste.altura(p.x, p.z) + 0.2
	j.armadura.teleportar(p, Armadura.Estado.CHAO)
	j.camera.yaw = atan2(p.x - mc.x, p.z - mc.z)
	j.camera.pitch = -0.12
	await _segundos(2.0)
	await _tela("hud_calma")

	# os prédios de usar: o convite e a tela de cada um
	_frente_de(antena, 6.0)
	await _segundos(1.0)
	await _tela("hud_convite_antena")
	await _terminal(antena, "antena")
	_frente_de(cilindro, 6.0)
	await _segundos(0.8)
	await _terminal(cilindro, "cilindro")
	_frente_de(forja, 6.0)
	await _segundos(0.8)
	await _terminal(forja, "forja")
	_frente_de(fab, 6.0)
	await _segundos(0.8)
	await _terminal(fab, "fabrica")

	# a roda de armas, a pausa e os ajustes por cima dela
	Input.action_press("roda")
	j.roda._abrir()
	for i in 8:
		await get_tree().process_frame
	await _tela("roda_armas")
	Input.action_release("roda")
	await get_tree().process_frame
	await get_tree().process_frame
	Engine.time_scale = 1.0
	j.pausa.abrir()
	for i in 6:
		await get_tree().process_frame
	await _tela("pausa")
	j.pausa._ajustes()
	for i in 6:
		await get_tree().process_frame
	await _tela("pausa_ajustes")
	if j.pausa.ajustes and is_instance_valid(j.pausa.ajustes):
		j.pausa.ajustes.queue_free()
		j.pausa.ajustes = null
	j.pausa.fechar()
	await get_tree().process_frame

	# a visão do drone: construindo, a carta Máquina, a tropa, consertar; e o mapa
	j.drone.abrir()
	j.drone.usando_mouse = false
	j.drone.yaw = PI * 0.85
	j.drone.dist = 90.0
	j.drone.foco = mc + Vector3(-4, 0, 4)
	for carta in ["torre", "maquina", "tropa", "consertar"]:
		j.drone._escolher(VistaDrone.OPCOES.find(carta))
		for i in 30:
			await get_tree().process_frame
		await _tela("drone_" + carta)
	for k in 24:  # um passeio do robô em espiral e três hordas, como na foto da Etapa 2
		var a := k * 0.4
		j.mapa_planeta.ver(Vector3(cos(a), 0.0, sin(a)) * (60.0 + k * 9.0))
	for a: float in [0.6, 2.4, -1.2]:
		j.mapa_planeta.horda(a)
	j.drone.abrir_mapa()
	j.drone.mapa.usando_mouse = false
	j.drone.mapa.cursor = j.base.jazidas[0]["pos"] as Vector3
	for i in 10:
		await get_tree().process_frame
	await _tela("mapa")
	j.drone.mapa.fechar()
	j.drone.fechar()
	Engine.time_scale = 1.0

	# o estudo de um lugar: o convite e a barra
	var lugar: Dictionary = j.planeta.lugares[0]
	var caixa := j.estudo.medida(lugar)
	var junto := Vector3(caixa.end.x + 2.5, 0.0, caixa.get_center().z)
	junto.y = TerrenoTeste.altura(junto.x, junto.z) + 0.2
	j.armadura.teleportar(junto, Armadura.Estado.CHAO)
	j.camera.yaw = atan2(junto.x - caixa.get_center().x, junto.z - caixa.get_center().z)
	j.camera.pitch = -0.15
	await _segundos(1.2)
	await _tela("estudo_convite")
	j.estudo.comecar()
	await _segundos(1.4)
	await _tela("estudo_barra")
	j.estudo.cancelar()

	# as máquinas: o convite no hangar e cada uma pilotada
	var leve := j.maquina("leve")
	if leve:
		var v := leve.vaga().origin
		var fora := v + (mc - v).normalized() * 4.5
		fora.y = TerrenoTeste.altura(fora.x, fora.z) + 0.2
		j.armadura.teleportar(fora, Armadura.Estado.CHAO)
		j.camera.yaw = atan2(fora.x - v.x, fora.z - v.z)
		await _segundos(1.0)
		await _tela("hud_convite_maquina")
	for t in ["leve", "andador", "cerco", "caca"]:
		await _pilotar(t)

	# a sirene, a horda e a pergunta do conserto
	p = mc + Vector3(0, 0, 12)
	p.y = TerrenoTeste.altura(p.x, p.z) + 0.2
	j.armadura.teleportar(p, Armadura.Estado.CHAO)
	j.camera.yaw = PI
	j.camera.pitch = -0.08
	j.partida.mudou.connect(func(f: int) -> void:
		if f == Partida.Fase.AVISO:
			j.partida.forcar_lado(PI * 0.5))
	j.partida.ciclo = 4
	j.partida.antecipar()
	await _ate(func() -> bool: return j.partida.fase == Partida.Fase.AVISO, 20.0)
	await _segundos(1.5)
	await _tela("sirene")
	Engine.time_scale = 6.0
	var sim: Object = j.enxame.sim
	var muro := mc + Vector3(0, 0, TesteJogo.ANEL * Num.CELULA)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
		if j.partida.fase == Partida.Fase.HORDA and int(sim.contar(muro, 24.0)) > 6:
			break
	Engine.time_scale = 1.0
	await _segundos(1.5)
	await _tela("horda")
	j.pergunta_conserto = Num.PERGUNTA_CONSERTO
	await _segundos(0.4)
	await _tela("pergunta_conserto")
	j.pergunta_conserto = 0.0

	# o corpo destruído e a derrota
	j.vida = 0.0
	j._cair()
	await _segundos(1.2)
	await _tela("corpo_destruido")
	j.partida.perder("A base caiu: o módulo foi destruído.")
	await _segundos(1.2)
	var caminho := await _tela("derrota")
	print("FOTO TELAS OK (%d telas)" % _n)
	j.fechar(0 if caminho != "" else 1)


func _tela(nome: String) -> String:
	_n += 1
	return await j.foto("telas/%02d_%s" % [_n, nome])


func _terminal(p: Predio, nome: String) -> void:
	if p == null:
		return
	j.terminal.abrir(p)
	for i in 20:
		await get_tree().process_frame
	await _tela(nome)
	j.terminal.fechar()
	Engine.time_scale = 1.0
	await get_tree().process_frame


## Leva a máquina da vaga para um campo aberto fora da base (na vaga, os guindastes do hangar seguram a câmera),
## entra, fotografa a tela dela e sai.
func _pilotar(t: String) -> void:
	var mq := j.maquina(t)
	if mq == null:
		return
	var mc := j.base.modulo.centro()
	var livre := mc + Vector3(-34, 0, 52)
	livre.y = TerrenoTeste.altura(livre.x, livre.z) + 0.3
	mq.andador.global_position = livre
	await _segundos(0.6)
	var v := mq.andador.global_position
	var fora := v + (mc - v).normalized() * 3.0
	fora.y = TerrenoTeste.altura(fora.x, fora.z) + 0.2
	j.armadura.teleportar(fora, Armadura.Estado.CHAO)
	await _segundos(0.5)
	mq.entrar()
	await _ate(func() -> bool: return mq.estado == Pilotagem.Estado.DENTRO, 12.0)
	var olhar := mq.andador.global_position - mc  # a câmera do lado da base: atrás da vaga ficam os guindastes
	j.camera.yaw = atan2(-olhar.x, -olhar.z)
	j.camera.pitch = -0.15
	await _segundos(1.5)
	await _tela("pilotando_" + t)
	if mq.veiculo and not mq.veiculo.pousado():
		mq._pousando = true
		await _ate(func() -> bool: return mq.veiculo.pousado(), 15.0)
	mq.sair()
	await _ate(func() -> bool: return mq.estado == Pilotagem.Estado.FORA, 12.0)
	await _segundos(0.5)
