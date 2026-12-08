class_name HudJogo
extends Control
## A tela da sonda (relatório §149; GDD §15): a bússola no alto (doc §36) com os lugares; o que a `ModoSonda`
## desenha (a experiência, o estudo, o drone, o conserto e o menu); o quadro da sonda embaixo à esquerda; as notícias,
## os cartões da direita (P4: as espécies, os projetos da Terra), o vermelho da mordida e a tela do fim. A mira
## continua com o `HudTeste`.

const LARANJA := Color(1.0, 0.62, 0.3)
const AZUL := Color(0.5, 0.9, 1.0)
const VERMELHO := Color(1.0, 0.28, 0.2)
const SOMBRA := Color(0, 0, 0, 0.55)
const CASA := Color(1.0, 0.82, 0.5)
const OURO := Color(1.0, 0.8, 0.35)  # a Terra: os projetos e o último estudo (P4)
const VERDE := Color(0.55, 1.0, 0.6)  # as espécies catalogadas (P4)
const FERRUGEM := Color(0.95, 0.45, 0.33)  # os destroços das sondas de antes e as caixas-pretas (P5)
const BUSSOLA_Y := 34.0  # a linha das letras da bússola
const BUSSOLA_MEIA := PI / 3.0  # a faixa mostra 120° de horizonte
const BUSSOLA_LADO := 260.0  # metade da largura da faixa, em pixels
const NINHO := Color(0.78, 0.45, 0.3)  # os ninhos na bússola (doc §37)
const NINHOS_PERTO := 450.0
const LUGARES_PERTO := 200.0  # os lugares entram na bússola a essa distância
const DESCE := 54.0  # quanto o título da fase desce com a bússola em cima

var jogo: Node  # o Jogo
var _fonte: Font
var _noticias: Array = []  # [título, linha de baixo, tempo que falta]
var _flash := 0.0
var _t := 0.0
var _hordas: Array = []  # [rumo, quantos]: os bandos de insetos em volta da sonda, contados de tempos em tempos
const ULTIMOS := 5  # com até tantos restando na horda (e ninguém mais para sair), a bússola marca cada um (doc §90)
var _ultimos: Array[Vector3] = []
var _hordas_t := 0.0
## Os cartões da direita (P4): a espécie que chega na horda, a espécie catalogada, o projeto que a Terra mandou, o
## último estudo pedido. Até `CARTOES` na tela, um embaixo do outro, cada um por `CARTAO_T` s; o resto espera na fila.
const CARTAO_T := 7.0
const CARTOES := 3
const CARTAO_LARGURA := 400.0
var cartoes: Array[Dictionary] = []  # {cabeca, titulo, linhas, cor, t}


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
	_t += d
	_flash = maxf(0.0, _flash - d * 1.6)
	for n: Array in _noticias:
		n[2] = float(n[2]) - d
	_noticias = _noticias.filter(func(n: Array) -> bool: return float(n[2]) > 0.0)
	for k in mini(CARTOES, cartoes.size()):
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
	if not fim:
		_bussola(partida)
	var so: Node = jogo.get("sonda_no")
	if so and not fim:
		so.call("desenhar_tela", self)
	if (jogo as Jogo).pilotando() and not fim and not (so and bool(so.get("menu"))):
		_andador()  # (com a lista de conserto e melhorias aberta, o quadro da máquina sai: ela cobre o canto)
	_lista_noticias()
	if not fim:
		_desenhar_cartoes()
	if fim:
		_fim(partida)


## Para a `ModoSonda` e a `DiaNoite` escreverem na tela com a mesma letra.
func escrever(p: Vector2, t: String, tam: int, cor: Color, meio := false, direita := false) -> void:
	_texto(p, t, tam, cor, meio, direita)


# ---------------------------------------------------------------- a sonda

