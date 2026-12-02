class_name TesteRobo
extends Node
## `godot --headless --path . -- --teste-robo`: a bateria do robô na cena de teste. Finge os botões (como os
## `Testes` do Fagulha: `Input.action_press` e `Armadura.analogico_teste`) e confere andar, correr, pular,
## decolar, voar, arrancar, parar no ar, cair, esquivar, o calor do motor e cada arma da roda. Imprime os
## estados por onde o robô passou e termina com "ROBO OK" ou "ROBO FALHOU".

var cena: Node
var a: Armadura
var cam: CameraVoo
var tiro: Tiro
var roda: RodaArmas
var falhas := 0
var pontos := 0
var _estados: Array[String] = []


func rodar(c: Node) -> void:
	cena = c
	a = c.armadura
	cam = c.camera
	tiro = c.tiro
	roda = c.roda
	a.estado_mudou.connect(func(novo: int) -> void: _estados.append(Armadura.NOMES[novo]))
	await _esperar(0.5)
	await _chao()
	await _blocos()
	await _pulo_e_esquiva()
	await _decolar_e_voar()
	await _calor()
	await _armas()
	print("")
	if falhas == 0:
		print("ROBO OK (%d pontos)" % pontos)
	else:
		print("ROBO FALHOU: %d de %d pontos" % [falhas, pontos])
	cena.call("fechar", 1 if falhas > 0 else 0)


# ---------------------------------------------------------------- ajudantes

func _ok(cond: bool, texto: String) -> void:
	pontos += 1
	if cond:
		print("  ok      ", texto)
	else:
		falhas += 1
		print("  FALHOU  ", texto)


## Imprime os estados desde a última chamada ("chão → no ar → ...") e limpa a lista.
func _mostrar_estados() -> void:
	if not _estados.is_empty():
		print("  estados: ", " → ".join(_estados))
	_estados.clear()


func _esperar(seg: float) -> void:
	for i in roundi(seg * 60.0):
		await get_tree().physics_frame


func _soltar_tudo() -> void:
	for acao in ["frente", "tras", "esquerda", "direita", "pular", "correr", "soltar", "voar", "pairar", "golpe",
			"mirar", "atirar", "granada", "roda", "espada", "olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo"]:
		Input.action_release(acao)
	Armadura.analogico_teste = Vector2.INF


func _apertar(acao: String) -> void:
	Input.action_press(acao)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(acao)


## Segura `acao` por `seg` segundos e solta.
func _segurar(acao: String, seg: float) -> void:
	Input.action_press(acao)
	await _esperar(seg)
	Input.action_release(acao)


func _hv() -> float:
	return Vector2(a.velocity.x, a.velocity.z).length()


func _recomecar() -> void:
	_soltar_tudo()
	a.recomecar()
	cam.yaw = 0.0
	cam.pitch = -0.12
	await _esperar(0.6)
	_estados.clear()


# ---------------------------------------------------------------- movimento

func _chao() -> void:
	print("chão")
	await _recomecar()
	_ok(a.estado == Armadura.Estado.CHAO and a.is_on_floor(), "começa de pé no chão (%s, y %.2f)" % [a.nome_estado(), a.global_position.y])
	_ok(absf(a.altura_do_chao()) < 0.1, "o Mapa diz o chão em 0 (altura do chão %.2f)" % a.altura_do_chao())
	Input.action_press("frente")
	await _esperar(2.0)
	_ok(absf(_hv() - Armadura.andar()) < 0.5, "anda a ~%.1f m/s (%.1f)" % [Armadura.andar(), _hv()])
	Input.action_press("correr")
	await _esperar(1.5)
	_ok(absf(_hv() - Armadura.correr()) < 0.8, "corre com o Shift a ~%.1f m/s (%.1f)" % [Armadura.correr(), _hv()])
	Input.action_release("correr")
	Armadura.analogico_teste = Vector2(0.0, -1.0)  # o analógico esquerdo até o fim também corre
	await _esperar(1.0)
	_ok(absf(_hv() - Armadura.correr()) < 0.8, "corre com o analógico até o fim (%.1f)" % _hv())
	_soltar_tudo()
	await _esperar(1.0)
	_ok(_hv() < 0.5, "para quando solta (%.1f)" % _hv())
	_ok(a.global_position.z < -10.0, "andou para -Z, o rumo livre (z %.1f)" % a.global_position.z)


