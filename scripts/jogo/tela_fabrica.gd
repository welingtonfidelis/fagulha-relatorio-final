class_name TelaFabrica
extends VBoxContainer
## A tela da fábrica de combate (doc §41 e §42), pedida pelo usuário "mais visual" (2026-12-04):
## - as vagas da tropa: um quadradinho por vaga (verde de pé, amarelo ferido, laranja na fila, escuro livre);
## - as cinco cartas, com a foto do robô (`Miniaturas`, "tropa_<tipo>"), o preço em ícones e o tempo; a que pede
##   pesquisa sai escura, com o cadeado;
## - o quadro do robô escolhido: o papel dele em etiquetas, o texto e quatro barras (vida, fogo, alcance, rapidez);
## - a fila desta fábrica: o retrato de cada robô, o primeiro com a barra do quanto falta, e o botão de tirar.
## As cartas são botões do `Terminal` (setas, mouse, ✕ e os testes, que acham a carta pelo nome).

const AZUL := Color(0.5, 0.9, 1.0)
const LARANJA := Color(1.0, 0.62, 0.3)
const CINZA := Color(0.6, 0.66, 0.66)
const VERMELHO := Color(1.0, 0.45, 0.35)
const VERDE := Color(0.55, 1.0, 0.6)
const FOTO := 164.0  # a altura da foto na carta
## A cor de cada tipo: a faixa no alto da carta e as barras do quadro.
const COR := {"atirador": Color(0.5, 0.85, 1.0), "chama": Color(1.0, 0.55, 0.25), "antiaereo": Color(1.0, 0.85, 0.35),
	"pesado": Color(0.7, 0.88, 0.45), "reparador": Color(0.45, 1.0, 0.8)}
const PAPEL := {"atirador": ["CHÃO", "ALCANCE MÉDIO"], "chama": ["CHÃO", "DE PERTO", "FOGO EM CONE"],
	"antiaereo": ["SÓ NO AR", "MÍSSEIS"], "pesado": ["CHÃO", "ESTOURO", "METADE DA MORDIDA"],
	"reparador": ["CONSERTA PRÉDIOS", "CURA A TROPA", "SEM ARMA"]}
## O máximo de cada barra (o melhor entre os cinco).
const MAX_VIDA := 180.0
const MAX_FOGO := 7.2
const MAX_ALCANCE := 32.0
const MAX_VEL := 5.2

var term: Terminal
var fab: Predio
var tropa: Tropa
var partida: Partida
var escolhido := "atirador"
var _vagas: Vagas
var _vagas_texto: Label
var _cartas := {}  # tipo -> {"foto": TextureRect, "custo": Array[Label], "tem_foto": bool}
var _q_nome: Label
var _q_papel: HBoxContainer
var _q_texto: Label
var _q_barras: Array = []  # [Barra, Label] por linha
var _q_aviso: Label
var _slots: Array[SlotFila] = []
var _fila_texto: Label
var _chave := ""


static func retratos() -> Array:
	return Num.TROPA_ORDEM.map(func(t: String) -> String: return "tropa_" + t)


func montar(t: Terminal, p: Predio, tr: Tropa, pa: Partida) -> void:
	term = t
	fab = p
	tropa = tr
	partida = pa
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_chave = _chave_agora()
	_montar_vagas()
	_montar_cartas()
	_montar_quadro()
	_montar_fila()
	var dica := term._rotulo(13, CINZA)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.text = "Ordens para a tropa toda: %s segue o robô · %s segura aqui · na visão do drone, a carta Tropa (segurar, defender, voltar)." % (["↑", "←"] if Botoes.controle else ["Z", "B"])
	add_child(dica)
	_mostrar(escolhido)
	_atualizar()


func _process(_delta: float) -> void:
	if term == null or not term.aberto or term.predio != fab or is_queued_for_deletion():
		return
	if _chave_agora() != _chave:  # nasceu um, caiu um, a pesquisa abriu: refaz a tela
		_chave = _chave_agora()
		term.refazer.call_deferred()
		return
	_atualizar()


