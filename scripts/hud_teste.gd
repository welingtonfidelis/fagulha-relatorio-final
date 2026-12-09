class_name HudTeste
extends Control
## A tela mínima por baixo da `HudJogo`: a mira no meio, o aviso curto no alto e, com o F3, o fps e um bloco de
## texto livre que outro código preenche. Os desenhos da mira e do aviso seguem os do `Hud` do Fagulha.
##
## Bloco livre: `HudTeste.linhas["vivos"] = "vivos: 12034"`. Cada chave é uma linha, na ordem em que entrou;
## apagar a chave tira a linha. Serve para o enxame mostrar vivos, ms do tick etc.

static var linhas := {}  # nome -> texto
static var canto := true  # o fps e o bloco livre no alto à esquerda (no jogo, só com o F3)
static var canto_y := 26.0  # a linha do fps (no jogo, abaixo da experiência e dos avisos: o `Medidor`)
static var aviso_y := 90.0  # a altura do aviso no alto (a partida o desce para baixo da bússola)
static var mira_ponto := false  # a mira só com o ponto (a sonda: os arcos em volta são da `HudJogo`, VISUAL-HUD §7)
static var mira_some := false  # sem mira (o menu da sonda, a tela do fim)
static var sem_mira := false  # sem mira nenhuma, nem os arcos (`--sem-mira`: os fundos da folha das miras, §194)
## A cruz aberta da sonda (relatório §195, o caminho A de tools/rascunhos_mira.py), com `mira_ponto`: quem pilota diz
## se o meio da tela está num inseto (`mira_alvo`: os traços fecham e ficam laranja) e quando foi o último acerto
## (`mira_acerto`, em ms: um X pisca).
static var mira_alvo := false
static var mira_acerto := -100000
static var mira_teste := ""  # "alvo" ou "acerto": o bot das fotos põe a cruz nesse estado
const CRUZ_VAO := Vector2(5.5, 3.5)  # do meio ao começo de cada traço: solto e sobre o inseto
const CRUZ_TRACO := Vector2(7.5, 6.5)
const CRUZ_FECHA := 10.0  # por segundo
const ACERTO_T := 0.2  # s do X
var _fecha := 0.0
var _antes_us := 0

var _fonte: Font
var _aviso := ""
var _aviso_sub := ""
var _aviso_t := 0.0
var _fps_t := 0.0
var _fps := 0.0

const BRANCO := Color(1, 1, 1)
const LARANJA := Color(1.0, 0.62, 0.3)
## O menor texto da tela do jogo (doc §100, a G1): 16 px (com o tamanho da D1 por cima), e o texto parado com pelo
## menos 80% de opacidade.
const TEXTO_MIN := 16
const ALFA_MIN := 0.8


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font


## Um aviso curto no alto da tela (o corpo destruído, o estudo transmitido, a horda chegando).
func avisar(titulo: String, sub := "") -> void:
	_aviso = titulo
	_aviso_sub = sub
	_aviso_t = 2.6


func _process(delta: float) -> void:
	_aviso_t = maxf(0.0, _aviso_t - delta)
	# (no tempo de verdade: a roda das armas e o tranco das mortes desaceleram o jogo, não a tela)
	var agora := Time.get_ticks_usec()
	var real := clampf((agora - _antes_us) / 1e6, 0.0, 0.1)
	_antes_us = agora
	_fecha = move_toward(_fecha, 1.0 if mira_alvo else 0.0, CRUZ_FECHA * real)
	if mira_teste != "":
		_fecha = 1.0  # (a foto do bot: o estado inteiro, sem esperar a animação)
	# o fps muda de número duas vezes por segundo, para dar para ler
	_fps_t -= delta
	if _fps_t <= 0.0:
		_fps_t = 0.5
		_fps = Performance.get_monitor(Performance.TIME_FPS)
	queue_redraw()