## O `Mapa` responde a altura dos blocos e das rampas igual à colisão: posto em cima de cada um, o robô
## assenta e a altura do chão dá perto de zero.
func _blocos() -> void:
	print("blocos e rampas do chão de teste")
	await _recomecar()
	var lugares: Array = []
	for b: Array in cena.BLOCOS:
		lugares.append(Vector2(b[0]))
	for r: Array in cena.RAMPAS:
		lugares.append(Vector2(r[0]))  # o meio da rampa, a meia altura
	for p: Vector2 in lugares:
		var h: float = cena.altura(p.x, p.y)
		a.teleportar(Vector3(p.x, h + 0.3, p.y), Armadura.Estado.AR)
		await _esperar(0.8)
		_ok(a.is_on_floor() and absf(a.altura_do_chao()) < 0.15, "em (%.0f, %.0f): assenta a %.2f m, o Mapa diz %.2f (diferença %.2f)" % [p.x, p.y, a.global_position.y, h, a.altura_do_chao()])
	# o degrau baixo: andando contra ele, o robô sobe sozinho
	a.teleportar(Vector3(-9.0, 0.0, -4.0), Armadura.Estado.CHAO)
	cam.yaw = 0.0
	await _esperar(0.3)
	Input.action_press("frente")
	await _esperar(1.6)
	_soltar_tudo()
	_ok(a.global_position.y > 0.2, "anda e sobe o degrau de 30 cm (y %.2f, %d degrau)" % [a.global_position.y, a.degraus])
	# a rampa até a plataforma: sobe andando (5 s a 3 m/s param no meio da plataforma)
	a.teleportar(Vector3(14.0, 0.0, -6.0), Armadura.Estado.CHAO)
	cam.yaw = 0.0
	await _esperar(0.3)
	Input.action_press("frente")
	await _esperar(5.0)
	_soltar_tudo()
	await _esperar(0.3)
	_ok(a.global_position.y > 2.8 and a.is_on_floor(), "sobe a rampa até a plataforma (y %.2f, %s)" % [a.global_position.y, a.nome_estado()])
	_mostrar_estados()


func _pulo_e_esquiva() -> void:
	print("pulo, pulo duplo e esquiva")
	await _recomecar()
	await _apertar("pular")
	await _esperar(0.1)
	_ok(a.estado == Armadura.Estado.AR, "toque no pulo pula (%s)" % a.nome_estado())
	await _esperar(1.4)
	_ok(a.estado == Armadura.Estado.CHAO and a.calor < 1.0, "pulo curto volta ao chão sem esquentar (%s, calor %.1f)" % [a.nome_estado(), a.calor])
	await _apertar("pular")
	await _esperar(0.25)
	var vy0 := a.velocity.y
	await _apertar("pular")
	await _esperar(0.03)
	_ok(a.velocity.y > vy0 + 3.0 and a.calor > 0.0, "pulo duplo no ar sobe de novo (vy %.1f → %.1f) e esquenta (%.1f)" % [vy0, a.velocity.y, a.calor])
	await _esperar(1.6)
	_mostrar_estados()
	# esquiva no chão para a esquerda
	await _recomecar()
	var x0 := a.global_position.x
	Input.action_press("esquerda")
	await _apertar("soltar")
	await _esperar(0.05)
	var lado := -a.velocity.x
	_ok(a.esquivando > 0.0 and lado > 8.0, "esquiva no chão: arranque de lado (%.1f m/s)" % lado)
	_soltar_tudo()
	await _esperar(0.8)
	_ok(x0 - a.global_position.x > 2.0, "a esquiva levou %.1f m para a esquerda" % (x0 - a.global_position.x))
	# esquiva no ar, para a direita
	await _apertar("pular")
	await _esperar(0.15)
	Input.action_press("direita")
	await _apertar("soltar")
	await _esperar(0.05)
	_ok(a.esquivando > 0.0 and a.velocity.x > 8.0, "esquiva no ar (%s, %.1f m/s de lado)" % [a.nome_estado(), a.velocity.x])
	_soltar_tudo()
	await _esperar(1.5)
	_mostrar_estados()