## O que, mudando, pede a tela de novo: a fila, a tropa, o teto e os tipos abertos.
func _chave_agora() -> String:
	var abertos := ""
	for t: String in Num.TROPA_ORDEM:
		abertos += "1" if tropa.aberto(t) else "0"
	return "%d|%d|%d|%d|%s" % [fab.fila.size(), tropa.vivos().size(), tropa.na_fila(), tropa.teto(), abertos]


# ---------------------------------------------------------------- as vagas

func _montar_vagas() -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	add_child(linha)
	var rt := term._rotulo(15, AZUL)
	rt.text = "TROPA"
	linha.add_child(rt)
	_vagas = Vagas.new()
	_vagas.custom_minimum_size = Vector2(Vagas.LADO * tropa.teto() + Vagas.VAO * (tropa.teto() - 1), Vagas.LADO)
	_vagas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(_vagas)
	_vagas_texto = term._rotulo(15, Color(1, 1, 1, 0.85))
	linha.add_child(_vagas_texto)


# ---------------------------------------------------------------- as cartas

func _montar_cartas() -> void:
	var fileira := HBoxContainer.new()
	fileira.add_theme_constant_override("separation", 10)
	add_child(fileira)
	for t: String in Num.TROPA_ORDEM:
		fileira.add_child(_carta(t))


func _carta(t: String) -> Button:
	var f: Dictionary = Num.TROPA[t]
	var aberto := tropa.aberto(t)
	var cor: Color = COR[t]
	var b := Button.new()
	b.set_meta("chave", String(TropaVisual.NOMES[t]))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(150, 0)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.1, 0.12, 0.95)
	normal.set_corner_radius_all(5)
	normal.set_content_margin_all(0)
	var foco := normal.duplicate() as StyleBoxFlat
	foco.bg_color = Color(0.1, 0.24, 0.31, 0.97)
	foco.border_color = AZUL
	foco.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", foco)
	b.add_theme_stylebox_override("focus", foco)
	b.add_theme_stylebox_override("pressed", foco)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa.add_theme_constant_override("separation", 4)
	b.add_child(caixa)
	var faixa := ColorRect.new()
	faixa.color = Color(cor, 0.85 if aberto else 0.3)
	faixa.custom_minimum_size = Vector2(0, 4)
	caixa.add_child(faixa)
	# a foto, com o cadeado por cima quando pede pesquisa
	var moldura := Control.new()
	moldura.custom_minimum_size = Vector2(0, FOTO)
	caixa.add_child(moldura)
	var fundo := Fundo.new()
	fundo.cor = cor
	fundo.chao = aberto
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.offset_left = 6
	fundo.offset_right = -6
	moldura.add_child(fundo)
	var foto := TextureRect.new()
	foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.modulate = Color(1, 1, 1) if aberto else Color(0.28, 0.28, 0.3)
	moldura.add_child(foto)
	var tex: Texture2D = Miniaturas.texturas.get("tropa_" + t)
	foto.texture = tex
	if not aberto:
		var cad := Icone.new()
		cad.forma = "cadeado"
		cad.cor = Color(1.0, 0.75, 0.6, 0.95)
		cad.custom_minimum_size = Vector2(34, 34)
		cad.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		cad.offset_left = -17
		cad.offset_right = 17
		cad.offset_top = -30
		cad.offset_bottom = 4
		moldura.add_child(cad)
		var lp := term._rotulo(14, Color(1.0, 0.6, 0.45))
		lp.text = "pesquisa: " + String(Num.PROJETOS[String(f["projeto"])]["titulo"])
		lp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		lp.offset_left = -90
		lp.offset_right = 90
		lp.offset_top = -40
		lp.offset_bottom = -16
		moldura.add_child(lp)
	# o nome
	var nome := term._rotulo(18, Color(1, 1, 1, 0.95) if aberto else Color(1, 1, 1, 0.5))
	nome.text = String(TropaVisual.NOMES[t])
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(nome)
	# o preço e o tempo, em ícones
	var precos := HBoxContainer.new()
	precos.alignment = BoxContainer.ALIGNMENT_CENTER
	precos.add_theme_constant_override("separation", 5)
	caixa.add_child(precos)
	var custo: Array[Label] = []
	custo.append(_icone_numero(precos, "metal", Color(0.55, 0.75, 0.95), str(int(f["metal"]))))
	if int(f["bio"]) > 0:
		custo.append(_icone_numero(precos, "bio", Color(0.5, 0.9, 0.45), str(int(f["bio"]))))
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(6, 0)
	precos.add_child(vao)
	_icone_numero(precos, "tempo", Color(0.8, 0.85, 0.9), "%d s" % int(f["tempo"]))
	var pe := Control.new()
	pe.custom_minimum_size = Vector2(0, 6)
	caixa.add_child(pe)
	b.custom_minimum_size.y = 4 + FOTO + 26 + 22 + 6 + 16
	_ignorar_mouse(caixa)
	_cartas[t] = {"foto": foto, "custo": custo, "metal": int(f["metal"]), "bio": int(f["bio"])}
	term._registrar(b, "", func() -> String: return tropa.pedir(fab, t))
	b.focus_entered.connect(func() -> void: _mostrar(t))
	return b


