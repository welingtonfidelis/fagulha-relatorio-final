class_name ModoSonda
extends Node
## O jogo da sonda (docs/PLANO-SONDA.md, relatório §149), etapa P1: o ciclo em cinza, para saber se é divertido
## antes de qualquer arte. Abre pelo menu (Sonda) ou com `--sonda`.
##
## O jogador é a sonda: o andador de seis patas, pilotado desde o começo e sem sair dele; a câmera (`CameraSonda`)
## segue o corpo ou, sem ele, o drone. A base fica quieta no meio do mapa, com os coletores trabalhando sozinhos; não
## há construção, metal, ciclo de hordas nem tropa. O planeta é sorteado a cada partida.
##
## O ciclo:
##   - os lugares do planeta (`Planeta.lugares`) têm um nível pela distância da base (1 perto, 4 longe). Os que ficam
##     além de `LONGE_MAX` saem: o enxame não passa do território (`Num.TERRITORIO`);
##   - perto de um lugar, △ / E solta o drone escaneador (`DroneEstudo`), que voa em volta dele com o raio. O estudo
##     leva `TEMPO` s pelo nível e só anda com a sonda a menos de `SEGURAR` m; △ / E de novo chama o drone de volta e
##     o estudo se perde;
##   - `ONDA_PRIMEIRA` s depois de o drone sair, e depois a cada 15 a 22 s, uma onda nasce a `SAIDA` m do lugar, de
##     dois ou três lados, e vai até ele (um campo do enxame só para o lugar). Os insetos mordem a sonda e o drone;
##   - acabado o estudo, o drone volta ao corpo, a experiência entra e o lugar apaga. A horda que sobrou vai atrás da
##     sonda e desiste quando ela se afasta `DESISTE` m do lugar (ou depois de `DESISTE_T` s);
##   - o corpo sem vida vira sucata onde caiu; o drone voa sozinho até a base e, `CORPO_TEMPO` s depois, sai um corpo
##     novo, com as melhorias compradas. O drone sem vida acaba a partida; ela recomeça em outro planeta;
##   - a experiência compra as melhorias (`MELHORIAS`), pelo botão da vista do drone, fora da luta e com o drone no
##     corpo. Os drones de manutenção trazem a peça da base e instalam com a sonda parada (relatório §151). As armas
##     novas (relatório §155) ficam na `SondaArmas`: tudo se soma, e o conserto também repõe o que se gastou;
##   - o corpo não se conserta sozinho (relatório §150): pelo mesmo botão, o jogador pede o conserto; os mesmos drones
##     de manutenção soldam enquanto a sonda está parada. Dá para seguir sem consertar. Se a luta (ou o estudo)
##     interrompe, o pedido fica e a base manda os drones de novo quando acalma. O drone escaneador, guardado no corpo
##     fora da luta, se conserta sozinho;
##   - o dia e a noite (relatório §161, `DiaNoite`): 12 min de dia e 8 de noite. Alguns lugares só se leem de dia,
##     outros só de noite (os da noite brilham e rendem `XP_NOITE` vezes mais); fechados, saem da bússola e do △. À
##     noite, as luzes da sonda acendem e bandos pequenos andam no escuro (`BandoNoite`);
##   - o arquivo da Terra (P4, relatório §163, `ArquivoTerra`): cada estudo transmite; o primeiro estudo de cada tipo
##     de lugar abre um projeto da Terra, que entra no menu; △ perto de uma carcaça de espécie desconhecida, com o
##     drone guardado, lê a carcaça (`LER` s) e a espécie entra no arquivo; a primeira vez que cada espécie vem na
##     horda, a tela a apresenta (lida ou desconhecida). Depois de `FINAL_DEPOIS` estudos, a Terra pede o último: o
##     lugar não lido mais alto e mais longe, lido a qualquer hora, com a horda do nível 5 e o feixe da transmissão
##     final subindo. Vencido, o planeta está estudado e a partida acaba;
##   - a calma (P5, relatório §165): os destroços das sondas que vieram antes (`Destrocos`), com a caixa-preta que o
##     drone lê como uma carcaça (`LER` vira `Destrocos.LER`); os rastros dos ninhos aos lugares (`Rastros`); os sons
##     de longe que apontam para onde há o que estudar (`SonsLonge`); e o vigia na crista (`Vigia`);
##   - o save (relatório §166, `Salvo`): grava só na calma, a cada `GRAVA_A_CADA` s e ao sair (`gravar`); o Continuar
##     do menu monta o jogo e volta a partida ao retrato (`retrato`, `comecar` com ele). Perdida a partida, o save
##     some; vencida, grava a sonda já ficando no planeta estudado.
##   - os avisos pelo ouvido (docs/SONS.md, `AvisosSom`): o drone mordido e ferido, a sonda quase caindo e o coro da
##     onda que chega, do lado dela.

## Uma onda do estudo nasceu em `de` (o coro dela, `AvisosSom`).
signal onda_nasceu(de: Vector3)

## O modo de teste (relatório §156): a chave do "tudo liberado" (`Jogo.TUDO_LIBERADO`) na sonda. A experiência nunca
## fica abaixo de `TESTE_XP`, que paga todas as melhorias e armas juntas (3.350).
static var teste := false
const TESTE_XP := 4000
var _teste_avisado := false
## O bioma da partida que acabou: a próxima sorteia outro (recomeçar em outro planeta).
static var ultimo_bioma := ""

