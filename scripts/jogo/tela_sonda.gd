class_name TelaSonda
## O que a `ModoSonda` põe na tela, no caminho C (docs/VISUAL-HUD.md §7): pouco texto, ícones e medidores. O único
## botão é o da ação que dá para fazer agora, com o nome dela, junto da sonda ("△ escanear", relatório §196,
## `Preferencias.mostrar_botao`). Em cima à direita, o dia e a noite, o último estudo e o conserto (relatório §209; a experiência só no menu, §210); no mundo, em volta da marca
## do farol do lugar, o anel do estudo com as ondas embaixo (e o mesmo anel na carcaça e na caixa-preta lidas); com o corpo destruído, o
## ícone dele no meio. O menu do conserto e das melhorias é o `MenuOficina`.

const ANEL := 36.0  # o raio do anel do estudo
const ACAO_ALTO := 3.2  # m acima do pé da sonda: onde vai o "△ escanear"
const ACAO_TAM := 20
const LUGAR_VISTO := Planeta.SOBE  # m: o lugar mais perto ganha o marcador no mundo (com o farol baixo subindo)
const NIVEIS := [Color(0.7, 1.0, 0.7), Color(0.95, 0.9, 0.55), Color(1.0, 0.62, 0.25), Color(1.0, 0.3, 0.22), Color(1.0, 0.3, 0.22)]


static func desenhar(m: ModoSonda, h: HudJogo) -> void:
	if m.menu:
		m.oficina.desenhar(h)
		return
	_canto(m, h)
	_no_mundo(m, h)
	if m.estado == ModoSonda.Drone.PARA_BASE or m.estado == ModoSonda.Drone.NA_BASE:
		_sem_corpo(m, h)


# ---------------------------------------------------------------- em cima à direita

## Em cima à direita (o teste dele, relatório §209; era em cima à esquerda, que ficou só com os avisos): cada linha com
## o ícone na beira da tela e o número (ou o resto) à esquerda dele. A experiência saiu do HUD (§210): só o menu das
## melhorias mostra quanto há.
static func _canto(m: ModoSonda, h: HudJogo) -> void:
	var x := h.size.x - 36.0  # o meio dos ícones
	var y := 10.0  # (a linha de antes da primeira)
	if m.dia_noite:
		y += 30.0
		var noite := m.dia_noite.noite()
		var cor := Color(0.6, 0.72, 1.0) if noite else Color(1.0, 0.85, 0.55)
		if noite and m.dia_noite.eclipse >= 0.5:  # (o eclipse: a lua de crepúsculo e o tempo até o sol voltar, §356)
			cor = Eventos.COR_ECLIPSE
		Icones.desenhar(h, "lua" if noite else "sol", Vector2(x, y - 6.0), 18.0, cor, 1.6)
		var f := m.dia_noite.falta_virar()
		h.escrever(Vector2(x - 18.0, y), "%d min" % ceili(f / 60.0) if f >= 60.0 else "%d s" % ceili(f), 16, Color(cor, 0.85), false, true)
	# o último estudo (P4): a Terra pediu; feito, o planeta estudado
	if m.jogo.partida.estudado:
		y += 30.0
		Icones.desenhar(h, "terra", Vector2(x, y - 6.0), 20.0, HudJogo.OURO, 1.5)
		Icones.desenhar(h, "check", Vector2(x - 24.0, y - 6.0), 16.0, HudJogo.OURO, 2.4)
	elif m.final_id >= 0 and not m.final():
		y += 30.0
		Icones.desenhar(h, "terra", Vector2(x, y - 6.0), 20.0, Color(HudJogo.OURO, 0.6 + 0.4 * sin(m._t * 3.0)), 1.5)
		Icones.desenhar(h, "lugar", Vector2(x - 26.0, y - 6.0), 16.0, HudJogo.OURO, 1.8)
	_conserto(m, h, x, y + 32.0)


