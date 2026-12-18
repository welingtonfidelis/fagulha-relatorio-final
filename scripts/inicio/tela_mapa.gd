class_name TelaMapa
extends CanvasLayer
## O mapa do planeta (relatório §326), pelo caminho A da folha 2D (tools/rascunhos_mapa.py): a carta. Desde a §330
## (o caminho B de tools/rascunhos_mapa_atalho.py) ela é a primeira parte da oficina do drone (`MenuOficina`): a
## oficina abre nela, já cheia, com a coluna das partes por cima à esquerda (`na_oficina`). O chão com as cores do
## planeta e a sombra do relevo; o que a sonda ainda não viu fica escuro (`Exploracao`). Os lugares conhecidos com o
## nome e o nível embaixo; o estudado apagado com o ✓, o fechado agora com o sol ou a lua, o último estudo em ouro, o
## visto de longe com o olho (o zoom) ou a caixa (a caixa-preta), o marcado com a bandeira. A base, os ninhos vistos,
## os destroços com a caixa por ler e a sonda com o rumo dela. Desde a §332 (o jeito B de
## tools/rascunhos_mapa_card.py) a carta é cortada no território e ocupa a altura toda (`_medir`): o título, o norte e
## as contas ficam nas quinas, e o card do ponto escolhido, pequeno, abre ao lado dele, com uma linha até o ponto.
##
## O analógico (ou W A S D) anda com a mira pelo mapa e o ponto mais perto dela fica escolhido; esquerda e direita das
## setas pulam para o ponto vizinho (`pular`); o mouse solto escolhe passando por cima. ✕ (Enter, o clique no escolhido
## ou na linha da bússola do cartão) marca o ponto na bússola, ou tira a marca (`marcar`). Na oficina, cima e baixo das
## setas trocam a parte e o ○ fecha a oficina (a `ModoSonda` lê as teclas); aberta sozinha (`abrir`, o bot), as setas
## também andam com a mira e o ○ (Esc) ou Voltar fecha.

signal fechou

const FOLGA_M := 30.0  # m além do território, em cima e embaixo da tela (os nomes da beira)
const DESVIO_OFICINA := 30.0  # px: na oficina, a carta um pouco à direita do meio (a coluna das partes)
const CARD_LONGE := 44.0  # px do ponto escolhido até o card
const CARD_PASSO := 24.0  # px entre as linhas do card
const QUINA := 42.0  # px das quinas da tela até o título e as contas (na oficina, alinhados com a coluna)
const SONDA_R := 16.0  # px do selo da sonda (a seta dentro)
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
var area := Rect2()  # o quadrado do mundo na tela (passa da tela em cima e embaixo)
var vista := Rect2()  # a parte dele que aparece
var livre := Rect2()  # onde o card do escolhido e os nomes podem ir (a tela, menos a coluna da oficina)
var tela := Rect2()  # a tela toda
var sel := -1  # o id do lugar escolhido
## Ou o outro ponto escolhido (relatório §335): {tipo ("destroco", "ninho", "base" ou "marca"), pos, nome, icone}.
## Sem nenhum dos dois, o ✕ marca o chão embaixo da mira.
var ponto := {}
var _trocas := -1  # (`Botoes.trocas`: o aviso do ✕ segue o aparelho)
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
	_tela.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR  # (o chão espelhado nos lados da tela, §333)
	painel.add_child(_tela)
	textura_chao()
	_medir()
	# a mira começa no marcado ou na sonda
	var ex := modo.exploracao
	var pm := ex.pos_marca() if ex else Vector3.INF
	mira = na_tela(pm) if pm.is_finite() else na_tela(modo.onde())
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

## O território (os lugares até `ModoSonda.LONGE_MAX`, mais a folga) na altura da tela; o quadrado do mundo passa um
## pouco em cima e embaixo, onde não há lugar nenhum.
func _medir() -> void:
	var tam := get_viewport().get_visible_rect().size
	var lado := 2.0 * Exploracao.LADO * tam.y / (2.0 * (ModoSonda.LONGE_MAX + FOLGA_M))
	var meio := Vector2(tam.x * 0.5 + (DESVIO_OFICINA if embutida else 0.0), tam.y * 0.5)
	area = Rect2(meio - Vector2.ONE * lado * 0.5, Vector2.ONE * lado)
	tela = Rect2(Vector2.ZERO, tam)
	vista = area.intersection(tela)
	var esq := 130.0 if embutida else 0.0
	livre = Rect2(esq, 0.0, tam.x - esq, tam.y).grow(-8.0)