## O quadro da sonda (doc §104, a G5): embaixo à esquerda, o nome e a vida e uma linha por gatilho, cada uma com o
## botão, a arma e o estado dela na ponta (o calor, a recarga, as marquinhas da munição). Embaixo do quadro, os
## botões que não são de arma (`ModoSonda.botoes`).
func _andador() -> void:
	var p: Pilotagem = (jogo as Jogo).pilotada()
	if p == null:
		return
	var linhas := _linhas_maquina(p)
	var w := 400.0
	var h := 58.0 + 27.0 * linhas.size()
	var r := Rect2(Vector2(16.0, size.y - 38.0 - h), Vector2(w, h))
	draw_rect(r, Color(0.03, 0.04, 0.04, 0.66))
	draw_rect(r, Color(1, 1, 1, 0.16), false, 1.0)
	var x := r.position.x + 14.0
	var fim := r.end.x - 14.0
	var y := r.position.y + 24.0
	# o nome e a vida
	var q := clampf(p.vida / p.vida_max, 0.0, 1.0)
	var cor := Color(0.95, 0.85, 0.6).lerp(LARANJA, smoothstep(0.6, 0.35, q)).lerp(VERMELHO, smoothstep(0.35, 0.15, q))
	if q < 0.3 and fmod(_t, 0.6) < 0.3:
		cor = cor.darkened(0.4)
	_texto(Vector2(x, y), p.nome.to_upper(), 18, Color(1, 1, 1, 0.95))
	_texto(Vector2(fim, y), "%d de %d" % [ceili(p.vida), roundi(p.vida_max)], HudTeste.TEXTO_MIN, Color(cor, 0.95), false, true)
	var rv := Rect2(Vector2(x, y + 8.0), Vector2(fim - x, 10.0))
	draw_rect(rv.grow(1.5), SOMBRA)
	draw_rect(Rect2(rv.position, Vector2(rv.size.x * q, rv.size.y)), cor)
	y += 46.0
	# uma linha por gatilho
	for ln: Dictionary in linhas:
		if ln.has("b"):
			Botoes.desenhar(self, _fonte, Vector2(x, y), String(ln["b"]), HudTeste.TEXTO_MIN, Color(1, 1, 1, 0.92), -1, 4)
		var xi := fim
		if ln.has("marcas"):
			var m: Array = ln["marcas"]
			xi = HudTeste.marcas(self, fim, y + 1.0, int(m[0]), int(m[1]), ln.get("cor", LARANJA)) - 10.0
		elif ln.has("barra"):
			var bw := 96.0
			var rb := Rect2(Vector2(fim - bw, y - 9.0), Vector2(bw, 8.0))
			draw_rect(rb.grow(1.0), SOMBRA)
			draw_rect(Rect2(rb.position, Vector2(bw * clampf(float(ln["barra"]), 0.0, 1.0), rb.size.y)), ln.get("cor", Color(0.95, 0.85, 0.6)))
			xi = rb.position.x - 10.0
		if String(ln.get("nota", "")) != "":
			_texto(Vector2(xi, y), String(ln["nota"]), HudTeste.TEXTO_MIN, ln.get("cor_nota", Color(1, 1, 1, HudTeste.ALFA_MIN)), false, true)
		y += 27.0
	Botoes.desenhar(self, _fonte, Vector2(24.0, size.y - 14.0), botoes_andar(p), HudTeste.TEXTO_MIN, Color(1, 1, 1, 0.85), -1, 4)


## As linhas do quadro: "b" o botão e a arma; na ponta "barra" (0 a 1) ou "marcas" ([tem, cabe]), com a "cor"; e a
## "nota" antes delas.
func _linhas_maquina(p: Pilotagem) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var creme := Color(0.95, 0.85, 0.6)
	r.append(_linha_metralha(p))
	if not p.sem_foguetes:
		var nota_f := "recarregando" if p.recarga > 0.0 else ""
		var cor_f := Color(1, 1, 1, HudTeste.ALFA_MIN)
		if p.reserva_foguetes >= 0 and p.recarga <= 0.0:
			# a reserva que ainda enche as caixas (relatório §157)
			nota_f = "acabaram" if p.foguetes + p.reserva_foguetes == 0 else "reserva %d" % p.reserva_foguetes
			if p.reserva_foguetes == 0:
				cor_f = Color(1, 0.6, 0.5)
		r.append({"b": "{granada} foguetes", "marcas": [_municao(p.foguetes, Num.ANDADOR_FOGUETES, p.recarga, Num.ANDADOR_RECARGA), Num.ANDADOR_FOGUETES],
			"nota": nota_f, "cor_nota": cor_f})
	if p.jogo and p.jogo.sonda_no and p.jogo.sonda_no.armas:
		r.append_array(p.jogo.sonda_no.armas.linhas())  # o canhão, o morteiro e o lança-chamas (relatório §155)
	# a pancada (doc §67): a barra enche até a próxima
	var pronta := p.pancada_espera <= 0.0
	r.append({"b": "{espada} pancada", "barra": 1.0 - clampf(p.pancada_espera / Num.MAQUINA_PANCADA_ESPERA, 0.0, 1.0),
		"cor": creme if pronta else Color(1, 1, 1, 0.35), "nota": "pronta" if pronta else ""})
	return r


