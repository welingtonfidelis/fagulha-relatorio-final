class_name Pausa
extends CanvasLayer
## A pausa (doc §30.1): Options no controle, Esc no teclado. Voltar ao jogo, voltar à órbita (o menu) ou sair.
## Mostra há quanto tempo o jogo gravou (doc §89). Na calma, sair grava antes; fora dela, o save é o da calma e a tela
## avisa que sair perde o que veio depois.

var jogo: Jogo
var _painel: Control
var _info: Label
var _aviso: Label
var _botoes: Array[Button] = []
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
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(0, 18)
	caixa.add_child(vao)
	for par in [["Voltar ao jogo", fechar], ["Voltar à órbita", _orbita], ["Sair do jogo", _sair]]:
		var b := Estilo.botao(par[0])
		b.pressed.connect(par[1])
		caixa.add_child(b)
		_botoes.append(b)
	_aviso = Estilo.rotulo("", 17, Estilo.LARANJA)
	_aviso.custom_minimum_size = Vector2(620, 0)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD
	caixa.add_child(_aviso)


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
	_aviso.text = _texto_save()
	_aviso.add_theme_color_override("font_color", Estilo.APAGADO if _na_calma() else Estilo.LARANJA)
	_botoes[1].text = "Voltar à órbita"
	_botoes[2].text = "Sair do jogo"
	Estilo.encadear(_botoes)


func fechar() -> void:
	if not visible:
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


func _orbita() -> void:
	if not _confirmar("orbita", 1, "Voltar à órbita mesmo assim"):
		return
	get_tree().paused = false
	jogo.gravar_agora()
	jogo.voltar_a_orbita()


func _sair() -> void:
	if not _confirmar("sair", 2, "Sair mesmo assim"):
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


func _unhandled_input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev.is_action_pressed("menu") or ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()
