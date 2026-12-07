class_name HudJogo
extends Control
## A tela da partida (doc §17 e §18): a bússola no alto (doc §36) e, embaixo dela, a fase, o relógio e o
## estágio; os recursos (metal, biomassa, dados e a rede de energia), os coletores e as obras à esquerda; a vida
## do módulo à direita; a vida e a blindagem do robô embaixo à esquerda; a seta para o lado da horda, o convite
## para usar um prédio ou escanear, a transmissão da antena, as notícias da base, o vermelho da mordida e a tela
## da derrota. A mira, o calor e a arma continuam com o `HudTeste`.

const LARANJA := Color(1.0, 0.62, 0.3)
const AZUL := Color(0.5, 0.9, 1.0)
const VERMELHO := Color(1.0, 0.28, 0.2)
const VERDE := Color(0.55, 1.0, 0.6)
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
var _fim_esquerda := 236.0  # onde a coluna da esquerda acabou (os avisos vêm embaixo dela)
const APRESENTA := 5.0  # s de cada espécie nova na tela (doc §98)
var _especies: Array = []  # [nome, o que ela faz]: as que chegaram e ainda vão se apresentar
var _especie_t := 0.0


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
## Uma espécie nova chegou (doc §98, a F3): o nome dela no meio da tela, uma de cada vez.
func apresentar(nome: String, texto: String) -> void:
	_especies.append([nome, texto])
	if _especies.size() == 1:
		_especie_t = APRESENTA


func mordida(dano: float) -> void:
	_flash = minf(1.0, _flash + dano * 0.12)


func _process(delta: float) -> void:
	var d := delta / maxf(Engine.time_scale, 0.01)  # a tela anda no tempo de verdade (a vista do drone o desacelera)
	_t += d
	_flash = maxf(0.0, _flash - d * 1.6)
	for n: Array in _noticias:
		n[2] = float(n[2]) - d
	_noticias = _noticias.filter(func(n: Array) -> bool: return float(n[2]) > 0.0)
	if not _especies.is_empty():
		_especie_t -= d
		if _especie_t <= 0.0:
			_especies.pop_front()
			_especie_t = APRESENTA if not _especies.is_empty() else 0.0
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


static func relogio(s: float) -> String:
	var n := maxi(0, ceili(s))
	return "%d:%02d" % [n / 60, n % 60]


func _draw() -> void:
	var partida: Partida = jogo.get("partida")
	if partida == null:
		return
	var drone: VistaDrone = jogo.get("drone")
	var no_drone := drone != null and drone.ativa
	if bool(jogo.get("missao")):
		_tela_missao(partida, no_drone)
		return
	if bool(jogo.get("sonda")):
		_tela_sonda(partida)
		return
	_mordida_borda()
	if partida.fase == Partida.Fase.AVISO:
		_borda_aviso()
	var com_bussola := not no_drone and partida.fase != Partida.Fase.FIM
	var dy := DESCE if com_bussola else 0.0
	HudTeste.aviso_y = 90.0 + dy + (48.0 if com_bussola else 0.0)
	if com_bussola:
		_bussola(partida)
	_topo(partida, dy)
	_esquerda(partida)
	var fim_direita := _ordens(partida, _modulo())
	_trilho(fim_direita)
	_borda_modulo()
	var pilotando := (jogo as Jogo).pilotando()
	if not no_drone:
		if pilotando:
			_andador()
		else:
			_robo()
			_grudados()
	if partida.fase == Partida.Fase.AVISO or partida.fase == Partida.Fase.HORDA:
		_seta(partida)
	if not no_drone and not bool(jogo.get("morto")):
		_convites()
		_pergunta_conserto()
	_transmissao(partida, dy)
	_lista_noticias()
	_especie_nova()
	if bool(jogo.get("morto")) and partida.fase != Partida.Fase.FIM:
		_corpo_novo()
	if partida.fase == Partida.Fase.FIM:
		_derrota(partida)


## A tela da sonda (relatório §149): a bússola com os lugares, o corpo, a experiência, o estudo e o drone (a
## `ModoSonda` desenha) e as notícias; nada de recursos, ciclo, marcos nem ordens.
func _tela_sonda(partida: Partida) -> void:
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


## A tela da missão da defesa do posto (relatório §147): só o que importa na luta. O tempo até a nave e os mortos (a
## `Missao` desenha), o módulo, o corpo do robô e as notícias; nada de recursos, bússola, marcos nem ordens.
func _tela_missao(partida: Partida, no_drone: bool) -> void:
	_mordida_borda()
	var mi: Node = jogo.get("missao_no")
	if mi:
		mi.call("desenhar_tela", self)
	_modulo()
	if not no_drone:
		if (jogo as Jogo).pilotando():
			_andador()
		else:
			_robo()
			_grudados()
	_lista_noticias()
	if bool(jogo.get("morto")) and partida.fase != Partida.Fase.FIM:
		_corpo_novo()
	if partida.fase == Partida.Fase.FIM:
		_derrota(partida)


