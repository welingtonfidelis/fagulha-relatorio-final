class_name TesteInicio
extends Node
## A bateria da abertura (doc §30): `godot --headless --path . -- --teste-inicio`. Usa um save de teste
## (`user://teste_inicio.save`, apagado no começo) e passa por: o menu sem save (sem Continuar) → Novo jogo → o
## salto para um planeta sorteado → descida → o jogo nesse planeta, com o save gravado na
## primeira calma → muda o metal e grava de novo → põe uma torre em obra, passa um pedaço da calma e volta à órbita
## pela pausa (doc §89: grava no meio da calma, devolvendo a obra) → o menu com Continuar e o mesmo planeta →
## Continuar → o jogo no mesmo planeta, com o metal e o que faltava da calma → fechar a janela grava → fora da calma
## não grava → com o save estragado, vale a cópia anterior. Imprime "INICIO OK" ou a lista do que falhou. Fica na
## raiz: atravessa as trocas de cena. O planeta do jogo novo é sorteado (doc §93): sem save, Novo jogo salta direto;
## com save, avisa antes (e Voltar fica no menu).
## Os ajustes (doc §91), num arquivo de teste (`user://teste_ajustes.cfg`): antes do jogo novo, abre a tela pela
## órbita, muda um de cada pelo jeito da tela e confere que vale na hora; fecha com ○ (grava) e relê. No jogo:
## as carcaças, as sombras, a flora e os barramentos de som pelo ajuste, a mira de alternar, e a tela pela pausa
## (○ volta à pausa). No fim, o arquivo com valores que não servem e o estragado voltam ao padrão.

static var ativo := false
var _erros: Array[String] = []


