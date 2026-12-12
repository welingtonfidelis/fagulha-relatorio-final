class_name Prologo
extends Node
## O prólogo (docs/HISTORIA.md §10, folha tools/rascunhos_arca.py, caminho 1; relatório §280): uns 30 s, em todo
## Novo jogo (desde a §288; antes, só no primeiro). São cinco planos, com a fala da Arca em legenda, uma linha por plano:
## 1. a Arca, um ponto longe;
## 2. o casco passando;
## 3. o módulo se soltando da doca;
## 4. o módulo sozinho rumo ao planeta;
## 5. a órbita de hoje, e a página do relatório cobre.
## Segurar ✕ (ou ○, ou Esc) por `SEGURA` pula, com a dica no canto (`Dica`: o botão num anel que enche). Monta na cena
## da órbita (`Inicio`): o céu, o sol, o planeta e o módulo (`Nave`) são os dela; a
## Arca é a única peça nova (`Arca`).

signal acabou

const PLANOS := [6.0, 6.5, 7.0, 7.0, 3.5]  # s de cada plano
const CORTE := 0.45  # s do escuro entre dois planos
const SOLTA := 1.8  # s do plano 3 até os grampos soltarem
const LONGE := Vector3(-3000.0, 900.0, 2600.0)  # onde a Arca passa (longe do planeta: ele fica fora dos três primeiros)
const SEGURA := 1.0  # s segurando ✕ para pular
const DICA_COMECO := 5.0  # s em que a dica fica à mostra no começo (depois, só quando aperta um botão)
const DICA_FICA := 3.0  # s que ela fica depois de soltar

var inicio: Inicio
var mundo: Mundo  # o planeta de destino
var _arca: Arca
var _legenda: Label
var _escuro: ColorRect
var _tela: CanvasLayer
var _t := 0.0
var _plano := -1
var _fim := false
var _nave_pai: Node
var _total := 0.0
var _legendas: Array[String] = []
var fotografar := false  # (bot) uma foto no meio de cada plano
var rever := false  # do arquivo: não marca nada, e a sonda da legenda é a primeira
var _doca_solta := Vector3.ZERO  # onde a doca estava quando o módulo se soltou
var _fill: DirectionalLight3D  # a luz de enchimento da Arca (no espaço, o lado da sombra ficava preto)
var _medidas: Array = []  # (bot) por plano: [quadros, soma da GPU, pior GPU, soma do quadro, pior quadro] em ms
var _pula := 0  # (bot) quadros fora da medida: o da foto trava uns 140 ms gravando o PNG
var _segura := 0.0  # s segurando o botão de pular
var _mexeu := -100.0  # quando apertou um botão pela última vez (a dica volta)
var _dica: Dica


