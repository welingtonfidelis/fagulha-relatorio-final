class_name HudJogo
extends Control
## A tela da sonda (relatório §149; GDD §15): a bússola no alto (doc §36) com os lugares; o que a `ModoSonda`
## desenha (a experiência, o estudo, o drone, o conserto e o menu); o quadro da sonda embaixo à esquerda; as notícias,
## o vermelho da mordida e a tela do fim. A mira continua com o `HudTeste`.

const LARANJA := Color(1.0, 0.62, 0.3)
const AZUL := Color(0.5, 0.9, 1.0)
const VERMELHO := Color(1.0, 0.28, 0.2)
const SOMBRA := Color(0, 0, 0, 0.55)
const CASA := Color(1.0, 0.82, 0.5)
const BUSSOLA_Y := 34.0  # a linha das letras da bússola
const BUSSOLA_MEIA := PI / 3.0  # a faixa mostra 120° de horizonte
const BUSSOLA_LADO := 260.0  # metade da largura da faixa, em pixels
const NINHO := Color(0.78, 0.45, 0.3)  # os ninhos na bússola (doc §37)
const NINHOS_PERTO := 450.0
const LUGARES_PERTO := 200.0  # sem os sensores 2, os lugares entram na bússola a essa distância
const DESCE := 54.0  # quanto o título da fase desce com a bússola em cima

var jogo: Node  # o Jogo
var _fonte: Font
var _noticias: Array = []  # [título, linha de baixo, tempo que falta]
var _flash := 0.0
var _t := 0.0
var _hordas: Array = []  # [rumo, quantos]: os bandos de insetos em volta do robô, contados de tempos em tempos
const ULTIMOS := 5  # com até tantos restando na horda (e ninguém mais para sair), a bússola marca cada um (doc §90)
var _ultimos: Array[Vector3] = []
var _hordas_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font


## Uma notícia ("o drone saiu", "conserto pedido"): fica 7 s na lista da esquerda.
func noticia(titulo: String, sub := "") -> void:
	_noticias.push_front([titulo, sub, 7.0])
	if _noticias.size() > 5:
		_noticias.resize(5)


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
	if fim:
		_derrota(partida)


## Para a `ModoSonda` e a `DiaNoite` escreverem na tela com a mesma letra.
func escrever(p: Vector2, t: String, tam: int, cor: Color, meio := false, direita := false) -> void:
	_texto(p, t, tam, cor, meio, direita)


# ---------------------------------------------------------------- a sonda

## Pilotando (doc §50, §61), embaixo à esquerda: a vida da máquina, as armas e os botões dela.
## A tela da máquina pilotada (doc §104, a G5): um quadro embaixo à esquerda com o nome e a vida e uma linha por
## gatilho, cada uma com o botão, a arma e o estado dela na ponta (o calor, a recarga, as marquinhas da munição); no
## cerco, o "ancorado" em destaque. Embaixo do quadro, os botões de andar e sair.
func _andador() -> void:
	var p: Pilotagem = (jogo as Jogo).pilotada()
	if p == null:
		return
	var linhas := _linhas_maquina(p)
	var w := 400.0
	var faixa := 34.0 if p.tipo == "cerco" else 0.0
	var h := 58.0 + 27.0 * linhas.size() + faixa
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
	if p.tipo == "cerco":
		_faixa_ancora(p, Rect2(Vector2(x, y - 14.0), Vector2(fim - x, 28.0)))
	Botoes.desenhar(self, _fonte, Vector2(24.0, size.y - 14.0), botoes_andar(p), HudTeste.TEXTO_MIN, Color(1, 1, 1, 0.85), -1, 4)


