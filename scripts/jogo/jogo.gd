class_name Jogo
extends CenaRobo
## O jogo (Etapas 1 e 2, doc §22): o robô na base, o módulo, os prédios, os coletores, o enxame em C++ e o ciclo
## calma → aviso → horda → rescaldo. Na Etapa 2: a rede de energia, a biomassa, os dados (o escâner e os lugares
## do `Planeta`), os relatórios e os projetos na antena, o estágio 2, o cilindro de montagem e a Forja (o
## `Terminal`). A partida acaba quando o módulo cai, ou quando o robô cai sem metal para um corpo novo; aí dá
## para tentar de novo do começo da última calma (guardada na memória, sem save).
##
##   godot --path .                               joga (teclado e mouse ou DualSense; Esc solta o mouse)
##   godot --path . -- --rapido                   calmas e avisos curtos (45/35 s e 20 s)
##   godot --headless --path . -- --teste-jogo    bateria de 5 ciclos com uma base pronta (`TesteJogo`): "JOGO OK"
##   godot --path . -- --foto-jogo                a horda no muro e a visão do drone: tools/capturas/jogo_*.png
##   godot --headless --path . -- --teste-etapa2  bateria da Etapa 2 (`TesteEtapa2`): "ETAPA2 OK"
##   godot --headless --path . -- --teste-tropa   bateria da Etapa 3, a tropa (`TesteTropa`): "TROPA OK"
##   godot --path . -- --foto-etapa3               fotos da Etapa 3 (`TesteTropa.fotografar`): etapa3_*.png
##   godot --path . -- --foto-etapa2              os prédios novos, o cilindro por dentro e as armas: etapa2_*.png
##   godot --path . -- --foto-mundo --bioma=gelo  quatro vistas do planeta (`FotoMundo`): mundo_<bioma>_*.png
##   godot --path . -- --foto-base                os prédios, as jazidas e os coletores de perto (`FotoBase`): base_*.png
##   godot --path . -- --foto-ninhos              os ninhos de perto, acordados e caídos (`FotoNinhos`): ninho_*.png
##   godot --path . -- --foto-armadura            os rascunhos do andador pesado (`FotoArmadura`): armadura_*.png
##   godot --path . -- --foto-armadura --novas    os rascunhos do assalto e do cerco (doc §54): mechas_*.png
##   godot --path . -- --foto-armadura --seis     o andador e o cerco de seis patas (doc §57): seis_*.png
##   godot --headless --path . -- --teste-andador o andar do andador pesado (`TesteAndador`): "ANDADOR OK"
##   godot --path . -- --foto-andador             a passada do andador (`TesteAndador.fotografar`): andador_*.png
##   godot --path . --write-movie q.png -- --video-andador   o andador andando, quadro a quadro (`TesteAndador.filmar`)
##   godot --path . -- --foto-pilotado            o andador pilotado, atirando e ejetando (doc §50): pilotado_*.png
##   godot --headless --path . -- --sonda-horda --bioma=… --semente=…   quem para atrás da horda (lista da §53.4)
##   godot --path . -- --prova-carga [--bioma=…]   a prova de carga, com janela e sem vsync (doc §83)
##   godot --path . -- --foto-cerco               o cerco pilotado: canhão, ancorado e morteiros (doc §61): cerco_*.png
##   godot --path . -- --foto-hangar              os guindastes, a sucata e o drone soldando (doc §66): hangar_*.png
##   godot --path . -- --foto-telas               todas as telas e o HUD (doc §134, `FotoTelas`): telas/NN_*.png
##   godot --path . -- --foto-robo                o nosso robô de todos os lados (doc §135, `FotoRobo`): robo/NN_*.png
##   godot --path . --write-movie q.png --fixed-fps 30 -- --filme-robo   o robô andando, correndo e pulando (doc §141)
##   godot --path . -- --foto-missao              a missão da defesa do posto (relatório §147, `FotoMissao`): missao/NN_*.png
##   godot --path . -- --foto-tropa               os cinco robôs da tropa em fila e de perto (`FotoTropa`): tropa_*.png
##   godot --headless --path . -- --teste-posto   os anéis e o posto avançado (doc §72, `TestePosto`): "POSTO OK"
##   godot --path . -- --foto-posto               o posto de perto, os coletores nele e a visão do drone: posto_*.png
##   godot --headless --path . -- --teste-caca    os caçadores atrás do posto (doc §73, `TesteCaca`): "CACA OK"
##   godot --path . -- --foto-caca                os caçadores esperando e atacando o posto, e a tela: caca_*.png
##   godot --headless --path . -- --teste-veiculos  o caça na partida (doc §80, §82, `TesteVeiculos`): "VEICULOS OK"
##   godot --path . -- --foto-veiculos            as vagas, o caça pilotado e a carta Máquina: veiculos_*.png
##   godot --headless --path . -- --teste-estagio3  o marco 2 e as três espécies do estágio 3 (doc §76): "ESTAGIO3 OK"
##   godot --path . -- --foto-estagio3            o túnel, a vespa, a antiaérea, a matriz e a tela: estagio3_*.png
##   godot --headless --path . -- --teste-estagio4  o marco 3, as elites e a torre pesada (doc §78): "ESTAGIO4 OK"
##   godot --path . -- --foto-estagio4            a torre pesada, a granada, o estouro, as elites e o menu: estagio4_*.png
##   godot --path . -- --bioma=<nome> [--semente=N]  joga num planeta (deserto, floresta, alagado, gelo)
## As opções da cena de teste da Etapa 0 (--teste, --medir, --foto, --teste-robo, --caixas, --horda=) passam
## para ela (`teste.tscn`).

const PARA_TESTE := ["--teste", "--medir", "--foto", "--teste-robo", "--caixas"]

