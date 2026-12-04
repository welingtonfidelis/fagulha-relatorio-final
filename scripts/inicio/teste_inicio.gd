class_name TesteInicio
extends Node
## A bateria da abertura (doc §30): `godot --headless --path . -- --teste-inicio`. Usa um save de teste
## (`user://teste_inicio.save`, apagado no começo) e passa por: o menu sem save (sem Continuar) → Novo jogo →
## descida → o jogo num planeta sorteado, com o save gravado na primeira calma → muda o metal e grava de novo →
## volta à órbita → o menu com Continuar e o mesmo planeta → Continuar → o jogo no mesmo planeta, com o metal
## do save. Imprime "INICIO OK" ou a lista do que falhou. Fica na raiz: atravessa as trocas de cena.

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
	var jogo := await _esperar_jogo()
	if jogo == null:
		return _fim()
	var m := Mundo.atual
	_ok(m != null and m.bioma in Mundo.BIOMAS, "o jogo novo não caiu num planeta sorteado (%s)" % (m.bioma if m else "nenhum"))
	_ok(Salvo.existe(), "a primeira calma não gravou o save")
	var s := Salvo.ler()
	_ok(int(s.get("mundo", {}).get("semente", -1)) == m.semente, "o save não guardou a semente do planeta")
	# muda o metal e grava de novo, como no começo de uma calma
	jogo.partida.metal = 333
	jogo._ao_mudar(Partida.Fase.CALMA)
	_ok(int(Salvo.ler()["retrato"]["partida"]["metal"]) == 333, "a calma não gravou o metal novo")
	var semente := m.semente
	var bioma := m.bioma
	print("TESTE INICIO: jogo novo em %s (%s, semente %d); voltando à órbita" % [m.nome, bioma, semente])
	jogo.voltar_a_orbita()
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
	# a pausa abre e fecha
	jogo.pausa.abrir()
	_ok(get_tree().paused, "a pausa não pausou")
	jogo.pausa.fechar()
	_ok(not get_tree().paused, "a pausa não soltou")
	_fim()


func _esperar_jogo() -> Jogo:
	for i in 3000:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c is Jogo and (c as Jogo).partida != null:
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
	if _erros.is_empty():
		print("INICIO OK")
		get_tree().quit(0)
	else:
		for e in _erros:
			print("INICIO FALHOU: " + e)
		get_tree().quit(1)
