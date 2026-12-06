class_name Hangar
extends Node3D
## O hangar (doc §7, §66 e §68): as vagas ao lado do módulo, o andador a sudeste, o cerco a sudoeste e o leve ao
## norte; o caça a nordeste (doc §80). Cada vaga tem a placa de concreto no chão, com a borda laranja e as luzinhas
## nos cantos, e um guindaste preso no costado do módulo, virado para ela.
##
## Parado, o guindaste fica em pé, com a lança recolhida para o céu. Com a máquina ferida parada vazia na vaga (e
## metal para pagar), ele baixa a lança até ela ficar deitada sobre a vaga, desce a cabeça de solda pelo cabo e
## solda o casco com o feixe azul e as faíscas. Quem conserta e paga é a `Pilotagem._hangar`: ela pede o guindaste
## (`pede_guindaste`) e só solda quando ele chegou (`guindaste_pronto`). Acabado, a cabeça sobe e a lança volta a
## ficar em pé. Nada aqui tem colisão: a lança passa a 4,6 m do chão, por cima das máquinas.
## As vagas e os guindastes existem desde o começo, mesmo sem a máquina (doc §71): comprada, ela nasce na vaga em
## obra, e o guindaste baixa e solda junto com o drone (`Pilotagem.construindo`).

const ALTURA := 4.6  # m acima do chão do módulo: onde a lança se prende no costado
const RAIO_MODULO := 3.4  # o costado do módulo nessa altura
const SOBE := 1.2  # rad: a lança recolhida, quase em pé
const GIRO := 0.5  # rad/s, baixando ou subindo
const CABO := 1.4  # m/s: a cabeça descendo ou subindo
const PLACA := 5.6  # m: o lado da placa de concreto da vaga
const PLACAS := {"caca": Vector2(7.2, 7.8)}  # as maiores (x, z da vaga): o caça tem 6 m de duto a duto e 6,7 m com a arma

var jogo: Jogo
var gruas: Array[Dictionary] = []  # uma por vaga (leve, andador, cerco e caça): as peças e o estado (`_grua`)


func montar(j: Jogo) -> void:
	jogo = j
	for t: String in Num.MAQUINAS:
		gruas.append(_grua(t))


## Onde fica a vaga do `tipo`, mesmo sem a máquina comprada.
func vaga_de(t: String) -> Transform3D:
	match t:
		"cerco":
			return jogo.base.vaga_cerco()
		"leve":
			return jogo.base.vaga_leve()
		"caca":
			return jogo.base.vaga_caca()
	return jogo.base.vaga_andador()


func _process(delta: float) -> void:
	if jogo == null:
		return
	for g in gruas:
		_animar(g, delta)


# ---------------------------------------------------------------- o movimento