## Para a `Missao` escrever na tela com a mesma letra.
func escrever(p: Vector2, t: String, tam: int, cor: Color, meio := false, direita := false) -> void:
	_texto(p, t, tam, cor, meio, direita)


# ---------------------------------------------------------------- o alto

func _topo(partida: Partida, dy: float) -> void:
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
				sub = "estágio %d · ciclo %d · a próxima horda tem uns %d insetos" % [partida.estagio, partida.ciclo + 1, _proxima(partida)]
		Partida.Fase.AVISO:
			titulo = "SIRENE · HORDA EM %s" % relogio(partida.tempo)
			sub = "vem do %s · %d insetos" % [partida.nome_lado(), _proxima(partida)]
			var pulso := 0.5 + 0.5 * sin(_t * TAU * 1.5)
			cor = LARANJA.lerp(VERMELHO, pulso)
		Partida.Fase.HORDA:
			titulo = "HORDA %d · restam %d" % [partida.ciclo + 1, partida.restam()]
			sub = "pelo %s · %d mortos · %s" % [partida.nome_lado(), partida.horda_mortos, relogio(partida.tempo)]
			var u := _ultimo_perto()
			if u != "":
				sub = "%s · %d mortos · %s" % [u, partida.horda_mortos, relogio(partida.tempo)]
			cor = VERMELHO
		Partida.Fase.FIM:
			return
	_texto(Vector2(x, 38.0 + dy), titulo, 26, cor, true)
	_texto(Vector2(x, 62.0 + dy), sub, 15, Color(1, 1, 1, 0.8), true)


## Com os últimos da horda marcados: "o mais perto a 140 m, ao nordeste" (visto do robô), ou "".
func _ultimo_perto() -> String:
	var j := jogo as Jogo
	if _ultimos.is_empty() or j.armadura == null or not is_instance_valid(j.armadura):
		return ""
	var eu := j.armadura.global_position
	var melhor := Vector3.ZERO
	var d := INF
	for u in _ultimos:
		var du := Vector2(u.x - eu.x, u.z - eu.z).length()
		if du < d:
			d = du
			melhor = u
	return "o %s a %d m, ao %s" % ["último" if _ultimos.size() == 1 else "mais perto", roundi(d), j.partida.nome_lado(atan2(melhor.z - eu.z, melhor.x - eu.x))]


func _proxima(partida: Partida) -> int:
	var m := partida.mistura() if partida.fase != Partida.Fase.CALMA else Num.mistura(partida.ciclo, partida.estagio, partida.ciclo_estagio, Num.pressao(partida.ruido))
	var n := 0
	for k in m:
		n += k
	return n


## Em cima, à esquerda: o metal (com a reserva de um corpo novo), os coletores e as obras.
func _esquerda(partida: Partida) -> void:
	var base: Base = jogo.get("base")
	var renda: Renda = jogo.get("renda")
	var y := 40.0
	var corpo := Montagem.corpo_custo()
	var abaixo := partida.metal < corpo
	# os recursos com o ícone e o que entrou no último minuto (doc §101, a G2)
	Icones.recurso(self, "metal", Vector2(35.0, y - 9.0), 11.0, Icones.CORES["metal"])
	var xm := _valor(Vector2(52.0, y), "%d" % partida.metal, 26, LARANJA if abaixo else AZUL)
	_por_minuto(xm + 10.0, y, renda, "metal")
	y += 22.0
	if abaixo:
		_texto(Vector2(24, y), "abaixo de %d: sem metal para um corpo novo" % corpo, 13, LARANJA)
	else:
		_texto(Vector2(24, y), "um corpo novo custa %d" % corpo, 13, Color(1, 1, 1, HudTeste.ALFA_MIN))
	if base and base.raspa_ate > 0:
		y += 20.0
		_texto(Vector2(24, y), "o módulo raspa sucata até %d (sem extrator)" % base.raspa_ate, 13, LARANJA)
	y += 26.0
	var x := 24.0
	var outros := [["biomassa", partida.biomassa], ["dados", partida.dados]]
	if partida.pesquisa.creditos > 0:
		outros.append(["creditos", partida.pesquisa.creditos])
	for par: Array in outros:
		Icones.recurso(self, par[0], Vector2(x + 8.0, y - 6.0), 8.0, Icones.CORES[par[0]])
		x = _valor(Vector2(x + 21.0, y), "%d" % int(par[1]), 18, Color(0.88, 1.0, 0.78))
		x = _por_minuto(x + 6.0, y, renda, par[0]) + 22.0
	if base == null:
		return
	y += 24.0
	_energia(base, y)
	if base.tanque_bio >= 1.0:
		y += 20.0
		_texto(Vector2(24, y), "digestor: %d no tanque" % floori(base.tanque_bio), 13, Color(0.85, 1.0, 0.7, HudTeste.ALFA_MIN))
	y += 26.0
	var fora := base.coletores_fora().size()
	var vivos := base.coletores_vivos()
	var t := "coletores %d/%d fora" % [fora, vivos]
	if base.fila_coletores > 0:
		t += " · %d na impressora" % base.fila_coletores
	_texto(Vector2(24, y), t, 16, Color(1, 1, 1, 0.9))
	y += 20.0
	_texto(Vector2(24, y), "voltam na sirene" if base.recolher_na_sirene else "a aposta: trabalham até a horda sair", 13, Color(1, 1, 1, HudTeste.ALFA_MIN) if base.recolher_na_sirene else LARANJA)
	var tropa: Tropa = base.tropa
	if tropa and (not tropa.soldados.is_empty() or tropa.na_fila() > 0 or not tropa.fabricas().is_empty()):
		y += 24.0
		var vivos_t := tropa.vivos()
		var feridos := 0
		for s in vivos_t:
			if s.ferido_demais():
				feridos += 1
		var tt := "tropa %d/%d · %s" % [vivos_t.size(), tropa.teto(), tropa.texto_ordem()]
		if tropa.na_fila() > 0:
			tt += " · %d na fábrica" % tropa.na_fila()
		_texto(Vector2(24, y), tt, 16, Color(1, 1, 1, 0.9))
		if feridos > 0:
			y += 20.0
			_texto(Vector2(24, y), "%d ferido%s" % [feridos, "" if feridos == 1 else "s"], 13, LARANJA)
	var obras := 0
	for p in base.obras:
		if is_instance_valid(p) and not p.pronto:
			obras += 1
	if obras > 0:
		y += 21.0
		_texto(Vector2(24, y), "drone: %d obra%s na fila" % [obras, "" if obras == 1 else "s"], 14, AZUL)
	_fim_esquerda = y