var enxame: EnxameNo
var partida: Partida
var base: Base
var drone: VistaDrone
var hud_jogo: HudJogo
var planeta: Planeta
var ninhos: Ninhos
var escaner: Escaner
var estudo: Estudo  # estudar um lugar de pesquisa de perto, com o △ / E (doc §51)
var terminal: Terminal
var tropa: Tropa
## As máquinas (doc §71): null até serem compradas. A carta Máquina da visão do drone paga, e o drone as constrói
## na vaga (`comprar_maquina`). Os testes e as fotos ganham as três prontas (`dar_maquinas`).
var pilotagem: Pilotagem  # o andador pesado, estacionado ao lado do módulo e pilotável (doc §50)
var cerco: Pilotagem  # o tanque de cerco, na vaga do outro lado do módulo (doc §61)
var leve: Pilotagem  # o leve aracnídeo, na vaga ao norte do módulo (doc §69)
var caca: Pilotagem  # o caça C1, na vaga a nordeste (doc §80)
var hangar: Hangar  # os guindastes do módulo sobre as duas vagas (doc §66)
var perto_uso: Predio  # o prédio que o triângulo / E usaria agora (a tela convida)
var repondo := ""  # o lançador que o módulo está enchendo agora ("" nenhum; a tela mostra, doc §52)
var repondo_sem_metal := false
var repondo_reserva := false  # parou para não gastar o metal de um corpo novo (doc §16)
var repor_municao := true  # as baterias que contam o metal desligam
var repostos := 0  # testes: quantas unidades o módulo repôs
var maquinas_compradas := 0  # testes: as máquinas pagas na partida (doc §71)
var municao_gasta := 0  # testes: o metal que a munição pelo módulo custou
var repondo_de := "o módulo"  # quem repõe: o módulo ou um posto avançado (doc §72)
var _municao_t := 0.0
var ordens := OrdensNave.new()  # a lista de pouso, no canto da tela (doc §97)
var _ordens_t := 0.0
var alertas := Alertas.new()  # o trilho de alertas (doc §102)
var _alertas_t := 0.0
var renda := Renda.new()  # o que entrou no último minuto, para a tela (doc §101)
var mapa_planeta := MapaPlaneta.new()  # o que o robô já viu, a marca e as últimas hordas (doc §108)
var dicas := Dicas.new()  # as dicas da primeira vez e as espécies novas (doc §98)
var pergunta_conserto := 0.0  # s que faltam da pergunta "mandar o drone consertar?" depois da horda (doc §51)
var vida := Num.ROBO_VIDA
var blindagem := 0.0
var _sem_dano := 0.0  # para a blindagem voltar
var acido_total := 0.0  # testes: o dano de ácido que o robô levou
var morto := false
var morto_t := 0.0  # quanto falta para o corpo novo
var mortes := 0  # testes
var tentativas := 0  # testes: quantas vezes voltou da derrota
var _sem_mordida := 0.0
var _retrato := {}
var _salvo := {}  # o save lido no começo (Continuar), até a partida voltar a ele
var de_volta := false  # a partida veio do Continuar (doc §119): entra pela `EntradaVolta`, não pelo pouso
var entrada_feita := false  # testes: a entrada de quem volta terminou
var tempo_jogo := 0.0  # segundos jogados nesta partida (vai para o save)
var _gravado_t := 0.0  # segundos de calma desde o último save (doc §89)
var paisagem: Paisagem
var regra: RegraPlaneta
var pausa: Pausa
var _aviso_serra_t := -100.0
var _sirene: AudioStreamPlayer
var _sirene_meio := false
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
var _bateria := false
## A missão da defesa do posto (relatório §147): o menu (Missão) ou `--missao`. O jogo grande fica como está.
var missao := false
var missao_no: Missao
## O jogo da sonda (docs/PLANO-SONDA.md, relatório §149): o menu (Sonda) ou `--sonda`. A sonda é o andador, pilotado
## desde o começo; a base fica quieta; os lugares chamam a horda.
var sonda := false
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
	for a in args:
		if a in PARA_TESTE or a.begins_with("--horda="):
			get_tree().change_scene_to_file.call_deferred("res://scenes/teste.tscn")
			return
	_bateria = "--teste-jogo" in args or "--teste-etapa2" in args or "--teste-tropa" in args or "--teste-andador" in args or "--sonda-horda" in args or "--teste-posto" in args or "--teste-caca" in args or "--teste-estagio3" in args or "--teste-estagio4" in args or "--teste-veiculos" in args
	var fotografar := "--foto-jogo" in args or "--foto-etapa2" in args or "--foto-mundo" in args or "--foto-base" in args or "--foto-ninhos" in args or "--foto-tropa" in args or "--foto-etapa3" in args or "--foto-armadura" in args or "--foto-andador" in args or "--video-andador" in args or "--foto-pilotado" in args or "--foto-cerco" in args or "--foto-hangar" in args or "--foto-posto" in args or "--foto-caca" in args or "--foto-estagio3" in args or "--foto-estagio4" in args or "--foto-veiculos" in args or "--foto-telas" in args or "--foto-robo" in args or "--filme-robo" in args or "--foto-missao" in args or "--foto-sonda" in args
	var carga := "--prova-carga" in args or ProvaCarga.pedida  # a prova de carga (doc §83): a cena inteira, com janela
	_espera_ok = not (_bateria or fotografar or carga)
	missao = "--missao" in args or "--foto-missao" in args or Missao.ligada
	Missao.ligada = missao
	sonda = not missao and ("--sonda" in args or "--foto-sonda" in args or ModoSonda.ligada)
	ModoSonda.ligada = sonda
	var pede_teste := "--tudo-liberado" in args or FileAccess.file_exists(TUDO_LIBERADO)
	tudo_liberado = _espera_ok and not sonda and (pede_teste or missao)
	ModoSonda.teste = _espera_ok and sonda and pede_teste
	_montagem_t = Time.get_ticks_usec()
	_escolher_mundo(args, _bateria or fotografar or carga)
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
	if not _bateria:
		Longe.montar(self, TerrenoTeste.mundo())  # a paisagem atrás da serra (doc §31)
	_marcar("longe")
	_montar_enxame()
	_marcar("enxame")
	await _etapa("a base", 0.48)
	partida = Partida.new()
	partida.name = "Partida"
	partida.sim = enxame.sim if enxame else null
	partida.rapido = _bateria or "--rapido" in args
	add_child(partida)
	partida.missao = missao
	partida.sonda = sonda
	base = Base.new()
	base.name = "Base"
	base.missao = missao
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
	estudo = Estudo.new()
	estudo.name = "Estudo"
	estudo.jogo = self
	add_child(estudo)
	drone = VistaDrone.new()
	drone.name = "Drone"
	drone.jogo = self
	drone.base = base
	drone.partida = partida
	add_child(drone)
	hud_jogo = HudJogo.new()
	hud_jogo.jogo = self
	tela.add_child(hud_jogo)
	await _etapa("o painel do drone", 0.62)
	drone.montar_painel(tela)
	terminal = Terminal.new()
	terminal.name = "Terminal"
	terminal.jogo = self
	add_child(terminal)
	hangar = Hangar.new()
	hangar.name = "Hangar"
	add_child(hangar)
	_marcar("drone e painéis")
	hangar.montar(self)
	_marcar("hangar")
	_sirene = AudioStreamPlayer.new()
	_sirene.stream = Som.stream("sirene")
	_sirene.volume_db = -4.0
	_sirene.bus = Preferencias.bus_de("sirene")
	add_child(_sirene)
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
	partida.mudou.connect(_ao_mudar)
	partida.acabou.connect(_ao_acabar)
	base.modulo_caiu.connect(func() -> void: partida.perder("O módulo caiu."))
	base.noticia.connect(hud_jogo.noticia)
	tropa.noticia.connect(hud_jogo.noticia)
	partida.ganhou_dados.connect(func(n: int, de_onde: String) -> void: hud_jogo.noticia("+%d dados" % n, de_onde))
	partida.transmitiu.connect(_ao_transmitir)
	partida.estagio_subiu.connect(_ao_subir_estagio)
	partida.onda_mudou.connect(_ao_mudar_onda)
	partida.caca_mudou.connect(_ao_mudar_caca)
	# o estágio 3 (doc §76): o túnel do escavador e o estouro da vespa
	if enxame and enxame.tuneis:
		enxame.tuneis.sensor = base.sensor_ouve
		enxame.tuneis.robo = armadura
		enxame.tuneis.no_drone = func() -> bool: return drone != null and drone.ativa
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
	if not _salvo.is_empty():
		de_volta = true
		await _etapa("o jogo salvo", 0.72)
		_restaurar(_salvo["retrato"])
		tempo_jogo = float(_salvo.get("tempo", 0.0))
	_salvo = {}
	paisagem = Paisagem.new()
	paisagem.name = "Paisagem"
	add_child(paisagem)
	regra = RegraPlaneta.new()  # a regra do planeta (doc §125, a K2); na missão, nenhuma
	regra.name = "RegraPlaneta"
	regra.jogo = self
	if not missao and not sonda:
		add_child(regra)
	_marcar("sinais e save")
	await _etapa("as plantas e as pedras", 0.76)
	paisagem.montar(TerrenoTeste.mundo(), camera.cam, enxame.sim if enxame else null, base)
	_marcar("paisagem")
	ProvaPouso.nota("JOGO: montado em %d ms (%s)" % [_montagem_soma / 1000, ", ".join(_montagem)])
	pausa = Pausa.new()
	pausa.jogo = self
	add_child(pausa)
	if missao:
		missao_no = Missao.new()
		missao_no.name = "Missao"
		add_child(missao_no)
		missao_no.comecar(self)
	if sonda:
		sonda_no = ModoSonda.new()
		sonda_no.name = "ModoSonda"
		add_child(sonda_no)
		sonda_no.comecar(self)
	if "--foto-mundo" in args:
		var fm := FotoMundo.new()
		add_child(fm)
		fm.fotografar(self)
	elif "--foto-base" in args:
		var fb := FotoBase.new()
		add_child(fb)
		fb.fotografar(self)
	elif "--foto-ninhos" in args:
		var fn := FotoNinhos.new()
		add_child(fn)
		fn.fotografar(self)
	elif "--foto-tropa" in args:
		var ft := FotoTropa.new()
		add_child(ft)
		ft.fotografar(self)
	elif "--foto-armadura" in args:
		var fa := FotoArmadura.new()
		add_child(fa)
		if "--seis" in args:
			fa.fotografar_seis(self)  # o andador e o cerco de seis patas (doc §57)
		elif "--novas" in args:
			fa.fotografar_novas(self)  # o assalto e o cerco (doc §54)
		else:
			fa.fotografar(self)
	elif "--teste-andador" in args:
		var ta := TesteAndador.new()
		add_child(ta)
		ta.rodar(self)
	elif carga:
		var pc := ProvaCarga.new()
		pc.name = "ProvaCarga"
		add_child(pc)
		pc.rodar(self)
	elif "--sonda-horda" in args:
		var sh := SondaHorda.new()
		add_child(sh)
		sh.rodar(self)
	elif "--foto-andador" in args:
		dar_maquinas()  # as fotos querem as três prontas (doc §71)
		var fa2 := TesteAndador.new()
		add_child(fa2)
		fa2.fotografar(self)
	elif "--video-andador" in args:
		dar_maquinas()  # as fotos querem as três prontas (doc §71)
		var va := TesteAndador.new()
		add_child(va)
		va.filmar(self)
	elif "--foto-pilotado" in args:
		dar_maquinas()  # as fotos querem as três prontas (doc §71)
		var fp := TesteAndador.new()
		add_child(fp)
		fp.fotografar_pilotado(self)
	elif "--foto-cerco" in args:
		dar_maquinas()  # as fotos querem as três prontas (doc §71)
		var fc := TesteAndador.new()
		add_child(fc)
		fc.fotografar_cerco(self)
	elif "--foto-hangar" in args:
		dar_maquinas()  # as fotos querem as três prontas (doc §71)
		var fh := TesteAndador.new()
		add_child(fh)
		fh.fotografar_hangar(self)
	elif "--foto-etapa3" in args:
		var ft3 := TesteTropa.new()
		add_child(ft3)
		ft3.fotografar(self)
	elif "--teste-tropa" in args:
		var tt := TesteTropa.new()
		add_child(tt)
		tt.rodar(self)
	elif "--teste-posto" in args:
		var tp := TestePosto.new()
		add_child(tp)
		tp.rodar(self)
	elif "--foto-posto" in args:
		var fpo := TestePosto.new()
		add_child(fpo)
		fpo.fotografar(self)
	elif "--teste-veiculos" in args:
		var tv := TesteVeiculos.new()
		add_child(tv)
		tv.rodar(self)
	elif "--foto-veiculos" in args:
		var fv := TesteVeiculos.new()
		add_child(fv)
		fv.fotografar(self)
	elif "--teste-caca" in args:
		var tc := TesteCaca.new()
		add_child(tc)
		tc.rodar(self)
	elif "--foto-caca" in args:
		var fc := TesteCaca.new()
		add_child(fc)
		fc.fotografar(self)
	elif "--teste-estagio3" in args:
		var te3 := TesteEstagio3.new()
		add_child(te3)
		te3.rodar(self)
	elif "--foto-estagio3" in args:
		var fe3 := TesteEstagio3.new()
		add_child(fe3)
		fe3.fotografar(self)
	elif "--teste-estagio4" in args:
		var te4 := TesteEstagio4.new()
		add_child(te4)
		te4.rodar(self)
	elif "--foto-estagio4" in args:
		var fe4 := TesteEstagio4.new()
		add_child(fe4)
		fe4.fotografar(self)
	elif "--teste-etapa2" in args:
		var t2 := TesteEtapa2.new()
		add_child(t2)
		t2.rodar(self)
	elif "--foto-etapa2" in args:
		var t2 := TesteEtapa2.new()
		add_child(t2)
		t2.fotografar(self)
	elif "--foto-telas" in args:
		var ft := FotoTelas.new()
		add_child(ft)
		ft.fotografar(self)
	elif "--foto-robo" in args:
		var fr := FotoRobo.new()
		add_child(fr)
		fr.fotografar(self)
	elif "--filme-robo" in args:
		var fm := FotoRobo.new()
		add_child(fm)
		fm.filmar(self)
	elif "--foto-missao" in args:
		var fmi := FotoMissao.new()
		add_child(fmi)
		fmi.fotografar(self)
	elif "--foto-sonda" in args:
		var fso := FotoSonda.new()
		add_child(fso)
		fso.fotografar(self)
	elif _bateria:
		var t := TesteJogo.new()
		add_child(t)
		t.rodar(self)
	elif fotografar:
		var t := TesteJogo.new()
		add_child(t)
		t.fotografar(self)
	elif not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var m := TerrenoTeste.mundo()
		if sonda:
			hud_jogo.noticia("a sonda pousou em %s" % m.nome, "ande até um farol e solte o drone perto do lugar")
		elif not de_volta:  # quem volta tem o aviso da entrada dele
			hud_jogo.noticia("o módulo pousou em %s" % m.nome, "a nave mandou as ordens: no canto de cima, à direita")
			if RegraPlaneta.nome_de(m.bioma) != "":  # a regra do planeta (doc §125)
				hud_jogo.noticia("%s: %s" % [m.nome_bioma(), RegraPlaneta.nome_de(m.bioma)], RegraPlaneta.texto_de(m.bioma))
		if tudo_liberado:
			hud_jogo.noticia("modo de teste: tudo liberado", "prédios, máquinas e tropa sem pesquisa; metal e biomassa sempre sobrando")
	if de_volta and not (_bateria or fotografar):
		EntradaVolta.comecar(self)  # (doc §119, a J2)
	if em_etapas:
		process_mode = Node.PROCESS_MODE_INHERIT
		etapa.emit("", 1.0)
	pronto = true
	montado.emit()


