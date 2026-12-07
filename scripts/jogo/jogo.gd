class_name Jogo
extends CenaRobo
## O jogo da sonda (docs/GDD.md; relatório §149 em diante): o planeta, o enxame em C++, a base quieta no meio do mapa
## e a `ModoSonda`, que é o jogo. Vem da descida (Novo jogo, no menu) ou direto:
##
##   godot --path . -- --sonda [--bioma=<nome>] [--semente=N]   joga num planeta sorteado (ou nesse)
##   godot --path . -- --sonda --hora=0.8 [--dia-rapido]         começa de noite (relatório §161)
##   godot --path . -- --foto-sonda [--armas|--noite]            o bot da sonda (`FotoSonda`): tools/capturas/sonda/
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
var tropa: Tropa
## As máquinas (doc §71): null até serem criadas (`_criar_maquina`); a sonda é o andador.
var pilotagem: Pilotagem  # o andador pesado, estacionado ao lado do módulo e pilotável (doc §50)
var cerco: Pilotagem  # o tanque de cerco, na vaga do outro lado do módulo (doc §61)
var leve: Pilotagem  # o leve aracnídeo, na vaga ao norte do módulo (doc §69)
var caca: Pilotagem  # o caça C1, na vaga a nordeste (doc §80)
var hangar: Hangar  # os guindastes do módulo sobre as duas vagas (doc §66)
var paisagem: Paisagem
var pausa: Pausa
var sons_jogo: SonsJogo  # a música, o enxame em volta e as mordidas (doc §48)
var ambiente: Ambiente  # o som do planeta, que se cala antes da horda (doc §115)
## O modo de teste com tudo liberado (pedido dele, 2026-12-07: "coloca todas as construções, veículos e tropa liberado
## pra eu testar"):
## - todos os projetos da pesquisa contam como abertos: os prédios (com os que os marcos trazem), as armas da Forja,
##   as linhas do cilindro e a tropa (o Comando sobe o teto para 16);
## - as máquinas saem da fila: o leve, o andador, o cerco e o caça ficam à venda desde o começo, na carta Máquina;
## - o metal e a biomassa nunca ficam abaixo de `TESTE_METAL` e `TESTE_BIO`.
## Nada disso entra no save: é só o `Pesquisa.aberto`, a fila e o piso dos recursos olhando a chave. Liga com o
## arquivo `TUDO_LIBERADO` (o PC, aberto pela Steam) ou com `--tudo-liberado`; nunca nas baterias, nas fotos e nas
## provas. Na sonda, a mesma chave liga `ModoSonda.teste`: a experiência nunca fica abaixo de `ModoSonda.TESTE_XP`
## (relatório §156, pedido dele para jogar as armas no Mac).
const TUDO_LIBERADO := "user://tudo_liberado"
const TESTE_METAL := 1500
const TESTE_BIO := 300
static var tudo_liberado := false
var _espera_ok := true
var sonda_no: ModoSonda
## A montagem em etapas (doc §87): vindo da descida, o `_ready` solta um quadro antes de cada parte pesada, com o
## jogo parado (`PROCESS_MODE_DISABLED`, posto pela descida), e a cortina do pouso mostra o andamento (`etapa`). Aberto
## direto (as baterias, as fotos, a prova de carga), monta tudo de uma vez, como antes.
signal etapa(nome: String, parte: float)
signal montado
var em_etapas := false
var pronto := false
# quanto cada parte da montagem levou (doc §87): vai para a saída e para a prova do pouso
var _montagem: Array[String] = []
var _montagem_t := 0
var _montagem_soma := 0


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
	var args := OS.get_cmdline_user_args()
	var fotografar := "--foto-sonda" in args
	_espera_ok = not fotografar
	ModoSonda.ligada = true
	var pede_teste := "--tudo-liberado" in args or FileAccess.file_exists(TUDO_LIBERADO)
	ModoSonda.teste = _espera_ok and pede_teste
	_montagem_t = Time.get_ticks_usec()
	_escolher_mundo(args)
	_preparar(_espera_ok)
	_marcar("preparar")
	_comeco_do_robo()
	_ambiente()
	_chao()
	_montar_robo()
	_marcar("robô")
	HudTeste.canto = false  # o fps e o estado do robô só com o F3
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
	partida.rapido = "--rapido" in args
	add_child(partida)
	partida.sonda = true
	base = Base.new()
	base.name = "Base"
	add_child(base)
	base.montar(enxame.sim, partida, TerrenoTeste.altura_rapida)
	_fechar_serra()
	_marcar("base")
	tropa = Tropa.new()
	tropa.name = "Tropa"
	add_child(tropa)
	tropa.montar(self, base)
	_marcar("tropa")
	partida.centro = base.modulo.centro()
	planeta = Planeta.new()
	planeta.name = "Planeta"
	add_child(planeta)
	planeta.robo = armadura
	planeta.montar(TerrenoTeste.altura, TerrenoTeste.mundo())
	_marcar("planeta")
	ninhos = Ninhos.new()
	ninhos.name = "Ninhos"
	add_child(ninhos)
	ninhos.montar(TerrenoTeste.mundo(), enxame.sim if enxame else null, partida, base)
	partida.ninhos = ninhos
	_marcar("ninhos")
	escaner = Escaner.new()
	escaner.name = "Escaner"
	escaner.jogo = self
	add_child(escaner)
	hud_jogo = HudJogo.new()
	hud_jogo.jogo = self
	tela.add_child(hud_jogo)
	hangar = Hangar.new()
	hangar.name = "Hangar"
	add_child(hangar)
	hangar.montar(self)
	_marcar("hangar")
	sons_jogo = SonsJogo.new()
	sons_jogo.name = "SonsJogo"
	add_child(sons_jogo)
	sons_jogo.montar(partida, enxame)
	ambiente = Ambiente.new()
	ambiente.name = "Ambiente"
	add_child(ambiente)
	ambiente.ouvinte = onde_ouve
	var mundo_a := Mundo.atual
	ambiente.montar(partida, mundo_a.bioma if mundo_a else "padrao", base.modulo.centro(), mundo_a.semente if mundo_a else 7,
			func(x: float, z: float) -> float: return base.altura(x, z))
	_marcar("sons")
	partida.acabou.connect(_ao_acabar)
	base.modulo_caiu.connect(func() -> void: partida.perder("O módulo caiu."))
	base.noticia.connect(hud_jogo.noticia)
	tropa.noticia.connect(hud_jogo.noticia)
	# o estágio 3 (doc §76): o túnel do escavador e o estouro da vespa
	if enxame and enxame.tuneis:
		enxame.tuneis.sensor = base.sensor_ouve
		enxame.tuneis.robo = armadura
		enxame.tuneis.no_drone = func() -> bool: return false
		enxame.tuneis.novo.connect(func(id: int, saida: Vector3, visto: bool) -> void:
			if visto:
				_tunel_ouvido(saida, enxame.tuneis.falta(id)))
		enxame.tuneis.revelado.connect(func(_id: int, saida: Vector3, falta: float) -> void: _tunel_ouvido(saida, falta))
		enxame.tuneis.estufou.connect(func(_id: int, saida: Vector3, visto: bool) -> void:
			if visto:
				hud_jogo.noticia("o túnel vai abrir", "%s, em %d s" % [_perto_de(saida), roundi(Num.TUNEL_AVISO)])
			else:
				hud.avisar("O CHÃO TREME", "um escavador vai sair dentro da base: procure o monte de terra"))
		enxame.tuneis.abriu.connect(func(_id: int, saida: Vector3, _visto: bool) -> void:
			hud.avisar("TÚNEL ABERTO", "o escavador saiu %s" % _perto_de(saida)))
		enxame.estourou.connect(_ao_estourar)
	ninhos.caiu.connect(_ao_cair_ninho)
	ninhos.voltou.connect(func(k: int) -> void:
		hud_jogo.noticia("um ninho cresceu de novo", "ao %s da base" % partida.nome_lado(partida.angulo_ninho(k))))
	partida.comecar_calma()
	paisagem = Paisagem.new()
	paisagem.name = "Paisagem"
	add_child(paisagem)
	_marcar("sinais")
	await _etapa("as plantas e as pedras", 0.76)
	paisagem.montar(TerrenoTeste.mundo(), camera.cam, enxame.sim if enxame else null, base)
	_marcar("paisagem")
	print("JOGO: montado em %d ms (%s)" % [_montagem_soma / 1000, ", ".join(_montagem)])
	pausa = Pausa.new()
	pausa.jogo = self
	add_child(pausa)
	sonda_no = ModoSonda.new()
	sonda_no.name = "ModoSonda"
	add_child(sonda_no)
	sonda_no.comecar(self)
	if "--foto-sonda" in args:
		var fso := FotoSonda.new()
		add_child(fso)
		fso.fotografar(self)
	elif not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		hud_jogo.noticia("a sonda pousou em %s" % TerrenoTeste.mundo().nome, "ande até um farol e solte o drone perto do lugar")
	if em_etapas:
		process_mode = Node.PROCESS_MODE_INHERIT
		etapa.emit("", 1.0)
	pronto = true
	montado.emit()


