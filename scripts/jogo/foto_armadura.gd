class_name FotoArmadura
extends Node
## Fotos do andador pesado (Etapa 4, doc §43 a §45): `godot --path . -- --foto-armadura` põe o escolhido (o C,
## quatro patas, com 3 m, na versão trabalhada do Blender: `Andador`) no chão perto do módulo, em linha com o nosso
## robô, um corredor, um couraçado e um saltador (a escala), e outro robô entrando pela escotilha aberta. A primeira
## foto põe o rascunho (`RascunhoArmadura` "quatro3") ao lado, para comparar. Salva
## tools/capturas/armadura_<n>_<nome>.png e a folha armadura_folha.png. Depois fecha.

const PASSO := 10.0  # metros entre uma armadura e a outra

var j: Jogo
var cam: Camera3D
var _n := 0
var _fotos: Array[String] = []
var _nomes: Array[Label3D] = []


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
	j.armadura.visible = false
	var c := j.base.modulo.centro()
	# o lugar: a volta do módulo onde o chão é mais plano
	var melhor := INF
	var fora := Vector3.FORWARD
	for k in 16:
		var d := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
		var lado := d.cross(Vector3.UP)
		var hs: Array[float] = []
		for i in 7:
			var p := c + d * 32.0 + lado * (i - 3) * PASSO * 0.6
			hs.append(TerrenoTeste.altura(p.x, p.z))
		var faixa: float = hs.max() - hs.min()
		if faixa < melhor:
			melhor = faixa
			fora = d
	var lado := fora.cross(Vector3.UP)  # visto de frente, +lado fica à esquerda
	var meio := c + fora * 32.0
	meio.y = TerrenoTeste.altura(meio.x, meio.z)
	var giro := atan2(-fora.x, -fora.z)  # olhando para fora da base, como o robô
	var vez := Basis(Vector3.UP, giro)
	var f := vez * Vector3(0, 0, -1)  # a frente
	print("ARMADURA em %s, desnível %.2f m" % [meio, melhor])
	# o andador (a versão trabalhada) e o rascunho ao lado, só para a foto de comparar
	var c3 := _andador(meio + lado * 3.0, giro, vez)
	var c6 := _armadura("quatro3", meio - lado * 6.5, giro, vez)
	_nome("C · versão nova", c3.global_position + Vector3(0, 4.3, 0))
	_nome("C · rascunho", c6.global_position + Vector3(0, 4.3, 0))
	var q3 := c3.global_position
	# em linha com ele, na mesma distância da câmera: o robô e um corredor de um lado, um couraçado e um saltador
	# do outro (e outro robô entrando pela escotilha)
	var robo := _robo(q3 + lado * 3.0, giro)
	var robo6 := _robo(c6.global_position - lado * 3.0, giro)
	var entrando := TropaVisual.new("robo")
	j.add_child(entrando)
	c3.abrir(1.0)
	c3.mirar(0.0, 0.08)
	entrando.global_position = c3.global_transform * (c3.soleira + Vector3(0, 0.02, 0.22))
	entrando.rumo = giro
	entrando.posar("abaixado")  # o robô tem 1,2 m e a escotilha 1,05 m: entra abaixado (doc §46)
	var sim: Object = j.base.sim
	sim.limpar()
	sim.soltar(1, q3 + lado * 4.6, 0.1, 0)  # corredor
	sim.soltar(1, q3 - lado * 3.6, 0.1, 3)  # couraçado
	sim.soltar(1, q3 - lado * 5.6 + f * 0.6, 0.1, 1)  # saltador
	for k in 5:
		await get_tree().physics_frame
	Engine.time_scale = 0.0005  # os insetos param onde estão (zero divide por zero na paisagem)
	await _esperar(50)

	var alvo := meio + Vector3(0, 1.8, 0)
	cam.fov = 40.0
	await _vista("comparar", meio + f * 22.0 + Vector3(0, 4.0, 0), alvo)
	for r in _nomes:
		r.visible = false
	c6.visible = false
	robo6.visible = false
	cam.fov = 26.0  # lente fechada: a escala não engana
	var foco := q3 + Vector3(0, 1.3, 0)
	await _vista("frente", q3 + f * 21.0 + lado * 4.0 + Vector3(0, 2.4, 0), foco - lado * 0.4)
	await _vista("de_frente_baixo", q3 + f * 18.0 + Vector3(0, 1.0, 0), foco - lado * 0.4)
	await _vista("costas", q3 - f * 15.0 - lado * 6.0 + Vector3(0, 3.2, 0), foco)
	await _vista("escotilha", q3 - f * 7.0 - lado * 2.4 + Vector3(0, 1.9, 0), q3 - f * 1.2 + Vector3(0, 1.4, 0))
	cam.fov = 30.0
	await _vista("torre", q3 + f * 6.5 + lado * 3.2 + Vector3(0, 3.6, 0), q3 - f * 0.3 + Vector3(0, 2.3, 0))
	cam.fov = 26.0
	cam.fov = 40.0
	await _vista("drone", q3 + f * 8.0 + Vector3(0, 14.0, 0), q3)
	# por dentro (doc §46): o casco cortado ao meio, com o robô sentado e, depois, deitado
	sim.limpar()
	robo.visible = false
	await _por_dentro(c3, entrando, giro)
	Engine.time_scale = 1.0
	_folha()
	print("FOTO ARMADURA OK (%d fotos; robô em %s)" % [_n, robo.global_position])
	j.fechar(0)