## O planeta da partida (doc §30): o do save, o que o menu sorteou, o de `--bioma=` ou, nas baterias e fotos, o
## relevo de sempre. O save só grava fora delas.
func _escolher_mundo(args: PackedStringArray, teste: bool) -> void:
	# só grava o jogo que desceu da órbita: abrir direto (--direto, --bioma=) não mexe no save de verdade
	var da_orbita := Mundo.atual != null
	Salvo.ligado = da_orbita and not teste and not ("--sem-save" in args) and not ("--foto-orbita" in args)
	if missao:
		Salvo.ligado = false  # a missão não grava nem mexe no save do jogo grande
		Salvo.continuar = false
		Mundo.atual = Mundo.da_missao()
		return
	if sonda:
		# a sonda não grava (a P6 faz o arquivo da Terra) e cada partida é um planeta sorteado, outro que o da última
		Salvo.ligado = false
		Salvo.continuar = false
		var b := ""
		var sem := -1
		for a in args:
			if a.begins_with("--bioma="):
				b = a.get_slice("=", 1)
			elif a.begins_with("--semente="):
				sem = int(a.get_slice("=", 1))
		if b != "":
			Mundo.atual = Mundo.novo(sem if sem >= 0 else randi() & 0x7fffffff, b)
		else:
			Mundo.atual = Mundo.sortear(ModoSonda.ultimo_bioma)
		return
	var bioma := ""
	var semente := -1
	for a in args:
		if a.begins_with("--bioma="):
			bioma = a.get_slice("=", 1)
		elif a.begins_with("--semente="):
			semente = int(a.get_slice("=", 1))
	if Salvo.continuar:
		Salvo.continuar = false
		_salvo = Salvo.ler()
		if not _salvo.is_empty():
			# o menu já fez este planeta, do mesmo save: fica o mesmo objeto, com o relevo e a paisagem ao longe que a
			# descida calculou nas threads (doc §87). Um objeto novo fazia o `TerrenoTeste` e o `Longe` calcularem tudo
			# de novo debaixo da cortina (5,7 s no Mac).
			var r: Dictionary = _salvo["mundo"]
			var a := Mundo.atual
			if a == null or a.semente != int(r.get("semente", 7)) or a.bioma != String(r.get("bioma", "padrao")):
				Mundo.atual = Mundo.de_retrato(r)
			return
	if bioma != "":
		if semente < 0:
			semente = randi() & 0x7fffffff
		Mundo.atual = Mundo.novo(semente, bioma)
	elif teste or Mundo.atual == null:
		Mundo.atual = Mundo.padrao()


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
	vida = Montagem.vida_max()
	blindagem = Montagem.blindagem_max()


