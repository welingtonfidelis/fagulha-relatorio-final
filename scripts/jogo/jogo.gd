class_name Jogo
extends Node3D
## O jogo da sonda (docs/GDD.md; relatório §149 em diante): o planeta, o céu e o sol, o enxame em C++, a base quieta no
## meio do mapa, a câmera (`CameraSonda`), a tela e a `ModoSonda`, que é o jogo. Vem da descida (Novo jogo, no menu)
## ou direto:
##
##   godot --path . -- --sonda [--bioma=<nome>] [--semente=N]   joga num planeta sorteado (ou nesse)
##   godot --path . -- --sonda --hora=0.8 [--dia-rapido]         começa de noite (relatório §161)
##   godot --path . -- --foto-sonda [--armas|--noite|--arquivo|--calma|--save]  o bot da sonda (`FotoSonda`):
##                                                                tools/capturas/sonda/
##
## O save (relatório §166, `Salvo`): só grava a partida que desceu da órbita (o menu), nunca a aberta direto nem a dos
## bots (o `--save` usa um arquivo de teste). O Continuar do menu chega com `Salvo.continuar` e a `ModoSonda` volta ao
## retrato.
##
## O jogo antigo (o robô, a base que se constrói, a tropa, as máquinas e a missão) saiu na limpeza do relatório §162;
## ele está inteiro na marca `antes-da-limpeza` do git.

var enxame: EnxameNo
var partida: Partida
var base: Base
var hud_jogo: HudJogo
var planeta: Planeta
var ninhos: Ninhos
var escaner: Escaner
var pilotagem: Pilotagem  # o corpo da sonda: o andador (`_criar_maquina`), null até a `ModoSonda` pedir um
var paisagem: Paisagem
var fauna: Fauna
var historia: Historia  # (relatório §279)
var pausa: Pausa
var sons_jogo: SonsJogo  # a música, o enxame em volta e as mordidas (doc §48)
var ambiente: Ambiente  # o som do planeta, que se cala na horda (doc §115)
var camera: CameraSonda
var sol: DirectionalLight3D  # (a `DiaNoite` gira e tinge; o WorldEnvironment fica ao lado dele)
var tela: CanvasLayer
var hud: HudTeste  # a mira; o resto da tela (os avisos também) é a `hud_jogo`
var _sem_janela := false
## O modo de teste (relatório §156, pedido dele para jogar as armas no Mac): o arquivo `TUDO_LIBERADO` (o PC, aberto
## pela Steam) ou `--tudo-liberado` liga `ModoSonda.teste`, e a experiência nunca fica abaixo de
## `ModoSonda.TESTE_XP`. Nunca no bot das fotos.
const TUDO_LIBERADO := "user://tudo_liberado"
## A camada da tela do jogo (o HUD e a oficina); a carta da oficina fica na de baixo (`TelaMapa.na_oficina`).
const TELA_CAMADA := 2
var sonda_no: ModoSonda
var medidor: Medidor  # o F3 e o L1+R1 (relatório §199)
## A montagem em etapas (doc §87): vindo da descida, o `_ready` solta um quadro antes de cada parte pesada, com o
## jogo parado (`PROCESS_MODE_DISABLED`, posto pela descida), e a cortina do pouso mostra o andamento (`etapa`). Aberto
## direto (`--sonda`, as fotos), monta tudo de uma vez, como antes.
signal etapa(nome: String, parte: float)
signal montado
var em_etapas := false
var pronto := false
# quanto cada parte da montagem levou (doc §87): vai para a saída e para a prova do pouso
var _montagem: Array[String] = []
var _montagem_t := 0
var _montagem_soma := 0
var _salvo := {}  # o save lido pelo Continuar (vazio numa partida nova)
var _saindo := false  # a volta à órbita já começou
var fim_sel := 0  # a escolha na tela do fim (VISUAL-HUD §9): 0 o próximo planeta, 1 ficar (só na vitória)


func _marcar(parte: String) -> void:
	var agora := Time.get_ticks_usec()
	_montagem.append("%s %d" % [parte, (agora - _montagem_t) / 1000])
	_montagem_soma += agora - _montagem_t
	_montagem_t = agora


