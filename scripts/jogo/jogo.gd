class_name Jogo
extends CenaRobo
## O jogo (Etapa 1, doc §22): o robô na base, o módulo, os prédios, os coletores, o enxame em C++ e o ciclo
## calma → aviso → horda → rescaldo. A partida acaba quando o módulo cai, ou quando o robô cai sem metal para
## um corpo novo; aí dá para tentar de novo do começo da última calma (guardada na memória, sem save).
##
##   godot --path .                               joga (teclado e mouse ou DualSense; Esc solta o mouse)
##   godot --path . -- --rapido                   calmas e avisos curtos (45/35 s e 20 s)
##   godot --headless --path . -- --teste-jogo    bateria de 5 ciclos com uma base pronta (`TesteJogo`): "JOGO OK"
##   godot --path . -- --foto-jogo                a horda no muro e a visão do drone: tools/capturas/jogo_*.png
## As opções da cena de teste da Etapa 0 (--teste, --medir, --foto, --teste-robo, --caixas, --horda=) passam
## para ela (`teste.tscn`).

const PARA_TESTE := ["--teste", "--medir", "--foto", "--teste-robo", "--caixas"]

var enxame: EnxameNo
var partida: Partida
var base: Base
var drone: VistaDrone
var hud_jogo: HudJogo
var vida := Num.ROBO_VIDA
var morto := false
var morto_t := 0.0  # quanto falta para o corpo novo
var mortes := 0  # testes
var tentativas := 0  # testes: quantas vezes voltou da derrota
var _sem_mordida := 0.0
var _retrato := {}
var _sirene: AudioStreamPlayer
var _sirene_meio := false
var _espera_ok := true
var _bateria := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a in PARA_TESTE or a.begins_with("--horda="):
			get_tree().change_scene_to_file.call_deferred("res://scenes/teste.tscn")
			return
	_bateria = "--teste-jogo" in args
	var fotografar := "--foto-jogo" in args
	_espera_ok = not (_bateria or fotografar)
	_preparar(_espera_ok)
	_ambiente()
	_chao()
	_montar_robo()
	HudTeste.canto = false  # o fps e o estado do robô só com o F3
	TerrenoTeste.montar(self, camera.cam)
	_montar_enxame()
	partida = Partida.new()
	partida.name = "Partida"
	partida.sim = enxame.sim if enxame else null
	partida.rapido = _bateria or "--rapido" in args
	add_child(partida)
	base = Base.new()
	base.name = "Base"
	add_child(base)
	base.montar(enxame.sim, partida, TerrenoTeste.altura)
	partida.centro = base.modulo.centro()
	drone = VistaDrone.new()
	drone.name = "Drone"
	drone.jogo = self
	drone.base = base
	drone.partida = partida
	add_child(drone)
	hud_jogo = HudJogo.new()
	hud_jogo.jogo = self
	tela.add_child(hud_jogo)
	drone.montar_painel(tela)
	_sirene = AudioStreamPlayer.new()
	_sirene.stream = Som.stream("sirene")
	_sirene.volume_db = -4.0
	add_child(_sirene)
	partida.mudou.connect(_ao_mudar)
	partida.acabou.connect(_ao_acabar)
	base.modulo_caiu.connect(func() -> void: partida.perder("O módulo caiu."))
	base.noticia.connect(hud_jogo.noticia)
	partida.comecar_calma()
	if _bateria:
		var t := TesteJogo.new()
		add_child(t)
		t.rodar(self)
	elif fotografar:
		var t := TesteJogo.new()
		add_child(t)
		t.fotografar(self)
	elif not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		hud_jogo.noticia("o módulo pousou", "construa antes da primeira sirene: {drone} abre a visão do drone".format({"drone": "Create" if Botoes.controle else "M"}))


## O chão é o relevo do `TerrenoTeste` (o Terrain3D vem depois, com a câmera). O robô sai pela porta do módulo,
## de costas para ele (o módulo fica no meio do mapa; a porta, ao sul).
func _chao() -> void:
	mapa = Mapa.new()
	mapa.name = "Mapa"
	mapa.funcao_altura = TerrenoTeste.altura
	mapa.spawn = Vector3(0.0, TerrenoTeste.altura(0.0, 7.0) + 0.1, 7.0)
	mapa.spawn_yaw = PI  # olhando para +Z, para fora da porta
	add_child(mapa)


func _montar_enxame() -> void:
	enxame = EnxameNo.new()
	enxame.name = "Enxame"
	add_child(enxame)
	var passo := 2.0
	var n := int(TerrenoTeste.LADO / passo)
	if not enxame.montar(Vector2(TerrenoTeste.ORIGEM, TerrenoTeste.ORIGEM), passo, n, n, TerrenoTeste.altura):
		return
	enxame.robo = armadura
	EnxameNo.atual = enxame
	enxame.sim.definir_raio_robo(0.45)  # o robô de 1,2 m tem uns 0,9 m de largura


