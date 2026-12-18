class_name HudJogo
extends Control
## A tela da sonda (relatório §149; GDD §15), no caminho C que ele escolheu (docs/VISUAL-HUD.md §7): pouco texto,
## ícones e medidores, nenhum botão na tela. A bússola fina no alto; em volta da mira só o calor das metralhadoras (à
## direita) e a recarga do canhão (à esquerda); as vidas da sonda e do drone em cima à direita; a munição das armas
## em quadrinhos embaixo à direita e os destacáveis embaixo à esquerda. O resto (a experiência, o estudo no lugar, o
## conserto e o menu) a `ModoSonda` desenha pela `TelaSonda` e pelo `MenuOficina`. Mais os avisos, todos em cima à
## esquerda (VISUAL-HUD §9: as notícias, os alertas que subiam no meio do alto e os cartões da direita), o vermelho da
## mordida e a tela do fim, sem botões (a escolha anda com as setas). O ponto da mira é do `HudTeste`.

const LARANJA := Color(1.0, 0.62, 0.3)
const AZUL := Color(0.5, 0.9, 1.0)
const VERMELHO := Color(1.0, 0.28, 0.2)
const SOMBRA := Color(0, 0, 0, 0.55)
const CASA := Color(1.0, 0.82, 0.5)
const OURO := Color(1.0, 0.8, 0.35)  # a Terra: os projetos e o último estudo (P4)
const VERDE := Color(0.55, 1.0, 0.6)  # as espécies catalogadas (P4)
const FERRUGEM := Color(0.95, 0.45, 0.33)  # os destroços das sondas de antes e as caixas-pretas (P5)
const BUSSOLA_Y := 30.0  # a linha da bússola
const BUSSOLA_MEIA := PI / 2.0  # a linha mostra 180° de horizonte
const BUSSOLA_LADO := 200.0  # metade da largura da linha, em pixels
const NINHO := Color(0.78, 0.45, 0.3)  # os ninhos na bússola (doc §37)
const NINHOS_PERTO := 450.0
const LUGARES_PERTO := Planeta.ACHA  # os lugares entram na bússola a essa distância (e ficam nela: relatório §194)
const DESCE := 54.0  # quanto o título da fase desce com a bússola em cima
## As cores do caminho C (as dos rascunhos, tools/rascunhos_hud2.py `CSS_C`).
const BRANCO := Color(0.957, 0.945, 0.918)
const CIANO := Color(0.435, 0.878, 1.0)
const LAR := Color(1.0, 0.604, 0.235)
const VER := Color(1.0, 0.322, 0.282)
const POUCA := Color(1.0, 0.55, 0.45)  # a munição no fim
const APAGADO := Color(0.66, 0.64, 0.6)  # o texto de menos peso (cinza, opaco: a G1 pede 80% de opacidade)
const TILE := 58.0  # o quadrinho de cantos cortados
const TILE_VAO := 6.0
const MARGEM := 28.0  # dos quadrinhos até a beira da tela
const VIDA_LARG := 230.0  # as linhas da vida, embaixo à esquerda (relatório §209)
const MIRA_R := 40.0  # os arcos em volta da mira
const PANCADA_PULSO := 0.45  # s do anel que abre quando a pancada volta a ficar pronta (relatório §210)
var _pancada_espera := 0.0  # a espera da pancada no quadro de antes
var _pancada_pulso := -1.0  # s desde que a pancada ficou pronta; -1 sem o anel

var jogo: Node  # o Jogo
var _fonte: Font
var _flash := 0.0
var _t := 0.0
var _hordas: Array = []  # [rumo, quantos, largura em rad]: os bandos de insetos em volta da sonda, contados de tempos em tempos
const ULTIMOS := 5  # com até tantos restando na horda (e ninguém mais para sair), a bússola marca cada um (doc §90)
var _ultimos: Array[Vector3] = []
var _hordas_t := 0.0
## Os avisos (VISUAL-HUD §9), todos em cima à esquerda, embaixo da experiência e do conserto, o mais novo em cima:
## - a notícia: o ícone, uma linha na cor e a de baixo, menor (`NOTICIA_T` s);
## - o alerta: o que antes subia no meio do alto e os cartões da direita (a espécie, o projeto da Terra, a caixa-preta,
##   o último estudo). Ganha a faixa escura, o ícone num anel, o título em maiúsculas e até três linhas (`ALERTA_T` s).
## Até `AVISOS` na tela; passando, sai a notícia mais velha (os alertas ficam). A mesma notícia de novo só renova a
## que está lá. Com o menu aberto, eles esperam escondidos; na tela do fim, somem.
const AVISOS_Y := 34.0  # em cima à esquerda só os avisos (relatório §209)
const AVISOS := 5
const AVISO_X := 24.0
const AVISO_LARG := 470.0  # onde as linhas dos avisos quebram
const NOTICIA_T := 6.0
const ALERTA_T := 8.0
var avisos: Array[Dictionary] = []  # {i, cor, titulo, sub, linhas, forte, t, t0, y}
var _d := 0.0  # o tempo de verdade do último quadro
var _rastros := {}  # a linha da vida -> [o que ela ainda mostra, s desde o último dano]: o pedaço vermelho do dano
## O pensamento da sonda (relatório §284, o caminho 2 da folha §283): uma legenda no terço de baixo, sem caixa nem
## ícone, inclinada, que entra e sai devagar; a cor vem do tom. A sonda andou, ela sai mais depressa.
const PENSA_Y := 0.575  # da altura da tela: a última linha, logo acima da antena da sonda (as outras sobem)
const PENSA_TAM := 24
const PENSA_LARG := 900.0
const PENSA_ENTRA := 1.4  # s
const PENSA_SAI := 2.2
var _pensa := {}  # {texto, cor, t (s que faltam), t0}
var _fonte_it: FontVariation
## O zoom (relatório §319.1): com ele ligado, só a bússola fica, e o `VisorZoom` desenha o visor de estudo. Os avisos e o
## pensamento esperam, como com o menu.
var _visor := VisorZoom.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font
	_fonte_it = FontVariation.new()
	_fonte_it.base_font = _fonte
	_fonte_it.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.2, 1.0), Vector2.ZERO)  # (inclinada)


## Uma notícia ("o drone voltou", "conserto pedido"): o ícone `icone` (de `Icones`) e o título na cor `cor`.
func noticia(titulo: String, sub := "", icone := "", cor := LAR) -> void:
	for a: Dictionary in avisos:
		if not a["forte"] and a["titulo"] == titulo:  # (a mesma de novo: renova a que está lá)
			a["sub"] = sub
			a["t"] = maxf(float(a["t"]), NOTICIA_T - 0.3)
			return
	_por_aviso({"i": icone, "cor": cor, "titulo": titulo, "sub": sub, "linhas": [], "forte": false, "t": NOTICIA_T})


## Um alerta (o corpo destruído, o estudo transmitido, a espécie catalogada, a caixa-preta...): o ícone num anel, o
## `titulo` em maiúsculas, o `sub` e as `linhas` (quebradas na largura), por `segundos` (o diário de uma caixa-preta,
## P5, fica mais).
func alerta(icone: String, titulo: String, sub := "", cor := LAR, linhas: Array = [], segundos := ALERTA_T) -> void:
	_por_aviso({"i": icone, "cor": cor, "titulo": titulo.to_upper(), "sub": sub, "linhas": linhas, "forte": true, "t": segundos})