## A metralhadora (doc §95): a barra do calor, do creme ao vermelho; fervendo, pisca.
func _linha_metralha(p: Pilotagem) -> Dictionary:
	var cor := Color(0.95, 0.85, 0.6).lerp(LARANJA, smoothstep(0.45, 0.75, p.calor)).lerp(VERMELHO, smoothstep(0.82, 0.98, p.calor))
	if p.fervendo:
		cor = VERMELHO if fmod(_t, 0.4) < 0.2 else VERMELHO.darkened(0.45)
	var nota := "fervendo: solte" if p.fervendo else ("quente" if p.calor > 0.7 else "")
	var cor_nota := Color(1, 0.6, 0.5) if p.fervendo else Color(1, 1, 1, HudTeste.ALFA_MIN)
	if p.balas_estoque >= 0 and not p.fervendo:
		# as balas contadas (relatório §157)
		var balas := "sem balas" if p.balas_estoque == 0 else "%d balas" % p.balas_estoque
		nota = balas if nota == "" else "%s · %d" % [nota, p.balas_estoque]
		if p.balas_estoque < SondaArmas.BALAS * 0.2:
			cor_nota = Color(1, 0.6, 0.5)
	return {"b": "{atirar} metralhadora", "barra": p.calor, "cor": cor, "nota": nota, "cor_nota": cor_nota}


## Quantas marquinhas de munição cheias: as que há ou, recarregando, as que a recarga já encheu.
static func _municao(tem: int, cabe: int, recarga: float, total: float) -> int:
	if recarga > 0.0:
		return floori(cabe * (1.0 - recarga / total))
	return tem


## Os botões que não são de arma, embaixo do quadro (doc §104), os da `ModoSonda`.
static func botoes_andar(p: Pilotagem) -> String:
	if p.jogo and p.jogo.sonda_no:
		return p.jogo.sonda_no.botoes()
	return ""


# ---------------------------------------------------------------- a bússola (doc §36)

