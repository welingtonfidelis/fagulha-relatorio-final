class_name HudJogo
extends Control
## A tela da sonda (relatório §149; GDD §15), no caminho C que ele escolheu (docs/VISUAL-HUD.md §7): pouco texto,
## ícones e medidores, nenhum botão na tela. A bússola fina no alto; em volta da mira só o calor das metralhadoras (à
## direita) e a recarga do canhão (à esquerda); as vidas da sonda e do drone em cima à direita; a munição das armas
## em quadrinhos embaixo à direita e os destacáveis embaixo à esquerda. O resto (a experiência, o estudo no lugar, o
## conserto e o menu) a `ModoSonda` desenha pela `TelaSonda` e pelo `MenuOficina`. Mais as notícias, os cartões da
## direita (P4: as espécies, os projetos da Terra), o vermelho da mordida e a tela do fim. O ponto da mira é do
## `HudTeste`.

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
const LUGARES_PERTO := 200.0  # os lugares entram na bússola a essa distância
const DESCE := 54.0  # quanto o título da fase desce com a bússola em cima
## As cores do caminho C (as dos rascunhos, tools/rascunhos_hud2.py `CSS_C`).
const BRANCO := Color(0.957, 0.945, 0.918)
const CIANO := Color(0.435, 0.878, 1.0)
const LAR := Color(1.0, 0.604, 0.235)
const VER := Color(1.0, 0.322, 0.282)
const POUCA := Color(1.0, 0.55, 0.45)  # a munição no fim
const TILE := 58.0  # o quadrinho de cantos cortados
const TILE_VAO := 6.0
const MARGEM := 28.0  # dos quadrinhos até a beira da tela
const VIDA_LARG := 230.0  # as linhas da vida, em cima à direita
const MIRA_R := 40.0  # os arcos em volta da mira

var jogo: Node  # o Jogo
var _fonte: Font
var _noticias: Array = []  # [título, linha de baixo, tempo que falta]
var _flash := 0.0
var _t := 0.0
var _hordas: Array = []  # [rumo, quantos, largura em rad]: os bandos de insetos em volta da sonda, contados de tempos em tempos
const ULTIMOS := 5  # com até tantos restando na horda (e ninguém mais para sair), a bússola marca cada um (doc §90)
var _ultimos: Array[Vector3] = []
var _hordas_t := 0.0
## Os cartões da direita (P4): a espécie que chega na horda, a espécie catalogada, o projeto que a Terra mandou, o
## último estudo pedido. Até `CARTOES` na tela, um embaixo do outro, cada um por `CARTAO_T` s; o resto espera na fila.
const CARTAO_T := 7.0
const CARTOES := 3
const CARTAO_LARGURA := 400.0
var cartoes: Array[Dictionary] = []  # {cabeca, titulo, linhas, cor, t}
var _d := 0.0  # o tempo de verdade do último quadro
var _rastros := {}  # a linha da vida -> [o que ela ainda mostra, s desde o último dano]: o pedaço vermelho do dano


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font


## Uma notícia ("o drone saiu", "conserto pedido"): fica 7 s na lista da esquerda.
func noticia(titulo: String, sub := "") -> void:
	_noticias.push_front([titulo, sub, 7.0])
	if _noticias.size() > 5:
		_noticias.resize(5)


## Um cartão na direita da tela (P4): `cabeca` pequena em cima, o `titulo` grande e as `linhas` (quebradas na largura),
## por `segundos` (o diário de uma caixa-preta, P5, fica mais).
func cartao(cabeca: String, titulo: String, linhas: Array, cor: Color, segundos := CARTAO_T) -> void:
	cartoes.append({"cabeca": cabeca, "titulo": titulo, "linhas": linhas, "cor": cor, "t": segundos, "t0": segundos})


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
	for n: Array in _noticias:
		n[2] = float(n[2]) - d
	_noticias = _noticias.filter(func(n: Array) -> bool: return float(n[2]) > 0.0)
	var menu := jogo != null and (jogo as Jogo).sonda_no != null and (jogo as Jogo).sonda_no.menu
	for k in mini(CARTOES, cartoes.size()):
		if not menu:  # (com o menu aberto, os cartões esperam: o card dele fica no lugar)
			cartoes[k]["t"] = float(cartoes[k]["t"]) - d
	cartoes = cartoes.filter(func(c: Dictionary) -> bool: return float(c["t"]) > 0.0)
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


## Texto com as imagens dos botões (`{acao}`), centrado em `x`.
func _botoes(x: float, y: float, t: String, tam: int, cor: Color) -> void:
	tam = maxi(tam, HudTeste.TEXTO_MIN)
	var w := Botoes.largura(t, _fonte, tam)
	Botoes.desenhar(self, _fonte, Vector2(x - w * 0.5, y), t, tam, cor)