## A chave do conserto (relatório §150): vindo, trabalhando (com a barra), esperando a sonda parar (a chave e o ícone
## de parar piscando), esperando a calma (o relógio) ou o convite, com o corpo ferido ou a munição no fim. Da direita
## para a esquerda: a chave em `x`, o ícone depois dela e a barra.
static func _conserto(m: ModoSonda, h: HudJogo, x: float, y: float) -> void:
	var c := m.corpo
	if c == null or c.destruido:
		return
	var br := HudJogo.BRANCO
	var cia := HudJogo.CIANO
	var q := clampf(c.vida / c.vida_max, 0.0, 1.0)
	var pisca := fmod(m._t, 0.6) < 0.35
	var barra := -1.0  # de 0 a 1; -1 sem barra
	var cor_chave := br
	var depois := ""  # o ícone depois da chave
	var cor_depois := cia
	match m.manut:
		ModoSonda.Manut.INDO:
			cor_chave = cia
			depois = "seta"
			barra = 1.0 - clampf(m._falta_manut() / maxf(1.0, m.manut_longe), 0.0, 1.0)
		ModoSonda.Manut.CONSERTANDO:
			cor_chave = cia
			if not m.parada:
				cor_chave = HudJogo.LAR if pisca else br
				depois = "parar"
				cor_depois = cor_chave
			elif not m.pendentes.is_empty():
				depois = m.pendentes[0]
				barra = clampf(m._instala_t / ModoSonda.INSTALA, 0.0, 1.0)
			elif c.ferida() or not m.armas.falta_repor():
				barra = q
			elif not m._carga_pronta():
				depois = "caixa"
				barra = fmod(m._t * 0.5, 1.0)
			else:
				depois = "caixa"
				barra = clampf(m._instala_t / (ModoSonda.REPOE / m._solda()), 0.0, 1.0)
		_:
			if m._retomar_t >= 0.0 and m._tem_trabalho():
				cor_chave = Color(HudJogo.LAR, 0.8)
				depois = "relogio"
				cor_depois = cor_chave
			elif q < 0.9 and not m.luta and m.estado == ModoSonda.Drone.GUARDADO:
				cor_chave = Color(br, 0.55 + 0.3 * sin(m._t * 3.0))
				barra = q
			elif m.armas.pede_repor() and not m.luta and m.estado == ModoSonda.Drone.GUARDADO:
				cor_chave = Color(br, 0.55 + 0.3 * sin(m._t * 3.0))
				depois = "caixa"
				cor_depois = cor_chave
			else:
				return
	Icones.desenhar(h, "conserto", Vector2(x, y - 6.0), 22.0, cor_chave, 1.5)
	var xd := x - 22.0
	if depois != "":
		Icones.desenhar(h, depois, Vector2(xd - 8.0, y - 6.0), 18.0, cor_depois, 1.6)
		xd -= 26.0
	if barra >= 0.0:
		var r := Rect2(xd - 120.0, y - 7.5, 120.0, 3.0)
		h.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.3))
		h.draw_rect(r, Color(br, 0.22))
		h.draw_rect(Rect2(r.position, Vector2(r.size.x * barra, 3.0)), cor_chave if m.manut == ModoSonda.Manut.NADA else cia)


# ---------------------------------------------------------------- no mundo

## O ponto do mundo na tela, ou INF atrás da câmera ou longe da beira.
static func na_tela(h: Control, p: Vector3) -> Vector2:
	var cam := h.get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(p):
		return Vector2.INF
	var q := cam.unproject_position(p)
	if q.x < -80.0 or q.y < -80.0 or q.x > h.size.x + 80.0 or q.y > h.size.y + 80.0:
		return Vector2.INF
	return q


