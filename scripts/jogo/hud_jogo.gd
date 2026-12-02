class_name HudJogo
extends Control
## A tela da partida (Etapa 1, doc §17): a fase e o relógio no alto, o metal e os coletores à esquerda, a vida
## do módulo à direita, a do robô embaixo à esquerda, a seta para o lado da horda, as notícias da base, o
## vermelho da mordida e a tela da derrota. A mira, o calor e a arma continuam com o `HudTeste`.

const LARANJA := Color(1.0, 0.62, 0.3)
const AZUL := Color(0.5, 0.9, 1.0)
const VERMELHO := Color(1.0, 0.28, 0.2)
const VERDE := Color(0.55, 1.0, 0.6)
const SOMBRA := Color(0, 0, 0, 0.55)

var jogo: Node  # o Jogo
var _fonte: Font
var _noticias: Array = []  # [título, linha de baixo, tempo que falta]
var _flash := 0.0
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font


## Uma notícia da base ("muro caiu", "coletor C-3 pego"): fica 7 s na lista da esquerda.
func noticia(titulo: String, sub := "") -> void:
	_noticias.push_front([titulo, sub, 7.0])
	if _noticias.size() > 5:
		_noticias.resize(5)


## O robô levou `dano`: a borda da tela pisca vermelha.
func mordida(dano: float) -> void:
	_flash = minf(1.0, _flash + dano * 0.12)


func _process(delta: float) -> void:
	var d := delta / maxf(Engine.time_scale, 0.01)  # a tela anda no tempo de verdade (a vista do drone o desacelera)
	_t += d
	_flash = maxf(0.0, _flash - d * 1.6)
	for n: Array in _noticias:
		n[2] = float(n[2]) - d
	_noticias = _noticias.filter(func(n: Array) -> bool: return float(n[2]) > 0.0)
	queue_redraw()


