class_name TelaArquivo
extends CanvasLayer
## O arquivo da Terra (P4, relatório §163; `ArquivoTerra`), pelo caminho C da folha 2D (relatório §216–§217,
## `tools/rascunhos_arquivo.py`): três páginas por ícone (as espécies, os lugares por bioma e os projetos da Terra), uma
## de cada vez, com itens grandes em ícones e medidores; o texto fica só no card do item escolhido, à direita. As setas
## andam pelos itens; para cima da primeira fileira, pelas abas (← → trocam a página); L1 e R1 também trocam. O mouse
## escolhe passando por cima, e o clique numa aba a abre. ○ (Esc) ou Voltar fecha. Abre na órbita (o botão "Arquivo da
## Terra") e na pausa (relatório §217).

signal fechou
signal rever_prologo  # (a conversa: o prólogo escolhido, na órbita)

const ABAS := [["inseto", "ESPÉCIES"], ["lugar", "LUGARES"], ["terra", "PROJETOS"], ["vigia", "CONVERSA"]]
const BIOMAS := ["deserto", "gelo", "floresta", "alagado"]
const COR_BIOMA := {"deserto": Color("#c27a4a"), "gelo": Color("#c2ccdb"), "floresta": Color("#6a4a86"),
	"alagado": Color("#6f8a6a")}
const X0 := 110.0  # a margem da esquerda
const Y_ABAS := 196.0
const Y_GRADE := 280.0
const CARD_X := 1030.0
const CARD_W := 460.0
const PLANETAS := 3  # os últimos, embaixo
const COLUNAS := [3, 7, 5, 3]  # por página (as seis espécies de hoje em duas fileiras)
const CONVERSA_X := 640.0  # o card da conversa, mais largo que os outros (as falas)
const CONVERSA_W := 850.0
const CONVERSA_ALTO := 480.0
const VAZIO := Color(0.957, 0.945, 0.918, 0.22)
const FRACO := Color(0.957, 0.945, 0.918, 0.5)
const FUNDO_ITEM := Color(0.055, 0.063, 0.07, 0.5)

var aba := 0
var sel := 0
var na_aba := false  # a seleção nas abas, em vez de nos itens
var itens: Array = []  # os itens da página: [Rect2, dados]
var rect_abas: Array[Rect2] = []
var _tela: Desenho
var pagina := 0  # a página do card da conversa (✕ passa)
var pode_rever := false  # na órbita, o prólogo se revê; na pausa, não
var _trocas := -1  # (o aparelho em uso mudou: a dica do ✕ do prólogo se redesenha)


## Abre por cima de `pai` (a órbita ou a pausa), que esconde o seu menu e volta a ele no `fechou`. `reler` lê o
## arquivo do disco (a órbita); a pausa usa o da partida, que está na memória (`ler` perderia o registro dela).
static func abrir(pai: Node, reler := true) -> TelaArquivo:
	if reler:
		ArquivoTerra.ler()
	var t := TelaArquivo.new()
	t.name = "TelaArquivo"
	pai.add_child(t)
	return t


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	var painel := Control.new()
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.theme = Estilo.tema()
	add_child(painel)
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.015, 0.03, 0.9)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.add_child(fundo)
	_tela = Desenho.new()
	_tela.dono = self
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.add_child(_tela)
	var voltar := Estilo.botao("Voltar")
	voltar.anchor_left = 1.0
	voltar.anchor_right = 1.0
	voltar.anchor_top = 1.0
	voltar.anchor_bottom = 1.0
	voltar.offset_left = -260.0
	voltar.offset_right = -110.0
	voltar.offset_top = -100.0
	voltar.offset_bottom = -50.0
	voltar.focus_mode = Control.FOCUS_NONE  # (as setas andam pelos itens; o ○ e o Esc fecham)
	voltar.pressed.connect(fechar)
	painel.add_child(voltar)
	montar()


func fechar() -> void:
	Som.ui("ui_clique", -8.0)
	fechou.emit()
	queue_free()


