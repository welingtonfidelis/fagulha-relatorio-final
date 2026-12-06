class_name HudTeste
extends Control
## A tela mínima da cena de teste (o `hud.gd` do Fagulha ficou lá: é preso à ilha). Mostra a mira, o calor do
## motor, a arma em uso com a munição, o fps e um bloco de texto livre que outro código preenche.
## Os desenhos da mira, das travas, da munição e do calor seguem os do `Hud` do Fagulha.
##
## Bloco livre: `HudTeste.linhas["vivos"] = "vivos: 12034"`. Cada chave é uma linha, na ordem em que entrou;
## apagar a chave tira a linha. Serve para o enxame mostrar vivos, ms do tick etc.

static var linhas := {}  # nome -> texto
static var limpa := false  # apreciando a vista (a câmera avisa): a tela some
static var canto := true  # o fps, o estado e o bloco livre no alto à esquerda (no jogo, só com o F3)
static var so_mira := false  # pilotando o andador (doc §50): só a mira e o aviso; a arma e o motor são do robô

var alvo: Armadura
var tiro: Tiro  # para o colchete da mira assistida, os losangos dos mísseis, a carga e a rajada
var _fonte: Font
static var aviso_y := 90.0  # a altura do aviso no alto (a partida o desce para baixo da bússola)
var _aviso := ""
var _aviso_sub := ""
var _aviso_t := 0.0
var _fps_t := 0.0
var _fps := 0.0

const BRANCO := Color(1, 1, 1)
const LARANJA := Color(1.0, 0.62, 0.3)
const SOMBRA := Color(0, 0, 0, 0.55)
## O menor texto da tela do jogo (doc §100, a G1): 16 px (com o tamanho da D1 por cima), e o texto parado com pelo
## menos 80% de opacidade.
const TEXTO_MIN := 16
const ALFA_MIN := 0.8


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font


## Um aviso curto no alto da tela (a roda de armas e o tiro usam: arma trocada, sem munição).
func avisar(titulo: String, sub := "") -> void:
	_aviso = titulo
	_aviso_sub = sub
	_aviso_t = 2.6


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 0.0 if limpa else 1.0, delta * 2.5)
	_aviso_t = maxf(0.0, _aviso_t - delta)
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
	if alvo == null:
		return
	var c := size * 0.5
	var cam := get_viewport().get_camera_3d()
	_desenhar_mira(c)
	if so_mira:
		_desenhar_aviso()
		return
	_desenhar_travas(cam)
	_desenhar_municao(c)
	_desenhar_calor()
	_desenhar_arma()
	_desenhar_aviso()


## Em cima, à esquerda: o fps, o estado do robô e o bloco livre.
func _desenhar_canto() -> void:
	if not canto:
		return
	var y := 26.0
	var ms := 1000.0 / maxf(1.0, _fps)
	_texto(Vector2(16, y), "%d fps · %.1f ms" % [roundi(_fps), ms], 16, BRANCO)
	y += 20.0
	if alvo:
		_texto(Vector2(16, y), "%s · calor %d%% · %.1f m/s" % [alvo.nome_estado(), roundi(alvo.calor), alvo.velocity.length()], TEXTO_MIN, Color(1, 1, 1, 0.85))
		y += 20.0
	for k in linhas:
		_texto(Vector2(16, y), String(linhas[k]), TEXTO_MIN, Color(0.75, 0.95, 0.9))
		y += 20.0


## A mira: um anel com ponto parado; uma cruz com a distância mirando.
func _desenhar_mira(c: Vector2) -> void:
	if alvo.mirando_agora():
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + d * 6.0, c + d * 17.0, SOMBRA, 5.0, true)
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + d * 7.0, c + d * 16.0, Color(1, 1, 1, 0.9), 2.0, true)
		if alvo.alvo_mira_ok:
			var txt := "%d m" % roundi(alvo.global_position.distance_to(alvo.alvo_mira))
			var w := _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXTO_MIN).x
			_texto(c + Vector2(-w * 0.5, 38), txt, TEXTO_MIN, Color(1, 1, 1, 0.85))
	else:
		draw_arc(c, 11.0, 0.0, TAU, 32, Color(0, 0, 0, 0.45), 4.5, true)
		draw_circle(c, 3.2, Color(0, 0, 0, 0.5))
		draw_circle(c, 2.0, Color(1, 1, 1, 0.9))
		draw_arc(c, 11.0, 0.0, TAU, 32, Color(1, 1, 1, 0.7), 1.5, true)
	# o canhão carregando: um anel em volta da mira
	if tiro and tiro.carga > 0.0:
		draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * tiro.carga, 40, LARANJA if tiro.carga < 1.0 else BRANCO, 4.0, true)