func _texto(p: Vector2, t: String, tam: int, cor: Color, meio := false, direita := false) -> void:
	var w := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	if meio:
		p.x -= w * 0.5
	elif direita:
		p.x -= w
	draw_string_outline(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.65 * cor.a))
	draw_string(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


## Texto com as imagens dos botões (`{acao}`), centrado em `x`.
func _botoes(x: float, y: float, t: String, tam: int, cor: Color) -> void:
	var w := Botoes.largura(t, _fonte, tam)
	Botoes.desenhar(self, _fonte, Vector2(x - w * 0.5, y), t, tam, cor)


static func relogio(s: float) -> String:
	var n := maxi(0, ceili(s))
	return "%d:%02d" % [n / 60, n % 60]


func _draw() -> void:
	var partida: Partida = jogo.get("partida")
	if partida == null:
		return
	var drone: VistaDrone = jogo.get("drone")
	var no_drone := drone != null and drone.ativa
	_mordida_borda()
	if partida.fase == Partida.Fase.AVISO:
		_borda_aviso()
	_topo(partida)
	_esquerda(partida)
	_modulo()
	if not no_drone:
		_robo()
		_grudados()
	if partida.fase == Partida.Fase.AVISO or partida.fase == Partida.Fase.HORDA:
		_seta(partida)
	_lista_noticias()
	if bool(jogo.get("morto")) and partida.fase != Partida.Fase.FIM:
		_corpo_novo()
	if partida.fase == Partida.Fase.FIM:
		_derrota(partida)


# ---------------------------------------------------------------- o alto

func _topo(partida: Partida) -> void:
	var x := size.x * 0.5
	var titulo := ""
	var sub := ""
	var cor := Color(1, 1, 1, 0.95)
	match partida.fase:
		Partida.Fase.CALMA:
			var passou := partida.ultima_calma - partida.tempo
			if partida.ciclo > 0 and passou < Num.RESCALDO:
				titulo = "RESCALDO · horda %d vencida" % partida.ciclo
				sub = "%d insetos mortos · a calma segue: %s" % [partida.horda_mortos, relogio(partida.tempo)]
				cor = VERDE
			else:
				titulo = "CALMA · %s" % relogio(partida.tempo)
				sub = "ciclo %d · a próxima horda tem uns %d insetos" % [partida.ciclo + 1, _proxima(partida)]
		Partida.Fase.AVISO:
			titulo = "SIRENE · HORDA EM %s" % relogio(partida.tempo)
			sub = "vem do %s · %d insetos" % [partida.nome_lado(), _proxima(partida)]
			var pulso := 0.5 + 0.5 * sin(_t * TAU * 1.5)
			cor = LARANJA.lerp(VERMELHO, pulso)
		Partida.Fase.HORDA:
			titulo = "HORDA %d · restam %d" % [partida.ciclo + 1, partida.restam()]
			sub = "pelo %s · %d mortos · %s" % [partida.nome_lado(), partida.horda_mortos, relogio(partida.tempo)]
			cor = VERMELHO
		Partida.Fase.FIM:
			return
	_texto(Vector2(x, 38.0), titulo, 26, cor, true)
	_texto(Vector2(x, 62.0), sub, 15, Color(1, 1, 1, 0.8), true)


func _proxima(partida: Partida) -> int:
	var m := Num.mistura(partida.ciclo)
	return m[0] + m[1] + m[2]


## Em cima, à esquerda: o metal (com a reserva de um corpo novo), os coletores e as obras.
func _esquerda(partida: Partida) -> void:
	var base: Base = jogo.get("base")
	var y := 40.0
	var abaixo := partida.metal < Num.CORPO_CUSTO
	_texto(Vector2(24, y), "METAL %d" % partida.metal, 26, LARANJA if abaixo else AZUL)
	y += 22.0
	if abaixo:
		_texto(Vector2(24, y), "abaixo de %d: sem metal para um corpo novo" % Num.CORPO_CUSTO, 13, LARANJA)
	else:
		_texto(Vector2(24, y), "um corpo novo custa %d" % Num.CORPO_CUSTO, 13, Color(1, 1, 1, 0.55))
	if base == null:
		return
	y += 26.0
	var fora := base.coletores_fora().size()
	var vivos := base.coletores_vivos()
	var t := "coletores %d/%d fora" % [fora, vivos]
	if base.fila_coletores > 0:
		t += " · %d na impressora" % base.fila_coletores
	_texto(Vector2(24, y), t, 16, Color(1, 1, 1, 0.9))
	y += 18.0
	_texto(Vector2(24, y), "voltam na sirene" if base.recolher_na_sirene else "a aposta: trabalham até a horda sair", 13, Color(1, 1, 1, 0.55) if base.recolher_na_sirene else LARANJA)
	var obras := 0
	for p in base.obras:
		if is_instance_valid(p) and not p.pronto:
			obras += 1
	if obras > 0:
		y += 20.0
		_texto(Vector2(24, y), "drone: %d obra%s na fila" % [obras, "" if obras == 1 else "s"], 14, AZUL)


## Em cima, à direita: a vida do módulo.
func _modulo() -> void:
	var base: Base = jogo.get("base")
	if base == null:
		return
	var q := 0.0
	if is_instance_valid(base.modulo) and not base.modulo.caido:
		q = clampf(base.modulo.vida / base.modulo.vida_max, 0.0, 1.0)
	var larg := 240.0
	var r := Rect2(Vector2(size.x - larg - 24.0, 46.0), Vector2(larg, 12.0))
	_texto(Vector2(size.x - 24.0, 38.0), "MÓDULO %d%%" % roundi(q * 100.0), 18, Color(1, 1, 1, 0.92), false, true)
	draw_rect(r.grow(2.0), SOMBRA)
	var cor := VERDE.lerp(LARANJA, smoothstep(0.6, 0.35, q)).lerp(VERMELHO, smoothstep(0.35, 0.15, q))
	if q < 0.3 and fmod(_t, 0.6) < 0.3:
		cor = cor.darkened(0.4)
	draw_rect(Rect2(r.position, Vector2(larg * q, r.size.y)), cor)


## Embaixo, à esquerda: a vida do robô e o botão da visão do drone.
func _robo() -> void:
	var vida := float(jogo.get("vida"))
	var q := clampf(vida / Num.ROBO_VIDA, 0.0, 1.0)
	var larg := 220.0
	var r := Rect2(Vector2(24.0, size.y - 52.0), Vector2(larg, 10.0))
	_texto(Vector2(24.0, size.y - 60.0), "CORPO %d" % ceili(vida), 16, Color(1, 1, 1, 0.9))
	draw_rect(r.grow(2.0), SOMBRA)
	var cor := Color(0.85, 0.95, 1.0).lerp(VERMELHO, smoothstep(0.5, 0.2, q))
	draw_rect(Rect2(r.position, Vector2(larg * q, r.size.y)), cor)
	Botoes.desenhar(self, _fonte, Vector2(24.0, size.y - 18.0), "{drone} visão do drone", 14, Color(1, 1, 1, 0.75))


## Saltadores grudados no robô: o aviso de que a esquiva os joga longe (doc §12.1).
func _grudados() -> void:
	var enxame: EnxameNo = jogo.get("enxame")
	if enxame == null or enxame.sim == null:
		return
	var n: int = enxame.sim.presos(0)
	if n <= 0:
		return
	var cor := VERMELHO if fmod(_t, 0.5) < 0.25 else LARANJA
	_botoes(size.x * 0.5, size.y * 0.66, "%d grudado%s · {soltar} sacode" % [n, "" if n == 1 else "s"], 20, cor)


## A seta na roda em volta da mira, apontando para o lado de onde a horda vem.
func _seta(partida: Partida) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var para := partida.saida() - cam.global_position
	var frente := -cam.global_basis.z
	frente.y = 0.0
	var lado := cam.global_basis.x
	lado.y = 0.0
	if frente.length() < 0.01:
		frente = -cam.global_basis.y  # a câmera olhando reto para baixo
		frente.y = 0.0
	var a := atan2(para.dot(lado.normalized()), para.dot(frente.normalized()))
	var dir := Vector2(sin(a), -cos(a))
	var c := size * 0.5
	var raio := minf(size.x, size.y) * 0.36
	var ponta := c + dir * raio
	var cor := VERMELHO if partida.fase == Partida.Fase.HORDA else LARANJA
	cor.a = 0.65 + 0.35 * sin(_t * TAU * 1.5) if partida.fase == Partida.Fase.AVISO else 0.85
	var perp := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([ponta + dir * 18.0, ponta + perp * 14.0, ponta - perp * 14.0]), cor)
	_texto(ponta - dir * 22.0 + Vector2(0, 5), "horda", 13, cor, true)