## Os itens da página de agora, com o lugar de cada um na tela.
func montar() -> void:
	itens.clear()
	match aba:
		0:
			var i := 0
			for e in ArquivoTerra.ESPECIES.size():
				if not EnxameNo.ativa(e):
					continue  # (as que saíram da horda, relatório §254)
				itens.append([Rect2(X0 + (i % COLUNAS[0]) * 160.0, Y_GRADE + floori(i / float(COLUNAS[0])) * 176.0, 150.0, 150.0), e])
				i += 1
		1:
			for k in BIOMAS.size():
				var b: String = BIOMAS[k]
				var tipos: Array = (Mundo.ACHADOS[b] as Array) + (Mundo.MARCOS[b] as Array)
				for i in tipos.size():
					itens.append([Rect2(X0 + 100.0 + i * 112.0, Y_GRADE + k * 112.0, 104.0, 104.0), [b, String(tipos[i])]])
		2:
			for i in ArquivoTerra.PROJETOS.size():
				itens.append([Rect2(X0 + (i % 5) * 160.0, Y_GRADE + floori(i / 5.0) * 128.0, 150.0, 118.0), ArquivoTerra.PROJETOS[i]])
		3:
			# o prólogo, os quatro planetas, as quedas e o depois do fim (relatório §282, caminho 2 da folha)
			var ids: Array = ["prologo", 0, 1, 2, 3, "quedas", "pensamentos"]
			if Historia.pos_jogo():
				ids.append("depois")
			for i in ids.size():
				itens.append([Rect2(X0 + (i % 3) * 166.0, Y_GRADE + floori(i / 3.0) * 166.0, 156.0, 156.0), ids[i]])
	sel = clampi(sel, 0, itens.size() - 1)
	_tela.queue_redraw()


## Escolhe o item da página de agora cujo dado é `dado` (o bot das fotos).
func escolher(dado: Variant) -> void:
	for k in itens.size():
		if typeof(itens[k][1]) == typeof(dado) and itens[k][1] == dado:
			sel = k
	na_aba = false
	_tela.queue_redraw()


func trocar_aba(nova: int) -> void:
	nova = wrapi(nova, 0, ABAS.size())
	if nova == aba:
		return
	aba = nova
	sel = 0
	pagina = 0
	Som.ui("ui_clique", -14.0)
	montar()


func _mover(d: Vector2i) -> void:
	var cols: int = COLUNAS[aba]
	if na_aba:
		if d.x != 0:
			trocar_aba(aba + d.x)
		elif d.y > 0:
			na_aba = false
			Som.ui("ui_clique", -14.0)
		_tela.queue_redraw()
		return
	var linha := sel / cols
	var col := sel % cols
	if d.y < 0 and linha == 0:
		na_aba = true
		Som.ui("ui_clique", -14.0)
		_tela.queue_redraw()
		return
	var novo := sel
	if d.x != 0:
		var c := col + d.x
		if c >= 0 and c < cols and linha * cols + c < itens.size():
			novo = linha * cols + c
	else:
		var n := sel + d.y * cols
		if n >= 0 and n < itens.size():
			novo = n
		elif d.y > 0 and (linha + 1) * cols < itens.size():
			novo = itens.size() - 1  # (a última fileira, mais curta)
	if novo == sel:
		Som.ui("ui_negado", -18.0)
		return
	sel = novo
	pagina = 0
	Som.ui("ui_clique", -14.0)
	_tela.queue_redraw()


## Se o evento aperta uma das ações (as setas do menu ou o andar da sonda), deixando o eco das setas repetir.
static func _apertou(ev: InputEvent, acoes: Array) -> bool:
	for a: String in acoes:
		if ev.is_action_pressed(a, true):
			return true
	return false