## As linhas do quadro de cada máquina: "b" o botão e a arma; na ponta "barra" (0 a 1) ou "marcas" ([tem, cabe]),
## com a "cor"; e a "nota" antes delas.
func _linhas_maquina(p: Pilotagem) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var creme := Color(0.95, 0.85, 0.6)
	match p.tipo:
		"caca":
			var v := p.veiculo
			var cor_c := creme.lerp(LARANJA, smoothstep(0.3, 0.7, v.calor))
			if v.fervendo:
				cor_c = VERMELHO if fmod(_t, 0.5) < 0.3 else VERMELHO.darkened(0.4)
			r.append({"b": "{atirar} canhão", "barra": v.calor, "cor": cor_c,
				"nota": "fervendo: desça e esfrie" if v.fervendo else ("cruze para esfriar" if v.calor >= 0.7 else ""),
				"cor_nota": Color(1, 0.6, 0.5) if v.fervendo else Color(1, 1, 1, HudTeste.ALFA_MIN)})
			r.append({"b": "{granada} mísseis", "marcas": [_municao(p.foguetes, Num.CACA_MISSEIS, p.recarga, Num.CACA_RECARGA), Num.CACA_MISSEIS],
				"nota": "recarregando" if p.recarga > 0.0 else ""})
			r.append({"b": "altura", "nota": "%d m%s" % [roundi(v.altura_chao()), " · cruzeiro" if v.cruzeiro > 0.5 else ""]})
			return r
		"leve":
			r.append({"b": "{atirar} arma leve", "nota": "gira 360°"})
			var k := clampf(p.andador.potencia, 0.0, 1.0)
			var corre := clampf(p.andador.vel.length() / p.andador.vel_potencia, 0.0, 1.0)
			r.append({"b": "{correr} potência máxima", "barra": maxf(corre, k * 0.15), "cor": LARANJA if k > 0.5 else creme,
				"nota": "no máximo" if k > 0.5 else ""})
		_:
			r.append(_linha_metralha(p))
			if p.tipo == "cerco":
				var pronto := p.canhao_espera <= 0.0
				r.append({"b": "{mirar} canhão", "barra": 1.0 - clampf(p.canhao_espera / Num.CERCO_CANHAO_ESPERA, 0.0, 1.0),
					"cor": creme if pronto else Color(1, 1, 1, 0.35), "nota": "pronto" if pronto else ""})
				var ancorado := p.andador.ancorado()
				r.append({"b": "{granada} morteiros", "marcas": [_municao(p.morteiros, Num.CERCO_MORTEIROS, p.recarga_morteiros, Num.CERCO_MORTEIRO_RECARGA), Num.CERCO_MORTEIROS],
					"cor": LARANJA if ancorado else Color(0.75, 0.6, 0.4),
					"nota": "recarregando" if p.recarga_morteiros > 0.0 else ("" if ancorado else "só ancorado"),
					"cor_nota": Color(1, 1, 1, HudTeste.ALFA_MIN) if ancorado else Color(1, 0.85, 0.6)})
			elif not p.sem_foguetes:
				var nota_f := "recarregando" if p.recarga > 0.0 else ""
				var cor_f := Color(1, 1, 1, HudTeste.ALFA_MIN)
				if p.reserva_foguetes >= 0 and p.recarga <= 0.0:
					# a sonda (relatório §157): a reserva que ainda enche as caixas
					nota_f = "acabaram" if p.foguetes + p.reserva_foguetes == 0 else "reserva %d" % p.reserva_foguetes
					if p.reserva_foguetes == 0:
						cor_f = Color(1, 0.6, 0.5)
				r.append({"b": "{granada} foguetes", "marcas": [_municao(p.foguetes, Num.ANDADOR_FOGUETES, p.recarga, Num.ANDADOR_RECARGA), Num.ANDADOR_FOGUETES],
					"nota": nota_f, "cor_nota": cor_f})
			if ModoSonda.ligada and p.jogo and p.jogo.sonda_no and p.jogo.sonda_no.armas:
				r.append_array(p.jogo.sonda_no.armas.linhas())  # o canhão, o morteiro e o lança-chamas (relatório §155)
	# a pancada (doc §67): a barra enche até a próxima
	var pronta := p.pancada_espera <= 0.0
	r.append({"b": "{espada} pancada", "barra": 1.0 - clampf(p.pancada_espera / Num.MAQUINA_PANCADA_ESPERA, 0.0, 1.0),
		"cor": creme if pronta else Color(1, 1, 1, 0.35), "nota": "pronta" if pronta else ""})
	return r


## A metralhadora do andador e do cerco (doc §95): a barra do calor, do creme ao vermelho; fervendo, pisca.
func _linha_metralha(p: Pilotagem) -> Dictionary:
	var cor := Color(0.95, 0.85, 0.6).lerp(LARANJA, smoothstep(0.45, 0.75, p.calor)).lerp(VERMELHO, smoothstep(0.82, 0.98, p.calor))
	if p.fervendo:
		cor = VERMELHO if fmod(_t, 0.4) < 0.2 else VERMELHO.darkened(0.45)
	var nota := "fervendo: solte" if p.fervendo else ("quente" if p.calor > 0.7 else "")
	var cor_nota := Color(1, 0.6, 0.5) if p.fervendo else Color(1, 1, 1, HudTeste.ALFA_MIN)
	if p.balas_estoque >= 0 and not p.fervendo:
		# a sonda conta as balas (relatório §157)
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