## Antes de uma parte pesada: na descida, a cortina mostra `nome` e a parte (0 a 1) e passa um quadro.
func _etapa(nome: String, parte: float) -> void:
	if not em_etapas:
		return
	etapa.emit(nome, parte)
	await get_tree().process_frame
	_montagem_t = Time.get_ticks_usec()  # o quadro solto não conta na montagem


func _ready() -> void:
	Som.limitador()
	# A suavização da física do Godot (relatório §320), só para a sonda: ela anda nos passos da física (60/s) e a
	# câmera segue o foco alisado entre eles; numa tela de 75, 120 ou 144 Hz, os quadros sem passo deixavam a sonda
	# parada com a câmera andando, um tranco que a corrida tornava visível. Tudo o mais fica de fora (desligado na
	# raiz), como antes; a `Pilotagem` liga no `Andador`.
	get_tree().physics_interpolation = true
	get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var args := OS.get_cmdline_user_args()
	var fotografar := "--foto-sonda" in args
	var pede_teste := "--tudo-liberado" in args or FileAccess.file_exists(TUDO_LIBERADO)
	ModoSonda.teste = not fotografar and pede_teste
	if fotografar or "--foto-orbita" in args:
		ArquivoTerra.usar_bot(not FotoSonda.volta_do_save)  # (o arquivo da Terra dos bots, zerado: nunca o do jogador)
		Pintura.usar_bot()  # (a sonda dos bots, de fábrica)
	_montagem_t = Time.get_ticks_usec()
	_escolher_mundo(args)
	_preparar()
	_marcar("preparar")
	_ambiente()
	_montar_camera()
	_marcar("câmera")
	HudTeste.canto = false  # o fps só com o F3
	await _etapa("o chão", 0.02)
	TerrenoTeste.montar(self, camera.cam)
	_marcar("terreno")
	await _etapa("o enxame", 0.4)
	Longe.montar(self, TerrenoTeste.mundo())  # a paisagem atrás da serra (doc §31)
	_marcar("longe")
	_montar_enxame()
	_marcar("enxame")
	await _etapa("a base", 0.48)
	partida = Partida.new()
	partida.name = "Partida"
	partida.sim = enxame.sim if enxame else null
	add_child(partida)
	base = Base.new()
	base.name = "Base"
	add_child(base)
	base.montar(enxame.sim, partida, TerrenoTeste.altura_rapida)
	_fechar_serra()
	_marcar("base")
	planeta = Planeta.new()
	planeta.name = "Planeta"
	add_child(planeta)
	planeta.onde = onde
	planeta.montar(TerrenoTeste.altura, TerrenoTeste.mundo())
	_marcar("planeta")
	ninhos = Ninhos.new()
	ninhos.name = "Ninhos"
	add_child(ninhos)
	ninhos.montar(TerrenoTeste.mundo(), enxame.sim if enxame else null, partida, base)
	_marcar("ninhos")
	escaner = Escaner.new()
	escaner.name = "Escaner"
	escaner.jogo = self
	add_child(escaner)
	hud_jogo = HudJogo.new()
	hud_jogo.jogo = self
	tela.add_child(hud_jogo)
	sons_jogo = SonsJogo.new()
	sons_jogo.name = "SonsJogo"
	add_child(sons_jogo)
	sons_jogo.montar(partida, enxame)
	ambiente = Ambiente.new()
	ambiente.name = "Ambiente"
	add_child(ambiente)
	ambiente.ouvinte = onde
	var mundo_a := Mundo.atual
	ambiente.montar(partida, mundo_a.bioma if mundo_a else "padrao", base.modulo.centro(), mundo_a.semente if mundo_a else 7,
			func(x: float, z: float) -> float: return base.altura(x, z))
	_marcar("sons")
	partida.acabou.connect(_ao_acabar)
	base.modulo_caiu.connect(func() -> void: partida.perder("O módulo caiu."))
	base.noticia.connect(hud_jogo.noticia)
	ninhos.caiu.connect(_ao_cair_ninho)
	paisagem = Paisagem.new()
	paisagem.name = "Paisagem"
	add_child(paisagem)
	_marcar("sinais")
	await _etapa("as plantas e as pedras", 0.76)
	paisagem.montar(TerrenoTeste.mundo(), camera.cam, enxame.sim if enxame else null, base)
	ambiente.rajada = func() -> float: return paisagem.rajada
	fauna = Fauna.new()
	fauna.name = "Fauna"
	add_child(fauna)
	fauna.montar(TerrenoTeste.mundo(), ninhos, planeta.lugares, camera.cam, onde, paisagem.flora)
	_marcar("paisagem")
	print("JOGO: montado em %d ms (%s)" % [_montagem_soma / 1000, ", ".join(_montagem)])
	pausa = Pausa.new()
	pausa.jogo = self
	add_child(pausa)
	sonda_no = ModoSonda.new()
	sonda_no.name = "ModoSonda"
	add_child(sonda_no)
	sonda_no.comecar(self, _salvo.get("retrato", {}))
	historia = Historia.new()
	historia.name = "Historia"
	add_child(historia)
	historia.montar(self)
	medidor = Medidor.new()
	medidor.name = "Medidor"
	medidor.jogo = self
	add_child(medidor)
	# a base cresce com o tempo no planeta e a experiência ganha (VISUAL-BASE §10), avisando em cima à esquerda
	base.nave.relogio = func() -> float: return sonda_no._t
	base.nave.experiencia = func() -> int: return sonda_no.xp_total
	base.nave.escuro = func() -> float: return smoothstep(0.6, 0.1, sonda_no.dia_noite.luz) if sonda_no.dia_noite else 0.0
	base.nave.obra_comecou.connect(func(nome: String) -> void:
		hud_jogo.alerta("base", "a base cresce", "%s em obra" % BaseNave.NOMES[nome], HudJogo.CIANO))
	base.nave.obra_pronta.connect(func(nome: String) -> void:
		hud_jogo.alerta("base", "%s pronto" % BaseNave.NOMES[nome], "", HudJogo.CIANO))
	_salvo = {}
	if "--foto-sonda" in args:
		var fso := FotoSonda.new()
		add_child(fso)
		fso.fotografar(self)
	elif not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if sonda_no.de_volta:
			hud_jogo.noticia("de volta a %s" % TerrenoTeste.mundo().nome, sonda_no.resumo(), "sonda")
		else:
			hud_jogo.noticia("a sonda pousou em %s" % TerrenoTeste.mundo().nome, "ande até um farol", "sonda")
	if em_etapas:
		process_mode = Node.PROCESS_MODE_INHERIT
		etapa.emit("", 1.0)
	pronto = true
	montado.emit()


