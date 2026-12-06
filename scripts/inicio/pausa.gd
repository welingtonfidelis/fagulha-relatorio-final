class_name Pausa
extends CanvasLayer
## A pausa (doc §30.1): Options no controle, Esc no teclado. Voltar ao jogo, os ajustes (doc §91), esconder ou mostrar
## as ordens da nave (doc §97), voltar à órbita (o menu) ou sair.
## Mostra há quanto tempo o jogo gravou (doc §89). Na calma, sair grava antes; fora dela, o save é o da calma e a tela
## avisa que sair perde o que veio depois.
## À direita (doc §94, a D2): o que fazer agora (a fase e o próximo marco, com o que falta) e os botões de agora (os
## do robô a pé ou os da máquina pilotada), no aparelho em uso.

## Os botões do robô a pé, no mapa da pausa (doc §94). Os da máquina vêm de `HudJogo.botoes_maquina`.
const BOTOES_ROBO := [
	"{mover} andar", "{olhar} câmera", "{correr} correr", "{pular} pular e decolar", "{pairar} pairar",
	"{golpe} mergulho (no ar)", "{mirar} mirar", "{atirar} atirar", "{roda} trocar de arma (segure: a roda)",
	"{granada} granada", "{espada} espada", "{soltar} esquiva", "{agir} entrar, usar e estudar", "{scanner} escâner",
	"{marcar} marcar um ponto", "{ordem_seguir} tropa: siga", "{ordem_segurar} tropa: segure aqui",
	"{drone} visão do drone (construir)", "{menu} pausa",
]
const LADO_LARGURA := 520.0

var jogo: Jogo
var _painel: Control
var _info: Label
var _regra: Label
var _aviso: Label
var _botoes: Array[Button] = []
var ajustes: MenuAjustes  # a tela dos ajustes, aberta por cima
var _lado: VBoxContainer  # a coluna da direita (doc §94)
var _confirmando := ""  # "orbita" ou "sair" pede uma segunda escolha fora da calma


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_painel = Control.new()
	_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.theme = Estilo.tema()
	add_child(_painel)
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.015, 0.03, 0.62)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.add_child(fundo)
	var caixa := VBoxContainer.new()
	caixa.position = Vector2(110, 0)
	caixa.anchor_top = 0.5
	caixa.anchor_bottom = 0.5
	caixa.offset_top = -170
	caixa.add_theme_constant_override("separation", 6)
	_painel.add_child(caixa)
	caixa.add_child(Estilo.rotulo("PAUSA", 44, Estilo.LARANJA))
	_info = Estilo.rotulo("", 18, Estilo.APAGADO)
	caixa.add_child(_info)
	_regra = Estilo.rotulo("", 16, Estilo.APAGADO)  # quebra a linha em vez de alargar a caixa
	_regra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_regra.custom_minimum_size = Vector2(420, 0)
	caixa.add_child(_regra)
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(0, 18)
	caixa.add_child(vao)
	for par in [["Voltar ao jogo", fechar], ["Ajustes", _ajustes], ["Esconder as ordens da nave", _ordens], ["Voltar à órbita", _orbita], ["Sair do jogo", _sair]]:
		var b := Estilo.botao(par[0])
		b.pressed.connect(func() -> void: Som.ui("ui_clique", -8.0))  # doc §117
		b.pressed.connect(par[1])
		caixa.add_child(b)
		_botoes.append(b)
	_aviso = Estilo.rotulo("", 17, Estilo.LARANJA)
	_aviso.custom_minimum_size = Vector2(380, 0)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD
	caixa.add_child(_aviso)
	_lado = VBoxContainer.new()
	_lado.anchor_left = 1.0
	_lado.anchor_right = 1.0
	_lado.anchor_top = 0.5
	_lado.anchor_bottom = 0.5
	_lado.offset_left = -LADO_LARGURA - 40.0
	_lado.offset_right = -40.0
	_lado.offset_top = -250.0
	_lado.offset_bottom = -250.0
	_lado.add_theme_constant_override("separation", 1)
	_painel.add_child(_lado)