## O planeta da partida: o que o menu sorteou (vindo da descida), o de `--bioma=` (e `--semente=`) ou um sorteado,
## outro que o da última partida. A sonda ainda não grava (relatório §162).
func _escolher_mundo(args: PackedStringArray) -> void:
	var b := ""
	var sem := -1
	for a in args:
		if a.begins_with("--bioma="):
			b = a.get_slice("=", 1)
		elif a.begins_with("--semente="):
			sem = int(a.get_slice("=", 1))
	if b != "":
		Mundo.atual = Mundo.novo(sem if sem >= 0 else randi() & 0x7fffffff, b)
	elif Mundo.atual == null:
		Mundo.atual = Mundo.sortear(ModoSonda.ultimo_bioma)


## O robô do começo da partida (doc §6.2 e §6.3): a pistola e a rajada na roda (dois encaixes), três granadas no
## ombro, a espada, e nenhuma linha do cilindro. A cena de teste da Etapa 0 liga tudo; aqui não.
func _comeco_do_robo() -> void:
	Arsenal.zerar()
	Arsenal.tudo = false
	Arsenal.usar_roda = true
	Arsenal.fabricados = ["rajada", "granadas"]
	Arsenal.roda = ["pistola", "rajada"]
	Arsenal.granadas = 3
	Arsenal.modo = "pistola"
	Melhorias.tudo = false
	Montagem.zerar()