## O planeta da partida: o do save (Continuar), o que o menu sorteou (vindo da descida), o de `--bioma=` (e
## `--semente=`) ou um sorteado, outro que o da última partida. Liga o save só na partida que veio da órbita.
func _escolher_mundo(args: PackedStringArray) -> void:
	var b := ""
	var sem := -1
	for a in args:
		if a.begins_with("--bioma="):
			b = a.get_slice("=", 1)
		elif a.begins_with("--semente="):
			sem = int(a.get_slice("=", 1))
	var da_orbita := Mundo.atual != null and b == ""
	Salvo.ligado = da_orbita and not ("--foto-sonda" in args) and not ("--sem-save" in args) and not ("--foto-orbita" in args)
	if "--foto-sonda" in args and "--save" in args:
		Salvo.arquivo = FotoSonda.SAVE_TESTE  # o bot do save grava no dele, nunca no do jogador
		Salvo.ligado = true
	var continuar := Salvo.continuar
	Salvo.continuar = false
	# (a foto da órbita lê o save de teste dela, sem gravar: confere o Continuar pelo menu)
	if continuar and (Salvo.ligado or "--foto-orbita" in args):
		_salvo = Salvo.ler()
		if not _salvo.is_empty():
			# o menu já fez este planeta, do mesmo save: fica o mesmo objeto, com o relevo e a paisagem ao longe que a
			# descida calculou nas threads (doc §87)
			var r: Dictionary = _salvo["mundo"]
			var at := Mundo.atual
			if at == null or at.semente != int(r.get("semente", 7)) or at.bioma != String(r.get("bioma", "padrao")):
				Mundo.atual = Mundo.de_retrato(r)
			return
	if b != "":
		Mundo.atual = Mundo.novo(sem if sem >= 0 else randi() & 0x7fffffff, b)
	elif Mundo.atual == null:
		Mundo.atual = Mundo.sortear(ModoSonda.ultimo_bioma)