func _armadura(v: String, p: Vector3, giro: float, vez: Basis) -> RascunhoArmadura:
	p.y = _chao_em(p, vez, 1.8 if v == "quatro3" else 3.4)
	var a := RascunhoArmadura.new(v)
	j.add_child(a)
	a.global_position = p
	a.rotation.y = giro
	a.montar(p.y)
	return a


## As duas formas do robô caber no andador (doc §46), em corte: o lado esquerdo do casco some e dá para ver a
## cabine. Sentado: no berço, as pernas esticadas à frente e as mãos nos comandos, de frente para as telas.
## Deitado: de costas no catre, a cabeça para a frente e a tela no teto.
func _por_dentro(a: Andador, r: TropaVisual, giro: float) -> void:
	a.cortar(0.0)
	a.abrir(0.0)
	var xf := a.global_transform
	var escuro := Andador._material("escuro", false)
	var laranja := Andador._material("laranja", false)
	var azul := Andador._material("luz_azul", false)
	var metal := Andador._material("metal", false)
	# a cabine: as paredes de dentro (só as faces de trás aparecem) e uma luz no teto
	var paredes := StandardMaterial3D.new()
	paredes.albedo_color = Color(0.16, 0.16, 0.17)
	paredes.roughness = 0.8
	paredes.cull_mode = BaseMaterial3D.CULL_FRONT
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1.32, 1.06, 2.02)
	var mi := MeshInstance3D.new()
	mi.mesh = caixa
	mi.material_override = paredes
	a.add_child(mi)
	mi.position = Vector3(0, 1.53, 0.16)
	var lampada := OmniLight3D.new()
	lampada.light_color = Color(0.75, 0.88, 1.0)
	lampada.light_energy = 1.6
	lampada.omni_range = 2.6
	a.add_child(lampada)
	lampada.position = Vector3(0.3, 1.95, 0.1)
	# sentado: o berço (assento comprido e encosto inclinado) e, na frente, o painel com as telas e o manche
	var berco := Node3D.new()
	a.add_child(berco)
	_peca(berco, Vector3(0.66, 0.12, 0.98), Vector3(0.05, 1.08, 0.12), escuro)
	_peca(berco, Vector3(0.56, 0.05, 0.9), Vector3(0.05, 1.16, 0.12), laranja)
	_peca(berco, Vector3(0.66, 0.66, 0.1), Vector3(0.05, 1.46, 0.66), escuro, Vector3(-0.22, 0, 0))
	_peca(berco, Vector3(0.56, 0.54, 0.04), Vector3(0.05, 1.46, 0.6), laranja, Vector3(-0.22, 0, 0))
	_peca(berco, Vector3(0.9, 0.46, 0.12), Vector3(0.05, 1.66, -0.78), escuro, Vector3(0.35, 0, 0))
	_peca(berco, Vector3(0.36, 0.26, 0.03), Vector3(-0.17, 1.68, -0.71), azul, Vector3(0.35, 0, 0))
	_peca(berco, Vector3(0.3, 0.22, 0.03), Vector3(0.27, 1.68, -0.71), azul, Vector3(0.35, 0, 0))
	_peca(berco, Vector3(0.6, 0.1, 0.22), Vector3(0.05, 1.36, -0.5), escuro)
	_peca(berco, Vector3(0.05, 0.2, 0.05), Vector3(0.05, 1.5, -0.45), metal)
	r.global_basis = Basis.IDENTITY
	r.rumo = giro
	r.posar("sentado")
	r.global_position = xf * Vector3(0.05, 1.3, 0.45)
	r.assentar((xf * Vector3(0, 1.185, 0)).y)
	cam.fov = 24.0
	var de := xf * Vector3(-6.6, 2.2, 0.3)
	var para := xf * Vector3(0, 1.5, 0.05)
	await _vista("dentro_sentado", de, para)
	# deitado: o catre de comprido, o encosto da cabeça na frente e a tela no teto, em cima do rosto
	berco.visible = false
	var catre := Node3D.new()
	a.add_child(catre)
	_peca(catre, Vector3(0.66, 0.12, 1.62), Vector3(0.05, 1.07, 0.24), escuro)
	_peca(catre, Vector3(0.56, 0.05, 1.5), Vector3(0.05, 1.15, 0.24), laranja)
	_peca(catre, Vector3(0.5, 0.14, 0.24), Vector3(0.05, 1.22, -0.48), escuro)
	_peca(catre, Vector3(0.6, 0.06, 0.4), Vector3(0.05, 2.0, -0.3), escuro)
	_peca(catre, Vector3(0.48, 0.02, 0.3), Vector3(0.05, 1.97, -0.3), azul)
	_peca(catre, Vector3(0.12, 0.3, 0.9), Vector3(0.62, 1.3, 0.0), escuro)
	r.posar("deitado")
	r.rumo = 0.0
	r.global_basis = xf.basis * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2.0)
	r.global_position = xf * Vector3(0.05, 1.5, 0.95)
	r.assentar((xf * Vector3(0, 1.175, 0)).y)
	await _vista("dentro_deitado", de, para)


