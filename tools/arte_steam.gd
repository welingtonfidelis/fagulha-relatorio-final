extends SceneTree

## A arte do atalho da Steam em docs/steam/ (relatório §315): `godot --path . -s tools/arte_steam.gd`.
## As fotos de base saem de `-- --foto-sonda --arte-steam --final --bioma=floresta --semente=12`
## (tools/capturas/arte_steam/floresta_final_*.png). O letreiro é o do menu (scripts/inicio/inicio.gd): FAGULHA em
## laranja, espaçado, em cima de RELATÓRIO FINAL grosso, na fonte do jogo.

const PASTA := "res://docs/steam/"
const FOTOS := "res://tools/capturas/arte_steam/floresta_final_"
const LARANJA := Color(1.0, 0.62, 0.3)  # (o Estilo.LARANJA)

var _texturas: Array[Texture2D] = []
var _marca: FontVariation
var _titulo: FontVariation


class Tela extends Control:
	var desenho: Callable
	func _draw() -> void:
		desenho.call(self)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	_marca = FontVariation.new()
	_marca.base_font = ThemeDB.fallback_font
	_titulo = FontVariation.new()
	_titulo.base_font = ThemeDB.fallback_font
	_titulo.variation_embolden = 0.6
	var capa := _foto("capa")
	var larga := _foto("larga")
	var fundo := _foto("fundo")
	# capa em pé: o letreiro no alto, no céu
	await _peca("capa", Vector2i(600, 900), false, func(t: Tela) -> void:
		_desenha_foto(t, capa)
		_sombra(t, 0.0, 0.34, 0.72)
		_letreiro(t, Vector2(300, 52), 50.0, true))
	# capa deitada: o letreiro em cima, à esquerda (a sonda e o drone ficam embaixo e à direita)
	await _peca("larga", Vector2i(920, 430), false, func(t: Tela) -> void:
		_desenha_foto(t, larga)
		_sombra(t, 0.0, 0.42, 0.62)
		_letreiro(t, Vector2(40, 34), 44.0, false))
	# fundo da página do jogo: sem letras (a Steam põe o logo por cima)
	await _peca("fundo", Vector2i(3840, 1240), false, func(t: Tela) -> void:
		_desenha_foto(t, fundo))
	# o logo sozinho, com fundo transparente e justo no letreiro (a Steam o põe no canto do fundo)
	var tam := 140.0
	var caixa := _caixa_letreiro(tam)
	var folga := tam * 0.28
	await _peca("logo", Vector2i(ceili(caixa.x + folga * 2.0), ceili(caixa.y + folga * 2.0)), true, func(t: Tela) -> void:
		_letreiro(t, Vector2(folga, folga), tam, false))
	quit()


func _foto(nome: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(FOTOS + nome + ".png"))
	assert(img != null, "falta a foto " + nome)
	return img


func _peca(nome: String, tam: Vector2i, vazado: bool, desenho: Callable) -> void:
	var v := SubViewport.new()
	v.size = tam
	v.transparent_bg = vazado
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var t := Tela.new()
	t.desenho = desenho
	t.size = tam
	v.add_child(t)
	root.add_child(v)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	if not vazado:
		img.convert(Image.FORMAT_RGB8)
	img.save_png(ProjectSettings.globalize_path(PASTA + nome + ".png"))
	v.queue_free()
	print("ARTE ", nome, " ", tam)


func _desenha_foto(t: Tela, img: Image) -> void:
	var parte := img.duplicate() as Image
	parte.resize(int(t.size.x), int(t.size.y), Image.INTERPOLATE_LANCZOS)
	var tex := ImageTexture.create_from_image(parte)
	_texturas.append(tex)  # o desenho só usa a textura no fim do quadro
	t.draw_texture(tex, Vector2.ZERO)


## Escurece de cima para baixo, de `de` a `ate` (frações da altura), para o letreiro se ler em cima do céu.
func _sombra(t: Tela, de: float, ate: float, forca: float) -> void:
	var y0 := int(de * t.size.y)
	var y1 := int(ate * t.size.y)
	for y in range(y0, y1):  # uma linha por vez: faixas sobrepostas deixavam listras
		var k := float(y - y0) / float(y1 - y0 - 1)
		t.draw_rect(Rect2(0, y, t.size.x, 1), Color(0.02, 0.04, 0.05, forca * (1.0 - smoothstep(0.0, 1.0, k))))


## As medidas do letreiro com RELATÓRIO FINAL em `tam` px: [largura, altura, linha de base do FAGULHA, do título].
func _medidas(tam: float) -> Array:
	var pq := roundi(tam * 0.4)
	_marca.spacing_glyph = roundi(tam * 0.15)  # (no menu, 9 px no 24 com o título em 60)
	_titulo.spacing_glyph = maxi(1, roundi(tam * 0.033))
	var w_marca := _marca.get_string_size("FAGULHA", HORIZONTAL_ALIGNMENT_LEFT, -1, pq).x - _marca.spacing_glyph
	var w_titulo := _titulo.get_string_size("RELATÓRIO FINAL", HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam)).x
	var base_marca := _marca.get_ascent(pq) * 0.78  # (as maiúsculas não sobem até o topo da fonte)
	var base_titulo := base_marca + _marca.get_descent(pq) + tam * 0.08 + _titulo.get_ascent(int(tam)) * 0.82
	var alto := base_titulo + _titulo.get_descent(int(tam)) * 0.35
	return [maxf(w_marca, w_titulo), alto, base_marca, base_titulo, w_marca, w_titulo, pq]


func _caixa_letreiro(tam: float) -> Vector2:
	var m := _medidas(tam)
	return Vector2(m[0], m[1])


## O letreiro com o canto de cima em `onde` (ou centrado em `onde.x`), com uma sombra macia em volta.
func _letreiro(t: Tela, onde: Vector2, tam: float, centro: bool) -> void:
	var m := _medidas(tam)
	var x_marca := onde.x - (float(m[4]) * 0.5 if centro else 0.0)
	var x_titulo := onde.x - (float(m[5]) * 0.5 if centro else 0.0)
	var p_marca := Vector2(x_marca, onde.y + float(m[2]))
	var p_titulo := Vector2(x_titulo, onde.y + float(m[3]))
	var desce := Vector2(0, tam * 0.03)
	for camada: Array in [[0.24, 0.07], [0.15, 0.12], [0.07, 0.2]]:
		var grossura := int(tam * float(camada[0]))
		var sombra := Color(0.0, 0.02, 0.03, float(camada[1]))
		t.draw_string_outline(_marca, p_marca + desce, "FAGULHA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(m[6]), grossura, sombra)
		t.draw_string_outline(_titulo, p_titulo + desce, "RELATÓRIO FINAL", HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), grossura, sombra)
	t.draw_string(_marca, p_marca, "FAGULHA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(m[6]), LARANJA)
	t.draw_string(_titulo, p_titulo, "RELATÓRIO FINAL", HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), Color(1, 1, 1, 0.98))