# ---------------------------------------------------------------- o laço

func _process(delta: float) -> void:
	if partida == null or enxame == null:
		return
	enxame.presas.assign(base.coletores)
	_vida_do_robo(delta)
	if partida.fase == Partida.Fase.AVISO and not _sirene_meio and partida.tempo <= partida.aviso_total() * 0.4:
		_sirene_meio = true
		_tocar_sirene()


## As mordidas tiram vida do robô; depois de `SARA_ESPERA` sem mordida, ele sara devagar. Sem vida, cai: o
## módulo imprime um corpo novo por `CORPO_CUSTO` de metal em `CORPO_TEMPO` (doc §16), ou a partida acaba.
func _vida_do_robo(delta: float) -> void:
	var dano := enxame.dano_robo
	enxame.dano_robo = 0.0
	if morto:
		if partida.fase != Partida.Fase.FIM:
			morto_t -= delta
			if morto_t <= 0.0:
				_corpo_novo()
		return
	if dano > 0.0:
		vida -= dano
		_sem_mordida = 0.0
		hud_jogo.mordida(dano)
	if vida <= 0.0:
		_cair()
		return
	_sem_mordida += delta
	if _sem_mordida > Num.SARA_ESPERA:
		vida = minf(Num.ROBO_VIDA, vida + Num.ROBO_SARA * delta)


func _cair() -> void:
	vida = 0.0
	morto = true
	mortes += 1
	drone.fechar()
	armadura.morrer()
	enxame.soltar_grudados()
	enxame.robo_ativo = false
	if not partida.gastar(Num.CORPO_CUSTO):
		partida.perder("O robô caiu e não havia metal para um corpo novo.")
		return
	morto_t = Num.CORPO_TEMPO
	hud_jogo.noticia("corpo destruído", "o módulo imprime outro: %d de metal" % Num.CORPO_CUSTO)


func _corpo_novo() -> void:
	morto = false
	vida = Num.ROBO_VIDA
	_sem_mordida = 0.0
	var p := base.porta_modulo() + Vector3(0, 0.1, 0)
	armadura.reviver(p, PI)
	camera.yaw = PI
	enxame.robo_ativo = true
	hud_jogo.noticia("corpo novo", "saiu pela porta do módulo")


func _tocar_sirene() -> void:
	if _sirene and _sirene.stream:
		_sirene.play()


# ---------------------------------------------------------------- as fases

func _ao_mudar(fase: int) -> void:
	Espera.ligada = _espera_ok and fase == Partida.Fase.CALMA
	match fase:
		Partida.Fase.CALMA:
			# o começo de cada calma é o ponto de volta da derrota (doc §16; sem save em disco na Etapa 1)
			_retrato = {"base": base.retrato(), "partida": partida.retrato()}
			if partida.ciclo > 0 and partida.horda_total > 0:
				hud_jogo.noticia("a horda %d acabou" % partida.ciclo, "%d insetos mortos" % partida.horda_mortos)
		Partida.Fase.AVISO:
			_sirene_meio = false
			_tocar_sirene()
			hud.avisar("SIRENE", "a horda vem do %s" % partida.nome_lado())
			if base.recolher_na_sirene:
				for c in base.coletores_fora():
					c.recolher()
		Partida.Fase.HORDA:
			for c in base.coletores_fora():
				c.recolher()


func _ao_acabar(motivo: String) -> void:
	drone.fechar()
	Som.toque3d(self, "sinal_perdido", camera.cam.global_position, -6.0, 20.0, 200.0)
	if not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("JOGO: partida perdida no ciclo %d: %s" % [partida.ciclo, motivo])


## Volta ao começo da última calma: os prédios, o metal, os coletores e o sorteio dos lados como eram.
func tentar_de_novo() -> void:
	if _retrato.is_empty():
		return
	tentativas += 1
	drone.fechar()
	enxame.sim.limpar()
	enxame.dano_robo = 0.0
	base.restaurar(_retrato["base"])
	partida.restaurar(_retrato["partida"])  # chama a calma: guarda o retrato de novo
	morto = true
	morto_t = 0.0
	_corpo_novo()
	if not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if partida == null:
		return
	if partida.fase == Partida.Fase.FIM:
		if event.is_action_pressed("pular") or event.is_action_pressed("ui_accept"):
			tentar_de_novo()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("medidor"):
		HudTeste.canto = not HudTeste.canto
	if event.is_action_pressed("drone") and not drone.ativa and not morto:
		drone.abrir()
		get_viewport().set_input_as_handled()
		return
	if _sem_janela or _bateria:
		return
	_prender_mouse(event)