## Um número da coluna da esquerda; devolve onde ele acabou.
func _valor(p: Vector2, t: String, tam: int, cor: Color) -> float:
	_texto(p, t, tam, cor)
	return p.x + _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x


## O que entrou no último minuto, do lado do saldo ("+45/min"); nada antes de a conta ter tempo. Devolve onde acabou.
func _por_minuto(x: float, y: float, renda: Renda, k: String) -> float:
	var n := renda.por_minuto(k) if renda else -1
	if n < 0 or (n == 0 and k != "metal"):
		return x - 6.0
	var t := "+%d/min" % n
	_texto(Vector2(x, y), t, HudTeste.TEXTO_MIN, Color(1, 1, 1, HudTeste.ALFA_MIN) if n > 0 else Color(LARANJA, 0.9))
	return x + _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, HudTeste.TEXTO_MIN).x


## A energia em barra (doc §101): o claro é o que os painéis e geradores dão, o cheio é o que os prédios usam; o que
## passa da produção sai em vermelho, e aí tudo anda mais devagar.
func _energia(base: Base, y: float) -> void:
	var f := base.fator_rede
	var cor_e := VERDE if f >= 1.0 else (LARANJA if f > 0.0 else VERMELHO)
	var prod := base.energia_prod
	var cons := base.energia_cons
	Icones.recurso(self, "energia", Vector2(32.0, y - 6.0), 9.0, cor_e)
	var w := 150.0
	var escala := float(maxi(1, maxi(prod, cons)))
	var r := Rect2(44.0, y - 12.0, w, 11.0)
	draw_rect(r, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(r.position, Vector2(w * prod / escala, r.size.y)), Color(VERDE, 0.22))
	draw_rect(Rect2(r.position, Vector2(w * mini(cons, prod) / escala, r.size.y)), Color(cor_e, 0.9))
	if cons > prod:
		draw_rect(Rect2(r.position + Vector2(w * prod / escala, 0.0), Vector2(w * (cons - prod) / escala, r.size.y)), Color(VERMELHO, 0.9))
	draw_rect(r, Color(1, 1, 1, 0.45), false, 1.0)
	var te := "usa %d de %d" % [cons, prod]
	if f < 1.0:
		te += " · os prédios param" if f <= 0.0 else " · tudo a %d%%" % roundi(f * 100.0)
	_texto(Vector2(r.end.x + 10.0, y), te, HudTeste.TEXTO_MIN, cor_e)


## Em cima, à direita: a vida do módulo.
## A vida do módulo, no alto à direita, e quem o conserta. Devolve a altura livre embaixo.
func _modulo() -> float:
	var base: Base = jogo.get("base")
	if base == null:
		return 60.0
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
	# quem está consertando a base (doc §51)
	var y := 78.0
	if base.consertando:
		var onde := base.conserto_alvo.nome().to_lower() if is_instance_valid(base.conserto_alvo) else (base.conserto_maquina.nome if is_instance_valid(base.conserto_maquina) else "a caminho")
		_texto(Vector2(size.x - 24.0, y), "drone consertando: %s · faltam %d de metal" % [onde, base.custo_conserto()], 13, AZUL, false, true)
		y += 20.0
	var tropa: Tropa = jogo.get("tropa")
	if tropa and tropa.mutirao:
		_texto(Vector2(size.x - 24.0, y), "reparadores consertando a base", 13, AZUL, false, true)
		y += 20.0
	return y