## A faixa do cerco: ancorado em laranja cheio; ancorando, piscando; solto, o botão de ancorar.
func _faixa_ancora(p: Pilotagem, r: Rect2) -> void:
	var ancorado := p.andador.ancorado()
	var indo := not ancorado and p.andador.ancora > 0.5
	if ancorado:
		draw_rect(r, Color(LARANJA, 0.9))
		_texto(r.get_center() + Vector2(0, 6.0), "ANCORADO · os morteiros saem", 17, Color(0.08, 0.05, 0.02), true)
	elif indo:
		draw_rect(r, Color(LARANJA, 0.45 if fmod(_t, 0.5) < 0.25 else 0.2))
		_texto(r.get_center() + Vector2(0, 6.0), "ANCORANDO…", 17, Color(1, 1, 1, 0.95), true)
	else:
		draw_rect(r, Color(1, 1, 1, 0.3), false, 1.0)
		var t := "solto: {pular} ancora"
		Botoes.desenhar(self, _fonte, Vector2(r.get_center().x - Botoes.largura(t, _fonte, HudTeste.TEXTO_MIN) * 0.5, r.get_center().y + 6.0), t, HudTeste.TEXTO_MIN, Color(1, 0.85, 0.6), -1, 4)


## Os botões que não são de arma, embaixo do quadro (doc §104): andar, voar e sair.
static func botoes_andar(p: Pilotagem) -> String:
	if ModoSonda.ligada and p.jogo and p.jogo.sonda_no:
		return p.jogo.sonda_no.botoes()
	match p.tipo:
		"caca":
			if p.veiculo.pousado():
				return "{pular} decola   {agir} sair"
			return "{pular} sobe   {soltar} desce   {correr} cruzeiro   {agir} pousa e sai"
		"cerco":
			return "{pular} %s   {agir} sair" % ("desancorar" if p.andador.ancora > 0.5 else "ancorar")
	return "{agir} sair"


# ---------------------------------------------------------------- a bússola (doc §36)