## Depois de uma instalação no cilindro: a vida e a blindagem sobem junto com o máximo, e o corpo veste as peças.
func aplicar_montagem() -> void:
	vida = minf(Montagem.vida_max(), vida + 25.0) if vida < Montagem.vida_max() else Montagem.vida_max()
	blindagem = Montagem.blindagem_max()
	if armadura and armadura.visual:
		armadura.visual.vestir_melhorias()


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
				if m.missao:
					fora = not m.aberto_na_missao(x, z)  # só o platô e o vale (relatório §147)
				else:
					fora = sqrt(x * x + z * z) > minf(m.raio_serra(x, z) + 2.0, Num.TERRITORIO)
			if fora and de < 0:
				de = i
			elif not fora and de >= 0:
				var x0 := o + de * passo + 0.01
				var x1 := o + i * passo - 0.01
				enxame.sim.bloquear(x0, z - passo * 0.49, x1, z + passo * 0.49, true)
				base.fechar_chao(x0, z - passo * 0.49, x1, z + passo * 0.49)
				de = -1


## O sinal do módulo não passa da serra (doc §31): o robô fica do lado de dentro, andando ou voando.
func _segurar_na_serra() -> void:
	var p := armadura.global_position
	var r := Vector2(p.x, p.z).length()
	if r < Mundo.SERRA_MIN - 20.0:
		return
	var lim := TerrenoTeste.mundo().limite(p.x, p.z)
	if r <= lim:
		return
	var dir := Vector2(p.x, p.z) / r
	armadura.global_position = Vector3(dir.x * lim, p.y, dir.y * lim)
	var v := armadura.velocity
	var sai := v.x * dir.x + v.z * dir.y
	if sai > 0.0:
		armadura.velocity = Vector3(v.x - dir.x * sai, v.y, v.z - dir.y * sai)
	if tempo_jogo - _aviso_serra_t > 8.0:
		_aviso_serra_t = tempo_jogo
		hud_jogo.noticia("o sinal do módulo não passa da serra", "o robô para aqui")


# ---------------------------------------------------------------- o laço