func _input(ev: InputEvent) -> void:
	Botoes.observar(ev)
	if _trocas != Botoes.trocas:
		_trocas = Botoes.trocas
		_tela.queue_redraw()
	var usou := true
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("menu"):
		fechar()
	elif _apertou(ev, ["ui_left", "esquerda"]):
		_mover(Vector2i.LEFT)
	elif _apertou(ev, ["ui_right", "direita"]):
		_mover(Vector2i.RIGHT)
	elif _apertou(ev, ["ui_up", "frente"]):
		_mover(Vector2i.UP)
	elif _apertou(ev, ["ui_down", "tras"]):
		_mover(Vector2i.DOWN)
	elif aba == 3 and not na_aba and (ev.is_action_pressed("ui_accept") or ev.is_action_pressed("pular")):
		_escolher_conversa()
	elif ev.is_action_pressed("roda"):
		trocar_aba(aba - 1)
	elif ev.is_action_pressed("granada"):
		trocar_aba(aba + 1)
	elif ev is InputEventMouseMotion:
		usou = false
		var p := _tela.get_local_mouse_position()
		for k in itens.size():
			if (itens[k][0] as Rect2).has_point(p) and (k != sel or na_aba):
				sel = k
				na_aba = false
				_tela.queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		usou = false
		var p := _tela.get_local_mouse_position()
		for k in rect_abas.size():
			if rect_abas[k].has_point(p):
				trocar_aba(k)
				usou = true
		if aba == 3 and not usou:
			for k in itens.size():
				if (itens[k][0] as Rect2).has_point(p):
					sel = k
					_escolher_conversa()
					usou = true
	else:
		usou = false
	if usou:
		get_viewport().set_input_as_handled()


## ✕ na conversa: o prólogo se revê (na órbita); num capítulo comprido, passa a página do card.
func _escolher_conversa() -> void:
	var id: Variant = itens[sel][1]
	if id is String and id == "prologo":
		if pode_rever and Historia.vista("prologo"):
			Som.ui("ui_clique", -8.0)
			rever_prologo.emit()
		else:
			Som.ui("ui_negado", -18.0)
		return
	pagina += 1
	Som.ui("ui_clique", -14.0)
	_tela.queue_redraw()


## As falas do item da conversa `id`: [quem, texto, cor].
static func falas_de(id: Variant) -> Array:
	if id is String:
		match id:
			"prologo":
				if not Historia.vista("prologo"):
					return []
				return [["Arca", "Arca. 3.400 dormindo. Arca para a sonda %d. Aguardamos o seu relatório." % (Historia.ANTES + 1),
					Historia.ARCA_COR]]
			"quedas":
				return Historia.conversa_quedas()
			"pensamentos":
				var r: Array = []
				for pid in Pensamentos.pensou():
					var p := Pensamentos.de(String(pid))
					if not p.is_empty():
						r.append(["a sonda · %s" % Pensamentos.NOMES_TOM[int(p["tom"])], String(p["t"]),
							Pensamentos.cor_do_tom(int(p["tom"]))])
				return r
			"depois":
				return Historia.conversa_depois()
		return []
	return Historia.conversa(int(id))


## O bioma de um tipo de lugar que só existe nele (os achados nativos e os marcos), ou "" (os de todo planeta).
static func bioma_do_tipo(tipo: String) -> String:
	var achou := ""
	for b: String in BIOMAS:
		if (Mundo.ACHADOS[b] as Array).has(tipo) or (Mundo.MARCOS[b] as Array).has(tipo):
			if achou != "":
				return ""
			achou = b
	return achou


## O nome do lugar sem o artigo: "uma ossada grande" -> "ossada grande".
static func sem_artigo(s: String) -> String:
	for art: String in ["um ", "uma ", "o ", "a ", "os ", "as "]:
		if s.begins_with(art):
			return s.substr(art.length())
	return s


## Os números que vão de 2 a 200 (a vida, as balas) num medidor: na escala do logaritmo, para o pequeno aparecer.
static func escala(n: float) -> float:
	return clampf(log(1.0 + n) / log(151.0), 0.0, 1.0)


# ---------------------------------------------------------------- o desenho