## A bússola no alto, como a do Fagulha: 120° de horizonte em volta da câmera (norte = -Z, leste = +X). Na faixa:
## - a casa: o módulo, sempre (some com o robô ao lado dele);
## - as hordas: na sirene, o lado de onde a horda vem, piscando; depois, cada bando de insetos em volta do robô,
##   com quantos são;
## - os lugares de pesquisa ainda não lidos a até 200 m (com os sensores 2, todos), o mais perto com a distância;
## - os coletores sendo mordidos;
## - os ninhos vivos a até 450 m (doc §37); o da sirene pisca.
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
	var eu := j.armadura.global_position if j.armadura and is_instance_valid(j.armadura) else cam.global_position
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
	# o sensor do teto do leve (doc §68): pilotando ele, todos os lugares e os ninhos ao dobro da distância
	var pil: Pilotagem = j.pilotada()
	var sensor := pil != null and pil.tipo == "leve" and pil.estado == Pilotagem.Estado.DENTRO
	var todos := Montagem.bussola() or sensor
	var lidos := partida.pesquisa.lugares
	var perto := INF
	var x_perto := 0.0
	var lugares: Array[Dictionary] = j.planeta.lugares if j.planeta else ([] as Array[Dictionary])
	for l in lugares:
		if lidos.has(int(l["id"])):
			continue
		var p: Vector3 = l["pos"]
		var dist := Vector2(p.x - eu.x, p.z - eu.z).length()
		if dist < 6.0 or (dist > LUGARES_PERTO and not todos):
			continue
		var off := _rumo_de(p, eu, rumo)
		if bool(l.get("dorme", false)):
			# fechado agora (a sonda, relatório §161): um losango vazado e apagado, na cor de quando ele abre
			if absf(off) <= BUSSOLA_MEIA:
				var pd := Vector2(cx + off * escala, ym)
				var cor_d := Color(0.6, 0.65, 1.0, 0.55) if String(l.get("quando", "")) == "noite" else Color(1.0, 0.85, 0.5, 0.55)
				draw_polyline(PackedVector2Array([pd + Vector2(0, -6), pd + Vector2(4.5, 0), pd + Vector2(0, 6), pd + Vector2(-4.5, 0), pd + Vector2(0, -6)]), cor_d, 1.5, true)
			continue
		if absf(off) > BUSSOLA_MEIA:
			_seta_da_ponta(cx, ym, signf(off), AZUL)
			continue
		var pl := Vector2(cx + off * escala, ym)
		Desenho2D.poligono(self, PackedVector2Array([pl + Vector2(0, -8), pl + Vector2(5.5, 0), pl + Vector2(0, 8), pl + Vector2(-5.5, 0)]), AZUL)
		Desenho2D.poligono(self, PackedVector2Array([pl + Vector2(0, -3.5), pl + Vector2(2.4, 0), pl + Vector2(0, 3.5), pl + Vector2(-2.4, 0)]), Color(0.9, 1.0, 1.0))
		if dist < perto:
			perto = dist
			x_perto = pl.x
	if perto < INF:
		_texto(Vector2(x_perto + 8.0, ym - 2.0), "%d m" % roundi(perto), 11, Color(AZUL, 0.95))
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
			if Vector2(p.x - eu.x, p.z - eu.z).length() > NINHOS_PERTO * (Num.LEVE_SENSOR if sensor else 1.0):
				continue
			var ativo := k == partida.ninho and (partida.fase == Partida.Fase.AVISO or partida.fase == Partida.Fase.HORDA)
			var cor_n := Color(VERMELHO, 0.6 + 0.4 * sin(_t * TAU * 1.5)) if ativo else NINHO
			var off := _rumo_de(p, eu, rumo)
			if absf(off) > BUSSOLA_MEIA:
				if ativo:
					_seta_da_ponta(cx, ym, signf(off), cor_n)
				continue
			_icone_ninho(Vector2(cx + off * escala, ym + 1.0), cor_n)
	# as máquinas fora da vaga, e a sucata (doc §66)
	for mq: Pilotagem in j.maquinas():
		if mq.dentro() or (mq.na_vaga() and not mq.destruido):
			continue
		var pq := mq.andador.global_position
		if Vector2(pq.x - eu.x, pq.z - eu.z).length() < 12.0:
			continue
		var cor_q := Color(LARANJA, 0.55 + 0.45 * sin(_t * TAU)) if mq.destruido else CASA
		var off_q := _rumo_de(pq, eu, rumo)
		if absf(off_q) > BUSSOLA_MEIA:
			if mq.destruido:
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
	# os túneis do escavador que o jogador conhece (doc §76): o sensor ouve, o chão estufou ou abriu. Um alvo
	# vermelho que pisca, com a contagem até abrir.
	if j.enxame and j.enxame.tuneis:
		for d: Dictionary in j.enxame.tuneis.conhecidos():
			var pt: Vector3 = d["saida"]
			var off := _rumo_de(pt, eu, rumo)
			var cor_t := Color(VERMELHO, 0.55 + 0.45 * sin(_t * TAU * 2.0))
			if absf(off) > BUSSOLA_MEIA:
				_seta_da_ponta(cx, ym, signf(off), cor_t)
				continue
			var ct := Vector2(cx + off * escala, ym)
			draw_arc(ct, 7.0, 0.0, TAU, 18, cor_t, 2.0, true)
			draw_circle(ct, 2.5, cor_t)
			var ft := float(d["falta"])
			_texto(ct + Vector2(10.0, -2.0), ("%d s" % ceili(ft)) if ft >= 0.0 else "aberto", 11, Color(1.0, 0.6, 0.5, 0.95))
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


## Os bandos em volta do robô: os insetos vivos a até 320 m (menos os que já estão nele, que a tela mostra),
## juntados pelo rumo em fatias de 10°. Fatias vizinhas com gente viram um bando só; bandos de menos de 3 ficam
## de fora. Com até ULTIMOS restando na horda, guarda também onde está cada um (doc §90).
func _contar_hordas() -> void:
	_hordas.clear()
	_ultimos.clear()
	var j := jogo as Jogo
	if j == null or j.enxame == null or j.enxame.sim == null or j.armadura == null or not is_instance_valid(j.armadura):
		return
	var eu := j.armadura.global_position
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


func _derrota(partida: Partida) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.02, 0.72))
	var y := size.y * 0.38
	_texto(Vector2(size.x * 0.5, y), "SINAL PERDIDO", 44, VERMELHO, true)
	_texto(Vector2(size.x * 0.5, y + 40.0), partida.motivo, 20, Color(1, 1, 1, 0.9), true)
	var so: Node = jogo.get("sonda_no")
	if so:
		_texto(Vector2(size.x * 0.5, y + 70.0), String(so.call("resumo")), 16, Color(1, 1, 1, 0.7), true)
	_botoes(size.x * 0.5, y + 120.0, "{pular} recomeça em outro planeta", 18, Color(1, 1, 1, 0.95))