func _process(delta: float) -> void:
	if partida == null or enxame == null:
		return
	tempo_jogo += delta
	if enxame.estagio != partida.estagio:
		enxame.definir_estagio(partida.estagio)  # a cor dos insetos pelo estágio (doc §127): no marco, no save e na volta
	if partida.fase == Partida.Fase.CALMA:
		_gravado_t += delta
		if _gravado_t >= Num.SAVE_A_CADA and terminal.instalando <= 0.0:  # (a instalação no cilindro já pagou)
			gravar_agora()
	_segurar_na_serra()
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
	_vida_do_robo(delta)
	_repor_municao(delta)
	renda.amostrar(partida, delta)
	_alertas_t -= delta / maxf(Engine.time_scale, 0.01)
	if _alertas_t <= 0.0:
		_alertas_t = 0.25
		var novos := alertas.conferir(self, 0.25)
		if not novos.is_empty() and not _sem_janela:
			_tocar_alerta(novos[0])
	_ordens_t -= delta / maxf(Engine.time_scale, 0.01)
	if _ordens_t <= 0.0 and not missao:  # na missão, nem ordens da nave nem dicas do jogo grande (relatório §147)
		_ordens_t = 0.5
		if not sonda:  # (a sonda também não: só o mapa, relatório §149)
			if ordens.conferir(base, partida, 0.5) and not ordens.escondida and not _sem_janela:
				_tocar_ordem()
			_conferir_dicas()
		_ver_mapa()
	if pergunta_conserto > 0.0:
		pergunta_conserto -= delta / maxf(Engine.time_scale, 0.01)
		if base.consertando or base.custo_conserto() <= 0 or drone.ativa:
			pergunta_conserto = 0.0
		elif pergunta_conserto <= 0.0:  # o tempo acabou: é o "não"
			hud_jogo.noticia("a base ficou com estragos", "conserte quando quiser: visão do drone, carta Consertar")
	perto_uso = null
	if not sonda and not morto and not drone.ativa and not terminal.aberto and not pilotando() and armadura.estado == Armadura.Estado.CHAO:
		perto_uso = base.predio_perto(armadura.global_position, ["antena", "forja", "cilindro", "fabrica"])
	if partida.fase == Partida.Fase.AVISO and not _sirene_meio and partida.tempo <= partida.aviso_total() * 0.4:
		_sirene_meio = true
		_tocar_sirene()


## O mapa do planeta (doc §108, a G8): a cada meio segundo, o que está em volta do robô (ou da máquina que ele
## pilota) entra nele; chegando à marca, ela sai do mapa e da bússola.
## Onde está quem joga: a máquina pilotada ou o robô (o mapa e o som do planeta, doc §108 e §115).
func onde_ouve() -> Vector3:
	var p: Pilotagem = pilotada()
	if p:
		return p.andador.global_position
	return armadura.global_position if armadura else Vector3.INF


func _ver_mapa() -> void:
	var onde := onde_ouve()
	if not onde.is_finite():
		return
	mapa_planeta.ver(onde)
	if mapa_planeta.marca.is_finite() and Vector2(mapa_planeta.marca.x - onde.x, mapa_planeta.marca.z - onde.z).length() < MapaPlaneta.MARCA_CHEGOU:
		mapa_planeta.marca = Vector3.INF
		hud_jogo.noticia("chegou à marca", "ela saiu do mapa e da bússola")


## As mordidas tiram vida do robô; depois de `SARA_ESPERA` sem mordida, ele sara devagar. Sem vida, cai: o
## módulo imprime um corpo novo por `CORPO_CUSTO` de metal em `CORPO_TEMPO` (doc §16), ou a partida acaba.
func _vida_do_robo(delta: float) -> void:
	var dano := enxame.dano_robo
	var acido := minf(enxame.acido_robo, dano)
	enxame.dano_robo = 0.0
	enxame.acido_robo = 0.0
	acido_total += acido
	if morto:
		if partida.fase != Partida.Fase.FIM:
			morto_t -= delta
			if morto_t <= 0.0:
				_corpo_novo()
		return
	if dano > 0.0:
		vida -= _pela_blindagem(dano, acido)
		_sem_mordida = 0.0
		_sem_dano = 0.0
		hud_jogo.mordida(dano)
	if vida <= 0.0:
		_cair()
		return
	_sem_mordida += delta
	_sem_dano += delta
	if _sem_mordida > Num.SARA_ESPERA:
		vida = minf(Montagem.vida_max(), vida + Num.ROBO_SARA * RegraPlaneta.sara() * delta)
	if _sem_dano > Num.BLINDAGEM_ESPERA:
		blindagem = minf(Montagem.blindagem_max(), blindagem + Num.BLINDAGEM_VOLTA * delta)


## A blindagem do chassi segura o dano antes da vida; o ácido do cuspidor a come em dobro. Devolve o que passa
## para a vida.
func _pela_blindagem(dano: float, acido: float) -> float:
	if blindagem <= 0.0:
		return dano
	var mordida := dano - acido
	var peso := mordida + acido * Num.ACIDO_BLINDAGEM
	if blindagem >= peso:
		blindagem -= peso
		return 0.0
	var passou := 1.0 - blindagem / peso
	blindagem = 0.0
	return dano * passou


func _cair() -> void:
	vida = 0.0
	morto = true
	mortes += 1
	drone.fechar()
	armadura.morrer()
	enxame.soltar_grudados()
	enxame.robo_ativo = false
	terminal.fechar()
	if not partida.gastar(Montagem.corpo_custo()):
		partida.perder("O robô caiu e não havia metal para um corpo novo.")
		return
	morto_t = Montagem.corpo_tempo()
	hud_jogo.noticia("corpo destruído", "o módulo imprime outro: %d de metal" % Montagem.corpo_custo())
	dica("morte", Montagem.corpo_custo())


func _corpo_novo() -> void:
	morto = false
	vida = Montagem.vida_max()
	blindagem = Montagem.blindagem_max()
	_sem_mordida = 0.0
	var p := base.porta_modulo() + Vector3(0, 0.1, 0)
	armadura.reviver(p, PI)
	camera.yaw = PI
	enxame.robo_ativo = true
	hud_jogo.noticia("corpo novo", "saiu pela porta do módulo")


## As dicas da primeira vez (doc §98, a F2) que o jogo confere sozinho: o primeiro prédio parado sem energia e a
## primeira carcaça. A da morte sai no `_cair`; as espécies, na chegada da horda.
func _conferir_dicas() -> void:
	if not dicas.vistas.has("sem_energia"):
		for p in base.predios:
			if is_instance_valid(p) and p.pronto and not p.caido and p.fator <= 0.0 and int(Num.PREDIOS.get(p.tipo, {}).get("energia", 0)) < 0:
				dica("sem_energia")
				break
	if not dicas.vistas.has("carcaca") and enxame.sim and int(enxame.sim.mortos()) > 0:
		dica("carcaca")


