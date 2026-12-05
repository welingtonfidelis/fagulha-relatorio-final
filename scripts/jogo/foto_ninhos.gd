class_name FotoNinhos
extends Node
## Fotos dos ninhos (doc §37): `godot --path . -- --foto-ninhos [--bioma=<nome> --semente=N]` tira, de cada tipo de
## ninho do planeta, a vista de longe, a boca de perto, o ninho acordado soltando uma onda e o ninho caído, mais o
## mapa de cima com os cinco em volta da base, em tools/capturas/ninho_<n>_<nome>.png, e fecha.

var j: Jogo
var cam: Camera3D
var _n := 0


func fotografar(jogo: Jogo) -> void:
	j = jogo
	j.partida.tempo = 99999.0
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 60.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _esperar(60)
	var ns := j.ninhos
	var c := j.base.modulo.centro()
	# o mapa de cima: a base no meio e os ninhos em volta
	await _vista("mapa", c + Vector3(0, 330, 150), c)
	var feitos := {}
	for k in ns.lista.size():
		var tipo := ns.tipo(k)
		if feitos.has(tipo):
			continue
		feitos[tipo] = true
		var p := ns.pos(k)
		var para_base := Vector3(c.x - p.x, 0, c.z - p.z).normalized()
		var lado := para_base.cross(Vector3.UP)
		var alto: float = Ninhos.ALTO[tipo]
		await _vista("%s_longe" % tipo, p + para_base * 34.0 + lado * 10.0 + Vector3(0, 9, 0), p + Vector3(0, alto * 0.35, 0))
		var b: Vector3 = ns.bocas(k)[0]
		var fora := Vector3(b.x - p.x, 0, b.z - p.z)
		fora = fora.normalized() if fora.length() > 0.5 else para_base
		var longe: float = {"toca": 13.0, "colmeia": 9.0, "planta": 10.0}[tipo]
		var alto_cam: float = {"toca": 8.0, "colmeia": 3.2, "planta": 9.0}[tipo]
		await _vista("%s_boca" % tipo, b + fora * longe + lado * 2.5 + Vector3(0, alto_cam, 0), b + Vector3(0, 0.6, 0))
		# acordado, soltando uma onda pequena
		ns.acordar(k, 1.0, 30.0)
		var sim: Object = j.enxame.sim
		sim.nova_onda(p)
		for bb: Vector3 in ns.bocas(k):
			sim.soltar_ninho(10, bb, ns.raio_boca(k), 0, 3.0)
			sim.soltar_ninho(4, bb, ns.raio_boca(k), 5, 1.5)
		Engine.time_scale = 1.0
		await _esperar(200)
		await _vista("%s_acordado" % tipo, p + para_base * 26.0 - lado * 12.0 + Vector3(0, 8, 0), p + Vector3(0, 2.0, 0))
		sim.limpar()
		ns.dormir()
		# caído
		ns.ferir(k, p + Vector3(0, 1, 0), 9999.0, 0.0)
		await _esperar(220)
		await _vista("%s_caido" % tipo, p + para_base * 30.0 + lado * 8.0 + Vector3(0, 9, 0), p + Vector3(0, alto * 0.3, 0))
	# a bússola com os ninhos: o robô na base olhando para um deles
	j.hud_jogo.visible = true
	var alvo := ns.pos(ns.vivos()[0]) if not ns.vivos().is_empty() else c + Vector3(0, 0, 200)
	var de := c + (alvo - c).normalized() * 30.0
	de.y = TerrenoTeste.altura(de.x, de.z) + 0.2
	j.armadura.teleportar(de, Armadura.Estado.CHAO)
	j.camera.cam.make_current()
	j.camera.yaw = atan2(-(alvo.x - de.x), -(alvo.z - de.z))
	await _esperar(40)
	_n += 1
	await j.foto("ninho_%d_bussola" % _n)
	print("FOTO NINHOS OK (%d fotos)" % _n)
	j.fechar(0)


func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	_n += 1
	var chao := TerrenoTeste.altura(de.x, de.z) + 0.8
	de.y = maxf(de.y, chao)
	cam.make_current()
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _esperar(12)
	await j.foto("ninho_%d_%s" % [_n, nome])


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
