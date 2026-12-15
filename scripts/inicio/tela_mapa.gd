class_name TelaMapa
extends CanvasLayer
## O mapa do planeta (relatório §326), pelo caminho A da folha 2D (tools/rascunhos_mapa.py): a carta. Desde a §330
## (o caminho B de tools/rascunhos_mapa_atalho.py) ela é a primeira parte da oficina do drone (`MenuOficina`): a
## oficina abre nela, já cheia, com a coluna das partes por cima à esquerda (`na_oficina`). O chão com as cores do
## planeta e a sombra do relevo; o que a sonda ainda não viu fica escuro (`Exploracao`). Os lugares conhecidos com o
## nome e o nível embaixo; o estudado apagado com o ✓, o fechado agora com o sol ou a lua, o último estudo em ouro, o
## visto de longe com o olho (o zoom) ou a caixa (a caixa-preta), o marcado com a bandeira. A base, os ninhos vistos,
## os destroços com a caixa por ler e a sonda com o rumo dela. À direita, o cartão do ponto escolhido.
##
## O analógico (ou W A S D) anda com a mira pelo mapa e o ponto mais perto dela fica escolhido; esquerda e direita das
## setas pulam para o ponto vizinho (`pular`); o mouse solto escolhe passando por cima. ✕ (Enter, o clique no escolhido
## ou na linha da bússola do cartão) marca o ponto na bússola, ou tira a marca (`marcar`). Na oficina, cima e baixo das
## setas trocam a parte e o ○ fecha a oficina (a `ModoSonda` lê as teclas); aberta sozinha (`abrir`, o bot), as setas
## também andam com a mira e o ○ (Esc) ou Voltar fecha.

signal fechou

const MAPA := Rect2(70.0, 30.0, 840.0, 840.0)  # na tela de 1600 × 900
const CARD_X := 980.0
const MAPA_OFICINA := Rect2(150.0, 30.0, 840.0, 840.0)  # na oficina, à direita da coluna das partes
const CARD_X_OFICINA := 1050.0
const CARD_W := 520.0
const PEGA := 34.0  # px: o ponto mais perto da mira, até isto, fica escolhido
const MIRA_VEL := 460.0  # px/s da mira no analógico e nas setas
const CHAO_N := 384  # px do chão de cima (3,75 m cada)
const NEVOA := Color(0.047, 0.059, 0.078)
const NEVOA_ALFA := 0.92
const FECHADO_DIA := Color(1.0, 0.85, 0.55)
const FECHADO_NOITE := Color(0.6, 0.72, 1.0)
const ESTUDADO := Color(0.6, 0.64, 0.68)
const NINHO := Color(1.0, 0.35, 0.28)
const BASE := Color(0.62, 0.88, 0.63)

static var _chao: ImageTexture
static var _chao_mundo: Mundo
static var _nevoa: ImageTexture  # (guardada entre as aberturas: a oficina abre e fecha a carta, §330)
static var _nevoa_de := 0  # (o id da `Exploracao`)
static var _nevoa_versao := -1

var modo: ModoSonda
var embutida := false  # dentro da oficina (`na_oficina`)
var area := MAPA  # onde a carta fica na tela
var card_x := CARD_X
var sel := -1  # o id do lugar escolhido
var mira := Vector2.ZERO  # na tela
var _mira_viva := false  # a mira se mexeu pelo analógico ou pelas setas (aparece a cruz)
var _tela: Desenho
var _linha_marca := Rect2()  # a linha da bússola no cartão (o clique marca)


## Abre sozinha por cima de tudo (o bot), com o Voltar; fecha no ○ e avisa no `fechou`.
static func abrir(pai: Node, m: ModoSonda) -> TelaMapa:
	var t := TelaMapa.new()
	t.name = "TelaMapa"
	t.modo = m
	pai.add_child(t)
	return t


## A carta da oficina (relatório §330): na camada logo abaixo da tela do jogo (`Jogo.tela`, onde a oficina desenha a
## coluna das partes), pausando com o jogo, sem o Voltar; quem a fecha é a oficina.
static func na_oficina(pai: Node, m: ModoSonda) -> TelaMapa:
	var t := TelaMapa.new()
	t.name = "TelaMapa"
	t.modo = m
	t.embutida = true
	t.area = MAPA_OFICINA
	t.card_x = CARD_X_OFICINA
	pai.add_child(t)
	return t