func _decolar_e_voar() -> void:
	print("decolar, voar, parar no ar e cair")
	await _recomecar()
	cam.pitch = 0.05
	var chao := a.global_position.y
	var topo := 0.0
	var decolou := false
	Input.action_press("pular")
	for i in 120:
		await get_tree().physics_frame
		topo = maxf(topo, a.global_position.y - chao)
		decolou = decolou or a.estado == Armadura.Estado.DECOLAGEM
	Input.action_release("pular")
	_ok(decolou and topo > 9.0 and a.estado == Armadura.Estado.VOO, "segurar o pulo decola, sobe %.1f m e sai voando (%s)" % [topo, a.nome_estado()])
	var calor0 := a.calor
	await _esperar(3.0)
	_ok(a.estado == Armadura.Estado.VOO and a.altura_do_chao() > 3.0, "voa 3 s sem cair (%s, %.1f m do chão, %.1f m/s)" % [a.nome_estado(), a.altura_do_chao(), a.velocity.length()])
	_ok(a.calor > calor0 + 2.0, "o motor esquenta no voo (%.1f → %.1f)" % [calor0, a.calor])
	var v0 := a.velocity.length()
	Input.action_press("frente")  # no voo, o analógico para a frente é o acelerador
	var arrancou := false
	for i in 120:
		await get_tree().physics_frame
		arrancou = arrancou or a.arrancada
	Input.action_release("frente")
	_ok(arrancou and a.velocity.length() > v0 + 2.0, "a arrancada acelera (%.1f → %.1f m/s)" % [v0, a.velocity.length()])
	# um toque no X freia e para no ar
	await _apertar("pular")
	await _esperar(1.2)
	_ok(a.estado == Armadura.Estado.PAIRAR and _hv() < 2.0, "toque no X no voo para no ar (%s, %.1f m/s)" % [a.nome_estado(), _hv()])
	var d0 := tiro.disparos
	await _apertar("atirar")
	await _esperar(0.1)
	_ok(tiro.disparos == d0 + 1, "parado no ar, a pistola atira (%d tiro)" % (tiro.disparos - d0))
	# esquiva parado no ar (o tranco de lado)
	Input.action_press("direita")
	await _apertar("soltar")
	await _esperar(0.05)
	_ok(a.esquivando > 0.0 and a.manobras > 0, "esquiva parado no ar (tranco de lado, %d manobra)" % a.manobras)
	_soltar_tudo()
	await _esperar(0.6)
	# segurar o X desliga os jatos e o robô cai
	var alto := a.altura_do_chao()
	await _segurar("pular", 0.5)
	await _esperar(0.1)
	_ok(a.estado == Armadura.Estado.AR, "segurar o X corta os jatos e cai (%s, de %.1f m)" % [a.nome_estado(), alto])
	for i in 300:
		await get_tree().physics_frame
		if a.estado == Armadura.Estado.CHAO:
			break
	_ok(a.estado == Armadura.Estado.CHAO and a.is_on_floor(), "pousou e voltou a andar (%s, queda de %.1f m)" % [a.nome_estado(), a.queda_altura])
	_mostrar_estados()
	# pairar com o F (e com o L2) a partir de um pulo
	await _recomecar()
	await _apertar("pular")
	await _esperar(0.2)
	await _apertar("pairar")
	await _esperar(0.3)
	_ok(a.estado == Armadura.Estado.PAIRAR, "pulo e F: fica parado no ar (%s)" % a.nome_estado())
	await _apertar("pairar")
	await _esperar(1.0)
	_ok(a.estado == Armadura.Estado.CHAO or a.estado == Armadura.Estado.POUSO, "F de novo cancela e cai (%s)" % a.nome_estado())
	_mostrar_estados()


