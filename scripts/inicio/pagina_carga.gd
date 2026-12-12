class_name PaginaCarga
extends CanvasLayer
## A tela de carga (relatório §228; o caminho C da folha `tools/rascunhos_carga.py`, escolhido por ele): da órbita,
## um corte para a página do relatório deste planeta, que a mente escreve enquanto o jogo carrega e monta. O número
## do relatório, o nome do planeta e o bioma; montado o jogo, os lugares e os ninhos; as seis perguntas da colônia,
## que aparecem com o andamento (a difícil do bioma com o nome em laranja; no Continuar, as já respondidas acendem
## em ciano no fim). A linha laranja embaixo do nome é o andamento. Esmaece direto no jogo, sem botão nenhum.
## Fica na raiz da árvore, fora das duas cenas (a órbita sai, o jogo entra), e se apaga sozinha no fim.

const LARGO := 760.0  # a largura da página
const CELULA := 126.0  # cada pergunta
const ICONE := 36.0
const FUNDO := Color(0.055, 0.07, 0.09)
const TRILHO := Color(1.0, 1.0, 1.0, 0.08)
const ESCREVE := 40.0  # letras por segundo da mente
const SEGURA := 1.1  # s com a página toda escrita antes de esmaecer
const SAI := 0.8  # s do esmaecer
const CARGA := 0.5  # a parte da linha que é a carga (os scripts e o relevo); o resto é a montagem do jogo

var mundo: Mundo
var continuar := false
var fotografar := false
var _fundo: ColorRect
var _folha: Control
var _fonte: Font
var _fonte_esp: FontVariation  # a do cabeçalho, com as letras afastadas
var _t := 0.0
var _parte := 0.0  # o andamento que a linha mostra (anda suave até o `_alvo`)
var _alvo := 0.0
var _cabeca := ""
var _bioma := ""
var _extra := ""  # " · 13 lugares · 2 ninhos", quando o jogo montou
var _extra_t := -1.0  # quando o jogo montou (as respondidas acendem daí)
var _pena := 0.0  # as letras que a mente já escreveu, na ordem: o cabeçalho, o nome, o bioma e o extra
var _vistas: Array[float] = []  # quando cada pergunta apareceu (-1: ainda não)
var _todas: Array[String] = []
var _dificil := ""
var _lidas: Array[String] = []
var _pronto_t := -1.0  # quando a página ficou toda escrita
var _saindo := false
var _fotos := {}
var _arca: PackedStringArray = []  # a linha da Arca da descida (relatório §279), quebrada na largura da página


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fonte = ThemeDB.fallback_font
	_fonte_esp = FontVariation.new()
	_fonte_esp.base_font = _fonte
	_fonte_esp.spacing_glyph = 3
	_fundo = ColorRect.new()
	_fundo.color = FUNDO
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.modulate.a = 0.0
	add_child(_fundo)
	_folha = Control.new()
	_folha.set_anchors_preset(Control.PRESET_FULL_RECT)
	_folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folha.draw.connect(_desenhar)
	_fundo.add_child(_folha)
	var ps := ArquivoTerra.planetas()
	# (a partida nova entra no arquivo só quando o jogo monta; a do Continuar já é a última)
	var numero := ps.size() if continuar and not ps.is_empty() else ps.size() + 1
	_cabeca = "RELATÓRIO %d · PARA A COLÔNIA" % numero
	_bioma = mundo.nome_bioma().to_lower()
	_todas.assign(Mundo.PERGUNTAS)
	for k in _todas.size():
		_vistas.append(-1.0)
	_dificil = String(Mundo.DIFICIL.get(mundo.bioma_lugares(), ""))
	_arca = _quebrar(Historia.linha_descida(continuar), 19, LARGO)