# ---------------------------------------------------------------- avisos

func _lista_noticias() -> void:
	var y := 190.0
	for n: Array in _noticias:
		var a := clampf(float(n[2]), 0.0, 1.0)
		_texto(Vector2(24, y), String(n[0]), 17, Color(LARANJA, a))
		y += 18.0
		if String(n[1]) != "":
			_texto(Vector2(24, y), String(n[1]), 13, Color(1, 1, 1, 0.75 * a))
			y += 16.0
		y += 8.0


func _mordida_borda() -> void:
	if _flash <= 0.01:
		return
	var a := _flash * 0.45
	for k in 6:
		var g := 14.0 * k
		var cor := Color(0.9, 0.05, 0.02, a * (1.0 - k / 6.0))
		draw_rect(Rect2(Vector2(g, g), size - Vector2(g, g) * 2.0), cor, false, 14.0)


## No aviso, a borda pulsa laranja: a sirene está tocando.
func _borda_aviso() -> void:
	var pulso := 0.5 + 0.5 * sin(_t * TAU * 1.5)
	draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color(1.0, 0.45, 0.1, 0.12 + 0.18 * pulso), false, 8.0)


func _corpo_novo() -> void:
	var falta := float(jogo.get("morto_t"))
	_texto(Vector2(size.x * 0.5, size.y * 0.42), "CORPO DESTRUÍDO", 34, VERMELHO, true)
	_texto(Vector2(size.x * 0.5, size.y * 0.42 + 30.0), "o módulo imprime outro em %d s (%d de metal)" % [ceili(falta), Num.CORPO_CUSTO], 17, Color(1, 1, 1, 0.85), true)


func _derrota(partida: Partida) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.02, 0.72))
	var y := size.y * 0.38
	_texto(Vector2(size.x * 0.5, y), "SINAL PERDIDO", 44, VERMELHO, true)
	_texto(Vector2(size.x * 0.5, y + 40.0), partida.motivo, 20, Color(1, 1, 1, 0.9), true)
	_texto(Vector2(size.x * 0.5, y + 70.0), "a base aguentou %d horda%s" % [partida.ciclo, "" if partida.ciclo == 1 else "s"], 16, Color(1, 1, 1, 0.7), true)
	_botoes(size.x * 0.5, y + 120.0, "{pular} tenta de novo do começo da última calma", 18, Color(1, 1, 1, 0.95))