func _animar(g: Dictionary, delta: float) -> void:
	var m := jogo.maquina(String(g["tipo"]))
	if not is_instance_valid(m):
		m = null
	var pivo: Node3D = g["pivo"]
	var quer := m != null and m.pede_guindaste
	var ang: float = g["ang"]
	var desce: float = g["desce"]
	var comp: float = g["comp"]
	# baixa a lança e só depois desce a cabeça; para recolher, sobe a cabeça antes da lança
	if quer:
		ang = move_toward(ang, 0.0, GIRO * delta)
		if ang <= 0.001:
			desce = move_toward(desce, 1.0, delta * CABO / maxf(g["queda"], 0.5))
	else:
		desce = move_toward(desce, 0.0, delta * CABO / maxf(g["queda"], 0.5))
		if desce <= 0.001:
			ang = move_toward(ang, SOBE, GIRO * delta)
	var mexe := absf(ang - float(g["ang"])) > 0.00001 or absf(desce - float(g["desce"])) > 0.00001
	g["ang"] = ang
	g["desce"] = desce
	pivo.rotation.z = ang
	var som: Variant = g["som"]  # (o `fechar` dos testes solta todos os sons antes de sair)
	if is_instance_valid(som):
		if mexe and not som.playing:
			som.play()
		elif not mexe and som.playing:
			som.stop()
	if m:
		m.guindaste_pronto = quer and ang <= 0.001 and desce >= 0.999
	# a cabeça pende do carrinho na ponta da lança, sempre de prumo
	var ponta := pivo.global_transform * Vector3(comp - 0.35, -0.3, 0.0)
	var alvo_y := vaga_de(String(g["tipo"])).origin.y + 3.0
	if m and not m.pronta():
		alvo_y = m.andador.global_position.y + m.altura_obra() + 0.9  # em obra: logo acima da beira que se solda
	elif m:
		alvo_y = m.andador.casco.global_position.y + (1.15 if m.destruido else 1.45)
	var topo_y := ponta.y - 0.55
	g["queda"] = maxf(0.0, topo_y - alvo_y)
	var cabeca: Node3D = g["cabeca"]
	cabeca.global_position = Vector3(ponta.x, lerpf(topo_y, minf(alvo_y, topo_y), smoothstep(0.0, 1.0, desce)), ponta.z)
	cabeca.global_rotation = Vector3(0.0, (g["raiz"] as Node3D).global_rotation.y, 0.0)
	# (de baixo para cima: o cilindro nasce em pé, e um cabo de prumo para baixo seria um giro de 180° indefinido)
	_esticar(g["cabo"], cabeca.global_position + Vector3(0, 0.22, 0), ponta)
	_esticar(g["estai"], pivo.global_transform * Vector3(comp * 0.62, 0.42, 0.0), (g["mastro"] as Node3D).global_position)
	# soldando: o feixe azul até o casco, as faíscas e o som
	var feixe: MeshInstance3D = g["feixe"]
	var luz: OmniLight3D = g["luz"]
	var solda := m != null and (m.consertando_hangar or (m.construindo and m.guindaste_pronto))
	feixe.visible = solda
	luz.visible = solda
	if not solda:
		return
	var casco := m.andador.casco.global_position + Vector3(0, 0.75 if not m.destruido else 0.5, 0)
	if not m.pronta():
		casco = m.andador.global_position + Vector3(0, m.altura_obra(), 0)  # a beira da obra
	_esticar(feixe, casco, cabeca.global_position + Vector3(0, -0.2, 0))
	luz.light_energy = 1.4 + 0.8 * sin(Time.get_ticks_msec() * 0.05)
	g["faisca"] = float(g["faisca"]) - delta
	if float(g["faisca"]) <= 0.0:
		g["faisca"] = 0.22
		EfeitosTiro.impacto(self, casco + Vector3(randf_range(-0.7, 0.7), randf_range(-0.2, 0.2), randf_range(-0.7, 0.7)), 0.55)
		Som.toque3d(self, "solda", casco, -14.0, 6.0, 50.0)


## Uma peça comprida (o cabo, o estai, o feixe) de `de` até `ate`: o cilindro de 1 m esticado no comprimento.
static func _esticar(mi: MeshInstance3D, de: Vector3, ate: Vector3) -> void:
	var d := ate - de
	var comp := d.length()
	if comp < 0.01:
		return
	var b := Basis(Quaternion(Vector3.UP, d / comp)) * Basis.from_scale(Vector3(1.0, comp, 1.0))
	mi.global_transform = Transform3D(b, (de + ate) * 0.5)


# ---------------------------------------------------------------- o desenho