const PERTO := 12.0  # m além da beira do lugar: △ solta o drone
const SEGURAR := 25.0  # m do meio do lugar: mais longe, o estudo para
const DESISTE := 80.0  # m: a horda desiste quando a sonda se afasta tanto do lugar
const DESISTE_T := 45.0  # s depois do estudo: a horda vai embora de qualquer jeito (eram 150, relatório §167)
const HORDA_SEGUE := 3.0  # s entre uma atualização do campo da horda que sobrou (atrás da sonda) e a próxima
const LONGE_MAX := 455.0  # m da base: os lugares mais longe ficam de fora na P1
const ORBITA_GIRO := 0.3  # rad/s do drone em volta do lugar
const ORBITA_ALTO := 2.0  # m acima do chão: ao alcance dos insetos do chão (mais alto, só quem voa morde)
const VOO := 11.0  # m/s do drone indo e voltando
const VOO_BASE := 15.0  # m/s do drone voltando à base sem corpo
const CORPO_TEMPO := 20.0
const ONDA_PRIMEIRA := 8.0
const ONDA_A_CADA := Vector2(15.0, 22.0)
const SAIDA := 85.0  # m do lugar: onde cada onda nasce
const TEMPO := [60.0, 90.0, 120.0, 150.0, 180.0]  # s de estudo por nível
const ONDA := [16, 30, 48, 72, 100]  # insetos na primeira onda de cada nível; cada onda seguinte, 15% a mais
## A mistura de cada nível, em fração da onda, na ordem do `EnxameNo.NOMES`: corredor, saltador, zumbidor,
## couraçado, cuspidor, rastejador, ferrão, escavador, vespa-bomba, matriz.
const MISTURA := [
	[1.0, 0.1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	[0.8, 0.15, 0.06, 0.0, 0.0, 0.25, 0.0, 0.0, 0.0, 0.0],
	[0.7, 0.15, 0.08, 0.03, 0.05, 0.3, 0.05, 0.0, 0.0, 0.0],
	[0.65, 0.15, 0.1, 0.05, 0.07, 0.3, 0.08, 0.0, 0.03, 0.0],
	[0.6, 0.15, 0.12, 0.06, 0.08, 0.3, 0.1, 0.0, 0.05, 0.01],
]
const XP_NIVEL := 100  # a experiência de um estudo: o nível vezes isto
const XP_NOITE := 1.5  # os lugares que só se leem de noite rendem mais (relatório §161)
## Quantos lugares de nível 2 para cima só se leem de noite e só de dia (o resto, sempre); os de nível 1, perto da
## base, sempre se leem.
const SO_NOITE := 0.3
const SO_DIA := 0.2
const SARA_DRONE := 2.0  # vida por s, guardado no corpo fora da luta
## O conserto do corpo (relatório §150): pedido, por drones de manutenção que vêm da base.
const MANUT_N := 2  # drones de manutenção por conserto
const MANUT_VEL := 16.0  # m/s (o do drone construtor da base)
const MANUT_CONSERTA := 45.0  # vida por s, os dois juntos, com a sonda parada (800 em uns 18 s)
const PARADA := 0.6  # m/s: mais devagar que isto, a sonda está parada e os drones soldam
const INSTALA := 5.0  # s de solda por peça nova, com a sonda parada (relatório §151)
const RETOMA := 4.0  # s de calma até a base mandar de novo o pedido que a luta interrompeu
const REPOE := 3.0  # s de trabalho para repor o que se gastou: a munição (§157), as minas, a aranha, os drones de apoio (§155)
## As melhorias (relatório §151) e as armas (§155: todas, e tudo se soma; `SondaArmas`).
## `parte`: onde a peça vai (o título da lista; as armas numa coluna, o corpo e o drone na outra).
const MELHORIAS := [
	{"id": "metralhadora2", "parte": "armas", "nome": "Segunda metralhadora", "custo": 150, "texto": "a outra metralhadora rotativa, do lado da primeira"},
	{"id": "foguetes", "parte": "armas", "nome": "Foguetes", "custo": 250, "texto": "segure {granada}: a rajada de 12 das caixas da torre"},
	{"id": "canhao", "parte": "armas", "nome": "Canhão", "custo": 300, "texto": "{mirar} um tiro pesado onde está a mira"},
	{"id": "morteiro", "parte": "armas", "nome": "Morteiro", "custo": 300, "texto": "segure {roda}: mostra onde cai; solte: seis tubos"},
	{"id": "minas", "parte": "armas", "nome": "Minas", "custo": 200, "texto": "{sonda_mina} solta uma embaixo da sonda; leva seis"},
	{"id": "lanca_chamas", "parte": "armas", "nome": "Lança-chamas", "custo": 250, "texto": "segure {soltar}: jato curto que queima quem chega"},
	{"id": "aranha", "parte": "armas", "nome": "Torre de guarda aranha", "custo": 350, "texto": "{sonda_aranha} desce, anda até a mira e crava"},
	{"id": "apoio", "parte": "armas", "nome": "Drones de apoio", "custo": 300, "texto": "{sonda_apoio} dois drones lutam no alto um tempo"},
	{"id": "blindagem", "parte": "corpo", "nome": "Blindagem", "custo": 150, "texto": "metade a mais de vida no corpo"},
	{"id": "pernas", "parte": "corpo", "nome": "Pernas rápidas", "custo": 150, "texto": "anda a 4,6 m/s em vez de 3,4 e vira mais rápido"},
	{"id": "corrida", "parte": "corpo", "nome": "Marcha de corrida", "custo": 200, "texto": "{correr} andando para a frente: corre a 7 m/s"},
	{"id": "pulso", "parte": "drone", "nome": "Pulso do drone", "custo": 300, "texto": "{sonda_pulso} anel de choque em volta do drone"},
	{"id": "drone_forte", "parte": "drone", "nome": "Drone reforçado", "custo": 200, "texto": "metade a mais de vida no drone escaneador"},
	{"id": "escaner_rapido", "parte": "drone", "nome": "Escâner rápido", "custo": 250, "texto": "o estudo leva um quarto a menos de tempo"},
]
const SO_DRONE := ["drone_forte", "escaner_rapido", "pulso", "bateria"]  # ficam no drone: um corpo novo não as perde nem repete
const PERNAS := 1.35  # a velocidade e a aceleração com as pernas rápidas
const CORRIDA := 7.0  # m/s com a marcha de corrida
const ESCANER_RAPIDO := 0.75  # o tempo do estudo com o escâner rápido
## Os projetos da Terra (P4, `ArquivoTerra.PROJETOS`).
const CASCO := 0.25  # a vida a mais no corpo
const PONTOS_FRACOS := 1.15  # o dano da bala das metralhadoras
const BATERIA := 0.25  # a vida a mais no drone
const CHEIRO := 0.5  # os insetos dos bandos da noite
const TRIPE := 0.85  # o quanto das mordidas passa para o corpo
const SOLDA := 2.0  # o conserto e a reposição: quantas vezes mais rápidos
## Ler uma carcaça (P4): com o drone guardado e nenhum lugar perto, △ a até `LER_PERTO` m de uma carcaça de espécie
## que o arquivo não tem.
const LER := 8.0  # s
const LER_PERTO := 10.0
const LER_XP := 50
const LER_ALTO := 1.6  # m acima da carcaça
const CALMA_LIVRE := 60.0  # m: com um inseto vivo mais perto que isto da sonda, não é calma (P5)
## O último estudo (P4).
const FINAL_DEPOIS := 8  # estudos na partida até a Terra pedir o último
const FINAL_NIVEL := 5  # o tempo e a horda dele
const FEIXE_ALTO := 900.0  # m: até onde o feixe da transmissão final sobe
## O save (relatório §166).
const GRAVA_A_CADA := 30.0  # s de calma entre um save e o próximo

enum Drone { GUARDADO, SAINDO, ESTUDANDO, VOLTANDO, PARA_BASE, NA_BASE, CAIU, LENDO }
enum Manut { NADA, INDO, CONSERTANDO, VOLTANDO }

var jogo: Jogo
var corpo: Pilotagem
var drone: DroneEstudo
var estado := Drone.GUARDADO
var xp := 0
var xp_total := 0
var compradas: Array[String] = []
var estudados := 0
var corpos := 1  # quantos corpos a sonda já teve
var lugar := {}  # o lugar do estudo de agora (ou do último)
var nivel := 1
var progresso := 0.0  # s estudados
var total := 60.0
var longe := false  # a sonda longe do lugar: o estudo parou
var luta := false  # a horda do último estudo ainda está no lugar
var menu := false
var sel := 0
var ondas := 0  # as ondas do estudo de agora
var insetos := 0  # quantos insetos o estudo de agora soltou
var _sim: Object
var _campo := -1
var _ondas_t := 0.0
var _lados: Array[Vector3] = []
var _luta_t := 0.0
var _segue_t := 0.0  # s até a horda que sobrou mirar de novo onde a sonda está
var _ang := 0.0
var _t := 0.0
var _corpo_t := 0.0  # s até o corpo novo (o drone já na base)
var _laco: AudioStreamPlayer3D
var _mortos0 := 0
var _mortos_fim := -1
var _arma_e: Node3D
var _entrando := false  # o drone voltando já está diante do encaixe, entrando
var _canos_e: Node3D
var _nivel_de := {}  # id do lugar -> nível
var _raio_de := {}  # id do lugar -> raio do modelo (m)
var _alto_de := {}  # id do lugar -> altura do modelo (m)
var manut := Manut.NADA  # os drones de manutenção (relatório §150)
var pendentes: Array[String] = []  # compradas, esperando os drones de manutenção trazerem (relatório §151)
var quer_conserto := false  # o jogador pediu o conserto e ele ainda não acabou
var instaladas := 0  # quantas peças os drones de manutenção instalaram
var retomadas := 0  # quantas vezes a base mandou de novo um pedido interrompido
var _instala_t := 0.0
var _retomar_t := -1.0  # s de calma até a base mandar de novo o que ficou (o pedido parou no meio)
var parada := false  # a sonda está parada (o conserto anda)
var conserto_feito := 0.0  # a vida devolvida pelos drones de manutenção (as contas das fotos)
var consertos := 0  # quantos consertos terminaram
var _manut: Array[DroneManutencao] = []
## O drone de carga (relatório §159): vem com a caixa quando há o que repor, desce na traseira, entrega e volta.
var _carga: DroneCarga
var _carga_volta := false  # entregou: volta sozinho à base
var cargas := 0  # quantas caixas foram entregues (as contas do bot)
var _pos_antes := Vector3.INF
var armas: SondaArmas  # as armas novas (relatório §155)
var reposicoes := 0  # quantas vezes o conserto repôs a munição, as minas, a aranha ou os drones de apoio
var dia_noite: DiaNoite  # (relatório §161)
var bando: BandoNoite
## O arquivo da Terra (P4).
var especies_vistas: Array[int] = []  # as que já vieram nesta partida (a apresentação sai uma vez)
var especies_lidas: Array[int] = []  # as que esta partida leu (a tela do fim)
var projetos_abertos: Array[String] = []  # os que esta partida abriu (a tela do fim)
var leitura := {}  # a carcaça sendo lida: {"pos", "esp"}
var lidas := 0.0  # s da leitura de agora
var leitura_longe := false
var final_id := -1  # o lugar do último estudo; -1 antes de a Terra pedir
var corpos_perdidos := 0
var _carcaca := {}  # a carcaça de espécie desconhecida perto da sonda (a dica e o △), revista a cada `_carcaca_t`
var _carcaca_t := 0.0
var _feixe: MeshInstance3D  # a transmissão final, subindo do lugar
var _feixe_mat: StandardMaterial3D
var _feixe_em := Vector3.ZERO  # o lugar de onde ele sobe
## A calma (P5).
var destrocos: Destrocos
var rastros: Rastros
var sons_longe: SonsLonge
var vigia: Vigia
var avisos: AvisosSom
var caixas_lidas := 0
var _caixa := {}  # o destroço de caixa-preta não lida perto da sonda (a dica e o △), revisto com a carcaça
var _grava_t := GRAVA_A_CADA  # (cheio: a partida nova grava já na primeira calma)
var gravados := 0  # quantas vezes gravou (as contas do bot)
var de_volta := false  # a partida veio do save (o Continuar)


## Começa a partida; com `r` (o retrato do save, `retrato`), volta a ela como estava.
func comecar(j: Jogo, r := {}) -> void:
	jogo = j
	de_volta = not r.is_empty()
	_sim = j.enxame.sim if j.enxame else null
	_mortos0 = int(_sim.mortos()) if _sim else 0
	ArquivoTerra.ler()
	if de_volta:
		ArquivoTerra.continuar_partida(int(r.get("arquivo", -1)), TerrenoTeste.mundo().nome, TerrenoTeste.mundo().bioma)
	else:
		ArquivoTerra.comecar_partida(TerrenoTeste.mundo().nome, TerrenoTeste.mundo().bioma)
	jogo.partida.acabou.connect(_acabou)
	_lugares()
	if de_volta:
		_restaurar_partida(r)
	drone = DroneEstudo.new()
	drone.name = "DroneEstudo"
	add_child(drone)
	drone.mordido.connect(_drone_mordido)
	armas = SondaArmas.new()
	armas.name = "SondaArmas"
	add_child(armas)
	armas.comecar(self)
	_novo_corpo()
	estado = Drone.GUARDADO
	_docar()
	dia_noite = DiaNoite.new()
	dia_noite.name = "DiaNoite"
	add_child(dia_noite)
	dia_noite.comecar(self)
	bando = BandoNoite.new()
	bando.name = "BandoNoite"
	add_child(bando)
	bando.comecar(self)
	destrocos = Destrocos.new()
	destrocos.name = "Destrocos"
	add_child(destrocos)
	destrocos.comecar(self)
	rastros = Rastros.new()
	rastros.name = "Rastros"
	add_child(rastros)
	rastros.montar(self)
	sons_longe = SonsLonge.new()
	sons_longe.name = "SonsLonge"
	add_child(sons_longe)
	sons_longe.comecar(self)
	vigia = Vigia.new()
	vigia.name = "Vigia"
	add_child(vigia)
	vigia.comecar(self)
	avisos = AvisosSom.new()
	avisos.name = "AvisosSom"
	add_child(avisos)
	avisos.comecar(self)
	if de_volta:
		_restaurar_sonda(r)
	var m := TerrenoTeste.mundo()
	print("SONDA: %s (%s), %d lugares de estudo" % [m.nome, m.bioma, jogo.planeta.lugares.size()])
	if de_volta:
		print("SONDA: de volta do save: %s" % resumo())


# ---------------------------------------------------------------- o save (relatório §166)

## A partida como está agora, para o save. Só faz sentido na calma: o drone guardado, sem horda nem leitura.
func retrato() -> Dictionary:
	var an := corpo.andador
	var z := an.global_basis.z
	var revelados: Array[int] = []
	for l in jogo.planeta.lugares:
		if bool(l.get("revelado", false)):
			revelados.append(int(l["id"]))
	return {
		"xp": xp, "xp_total": xp_total, "compradas": compradas.duplicate(), "pendentes": pendentes.duplicate(),
		"estudados": estudados, "corpos": corpos, "corpos_perdidos": corpos_perdidos, "mortos": mortos(), "tempo": _t,
		"especies_vistas": especies_vistas.duplicate(), "especies_lidas": especies_lidas.duplicate(),
		"projetos_abertos": projetos_abertos.duplicate(), "final_id": final_id, "caixas_lidas": caixas_lidas,
		"consertos": consertos, "quer_conserto": quer_conserto,
		"lugares": jogo.partida.pesquisa.lugares.duplicate(), "revelados": revelados,
		# vencida e ainda na tela do fim, a sonda vai para o save já ficando no planeta (relatório §164)
		"estudado": jogo.partida.estudado or jogo.partida.venceu,
		"arquivo": ArquivoTerra.partida_atual(),
		"pos": an.global_position, "rumo": atan2(z.x, z.z), "olhar": Vector2(jogo.camera.yaw, jogo.camera.pitch),
		"vida": corpo.vida, "drone": drone.vida, "municao": armas.retrato(),
		"hora": dia_noite.hora, "noites": dia_noite.noites,
		"ninhos": jogo.ninhos.retrato() if jogo.ninhos else [], "destrocos": destrocos.retrato(),
	}


## Grava o save (`Salvo`), se ele está ligado e é calma (`forcar`: a vitória, na tela do fim). True se gravou.
func gravar(forcar := false) -> bool:
	_grava_t = 0.0
	if not Salvo.ligado or jogo == null or corpo == null or corpo.destruido:
		return false
	if not forcar and not calma():
		return false
	if not Salvo.gravar(TerrenoTeste.mundo(), retrato(), {"estudos": estudados, "tempo": _t}):
		return false
	gravados += 1
	print("SONDA: salvo (%s)" % resumo())
	return true


## A cada `GRAVA_A_CADA` s, grava se for calma; sem ela, tenta de novo a cada segundo.
func _vigiar_save(delta: float) -> void:
	if not Salvo.ligado:
		return
	_grava_t += delta
	if _grava_t >= GRAVA_A_CADA:
		_grava_t = GRAVA_A_CADA - 1.0
		if calma():
			gravar()


## Do save, antes do corpo: o que ele leva (as compradas) e a partida (os lugares, o último estudo, a experiência).
func _restaurar_partida(r: Dictionary) -> void:
	xp = int(r.get("xp", 0))
	xp_total = int(r.get("xp_total", 0))
	compradas.assign(r.get("compradas", []))
	estudados = int(r.get("estudados", 0))
	corpos = int(r.get("corpos", 1))
	corpos_perdidos = int(r.get("corpos_perdidos", 0))
	_t = float(r.get("tempo", 0.0))
	if _sim:
		_mortos0 = int(_sim.mortos()) - int(r.get("mortos", 0))
	especies_vistas.assign(r.get("especies_vistas", []))
	especies_lidas.assign(r.get("especies_lidas", []))
	projetos_abertos.assign(r.get("projetos_abertos", []))
	final_id = int(r.get("final_id", -1))
	caixas_lidas = int(r.get("caixas_lidas", 0))
	consertos = int(r.get("consertos", 0))
	var pa := jogo.partida
	pa.pesquisa.lugares.assign(r.get("lugares", []))
	pa.estudado = bool(r.get("estudado", false))
	var revelados: Array = r.get("revelados", [])
	for l in jogo.planeta.lugares:
		if revelados.has(int(l["id"])):
			l["revelado"] = true
	jogo.planeta.atualizar(pa.pesquisa.lugares)


## Do save, com o corpo e o resto montados: onde a sonda está, a vida, a munição, as peças ainda por instalar, a hora,
## os ninhos e os destroços.
func _restaurar_sonda(r: Dictionary) -> void:
	for id in compradas:
		if SO_DRONE.has(id):
			_aplicar(id)  # (as do drone: o `_novo_corpo` não as põe)
	corpo.vida = clampf(float(r.get("vida", corpo.vida_max)), 1.0, corpo.vida_max)
	drone.vida = clampf(float(r.get("drone", drone.vida_max)), 1.0, drone.vida_max)
	armas.restaurar(r.get("municao", {}))
	pendentes.assign(r.get("pendentes", []))
	quer_conserto = bool(r.get("quer_conserto", false))
	if _tem_trabalho():
		_retomar_t = RETOMA  # a base manda os drones de manutenção quando a calma se firmar
	var an := corpo.andador
	var p: Vector3 = r.get("pos", an.global_position)
	p.y = TerrenoTeste.altura(p.x, p.z)
	an.global_transform = Transform3D(Basis(Vector3.UP, float(r.get("rumo", 0.0))), p)
	an.vel = Vector3.ZERO
	an.cravar()
	corpo._livre = Vector3.INF  # (o esbarrão não a puxa de volta para a vaga)
	var olhar: Vector2 = r.get("olhar", Vector2(jogo.camera.yaw, jogo.camera.pitch))
	jogo.camera.yaw = olhar.x
	jogo.camera.pitch = olhar.y
	_docar()
	dia_noite.retomar(float(r.get("hora", dia_noite.hora)), int(r.get("noites", 0)))
	if jogo.ninhos:
		jogo.ninhos.restaurar(r.get("ninhos", []))
	destrocos.restaurar(r.get("destrocos", {}))
	if jogo.partida.estudado and final_id >= 0:
		lugar = _lugar_id(final_id)
		if not lugar.is_empty():
			_acender_feixe()  # o feixe do planeta estudado, de pé


# ---------------------------------------------------------------- os lugares

## Tira os lugares além de `LONGE_MAX` (o enxame não chega neles) e dá a cada um o nível e as medidas do modelo.
func _lugares() -> void:
	var p := jogo.planeta
	var fica: Array[Dictionary] = []
	for l in p.lugares:
		var pos: Vector3 = l["pos"]
		var d := Vector2(pos.x, pos.z).length()
		if d > LONGE_MAX:
			(l["visual"] as Node).queue_free()
			continue
		fica.append(l)
		var id := int(l["id"])
		_nivel_de[id] = clampi(1 + int((d - 60.0) / 100.0), 1, 4)
		var med := _medidas(l["visual"])
		_raio_de[id] = med.x
		_alto_de[id] = med.y
	p.lugares = fica
	_horas_dos_lugares()


## Cada lugar de nível 2 para cima pode só se ler de noite (`SO_NOITE`) ou só de dia (`SO_DIA`), pela semente do
## planeta; os de nível 1 sempre se leem. Pelo menos dois da noite e um do dia, quando há lugares para isso.
func _horas_dos_lugares() -> void:
	var semente := TerrenoTeste.mundo().semente
	var livres: Array[Dictionary] = []
	var noite := 0
	var dia := 0
	for l in jogo.planeta.lugares:
		l["quando"] = "sempre"
		if nivel_de(l) < 2:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = semente * 613 + int(l["id"]) * 37 + 5
		var x := rng.randf()
		if x < SO_NOITE:
			l["quando"] = "noite"
			noite += 1
		elif x < SO_NOITE + SO_DIA:
			l["quando"] = "dia"
			dia += 1
		else:
			livres.append(l)
	# os que faltam saem dos que sempre se leem, dos mais longe para os mais perto
	livres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return nivel_de(a) > nivel_de(b))
	while noite < 2 and not livres.is_empty():
		var ln: Dictionary = livres.pop_front()
		ln["quando"] = "noite"
		noite += 1
	while dia < 1 and not livres.is_empty():
		var ld: Dictionary = livres.pop_front()
		ld["quando"] = "dia"
		dia += 1


