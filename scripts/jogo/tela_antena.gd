class_name TelaAntena
extends VBoxContainer
## A tela da antena (doc §105, a G7 do plano), no molde da tela da Fábrica (`TelaFabrica`): era uma lista de texto
## corrida. Agora:
## - em cima, o próximo marco: as três réguas em barras (espécies lidas, relatórios enviados, dados guardados) e a
##   antena ligada; e o relógio da transmissão em curso, com o quanto falta;
## - os dois envios lado a lado (o relatório e o marco);
## - embaixo, os projetos em cartas, em quatro colunas por tema (prédios, o robô, armas, tropa e máquinas): a
##   miniatura (a foto do prédio ou o ícone), o nome e o custo (de 1 a 3 créditos, doc §126); a explicação sai
##   embaixo com o foco. Os já abertos ficam na coluna, apagados e com o ✓; os trancados pelo par, com o ✕.
## As cartas são botões do `Terminal` (setas, mouse, ✕ e os testes, que acham "Abrir: <nome>").

const AZUL := Color(0.5, 0.9, 1.0)
const LARANJA := Color(1.0, 0.62, 0.3)
const CINZA := Color(0.6, 0.66, 0.66)
const VERDE := Color(0.55, 1.0, 0.6)
const CREDITO := Color(1.0, 0.85, 0.4)
## As colunas: o título e os tipos de projeto que entram nela.
const COLUNAS := [["PRÉDIOS", ["predio"]], ["O ROBÔ", ["linha"]], ["ARMAS", ["arma"]], ["TROPA E MÁQUINAS", ["tropa", "maquina"]]]
## O ícone de cada projeto sem foto (`Icones`).
const ICONE := {"chassi": "couraca", "motor": "bocais", "dissipador": "radiador", "encaixes": "duplo", "sensores": "scanner",
	"copia": "corpo", "lanca_chamas": "lanca_chamas", "arco": "arco", "morteiro": "morteiro", "antiaereo": "misseis",
	"comando": "coroa", "andador": "maquina", "cerco": "maquina", "leve": "maquina", "caca": "asas"}
const CARTA_ALTO := 68.0  # cabem o nome em duas linhas ("Gerador geotérmico") e o custo

var term: Terminal
var partida: Partida
var jogo: Jogo
var _relogio: Label
var _relogio_barra: TelaFabrica.Barra
var _chave := ""


func montar(t: Terminal, j: Jogo) -> void:
	term = t
	jogo = j
	partida = j.partida
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_chave = _chave_agora()
	_montar_marco()
	_montar_envios()
	_montar_projetos()


func _process(_delta: float) -> void:
	if term == null or not term.aberto or is_queued_for_deletion():
		return
	if _chave_agora() != _chave:  # a transmissão acabou, chegou um crédito, um projeto abriu: refaz a tela
		_chave = _chave_agora()
		term.refazer.call_deferred()
		return
	var pq := partida.pesquisa
	if _relogio and pq.transmitindo != "":
		_relogio_barra.valor = pq.transmissao
		_relogio_barra.queue_redraw()
		_relogio.text = _texto_relogio()


func _chave_agora() -> String:
	var pq := partida.pesquisa
	return "%s|%d|%d|%d|%d|%d" % [pq.transmitindo, pq.enviados, pq.creditos, pq.abertos.size(), pq.marcos, partida.dados]


# ---------------------------------------------------------------- o marco e o relógio