static func _no_mundo(m: ModoSonda, h: HudJogo) -> void:
	var cia := HudJogo.CIANO
	# o estudo: o anel enchendo em volta do lugar e, embaixo, o nível, como antes de soltar o drone (as ondas não se
	# contam: o jogador fica atento sem saber se ainda vem mais; relatório §322)
	if m.estado == ModoSonda.Drone.SAINDO or m.estado == ModoSonda.Drone.ESTUDANDO:
		var c := na_tela(h, _topo(m, m.lugar))
		if c.is_finite():
			var cor := HudJogo.OURO if m.final() else cia
			if m.longe:
				cor = HudJogo.LAR if fmod(m._t, 0.6) < 0.35 else HudJogo.VER
			_anel(h, c, ANEL, clampf(m.progresso / m.total, 0.0, 1.0), cor)
			_nivel(h, c, m.nivel_de(m.lugar))
		return
	# a leitura de uma carcaça ou de uma caixa-preta (P4, P5): o mesmo anel em cima dela
	if m.estado == ModoSonda.Drone.LENDO:
		var caixa := m.leitura.has("destroco")
		var c := na_tela(h, Vector3(m.leitura["pos"]) + Vector3.UP * 1.6)
		if c.is_finite():
			var cor := HudJogo.FERRUGEM if caixa else HudJogo.VERDE
			if m.leitura_longe:
				cor = HudJogo.LAR if fmod(m._t, 0.6) < 0.35 else HudJogo.VER
			_anel(h, c, 26.0, clampf(m.lidas / float(m.leitura.get("t", ModoSonda.LER)), 0.0, 1.0), cor)
			Icones.desenhar(h, "sonda" if caixa else "desconhecido", c, 20.0, cor, 1.6)
		return
	if m.estado != ModoSonda.Drone.GUARDADO and m.estado != ModoSonda.Drone.VOLTANDO:
		return
	# a horda vem atrás (relatório §167): em volta do lugar, o vermelho enche até a distância em que ela desiste
	if m.luta and not m.lugar.is_empty():
		var c := na_tela(h, _topo(m, m.lugar))
		if c.is_finite():
			_anel(h, c, ANEL, clampf(m._dist(m.lugar["pos"]) / ModoSonda.DESISTE, 0.0, 1.0), HudJogo.VER)
		return
	if m.estado != ModoSonda.Drone.GUARDADO:
		return
	# o lugar mais perto: o nível embaixo da marca do farol; perto o bastante para o drone sair, o anel vazio pulsando
	var l := m.lugar_mais_perto()
	if not l.is_empty() and m._dist(l["pos"]) < LUGAR_VISTO:
		var perto := not m.lugar_perto().is_empty()
		if perto:  # (o botão fica em cima da sonda, com o lugar fora da tela também; relatório §266)
			_acao(m, h, "escanear")
		var c := na_tela(h, _topo(m, l))
		if c.is_finite():
			var nv := m.nivel_de(l)
			var cor := HudJogo.OURO if int(l["id"]) == m.final_id else cia
			if perto:
				_anel(h, c, ANEL, 0.0, Color(cor, 0.5 + 0.35 * sin(m._t * 4.0)))
			_nivel(h, c, nv)
			if String(l.get("quando", "")) == "noite":
				Icones.desenhar(h, "lua", c + Vector2(26.0, -18.0), 16.0, Color(0.6, 0.72, 1.0), 1.6)
	# perto de um lugar fechado agora (relatório §161): o losango vazado e o sol ou a lua de quando ele abre
	if m.dia_noite:
		var f := m.lugar_fechado_perto(ModoSonda.PERTO + 30.0)
		if not f.is_empty():
			var c := na_tela(h, _topo(m, f))
			if c.is_finite():
				var so_noite := String(f.get("quando", "")) == "noite"
				var cor := Color(0.6, 0.72, 1.0) if so_noite else Color(1.0, 0.85, 0.55)
				h.draw_polyline(PackedVector2Array([c + Vector2(0, -12), c + Vector2(8, 0), c + Vector2(0, 12), c + Vector2(-8, 0), c + Vector2(0, -12)]), cor, 1.8, true)
				Icones.desenhar(h, "lua" if so_noite else "sol", c + Vector2(22.0, -14.0), 18.0, cor, 1.6)
	if not m.lugar_perto().is_empty():
		return
	# perto de um destroço com a caixa-preta por ler (P5) ou de uma carcaça desconhecida (P4): o ícone em cima dela
	if not m._caixa.is_empty():
		var c := na_tela(h, Vector3(m._caixa["topo"]) + Vector3.UP * 1.2)
		if c.is_finite():
			_anel(h, c, 22.0, 0.0, Color(HudJogo.FERRUGEM, 0.45 + 0.35 * sin(m._t * 4.0)))
			Icones.desenhar(h, "sonda", c, 20.0, HudJogo.FERRUGEM, 1.6)
			_acao(m, h, "ler")
	elif not m._carcaca.is_empty():
		var c := na_tela(h, Vector3(m._carcaca["pos"]) + Vector3.UP * 1.4)
		if c.is_finite():
			_anel(h, c, 22.0, 0.0, Color(HudJogo.VERDE, 0.45 + 0.35 * sin(m._t * 4.0)))
			Icones.desenhar(h, "desconhecido", c, 20.0, HudJogo.VERDE, 1.6)
			_acao(m, h, "escanear")


