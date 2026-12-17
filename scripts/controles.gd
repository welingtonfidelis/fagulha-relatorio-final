class_name Controles
extends RefCounted
## Ações de teclado, mouse e controle da sonda (a lista está na pausa, `Pausa`). Os nomes de botão seguem o controle
## de Xbox; no DualSense: A = X, B = círculo, X = quadrado, Y = triângulo, START = Options, BACK = Create/Share.
## Os nomes das ações vêm do robô do Fagulha (`espada` é a descarga, `soltar` o lança-chamas, `granada` os foguetes,
## `roda` o morteiro, `mirar` o canhão): as imagens dos botões (`Botoes`) e os textos usam os mesmos nomes.

static var _feito := false
static var _visto := {}  # ação -> o quadro da física em que `segurando` perguntou dela pela última vez
static var _travadas := {}  # as ações que vinham seguradas de um menu ou da pausa: só valem depois de soltas


static func configurar() -> void:
	if _feito:
		return
	_feito = true
	_tecla("frente", [KEY_W, KEY_UP])
	_tecla("tras", [KEY_S, KEY_DOWN])
	_tecla("esquerda", [KEY_A, KEY_LEFT])
	_tecla("direita", [KEY_D, KEY_RIGHT])
	_eixo("frente", JOY_AXIS_LEFT_Y, -1.0)
	_eixo("tras", JOY_AXIS_LEFT_Y, 1.0)
	_eixo("esquerda", JOY_AXIS_LEFT_X, -1.0)
	_eixo("direita", JOY_AXIS_LEFT_X, 1.0)
	_eixo("olhar_esquerda", JOY_AXIS_RIGHT_X, -1.0)
	_eixo("olhar_direita", JOY_AXIS_RIGHT_X, 1.0)
	_eixo("olhar_cima", JOY_AXIS_RIGHT_Y, -1.0)
	_eixo("olhar_baixo", JOY_AXIS_RIGHT_Y, 1.0)
	for a in ["olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo"]:
		InputMap.action_set_deadzone(a, 0.12)
	# o analógico de andar também (era 0,2: a passada lenta começava tarde)
	for a in ["frente", "tras", "esquerda", "direita"]:
		InputMap.action_set_deadzone(a, 0.12)

	# Espaço / X: andando, também corre (a sonda não pula); no menu do drone, pede; no fim, recomeça.
	_tecla("pular", [KEY_SPACE])
	_botao("pular", JOY_BUTTON_A)
	# Correr: Shift segurado (no controle, o ✕ do `pular`; relatório §317).
	_tecla("correr", [KEY_SHIFT])
	# A pancada: quadrado / X.
	_tecla("espada", [KEY_X])
	_botao("espada", JOY_BUTTON_X)
	# O lança-chamas: círculo / C.
	_tecla("soltar", [KEY_C])
	_botao("soltar", JOY_BUTTON_B)
	# O canhão: L2 / botão direito.
	_mouse("mirar", MOUSE_BUTTON_RIGHT)
	_eixo("mirar", JOY_AXIS_TRIGGER_LEFT, 1.0)
	InputMap.action_set_deadzone("mirar", 0.3)
	# As metralhadoras: R2 / botão esquerdo.
	_mouse("atirar", MOUSE_BUTTON_LEFT)
	_eixo("atirar", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	InputMap.action_set_deadzone("atirar", 0.3)
	# O morteiro: L1 / R. Os foguetes: R1 / G.
	_tecla("roda", [KEY_R])
	_botao("roda", JOY_BUTTON_LEFT_SHOULDER)
	_tecla("granada", [KEY_G])
	_botao("granada", JOY_BUTTON_RIGHT_SHOULDER)
	# Soltar e chamar o drone escaneador: triângulo / E.
	_tecla("agir", [KEY_E])
	_botao("agir", JOY_BUTTON_Y)
	# O menu do drone (o mapa, onde ele abre, e a oficina: relatório §330): Create / M, e também o clique no touchpad.
	# No PC, com o Steam Input ligado, a Steam troca o DualSense por um controle de Xbox sem touchpad; por isso o
	# Create, que lá vira Select.
	_tecla("drone", [KEY_M])
	_botao("drone", JOY_BUTTON_BACK)
	_botao("drone", JOY_BUTTON_TOUCHPAD)
	# A sonda (relatório §155): as ordens nas setas; no teclado, Z ↑, B ←, Q ↓ e T →. Só a `ModoSonda` lê.
	_tecla("sonda_apoio", [KEY_Z])
	_botao("sonda_apoio", JOY_BUTTON_DPAD_UP)
	_tecla("sonda_pulso", [KEY_B])
	_botao("sonda_pulso", JOY_BUTTON_DPAD_LEFT)
	_tecla("sonda_mina", [KEY_Q])
	_botao("sonda_mina", JOY_BUTTON_DPAD_DOWN)
	_tecla("sonda_aranha", [KEY_T])
	_botao("sonda_aranha", JOY_BUTTON_DPAD_RIGHT)
	# O zoom (relatório §319): R3, V ou o botão do meio do mouse ligam e desligam. Só a `ModoSonda` lê.
	_tecla("zoom", [KEY_V])
	_mouse("zoom", MOUSE_BUTTON_MIDDLE)
	_botao("zoom", JOY_BUTTON_RIGHT_STICK)
	# Pausa e medidor (F3, ou L1 e R1 juntos por 2 s: o `Medidor`, relatório §199).
	_tecla("menu", [KEY_ESCAPE, KEY_TAB])
	_botao("menu", JOY_BUTTON_START)
	_tecla("medidor", [KEY_F3])
	# Na Godot 4.7, confirmar e voltar dos menus não vêm ligados ao controle.
	_botao("ui_accept", JOY_BUTTON_A)
	_botao("ui_cancel", JOY_BUTTON_B)


## O botão de `acao` segurado, para as armas e a corrida (relatório §346). Se ele já vinha segurado quando quem pergunta
## voltou a perguntar (mais de 2 quadros da física sem perguntar: um menu aberto, a pausa), ele só vale depois de solto.
## O círculo que fecha os menus é o mesmo do lança-chamas: o fogo saía até soltar. Pergunte a cada quadro da física em
## que a arma pode atirar.
static func segurando(acao: StringName) -> bool:
	var q := Engine.get_physics_frames()
	var antes: int = _visto.get(acao, -100)
	_visto[acao] = q
	var aperta := Input.is_action_pressed(acao)
	if aperta and q - antes > 2:
		_travadas[acao] = true
	if _travadas.has(acao):
		if aperta:
			return false
		_travadas.erase(acao)
	return aperta


static func _garantir(acao: String) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao, 0.2)


static func _tecla(acao: String, teclas: Array) -> void:
	_garantir(acao)
	for k in teclas:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(acao, ev)


static func _mouse(acao: String, botao: MouseButton) -> void:
	_garantir(acao)
	var ev := InputEventMouseButton.new()
	ev.button_index = botao
	InputMap.action_add_event(acao, ev)


static func _botao(acao: String, botao: JoyButton) -> void:
	_garantir(acao)
	var ev := InputEventJoypadButton.new()
	ev.button_index = botao
	ev.device = -1
	InputMap.action_add_event(acao, ev)


static func _eixo(acao: String, eixo: JoyAxis, direcao: float) -> void:
	_garantir(acao)
	var ev := InputEventJoypadMotion.new()
	ev.axis = eixo
	ev.axis_value = direcao
	ev.device = -1
	InputMap.action_add_event(acao, ev)