## O lugar dá para ler agora? (os de dia só de dia, os da noite só de noite; o último estudo, a qualquer hora)
func aberto(l: Dictionary) -> bool:
	if int(l["id"]) == final_id:
		return true
	var q := String(l.get("quando", "sempre"))
	if q == "sempre" or dia_noite == null:
		return true
	return (q == "noite") == dia_noite.noite()


## Os ids dos lugares fechados agora.
func _fechados() -> Array[int]:
	var r: Array[int] = []
	for l in jogo.planeta.lugares:
		if not aberto(l):
			r.append(int(l["id"]))
	return r


## O lugar não estudado e fechado agora mais perto, a até `raio` m (a dica "só se lê de noite"), ou vazio.
func lugar_fechado_perto(raio: float) -> Dictionary:
	var lidos := jogo.partida.pesquisa.lugares
	var melhor := {}
	var dm := raio
	for l in jogo.planeta.lugares:
		if lidos.has(int(l["id"])) or aberto(l):
			continue
		var d := _dist(l["pos"])
		if d < dm:
			dm = d
			melhor = l
	return melhor


## O raio no chão e a altura do modelo de um lugar (pela caixa das malhas).
func _medidas(v: Node3D) -> Vector2:
	var r := 1.5
	var y := 1.5
	var inv := v.global_transform.affine_inverse()
	for mi in v.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if g.mesh == null:
			continue
		var bb := g.get_aabb()
		var xf := inv * g.global_transform
		for i in 8:
			var q := xf * bb.get_endpoint(i)
			r = maxf(r, Vector2(q.x, q.z).length())
			y = maxf(y, q.y)
	return Vector2(minf(r, 8.0), minf(y, 8.0))


## O nível do lugar pela distância da base; o do último estudo é `FINAL_NIVEL`.
func nivel_de(l: Dictionary) -> int:
	if int(l["id"]) == final_id:
		return FINAL_NIVEL
	return int(_nivel_de.get(int(l["id"]), 1))


## O lugar não estudado e aberto agora mais perto da sonda, ou vazio.
func lugar_mais_perto() -> Dictionary:
	var fora := jogo.partida.pesquisa.lugares.duplicate()
	fora.append_array(_fechados())
	return jogo.planeta.mais_perto(onde(), fora)


## O lugar não estudado em que dá para soltar o drone agora (a sonda a até `PERTO` m da beira dele), ou vazio.
func lugar_perto() -> Dictionary:
	var l := lugar_mais_perto()
	if l.is_empty():
		return {}
	return l if _dist(l["pos"]) <= PERTO + float(_raio_de.get(int(l["id"]), 2.0)) else {}


## Onde a sonda está: o corpo, ou o drone sem corpo.
func onde() -> Vector3:
	if corpo and not corpo.destruido:
		return corpo.andador.global_position
	return drone.global_position if drone else Vector3.ZERO


## A calma (P5): a sonda andando pelo mapa sem nada acontecendo. Sem luta nem bando, o drone guardado, sem os drones
## de manutenção chegando ou trabalhando e sem inseto vivo a `livre` m (0: sem olhar os insetos).
func calma(livre := CALMA_LIVRE) -> bool:
	if corpo == null or corpo.destruido or luta or estado != Drone.GUARDADO or jogo.partida.fase == Partida.Fase.FIM:
		return false
	if manut == Manut.INDO or manut == Manut.CONSERTANDO or (bando and bando.ativo):
		return false
	return livre <= 0.0 or _sim == null or int(_sim.contar(onde(), livre)) == 0


func _dist(p: Vector3) -> float:
	var o := onde()
	return Vector2(p.x - o.x, p.z - o.z).length()


# ---------------------------------------------------------------- o corpo

## Um corpo novo na vaga do andador, já pilotado, com as melhorias compradas. As peças pedidas que os drones não
## chegaram a instalar a base põe nele.
func _novo_corpo() -> void:
	corpo = jogo._criar_maquina()
	corpo.destruida.connect(_corpo_caiu.bind(corpo))
	corpo.nome = "sonda"
	armas.novo_corpo(corpo)
	var an := corpo.andador
	_arma_e = an.metralhas[0]
	_canos_e = an.canos[0]
	# cru: uma metralhadora, sem foguetes; o que foi comprado entra em seguida
	an.metralhas.erase(_arma_e)
	an.canos.erase(_canos_e)
	an.mostrar("metralhadora2", false)
	corpo.sem_foguetes = true
	an.mostrar("foguetes", false)
	for id in compradas:
		if not SO_DRONE.has(id):
			_aplicar(id)
	for id in pendentes:
		compradas.append(id)
		_aplicar(id)
	pendentes.clear()
	quer_conserto = false
	corpo.vida = corpo.vida_max


func _aplicar(id: String) -> void:
	var an := corpo.andador
	match id:
		"metralhadora2":
			if not an.metralhas.has(_arma_e):
				an.metralhas.insert(0, _arma_e)
				an.canos.insert(0, _canos_e)  # o berço dela já mira com o outro (`Andador.armas`)
			an.mostrar("metralhadora2", true)
		"foguetes":
			corpo.sem_foguetes = false
			corpo.foguetes = corpo.foguetes_max()
			an.mostrar("foguetes", true)
		"blindagem":
			var mais := Num.ANDADOR_VIDA * 0.5
			corpo.vida_max += mais
			corpo.vida += mais
		"pernas":
			an.vel_frente = Andador.VEL_FRENTE * PERNAS
			an.vel_re = Andador.VEL_RE * PERNAS
			an.giro_max = Andador.GIRO * PERNAS
			an.acelera = Andador.ACELERA * PERNAS
		"corrida":
			an.vel_potencia = CORRIDA
			an.acelera_potencia = Andador.ACELERA * 2.0
		"drone_forte":
			drone.vida_max += DroneEstudo.VIDA * 0.5  # (somando: a bateria de cristal também soma)
			drone.vida += DroneEstudo.VIDA * 0.5
		"canhao", "morteiro", "minas", "lanca_chamas", "aranha", "apoio", "pulso":
			armas.instalar(id)
		# os projetos da Terra (P4); o cheiro de ninho e a solda de resina valem pela lista das compradas
		"casco":
			var mais_c := Num.ANDADOR_VIDA * CASCO
			corpo.vida_max += mais_c
			corpo.vida += mais_c
		"pontos_fracos":
			corpo.dano_bala = Num.ANDADOR_DANO * PONTOS_FRACOS
		"tripe":
			corpo.mordida_parte = TRIPE
		"bateria":
			drone.vida_max += DroneEstudo.VIDA * BATERIA
			drone.vida += DroneEstudo.VIDA * BATERIA


## Uma melhoria ou um projeto da Terra, pelo id.
func melhoria(id: String) -> Dictionary:
	for m in MELHORIAS:
		if m["id"] == id:
			return m
	return ArquivoTerra.projeto(id)


func _corpo_caiu(m: Pilotagem) -> void:
	if m != corpo or estado == Drone.CAIU:
		return
	fechar_menu()
	armas.corpo_caiu()
	corpos_perdidos += 1
	var estudando := estado == Drone.SAINDO or estado == Drone.ESTUDANDO
	if estado == Drone.GUARDADO or estado == Drone.VOLTANDO:
		drone.global_position = _doca() + Vector3(0, 0.4, 0)
	if estudando:
		_fim_das_ondas()
		_apagar_feixe()
		Som.toque3d(drone, "estudo_perdido", drone.global_position, -4.0, 10.0, 80.0)
	leitura = {}  # (a leitura de uma carcaça, se havia, se perde)
	_parar_laco()
	estado = Drone.PARA_BASE
	drone.presa_ativa = true
	drone.raio_ligado = false
	progresso = 0.0
	jogo.hud.avisar("CORPO DESTRUÍDO", "o drone volta à base para um corpo novo" + (": o estudo se perdeu" if estudando else ""))
	print("SONDA: corpo %d destruído; o drone volta à base" % corpos)


# ---------------------------------------------------------------- o laço

func _physics_process(delta: float) -> void:
	if jogo == null or drone == null or corpo == null or jogo.partida.fase == Partida.Fase.FIM:
		return
	_t += delta
	_vigiar_save(delta)
	if teste:
		xp = maxi(xp, TESTE_XP)  # sempre sobra para comprar
		if not _teste_avisado and jogo.hud_jogo:
			_teste_avisado = true
			print("SONDA: modo de teste, experiência %d" % xp)
			jogo.hud_jogo.noticia("modo de teste: experiência liberada", "dá para comprar todas as melhorias e armas no menu do drone")
	match estado:
		Drone.GUARDADO:
			_docar()
			if not luta:
				drone.vida = minf(drone.vida_max, drone.vida + SARA_DRONE * delta)
		Drone.SAINDO:
			_ondas(delta)
			if _voar(_na_orbita(delta), VOO, delta, false, 3.0):  # (a órbita anda: chegar perto basta)
				estado = Drone.ESTUDANDO
				drone.raio_ligado = true
		Drone.ESTUDANDO:
			_ondas(delta)
			_estudar(delta)
		Drone.LENDO:
			_ler(delta)
		Drone.VOLTANDO:
			# entra no peito pela frente: primeiro diante do encaixe, depois para dentro, de frente como a sonda
			var doca := _doca()
			var diante := doca - corpo.andador.casco.global_basis.z.normalized() * 1.4
			if drone.global_position.distance_to(diante) < 0.5 or drone.global_position.distance_to(doca) < 1.45:
				_entrando = true
			var chegou := _voar(doca if _entrando else diante, VOO, delta)
			if _entrando:
				drone.rotation.y = lerp_angle(drone.rotation.y, corpo.andador.global_rotation.y, minf(1.0, 8.0 * delta))
			if chegou and _entrando:
				_entrando = false
				estado = Drone.GUARDADO
				drone.presa_ativa = false
		Drone.PARA_BASE:
			if _voar(_sobre_a_base(), VOO_BASE, delta, true):
				estado = Drone.NA_BASE
				drone.presa_ativa = false
				_corpo_t = CORPO_TEMPO
		Drone.NA_BASE:
			drone.global_position = _sobre_a_base() + Vector3(0, sin(_t * 1.6) * 0.15, 0)
			_corpo_t -= delta
			if _corpo_t <= 0.0:
				corpos += 1
				_novo_corpo()
				estado = Drone.VOLTANDO
				drone.presa_ativa = false
				print("SONDA: corpo novo (%d)" % corpos)
	drone.suave = estado != Drone.GUARDADO  # solto, desenhado entre os passos (PLANO-SONDA §8)
	drone.voando = estado != Drone.GUARDADO
	if estado != Drone.VOLTANDO:
		_entrando = false
	drone.pulso = armas.tem.has("pulso")
	if not corpo.destruido:
		corpo.andador.luz_mente(estado == Drone.GUARDADO)
	# no estudo, os insetos do chão alcançam o drone; indo à base, alto, só quem voa
	drone.no_ar = estado == Drone.PARA_BASE or drone.global_position.y - TerrenoTeste.altura(drone.global_position.x, drone.global_position.z) > 3.5
	_manutencao(delta)
	if corpo.destruido:
		jogo.camera.seguir(drone.global_position + Vector3(0, -0.9, 0), Vector3.ZERO)  # sem corpo, a câmera vai com o drone
	_horda(delta)
	_base_fora_do_enxame()
	if jogo.partida.estudado:
		_feixe_subir()
	_carcaca_t -= delta
	if _carcaca_t <= 0.0:
		_carcaca_t = 0.25
		_carcaca = carcaca_desconhecida()
		_caixa = destrocos.perto() if destrocos else {}
	if menu and _pode_menu() != "":
		fechar_menu()