func _por_aviso(a: Dictionary) -> void:
	a["t0"] = a["t"]
	a["y"] = -1.0
	avisos.push_front(a)
	while avisos.size() > AVISOS:
		var k := avisos.size() - 1
		while k >= 0 and avisos[k]["forte"]:
			k -= 1
		avisos.remove_at(k if k >= 0 else avisos.size() - 1)


## Um pensamento da sonda na legenda, por `segundos` (contando a entrada e a saída).
func pensamento(texto: String, cor: Color, segundos: float) -> void:
	_pensa = {"texto": texto, "cor": cor, "t": segundos, "t0": segundos}


## A sonda andou: o pensamento sai já, devagar.
func soltar_pensamento() -> void:
	if not _pensa.is_empty():
		_pensa["t"] = minf(float(_pensa["t"]), PENSA_SAI * 0.6)


func pensando() -> bool:
	return not _pensa.is_empty()


func _pensamento() -> void:
	var vivo := float(_pensa["t0"]) - float(_pensa["t"])
	var a := clampf(vivo / PENSA_ENTRA, 0.0, 1.0) * clampf(float(_pensa["t"]) / PENSA_SAI, 0.0, 1.0)
	a = a * a * (3.0 - 2.0 * a)
	var cor: Color = _pensa["cor"]
	var tam := PENSA_TAM
	var linhas := _quebrar(String(_pensa["texto"]), tam, PENSA_LARG)
	var passo := tam * 1.45
	var y := size.y * PENSA_Y - passo * (linhas.size() - 1) + 6.0 * (1.0 - clampf(vivo / PENSA_ENTRA, 0.0, 1.0))
	for l in linhas:
		var w := _fonte_it.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2((size.x - w) * 0.5, y)
		draw_string_outline(_fonte_it, p, l, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0.02, 0.03, 0.05, 0.78 * a))
		draw_string(_fonte_it, p, l, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(cor, a))
		y += passo


## A sonda levou `dano`: a borda da tela pisca vermelha.
func mordida(dano: float) -> void:
	_flash = minf(1.0, _flash + dano * 0.12)


func _process(delta: float) -> void:
	var d := delta / maxf(Engine.time_scale, 0.01)  # a tela anda no tempo de verdade (a roda das armas o desacelera)
	_d = d
	_t += d
	var raiz := get_tree().root
	if raiz.content_scale_size.x > 0:
		Icones.escala = maxf(1.0, snappedf(raiz.content_scale_factor * minf(raiz.size.x / float(raiz.content_scale_size.x),
			raiz.size.y / float(raiz.content_scale_size.y)), 0.25))
	_flash = maxf(0.0, _flash - d * 1.6)
	var menu := jogo != null and (jogo as Jogo).sonda_no != null and (jogo as Jogo).sonda_no.menu
	var zoom := _zoom_k() > 0.5
	if not menu and not zoom:  # (com o menu aberto ou o zoom, os avisos esperam)
		for a: Dictionary in avisos:
			a["t"] = float(a["t"]) - d
		avisos = avisos.filter(func(a: Dictionary) -> bool: return float(a["t"]) > 0.0)
	if not _pensa.is_empty() and not zoom:
		_pensa["t"] = float(_pensa["t"]) - d
		if float(_pensa["t"]) <= 0.0:
			_pensa = {}
	_hordas_t -= d
	if _hordas_t <= 0.0:
		_hordas_t = 0.3
		_contar_hordas()
	queue_redraw()


func _texto(p: Vector2, t: String, tam: int, cor: Color, meio := false, direita := false) -> void:
	tam = maxi(tam, HudTeste.TEXTO_MIN)  # (doc §100, a G1)
	var w := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	if meio:
		p.x -= w * 0.5
	elif direita:
		p.x -= w
	draw_string_outline(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.65 * cor.a))
	draw_string(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _draw() -> void:
	var partida: Partida = jogo.get("partida")
	if partida == null:
		return
	_mordida_borda()
	var fim := partida.fase == Partida.Fase.FIM
	HudTeste.aviso_y = 90.0 + DESCE + 48.0
	var so: ModoSonda = (jogo as Jogo).sonda_no
	var menu := so != null and so.menu
	var zk := _zoom_k()
	HudTeste.mira_ponto = true
	HudTeste.mira_some = menu or fim or not (jogo as Jogo).pilotando() or zk > 0.5
	var pil: Pilotagem = (jogo as Jogo).pilotada()
	match HudTeste.mira_teste:
		"alvo", "acerto":  # (o bot das fotos, §195)
			HudTeste.mira_alvo = true
			HudTeste.mira_acerto = Time.get_ticks_msec() if HudTeste.mira_teste == "acerto" else -100000
		_:
			HudTeste.mira_alvo = pil != null and pil.mira_inseto
			HudTeste.mira_acerto = pil.acerto_ms if pil != null else -100000
	if not fim and not menu and zk > 0.0:
		_visor.desenhar(self, jogo as Jogo, zk, _d)
	if not fim and not menu:
		_bussola(partida)
	if zk > 0.5 and not fim and not menu:
		return  # (com o zoom, só a bússola e o visor)
	if so and not fim:
		so.desenhar_tela(self)
	if so and not fim and not menu:
		_sonda(so)  # (com o menu aberto, a sonda está na oficina: a tela é a dele)
	if not fim and not menu:
		_avisos()
	if not fim and not menu and not _pensa.is_empty():
		_pensamento()
	if fim:
		_fim(partida)


## O quanto o zoom da câmera entrou (0 a 1).
func _zoom_k() -> float:
	var j := jogo as Jogo
	return j.camera.zoom_k if j != null and j.camera != null else 0.0


## A largura de `t` na letra da tela, no tamanho `tam`.
static func texto_largura(h: HudJogo, t: String, tam: int) -> float:
	return h._fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(tam, HudTeste.TEXTO_MIN)).x


## Para a `ModoSonda` e a `DiaNoite` escreverem na tela com a mesma letra.
func escrever(p: Vector2, t: String, tam: int, cor: Color, meio := false, direita := false) -> void:
	_texto(p, t, tam, cor, meio, direita)


# ---------------------------------------------------------------- a sonda (VISUAL-HUD §7)

func _sonda(so: ModoSonda) -> void:
	_vidas(so)
	var p: Pilotagem = (jogo as Jogo).pilotada()
	if p == null or p.destruido:
		return
	_mira(p, so)
	_armas(p, so)
	_destacaveis(so)