func _ready() -> void:
	for p: float in PLANOS:
		_total += p
	var n := Historia.ANTES + (1 if rever else int(ArquivoTerra.dados.get("sondas", 0)) + 1)
	_legendas.assign(["Arca.", "3.400 dormindo.", "Arca para a sonda %d." % n, "Aguardamos o seu relatório.", ""])
	_arca = Arca.new()
	_arca.name = "Arca"
	inicio.add_child(_arca)
	_arca.capitulo(Historia.capitulo_agora())
	_arca.position = LONGE
	_fill = DirectionalLight3D.new()
	_fill.light_color = Color(0.55, 0.65, 0.85)
	_fill.light_energy = 0.6
	_fill.shadow_enabled = false
	inicio.add_child(_fill)
	_fill.look_at_from_position(Vector3.ZERO, Vector3(-0.85, 0.2, -0.35), Vector3.UP)  # (acende o lado que o sol não pega)
	_tela = CanvasLayer.new()
	_tela.layer = 110
	add_child(_tela)
	_escuro = ColorRect.new()
	_escuro.color = Color(0.0, 0.0, 0.0)
	_escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_escuro)
	_legenda = Label.new()
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legenda.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_legenda.offset_top = -120.0
	_legenda.offset_bottom = -80.0
	_legenda.add_theme_font_size_override("font_size", 24)
	_legenda.add_theme_color_override("font_color", Historia.ARCA_COR)
	_legenda.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_legenda.add_theme_constant_override("shadow_offset_x", 0)
	_legenda.add_theme_constant_override("shadow_offset_y", 2)
	_legenda.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_legenda.add_theme_constant_override("outline_size", 7)
	_legenda.modulate.a = 0.0
	_tela.add_child(_legenda)
	_dica = Dica.new()
	_dica.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_dica.offset_left = -330.0
	_dica.offset_top = -112.0
	_dica.offset_right = -56.0
	_dica.offset_bottom = -56.0
	_dica.modulate.a = 0.0
	_tela.add_child(_dica)
	if mundo:
		inicio.aplicar_planeta(mundo)
	inicio._parada = false
	_nave_pai = inicio.nave.get_parent()
	print("PROLOGO: começou (%.0f s, a Arca no capítulo %d)" % [_total, Historia.capitulo_agora()])
	if fotografar:
		# (bot) o custo de cada plano (relatório §287): o tempo da GPU (o Vulkan mede; o Metal do Mac dá 0) e o quadro
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		for i in PLANOS.size():
			_medidas.append([0, 0.0, 0.0, 0.0, 0.0])


func _process(delta: float) -> void:
	if _fim:
		return
	_t += delta
	_segurar(delta)
	if _fim:
		return
	var ini := 0.0
	var k := 0
	while k < PLANOS.size() and _t >= ini + float(PLANOS[k]):
		ini += float(PLANOS[k])
		k += 1
	if k >= PLANOS.size():
		_terminar()
		return
	if fotografar and k == _plano and _t - ini > CORTE + 0.5:
		_medir(k, delta)
	if k != _plano:
		_plano = k
		_legenda.text = _legendas[k]
		if fotografar:
			_foto_no_meio(k)
	var u := _t - ini
	var dur := float(PLANOS[k])
	var q := u / dur
	# o escuro abre no começo do plano e fecha no fim (no último, a página do relatório cobre)
	_escuro.modulate.a = 1.0 - clampf(u / CORTE, 0.0, 1.0)
	if k < PLANOS.size() - 1:
		_escuro.modulate.a = maxf(_escuro.modulate.a, clampf((u - dur + CORTE) / CORTE, 0.0, 1.0))
	_legenda.modulate.a = clampf((u - 0.6) / 0.6, 0.0, 1.0) * clampf((dur - 0.5 - u) / 0.5, 0.0, 1.0)
	match k:
		0: _plano_longe(q)
		1: _plano_casco(q)
		2: _plano_doca(q, u)
		3: _plano_rumo(q)
		4: _plano_orbita(u)


## 1. A Arca muito longe, atravessando devagar: um risco com o brilho do motor.
func _plano_longe(q: float) -> void:
	inicio.planeta.visible = false
	inicio.nave.visible = false
	_arca.visible = true
	var cam := inicio.cam
	cam.position = LONGE + Vector3(-640.0, 130.0, -660.0)
	_arca.rotation = Vector3(0.0, -0.75, 0.04)
	var frente := -_arca.basis.z
	_arca.position = LONGE + frente * lerpf(-150.0, 150.0, q)
	cam.look_at(LONGE + frente * 40.0, Vector3.UP)


## 2. O casco passando perto: os vagões de sono deslizam, com as janelas acesas.
func _plano_casco(q: float) -> void:
	inicio.planeta.visible = false
	inicio.nave.visible = false
	_arca.rotation = Vector3.ZERO
	_arca.position = LONGE + Vector3(0.0, 0.0, lerpf(30.0, -40.0, q))
	var cam := inicio.cam
	cam.position = LONGE + Vector3(17.0, 9.0, 10.0)
	cam.look_at(LONGE + Vector3(0.0, -1.0, -22.0), Vector3.UP)
	cam.rotate_object_local(Vector3.FORWARD, lerpf(-0.06, 0.03, q))