## Da tela para o mundo (com a altura do chão).
func no_mundo(q: Vector2) -> Vector3:
	var s := area.size.x / (2.0 * Exploracao.LADO)
	var w := (q - area.position) / s - Vector2.ONE * Exploracao.LADO
	return Vector3(w.x, TerrenoTeste.altura(w.x, w.y), w.y)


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


## Os outros pontos que o mapa mostra e que se marcam (relatório §335): a base, os ninhos e as sondas caídas vistos,
## e a marca livre. {tipo, pos, nome, icone}.
func pontos() -> Array[Dictionary]:
	var r: Array[Dictionary] = [{"tipo": "base", "pos": Vector3(0.0, TerrenoTeste.altura(0.0, 0.0), 0.0), "nome": "A base",
		"icone": "base"}]
	var ex := modo.exploracao
	if modo.jogo.ninhos:
		for k in modo.jogo.ninhos.vivos():
			var pn := modo.jogo.ninhos.pos(k)
			if ex.visto_em(pn.x, pn.z):
				r.append({"tipo": "ninho", "pos": pn, "nome": "Um ninho", "icone": "ninho"})
	if modo.destrocos:
		for dc: Dictionary in modo.destrocos.lista:
			if bool(dc["visto"]) and not bool(dc["lido"]):
				r.append({"tipo": "destroco", "pos": Vector3(dc["pos"]), "nome": "Uma sonda caída", "icone": "sonda"})
	if ex.marca_livre.is_finite():
		r.append({"tipo": "marca", "pos": ex.marca_livre, "icone": ex.marca_icone,
			"nome": "Um ponto no chão" if ex.marca_icone == "" else "Um ponto marcado"})
	return r


## O ponto mais perto da mira, a até `PEGA` px: um lugar (`sel`) ou um dos outros (`ponto`).
func _escolher(som := true) -> void:
	var antes := sel
	var antes_p: Vector3 = ponto.get("pos", Vector3.INF)
	sel = -1
	ponto = {}
	var dm := PEGA
	for l in conhecidos():
		var d := na_tela(Vector3(l["pos"])).distance_to(mira)
		if d < dm:
			dm = d
			sel = int(l["id"])
	for pt in pontos():
		var d := na_tela(Vector3(pt["pos"])).distance_to(mira)
		if d < dm - 0.5:  # (no empate, o lugar)
			dm = d
			sel = -1
			ponto = pt
	var mudou := sel != antes or Vector3(ponto.get("pos", Vector3.INF)) != antes_p
	if mudou and (sel >= 0 or not ponto.is_empty()) and som:
		Som.ui("ui_clique", -18.0)
	_tela.queue_redraw()


## O que o ✕ marcaria agora já está marcado?
func marcado_aqui() -> bool:
	var ex := modo.exploracao
	if sel >= 0:
		return ex.marcado == sel
	if not ponto.is_empty():
		return ex.marcado_em(Vector3(ponto["pos"]))
	return false