## A bússola no alto, como a do Fagulha: 120° de horizonte em volta da câmera (norte = -Z, leste = +X). Na faixa:
## - a casa: o módulo, sempre (some com a sonda ao lado dele);
## - as hordas: cada bando de insetos em volta da sonda, com quantos são, e os últimos de uma horda;
## - os lugares de pesquisa ainda não lidos a até 200 m, o mais perto com a distância, e os que uma caixa-preta
##   mostrou (P5), de qualquer distância;
## - os destroços das sondas de antes já vistos e com a caixa-preta por ler (P5), apagados;
## - os coletores sendo mordidos;
## - os ninhos vivos a até 450 m (doc §37);
## - o corpo da sonda que virou sucata.
## O que está fora dos 120° vira uma setinha na ponta do lado em que está.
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
	draw_rect(Rect2(cx - BUSSOLA_LADO, y0 - 20.0, BUSSOLA_LADO * 2.0, 48.0), Color(0, 0.03, 0.05, 0.46))
	var letras := ["N", "L", "S", "O"]
	for k in 24:
		var graus := k * 15
		var off := wrapf(deg_to_rad(float(graus)) - rumo, -PI, PI)
		if absf(off) > BUSSOLA_MEIA:
			continue
		var f := smoothstep(0.0, 1.0, clampf((BUSSOLA_MEIA - absf(off)) / deg_to_rad(15.0), 0.0, 1.0))  # some nas pontas
		var x := cx + off * escala
		var comp := 10.0 if graus % 45 == 0 else 5.0
		draw_line(Vector2(x, y0 + 4.0), Vector2(x, y0 + 4.0 + comp), Color(1, 1, 1, 0.8 * f), 1.5, true)
		if graus % 90 == 0:
			var letra: String = letras[graus / 90]
			var w := _fonte.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(_fonte, Vector2(x - w * 0.5, y0 - 4.0), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, (1.0 if letra == "N" else 0.8) * f))
	var ym := y0 + 12.0  # a linha dos marcadores
	# os lugares de pesquisa
	var lidos := partida.pesquisa.lugares
	var perto := INF
	var x_perto := 0.0
	var lugares: Array[Dictionary] = j.planeta.lugares if j.planeta else ([] as Array[Dictionary])
	var fid := j.sonda_no.final_id if j.sonda_no else -1
	for l in lugares:
		if lidos.has(int(l["id"])):
			continue
		var p: Vector3 = l["pos"]
		var dist := Vector2(p.x - eu.x, p.z - eu.z).length()
		if int(l["id"]) == fid:
			_marca_final(p, dist, eu, rumo, cx, ym, escala)
			continue
		# o lugar que uma caixa-preta mostrou (P5) fica na bússola de qualquer distância, com a distância
		var revelado := bool(l.get("revelado", false))
		if dist < 6.0 or (dist > LUGARES_PERTO and not revelado):
			continue
		var off := _rumo_de(p, eu, rumo)
		if bool(l.get("dorme", false)):
			# fechado agora (a sonda, relatório §161): um losango vazado e apagado, na cor de quando ele abre
			if absf(off) <= BUSSOLA_MEIA:
				var pd := Vector2(cx + off * escala, ym)
				var cor_d := Color(0.6, 0.65, 1.0, 0.55) if String(l.get("quando", "")) == "noite" else Color(1.0, 0.85, 0.5, 0.55)
				draw_polyline(PackedVector2Array([pd + Vector2(0, -6), pd + Vector2(4.5, 0), pd + Vector2(0, 6), pd + Vector2(-4.5, 0), pd + Vector2(0, -6)]), cor_d, 1.5, true)
				if revelado and dist > LUGARES_PERTO:
					_texto(pd + Vector2(8.0, -2.0), "%d m" % roundi(dist), 11, Color(cor_d, 0.8))
			elif revelado:
				_seta_da_ponta(cx, ym, signf(off), Color(AZUL, 0.5))
			continue
		if absf(off) > BUSSOLA_MEIA:
			_seta_da_ponta(cx, ym, signf(off), AZUL)
			continue
		var pl := Vector2(cx + off * escala, ym)
		Desenho2D.poligono(self, PackedVector2Array([pl + Vector2(0, -8), pl + Vector2(5.5, 0), pl + Vector2(0, 8), pl + Vector2(-5.5, 0)]), AZUL)
		Desenho2D.poligono(self, PackedVector2Array([pl + Vector2(0, -3.5), pl + Vector2(2.4, 0), pl + Vector2(0, 3.5), pl + Vector2(-2.4, 0)]), Color(0.9, 1.0, 1.0))
		if revelado and dist > LUGARES_PERTO:
			_texto(pl + Vector2(8.0, -2.0), "%d m" % roundi(dist), 11, Color(AZUL, 0.8))
			continue
		if dist < perto:
			perto = dist
			x_perto = pl.x
	if perto < INF:
		_texto(Vector2(x_perto + 8.0, ym - 2.0), "%d m" % roundi(perto), 11, Color(AZUL, 0.95))
	# os destroços das sondas de antes (P5), depois de vistos e até a caixa-preta ser lida: a sonda, apagada
	if j.sonda_no and j.sonda_no.destrocos:
		for d: Dictionary in j.sonda_no.destrocos.lista:
			if not bool(d["visto"]) or bool(d["lido"]):
				continue
			var pd: Vector3 = d["pos"]
			var dd := Vector2(pd.x - eu.x, pd.z - eu.z).length()
			if dd < 6.0:
				continue
			var off_d := _rumo_de(pd, eu, rumo)
			if absf(off_d) > BUSSOLA_MEIA:
				_seta_da_ponta(cx, ym, signf(off_d), Color(FERRUGEM, 0.5))
				continue
			var pq := Vector2(cx + off_d * escala, ym)
			_icone_maquina(pq, Color(FERRUGEM, 0.55))
			_texto(pq + Vector2(0.0, 19.0), "%d m" % roundi(dd), 11, Color(FERRUGEM, 0.6), true)  # (embaixo: não cobre a dos lugares)
	# os coletores apanhando
	var base: Base = j.base
	if base:
		for c in base.coletores_fora():
			if c.perigo <= 0.0:
				continue
			var off := _rumo_de(c.global_position, eu, rumo)
			var cor_c := VERMELHO if fmod(_t, 0.5) < 0.25 else LARANJA
			if absf(off) > BUSSOLA_MEIA:
				_seta_da_ponta(cx, ym, signf(off), cor_c)
			else:
				_icone_coletor(Vector2(cx + off * escala, ym), cor_c)
	# os ninhos
	var ns: Ninhos = j.ninhos
	if ns:
		for k in ns.vivos():
			var p := ns.pos(k)
			if Vector2(p.x - eu.x, p.z - eu.z).length() > NINHOS_PERTO:
				continue
			var off := _rumo_de(p, eu, rumo)
			if absf(off) > BUSSOLA_MEIA:
				continue
			_icone_ninho(Vector2(cx + off * escala, ym + 1.0), NINHO)
	# o corpo da sonda que virou sucata, enquanto o drone volta à base (doc §66)
	for mq: Pilotagem in j.maquinas():
		if not mq.destruido:
			continue
		var pq := mq.andador.global_position
		if Vector2(pq.x - eu.x, pq.z - eu.z).length() < 12.0:
			continue
		var cor_q := Color(LARANJA, 0.55 + 0.45 * sin(_t * TAU))
		var off_q := _rumo_de(pq, eu, rumo)
		if absf(off_q) > BUSSOLA_MEIA:
			_seta_da_ponta(cx, ym, signf(off_q), cor_q)
			continue
		_icone_maquina(Vector2(cx + off_q * escala, ym), cor_q)
	# as hordas
	# os últimos da horda (doc §90): com até ULTIMOS restando, cada um ganha marca e distância, por longe que esteja
	for u: Vector3 in _ultimos:
		var du := Vector2(u.x - eu.x, u.z - eu.z).length()
		if du < 15.0:
			continue
		var off_u := _rumo_de(u, eu, rumo)
		var cor_u := Color(LARANJA, 0.6 + 0.4 * sin(_t * TAU))
		if absf(off_u) > BUSSOLA_MEIA:
			_seta_da_ponta(cx, ym, signf(off_u), cor_u)
			continue
		var pu := Vector2(cx + off_u * escala, ym)
		_icone_inseto(pu, 0.9, cor_u)
		_texto(pu + Vector2(10.0, -2.0), "%d m" % roundi(du), 11, Color(1.0, 0.75, 0.5, 0.95))
	for h: Array in _hordas:
		var off := wrapf(float(h[0]) - rumo, -PI, PI)
		var n := int(h[1])
		if absf(off) > BUSSOLA_MEIA:
			_seta_da_ponta(cx, ym, signf(off), VERMELHO)
			continue
		var ph := Vector2(cx + off * escala, ym)
		_icone_inseto(ph, clampf(0.8 + log(float(n)) * 0.12, 0.8, 1.4), VERMELHO)
		_texto(ph + Vector2(10.0, -2.0), str(n), 11, Color(1.0, 0.6, 0.5, 0.95))
	# a base: a casinha (por cima dos outros)
	if base and is_instance_valid(base.modulo) and not base.modulo.caido:
		var pm := base.modulo.global_position
		if Vector2(pm.x - eu.x, pm.z - eu.z).length() > 12.0:
			var off := _rumo_de(pm, eu, rumo)
			if absf(off) > BUSSOLA_MEIA:
				_seta_da_ponta(cx, y0, signf(off), CASA)
			else:
				var xb := cx + off * escala
				var yb := y0 + 13.0
				Desenho2D.poligono(self, PackedVector2Array([Vector2(xb, yb - 9.0), Vector2(xb + 8.5, yb - 1.0), Vector2(xb - 8.5, yb - 1.0)]), CASA)
				draw_rect(Rect2(xb - 5.5, yb - 1.0, 11.0, 8.0), CASA)
				draw_rect(Rect2(xb - 1.5, yb + 2.0, 3.0, 5.0), Color(0, 0, 0, 0.55))
	# para onde a câmera olha: o triângulo fixo embaixo da faixa
	Desenho2D.poligono(self, PackedVector2Array([Vector2(cx, y0 + 16.0), Vector2(cx - 6.0, y0 + 25.0), Vector2(cx + 6.0, y0 + 25.0)]), Color(1, 1, 1, 0.9))