## Uma caixa chanfrada da cabine, no espaço do andador (a chapa da máquina quer saber onde ela fica).
func _peca(pai: Node3D, t: Vector3, pos: Vector3, mat: Material, giro := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Acabamento.caixa(t, minf(0.02, t[t.min_axis_index()] * 0.4))
	mi.material_override = mat
	pai.add_child(mi)
	mi.position = pos
	mi.rotation = giro
	mi.set_instance_shader_parameter("repouso", pos)


func _andador(p: Vector3, giro: float, vez: Basis) -> Andador:
	p.y = _chao_em(p, vez, 1.8)
	var a := Andador.new()
	j.add_child(a)
	a.global_position = p
	a.rotation.y = giro
	return a


func _robo(p: Vector3, giro: float) -> TropaVisual:
	var r := TropaVisual.new("robo")
	j.add_child(r)
	p.y = TerrenoTeste.altura(p.x, p.z)
	r.global_position = p
	r.rumo = giro
	return r


## A altura do chão para a armadura: a média embaixo dela (num raio `r`), para não ficar no ar nem enterrada.
func _chao_em(p: Vector3, vez: Basis, r: float) -> float:
	var soma := 0.0
	var n := 0
	for dx in [-1.0, 0.0, 1.0]:
		for dz in [-1.0, 0.0, 1.0]:
			var q := p + vez * Vector3(dx * r, 0, dz * r)
			soma += TerrenoTeste.altura(q.x, q.z)
			n += 1
	return soma / n


func _nome(texto: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 96
	l.pixel_size = 0.008
	l.outline_size = 18
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	j.add_child(l)
	l.global_position = pos
	_nomes.append(l)


func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	_n += 1
	var chao := TerrenoTeste.altura(de.x, de.z) + 0.8
	de.y = maxf(de.y, chao)
	cam.make_current()
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _esperar(12)
	var caminho := await j.foto("armadura_%d_%s" % [_n, nome])
	if caminho != "":
		_fotos.append(caminho)


## Junta as fotos numa folha só: a fila em cima (frente, costas, do alto) e, embaixo, uma armadura por linha
## (frente e costas).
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
	var caminho := _fotos[0].get_base_dir().path_join("armadura_folha.png")
	folha.save_png(caminho)
	print("FOLHA %s" % caminho)


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
