class_name FotoMundo
extends Node
## Fotos do planeta (doc §30): `godot --path . -- --foto-mundo --bioma=<nome> [--semente=N]` tira sete vistas
## (da base, do alto, no meio das plantas, o céu, a serra) e três da câmera do robô em tools/capturas/mundo_<bioma>_*.png,
## e fecha. Com `ORBITA=1` no ambiente, em vez disso dá voltas do chão e do alto em volta de duas jazidas (uma com
## extrator) e do módulo, e conta os pixels pretos (o NaN que o glow espalhava numa bola branca, doc §40.1). Serve
## para conferir na placa de vídeo do PC, onde o defeito aparecia (no Mac não).

var jogo: Jogo


func fotografar(j: Jogo) -> void:
	jogo = j
	var m := TerrenoTeste.mundo()
	var cam := Camera3D.new()
	cam.far = 14000.0
	cam.fov = 70.0
	j.add_child(cam)
	cam.make_current()
	if j.paisagem:
		j.paisagem.cam = cam  # o clima segue a câmera da foto, senão a neve fica em volta do robô e não aparece
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _esperar(90)
	if OS.has_environment("ORBITA"):
		await _orbita_jazida(cam)
		j.fechar(0)
		return
	var vistas := [
		[Vector3(6, 7, 22), Vector3(30, 5, 130)],
		[Vector3(-40, 70, 200), Vector3(0, 0, 0)],
		_entre_plantas(m),
		[Vector3(22, 3, 22), Vector3(22, 3, 22) + (m.luas[0]["dir"] as Vector3) * 100.0 if not m.luas.is_empty() else Vector3(80, 60, 0)],
		# a serra (doc §31): do alto, metade do anel (o mapa de 2 km, doc §37, fica todo na névoa de mais longe);
		# e do pé dela, olhando para cima e para o lado
		[Vector3(0, 300, 560), Vector3(0, 0, -150)],
		_pe_da_serra(m),
		_no_vale(m),
	]
	for k in vistas.size():
		var v: Array = vistas[k]
		cam.global_position = v[0]
		cam.look_at(v[1], Vector3.UP)
		await _esperar(25)
		await j.foto("mundo_%s_%d" % [m.bioma, k + 1])
	# onde fica a câmera do robô (atrás e acima dele, olhando um pouco para baixo): três quadros seguidos, com o clima
	# (neve, esporos) em volta dela
	var robo := Vector3(10, 0, 24)
	robo.y = m.altura(robo.x, robo.z) + 1.2
	cam.global_position = robo + Vector3(0, 2.6, 6.5)
	cam.look_at(robo + Vector3(0, 0.4, 0), Vector3.UP)
	for k in 3:
		await _esperar(20)
		await j.foto("mundo_%s_camera_%d" % [m.bioma, k + 1])
	# a tempestade de areia do deserto (doc §125, a K2), do mesmo lugar
	if m.bioma == "deserto" and j.regra:
		j.regra.comecar_tempestade()
		j.regra.tempestade = 1.0
		j.regra.aplicar()
		await _esperar(150)
		await j.foto("mundo_deserto_tempestade")
		j.regra.parar_tempestade()
		j.regra.tempestade = 0.0
		j.regra.aplicar()
	# o mapa do planeta todo visto: a serra com os vales e os braços (doc §124, a J1)
	j.mapa_planeta.visto.fill(1)
	j.mapa_planeta.vistas = MapaPlaneta.LADO * MapaPlaneta.LADO
	j.hud_jogo.visible = true
	j.drone.abrir()
	j.drone.usando_mouse = false
	j.drone.abrir_mapa()
	j.drone.mapa.usando_mouse = false
	await _esperar(10)
	await j.foto("mundo_%s_mapa" % m.bioma)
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


## De dentro do vale mais fundo da serra (doc §124, a J1), olhando para o fim dele; no relevo de sempre, que não tem
## vales, a vista de antes (do alto, para um canto).
func _no_vale(m: Mundo) -> Array:
	if m.vales.is_empty():
		return [Vector3(-60, 160, -60), Vector3(500, 40, 500)]
	var v := m.vales[0]
	for o in m.vales:
		if o.z > v.z:
			v = o
	var d := Vector2.from_angle(v.x)
	var fim := m.raio_serra(d.x, d.y)
	var de := d * (fim - 240.0)
	var p := Vector3(de.x, m.altura(de.x, de.y) + 28.0, de.y)
	var alvo := Vector3(d.x * (fim + 60.0), 30.0, d.y * (fim + 60.0))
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


## As voltas do `ORBITA=1`: em volta de uma jazida com extrator, de outra sem e do módulo, do chão (como o robô
## parado) e do alto, contando os pixels pretos (o NaN no meio da bola, doc §40.1). Antes da correção a placa do PC
## dava bola em 22 a 26 de 72 vistas do alto de uma jazida; depois, nenhuma.
func _orbita_jazida(cam: Camera3D) -> void:
	var b := jogo.base
	jogo.partida.metal = 100000
	var lista := b.jazidas.duplicate()
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return (x["pos"] as Vector3).distance_to(b.modulo.centro()) < (y["pos"] as Vector3).distance_to(b.modulo.centro()))
	var alvos: Array = []
	if lista.size() > 0:
		var ext := b.colocar("extrator", lista[0]["cel"], Vector2i(2, 2))
		if ext:
			ext.avancar(10000.0)
		alvos.append(["jazida com extrator" if ext else "jazida", (lista[0]["pos"] as Vector3) + Vector3(0, 1.5, 0)])
	if lista.size() > 1:
		alvos.append(["jazida", (lista[1]["pos"] as Vector3) + Vector3(0, 0.8, 0)])
	alvos.append(["modulo", b.modulo.centro() + Vector3(0, 2.0, 0)])
	await _esperar(30)
	for alvo: Array in alvos:
		var c: Vector3 = alvo[1]
		var pretos := 0
		var ruins := 0
		var vistas := 0
		for vista: Vector2 in [Vector2(5, 9), Vector2(12, 9), Vector2(8, 18), Vector2(25, 16), Vector2(50, 14), Vector2(70, 14)]:
			for k in 16:
				var a := TAU * (k + 0.5 * (int(vista.x) % 2)) / 16.0
				var el := deg_to_rad(vista.x)
				var d := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el))
				var pos := c + d * vista.y
				pos.y = maxf(pos.y, TerrenoTeste.altura(pos.x, pos.z) + 1.5)
				cam.global_position = pos
				cam.look_at(c, Vector3.UP)
				await _esperar(2)
				vistas += 1
				var img := get_viewport().get_texture().get_image()
				var w := img.get_width()
				var h := img.get_height()
				var n := 0
				for y in range(h / 8, h * 7 / 8):
					for x in range(w / 8, w * 7 / 8):
						var p := img.get_pixel(x, y)
						if p.r + p.g + p.b < 0.036:
							n += 1
				pretos += n
				if n > 0:
					ruins += 1
					if ruins <= 3:
						await jogo.foto("orbita_%s_%d_%02d" % [String(alvo[0]).replace(" ", "_"), int(vista.x), k])
		print("ORBITA %s: quadros com bola=%d de %d, pixels pretos=%d" % [alvo[0], ruins, vistas, pretos])


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