func _grua(t: String) -> Dictionary:
	var centro := jogo.base.modulo.centro()
	var vaga := vaga_de(t).origin
	var d := Vector2(vaga.x - centro.x, vaga.z - centro.z)
	var dist := d.length()
	d = d / maxf(dist, 0.01)
	var branco := Acabamento.chapa(Color(0.86, 0.85, 0.8), 0.3, 0.45, 1.2, centro.y)
	var laranja := Acabamento.chapa(Acabamento.LARANJA, 0.25, 0.5, 0.6, centro.y)
	var escuro := Acabamento.chapa(Color(0.17, 0.17, 0.18), 0.6, 0.45, 0.0, centro.y)
	var cinza := Acabamento.chapa(Color(0.42, 0.42, 0.41), 0.4, 0.7, 1.4, vaga.y)
	var azul := Acabamento.luz(Color(0.45, 0.85, 1.0), 2.4, Color(0.05, 0.08, 0.1))
	# a raiz: no meio do módulo, com o +X virado para a vaga
	var raiz := Node3D.new()
	raiz.name = "Grua_" + t
	add_child(raiz)
	raiz.global_transform = Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(centro.x, jogo.base.modulo.global_position.y, centro.z))
	# o suporte no costado e o mastro pequeno de onde sai o estai
	var a := Vector3(RAIO_MODULO, ALTURA, 0.0)
	_peca(raiz, Acabamento.caixa(Vector3(0.7, 1.3, 1.0), 0.06), escuro, a + Vector3(-0.15, 0.0, 0.0))
	_peca(raiz, Acabamento.caixa(Vector3(0.12, 1.1, 1.04), 0.02), laranja, a + Vector3(0.2, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		_viga(raiz, a + Vector3(0.0, 0.5, s * 0.38), a + Vector3(0.1, 2.0, 0.0), 0.1, escuro)
	var mastro := Node3D.new()
	raiz.add_child(mastro)
	mastro.position = a + Vector3(0.1, 2.05, 0.0)
	_peca(mastro, Acabamento.cilindro(0.1, 0.1, 0.16, 10), escuro, Vector3.ZERO)
	_luz_pequena(raiz, a + Vector3(0.12, 2.2, 0.0), Color(1.0, 0.25, 0.1))
	# a lança: treliça de três banzos, gira em volta do pino (rotation.z) para baixar ou recolher
	var pivo := Node3D.new()
	pivo.name = "Pivo"
	raiz.add_child(pivo)
	pivo.position = a + Vector3(0.3, -0.1, 0.0)
	var comp := maxf(4.0, dist - a.x - 0.3)
	_peca(pivo, Acabamento.cilindro(0.16, 0.16, 0.95, 12), escuro, Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0))
	for z in [-0.26, 0.26]:
		_viga(pivo, Vector3(0.0, 0.0, z), Vector3(comp, 0.0, z * 0.6), 0.11, laranja)
	_viga(pivo, Vector3(0.0, 0.46, 0.0), Vector3(comp - 0.2, 0.32, 0.0), 0.1, laranja)
	var n := int(comp / 0.8)
	for k in n:
		var x0 := comp * k / n
		var x1 := comp * (k + 1) / n
		var z0 := lerpf(0.26, 0.156, x0 / comp)
		var y1 := lerpf(0.46, 0.32, x1 / comp)
		for s in [-1.0, 1.0]:
			_viga(pivo, Vector3(x0, 0.0, s * z0), Vector3(x1, y1, 0.0), 0.045, escuro)
		_viga(pivo, Vector3(x0, 0.0, -z0), Vector3(x0, 0.0, z0), 0.04, escuro)
	# o carrinho na ponta e a placa com o número da vaga
	_peca(pivo, Acabamento.caixa(Vector3(0.6, 0.36, 0.62), 0.05), escuro, Vector3(comp - 0.35, -0.12, 0.0))
	_peca(pivo, Acabamento.cilindro(0.16, 0.16, 0.12, 12), branco, Vector3(comp - 0.35, -0.12, 0.33), Vector3(PI * 0.5, 0, 0))
	_luz_pequena(pivo, Vector3(comp - 0.05, 0.05, 0.0), Color(1.0, 0.6, 0.15))
	# a cabeça de solda, pendurada no cabo (fora da lança: fica de prumo)
	var cabeca := Node3D.new()
	cabeca.name = "Cabeca"
	add_child(cabeca)
	_peca(cabeca, Acabamento.caixa(Vector3(0.5, 0.36, 0.5), 0.06), branco, Vector3.ZERO)
	_peca(cabeca, Acabamento.caixa(Vector3(0.52, 0.07, 0.52), 0.02), laranja, Vector3(0, 0.08, 0))
	for s in [-1.0, 1.0]:
		var bico := _peca(cabeca, Acabamento.cilindro(0.035, 0.06, 0.42, 8), escuro, Vector3(s * 0.2, -0.3, 0.0))
		bico.rotation.z = s * 0.45
	_peca(cabeca, Acabamento.cilindro(0.09, 0.09, 0.05, 12), azul, Vector3(0, -0.2, 0))
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.5, 0.85, 1.0)
	luz.omni_range = 4.0
	luz.position = Vector3(0, -0.5, 0)
	luz.visible = false
	cabeca.add_child(luz)
	var cabo := _peca(self, Acabamento.cilindro(0.02, 0.02, 1.0, 6), escuro, Vector3.ZERO)
	var estai := _peca(self, Acabamento.cilindro(0.025, 0.025, 1.0, 6), escuro, Vector3.ZERO)
	var mat_feixe := StandardMaterial3D.new()
	mat_feixe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_feixe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_feixe.albedo_color = Color(0.55, 0.9, 1.0, 0.75)
	mat_feixe.emission_enabled = true
	mat_feixe.emission = Color(0.45, 0.85, 1.0)
	mat_feixe.emission_energy_multiplier = 3.0
	var feixe := _peca(self, Acabamento.cilindro(0.035, 0.035, 1.0, 8), mat_feixe, Vector3.ZERO)
	feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	feixe.visible = false
	# a placa da vaga no chão: o concreto, a borda laranja e as luzinhas dos cantos
	var placa := Node3D.new()
	placa.name = "Vaga_" + t
	add_child(placa)
	var tam: Vector2 = PLACAS.get(t, Vector2(PLACA, PLACA))
	# a placa alinhada com a vaga (a grande é retangular); as quadradas, viradas para o módulo como antes
	placa.global_transform = Transform3D(Basis(Vector3.UP, vaga_de(t).basis.get_euler().y if PLACAS.has(t) else raiz.global_rotation.y), vaga)
	var mx := tam.x * 0.5
	var mz := tam.y * 0.5
	_peca(placa, Acabamento.caixa(Vector3(tam.x, 0.14, tam.y), 0.04), cinza, Vector3(0, 0.0, 0))
	var listra := Acabamento.listras(vaga.y)
	for s in [-1.0, 1.0]:
		_peca(placa, Acabamento.caixa(Vector3(tam.x, 0.03, 0.3), 0.01), listra, Vector3(0, 0.08, s * (mz - 0.15)))
		_peca(placa, Acabamento.caixa(Vector3(0.3, 0.03, tam.y - 0.6), 0.01), listra, Vector3(s * (mx - 0.15), 0.08, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_peca(placa, Acabamento.cilindro(0.1, 0.13, 0.35, 10), escuro, Vector3(sx * (mx - 0.15), 0.2, sz * (mz - 0.15)))
			_luz_pequena(placa, Vector3(sx * (mx - 0.15), 0.42, sz * (mz - 0.15)), Color(1.0, 0.6, 0.15))
	pivo.rotation.z = SOBE
	var som := AudioStreamPlayer3D.new()
	som.stream = Som.laco_stream("torre_giro_loop")
	som.pitch_scale = 0.55  # o guindaste: o mesmo servo, mais grave
	som.volume_db = -12.0
	som.bus = Preferencias.bus_de("torre_giro_loop")
	som.unit_size = 8.0
	som.max_distance = 80.0
	pivo.add_child(som)
	return {"som": som, "tipo": t, "raiz": raiz, "pivo": pivo, "mastro": mastro, "cabeca": cabeca, "cabo": cabo, "estai": estai,
		"feixe": feixe, "luz": luz, "comp": comp, "ang": SOBE, "desce": 0.0, "queda": 3.0, "faisca": 0.0}


static func _peca(pai: Node3D, malha: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


static func _viga(pai: Node3D, de: Vector3, ate: Vector3, g: float, mat: Material) -> MeshInstance3D:
	var d := ate - de
	var mi := _peca(pai, Acabamento.caixa(Vector3(g, d.length(), g), g * 0.2), mat, (de + ate) * 0.5)
	mi.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	return mi


static func _luz_pequena(pai: Node3D, pos: Vector3, cor: Color) -> void:
	_peca(pai, Acabamento.caixa(Vector3(0.14, 0.09, 0.14), 0.03), Acabamento.luz(cor, 2.2, cor * 0.4), pos)