## Mostra a dica `chave` se ela ainda não saiu neste save (`valor` entra no título que tem um %d).
func dica(chave: String, valor := 0) -> void:
	if not dicas.primeira(chave):
		return
	var t: Array = Dicas.TEXTOS[chave]
	hud_jogo.noticia(String(t[0]) % valor if String(t[0]).contains("%d") else String(t[0]), String(t[1]))


## O toque curto de ordem cumprida (doc §97).
## O som do alerta que entrou no trilho (doc §102); o mais urgente, se entraram vários juntos.
func _tocar_alerta(tipo: String) -> void:
	var nome: String = Alertas.TIPOS[tipo][2]
	var s := AudioStreamPlayer.new()
	s.stream = Som.stream(nome)
	s.volume_db = -4.0
	s.bus = Preferencias.bus_de(nome)
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


func _tocar_ordem() -> void:
	var s := AudioStreamPlayer.new()
	s.stream = Som.stream("marcar")
	s.volume_db = -7.0
	s.pitch_scale = 1.25
	s.bus = Preferencias.bus_de("marcar")
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


func _tocar_sirene() -> void:
	if _sirene and _sirene.stream:
		_sirene.play()


# ---------------------------------------------------------------- as fases

func _ao_mudar(fase: int) -> void:
	Espera.ligada = _espera_ok and fase == Partida.Fase.CALMA
	match fase:
		Partida.Fase.CALMA:
			# o começo de cada calma é o ponto de volta da derrota (doc §16) e grava o save (§30.1)
			_retrato = _tirar_retrato()
			_gravado_t = 0.0
			if _salvo.is_empty():  # (com Continuar, a primeira calma ainda é a da partida nova; ela grava ao voltar)
				Salvo.gravar(TerrenoTeste.mundo(), _retrato, partida.ciclo, partida.estagio, tempo_jogo)
			if partida.ciclo > 0 and partida.horda_total > 0:
				hud_jogo.noticia("a horda %d acabou" % partida.ciclo, "%d insetos mortos" % partida.horda_mortos)
			# a base ferida (doc §51): com reparador na tropa, ele sai consertando sozinho; sem, a tela pergunta se o
			# drone deve sair consertando tudo. O robô sara sozinho fora da briga.
			if partida.ciclo > 0 and base.custo_conserto() > 0:
				var n := tropa.comecar_mutirao()
				if n > 0:
					hud_jogo.noticia("%s saiu consertando a base" % ("o reparador" if n == 1 else "%d reparadores" % n),
						"uns %d de metal" % base.custo_predios())
				# as máquinas feridas fora da vaga (e a sucata) ficam com o drone (doc §66)
				if not base.consertando and (n == 0 or not base.maquinas_feridas().is_empty()):
					pergunta_conserto = Num.PERGUNTA_CONSERTO
		Partida.Fase.AVISO:
			_sirene_meio = false
			pergunta_conserto = 0.0
			tropa.mutirao = false  # na sirene, os reparadores voltam aos postos
			_tocar_sirene()
			var cacam := "" if partida.caca.is_empty() else "; caçadores vão atrás %s" % Partida.com_de(partida.nome_caca(partida.caca))
			if partida.ninho >= 0:
				hud.avisar("SIRENE", "a horda sai do ninho do %s%s" % [partida.nome_lado(), cacam])
			else:
				hud.avisar("SIRENE", "a horda vem do %s%s" % [partida.nome_lado(), cacam])
			if base.recolher_na_sirene:
				for c in base.coletores_fora():
					c.recolher()
		Partida.Fase.HORDA:
			mapa_planeta.horda(partida.lado)  # o lado de onde ela veio fica no mapa (doc §108)
			for c in base.coletores_fora():
				c.recolher()
			# cada espécie nova se apresenta na chegada (doc §98, a F3)
			for e in dicas.especies_novas(partida.mistura()):
				hud_jogo.apresentar(String(Dicas.ESPECIES[e][0]), String(Dicas.ESPECIES[e][1]))


## A onda parou fora do alcance das torres, ou investiu (§28).
func _ao_mudar_onda(_qual: int, estado: int, de_onde: String) -> void:
	if estado == 1:
		hud.avisar("A HORDA PAROU", "esperam ao %s, fora do alcance das torres" % de_onde)
	elif estado == 2:
		hud.avisar("INVESTEM", "a horda do %s vem para a base" % de_onde)


## Os caçadores (doc §73): saíram, pararam perto do alvo, investem, ou derrubaram o alvo e vêm para a base.
func _ao_mudar_caca(estado: int, alvo: String) -> void:
	match estado:
		0:
			hud.avisar("CAÇADORES", "uma parte da horda vai atrás %s" % Partida.com_de(alvo))
		1:
			hud.avisar("OS CAÇADORES PARARAM", "esperam perto %s, fora do alcance das torres" % Partida.com_de(alvo))
		2:
			hud.avisar("CAÇADORES", "atacam %s" % alvo)
		3:
			hud.avisar("CAÇADORES", "derrubaram %s e vêm para a base" % alvo)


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


## A vespa-bomba estourou (doc §76): perto, a câmera do robô treme.
func _ao_estourar(p: Vector3) -> void:
	if armadura and is_instance_valid(armadura):
		armadura.tremor = maxf(armadura.tremor, clampf(1.2 - armadura.global_position.distance_to(p) * 0.05, 0.0, 0.8))


## Um ninho caiu (doc §37): a horda vem dos outros até ele crescer de novo.
func _ao_cair_ninho(k: int) -> void:
	var de := partida.nome_lado(partida.angulo_ninho(k))
	if partida.fase == Partida.Fase.AVISO and k == partida.ninho:
		hud.avisar("NINHO DESTRUÍDO", "a horda vai sair de outro ninho")
	else:
		hud.avisar("NINHO DESTRUÍDO", "o do %s: a horda vem dos outros até ele crescer de novo" % de)


## A antena acabou de mandar um relatório (um crédito) ou o marco (o estágio sobe: `_ao_subir_estagio`).
func _ao_transmitir(qual: String) -> void:
	Som.toque3d(self, "transmissao", base.modulo.centro(), -4.0, 20.0, 300.0)
	if qual == "relatorio":
		Som.ui("vinheta_relatorio", -6.0)  # doc §117
		hud_jogo.noticia("relatório %d enviado" % partida.pesquisa.enviados, "a nave respondeu: um crédito para os projetos da antena")
	if terminal.aberto:
		terminal.refazer()