func _montar_marco() -> void:
	var pq := partida.pesquisa
	var painel := _painel()
	add_child(painel)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 6)
	painel.add_child(caixa)
	var m := pq.proximo_marco()
	var titulo := term._rotulo(16, AZUL)
	caixa.add_child(titulo)
	if m.is_empty():
		titulo.text = "TODOS OS MARCOS ENVIADOS"
	else:
		titulo.text = "O PRÓXIMO MARCO · %d de %d" % [pq.marcos + 1, Num.MARCOS.size()]
		var grade := GridContainer.new()
		grade.columns = 3
		grade.add_theme_constant_override("h_separation", 12)
		grade.add_theme_constant_override("v_separation", 4)
		caixa.add_child(grade)
		var linhas := [["espécies lidas", pq.especies.size(), int(m["especies"])],
			["relatórios enviados", pq.enviados, int(m["relatorios"])],
			["dados guardados", partida.dados, int(m["dados"])]]
		for ln: Array in linhas:
			var feito := int(ln[1]) >= int(ln[2])
			var nome := term._rotulo(16, Color(1, 1, 1, 0.9))
			nome.text = ("✓ " if feito else "") + String(ln[0])
			nome.custom_minimum_size = Vector2(190, 0)
			grade.add_child(nome)
			var barra := TelaFabrica.Barra.new()
			barra.valor = clampf(float(ln[1]) / maxf(1.0, float(ln[2])), 0.0, 1.0)
			barra.cor = VERDE if feito else AZUL
			barra.custom_minimum_size = Vector2(300, 10)
			barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			grade.add_child(barra)
			var conta := term._rotulo(16, VERDE if feito else Color(1, 1, 1, 0.85))
			conta.text = "%d de %d" % [mini(int(ln[1]), int(ln[2])), int(ln[2])]
			grade.add_child(conta)
		var ant := term._rotulo(16, VERDE if partida.antena_fator > 0.0 else LARANJA)
		ant.text = "✓ a antena está ligada" if partida.antena_fator > 0.0 else "a antena está sem energia: a transmissão espera"
		caixa.add_child(ant)
	# o relógio da transmissão
	if pq.transmitindo != "":
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		caixa.add_child(linha)
		var qual := term._rotulo(16, LARANJA)
		qual.text = "TRANSMITINDO O MARCO" if pq.transmitindo == "marco" else "TRANSMITINDO O RELATÓRIO %d" % (pq.enviados + 1)
		linha.add_child(qual)
		_relogio_barra = TelaFabrica.Barra.new()
		_relogio_barra.valor = pq.transmissao
		_relogio_barra.cor = LARANJA
		_relogio_barra.custom_minimum_size = Vector2(0, 12)
		_relogio_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_relogio_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(_relogio_barra)
		_relogio = term._rotulo(16, Color(1, 1, 1, 0.9))
		_relogio.text = _texto_relogio()
		linha.add_child(_relogio)


func _texto_relogio() -> String:
	var pq := partida.pesquisa
	var total := float(pq.proximo_marco().get("tempo", 40.0)) if pq.transmitindo == "marco" else Num.RELATORIO_TEMPO
	if partida.antena_fator <= 0.0:
		return "%d%% · parada, sem energia" % roundi(pq.transmissao * 100.0)
	return "%d%% · faltam %d s" % [roundi(pq.transmissao * 100.0), ceili(total * (1.0 - pq.transmissao) / partida.antena_fator)]


# ---------------------------------------------------------------- os envios

func _montar_envios() -> void:
	var pq := partida.pesquisa
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	add_child(linha)
	if pq.transmitindo != "":
		var b := term._item("Transmitindo… %d%%" % roundi(pq.transmissao * 100.0), "A antena está ocupada. Sem energia, a transmissão para e espera.",
			func() -> String: return "a antena já está transmitindo", true, linha)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	var falta := pq.falta_relatorio(partida.dados, true)
	var r := term._item("Mandar um relatório · %d dados" % pq.custo_relatorio(),
		"Os dados juntados viram um relatório para a nave-colônia (%d s transmitindo). A resposta é um crédito para abrir um projeto." % int(Num.RELATORIO_TEMPO),
		func() -> String: return partida.transmitir("relatorio"), falta != "", linha)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mc := pq.proximo_marco()
	if not mc.is_empty():
		var fm := pq.falta_marco(partida.dados, true)
		var b := term._item("Mandar o MARCO %d · %d dados" % [pq.marcos + 1, int(mc["dados"])],
			"%s Pede %d espécies lidas e %d relatórios enviados. %s" % [mc["texto"], int(mc["especies"]), int(mc["relatorios"]), ("Falta: " + fm + ".") if fm != "" else "Pronto para ir."],
			func() -> String: return partida.transmitir("marco"), fm != "", linha)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


# ---------------------------------------------------------------- os projetos

func _montar_projetos() -> void:
	var pq := partida.pesquisa
	var titulo := HBoxContainer.new()
	titulo.add_theme_constant_override("separation", 8)
	add_child(titulo)
	var rt := term._rotulo(16, AZUL)
	rt.text = "PROJETOS"
	titulo.add_child(rt)
	var cr := Estrela.new()
	cr.custom_minimum_size = Vector2(16, 16)
	cr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titulo.add_child(cr)
	var rc := term._rotulo(16, CREDITO if pq.creditos > 0 else CINZA)
	rc.text = "%d crédito%s · os projetos custam de 1 a 3" % [pq.creditos, "" if pq.creditos == 1 else "s"] if pq.creditos > 0 else "sem crédito: mande um relatório"
	titulo.add_child(rc)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 10)
	add_child(colunas)
	for col: Array in COLUNAS:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_stretch_ratio = 1.0
		v.add_theme_constant_override("separation", 6)
		colunas.add_child(v)
		var cab := term._rotulo(16, Color(AZUL, 0.8))
		cab.text = String(col[0])
		v.add_child(cab)
		var algum := false
		for nome: String in _projetos(col[1]):
			v.add_child(_carta(nome))
			algum = true
		if not algum:
			var nada := term._rotulo(16, CINZA)
			nada.text = "nada agora"
			v.add_child(nada)