func abrir() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_confirmando = ""
	var m := TerrenoTeste.mundo()
	var p := jogo.partida
	_info.text = "%s · %s · horda %d · estágio %d" % [m.nome, m.nome_bioma(), p.ciclo + 1, p.estagio]
	_regra.text = RegraPlaneta.texto_de(m.bioma)  # a regra do planeta (doc §125)
	_regra.visible = _regra.text != ""
	_aviso.text = _texto_save()
	_aviso.add_theme_color_override("font_color", Estilo.APAGADO if _na_calma() else Estilo.LARANJA)
	_botoes[2].text = Pausa.texto_ordens(jogo.ordens)
	_botoes[3].text = "Voltar à órbita"
	_botoes[4].text = "Sair do jogo"
	_montar_lado()
	Estilo.encadear(_botoes)


## A coluna da direita, refeita a cada abertura.
func _montar_lado() -> void:
	for f in _lado.get_children():
		_lado.remove_child(f)
		f.queue_free()
	_lado.add_child(Estilo.rotulo("AGORA", 20, Estilo.LARANJA))
	for linha: String in objetivo():
		var feito := linha.begins_with("✓")
		var l := Estilo.rotulo(linha, 17, Color(0.62, 0.86, 0.62) if feito else Estilo.TEXTO)
		l.custom_minimum_size = Vector2(LADO_LARGURA, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		_lado.add_child(l)
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(0, 16)
	_lado.add_child(vao)
	var p := jogo.pilotada()
	_lado.add_child(Estilo.rotulo("OS BOTÕES · %s" % ("pilotando o " + p.nome if p else "o robô"), 20, Estilo.LARANJA))
	for linha: String in botoes_agora():
		var tb := TextoBotoes.new()
		tb.tamanho = 16
		tb.cor = Estilo.TEXTO
		tb.texto = linha
		_lado.add_child(tb)
	_lado.add_child(Estilo.rotulo("as imagens seguem o último aparelho usado: controle ou teclado e mouse", 16, Estilo.APAGADO))


## O que fazer agora (doc §94): a fase e o próximo marco, com o que falta. "✓ " no que já está feito.
func objetivo() -> Array[String]:
	var p := jogo.partida
	var r: Array[String] = []
	match p.fase:
		Partida.Fase.CALMA:
			r.append("Calma: a horda %d chega em %s. Construa, colete e estude." % [p.ciclo + 1, HudJogo.relogio(p.tempo)])
		Partida.Fase.AVISO:
			r.append("A sirene tocou: a horda %d chega em %s, pelo %s." % [p.ciclo + 1, HudJogo.relogio(p.tempo), p.nome_lado()])
		Partida.Fase.HORDA:
			r.append("Horda %d: restam %d insetos." % [p.ciclo + 1, p.restam()])
		Partida.Fase.FIM:
			r.append("A horda %d venceu: dá para tentar de novo do começo da última calma." % (p.ciclo + 1))
	var pq := p.pesquisa
	var m := pq.proximo_marco()
	if m.is_empty():
		r.append("Os %d marcos foram. Segure as hordas do estágio %d." % [Num.MARCOS.size(), p.estagio])
		return r
	r.append("Próximo marco (%d de %d), que sobe o planeta para o estágio %d:" % [pq.marcos + 1, Num.MARCOS.size(), pq.marcos + 2])
	if pq.transmitindo == "marco":
		r.append("✓ transmitindo o marco pela antena (%d%%)" % roundi(pq.transmissao * 100.0))
		return r
	var pronto := true
	for par in [[pq.especies.size(), int(m["especies"]), "espécies lidas pelo escâner"],
			[pq.enviados, int(m["relatorios"]), "relatórios enviados pela antena"],
			[p.dados, int(m["dados"]), "dados guardados"]]:
		var ok: bool = int(par[0]) >= int(par[1])
		pronto = pronto and ok
		r.append("%s %s: %d de %d" % ["✓" if ok else "·", par[2], int(par[0]), int(par[1])])
	var antena := p.antena_fator > 0.0
	r.append("✓ uma antena ligada" if antena else "· uma antena ligada (construa pela visão do drone)")
	if pq.transmitindo == "relatorio":
		r.append("A antena está mandando um relatório (%d%%)." % roundi(pq.transmissao * 100.0))
	elif pronto and antena:
		r.append("Tudo pronto: mande o marco pela antena.")
	return r


## Os botões de agora (doc §94): os da máquina pilotada ou os do robô a pé, em linhas que cabem na coluna.
func botoes_agora() -> Array[String]:
	var p := jogo.pilotada()
	var itens: Array = []
	if p:
		itens = ["{mover} andar", "{olhar} câmera"] + Array(HudJogo.botoes_maquina(p).split("   "))
		if p.tipo != "caca":
			itens.append("{espada} pancada")
		itens.append("{menu} pausa")
	else:
		itens = BOTOES_ROBO.duplicate()
	var fonte := ThemeDB.fallback_font
	var linhas: Array[String] = []
	var atual := ""
	for item: String in itens:
		var junto := item if atual == "" else atual + "     " + item
		# a largura maior dos dois aparelhos: trocar de aparelho não muda as linhas
		if atual != "" and maxf(Botoes.largura(junto, fonte, 16, 1), Botoes.largura(junto, fonte, 16, 0)) > LADO_LARGURA:
			linhas.append(atual)
			atual = item
		else:
			atual = junto
	if atual != "":
		linhas.append(atual)
	return linhas


## Os ajustes (doc §91) por cima da pausa; fechando, volta a ela, no botão Ajustes.
func _ajustes() -> void:
	_painel.visible = false
	ajustes = MenuAjustes.abrir(self)
	ajustes.fechou.connect(func() -> void:
		ajustes = null
		_painel.visible = true
		Estilo.encadear(_botoes)
		_botoes[1].grab_focus.call_deferred())


func fechar() -> void:
	if not visible or ajustes:
		return
	visible = false
	get_tree().paused = false
	if jogo.armadura:
		jogo.armadura.engolir_soltar()  # o ○ que fechou a pausa não é esquiva
	if jogo.partida.fase != Partida.Fase.FIM:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## O que a pausa diz do save: há quanto tempo gravou e o que sair agora faz.
func _texto_save() -> String:
	if not Salvo.ligado:
		return "Esta partida não grava (aberta direto, sem passar pela órbita)."
	var ha := Pausa.ha(Salvo.idade())
	match jogo.partida.fase:
		Partida.Fase.CALMA:
			return "Salvo %s. Sair agora grava de novo, com o que foi feito até aqui." % ha
		Partida.Fase.FIM:
			return "Salvo %s, na calma antes da horda perdida." % ha
	return "Salvo %s, na calma. Sair agora volta a ele: o que veio depois se perde." % ha


## "agora há pouco", "há 4 min", "há 1 h 05 min" (ou "" sem save).
static func ha(segundos: float) -> String:
	if segundos < 0.0:
		return ""
	if segundos < 60.0:
		return "agora há pouco"
	var m := int(segundos / 60.0)
	if m < 60:
		return "há %d min" % m
	return "há %d h %02d min" % [floori(m / 60.0), m % 60]


## Na calma (e com a partida perdida) sair não pede confirmação; no aviso e na horda, pede.
func _na_calma() -> bool:
	return jogo.partida.fase == Partida.Fase.CALMA or jogo.partida.fase == Partida.Fase.FIM


## O canto das ordens da nave (doc §97): esconde e mostra. Escondidas, as ordens seguem se marcando.
func _ordens() -> void:
	jogo.ordens.escondida = not jogo.ordens.escondida
	_botoes[2].text = Pausa.texto_ordens(jogo.ordens)


static func texto_ordens(o: OrdensNave) -> String:
	return "Mostrar as ordens da nave" if o.escondida else "Esconder as ordens da nave"


func _orbita() -> void:
	if not _confirmar("orbita", 3, "Voltar à órbita mesmo assim"):
		return
	get_tree().paused = false
	jogo.gravar_agora()
	jogo.voltar_a_orbita()


func _sair() -> void:
	if not _confirmar("sair", 4, "Sair mesmo assim"):
		return
	get_tree().paused = false
	jogo.gravar_agora()
	jogo.fechar(0)


## Fora da calma, a primeira escolha só avisa; a segunda vale.
func _confirmar(qual: String, k: int, texto: String) -> bool:
	if _na_calma() or _confirmando == qual:
		return true
	_confirmando = qual
	_botoes[k].text = texto
	_aviso.text = "O que veio depois da calma se perde: o save é de lá (%s)." % Pausa.ha(Salvo.idade()) if Salvo.ligado else "Esta partida não grava."
	_aviso.add_theme_color_override("font_color", Estilo.LARANJA)
	return false


func _input(ev: InputEvent) -> void:
	if visible:
		Botoes.observar(ev)  # com o jogo pausado, a cena não vê os toques: a coluna dos botões segue o aparelho (doc §99)


func _unhandled_input(ev: InputEvent) -> void:
	if not visible or ajustes:
		return
	if ev.is_action_pressed("menu") or ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()