func rodar(primeiro: Inicio) -> void:
	ativo = true
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	await get_tree().process_frame
	await get_tree().process_frame
	Engine.time_scale = 3.0  # a descida em 1/3 do tempo
	Salvo.apagar()
	var inicio := primeiro
	_ok(not inicio._botoes[0].visible, "sem save, o menu mostrou Continuar")
	_botoes_sem_imagem(inicio)
	await _ajustes_na_orbita(inicio)
	var bioma_orbita := inicio.mundo.bioma
	inicio._novo()
	_ok(not inicio._confirma.visible, "sem save, Novo jogo perguntou alguma coisa em vez de saltar")
	_ok(inicio._saltando, "sem save, Novo jogo não saltou")
	inicio._novo()  # o Enter repetido no salto não salta de novo
	var jogo := await _esperar_jogo()
	if jogo == null:
		return _fim()
	var m := Mundo.atual
	_ok(not bool(Descida.ultima.get("volta", true)) and bool(Descida.ultima.get("soltou", false)), "o jogo novo não desceu como pouso: %s" % [Descida.ultima])
	_ok(not jogo.de_volta and jogo.get_node_or_null("EntradaVolta") == null, "o jogo novo entrou como quem volta")
	_ok(m != null and m.bioma in Mundo.BIOMAS and m.bioma != bioma_orbita,
		"o jogo novo não caiu num planeta sorteado de outro bioma (%s, a órbita era %s)" % [m.bioma if m else "nenhum", bioma_orbita])
	_ok(Salvo.existe(), "a primeira calma não gravou o save")
	var s := Salvo.ler()
	_ok(int(s.get("mundo", {}).get("semente", -1)) == m.semente, "o save não guardou a semente do planeta")
	await _ajustes_no_jogo(jogo)
	# muda o metal e grava de novo, como no começo de uma calma
	jogo.partida.metal = 333
	jogo._ao_mudar(Partida.Fase.CALMA)
	_ok(int(Salvo.ler()["retrato"]["partida"]["metal"]) == 333, "a calma não gravou o metal novo")
	var semente := m.semente
	var bioma := m.bioma
	# no meio da calma (doc §89): uma torre em obra (paga) e 100 s passados; a pausa grava ao voltar à órbita
	var obra := _por_em_obra(jogo, "torre")
	_ok(obra != null and jogo.partida.metal == 333 - int(Num.PREDIOS["torre"]["custo"]), "não pôs a torre em obra")
	jogo.partida.dados = 50
	jogo.partida.pesquisa.comecar("relatorio")  # (como se tivesse pago: o save devolve o custo)
	var dados := 50 + jogo.partida.pesquisa.custo_relatorio()
	var calma := jogo.partida.calma_total()
	jogo.partida.tempo = calma - 100.0
	jogo.pausa.abrir()
	await get_tree().process_frame  # o foco do primeiro botão vem no quadro seguinte
	_ok(jogo.pausa._aviso.text.begins_with("Salvo agora há pouco"), "a pausa não disse quando gravou: %s" % jogo.pausa._aviso.text)
	_pausa_util(jogo)
	await _ajustes_na_pausa(jogo)
	print("TESTE INICIO: jogo novo em %s (%s, semente %d); voltando à órbita pela pausa" % [m.nome, bioma, semente])
	jogo.pausa._orbita()
	s = Salvo.ler()
	var sp: Dictionary = s.get("retrato", {}).get("partida", {})
	_ok(int(sp.get("metal", -1)) == 333, "a obra não voltou a metal no save (%d)" % int(sp.get("metal", -1)))
	_ok(absf(float(sp.get("calma_resta", 0.0)) - (calma - 100.0)) < 2.0, "o save não guardou o que faltava da calma (%.1f)" % float(sp.get("calma_resta", 0.0)))
	_ok(int(sp.get("dados", -1)) == dados, "a transmissão em curso não voltou a dados no save (%d de %d)" % [int(sp.get("dados", -1)), dados])
	_ok(FileAccess.file_exists(Salvo.arquivo + ".anterior"), "não guardou a cópia anterior")
	inicio = await _esperar_inicio()
	if inicio == null:
		return _fim()
	_ok(inicio._botoes[0].visible, "com save, o menu não mostrou Continuar")
	_ok(inicio.mundo.semente == semente and inicio.mundo.bioma == bioma, "a órbita não mostrou o planeta do save")
	# com save, Novo jogo avisa antes (só saltar ou voltar), e Voltar volta ao menu sem saltar
	inicio._novo()
	_ok(inicio._confirma.visible and not inicio._lista.visible and inicio._confirma_texto.text.contains("será perdido"),
		"com save, Novo jogo não avisou que o save se perde")
	_ok((inicio._confirma.get_meta("botoes") as Array).size() == 2, "o aviso do jogo novo tem outras escolhas além de saltar e voltar")
	inicio._fechar_confirma()
	_ok(not inicio._confirma.visible and inicio._lista.visible and not inicio._saltando, "Voltar não voltou ao menu")
	inicio._continuar()
	jogo = await _esperar_jogo()
	if jogo == null:
		return _fim()
	_ok(Mundo.atual.semente == semente, "Continuar não desceu no planeta do save")
	# a entrada de quem volta (doc §119): sem soltar o módulo, e a câmera desce até o ombro do robô
	_ok(bool(Descida.ultima.get("volta", false)) and not bool(Descida.ultima.get("soltou", true)), "Continuar desceu como um pouso: %s" % [Descida.ultima])
	var entrada := jogo.get_node_or_null("EntradaVolta") as EntradaVolta
	_ok(jogo.de_volta and (entrada != null or jogo.entrada_feita), "Continuar não começou pela entrada de quem volta")
	if entrada:
		_ok(get_viewport().get_camera_3d() == entrada.cam and entrada.cam.global_position.y > jogo.camera.cam.global_position.y + 40.0,
			"a entrada de quem volta não começou no alto")
	_ok(jogo.partida.metal == 333, "Continuar não voltou o metal do save (%d)" % jogo.partida.metal)
	_ok(jogo.base.predios.size() > 0, "Continuar não montou a base")
	_ok(jogo.base.custo_obras() == 0, "Continuar trouxe uma obra pela metade")
	var resta := jogo.partida.tempo
	_ok(jogo.partida.fase == Partida.Fase.CALMA and resta <= calma - 100.0 + 0.1 and resta > calma - 140.0,
		"Continuar não voltou ao meio da calma (faltam %.1f s de %.0f)" % [resta, calma])
	var t_entra := Time.get_ticks_msec()
	while not jogo.entrada_feita and Time.get_ticks_msec() - t_entra < 8000:
		await get_tree().process_frame
	_ok(jogo.entrada_feita and get_viewport().get_camera_3d() == jogo.camera.cam, "a entrada de quem volta não terminou atrás do robô")
	print("TESTE INICIO: Continuar entrou pelo alto e assentou atrás do robô em %.1f s" % ((Time.get_ticks_msec() - t_entra) / 1000.0))
	# fechar a janela na calma grava
	jogo.partida.metal = 444
	var t0 := Time.get_ticks_usec()
	jogo.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	print("TESTE INICIO: gravou no meio da calma em %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	_ok(int(Salvo.ler()["retrato"]["partida"]["metal"]) == 444, "fechar a janela na calma não gravou")
	# fora da calma, nem a pausa nem a janela gravam
	jogo.partida.fase = Partida.Fase.HORDA
	jogo.partida.metal = 555
	_ok(not jogo.gravar_agora(), "gravou fora da calma")
	jogo.partida.fase = Partida.Fase.CALMA
	# o save estragado: vale a cópia anterior (a do metal 333)
	var f := FileAccess.open(Salvo.arquivo, FileAccess.WRITE)
	f.store_string("estragado")
	f.close()
	var copia := Salvo.ler()
	_ok(int(copia.get("retrato", {}).get("partida", {}).get("metal", -1)) == 333, "com o save estragado, não abriu a cópia anterior")
	_ok(Salvo.idade() >= 0.0 and Salvo.idade() < 600.0, "a idade do save não fecha (%.0f s)" % Salvo.idade())
	# a pausa abre e fecha
	jogo.pausa.abrir()
	_ok(get_tree().paused, "a pausa não pausou")
	jogo.pausa.fechar()
	_ok(not get_tree().paused, "a pausa não soltou")
	_ajustes_arquivo_ruim()
	_fim()


# ---------------------------------------------------------------- os ajustes (doc §91)

const AJUSTES_TESTE := "user://teste_ajustes.cfg"


## A tela pela órbita: as abas, um passo em cada ajuste (valendo na hora), ○ fecha e grava, e o arquivo relido.
func _ajustes_na_orbita(inicio: Inicio) -> void:
	Preferencias.arquivo = AJUSTES_TESTE
	if FileAccess.file_exists(AJUSTES_TESTE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(AJUSTES_TESTE))
	for k: String in Preferencias.PADROES:
		_ok(_igual(Preferencias.valor(k), Preferencias.PADROES[k]), "nas baterias, o ajuste %s não está no padrão (%s)" % [k, Preferencias.valor(k)])
	inicio._botoes[2].pressed.emit()
	await get_tree().process_frame
	var m := inicio.ajustes
	_ok(m != null and not inicio._menu.visible, "o botão Ajustes da órbita não abriu a tela")
	if m == null:
		return
	var por_aba: Array[int] = []
	for k in Preferencias.ABAS.size():
		m.ir_aba(k)
		por_aba.append(m._linhas.filter(func(b: Button) -> bool: return b.has_meta(&"chave")).size())
	_ok(por_aba == [5, 8, 5, 2], "as abas não têm os ajustes do plano (5 de áudio, 8 de vídeo, 5 de controle, 2 de leitura): %s" % [por_aba])
	# o jeito da tela: a linha da música com o foco, a seta para a esquerda tira 5%, e o foco não sai da linha
	m.ir_aba(0)
	await get_tree().process_frame
	var musica: Button = m._linhas[1]
	musica.grab_focus()
	await get_tree().process_frame
	_apertar("ui_left")
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(is_equal_approx(float(Preferencias.valor("musica")), 0.95), "a seta para a esquerda na música não tirou 5%% (%s)" % Preferencias.valor("musica"))
	_ok(musica.has_focus(), "a seta para a esquerda tirou o foco da linha")
	for k in 9:
		m.passo("musica", -1)
	_ok(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Musica")) - linear_to_db(0.5)) < 0.05,
		"a música em 50%% não baixou o barramento (%.1f dB)" % AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Musica")))
	m.passo("efeitos", -1)
	m.passo("alertas", 1)  # já no máximo: fica
	_ok(is_equal_approx(float(Preferencias.valor("alertas")), 1.0), "a barra passou do máximo")
	m.ir_aba(1)
	m.passo("sombras", -1)  # médias
	m.passo("flora", -1)
	m.passo("flora", -1)  # 50%
	m.passo("carcacas", -1)  # 1.000
	m.passo("escala_3d", -1)  # 85%
	m.passo("fps", 1, true)  # 30
	_ok(is_equal_approx(get_tree().root.scaling_3d_scale, 0.85), "a escala do 3D não mudou (%.2f)" % get_tree().root.scaling_3d_scale)
	_ok(Engine.max_fps == 30, "o limite de fps não mudou (%d)" % Engine.max_fps)
	m.passo("fps", -1)  # sem limite de novo
	m.ir_aba(2)
	for k in 5:
		m.passo("sensibilidade", 1)
	m.passo("inverter_y", 1)
	m.passo("zona_morta", 1)  # 16%
	for k in 5:
		m.passo("vibracao", -1)
	m.passo("mira", 1)
	_ok(is_equal_approx(CameraVoo.fator_sens, 1.5) and CameraVoo.inverter_y, "a câmera não pegou a sensibilidade e o eixo (%.2f, %s)" % [CameraVoo.fator_sens, CameraVoo.inverter_y])
	_ok(is_equal_approx(InputMap.action_get_deadzone("olhar_cima"), 0.16) and is_equal_approx(InputMap.action_get_deadzone("frente"), 0.16),
		"a zona morta não mudou (%.2f)" % InputMap.action_get_deadzone("olhar_cima"))
	_ok(is_equal_approx(Vibra.forca, 0.5) and Preferencias.mira_alterna, "a vibração ou a mira não mudaram (%.2f, %s)" % [Vibra.forca, Preferencias.mira_alterna])
	m.ir_aba(3)
	m.passo("texto", 1)
	for k in 5:
		m.passo("tremor", -1)
	_ok(is_equal_approx(get_tree().root.content_scale_factor, 1.25), "o texto não cresceu (%.2f)" % get_tree().root.content_scale_factor)
	_ok(is_equal_approx(CameraVoo.tremor_fator, 0.5), "o tremor não mudou (%.2f)" % CameraVoo.tremor_fator)
	# "voltar ao padrão" só na aba aberta
	m.passo("tremor", -1)
	(m._linhas[m._linhas.size() - 2] as Button).pressed.emit()
	_ok(is_equal_approx(float(Preferencias.valor("tremor")), 1.0) and is_equal_approx(float(Preferencias.valor("texto")), 1.0)
		and is_equal_approx(float(Preferencias.valor("sensibilidade")), 1.5), "voltar ao padrão não voltou só a aba aberta")
	m.passo("texto", 1)
	for k in 5:
		m.passo("tremor", -1)
	# ○ fecha, grava e volta ao menu, no botão Ajustes
	var gravou := Preferencias.gravacoes
	_apertar("ui_cancel")
	for k in 3:
		await get_tree().process_frame
	_ok(inicio.ajustes == null and inicio._menu.visible, "○ não fechou a tela dos ajustes")
	_ok(inicio._botoes[2].has_focus(), "fechando os ajustes, o foco não voltou ao botão Ajustes")
	_ok(Preferencias.gravacoes == gravou + 1 and FileAccess.file_exists(AJUSTES_TESTE), "fechar os ajustes não gravou")
	var antes := Preferencias.valores.duplicate()
	Preferencias.valores = {}
	Preferencias.carregar()
	for k: String in antes:
		_ok(_igual(Preferencias.valor(k), antes[k]), "relido, o ajuste %s mudou (%s → %s)" % [k, antes[k], Preferencias.valor(k)])
	print("TESTE INICIO: ajustes gravados e relidos (%d)" % antes.size())


## No jogo: as carcaças, as sombras e a flora pelo ajuste, os barramentos de som e a mira de alternar.
func _ajustes_no_jogo(jogo: Jogo) -> void:
	_ok(jogo.enxame.max_carcacas == 1000, "o teto de carcaças não veio do ajuste (%d)" % jogo.enxame.max_carcacas)
	_ok(jogo.sol.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and is_equal_approx(jogo.sol.directional_shadow_max_distance, 200.0),
		"as sombras médias não valeram no sol (%d faixas, %.0f m)" % [jogo.sol.directional_shadow_mode, jogo.sol.directional_shadow_max_distance])
	var miudas := get_tree().get_nodes_in_group(&"flora_miuda")
	var mostradas := 0
	var todas := 0
	for mi: MultiMeshInstance3D in miudas:
		todas += mi.multimesh.instance_count
		mostradas += mi.multimesh.instance_count if mi.multimesh.visible_instance_count < 0 else mi.multimesh.visible_instance_count
	_ok(not miudas.is_empty() and absf(float(mostradas) / maxi(todas, 1) - 0.5) < 0.05, "a flora em 50%% mostra %d de %d" % [mostradas, todas])
	Preferencias.mudar("flora", 1.0)
	_ok(miudas.all(func(mi: MultiMeshInstance3D) -> bool: return mi.multimesh.visible_instance_count == -1), "a flora em 100% não voltou toda")
	Preferencias.mudar("sombras", "desligadas")
	_ok(not jogo.sol.shadow_enabled, "as sombras desligadas não desligaram o sol")
	Preferencias.mudar("sombras", "medias")
	_ok(jogo.sons_jogo._calma.bus == &"Musica" and jogo._sirene.bus == &"Alertas", "a música ou a sirene fora do barramento delas (%s, %s)" % [jogo.sons_jogo._calma.bus, jogo._sirene.bus])
	var tiro := Som.toque3d(jogo, "explosao_1", jogo.armadura.global_position)
	_ok(tiro != null and tiro.bus == &"Efeitos", "a explosão não foi para os efeitos")
	if tiro:
		tiro.queue_free()
	_ok(Preferencias.bus_de("vento_loop") == &"Ambiente" and Preferencias.bus_de("alarme_calor") == &"Alertas", "o vento ou o alarme fora do barramento deles")
	# a mira de alternar: um toque liga, outro solta
	for k in 600:
		if jogo.armadura.estado == Armadura.Estado.CHAO and not jogo.armadura.travado:
			break
		await get_tree().physics_frame
	var a := jogo.armadura
	for vez in 2:
		Input.action_press("mirar")
		for k in 2:
			await get_tree().physics_frame
		Input.action_release("mirar")
		for k in 3:
			await get_tree().physics_frame
		_ok(a.mirando == (vez == 0), "na mira de alternar, o %dº toque deixou a mira %s" % [vez + 1, "solta" if not a.mirando else "ligada"])
	Preferencias.mudar("mira", "segurar")
	Input.action_press("mirar")
	for k in 2:
		await get_tree().physics_frame
	var segurando := a.mirando
	Input.action_release("mirar")
	for k in 2:
		await get_tree().physics_frame
	_ok(segurando and not a.mirando, "na mira de segurar, soltar o L2 não soltou a mira")


## Pela pausa: o botão Ajustes abre a tela, ○ volta à pausa (que segue aberta).
func _ajustes_na_pausa(jogo: Jogo) -> void:
	jogo.pausa._botoes[1].pressed.emit()
	await get_tree().process_frame
	_ok(jogo.pausa.ajustes != null and not jogo.pausa._painel.visible, "o botão Ajustes da pausa não abriu a tela")
	_apertar("ui_cancel")
	for k in 3:
		await get_tree().process_frame
	_ok(jogo.pausa.ajustes == null and jogo.pausa._painel.visible and jogo.pausa.visible and get_tree().paused,
		"○ nos ajustes não voltou à pausa")
	_ok(jogo.pausa._botoes[1].has_focus(), "fechando os ajustes, o foco não voltou ao botão Ajustes da pausa")


## A pausa útil (doc §94): o que fazer agora (a fase, o marco e o que falta) e o mapa dos botões, que cabe na coluna.
func _pausa_util(jogo: Jogo) -> void:
	var pz := jogo.pausa
	var obj := pz.objetivo()
	_ok(obj.size() >= 5 and obj[0].begins_with("Calma: a horda 1 chega em"), "a pausa não disse a fase: %s" % [obj])
	_ok(obj[1].begins_with("Próximo marco (1 de %d)" % Num.MARCOS.size()), "a pausa não disse o próximo marco: %s" % [obj])
	_ok(obj.has("· espécies lidas pelo escâner: 0 de %d" % int(Num.MARCOS[0]["especies"])), "a pausa não disse o que falta do marco: %s" % [obj])
	_ok(not obj.has("Tudo pronto: mande o marco pela antena."), "a pausa disse que o marco está pronto sem estar")
	var linhas := pz.botoes_agora()
	var juntas := "".join(linhas)
	_ok(linhas.size() >= 4 and juntas.contains("{drone}") and juntas.contains("{atirar}") and juntas.contains("{menu}"),
		"o mapa dos botões do robô ficou faltando: %s" % [linhas])
	var fonte := ThemeDB.fallback_font
	for l: String in linhas:
		_ok(Botoes.largura(l, fonte, 16, 0) <= Pausa.LADO_LARGURA and Botoes.largura(l, fonte, 16, 1) <= Pausa.LADO_LARGURA,
			"uma linha do mapa dos botões passou da coluna: %s" % l)
	_ok(pz._lado.get_child_count() == obj.size() + linhas.size() + 4, "a coluna da pausa não tem o que devia (%d)" % pz._lado.get_child_count())
	# com tudo do marco feito (e a antena ligada), a pausa diz para mandar; depois volta como estava
	var pq := jogo.partida.pesquisa
	var antes := [pq.especies.duplicate(), pq.enviados, jogo.partida.dados, jogo.partida.antena_fator, pq.transmitindo]
	var mc: Dictionary = Num.MARCOS[0]
	pq.especies.clear()
	for k in int(mc["especies"]):
		pq.especies.append(k)
	pq.enviados = int(mc["relatorios"])
	jogo.partida.dados = int(mc["dados"])
	jogo.partida.antena_fator = 1.0
	pq.transmitindo = ""
	obj = pz.objetivo()
	_ok(obj.has("Tudo pronto: mande o marco pela antena.") and obj.has("✓ uma antena ligada"), "com o marco cumprido, a pausa não disse para mandar: %s" % [obj])
	pq.especies.assign(antes[0])
	pq.enviados = antes[1]
	jogo.partida.dados = antes[2]
	jogo.partida.antena_fator = antes[3]
	pq.transmitindo = antes[4]


## O arquivo com valores que não servem: cada um volta ao padrão; o estragado, todos.
func _ajustes_arquivo_ruim() -> void:
	var cf := ConfigFile.new()
	cf.set_value(Preferencias.SECAO, "tela", "xyz")
	cf.set_value(Preferencias.SECAO, "texto", 3.0)
	cf.set_value(Preferencias.SECAO, "sensibilidade", "muita")
	cf.set_value(Preferencias.SECAO, "musica", 7.0)
	cf.set_value(Preferencias.SECAO, "flora", 0.5)
	cf.save(AJUSTES_TESTE)
	Preferencias.carregar()
	_ok(Preferencias.valor("tela") == "janela" and is_equal_approx(float(Preferencias.valor("texto")), 1.0)
		and is_equal_approx(float(Preferencias.valor("sensibilidade")), 1.0) and is_equal_approx(float(Preferencias.valor("musica")), 1.0)
		and is_equal_approx(float(Preferencias.valor("flora")), 0.5),
		"os ajustes que não servem não voltaram ao padrão: %s" % [Preferencias.valores])
	var f := FileAccess.open(AJUSTES_TESTE, FileAccess.WRITE)
	f.store_string("[ajustes\ntela = = =")
	f.close()
	Preferencias.carregar()
	_ok(Preferencias.valor("tela") == "janela" and is_equal_approx(float(Preferencias.valor("flora")), 1.0), "o arquivo estragado não voltou ao padrão")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AJUSTES_TESTE))