## Embaixo à esquerda (relatório §209; era em cima à direita): a vida da sonda (branca) e, embaixo dela, a do drone
## (ciano), cada uma com o ícone na frente. O dano recente fica vermelho na linha meio segundo e desce devagar. Com a
## marcha de corrida, a carga dela vai em cima das duas (relatório §317).
func _vidas(so: ModoSonda) -> void:
	var c := so.corpo
	var sem_corpo := c == null or c.destruido
	var q := 0.0 if sem_corpo else clampf(c.vida / c.vida_max, 0.0, 1.0)
	_linha_vida(size.y - MARGEM - 38.0, "corpo_perdido" if sem_corpo else "sonda", q, _rastro("sonda", q), BRANCO)
	if not sem_corpo:
		_carga(Vector2(MARGEM + 10.0, size.y - MARGEM - 38.0), c.pancada_espera)
		if c.andador.vel_potencia > 0.0:
			_linha_corrida(size.y - MARGEM - 66.0, c)
	var dr := so.drone
	var qd := 0.0 if dr == null else clampf(dr.vida / dr.vida_max, 0.0, 1.0)
	_linha_vida(size.y - MARGEM - 10.0, "drone", qd, _rastro("drone", qd), CIANO)


## A descarga (□) pronta (relatório §226, o pedido dele: saber que há energia para soltar): um raio azul no ombro
## do ícone da sonda, `icone` o meio dele, respirando devagar; quando fica pronta, ele salta junto com o anel da mira.
## Carregando, o raio fica apagado, só o contorno.
const RAIO_PONTOS := [Vector2(13.5, 2), Vector2(5, 13.5), Vector2(10.6, 13.5), Vector2(9.5, 22), Vector2(19, 9.8), Vector2(13.2, 9.8)]


func _carga(icone: Vector2, espera: float) -> void:
	var meio := icone + Vector2(12.0, -9.0)
	var px := 15.0
	if espera > 0.0:
		Icones.desenhar(self, "pancada", meio, px, Color(BRANCO, 0.22), 1.4, false)
		return
	var k := 1.0
	if _pancada_pulso >= 0.0:
		k = 1.0 + 0.7 * (1.0 - _pancada_pulso / PANCADA_PULSO)
	var a := 0.8 + 0.2 * sin(_t * 3.5)
	var pts := PackedVector2Array()
	var sombra := PackedVector2Array()
	for v: Vector2 in RAIO_PONTOS:
		var w := meio + (v - Vector2(12, 12)) * (px * k / 24.0)
		pts.append(w)
		sombra.append(w + Vector2(1.0, 1.5))
	draw_colored_polygon(sombra, Color(0, 0, 0, 0.5 * a))
	draw_colored_polygon(pts, Color(AZUL, a))


## A carga da marcha de corrida (relatório §317): laranja, mais acesa correndo; vazia, a linha fica cinza até encher
## de novo (a corrida travada).
func _linha_corrida(y: float, c: Pilotagem) -> void:
	var x0 := MARGEM + 30.0
	var q := clampf(c.corrida_carga, 0.0, 1.0)
	var correndo := c.andador.potencia > 0.05 and not c.corrida_travada
	var cor := Color(APAGADO, 0.8) if c.corrida_travada else (LAR.lightened(0.25 + 0.15 * sin(_t * 9.0)) if correndo else LAR)
	Icones.desenhar(self, "corrida", Vector2(x0 - 20.0, y), 18.0, cor, 1.5)
	var r := Rect2(x0, y - 2.0, VIDA_LARG, 4.0)
	draw_rect(r.grow(1.0), Color(0, 0, 0, 0.3))
	draw_rect(r, Color(BRANCO, 0.22))
	draw_rect(Rect2(r.position, Vector2(VIDA_LARG * q, 4.0)), cor)


func _linha_vida(y: float, icone: String, q: float, vista: float, cor: Color) -> void:
	var x0 := MARGEM + 30.0
	var cheia := cor.lerp(VER, smoothstep(0.35, 0.15, q))
	if q < 0.3 and fmod(_t, 0.6) < 0.3:
		cheia = cheia.darkened(0.35)
	Icones.desenhar(self, icone, Vector2(x0 - 20.0, y), 20.0, cor if q > 0.0 else VER, 1.5)
	var r := Rect2(x0, y - 2.0, VIDA_LARG, 4.0)
	draw_rect(r.grow(1.0), Color(0, 0, 0, 0.3))
	draw_rect(r, Color(BRANCO, 0.22))
	if vista > q:
		draw_rect(Rect2(r.position, Vector2(VIDA_LARG * vista, 4.0)), VER)
	draw_rect(Rect2(r.position, Vector2(VIDA_LARG * q, 4.0)), cheia)


## O que a linha da vida `chave` mostra: a vida de agora ou, logo depois de um dano, o que havia antes (descendo).
func _rastro(chave: String, q: float) -> float:
	var r: Array = _rastros.get(chave, [q, 0.0])
	if q >= float(r[0]):
		r = [q, 0.0]
	else:
		r[1] = float(r[1]) + _d
		if float(r[1]) > 0.5:
			r[0] = maxf(q, float(r[0]) - _d * 0.35)
	_rastros[chave] = r
	return float(r[0])


## Em volta da mira, um anel em quatro pedaços (o pedido dele: o calor e o canhão; os foguetes e os morteiros, §210):
## - à direita, o calor das metralhadoras, e à esquerda, a recarga do canhão, os dois enchendo de baixo para cima;
## - embaixo, um gomo por foguete carregado nas caixas, e em cima, um por morteiro nos tubos (laranja mirando);
## - a descarga (□) não fica na tela: quando ela volta a ficar pronta, um anel azul abre e some em volta da mira.
func _mira(p: Pilotagem, so: ModoSonda) -> void:
	if HudTeste.sem_mira:
		return
	var c := size * 0.5
	# o calor
	var cor := LAR.lerp(VER, smoothstep(0.75, 0.95, p.calor))
	var calor := p.calor
	if p.fervendo:
		calor = 1.0
		cor = VER if fmod(_t, 0.4) < 0.2 else VER.darkened(0.45)
	_arco(c, 40.0, -40.0, Color(BRANCO, 0.22))
	if calor > 0.01:
		_arco(c, 40.0, 40.0 - 80.0 * calor, cor)
	# o canhão
	var a := so.armas
	if a and a.tem.has("canhao"):
		_arco(c, 140.0, 220.0, Color(VER, 0.35) if a.obuses <= 0 else Color(BRANCO, 0.22))
		if a.obuses > 0:
			var carga := 1.0 - clampf(a.canhao_espera / a.espera_canhao(), 0.0, 1.0)
			_arco(c, 140.0, 140.0 + 80.0 * carga, Color(BRANCO, 0.95 if carga >= 1.0 else 0.6))
	# os foguetes e os morteiros carregados
	if not p.sem_foguetes:
		var cabe := p.foguetes_max()
		_gomos(c, 90.0, -1.0, cabe, _municao(p.foguetes, cabe, p.recarga, Num.ANDADOR_RECARGA), BRANCO)
	if a and a.tem.has("morteiro"):
		var cabe_m := mini(SondaArmas.MORTEIROS, a.morteiros + a.reserva_morteiros)
		var cheios := a.morteiros if a.morteiro_recarga <= 0.0 else floori(cabe_m * (1.0 - a.morteiro_recarga / SondaArmas.MORTEIRO_RECARGA))
		_gomos(c, 270.0, 1.0, SondaArmas.MORTEIROS, cheios, LAR if a.mirando_morteiro else BRANCO)
	# a descarga pronta de novo (o anel azul, a cor do raio: relatório §225)
	if _pancada_espera > 0.0 and p.pancada_espera <= 0.0:
		_pancada_pulso = 0.0
	_pancada_espera = p.pancada_espera
	if _pancada_pulso >= 0.0:
		_pancada_pulso += _d
		var k := _pancada_pulso / PANCADA_PULSO
		if k >= 1.0:
			_pancada_pulso = -1.0
		else:
			var r := MIRA_R + 4.0 + 18.0 * ease(k, 0.4)
			draw_arc(c, r, 0.0, TAU, 48, Color(0, 0, 0, 0.3 * (1.0 - k)), 4.0, true)
			draw_arc(c, r, 0.0, TAU, 48, Color(AZUL, 0.85 * (1.0 - k)), 2.0, true)