## A base nunca é atacada (GDD §2). A vespa-bomba vai ao prédio mais perto do mapa todo (no C++), e na sonda o único
## é o módulo, longe da luta: com ele no enxame, as bombas dos estudos de nível 4 e 5 voavam até lá e o derrubavam.
## Fora do enxame (a grade segue sólida: os insetos o contornam), a bomba vai ao alvo da onda, a sonda e o drone.
func _base_fora_do_enxame() -> void:
	var m: Predio = jogo.base.modulo if jogo.base else null
	if m != null and is_instance_valid(m) and m.estr_id >= 0:
		jogo.base.tirar_do_enxame(m)


func _docar() -> void:
	if corpo and not corpo.destruido:
		drone.global_position = _doca()
		drone.global_basis = corpo.andador.casco.global_basis.orthonormalized()  # (encaixado, inclina com o casco)


## Onde o drone se guarda: o encaixe no peito da sonda, com o olho para a frente (VISUAL-SONDA §7).
func _doca() -> Vector3:
	return corpo.andador.peca("Doca_Mente").global_position


## Um passo do drone até `alvo`; devolve se chegou (a até `chega` m). `alto`: voa pelo menos 5 m acima do chão.
func _voar(alvo: Vector3, vel: float, delta: float, alto := false, chega := 0.12) -> bool:
	var p := drone.global_position
	var d := alvo - p
	var l := d.length()
	if l < chega:
		drone.global_position = alvo
		return true
	var passo := minf(l, vel * delta * clampf(l / 3.0, 0.3, 1.0))
	var q := p + d / l * passo
	if alto:
		q.y = maxf(q.y, TerrenoTeste.altura(q.x, q.z) + 5.0)
	drone.global_position = q
	drone.rotation.x = lerp_angle(drone.rotation.x, 0.0, minf(1.0, 6.0 * delta))  # (sai do encaixe inclinado)
	drone.rotation.z = lerp_angle(drone.rotation.z, 0.0, minf(1.0, 6.0 * delta))
	if Vector2(d.x, d.z).length() > 0.3:
		drone.rotation.y = lerp_angle(drone.rotation.y, atan2(-d.x, -d.z), minf(1.0, 6.0 * delta))
	return false


func _sobre_a_base() -> Vector3:
	return jogo.base.modulo.centro() + Vector3(0, 7.0, 0)


## O ponto da órbita agora (gira com o tempo): fora do modelo, um pouco acima do meio dele.
func _na_orbita(delta: float) -> Vector3:
	_ang += ORBITA_GIRO * delta
	var id := int(lugar["id"])
	var r := float(_raio_de.get(id, 2.0)) + 2.5
	var c: Vector3 = lugar["pos"]
	var x := c.x + cos(_ang) * r
	var z := c.z + sin(_ang) * r
	var y := TerrenoTeste.altura(x, z) + ORBITA_ALTO + sin(_t * 1.3) * 0.2
	return Vector3(x, y, z)


# ---------------------------------------------------------------- o estudo

func _comecar_estudo(l: Dictionary) -> void:
	lugar = l
	nivel = nivel_de(l)
	total = tempo_estudo(nivel)
	progresso = 0.0
	ondas = 0
	insetos = 0
	longe = false
	estado = Drone.SAINDO
	drone.presa_ativa = true
	var c: Vector3 = l["pos"]
	_ang = atan2(drone.global_position.z - c.z, drone.global_position.x - c.x)
	_ondas_t = ONDA_PRIMEIRA
	_escolher_lados(c)
	if _sim:
		_campo = _sim.novo_campo(PackedVector3Array([c]), c, 6.0)
	Som.toque3d(drone, "escaner", drone.global_position, -4.0, 10.0, 80.0)
	_laco = Som.laco3d(drone, "estudo_loop", -9.0, 4.0, 40.0)
	if final():
		_acender_feixe()
		jogo.hud.avisar("A TRANSMISSÃO FINAL", "segure o drone por %d s: a maior horda vem" % int(total))
	jogo.hud_jogo.noticia("o drone saiu: %s, nível %d" % [l["nome"], nivel], "segure perto dele por %d s" % int(total))
	print("SONDA: estudo de %s, nível %d, %d s, a %d m da base" % [l["nome"], nivel, int(total), int(Vector2(c.x, c.z).length())])


## Os segundos do estudo de um nível (o escâner rápido encurta, relatório §151).
func tempo_estudo(n: int) -> float:
	return float(TEMPO[n - 1]) * (ESCANER_RAPIDO if compradas.has("escaner_rapido") else 1.0)


func _estudar(delta: float) -> void:
	drone.global_position = drone.global_position.lerp(_na_orbita(delta), 1.0 - exp(-5.0 * delta))
	drone.alvo = (lugar["pos"] as Vector3) + Vector3(0, float(_alto_de.get(int(lugar["id"]), 1.5)) * 0.4, 0)
	var d := Vector2(drone.alvo.x - drone.global_position.x, drone.alvo.z - drone.global_position.z)
	drone.rotation.y = atan2(-d.x, -d.y)
	longe = _dist(lugar["pos"]) > SEGURAR
	_feixe_subir()
	if longe:
		return
	progresso += delta
	if progresso >= total:
		_concluir()


## O estudo de agora é o último do planeta?
func final() -> bool:
	return not lugar.is_empty() and int(lugar["id"]) == final_id


func _concluir() -> void:
	var g := nivel * XP_NIVEL
	if String(lugar.get("quando", "")) == "noite":
		g = roundi(g * XP_NOITE)
	xp += g
	xp_total += g
	estudados += 1
	jogo.partida.pesquisa.lugares.append(int(lugar["id"]))
	jogo.planeta.atualizar(jogo.partida.pesquisa.lugares)
	estado = Drone.VOLTANDO
	drone.raio_ligado = false
	_parar_laco()
	_fim_das_ondas()
	Som.toque3d(drone, "escaneado", drone.global_position, -2.0, 12.0, 90.0)
	jogo.hud.avisar("ESTUDO TRANSMITIDO", "%s · +%d de experiência" % [lugar["nome"], g])
	print("SONDA: estudo concluído (%s, nível %d), +%d de experiência; %d ondas, %d insetos" % [lugar["nome"], nivel, g, ondas, insetos])
	# a transmissão (P4): o tipo do lugar entra no arquivo da Terra; o primeiro de um tipo abre um projeto
	var p := ArquivoTerra.estudou_lugar(String(lugar["tipo"]))
	if not p.is_empty():
		projetos_abertos.append(String(p["id"]))
		jogo.hud_jogo.cartao("A TERRA RESPONDEU", String(p["nome"]).to_upper(), ["%s · %d de experiência" % [p["texto"], int(p["custo"])],
			"no menu do conserto e das melhorias, nesta partida e nas próximas"], HudJogo.OURO)
		print("SONDA: a Terra respondeu: projeto %s" % p["id"])
	transmitir()
	if final():
		_vencer()
	elif estudados >= FINAL_DEPOIS and final_id < 0:
		_pedir_final()


## △ / E com o drone fora: ele volta e o estudo se perde.
func _chamar_de_volta() -> void:
	estado = Drone.VOLTANDO
	drone.raio_ligado = false
	progresso = 0.0
	_parar_laco()
	_fim_das_ondas()
	_apagar_feixe()
	Som.toque3d(drone, "estudo_perdido", drone.global_position, -4.0, 10.0, 80.0)
	jogo.hud_jogo.noticia("o drone voltou", "o estudo se perdeu")
	print("SONDA: drone chamado de volta; o estudo se perdeu")


func _parar_laco() -> void:
	if is_instance_valid(_laco):
		_laco.stop()
		_laco.queue_free()
	_laco = null


# ---------------------------------------------------------------- a horda

## Os lados de onde as ondas vêm: dois (níveis 1 e 2) ou três, longe da base e dentro do território.
func _escolher_lados(c: Vector3) -> void:
	_lados.clear()
	var n := 2 if nivel <= 2 else 3
	var a0 := randf() * TAU
	for k in n:
		var a := a0 + TAU * k / n
		for tentativa in 12:
			var dir := Vector3(cos(a), 0, sin(a))
			var p := c + dir * SAIDA
			var r := Vector2(p.x, p.z).length()
			var lim := minf(TerrenoTeste.mundo().raio_serra(p.x, p.z) - 15.0, Num.TERRITORIO - 20.0)
			if r < lim and r > 90.0:
				_lados.append(dir)
				break
			a += 0.5
	if _lados.is_empty():
		var para_fora := Vector3(c.x, 0, c.z).normalized()
		_lados.append(-para_fora if para_fora.length() > 0.1 else Vector3.FORWARD)


func _ondas(delta: float) -> void:
	_ondas_t -= delta
	if _ondas_t > 0.0 or _sim == null:
		return
	_ondas_t = randf_range(ONDA_A_CADA.x, ONDA_A_CADA.y)
	var n := roundi(ONDA[nivel - 1] * pow(1.15, ondas))
	var dir := _lados[ondas % _lados.size()]
	var c: Vector3 = lugar["pos"]
	var de := c + dir * SAIDA
	de.y = TerrenoTeste.altura(de.x, de.z)
	var id: int = _sim.nova_onda(de, _campo)
	var mist: Array = MISTURA[nivel - 1]
	var soltos := 0
	var vindas: Array[int] = []
	for esp in mist.size():
		var k := roundi(n * float(mist[esp]))
		if k > 0:
			_sim.soltar_frente(k, de, Vector3(-dir.z, 0, dir.x), 22.0, 10.0, esp)
			soltos += k
			vindas.append(esp)
	_sim.investir(id)
	ondas += 1
	onda_nasceu.emit(de)
	insetos += soltos
	apresentar(vindas)
	luta = true
	_luta_t = 0.0
	if jogo.partida.fase != Partida.Fase.HORDA:
		jogo.partida.fase = Partida.Fase.HORDA  # (a música da horda; sem `mudou`: nada do ciclo do jogo grande)
	if ondas == 1:
		jogo.hud.avisar("ELES VIERAM", "segure o drone")
	print("SONDA: onda %d, %d insetos" % [ondas, soltos])


## Acabou o estudo (pronto, chamado de volta ou o corpo caiu): não vêm mais ondas; a que veio vai atrás da sonda.
func _fim_das_ondas() -> void:
	_ondas_t = INF
	_luta_t = 0.0
	_segue_t = 0.0
	if not luta:
		_campo_fora()


## A horda depois do estudo vai atrás da sonda (relatório §167: com o campo no lugar, os que sobravam giravam em
## volta da pedra estudada por minutos). Desiste quando a sonda se afasta `DESISTE` m do lugar, quando acaba, com o
## corpo caído ou depois de `DESISTE_T` s.
func _horda(delta: float) -> void:
	if not luta or estado == Drone.SAINDO or estado == Drone.ESTUDANDO:
		return
	_luta_t += delta
	var restam := int(_sim.vivos()) + int(_sim.na_fila()) if _sim else 0
	var sem_corpo := corpo == null or corpo.destruido
	var fugiu := _dist(lugar["pos"]) > DESISTE
	if not sem_corpo and _sim and _campo >= 0:
		_segue_t -= delta
		if _segue_t <= 0.0:
			_segue_t = HORDA_SEGUE
			_sim.definir_campo(_campo, PackedVector3Array([onde()]))
	if restam == 0 or fugiu or sem_corpo or _luta_t > DESISTE_T:
		luta = false
		if restam > 0 and _sim:
			_sim.recuar((lugar["pos"] as Vector3) + _lados[0] * (SAIDA + 40.0))
		_campo_fora()
		jogo.hud_jogo.noticia("a horda desistiu" if restam > 0 else "o lugar ficou quieto", "%d insetos mortos até aqui" % mortos())
		print("SONDA: a horda acabou (%s, %d s depois do estudo)" % ["fugiu" if fugiu else ("todos mortos" if restam == 0 else ("o corpo caiu" if sem_corpo else "tempo")), roundi(_luta_t)])


func _campo_fora() -> void:
	if _sim and _campo >= 0:
		_sim.apagar_campos()
	_campo = -1
	if jogo.partida.fase == Partida.Fase.HORDA:
		jogo.partida.fase = Partida.Fase.CALMA


