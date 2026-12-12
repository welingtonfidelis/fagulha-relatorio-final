class_name RelatorioFinal
extends CanvasLayer
## O relatório final (docs/HISTORIA.md §7; a folha `tools/rascunhos_telas_historia.py`, caminho 3, escolhido por ele;
## relatório §282): a mesma página da carga (`PaginaCarga`), agora a última. No último estudo do 4º planeta, ela cobre
## a tela do fim com os planetas vencidos, cada um com a ficha (as seis perguntas) e as sondas antigas ainda ligadas
## nele; embaixo, a escolha escrita em duas linhas: o destino da Arca (ou nenhum) e o protocolo de pouso, que desliga
## as sondas do planeta (cumprir ou poupar). Transmitida, a Arca e a Dalva respondem na própria página, e ela esmaece
## na tela do fim.
##
## As setas andam pelas linhas (os planetas, o nenhum, o protocolo, o transmitir); ← → trocam o protocolo; ✕ (o
## clique) escolhe. Sem botão desenhado: a linha escolhida acende.

signal transmitido(escolha: Dictionary)

const LARGO := 760.0
const LINHA := 46.0
const FUNDO := Color(0.055, 0.07, 0.09)
const ESCREVE := 40.0  # letras por segundo, como na carga
const SAI := 0.8
const ENTRA := 0.6

var historia: Historia
var planetas: Array[Dictionary] = []  # os vencidos: {indice, nome, bioma, ficha, perguntas, ligadas}
var atual := -1  # o índice do planeta desta partida no arquivo
var sel := 0  # a linha escolhida: 0..n-1 os planetas, n o nenhum, n+1 o protocolo, n+2 o transmitir
var destino := 0  # o planeta escolhido (n: nenhum)
var poupar := false
var _fundo: ColorRect
var _folha: Control
var _fonte: Font
var _fonte_esp: FontVariation
var _t := 0.0
var _linhas: Array[Rect2] = []
var _resposta: Array = []  # [quem, texto, cor] depois de transmitir
var _escrita := 0.0  # as letras da resposta já escritas
var _resposta_t := -1.0
var _pronto_t := -1.0
var _saindo := false
var rapido := false  # (bot) escreve e sai depressa


func _ready() -> void:
	layer = 118
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fonte = ThemeDB.fallback_font
	_fonte_esp = FontVariation.new()
	_fonte_esp.base_font = _fonte
	_fonte_esp.spacing_glyph = 3
	_fundo = ColorRect.new()
	_fundo.color = FUNDO
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	_fundo.modulate.a = 0.0
	add_child(_fundo)
	_folha = Control.new()
	_folha.set_anchors_preset(Control.PRESET_FULL_RECT)
	_folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folha.draw.connect(_desenhar)
	_fundo.add_child(_folha)
	_fundo.gui_input.connect(_mouse)
	planetas = Historia.vencidos_para_o_final()
	atual = ArquivoTerra.partida_atual()
	destino = 0
	for k in planetas.size():
		if int(planetas[k]["indice"]) == atual:
			destino = k  # (começa no planeta de agora)
	sel = destino
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 1.0, ENTRA)
	Som.ui("vinheta_relatorio", -8.0)
	print("RELATORIO FINAL: %d planetas vencidos: %s" % [planetas.size(), ", ".join(planetas.map(
		func(p: Dictionary) -> String: return "%s (%d/%d, %d ligadas)" % [p["nome"], (p["ficha"] as Array).size(),
			int(p["perguntas"]), int(p["ligadas"])]))])


func _n() -> int:
	return planetas.size()


func _nenhum() -> bool:
	return destino >= _n()


## A escolha como o arquivo guarda: {destino (o nome, ou vazio), indice, bioma, protocolo (cumprir, poupar; vazio no
## nenhum), ligadas}.
func escolha() -> Dictionary:
	if _nenhum():
		return {"destino": "", "indice": -1, "bioma": "", "protocolo": "", "ligadas": 0}
	var p := planetas[destino]
	return {"destino": String(p["nome"]), "indice": int(p["indice"]), "bioma": String(p["bioma"]),
		"protocolo": "poupar" if poupar else "cumprir", "ligadas": int(p["ligadas"])}


