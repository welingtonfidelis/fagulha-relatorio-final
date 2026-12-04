class_name FotoMundo
extends Node
## Fotos do planeta (doc §30): `godot --path . -- --foto-mundo --bioma=<nome> [--semente=N]` tira quatro vistas
## (da base, do alto, no meio das plantas e o céu) em tools/capturas/mundo_<bioma>_<n>.png e fecha.

var jogo: Jogo


func fotografar(j: Jogo) -> void:
	jogo = j
	var m := TerrenoTeste.mundo()
	var cam := Camera3D.new()
	cam.far = 14000.0
	cam.fov = 70.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _esperar(90)
	var vistas := [
		[Vector3(6, 7, 22), Vector3(30, 5, 130)],
		[Vector3(-40, 70, 200), Vector3(0, 0, 0)],
		_entre_plantas(m),
		[Vector3(22, 3, 22), Vector3(22, 3, 22) + (m.luas[0]["dir"] as Vector3) * 100.0 if not m.luas.is_empty() else Vector3(80, 60, 0)],
		# a serra (doc §31): do alto, o anel inteiro; e do pé dela, olhando para cima e para o lado
		[Vector3(0, 650, 760), Vector3(0, 0, -60)],
		_pe_da_serra(m),
		[Vector3(-60, 160, -60), Vector3(500, 40, 500)],
	]
	for k in vistas.size():
		var v: Array = vistas[k]
		cam.global_position = v[0]
		cam.look_at(v[1], Vector3.UP)
		await _esperar(25)
		await j.foto("mundo_%s_%d" % [m.bioma, k + 1])
	j.fechar(0)


## Um ponto no meio das plantas grandes: o mais cheio de quatro sorteados, à altura do robô.
func _entre_plantas(m: Mundo) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = m.semente
	var a := rng.randf() * TAU
	var p := Vector3(cos(a) * 125.0, 0, sin(a) * 125.0)
	p.y = m.altura(p.x, p.z) + 2.2
	var alvo := Vector3(cos(a + 0.5) * 170.0, 0, sin(a + 0.5) * 170.0)
	alvo.y = m.altura(alvo.x, alvo.z) + 4.0
	return [p, alvo]


## Um ponto a 40 m do pé da serra, olhando a encosta de lado.
func _pe_da_serra(m: Mundo) -> Array:
	var a := 0.7
	var r := m.raio_serra(cos(a), sin(a)) - 40.0
	var p := Vector3(cos(a) * r, 0, sin(a) * r)
	p.y = m.altura(p.x, p.z) + 2.5
	var b := a + 0.35
	var rb := m.raio_serra(cos(b), sin(b)) + 40.0
	var alvo := Vector3(cos(b) * rb, 0, sin(b) * rb)
	alvo.y = m.altura(alvo.x, alvo.z) + 10.0
	return [p, alvo]


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