## As ordens da nave (doc §97, a F1), embaixo do módulo: a ordem da vez, com o botão, e um ✓ verde quando se
## cumpre. Acabada a lista (ou depois do marco 1), o próximo marco e as réguas dele. Some na horda; a pausa esconde.
func _ordens(partida: Partida, y: float) -> float:
	var o: OrdensNave = jogo.get("ordens")
	if o == null or o.escondida or partida.fase == Partida.Fase.HORDA or partida.fase == Partida.Fase.FIM:
		return y
	var x := size.x - 24.0
	var pq := partida.pesquisa
	var k := o.na_tela(pq)
	var n := OrdensNave.ORDENS.size()
	y += 16.0
	if k >= 0:
		var feita := o.feitas.has(k)
		_texto(Vector2(x, y), "ORDENS DA NAVE · %d de %d" % [mini(n, o.feitas.size() + (0 if feita else 1)), n], 12, Color(AZUL, 0.85), false, true)
		y += 22.0
		_texto(Vector2(x, y), ("✓ " if feita else "") + String(OrdensNave.ORDENS[k][0]), 18, VERDE if feita else Color(1, 1, 1, 0.95), false, true)
		if not feita:
			var como := OrdensNave.como(k, partida)
			Botoes.desenhar(self, _fonte, Vector2(x - Botoes.largura(como, _fonte, HudTeste.TEXTO_MIN), y + 23.0), como, HudTeste.TEXTO_MIN, Color(1, 1, 1, 0.85), -1, 4)
			y += 23.0
		return y
	var m := pq.proximo_marco()
	if m.is_empty():
		return y
	_texto(Vector2(x, y), "O PRÓXIMO MARCO · %d de %d" % [pq.marcos + 1, Num.MARCOS.size()], 12, Color(AZUL, 0.85), false, true)
	y += 21.0
	if pq.transmitindo == "marco":
		_texto(Vector2(x, y), "✓ transmitindo pela antena", 14, VERDE, false, true)
		return y
	var pronto := true
	for r: Array in OrdensNave.reguas(partida):
		var ok := bool(r[1])
		pronto = pronto and ok
		if ok and String(r[0]) == "uma antena ligada":
			continue  # a antena só aparece enquanto falta
		_texto(Vector2(x, y), ("✓ " if ok else "· ") + String(r[0]), 14, Color(VERDE, 0.9) if ok else Color(1, 1, 1, 0.85), false, true)
		y += 20.0
	if pronto and pq.transmitindo == "":
		_texto(Vector2(x, y + 2.0), "tudo pronto: mande o marco pela antena", 14, LARANJA, false, true)
		y += 22.0
	return y


## O trilho de alertas (doc §102, a G3), na direita, embaixo do módulo e das ordens: cada perigo numa caixa com o
## ícone, o que é, o detalhe e a seta para onde está, do ponto de vista da câmera. Pisca nos primeiros 2 s.
func _trilho(y_livre: float) -> void:
	var al: Alertas = jogo.get("alertas")
	if al == null or al.ativos.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var w := 300.0
	var h := 46.0
	var y := maxf(y_livre + 18.0, size.y * 0.3)
	for par: Array in al.lista():
		var k: String = par[0]
		var d: Dictionary = par[1]
		var cor: Color = Alertas.TIPOS[k][1]
		var r := Rect2(Vector2(size.x - 24.0 - w, y), Vector2(w, h))
		var novo := float(d["t"]) < 2.0
		var pisca := novo and fmod(_t, 0.4) < 0.2
		draw_rect(r, Color(0.05, 0.04, 0.04, 0.72))
		draw_rect(Rect2(r.position, Vector2(5.0, h)), cor)
		draw_rect(r, Color(cor, 0.95 if pisca else 0.45), false, 2.0 if pisca else 1.0)
		_icone_alerta(k, r.position + Vector2(28.0, h * 0.5), cor)
		_texto(r.position + Vector2(52.0, 20.0), String(Alertas.TIPOS[k][0]).to_upper(), 17, cor)
		_texto(r.position + Vector2(52.0, 38.0), String(d["sub"]), HudTeste.TEXTO_MIN, Color(1, 1, 1, 0.88))
		var onde: Vector3 = d["onde"]
		if cam and onde.is_finite():
			var a := _rumo_tela(cam, onde)
			var c := r.end - Vector2(24.0, h * 0.5)
			var dir := Vector2(sin(a), -cos(a))
			var lado := Vector2(-dir.y, dir.x)
			draw_circle(c, 15.0, Color(cor, 0.18))
			Desenho2D.poligono(self, PackedVector2Array([c + dir * 12.0, c - dir * 7.0 + lado * 8.0, c - dir * 3.0, c - dir * 7.0 - lado * 8.0]), cor)
		y += h + 8.0


## O ângulo de `onde` visto da câmera, no plano do chão: 0 em frente, positivo à direita.
func _rumo_tela(cam: Camera3D, onde: Vector3) -> float:
	var fr := -cam.global_basis.z
	var di := cam.global_basis.x
	var para := onde - cam.global_position
	fr.y = 0.0
	di.y = 0.0
	para.y = 0.0
	if fr.length_squared() < 0.0001:  # a câmera olhando reto para baixo: o "em frente" é o alto da tela
		fr = -cam.global_basis.y
		fr.y = 0.0
	return atan2(para.dot(di.normalized()), para.dot(fr.normalized()))