func _process(delta: float) -> void:
	_t += delta
	if _resposta_t >= 0.0:
		_escrita += delta * ESCREVE * (6.0 if rapido else 1.0)
		if _pronto_t < 0.0 and _escrita >= _letras():
			_pronto_t = _t
		if _pronto_t >= 0.0 and not _saindo and _t - _pronto_t >= (0.6 if rapido else 6.0):
			_sair()
	_folha.queue_redraw()


func _letras() -> int:
	var n := 0
	for r in _resposta:
		n += String(r[1]).length()
	return n


# ---------------------------------------------------------------- a entrada

func _input(ev: InputEvent) -> void:
	if _saindo:
		return
	if ev is InputEventMouse:
		return  # (o mouse vai pelo `_mouse` do fundo)
	get_viewport().set_input_as_handled()
	if _t < ENTRA:
		return
	if _resposta_t >= 0.0:
		if ev.is_action_pressed("ui_accept") or ev.is_action_pressed("pular"):
			if _pronto_t < 0.0:
				_escrita = _letras()
			else:
				_sair()
		return
	var antes := sel
	if ev.is_action_pressed("ui_up") or ev.is_action_pressed("frente"):
		sel = _passo(-1)
	elif ev.is_action_pressed("ui_down") or ev.is_action_pressed("tras"):
		sel = _passo(1)
	elif ev.is_action_pressed("ui_left") or ev.is_action_pressed("esquerda"):
		if sel == _n() + 1:
			poupar = false
	elif ev.is_action_pressed("ui_right") or ev.is_action_pressed("direita"):
		if sel == _n() + 1:
			poupar = true
	elif ev.is_action_pressed("ui_accept") or ev.is_action_pressed("pular"):
		_escolher(sel)
	if sel <= _n():
		destino = sel
	if sel != antes:
		Som.ui("ui_clique", -8.0)


## A próxima linha na direção `d`, pulando o protocolo quando o destino é nenhum.
func _passo(d: int) -> int:
	var s := clampi(sel + d, 0, _n() + 2)
	if s == _n() + 1 and _nenhum():
		s = clampi(s + d, 0, _n() + 2)
	return s


func _escolher(k: int) -> void:
	if k <= _n():
		destino = k
		sel = _n() + 2 if _nenhum() else _n() + 1
	elif k == _n() + 1:
		poupar = not poupar
	else:
		_transmitir()
	Som.ui("ui_clique", -8.0)


func _mouse(ev: InputEvent) -> void:
	if _saindo or _t < ENTRA:
		return
	var k := -1
	for i in _linhas.size():
		if _linhas[i].has_point(_folha.get_local_mouse_position()):
			k = i
	if _resposta_t >= 0.0:
		if ev is InputEventMouseButton and ev.pressed:
			if _pronto_t < 0.0:
				_escrita = _letras()
			else:
				_sair()
		return
	if k < 0 or (k == _n() + 1 and _nenhum()):
		return
	if ev is InputEventMouseMotion and k != sel:
		sel = k
		if sel <= _n():
			destino = sel
		Som.ui("ui_clique", -10.0)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if k == _n() + 1:
			# (no protocolo, o lado clicado escolhe)
			poupar = _folha.get_local_mouse_position().x > _linhas[k].get_center().x + 80.0
		else:
			_escolher(k)


## Transmite: a escolha vai para a história, e a Arca e a Dalva respondem na página.
func _transmitir() -> void:
	var e := escolha()
	_resposta = historia.decidir(e)
	_resposta_t = _t
	_escrita = 0.0
	Som.ui("historia_radio", -6.0)
	print("RELATORIO FINAL: transmitido: %s" % e)
	transmitido.emit(e)


func _sair() -> void:
	if _saindo:
		return
	_saindo = true
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 0.0, SAI)
	tw.tween_callback(queue_free)


# ---------------------------------------------------------------- o desenho