## 3. O módulo se solta da doca: os foguetinhos empurram, ele fica para trás, e a Arca segue em frente.
func _plano_doca(q: float, u: float) -> void:
	inicio.planeta.visible = false
	_arca.visible = true
	var nave := inicio.nave
	nave.visible = true
	nave.scale = Vector3.ONE
	_arca.rotation = Vector3.ZERO
	_arca.position = LONGE + Vector3(0.0, 0.0, -30.0 * q * q)
	if u < SOLTA:
		_doca_solta = _arca.doca()
	var s := clampf((u - SOLTA) / 4.5, 0.0, 1.0)
	var rcs := u >= SOLTA and u < SOLTA + 1.0
	for r: GPUParticles3D in nave._rcs:
		r.emitting = rcs
	# o módulo: o escudo para a frente da Arca (-Z), o motor para trás, as asas em pé, a porta para fora (+X)
	nave.basis = Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)).rotated(Vector3.UP, -0.3 * s * s)
	nave.position = _doca_solta + Vector3(4.0 * s, 0.5 * s, 0.0)
	var cam := inicio.cam
	cam.position = _doca_solta + Vector3(6.5, 2.2, 6.0)
	cam.look_at(_doca_solta + Vector3(-4.0, -0.6, -12.0), Vector3.UP)


## 4. O módulo sozinho rumo ao planeta, com o motor aceso; o planeta cresce.
func _plano_rumo(q: float) -> void:
	_arca.visible = false
	inicio.planeta.visible = true
	var nave := inicio.nave
	nave.visible = true
	for r: GPUParticles3D in nave._rcs:
		r.emitting = false
	nave.motor(true)
	var de := Vector3(0.25, 0.3, 1.0).normalized()
	var dist := lerpf(720.0, 430.0, q * (2.0 - q))
	var centro := Inicio.CENTRO
	var p := centro + de * dist
	var lado := de.cross(Vector3.UP).normalized()
	nave.position = p + lado * 2.0 - Vector3.UP * 0.4
	# o eixo do módulo (-Y) aponta para o planeta
	var y := -(centro - nave.position).normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	nave.basis = Basis(x, y, x.cross(y)).rotated(y, q * 0.8)
	var cam := inicio.cam
	cam.position = p + de * 7.5 + Vector3.UP * 1.6 + lado * 1.0
	cam.look_at(centro.lerp(nave.position, 0.25), Vector3.UP)


## 5. A órbita de hoje: o menu sem o menu. A página do relatório entra no fim.
func _plano_orbita(u: float) -> void:
	var nave := inicio.nave
	if u < 0.05:
		_fill.visible = false
		nave.motor(false)
		nave.scale = Vector3.ONE * 1.4
		_arca.visible = false
		inicio.planeta.visible = true
		nave.visible = true
		inicio._parada = true
	if u >= float(PLANOS[4]) - 1.2:
		_terminar()


