class_name TelaMapa
extends Control
## A tela do mapa do planeta (doc §108, a G8), aberta de dentro da visão do drone (K, ou R3 no controle). Mostra só
## o que o robô já viu (`MapaPlaneta.visto`): as jazidas com o teor, os ninhos, os lugares de pesquisa, os postos, a
## base e o lado das últimas hordas. O cursor (o mouse, ou o analógico) marca um ponto, que aparece na bússola.

const RAIO_MIN := 900.0  # m do módulo até a borda do mapa, no mínimo
const NEVOA := Color(0.02, 0.025, 0.03, 0.9)
const AZUL := Color(0.5, 0.9, 1.0)
const LARANJA := Color(1.0, 0.62, 0.3)
const VERMELHO := Color(1.0, 0.28, 0.2)
const CASA := Color(1.0, 0.82, 0.5)
const NINHO := Color(0.85, 0.48, 0.32)
const MARCA := Color(1.0, 0.92, 0.35)
const METAL := Color(0.55, 0.75, 0.95)

var jogo: Jogo
var aberto := false
var cursor := Vector3.ZERO  # o ponto apontado, no mundo
var usando_mouse := true
var _fonte: Font
var _nevoa: ImageTexture
var _nevoa_vistas := -1
var _t := 0.0
var raio_mapa := RAIO_MIN  # até o fundo do vale mais fundo da serra (doc §124)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font
	visible = false


func abrir() -> void:
	aberto = true
	visible = true
	cursor = _eu()
	_nevoa_vistas = -1
	var mundo := TerrenoTeste.mundo()
	raio_mapa = maxf(RAIO_MIN, mundo.raio_maior() + 40.0) if mundo else RAIO_MIN


func fechar() -> void:
	aberto = false
	visible = false


func marcar() -> void:
	jogo.mapa_planeta.marca = Vector3(cursor.x, 0.0, cursor.z)


func tirar_marca() -> void:
	jogo.mapa_planeta.marca = Vector3.INF


func _process(delta: float) -> void:
	if not aberto:
		return
	var d := delta / maxf(Engine.time_scale, 0.01)
	_t += d
	var mov := Input.get_vector("esquerda", "direita", "frente", "tras")
	if mov.length() > 0.2:
		usando_mouse = false
		cursor += Vector3(mov.x, 0.0, mov.y) * raio_mapa * 0.45 * d
	elif usando_mouse and DisplayServer.get_name() != "headless":
		cursor = _do_mapa(get_viewport().get_mouse_position())
	var r := Vector2(cursor.x, cursor.z)
	if r.length() > raio_mapa:
		r = r.normalized() * raio_mapa
		cursor = Vector3(r.x, 0.0, r.y)
	queue_redraw()


func _input(ev: InputEvent) -> void:
	if aberto and ev is InputEventMouseMotion:
		usando_mouse = true


# ---------------------------------------------------------------- a conta

func _area() -> Rect2:
	var lado := minf(size.x - 380.0, size.y - 150.0)
	return Rect2(Vector2(size.x * 0.5 - lado * 0.5 - 90.0, size.y * 0.5 - lado * 0.5 + 12.0), Vector2(lado, lado))


func _na_tela(p: Vector3) -> Vector2:
	var a := _area()
	return a.get_center() + Vector2(p.x, p.z) * (a.size.x * 0.5 / raio_mapa)


func _do_mapa(s: Vector2) -> Vector3:
	var a := _area()
	var v := (s - a.get_center()) / (a.size.x * 0.5 / raio_mapa)
	return Vector3(v.x, 0.0, v.y)


func _eu() -> Vector3:
	var p: Pilotagem = jogo.pilotada()
	if p:
		return p.andador.global_position
	return jogo.armadura.global_position if jogo.armadura and is_instance_valid(jogo.armadura) else Vector3.ZERO


## A névoa: uma imagem de 64 por 64, escura onde o robô não foi (refeita quando ele vê mais).
func _textura_nevoa() -> ImageTexture:
	var m := jogo.mapa_planeta
	if _nevoa and _nevoa_vistas == m.vistas:
		return _nevoa
	_nevoa_vistas = m.vistas
	var img := Image.create(MapaPlaneta.LADO, MapaPlaneta.LADO, false, Image.FORMAT_RGBA8)
	for z in MapaPlaneta.LADO:
		for x in MapaPlaneta.LADO:
			img.set_pixel(x, z, Color(0, 0, 0, 0) if m.visto[z * MapaPlaneta.LADO + x] != 0 else NEVOA)
	if _nevoa:
		_nevoa.update(img)
	else:
		_nevoa = ImageTexture.create_from_image(img)
	return _nevoa


