class_name FotoTropa
extends Node
## Fotos da tropa (doc §41): `godot --path . -- --foto-tropa [--bioma=<nome> --semente=N]` põe os cinco robôs da
## tropa (`TropaPatas`, o chassi de quatro patas com a carga, doc §135) em fila no chão perto do módulo, com o robô do jogador na ponta para a escala, e tira a
## fila de frente, de costas e de cima (a altura do drone), mais cada um de perto pela frente e por trás, em
## tools/capturas/tropa_<n>_<nome>.png, e junta tudo numa folha (tropa_folha.png). Depois fecha.

const PASSO := 2.4  # metros entre um robô e o outro na fila (o pesado tem 2 m de pata a pata)

var j: Jogo
var cam: Camera3D
var _n := 0
var _fotos: Array[String] = []
var _nomes: Array[Label3D] = []
var _andam: Array = []  # [TropaPatas, direção, m/s]: os que trotam na foto do andar


func fotografar(jogo: Jogo) -> void:
	j = jogo
	j.partida.tempo = 99999.0
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 50.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	var c := j.base.modulo.centro()
	# o lugar da fila: a volta do módulo onde o chão é mais plano
	var melhor := INF
	var fora := Vector3.FORWARD
	for k in 16:
		var d := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
		var lado := d.cross(Vector3.UP)
		var hs: Array[float] = []
		for i in 6:
			var p := c + d * 24.0 + lado * (i - 2.5) * PASSO
			hs.append(TerrenoTeste.altura(p.x, p.z))
		var faixa: float = hs.max() - hs.min()
		if faixa < melhor:
			melhor = faixa
			fora = d
	var lado := fora.cross(Vector3.UP)
	var meio := c + fora * 24.0
	meio.y = TerrenoTeste.altura(meio.x, meio.z)
	var giro := atan2(-fora.x, -fora.z)  # a tropa olha para -Z, como o robô; virada para fora da base
	var postos: Array[Vector3] = []
	for i in 6:
		var p := meio + lado * (i - 2.5) * PASSO
		p.y = TerrenoTeste.altura(p.x, p.z)
		postos.append(p)
	print("TROPA fila em %s, desnível %.2f m" % [meio, melhor])
	# o robô do jogador na ponta, de frente para o mesmo lado
	j.armadura.teleportar(postos[0] + Vector3(0, 0.05, 0), Armadura.Estado.CHAO)
	j.armadura.visual.yaw_forcado = atan2(-fora.x, -fora.z)
	_nome("Você", postos[0] + Vector3(0, 1.55, 0))
	var tropa: Array[TropaPatas] = []
	for i in TropaPatas.TIPOS.size():
		var t := TropaPatas.new(TropaPatas.TIPOS[i])
		j.add_child(t)
		t.global_position = postos[i + 1]
		t.rotation.y = giro
		tropa.append(t)
		_nome(TropaPatas.NOMES[t.tipo], postos[i + 1] + Vector3(0, 2.05, 0))
	await _esperar(60)

	var alvo := meio + Vector3(0, 0.6, 0)
	await _vista("fila_frente", meio + fora * 8.0 + lado * 1.2 + Vector3(0, 2.0, 0), alvo)
	await _vista("fila_costas", meio - fora * 8.0 - lado * 1.2 + Vector3(0, 2.2, 0), alvo)
	await _vista("fila_drone", meio + fora * 9.0 + Vector3(0, 13.0, 0), meio)
	# de perto, um de cada vez
	for r in _nomes:
		r.visible = false
	j.armadura.visible = false
	cam.fov = 34.0
	for t in tropa:
		for u in tropa:
			u.visible = u == t
		t.mirando = t.tipo != "reparador"  # de perto, com a arma apontada um pouco para cima
		t.mira_pitch = 0.9 if t.tipo == "antiaereo" else 0.08
		var q := t.global_position
		var alto: float = t.altura * 0.5
		var longe: float = t.altura / 1.2
		var foco := q + Vector3(0, alto, 0)
		await _vista("%s_frente" % t.tipo, q + (fora * 2.3 + lado * 1.4) * longe + Vector3(0, alto + 0.6, 0), foco)
		await _vista("%s_costas" % t.tipo, q - (fora * 2.3 + lado * 1.5) * longe + Vector3(0, alto + 0.8, 0), foco)
	_folha()
	await _andando(meio, fora, lado, tropa)
	# a guarda pela visão do drone (doc §114): dois de guarda num posto, um escolhido, o cursor em cima de outro
	for t in tropa:
		t.visible = false
	j.armadura.visible = true
	var tr := j.tropa
	var novos: Array[Soldado] = []
	for i in 4:
		var s := tr._novo("atirador")
		s.colocar(j.base.livre_perto(meio + lado * (i - 1.5) * 2.5))
		novos.append(s)
	tr.guardar([novos[0], novos[1]], j.base.livre_perto(meio + fora * 16.0 + lado * 7.0))
	j.drone.abrir()
	j.drone._escolher(VistaDrone.OPCOES.find("tropa"))
	j.drone.dist = 38.0
	j.drone.escolhidos.append(novos[2])
	await _esperar(150)
	j.drone.foco = novos[3].global_position
	await _esperar(20)
	_n += 1
	await j.foto("tropa_%d_guarda_drone" % _n)
	j.drone.fechar()
	print("FOTO TROPA OK (%d fotos)" % _n)
	j.fechar(0)