func _ao_subir_estagio(estagio: int) -> void:
	Som.ui("vinheta_estagio", -3.0)  # o marco foi e o planeta respondeu (doc §117)
	if estagio >= 4:
		hud.avisar("ESTÁGIO %d" % estagio, "o marco 3 foi: hordas maiores, com mais elites (as de brilho roxo, mais duras). A colônia mandou a torre pesada")
	elif estagio >= 3:
		hud.avisar("ESTÁGIO %d" % estagio, "o marco 2 foi: o escavador, a vespa-bomba e, depois, a matriz. A colônia mandou a torre antiaérea e o sensor sísmico")
	else:
		hud.avisar("ESTÁGIO %d" % estagio, "o marco foi: o planeta respondeu. Hordas maiores, o couraçado e o cuspidor")
	hud_jogo.noticia("marco %d enviado" % (estagio - 1), "o planeta subiu para o estágio %d" % estagio)


func _ao_acabar(motivo: String) -> void:
	estudo.cancelar()
	drone.fechar()
	terminal.fechar()
	Som.toque3d(self, "sinal_perdido", camera.cam.global_position, -6.0, 20.0, 200.0)
	if not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("JOGO: partida perdida no ciclo %d: %s" % [partida.ciclo, motivo])


func _tirar_retrato() -> Dictionary:
	var maqs := {}
	for m in maquinas():
		maqs[m.tipo] = m.retrato()
	return {"base": base.retrato(), "partida": partida.retrato(), "montagem": Montagem.retrato(), "arsenal": Arsenal.retrato(),
		"ninhos": ninhos.retrato(), "tropa": tropa.retrato(), "maquinas": maqs, "ordens": ordens.retrato(), "dicas": dicas.retrato(),
		"mapa": mapa_planeta.retrato()}


## Grava a partida como está agora (doc §89): só na calma e com o save ligado. As obras pela metade voltam a ser
## metal (o retrato da base só leva os prédios prontos), a transmissão em curso volta a ser dados e a partida guarda
## quanto faltava da calma. O ponto de volta da derrota segue o do começo da calma. False se não gravou.
func gravar_agora() -> bool:
	_gravado_t = 0.0
	if not pronto or partida == null or partida.fase != Partida.Fase.CALMA or not _salvo.is_empty() or not Salvo.ligado:
		return false
	var r := _tirar_retrato()
	r["partida"]["metal"] = int(r["partida"]["metal"]) + base.custo_obras()
	r["partida"]["dados"] = int(r["partida"]["dados"]) + partida.dados_transmitindo()
	return Salvo.gravar(TerrenoTeste.mundo(), r, partida.ciclo, partida.estagio, tempo_jogo)


## Fechar a janela (o X, Alt+F4, Cmd+Q) na calma grava antes de sair.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		gravar_agora()


## Volta ao começo da última calma: os prédios, o metal, os coletores e o sorteio dos lados como eram.
func tentar_de_novo() -> void:
	if missao:
		get_tree().reload_current_scene()  # a missão começa de novo do zero
		return
	if sonda:
		# a sonda recomeça em outro planeta (relatório §149)
		ModoSonda.ultimo_bioma = TerrenoTeste.mundo().bioma
		ModoSonda.ligada = true
		get_tree().reload_current_scene()
		return
	if _retrato.is_empty():
		return
	tentativas += 1
	_restaurar(_retrato)


## Volta a partida a um retrato (o da última calma, ou o do save): os prédios, o metal, os coletores, o sorteio dos
## lados, o cilindro e as armas. O robô sai de novo pela porta do módulo.
func _restaurar(r: Dictionary) -> void:
	_retrato = r
	estudo.cancelar()
	pergunta_conserto = 0.0
	drone.fechar()
	terminal.fechar()
	enxame.sim.limpar()
	enxame.dano_robo = 0.0
	Montagem.restaurar(r["montagem"])
	Arsenal.restaurar(r["arsenal"])
	base.restaurar(r["base"])
	tropa.restaurar(r.get("tropa", {}))
	ninhos.restaurar(r.get("ninhos", []))
	ordens.restaurar(r.get("ordens", {}))
	dicas.restaurar(r.get("dicas", []))
	renda.zerar()
	alertas.zerar()
	mapa_planeta.restaurar(r.get("mapa", {}))
	# as máquinas antes da partida: a calma que ela chama tira o retrato de novo, com elas já como eram
	restaurar_maquinas(r.get("maquinas", {}))
	partida.restaurar(r["partida"])  # chama a calma: guarda o retrato de novo (e grava o save)
	planeta.atualizar(partida.pesquisa.lugares)
	morto = true
	morto_t = 0.0
	_corpo_novo()
	if not _sem_janela:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## A munição pelo módulo (doc §52): o robô perto do módulo (a pé, fora do andador) repõe as granadas, os mísseis e
## os morteiros sozinho, um por vez, pagando metal. Sem metal (ou só com o de um corpo novo), a tela avisa e ele espera.
## O posto avançado também repõe (doc §72).
func _repor_municao(delta: float) -> void:
	repondo = ""
	repondo_sem_metal = false
	repondo_reserva = false
	var m := base.deposito_perto(armadura.global_position) if base and armadura else null
	repondo_de = "o posto" if m and m.tipo == "posto" else "o módulo"
	if not repor_municao or morto or pilotando() or drone.ativa or terminal.aberto or partida.fase == Partida.Fase.FIM or m == null or m.caido:
		_municao_t = 0.0
		return
	var c := m.centro()
	if Vector2(armadura.global_position.x - c.x, armadura.global_position.z - c.z).length() > Num.MUNICAO_RAIO:
		_municao_t = 0.0
		return
	for q: String in ["granadas", "misseis", "morteiros"]:
		if Arsenal.municao(q) < Arsenal.municao_max(q):
			repondo = q
			break
	if repondo == "":
		_municao_t = 0.0
		return
	var preco := int(Num.MUNICAO_PRECO[repondo])
	# sozinho, ele não gasta o metal de um corpo novo (a mesma reserva da visão do drone, doc §16)
	if partida.metal < preco or partida.metal - preco < Montagem.corpo_custo():
		repondo_sem_metal = true
		repondo_reserva = partida.metal >= preco
		_municao_t = 0.0
		return
	_municao_t += delta
	if _municao_t < Num.MUNICAO_PASSO:
		return
	_municao_t = 0.0
	if partida.gastar(preco):
		Arsenal.por_municao(repondo, Arsenal.municao(repondo) + 1)
		repostos += 1
		municao_gasta += preco
		Som.toque3d(self, "municao_repor", armadura.global_position + Vector3(0, 1.2, 0), -4.0, 6.0, 40.0)


## Sim na pergunta depois da horda (doc §51): o drone sai consertando tudo.
func aceitar_conserto() -> void:
	pergunta_conserto = 0.0
	var falta := base.custo_conserto()
	var motivo := base.pedir_conserto()
	if motivo != "":
		hud_jogo.noticia(motivo)
	else:
		hud_jogo.noticia("o drone saiu consertando", "uns %d de metal; obra nova passa na frente" % falta)