## O ícone de cada alerta, em traço (os de `Icones` quando há).
func _icone_alerta(k: String, c: Vector2, cor: Color) -> void:
	match k:
		"modulo":
			draw_arc(c + Vector2(0, 3), 11.0, PI, TAU, 14, cor, 2.4, true)
			draw_line(c + Vector2(-13, 3), c + Vector2(13, 3), cor, 2.4, true)
			draw_rect(Rect2(c + Vector2(-3, -12), Vector2(6, 4)), cor)
			draw_line(c + Vector2(0, 3), c + Vector2(0, 10), cor, 2.0, true)
		"tunel":
			_icone_ninho(c + Vector2(0, 2), cor)
			draw_line(c + Vector2(-12, 9), c + Vector2(12, 9), cor, 2.0, true)
		"muro":
			for i in 3:
				draw_rect(Rect2(c + Vector2(-12 + i * 8.5, -9), Vector2(7, 7)), cor, false, 2.0)
				draw_rect(Rect2(c + Vector2(-8 + i * 8.5, 1), Vector2(7, 7)), cor, false, 2.0)
			draw_line(c + Vector2(2, -12), c + Vector2(-2, -2), Color(0, 0, 0, 0.9), 2.5, true)
			draw_line(c + Vector2(-2, -2), c + Vector2(3, 10), Color(0, 0, 0, 0.9), 2.5, true)
		"vespa":
			_icone_inseto(c, 1.5, cor)
			draw_line(c + Vector2(-12, -6), c + Vector2(-3, -2), cor, 2.0, true)
			draw_line(c + Vector2(12, -6), c + Vector2(3, -2), cor, 2.0, true)
		"coletor":
			_icone_coletor(c, cor)
		"energia":
			Icones.recurso(self, "energia", c, 12.0, cor)


## Com o módulo apanhando, a borda da tela pisca do lado dele (doc §102): na frente é o alto, atrás é embaixo.
func _borda_modulo() -> void:
	var al: Alertas = jogo.get("alertas")
	if al == null or not al.ativos.has("modulo"):
		return
	var cam := get_viewport().get_camera_3d()
	var onde: Vector3 = al.ativos["modulo"]["onde"]
	if cam == null or not onde.is_finite():
		return
	var a := _rumo_tela(cam, onde)
	var pulso := 0.5 + 0.5 * sin(_t * TAU * 2.0)
	var cor := Color(1.0, 0.12, 0.06, 0.25 + 0.3 * pulso)
	const G := 18.0
	for k in 6:
		var c := Color(cor, cor.a * (1.0 - k / 6.0))
		var e := G * k / 6.0
		if absf(a) < PI * 0.25:
			draw_rect(Rect2(0, e, size.x, G / 6.0), c)
		elif absf(a) > PI * 0.75:
			draw_rect(Rect2(0, size.y - e - G / 6.0, size.x, G / 6.0), c)
		elif a > 0.0:
			draw_rect(Rect2(size.x - e - G / 6.0, 0, G / 6.0, size.y), c)
		else:
			draw_rect(Rect2(e, 0, G / 6.0, size.y), c)


## Depois da horda, com a base ferida e sem reparador (doc §51): mandar o drone consertar tudo? Some sozinha.
func _pergunta_conserto() -> void:
	var j := jogo as Jogo
	if j.pergunta_conserto <= 0.0 or j.pilotando():
		return
	var b := j.base
	var c := Vector2(size.x * 0.5, size.y * 0.58)
	var r := Rect2(c - Vector2(290, 44), Vector2(580, 118))
	var a := clampf(j.pergunta_conserto / 0.6, 0.0, 1.0)
	draw_rect(r, Color(0.02, 0.04, 0.06, 0.72 * a))
	draw_rect(r, Color(AZUL, 0.5 * a), false, 1.5)
	_texto(c + Vector2(0, -18), "A BASE TEM ESTRAGOS", 18, Color(LARANJA, a), true)
	_texto(c + Vector2(0, 2), "%s · uns %d de metal (há %d)" % [b.resumo_estragos(), b.custo_conserto(), j.partida.metal], 14, Color(1, 1, 1, 0.85 * a), true)
	_botoes(c.x, c.y + 30.0, "{agir} mandar o drone consertar tudo", 17, Color(1, 1, 1, 0.95 * a))
	_botoes(c.x, c.y + 56.0, "ou depois, a qualquer hora: {drone} visão do drone, carta Consertar", 13, Color(0.75, 0.9, 1.0, 0.85 * a))
	var f := clampf(j.pergunta_conserto / Num.PERGUNTA_CONSERTO, 0.0, 1.0)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - 3.0), Vector2(r.size.x * f, 3.0)), Color(AZUL, 0.8 * a))


