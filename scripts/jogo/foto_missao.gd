class_name FotoMissao
extends Node
## Fotos da missão da defesa do posto (relatório §147): `godot --path . -- --foto-missao`, em
## tools/capturas/missao/NN_nome.png (a folha: python3 tools/folha_telas.py missao).
##
## O lugar parado (a tela do jogo no alto do muro, o forte de cima, o lugar todo, o vale visto do muro), depois três
## ondas juntas andando pelo vale: o bando na crista, no meio do vale e no portão. No caminho, as contas que dizem se o
## lugar funciona: o robô em pé no alto do muro, a rampa que sobe até ele, os insetos que saíram do vale (devem ser 0),
## os que entraram no forte e o fps com a horda na tela.

var j: Jogo
var m: Missao
var cam: Camera3D
var _n := 0
var _sim: Object


func fotografar(jogo: Jogo) -> void:
	j = jogo
	m = j.missao_no
	_sim = j.enxame.sim
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/missao"))
	await _segundos(2.5)
	var r := j.armadura.global_position
	print("MISSAO FOTO: o robô no muro em %s (o alto do muro é ~3 m)" % [r])
	# no modo de fotos o robô às vezes fica parado no ar logo depois de montar (no jogo ele pousa no muro em 2,93):
	# põe de novo e espera ele pousar
	j.armadura.teleportar(Missao.ROBO_NO_MURO, Armadura.Estado.AR)
	await _segundos(1.2)
	print("MISSAO FOTO: pousado no muro em y %.2f" % j.armadura.global_position.y)
	await _tela("tela_no_muro")
	print("MISSAO FOTO: fps parado %.1f" % await _medir(3.0))
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.fov = 50.0
	j.add_child(cam)
	await _vista("forte_de_cima", Vector3(48.0, 38.0, 46.0), Vector3(0, 0, -6.0))
	await _vista("portao_de_fora", Vector3(14.0, 7.0, -62.0), Vector3(0, 2.0, -28.0))
	await _vista("o_lugar", Vector3(70.0, 55.0, 45.0), Vector3(0, 0, -110.0))
	await _vista("vale_do_muro", Vector3(8.0, 5.6, -29.5), Vector3(0, 12.0, -215.0))
	await _rampa()
	# três ondas de uma vez (a 1ª, a 2ª e a 3ª, ~510 insetos), com o tempo correndo 4 vezes mais rápido
	m.tempo = 151.0
	Engine.time_scale = 4.0
	await _ate_bando(232.0, 40.0)
	Engine.time_scale = 1.0
	var b := _bando()
	print("MISSAO FOTO: bando na crista em %s (%d perto)" % [b, int(_sim.vivos())])
	await _vista("crista_do_muro", Vector3(8.0, 5.6, -29.5), b + Vector3(0, 6.0, 0))
	await _tela_olhando("tela_crista", b)
	Engine.time_scale = 4.0
	await _ate_bando(120.0, 40.0)
	Engine.time_scale = 1.0
	b = _bando()
	print("MISSAO FOTO: fps com o bando no vale %.1f (vivos %d)" % [await _medir(3.0), int(_sim.vivos())])
	await _vista("vale_meio_do_muro", Vector3(8.0, 5.6, -29.5), b)
	await _vista("vale_meio_de_cima", b + Vector3(60.0, 70.0, 40.0), b)
	_contas("no meio do vale")
	Engine.time_scale = 4.0
	await _ate_bando(48.0, 50.0)
	Engine.time_scale = 1.0
	b = _bando()
	await _tela_olhando("tela_portao", b)
	print("MISSAO FOTO: fps com a horda %.1f (vivos %d)" % [await _medir(4.0), int(_sim.vivos())])
	await _vista("portao_de_cima", Vector3(30.0, 30.0, -10.0), Vector3(0, 0, -40.0))
	await _vista("escala_no_muro", Vector3(12.5, 4.6, -27.0), Vector3(4.0, 0.5, -36.0))
	_contas("no portão")
	print("MISSAO FOTO OK (%d fotos)" % _n)
	j.fechar(0)