func _terminar() -> void:
	if _fim:
		return
	_fim = true
	if not rever:
		Historia.marcar("prologo")
	inicio.planeta.visible = true
	inicio.nave.visible = true
	inicio.nave.motor(false)
	inicio.nave.scale = Vector3.ONE * 1.4
	inicio._parada = true
	_arca.queue_free()
	_fill.queue_free()
	var tw := create_tween()
	tw.tween_property(_legenda, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(_escuro, "modulate:a", 0.0, 0.25)
	print("PROLOGO: acabou aos %.1f s" % _t)
	for i in _medidas.size():
		var m: Array = _medidas[i]
		if int(m[0]) > 0:
			print("PROLOGO CUSTO plano %d: GPU média %.2f ms, pior %.2f; quadro médio %.2f ms, pior %.2f (%d quadros)" % [
				i + 1, float(m[1]) / int(m[0]), m[2], float(m[3]) / int(m[0]), m[4], m[0]])
	acabou.emit()
	tw.tween_callback(queue_free)


## (bot) soma o quadro de agora nas medidas do plano `k` (sem o escuro do corte, em que a cena troca).
func _medir(k: int, delta: float) -> void:
	if _pula > 0:
		_pula -= 1
		return
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	var q := delta * 1000.0
	var m: Array = _medidas[k]
	m[0] = int(m[0]) + 1
	m[1] = float(m[1]) + g
	m[2] = maxf(float(m[2]), g)
	m[3] = float(m[3]) + q
	m[4] = maxf(float(m[4]), q)


## Os botões de pular não vão para o menu de trás; qualquer botão traz a dica de volta.
func _input(ev: InputEvent) -> void:
	Botoes.observar(ev)
	if _fim:
		return
	if ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton:
		if ev.is_pressed():
			_mexeu = _t
	if _pulando(ev):
		get_viewport().set_input_as_handled()


static func _pulando(ev: InputEvent) -> bool:
	for a: String in ["ui_accept", "pular", "ui_cancel", "menu"]:
		if ev.is_action(a):
			return true
	return false


## Segurar ✕ (ou ○, ou Esc) enche o anel da dica; cheio, pula. Soltando antes, ele esvazia depressa.
func _segurar(delta: float) -> void:
	var aperta := false
	for a: String in ["ui_accept", "pular", "ui_cancel", "menu"]:
		aperta = aperta or Input.is_action_pressed(a)
	if aperta and _t > 0.6:
		_segura += delta
		_mexeu = _t
	else:
		_segura = maxf(_segura - delta * 3.0, 0.0)
	var q := clampf(_segura / SEGURA, 0.0, 1.0)
	var mostra := 0.0
	if _t < DICA_COMECO:
		mostra = clampf((_t - 0.8) / 0.6, 0.0, 1.0) * clampf((DICA_COMECO - _t) / 0.8, 0.0, 1.0)
	mostra = maxf(mostra, clampf((DICA_FICA - (_t - _mexeu)) / 0.8, 0.0, 1.0))
	var alvo := 1.0 if q > 0.0 else mostra * 0.75
	_dica.modulate.a = move_toward(_dica.modulate.a, alvo, delta * 4.0)
	if not is_equal_approx(_dica.cheio, q):
		_dica.cheio = q
		_dica.queue_redraw()
	if q >= 1.0:
		print("PROLOGO: pulado aos %.1f s (segurou %.1f s)" % [_t, _segura])
		_terminar()


## A dica de pular, no canto de baixo: "segure para pular" e o botão (✕ no controle, Espaço no teclado) num anel
## que enche enquanto segura.
class Dica extends Control:
	var cheio := 0.0
	var _trocas := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if _trocas != Botoes.trocas:
			_trocas = Botoes.trocas
			queue_redraw()

	func _draw() -> void:
		var f := ThemeDB.fallback_font
		var c := Vector2(size.x - 28.0, size.y * 0.5)
		draw_circle(c, 27.0, Color(0.0, 0.0, 0.0, 0.45))
		draw_arc(c, 25.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.22), 3.0, true)
		if cheio > 0.0:
			draw_arc(c, 25.0, -PI * 0.5, -PI * 0.5 + TAU * cheio, 48, Estilo.LARANJA, 4.0, true)
		var tex := Botoes.textura("x" if Botoes.controle else "k_espaco")
		if tex:
			var lado := 34.0
			draw_texture_rect(tex, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false)
		var t := "segure para pular"
		var tam := 19
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2(c.x - 42.0 - w, c.y + tam * 0.36)
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.0, 0.0, 0.0, 0.7))
		draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(Estilo.TEXTO, 0.92))


func _foto_no_meio(k: int) -> void:
	await get_tree().create_timer(float(PLANOS[k]) * (0.55 if k < 4 else 0.3)).timeout
	if not _fim:
		_pula = 1000
		await inicio.foto("prologo_%d" % (k + 1))
		_pula = 3