## Embaixo, à esquerda: a vida do robô e o botão da visão do drone.
func _robo() -> void:
	var vida := float(jogo.get("vida"))
	var q := clampf(vida / Montagem.vida_max(), 0.0, 1.0)
	var larg := 220.0
	var r := Rect2(Vector2(24.0, size.y - 52.0), Vector2(larg, 10.0))
	var bmax := Montagem.blindagem_max()
	var bl := float(jogo.get("blindagem"))
	var t := "CORPO %d" % ceili(vida)
	if bmax > 0.0:
		t += "   BLINDAGEM %d" % ceili(bl)
	_texto(Vector2(24.0, size.y - 60.0), t, 16, Color(1, 1, 1, 0.9))
	draw_rect(r.grow(2.0), SOMBRA)
	var cor := Color(0.85, 0.95, 1.0).lerp(VERMELHO, smoothstep(0.5, 0.2, q))
	draw_rect(Rect2(r.position, Vector2(larg * q, r.size.y)), cor)
	if bmax > 0.0:
		var rb := Rect2(Vector2(24.0, size.y - 40.0), Vector2(larg, 5.0))
		draw_rect(rb.grow(1.5), SOMBRA)
		draw_rect(Rect2(rb.position, Vector2(larg * clampf(bl / bmax, 0.0, 1.0), rb.size.y)), Color(0.95, 0.8, 0.45))
	Botoes.desenhar(self, _fonte, Vector2(24.0, size.y - 16.0), "{drone} visão do drone", HudTeste.TEXTO_MIN, Color(1, 1, 1, 0.85), -1, 4)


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


## Os botões da máquina pilotada (doc §50, §61, §69, §80): na linha de baixo da tela e no mapa da pausa (doc §94).
static func botoes_maquina(p: Pilotagem) -> String:
	match p.tipo:
		"caca":
			if p.veiculo.pousado():
				return "{pular} decola   {atirar} canhão   {granada} mísseis   {agir} sair"
			return "{pular} sobe   {soltar} desce   {correr} cruzeiro   {atirar} canhão   {granada} mísseis   {agir} pousa e sai"
		"cerco":
			var ancora := "desancorar" if p.andador.ancora > 0.5 else "ancorar"
			return "{atirar} metralhadora   {mirar} canhão   {granada} morteiros   {pular} %s   {agir} sair" % ancora
		"leve":
			return "{atirar} arma leve   {correr} potência máxima   {agir} sair"
	return "{atirar} metralhadora   {granada} foguetes   {agir} sair"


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
	Desenho2D.poligono(self, PackedVector2Array([ponta + dir * 18.0, ponta + perp * 14.0, ponta - perp * 14.0]), cor)
	_texto(ponta - dir * 22.0 + Vector2(0, 5), "horda", 13, cor, true)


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
	# a marca do mapa (doc §108, a G8): o pino amarelo com a distância; fora dos 120°, a seta na ponta
	var mapa: MapaPlaneta = j.mapa_planeta
	if mapa and mapa.marca.is_finite():
		var off_m := _rumo_de(mapa.marca, eu, rumo)
		if absf(off_m) > BUSSOLA_MEIA:
			_seta_da_ponta(cx, ym, signf(off_m), TelaMapa.MARCA)
		else:
			var pm := Vector2(cx + off_m * escala, ym + 8.0)
			TelaMapa.desenhar_pino(self, pm, TelaMapa.MARCA)
			var dm := Vector2(mapa.marca.x - eu.x, mapa.marca.z - eu.z).length()
			_texto(Vector2(pm.x + 9.0, ym - 2.0), "%d m" % roundi(dm), 11, Color(TelaMapa.MARCA, 0.95))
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
	if partida.fase == Partida.Fase.AVISO:
		var off := _rumo_de(partida.saida(), eu, rumo)
		var cor_a := Color(VERMELHO, 0.55 + 0.45 * sin(_t * TAU * 1.5))
		if absf(off) > BUSSOLA_MEIA:
			_seta_da_ponta(cx, ym, signf(off), cor_a)
		else:
			_icone_inseto(Vector2(cx + off * escala, ym), 1.2, cor_a)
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
	# os postos avançados (doc §72): casinhas menores, sem seta na ponta. O que os caçadores caçam (doc §73) pisca
	# em vermelho e, fora da faixa, vira seta; os outros prédios caçados, um quadradinho vermelho.
	if base:
		var cacados: Array[Predio] = []
		if partida.fase == Partida.Fase.HORDA:
			cacados = partida.cacados()
		var pisca := Color(VERMELHO, 0.55 + 0.45 * sin(_t * TAU * 1.5))
		for q in base.postos():
			if not q.pronto:
				continue
			var pq := q.global_position
			if Vector2(pq.x - eu.x, pq.z - eu.z).length() < 12.0:
				continue
			var cacado := cacados.has(q)
			var off := _rumo_de(pq, eu, rumo)
			if absf(off) <= BUSSOLA_MEIA:
				var xb := cx + off * escala
				var yb := y0 + 13.0
				var cor_p := pisca if cacado else Color(CASA, 0.8)
				Desenho2D.poligono(self, PackedVector2Array([Vector2(xb, yb - 6.5), Vector2(xb + 6.0, yb - 0.5), Vector2(xb - 6.0, yb - 0.5)]), cor_p)
				draw_rect(Rect2(xb - 4.0, yb - 0.5, 8.0, 5.5), cor_p)
			elif cacado:
				_seta_da_ponta(cx, y0, signf(off), pisca)
		for q in cacados:
			if q.tipo == "posto" or not is_instance_valid(q):
				continue
			var off := _rumo_de(q.global_position, eu, rumo)
			if absf(off) <= BUSSOLA_MEIA:
				draw_rect(Rect2(cx + off * escala - 3.5, y0 + 9.0, 7.0, 7.0), pisca)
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