## O botão da ação (△ / E) e o nome dela, centrados em cima da sonda (relatório §196: perto de onde o jogador olha,
## em vez de ao lado do anel do lugar), enquanto `Preferencias.mostrar_botao()`.
static func _acao(m: ModoSonda, h: HudJogo, verbo: String) -> void:
	if not Preferencias.mostrar_botao():
		return
	var p := na_tela(h, m.onde() + Vector3.UP * ACAO_ALTO)
	if not p.is_finite():
		p = Vector2(h.size.x * 0.5, h.size.y * 0.64)
	var fonte: Font = h._fonte if h._fonte else ThemeDB.fallback_font
	var t := "{agir} " + verbo
	var w := Botoes.largura(t, fonte, ACAO_TAM)
	Botoes.desenhar(h, fonte, Vector2(p.x - w * 0.5, p.y), t, ACAO_TAM, HudJogo.BRANCO, -1, 4)


## O nível de um lugar embaixo do anel dele: um ponto por nível, na cor do nível (antes e durante o estudo).
static func _nivel(h: Control, c: Vector2, nv: int) -> void:
	for i in nv:
		h.draw_circle(c + Vector2((i - (nv - 1) * 0.5) * 9.0, 28.0), 2.6, NIVEIS[mini(nv, 5) - 1])


## Em cima do modelo do lugar `l`: a marca do farol (`LugaresVisual.farol`), que o anel cerca.
static func _topo(m: ModoSonda, l: Dictionary) -> Vector3:
	var v: Variant = l.get("visual")
	if v is Node3D and is_instance_valid(v):
		var mk := (v as Node3D).get_node_or_null("Farol/Marca") as Node3D
		if mk:
			return mk.global_position
	var alto := float(m._alto_de.get(int(l["id"]), 2.0))
	return Vector3(l["pos"]) + Vector3.UP * (alto + 1.8)


## O anel: a trilha apagada e o pedaço `q` (de 0 a 1) cheio, de cima, no sentido do relógio.
static func _anel(h: Control, c: Vector2, r: float, q: float, cor: Color) -> void:
	h.draw_arc(c, r, 0.0, TAU, 48, Color(0, 0, 0, 0.25), 4.5, true)
	h.draw_arc(c, r, 0.0, TAU, 48, Color(HudJogo.BRANCO, 0.18), 2.5, true)
	if q > 0.002:
		h.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * q, maxi(6, ceili(48 * q)), cor, 2.5, true)


## O corpo destruído (doc §66): o ícone dele no meio e, com o drone na base, o anel do corpo novo.
static func _sem_corpo(m: ModoSonda, h: HudJogo) -> void:
	var c := Vector2(h.size.x * 0.5, h.size.y * 0.4)
	Icones.desenhar(h, "corpo_perdido", c, 56.0, HudJogo.VER, 1.4)
	if m.estado == ModoSonda.Drone.NA_BASE:
		_anel(h, c, 44.0, 1.0 - clampf(m._corpo_t / ModoSonda.CORPO_TEMPO, 0.0, 1.0), HudJogo.BRANCO)
	else:
		_anel(h, c, 44.0, 0.0, Color(HudJogo.VER, 0.5))