# ---------------------------------------------------------------- o desenho

func _draw() -> void:
	if not aberto or jogo == null:
		return
	var m := jogo.mapa_planeta
	var b := jogo.base
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.02, 0.94))
	var a := _area()
	var c := a.get_center()
	var esc := a.size.x * 0.5 / raio_mapa
	# o chão do planeta e a serra
	var mundo := TerrenoTeste.mundo()
	var chao := mundo.cor_plano if mundo else Color(0.4, 0.3, 0.2)
	# a serra é o fundo; o chão de dentro vai até o pé dela, com os vales e os braços (doc §124)
	draw_circle(c, raio_mapa * esc, chao.darkened(0.62))
	var pe := PackedVector2Array()
	for i in 240:
		var dir := Vector2.from_angle(i * TAU / 240.0)
		pe.append(c + dir * (mundo.raio_serra(dir.x, dir.y) if mundo else Mundo.SERRA_R) * esc)
	Desenho2D.poligono(self, pe, chao.darkened(0.35))
	pe.append(pe[0])
	draw_polyline(pe, chao.darkened(0.75), 3.0, true)
	draw_arc(c, Num.TERRITORIO * esc, 0.0, TAU, 64, Color(AZUL, 0.35), 1.5, true)
	# a névoa do que o robô não viu (e, fora do quadrado do mapa, a névoa sempre)
	var total := MapaPlaneta.LADO * MapaPlaneta.CELULA * esc
	var q := Rect2(c - Vector2(total, total) * 0.5, Vector2(total, total))
	draw_texture_rect(_textura_nevoa(), q, false)
	if not q.encloses(a):
		draw_rect(Rect2(a.position, Vector2(a.size.x, q.position.y - a.position.y)), NEVOA)
		draw_rect(Rect2(Vector2(a.position.x, q.end.y), Vector2(a.size.x, a.end.y - q.end.y)), NEVOA)
		draw_rect(Rect2(Vector2(a.position.x, q.position.y), Vector2(q.position.x - a.position.x, q.size.y)), NEVOA)
		draw_rect(Rect2(Vector2(q.end.x, q.position.y), Vector2(a.end.x - q.end.x, q.size.y)), NEVOA)
	draw_arc(c, raio_mapa * esc, 0.0, TAU, 96, Color(1, 1, 1, 0.25), 1.5, true)
	# as jazidas (com o teor, doc §72)
	for j: Dictionary in b.jazidas:
		var p: Vector3 = j["pos"]
		if not m.viu(p):
			continue
		var s := _na_tela(p)
		var vazia := int(j["estoque"]) <= 0
		Icones.recurso(self, "metal", s, 6.0, Color(METAL, 0.35 if vazia else 0.95))
		var teor := float(j.get("teor", 1.0))
		if teor > 1.01 and not vazia:
			_texto(s + Vector2(8, 5), "×%s" % String.num(teor, 1), 14, Color(METAL, 0.9))
	# os lugares de pesquisa
	var lidos := jogo.partida.pesquisa.lugares
	for l: Dictionary in jogo.planeta.lugares:
		var p: Vector3 = l["pos"]
		if not m.viu(p):
			continue
		var s := _na_tela(p)
		var lido := lidos.has(int(l["id"]))
		var cor := Color(AZUL, 0.35) if lido else AZUL
		Desenho2D.poligono(self, PackedVector2Array([s + Vector2(0, -7), s + Vector2(5, 0), s + Vector2(0, 7), s + Vector2(-5, 0)]), cor)
	# os ninhos
	var ns: Ninhos = jogo.ninhos
	if ns:
		for k in ns.lista.size():
			var p := ns.pos(k)
			if not m.viu(p):
				continue
			var s := _na_tela(p)
			if ns.morto(k):
				draw_line(s + Vector2(-6, -6), s + Vector2(6, 6), Color(NINHO, 0.5), 2.0, true)
				draw_line(s + Vector2(-6, 6), s + Vector2(6, -6), Color(NINHO, 0.5), 2.0, true)
			else:
				_ninho(s, NINHO)
	# os postos e o módulo
	for po in b.postos():
		if is_instance_valid(po) and not po.caido:
			var s := _na_tela(po.centro())
			draw_rect(Rect2(s - Vector2(6, 6), Vector2(12, 12)), CASA, false, 2.0)
	if is_instance_valid(b.modulo):
		var s := _na_tela(b.modulo.centro())
		draw_circle(s, 7.0, CASA)
		draw_circle(s, 3.0, Color(0.1, 0.08, 0.05))
	# as últimas hordas: setas na borda, da mais nova (forte) à mais velha (fraca)
	for i in m.hordas.size():
		var ang: float = m.hordas[i]
		var forca := float(i + 1) / m.hordas.size()
		var dir := Vector2(cos(ang), sin(ang))
		var ponta := c + dir * (raio_mapa * esc - 14.0)
		var lado := Vector2(-dir.y, dir.x)
		Desenho2D.poligono(self, PackedVector2Array([ponta - dir * 4.0, ponta + dir * 16.0 + lado * 9.0, ponta + dir * 16.0 - lado * 9.0]), Color(VERMELHO, 0.35 + 0.6 * forca))
		if i == m.hordas.size() - 1:
			_texto(ponta - dir * 30.0 - Vector2(30, -4), "última horda", 14, Color(VERMELHO, 0.9))
	# a marca
	if m.marca.is_finite():
		_pino(_na_tela(m.marca), MARCA)
	# o robô (ou a máquina), com o rumo da câmera do robô
	var eu := _eu()
	var se := _na_tela(eu)
	var rumo := 0.0
	var cam: Camera3D = jogo.camera.cam if jogo.camera else null
	if cam:
		var fr := -cam.global_basis.z
		rumo = atan2(fr.z, fr.x)
	var dr := Vector2(cos(rumo), sin(rumo))
	var lr := Vector2(-dr.y, dr.x)
	Desenho2D.poligono(self, PackedVector2Array([se + dr * 10.0, se - dr * 6.0 + lr * 7.0, se - dr * 3.0, se - dr * 6.0 - lr * 7.0]), Color(1, 1, 1, 0.95))
	# o cursor, a distância e o que está embaixo dele
	var sc := _na_tela(cursor)
	draw_arc(sc, 11.0, 0.0, TAU, 24, Color(1, 1, 1, 0.9), 1.5, true)
	draw_line(sc + Vector2(-16, 0), sc + Vector2(-6, 0), Color(1, 1, 1, 0.9), 1.5)
	draw_line(sc + Vector2(6, 0), sc + Vector2(16, 0), Color(1, 1, 1, 0.9), 1.5)
	draw_line(sc + Vector2(0, -16), sc + Vector2(0, -6), Color(1, 1, 1, 0.9), 1.5)
	draw_line(sc + Vector2(0, 6), sc + Vector2(0, 16), Color(1, 1, 1, 0.9), 1.5)
	var dist := Vector2(cursor.x - eu.x, cursor.z - eu.z).length()
	var info := _o_que_ha(cursor, 14.0 / esc)
	_texto(sc + Vector2(18, -8), "%d m do robô" % roundi(dist) + ("" if info == "" else " · " + info), 16, Color(1, 1, 1, 0.95))
	# o título, a legenda e os botões
	var titulo := "MAPA DE %s" % (mundo.nome.to_upper() if mundo else "PLANETA")
	_texto(Vector2(a.position.x, a.position.y - 22.0), titulo, 22, LARANJA)
	var wt := _fonte.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_texto(Vector2(a.position.x + wt + 16.0, a.position.y - 22.0), "só o que o robô já viu", 16, Color(1, 1, 1, 0.7))
	# o norte (o -Z do mundo, o mesmo da bússola) fica em cima
	_texto(c + Vector2(-6.0, -raio_mapa * esc + 22.0), "N", 18, Color(1, 1, 1, 0.8))
	_legenda(Vector2(a.end.x + 30.0, a.position.y + 10.0))
	var botoes := "✕ marca um ponto (vai para a bússola) · □ tira a marca · ○ ou R3 volta ao drone" if Botoes.controle \
		else "clique marca um ponto (vai para a bússola) · botão direito tira a marca · K ou Esc volta ao drone"
	_texto(Vector2(size.x * 0.5 - _fonte.get_string_size(botoes, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5, size.y - 22.0), botoes, 16, Color(1, 1, 1, 0.85))


## O que há perto do ponto `p` (a `raio` m), para a linha do cursor.
func _o_que_ha(p: Vector3, raio: float) -> String:
	var m := jogo.mapa_planeta
	var b := jogo.base
	if is_instance_valid(b.modulo) and _perto(b.modulo.centro(), p, raio):
		return "o módulo"
	for po in b.postos():
		if is_instance_valid(po) and _perto(po.centro(), p, raio):
			return "o posto avançado"
	if m.marca.is_finite() and _perto(m.marca, p, raio):
		return "a marca"
	var ns: Ninhos = jogo.ninhos
	if ns:
		for k in ns.lista.size():
			if m.viu(ns.pos(k)) and _perto(ns.pos(k), p, raio):
				return "ninho destruído" if ns.morto(k) else "um ninho"
	for l: Dictionary in jogo.planeta.lugares:
		if m.viu(l["pos"]) and _perto(l["pos"], p, raio):
			return "%s%s" % [l["nome"], " (estudado)" if jogo.partida.pesquisa.lugares.has(int(l["id"])) else ""]
	for j: Dictionary in b.jazidas:
		if m.viu(j["pos"]) and _perto(j["pos"], p, raio):
			var teor := float(j.get("teor", 1.0))
			return "jazida: %d de metal%s" % [int(j["estoque"]), "" if teor < 1.01 else " · rende ×%s" % String.num(teor, 1)]
	if not m.viu(p):
		return "não visto"
	return ""


static func _perto(a: Vector3, b: Vector3, r: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() <= r


func _legenda(p: Vector2) -> void:
	var y := p.y
	_texto(Vector2(p.x, y), "LEGENDA", 16, Color(AZUL, 0.85))
	y += 28.0
	for item: Array in [["robo", "o robô e para onde olha"], ["modulo", "o módulo"], ["posto", "posto avançado"], ["metal", "jazida (×: rende mais)"],
			["lugar", "lugar de pesquisa"], ["ninho", "ninho"], ["horda", "lado das últimas hordas"], ["marca", "a sua marca"]]:
		var s := Vector2(p.x + 8.0, y - 6.0)
		match String(item[0]):
			"robo":
				Desenho2D.poligono(self, PackedVector2Array([s + Vector2(10, 0), s + Vector2(-6, 7), s + Vector2(-3, 0), s + Vector2(-6, -7)]), Color(1, 1, 1, 0.95))
			"modulo":
				draw_circle(s, 7.0, CASA)
				draw_circle(s, 3.0, Color(0.1, 0.08, 0.05))
			"posto":
				draw_rect(Rect2(s - Vector2(6, 6), Vector2(12, 12)), CASA, false, 2.0)
			"metal":
				Icones.recurso(self, "metal", s, 6.0, METAL)
			"lugar":
				Desenho2D.poligono(self, PackedVector2Array([s + Vector2(0, -7), s + Vector2(5, 0), s + Vector2(0, 7), s + Vector2(-5, 0)]), AZUL)
			"ninho":
				_ninho(s, NINHO)
			"horda":
				Desenho2D.poligono(self, PackedVector2Array([s + Vector2(8, 0), s + Vector2(-8, 8), s + Vector2(-8, -8)]), VERMELHO)
			"marca":
				_pino(s + Vector2(0, 6), MARCA)
		_texto(Vector2(p.x + 26.0, y), String(item[1]), 16, Color(1, 1, 1, 0.85))
		y += 26.0


func _ninho(s: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		var ang := PI + PI * i / 8.0
		pts.append(s + Vector2(cos(ang) * 8.0, sin(ang) * 6.0 + 3.0))
	Desenho2D.poligono(self, pts, cor)
	draw_circle(s + Vector2(0, 0.5), 2.4, Color(0.06, 0.02, 0.02))


## O pino da marca: a cabeça redonda e a ponta embaixo, no ponto.
static func desenhar_pino(ci: CanvasItem, s: Vector2, cor: Color) -> void:
	Desenho2D.poligono(ci, PackedVector2Array([s, s + Vector2(-5, -9), s + Vector2(5, -9)]), cor)
	ci.draw_circle(s + Vector2(0, -12), 6.0, cor)
	ci.draw_circle(s + Vector2(0, -12), 2.2, Color(0.1, 0.08, 0.02))


func _pino(s: Vector2, cor: Color) -> void:
	desenhar_pino(self, s, cor)


func _texto(p: Vector2, t: String, tam: int, cor: Color) -> void:
	draw_string_outline(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.7 * cor.a))
	draw_string(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