## O robô sobe a rampa leste: posto no pé dela, virado para o oeste (para o alto); no patamar vira para o norte e passa para a passarela do muro.
func _rampa() -> void:
	var a := j.armadura
	a.teleportar(Vector3(18.5, 0.3, -26.8), Armadura.Estado.CHAO)
	j.camera.yaw = PI * 0.5
	j.camera.pitch = -0.1
	await _segundos(0.5)
	Input.action_press("frente")
	await _segundos(4.6)
	print("MISSAO FOTO: no alto da rampa o robô está em %s (y ~3)" % [a.global_position])
	# do patamar para a passarela do muro, virando para o norte
	j.camera.yaw = 0.0
	await _segundos(1.4)
	Input.action_release("frente")
	await _segundos(0.6)
	print("MISSAO FOTO: na passarela o robô está em %s (y ~2,93, z entre -29,5 e -28)" % [a.global_position])
	await _tela("tela_rampa")
	# de volta ao muro, olhando o vale
	a.teleportar(Missao.ROBO_NO_MURO, Armadura.Estado.AR)
	j.camera.yaw = 0.0
	j.camera.pitch = -0.1
	await _segundos(1.0)


## As contas do lugar: quantos insetos estão fora do vale e do platô (deviam ser 0) e quantos dentro do forte.
func _contas(quando: String) -> void:
	var ids: PackedInt32Array = _sim.perto(Vector3(0, 0, -150.0), 600.0, 4000)
	var fora := 0
	var dentro := 0
	var mundo := TerrenoTeste.mundo()
	for i in ids:
		var p: Vector3 = _sim.posicao(i)
		if not mundo.aberto_na_missao(p.x, p.z):
			fora += 1
		if absf(p.x) < Missao.MURO_MEIO - 1.0 and absf(p.z) < Missao.MURO_MEIO - 1.0:
			dentro += 1
	print("MISSAO FOTO: %s: %d vivos, %d fora do vale, %d dentro do forte, %d mortos" % [quando, ids.size(), fora, dentro, m.mortos()])


## O meio do bando: a média dos insetos vivos (no plano), com a altura do chão.
func _bando() -> Vector3:
	var ids: PackedInt32Array = _sim.perto(Vector3(0, 0, -150.0), 600.0, 4000)
	if ids.is_empty():
		return Vector3(0, 0, -200.0)
	var soma := Vector3.ZERO
	for i in ids:
		soma += _sim.posicao(i)
	soma /= float(ids.size())
	soma.y = TerrenoTeste.altura(soma.x, soma.z)
	return soma


## Espera (com o tempo do jogo) até o meio do bando chegar a `zz` m ao norte do posto, ou `limite` s de verdade.
func _ate_bando(zz: float, limite: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limite * 1000.0):
		await get_tree().process_frame
		if int(_sim.vivos()) > 20 and -_bando().z <= zz:
			return
	print("MISSAO FOTO: o bando não chegou a %d m em %d s (está em %s)" % [int(zz), int(limite), _bando()])


func _medir(s: float) -> float:
	var t0 := Time.get_ticks_usec()
	var q := 0
	while Time.get_ticks_usec() - t0 < int(s * 1e6):
		await get_tree().process_frame
		q += 1
	return q / ((Time.get_ticks_usec() - t0) / 1e6)


## A tela do jogo como ele vê: a câmera de sempre, com o HUD.
func _tela(nome: String) -> void:
	j.camera.cam.make_current()
	await _segundos(0.6)
	_n += 1
	await j.foto("missao/%02d_%s" % [_n, nome])


## A tela do jogo com a câmera virada para `alvo`.
func _tela_olhando(nome: String, alvo: Vector3) -> void:
	var d := alvo - j.armadura.global_position
	j.camera.yaw = atan2(-d.x, -d.z)
	j.camera.pitch = clampf(atan2(d.y - 1.5, Vector2(d.x, d.z).length()), -0.5, 0.2)
	await _tela(nome)


func _vista(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	_n += 1
	await j.foto("missao/%02d_%s" % [_n, nome])


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
