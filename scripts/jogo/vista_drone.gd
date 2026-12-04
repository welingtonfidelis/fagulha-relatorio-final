class_name VistaDrone
extends Node3D
## A visão do drone (doc §8.1 e §17), simples, da Etapa 1: a câmera sobe para cima da base, o tempo corre a
## 25%, o robô fica parado onde estava (e ainda pode ser mordido). Daqui se constrói e se dão as ordens.
##
## Teclado e mouse: WASD move, Q/E giram, roda do mouse aproxima, o mouse aponta; clique põe, botão direito
## cancela, 1 a 9 e 0 (ou Tab / Shift+Tab) escolhem, R gira, X desmonta o que está sob o cursor; F conserta tudo,
## H chama a horda agora (na calma), C troca o recolher dos coletores; M (ou o touchpad, ou o Create) volta.
## Na Etapa 2 a vista mostra a rede de energia: um anel em volta do módulo e de cada poste (o que está fora não
## liga), e os prédios parados por falta de energia.
## Controle: analógico esquerdo move, direito gira e aproxima, L1/R1 escolhem, X põe, O cancela, triângulo
## gira, quadrado desmonta; setas: cima conserta, direita chama a horda, esquerda troca o recolher.

const OPCOES := ["muro", "portao", "torre", "extrator", "painel", "poste", "antena", "cilindro", "geotermico", "digestor", "forja", "coletor"]
const DIST_MIN := 16.0
const DIST_MAX := 160.0

var jogo: Node  # o Jogo (CenaRobo)
var base: Base
var partida: Partida
var ativa := false
var escolha := 0
var girado := false
var cam: Camera3D
var foco := Vector3.ZERO  # o ponto do chão no meio da vista
var yaw := 0.0
var dist := 55.0
var cursor := Vector3.ZERO
var usando_mouse := true
var muro_de := Vector2i(-1, -1)  # o começo da linha de muro (-1: nenhum)
var motivo := ""  # por que não cabe (a tela mostra)
var custo := 0
var quantos := 0  # células de muro que cabem na linha
var em_cima: Predio = null
var confirmar_t := 0.0  # a segunda vez confirma gastar abaixo da reserva (doc §16)
var mensagem := ""
var mensagem_t := 0.0

var _celulas: Array[Vector2i] = []
var _boas: Array[bool] = []
var _tam := Vector2i.ONE
var _fantasmas: Array[MeshInstance3D] = []
var _mat_ok: StandardMaterial3D
var _mat_nao: StandardMaterial3D
var _anel: MeshInstance3D
var _aneis: Array[MeshInstance3D] = []  # a rede: um por nó
var _mat_rede: StandardMaterial3D
var _mat_rede_plano: StandardMaterial3D
var _painel: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 3000.0
	add_child(cam)
	_mat_ok = _mat_fantasma(Color(0.3, 1.0, 0.5, 0.35))
	_mat_nao = _mat_fantasma(Color(1.0, 0.25, 0.2, 0.35))
	_anel = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = Num.BASE_RAIO - 0.25
	t.outer_radius = Num.BASE_RAIO + 0.25
	t.rings = 96
	_anel.mesh = t
	_anel.material_override = _mat_fantasma(Color(0.4, 0.85, 1.0, 0.25))
	_anel.top_level = true
	add_child(_anel)
	_mat_rede = _mat_fantasma(Color(0.45, 0.9, 1.0, 0.35))
	_mat_rede_plano = _mat_fantasma(Color(0.45, 0.9, 1.0, 0.14))
	visible = false


func montar_painel(camada: CanvasLayer) -> void:
	_painel = PainelDrone.new()
	_painel.vista = self
	_painel.visible = false
	camada.add_child(_painel)