func _draw() -> void:
	var partida: Partida = jogo.get("partida")
	if partida == null:
		return
	_mordida_borda()
	var fim := partida.fase == Partida.Fase.FIM
	HudTeste.aviso_y = 90.0 + DESCE + 48.0
	var so: ModoSonda = (jogo as Jogo).sonda_no
	var menu := so != null and so.menu
	HudTeste.mira_ponto = true
	HudTeste.mira_some = menu or fim or not (jogo as Jogo).pilotando()
	if not fim and not menu:
		_bussola(partida)
	if so and not fim:
		so.desenhar_tela(self)
	if so and not fim and not menu:
		_sonda(so)  # (com o menu aberto, a sonda está na oficina: a tela é a dele)
	_lista_noticias()
	if not fim and not menu:
		_desenhar_cartoes()
	if fim:
		_fim(partida)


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


## Em cima à direita: a vida da sonda (branca) e a do drone (ciano), cada uma com o ícone na frente. O dano recente
## fica vermelho na linha meio segundo e desce devagar.
func _vidas(so: ModoSonda) -> void:
	var c := so.corpo
	var sem_corpo := c == null or c.destruido
	var q := 0.0 if sem_corpo else clampf(c.vida / c.vida_max, 0.0, 1.0)
	_linha_vida(31.0, "corpo_perdido" if sem_corpo else "sonda", q, _rastro("sonda", q), BRANCO)
	var dr := so.drone
	var qd := 0.0 if dr == null else clampf(dr.vida / dr.vida_max, 0.0, 1.0)
	_linha_vida(59.0, "drone", qd, _rastro("drone", qd), CIANO)


func _linha_vida(y: float, icone: String, q: float, vista: float, cor: Color) -> void:
	var x1 := size.x - 30.0
	var x0 := x1 - VIDA_LARG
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


## Em volta da mira, só dois arcos (o pedido dele): o calor das metralhadoras à direita e a recarga do canhão à
## esquerda, os dois enchendo de baixo para cima.
func _mira(p: Pilotagem, so: ModoSonda) -> void:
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
			var carga := 1.0 - clampf(a.canhao_espera / SondaArmas.CANHAO_ESPERA, 0.0, 1.0)
			_arco(c, 140.0, 140.0 + 80.0 * carga, Color(BRANCO, 0.95 if carga >= 1.0 else 0.6))


## Um arco da mira, de `de` a `ate` graus (0 à direita, crescendo no sentido do relógio), com a sombra embaixo.
func _arco(c: Vector2, de: float, ate: float, cor: Color) -> void:
	var n := maxi(4, ceili(absf(ate - de) / 4.0))
	draw_arc(c, MIRA_R, deg_to_rad(de), deg_to_rad(ate), n, Color(0, 0, 0, 0.3 * cor.a), 5.0, true)
	draw_arc(c, MIRA_R, deg_to_rad(de), deg_to_rad(ate), n, cor, 3.0, true)


## Embaixo à direita: um quadrinho por arma instalada, com o medidor (a munição, o tanque, a recarga) e o número em
## cima (o que sobra na reserva).
func _armas(p: Pilotagem, so: ModoSonda) -> void:
	var a := so.armas
	var q: Array[Dictionary] = []
	var balas := p.balas_estoque
	var fb := 1.0 if balas < 0 else float(balas) / SondaArmas.BALAS
	q.append({"i": "metralhadora2" if so.compradas.has("metralhadora2") else "metralhadora", "barra": fb,
		"cor_med": BRANCO if fb > 0.2 else POUCA, "n": str(balas) if balas >= 0 else "", "vazio": balas == 0})
	if a and a.tem.has("canhao"):
		q.append({"i": "canhao", "barra": float(a.obuses) / SondaArmas.OBUSES, "cor_med": BRANCO if a.obuses > SondaArmas.OBUSES / 5 else POUCA,
			"n": str(a.obuses), "vazio": a.obuses <= 0})
	if not p.sem_foguetes:
		var cabe := p.foguetes_max()
		q.append({"i": "foguetes", "pips": [_municao(p.foguetes, cabe, p.recarga, Num.ANDADOR_RECARGA), cabe],
			"n": str(p.reserva_foguetes) if p.reserva_foguetes >= 0 else "", "vazio": p.foguetes + maxi(0, p.reserva_foguetes) == 0})
	if a and a.tem.has("morteiro"):
		var cabe_m := mini(SondaArmas.MORTEIROS, a.morteiros + a.reserva_morteiros)
		var cheios := a.morteiros if a.morteiro_recarga <= 0.0 else floori(cabe_m * (1.0 - a.morteiro_recarga / SondaArmas.MORTEIRO_RECARGA))
		q.append({"i": "morteiro", "pips": [cheios, SondaArmas.MORTEIROS], "n": str(a.reserva_morteiros), "aceso": a.mirando_morteiro,
			"vazio": a.morteiros + a.reserva_morteiros == 0})
	if a and a.tem.has("lanca_chamas"):
		q.append({"i": "lanca_chamas", "barra": a.tanque, "cor_med": Color(LAR, 0.4) if a.seco else LAR, "n": "%ds" % ceili(a.reserva_chama),
			"aceso": a.queimando, "vazio": a.seco and a.reserva_chama <= 0.0})
	var espera := clampf(p.pancada_espera / Num.MAQUINA_PANCADA_ESPERA, 0.0, 1.0)
	q.append({"i": "pancada", "barra": 1.0 - espera, "cor_med": BRANCO if espera <= 0.0 else Color(BRANCO, 0.55)})
	var x := size.x - MARGEM - q.size() * TILE - (q.size() - 1) * TILE_VAO
	for t in q:
		_quadrinho(Vector2(x, size.y - MARGEM - TILE), t)
		x += TILE + TILE_VAO


