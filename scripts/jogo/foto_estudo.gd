class_name FotoEstudo
extends Node
## Fotos do estudo de um lugar e do conserto pelo drone (doc §51): `godot --path . -- --foto-base --estudo`, em
## tools/capturas/estudo_<n>_<nome>.png e a folha estudo_folha.png:
## - o convite "△ / E estudar" e o robô estudando (o braço, o raio quadriculado e a grade no objeto), de lado, de
##   trás e de perto, e a tela com a barra;
## - a pergunta depois da horda, o drone soldando um prédio e a linha "drone consertando" embaixo do módulo;
## - a carta Consertar na visão do drone (a qualquer hora), escolhida e com o drone consertando;
## - o módulo repondo as granadas do robô (doc §52);
## - o convite e o estudo de uma carcaça de espécie nova (doc §134).

var j: Jogo
var cam: Camera3D
var _n := 0
var _fotos: Array[String] = []


func fotografar(jogo: Jogo, camera: Camera3D) -> void:
	j = jogo
	cam = camera
	j.partida.tempo = 99999.0
	await _estudo()
	await _carcaca()
	await _conserto()
	await _municao()
	_folha()
	print("FOTO ESTUDO OK (%d fotos)" % _n)


# ---------------------------------------------------------------- o estudo

func _estudo() -> void:
	# o lugar mais perto da base, com o robô a 2,5 m da borda, do lado da base
	var mc := j.base.modulo.centro()
	var lugar: Dictionary = {}
	var md := INF
	for l in j.planeta.lugares:
		var d := (l["pos"] as Vector3).distance_to(mc)
		if d < md and String(l["tipo"]) in ["sonda", "ossada", "cristal"]:
			md = d
			lugar = l
	var c := j.estudo.medida(lugar)
	var meio := c.get_center()
	var de_la := Vector3(mc.x - meio.x, 0.0, mc.z - meio.z).normalized()
	var meia := maxf(c.size.x, c.size.z) * 0.5
	var onde := Vector3(meio.x, 0.0, meio.z) + de_la * (meia + 2.0)
	onde.y = TerrenoTeste.altura(onde.x, onde.z) + 0.3
	j.armadura.teleportar(onde, Armadura.Estado.CHAO)
	var para := -de_la
	j.camera.yaw = atan2(-para.x, -para.z)
	j.camera.pitch = -0.18
	# o convite, pela câmera do jogo e com a tela
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _segundos(1.2)
	await _foto("convite")
	j.estudo.comecar()
	await _segundos(1.4)
	await _foto("tela_estudando")
	j.hud.visible = false
	j.hud_jogo.visible = false
	cam.make_current()
	# o robô estudando, de lado, de trás e de perto
	var lado := para.cross(Vector3.UP).normalized()
	var robo := j.armadura.global_position
	j.estudo.t = minf(j.estudo.t, 0.6)  # o estudo não acaba durante as fotos
	await _vista("de_lado", robo + lado * 5.5 + para * 1.2 + Vector3(0, 1.6, 0), (robo + meio) * 0.5 + Vector3(0, 0.6, 0))
	j.estudo.t = minf(j.estudo.t, 0.6)
	await _vista("de_tras", robo - para * 3.2 + lado * 0.9 + Vector3(0, 2.0, 0), meio + Vector3(0, 0.3, 0))
	j.estudo.t = minf(j.estudo.t, 0.6)
	await _vista("o_objeto", meio - lado * (meia + 3.0) + para * 1.0 + Vector3(0, 1.8, 0), meio)
	j.estudo.t = minf(j.estudo.t, 0.6)
	await _vista("de_frente", meio + para * (meia + 3.5) + lado * 2.0 + Vector3(0, 2.4, 0), robo + Vector3(0, 0.9, 0))
	j.estudo.cancelar()


# ---------------------------------------------------------------- a carcaça (doc §134)

func _carcaca() -> void:
	var sim: Object = j.enxame.sim
	var mc := j.base.modulo.centro()
	var bando := mc + Vector3(30, 0, 30)
	bando.y = TerrenoTeste.altura(bando.x, bando.z)
	j.partida.pesquisa.especies.clear()
	sim.soltar(4, bando, 2.0, 4)
	await _segundos(0.3)
	sim.area(bando, 8.0, 500.0)
	await _segundos(3.0)
	var cs: PackedFloat32Array = sim.carcacas_perto(bando, 30.0)
	if cs.size() < 4:
		print("  sem carcaça para a foto")
		return
	var alvo := Vector3(cs[0], cs[1], cs[2])
	var de_la := Vector3(mc.x - alvo.x, 0.0, mc.z - alvo.z).normalized()
	var onde := alvo + de_la * 2.2
	onde.y = TerrenoTeste.altura(onde.x, onde.z) + 0.3
	j.armadura.teleportar(onde, Armadura.Estado.CHAO)
	j.camera.yaw = atan2(de_la.x, de_la.z)
	j.camera.pitch = -0.22
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _segundos(1.2)
	await _foto("carcaca_convite")
	j.estudo.comecar()
	await _segundos(1.2)
	j.hud.visible = false
	j.hud_jogo.visible = false
	cam.make_current()
	var lado := de_la.cross(Vector3.UP).normalized()
	var robo := j.armadura.global_position
	j.estudo.t = minf(j.estudo.t, 0.8)
	await _vista("carcaca_de_lado", (robo + alvo) * 0.5 + lado * 4.0 + Vector3(0, 1.8, 0), (robo + alvo) * 0.5 + Vector3(0, 0.4, 0))
	j.estudo.cancelar()
	sim.limpar()