## O último estudo (P4) na bússola: de qualquer distância, em ouro e maior, sempre com a distância.
func _marca_final(p: Vector3, dist: float, eu: Vector3, rumo: float, cx: float, ym: float, escala: float) -> void:
	if dist < 6.0:
		return
	var off := _rumo_de(p, eu, rumo)
	if absf(off) > BUSSOLA_MEIA:
		_seta_da_ponta(cx, ym, signf(off), OURO)
		return
	var pl := Vector2(cx + off * escala, ym)
	Desenho2D.poligono(self, PackedVector2Array([pl + Vector2(0, -10), pl + Vector2(7.0, 0), pl + Vector2(0, 10), pl + Vector2(-7.0, 0)]), OURO)
	Desenho2D.poligono(self, PackedVector2Array([pl + Vector2(0, -4.5), pl + Vector2(3.0, 0), pl + Vector2(0, 4.5), pl + Vector2(-3.0, 0)]), Color(1, 0.97, 0.85))
	_texto(pl + Vector2(10.0, -2.0), "%d m" % roundi(dist), 11, Color(OURO, 0.95))


## O ângulo de `p` na faixa (0 no meio, positivo à direita), visto de `eu`.
static func _rumo_de(p: Vector3, eu: Vector3, rumo: float) -> float:
	return wrapf(atan2(p.x - eu.x, -(p.z - eu.z)) - rumo, -PI, PI)