func _apertar(acao: String) -> void:
	var ev := InputEventAction.new()
	ev.action = acao
	ev.pressed = true
	Input.parse_input_event(ev)
	var solta := InputEventAction.new()
	solta.action = acao
	solta.pressed = false
	Input.parse_input_event(solta)


func _igual(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int) and not (a is bool) and not (b is bool):
		return absf(float(a) - float(b)) < 0.001
	return typeof(a) == typeof(b) and a == b


## Põe um prédio em obra perto do módulo, no primeiro lugar que couber.
func _por_em_obra(jogo: Jogo, tipo: String) -> Predio:
	var b := jogo.base
	var t: Vector2i = Num.PREDIOS[tipo]["tam"]
	var c0 := b.cel(b.modulo.centro())
	for r in range(4, 14):
		for dx in range(-r, r + 1):
			for dz in [-r, r]:
				var c := c0 + Vector2i(dx, dz)
				if b.cabe(tipo, c, t) == "":
					return b.colocar(tipo, c, t)
	return null


func _esperar_jogo() -> Jogo:
	for i in 3000:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c is Jogo and (c as Jogo).pronto:  # vindo da descida, o jogo monta em etapas (doc §87)
			for k in 10:
				await get_tree().process_frame
			return c
	_erros.append("o jogo não abriu depois da descida")
	return null