func _icone_numero(pai: HBoxContainer, forma: String, cor: Color, texto: String) -> Label:
	var ic := Icone.new()
	ic.forma = forma
	ic.cor = cor
	ic.custom_minimum_size = Vector2(16, 16)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pai.add_child(ic)
	var l := term._rotulo(15, Color(0.85, 0.93, 1.0))
	l.text = texto
	pai.add_child(l)
	return l


func _ignorar_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignorar_mouse(c)


# ---------------------------------------------------------------- o quadro do robô escolhido

func _montar_quadro() -> void:
	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.075, 0.09, 0.95)
	estilo.border_color = Color(AZUL, 0.35)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(5)
	estilo.set_content_margin_all(12)
	painel.add_theme_stylebox_override("panel", estilo)
	add_child(painel)
	var duas := HBoxContainer.new()
	duas.add_theme_constant_override("separation", 24)
	painel.add_child(duas)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esq.add_theme_constant_override("separation", 6)
	duas.add_child(esq)
	_q_nome = term._rotulo(22, LARANJA)
	esq.add_child(_q_nome)
	_q_papel = HBoxContainer.new()
	_q_papel.add_theme_constant_override("separation", 6)
	esq.add_child(_q_papel)
	_q_texto = term._rotulo(15, Color(0.85, 0.92, 1.0, 0.9))
	_q_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_q_texto.custom_minimum_size = Vector2(300, 0)
	esq.add_child(_q_texto)
	_q_aviso = term._rotulo(15, VERMELHO)
	_q_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	esq.add_child(_q_aviso)
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 8)
	grade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	duas.add_child(grade)
	for nome: String in ["Vida", "Fogo", "Alcance", "Rapidez"]:
		var l := term._rotulo(14, CINZA)
		l.text = nome
		l.custom_minimum_size = Vector2(64, 0)
		grade.add_child(l)
		var barra := Barra.new()
		barra.custom_minimum_size = Vector2(230, 14)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grade.add_child(barra)
		var v := term._rotulo(14, Color(1, 1, 1, 0.85))
		v.custom_minimum_size = Vector2(150, 0)
		grade.add_child(v)
		_q_barras.append([l, barra, v])