func _drone_mordido(_dano: float) -> void:
	if drone.vida > 0.0 or estado == Drone.CAIU:
		return
	estado = Drone.CAIU
	drone.presa_ativa = false
	drone.raio_ligado = false
	_parar_laco()
	_ondas_t = INF
	leitura = {}
	fechar_menu()
	EfeitosTiro.explosao(self, drone.global_position, 0.9)
	Som.toque3d(self, Som.variacao("explosao", 2), drone.global_position, 0.0, 14.0, 160.0)
	drone.visible = false
	print("SONDA: o drone caiu; a sonda acabou (%s)" % resumo())
	jogo.partida.perder("O drone escaneador caiu: a sonda acabou.")


func mortos() -> int:
	if _mortos_fim >= 0:
		return _mortos_fim  # (a conta para no fim da partida: a tela do fim e o arquivo dizem o mesmo)
	return (int(_sim.mortos()) - _mortos0) if _sim else 0


func resumo() -> String:
	return "%d lugar%s estudado%s · %d de experiência · %d corpo%s · %d insetos mortos" % [estudados, "" if estudados == 1 else "es",
		"" if estudados == 1 else "s", xp_total, corpos, "" if corpos == 1 else "s", mortos()]


# ---------------------------------------------------------------- o arquivo da Terra (P4, relatório §163)

## A transmissão (cada estudo e cada carcaça lida): o que a partida tem até aqui vai para o registro dela no arquivo
## da Terra, que grava na hora.
func transmitir() -> void:
	Som.ui("transmissao", -12.0)
	ArquivoTerra.anotar_partida(_registro())


func _registro() -> Dictionary:
	return {"estudos": estudados, "xp": xp_total, "mortos": mortos(), "corpos": corpos, "tempo": roundi(_t)}


## A partida acabou, vencida ou perdida (`Partida.acabou`): o registro final dela no arquivo.
func _acabou(_motivo: String) -> void:
	_mortos_fim = mortos()
	var r := _registro()
	r["acabou"] = true
	r["venceu"] = jogo.partida.venceu or jogo.partida.estudado  # (ficou e caiu depois: o planeta segue vencido)
	ArquivoTerra.anotar_partida(r)
	if not jogo.partida.venceu:
		_apagar_feixe()
	# o save (relatório §166): perdida, some; vencida, a sonda vai para ele já ficando no planeta estudado
	if jogo.partida.venceu:
		gravar(true)
	elif Salvo.ligado:
		Salvo.apagar()
	print("SONDA: a partida acabou %s: %s" % ["vencida" if jogo.partida.venceu else "perdida", resumo()])


## A primeira vez que cada espécie vem nesta partida, a tela a apresenta: as lidas, uma a uma, com a vida e o ponto
## fraco; as desconhecidas, juntas num cartão só.
func apresentar(esps: Array[int]) -> void:
	var lidas_aqui: Array[String] = []
	var desconhecidas := 0
	for e in esps:
		if especies_vistas.has(e):
			continue
		especies_vistas.append(e)
		if ArquivoTerra.tem_especie(e):
			var d: Dictionary = ArquivoTerra.ESPECIES[e]
			lidas_aqui.append(String(d["nome"]))
			jogo.hud_jogo.cartao("NA HORDA", String(d["nome"]).to_upper(), [ArquivoTerra.vida_texto(e), "ponto fraco: %s" % d["fraco"]], HudJogo.AZUL)
		else:
			desconhecidas += 1
	if desconhecidas > 0:
		jogo.hud_jogo.cartao("NA HORDA", "ESPÉCIE DESCONHECIDA" if desconhecidas == 1 else "%d ESPÉCIES DESCONHECIDAS" % desconhecidas,
			["leia uma carcaça depois da luta"], HudJogo.LARANJA)
	if not lidas_aqui.is_empty() or desconhecidas > 0:
		print("SONDA: na horda pela primeira vez: %s%s" % [", ".join(lidas_aqui), "%s%d desconhecida%s" % [", " if not lidas_aqui.is_empty() else "",
			desconhecidas, "" if desconhecidas == 1 else "s"] if desconhecidas > 0 else ""])


## A carcaça mais perto da sonda, a até `LER_PERTO` m, de uma espécie que o arquivo não tem: {"pos", "esp"}, ou vazio.
func carcaca_desconhecida() -> Dictionary:
	if _sim == null or corpo == null or corpo.destruido:
		return {}
	var o := onde()
	var q: PackedFloat32Array = _sim.carcacas_perto(o, LER_PERTO)
	var melhor := {}
	var dm := INF
	for i in range(0, q.size() - 3, 4):
		var esp := int(q[i + 3])
		if ArquivoTerra.tem_especie(esp):
			continue
		var d := Vector2(q[i] - o.x, q[i + 2] - o.z).length()
		if d < dm:
			dm = d
			melhor = {"pos": Vector3(q[i], q[i + 1], q[i + 2]), "esp": esp}
	return melhor


## △ perto de uma carcaça desconhecida, com o drone guardado e nenhum lugar perto: o drone sai e a lê. Não chama ondas,
## mas a horda que ficou do estudo pode morder; longe dela (`SEGURAR`), a leitura para.
func _comecar_leitura(c: Dictionary) -> void:
	leitura = c
	lidas = 0.0
	leitura_longe = false
	estado = Drone.LENDO
	drone.presa_ativa = true
	Som.toque3d(drone, "escaner", drone.global_position, -6.0, 10.0, 60.0)
	jogo.hud_jogo.noticia("o drone saiu: lê a carcaça", "%d s parado em cima dela · a horda que ficou ainda morde" % int(LER))
	print("SONDA: leitura de uma carcaça (%s) a %d m" % [EnxameNo.NOMES[int(c["esp"])], roundi(_dist(c["pos"]))])


func _ler(delta: float) -> void:
	var c: Vector3 = leitura["pos"]
	var alvo := c + Vector3(0, float(leitura.get("alto", LER_ALTO)), 0)
	var em_cima := drone.global_position.distance_to(alvo) < 0.7
	if em_cima:
		drone.global_position = drone.global_position.lerp(alvo + Vector3(0, sin(_t * 1.3) * 0.12, 0), 1.0 - exp(-4.0 * delta))
	else:
		_voar(alvo, VOO, delta, false, 0.5)
	drone.raio_ligado = em_cima
	drone.alvo = c
	leitura_longe = _dist(c) > SEGURAR
	if not em_cima or leitura_longe:
		return
	lidas += delta
	if lidas >= float(leitura.get("t", LER)):
		_leu()


func _leu() -> void:
	if leitura.has("destroco"):
		_leu_caixa(int(leitura["destroco"]))
		return
	var esp := int(leitura["esp"])
	leitura = {}
	estado = Drone.VOLTANDO
	drone.raio_ligado = false
	if ArquivoTerra.ler_especie(esp, TerrenoTeste.mundo().nome):
		especies_lidas.append(esp)
	xp += LER_XP
	xp_total += LER_XP
	transmitir()
	var d: Dictionary = ArquivoTerra.ESPECIES[esp]
	Som.toque3d(drone, "escaneado", drone.global_position, -4.0, 12.0, 90.0)
	jogo.hud.avisar("ESPÉCIE CATALOGADA", "%s · +%d de experiência" % [d["nome"], LER_XP])
	jogo.hud_jogo.cartao("ESPÉCIE CATALOGADA", String(d["nome"]).to_upper(), [ArquivoTerra.vida_texto(esp), "ponto fraco: %s" % d["fraco"]], HudJogo.VERDE)
	print("SONDA: espécie catalogada: %s, +%d de experiência; o arquivo tem %d espécies" % [EnxameNo.NOMES[esp], LER_XP, ArquivoTerra.especies_lidas()])


## △ de novo na leitura: o drone volta e ela para.
func _cancelar_leitura() -> void:
	var o_que := "da caixa-preta" if leitura.has("destroco") else "da carcaça"
	leitura = {}
	estado = Drone.VOLTANDO
	drone.raio_ligado = false
	jogo.hud_jogo.noticia("o drone voltou", "a leitura %s parou" % o_que)
	print("SONDA: leitura cancelada")


## △ perto de um destroço (P5): o drone sai e lê a caixa-preta em `Destrocos.LER` s, parado em cima dele. Não chama
## ondas; longe dele (`SEGURAR`), a leitura para.
func _comecar_caixa(d: Dictionary) -> void:
	leitura = {"pos": d["topo"], "destroco": int(d["k"]), "t": Destrocos.LER, "alto": Destrocos.LER_ALTO}
	lidas = 0.0
	leitura_longe = false
	estado = Drone.LENDO
	drone.presa_ativa = true
	Som.toque3d(drone, "escaner", drone.global_position, -6.0, 10.0, 60.0)
	jogo.hud_jogo.noticia("o drone saiu: lê a caixa-preta", "%d s parado em cima do destroço" % int(Destrocos.LER))
	print("SONDA: leitura da caixa-preta do destroço %d a %d m" % [int(d["k"]), roundi(_dist(d["pos"]))])


## A caixa-preta lida: o diário da sonda que caiu, o que sobrou nela (repõe na hora, sem os drones da base) e o lugar
## para onde ela ia (na bússola).
func _leu_caixa(k: int) -> void:
	leitura = {}
	estado = Drone.VOLTANDO
	drone.raio_ligado = false
	caixas_lidas += 1
	var d: Dictionary = destrocos.lista[k]
	var linha := destrocos.ler(k)
	var sobrou := "nada que faltasse"
	if corpo and not corpo.destruido and armas.falta_repor():
		sobrou = armas.resumo_repor()
		armas.repor()
		Som.toque3d(corpo.andador, "municao_repor", corpo.andador.global_position, -4.0, 10.0, 60.0)
	var l := destrocos.revelar(k)
	var ia := "ela não ia a lugar nenhum que falte"
	if not l.is_empty():
		var lp: Vector3 = l["pos"]
		ia = "ela ia a %s, a %d m daqui: na bússola" % [l["nome"], roundi(_dist(lp))]
	Som.toque3d(drone, "escaneado", drone.global_position, -4.0, 12.0, 90.0)
	jogo.hud.avisar("CAIXA-PRETA LIDA", "a sonda %d caiu aqui" % int(d["sonda"]))
	jogo.hud_jogo.cartao("CAIXA-PRETA · SONDA %d" % int(d["sonda"]), "O DIÁRIO DELA", ["“%s”" % linha, "o que sobrou nela: %s" % sobrou, ia],
		HudJogo.FERRUGEM, Destrocos.CARTAO)
	print("SONDA: caixa-preta do destroço %d lida (sonda %d): \"%s\"; sobrou: %s; %s" % [k, int(d["sonda"]), linha, sobrou,
		("revelou %s (id %d) a %d m da sonda" % [l["nome"], int(l["id"]), roundi(_dist(l["pos"]))]) if not l.is_empty() else "nenhum lugar"])


## Depois de `FINAL_DEPOIS` estudos, a Terra pede o último: o lugar não lido de nível mais alto, o mais longe da base.
## (Sem nenhum não lido, o mais alto dos lidos volta a ser lido.)
func _pedir_final() -> void:
	var lidos := jogo.partida.pesquisa.lugares
	var melhor := {}
	var chave := -INF
	for l in jogo.planeta.lugares:
		var p: Vector3 = l["pos"]
		var c := float(_nivel_de.get(int(l["id"]), 1)) * 10000.0 + Vector2(p.x, p.z).length()
		if lidos.has(int(l["id"])):
			c -= 1e6
		if c > chave:
			chave = c
			melhor = l
	if melhor.is_empty():
		return
	final_id = int(melhor["id"])
	lidos.erase(final_id)
	jogo.planeta.atualizar(lidos)
	var pf: Vector3 = melhor["pos"]
	var mc := jogo.base.modulo.centro()
	Som.ui("transmissao", -8.0)
	jogo.hud.avisar("A TERRA PEDE O ÚLTIMO ESTUDO", "%s · a %d m · dourado na bússola" % [melhor["nome"], roundi(_dist(pf))])
	jogo.hud_jogo.cartao("A TERRA PEDE O ÚLTIMO ESTUDO", String(melhor["nome"]).to_upper(), ["a %d m da base, a %s · lê-se a qualquer hora" % [
		roundi(Vector2(pf.x - mc.x, pf.z - mc.z).length()), jogo.partida.nome_lado(atan2(pf.z - mc.z, pf.x - mc.x))],
		"%d s com a horda do nível %d, enquanto a transmissão final sobe" % [int(tempo_estudo(FINAL_NIVEL)), FINAL_NIVEL]], HudJogo.OURO)
	print("SONDA: a Terra pede o último estudo: %s (id %d, nível %d pela distância), a %d m da base" % [melhor["nome"], final_id,
		int(_nivel_de.get(final_id, 1)), roundi(Vector2(pf.x, pf.z).length())])