func _esperar_inicio() -> Inicio:
	for i in 600:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c is Inicio and (c as Inicio).tela != null:
			await get_tree().process_frame
			return c
	_erros.append("a órbita não voltou")
	return null


## Os botões só do aparelho em uso, nas linhas sem imagem (doc §99, a F4): `Botoes.texto` e o rodapé da órbita.
func _botoes_sem_imagem(inicio: Inicio) -> void:
	for par in [["{atirar} o braço direito, {mirar} o esquerdo", 1, "R2 o braço direito, L2 o esquerdo"],
			["{atirar} o braço direito, {mirar} o esquerdo", 0, "clique o braço direito, botão direito o esquerdo"],
			["{mover} andar · {medidor} medir", 0, "WASD andar · F3 medir"], ["{medidor} medir", 1, "L1+R1 medir"],
			["{@k_esc} volta · {sentar}", 1, "Esc volta · {sentar}"], ["sem botão", 1, "sem botão"], ["{nada} fica", 0, "{nada} fica"]]:
		var saiu := Botoes.texto(String(par[0]), int(par[1]))
		_ok(saiu == String(par[2]), "Botoes.texto(\"%s\", %d) deu \"%s\", devia \"%s\"" % [par[0], par[1], saiu, par[2]])
	var antes := Botoes.controle
	for no_controle in [true, false]:
		var ev: InputEvent = InputEventJoypadButton.new() if no_controle else InputEventKey.new()
		if ev is InputEventJoypadButton:
			(ev as InputEventJoypadButton).pressed = true
		inicio._input(ev)
		inicio._process(0.0)
		_ok(Botoes.controle == no_controle, "o menu não viu o aparelho mudar")
		var certo := "✕ escolhe · ○ volta" if no_controle else "Enter escolhe · Esc volta"
		_ok(inicio._rodape.text == certo, "o rodapé da órbita com o aparelho errado: \"%s\"" % inicio._rodape.text)
	Botoes.controle = antes
	Botoes.trocas += 1


func _ok(cond: bool, erro: String) -> void:
	if not cond:
		_erros.append(erro)


func _fim() -> void:
	Engine.time_scale = 1.0
	Salvo.apagar()
	TerrenoTeste.esperar()
	if _erros.is_empty():
		print("INICIO OK")
		get_tree().quit(0)
	else:
		for e in _erros:
			print("INICIO FALHOU: " + e)
		get_tree().quit(1)