func _desenhar() -> void:
	var s := _folha.size
	var x0 := (s.x - LARGO) * 0.5
	var altura := 214.0 + LINHA * (_n() + 1) + 190.0
	var y0 := maxf((s.y - altura) * 0.5, 60.0) + 40.0
	_linhas.clear()
	# a Arca, em cima, como na carga
	var arca := "Arca para a sonda %d. Aguardamos o relatório final." % Historia.numero()
	_folha.draw_string(_fonte_esp, Vector2(x0, y0 - 62.0), "ARCA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
		Color(Historia.ARCA_COR, 0.7))
	_folha.draw_string(_fonte, Vector2(x0, y0 - 34.0), arca, HORIZONTAL_ALIGNMENT_LEFT, -1, 19,
		Color(Historia.ARCA_COR, 0.92))
	_folha.draw_string(_fonte_esp, Vector2(x0, y0), "RELATÓRIO FINAL · PARA A COLÔNIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
		Color(Estilo.APAGADO, 0.85))
	_folha.draw_string(_fonte, Vector2(x0 - 3.0, y0 + 58.0), "Para onde a Arca vai", HORIZONTAL_ALIGNMENT_LEFT, -1, 48,
		Estilo.TEXTO)
	var y := y0 + 100.0
	var travado := _resposta_t >= 0.0
	for k in _n() + 1:
		var r := Rect2(x0 - 14.0, y, LARGO + 28.0, LINHA - 6.0)
		_linhas.append(r)
		var foco := sel == k and not travado
		var escolhido := destino == k
		if escolhido:
			_folha.draw_rect(r, Color(Estilo.LARANJA, 0.12 if not travado else 0.08))
		if foco:
			_folha.draw_rect(r, Color(Estilo.LARANJA, 0.75), false, 1.5)
		var cy := y + (LINHA - 6.0) * 0.5
		if k < _n():
			var p := planetas[k]
			var cor_b: Color = TelaArquivo.COR_BIOMA.get(String(p["bioma"]), Estilo.APAGADO)
			_folha.draw_arc(Vector2(x0 + 8.0, cy), 8.0, 0.0, TAU, 24, cor_b, 3.0, true)
			var nome := String(p["nome"])
			_folha.draw_string(_fonte, Vector2(x0 + 30.0, cy + 8.0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24,
				Estilo.TEXTO if escolhido or foco else Color(Estilo.TEXTO, 0.8))
			var wn := _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			var bio := String(Mundo.NOMES_BIOMA.get(String(p["bioma"]), p["bioma"])).to_lower()
			if int(p["indice"]) == atual:
				bio += " · aqui"
			_folha.draw_string(_fonte, Vector2(x0 + 42.0 + wn, cy + 7.0), bio, HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
				Estilo.APAGADO)
			# as sondas antigas ainda ligadas: pontos vermelhos
			var lig := int(p["ligadas"])
			for i in lig:
				var cx := x0 + LARGO - 236.0 + i * 16.0
				_folha.draw_circle(Vector2(cx, cy), 4.0, HudJogo.VERMELHO)
				_folha.draw_arc(Vector2(cx, cy), 7.5, 0.0, TAU, 20, Color(HudJogo.VERMELHO, 0.35 + 0.2 * sin(_t * 4.0 + i)),
					1.2, true)
			# a ficha: as seis perguntas, as respondidas acesas
			var ficha: Array = p["ficha"]
			for i in Mundo.PERGUNTAS.size():
				var q: String = Mundo.PERGUNTAS[i]
				var cx := x0 + LARGO - 186.0 + i * 31.0
				var lida := ficha.has(q)
				Icones.desenhar(_folha, q, Vector2(cx + 11.0, cy), 20.0,
					HudJogo.CIANO if lida else Color(Estilo.APAGADO, 0.3), 1.6 if lida else 1.2, false)
		else:
			_folha.draw_arc(Vector2(x0 + 8.0, cy), 8.0, 0.0, TAU, 24, Color(Estilo.APAGADO, 0.6), 2.0, true)
			_folha.draw_string(_fonte, Vector2(x0 + 30.0, cy + 8.0), "nenhum", HORIZONTAL_ALIGNMENT_LEFT, -1, 24,
				Estilo.TEXTO if escolhido or foco else Color(Estilo.TEXTO, 0.7))
			var wn := _fonte.get_string_size("nenhum", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			_folha.draw_string(_fonte, Vector2(x0 + 42.0 + wn, cy + 7.0), "seguir procurando", HORIZONTAL_ALIGNMENT_LEFT, -1,
				17, Estilo.APAGADO)
		y += LINHA
	# a linha laranja e a escolha escrita
	y += 8.0
	_folha.draw_rect(Rect2(x0, y, LARGO, 3.0), Estilo.LARANJA)
	y += 44.0
	var nome_d := "nenhum" if _nenhum() else String(planetas[destino]["nome"])
	_folha.draw_string(_fonte, Vector2(x0, y), "destino:", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Estilo.APAGADO)
	_folha.draw_string(_fonte, Vector2(x0 + 92.0, y), nome_d, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Estilo.LARANJA)
	if not travado and fmod(_t, 0.7) < 0.42:
		var wd := _fonte.get_string_size(nome_d, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		_folha.draw_rect(Rect2(x0 + 96.0 + wd, y - 19.0, 8.0, 21.0), Color(HudJogo.CIANO, 0.9))
	y += 22.0
	# o protocolo de pouso: o peso (as sondas do destino) e os dois lados
	var rp := Rect2(x0 - 14.0, y, LARGO + 28.0, LINHA)
	_linhas.append(rp)
	var vale := not _nenhum()
	if sel == _n() + 1 and not travado:
		_folha.draw_rect(rp, Color(Estilo.LARANJA, 0.75), false, 1.5)
	var cy2 := y + LINHA * 0.5
	var a := 1.0 if vale else 0.35
	_folha.draw_string(_fonte, Vector2(x0, cy2 + 7.0), "protocolo de pouso:", HORIZONTAL_ALIGNMENT_LEFT, -1, 21,
		Color(Estilo.APAGADO, a))
	var xb := x0 + _fonte.get_string_size("protocolo de pouso:", HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 14.0
	for i in 2:
		var on := (i == 1) == poupar and vale
		var wb := 156.0 if i == 0 else 196.0
		var rr := Rect2(xb + i * 168.0, cy2 - 17.0, wb, 34.0)
		_folha.draw_rect(rr, Color(Estilo.LARANJA, 0.14) if on else Color(1, 1, 1, 0.03))
		_folha.draw_rect(rr, Color(Estilo.LARANJA, 0.9) if on else Color(Estilo.APAGADO, 0.35 * a), false, 1.5)
		var txt := "cumprir" if i == 0 else "poupar as sondas"
		var w := _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		_folha.draw_string(_fonte, Vector2(rr.get_center().x - w * 0.5, cy2 + 6.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1,
			17, Color(Estilo.TEXTO, a) if on else Color(Estilo.APAGADO, a))
	if vale:
		var lig := int(planetas[destino]["ligadas"])
		var nota := ("cumprir: as %d sondas antigas ainda ligadas em %s são desligadas no pouso" if lig > 1 else
			"cumprir: a sonda antiga ainda ligada em %s é desligada no pouso")
		nota = nota % ([lig, planetas[destino]["nome"]] if lig > 1 else [planetas[destino]["nome"]])
		_folha.draw_string(_fonte, Vector2(x0, y + LINHA + 18.0), nota, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(HudJogo.VERMELHO, 0.85))
	y += LINHA + 34.0
	# transmitir, ou a resposta
	var rt := Rect2(x0 - 14.0, y, LARGO + 28.0, LINHA)
	_linhas.append(rt)
	if not travado:
		var foco_t := sel == _n() + 2
		var rb := Rect2(x0, y + 4.0, 200.0, LINHA - 8.0)
		_folha.draw_rect(rb, Color(HudJogo.CIANO, 0.16 if foco_t else 0.05))
		_folha.draw_rect(rb, Color(HudJogo.CIANO, 0.9 if foco_t else 0.4), false, 1.5)
		var w := _fonte.get_string_size("transmitir", HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_folha.draw_string(_fonte, Vector2(rb.get_center().x - w * 0.5, rb.get_center().y + 7.0), "transmitir",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 19, HudJogo.CIANO if foco_t else Color(HudJogo.CIANO, 0.7))
		return
	var resta := int(_escrita)
	var yy := y + 18.0
	for r in _resposta:
		if resta <= 0:
			break
		var quem := String(r[0])
		var t := String(r[1]).left(resta)
		resta -= String(r[1]).length()
		_folha.draw_string(_fonte_esp, Vector2(x0, yy), quem.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
			Color(r[2] as Color, 0.8))
		yy += 24.0
		for linha in _quebrar(t, 19, LARGO):
			_folha.draw_string(_fonte, Vector2(x0, yy), linha, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, r[2] as Color)
			yy += 25.0
		yy += 12.0


func _quebrar(t: String, tam: int, largura: float) -> PackedStringArray:
	var linhas := PackedStringArray()
	var atual_l := ""
	for p in t.split(" ", false):
		var prova := p if atual_l == "" else atual_l + " " + p
		if atual_l != "" and _fonte.get_string_size(prova, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > largura:
			linhas.append(atual_l)
			atual_l = p
		else:
			atual_l = prova
	if atual_l != "":
		linhas.append(atual_l)
	return linhas