## Embaixo, no meio: o que dá para fazer aqui (usar o prédio perto; estudar um lugar de pesquisa, doc §51).
func _convites() -> void:
	var j := jogo as Jogo
	var y := size.y * 0.74
	if j.estudo and j.estudo.ativo():
		_estudando(j.estudo, y)
		return
	var m := j.maquina_perto()
	if m != null:
		_botoes(size.x * 0.5, y, "{agir} entrar no " + m.nome, 19, Color(1, 1, 1, 0.95))
		y += 28.0
	if j.pilotando():
		return
	# as máquinas perto: o conserto no hangar e a sucata (doc §66)
	for mq: Pilotagem in j.maquinas():
		if mq.distancia_robo() > 9.0:
			continue
		if not mq.pronta():
			var quem := "o drone e o guindaste montam" if mq.construindo else "em obra: o drone volta para montar"
			_texto(Vector2(size.x * 0.5, y), "hangar: %s o %s · %d%%" % [quem, mq.nome, roundi(mq.obra * 100.0)], 15, AZUL if mq.construindo else Color(1, 1, 1, 0.7), true)
		elif mq.pede_guindaste:
			_texto(Vector2(size.x * 0.5, y), "hangar: o guindaste conserta o %s · %d%%" % [mq.nome, roundi(mq.vida / mq.vida_max * 100.0)], 15, VERDE, true)
		elif mq.hangar_sem_metal:
			_texto(Vector2(size.x * 0.5, y), "hangar: falta metal para consertar o %s (guarda %d para um corpo novo)" % [mq.nome, Montagem.corpo_custo()], 15, LARANJA, true)
		elif mq.destruido:
			_botoes(size.x * 0.5, y, "%s: sucata · o drone conserta: {drone} visão do drone, carta Consertar (uns %d de metal)" % [mq.nome, mq.custo_conserto()], 15, LARANJA)
		else:
			continue
		y += 24.0
	if j.perto_uso:
		var nomes := {"antena": "usar a antena", "forja": "usar a Forja", "cilindro": "entrar no cilindro"}
		_botoes(size.x * 0.5, y, "{agir} " + String(nomes.get(j.perto_uso.tipo, "usar")), 19, Color(1, 1, 1, 0.95))
		y += 28.0
	if j.estudo and not j.estudo.perto.is_empty():
		_botoes(size.x * 0.5, y, "{agir} estudar %s" % String(j.estudo.perto["nome"]), 19, AZUL)
		y += 28.0
	if j.repondo != "":
		# a munição pelo módulo (doc §52)
		var nome := {"granadas": "granadas", "misseis": "mísseis", "morteiros": "morteiros"}[j.repondo] as String
		var conta := "%d/%d" % [Arsenal.municao(j.repondo), Arsenal.municao_max(j.repondo)]
		if j.repondo_reserva:
			_texto(Vector2(size.x * 0.5, y), "%s repõe %s %s · parado: guarda %d de metal para um corpo novo" % [j.repondo_de, nome, conta, Montagem.corpo_custo()], 15, LARANJA, true)
		elif j.repondo_sem_metal:
			_texto(Vector2(size.x * 0.5, y), "%s repõe %s %s · falta metal (%d cada)" % [j.repondo_de, nome, conta, int(Num.MUNICAO_PRECO[j.repondo])], 15, LARANJA, true)
		else:
			_texto(Vector2(size.x * 0.5, y), "%s repõe %s %s · %d de metal cada" % [j.repondo_de, nome, conta, int(Num.MUNICAO_PRECO[j.repondo])], 15, VERDE, true)


## O estudo em curso: o nome do lugar, a barra e o lembrete de ficar parado.
func _estudando(e: Estudo, y: float) -> void:
	var f := clampf(e.t / maxf(e.total, 0.01), 0.0, 1.0)
	_texto(Vector2(size.x * 0.5, y), "ESTUDANDO %s" % String(e.lugar["nome"]).to_upper(), 18, AZUL, true)
	var larg := 260.0
	var r := Rect2(Vector2(size.x * 0.5 - larg * 0.5, y + 10.0), Vector2(larg, 6.0))
	draw_rect(r.grow(1.5), SOMBRA)
	draw_rect(Rect2(r.position, Vector2(larg * f, r.size.y)), AZUL)
	_texto(Vector2(size.x * 0.5, y + 36.0), "%d%% · mexer o robô perde o estudo" % roundi(f * 100.0), 13, Color(1, 1, 1, 0.8), true)