## Da tela da vitória (relatório §164): a sonda fica no planeta. A conta dos mortos volta a andar, o feixe fica de pé
## como marco e o drone termina de voltar ao corpo.
func ficar() -> void:
	_mortos_fim = -1
	jogo.hud_jogo.noticia("a sonda fica no planeta estudado", "o feixe fica de pé; a pausa leva ao próximo planeta")
	print("SONDA: fica no planeta estudado: %s" % resumo())


## O último estudo vencido: o planeta está estudado. A horda que sobrou recua e a partida acaba bem.
func _vencer() -> void:
	progresso = total
	_feixe_subir()
	if _sim and luta:
		_sim.recuar((lugar["pos"] as Vector3) + _lados[0] * (SAIDA + 40.0))
	luta = false
	_campo_fora()
	Som.ui("vinheta_relatorio", -6.0)
	print("SONDA: o último estudo transmitido: o planeta está estudado")
	jogo.partida.vencer("A transmissão final chegou à Terra.")


## A tela do fim: o resumo da partida e o que foi à Terra (os nomes das espécies lidas e dos projetos abertos).
func fim_resumo() -> Dictionary:
	var m := TerrenoTeste.mundo()
	var seg := roundi(_t)
	return {
		"planeta": "%s · %s" % [m.nome, m.nome_bioma()],
		"linhas": [["tempo", "%d min %02d s" % [seg / 60, seg % 60]], ["estudos", str(estudados)], ["experiência", str(xp_total)],
			["insetos mortos", str(mortos())], ["corpos perdidos", str(corpos_perdidos)]],
		"especies": especies_lidas.map(func(e: int) -> String: return String(ArquivoTerra.ESPECIES[e]["nome"])),
		"projetos": projetos_abertos.map(func(id: String) -> String: return String(ArquivoTerra.projeto(id)["nome"])),
	}


## O feixe da transmissão final: um cilindro claro que sobe do lugar até o céu com o andamento do último estudo.
func _acender_feixe() -> void:
	_apagar_feixe()
	_feixe = MeshInstance3D.new()
	_feixe.name = "FeixeFinal"
	var cil := CylinderMesh.new()
	cil.top_radius = 1.6
	cil.bottom_radius = 2.2
	cil.height = 1.0
	cil.radial_segments = 16
	cil.rings = 1
	cil.cap_top = false
	cil.cap_bottom = false
	_feixe.mesh = cil
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.9, 1.6, 2.0, 0.5)
	mat.set("disable_fog", true)  # (de longe, a névoa não come o feixe)
	_feixe.material_override = mat
	_feixe_mat = mat
	_feixe_em = lugar["pos"]
	_feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe.top_level = true
	add_child(_feixe)
	_feixe_subir()


func _feixe_subir() -> void:
	var estudado := jogo.partida.estudado  # (a sonda ficou no planeta: o feixe é um marco, no alto e pulsando)
	if _feixe == null or not (final() or estudado):
		return
	var k := 1.0 if estudado else clampf(progresso / maxf(total, 1.0), 0.0, 1.0)
	var alto := lerpf(4.0, FEIXE_ALTO, k)
	var c := _feixe_em
	var larg := 1.0 + 0.08 * sin(_t * 9.0)
	_feixe.global_transform = Transform3D(Basis.from_scale(Vector3(larg, alto, larg)), c + Vector3(0, alto * 0.5, 0))
	_feixe_mat.albedo_color.a = 0.4 + 0.15 * sin(_t * 5.0)


func _apagar_feixe() -> void:
	if jogo and jogo.partida.estudado:
		return  # o feixe do planeta estudado fica de pé
	if is_instance_valid(_feixe):
		_feixe.queue_free()
	_feixe = null


# ---------------------------------------------------------------- o conserto (relatório §150)

## Pede o conserto do corpo aos drones de manutenção. "" se o pedido saiu; senão, por quê.
func pedir_conserto() -> String:
	if corpo == null or corpo.destruido:
		return "sem corpo"
	if not corpo.ferida() and not armas.falta_repor():
		return "o corpo está inteiro e nada falta"
	if luta:
		return "não no meio da luta"
	if estado != Drone.GUARDADO:
		return "só com o drone guardado no corpo"
	if quer_conserto:
		return "o conserto já foi pedido"
	quer_conserto = true
	_chamar_manut()
	jogo.hud_jogo.noticia("conserto pedido", "os drones de manutenção vêm da base · uns %d s" % ceili(_falta_manut() / MANUT_VEL))
	print("SONDA: conserto pedido (corpo %d de %d; repor: %s), os drones a %d m" % [int(corpo.vida), int(corpo.vida_max), armas.resumo_repor(), roundi(_falta_manut())])
	return ""


## Manda os drones de manutenção à sonda (se já não vêm), com o que estiver pedido: as peças e o conserto.
func _chamar_manut() -> void:
	_retomar_t = -1.0
	if manut == Manut.INDO or manut == Manut.CONSERTANDO:
		return
	if _manut.is_empty():
		var b := _sobre_a_base()
		for k in MANUT_N:
			var d := DroneManutencao.new()
			d.name = "DroneManutencao%d" % k
			add_child(d)
			d.global_position = b + Vector3((k - 0.5) * 1.8, 0.0, 0.0)
			_manut.append(d)
	manut = Manut.INDO  # (os que voltavam dão meia-volta)
	_instala_t = 0.0
	if quer_conserto and armas.falta_repor():
		_chamar_carga()
	Som.ui("ui_clique")


## O drone de carga sai da base com a caixa (ou dá meia-volta, se voltava cheio).
func _chamar_carga() -> void:
	if _carga != null:
		if _carga.cheia:
			_carga_volta = false
		return
	_carga = DroneCarga.new()
	_carga.name = "DroneCarga"
	add_child(_carga)
	_carga.global_position = _sobre_a_base() + Vector3(0, 0.8, 2.2)
	_carga_volta = false


## Onde o drone de carga para: em cima da traseira da sonda (os morteiros), longe do giro da torre. Chegando, alto; na
## hora de repor, baixo, com a caixa quase encostando nos tubos.
func _vaga_carga(baixa: bool) -> Vector3:
	var y := 0.98 + DroneCarga.ALTURA  # os morteiros subiram com o teto (VISUAL-SONDA §9.1)
	return corpo.andador.casco.to_global(Vector3(0, y if baixa else y + 2.2, 2.0))


## A caixa já desceu: a reposição pode começar.
func _carga_pronta() -> bool:
	return _carga != null and _carga.cheia and not _carga_volta and _carga.global_position.distance_to(_vaga_carga(true)) < 0.35


## A vez da reposição no trabalho dos drones: as peças e o conserto vêm antes.
func _vez_de_repor() -> bool:
	return pendentes.is_empty() and quer_conserto and corpo != null and not corpo.destruido and not corpo.ferida() and armas.falta_repor()


func _mover_carga(delta: float) -> void:
	if _carga == null:
		return
	var vai := (manut == Manut.INDO or manut == Manut.CONSERTANDO) and not _carga_volta and corpo != null and not corpo.destruido
	if not vai:
		if _carga.voar(_sobre_a_base(), MANUT_VEL, delta, true, 1.5):
			_carga.queue_free()
			_carga = null
			_carga_volta = false
		return
	var baixa := manut == Manut.CONSERTANDO and parada and _vez_de_repor()
	var alvo := _vaga_carga(baixa)
	var perto := _carga.global_position.distance_to(alvo) < 4.0
	_carga.voar(alvo, 2.5 if baixa and perto else MANUT_VEL, delta, not perto, 0.3)
	if perto:
		_carga.rotation.y = lerp_angle(_carga.rotation.y, corpo.andador.global_rotation.y, minf(1.0, 4.0 * delta))


## O trabalho que falta aos drones de manutenção.
func _tem_trabalho() -> bool:
	return not pendentes.is_empty() or (quer_conserto and corpo != null and not corpo.destruido and (corpo.ferida() or armas.falta_repor()))


func _manutencao(delta: float) -> void:
	# a sonda parada? (pelo passo do corpo neste quadro)
	var p := corpo.andador.global_position if not corpo.destruido else Vector3.INF
	parada = p.is_finite() and _pos_antes.is_finite() and Vector2(p.x - _pos_antes.x, p.z - _pos_antes.z).length() / maxf(delta, 0.0001) < PARADA
	_pos_antes = p
	var calmo := not corpo.destruido and not luta and estado == Drone.GUARDADO
	if manut == Manut.INDO or manut == Manut.CONSERTANDO:
		var por := ""
		if corpo.destruido:
			por = "o corpo caiu"
		elif luta:
			por = "a horda veio"
		elif estado != Drone.GUARDADO:
			por = "o drone saiu"
		if por != "":
			_manut_volta("os drones de manutenção voltaram à base", por + (": o pedido fica para quando acalmar" if _tem_trabalho() else ""), true)
	# o pedido que parou no meio: com a calma, a base manda de novo
	if _retomar_t >= 0.0 and (manut == Manut.NADA or manut == Manut.VOLTANDO):
		if not _tem_trabalho():
			_retomar_t = -1.0
		elif calmo:
			_retomar_t -= delta
			if _retomar_t <= 0.0:
				retomadas += 1
				_chamar_manut()
				jogo.hud_jogo.noticia("a base manda os drones de novo", _resumo_pedido())
				print("SONDA: a base manda os drones de novo (%s)" % _resumo_pedido())
		else:
			_retomar_t = RETOMA
	match manut:
		Manut.INDO:
			var todos := true
			for k in _manut.size():
				if not _manut[k].voar(_vaga_manut(k), MANUT_VEL, delta, true, 0.6):
					todos = false
			if todos:
				manut = Manut.CONSERTANDO
				_instala_t = 0.0
				jogo.hud_jogo.noticia("os drones de manutenção chegaram", "com a sonda parada, eles trabalham")
		Manut.CONSERTANDO:
			var c := corpo.andador.casco.global_position
			for k in _manut.size():
				var d := _manut[k]
				d.voar(_vaga_manut(k), MANUT_VEL, delta, false, 0.6)
				d.rotation.y = lerp_angle(d.rotation.y, atan2(-(c.x - d.global_position.x), -(c.z - d.global_position.z)), minf(1.0, 5.0 * delta))
				d.soldando = parada
				d.ponto_solda = _solda_manut(k)
			if parada:
				if not pendentes.is_empty():
					_instala_t += delta
					if _instala_t >= INSTALA:
						_instala_t = 0.0
						var id: String = pendentes.pop_front()
						compradas.append(id)
						_aplicar(id)
						instaladas += 1
						var m := melhoria(id)
						Som.toque3d(corpo.andador, "obra_pronta", corpo.andador.global_position, -6.0, 10.0, 80.0)
						jogo.hud_jogo.noticia("instalado: %s" % String(m["nome"]).to_lower(), String(m["texto"]))
						print("SONDA: instalado %s" % id)
				elif quer_conserto and corpo.ferida():
					var q := minf(MANUT_CONSERTA * _solda() * delta, corpo.vida_max - corpo.vida)
					corpo.consertar(q)
					conserto_feito += q
				elif quer_conserto and armas.falta_repor():
					# o que se gastou: a munição (relatório §157), as minas, a aranha e os drones de apoio caídos (§155).
					# Vem na caixa do drone de carga (§159): a reposição só anda com ela embaixo.
					if _carga == null:
						_chamar_carga()
					elif _carga_pronta():
						_instala_t += delta
					if _instala_t >= REPOE / _solda():
						_instala_t = 0.0
						var o_que := armas.resumo_repor()
						armas.repor()
						reposicoes += 1
						cargas += 1
						_carga.entregar()
						_carga_volta = true
						jogo.hud_jogo.noticia("reposto", o_que)
						print("SONDA: reposto %s" % o_que)
			if not _tem_trabalho():
				var sub := "pronto"
				if quer_conserto:
					consertos += 1
					sub = "corpo consertado: %d de %d de vida" % [roundi(corpo.vida), roundi(corpo.vida_max)]
					Som.toque3d(corpo.andador, "obra_pronta", corpo.andador.global_position, -6.0, 10.0, 80.0)
				quer_conserto = false
				_manut_volta("os drones de manutenção voltam à base", sub)
		Manut.VOLTANDO:
			var todos := true
			for d in _manut:
				d.soldando = false
				if not d.voar(_sobre_a_base(), MANUT_VEL, delta, true, 1.5):
					todos = false
			if todos:
				for d in _manut:
					d.queue_free()
				_manut.clear()
				manut = Manut.NADA
	_mover_carga(delta)


## O conserto e a reposição andam `SOLDA` vezes mais rápido com a solda de resina (P4).
func _solda() -> float:
	return SOLDA if compradas.has("solda") else 1.0


## Os drones de manutenção voltam à base; `parou`: no meio do trabalho, que fica para a calma.
func _manut_volta(titulo: String, sub: String, parou := false) -> void:
	manut = Manut.VOLTANDO
	_instala_t = 0.0
	for d in _manut:
		d.soldando = false
	if parou and _tem_trabalho():
		_retomar_t = RETOMA
	jogo.hud_jogo.noticia(titulo, sub)
	print("SONDA: %s (%s); %d de vida devolvidos, %d peças instaladas até aqui" % [titulo, sub, roundi(conserto_feito), instaladas])