## `de` gomos no anel da mira em volta de `meio` graus, `cheios` acesos a partir da esquerda da tela (`sentido` -1
## embaixo, onde os graus crescem para a esquerda; +1 em cima). Os gomos cabem em 76°.
func _gomos(c: Vector2, meio: float, sentido: float, de: int, cheios: int, cor: Color) -> void:
	if de <= 0:
		return
	var vao := 2.5
	var g := minf(8.0, (76.0 - vao * (de - 1)) / de)
	var arco := g * de + vao * (de - 1)
	var a0 := meio - sentido * arco * 0.5
	for i in de:
		var de_a := a0 + sentido * i * (g + vao)
		_arco(c, de_a, de_a + sentido * g, cor if i < cheios else Color(BRANCO, 0.22))


## Um arco da mira, de `de` a `ate` graus (0 à direita, crescendo no sentido do relógio), com a sombra embaixo.
func _arco(c: Vector2, de: float, ate: float, cor: Color) -> void:
	var n := maxi(4, ceili(absf(ate - de) / 4.0))
	draw_arc(c, MIRA_R, deg_to_rad(de), deg_to_rad(ate), n, Color(0, 0, 0, 0.3 * cor.a), 5.0, true)
	draw_arc(c, MIRA_R, deg_to_rad(de), deg_to_rad(ate), n, cor, 3.0, true)


## Embaixo à direita: um quadrinho por arma instalada, com uma barra só, sem número (§210): o que sobra de munição nas
## metralhadoras e no canhão; a reserva dos foguetes e dos morteiros (os carregados ficam na mira); o tanque e a
## reserva do lança-chamas juntos. A pancada (□) não tem quadrinho.
func _armas(p: Pilotagem, so: ModoSonda) -> void:
	var a := so.armas
	var q: Array[Dictionary] = []
	var balas := p.balas_estoque
	var fb := 1.0 if balas < 0 else float(balas) / a.balas_max()
	q.append({"i": "metralhadora2" if so.compradas.has("metralhadora2") else "metralhadora", "barra": fb,
		"cor_med": BRANCO if fb > 0.2 else POUCA, "vazio": balas == 0})
	if a and a.tem.has("canhao"):
		q.append({"i": "canhao", "barra": float(a.obuses) / SondaArmas.OBUSES, "cor_med": BRANCO if a.obuses > SondaArmas.OBUSES / 5 else POUCA,
			"vazio": a.obuses <= 0})
	if not p.sem_foguetes:
		var ff := 1.0 if p.reserva_foguetes < 0 else float(p.reserva_foguetes) / SondaArmas.FOGUETES_RESERVA
		q.append({"i": "foguetes", "barra": ff, "cor_med": BRANCO if ff > 0.2 else POUCA,
			"vazio": p.foguetes + maxi(0, p.reserva_foguetes) == 0})
	if a and a.tem.has("morteiro"):
		var fm := float(a.reserva_morteiros) / SondaArmas.MORTEIROS_RESERVA
		q.append({"i": "morteiro", "barra": fm, "cor_med": BRANCO if fm > 0.2 else POUCA, "aceso": a.mirando_morteiro,
			"vazio": a.morteiros + a.reserva_morteiros == 0})
	if a and a.tem.has("lanca_chamas"):
		var fc := (a.tanque * SondaArmas.CHAMA_TANQUE + a.reserva_chama) / (SondaArmas.CHAMA_TANQUE + SondaArmas.CHAMA_RESERVA)
		q.append({"i": "lanca_chamas", "barra": fc, "cor_med": Color(LAR, 0.4) if a.seco else LAR,
			"aceso": a.queimando, "vazio": a.seco and a.reserva_chama <= 0.0})
	var x := size.x - MARGEM - q.size() * TILE - (q.size() - 1) * TILE_VAO
	for t in q:
		_quadrinho(Vector2(x, size.y - MARGEM - TILE), t)
		x += TILE + TILE_VAO


## Embaixo à direita, em cima das armas (relatório §209; era embaixo à esquerda): os destacáveis e o pulso do drone
## (só os instalados), com a energia, a vida ou quantas sobram. Aceso (a borda ciano) enquanto está fora, lutando.
func _destacaveis(so: ModoSonda) -> void:
	var a := so.armas
	if a == null:
		return
	var q: Array[Dictionary] = []
	if a.tem.has("apoio") and not a.apoios.is_empty():
		var carga := 0.0
		var fora := false
		var caidos := 0
		var sem := 0
		for d in a.apoios:
			carga += d.energia / a.apoios.size()
			fora = fora or d.fora()
			if d.estado == DroneApoio.E.CAIU:
				caidos += 1
			elif d.balas <= 0:
				sem += 1
		var cor := VER if caidos == a.apoios.size() else (POUCA if caidos + sem == a.apoios.size() else (CIANO if fora else BRANCO))
		q.append({"i": "apoio", "cor": cor, "barra": carga, "cor_med": CIANO if fora else BRANCO, "aceso": fora})
	if a.tem.has("aranha") and a.aranha:
		var ar := a.aranha
		var caiu := ar.estado == AranhaGuarda.E.CAIU
		var fora := not caiu and ar.estado != AranhaGuarda.E.GUARDADA
		var cor := VER if caiu else (POUCA if ar.balas <= 0 else (CIANO if fora else BRANCO))
		q.append({"i": "aranha", "cor": cor, "barra": 0.0 if caiu else ar.vida / AranhaGuarda.VIDA, "cor_med": CIANO if fora else BRANCO, "aceso": fora})
	if a.tem.has("minas"):
		q.append({"i": "minas", "barra": float(a.minas) / SondaArmas.MINAS, "vazio": a.minas <= 0})
	if a.tem.has("pulso"):
		var pronto := a.pulso_espera <= 0.0
		q.append({"i": "pulso", "barra": 1.0 - a.pulso_espera / SondaArmas.PULSO_ESPERA, "cor_med": BRANCO if pronto else Color(BRANCO, 0.55),
			"cor": BRANCO if pronto else Color(BRANCO, 0.6)})
	var x := size.x - MARGEM - q.size() * TILE - (q.size() - 1) * TILE_VAO
	for t in q:
		_quadrinho(Vector2(x, size.y - MARGEM - 2.0 * TILE - TILE_VAO), t)
		x += TILE + TILE_VAO