## A máquina travada pela mira assistida (quatro cantos) e as travadas pelos mísseis (losangos numerados).
func _desenhar_travas(cam: Camera3D) -> void:
	if tiro == null or cam == null:
		return
	if alvo.mirando_agora() and tiro.travado and is_instance_valid(tiro.travado):
		var pt: Vector3 = tiro.travado.call("ponto_de_trava")
		if pt.is_finite() and not cam.is_position_behind(pt):
			var t2 := cam.unproject_position(pt)
			var lado := clampf(900.0 / maxf(4.0, cam.global_position.distance_to(pt)), 16.0, 60.0)
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					var canto := t2 + Vector2(sx, sy) * lado
					draw_line(canto, canto - Vector2(sx * lado * 0.45, 0), LARANJA, 2.5, true)
					draw_line(canto, canto - Vector2(0, sy * lado * 0.45), LARANJA, 2.5, true)
	var k := 0
	for t in tiro.travas:
		k += 1
		if not is_instance_valid(t):
			continue
		var p: Vector3 = t.call("ponto_de_trava")
		if not p.is_finite() or cam.is_position_behind(p):
			continue
		var q := cam.unproject_position(p)
		var l := clampf(700.0 / maxf(4.0, cam.global_position.distance_to(p)), 14.0, 44.0)
		var cor := Color(1.0, 0.3, 0.25, 0.95)
		draw_polyline(PackedVector2Array([q + Vector2(0, -l), q + Vector2(l, 0), q + Vector2(0, l), q + Vector2(-l, 0), q + Vector2(0, -l)]), cor, 2.5, true)
		draw_string(_fonte, q + Vector2(l + 4.0, 5.0), str(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, cor)


## Ao lado da mira: a rajada esquentando (curva à direita).
func _desenhar_municao(c: Vector2) -> void:
	if tiro == null or not (Arsenal.modo == "rajada" or Arsenal.modo == "lanca_chamas"):
		return
	var chamas := Arsenal.modo == "lanca_chamas"
	var q := tiro.calor_chamas if chamas else tiro.calor_rajada
	var raio := 46.0
	var abre := deg_to_rad(40.0)
	var cor := Color(0.4, 0.9, 0.95).lerp(Color(1.0, 0.62, 0.15), smoothstep(0.45, 0.75, q))
	cor = cor.lerp(Color(1.0, 0.18, 0.12), smoothstep(0.82, 0.98, q))
	if tiro.chamas_quente if chamas else tiro.rajada_quente:
		cor = Color(1.0, 0.15, 0.1) if fmod(Time.get_ticks_msec() * 0.001, 0.4) < 0.2 else Color(0.5, 0.08, 0.05)
	draw_arc(c, raio, -abre, abre, 24, SOMBRA, 10.0, true)
	if q > 0.01:
		draw_arc(c, raio, abre - 2.0 * abre * q, abre, 24, Color(cor, 0.95), 5.5, true)


## Embaixo, no centro: o calor do motor, em arco, enchendo do meio para as pontas; vermelho piscando superaquecido.
func _desenhar_calor() -> void:
	var raio := 300.0
	var centro := Vector2(size.x * 0.5, size.y - 84.0 - raio)
	var meio := PI * 0.5
	var abre := deg_to_rad(15.0)
	var q := alvo.calor / 100.0
	var cor := Color(0.4, 0.9, 0.95).lerp(Color(1.0, 0.62, 0.15), smoothstep(0.45, 0.75, q))
	cor = cor.lerp(Color(1.0, 0.18, 0.12), smoothstep(0.82, 0.98, q))
	if alvo.superaquecido:
		cor = Color(1.0, 0.15, 0.1) if fmod(Time.get_ticks_msec() * 0.001, 0.4) < 0.2 else Color(0.5, 0.08, 0.05)
	# (doc §103, a G4: o "motor 0%" saiu; frio, o arco fica apagado, e só o superaquecido ganha texto)
	var frio := 1.0 - smoothstep(0.0, 0.15, q)
	draw_arc(centro, raio, meio - abre, meio + abre, 40, Color(SOMBRA, SOMBRA.a * (1.0 - 0.5 * frio)), 8.0, true)
	if q > 0.01:
		draw_arc(centro, raio, meio - abre * q, meio + abre * q, 40, Color(cor, 0.95), 4.0 + 2.0 * smoothstep(0.6, 0.9, q), true)
	for sx: float in [-1.0, 1.0]:
		var am := meio + sx * (abre + deg_to_rad(1.2))
		draw_line(centro + Vector2.from_angle(am) * (raio - 7.0), centro + Vector2.from_angle(am) * (raio + 7.0), Color(1.0, 0.25, 0.18, 0.9 if q > 0.8 else 0.45 - 0.2 * frio), 3.0, true)
	if alvo.superaquecido:
		var txt := "SUPERAQUECIDO"
		var w := _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		_texto(Vector2(size.x * 0.5 - w * 0.5, size.y - 52.0), txt, 17, cor)


## Embaixo, à direita: a arma em uso e, se houver, as granadas e os mísseis.
func _desenhar_arma() -> void:
	var titulo: String = Arsenal.MODOS[Arsenal.modo]["titulo"]
	var w := _fonte.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	Icones.desenhar(self, Arsenal.modo, Vector2(size.x - w - 62.0, size.y - 46.0), 0.9, Color(1, 1, 1, 0.9), 1.5)
	_texto(Vector2(size.x - w - 34.0, size.y - 40.0), titulo, 18, Color(1, 1, 1, 0.92))
	# (doc §103, a G4: a munição em marquinhas, da direita para a esquerda: morteiros, mísseis, granadas)
	var x := size.x - 34.0
	for par: Array in [["morteiros", Arsenal.morteiros, Arsenal.morteiros_max()], ["misseis", Arsenal.misseis, Arsenal.misseis_max()],
			["granadas", Arsenal.granadas, Arsenal.granadas_max()]]:
		if int(par[2]) <= 0:
			continue
		x = marcas(self, x, size.y - 12.0, int(par[1]), int(par[2]), Color(1, 1, 1, 0.9))
		Icones.desenhar(self, String(par[0]), Vector2(x - 12.0, size.y - 17.0), 0.55, Color(1, 1, 1, 0.85), 1.4)
		x -= 40.0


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