func _texto(p: Vector2, t: String, tam: int, cor: Color) -> void:
	draw_string_outline(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.65 * cor.a))
	draw_string(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _draw() -> void:
	_desenhar_canto()
	_desenhar_mira(size * 0.5)
	_desenhar_aviso()


## Em cima, à esquerda: o fps e o bloco livre.
func _desenhar_canto() -> void:
	if not canto:
		return
	var y := canto_y
	if not linhas.is_empty():
		var w := 0.0
		for k in linhas:
			w = maxf(w, _fonte.get_string_size(String(linhas[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, TEXTO_MIN).x)
		draw_rect(Rect2(8, y - 20.0, w + 18.0, 20.0 * (linhas.size() + 1) + 10.0), Color(0, 0, 0, 0.55))
	var ms := 1000.0 / maxf(1.0, _fps)
	_texto(Vector2(16, y), "%d fps · %.1f ms" % [roundi(_fps), ms], 16, BRANCO)
	y += 20.0
	for k in linhas:
		_texto(Vector2(16, y), String(linhas[k]), TEXTO_MIN, Color(0.75, 0.95, 0.9))
		y += 20.0


## A mira: um anel com ponto (ou só o ponto).
func _desenhar_mira(c: Vector2) -> void:
	if mira_some or sem_mira:
		return
	if mira_ponto:
		_desenhar_cruz(c)
		return
	draw_arc(c, 11.0, 0.0, TAU, 32, Color(0, 0, 0, 0.45), 4.5, true)
	draw_circle(c, 3.2, Color(0, 0, 0, 0.5))
	draw_circle(c, 2.0, Color(1, 1, 1, 0.9))
	draw_arc(c, 11.0, 0.0, TAU, 32, Color(1, 1, 1, 0.7), 1.5, true)


## A cruz aberta (relatório §195): quatro traços com o meio livre e o ponto, cada um com a borda escura (o que se lê
## no chão claro e no escuro). Sobre o inseto eles fecham e ficam laranja; no acerto, um X branco pisca por fora.
func _desenhar_cruz(c: Vector2) -> void:
	var cor := Color(0.957, 0.945, 0.918).lerp(LARANJA, _fecha)
	var sombra := Color(0, 0, 0, 0.55)
	var vao := lerpf(CRUZ_VAO.x, CRUZ_VAO.y, _fecha)
	var fim := vao + lerpf(CRUZ_TRACO.x, CRUZ_TRACO.y, _fecha)
	for k in 4:
		var d := Vector2.from_angle(k * PI * 0.5)
		draw_line(c + d * (vao - 1.2), c + d * (fim + 1.2), sombra, 4.8, true)
	for k in 4:
		var d := Vector2.from_angle(k * PI * 0.5)
		draw_line(c + d * vao, c + d * fim, cor, 2.2, true)
	draw_circle(c, 3.3, sombra)
	draw_circle(c, 1.8, cor)
	var t := (Time.get_ticks_msec() - mira_acerto) / 1000.0
	if t >= 0.0 and t < ACERTO_T:
		var a := 1.0 - t / ACERTO_T
		for k in 4:
			var d := Vector2.from_angle(PI * 0.25 + k * PI * 0.5)
			draw_line(c + d * 9.0, c + d * 18.0, Color(0, 0, 0, 0.55 * a), 4.6, true)
			draw_line(c + d * 10.0, c + d * 17.0, Color(1, 1, 1, a), 2.0, true)


## Marquinhas de munição (doc §103): `n` cheias de `maximo`, terminando em `x_fim` (a direita), com a base em `y`.
## Acima de 12, em duas fileiras. Devolve o x onde começaram.
static func marcas(c: CanvasItem, x_fim: float, y: float, n: int, maximo: int, cor: Color) -> float:
	var fileiras := 2 if maximo > 12 else 1
	var por := ceili(float(maximo) / fileiras)
	var larg := 4.0
	var passo := 6.0
	var alto := 10.0 if fileiras == 1 else 6.0
	var x0 := x_fim - por * passo + (passo - larg)
	for i in maximo:
		var col := i % por
		var lin := i / por
		var r := Rect2(x0 + col * passo, y - alto - (fileiras - 1 - lin) * (alto + 2.0), larg, alto)
		if i < n:
			c.draw_rect(r, cor)
		else:
			c.draw_rect(r, Color(cor, 0.3), false, 1.0)
	return x0


func _desenhar_aviso() -> void:
	if _aviso_t <= 0.0 or _aviso == "":
		return
	var a := clampf(_aviso_t / 0.5, 0.0, 1.0)
	var w := _fonte.get_string_size(_aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_texto(Vector2(size.x * 0.5 - w * 0.5, aviso_y), _aviso, 24, Color(LARANJA, a))
	if _aviso_sub != "":
		var ws := _fonte.get_string_size(_aviso_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		_texto(Vector2(size.x * 0.5 - ws * 0.5, aviso_y + 25.0), _aviso_sub, 17, Color(1, 1, 1, 0.85 * a))