## Um quadrinho (os mini ícones do caminho A, no C): o fundo escuro de cantos cortados, o ícone e a barra embaixo
## ("barra", de 0 a 1; sem número desde a §210). "aceso": a borda ciano; "vazio": apagado.
func _quadrinho(pos: Vector2, t: Dictionary) -> void:
	var k := 7.0
	var pts := PackedVector2Array([pos + Vector2(k, 0.0), pos + Vector2(TILE, 0.0), pos + Vector2(TILE, TILE - k),
		pos + Vector2(TILE - k, TILE), pos + Vector2(0.0, TILE), pos + Vector2(0.0, k)])
	draw_colored_polygon(pts, Color(0.055, 0.063, 0.07, 0.62))
	if bool(t.get("aceso", false)):
		var borda := pts.duplicate()
		borda.append(pts[0])
		draw_polyline(borda, CIANO, 1.5, true)
	var vazio := bool(t.get("vazio", false))
	var cor: Color = t.get("cor", BRANCO)
	if vazio:
		cor = Color(VER, 0.75)
	Icones.desenhar(self, String(t["i"]), pos + Vector2(TILE * 0.5, 24.0), 26.0, cor, 1.5)
	var ym := pos.y + 43.0
	if t.has("barra"):
		var bw := 40.0
		var x := pos.x + (TILE - bw) * 0.5
		draw_rect(Rect2(x, ym, bw, 3.0), Color(BRANCO, 0.2))
		draw_rect(Rect2(x, ym, bw * clampf(float(t["barra"]), 0.0, 1.0), 3.0), t.get("cor_med", BRANCO))


## Quantas marquinhas de munição cheias: as que há ou, recarregando, as que a recarga já encheu.
static func _municao(tem: int, cabe: int, recarga: float, total: float) -> int:
	if recarga > 0.0:
		return floori(cabe * (1.0 - recarga / total))
	return tem


# ---------------------------------------------------------------- a bússola (doc §36; VISUAL-HUD §7)

## A bússola no alto: uma linha fina com 180° de horizonte em volta da câmera (norte = -Z, leste = +X), sem letras e
## sem distâncias. O norte é o traço laranja; para onde a câmera olha, o traço embaixo do meio. Na linha:
## - as hordas: um traço vermelho grosso da largura do bando; os últimos de uma horda, pontos vermelhos piscando;
## - os lugares de pesquisa ainda não lidos a até 200 m e os já achados (a sonda passou a 200 m deles, ou uma
##   caixa-preta os mostrou: relatório §194, P5), mais apagados de longe: o losango ciano (vazado e apagado,
##   fechado agora); o último estudo (P4), o losango de ouro, de qualquer distância;
## - a base (a casinha), os ninhos vivos a até 450 m (doc §37), os destroços com a caixa-preta por ler (P5), os
##   coletores sendo mordidos e o corpo da sonda que virou sucata: pontos, cada um na sua cor.
## O que importa e está atrás (as hordas, o último estudo, o corpo caído) vira uma setinha na ponta do lado dele. Ao
## lado direito da linha, na luta, quantas espécies desconhecidas vieram na horda. Na tempestade elétrica (§357), ela
## falha.
func _bussola(partida: Partida) -> void:
	var cam := get_viewport().get_camera_3d()
	var j := jogo as Jogo
	if cam == null:
		return
	var frente := -cam.global_basis.z
	frente.y = 0.0
	if frente.length() < 0.001:
		frente = -cam.global_basis.y  # a câmera olhando reto para baixo
		frente.y = 0.0
		if frente.length() < 0.001:
			return
	var rumo := atan2(frente.x, -frente.z)
	# a tempestade elétrica (relatório §357): a agulha treme, o chuvisco corre na linha e os marcadores somem aos trancos
	var ruido: float = j.sonda_no.eventos.interferencia() if j.sonda_no and j.sonda_no.eventos else 0.0
	rumo += ruido * 0.3 * sin(_t * 11.0) * sin(_t * 3.7)
	var eu := j.onde()
	var cx := size.x * 0.5
	var y0 := BUSSOLA_Y
	var escala := BUSSOLA_LADO / BUSSOLA_MEIA  # pixels por radiano
	draw_line(Vector2(cx - BUSSOLA_LADO, y0 + 1.0), Vector2(cx + BUSSOLA_LADO, y0 + 1.0), Color(0, 0, 0, 0.3), 1.0)
	draw_line(Vector2(cx - BUSSOLA_LADO, y0), Vector2(cx + BUSSOLA_LADO, y0), Color(BRANCO, 0.55), 1.0)
	var off_n := wrapf(-rumo, -PI, PI)
	if absf(off_n) <= BUSSOLA_MEIA:
		var xn := cx + off_n * escala
		draw_line(Vector2(xn, y0 - 6.0), Vector2(xn, y0 + 6.0), LAR, 2.0)
	draw_line(Vector2(cx, y0 + 4.0), Vector2(cx, y0 + 12.0), BRANCO, 2.0)
	if ruido > 0.0:
		_chuvisco(cx, y0, ruido)
		if 0.5 * sin(_t * 7.3) + 0.5 * sin(_t * 2.3 + 1.0) < lerpf(-1.1, 0.8, ruido):
			return
	# os pontos: a base, os ninhos, os destroços, os coletores, o corpo caído
	var base: Base = j.base
	if base and is_instance_valid(base.modulo) and not base.modulo.caido:
		var pm := base.modulo.global_position
		var off := _rumo_de(pm, eu, rumo)
		if Vector2(pm.x - eu.x, pm.z - eu.z).length() > 12.0 and absf(off) <= BUSSOLA_MEIA:
			Icones.desenhar(self, "base", Vector2(cx + off * escala, y0 - 1.0), 15.0, CASA, 2.0)
	var ns: Ninhos = j.ninhos
	if ns:
		for k in ns.vivos():
			var p := ns.pos(k)
			var off := _rumo_de(p, eu, rumo)
			if Vector2(p.x - eu.x, p.z - eu.z).length() <= NINHOS_PERTO and absf(off) <= BUSSOLA_MEIA:
				_ponto(Vector2(cx + off * escala, y0), NINHO)
	if j.sonda_no and j.sonda_no.destrocos:
		for d: Dictionary in j.sonda_no.destrocos.lista:
			if not bool(d["visto"]) or bool(d["lido"]):
				continue
			var pd: Vector3 = d["pos"]
			var off_d := _rumo_de(pd, eu, rumo)
			if Vector2(pd.x - eu.x, pd.z - eu.z).length() > 6.0 and absf(off_d) <= BUSSOLA_MEIA:
				_ponto(Vector2(cx + off_d * escala, y0), Color(FERRUGEM, 0.8))
	if base:
		for c in base.coletores_fora():
			if c.perigo <= 0.0:
				continue
			var cor_c := VER if fmod(_t, 0.5) < 0.25 else LAR
			_na_linha(c.global_position, eu, rumo, cx, y0, escala, cor_c, true)
	for mq: Pilotagem in j.maquinas():
		if mq.destruido and Vector2(mq.andador.global_position.x - eu.x, mq.andador.global_position.z - eu.z).length() > 12.0:
			_na_linha(mq.andador.global_position, eu, rumo, cx, y0, escala, Color(LAR, 0.55 + 0.45 * sin(_t * TAU)), true, 4.5)
	# as hordas: o traço da largura do bando
	for h: Array in _hordas:
		var off := wrapf(float(h[0]) - rumo, -PI, PI)
		var meia := maxf(float(h[2]), deg_to_rad(6.0)) * 0.5
		if absf(off) - meia > BUSSOLA_MEIA:
			_seta_da_ponta(cx, y0, signf(off), VER)
			continue
		var xa := cx + clampf(off - meia, -BUSSOLA_MEIA, BUSSOLA_MEIA) * escala
		var xb := cx + clampf(off + meia, -BUSSOLA_MEIA, BUSSOLA_MEIA) * escala
		draw_line(Vector2(xa, y0 + 1.0), Vector2(xb, y0 + 1.0), Color(0, 0, 0, 0.35), 6.0)
		draw_line(Vector2(xa, y0), Vector2(xb, y0), VER, 5.0)
	# os últimos da horda (doc §90): com até ULTIMOS restando, cada um, por longe que esteja
	for u: Vector3 in _ultimos:
		if Vector2(u.x - eu.x, u.z - eu.z).length() >= 15.0:
			_na_linha(u, eu, rumo, cx, y0, escala, Color(VER, 0.6 + 0.4 * sin(_t * TAU)), true)
	# os lugares de pesquisa (por cima)
	var lidos := partida.pesquisa.lugares
	var lugares: Array[Dictionary] = j.planeta.lugares if j.planeta else ([] as Array[Dictionary])
	var fid := j.sonda_no.final_id if j.sonda_no else -1
	var marc := j.sonda_no.exploracao.marcado if j.sonda_no and j.sonda_no.exploracao else -1
	for l in lugares:
		if lidos.has(int(l["id"])) and int(l["id"]) != marc:  # (um estudado só se estiver marcado, §333)
			continue
		var p: Vector3 = l["pos"]
		var dist := Vector2(p.x - eu.x, p.z - eu.z).length()
		if dist < 6.0:
			continue
		var off := _rumo_de(p, eu, rumo)
		if int(l["id"]) == fid:
			if absf(off) > BUSSOLA_MEIA:
				_seta_da_ponta(cx, y0, signf(off), OURO)
			else:
				_losango(Vector2(cx + off * escala, y0), 7.5, 11.0, OURO)
			continue
		if int(l["id"]) == marc:
			# o lugar marcado no mapa (relatório §326): de qualquer distância, com a bandeira
			if absf(off) > BUSSOLA_MEIA:
				_seta_da_ponta(cx, y0, signf(off), LAR)
			else:
				var pm := Vector2(cx + off * escala, y0)
				_losango(pm, 6.5, 10.0, LAR)
				Icones.desenhar(self, "marca", pm + Vector2(9.0, -15.0), 14.0, LAR, 2.0)
			continue
		var revelado := bool(l.get("revelado", false))
		if (dist > LUGARES_PERTO and not revelado) or absf(off) > BUSSOLA_MEIA:
			continue
		var pl := Vector2(cx + off * escala, y0)
		var longe := dist > LUGARES_PERTO
		if bool(l.get("dorme", false)):
			# fechado agora (relatório §161): vazado e apagado, na cor de quando ele abre
			var cor_d := Color(0.6, 0.65, 1.0, 0.6) if String(l.get("quando", "")) == "noite" else Color(1.0, 0.85, 0.5, 0.6)
			draw_polyline(PackedVector2Array([pl + Vector2(0, -8), pl + Vector2(5, 0), pl + Vector2(0, 8), pl + Vector2(-5, 0), pl + Vector2(0, -8)]), cor_d, 1.5, true)
			continue
		_losango(pl, 6.0, 9.0, Color(CIANO, 0.55 if longe else 1.0))
	# um ponto qualquer marcado no mapa (relatório §335): de qualquer distância, a bandeira sobre um ponto
	var livre := j.sonda_no.exploracao.marca_livre if j.sonda_no and j.sonda_no.exploracao else Vector3.INF
	if livre.is_finite() and Vector2(livre.x - eu.x, livre.z - eu.z).length() >= 6.0:
		var off_l := _rumo_de(livre, eu, rumo)
		if absf(off_l) > BUSSOLA_MEIA:
			_seta_da_ponta(cx, y0, signf(off_l), LAR)
		else:
			var pl := Vector2(cx + off_l * escala, y0)
			draw_circle(pl + Vector2(1.0, 1.5), 4.5, Color(0, 0, 0, 0.5))
			draw_circle(pl, 4.5, LAR)
			Icones.desenhar(self, "marca", pl + Vector2(8.0, -14.0), 15.0, LAR, 2.0)
	# as espécies desconhecidas da horda de agora
	var desc := j.sonda_no.desconhecidas_na_luta() if j.sonda_no else 0
	if desc > 0:
		var pe := Vector2(cx + BUSSOLA_LADO + 30.0, y0)
		Icones.desenhar(self, "desconhecido", pe, 22.0, Color(BRANCO, 0.75), 1.6)
		_texto(pe + Vector2(16.0, 6.0), str(desc), 16, Color(BRANCO, 0.8))