## O chão é o relevo do `TerrenoTeste` (o Terrain3D vem depois, com a câmera). O robô sai pela porta do módulo,
## de costas para ele (o módulo fica no meio do mapa; a porta, ao sul).
func _chao() -> void:
	mapa = Mapa.new()
	mapa.name = "Mapa"
	mapa.funcao_altura = TerrenoTeste.altura
	if TerrenoTeste.mundo().agua_nivel > -INF and not TerrenoTeste.mundo().lagos_de_gelo:
		mapa.funcao_agua = TerrenoTeste.mundo().agua
	mapa.spawn = Vector3(0.0, TerrenoTeste.altura(0.0, 7.0) + 0.1, 7.0)
	mapa.spawn_yaw = PI  # olhando para +Z, para fora da porta
	add_child(mapa)


func _montar_enxame() -> void:
	enxame = EnxameNo.new()
	enxame.name = "Enxame"
	add_child(enxame)
	var passo := 2.0
	var n := int(Base.LADO / passo)
	if not enxame.montar(Vector2(Base.ORIGEM, Base.ORIGEM), passo, n, n, TerrenoTeste.altura_rapida):
		return
	enxame.robo = armadura
	EnxameNo.atual = enxame
	enxame.sim.definir_raio_robo(0.45)  # o robô de 1,2 m tem uns 0,9 m de largura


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
				fora = sqrt(x * x + z * z) > minf(m.raio_serra(x, z) + 2.0, Num.TERRITORIO)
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
	presas.append_array(tropa.soldados)
	for m in maquinas():
		if m.andador.presa_ativa:
			presas.append(m.andador)  # pilotada, a máquina é a presa (o robô fica escondido dentro dela)
	enxame.presas = presas


## Onde está quem joga: a sonda (a máquina pilotada) ou o robô escondido nela (o som do planeta, doc §115).
func onde_ouve() -> Vector3:
	var p: Pilotagem = pilotada()
	if p:
		return p.andador.global_position
	return armadura.global_position if armadura else Vector3.INF


# ---------------------------------------------------------------- os sinais

## O sensor sísmico ouviu um escavador cavando (doc §76): onde ele vai sair e em quanto tempo.
func _tunel_ouvido(saida: Vector3, falta: float) -> void:
	hud.avisar("TÚNEL", "o sensor ouviu um escavador cavando: sai %s em %d s" % [_perto_de(saida), maxi(1, roundi(falta))])


## "perto da torre", pelo prédio mais perto de `p` (sem contar o muro), ou "dentro da base".
func _perto_de(p: Vector3) -> String:
	var melhor: Predio = null
	var d_min := 18.0
	for q in base.predios:
		if not is_instance_valid(q) or q.caido or not Num.NOMES_COM_ARTIGO.has(q.tipo):
			continue
		var d := Vector2(q.global_position.x - p.x, q.global_position.z - p.z).length()
		if d < d_min:
			d_min = d
			melhor = q
	if melhor == null:
		return "dentro da base"
	return "perto " + Partida.com_de(String(Num.NOMES_COM_ARTIGO[melhor.tipo]))


## A vespa-bomba estourou (doc §76): perto, a câmera treme (ela segue o robô escondido na sonda).
func _ao_estourar(p: Vector3) -> void:
	if armadura and is_instance_valid(armadura):
		armadura.tremor = maxf(armadura.tremor, clampf(1.2 - armadura.global_position.distance_to(p) * 0.05, 0.0, 0.8))


