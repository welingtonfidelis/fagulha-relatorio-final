class_name TesteInicio
extends Node
## A bateria da abertura (doc §30): `godot --headless --path . -- --teste-inicio`. Usa um save de teste
## (`user://teste_inicio.save`, apagado no começo) e passa por: o menu sem save (sem Continuar) → Novo jogo → a
## escolha do planeta (doc §40.2), apertando Gelo → descida → o jogo num planeta de gelo, com o save gravado na
## primeira calma → muda o metal e grava de novo → põe uma torre em obra, passa um pedaço da calma e volta à órbita
## pela pausa (doc §89: grava no meio da calma, devolvendo a obra) → o menu com Continuar e o mesmo planeta →
## Continuar → o jogo no mesmo planeta, com o metal e o que faltava da calma → fechar a janela grava → fora da calma
## não grava → com o save estragado, vale a cópia anterior. Imprime "INICIO OK" ou a lista do que falhou. Fica na
## raiz: atravessa as trocas de cena.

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
	inicio._novo()
	var escolhas: Array = inicio._confirma.get_meta("botoes")
	_ok(inicio._confirma.visible and not inicio._lista.visible, "Novo jogo não abriu a escolha do planeta")
	_ok(escolhas.size() == Mundo.BIOMAS.size() + 2, "a escolha não tem o sorteio, os %d biomas e o Voltar" % Mundo.BIOMAS.size())
	_ok(not inicio._confirma_texto.visible, "sem save, a escolha avisou que um save se perde")
	(escolhas[1 + Mundo.BIOMAS.find("gelo")] as Button).pressed.emit()
	var jogo := await _esperar_jogo()
	if jogo == null:
		return _fim()
	var m := Mundo.atual
	_ok(m != null and m.bioma == "gelo", "escolhendo Gelo, o jogo novo caiu em %s" % (m.bioma if m else "nenhum"))
	_ok(Salvo.existe(), "a primeira calma não gravou o save")
	var s := Salvo.ler()
	_ok(int(s.get("mundo", {}).get("semente", -1)) == m.semente, "o save não guardou a semente do planeta")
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
	inicio._continuar()
	jogo = await _esperar_jogo()
	if jogo == null:
		return _fim()
	_ok(Mundo.atual.semente == semente, "Continuar não desceu no planeta do save")
	_ok(jogo.partida.metal == 333, "Continuar não voltou o metal do save (%d)" % jogo.partida.metal)
	_ok(jogo.base.predios.size() > 0, "Continuar não montou a base")
	_ok(jogo.base.custo_obras() == 0, "Continuar trouxe uma obra pela metade")
	var resta := jogo.partida.tempo
	_ok(jogo.partida.fase == Partida.Fase.CALMA and resta <= calma - 100.0 + 0.1 and resta > calma - 140.0,
		"Continuar não voltou ao meio da calma (faltam %.1f s de %.0f)" % [resta, calma])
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
	_fim()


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