## A tela inteira, desenhada: o título e os números, as abas, a página, o card e os últimos planetas.
class Desenho extends Control:
	var dono: TelaArquivo
	var _f: Font

	func _ready() -> void:
		_f = ThemeDB.fallback_font
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _texto(p: Vector2, t: String, tam: int, cor: Color, w := -1.0, alin := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		draw_string(_f, p, t, alin, w, tam, cor)

	func _largura(t: String, tam: int) -> float:
		return _f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x

	func _medidor(r: Rect2, q: float, cor: Color) -> void:
		draw_rect(r, TelaArquivo.VAZIO)
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(q, 0.0, 1.0), r.size.y)), cor)

	func _draw() -> void:
		var d := ArquivoTerra.dados
		var x0 := TelaArquivo.X0
		_texto(Vector2(x0, 96), "ARQUIVO DA TERRA", 44, Estilo.LARANJA)
		# os números: as sondas, os planetas, os estudados até o último estudo e as caixas-pretas
		var x := x0
		for par: Array in [["sonda", int(d.get("sondas", 0)), Estilo.TEXTO], ["terra", (d.get("planetas", []) as Array).size(), Estilo.TEXTO],
				["check", ArquivoTerra.vencidos(), HudJogo.OURO], ["caixa", int(d.get("caixas", 0)), Estilo.TEXTO]]:
			var cor: Color = par[2]
			Icones.desenhar(self, String(par[0]), Vector2(x + 12, 132), 24.0, TelaArquivo.FRACO if cor == Estilo.TEXTO else cor, 1.6, false)
			_texto(Vector2(x + 32, 141), str(par[1]), 24, cor)
			x += 32.0 + _largura(str(par[1]), 24) + 34.0
		_abas()
		match dono.aba:
			0:
				_especies()
			1:
				_lugares()
			2:
				_projetos()
			3:
				_conversa()
		_planetas()

	func _abas() -> void:
		dono.rect_abas.clear()
		var x := TelaArquivo.X0
		var y := TelaArquivo.Y_ABAS
		for k in TelaArquivo.ABAS.size():
			var on: bool = k == dono.aba
			var nome: String = TelaArquivo.ABAS[k][1]
			var w := 18.0 + 26.0 + 10.0 + _largura(nome, 16) + 20.0
			var r := Rect2(x, y, w, 46.0)
			dono.rect_abas.append(r)
			var cor := Estilo.TEXTO if on else TelaArquivo.FRACO
			Icones.desenhar(self, String(TelaArquivo.ABAS[k][0]), Vector2(x + 18 + 13, y + 20), 26.0, cor, 1.6, false)
			_texto(Vector2(x + 18 + 26 + 10, y + 27), nome, 16, cor)
			if on:
				draw_rect(Rect2(x, y + 42, w, 3.0), Estilo.LARANJA)
				if dono.na_aba:
					draw_rect(r.grow(4.0), Estilo.LARANJA, false, 2.0)
			x += w + 10.0

	func _caixa_item(r: Rect2, escolhido: bool) -> void:
		draw_rect(r, TelaArquivo.FUNDO_ITEM)
		if escolhido and not dono.na_aba:
			draw_rect(r.grow(2.0), Estilo.LARANJA, false, 2.0)

	# ---- as espécies

	func _especies() -> void:
		var lidas: Dictionary = ArquivoTerra.dados.get("especies", {})
		for k in dono.itens.size():
			var r: Rect2 = dono.itens[k][0]
			var e: int = dono.itens[k][1]
			var esp: Dictionary = ArquivoTerra.ESPECIES[e]
			var lida := lidas.has(String(EnxameNo.NOMES[e]))
			_caixa_item(r, k == dono.sel)
			var c := r.get_center()
			Icones.desenhar(self, "inseto" if lida else "desconhecido", c + Vector2(0, -24), 54.0, HudJogo.CIANO if lida else TelaArquivo.VAZIO, 1.4, lida)
			_texto(Vector2(r.position.x, c.y + 30), String(esp["nome"]) if lida else "?", 15, Estilo.TEXTO if lida else TelaArquivo.VAZIO,
				r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			if lida:
				var w := r.size.x * 0.56
				_medidor(Rect2(c.x - w * 0.5, c.y + 42, w, 3.0), TelaArquivo.escala(float(esp["vida"])), Estilo.TEXTO)
				var blind := 2 if float(esp["frente"]) < 0.5 else (1 if float(esp["frente"]) < 1.0 else 0)
				for i in 2:
					draw_rect(Rect2(c.x - 13 + i * 15, c.y + 52, 11, 4), Estilo.LARANJA if i < blind else TelaArquivo.VAZIO)
		_card_especie(dono.itens[dono.sel][1])

	func _card_especie(e: int) -> void:
		var esp: Dictionary = ArquivoTerra.ESPECIES[e]
		var lidas: Dictionary = ArquivoTerra.dados.get("especies", {})
		var chave := String(EnxameNo.NOMES[e])
		if not lidas.has(chave):
			_card("ESPÉCIE · DESCONHECIDA", "?", "desconhecido", TelaArquivo.VAZIO, [], "leia uma carcaça com o drone escaneador")
			return
		var info: Dictionary = lidas[chave]
		var v := float(esp["vida"])
		var dano := Num.ANDADOR_DANO
		var linhas: Array = [["vida", ArquivoTerra._numero(v), TelaArquivo.escala(v), Estilo.TEXTO]]
		if float(esp["frente"]) != 1.0 or float(esp["costas"]) != 1.0:
			var fr := ceili(v / (dano * float(esp["frente"])))
			var co := ceili(v / (dano * float(esp["costas"])))
			linhas.append(["balas de frente", str(fr), TelaArquivo.escala(fr), Estilo.LARANJA])
			linhas.append(["balas por trás", str(co), TelaArquivo.escala(co), HudJogo.CIANO])
		else:
			var n := ceili(v / dano)
			linhas.append(["balas", str(n), TelaArquivo.escala(n), HudJogo.CIANO])
		_card("ESPÉCIE · LIDA EM %s" % String(info.get("planeta", "?")).to_upper(), String(esp["nome"]), "inseto", HudJogo.CIANO,
			linhas, String(esp["fraco"]))

	# ---- os lugares por bioma

	func _lugares() -> void:
		for k in TelaArquivo.BIOMAS.size():
			var b: String = TelaArquivo.BIOMAS[k]
			var y := TelaArquivo.Y_GRADE + k * 112.0 + 52.0
			draw_circle(Vector2(TelaArquivo.X0 + 11, y), 11.0, TelaArquivo.COR_BIOMA[b])
			_texto(Vector2(TelaArquivo.X0 + 28, y + 6), String(Mundo.NOMES_BIOMA.get(b, b)), 15, TelaArquivo.FRACO)
		for k in dono.itens.size():
			var r: Rect2 = dono.itens[k][0]
			var b: String = dono.itens[k][1][0]
			var t: String = dono.itens[k][1][1]
			var n := ArquivoTerra.lugares_no_bioma(b, t)
			var marco := (Mundo.MARCOS[b] as Array).has(t)
			var cor := (HudJogo.OURO if marco else Estilo.TEXTO) if n > 0 else TelaArquivo.VAZIO
			_caixa_item(r, k == dono.sel)
			var c := r.get_center()
			Icones.desenhar(self, t, c + Vector2(0, -8), 38.0, cor, 1.5, n > 0)
			var pontos := mini(n, 5)
			for i in pontos:
				draw_circle(Vector2(c.x - (pontos - 1) * 5.0 + i * 10.0, c.y + 28), 2.6, cor)
		var it: Array = dono.itens[dono.sel][1]
		var bi: String = it[0]
		var ti: String = it[1]
		var nl := ArquivoTerra.lugares_no_bioma(bi, ti)
		var mc := (Mundo.MARCOS[bi] as Array).has(ti)
		var cor_i := (HudJogo.OURO if mc else Estilo.TEXTO) if nl > 0 else TelaArquivo.VAZIO
		var pj := ArquivoTerra.projeto_do_tipo(ti)
		var rodape := ["", "", Color.WHITE]
		if not pj.is_empty():
			rodape = [String(pj["id"]), String(pj["nome"]), HudJogo.OURO if ArquivoTerra.projeto_aberto(String(pj["id"])) else TelaArquivo.FRACO]
		var nome := TelaArquivo.sem_artigo(Planeta.nome(ti, bi))
		_card("%s · %s" % ["MARCO" if mc else "ACHADO", String(Mundo.NOMES_BIOMA.get(bi, bi)).to_upper()], nome.substr(0, 1).to_upper() + nome.substr(1),
			ti, cor_i, [["estudados", str(nl), minf(1.0, nl / 5.0), cor_i if nl > 0 else Estilo.TEXTO]], "", rodape)

	# ---- os projetos da Terra

	func _projetos() -> void:
		for k in dono.itens.size():
			var r: Rect2 = dono.itens[k][0]
			var p: Dictionary = dono.itens[k][1]
			var aberto := ArquivoTerra.projeto_aberto(String(p["id"]))
			_caixa_item(r, k == dono.sel)
			var c := r.get_center()
			Icones.desenhar(self, String(p["id"]), c + Vector2(0, -12), 42.0, HudJogo.OURO if aberto else TelaArquivo.VAZIO, 1.5, aberto)
			if not aberto:
				Icones.desenhar(self, "cadeado", c + Vector2(32, -2), 15.0, TelaArquivo.FRACO, 1.8, false)
			Icones.desenhar(self, String(p["tipo"]), c + Vector2(0, 34), 16.0, TelaArquivo.FRACO if aberto else TelaArquivo.VAZIO, 1.8, false)
		var pj: Dictionary = dono.itens[dono.sel][1]
		var ab := ArquivoTerra.projeto_aberto(String(pj["id"]))
		var tipo := String(pj["tipo"])
		var b := TelaArquivo.bioma_do_tipo(tipo)
		var onde := TelaArquivo.sem_artigo(String(Planeta.NOMES.get(tipo, tipo))) + (" · %s" % b if b != "" else " · todo planeta")
		_card("PROJETO DA TERRA · %s" % ("ABERTO" if ab else "FECHADO"), String(pj["nome"]), String(pj["id"]),
			HudJogo.OURO if ab else TelaArquivo.VAZIO, [], String(pj["texto"]), [tipo, onde, TelaArquivo.FRACO], str(int(pj["custo"])))

	# ---- a conversa (relatório §282)

	func _conversa() -> void:
		var vencidos := Historia.vencidos_para_o_final()
		for k in dono.itens.size():
			var r: Rect2 = dono.itens[k][0]
			var id: Variant = dono.itens[k][1]
			var falas := TelaArquivo.falas_de(id)
			var tem := not falas.is_empty() if not (id is String and id == "prologo") else Historia.vista("prologo")
			_caixa_item(r, k == dono.sel)
			var c := r.get_center()
			var icone := "vigia"
			var nome := ""
			var sub := ""
			var cor := HudJogo.CIANO
			if id is String:
				match id:
					"prologo":
						icone = "arca"
						nome = "o prólogo"
						sub = "rever" if dono.pode_rever and tem else ""
						cor = Historia.ARCA_COR
					"quedas":
						icone = "sonda"
						nome = "as quedas"
						sub = str(falas.size())
						cor = HudJogo.FERRUGEM
					"pensamentos":
						icone = "sonda"
						nome = "os pensamentos"
						sub = str(falas.size())
						cor = Pensamentos.cor_do_tom(Pensamentos.tom())
					"depois":
						icone = "sonda"
						nome = "a rede"
						sub = "%d de %d" % [Historia.rede().size(), Historia.REDE.size()]
						cor = HudJogo.CIANO
			else:
				var cap := int(id)
				nome = "planeta %d" % (cap + 1)
				sub = String(vencidos[cap]["nome"]) if cap < vencidos.size() else ""
				cor = Historia.VIGIA_COR
				var n_falas := falas.size()
				var pts := mini(n_falas, 12)
				for i in pts:
					draw_circle(Vector2(c.x - (pts - 1) * 4.5 + i * 9.0, c.y + 58), 2.3, cor if tem else TelaArquivo.VAZIO)
			if not tem:
				cor = TelaArquivo.VAZIO
			Icones.desenhar(self, icone, c + Vector2(0, -24), 48.0, cor, 1.4, tem)
			_texto(Vector2(r.position.x, c.y + 26), nome, 15, Estilo.TEXTO if tem else TelaArquivo.VAZIO, r.size.x,
				HORIZONTAL_ALIGNMENT_CENTER)
			if sub != "":
				_texto(Vector2(r.position.x, c.y + 46), sub, 13, TelaArquivo.FRACO, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_card_conversa(dono.itens[dono.sel][1])

	## O card da conversa: o item, e as falas dele em ordem, uma página por vez.
	func _card_conversa(id: Variant) -> void:
		var x := TelaArquivo.CONVERSA_X
		var y := TelaArquivo.Y_GRADE
		var w := TelaArquivo.CONVERSA_W
		var alto := TelaArquivo.CONVERSA_ALTO
		draw_rect(Rect2(x, y, w, alto), Color(0.055, 0.063, 0.07, 0.86))
		draw_rect(Rect2(x, y, 3.0, alto), Estilo.LARANJA)
		var tipo := "CONVERSA"
		var titulo := ""
		if id is String:
			titulo = {"prologo": "O prólogo", "quedas": "As quedas", "pensamentos": "Os pensamentos",
				"depois": "O depois do fim"}.get(id, "")
			tipo = {"prologo": "A ARCA", "quedas": "AS SONDAS QUE VOCÊ FOI", "pensamentos": "AS PARADAS",
				"depois": "A REDE"}.get(id, tipo)
		else:
			var vencidos := Historia.vencidos_para_o_final()
			titulo = "Planeta %d" % (int(id) + 1)
			if int(id) < vencidos.size():
				tipo = "CAPÍTULO · %s" % String(vencidos[int(id)]["nome"]).to_upper()
		_texto(Vector2(x + 28, y + 34), tipo, 14, Estilo.LARANJA)
		_texto(Vector2(x + 28, y + 70), titulo, 28, Estilo.TEXTO)
		var falas := TelaArquivo.falas_de(id)
		if falas.is_empty():
			var vazio := "ainda não" if not (id is String and id == "prologo") else "no Novo jogo"
			_texto(Vector2(x + 28, y + 112), vazio, 17, TelaArquivo.FRACO)
			return
		if id is String and id == "prologo" and dono.pode_rever:
			# a dica (relatório §288): o botão de escolher assiste o prólogo de novo
			Botoes.desenhar(self, _f, Vector2(x + 28, y + alto - 30.0), "{pular}  assistir", 18, Estilo.TEXTO)
		# as páginas: as falas que cabem, a partir da página escolhida
		var larg := w - 56.0
		var paginas: Array = [[]]
		var usado := 0.0
		var cabe := alto - 130.0
		for f: Array in falas:
			var h := 22.0 + _f.get_multiline_string_size(String(f[1]), HORIZONTAL_ALIGNMENT_LEFT, larg, 16).y + 12.0
			if usado + h > cabe and not (paginas[-1] as Array).is_empty():
				paginas.append([])
				usado = 0.0
			(paginas[-1] as Array).append(f)
			usado += h
		var pg := dono.pagina % paginas.size()
		var yy := y + 108.0
		for f: Array in paginas[pg]:
			_texto(Vector2(x + 28, yy), String(f[0]), 13, f[2] as Color)
			yy += 20.0
			draw_multiline_string(_f, Vector2(x + 28, yy), String(f[1]), HORIZONTAL_ALIGNMENT_LEFT, larg, 16, -1,
				Color(Estilo.TEXTO, 0.88))
			yy += _f.get_multiline_string_size(String(f[1]), HORIZONTAL_ALIGNMENT_LEFT, larg, 16).y + 14.0
		if paginas.size() > 1:
			for i in paginas.size():
				draw_rect(Rect2(x + w - 28 - (paginas.size() - i) * 16.0, y + alto - 22.0, 10.0, 4.0),
					Estilo.LARANJA if i == pg else TelaArquivo.VAZIO)

	# ---- o card do escolhido

	## O card: o tipo (pequeno, colorido), o nome, o ícone grande com os medidores ao lado ([rótulo, valor, quanto, cor])
	## ou com o `texto` ao lado (sem medidores), o texto embaixo (com medidores) e o rodapé [ícone, texto, cor] com o
	## `custo` à direita.
	func _card(tipo: String, nome: String, icone: String, cor_icone: Color, linhas: Array, texto: String,
			rodape := ["", "", Color.WHITE], custo := "") -> void:
		var x := TelaArquivo.CARD_X
		var y := TelaArquivo.Y_GRADE
		var w := TelaArquivo.CARD_W
		var destaque := HudJogo.OURO if tipo.begins_with("PROJETO") else Estilo.LARANJA
		var corpo := maxf(92.0, linhas.size() * 46.0)
		var baixo := texto != "" and not linhas.is_empty()
		var alto_texto := 0.0
		if baixo:
			alto_texto = 12.0 + _f.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, w - 56.0, 18).y
		var alto := 100.0 + corpo + alto_texto + (44.0 if String(rodape[1]) != "" else 0.0) + 22.0
		draw_rect(Rect2(x, y, w, alto), Color(0.055, 0.063, 0.07, 0.86))
		draw_rect(Rect2(x, y, 3.0, alto), destaque)
		_texto(Vector2(x + 28, y + 34), tipo, 14, destaque)
		_texto(Vector2(x + 28, y + 74), nome, 30, Estilo.TEXTO)
		var yi := y + 100.0
		Icones.desenhar(self, icone, Vector2(x + 28 + 34, yi + 40), 64.0, cor_icone, 1.3, false)
		var xl := x + 120.0
		var wl := w - 120.0 - 28.0
		if linhas.is_empty():
			draw_multiline_string(_f, Vector2(xl, yi + 34), texto, HORIZONTAL_ALIGNMENT_LEFT, wl, 19, -1, Estilo.TEXTO)
		for i in linhas.size():
			var l: Array = linhas[i]
			var yy := yi + 4.0 + i * 46.0
			_texto(Vector2(xl, yy + 16), String(l[0]), 16, Color(Estilo.TEXTO, 0.75))
			_texto(Vector2(xl, yy + 16), String(l[1]), 17, Estilo.TEXTO, wl, HORIZONTAL_ALIGNMENT_RIGHT)
			_medidor(Rect2(xl, yy + 26, wl, 3.0), float(l[2]), l[3])
		var yb := yi + corpo + 8.0
		if baixo:
			draw_multiline_string(_f, Vector2(x + 28, yb + 16), texto, HORIZONTAL_ALIGNMENT_LEFT, w - 56.0, 18, -1, Color(Estilo.TEXTO, 0.78))
			yb += alto_texto
		if String(rodape[1]) != "":
			yb += 14.0
			draw_rect(Rect2(x + 28, yb - 8, w - 56.0, 1.0), TelaArquivo.VAZIO)
			if String(rodape[0]) != "":
				Icones.desenhar(self, String(rodape[0]), Vector2(x + 38, yb + 12), 20.0, rodape[2], 1.6, false)
			_texto(Vector2(x + 58, yb + 18), String(rodape[1]), 16, rodape[2])
			if custo != "":
				_texto(Vector2(x + 28, yb + 18), custo, 18, Estilo.TEXTO, w - 56.0, HORIZONTAL_ALIGNMENT_RIGHT)

	# ---- os últimos planetas

	func _planetas() -> void:
		var ps := ArquivoTerra.planetas()
		var x := TelaArquivo.X0
		for k in mini(TelaArquivo.PLANETAS, ps.size()):
			var p: Dictionary = ps[ps.size() - 1 - k]
			var anel := HudJogo.OURO if bool(p.get("venceu", false)) else (HudJogo.VER if bool(p.get("acabou", false)) else Estilo.TEXTO)
			var c := Vector2(x + 14, 818)
			draw_circle(c, 15.0, anel)
			draw_circle(c, 12.5, TelaArquivo.COR_BIOMA.get(String(p.get("bioma", "")), Estilo.APAGADO))
			var nome := String(p.get("nome", "?"))
			_texto(Vector2(x + 38, 814), nome, 17, Estilo.TEXTO)
			var sub := "%d · %d" % [int(p.get("estudos", 0)), int(p.get("xp", 0))]
			Icones.desenhar(self, "lugar", Vector2(x + 45, 829), 13.0, TelaArquivo.FRACO, 1.8, false)
			_texto(Vector2(x + 56, 834), sub, 13, TelaArquivo.FRACO)
			x += 38.0 + maxf(_largura(nome, 17), 18.0 + _largura(sub, 13)) + 34.0