## Marca o escolhido na bússola, ou tira a marca: um lugar (os estudados também, §333), um dos outros pontos, ou o
## chão embaixo da mira (§335). Devolve se marcou ou tirou.
func marcar() -> bool:
	var ex := modo.exploracao
	if sel >= 0:
		ex.marcar(sel)
	elif not ponto.is_empty():
		ex.marcar_ponto(Vector3(ponto["pos"]), String(ponto["icone"]))
	elif vista.has_point(mira):
		ex.marcar_ponto(no_mundo(mira))
	else:
		return false
	Som.ui("ui_clique", -8.0)
	_escolher(false)  # (a marca nova no chão passa a ser o ponto escolhido)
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
	if _trocas != Botoes.trocas:
		_trocas = Botoes.trocas
		_tela.queue_redraw()
	var v := _anda() if embutida else Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if v.length() < 0.2 and not embutida:
		v = Input.get_vector("esquerda", "direita", "frente", "tras")
	if v.length() >= 0.2:
		mira = (mira + v * MIRA_VEL * delta / maxf(Engine.time_scale, 0.01)).clamp(vista.position, vista.end)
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
		if vista.has_point(p):
			mira = p
			_mira_viva = false
			_escolher()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p := _tela.get_local_mouse_position()
		if _linha_marca.has_point(p):
			marcar()
		elif vista.has_point(p):
			var antes := sel
			var antes_p: Vector3 = ponto.get("pos", Vector3.INF)
			mira = p
			_escolher()
			if (sel >= 0 and sel == antes) or (not ponto.is_empty() and Vector3(ponto["pos"]) == antes_p) \
					or (sel < 0 and ponto.is_empty()):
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
	var _card := Rect2()  # o card do escolhido (os nomes desviam dele)
	var _card_linhas: Array = []  # [ícone, cor, texto, níveis (os pontos depois do texto), é a linha da marca]
	var _card_nome := ""
	var _card_pos := Vector3.ZERO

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
		var r := d.tela
		# o chão vai até os lados da tela, espelhado fora do mundo, e a névoa fechada por cima (§333)
		var chao := TelaMapa.textura_chao()
		var px := chao.get_width() / d.area.size.x
		draw_texture_rect_region(chao, r, Rect2((r.position - d.area.position) * px, r.size * px))
		draw_texture_rect(d.nevoa(), d.area, false)
		var fora := Color(TelaMapa.NEVOA, TelaMapa.NEVOA_ALFA)
		draw_rect(Rect2(r.position.x, r.position.y, d.area.position.x - r.position.x, r.size.y), fora)
		draw_rect(Rect2(d.area.end.x, r.position.y, r.end.x - d.area.end.x, r.size.y), fora)
		# o território (os lugares só vão até ali) e o norte
		var c0 := d.na_tela(Vector3.ZERO)
		var raio := ModoSonda.LONGE_MAX * d.area.size.x / (2.0 * Exploracao.LADO)
		for k in 72:
			if k % 2 == 0:
				draw_arc(c0, raio, k * TAU / 72.0, (k + 1) * TAU / 72.0, 4, Color(1, 1, 1, 0.2), 1.2, true)
		_texto(Vector2(r.end.x - TelaMapa.QUINA - 12.0, r.position.y + 52.0), "N", 20, Estilo.LARANJA)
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
		_ocupado.append(Rect2(d.na_tela(m.onde()) - Vector2(SONDA_R + 2.0, SONDA_R + 2.0), Vector2.ONE * (SONDA_R * 2.0 + 4.0)))
		for l in lista:
			_ocupado.append(Rect2(d.na_tela(Vector3(l["pos"])) - Vector2(9, 11), Vector2(18, 30)))
		_medir_card()  # (desvia dos pontos, da base e da sonda; os nomes desviam dele e das quinas)
		if _card.size.x > 0.0:
			_ocupado.append(_card)
		_ocupado.append_array(_quinas_ocupadas())
		for l in lista:
			_ponto(l)
		_marca_livre()
		if not d.ponto.is_empty():
			draw_arc(d.na_tela(Vector3(d.ponto["pos"])), 17.0, 0.0, TAU, 40, HudJogo.BRANCO, 2.0, true)
		lista.reverse()
		for l in lista:
			if int(l["id"]) != d.sel:  # (o nome do escolhido está no card)
				_nome(l)
		# a sonda (ou o drone, sem corpo) com o rumo: a seta branca num selo escuro de borda ciano (relatório §354: a
		# seta branca sozinha sumia no mapa branco do gelo e nas areias claras)
		var ps := d.na_tela(m.onde())
		var pil := m.jogo.pilotada()
		draw_circle(ps + Vector2(1.0, 1.5), SONDA_R + 1.5, Color(0, 0, 0, 0.35))
		draw_circle(ps, SONDA_R, Color(0.04, 0.05, 0.06, 0.9))
		draw_arc(ps, SONDA_R, 0.0, TAU, 48, HudJogo.CIANO, 2.5, true)
		if pil:
			var f := -pil.andador.global_basis.z
			var fr := Vector2(f.x, f.z).normalized() if Vector2(f.x, f.z).length() > 0.01 else Vector2.UP
			var lado := Vector2(-fr.y, fr.x)
			var seta := PackedVector2Array([ps + fr * 10.5, ps - fr * 7.5 + lado * 8.0, ps - fr * 3.5, ps - fr * 7.5 - lado * 8.0])
			Desenho2D.poligono(self, seta, HudJogo.BRANCO)
		else:
			Icones.desenhar(self, "drone", ps, 17.0, HudJogo.BRANCO, 1.8)
		if d._mira_viva or (d.sel < 0 and d.ponto.is_empty()):  # (sem nada escolhido, a cruz mostra onde o ✕ marca)
			# laranja (a cor da marca que o ✕ põe) com o contorno escuro: a cruz branca sumia no gelo (relatório §355)
			var q := d.mira
			var escuro := Color(0.04, 0.05, 0.06, 0.85)
			for v: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				draw_line(q + v * 5.0, q + v * 16.0, escuro, 5.0, true)
			draw_circle(q, 3.2, escuro)
			for v: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				draw_line(q + v * 6.0, q + v * 15.0, HudJogo.LAR, 2.2, true)
			draw_circle(q, 1.6, HudJogo.LAR)
		_quinas()
		_aviso()
		_cartao()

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
		var r := d.livre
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

	## A marca livre (relatório §335): um ponto laranja com a bandeira; sobre a base, um ninho ou uma sonda caída, só a
	## bandeira ao lado do desenho deles.
	func _marca_livre() -> void:
		var ex := dono.modo.exploracao
		if not ex.marca_livre.is_finite():
			return
		var c := dono.na_tela(ex.marca_livre)
		if ex.marca_icone == "":
			draw_circle(c + Vector2(1.0, 1.5), 5.0, Color(0, 0, 0, 0.5))
			draw_circle(c, 5.0, HudJogo.LAR)
			Icones.desenhar(self, "marca", c + Vector2(9.0, -15.0), 17.0, HudJogo.LAR, 2.0)
		else:
			Icones.desenhar(self, "marca", c + Vector2(15.0, -15.0), 15.0, HudJogo.LAR, 2.0)

	## O aviso do ✕ (ele pediu, relatório §335): embaixo à direita, marcar ou tirar a marca, com o botão do aparelho em
	## uso.
	func _aviso() -> void:
		var d := dono
		var t := "{pular}  %s" % ("tirar a marca" if d.marcado_aqui() else "marcar na bússola")
		var w := Botoes.largura(t, _f, 16)
		Botoes.desenhar(self, _f, Vector2(d.tela.end.x - TelaMapa.QUINA - w, d.tela.end.y - 36.0), t, 16,
			Color(Estilo.TEXTO, 0.85))

	## As quinas da tela: em cima à esquerda, o título e o planeta; embaixo à esquerda, as contas (os estudados e os que
	## faltam, dos conhecidos).
	func _quinas() -> void:
		var d := dono
		var m := d.modo
		var r := d.tela
		var q := TelaMapa.QUINA
		var mu := TerrenoTeste.mundo()
		_texto(r.position + Vector2(q, 64.0), "MAPA", 30, Estilo.LARANJA)
		_texto(r.position + Vector2(q + 1.0, 90.0), "%s · %s" % [mu.nome, mu.nome_bioma()], 15, Estilo.APAGADO)
		var conh := d.conhecidos()
		var est := 0
		for c in conh:
			if d.estudado(c):
				est += 1
		var x := r.position.x + q
		var y := r.end.y - 36.0
		Icones.desenhar(self, "check", Vector2(x + 8.0, y - 6.0), 18.0, TelaMapa.ESTUDADO, 2.4)
		_texto(Vector2(x + 24.0, y), str(est), 16, Estilo.TEXTO)
		var x2 := x + 24.0 + _largura(str(est), 16) + 24.0
		_losango(Vector2(x2, y - 6.0), 5.5, HudJogo.CIANO)
		_texto(Vector2(x2 + 12.0, y), str(conh.size() - est), 16, Estilo.TEXTO)
		var x3 := x2 + 12.0 + _largura(str(conh.size() - est), 16) + 18.0
		_texto(Vector2(x3, y), "de %d no planeta" % m.jogo.planeta.lugares.size(), 14, Estilo.APAGADO)

	## Onde o título e as contas ficam (os nomes desviam deles).
	func _quinas_ocupadas() -> Array[Rect2]:
		var r := dono.tela
		var q := TelaMapa.QUINA
		var mu := TerrenoTeste.mundo()
		var w := maxf(_largura("%s · %s" % [mu.nome, mu.nome_bioma()], 15), 110.0)
		return [Rect2(r.position + Vector2(q - 6.0, 30.0), Vector2(w + 16.0, 68.0)),
			Rect2(r.position.x + q - 8.0, r.end.y - 58.0, 290.0, 34.0),
			Rect2(r.end.x - q - 250.0, r.end.y - 58.0, 258.0, 34.0)]  # (o aviso do ✕)

	## As linhas do card do lugar `l`: [ícone, cor, texto, níveis (os pontos depois do texto), é a linha da marca].
	func _linhas_card(l: Dictionary) -> Array:
		var d := dono
		var m := d.modo
		var id := int(l["id"])
		var est := d.estudado(l)
		var linhas: Array = []
		var nv := m.nivel_de(l)
		linhas.append(["lugar", TelaSonda.NIVEIS[mini(nv, 5) - 1], "nível %d" % nv, nv, false])
		if not est:
			linhas.append(["inseto", TelaMapa.NINHO, "horda do nível %d" % m.nivel_horda(l), 0, false])
		if est:
			linhas.append(["check", TelaMapa.ESTUDADO, "estudado", 0, false])
		elif id == m.final_id:
			linhas.append(["terra", HudJogo.OURO, "o último estudo", 0, false])
		elif String(l.get("quando", "sempre")) != "sempre":
			var noite := String(l["quando"]) == "noite"
			linhas.append(["lua" if noite else "sol", TelaMapa.FECHADO_NOITE if noite else TelaMapa.FECHADO_DIA,
				"só de noite" if noite else "só de dia", 0, false])
		if m.exploracao.vistos.has(id) and not est:
			var olho := String(m.exploracao.vistos[id]) == "olho"
			linhas.append(["olho" if olho else "caixa", Estilo.APAGADO,
				"visto de longe" if olho else "a caixa-preta apontou", 0, false])
		linhas.append(_linha_caminho(l["pos"]))
		linhas.append(_linha_marca(id == m.exploracao.marcado))
		return linhas

	func _linha_caminho(p: Vector3) -> Array:
		var m := dono.modo
		var s := m.onde()
		return ["caminho", Estilo.TEXTO, "%d m · %s" % [roundi(Vector2(p.x - s.x, p.z - s.z).length() / 10.0) * 10,
			m.jogo.partida.nome_lado(atan2(p.z - s.z, p.x - s.x))], 0, false]

	func _linha_marca(tem: bool) -> Array:
		return ["marca", HudJogo.LAR if tem else Estilo.APAGADO, "na bússola" if tem else "marcar na bússola", 0, true]

	## O escolhido, para o card: {nome, pos, linhas}; vazio sem nenhum.
	func _alvo() -> Dictionary:
		var d := dono
		var l := d._lugar(d.sel)
		if not l.is_empty():
			return {"nome": _nome_card(l), "pos": Vector3(l["pos"]), "linhas": _linhas_card(l)}
		if d.ponto.is_empty():
			return {}
		var pt := d.ponto
		var linhas: Array = []
		if String(pt["tipo"]) == "destroco":
			linhas.append(["caixa", Estilo.APAGADO, "a caixa-preta por ler", 0, false])
		linhas.append(_linha_caminho(pt["pos"]))
		linhas.append(_linha_marca(d.modo.exploracao.marcado_em(Vector3(pt["pos"]))))
		return {"nome": String(pt["nome"]), "pos": Vector3(pt["pos"]), "linhas": linhas}

	## O card do escolhido: à direita do ponto ou à esquerda, na altura dele, acima ou abaixo (pode passar da beira da
	## carta, não da tela); fica o lugar que cobre menos (a base e a sonda pesam três pontos), à direita e na altura do
	## ponto no empate.
	func _medir_card() -> void:
		var d := dono
		_card = Rect2()
		_card_linhas.clear()
		var al := _alvo()
		if al.is_empty():
			return
		_card_nome = String(al["nome"])
		_card_pos = Vector3(al["pos"])
		_card_linhas = al["linhas"]
		var w := _largura(_card_nome, 16) + 40.0
		for li: Array in _card_linhas:
			w = maxf(w, 46.0 + _largura(String(li[2]), 14) + (12.0 + int(li[3]) * 9.0 if int(li[3]) > 0 else 0.0) + 16.0)
		var alto := 42.0 + TelaMapa.CARD_PASSO * _card_linhas.size()
		var p := d.na_tela(_card_pos)
		var r := d.livre
		var melhor := INF
		for x: float in [p.x + TelaMapa.CARD_LONGE, p.x - TelaMapa.CARD_LONGE - w]:
			for y: float in [p.y - 26.0, p.y - alto + 26.0, p.y - 10.0]:
				var c := Rect2(clampf(x, r.position.x, r.end.x - w), clampf(y, r.position.y, r.end.y - alto), w, alto)
				var custo := 0.0
				for k in _ocupado.size():  # (os dois primeiros são a base e a sonda)
					if _ocupado[k].intersects(c) and not _ocupado[k].has_point(p):
						custo += 3.0 if k < 2 else 1.0
				custo += absf(c.position.x - x) * 0.05  # (empurrado pela beira: pode cobrir o próprio ponto)
				if c.grow(-2.0).has_point(p):
					custo += 10.0
				if custo < melhor - 0.01:
					melhor = custo
					_card = c

	func _nome_card(l: Dictionary) -> String:
		var nome := String(l["nome"])
		return nome.substr(0, 1).to_upper() + nome.substr(1)

	## O card pequeno do escolhido (a borda laranja à esquerda), com a linha até o ponto.
	func _cartao() -> void:
		var d := dono
		d._linha_marca = Rect2()
		if _card.size.x <= 0.0:
			return
		var p := d.na_tela(_card_pos)
		var c := _card
		var direita := c.position.x > p.x
		var de := p + Vector2(22.0 if direita else -22.0, 0.0)
		var ate := Vector2(c.position.x if direita else c.end.x, clampf(p.y, c.position.y + 12.0, c.end.y - 12.0))
		draw_line(de, ate, Estilo.LARANJA, 1.4, true)
		draw_rect(c, Color(0.055, 0.063, 0.07, 0.93))
		draw_rect(Rect2(c.position, Vector2(3.0, c.size.y)), Estilo.LARANJA)
		_texto(c.position + Vector2(18.0, 26.0), _card_nome, 16, Estilo.TEXTO)
		var yy := c.position.y + 52.0
		for li: Array in _card_linhas:
			Icones.desenhar(self, String(li[0]), Vector2(c.position.x + 28.0, yy - 5.0), 17.0, li[1], 1.7, false)
			var cor := HudJogo.LAR if bool(li[4]) and String(li[2]) == "na bússola" else Estilo.TEXTO
			_texto(Vector2(c.position.x + 46.0, yy), String(li[2]), 14, cor)
			if int(li[3]) > 0:
				var x0 := c.position.x + 46.0 + _largura(String(li[2]), 14) + 12.0
				for i in int(li[3]):
					draw_circle(Vector2(x0 + i * 9.0, yy - 5.0), 3.0, TelaSonda.NIVEIS[mini(int(li[3]), 5) - 1])
			if bool(li[4]):
				d._linha_marca = Rect2(c.position.x, yy - 17.0, c.size.x, TelaMapa.CARD_PASSO)
			yy += TelaMapa.CARD_PASSO