## Fora dos 120°, o marcador vira uma setinha na ponta do lado em que está.
func _seta_da_ponta(cx: float, y: float, lado: float, cor: Color) -> void:
	var x := cx + lado * (BUSSOLA_LADO - 8.0)
	Desenho2D.poligono(self, PackedVector2Array([Vector2(x + lado * 6.0, y + 4.0), Vector2(x - lado * 3.0, y - 2.0), Vector2(x - lado * 3.0, y + 10.0)]), Color(cor, 0.9 * cor.a))


## O inseto da bússola: o corpo em dois gomos e três patas de cada lado.
func _icone_inseto(c: Vector2, k: float, cor: Color) -> void:
	for s in [-1.0, 1.0]:
		for i in 3:
			var y := (i - 1) * 3.6 * k
			draw_line(c + Vector2(s * 2.0 * k, y), c + Vector2(s * 7.0 * k, y + (i - 1) * 2.4 * k - 1.5 * k), cor, 1.6, true)
	draw_circle(c + Vector2(0, -3.2 * k), 2.6 * k, cor)
	draw_circle(c + Vector2(0, 2.0 * k), 3.6 * k, cor)


## A máquina da bússola: o casco e três patas embaixo.
func _icone_maquina(c: Vector2, cor: Color) -> void:
	draw_rect(Rect2(c + Vector2(-7.0, -6.0), Vector2(14.0, 6.0)), cor)
	for i in 3:
		var x := c.x - 5.0 + i * 5.0
		draw_line(Vector2(x, c.y), Vector2(x + (i - 1) * 2.0, c.y + 7.0), cor, 1.6, true)


## O ninho da bússola: um monte com a boca escura.
func _icone_ninho(c: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		var a := PI + PI * i / 8.0
		pts.append(c + Vector2(cos(a) * 9.0, sin(a) * 7.0 + 3.0))
	Desenho2D.poligono(self, pts, cor)
	draw_circle(c + Vector2(0, 0.5), 2.8, Color(0.06, 0.02, 0.02))


## O coletor da bússola: a caixa amarela com as rodas.
func _icone_coletor(c: Vector2, cor: Color) -> void:
	draw_rect(Rect2(c + Vector2(-7, -6), Vector2(14, 8)), Color(0.95, 0.68, 0.22))
	draw_rect(Rect2(c + Vector2(-7, -6), Vector2(14, 8)), cor, false, 2.0)
	for x in [-4.5, 0.0, 4.5]:
		draw_circle(c + Vector2(x, 4.0), 2.3, Color(0.1, 0.1, 0.1))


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
	var vx := 0.0
	var vy := 0.0
	for passo in FATIAS + 1:
		var k := (ini + passo) % FATIAS
		var n := conta[k] if passo < FATIAS else 0
		if n > 0:
			var a := (k + 0.5) / FATIAS * TAU
			soma += n
			vx += sin(a) * n
			vy += cos(a) * n
		elif soma > 0:
			if soma >= 3:
				_hordas.append([atan2(vx, vy), soma])
			soma = 0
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