## O começo comum com a órbita: os controles, as figuras dos botões e os ajustes do jogador.
func _preparar() -> void:
	_sem_janela = DisplayServer.get_name() == "headless"
	Controles.configurar()
	Preferencias.iniciar()
	Botoes.comecar()
	# a câmera desenha o que segue entre dois passos da física (`CameraSonda.foco_suave`): sem o ajuste de tremor do
	# motor
	Engine.physics_jitter_fix = 0.0


func _input(event: InputEvent) -> void:
	Botoes.observar(event)  # qual aparelho o jogador está usando: as imagens de botão acompanham


## O céu, a névoa e o sol do planeta (a `DiaNoite` gira o sol e tinge o céu pela hora).
func _ambiente() -> void:
	var m := TerrenoTeste.mundo()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	if m.bioma == "padrao":
		var ceu := ProceduralSkyMaterial.new()
		# um céu de planeta estranho, mas simples: alto cinza-azulado, horizonte de poeira quente
		ceu.sky_top_color = m.ceu_topo
		ceu.sky_horizon_color = m.ceu_horizonte
		ceu.ground_horizon_color = m.chao_horizonte
		ceu.ground_bottom_color = m.chao_fundo
		ceu.sky_curve = 0.14
		ceu.sun_angle_max = 25.0
		sky.sky_material = ceu
	else:
		sky.sky_material = m.material_ceu()  # o céu do planeta (doc §30): luas, anel, o tom do ar
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = m.ambiente
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true  # névoa leve: some o fim do chão
	env.fog_light_color = m.nevoa
	env.fog_density = m.nevoa_densidade
	env.fog_aerial_perspective = 0.5
	env.fog_sky_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.03
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = m.sol_rotacao  # no relevo de sempre: por trás e à direita de quem olha para -Z
	sol.light_color = m.sol_cor
	sol.light_energy = m.sol_energia
	Preferencias.sombra_do_sol(sol, false)  # 4 faixas até 250 m, ou o ajuste do jogador (doc §91)
	add_child(sol)
	Mundo.ceu_sol(env.sky.sky_material, sol)  # (o disco do sol no céu, antes de a `DiaNoite` começar)


## A câmera (olhando para +Z, para fora da porta do módulo, que fica ao sul) e a tela: a mira e os avisos.
func _montar_camera() -> void:
	camera = CameraSonda.new()
	camera.name = "Camera"
	camera.yaw = PI
	add_child(camera)
	EfeitosTiro.camera = camera  # os estouros tremem a câmera pela distância (doc §96)
	tela = CanvasLayer.new()
	tela.name = "Tela"
	tela.layer = TELA_CAMADA
	add_child(tela)
	hud = HudTeste.new()
	tela.add_child(hud)


func _montar_enxame() -> void:
	enxame = EnxameNo.new()
	enxame.name = "Enxame"
	add_child(enxame)
	var passo := 2.0
	var n := int(Base.LADO / passo)
	var m := TerrenoTeste.mundo()
	var chao := func(x: float, z: float) -> float:  # (nas paredes da gruta do cofre, o chão dela: relatório §350)
		return m.gruta_chao_enxame(x, z, TerrenoTeste.altura_rapida(x, z))
	if not enxame.montar(Vector2(Base.ORIGEM, Base.ORIGEM), passo, n, n, chao if m and not m.gruta.is_empty() else TerrenoTeste.altura_rapida):
		return
	EnxameNo.atual = enxame


## O território do enxame (doc §37) fecha o chão de fora dele: os insetos não passam e a base não constrói lá (antes
## era o pé da serra, doc §31). Fecha por linha da grade, em trechos seguidos, para não chamar o enxame célula por
## célula.
func _fechar_serra() -> void:
	if enxame == null or enxame.sim == null:
		return
	var m := TerrenoTeste.mundo()
	var passo := Num.CELULA
	var n := int(Base.LADO / passo)
	var o := Base.ORIGEM
	for j in n:
		var z := o + (j + 0.5) * passo
		var de := -1
		for i in n + 1:
			var fora := false
			if i < n:
				var x := o + (i + 0.5) * passo
				fora = sqrt(x * x + z * z) > minf(m.raio_serra(x, z) + 2.0, Num.TERRITORIO) and not m.gruta_aberta(x, z)
			if fora and de < 0:
				de = i
			elif not fora and de >= 0:
				var x0 := o + de * passo + 0.01
				var x1 := o + i * passo - 0.01
				enxame.sim.bloquear(x0, z - passo * 0.49, x1, z + passo * 0.49, true)
				base.fechar_chao(x0, z - passo * 0.49, x1, z + passo * 0.49)
				de = -1