## O chão de cima do planeta (a cor do relevo com a sombra de um sol de noroeste e a água por cima), feito uma vez
## por planeta, como o do bot `--mapa-dados`.
static func textura_chao() -> ImageTexture:
	var m := TerrenoTeste.mundo()
	if _chao != null and _chao_mundo == m:
		return _chao
	var t0 := Time.get_ticks_msec()
	var lado := Exploracao.LADO
	var n := CHAO_N
	var passo := 2.0 * lado / n
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	for iz in n + 1:
		for ix in n + 1:
			hs[iz * (n + 1) + ix] = TerrenoTeste.altura_rapida(-lado + ix * passo, -lado + iz * passo)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var sol := Vector3(-0.55, 0.75, -0.45).normalized()
	var agua := Color(0.1, 0.27, 0.34)
	for iz in n:
		for ix in n:
			var h := hs[iz * (n + 1) + ix]
			var nrm := Vector3(h - hs[iz * (n + 1) + ix + 1], passo, h - hs[(iz + 1) * (n + 1) + ix]).normalized()
			var x := -lado + (ix + 0.5) * passo
			var z := -lado + (iz + 0.5) * passo
			var c := m.cor(x, z, h, nrm.y) * (0.5 + 0.7 * clampf(nrm.dot(sol), 0.0, 1.0))
			if m.agua(x, z) > -INF:
				c = c.lerp(agua, 0.72)
			c.a = 1.0
			img.set_pixel(ix, iz, c)
	_chao = ImageTexture.create_from_image(img)
	_chao_mundo = m
	print("MAPA: o chão de cima em %d ms" % (Time.get_ticks_msec() - t0))
	return _chao


func _ready() -> void:
	layer = Jogo.TELA_CAMADA - 1 if embutida else 70
	process_mode = Node.PROCESS_MODE_INHERIT if embutida else Node.PROCESS_MODE_ALWAYS
	var painel := Control.new()
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.theme = Estilo.tema()
	add_child(painel)
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.015, 0.03, 0.92)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.add_child(fundo)
	_tela = Desenho.new()
	_tela.dono = self
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	painel.add_child(_tela)
	textura_chao()
	# a mira começa no marcado ou na sonda
	var ex := modo.exploracao
	var l := _lugar(ex.marcado) if ex else {}
	mira = na_tela(Vector3(l["pos"])) if not l.is_empty() else na_tela(modo.onde())
	_escolher(false)
	if embutida:
		return
	var voltar := Estilo.botao("Voltar")
	voltar.anchor_left = 1.0
	voltar.anchor_right = 1.0
	voltar.anchor_top = 1.0
	voltar.anchor_bottom = 1.0
	voltar.offset_left = -260.0
	voltar.offset_right = -110.0
	voltar.offset_top = -100.0
	voltar.offset_bottom = -50.0
	voltar.focus_mode = Control.FOCUS_NONE  # (as setas andam com a mira; o ○ e o Esc fecham)
	voltar.pressed.connect(fechar)
	painel.add_child(voltar)


func fechar() -> void:
	Som.ui("ui_clique", -8.0)
	fechou.emit()
	queue_free()


# ---------------------------------------------------------------- as contas

## Do mundo (x, z) para a tela.
func na_tela(p: Vector3) -> Vector2:
	var s := area.size.x / (2.0 * Exploracao.LADO)
	return area.position + Vector2(p.x + Exploracao.LADO, p.z + Exploracao.LADO) * s


func _lugar(id: int) -> Dictionary:
	if id < 0:
		return {}
	for l in modo.jogo.planeta.lugares:
		if int(l["id"]) == id:
			return l
	return {}


## Os lugares que o mapa mostra.
func conhecidos() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for l in modo.jogo.planeta.lugares:
		if String(l.get("familia", "")) == "sonda":
			continue  # (o resgate de uma sonda ligada tem a marca dele)
		if modo.exploracao.conhece(l) or int(l["id"]) == modo.final_id:
			r.append(l)
	return r


func estudado(l: Dictionary) -> bool:
	return modo.jogo.partida.pesquisa.lugares.has(int(l["id"]))


## O ponto conhecido mais perto da mira, a até `PEGA` px.
func _escolher(som := true) -> void:
	var antes := sel
	sel = -1
	var dm := PEGA
	for l in conhecidos():
		var d := na_tela(Vector3(l["pos"])).distance_to(mira)
		if d < dm:
			dm = d
			sel = int(l["id"])
	if sel != antes and sel >= 0 and som:
		Som.ui("ui_clique", -18.0)
	_tela.queue_redraw()