## A antena transmitindo: a barra embaixo do título.
func _transmissao(partida: Partida, dy: float) -> void:
	var pq := partida.pesquisa
	if pq.transmitindo == "":
		return
	var larg := 300.0
	var r := Rect2(Vector2(size.x * 0.5 - larg * 0.5, 78.0 + dy), Vector2(larg, 6.0))
	var marco := pq.transmitindo == "marco"
	var parada := partida.antena_fator <= 0.0
	var t := ("TRANSMITINDO O MARCO %d" % (pq.marcos + 1) if marco else "TRANSMITINDO O RELATÓRIO %d" % (pq.enviados + 1)) + " · %d%%" % roundi(pq.transmissao * 100.0)
	if parada:
		t += " · a antena está sem energia"
	_texto(Vector2(size.x * 0.5, r.position.y + 24.0), t, 14, VERMELHO if parada else AZUL, true)
	draw_rect(r.grow(1.5), SOMBRA)
	draw_rect(Rect2(r.position, Vector2(larg * pq.transmissao, r.size.y)), LARANJA if marco else AZUL)


## Uma seta na roda em volta da mira, apontando para `alvo` no mundo (`fator` é o tamanho da roda na tela).
func _seta_para(alvo: Vector3, cor: Color, texto: String, fator: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var para := alvo - cam.global_position
	var frente := -cam.global_basis.z
	frente.y = 0.0
	var lado := cam.global_basis.x
	lado.y = 0.0
	if frente.length() < 0.01:
		return
	var a := atan2(para.dot(lado.normalized()), para.dot(frente.normalized()))
	var dir := Vector2(sin(a), -cos(a))
	var ponta := size * 0.5 + dir * minf(size.x, size.y) * fator
	var perp := Vector2(-dir.y, dir.x)
	Desenho2D.poligono(self, PackedVector2Array([ponta + dir * 12.0, ponta + perp * 9.0, ponta - perp * 9.0]), cor)
	_texto(ponta - dir * 18.0 + Vector2(0, 5), texto, 12, cor, true)


# ---------------------------------------------------------------- avisos

func _lista_noticias() -> void:
	var y := maxf(236.0, _fim_esquerda + 40.0)
	for n: Array in _noticias:
		var a := clampf(float(n[2]), 0.0, 1.0)
		_texto(Vector2(24, y), String(n[0]), 18, Color(LARANJA, a))
		y += 21.0
		if String(n[1]) != "":
			_texto(Vector2(24, y), String(n[1]), 16, Color(1, 1, 1, 0.85 * a))
			y += 20.0
		y += 8.0


func _especie_nova() -> void:
	if _especies.is_empty():
		return
	var a := clampf(minf((APRESENTA - _especie_t) * 3.0, _especie_t * 1.5), 0.0, 1.0)
	var y := size.y * 0.27
	_texto(Vector2(size.x * 0.5, y), "ESPÉCIE NOVA", 14, Color(AZUL, 0.9 * a), true)
	_texto(Vector2(size.x * 0.5, y + 34.0), String(_especies[0][0]).to_upper(), 32, Color(LARANJA, a), true)
	_texto(Vector2(size.x * 0.5, y + 60.0), String(_especies[0][1]), 17, Color(1, 1, 1, 0.9 * a), true)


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
	_texto(Vector2(size.x * 0.5, size.y * 0.42 + 30.0), "o módulo imprime outro em %d s (%d de metal)" % [ceili(falta), Montagem.corpo_custo()], 17, Color(1, 1, 1, 0.85), true)


func _derrota(partida: Partida) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.02, 0.72))
	var y := size.y * 0.38
	_texto(Vector2(size.x * 0.5, y), "SINAL PERDIDO", 44, VERMELHO, true)
	_texto(Vector2(size.x * 0.5, y + 40.0), partida.motivo, 20, Color(1, 1, 1, 0.9), true)
	var so: Node = jogo.get("sonda_no")
	if so:
		_texto(Vector2(size.x * 0.5, y + 70.0), String(so.call("resumo")), 16, Color(1, 1, 1, 0.7), true)
		_botoes(size.x * 0.5, y + 120.0, "{pular} recomeça em outro planeta", 18, Color(1, 1, 1, 0.95))
		return
	var mi: Node = jogo.get("missao_no")
	if mi:
		_texto(Vector2(size.x * 0.5, y + 70.0), String(mi.call("resumo")), 16, Color(1, 1, 1, 0.7), true)
		_botoes(size.x * 0.5, y + 120.0, "{pular} começa a missão de novo", 18, Color(1, 1, 1, 0.95))
		return
	_texto(Vector2(size.x * 0.5, y + 70.0), "a base aguentou %d horda%s" % [partida.ciclo, "" if partida.ciclo == 1 else "s"], 16, Color(1, 1, 1, 0.7), true)
	_botoes(size.x * 0.5, y + 120.0, "{pular} tenta de novo do começo da última calma", 18, Color(1, 1, 1, 0.95))