func _quebrar(t: String, tam: int, largura: float) -> PackedStringArray:
	var linhas := PackedStringArray()
	var atual := ""
	for p in t.split(" ", false):
		var prova := p if atual == "" else atual + " " + p
		if atual != "" and _fonte.get_string_size(prova, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > largura:
			linhas.append(atual)
			atual = p
		else:
			atual = prova
	if atual != "":
		linhas.append(atual)
	return linhas


## A página cobre a órbita em `segundos`.
func entrar(segundos: float) -> void:
	create_tween().tween_property(_fundo, "modulate:a", 1.0, segundos)


## O andamento (0 a 1): a carga vai até `CARGA`; a montagem do jogo, o resto.
func andamento(p: float) -> void:
	_alvo = maxf(_alvo, clampf(p, 0.0, 1.0))


## Uma etapa da montagem do jogo (o sinal `etapa`): `parte` de 0 a 1.
func etapa(_nome: String, parte: float) -> void:
	andamento(CARGA + (1.0 - CARGA) * parte)


## Montado o jogo, a mente escreve os lugares e os ninhos, acende as perguntas respondidas e a página esmaece.
func terminar_quando(jogo: Jogo) -> void:
	if not jogo.pronto:
		await jogo.montado
	var lugares := jogo.planeta.lugares.size() if jogo.planeta else 0
	var ninhos := jogo.ninhos.lista.size() if jogo.ninhos else 0
	_extra = " · %d %s · %d %s" % [lugares, "lugar" if lugares == 1 else "lugares", ninhos, "ninho" if ninhos == 1 else "ninhos"]
	_extra_t = _t
	if continuar and jogo.sonda_no:
		_lidas = jogo.sonda_no.ficha()
	_alvo = 1.0


func _process(delta: float) -> void:
	var d := minf(delta, 0.05)  # (os quadros presos da montagem não pulam a animação)
	_t += d
	_parte = move_toward(_parte, _alvo, d * 1.4)
	# a pena só escreve o que já existe: o extra entra quando o jogo montar, depois do bioma
	if _t > 0.15:
		_pena = minf(_pena + d * ESCREVE, float(_texto_todo()))
	# as perguntas, uma de cada vez, depois da linha do bioma e conforme o andamento
	var bioma_escrito := _pena >= float(_cabeca.length() + mundo.nome.length() + _bioma.length())
	for k in _todas.size():
		if _vistas[k] >= 0.0:
			continue
		var antes := _vistas[k - 1] if k > 0 else -10.0  # (as de antes já apareceram: o laço para na 1ª que falta)
		if bioma_escrito and _parte >= 0.08 + 0.14 * k and _t - antes >= 0.14:
			_vistas[k] = _t
		break
	if _pronto_t < 0.0 and _extra_t >= 0.0 and _parte >= 0.999 and _pena >= float(_texto_todo()) and _vistas[-1] >= 0.0:
		_pronto_t = _t
	if _pronto_t >= 0.0 and _t - _pronto_t >= SEGURA and not _saindo:
		_sair()
	_folha.queue_redraw()
	if fotografar:
		if _t >= 1.0:
			_foto_uma("inicio_2_pagina")
		if _parte >= 0.55:
			_foto_uma("inicio_3_montando")
		if _pronto_t >= 0.0 and _t - _pronto_t >= 0.6:
			_foto_uma("inicio_4_pronta")


func _sair() -> void:
	_saindo = true
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 0.0, SAI)
	await tw.finished
	if fotografar:
		await get_tree().create_timer(2.5).timeout
		await _foto("inicio_5_jogo")
		TerrenoTeste.esperar()
		get_tree().quit()
		return
	queue_free()


# ---------------------------------------------------------------- o desenho

## Todas as letras que há para escrever agora.
func _texto_todo() -> int:
	return _cabeca.length() + mundo.nome.length() + _bioma.length() + _extra.length()