## Marca o escolhido na bússola, ou tira a marca. Devolve se havia o que marcar.
func marcar() -> bool:
	var l := _lugar(sel)
	if l.is_empty() or estudado(l):
		return false
	modo.exploracao.marcar(sel)
	Som.ui("ui_clique", -8.0)
	_tela.queue_redraw()
	return true


## Esquerda e direita das setas: a mira pula para o ponto conhecido mais perto naquele lado (o de frente pesa menos
## que o desvio). Devolve se achou.
func pular(dir: Vector2) -> bool:
	var achou := Vector2.INF
	var custo := INF
	for l in conhecidos():
		var p := na_tela(Vector3(l["pos"]))
		var d := p - mira
		var frente := d.dot(dir)
		if frente < 6.0:
			continue
		var c := frente + 2.0 * absf(d.dot(dir.orthogonal()))
		if c < custo:
			custo = c
			achou = p
	if achou == Vector2.INF:
		return false
	mira = achou
	_mira_viva = true
	_escolher()
	return true


## A névoa do que não foi visto: a grade da `Exploracao`, com a beira borrada, refeita quando ela muda.
func nevoa() -> ImageTexture:
	var ex := modo.exploracao
	if _nevoa != null and _nevoa_de == ex.get_instance_id() and _nevoa_versao == ex.versao:
		return _nevoa
	var t0 := Time.get_ticks_msec()
	var n := Exploracao.N
	var a := PackedFloat32Array()
	a.resize(n * n)
	for j in n:
		for i in n:
			var s := 0.0
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var ii := clampi(i + di, 0, n - 1)
					var jj := clampi(j + dj, 0, n - 1)
					s += 1.0 - ex.grade[jj * n + ii]
			a[j * n + i] = s / 9.0
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for j in n:
		for i in n:
			img.set_pixel(i, j, Color(NEVOA, a[j * n + i] * NEVOA_ALFA))
	_nevoa = ImageTexture.create_from_image(img)
	_nevoa_de = ex.get_instance_id()
	_nevoa_versao = ex.versao
	print("MAPA: a névoa em %d ms" % (Time.get_ticks_msec() - t0))
	return _nevoa


# ---------------------------------------------------------------- a entrada

func _process(delta: float) -> void:
	var v := _anda() if embutida else Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if v.length() < 0.2 and not embutida:
		v = Input.get_vector("esquerda", "direita", "frente", "tras")
	if v.length() >= 0.2:
		mira = (mira + v * MIRA_VEL * delta / maxf(Engine.time_scale, 0.01)).clamp(area.position, area.end)
		_mira_viva = true
		_escolher()


## Na oficina, só o analógico esquerdo e W A S D andam com a mira: as setas (e o direcional) trocam a parte.
static func _anda() -> Vector2:
	var v := Vector2.ZERO
	for d in Input.get_connected_joypads():
		var j := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if j.length() > v.length():
			v = j
	var k := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	return k.normalized() if k != Vector2.ZERO else v.limit_length(1.0)


func _input(ev: InputEvent) -> void:
	if embutida:
		# na oficina, o resto é da `ModoSonda`; o mouse só vale solto (preso, ele gira a câmera)
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and (ev is InputEventMouseMotion or ev is InputEventMouseButton):
			_mouse(ev)
		return
	Botoes.observar(ev)
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("menu"):
		fechar()
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_accept") or ev.is_action_pressed("pular"):
		marcar()
		get_viewport().set_input_as_handled()
	else:
		_mouse(ev)


func _mouse(ev: InputEvent) -> void:
	var usou := true
	if ev is InputEventMouseMotion:
		usou = false
		var p := _tela.get_local_mouse_position()
		if area.has_point(p):
			mira = p
			_mira_viva = false
			_escolher()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p := _tela.get_local_mouse_position()
		if _linha_marca.has_point(p):
			marcar()
		elif area.has_point(p):
			var antes := sel
			mira = p
			_escolher()
			if sel >= 0 and sel == antes:
				marcar()
		else:
			usou = false
	else:
		usou = false
	if usou:
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- o desenho