## Os projetos da coluna, na ordem do jogo: os que dá para abrir e os abertos (os que ainda não apareceram, não).
func _projetos(tipos: Array) -> Array[String]:
	var r: Array[String] = []
	var pq := partida.pesquisa
	for nome: String in Num.PROJETOS_ORDEM:
		var pr: Dictionary = Num.PROJETOS[nome]
		if not tipos.has(String(pr["tipo"])):
			continue
		if pr["tipo"] == "maquina" and not pq.aberto(nome) and not jogo.maquina_liberada(nome):
			continue  # o andador só aparece com o leve comprado, e o cerco com o andador (doc §71)
		r.append(nome)
	return r


## A carta de um projeto: a miniatura (a foto do prédio, ou o ícone), o nome e o custo; aberto, apagada com o ✓.
func _carta(nome: String) -> Control:
	var pq := partida.pesquisa
	var pr: Dictionary = Num.PROJETOS[nome]
	var aberto := pq.aberto(nome)
	var trancado := not aberto and pq.trancado_por(nome) != ""  # o outro do par foi aberto (doc §126)
	var custa := Num.creditos_de(nome)
	var sem := pq.creditos < custa
	var c: Control
	var b: Button = null
	if aberto or trancado:
		var p := PanelContainer.new()
		var e := StyleBoxFlat.new()
		e.bg_color = Color(0.05, 0.08, 0.07, 0.6)
		e.set_corner_radius_all(4)
		e.set_content_margin_all(0)
		p.add_theme_stylebox_override("panel", e)
		c = p
	else:
		b = Button.new()
		b.set_meta("chave", "Abrir: %s" % pr["titulo"])
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.07, 0.1, 0.12, 0.95)
		normal.set_corner_radius_all(4)
		normal.set_content_margin_all(0)
		var foco := normal.duplicate() as StyleBoxFlat
		foco.bg_color = Color(0.1, 0.24, 0.31, 0.97)
		foco.border_color = AZUL
		foco.set_border_width_all(2)
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", foco)
		b.add_theme_stylebox_override("focus", foco)
		b.add_theme_stylebox_override("pressed", foco)
		c = b
	c.custom_minimum_size = Vector2(0, CARTA_ALTO)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var linha := HBoxContainer.new()
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linha.offset_left = 6
	linha.offset_right = -6
	linha.add_theme_constant_override("separation", 8)
	c.add_child(linha)
	var foto: Control
	var tex: Texture2D = Miniaturas.texturas.get(nome if pr["tipo"] == "predio" else ("tropa_" + nome if pr["tipo"] == "tropa" else "maq_" + nome))
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foto = tr
	else:
		foto = Icones.no(String(ICONE.get(nome, "peca")), 40.0, Color(0.85, 0.93, 1.0))
	foto.custom_minimum_size = Vector2(52, 44)
	foto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foto.modulate = Color(1, 1, 1, 0.4) if aberto else (Color(1, 1, 1, 0.18) if trancado else (Color(0.7, 0.72, 0.74) if sem else Color.WHITE))
	linha.add_child(foto)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	textos.add_theme_constant_override("separation", 0)
	linha.add_child(textos)
	var titulo := term._rotulo(16, Color(1, 1, 1, 0.45) if aberto else (Color(1, 1, 1, 0.25) if trancado else (Color(1, 1, 1, 0.7) if sem else Color(1, 1, 1, 0.95))))
	titulo.text = String(pr["titulo"])
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textos.add_child(titulo)
	var custo := term._rotulo(16, VERDE if aberto else (Color(CINZA, 0.5) if trancado else (CINZA if sem else CREDITO)))
	var par := Num.par_de(nome)
	if aberto:
		custo.text = "✓ aberto"
	elif trancado:
		custo.text = "✕ ficou o par"
	else:
		custo.text = ("%d crédito" if custa == 1 else "%d créditos") % custa + (" · par" if par != "" else "")
	textos.add_child(custo)
	_ignorar_mouse(linha)
	if b:
		var texto := String(pr["texto"])
		texto = texto.left(1).to_upper() + texto.substr(1) + "."
		if par != "":
			texto += " Só um dos dois por partida: este ou %s." % String(Num.PROJETOS[par]["titulo"]).to_lower()
		term._registrar(b, texto, func() -> String: return pq.falta_abrir(nome))
	return c


func _painel() -> PanelContainer:
	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.075, 0.09, 0.95)
	estilo.border_color = Color(AZUL, 0.35)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(5)
	estilo.set_content_margin_all(12)
	painel.add_theme_stylebox_override("panel", estilo)
	return painel


func _ignorar_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignorar_mouse(c)


## A estrela do crédito (a mesma da tela do jogo, `Icones.recurso`).
class Estrela extends Control:
	func _draw() -> void:
		Icones.recurso(self, "creditos", size * 0.5, size.y * 0.5, Icones.CORES["creditos"])