func _desenhar() -> void:
	var s := _folha.size
	var x0 := (s.x - LARGO) * 0.5
	var y0 := s.y * 0.5 - 150.0
	var n := int(_pena)
	var nh := _cabeca.length()
	var nn := mundo.nome.length()
	var cab := _cabeca.left(n)
	var nome := mundo.nome.left(clampi(n - nh, 0, nn))
	var bio := (_bioma + _extra).left(maxi(n - nh - nn, 0))
	_folha.draw_string(_fonte_esp, Vector2(x0, y0), cab, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Estilo.APAGADO, 0.85))
	# a Arca, em cima da página: o que chegou dela na descida (relatório §279)
	if not _arca.is_empty():
		var a := clampf((_t - 0.3) / 0.8, 0.0, 1.0)
		var ya := y0 - 46.0 - 26.0 * (_arca.size() - 1)
		_folha.draw_string(_fonte_esp, Vector2(x0, ya - 30.0), "ARCA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
			Color(Historia.ARCA_COR, 0.7 * a))
		for k in _arca.size():
			_folha.draw_string(_fonte, Vector2(x0, ya + 26.0 * k), _arca[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 19,
				Color(Historia.ARCA_COR, 0.92 * a))
	_folha.draw_string(_fonte, Vector2(x0 - 3.0, y0 + 62.0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Estilo.TEXTO)
	_folha.draw_string(_fonte, Vector2(x0, y0 + 98.0), bio, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Estilo.LARANJA)
	# o cursor da mente, no fim da linha que ela escreve, até a página ficar pronta
	if _pronto_t < 0.0 and fmod(_t, 0.7) < 0.42:
		var cursor: Rect2
		if n < nh:
			cursor = Rect2(x0 + _fonte_esp.get_string_size(cab, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 4.0, y0 - 13.0, 7.0, 15.0)
		elif n < nh + nn:
			cursor = Rect2(x0 + _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x + 4.0, y0 + 22.0, 10.0, 42.0)
		else:
			cursor = Rect2(x0 + _fonte.get_string_size(bio, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 5.0, y0 + 81.0, 8.0, 19.0)
		_folha.draw_rect(cursor, Color(HudJogo.CIANO, 0.9))
	# o andamento
	_folha.draw_rect(Rect2(x0, y0 + 116.0, LARGO, 3.0), TRILHO)
	_folha.draw_rect(Rect2(x0, y0 + 116.0, LARGO * _parte, 3.0), Estilo.LARANJA)
	# a mente, no canto da página: acesa respirando enquanto escreve, firme quando acaba
	var olho := Vector2(x0 + LARGO - 18.0, y0 + 10.0)
	_folha.draw_circle(olho, 17.0, Color(0.125, 0.14, 0.17))
	_folha.draw_arc(olho, 17.0, 0.0, TAU, 40, Color(Estilo.APAGADO, 0.9), 2.5, true)
	var brilho := 1.0 if _pronto_t >= 0.0 else 0.6 + 0.4 * sin(_t * 5.0)
	_folha.draw_circle(olho, 7.5, Color(HudJogo.CIANO, brilho))
	# as seis perguntas da colônia, aparecendo com o andamento
	for k in _todas.size():
		var t := _todas[k]
		if _vistas[k] < 0.0:
			continue
		var a := clampf((_t - _vistas[k]) / 0.25, 0.0, 1.0)
		var cx := x0 + CELULA * (k + 0.5)
		var lida := _lidas.has(t)
		var acende := clampf((_t - _extra_t) / 0.4, 0.0, 1.0) if lida and _extra_t >= 0.0 else 0.0
		var cor := Color(Estilo.APAGADO, 0.5).lerp(HudJogo.CIANO, acende)
		cor.a *= a
		Icones.desenhar(_folha, t, Vector2(cx, y0 + 178.0), ICONE, cor, 1.4 + 0.3 * acende, false)
		var rotulo := String(Planeta.PERGUNTA.get(t, t))
		var cor_nome := cor
		if not lida and t == _dificil:
			cor_nome = Color(HudJogo.LAR, 0.85 * a)
		var w := _fonte.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_folha.draw_string(_fonte, Vector2(cx - w * 0.5, y0 + 226.0), rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, cor_nome)


# ---------------------------------------------------------------- as fotos (`--foto-orbita`)

func _foto_uma(nome: String) -> void:
	if _fotos.has(nome):
		return
	_fotos[nome] = true
	_foto(nome)


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://tools/capturas/%s.png" % nome)
	print("FOTO %s %s" % [caminho, "ok" if img.save_png(caminho) == OK else "erro"])