## "2 peças e o conserto"
func _resumo_pedido() -> String:
	var partes: Array[String] = []
	if not pendentes.is_empty():
		partes.append("%d peça%s" % [pendentes.size(), "" if pendentes.size() == 1 else "s"])
	if quer_conserto:
		partes.append("o conserto" if corpo == null or corpo.destruido or corpo.ferida() or not armas.falta_repor() else "o que falta")
	return " e ".join(partes)


## Onde o drone de manutenção `k` fica soldando: um de cada lado do casco, acima dele.
func _vaga_manut(k: int) -> Vector3:
	var a := corpo.andador
	var lado := -1.0 if k % 2 == 0 else 1.0
	return a.casco.global_position + a.global_basis.x * lado * 1.9 + Vector3(0, 1.5, 0)


## Onde o feixe da solda do drone `k` encosta: no lado do casco que ele cuida.
func _solda_manut(k: int) -> Vector3:
	var a := corpo.andador
	var lado := -1.0 if k % 2 == 0 else 1.0
	return a.casco.global_position + a.global_basis.x * lado * 0.65 + Vector3(0, 0.25, 0)


## Quanto falta para os drones de manutenção chegarem (m).
func _falta_manut() -> float:
	if _manut.is_empty() or corpo == null or corpo.destruido:
		return 0.0
	return _manut[0].global_position.distance_to(_vaga_manut(0))


# ---------------------------------------------------------------- as melhorias

## "" se dá para abrir as melhorias agora; senão, por que não.
func _pode_menu() -> String:
	if corpo == null or corpo.destruido:
		return "sem corpo: espere o corpo novo"
	if estado != Drone.GUARDADO:
		return "só com o drone guardado no corpo"
	if luta:
		return "não no meio da luta"
	return ""


func abrir_menu() -> void:
	menu = true
	sel = 0
	corpo.auto = true  # a sonda para enquanto escolhe (o controle vai para a lista)
	corpo.auto_comando = Vector2.ZERO
	corpo.auto_mira = Vector3.INF
	corpo.auto_metralha = false
	corpo.auto_foguete = false
	Som.ui("ui_clique")


func fechar_menu() -> void:
	if not menu:
		return
	menu = false
	if corpo:
		corpo.auto = false


## A linha `sel` da lista: a 0 é o conserto; as outras, as melhorias e os projetos da Terra (os fechados não se
## compram). Comprada, a peça entra nos pedidos e os drones de manutenção a trazem da base (relatório §151).
func comprar() -> void:
	if sel == 0:
		var por := pedir_conserto()
		if por != "":
			Som.ui("ui_negado")
			jogo.hud_jogo.noticia("conserto", por)
		else:
			fechar_menu()
		return
	var m: Dictionary = _itens()[sel - 1]
	var id := String(m["id"])
	if compradas.has(id) or pendentes.has(id):
		Som.ui("ui_negado")
		return
	if _fechado(m):
		Som.ui("ui_negado")
		jogo.hud_jogo.noticia("projeto fechado", "abre com o primeiro estudo de %s" % Planeta.NOMES[String(m["tipo"])])
		return
	if xp < int(m["custo"]):
		Som.ui("ui_negado")
		jogo.hud_jogo.noticia("falta experiência", "%s pede %d; você tem %d" % [m["nome"], int(m["custo"]), xp])
		return
	xp -= int(m["custo"])
	pendentes.append(id)
	_chamar_manut()
	jogo.hud_jogo.noticia("pedido: %s" % String(m["nome"]).to_lower(), "os drones de manutenção trazem a peça; parada, a sonda recebe")
	print("SONDA: pediu %s; sobram %d de experiência" % [id, xp])


## △ / E e o botão da vista do drone, antes do resto do jogo. Devolve se usou o evento.
func entrada(event: InputEvent) -> bool:
	if estado == Drone.CAIU:
		return false
	if menu:
		if event.is_action_pressed("ui_up") or event.is_action_pressed("frente"):
			_mover_sel(-1, 0)
			return true
		if event.is_action_pressed("ui_down") or event.is_action_pressed("tras"):
			_mover_sel(1, 0)
			return true
		if event.is_action_pressed("ui_left") or event.is_action_pressed("esquerda") or event.is_action_pressed("ui_right") or event.is_action_pressed("direita"):
			_mover_sel(0, 1)
			return true
		if event.is_action_pressed("pular") or event.is_action_pressed("ui_accept"):
			comprar()
			return true
		if event.is_action_pressed("drone") or event.is_action_pressed("soltar") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("agir"):
			fechar_menu()
			return true
		return false
	if event.is_action_pressed("agir"):
		if estado == Drone.SAINDO or estado == Drone.ESTUDANDO:
			_chamar_de_volta()
			return true
		if estado == Drone.LENDO:
			_cancelar_leitura()
			return true
		if estado == Drone.GUARDADO:
			var l := lugar_perto()
			if not l.is_empty():
				if luta:
					jogo.hud_jogo.noticia("a horda vem atrás", "afaste-se %d m do lugar e ela desiste" % int(DESISTE))
				else:
					_comecar_estudo(l)
				return true
			var dc := destrocos.perto() if destrocos else {}
			if not dc.is_empty():
				_comecar_caixa(dc)
				return true
			var c := carcaca_desconhecida()
			if not c.is_empty():
				_comecar_leitura(c)
				return true
		return false
	for acao: String in SondaArmas.ORDENS:
		if event.is_action_pressed(acao):
			armas.ordem(acao)
			return true
	if event.is_action_pressed("drone"):
		var por := _pode_menu()
		if por == "":
			abrir_menu()
		else:
			Som.ui("ui_negado")
			jogo.hud_jogo.noticia("conserto e melhorias", por)
		return true
	return false


## A linha de baixo da tela, pilotando (no lugar do "{agir} sair").
func botoes() -> String:
	if estado == Drone.SAINDO or estado == Drone.ESTUDANDO or estado == Drone.LENDO:
		return "{agir} chama o drone de volta   {drone} conserto e melhorias"
	if estado == Drone.GUARDADO and not _caixa.is_empty() and lugar_perto().is_empty():
		return "{agir} lê a caixa-preta   {drone} conserto e melhorias"
	if estado == Drone.GUARDADO and not _carcaca.is_empty() and lugar_perto().is_empty():
		return "{agir} lê a carcaça   {drone} conserto e melhorias"
	return "{agir} solta o drone perto de um lugar   {drone} conserto e melhorias"


# ---------------------------------------------------------------- a tela

func desenhar_tela(hud: Control) -> void:
	var w := hud.size.x
	var branco := Color(1, 1, 1, 0.95)
	var fraco := Color(1, 1, 1, 0.7)
	var azul := Color(0.5, 0.9, 1.0)
	var laranja := Color(1.0, 0.62, 0.25)
	var vermelho := Color(1.0, 0.3, 0.22)
	# no canto: a experiência
	hud.call("escrever", Vector2(24.0, 40.0), "EXPERIÊNCIA %d" % xp, 22, Color(0.95, 0.85, 0.6))
	hud.call("escrever", Vector2(24.0, 64.0), "%d estudado%s · corpo %d" % [estudados, "" if estudados == 1 else "s", corpos], 15, fraco)
	if dia_noite:
		hud.call("escrever", Vector2(24.0, 86.0), dia_noite.texto(), 15, Color(0.6, 0.72, 1.0) if dia_noite.noite() else Color(1.0, 0.85, 0.55))
	# o último estudo, pedido pela Terra (P4)
	if jogo.partida.estudado:
		hud.call("escrever", Vector2(24.0, 110.0), "PLANETA ESTUDADO · o próximo, pela pausa", 16, HudJogo.OURO)
	elif final_id >= 0 and not final():
		var lf := _lugar_id(final_id)
		if not lf.is_empty():
			hud.call("escrever", Vector2(24.0, 110.0), "ÚLTIMO ESTUDO: %s · %d m" % [lf["nome"], roundi(_dist(lf["pos"]))], 16, HudJogo.OURO)
	# o lugar mais perto, embaixo da bússola
	var l := lugar_mais_perto()
	var y0 := 150.0
	if estado == Drone.SAINDO or estado == Drone.ESTUDANDO:
		_quadro_estudo(hud, w, y0, branco, azul, laranja, vermelho)
	elif estado == Drone.LENDO:
		_quadro_leitura(hud, w, y0, branco, laranja, vermelho)
	elif not l.is_empty() and estado != Drone.PARA_BASE and estado != Drone.NA_BASE and not menu:
		var d := _dist(l["pos"])
		var nv := nivel_de(l)
		var hora := " · da noite, +50%" if String(l.get("quando", "")) == "noite" else (" · do dia" if String(l.get("quando", "")) == "dia" else "")
		if int(l["id"]) == final_id:
			hora = " · o último estudo"
		hud.call("escrever", Vector2(w * 0.5, y0 - 30.0), "%s · nível %d%s · %d m" % [l["nome"], nv, hora, roundi(d)], 16,
			[Color(0.7, 1.0, 0.7), Color(0.95, 0.9, 0.55), laranja, vermelho][nv - 1] if nv <= 4 else vermelho, true)
		if not lugar_perto().is_empty() and estado == Drone.GUARDADO:
			var t := "{agir} solta o drone · %d s de estudo" % int(tempo_estudo(nv))
			if luta:
				t = "a horda vem atrás: afaste-se %d m do lugar" % int(DESISTE)
			hud.call("_botoes", w * 0.5, hud.size.y * 0.7, t, 20, azul if not luta else laranja)
	# perto de um lugar fechado agora: quando ele abre
	var y_dica := hud.size.y * 0.7
	if estado == Drone.GUARDADO and dia_noite:
		var f := lugar_fechado_perto(PERTO + 30.0)
		if not f.is_empty():
			var so_noite := String(f.get("quando", "")) == "noite"
			hud.call("escrever", Vector2(w * 0.5, y_dica), "%s só se lê %s · %s em %d min" % [f["nome"], "de noite" if so_noite else "de dia",
				"a noite vem" if so_noite else "amanhece", ceili(dia_noite.falta_virar() / 60.0)], 18, Color(0.65, 0.75, 1.0) if so_noite else Color(1.0, 0.85, 0.55), true)
			y_dica += 32.0
	# perto de um destroço com a caixa-preta por ler (P5): △ lê
	if estado == Drone.GUARDADO and not _caixa.is_empty() and lugar_perto().is_empty() and not menu:
		hud.call("_botoes", w * 0.5, y_dica, "o destroço de uma sonda que veio antes · {agir} lê a caixa-preta", 20, HudJogo.FERRUGEM)
		y_dica += 32.0
	# perto de uma carcaça de espécie desconhecida (P4): △ lê
	if estado == Drone.GUARDADO and not _carcaca.is_empty() and lugar_perto().is_empty() and not menu:
		hud.call("_botoes", w * 0.5, y_dica, "carcaça de uma espécie desconhecida · {agir} lê", 20, HudJogo.VERDE)
	if luta and (estado == Drone.GUARDADO or estado == Drone.VOLTANDO) and not lugar.is_empty():
		var falta := maxf(0.0, DESISTE - _dist(lugar["pos"]))
		hud.call("escrever", Vector2(w * 0.5, y0), "A HORDA VEM ATRÁS · mais %d m longe do lugar e ela desiste" % roundi(falta), 17, laranja, true)
	_linha_conserto(hud, w, branco, azul, laranja)
	if jogo.pilotando():
		armas.desenhar_cruz(hud)
	# o drone: a vida, quando fora ou ferido
	if estado != Drone.GUARDADO or drone.vida < drone.vida_max - 0.5:
		_barra_drone(hud, Vector2(w - 316.0, 36.0), branco, azul, vermelho)
	# sem corpo
	if estado == Drone.PARA_BASE or estado == Drone.NA_BASE:
		hud.call("escrever", Vector2(w * 0.5, hud.size.y * 0.4), "CORPO DESTRUÍDO", 34, vermelho, true)
		var sub := "o drone volta à base" if estado == Drone.PARA_BASE else "o corpo novo sai em %d s" % ceili(_corpo_t)
		hud.call("escrever", Vector2(w * 0.5, hud.size.y * 0.4 + 30.0), sub, 18, branco, true)
	if menu:
		_menu(hud, branco, fraco, azul, laranja)