# ---------------------------------------------------------------- o conserto

func _conserto() -> void:
	var b := j.base
	var sim: Object = j.enxame.sim
	var mc := b.modulo.centro()
	# a horda deixou estragos: o módulo e uns prédios
	sim.definir_vida_estrutura(b.modulo.estr_id, b.modulo.vida_max * 0.55)
	var feridos: Array[Predio] = []
	for p in b.predios:
		if p != b.modulo and p.pronto and not p.caido and p.estr_id >= 0 and p.tipo != "muro" and feridos.size() < 3:
			sim.definir_vida_estrutura(p.estr_id, p.vida_max * 0.35)
			feridos.append(p)
	j.partida.metal = 400
	await _segundos(0.4)
	var robo := mc + Vector3(10, 0, 12)
	robo.y = TerrenoTeste.altura(robo.x, robo.z) + 0.3
	j.armadura.teleportar(robo, Armadura.Estado.CHAO)
	var para := (mc - robo).normalized()
	j.camera.yaw = atan2(-para.x, -para.z)
	j.camera.pitch = -0.12
	j.partida.ciclo = maxi(j.partida.ciclo, 1)
	j._ao_mudar(Partida.Fase.CALMA)
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _segundos(1.5)
	await _foto("pergunta")
	j.aceitar_conserto()
	await _segundos(1.0)
	# o drone soldando: espera chegar no módulo
	var t := 0.0
	while t < 12.0 and not (b.conserto_alvo != null and b._drone.global_position.distance_to(b._sobre_o_conserto(b.conserto_alvo)) < 1.0):
		await _segundos(0.2)
		t += 0.2
	await _segundos(0.8)
	await _foto("tela_drone_consertando")
	j.hud.visible = false
	j.hud_jogo.visible = false
	cam.make_current()
	var alvo := b.conserto_alvo
	if alvo:
		var ac := alvo.centro()
		await _vista("drone_soldando", ac + Vector3(11, alvo.topo() + 3.0, 13), ac + Vector3(0, alvo.topo() * 0.8, 0))
	# um prédio menor depois do módulo
	j.partida.metal = 400
	sim.definir_vida_estrutura(b.modulo.estr_id, b.modulo.vida_max)
	t = 0.0
	while t < 20.0 and not (b.conserto_alvo != null and b.conserto_alvo != b.modulo and b._drone.global_position.distance_to(b._sobre_o_conserto(b.conserto_alvo)) < 1.0):
		await _segundos(0.2)
		t += 0.2
	if b.conserto_alvo:
		var pc := b.conserto_alvo.centro()
		await _vista("drone_no_%s" % b.conserto_alvo.tipo, pc + Vector3(-6, b.conserto_alvo.topo() + 2.5, 7), pc + Vector3(0, b.conserto_alvo.topo() * 0.8, 0))
	# a carta Consertar da visão do drone, a qualquer hora: escolhida, e depois com o drone consertando
	b.parar_conserto()
	sim.definir_vida_estrutura(b.modulo.estr_id, b.modulo.vida_max * 0.6)
	for p in feridos:
		if is_instance_valid(p) and not p.caido:
			sim.definir_vida_estrutura(p.estr_id, p.vida_max * 0.4)
	await _segundos(0.4)
	var d := j.drone
	d.abrir()
	d.usando_mouse = false
	d._escolher(VistaDrone.OPCOES.find("consertar"))
	await _segundos(1.0)
	await _foto("carta_consertar")
	d._apertar()
	await _segundos(2.5)
	await _foto("carta_consertando")
	d.fechar()


# ---------------------------------------------------------------- a munição pelo módulo (doc §52)

func _municao() -> void:
	var mc := j.base.modulo.centro()
	var robo := mc + Vector3(-7, 0, 8)
	robo.y = TerrenoTeste.altura(robo.x, robo.z) + 0.3
	j.armadura.teleportar(robo, Armadura.Estado.CHAO)
	var para := (mc - robo).normalized()
	j.camera.yaw = atan2(-para.x, -para.z)
	j.camera.pitch = -0.1
	Arsenal.granadas = 1
	j.partida.metal = 400
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _segundos(1.6)
	await _foto("municao")


# ---------------------------------------------------------------- fotos

func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	de.y = maxf(de.y, TerrenoTeste.altura(de.x, de.z) + 0.8)
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _segundos(0.5)
	await _foto(nome)


func _foto(nome: String) -> void:
	_n += 1
	var caminho := await j.foto("estudo_%d_%s" % [_n, nome])
	if caminho != "":
		_fotos.append(caminho)


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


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
	var caminho := _fotos[0].get_base_dir().path_join("estudo_folha.png")
	folha.save_png(caminho)
	print("FOLHA %s" % caminho)