## O trote (doc §135): o atirador e o pesado andando lado a lado, de lado, em quatro quadros seguidos (uma tira em
## tropa_andando.png), e o atirador caído.
func _andando(meio: Vector3, fora: Vector3, lado: Vector3, tropa: Array[TropaPatas]) -> void:
	for u in tropa:
		u.visible = false
		u.mirando = false
	var dir := lado
	var pares := [[tropa[0], fora * 1.4, 3.2], [tropa[3], -fora * 1.6, 2.4]]
	for par: Array in pares:
		var t: TropaPatas = par[0]
		t.visible = true
		t.rotation.y = 0.0
		t.rumo = atan2(-dir.x, -dir.z)
		t.global_position = meio - dir * 4.0 + (par[1] as Vector3)
		_andam.append([t, dir, par[2]])
	await _esperar(70)
	var quadros: Array[Image] = []
	for i in 4:
		var c := (tropa[0].global_position + tropa[3].global_position) * 0.5
		cam.global_position = c + fora * 6.5 + Vector3(0, 1.1, 0)
		cam.look_at(c + Vector3(0, 0.6, 0), Vector3.UP)
		await _esperar(2)
		_n += 1
		var caminho := await j.foto("tropa_%d_andando_%d" % [_n, i + 1])
		var img := Image.load_from_file(caminho) if caminho != "" else null
		if img:
			img.resize(640, int(img.get_height() * 640.0 / img.get_width()), Image.INTERPOLATE_LANCZOS)
			quadros.append(img)
	if quadros.size() == 4:
		var tira := Image.create(640 * 4, quadros[0].get_height(), false, quadros[0].get_format())
		for i in 4:
			tira.blit_rect(quadros[i], Rect2i(Vector2i.ZERO, quadros[i].get_size()), Vector2i(i * 640, 0))
		tira.save_png(ProjectSettings.globalize_path("res://tools/capturas/tropa_andando.png"))
	_andam.clear()
	for t: TropaPatas in [tropa[0], tropa[3]]:
		t.vel = Vector3.ZERO
	tropa[0].caido = true
	await _esperar(60)
	var q := tropa[0].global_position
	cam.global_position = q + fora * 2.6 + lado * 1.4 + Vector3(0, 1.2, 0)
	cam.look_at(q + Vector3(0, 0.3, 0), Vector3.UP)
	await _esperar(4)
	_n += 1
	await j.foto("tropa_%d_caido" % _n)
	tropa[3].visible = false
	tropa[0].visible = false


func _process(delta: float) -> void:
	for a: Array in _andam:
		var t: TropaPatas = a[0]
		var v: Vector3 = (a[1] as Vector3) * float(a[2])
		var p := t.global_position + v * delta
		p.y = TerrenoTeste.altura(p.x, p.z)
		t.global_position = p
		t.vel = v


func _nome(texto: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 72
	l.pixel_size = 0.0035
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	j.add_child(l)
	l.global_position = pos
	_nomes.append(l)


func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	_n += 1
	var chao := TerrenoTeste.altura(de.x, de.z) + 0.6
	de.y = maxf(de.y, chao)
	cam.make_current()
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _esperar(12)
	var caminho := await j.foto("tropa_%d_%s" % [_n, nome])
	if caminho != "":
		_fotos.append(caminho)


## Junta as fotos de perto numa folha só: duas colunas (frente e costas), um robô por linha, e a fila em cima.
func _folha() -> void:
	if _fotos.size() < 4:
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
	var linhas := 1 + (imgs.size() - 3 + 1) / 2
	var folha := Image.create(larg * 3, alt * linhas, false, imgs[0].get_format())
	folha.fill(Color(0.08, 0.08, 0.09))
	for k in 3:
		folha.blit_rect(imgs[k], Rect2i(Vector2i.ZERO, imgs[k].get_size()), Vector2i(k * larg, 0))
	for k in range(3, imgs.size()):
		var i := k - 3
		folha.blit_rect(imgs[k], Rect2i(Vector2i.ZERO, imgs[k].get_size()), Vector2i((i % 2) * larg + larg / 2, (1 + i / 2) * alt))
	var caminho := _fotos[0].get_base_dir().path_join("tropa_folha.png")
	folha.save_png(caminho)
	print("FOLHA %s" % caminho)


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