## As máquinas do retrato `maqs` (doc §66 e §71): as que estão nele voltam como eram (criadas, se preciso, e em obra
## se estavam); as que não estão (compradas depois do retrato) somem, e o metal volta com a partida.
func restaurar_maquinas(maqs: Dictionary) -> void:
	for t: String in Num.MAQUINAS:
		var m := maquina(t)
		if maqs.has(t):
			if m == null:
				m = _criar_maquina(t)
			m.restaurar(maqs[t])
		elif m != null:
			_tirar_maquina(t)
	base.maquina_obra = null
	for m in maquinas():
		if not m.pronta():
			base.maquina_obra = m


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


## O que a carta Máquina oferece agora (doc §80): a próxima da fila dos mechas e cada veículo ainda não comprado, na
## linha dele.
func linhas_maquina() -> Array[String]:
	var l: Array[String] = []
	if tudo_liberado:  # o modo de teste: todos os mechas à venda, fora da fila
		for t: String in Num.MAQUINAS_ORDEM:
			if maquina(t) == null:
				l.append(t)
	elif proxima_maquina() != "":
		l.append(proxima_maquina())
	for t: String in Num.VEICULOS:
		if maquina(t) == null:
			l.append(t)
	return l


## A máquina `t` já tem o projeto (ou não precisa dele: o leve, doc §82)?
func maquina_aberta(t: String) -> bool:
	return bool(Num.PROJETOS[t].get("livre", false)) or partida.pesquisa.aberto(t)


## A próxima máquina a comprar, na ordem (doc §68.4), ou "" com as três compradas.
func proxima_maquina() -> String:
	for t: String in Num.MAQUINAS_ORDEM:
		if maquina(t) == null:
			return t
	return ""


## O projeto da máquina aparece na pesquisa: o do leve sempre, os outros com a anterior comprada. Os veículos têm a
## linha deles (doc §80): não esperam a fila.
func maquina_liberada(t: String) -> bool:
	if tudo_liberado:
		return true
	var i := Num.MAQUINAS_ORDEM.find(t)
	return i <= 0 or maquina(Num.MAQUINAS_ORDEM[i - 1]) != null


## "" se a máquina `t` pode ser comprada agora; senão, o que falta.
func falta_maquina(t: String) -> String:
	if t == "":
		return "todas as máquinas já foram compradas"
	if maquina(t) != null:
		return "%s já foi comprado" % Num.PROJETOS[t]["titulo"].to_lower()
	if not maquina_liberada(t):
		var antes: String = Num.MAQUINAS_ORDEM[Num.MAQUINAS_ORDEM.find(t) - 1]
		return "pede o %s construído antes" % String(Num.PROJETOS[antes]["titulo"]).to_lower()
	if not maquina_aberta(t):
		if Num.PROJETOS[t].has("marco"):
			return "chega com o marco %d (na antena)" % int(Num.PROJETOS[t]["marco"])  # o caça (doc §80)
		return "pede o projeto %s na pesquisa (na antena)" % Num.PROJETOS[t]["titulo"]
	var c: Dictionary = Num.MAQUINA_CUSTO[t]
	if partida.metal < int(c["metal"]):
		return "falta metal: %d de %d" % [partida.metal, int(c["metal"])]
	if partida.biomassa < int(c["bio"]):
		return "falta biomassa: %d de %d" % [partida.biomassa, int(c["bio"])]
	return ""


## Compra a máquina `t` (doc §71): paga o metal e a biomassa, e ela aparece na vaga em obra; o drone vai montar.
## Devolve "" ou o que falta.
func comprar_maquina(t: String) -> String:
	var falta := falta_maquina(t)
	if falta != "":
		return falta
	var c: Dictionary = Num.MAQUINA_CUSTO[t]
	if not partida.pagar(int(c["metal"]), int(c["bio"])):
		return "falta metal ou biomassa"
	var m := _criar_maquina(t, 0.0)
	base.maquina_obra = m
	maquinas_compradas += 1
	return ""


## Todas prontas nas vagas, de graça (os testes e as fotos).
func dar_maquinas() -> void:
	for t: String in Num.MAQUINAS:
		if maquina(t) == null:
			_criar_maquina(t)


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


func _tirar_maquina(t: String) -> void:
	var m := maquina(t)
	if m == null:
		return
	m.restaurar()  # (o robô sai, se estava nela)
	match t:
		"leve":
			leve = null
		"cerco":
			cerco = null
		"caca":
			caca = null
		_:
			pilotagem = null
	if base.maquina_obra == m:
		base.maquina_obra = null
	base.maquinas = maquinas()
	m.queue_free()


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


## Pela pausa: de volta ao menu na órbita. Na calma, a pausa grava antes (`gravar_agora`); fora dela, o save fica
## como a calma deixou.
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
	if event.is_action_pressed("menu") and not drone.ativa and not terminal.aberto and not _sem_janela and not _bateria:
		pausa.abrir()
		get_viewport().set_input_as_handled()
		return
	if partida.fase == Partida.Fase.FIM:
		if event.is_action_pressed("pular") or event.is_action_pressed("ui_accept"):
			tentar_de_novo()
			get_viewport().set_input_as_handled()
		return
	if terminal.aberto:
		return
	if event.is_action_pressed("medidor"):
		HudTeste.canto = not HudTeste.canto
	if sonda:
		# o △ e o botão da vista do drone são da sonda (relatório §149); o resto (a pausa, o F3) segue igual
		if sonda_no and sonda_no.entrada(event):
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("agir") or event.is_action_pressed("drone"):
			get_viewport().set_input_as_handled()
		if not (_sem_janela or _bateria):
			_prender_mouse(event)
		return
	if event.is_action_pressed("agir") and pergunta_conserto > 0.0 and not drone.ativa and not morto:
		aceitar_conserto()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("agir") and not drone.ativa and not morto and _agir_maquina():
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("agir") and not drone.ativa and not morto and not estudo.ativo() and estudo.comecar():
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("agir") and perto_uso and not drone.ativa and not morto:
		terminal.abrir(perto_uso)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("drone") and not drone.ativa and not morto and not pilotando():
		drone.abrir()
		get_viewport().set_input_as_handled()
		return
	if not drone.ativa and not morto:
		if event.is_action_pressed("ordem_seguir"):
			ordem_rapida(Tropa.Ordem.SEGUIR)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ordem_segurar"):
			ordem_rapida(Tropa.Ordem.SEGURAR)
			get_viewport().set_input_as_handled()
			return
	if _sem_janela or _bateria:
		return
	_prender_mouse(event)