## Põe no quadro o robô `t` (a carta com o foco).
func _mostrar(t: String) -> void:
	escolhido = t
	var f: Dictionary = Num.TROPA[t]
	var cor: Color = COR[t]
	_q_nome.text = String(TropaVisual.NOMES[t])
	for c in _q_papel.get_children():
		c.queue_free()
	for p: String in PAPEL[t]:
		_q_papel.add_child(_etiqueta(p, cor))
	_q_texto.text = String(f["texto"]).left(1).to_upper() + String(f["texto"]).substr(1) + "."
	var dano := float(f["dano"])
	var fogo := dano / float(f["cadencia"]) if dano > 0.0 else 0.0
	var linhas := [
		["Vida", float(f["vida"]) / MAX_VIDA, "%d" % int(f["vida"]) + (" · leva ½ mordida" if f.has("mordida") else "")],
		["Fogo", fogo / MAX_FOGO, _num(fogo) + " de dano/s" + (" · estouro %s m" % _num(float(f["area"])) if f.has("area") and t == "pesado" else "") + (" · só no ar" if t == "antiaereo" else "")],
		["Alcance", float(f["alcance"]) / MAX_ALCANCE, "%d m" % int(f["alcance"])],
		["Rapidez", float(f["vel"]) / MAX_VEL, _num(float(f["vel"])) + " m/s"],
	]
	if t == "reparador":
		linhas[1] = ["Solda", float(f["conserta"]) / 15.0, "%d de vida/s nos prédios" % int(f["conserta"])]
	for k in linhas.size():
		var linha: Array = _q_barras[k]
		(linha[0] as Label).text = String(linhas[k][0])
		var barra := linha[1] as Barra
		barra.valor = clampf(float(linhas[k][1]), 0.0, 1.0)
		barra.cor = cor
		barra.queue_redraw()
		(linha[2] as Label).text = String(linhas[k][2])
	_atualizar()