## Embaixo à esquerda: os destacáveis e o pulso do drone (só os instalados), com a energia, a vida ou quantas sobram.
## Aceso (a borda ciano) enquanto está fora, lutando.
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
		q.append({"i": "minas", "pips": [a.minas, SondaArmas.MINAS], "vazio": a.minas <= 0})
	if a.tem.has("pulso"):
		var pronto := a.pulso_espera <= 0.0
		q.append({"i": "pulso", "barra": 1.0 - a.pulso_espera / SondaArmas.PULSO_ESPERA, "cor_med": BRANCO if pronto else Color(BRANCO, 0.55),
			"cor": BRANCO if pronto else Color(BRANCO, 0.6)})
	var x := MARGEM
	for t in q:
		_quadrinho(Vector2(x, size.y - MARGEM - TILE), t)
		x += TILE + TILE_VAO


## Um quadrinho (os mini ícones do caminho A, no C): o fundo escuro de cantos cortados, o ícone, o medidor embaixo
## ("barra" de 0 a 1 ou "pips" [cheios, de]) e o número em cima ("n"). "aceso": a borda ciano; "vazio": apagado.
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
	elif t.has("pips"):
		var pp: Array = t["pips"]
		var de := int(pp[1])
		var vao := 2.0 if de <= 8 else 1.5
		var pw := minf(4.0, (46.0 - vao * (de - 1)) / de)
		var x := pos.x + (TILE - (pw * de + vao * (de - 1))) * 0.5
		for i in de:
			draw_rect(Rect2(x + i * (pw + vao), ym - 1.0, pw, 5.0), BRANCO if i < int(pp[0]) else Color(BRANCO, 0.2))
	if String(t.get("n", "")) != "":
		_texto(Vector2(pos.x + TILE * 0.5, pos.y - 7.0), String(t["n"]), 16, POUCA if vazio else Color(BRANCO, 0.85), true)


## Quantas marquinhas de munição cheias: as que há ou, recarregando, as que a recarga já encheu.
static func _municao(tem: int, cabe: int, recarga: float, total: float) -> int:
	if recarga > 0.0:
		return floori(cabe * (1.0 - recarga / total))
	return tem


# ---------------------------------------------------------------- a bússola (doc §36; VISUAL-HUD §7)

## A bússola no alto: uma linha fina com 180° de horizonte em volta da câmera (norte = -Z, leste = +X), sem letras e
## sem distâncias. O norte é o traço laranja; para onde a câmera olha, o traço embaixo do meio. Na linha:
## - as hordas: um traço vermelho grosso da largura do bando; os últimos de uma horda, pontos vermelhos piscando;
## - os lugares de pesquisa ainda não lidos a até 200 m e os que uma caixa-preta mostrou (P5): o losango ciano
##   (vazado e apagado, fechado agora); o último estudo (P4), o losango de ouro, de qualquer distância;
## - a base (a casinha), os ninhos vivos a até 450 m (doc §37), os destroços com a caixa-preta por ler (P5), os
##   coletores sendo mordidos e o corpo da sonda que virou sucata: pontos, cada um na sua cor.
## O que importa e está atrás (as hordas, o último estudo, o corpo caído) vira uma setinha na ponta do lado dele. Ao
## lado direito da linha, na luta, quantas espécies desconhecidas vieram na horda.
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
	for l in lugares:
		if lidos.has(int(l["id"])):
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
	# as espécies desconhecidas da horda de agora
	var desc := j.sonda_no.desconhecidas_na_luta() if j.sonda_no else 0
	if desc > 0:
		var pe := Vector2(cx + BUSSOLA_LADO + 30.0, y0)
		Icones.desenhar(self, "desconhecido", pe, 22.0, Color(BRANCO, 0.75), 1.6)
		_texto(pe + Vector2(16.0, 6.0), str(desc), 16, Color(BRANCO, 0.8))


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