## Um ninho caiu (doc §37).
func _ao_cair_ninho(k: int) -> void:
	var p := ninhos.pos(k)
	var c := base.modulo.centro()
	hud.avisar("NINHO DESTRUÍDO", "o do %s da base" % partida.nome_lado(atan2(p.z - c.z, p.x - c.x)))


## A partida acabou (`Partida.perder`: o drone escaneador ou o módulo caiu): o som do sinal perdido e a tela do fim.
func _ao_acabar(motivo: String) -> void:
	Som.toque3d(self, "sinal_perdido", camera.cam.global_position, -6.0, 20.0, 200.0)
	if not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("JOGO: partida perdida: %s" % motivo)


## A partida perdida recomeça em outro planeta (relatório §149).
func tentar_de_novo() -> void:
	ModoSonda.ultimo_bioma = TerrenoTeste.mundo().bioma
	Mundo.atual = null
	get_tree().reload_current_scene()


## A máquina do `tipo` ("leve", "andador", "cerco" ou "caca"), ou null se ainda não foi comprada.
func maquina(t: String) -> Pilotagem:
	match t:
		"leve":
			return leve
		"cerco":
			return cerco
		"andador":
			return pilotagem
		"caca":
			return caca
	return null


func _criar_maquina(t: String, obra := 1.0) -> Pilotagem:
	var m := Pilotagem.new()
	m.name = {"andador": "Pilotagem", "cerco": "PilotagemCerco", "leve": "PilotagemLeve", "caca": "PilotagemCaca"}[t]
	add_child(m)
	m.montar(self, t)
	m.obra = obra
	m._mostrar_obra()
	match t:
		"leve":
			leve = m
		"cerco":
			cerco = m
		"caca":
			caca = m
		_:
			pilotagem = m
	base.maquinas = maquinas()
	return m


## As máquinas pilotáveis, na ordem de compra (doc §68): o leve, o andador (o médio) e o cerco; depois os veículos
## (doc §80): o caça.
func maquinas() -> Array[Pilotagem]:
	var l: Array[Pilotagem] = []
	for m in [leve, pilotagem, cerco, caca]:
		if m != null:
			l.append(m)
	return l


## A máquina com o robô dentro (entrando, pilotando ou saindo), ou null.
func pilotada() -> Pilotagem:
	for m in maquinas():
		if m.dentro():
			return m
	return null


## A máquina mais perto em que o robô pode entrar agora, ou null (a tela convida).
func maquina_perto() -> Pilotagem:
	var melhor: Pilotagem = null
	for m in maquinas():
		if m.pode_entrar() and (melhor == null or m.distancia_robo() < melhor.distancia_robo()):
			melhor = m
	return melhor


## O robô está numa máquina (entrando, pilotando ou saindo)?
func pilotando() -> bool:
	return pilotada() != null


## △ / E com as máquinas: sai da pilotada, ou entra na mais perto. Devolve se fez alguma coisa.
func _agir_maquina() -> bool:
	var m := pilotada()
	if m == null:
		m = maquina_perto()
	return m != null and m.agir()


## A ordem rápida, a pé (doc §41): seguir o robô, ou segurar onde ele está.
func ordem_rapida(o: int) -> void:
	var n := tropa.vivos().size()
	if n == 0:
		hud_jogo.noticia("sem tropa", "a fábrica de combate faz os robôs (△ / E perto dela)" if Botoes.controle else "a fábrica de combate faz os robôs (E perto dela)")
		return
	var onde := armadura.global_position
	onde.y = base.altura(onde.x, onde.z)
	tropa.mandar(o, onde)
	Som.toque3d(self, "marcar", armadura.global_position, -8.0)
	hud_jogo.noticia("tropa: " + ("segue o robô" if o == Tropa.Ordem.SEGUIR else "segura aqui"), "%d robô%s" % [n, "" if n == 1 else "s"])


## Pela pausa: de volta ao menu na órbita.
func voltar_a_orbita() -> void:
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


func _unhandled_input(event: InputEvent) -> void:
	if partida == null:
		return
	if event.is_action_pressed("menu") and not _sem_janela:
		pausa.abrir()
		get_viewport().set_input_as_handled()
		return
	if partida.fase == Partida.Fase.FIM:
		if event.is_action_pressed("pular") or event.is_action_pressed("ui_accept"):
			tentar_de_novo()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("medidor"):
		HudTeste.canto = not HudTeste.canto
	# o △ e o botão da vista do drone são da sonda (relatório §149); a pausa e o F3 ficam aqui
	if sonda_no and sonda_no.entrada(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("agir") or event.is_action_pressed("drone"):
		get_viewport().set_input_as_handled()
	if not _sem_janela:
		_prender_mouse(event)