class Desenho extends Control:
	var dono: TelaMapa
	var _f: Font
	var _ocupado: Array[Rect2] = []  # os nomes e os pontos já postos (o nome seguinte desvia deles)

	func _ready() -> void:
		_f = ThemeDB.fallback_font
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _texto(p: Vector2, t: String, tam: int, cor: Color, sombra := false) -> void:
		if sombra:
			draw_string(_f, p + Vector2(1.2, 1.4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.75 * cor.a))
		draw_string(_f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

	func _largura(t: String, tam: int) -> float:
		return _f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x

	func _losango(c: Vector2, r: float, cor: Color, vazio := false) -> void:
		var pts := PackedVector2Array([c + Vector2(0, -r * 1.35), c + Vector2(r, 0), c + Vector2(0, r * 1.35), c + Vector2(-r, 0)])
		if vazio:
			pts.append(pts[0])
			draw_polyline(pts, cor, 2.0, true)
		else:
			Desenho2D.poligono(self, PackedVector2Array([pts[0] + Vector2(1, 1.5), pts[1] + Vector2(1, 1.5), pts[2] + Vector2(1, 1.5),
				pts[3] + Vector2(1, 1.5)]), Color(0, 0, 0, 0.45 * cor.a))
			Desenho2D.poligono(self, pts, cor)

	func _pips(c: Vector2, nv: int, r := 2.6, passo := 7.5) -> void:
		for i in nv:
			var p := c + Vector2((i - (nv - 1) * 0.5) * passo, 0.0)
			draw_circle(p + Vector2(0.6, 0.8), r, Color(0, 0, 0, 0.45))
			draw_circle(p, r, TelaSonda.NIVEIS[mini(nv, 5) - 1])

	func _draw() -> void:
		var d := dono
		var m := d.modo
		var ex := m.exploracao
		var r := d.area
		draw_rect(r.grow(1.0), Color(0.16, 0.18, 0.22))
		draw_texture_rect(TelaMapa.textura_chao(), r, false)
		draw_texture_rect(d.nevoa(), r, false)
		# o território (os lugares só vão até ali) e o norte
		var c0 := d.na_tela(Vector3.ZERO)
		var raio := ModoSonda.LONGE_MAX * r.size.x / (2.0 * Exploracao.LADO)
		for k in 72:
			if k % 2 == 0:
				draw_arc(c0, raio, k * TAU / 72.0, (k + 1) * TAU / 72.0, 4, Color(1, 1, 1, 0.2), 1.2, true)
		_texto(Vector2(r.end.x - 26.0, r.position.y + 30.0), "N", 18, Estilo.LARANJA)
		# a base, os ninhos e os destroços vistos
		Icones.desenhar(self, "base", c0, 20.0, TelaMapa.BASE, 2.0)
		if m.jogo.ninhos:
			for k in m.jogo.ninhos.vivos():
				var pn := m.jogo.ninhos.pos(k)
				if ex.visto_em(pn.x, pn.z):
					Icones.desenhar(self, "ninho", d.na_tela(pn), 18.0, TelaMapa.NINHO, 1.8)
		if m.destrocos:
			for dc: Dictionary in m.destrocos.lista:
				if bool(dc["visto"]) and not bool(dc["lido"]):
					Icones.desenhar(self, "sonda", d.na_tela(Vector3(dc["pos"])), 16.0, HudJogo.FERRUGEM, 1.7)
		# os lugares, os estudados por baixo; os nomes depois, o escolhido e os não estudados primeiro
		var lista := d.conhecidos()
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return d.estudado(a) and not d.estudado(b))
		_ocupado.clear()
		_ocupado.append(Rect2(c0 - Vector2(12, 12), Vector2(24, 24)))  # (a base e a sonda também)
		_ocupado.append(Rect2(d.na_tela(m.onde()) - Vector2(14, 14), Vector2(28, 28)))
		for l in lista:
			_ocupado.append(Rect2(d.na_tela(Vector3(l["pos"])) - Vector2(9, 11), Vector2(18, 30)))
		for l in lista:
			_ponto(l)
		lista.reverse()
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) == d.sel and int(b["id"]) != d.sel)
		for l in lista:
			_nome(l)
		# a sonda (ou o drone, sem corpo) com o rumo
		var ps := d.na_tela(m.onde())
		var pil := m.jogo.pilotada()
		if pil:
			var f := -pil.andador.global_basis.z
			var fr := Vector2(f.x, f.z).normalized() if Vector2(f.x, f.z).length() > 0.01 else Vector2.UP
			var lado := Vector2(-fr.y, fr.x)
			draw_circle(ps, 20.0, Color(1, 1, 1, 0.12))
			var seta := PackedVector2Array([ps + fr * 13.0, ps - fr * 9.0 + lado * 9.5, ps - fr * 4.5, ps - fr * 9.0 - lado * 9.5])
			Desenho2D.poligono(self, seta, HudJogo.BRANCO)
		else:
			Icones.desenhar(self, "drone", ps, 20.0, HudJogo.CIANO, 1.8)
		if d._mira_viva:
			var q := d.mira
			for v: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				draw_line(q + v * 6.0, q + v * 14.0, Color(1, 1, 1, 0.7), 1.6, true)
		_lado_direito()

	## Um lugar no mapa.
	func _ponto(l: Dictionary) -> void:
		var d := dono
		var m := d.modo
		var c := d.na_tela(Vector3(l["pos"]))
		var id := int(l["id"])
		var est := d.estudado(l)
		var cofre := String(l.get("familia", "")) == "cofre"
		var fechado := not est and not m.aberto(l)
		var noite := String(l.get("quando", "")) == "noite"
		if id == d.sel:
			draw_arc(c, 18.0 if cofre else 15.0, 0.0, TAU, 40, HudJogo.BRANCO, 2.0, true)
		if cofre and not est:
			draw_circle(c, 12.0, Color(0.04, 0.05, 0.06, 0.75))
			Icones.desenhar(self, "cofre", c, 22.0, HudJogo.CIANO, 1.8)
		elif est:
			_losango(c, 7.0, Color(TelaMapa.ESTUDADO, 0.6))
			Icones.desenhar(self, "check", c, 13.0, Color(0.04, 0.05, 0.06), 3.0, false)
		elif fechado:
			_losango(c, 7.0, TelaMapa.FECHADO_NOITE if noite else TelaMapa.FECHADO_DIA, true)
			Icones.desenhar(self, "lua" if noite else "sol", c + Vector2(15.0, -13.0), 14.0,
				TelaMapa.FECHADO_NOITE if noite else TelaMapa.FECHADO_DIA, 1.8)
		else:
			_losango(c, 7.0, HudJogo.OURO if id == m.final_id else HudJogo.CIANO)
		if not est:
			_pips(c + Vector2(0.0, 17.0), m.nivel_de(l))
			if m.exploracao.vistos.has(id):
				Icones.desenhar(self, String(m.exploracao.vistos[id]), c + Vector2(-16.0, -13.0), 14.0, Estilo.APAGADO, 1.8)
			if id == m.exploracao.marcado:
				Icones.desenhar(self, "marca", c + Vector2(15.0, -15.0), 15.0, HudJogo.LAR, 2.0)

	## O nome do lugar: à direita do ponto, ou à esquerda, em cima ou embaixo, onde não cobre outro nome nem ponto.
	func _nome(l: Dictionary) -> void:
		var d := dono
		var c := d.na_tela(Vector3(l["pos"]))
		var t := String(l["nome"])
		var w := _largura(t, 13)
		var folga := 23.0 if String(l.get("familia", "")) == "cofre" else 19.0
		var r := d.area
		var achou := Vector2.INF
		for p: Vector2 in [c + Vector2(folga, 5.0), c + Vector2(-folga - w, 5.0), c + Vector2(-w * 0.5, -folga - 2.0),
				c + Vector2(-w * 0.5, folga + 18.0), c + Vector2(folga, -12.0), c + Vector2(folga, 22.0)]:
			var caixa := Rect2(p + Vector2(-2.0, -12.0), Vector2(w + 4.0, 16.0))
			if not r.encloses(caixa):
				continue
			var livre := true
			for o in _ocupado:
				if o.intersects(caixa) and not o.has_point(c):
					livre = false
					break
			if livre:
				achou = p
				_ocupado.append(caixa)
				break
		if achou == Vector2.INF:
			achou = c + Vector2(folga, 5.0)  # (sem lugar livre: à direita, por cima)
		_texto(achou, t, 13, Color(HudJogo.BRANCO, 0.55 if d.estudado(l) else 0.95), true)

	## À direita: o título, o planeta, o cartão do escolhido e as contas.
	func _lado_direito() -> void:
		var d := dono
		var m := d.modo
		var x := d.card_x
		var mu := TerrenoTeste.mundo()
		_texto(Vector2(x, 92.0), "MAPA", 44, Estilo.LARANJA)
		_texto(Vector2(x + 2.0, 128.0), "%s · %s" % [mu.nome, mu.nome_bioma()], 18, Estilo.APAGADO)
		var y := 170.0
		d._linha_marca = Rect2()
		var l := d._lugar(d.sel)
		if not l.is_empty():
			y = _cartao(l, x, y) + 40.0
		# as contas: os estudados e os que faltam, dos conhecidos
		var conh := d.conhecidos()
		var est := 0
		for c in conh:
			if d.estudado(c):
				est += 1
		Icones.desenhar(self, "check", Vector2(x + 20.0, y - 6.0), 20.0, TelaMapa.ESTUDADO, 2.4)
		_texto(Vector2(x + 40.0, y), str(est), 18, Estilo.TEXTO)
		var x2 := x + 40.0 + _largura(str(est), 18) + 30.0
		_losango(Vector2(x2, y - 6.0), 6.0, HudJogo.CIANO)
		_texto(Vector2(x2 + 14.0, y), str(conh.size() - est), 18, Estilo.TEXTO)
		var x3 := x2 + 14.0 + _largura(str(conh.size() - est), 18) + 22.0
		_texto(Vector2(x3, y), "de %d no planeta" % m.jogo.planeta.lugares.size(), 16, Estilo.APAGADO)

	## O cartão do ponto escolhido, como o da pausa (a borda laranja à esquerda). Devolve onde ele acaba.
	func _cartao(l: Dictionary, x: float, y: float) -> float:
		var d := dono
		var m := d.modo
		var id := int(l["id"])
		var est := d.estudado(l)
		var linhas: Array = []  # [ícone, cor, texto, níveis (os pontos depois do texto)]
		var nv := m.nivel_de(l)
		linhas.append(["lugar", TelaSonda.NIVEIS[mini(nv, 5) - 1], "nível %d" % nv, nv])
		if not est:
			linhas.append(["inseto", TelaMapa.NINHO, "horda do nível %d" % m.nivel_horda(l), 0])
		if est:
			linhas.append(["check", TelaMapa.ESTUDADO, "estudado", 0])
		elif id == m.final_id:
			linhas.append(["terra", HudJogo.OURO, "o último estudo", 0])
		elif String(l.get("quando", "sempre")) != "sempre":
			var noite := String(l["quando"]) == "noite"
			linhas.append(["lua" if noite else "sol", TelaMapa.FECHADO_NOITE if noite else TelaMapa.FECHADO_DIA,
				"só de noite" if noite else "só de dia", 0])
		if m.exploracao.vistos.has(id) and not est:
			var olho := String(m.exploracao.vistos[id]) == "olho"
			linhas.append(["olho" if olho else "caixa", Estilo.APAGADO, "visto de longe" if olho else "a caixa-preta apontou", 0])
		var p: Vector3 = l["pos"]
		var s := m.onde()
		linhas.append(["caminho", Estilo.TEXTO, "%d m · %s" % [roundi(Vector2(p.x - s.x, p.z - s.z).length() / 10.0) * 10,
			m.jogo.partida.nome_lado(atan2(p.z - s.z, p.x - s.x))], 0])
		var marca := -1
		if not est:
			marca = linhas.size()
			var tem := id == m.exploracao.marcado
			linhas.append(["marca", HudJogo.LAR if tem else Estilo.APAGADO, "na bússola" if tem else "marcar na bússola", 0])
		var alto := 58.0 + 34.0 * linhas.size()
		draw_rect(Rect2(x, y, TelaMapa.CARD_W, alto), Color(0.055, 0.063, 0.07, 0.88))
		draw_rect(Rect2(x, y, 3.0, alto), Estilo.LARANJA)
		var nome := String(l["nome"])
		_texto(Vector2(x + 26.0, y + 38.0), nome.substr(0, 1).to_upper() + nome.substr(1), 21, Estilo.TEXTO)
		var yy := y + 76.0
		for k in linhas.size():
			var li: Array = linhas[k]
			Icones.desenhar(self, String(li[0]), Vector2(x + 38.0, yy - 6.0), 20.0, li[1], 1.7, false)
			var cor := HudJogo.LAR if k == marca and String(li[2]) == "na bússola" else Estilo.TEXTO
			_texto(Vector2(x + 60.0, yy), String(li[2]), 16, cor)
			if int(li[3]) > 0:
				_pips(Vector2(x + 60.0 + _largura(String(li[2]), 16) + 14.0 + (int(li[3]) - 1) * 5.0, yy - 6.0), int(li[3]), 3.4, 10.0)
			if k == marca:
				d._linha_marca = Rect2(x, yy - 24.0, TelaMapa.CARD_W, 34.0)
			yy += 34.0
		return y + alto