func _mat_fantasma(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = Color(cor.r, cor.g, cor.b)
	m.emission_energy_multiplier = 0.6
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	return m


func abrir() -> void:
	if ativa:
		return
	ativa = true
	var robo: Node3D = jogo.get("armadura")
	foco = robo.global_position
	foco.y = base.altura(foco.x, foco.z)
	yaw = float(jogo.get("camera").get("yaw"))
	dist = 55.0
	muro_de = Vector2i(-1, -1)
	cam.current = true
	_terreno_segue(cam)
	Engine.time_scale = Num.DRONE_TEMPO
	_congelar(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_painel.visible = true
	_anel.global_position = base.modulo.centro() + Vector3(0, 0.3, 0)


func fechar() -> void:
	if not ativa:
		return
	ativa = false
	muro_de = Vector2i(-1, -1)
	Engine.time_scale = 1.0
	var cam_robo := jogo.get("camera").get("cam") as Camera3D
	cam_robo.current = true
	_terreno_segue(cam_robo)
	_congelar(false)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	visible = false
	_painel.visible = false
	for f in _fantasmas:
		f.visible = false
	for a in _aneis:
		a.visible = false


## O Terrain3D detalha o chão em volta da câmera que segue: a do drone fica longe do robô.
func _terreno_segue(c: Camera3D) -> void:
	if TerrenoTeste.terreno and is_instance_valid(TerrenoTeste.terreno):
		TerrenoTeste.terreno.call("set_camera", c)


## Enquanto a vista está aberta, o robô, a câmera dele, o tiro e a roda param (o enxame continua).
func _congelar(sim: bool) -> void:
	var modo := Node.PROCESS_MODE_DISABLED if sim else Node.PROCESS_MODE_INHERIT
	for n in ["armadura", "tiro", "roda", "camera"]:
		var no: Node = jogo.get(n)
		if no:
			no.process_mode = modo
	var hud: Control = jogo.get("hud")
	if hud:
		hud.visible = not sim


func _process(delta: float) -> void:
	if not ativa:
		return
	var d := delta / maxf(Engine.time_scale, 0.01)  # a vista anda no tempo de verdade
	confirmar_t = maxf(0.0, confirmar_t - d)
	mensagem_t = maxf(0.0, mensagem_t - d)
	_mover(d)
	_cursor()
	_previa()
	_rede()


## Os anéis da rede: o módulo e cada poste ligado (os em obra, mais fracos). O anel do muro só com muro ou portão.
func _rede() -> void:
	var nos := base.nos_rede()
	while _aneis.size() < nos.size():
		var mi := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.rings = 72
		t.ring_segments = 4
		mi.mesh = t
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_aneis.append(mi)
	for k in _aneis.size():
		var mi := _aneis[k]
		mi.visible = k < nos.size()
		if not mi.visible:
			continue
		var n: Array = nos[k]
		var r := float(n[1])
		var t := mi.mesh as TorusMesh
		if not is_equal_approx(t.outer_radius, r + 0.2):
			t.inner_radius = r - 0.2
			t.outer_radius = r + 0.2
		mi.global_position = (n[0] as Vector3) + Vector3(0, 0.4, 0)
		mi.material_override = _mat_rede if bool(n[2]) else _mat_rede_plano
	_anel.visible = tipo() == "muro" or tipo() == "portao"


func _mover(d: float) -> void:
	var mov := Input.get_vector("esquerda", "direita", "frente", "tras")
	var olhar := Input.get_vector("olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo")
	if mov.length() > 0.2 and Input.get_connected_joypads().size() > 0 and Botoes.controle:
		usando_mouse = false
	if Input.is_physical_key_pressed(KEY_Q):
		olhar.x -= 1.0
	if Input.is_physical_key_pressed(KEY_E):
		olhar.x += 1.0
	yaw -= olhar.x * 1.8 * d
	dist = clampf(dist * (1.0 + olhar.y * 1.2 * d), DIST_MIN, DIST_MAX)
	var frente := Vector3(-sin(yaw), 0, -cos(yaw))
	var lado := Vector3(cos(yaw), 0, -sin(yaw))
	foco += (lado * mov.x - frente * mov.y) * dist * 1.1 * d
	# a visão do drone não passa da serra (doc §31)
	var r := Vector2(foco.x, foco.z).length()
	var lim := Mundo.SERRA_R - Mundo.SERRA_VAR
	if r > lim:
		foco.x *= lim / r
		foco.z *= lim / r
	foco.y = lerpf(foco.y, base.altura(foco.x, foco.z), minf(1.0, d * 4.0))
	var atras := Vector3(sin(yaw), 0, cos(yaw))
	cam.global_position = foco + atras * dist * 0.55 + Vector3.UP * dist * 0.85
	cam.look_at(foco, Vector3.UP)


## Onde o cursor bate no chão: o mouse (num raio da câmera) ou o meio da tela.
func _cursor() -> void:
	if not usando_mouse or DisplayServer.get_name() == "headless":
		cursor = foco
		return
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var n := cam.project_ray_normal(mp)
	var t := 0.0
	var antes := 0.0
	var achou := false
	while t < 800.0:
		var p := o + n * t
		if p.y <= base.altura(p.x, p.z):
			achou = true
			break
		antes = t
		t += 2.0
	if not achou:
		cursor = foco
		return
	var a := antes
	var b := t
	for k in 10:
		var m := (a + b) * 0.5
		var p := o + n * m
		if p.y <= base.altura(p.x, p.z):
			b = m
		else:
			a = m
	cursor = o + n * b


func tipo() -> String:
	return OPCOES[escolha]


## Calcula o que o clique poria agora (células, se cabem, custo, motivo) e desenha os fantasmas.
func _previa() -> void:
	var c := base.cel(cursor)
	em_cima = base.predio_em(c)
	_celulas.clear()
	_boas.clear()
	motivo = ""
	custo = 0
	quantos = 0
	var t := tipo()
	match t:
		"muro":
			_tam = Vector2i.ONE
			var de := muro_de if muro_de.x >= 0 else c
			var linha := Base.linha(de, c)
			if linha.size() > Num.MURO_MAX:
				linha = linha.slice(0, Num.MURO_MAX)
			for k in linha:
				_celulas.append(k)
				var boa := base.cabe("muro", k, Vector2i.ONE) == ""
				_boas.append(boa)
				if boa:
					quantos += 1
			custo = quantos * int(Num.PREDIOS["muro"]["custo"])
			if quantos == 0:
				motivo = base.cabe("muro", c, Vector2i.ONE)
		"geotermico":
			_tam = Vector2i(2, 2)
			var fs := base.fissura_perto(cursor, 8.0)
			if fs.is_empty():
				motivo = base.cabe("geotermico", Vector2i(-99, -99), _tam) if not partida.pesquisa.aberto("geotermico") else "aponte uma fissura (as rachaduras acesas)"
			else:
				var c0: Vector2i = fs["cel"]
				_celulas.append(c0)
				motivo = base.cabe("geotermico", c0, _tam)
				_boas.append(motivo == "")
			custo = int(Num.PREDIOS["geotermico"]["custo"])
		"coletor":
			custo = Num.COLETOR_CUSTO
		"extrator":
			_tam = Vector2i(2, 2)
			var jz := base.jazida_perto(cursor, 8.0)
			if jz.is_empty():
				motivo = "aponte uma jazida (os cristais azuis)"
			else:
				var c0: Vector2i = jz["cel"]
				_celulas.append(c0)
				motivo = base.cabe("extrator", c0, _tam)
				_boas.append(motivo == "")
			custo = int(Num.PREDIOS["extrator"]["custo"])
		_:
			_tam = Vector2i(int(Num.PREDIOS[t]["tam"].x), int(Num.PREDIOS[t]["tam"].y))
			if girado:
				_tam = Vector2i(_tam.y, _tam.x)
			var c0 := c - Vector2i(_tam.x / 2, _tam.y / 2)
			_celulas.append(c0)
			motivo = base.cabe(t, c0, _tam)
			_boas.append(motivo == "")
			custo = int(Num.PREDIOS[t]["custo"])
	if motivo == "" and custo > partida.metal:
		motivo = "falta metal (%d)" % custo
	_fantasmas_desenhar()


func _fantasmas_desenhar() -> void:
	while _fantasmas.size() < maxi(_celulas.size(), 1):
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.top_level = true
		add_child(mi)
		_fantasmas.append(mi)
	for k in _fantasmas.size():
		var f := _fantasmas[k]
		if k >= _celulas.size():
			f.visible = false
			continue
		f.visible = true
		var alto := 3.0 if tipo() == "muro" else (3.6 if tipo() != "extrator" and tipo() != "geotermico" else 2.0)
		(f.mesh as BoxMesh).size = Vector3(_tam.x * Num.CELULA - 0.1, alto, _tam.y * Num.CELULA - 0.1)
		f.global_position = base.meio(_celulas[k], _tam) + Vector3(0, alto * 0.5, 0)
		f.material_override = _mat_ok if (_boas[k] and motivo == "") else _mat_nao


func avisar(texto: String) -> void:
	mensagem = texto
	mensagem_t = 2.5


# ---------------------------------------------------------------- entrada

func _unhandled_input(ev: InputEvent) -> void:
	if not ativa:
		return
	if ev.is_action_pressed("drone") or ev.is_action_pressed("menu"):
		fechar()
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventMouseMotion:
		usando_mouse = true
		return
	var mb := ev as InputEventMouseButton
	if mb and mb.pressed:
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				usando_mouse = true
				_por()
			MOUSE_BUTTON_RIGHT:
				_cancelar()
			MOUSE_BUTTON_WHEEL_UP:
				dist = clampf(dist * 0.88, DIST_MIN, DIST_MAX)
			MOUSE_BUTTON_WHEEL_DOWN:
				dist = clampf(dist * 1.14, DIST_MIN, DIST_MAX)
		get_viewport().set_input_as_handled()
		return
	var jb := ev as InputEventJoypadButton
	if jb and jb.pressed:
		usando_mouse = false
		match jb.button_index:
			JOY_BUTTON_A:
				_por()
			JOY_BUTTON_B:
				_cancelar()
			JOY_BUTTON_Y:
				girado = not girado
			JOY_BUTTON_X:
				_desmontar()
			JOY_BUTTON_LEFT_SHOULDER:
				_escolher(escolha - 1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_escolher(escolha + 1)
			JOY_BUTTON_DPAD_UP:
				_consertar()
			JOY_BUTTON_DPAD_RIGHT:
				_antecipar()
			JOY_BUTTON_DPAD_LEFT:
				_recolher()
		get_viewport().set_input_as_handled()
		return
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo:
		match k.physical_keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				_escolher(k.physical_keycode - KEY_1)
			KEY_0:
				_escolher(9)
			KEY_TAB:
				_escolher(escolha + (-1 if k.shift_pressed else 1))
			KEY_R:
				girado = not girado
			KEY_X, KEY_DELETE, KEY_BACKSPACE:
				_desmontar()
			KEY_F:
				_consertar()
			KEY_H:
				_antecipar()
			KEY_C:
				_recolher()
			KEY_ENTER, KEY_SPACE:
				_por()
			_:
				return
		get_viewport().set_input_as_handled()


func _escolher(i: int) -> void:
	escolha = posmod(i, OPCOES.size())
	muro_de = Vector2i(-1, -1)


func _cancelar() -> void:
	if muro_de.x >= 0:
		muro_de = Vector2i(-1, -1)


## Gastar a ponto de não sobrar metal para um corpo novo pede um segundo aperto (doc §16).
func _reserva_ok(gasto: int) -> bool:
	var corpo := Montagem.corpo_custo()
	if partida.metal >= corpo and partida.metal - gasto < corpo and confirmar_t <= 0.0:
		confirmar_t = 3.0
		avisar("isso deixa menos de %d de metal, o preço de um corpo novo: aperte de novo para confirmar" % corpo)
		return false
	confirmar_t = 0.0
	return true


func _por() -> void:
	var t := tipo()
	if t == "muro" and muro_de.x < 0:
		muro_de = base.cel(cursor)
		return
	if motivo != "":
		avisar(motivo)
		return
	if not _reserva_ok(custo):
		return
	match t:
		"muro":
			var ultimo := muro_de
			for k in _celulas.size():
				if _boas[k] and base.colocar("muro", _celulas[k], Vector2i.ONE):
					ultimo = _celulas[k]
			muro_de = _celulas[_celulas.size() - 1] if not _celulas.is_empty() else ultimo  # a linha continua daqui
		"coletor":
			var erro := base.pedir_coletor()
			avisar(erro if erro != "" else "o módulo vai imprimir um coletor (%d s)" % int(Num.COLETOR_OBRA))
		_:
			base.colocar(t, _celulas[0], _tam)


func _desmontar() -> void:
	if em_cima == null or em_cima == base.modulo:
		return
	avisar("%s desmontado" % em_cima.nome().to_lower())
	base.demolir(em_cima)
	em_cima = null


func _consertar() -> void:
	var falta := base.custo_conserto()
	if falta <= 0:
		avisar("nada para consertar")
		return
	var gasto := base.consertar_tudo()
	avisar("consertado: %d de metal" % gasto if gasto > 0 else "falta metal para consertar (%d)" % falta)


func _antecipar() -> void:
	if partida.fase == Partida.Fase.CALMA:
		partida.antecipar()
		avisar("a sirene vai tocar")


func _recolher() -> void:
	base.recolher_na_sirene = not base.recolher_na_sirene
	avisar("coletores voltam na sirene" if base.recolher_na_sirene else "coletores trabalham até a horda sair (a aposta)")


## O painel da visão do drone: a barra de prédios embaixo, as dicas, o custo junto do cursor e as barras de vida
## dos prédios feridos e das obras.
class PainelDrone:
	extends Control

	var vista: VistaDrone
	var _fonte: Font

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fonte = ThemeDB.fallback_font

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _texto(p: Vector2, t: String, tam: int, cor: Color, meio := false) -> void:
		if meio:
			p.x -= _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5
		draw_string_outline(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.7 * cor.a))
		draw_string(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

	func _draw() -> void:
		if vista == null or not vista.ativa:
			return
		var b := vista.base
		var cam := vista.cam
		# as barras dos prédios feridos e das obras
		for p in b.predios:
			if not is_instance_valid(p) or p.caido:
				continue
			var mostra := not p.pronto or p.vida < p.vida_max - 0.5
			if not mostra:
				continue
			var onde := p.centro() + Vector3(0, 4.2, 0)
			if cam.is_position_behind(onde):
				continue
			var s := cam.unproject_position(onde)
			var w := 26.0 + p.tam.x * 6.0
			var f := p.obra if not p.pronto else p.vida / p.vida_max
			var cor := Color(0.4, 0.85, 1.0) if not p.pronto else Color(1, 0.25, 0.2).lerp(Color(0.4, 1.0, 0.5), f)
			draw_rect(Rect2(s - Vector2(w * 0.5, 3), Vector2(w, 6)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(s - Vector2(w * 0.5, 3), Vector2(w * f, 6)), cor)
		# os prédios parados (fora da rede ou sem energia)
		for p in b.predios:
			if not is_instance_valid(p) or p.caido or not p.pronto or p.fator > 0.0 or Num.SEM_REDE.has(p.tipo):
				continue
			if int(Num.PREDIOS[p.tipo].get("energia", 0)) >= 0:
				continue
			var onde := p.centro() + Vector3(0, 5.0, 0)
			if cam.is_position_behind(onde):
				continue
			_texto(cam.unproject_position(onde), "sem energia" if p.na_rede else "fora da rede", 13, Color(1.0, 0.35, 0.25, 0.95), true)
		# as jazidas: quanto metal resta
		for j in b.jazidas:
			var onde: Vector3 = j["pos"] + Vector3(0, 2.5, 0)
			if cam.is_position_behind(onde):
				continue
			var s := cam.unproject_position(onde)
			if Rect2(Vector2.ZERO, size).has_point(s):
				_texto(s, "%d" % int(j["estoque"]), 13, Color(0.6, 0.85, 1.0, 0.9), true)
		# junto do cursor: o que vai sair e quanto custa, ou por que não dá
		if cam.is_position_behind(vista.cursor):
			return  # o primeiro quadro, antes de a câmera ir para o lugar
		var sc := cam.unproject_position(vista.cursor)
		var t := vista.tipo()
		var linha := ""
		if t == "muro":
			if vista.muro_de.x < 0:
				linha = "muro: clique no começo da linha"
			else:
				linha = "muro × %d · %d de metal" % [vista.quantos, vista.custo]
		elif t == "coletor":
			linha = "coletor · %d de metal (o módulo imprime)" % vista.custo
		else:
			linha = "%s · %d de metal" % [String(Num.PREDIOS[t]["nome"]).to_lower(), vista.custo]
		if vista.usando_mouse or t != "coletor":
			_texto(sc + Vector2(18, -10), linha, 15, Color(1, 1, 1, 0.95))
			if vista.motivo != "":
				_texto(sc + Vector2(18, 10), vista.motivo, 14, Color(1.0, 0.45, 0.35))
		if not vista.usando_mouse:
			draw_circle(size * 0.5, 4.0, Color(1, 1, 1, 0.9))
		# o que está sob o cursor
		var p := vista.em_cima
		if p and is_instance_valid(p):
			var info := "%s · vida %d/%d" % [p.nome(), roundi(p.vida), roundi(p.vida_max)]
			if p.tipo == "extrator":
				info += " · depósito %d/%d · jazida %d" % [floori(p.deposito), Num.EXTRATOR_DEPOSITO, int(p.jazida.get("estoque", 0))]
			var e := int(Num.PREDIOS[p.tipo].get("energia", 0))
			if e > 0:
				info += " · rende %d de energia" % e
			elif e < 0:
				info += " · gasta %d de energia" % -e + ("" if p.na_rede else " · FORA DA REDE")
			if not p.pronto:
				info = "%s em obra (%d%%)" % [p.nome(), roundi(p.obra * 100.0)]
			_texto(sc + Vector2(18, 30), info, 13, Color(0.8, 0.95, 1.0, 0.9))
		# a barra de baixo: os prédios
		var n := VistaDrone.OPCOES.size()
		var larg := minf(170.0, (size.x - 40.0) / n)
		var x0 := size.x * 0.5 - n * larg * 0.5
		var y0 := size.y - 96.0
		for k in n:
			var tk: String = VistaDrone.OPCOES[k]
			var r := Rect2(Vector2(x0 + k * larg + 3, y0), Vector2(larg - 6, 52))
			var sel := k == vista.escolha
			var fechado: bool = tk != "coletor" and Num.PREDIOS[tk].has("projeto") and not vista.partida.pesquisa.aberto(String(Num.PREDIOS[tk]["projeto"]))
			draw_rect(r, Color(0.08, 0.1, 0.12, 0.85) if not sel else Color(0.15, 0.35, 0.45, 0.92))
			if sel:
				draw_rect(r, Color(0.4, 0.85, 1.0), false, 2.0)
			var nome := "Coletor" if tk == "coletor" else String(Num.PREDIOS[tk]["nome"])
			nome = nome.replace("Gerador geotérmico", "Geotérmico").replace("Cilindro de montagem", "Cilindro")
			var c := Num.COLETOR_CUSTO if tk == "coletor" else int(Num.PREDIOS[tk]["custo"])
			var tecla := str((k + 1) % 10) + "  " if k < 10 else ""
			_texto(r.position + Vector2(8, 22), tecla + nome, 15, Color(1, 1, 1, 0.45 if fechado else 0.95))
			var baixo := "pede pesquisa" if fechado else "%d de metal" % c + (" (célula)" if tk == "muro" else "")
			var e := 0 if tk == "coletor" else int(Num.PREDIOS[tk].get("energia", 0))
			if not fechado and e != 0:
				baixo += " · %s%d" % ["+" if e > 0 else "", e]
			_texto(r.position + Vector2(8, 42), baixo, 12, Color(1.0, 0.55, 0.4, 0.7) if fechado else Color(0.75, 0.9, 1.0, 0.8))
		var partida := vista.partida
		_texto(Vector2(24, y0 - 60), "energia %d/%d" % [b.energia_prod, b.energia_cons] + ("" if b.fator_rede >= 1.0 else " · tudo a %d%%" % roundi(b.fator_rede * 100.0)), 15,
			Color(0.55, 1.0, 0.6) if b.fator_rede >= 1.0 else Color(1.0, 0.5, 0.3))
		var cole := "voltam na sirene" if b.recolher_na_sirene else "trabalham até a horda sair"
		var dicas := ""
		if Botoes.controle:
			dicas = "✕ põe · ○ cancela · △ gira · □ desmonta · L1/R1 escolhe · ↑ conserta tudo (%d) · ← coletores: %s" % [b.custo_conserto(), cole]
			if partida.fase == Partida.Fase.CALMA:
				dicas += " · → chama a horda agora"
		else:
			dicas = "clique põe · botão direito cancela · 1-0 / Tab escolhem · R gira · X desmonta · F conserta tudo (%d) · C coletores: %s" % [b.custo_conserto(), cole]
			if partida.fase == Partida.Fase.CALMA:
				dicas += " · H chama a horda agora"
		_texto(Vector2(size.x * 0.5, y0 - 14), dicas, 14, Color(1, 1, 1, 0.75), true)
		var volta := "Create" if Botoes.controle else "M"
		_texto(Vector2(size.x * 0.5, y0 - 36), "VISÃO DO DRONE · o tempo corre a 25%% · %s volta para o robô" % volta, 15, Color(0.5, 0.9, 1.0, 0.9), true)
		if vista.mensagem_t > 0.0:
			_texto(Vector2(size.x * 0.5, size.y * 0.3), vista.mensagem, 20, Color(1.0, 0.8, 0.5, minf(1.0, vista.mensagem_t)), true)