func _etiqueta(texto: String, cor: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color(cor, 0.16)
	e.border_color = Color(cor, 0.7)
	e.set_border_width_all(1)
	e.set_corner_radius_all(3)
	e.content_margin_left = 7
	e.content_margin_right = 7
	e.content_margin_top = 1
	e.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", e)
	var l := term._rotulo(12, cor.lightened(0.25))
	l.text = texto
	p.add_child(l)
	return p


static func _num(x: float) -> String:
	return ("%.1f" % x).replace(".", ",").trim_suffix(",0")


# ---------------------------------------------------------------- a fila

func _montar_fila() -> void:
	var titulo := term._rotulo(15, AZUL)
	titulo.text = "NA FILA DESTA FÁBRICA · %d de %d" % [fab.fila.size(), Num.TROPA_FILA]
	add_child(titulo)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	add_child(linha)
	for k in Num.TROPA_FILA:
		var s := SlotFila.new()
		s.custom_minimum_size = Vector2(66, 70)
		s.primeiro = k == 0
		if k < fab.fila.size():
			var t := String(fab.fila[k])
			s.tipo = t
			s.tex = Miniaturas.texturas.get("tropa_" + t)
			s.cor = COR[t]
			s.letra = String(TropaVisual.NOMES[t])
		linha.add_child(s)
		_slots.append(s)
	var lado := VBoxContainer.new()
	lado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lado.add_theme_constant_override("separation", 6)
	linha.add_child(lado)
	_fila_texto = term._rotulo(15, Color(1, 1, 1, 0.88))
	_fila_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lado.add_child(_fila_texto)
	if not fab.fila.is_empty():
		var ultimo := String(fab.fila[fab.fila.size() - 1])
		var b := term._item("Tirar da fila: %s · devolve %s" % [String(TropaVisual.NOMES[ultimo]).to_lower(),
			Terminal._custo(int(Num.TROPA[ultimo]["metal"]), int(Num.TROPA[ultimo]["bio"]))],
			"Tira o último da fila e devolve o que custou.", func() -> String: return tropa.tirar(fab), false, lado)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


# ---------------------------------------------------------------- o que muda sozinho

func _atualizar() -> void:
	# as vagas
	var vivos := tropa.vivos()
	var feridos := 0
	_vagas.teto = tropa.teto()
	_vagas.cores.clear()
	for s in vivos:
		var ferido: bool = s.vida < s.vida_max * 0.7
		feridos += 1 if ferido else 0
		_vagas.cores.append(Color(1.0, 0.82, 0.35) if ferido else VERDE)
	for k in tropa.na_fila():
		_vagas.cores.append(Color(LARANJA, 0.3))
	_vagas.queue_redraw()
	var texto := "%d de %d · %s" % [vivos.size() + tropa.na_fila(), tropa.teto(), tropa.texto_ordem()]
	if tropa.na_fila() > 0:
		texto += " · %d na fila" % tropa.na_fila()
	if feridos > 0:
		texto += " · %d ferido%s" % [feridos, "" if feridos == 1 else "s"]
	_vagas_texto.text = texto
	# o preço que falta fica vermelho
	for t: String in _cartas:
		var c: Dictionary = _cartas[t]
		var labels: Array = c["custo"]
		(labels[0] as Label).add_theme_color_override("font_color", VERMELHO if partida.metal < int(c["metal"]) else Color(0.85, 0.93, 1.0))
		if labels.size() > 1:
			(labels[1] as Label).add_theme_color_override("font_color", VERMELHO if partida.biomassa < int(c["bio"]) else Color(0.85, 0.93, 1.0))
		if (c["foto"] as TextureRect).texture == null and Miniaturas.texturas.has("tropa_" + t):
			(c["foto"] as TextureRect).texture = Miniaturas.texturas["tropa_" + t]
	# o aviso do escolhido
	var f: Dictionary = Num.TROPA[escolhido]
	var motivo := tropa.cabe(escolhido)
	if motivo == "" and fab.fila.size() >= Num.TROPA_FILA:
		motivo = "a fila desta fábrica está cheia (%d)" % Num.TROPA_FILA
	elif motivo == "" and (partida.metal < int(f["metal"]) or partida.biomassa < int(f["bio"])):
		motivo = "falta " + ("metal" if partida.metal < int(f["metal"]) else "biomassa")
	_q_aviso.text = motivo
	if motivo == "":
		_q_aviso.add_theme_color_override("font_color", VERDE)
		_q_aviso.text = ("✕" if Botoes.controle else "Enter ou clique") + ": põe na fila"
	else:
		_q_aviso.add_theme_color_override("font_color", VERMELHO)
	# a fila: o primeiro anda
	if fab.fila.is_empty():
		_fila_texto.text = "Vazia. Escolha um robô acima: ele sai pela porta e vai para a ordem da tropa."
	else:
		var t0 := String(fab.fila[0])
		var falta := float(Num.TROPA[t0]["tempo"]) - fab.fila_t
		if fab.fator > 0.0:
			_fila_texto.text = "%s · %d%% · sai em %d s" % [String(TropaVisual.NOMES[t0]), roundi(fab.progresso() * 100.0), ceili(falta / maxf(fab.fator, 0.01))]
		else:
			_fila_texto.text = "%s · PARADA: sem energia" % String(TropaVisual.NOMES[t0])
	if not _slots.is_empty():
		_slots[0].progresso = fab.progresso() if not fab.fila.is_empty() else -1.0
		_slots[0].parada = fab.fator <= 0.0
		_slots[0].queue_redraw()
		for s in _slots:
			if s.tex == null and s.tipo != "" and Miniaturas.texturas.has("tropa_" + s.tipo):
				s.tex = Miniaturas.texturas["tropa_" + s.tipo]
				s.queue_redraw()


# ---------------------------------------------------------------- os desenhos

## Um ícone pequeno desenhado: o hexágono do metal, a gota da biomassa, o relógio, o cadeado.
class Icone extends Control:
	var forma := "metal"
	var cor := Color.WHITE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		match forma:
			"metal":
				var pts := PackedVector2Array()
				for i in 6:
					var a := TAU * i / 6.0 + PI / 6.0
					pts.append(c + Vector2(cos(a), sin(a)) * r * 0.85)
				Desenho2D.poligono(self, pts, cor)
			"bio":
				draw_circle(c + Vector2(0, r * 0.25), r * 0.6, cor)
				Desenho2D.poligono(self, PackedVector2Array([c + Vector2(0, -r * 0.95), c + Vector2(-r * 0.55, r * 0.1), c + Vector2(r * 0.55, r * 0.1)]), cor)
			"tempo":
				draw_arc(c, r * 0.8, 0.0, TAU, 20, cor, 1.6, true)
				draw_line(c, c + Vector2(0, -r * 0.55), cor, 1.6, true)
				draw_line(c, c + Vector2(r * 0.4, 0), cor, 1.6, true)
			"cadeado":
				draw_arc(c + Vector2(0, -r * 0.2), r * 0.5, PI, TAU, 14, cor, maxf(2.0, r * 0.2))
				draw_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.2), Vector2(r * 1.5, r * 1.1)), cor)