func _calor() -> void:
	print("calor do motor")
	await _recomecar()
	cam.pitch = 0.05
	await _segurar("pular", 1.6)
	_ok(a.estado == Armadura.Estado.VOO, "no ar de novo (%s)" % a.nome_estado())
	a.calor = 99.0  # quase cheio: o próximo segundo de voo trava o motor
	var travou := false
	for i in 120:
		await get_tree().physics_frame
		travou = travou or a.superaquecido
	_ok(travou and a.estado != Armadura.Estado.VOO, "a 100%% o motor trava e o robô cai (%s, calor %.0f)" % [a.nome_estado(), a.calor])
	var religou := false
	for i in 900:
		await get_tree().physics_frame
		if not a.superaquecido:
			religou = true
			break
	_ok(religou and a.calor <= Ajustes.RELIGA_EM, "esfria e religa (%s, calor %.1f)" % [a.nome_estado(), a.calor])
	_mostrar_estados()


# ---------------------------------------------------------------- armas

func _armas() -> void:
	print("armas")
	await _recomecar()
	_ok(Arsenal.teste, "a chave de teste do Arsenal está ligada")
	var abertas := Arsenal.ORDEM.filter(func(n: String) -> bool: return Arsenal.tem_arma(n))
	_ok(abertas.size() == Arsenal.ORDEM.size(), "todas as armas da roda abertas (%s)" % ", ".join(abertas))
	_ok(Arsenal.granadas == Arsenal.granadas_max() and Arsenal.granadas > 0 and Arsenal.misseis == Arsenal.misseis_max() and Arsenal.misseis > 0,
		"lançadores cheios (granadas %d/%d, mísseis %d/%d)" % [Arsenal.granadas, Arsenal.granadas_max(), Arsenal.misseis, Arsenal.misseis_max()])
	_ok(Arsenal.modo == "pistola", "começa na pistola (%s)" % Arsenal.modo)
	# pistola: um tiro por aperto
	var d := tiro.disparos
	await _apertar("atirar")
	await _esperar(0.1)
	_ok(tiro.disparos == d + 1, "pistola: 1 tiro por aperto (%d)" % (tiro.disparos - d))
	# um toque no L1 passa para a próxima arma
	await _apertar("roda")
	await _esperar(0.1)
	_ok(Arsenal.modo == "duplo", "toque no L1 troca para a próxima (%s)" % Arsenal.modo)
	d = tiro.disparos
	Input.action_press("atirar")
	Input.action_press("mirar")
	await _esperar(0.05)
	_soltar_tudo()
	await _esperar(0.1)
	_ok(tiro.disparos == d + 2, "tiro duplo: R2 e L2, um tiro em cada braço (%d)" % (tiro.disparos - d))
	# a roda: segurar o L1 abre, o analógico direito aponta, soltar troca
	await _esperar(0.3)
	Input.action_press("roda")
	await _esperar(0.4)
	var abriu := RodaArmas.aberta and Engine.time_scale < 1.0
	Input.action_press("olhar_direita")
	await _esperar(0.2)
	var escolhida := roda.escolha
	_soltar_tudo()
	await _esperar(0.1)
	_ok(abriu and not RodaArmas.aberta and is_equal_approx(Engine.time_scale, 1.0) and Arsenal.modo == escolhida and escolhida != "duplo",
		"segurar o L1 abre a roda em câmera lenta; o analógico escolhe e soltar troca (%s)" % Arsenal.modo)
	d = tiro.disparos
	await _apertar("atirar")
	await _esperar(0.1)
	_ok(tiro.disparos == d + 1, "precisão: 1 tiro (%d)" % (tiro.disparos - d))
	await _esperar(1.2)  # a precisão demora 1,15 s para o próximo tiro, e a espera vale para qualquer arma
	# as teclas de 1 a 6 trocam direto
	_tecla(KEY_4)
	await _esperar(0.1)
	_ok(Arsenal.modo == "rajada", "a tecla 4 troca direto (%s)" % Arsenal.modo)
	d = tiro.disparos
	await _segurar("atirar", 1.0)
	_ok(tiro.disparos - d >= 8 and tiro.calor_rajada > 0.1,
		"rajada: segurando, %d tiros em 1 s, e ela esquenta (%.0f%%)" % [tiro.disparos - d, tiro.calor_rajada * 100.0])
	await _esperar(0.3)
	_tecla(KEY_5)
	await _esperar(0.1)
	_ok(Arsenal.modo == "canhao", "a tecla 5 troca direto (%s)" % Arsenal.modo)
	d = tiro.disparos
	Input.action_press("atirar")
	await _esperar(1.3)
	var carga := tiro.carga
	Input.action_release("atirar")
	await _esperar(0.1)
	_ok(Arsenal.modo == "canhao" and carga > 0.9 and tiro.disparos == d + 1, "canhão: segura para carregar (%.0f%%) e solta um tiro (%d)" % [carga * 100.0, tiro.disparos - d])
	await _esperar(1.0)
	roda.trocar("misseis")
	await _esperar(1.0)
	var m0 := tiro.misseis_lancados
	await _segurar("atirar", 0.4)
	await _esperar(0.1)
	_ok(Arsenal.modo == "misseis" and tiro.misseis_lancados == m0 + 1, "mísseis: sem alvo travado, sai um reto (%d)" % (tiro.misseis_lancados - m0))
	_ok(Arsenal.misseis == Arsenal.misseis_max(), "a chave de teste repõe o míssil (%d/%d)" % [Arsenal.misseis, Arsenal.misseis_max()])
	await _esperar(2.0)
	# a granada: segurar mostra o arco; soltar lança do ombro
	var g0 := tiro.granadas_jogadas
	Input.action_press("granada")
	await _esperar(0.4)
	var arco := tiro.arco.size()
	Input.action_release("granada")
	await _esperar(0.1)
	_ok(arco > 2 and tiro.granadas_jogadas == g0 + 1, "granada: segurar mostra o arco (%d pontos) e soltar lança" % arco)
	_ok(Arsenal.granadas == Arsenal.granadas_max(), "a chave de teste repõe a granada (%d/%d)" % [Arsenal.granadas, Arsenal.granadas_max()])
	var estourou := false
	for i in 330:
		await get_tree().physics_frame
		if (tiro.get("_granadas") as Array).is_empty():
			estourou = true
			break
	_ok(estourou, "a granada quica e estoura")
	# a espada
	var e0 := tiro.golpes_espada
	await _apertar("espada")
	await _esperar(0.1)
	_ok(tiro.golpes_espada == e0 + 1 and a.espada_t >= 0.0, "espada: um golpe (%d)" % (tiro.golpes_espada - e0))
	# de volta à pistola, mirando
	roda.trocar("pistola")
	Input.action_press("mirar")
	await _esperar(0.4)
	d = tiro.disparos
	await _apertar("atirar")
	await _esperar(0.1)
	_ok(a.mirando_agora() and a.alvo_mira_ok and tiro.disparos == d + 1, "mirando (L2), a mira bate no chão a %.1f m e a pistola atira" % a.global_position.distance_to(a.alvo_mira))
	_soltar_tudo()
	await _esperar(0.3)
	_ok(a.estado == Armadura.Estado.CHAO and not a.em_pane, "no fim, de pé e ligado (%s)" % a.nome_estado())
	_mostrar_estados()


## Uma tecla de verdade (as de 1 a 6 vão para a roda pelo `_unhandled_input`).
func _tecla(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = true
	Input.parse_input_event(ev)
	var solta := ev.duplicate() as InputEventKey
	solta.pressed = false
	Input.parse_input_event(solta)