## Os drones de manutenção na tela: vindo, trabalhando, o pedido esperando a calma, ou o convite com o corpo ferido.
func _linha_conserto(hud: Control, w: float, branco: Color, azul: Color, laranja: Color) -> void:
	if corpo == null or corpo.destruido:
		return
	var y := 186.0  # embaixo do lugar e da horda, longe do corpo da sonda na tela
	var pct := roundi(corpo.vida / corpo.vida_max * 100.0)
	match manut:
		Manut.INDO:
			hud.call("escrever", Vector2(w * 0.5, y), "os drones de manutenção vêm da base com %s · %d s" % [_resumo_pedido(),
				ceili(_falta_manut() / MANUT_VEL)], 17, azul, true)
		Manut.CONSERTANDO:
			if not parada:
				var pisca := fmod(_t, 0.6) < 0.35
				hud.call("escrever", Vector2(w * 0.5, y), "PARE A SONDA para os drones trabalharem", 18, laranja if pisca else branco, true)
			elif not pendentes.is_empty():
				var m := melhoria(pendentes[0])
				hud.call("escrever", Vector2(w * 0.5, y), "INSTALANDO %s · %d s" % [String(m["nome"]).to_upper(), ceili(INSTALA - _instala_t)], 18, azul, true)
			elif corpo.ferida() or not armas.falta_repor():
				hud.call("escrever", Vector2(w * 0.5, y), "CONSERTANDO · %d%%" % pct, 18, azul, true)
			elif not _carga_pronta():
				hud.call("escrever", Vector2(w * 0.5, y), "O DRONE DE CARGA DESCE A CAIXA", 18, azul, true)
			else:
				hud.call("escrever", Vector2(w * 0.5, y), "REPONDO %s · %d s" % [armas.resumo_repor().to_upper(), ceili(REPOE / _solda() - _instala_t)], 18, azul, true)
		_:
			if _retomar_t >= 0.0 and _tem_trabalho():
				hud.call("escrever", Vector2(w * 0.5, y), "pedido esperando a calma: %s" % _resumo_pedido(), 16, laranja, true)
			elif pct < 90 and not luta and estado == Drone.GUARDADO and not menu:
				hud.call("_botoes", w * 0.5, y, "corpo a %d%% · {drone} pede conserto à base" % pct, 16, Color(1, 1, 1, 0.75))
			elif armas.pede_repor() and not luta and estado == Drone.GUARDADO and not menu:
				hud.call("_botoes", w * 0.5, y, "repor %s · {drone} pede à base" % armas.resumo_repor(), 16, Color(1, 1, 1, 0.75))


func _quadro_estudo(hud: Control, w: float, y: float, branco: Color, azul: Color, laranja: Color, vermelho: Color) -> void:
	var titulo := "ESTUDANDO %s · nível %d" % [String(lugar["nome"]).to_upper(), nivel] if estado == Drone.ESTUDANDO else "O DRONE VAI ATÉ %s" % String(lugar["nome"]).to_upper()
	if final() and estado == Drone.ESTUDANDO:
		titulo = "A TRANSMISSÃO FINAL · %s" % String(lugar["nome"]).to_upper()
		azul = HudJogo.OURO
	hud.call("escrever", Vector2(w * 0.5, y - 32.0), titulo, 20, branco, true)
	var bw := 460.0
	var r := Rect2(Vector2(w * 0.5 - bw * 0.5, y - 20.0), Vector2(bw, 12.0))
	hud.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.55))
	hud.draw_rect(Rect2(r.position, Vector2(bw * clampf(progresso / total, 0.0, 1.0), r.size.y)), azul)
	hud.call("escrever", Vector2(w * 0.5, y + 14.0), "%d s" % ceili(total - progresso), 16, branco, true)
	if longe:
		var pisca := fmod(_t, 0.6) < 0.35
		hud.call("escrever", Vector2(w * 0.5, y + 40.0), "LONGE DO DRONE: o estudo parou · volte a %d m" % int(SEGURAR), 18, laranja if pisca else vermelho, true)


## A leitura de uma carcaça (P4): a barra dos `LER` s.
func _quadro_leitura(hud: Control, w: float, y: float, branco: Color, laranja: Color, vermelho: Color) -> void:
	var caixa := leitura.has("destroco")
	var o_que := "A CAIXA-PRETA" if caixa else "A CARCAÇA"
	var nome := ("O DRONE LÊ " if drone.raio_ligado else "O DRONE VAI ATÉ ") + o_que
	var tot := float(leitura.get("t", LER))
	hud.call("escrever", Vector2(w * 0.5, y - 32.0), nome, 20, branco, true)
	var bw := 300.0
	var r := Rect2(Vector2(w * 0.5 - bw * 0.5, y - 20.0), Vector2(bw, 12.0))
	hud.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.55))
	hud.draw_rect(Rect2(r.position, Vector2(bw * clampf(lidas / tot, 0.0, 1.0), r.size.y)), HudJogo.FERRUGEM if caixa else HudJogo.VERDE)
	hud.call("escrever", Vector2(w * 0.5, y + 14.0), "%d s" % ceili(tot - lidas), 16, branco, true)
	if leitura_longe:
		var pisca := fmod(_t, 0.6) < 0.35
		hud.call("escrever", Vector2(w * 0.5, y + 40.0), "LONGE DO DRONE: a leitura parou · volte a %d m" % int(SEGURAR), 18, laranja if pisca else vermelho, true)


## O lugar de id `id`, ou vazio.
func _lugar_id(id: int) -> Dictionary:
	for l in jogo.planeta.lugares:
		if int(l["id"]) == id:
			return l
	return {}


func _barra_drone(hud: Control, p: Vector2, branco: Color, azul: Color, vermelho: Color) -> void:
	var q := clampf(drone.vida / drone.vida_max, 0.0, 1.0)
	var cor := azul.lerp(vermelho, smoothstep(0.6, 0.25, q))
	if q < 0.3 and fmod(_t, 0.5) < 0.25:
		cor = cor.darkened(0.4)
	hud.call("escrever", Vector2(p.x, p.y), "DRONE", 18, branco)
	hud.call("escrever", Vector2(p.x + 292.0, p.y), "%d%%" % roundi(q * 100.0), 16, cor, false, true)
	var r := Rect2(Vector2(p.x, p.y + 10.0), Vector2(292.0, 10.0))
	hud.draw_rect(r.grow(1.5), Color(0, 0, 0, 0.55))
	hud.draw_rect(Rect2(r.position, Vector2(r.size.x * q, r.size.y)), cor)
	if drone.vida < drone.vida_max and estado == Drone.GUARDADO:
		hud.call("escrever", Vector2(p.x, p.y + 40.0), "guardado, ele se conserta", 14, Color(1, 1, 1, 0.6))


## A lista: o conserto e as melhorias, por parte (a P6 troca pela sonda vista de lado). Duas colunas (§155): o
## conserto e as armas à esquerda, o corpo, o drone e os projetos da Terra (P4) à direita; ← → troca de coluna.
const LINHA := 46.0
const COLUNA := 520.0
const PARTES := {"armas": "ARMAS", "corpo": "CORPO", "drone": "DRONE", "projetos": "PROJETOS DA TERRA"}


## As linhas da lista depois do conserto: as melhorias e os projetos da Terra, os fechados também.
func _itens() -> Array:
	return MELHORIAS + ArquivoTerra.PROJETOS


## Um projeto da Terra que o arquivo ainda não tem (fica apagado na lista, com o lugar que o abre).
func _fechado(m: Dictionary) -> bool:
	return m.has("tipo") and not ArquivoTerra.projeto_aberto(String(m["id"]))


## A coluna da linha `i` (a 0 é o conserto).
func _coluna(i: int) -> int:
	return 0 if i == 0 or String(_itens()[i - 1]["parte"]) == "armas" else 1


func _na_coluna(c: int) -> Array[int]:
	var r: Array[int] = []
	for i in _itens().size() + 1:
		if _coluna(i) == c:
			r.append(i)
	return r


## Anda na lista: `dl` linhas dentro da coluna (dá a volta), ou troca de coluna (`dc`) na mesma altura.
func _mover_sel(dl: int, dc: int) -> void:
	var c := _coluna(sel)
	var lista := _na_coluna(c)
	var k := maxi(0, lista.find(sel))
	if dc != 0:
		var outra := _na_coluna(1 - c)
		sel = outra[clampi(k, 0, outra.size() - 1)]
	else:
		sel = lista[posmod(k + dl, lista.size())]
	Som.ui("ui_clique", -14.0)


func _menu(hud: Control, branco: Color, fraco: Color, azul: Color, laranja: Color) -> void:
	var itens := _itens()
	var altura := [LINHA, 0.0]  # a altura de cada coluna: a da esquerda começa com o conserto
	var ultima := ["", ""]
	for m in itens:
		var c := 0 if String(m["parte"]) == "armas" else 1
		if m["parte"] != ultima[c]:
			ultima[c] = m["parte"]
			altura[c] += 24.0
		altura[c] += LINHA
	var w := COLUNA * 2.0 + 72.0
	var h := 64.0 + maxf(altura[0], altura[1]) + 40.0
	var r := Rect2(Vector2(hud.size.x * 0.5 - w * 0.5, hud.size.y * 0.5 - h * 0.5), Vector2(w, h))
	hud.draw_rect(r, Color(0.03, 0.04, 0.05, 0.9))
	hud.draw_rect(r, Color(1, 1, 1, 0.2), false, 1.0)
	var x0 := r.position.x + 24.0
	var fim0 := r.end.x - 24.0
	var y := r.position.y + 38.0
	var verde := Color(0.6, 1.0, 0.6)
	var ouro := Color(0.95, 0.85, 0.6)
	hud.call("escrever", Vector2(x0, y), "CONSERTO E MELHORIAS", 22, branco)
	hud.call("escrever", Vector2(fim0, y), "experiência %d" % xp, 18, ouro, false, true)
	y += 26.0
	var ys := [y, y]
	var xs := [x0, x0 + COLUNA + 24.0]
	# a linha 0: o conserto (e o que falta repor), sem custo
	var ferida := corpo.ferida()
	var falta := armas.falta_repor()
	var valor := "inteiro"
	if ferida:
		valor = "%d de %d" % [roundi(corpo.vida), roundi(corpo.vida_max)]
	elif falta:
		valor = "falta repor"
	if quer_conserto:
		valor = {Manut.INDO: "a caminho", Manut.CONSERTANDO: "soldando"}.get(manut, "pedido")
	var precisa := (ferida or falta) and not quer_conserto
	var texto := "os drones vêm da base e soldam com a sonda parada · sem custo"
	if falta:
		texto = "repõe %s · sem custo" % armas.resumo_repor()
	_linha_menu(hud, 0, xs[0], xs[0] + COLUNA, ys[0], "Conserto e reposição", valor, ouro if precisa else verde, texto, branco if precisa else fraco, azul)
	ys[0] += LINHA
	ultima = ["", ""]
	for i in itens.size():
		var m: Dictionary = itens[i]
		var c := _coluna(i + 1)
		if m["parte"] != ultima[c]:
			ultima[c] = m["parte"]
			hud.call("escrever", Vector2(xs[c], ys[c] + 16.0), String(PARTES.get(ultima[c], String(ultima[c]).to_upper())), 13,
				ouro if ultima[c] == "projetos" else Color(1, 1, 1, 0.45))
			ys[c] += 24.0
		if _fechado(m):
			_linha_menu(hud, i + 1, xs[c], xs[c] + COLUNA, ys[c], String(m["nome"]), "fechado", Color(1, 1, 1, 0.4),
				"abre com o primeiro estudo de %s" % Planeta.NOMES[String(m["tipo"])], Color(1, 1, 1, 0.42), azul)
			ys[c] += LINHA
			continue
		var tem := compradas.has(String(m["id"]))
		var vem := pendentes.has(String(m["id"]))
		var da := xp >= int(m["custo"])
		var cor := fraco if tem or vem else (branco if da else Color(1, 1, 1, 0.5))
		var estado_t := "instalada" if tem else ("a caminho" if vem else ("%d" % int(m["custo"]) if da else "%d · falta %d" % [int(m["custo"]), int(m["custo"]) - xp]))
		_linha_menu(hud, i + 1, xs[c], xs[c] + COLUNA, ys[c], String(m["nome"]), estado_t, verde if tem or vem else (ouro if da else laranja), String(m["texto"]), cor, azul)
		ys[c] += LINHA
	hud.call("_botoes", r.get_center().x, r.end.y - 16.0, "↑ ↓ ← → escolhe   {pular} pede   {drone} fecha", 15, fraco)


func _linha_menu(hud: Control, i: int, x: float, fim: float, y: float, nome: String, valor: String, cor_valor: Color, texto: String, cor: Color, azul: Color) -> void:
	var linha := Rect2(Vector2(x - 10.0, y - 2.0), Vector2(fim - x + 20.0, LINHA - 4.0))
	if i == sel:
		hud.draw_rect(linha, Color(azul, 0.16))
		hud.draw_rect(linha, Color(azul, 0.7), false, 1.5)
	hud.call("escrever", Vector2(x, y + 18.0), nome, 18, cor)
	hud.call("escrever", Vector2(fim, y + 18.0), valor, 16, cor_valor, false, true)
	hud.call("_botoes", x + (fim - x) * 0.5, y + 37.0, texto, 13, Color(1, 1, 1, 0.6))