## O fundo da foto: um degradê escuro com um chão claro na cor do tipo.
class Fundo extends Control:
	var cor := Color.WHITE
	var chao := true  # a linha do chão (sai na carta trancada, para não riscar o "pesquisa")

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.15, 0.18, 0.9))
		var baixo := Rect2(Vector2(0, size.y * 0.72), Vector2(size.x, size.y * 0.28))
		draw_rect(baixo, Color(cor, 0.08))
		if chao:
			draw_line(Vector2(size.x * 0.12, size.y * 0.86), Vector2(size.x * 0.88, size.y * 0.86), Color(cor, 0.35), 2.0)


## Uma barra em gomos (o quadro do robô).
class Barra extends Control:
	var valor := 0.5
	var cor := Color.WHITE

	func _draw() -> void:
		const GOMOS := 12
		var w := (size.x - (GOMOS - 1) * 2.0) / GOMOS
		var cheios := valor * GOMOS
		for i in GOMOS:
			var r := Rect2(Vector2(i * (w + 2.0), 0), Vector2(w, size.y))
			draw_rect(r, Color(1, 1, 1, 0.08))
			var parte := clampf(cheios - i, 0.0, 1.0)
			if parte > 0.0:
				draw_rect(Rect2(r.position, Vector2(w * parte, size.y)), Color(cor, 0.9))


## As vagas da tropa: um quadradinho por vaga do teto.
class Vagas extends Control:
	const LADO := 15.0
	const VAO := 4.0
	var teto := 8
	var cores: Array[Color] = []

	func _draw() -> void:
		for i in teto:
			var r := Rect2(Vector2(i * (LADO + VAO), 0), Vector2(LADO, LADO))
			if i < cores.size():
				draw_rect(r, cores[i])
				if cores[i].a < 1.0:  # na fila: o contorno cheio
					draw_rect(r.grow(-0.5), Color(cores[i], 1.0), false, 1.5)
			else:
				draw_rect(r, Color(1, 1, 1, 0.07))
				draw_rect(r, Color(1, 1, 1, 0.22), false, 1.0)


## Um lugar da fila: o retrato do robô; no primeiro, a barra do quanto falta.
class SlotFila extends Control:
	var tipo := ""
	var tex: Texture2D
	var cor := Color.WHITE
	var letra := ""
	var primeiro := false
	var progresso := -1.0
	var parada := false

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if tipo == "":
			draw_rect(r, Color(1, 1, 1, 0.04))
			draw_rect(r, Color(1, 1, 1, 0.18), false, 1.0)
			var f := get_theme_default_font()
			draw_string(f, Vector2(0, size.y * 0.5 + 5), "livre", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(1, 1, 1, 0.3))
			return
		draw_rect(r, Color(0.12, 0.15, 0.18, 0.95))
		if tex:
			var a := tex.get_size()
			var e := minf(size.x / a.x, (size.y - 6.0) / a.y)
			var t := a * e
			draw_texture_rect(tex, Rect2(Vector2((size.x - t.x) * 0.5, 0), t), false, Color(1, 1, 1) if primeiro else Color(0.75, 0.75, 0.78))
		else:
			var f := get_theme_default_font()
			draw_string(f, Vector2(0, size.y * 0.5), letra, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(cor, 0.9))
		draw_rect(Rect2(0, size.y - 3, size.x, 3), Color(cor, 0.8))
		if primeiro and progresso >= 0.0:
			# o que falta fica escuro, de cima para baixo; a barra embaixo anda
			draw_rect(Rect2(0, 0, size.x, (size.y - 6.0) * (1.0 - progresso)), Color(0, 0, 0, 0.45))
			draw_rect(Rect2(0, size.y - 6, size.x, 6), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(0, size.y - 6, size.x * progresso, 6), Color(1.0, 0.4, 0.3) if parada else Color(0.55, 1.0, 0.6))
			draw_rect(r, Color(0.55, 1.0, 0.6, 0.8) if not parada else Color(1.0, 0.4, 0.3, 0.8), false, 2.0)
		else:
			draw_rect(r, Color(1, 1, 1, 0.15), false, 1.0)