func _lista_noticias() -> void:
	var y := 276.0
	for n: Array in _noticias:
		var a := clampf(float(n[2]), 0.0, 1.0)
		_texto(Vector2(24, y), String(n[0]), 18, Color(LARANJA, a))
		y += 21.0
		if String(n[1]) != "":
			_texto(Vector2(24, y), String(n[1]), 16, Color(1, 1, 1, 0.85 * a))
			y += 20.0
		y += 8.0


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


## Os cartões (P4), na direita, embaixo da vida do drone: um fundo escuro com a faixa da cor na esquerda.
func _desenhar_cartoes() -> void:
	var x := size.x - 24.0 - CARTAO_LARGURA
	var y := 104.0
	for k in mini(CARTOES, cartoes.size()):
		var c: Dictionary = cartoes[k]
		var a := clampf(float(c["t"]) / 0.6, 0.0, 1.0) * clampf((float(c.get("t0", CARTAO_T)) - float(c["t"])) / 0.25, 0.0, 1.0)
		var cor: Color = c["cor"]
		var linhas := PackedStringArray()
		for l: String in c["linhas"]:
			linhas.append_array(_quebrar(l, 17, CARTAO_LARGURA - 34.0))
		var h := 66.0 + 21.0 * linhas.size()
		var r := Rect2(Vector2(x, y), Vector2(CARTAO_LARGURA, h))
		draw_rect(r, Color(0.03, 0.04, 0.05, 0.8 * a))
		draw_rect(Rect2(r.position, Vector2(4.0, h)), Color(cor, a))
		_texto(Vector2(x + 18.0, y + 24.0), String(c["cabeca"]), 16, Color(cor, 0.9 * a))
		_texto(Vector2(x + 18.0, y + 52.0), String(c["titulo"]), 24, Color(1, 1, 1, a))
		var yl := y + 76.0
		for l in linhas:
			_texto(Vector2(x + 18.0, yl), l, 17, Color(1, 1, 1, 0.88 * a))
			yl += 21.0
		y += h + 10.0


## A tela do fim (P4), a mesma para a vitória ("PLANETA ESTUDADO") e para a derrota ("SINAL PERDIDO"): o resumo da
## partida, o que foi à Terra nela e o próximo planeta.
func _fim(partida: Partida) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.035, 0.8))
	var cx := size.x * 0.5
	var y := size.y * 0.2
	var venceu := partida.venceu
	_texto(Vector2(cx, y), "PLANETA ESTUDADO" if venceu else "SINAL PERDIDO", 48, OURO if venceu else VERMELHO, true)
	y += 40.0
	_texto(Vector2(cx, y), partida.motivo, 20, Color(1, 1, 1, 0.9), true)
	if not venceu and partida.estudado:
		y += 26.0
		_texto(Vector2(cx, y), "o planeta já estava estudado: o arquivo da Terra o guarda", 17, Color(OURO, 0.85), true)
	var so: Node = jogo.get("sonda_no")
	if so:
		var r: Dictionary = so.call("fim_resumo")
		y += 46.0
		_texto(Vector2(cx, y), String(r["planeta"]), 24, LARANJA, true)
		y += 16.0
		for l: Array in r["linhas"]:
			y += 30.0
			_texto(Vector2(cx - 14.0, y), String(l[0]), 19, Color(1, 1, 1, 0.8), false, true)
			_texto(Vector2(cx + 14.0, y), String(l[1]), 19, Color(1, 1, 1, 0.98))
		y += 54.0
		_texto(Vector2(cx, y), "O QUE FOI À TERRA", 16, Color(OURO, 0.85), true)
		var esp: Array = r["especies"]
		var proj: Array = r["projetos"]
		var linhas := PackedStringArray()
		linhas.append_array(_quebrar("espécies lidas: %s" % (", ".join(esp) if not esp.is_empty() else "nenhuma nova"), 19, 900.0))
		linhas.append_array(_quebrar("projetos abertos: %s" % (", ".join(proj) if not proj.is_empty() else "nenhum novo"), 19, 900.0))
		for l in linhas:
			y += 28.0
			_texto(Vector2(cx, y), l, 19, Color(1, 1, 1, 0.9), true)
	var t := "{pular} próximo planeta" + ("        {agir} ficar neste planeta" if venceu else "")
	_botoes(cx, y + 70.0, t, 22, Color(1, 1, 1, 0.95))