## O chuvisco da bússola na tempestade elétrica (relatório §357): riscos curtos que pulam pela linha.
func _chuvisco(cx: float, y0: float, f: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_t * 20.0)
	for i in int(4.0 + 16.0 * f):
		var x := cx + rng.randf_range(-BUSSOLA_LADO, BUSSOLA_LADO)
		var dy := rng.randf_range(-6.0, 6.0)
		draw_line(Vector2(x, y0 + dy), Vector2(x + rng.randf_range(3.0, 16.0), y0 + dy), Color(BRANCO, rng.randf_range(0.15, 0.6) * f), 1.0)


## O losango cheio da bússola (os lugares), com a sombra.
func _losango(c: Vector2, lx: float, ly: float, cor: Color) -> void:
	var sombra := PackedVector2Array([c + Vector2(1, -ly + 1.5), c + Vector2(lx + 1, 1.5), c + Vector2(1, ly + 1.5), c + Vector2(-lx + 1, 1.5)])
	Desenho2D.poligono(self, sombra, Color(0, 0, 0, 0.4 * cor.a))
	Desenho2D.poligono(self, PackedVector2Array([c + Vector2(0, -ly), c + Vector2(lx, 0), c + Vector2(0, ly), c + Vector2(-lx, 0)]), cor)


func _ponto(c: Vector2, cor: Color, r := 3.5) -> void:
	draw_circle(c + Vector2(0.8, 1.2), r, Color(0, 0, 0, 0.35 * cor.a))
	draw_circle(c, r, cor)


## Um ponto na linha em `p` ou, fora dos 180° e com `seta`, a setinha na ponta.
func _na_linha(p: Vector3, eu: Vector3, rumo: float, cx: float, y0: float, escala: float, cor: Color, seta := false, r := 3.5) -> void:
	var off := _rumo_de(p, eu, rumo)
	if absf(off) > BUSSOLA_MEIA:
		if seta:
			_seta_da_ponta(cx, y0, signf(off), cor)
		return
	_ponto(Vector2(cx + off * escala, y0), cor, r)


## O ângulo de `p` na faixa (0 no meio, positivo à direita), visto de `eu`.
static func _rumo_de(p: Vector3, eu: Vector3, rumo: float) -> float:
	return wrapf(atan2(p.x - eu.x, -(p.z - eu.z)) - rumo, -PI, PI)