# ---------------------------------------------------------------- o laço

func _process(_delta: float) -> void:
	if partida == null or enxame == null:
		return
	var presas: Array[Node3D] = []
	if sonda_no and sonda_no.drone and sonda_no.drone.presa_ativa:
		presas.append(sonda_no.drone)  # o drone da sonda fora do corpo (relatório §149), primeiro: nunca fica de fora do teto
	if sonda_no and sonda_no.armas:
		presas.append_array(sonda_no.armas.presas())  # a aranha e os drones de apoio (relatório §155)
	presas.append_array(base.coletores)
	for m in maquinas():
		if m.andador.presa_ativa:
			presas.append(m.andador)  # o corpo da sonda (sem ele, a sucata não é presa)
	enxame.presas = presas


## Onde está quem joga: o corpo da sonda ou, sem ele, o drone (`ModoSonda.onde`). O som do planeta (doc §115), os
## faróis dos lugares, a bússola e os sensores medem daqui.
func onde() -> Vector3:
	return sonda_no.onde() if sonda_no else camera.foco


# ---------------------------------------------------------------- os sinais

## Um ninho caiu (doc §37).
func _ao_cair_ninho(k: int) -> void:
	var p := ninhos.pos(k)
	var c := base.modulo.centro()
	hud_jogo.alerta("ninho", "ninho destruído", "o do %s da base" % partida.nome_lado(atan2(p.z - c.z, p.x - c.x)), HudJogo.LAR)


## A partida acabou (`Partida.perder`: o drone escaneador ou o módulo caiu; `Partida.vencer`: o último estudo, P4):
## o som do sinal perdido (vencida, a `ModoSonda` já tocou a vinheta) e a tela do fim.
func _ao_acabar(motivo: String) -> void:
	if not partida.venceu:
		Som.toque3d(self, "sinal_perdido", camera.cam.global_position, -6.0, 20.0, 200.0)
	fim_sel = 0
	if not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("JOGO: partida %s: %s" % ["vencida" if partida.venceu else "perdida", motivo])


## A tela do fim sem botões (VISUAL-HUD §9): as setas (ou o mouse) escolhem entre o próximo planeta e ficar, o
## confirmar (ou o clique) vai. O △ segue ficando direto, como antes.
func _fim_entrada(event: InputEvent) -> void:
	var opcoes := 2 if partida.venceu else 1
	var antes := fim_sel
	var vai := false
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		var k := hud_jogo.carta_do_fim(hud_jogo.get_global_mouse_position())
		if k >= 0:
			fim_sel = k
			vai = event is InputEventMouseButton
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("esquerda"):
		fim_sel = 0
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("direita"):
		fim_sel = opcoes - 1
	elif event.is_action_pressed("pular") or event.is_action_pressed("ui_accept"):
		vai = true
	elif partida.venceu and event.is_action_pressed("agir"):
		fim_sel = 1
		vai = true
	if fim_sel != antes:
		Som.ui("ui_clique", -8.0)
	if not vai:
		return
	# (marca antes: o próximo planeta tira a cena da árvore, e depois disso não há mais viewport)
	get_viewport().set_input_as_handled()
	if fim_sel == 1 and partida.venceu:
		ficar_no_planeta()
	else:
		proximo_planeta()


## Da tela do fim, vencida ou perdida (P4): o próximo planeta, pelo salto e pela descida do menu, com outro bioma.
func proximo_planeta() -> void:
	ModoSonda.ultimo_bioma = TerrenoTeste.mundo().bioma
	Inicio.proximo = true
	voltar_a_orbita()


## Da tela da vitória (relatório §164): a sonda fica no planeta estudado, com tudo o que comprou. O próximo planeta
## fica na pausa (`partir`).
func ficar_no_planeta() -> void:
	partida.ficar()
	if sonda_no:
		sonda_no.ficar()
	if not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("JOGO: a sonda fica no planeta estudado")