## Fora dos 180°, o marcador vira uma setinha na ponta do lado em que está.
func _seta_da_ponta(cx: float, y: float, lado: float, cor: Color) -> void:
	var x := cx + lado * (BUSSOLA_LADO + 9.0)
	Desenho2D.poligono(self, PackedVector2Array([Vector2(x + lado * 6.0, y), Vector2(x - lado * 2.0, y - 5.0), Vector2(x - lado * 2.0, y + 5.0)]),
		Color(cor, 0.9 * cor.a))


## Os bandos em volta da sonda: os insetos vivos a até 320 m (menos os que já estão nela, que a tela mostra),
## juntados pelo rumo em fatias de 10°. Fatias vizinhas com gente viram um bando só; bandos de menos de 3 ficam
## de fora. Com até ULTIMOS restando na horda, guarda também onde está cada um (doc §90).
func _contar_hordas() -> void:
	_hordas.clear()
	_ultimos.clear()
	var j := jogo as Jogo
	if j == null or j.enxame == null or j.enxame.sim == null:
		return
	var eu := j.onde()
	var sim = j.enxame.sim
	if j.partida and j.partida.fase == Partida.Fase.HORDA and int(sim.na_fila()) == 0 and int(sim.vivos()) <= ULTIMOS:
		for i in sim.perto(eu, 5000.0, ULTIMOS):
			_ultimos.append(sim.posicao(i))
	var ids: PackedInt32Array = sim.perto(eu, 320.0, 900)
	if ids.size() < 3:
		return
	const FATIAS := 36
	var conta: Array[int] = []
	conta.resize(FATIAS)
	conta.fill(0)
	for i in ids:
		var p: Vector3 = sim.posicao(i)
		var dx := p.x - eu.x
		var dz := p.z - eu.z
		if dx * dx + dz * dz < 18.0 * 18.0:
			continue
		var k := int(wrapf(atan2(dx, -dz), 0.0, TAU) / TAU * FATIAS) % FATIAS
		conta[k] += 1
	# começa numa fatia vazia, para não cortar um bando no meio da volta
	var ini := conta.find(0)
	if ini < 0:
		ini = 0
	var soma := 0
	var fatias := 0
	var vx := 0.0
	var vy := 0.0
	for passo in FATIAS + 1:
		var k := (ini + passo) % FATIAS
		var n := conta[k] if passo < FATIAS else 0
		if n > 0:
			var a := (k + 0.5) / FATIAS * TAU
			soma += n
			fatias += 1
			vx += sin(a) * n
			vy += cos(a) * n
		elif soma > 0:
			if soma >= 3:
				_hordas.append([atan2(vx, vy), soma, fatias * TAU / FATIAS])
			soma = 0
			fatias = 0
			vx = 0.0
			vy = 0.0


# ---------------------------------------------------------------- avisos

## A pilha dos avisos (VISUAL-HUD §9): cada um desliza da esquerda ao entrar, apaga ao sair e anda para o lugar dele
## quando outro entra em cima.
func _avisos() -> void:
	var y := AVISOS_Y
	var k := 1.0 - exp(-14.0 * _d)
	for av: Dictionary in avisos:
		var forte: bool = av["forte"]
		var tx := 52.0 if forte else 30.0
		var subs := _quebrar(String(av["sub"]), 17 if forte else 16, AVISO_LARG - tx) if String(av["sub"]) != "" else PackedStringArray()
		var linhas := PackedStringArray()
		for l: String in av["linhas"]:
			linhas.append_array(_quebrar(l, 16, AVISO_LARG - tx))
		var alto := 26.0 + (21.0 if forte else 20.0) * subs.size() + 20.0 * linhas.size()
		if forte:
			alto = maxf(44.0, alto + 6.0)
		av["y"] = y if float(av["y"]) < 0.0 else lerpf(float(av["y"]), y, k)
		var vivo := float(av["t0"]) - float(av["t"])
		var entra := ease(clampf(vivo / 0.3, 0.0, 1.0), 0.4)
		var a := entra * clampf(float(av["t"]) / 0.6, 0.0, 1.0)
		var p := Vector2(AVISO_X - 26.0 * (1.0 - entra), float(av["y"]))
		_faixa(Rect2(Vector2(p.x - 10.0, p.y - (6.0 if forte else 3.0)), Vector2(AVISO_LARG + 40.0, alto + (12.0 if forte else 6.0))),
			Color(av["cor"]), (0.62 if forte else 0.38) * a, forte)
		if forte:
			_alerta(av, p, subs, linhas, a, vivo)
		else:
			_noticia(av, p, subs, a)
		y += alto + (14.0 if forte else 8.0)


## A faixa escura atrás de um aviso, que some para a direita (a do alerta com o filete da cor na esquerda).
func _faixa(r: Rect2, cor: Color, a: float, filete: bool) -> void:
	var fundo := Color(0.03, 0.025, 0.02, a)
	var limpo := Color(fundo, 0.0)
	draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0.0), r.end, r.position + Vector2(0.0, r.size.y)]),
		PackedColorArray([fundo, limpo, limpo, fundo]))
	if filete:
		draw_rect(Rect2(r.position, Vector2(3.0, r.size.y)), Color(cor, a / 0.62))


func _noticia(av: Dictionary, p: Vector2, subs: PackedStringArray, a: float) -> void:
	var cor: Color = av["cor"]
	var ic := String(av["i"])
	if ic != "":
		Icones.desenhar(self, ic, p + Vector2(12.0, 13.0), 18.0, Color(cor, a), 1.7)
	else:
		draw_circle(p + Vector2(12.0, 13.0), 4.0, Color(cor, a))
	_texto(p + Vector2(30.0, 19.0), String(av["titulo"]), 18, Color(cor, a))
	var y := p.y + 19.0
	for l in subs:
		y += 20.0
		_texto(Vector2(p.x + 30.0, y), l, 16, Color(BRANCO, 0.85 * a))


## O alerta: o ícone num anel (que pulsa na entrada), o título, o `sub` mais claro e as linhas.
func _alerta(av: Dictionary, p: Vector2, subs: PackedStringArray, linhas: PackedStringArray, a: float, vivo: float) -> void:
	var cor: Color = av["cor"]
	var c := p + Vector2(22.0, 22.0)
	var pulso := clampf(1.0 - vivo / 0.8, 0.0, 1.0)
	if pulso > 0.0:
		draw_arc(c, 19.0 + 14.0 * (1.0 - pulso), 0.0, TAU, 40, Color(cor, 0.6 * pulso * a), 2.0, true)
	draw_circle(c, 19.0, Color(0.0, 0.0, 0.0, 0.35 * a))
	draw_arc(c, 19.0, 0.0, TAU, 40, Color(cor, 0.85 * a), 1.6, true)
	Icones.desenhar(self, String(av["i"]), c, 24.0, Color(cor, a), 1.7, false)
	var tx := p.x + 52.0
	var y := p.y + 21.0
	_texto(Vector2(tx, y), String(av["titulo"]), 20, Color(cor, a))
	for l in subs:
		y += 21.0
		_texto(Vector2(tx, y), l, 17, Color(BRANCO, 0.95 * a))
	for l in linhas:
		y += 20.0
		_texto(Vector2(tx, y), l, 16, Color(BRANCO, 0.82 * a))