## Da pausa, com o planeta já estudado (relatório §164): a sonda deixa o planeta. A tela do fim volta, com o resumo
## de tudo, e dela sai o próximo planeta.
func partir() -> void:
	if not partida.estudado or partida.fase == Partida.Fase.FIM:
		return
	print("JOGO: a sonda deixa o planeta estudado")
	partida.vencer("A sonda deixou o planeta estudado.")


## Um corpo novo para a sonda (`ModoSonda`): o andador na vaga ao lado do módulo. O de antes (a sucata) fica onde caiu.
func _criar_maquina() -> Pilotagem:
	var m := Pilotagem.new()
	m.name = "Pilotagem"
	add_child(m)
	m.montar(self)
	pilotagem = m
	return m


## O corpo da sonda, numa lista (vazia antes do primeiro).
func maquinas() -> Array[Pilotagem]:
	var l: Array[Pilotagem] = []
	if pilotagem != null:
		l.append(pilotagem)
	return l


## O corpo da sonda de pé, ou null (virou sucata, ou antes do primeiro).
func pilotada() -> Pilotagem:
	return pilotagem if pilotagem != null and not pilotagem.destruido else null


## A sonda tem corpo?
func pilotando() -> bool:
	return pilotada() != null


## Grava o save, se for calma (a pausa, ao sair; fechar a janela). True se gravou.
func gravar_agora() -> bool:
	return pronto and sonda_no != null and sonda_no.gravar()


## Fechar a janela (o X, Alt+F4, Cmd+Q) na calma grava antes de sair.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		gravar_agora()


## Pela pausa: de volta ao menu na órbita.
func voltar_a_orbita() -> void:
	# uma vez só: o mesmo toque chegando duas vezes (o controle pela Steam) não troca de cena de novo
	if _saindo or not is_inside_tree():
		return
	_saindo = true
	for tipo in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for p in get_tree().root.find_children("*", tipo, true, false):
			p.call("stop")
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/inicio.tscn")


func _exit_tree() -> void:
	if EnxameNo.atual == enxame:
		EnxameNo.atual = null
	TerrenoTeste.terreno = null


## Fecha o jogo com `codigo`, calando os sons antes: fechando com um som tocando, a Godot avisa na saída que
## ele vazou (o áudio só solta o que tocava no passo seguinte dele).
func fechar(codigo: int) -> void:
	for tipo in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for p in get_tree().root.find_children("*", tipo, true, false):
			p.call("stop")
			p.queue_free()
	await get_tree().create_timer(0.3, true, false, true).timeout
	get_tree().quit(codigo)


## Salva a tela em tools/capturas/<nome>.png (no editor) ou em user://capturas (numa build). Devolve o caminho.
func foto(nome: String) -> String:
	if DisplayServer.get_name() == "headless":
		return ""  # (sem janela não há quadro desenhado: o frame_post_draw nunca chega e o bot ficava parado)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var pasta := "user://capturas"
	if OS.has_feature("editor"):
		pasta = "res://tools/capturas"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta))
	var caminho := ProjectSettings.globalize_path(pasta.path_join(nome + ".png"))
	var erro := img.save_png(caminho)
	print("FOTO %s (%dx%d) %s" % [caminho, img.get_width(), img.get_height(), "ok" if erro == OK else "erro %d" % erro])
	return caminho if erro == OK else ""


func _unhandled_input(event: InputEvent) -> void:
	if partida == null or _saindo:
		return
	if event.is_action_pressed("menu") and not _sem_janela:
		pausa.abrir()
		get_viewport().set_input_as_handled()
		return
	if partida.fase == Partida.Fase.FIM:
		_fim_entrada(event)
		return
	if event.is_action_pressed("medidor") and medidor:
		medidor.alternar()
	# o △ e o botão da vista do drone são da sonda (relatório §149); a pausa e o F3 ficam aqui
	if sonda_no and sonda_no.entrada(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("agir") or event.is_action_pressed("drone"):
		get_viewport().set_input_as_handled()
	if not _sem_janela:
		_prender_mouse(event)


## Esc solta o mouse; um clique na janela prende de novo.
func _prender_mouse(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