func _mordida_borda() -> void:
	if _flash <= 0.01:
		return
	var a := _flash * 0.45
	for k in 6:
		var g := 14.0 * k
		var cor := Color(0.9, 0.05, 0.02, a * (1.0 - k / 6.0))
		draw_rect(Rect2(Vector2(g, g), size - Vector2(g, g) * 2.0), cor, false, 14.0)


## O texto `t` quebrado em linhas de até `largura` pixels, no tamanho `tam`.
func _quebrar(t: String, tam: int, largura: float) -> PackedStringArray:
	tam = maxi(tam, HudTeste.TEXTO_MIN)
	var linhas := PackedStringArray()
	var atual := ""
	for p in t.split(" ", false):
		var junto := p if atual == "" else atual + " " + p
		if atual != "" and _fonte.get_string_size(junto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > largura:
			linhas.append(atual)
			atual = p
		else:
			atual = junto
	if atual != "":
		linhas.append(atual)
	return linhas


## A tela do fim (P4; VISUAL-HUD §9), a mesma para a vitória ("PLANETA ESTUDADO") e para a derrota ("SINAL PERDIDO"):
## o título e o planeta, o resumo em ícones com o número, o que foi à Terra em fichas (as espécies lidas e os projetos
## abertos) e as escolhas em cartas, sem botões: a escolhida acende (`Jogo.fim_sel`; as setas, o mouse).
const FIM_CARTA := Vector2(250.0, 112.0)
var _fim_cartas: Array[Rect2] = []


## A carta do fim debaixo de `p` (o mouse), ou -1.
func carta_do_fim(p: Vector2) -> int:
	for k in _fim_cartas.size():
		if _fim_cartas[k].has_point(p):
			return k
	return -1


func _fim(partida: Partida) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.035, 0.82))
	var cx := size.x * 0.5
	var y := size.y * 0.17
	var venceu := partida.venceu
	_texto(Vector2(cx, y), "PLANETA ESTUDADO" if venceu else "SINAL PERDIDO", 48, OURO if venceu else VERMELHO, true)
	var so: Node = jogo.get("sonda_no")
	var r: Dictionary = so.call("fim_resumo") if so else {}
	if not r.is_empty():
		y += 38.0
		_texto(Vector2(cx, y), String(r["planeta"]), 22, LARANJA, true)
	y += 30.0
	_texto(Vector2(cx, y), partida.motivo, 17, Color(BRANCO, 0.8), true)
	if not venceu and partida.estudado:
		y += 22.0
		_texto(Vector2(cx, y), "o planeta já estava estudado: o arquivo da Terra o guarda", 16, Color(OURO, 0.85), true)
	# a história (relatório §279): a Arca e a vigia respondem
	var h: Node = jogo.get("historia")
	if h:
		for l: Array in h.call("linhas_fim"):
			y += 26.0
			_texto(Vector2(cx, y), "%s: “%s”" % [String(l[0]), String(l[1])], 17, l[2] as Color, true)
	if not r.is_empty():
		# o resumo: um ícone, o número grande e o nome pequeno embaixo
		var linhas: Array = r["linhas"]
		var passo := 150.0
		var x0 := cx - passo * (linhas.size() - 1) * 0.5
		y += 62.0
		for k in linhas.size():
			var l: Array = linhas[k]
			var c := Vector2(x0 + passo * k, y)
			Icones.desenhar(self, String(l[0]), c, 30.0, Color(BRANCO, 0.75), 1.6)
			_texto(c + Vector2(0.0, 50.0), String(l[1]), 30, BRANCO, true)
			_texto(c + Vector2(0.0, 74.0), String(l[2]), 16, APAGADO, true)
		y += 112.0
		# o que foi à Terra: a Terra e as fichas
		var fichas: Array = []
		for e: String in r["especies"]:
			fichas.append(["inseto", e, VERDE])
		for pr: Array in r["projetos"]:
			fichas.append([String(pr[0]) if Icones.D.has(String(pr[0])) else "terra", String(pr[1]), OURO])
		if not fichas.is_empty():
			y += 30.0
			Icones.desenhar(self, "terra", Vector2(cx, y), 26.0, OURO, 1.5)
			y += 36.0
			_fichas(fichas, cx, y)
			y += 40.0
	# as escolhas
	var opcoes := [["seta", "próximo planeta"]]
	if venceu:
		opcoes.append(["sonda", "ficar aqui"])
	var sel: int = clampi(int(jogo.get("fim_sel")), 0, opcoes.size() - 1)
	var vao := 30.0
	var largura := FIM_CARTA.x * opcoes.size() + vao * (opcoes.size() - 1)
	var top := maxf(y + 40.0, size.y * 0.68)
	_fim_cartas.clear()
	for k in opcoes.size():
		var rr := Rect2(Vector2(cx - largura * 0.5 + (FIM_CARTA.x + vao) * k, top), FIM_CARTA)
		_fim_cartas.append(rr)
		_carta_fim(rr, String(opcoes[k][0]), String(opcoes[k][1]), k == sel)


## Uma fileira de fichas centrada em `cx`: o ícone e o nome, num contorno de pílula.
func _fichas(fichas: Array, cx: float, y: float) -> void:
	var larguras: Array[float] = []
	var total := 0.0
	for f: Array in fichas:
		var w := 44.0 + _fonte.get_string_size(String(f[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		larguras.append(w)
		total += w
	total += 12.0 * (fichas.size() - 1)
	var x := cx - total * 0.5
	for k in fichas.size():
		var f: Array = fichas[k]
		var cor: Color = f[2]
		var rr := Rect2(Vector2(x, y - 17.0), Vector2(larguras[k], 34.0))
		var caixa := StyleBoxFlat.new()
		caixa.bg_color = Color(cor, 0.08)
		caixa.border_color = Color(cor, 0.55)
		caixa.set_border_width_all(1)
		caixa.set_corner_radius_all(17)
		caixa.anti_aliasing = true
		draw_style_box(caixa, rr)
		Icones.desenhar(self, String(f[0]), Vector2(x + 20.0, y), 18.0, cor, 1.7, false)
		_texto(Vector2(x + 34.0, y + 6.0), String(f[1]), 17, Color(BRANCO, 0.95))
		x += larguras[k] + 12.0


## A carta de uma escolha: o ícone grande e o nome; a escolhida com a borda laranja e o brilho (a do card do menu).
func _carta_fim(r: Rect2, icone: String, nome: String, sel: bool) -> void:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.055, 0.047, 0.039, 0.92 if sel else 0.6)
	caixa.border_color = LAR if sel else Color(BRANCO, 0.18)
	caixa.set_border_width_all(2 if sel else 1)
	caixa.set_corner_radius_all(14)
	caixa.anti_aliasing = true
	if sel:
		caixa.shadow_color = Color(1.0, 0.6, 0.24, 0.25 + 0.08 * sin(_t * 4.0))
		caixa.shadow_size = 22
	draw_style_box(caixa, r)
	var cor := LAR if sel else Color(BRANCO, 0.5)
	Icones.desenhar(self, icone, r.position + Vector2(r.size.x * 0.5, 42.0), 36.0, cor, 1.6)
	_texto(r.position + Vector2(r.size.x * 0.5, 92.0), nome, 20, BRANCO if sel else APAGADO, true)
