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
##     horda, a tela a apresenta (lida ou desconhecida). Os lugares vêm em três famílias (docs/VISUAL-LUGARES.md
##     §10): as seis perguntas da colônia, os achados (mais curtos, horda menor) e os dois marcos (horda maior). Com
##     as seis perguntas respondidas (a ficha da colônia), a Terra pede o último estudo, no marco do bioma: lido a
##     qualquer hora, com a horda do nível 5 e o feixe da transmissão final subindo. Vencido, o planeta está estudado
##     e a partida acaba;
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
## fica abaixo de `TESTE_XP`, que paga todas as melhorias e armas juntas (2.890, relatório §270).
static var teste := false
## As travas das melhorias pela ficha (`MELHORIAS` "ficha"); os bots que compram tudo de uma vez as tiram.
static var travas := true
const TESTE_XP := 4000
var _teste_avisado := false
## O bioma da partida que acabou: a próxima sorteia outro (recomeçar em outro planeta).
static var ultimo_bioma := ""

const PERTO := 12.0  # m além da beira do lugar: △ solta o drone
const SEGURAR := 25.0  # m do meio do lugar: mais longe, o estudo para
const DESISTE := 80.0  # m: a horda desiste quando a sonda se afasta tanto do lugar
const DESISTE_T := 45.0  # s depois do estudo: a horda vai embora de qualquer jeito (eram 150, relatório §167)
const HORDA_SEGUE := 3.0  # s entre uma atualização do campo da horda que sobrou (atrás da sonda) e a próxima
const LONGE_MAX := Mundo.LUGARES_ATE  # m da base: os lugares mais longe ficam de fora
## O nível de um lugar pela distância da base: 1 até `NIVEL_DE` + `NIVEL_PASSO` m, e um a mais a cada passo, até 4
## (com os lugares até 660 m, relatório §194: era 1 + (d - 60) / 100).
const NIVEL_DE := 80.0
const NIVEL_PASSO := 150.0
const ORBITA_GIRO := 0.3  # rad/s do drone em volta do lugar
const ORBITA_ALTO := 2.0  # m acima do chão: ao alcance dos insetos do chão (mais alto, só quem voa morde)
const VOO := 11.0  # m/s do drone indo e voltando
const VOO_BASE := 15.0  # m/s do drone voltando à base sem corpo
const CORPO_TEMPO := 20.0
const ONDA_PRIMEIRA := 8.0
const ONDA_A_CADA := Vector2(15.0, 22.0)
const SAIDA := 85.0  # m do lugar: onde cada onda nasce
const TOCA_RITMO := 6.0  # por segundo: os insetos saindo do túnel de um corte da gruta do cofre (relatório §350)
const TEMPO := [60.0, 90.0, 120.0, 150.0, 180.0]  # s de estudo por nível
## Insetos na primeira onda de cada nível; cada onda seguinte, 15% a mais. Um quarto a menos desde a §254: os bichos
## cresceram (o corpo ocupa mais do dobro do chão) e a onda lotava.
const ONDA := [12, 22, 36, 54, 75]
## A mistura de cada nível, em fração da onda, na ordem do `EnxameNo.NOMES`: corredor, saltador, zumbidor,
## couraçado, cuspidor, rastejador, ferrão, escavador, vespa-bomba, matriz. O nível é o tamanho do incômodo ao
## ninho (relatório §254): no pequeno, rastejadores e poucos corredores; o corredor, o soldado do ninho, cresce com
## ele; o cuspidor e o couraçado (os machos alfa) só a partir do médio (3); a matriz só no extremo (5). As quatro
## que saíram (`EnxameNo.FORA`) ficam em zero. O zumbidor muda com o bioma (`mistura`).
const MISTURA := [
	[0.25, 0.0, 0.05, 0.0, 0.0, 0.85, 0.0, 0.0, 0.0, 0.0],
	[0.4, 0.0, 0.07, 0.0, 0.0, 0.7, 0.0, 0.0, 0.0, 0.0],
	[0.55, 0.0, 0.08, 0.04, 0.06, 0.5, 0.0, 0.0, 0.0, 0.0],
	[0.6, 0.0, 0.1, 0.06, 0.09, 0.4, 0.0, 0.0, 0.0, 0.0],
	[0.6, 0.0, 0.1, 0.08, 0.1, 0.35, 0.0, 0.0, 0.0, 0.01],
]
## O zumbidor é comum onde o ninho é a planta gigante (a floresta e o alagado, `Mundo.TIPOS_NINHO`); no resto, só
## alguns acompanham o bando do chão.
const ZUMBIDOR_ARVORE := 2.5
const ZUMBIDOR_CHAO := 0.5
const XP_NIVEL := 100  # a experiência de um estudo: o nível vezes isto
const XP_NOITE := 1.5  # os lugares que só se leem de noite rendem mais (relatório §161)
## As famílias de lugares (docs/VISUAL-LUGARES.md §10): os achados são mais curtos, com a horda de um nível abaixo e
## menos experiência; os marcos, com a horda de um nível acima e mais experiência. As perguntas, como sempre.
const ACHADO_TEMPO := 0.7
const ACHADO_XP := 80  # o nível vezes isto
const MARCO_XP := 1.5  # vezes o de uma pergunta
const HORDA_FAMILIA := {"achado": -1, "pergunta": 0, "marco": 1, "cofre": 0}
## O cofre do povo antigo (relatório §325): um por planeta, longe da base, sempre no nível 4 (o tempo e a horda dele,
## qualquer que seja a distância; o pedido dele: "a luta nao precisa ser tao dificil, pode ser nivel 4") e o dobro da
## experiência de uma pergunta desse nível. Lê-se a qualquer hora. Lido, a história do planeta anda (`Historia.cofre`).
const COFRE_NIVEL := 4
const COFRE_XP := 2.0
## Quantos lugares de nível 2 para cima só se leem de noite e só de dia (o resto, sempre); os de nível 1, perto da
## base, sempre se leem.
const SO_NOITE := 0.3
const SO_DIA := 0.2
const SARA_DRONE := 2.0  # vida por s, guardado no corpo fora da luta
## O conserto do corpo (relatório §150): pedido, por drones de manutenção que vêm da base.
const MANUT_N := 2  # drones de manutenção por conserto
const MANUT_VEL := 16.0  # m/s (o do drone construtor da base)
## A ida mais curta (pedido dele, relatório §313): da base até a sonda, os drones de manutenção (o conserto e a
## pintura), o de carga (a reposição) e os das peças levam pelo menos isto, mesmo com a sonda ao lado da base (antes,
## a 16 m/s, chegavam num piscar).
const IDA_MIN := 2.0  # s
const MANUT_CONSERTA := 45.0  # vida por s, os dois juntos, com a sonda parada (800 em uns 18 s)
const PARADA := 0.6  # m/s: mais devagar que isto, a sonda está parada e os drones soldam
const INSTALA := 5.0  # s de solda por peça nova, com a sonda parada (relatório §151)
const RETOMA := 4.0  # s de calma até a base mandar de novo o pedido que a luta interrompeu
const REPOE := 3.0  # s de trabalho para repor o que se gastou: a munição (§157), as minas, a aranha, os drones de apoio (§155)
## A pintura pelos drones de manutenção (relatório §307, o caminho A de tools/rascunhos_pintura_drones.py): a tinta
## escolhida na oficina vira um pedido, como o conserto; com a sonda parada, os drones pintam parte por parte
## (`Pintura.PARTES`), e cada parte muda de cor peça por peça, de cima para baixo, por onde a névoa passa.
const PINTA_PARTE := 4.0  # s por parte, os dois drones juntos (a sonda inteira em uns 20 s)
## As melhorias (relatório §151) e as armas (§155: todas, e tudo se soma; `SondaArmas`).
## `parte`: onde a peça vai (o título da lista; as armas numa coluna, o corpo e o drone na outra).
## `ficha`: as perguntas da colônia respondidas neste planeta que abrem a melhoria (relatório §270): a Terra manda o
## projeto conforme a ficha anda. Com os preços, o ritmo de tools/ritmo.gd: a primeira no segundo estudo, uma por estudo
## no começo e um pouco mais no meio; quem estuda tudo tem as armas todas lá pelos três quartos do planeta, antes do
## último estudo; quem vai direto às perguntas, quase todas.
const MELHORIAS := [
	{"id": "metralhadora2", "parte": "armas", "nome": "Segunda metralhadora", "ficha": 0, "custo": 150, "texto": "a outra metralhadora rotativa, do lado da primeira"},
	{"id": "minas", "parte": "armas", "nome": "Minas", "ficha": 1, "custo": 180, "texto": "{sonda_mina} solta uma embaixo da sonda; leva seis"},
	{"id": "foguetes", "parte": "armas", "nome": "Foguetes", "ficha": 2, "custo": 220, "texto": "segure {granada}: a rajada de 12 das caixas da torre"},
	{"id": "lanca_chamas", "parte": "armas", "nome": "Lança-chamas", "ficha": 2, "custo": 240, "texto": "segure {soltar}: jato curto que queima quem chega"},
	{"id": "morteiro", "parte": "armas", "nome": "Morteiro", "ficha": 3, "custo": 260, "texto": "segure {roda}: mostra onde cai; solte: seis tubos"},
	{"id": "apoio", "parte": "armas", "nome": "Drones de apoio", "ficha": 3, "custo": 260, "texto": "{sonda_apoio} dois drones lutam no alto um tempo"},
	{"id": "canhao", "parte": "armas", "nome": "Canhão", "ficha": 4, "custo": 280, "texto": "{mirar} um tiro pesado onde está a mira"},
	{"id": "aranha", "parte": "armas", "nome": "Torre de guarda aranha", "ficha": 4, "custo": 300, "texto": "{sonda_aranha} desce, anda até a mira e crava"},
	{"id": "blindagem", "parte": "corpo", "nome": "Blindagem", "ficha": 0, "custo": 150, "texto": "metade a mais de vida no corpo"},
	{"id": "corrida", "parte": "corpo", "nome": "Marcha de corrida", "ficha": 4, "custo": 180, "texto": "segure {correr} andando para a frente: corre a 5,4 m/s por 5 s"},
	{"id": "drone_forte", "parte": "drone", "nome": "Drone reforçado", "ficha": 1, "custo": 120, "texto": "metade a mais de vida no drone escaneador"},
	{"id": "escaner_rapido", "parte": "drone", "nome": "Escâner rápido", "ficha": 3, "custo": 180, "texto": "o estudo leva um quarto a menos de tempo"},
	{"id": "pulso", "parte": "drone", "nome": "Pulso do drone", "ficha": 5, "custo": 220, "texto": "{sonda_pulso} anel de choque em volta do drone"},
]
const SO_DRONE := ["drone_forte", "escaner_rapido", "pulso", "bateria", "carapaca"]  # ficam no drone: um corpo novo não as perde nem repete
## (as pernas rápidas saíram, relatório §317: a passada é sempre a mesma; só a marcha de corrida, segurada, muda)
const CORRIDA := 5.4  # m/s com a marcha de corrida (era 7; ele, relatório §317.1: "7m/s é muito")
const ESCANER_RAPIDO := 0.75  # o tempo do estudo com o escâner rápido
## Os projetos da Terra (P4, `ArquivoTerra.PROJETOS`).
const CASCO := 0.25  # a vida a mais no corpo
const PONTOS_FRACOS := 1.15  # o dano da bala das metralhadoras
const BATERIA := 0.25  # a vida a mais no drone
const CHEIRO := 0.5  # os insetos dos bandos da noite
const TRIPE := 0.85  # o quanto das mordidas passa para o corpo
const SOLDA := 2.0  # o conserto e a reposição: quantas vezes mais rápidos
# os projetos dos achados só de um bioma (relatório §215)
const VIDRO := 0.7  # a espera do canhão
const CARAPACA := 0.75  # o quanto das mordidas passa para o drone
const PRESO := 1.25  # o tempo entre duas ondas do estudo
const CASCATA := 1.3  # o tempo de fogo até a metralhadora ferver
const FLOR := 1.4  # a área das minas
const AMBAR := 1.15  # a experiência dos estudos
const OVO := 0.85  # os insetos de cada onda do estudo
## Ler uma carcaça (P4): com o drone guardado e nenhum lugar perto, △ a até `LER_PERTO` m de uma carcaça de espécie
## que o arquivo não tem.
const LER := 8.0  # s
const LER_PERTO := 10.0
const LER_XP := 50
const LER_ALTO := 1.6  # m acima da carcaça
const CALMA_LIVRE := 60.0  # m: com um inseto vivo mais perto que isto da sonda, não é calma (P5)
## O último estudo (P4): vem com a ficha da colônia completa (as seis perguntas respondidas).
const FINAL_NIVEL := 5  # o tempo e a horda dele
const ALERTA_FINAL := 12.0  # s do alerta do último estudo pedido em cima à esquerda (VISUAL-HUD §9)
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
var nivel_onda := 1  # o nível da horda do estudo de agora (a família muda: `HORDA_FAMILIA`)
var progresso := 0.0  # s estudados
var total := 60.0
var longe := false  # a sonda longe do lugar: o estudo parou
var luta := false  # a horda do último estudo ainda está no lugar
var menu := false
var sel := 0  # a linha da oficina: 0 o conserto, depois as melhorias e a pintura; o mapa é `MenuOficina.SEL_MAPA`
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
## As peças compradas vêm como a munição (pedido dele, PLANO-SONDA §7): uma por drone de carga, que espera em volta
## da sonda e desce na traseira na vez da peça dele. {id, drone, volta}
var _entregas: Array[Dictionary] = []
## O conserto anda pela sonda (pedido dele, PLANO-SONDA §7): cada drone de manutenção solda um ponto do lado dele (o
## lado do casco, o teto, as costas ou a frente, um joelho) por uns segundos e passa a outro.
var _manut_ponto: Array = []  # por drone: [o nó, o ponto no nó, para fora (no casco)]
var _manut_t: Array[float] = []
var _manut_ida_t := 0.0  # s desde que os drones de manutenção saíram para a sonda (ou deram meia-volta)
var _carga_ida_t := 0.0  # idem, o drone de carga
var pintura_pedida := {}  # a parte -> a tinta pedida que ainda não está na sonda (relatório §307)
var pinturas := 0  # quantas partes os drones pintaram (as contas dos bots)
var _pinta_parte := ""  # a parte que os drones pintam agora
var _pinta_malhas: Array[GeometryInstance3D] = []  # as malhas dela, de cima para baixo
var _pinta_feitas := 0  # quantas delas já estão na tinta nova
var _pinta_malhas_e := ""  # a tinta da parte que os drones pintam agora
var _pinta_t := 0.0  # 0 a 1 da parte
var _pinta_ponto: Array[Vector3] = [Vector3.INF, Vector3.INF]  # por drone: onde a névoa encosta (suavizado)
var _casco_caixa := AABB(Vector3(-0.57, -0.33, -0.68), Vector3(1.14, 1.0, 1.36))  # o casco sem patas nem torre (no casco)
## O escaneamento mexe (pedido dele, PLANO-SONDA §7): a órbita muda de raio, de altura e de passo ao acaso, e o raio
## do escâner corre por pontos do lugar.
var _scan := Vector3(0.0, ORBITA_ALTO, 1.0)  # (raio a mais, altura, giro relativo)
var _scan_quer := Vector3(0.0, ORBITA_ALTO, 1.0)
var _scan_t := 0.0
var _mira := Vector3.ZERO  # o ponto do lugar que o escâner olha (do meio do lugar)
var _mira_quer := Vector3.ZERO
var _mira_t := 0.0
var cargas := 0  # quantas caixas foram entregues (as contas do bot)
var _pos_antes := Vector3.INF
var armas: SondaArmas  # as armas novas (relatório §155)
var cenarios: Cenarios  # os testes dele no direcional, com o medidor aberto (relatório §342); só com `Cenarios.ligado()`
var oficina: MenuOficina  # o menu do conserto e das melhorias (docs/VISUAL-HUD.md §7)
var manut_longe := 1.0  # m que os drones de manutenção tinham a voar quando saíram (a barra na tela)
var especies_luta: Array[int] = []  # as espécies que vieram nas ondas do estudo de agora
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
var exploracao: Exploracao  # o que a sonda já viu, para o mapa (relatório §326)
var rastros: Rastros
var sons_longe: SonsLonge
var vigia: Vigia
var avisos: AvisosSom
var travessia: MusicaTravessia  # a música que entra depois de andar sem luta (relatório §345)
var eventos: Eventos  # o eclipse e a tempestade (relatório §356)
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
	Pintura.ler()
	get_tree().create_timer(8.0).timeout.connect(_conferir_tintas)  # (a tinta que a partida de antes abriu)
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
	if Cenarios.ligado():
		cenarios = Cenarios.new()
		cenarios.name = "Cenarios"
		cenarios.modo = self
		add_child(cenarios)
		print("CENARIOS: ligados (o direcional com o medidor aberto)")
	oficina = MenuOficina.new()
	oficina.name = "MenuOficina"
	oficina.modo = self
	add_child(oficina)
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
	exploracao = Exploracao.new()
	exploracao.name = "Exploracao"
	add_child(exploracao)
	exploracao.comecar(self, r.get("mapa", {}))
	TelaMapa.textura_chao()  # (na carga: a oficina abre no mapa, relatório §330, e o chão de cima leva uns 0,4 s)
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
	travessia = MusicaTravessia.new()
	travessia.name = "MusicaTravessia"
	add_child(travessia)
	travessia.comecar(self)
	eventos = Eventos.new()
	eventos.name = "Eventos"
	add_child(eventos)
	eventos.comecar(self)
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
		"consertos": consertos, "quer_conserto": quer_conserto, "pintura_pedida": pintura_pedida.duplicate(),
		"lugares": jogo.partida.pesquisa.lugares.duplicate(), "revelados": revelados,
		# vencida e ainda na tela do fim, a sonda vai para o save já ficando no planeta (relatório §164)
		"estudado": jogo.partida.estudado or jogo.partida.venceu,
		"arquivo": ArquivoTerra.partida_atual(),
		"pos": an.global_position, "rumo": atan2(z.x, z.z), "olhar": Vector2(jogo.camera.yaw, jogo.camera.pitch),
		"vida": corpo.vida, "drone": drone.vida, "municao": armas.retrato(),
		"barro": corpo.barro, "gosma": corpo.gosma,  # a sujeira (relatório §227)
		"hora": dia_noite.hora, "noites": dia_noite.noites,
		"ninhos": jogo.ninhos.retrato() if jogo.ninhos else [], "destrocos": destrocos.retrato(),
		"mapa": exploracao.retrato(),
		"base_obras": jogo.base.nave.retrato() if jogo.base.nave else {},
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
	compradas.erase("pernas")  # (as pernas rápidas saíram do jogo, relatório §317)
	estudados = int(r.get("estudados", 0))
	corpos = int(r.get("corpos", 1))
	corpos_perdidos = int(r.get("corpos_perdidos", 0))
	_t = float(r.get("tempo", 0.0))
	if jogo.base.nave:
		jogo.base.nave.restaurar(r.get("base_obras", {}))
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
	corpo.barro = clampf(float(r.get("barro", 0.0)), 0.0, 1.0)
	corpo.gosma = clampf(float(r.get("gosma", 0.0)), 0.0, 1.0)
	drone.vida = clampf(float(r.get("drone", drone.vida_max)), 1.0, drone.vida_max)
	armas.restaurar(r.get("municao", {}))
	pendentes.assign(r.get("pendentes", []))
	pendentes.erase("pernas")
	quer_conserto = bool(r.get("quer_conserto", false))
	pintura_pedida = {}
	var pp: Variant = r.get("pintura_pedida", {})
	if pp is Dictionary:
		for p: String in Pintura.PARTES:
			if (pp as Dictionary).has(p) and Pintura.indice(String(pp[p])) >= 0 and String(pp[p]) != Pintura.de(p):
				pintura_pedida[p] = String(pp[p])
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
		if d > LONGE_MAX and String(l.get("familia", "")) != "cofre":  # (o cofre pode estar na gruta, relatório §348)
			(l["visual"] as Node).queue_free()
			continue
		fica.append(l)
		var id := int(l["id"])
		_nivel_de[id] = clampi(1 + int((d - NIVEL_DE) / NIVEL_PASSO), 1, 4)
		if String(l.get("familia", "")) == "cofre":
			_nivel_de[id] = COFRE_NIVEL
		var med := _medidas(l["visual"])
		var mb: Dictionary = l.get("medidas", {})
		if not mb.is_empty():  # os modelos dos biomas: as medidas da folha, em volta do ponto de leitura
			med = Vector2(float(mb["rn"]), minf(float(mb["alto"]), 8.0))
		_raio_de[id] = med.x
		_alto_de[id] = med.y
	p.lugares = fica
	_horas_dos_lugares()


## Cada lugar de nível 2 para cima pode só se ler de noite (`SO_NOITE`) ou só de dia (`SO_DIA`), pela semente do
## planeta; os de nível 1 sempre se leem. Pelo menos dois da noite e um do dia, quando há lugares para isso. A
## pergunta difícil do bioma se lê a qualquer hora, menos a água do deserto: o poço só se acha de noite, pelo vapor
## (docs/VISUAL-LUGARES.md §10).
func _horas_dos_lugares() -> void:
	var mundo := TerrenoTeste.mundo()
	var semente := mundo.semente
	var dificil: String = Mundo.DIFICIL[mundo.bioma_lugares()]
	var livres: Array[Dictionary] = []
	var noite := 0
	var dia := 0
	for l in jogo.planeta.lugares:
		l["quando"] = "sempre"
		if String(l.get("familia", "")) == "pergunta" and String(l["tipo"]) == dificil:
			if dificil == "agua" and mundo.bioma_lugares() == "deserto":
				l["quando"] = "noite"
				noite += 1
			continue
		if nivel_de(l) < 2 or String(l.get("familia", "")) == "cofre":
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


## Um lugar de estudo que nasce com a partida já montada (o resgate de uma sonda ligada, `Historia`): entra na lista
## do planeta com o nível, o raio e a altura da leitura.
func adicionar_lugar(l: Dictionary, nivel_: int, raio: float, alto: float) -> void:
	var id := int(l["id"])
	_nivel_de[id] = nivel_
	_raio_de[id] = raio
	_alto_de[id] = alto
	jogo.planeta.lugares.append(l)
	jogo.planeta.atualizar(jogo.partida.pesquisa.lugares)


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
	_pinta_parte = ""  # (a parte que estava no meio recomeça no corpo novo; o pedido da pintura fica)
	Pintura.pintar_sonda(self)  # (as tintas do jogador, relatório §269)


func _aplicar(id: String) -> void:
	var an := corpo.andador
	match id:
		"metralhadora2":
			if not an.metralhas.has(_arma_e):
				an.metralhas.insert(0, _arma_e)
				an.canos.insert(0, _canos_e)  # o berço dela já mira com o outro (`Andador.armas`)
			an.mostrar("metralhadora2", true)
			if corpo.balas_estoque >= 0:  # o cofre maior chega com ela (relatório §196)
				corpo.balas_estoque = mini(corpo.balas_estoque + SondaArmas.BALAS_DUAS - SondaArmas.BALAS, SondaArmas.BALAS_DUAS)
		"foguetes":
			corpo.sem_foguetes = false
			corpo.foguetes = corpo.foguetes_max()
			an.mostrar("foguetes", true)
		"blindagem":
			var mais := Num.ANDADOR_VIDA * 0.5
			corpo.vida_max += mais
			corpo.vida += mais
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
		"carapaca":
			drone.protege = CARAPACA
		"cascata":
			corpo.calor_folga = CASCATA
		# (o vidro, o frio, o visgo, o âmbar e o ovo valem pela lista das compradas)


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
	jogo.hud_jogo.alerta("corpo_perdido", "corpo destruído", "o drone volta à base" + (" · o estudo se perdeu" if estudando else ""), HudJogo.VER)
	print("SONDA: corpo %d destruído; o drone volta à base" % corpos)


# ---------------------------------------------------------------- o laço

func _physics_process(delta: float) -> void:
	if jogo == null or drone == null or corpo == null or jogo.partida.fase == Partida.Fase.FIM:
		return
	_t += delta
	_vigiar_save(delta)
	var gr: Gruta = jogo.planeta.gruta_no if jogo.planeta else null
	if gr:  # a gruta do cofre (relatório §349): a colônia acorda com o estudo lá dentro
		gr.agitada = (estado == Drone.SAINDO or estado == Drone.ESTUDANDO) and _gruta_do_estudo() != null
	if teste:
		xp = maxi(xp, TESTE_XP)  # sempre sobra para comprar
		if not _teste_avisado and jogo.hud_jogo:
			_teste_avisado = true
			print("SONDA: modo de teste, experiência %d" % xp)
			jogo.hud_jogo.noticia("modo de teste: experiência liberada", "", "faisca", HudJogo.OURO)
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
			var diante := doca - corpo.andador.casco.global_basis.z.normalized() * 1.0
			if drone.global_position.distance_to(diante) < 0.5 or drone.global_position.distance_to(doca) < 1.05:
				_entrando = true
			var chegou := _voar(doca if _entrando else diante, VOO, delta)
			if _entrando:
				drone.rotation.y = lerp_angle(drone.rotation.y, corpo.andador.global_rotation.y, minf(1.0, 8.0 * delta))
			if chegou and _entrando:
				_entrando = false
				estado = Drone.GUARDADO
				drone.presa_ativa = false
		Drone.PARA_BASE:
			if _voar(_sobre_a_vaga(), VOO_BASE, delta, true):
				estado = Drone.NA_BASE
				drone.presa_ativa = false
				_corpo_t = CORPO_TEMPO
		Drone.NA_BASE:
			drone.global_position = _sobre_a_vaga() + Vector3(0, sin(_t * 1.6) * 0.15, 0)
			_corpo_t -= delta
			if _corpo_t <= 0.0:
				corpos += 1
				_novo_corpo()
				estado = Drone.VOLTANDO
				drone.presa_ativa = false
				print("SONDA: corpo novo (%d)" % corpos)
	drone.suave = true  # desenhado entre os passos (PLANO-SONDA §8); guardado também, com a sonda alisada (§320)
	if jogo.base.nave:
		jogo.base.nave.fazendo_corpo = estado == Drone.NA_BASE  # os drones da base soldam no berço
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


## De onde saem os drones da base (o hangar pronto, ou o alto da nave; VISUAL-BASE §9).
func _sobre_a_base() -> Vector3:
	return jogo.base.saida_drones()


## Onde o drone espera o corpo novo: em cima da vaga (o pé da rampa, ou o berço da fábrica).
func _sobre_a_vaga() -> Vector3:
	return jogo.base.vaga_andador().origin + Vector3(0, 7.0, 0)


## O ponto da órbita agora (gira com o tempo): fora do modelo, um pouco acima do meio dele.
func _na_orbita(delta: float) -> Vector3:
	# de tempos em tempos, outro raio, outra altura (até 3,2 m: ainda ao alcance dos insetos do chão) e outro passo
	# (às vezes para, às vezes volta um pouco)
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = randf_range(2.0, 4.5)
		_scan_quer = Vector3(randf_range(-1.0, 2.5), randf_range(1.2, 3.2), [1.0, 1.0, 1.6, 0.3, -0.6].pick_random())
	_scan = _scan.lerp(_scan_quer, 1.0 - exp(-1.2 * delta))
	_ang += ORBITA_GIRO * _scan.z * delta
	var id := int(lugar["id"])
	var r := float(_raio_de.get(id, 2.0)) + 2.5 + _scan.x
	var c: Vector3 = lugar["pos"]
	var x := c.x + cos(_ang) * r
	var z := c.z + sin(_ang) * r
	var y := TerrenoTeste.altura(x, z) + _scan.y + sin(_t * 1.3) * 0.2
	return Vector3(x, y, z)


# ---------------------------------------------------------------- o estudo

func _comecar_estudo(l: Dictionary) -> void:
	lugar = l
	nivel = nivel_de(l)
	nivel_onda = nivel_horda(l)
	total = tempo_de(l)
	progresso = 0.0
	ondas = 0
	insetos = 0
	especies_luta.clear()
	longe = false
	estado = Drone.SAINDO
	drone.presa_ativa = true
	var c: Vector3 = l["pos"]
	_ang = atan2(drone.global_position.z - c.z, drone.global_position.x - c.x)
	_scan = Vector3(0.0, ORBITA_ALTO, 1.0)
	_scan_quer = _scan
	_scan_t = 1.5
	_mira = Vector3(0, float(_alto_de.get(int(l["id"]), 1.5)) * 0.4, 0)
	_mira_quer = _mira
	_mira_t = 1.0
	_ondas_t = ONDA_PRIMEIRA
	_escolher_lados(c)
	if _sim:
		_campo = _sim.novo_campo(PackedVector3Array([c]), c, 6.0)
	Som.toque3d(drone, "escaner", drone.global_position, -4.0, 10.0, 80.0)
	_laco = Som.laco3d(drone, "estudo_loop", -9.0, 4.0, 40.0)
	if final():
		_acender_feixe()
		jogo.hud_jogo.alerta("terra", "a transmissão final", "segure %d s · a maior horda vem" % int(total), HudJogo.OURO)
	else:
		jogo.hud_jogo.noticia("%s · nível %d" % [l["nome"], nivel], "segure perto do drone %d s" % int(total), "drone", HudJogo.CIANO)
	print("SONDA: estudo de %s, nível %d, %d s, a %d m da base" % [l["nome"], nivel, int(total), int(Vector2(c.x, c.z).length())])


## Os segundos do estudo de um nível (o escâner rápido encurta, relatório §151).
func tempo_estudo(n: int) -> float:
	return float(TEMPO[n - 1]) * (ESCANER_RAPIDO if compradas.has("escaner_rapido") else 1.0)


## Os segundos do estudo de um lugar: os achados são mais curtos.
func tempo_de(l: Dictionary) -> float:
	var t := tempo_estudo(nivel_de(l))
	return t * ACHADO_TEMPO if String(l.get("familia", "")) == "achado" and int(l["id"]) != final_id else t


## O nível da horda de um lugar: o dele, um abaixo nos achados e um acima nos marcos (o último estudo, o dele).
func nivel_horda(l: Dictionary) -> int:
	if int(l["id"]) == final_id:
		return FINAL_NIVEL
	return clampi(nivel_de(l) + int(HORDA_FAMILIA.get(String(l.get("familia", "")), 0)), 1, FINAL_NIVEL)


## A experiência de um estudo: o nível vezes `XP_NIVEL` (os achados, vezes `ACHADO_XP`; os marcos, mais `MARCO_XP`);
## com o âmbar dos insetos, `AMBAR` vezes isso.
func xp_de(l: Dictionary) -> int:
	return roundi(_xp_familia(l) * (AMBAR if compradas.has("ambar") else 1.0))


func _xp_familia(l: Dictionary) -> int:
	var n := nivel_de(l)
	match String(l.get("familia", "")):
		"achado":
			return n * ACHADO_XP
		"marco":
			return roundi(n * XP_NIVEL * MARCO_XP)
		"cofre":
			return roundi(n * XP_NIVEL * COFRE_XP)
	return n * XP_NIVEL


## A ficha da colônia: as perguntas já respondidas neste planeta (os tipos, na ordem de `Mundo.PERGUNTAS`).
func ficha() -> Array[String]:
	var lidos := jogo.partida.pesquisa.lugares
	var r: Array[String] = []
	for t: String in Mundo.PERGUNTAS:
		for l in jogo.planeta.lugares:
			if String(l.get("familia", "")) == "pergunta" and String(l["tipo"]) == t and lidos.has(int(l["id"])):
				r.append(t)
				break
	return r


## As perguntas que este planeta tem (normalmente as seis).
func perguntas() -> Array[String]:
	var r: Array[String] = []
	for t: String in Mundo.PERGUNTAS:
		for l in jogo.planeta.lugares:
			if String(l.get("familia", "")) == "pergunta" and String(l["tipo"]) == t:
				r.append(t)
				break
	return r


func _estudar(delta: float) -> void:
	drone.global_position = drone.global_position.lerp(_na_orbita(delta), 1.0 - exp(-5.0 * delta))
	# o escâner corre por pontos do lugar: perto do chão, no alto, num lado, no outro
	var alto := float(_alto_de.get(int(lugar["id"]), 1.5))
	_mira_t -= delta
	if _mira_t <= 0.0:
		_mira_t = randf_range(1.2, 2.6)
		var a := randf() * TAU
		var rr := float(_raio_de.get(int(lugar["id"]), 2.0)) * randf_range(0.0, 0.75)
		_mira_quer = Vector3(cos(a) * rr, alto * randf_range(0.1, 0.9), sin(a) * rr)
	_mira = _mira.lerp(_mira_quer, 1.0 - exp(-2.5 * delta))
	# (as linhas acesas caem na superfície do lugar pelos decalques do drone, que atravessam o lugar todo)
	var r := float(_raio_de.get(int(lugar["id"]), 2.0))
	drone.alvo = (lugar["pos"] as Vector3) + _mira
	drone.alvo_tam = Vector2(clampf(r * 1.2, 1.0, 3.0), clampf(alto * 0.6, 0.7, 2.4))
	drone.alvo_fundo = r * 2.0 + 1.0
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
	var g := xp_de(lugar)
	if String(lugar.get("quando", "")) == "noite":
		g = roundi(g * XP_NOITE)
	xp += g
	xp_total += g
	estudados += 1
	jogo.partida.pesquisa.lugares.append(int(lugar["id"]))
	jogo.planeta.atualizar(jogo.partida.pesquisa.lugares, true)  # (o drone crava a baliza)
	exploracao.estudou(int(lugar["id"]))
	estado = Drone.VOLTANDO
	drone.raio_ligado = false
	_parar_laco()
	_fim_das_ondas()
	Som.toque3d(drone, "escaneado", drone.global_position, -2.0, 12.0, 90.0)
	if String(lugar["tipo"]) == Historia.TIPO_VIVA:  # (o resgate de uma sonda ligada: a rede, relatório §282)
		print("SONDA: resgate concluído (%s), +%d de experiência; %d ondas, %d insetos" % [lugar["nome"], g, ondas, insetos])
		if jogo.historia:
			jogo.historia.resgatou(lugar)
		return
	jogo.hud_jogo.alerta("terra", "estudo transmitido", "%s · +%d de experiência" % [lugar["nome"], g], HudJogo.CIANO)
	print("SONDA: estudo concluído (%s, nível %d), +%d de experiência; %d ondas, %d insetos" % [lugar["nome"], nivel, g, ondas, insetos])
	# a transmissão (P4): o tipo do lugar entra no arquivo da Terra; o primeiro de um tipo abre um projeto
	var p := ArquivoTerra.estudou_lugar(String(lugar["tipo"]))
	if not p.is_empty():
		projetos_abertos.append(String(p["id"]))
		jogo.hud_jogo.alerta(String(p["id"]) if Icones.D.has(String(p["id"])) else "terra", "a Terra respondeu", String(p["nome"]),
			HudJogo.OURO, [String(p["texto"])])
		print("SONDA: a Terra respondeu: projeto %s" % p["id"])
	transmitir()
	if jogo.historia:
		jogo.historia.estudo()
		if String(lugar.get("familia", "")) == "cofre":
			jogo.historia.cofre()
	if final():
		_vencer()
		return
	_conferir_tintas()
	if String(lugar.get("familia", "")) == "pergunta":
		var f := ficha()
		var todas := perguntas()
		_avisar_novas(f.size())
		print("SONDA: pergunta respondida: %s; a ficha da colônia: %d de %d %s" % [lugar["tipo"], f.size(), todas.size(), f])
		if f.size() >= todas.size() and final_id < 0:
			_pedir_final()
		else:
			jogo.hud_jogo.noticia("a colônia sabe: %s" % Planeta.PERGUNTA.get(String(lugar["tipo"]), lugar["tipo"]),
				"a ficha: %d de %d" % [f.size(), todas.size()], "terra", HudJogo.CIANO)


## A ficha chegou a `n` perguntas: as melhorias que abrem com ela (`MELHORIAS` "ficha") entram na oficina, com a
## notícia (relatório §270).
func _avisar_novas(n: int) -> void:
	if teste or not travas:
		return
	var novas: Array = MELHORIAS.filter(func(m: Dictionary) -> bool: return int(m.get("ficha", 0)) == n)
	if novas.is_empty():
		return
	var nomes := ", ".join(novas.map(func(m: Dictionary) -> String: return String(m["nome"]).to_lower()))
	var id := String(novas[0]["id"])
	jogo.hud_jogo.noticia("nova na oficina" if novas.size() == 1 else "novas na oficina", nomes, id if Icones.D.has(id) else "conserto")
	print("SONDA: a ficha em %d abriu %s" % [n, nomes])


## As tintas que o arquivo da Terra abriu desde a última vez (`Pintura.conferir`): a notícia de cada uma.
func _conferir_tintas() -> void:
	if jogo and jogo.hud_jogo:
		Pintura.conferir(jogo.hud_jogo)


## △ / E com o drone fora: ele volta e o estudo se perde.
func _chamar_de_volta() -> void:
	estado = Drone.VOLTANDO
	drone.raio_ligado = false
	progresso = 0.0
	_parar_laco()
	_fim_das_ondas()
	_apagar_feixe()
	Som.toque3d(drone, "estudo_perdido", drone.global_position, -4.0, 10.0, 80.0)
	jogo.hud_jogo.noticia("o drone voltou", "o estudo se perdeu", "drone", HudJogo.POUCA)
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
	var n := 2 if nivel_onda <= 2 else 3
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
	_ondas_t = randf_range(ONDA_A_CADA.x, ONDA_A_CADA.y) * (PRESO if compradas.has("preso") else 1.0)
	var n := roundi(ONDA[nivel_onda - 1] * pow(1.15, ondas) * (OVO if compradas.has("ovo") else 1.0))
	var dir := _lados[ondas % _lados.size()]
	var c: Vector3 = lugar["pos"]
	var de := c + dir * SAIDA
	de.y = TerrenoTeste.altura(de.x, de.z)
	# na gruta do cofre (relatório §350): as ondas saem andando dos túneis dos dois cortes do corredor, uma de cada
	# vez, e uma em cada três vem de fora, pela fenda
	var gm := _gruta_do_estudo()
	var toca := false
	var frente := Vector3(-dir.z, 0, dir.x)
	if gm:
		var cortes := gm.gruta_cortes()
		var k_corte := ondas % (cortes.size() + 1)
		if k_corte >= cortes.size():
			var r := gm.gruta_rumo(0.0)
			var q := gm.gruta_ponto(0.0) - r * 15.0
			de = Vector3(q.x, 0.0, q.y)
			frente = Vector3(-r.y, 0.0, r.x)
		else:
			var q := gm.gruta_corte_ninho(k_corte)
			de = Vector3(q.x, 0.0, q.y)
			toca = true
		de.y = TerrenoTeste.altura(de.x, de.z)
	if jogo.fauna:  # (os bandos perto fogem dela e mostram de que lado ela vem, relatório §274)
		jogo.fauna.onda(de, c)
	var id: int = _sim.nova_onda(de, _campo)
	var mist: Array = mistura(MISTURA[nivel_onda - 1])
	if gm:  # (lá dentro, nenhum que voa: o zumbidor vira guerreiro)
		mist[EnxameNo.CORREDOR] = float(mist[EnxameNo.CORREDOR]) + float(mist[EnxameNo.ZUMBIDOR])
		mist[EnxameNo.ZUMBIDOR] = 0.0
	var soltos := 0
	var vindas: Array[int] = []
	for esp in mist.size():
		var k := roundi(n * float(mist[esp]))
		if k > 0:
			if toca:
				_sim.soltar_ninho(k, de, 1.2, esp, TOCA_RITMO)
			else:
				_sim.soltar_frente(k, de, frente, 4.0 if gm else 22.0, 8.0 if gm else 10.0, esp)
			soltos += k
			vindas.append(esp)
	_sim.investir(id)
	ondas += 1
	onda_nasceu.emit(de)
	insetos += soltos
	for e in vindas:
		if not especies_luta.has(e):
			especies_luta.append(e)
	apresentar(vindas)
	luta = true
	_luta_t = 0.0
	if jogo.partida.fase != Partida.Fase.HORDA:
		jogo.partida.fase = Partida.Fase.HORDA  # (a música da horda; sem `mudou`: nada do ciclo do jogo grande)
	if ondas == 1:
		jogo.hud_jogo.alerta("onda", "eles vieram", "segure o drone", HudJogo.VER)
	print("SONDA: onda %d, %d insetos" % [ondas, soltos])


## O mundo com a gruta do cofre, se o estudo de agora é o do cofre lá dentro (relatório §349); senão, null.
func _gruta_do_estudo() -> Mundo:
	if lugar.is_empty() or String(lugar.get("familia", "")) != "cofre":
		return null
	var m := TerrenoTeste.mundo()
	if m == null or m.gruta.is_empty():
		return null
	var p: Vector3 = lugar.get("centro", lugar["pos"])
	return m if Vector2(p.x, p.z).distance_to(m.gruta["c"]) < 6.0 else null


## Para onde a horda que sobrou recua: para o fundo de um corte, na gruta do cofre; senão, para longe do lugar.
func _recuo() -> Vector3:
	var m := _gruta_do_estudo()
	if m and not m.gruta_cortes().is_empty():
		var q := m.gruta_corte_ninho(0)
		return Vector3(q.x, m.gruta_chao(), q.y)
	return (lugar["pos"] as Vector3) + _lados[0] * (SAIDA + 40.0)


## Quantas espécies que o arquivo da Terra ainda não tem vieram na horda de agora (ao lado da bússola).
func desconhecidas_na_luta() -> int:
	if not luta:
		return 0
	var n := 0
	for e in especies_luta:
		if not ArquivoTerra.tem_especie(e):
			n += 1
	return n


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
			_sim.recuar(_recuo())
		_campo_fora()
		jogo.hud_jogo.noticia("a horda desistiu" if restam > 0 else "o lugar ficou quieto", "%d insetos mortos até aqui" % mortos(), "inseto")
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
	return {"estudos": estudados, "xp": xp_total, "mortos": mortos(), "corpos": corpos, "tempo": roundi(_t),
		"ficha": ficha(), "perguntas": perguntas().size()}  # (a ficha vai ao relatório final, relatório §282)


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
## Uma linha das misturas (`MISTURA`, `BandoNoite.MISTURA`) no bioma da partida: o zumbidor mais comum onde há ninho
## em árvore.
static func mistura(linha: Array) -> Array:
	var m := linha.duplicate()
	var b := TerrenoTeste.mundo().bioma
	var tipos: Array = Mundo.TIPOS_NINHO.get(b, Mundo.TIPOS_NINHO["padrao"])
	m[EnxameNo.ZUMBIDOR] = float(m[EnxameNo.ZUMBIDOR]) * (ZUMBIDOR_ARVORE if tipos.has("planta") else ZUMBIDOR_CHAO)
	return m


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
			jogo.hud_jogo.alerta("inseto", String(d["nome"]), "ponto fraco: %s" % d["fraco"], HudJogo.CIANO, [ArquivoTerra.vida_texto(e)])
		else:
			desconhecidas += 1  # (as desconhecidas: o número ao lado da bússola, VISUAL-HUD §9)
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
	jogo.hud_jogo.noticia("o drone lê a carcaça", "%d s parado em cima dela" % int(LER), "drone", HudJogo.CIANO)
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
	jogo.hud_jogo.alerta("inseto", "espécie catalogada", "%s · +%d de experiência" % [d["nome"], LER_XP], HudJogo.VERDE,
		["ponto fraco: %s" % d["fraco"], ArquivoTerra.vida_texto(esp)])
	print("SONDA: espécie catalogada: %s, +%d de experiência; o arquivo tem %d espécies" % [EnxameNo.NOMES[esp], LER_XP, ArquivoTerra.especies_lidas()])


## △ de novo na leitura: o drone volta e ela para.
func _cancelar_leitura() -> void:
	var o_que := "da caixa-preta" if leitura.has("destroco") else "da carcaça"
	leitura = {}
	estado = Drone.VOLTANDO
	drone.raio_ligado = false
	jogo.hud_jogo.noticia("o drone voltou", "a leitura %s parou" % o_que, "drone", HudJogo.POUCA)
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
	jogo.hud_jogo.noticia("o drone lê a caixa-preta", "%d s parado em cima do destroço" % int(Destrocos.LER), "drone", HudJogo.CIANO)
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
	jogo.hud_jogo.alerta("sonda", "caixa-preta da sonda %d" % int(d["sonda"]), "“%s”" % linha, HudJogo.FERRUGEM,
		["o que sobrou nela: %s" % sobrou, ia], Destrocos.CARTAO)
	print("SONDA: caixa-preta do destroço %d lida (sonda %d): \"%s\"; sobrou: %s; %s" % [k, int(d["sonda"]), linha, sobrou,
		("revelou %s (id %d) a %d m da sonda" % [l["nome"], int(l["id"]), roundi(_dist(l["pos"]))]) if not l.is_empty() else "nenhum lugar"])
	if jogo.historia:
		jogo.historia.caixa_lida(d)


## Com a ficha da colônia completa, a Terra pede o último estudo: no marco do bioma; lido ele, na nave de quem veio
## antes; lidos os dois, no lugar não lido de nível mais alto, o mais longe da base. (Sem nenhum não lido, o marco do
## bioma volta a ser lido.)
func _pedir_final() -> void:
	var lidos := jogo.partida.pesquisa.lugares
	var melhor := {}
	var chave := -INF
	for l in jogo.planeta.lugares:
		var p: Vector3 = l["pos"]
		var c := float(_nivel_de.get(int(l["id"]), 1)) * 10000.0 + Vector2(p.x, p.z).length()
		if String(l.get("familia", "")) == "marco":
			c += 1e5 if String(l["tipo"]) != "nave" else 5e4
		elif String(l.get("familia", "")) == "cofre":
			c -= 5e4  # (o cofre não é o último estudo, a não ser que só sobre ele)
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
	jogo.hud_jogo.alerta("terra", "a Terra pede o último estudo", "%s · a %d m" % [melhor["nome"], roundi(_dist(pf))], HudJogo.OURO,
		["a %s da base · %d s com a horda do nível %d" % [jogo.partida.nome_lado(atan2(pf.z - mc.z, pf.x - mc.x)),
		int(tempo_estudo(FINAL_NIVEL)), FINAL_NIVEL]], ALERTA_FINAL)
	if jogo.historia:
		jogo.historia.pediu_final()
	print("SONDA: a Terra pede o último estudo: %s (id %d, nível %d pela distância), a %d m da base" % [melhor["nome"], final_id,
		int(_nivel_de.get(final_id, 1)), roundi(Vector2(pf.x, pf.z).length())])


## Da tela da vitória (relatório §164): a sonda fica no planeta. A conta dos mortos volta a andar, o feixe fica de pé
## como marco e o drone termina de voltar ao corpo.
func ficar() -> void:
	_mortos_fim = -1
	jogo.hud_jogo.noticia("a sonda fica no planeta estudado", "a pausa leva ao próximo planeta", "terra", HudJogo.OURO)
	print("SONDA: fica no planeta estudado: %s" % resumo())


## O último estudo vencido: o planeta está estudado. A horda que sobrou recua e a partida acaba bem.
func _vencer() -> void:
	progresso = total
	_feixe_subir()
	if _sim and luta:
		_sim.recuar(_recuo())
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
		# [o ícone, o número, o nome embaixo] (a tela do fim, VISUAL-HUD §9)
		"linhas": [["relogio", "%d:%02d" % [seg / 60, seg % 60], "tempo"], ["lugar", str(estudados), "estudos"],
			["faisca", str(xp_total), "experiência"], ["inseto", str(mortos()), "insetos mortos"],
			["corpo_perdido", str(corpos_perdidos), "corpos perdidos"]],
		"especies": especies_lidas.map(func(e: int) -> String: return String(ArquivoTerra.ESPECIES[e]["nome"])),
		"projetos": projetos_abertos.map(func(id: String) -> Array: return [id, String(ArquivoTerra.projeto(id)["nome"])]),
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
	jogo.hud_jogo.noticia("conserto pedido", "os drones vêm da base · uns %d s" % ceili(maxf(IDA_MIN, _falta_manut() / MANUT_VEL)), "conserto", HudJogo.CIANO)
	print("SONDA: conserto pedido (corpo %d de %d; repor: %s), os drones a %d m" % [int(corpo.vida), int(corpo.vida_max), armas.resumo_repor(), roundi(_falta_manut())])
	return ""


## Manda os drones de manutenção à sonda (se já não vêm), com o que estiver pedido: as peças e o conserto.
func _chamar_manut() -> void:
	_retomar_t = -1.0
	_chamar_entregas()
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
		_manut_ponto.resize(MANUT_N)
		_manut_ponto.fill([])
		_manut_t.resize(MANUT_N)
		_manut_t.fill(0.0)
	manut = Manut.INDO  # (os que voltavam dão meia-volta)
	_manut_ida_t = 0.0
	manut_longe = maxf(1.0, _falta_manut())
	_instala_t = 0.0
	if quer_conserto and armas.falta_repor():
		_chamar_carga()
	Som.ui("ui_clique")


## Um drone de carga para cada peça pedida que ainda não tem o seu (os que voltavam cheios dão meia-volta).
func _chamar_entregas() -> void:
	for id in pendentes:
		var tem := false
		for e: Dictionary in _entregas:
			if e["id"] == id and (e["drone"] as DroneCarga).cheia:
				if bool(e["volta"]):
					e["t"] = 0.0  # (dá meia-volta: a ida conta de novo)
				e["volta"] = false
				tem = true
		if tem:
			continue
		var d := DroneCarga.new()
		d.name = "DroneEntrega_%s" % id
		add_child(d)
		d.global_position = _sobre_a_base() + Vector3(randf_range(-2.0, 2.0), 0.8 + 1.3 * _entregas.size(), randf_range(-2.0, 2.0))
		_entregas.append({"id": id, "drone": d, "volta": false, "t": 0.0})


## A entrega da peça `id` ({} sem nenhuma a caminho).
func _entrega_de(id: String) -> Dictionary:
	for e: Dictionary in _entregas:
		if e["id"] == id and not bool(e["volta"]):
			return e
	return {}


## A caixa da peça já desceu na traseira: a instalação pode começar.
func _entrega_pronta(e: Dictionary) -> bool:
	var d: DroneCarga = e["drone"]
	return d.cheia and float(e.get("t", IDA_MIN)) >= IDA_MIN and d.global_position.distance_to(_vaga_carga(true)) < 0.35


## Onde espera, em volta e acima da sonda, a `i`-ésima entrega que não está na vez.
func _vaga_espera(i: int) -> Vector3:
	# cinco por roda, de lado e na frente (a traseira é da vez); as rodas de cima mais largas
	var roda := i / 5
	var ang := PI * 0.5 + (i % 5 + 0.5) * TAU / 5.0 + roda * 0.6
	var r := 3.0 + roda * 0.9
	return corpo.andador.casco.to_global(Vector3(cos(ang) * r, 4.0 + roda * 1.2, sin(ang) * r))


## As entregas seguem os drones de manutenção: vão com eles, esperam em volta da sonda, a da vez desce na traseira
## (a vaga da caixa de munição, livre: a reposição só vem depois das peças); entregue, ou com o pedido parado, voltam.
func _mover_entregas(delta: float) -> void:
	var vai := (manut == Manut.INDO or manut == Manut.CONSERTANDO) and corpo != null and not corpo.destruido
	var i := 0
	for e: Dictionary in _entregas.duplicate():
		var d: DroneCarga = e["drone"]
		if bool(e["volta"]) or not vai:
			if d.voar(_sobre_a_base(), MANUT_VEL, delta, true, 1.5):
				d.queue_free()
				_entregas.erase(e)
			continue
		var vez: bool = manut == Manut.CONSERTANDO and parada and not pendentes.is_empty() and pendentes[0] == e["id"]
		var alvo := _vaga_carga(true) if vez else _vaga_espera(i)
		if not vez:
			i += 1
		var perto := d.global_position.distance_to(alvo) < 4.0
		e["t"] = float(e.get("t", 0.0)) + delta
		d.voar(alvo, minf(2.5 if vez and perto else MANUT_VEL, _vel_ida(d.global_position, alvo, float(e["t"]))), delta, not perto, 0.3)
		if perto:
			d.rotation.y = lerp_angle(d.rotation.y, corpo.andador.global_rotation.y, minf(1.0, 4.0 * delta))


## O drone de carga sai da base com a caixa (ou dá meia-volta, se voltava cheio).
func _chamar_carga() -> void:
	if _carga != null:
		if _carga.cheia and _carga_volta:
			_carga_volta = false
			_carga_ida_t = 0.0
		return
	_carga = DroneCarga.new()
	_carga.name = "DroneCarga"
	add_child(_carga)
	_carga.global_position = _sobre_a_base() + Vector3(0, 0.8, 2.2)
	_carga_volta = false
	_carga_ida_t = 0.0


## Onde o drone de carga para: em cima da traseira da sonda (os morteiros), longe do giro da torre. Chegando, alto; na
## hora de repor, baixo, com a caixa quase encostando nos tubos.
func _vaga_carga(baixa: bool) -> Vector3:
	var y := 0.98 + DroneCarga.ALTURA  # os morteiros subiram com o teto (VISUAL-SONDA §9.1)
	return corpo.andador.casco.to_global(Vector3(0, y if baixa else y + 2.2, 2.0))


## A caixa já desceu: a reposição pode começar.
func _carga_pronta() -> bool:
	return _carga != null and _carga.cheia and not _carga_volta and _carga_ida_t >= IDA_MIN \
			and _carga.global_position.distance_to(_vaga_carga(true)) < 0.35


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
	_carga_ida_t += delta
	_carga.voar(alvo, minf(2.5 if baixa and perto else MANUT_VEL, _vel_ida(_carga.global_position, alvo, _carga_ida_t)), delta, not perto, 0.3)
	if perto:
		_carga.rotation.y = lerp_angle(_carga.rotation.y, corpo.andador.global_rotation.y, minf(1.0, 4.0 * delta))


## O trabalho que falta aos drones de manutenção.
func _tem_trabalho() -> bool:
	return not pendentes.is_empty() or (quer_conserto and corpo != null and not corpo.destruido and (corpo.ferida() or armas.falta_repor())) \
			or (not pintura_pedida.is_empty() and corpo != null and not corpo.destruido)


## A vez da pintura no trabalho dos drones: a última, depois das peças, do conserto e da reposição.
func _vez_de_pintar() -> bool:
	return pendentes.is_empty() and not pintura_pedida.is_empty() and corpo != null and not corpo.destruido \
			and not (quer_conserto and (corpo.ferida() or armas.falta_repor()))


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
				jogo.hud_jogo.noticia("a base manda os drones de novo", _resumo_pedido(), "conserto", HudJogo.CIANO)
				print("SONDA: a base manda os drones de novo (%s)" % _resumo_pedido())
		else:
			_retomar_t = RETOMA
	match manut:
		Manut.INDO:
			_manut_ida_t += delta
			var todos := _manut_ida_t >= IDA_MIN
			for k in _manut.size():
				var vaga := _vaga_manut(k)
				if not _manut[k].voar(vaga, _vel_ida(_manut[k].global_position, vaga, _manut_ida_t), delta, true, 0.6):
					todos = false
			if todos:
				manut = Manut.CONSERTANDO
				_instala_t = 0.0
				_casco_caixa = _caixa_do_casco()
				_manut_ponto.fill([])
				jogo.hud_jogo.noticia("os drones de manutenção chegaram", "com a sonda parada, eles trabalham", "conserto", HudJogo.CIANO)
		Manut.CONSERTANDO:
			for k in _manut.size():
				var d := _manut[k]
				var pinta := _vez_de_pintar()
				var q: Array
				if pinta:
					q = _ponto_pintura(k, delta)
				else:
					if (_manut_ponto[k] as Array).is_empty() or not is_instance_valid(_manut_ponto[k][0]) or _manut_t[k] <= 0.0:
						_novo_ponto_manut(k)
					q = _ponto_manut(k)
				var ponto: Vector3 = q[0]
				var vaga: Vector3 = q[1]
				d.voar(vaga, MANUT_VEL if d.global_position.distance_to(vaga) > 4.0 else 4.0, delta, false, 0.4)
				d.rotation.y = lerp_angle(d.rotation.y, atan2(-(ponto.x - d.global_position.x), -(ponto.z - d.global_position.z)), minf(1.0, 6.0 * delta))
				var longe_vaga := d.global_position.distance_to(vaga)
				d.soldando = parada and not pinta and longe_vaga < 0.7
				d.pintando = parada and pinta and longe_vaga < 1.8  # (o jato alcança de mais longe que a solda)
				d.ponto_solda = ponto
				if d.soldando:
					_manut_t[k] -= delta
			if parada:
				if not pendentes.is_empty():
					# a peça vem na caixa do drone de carga dela: a instalação só anda com ela embaixo
					var ent := _entrega_de(pendentes[0])
					if ent.is_empty():
						_chamar_entregas()
					elif _entrega_pronta(ent):
						_instala_t += delta
					if _instala_t >= INSTALA and not ent.is_empty():
						_instala_t = 0.0
						var id: String = pendentes.pop_front()
						compradas.append(id)
						_aplicar(id)
						instaladas += 1
						(ent["drone"] as DroneCarga).entregar()
						ent["volta"] = true
						_casco_caixa = _caixa_do_casco()  # (a peça nova pode ter mudado o corpo)
						var m := melhoria(id)
						Som.toque3d(corpo.andador, "obra_pronta", corpo.andador.global_position, -6.0, 10.0, 80.0)
						jogo.hud_jogo.noticia("instalado: %s" % String(m["nome"]).to_lower(), String(m["texto"]), id if Icones.D.has(id) else "check", HudJogo.VERDE)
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
						jogo.hud_jogo.noticia("reposto", o_que, "caixa", HudJogo.CIANO)
						print("SONDA: reposto %s" % o_que)
				elif _vez_de_pintar():
					_pintar(delta)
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
				d.pintando = false
				if not d.voar(_sobre_a_base(), MANUT_VEL, delta, true, 1.5):
					todos = false
			if todos:
				for d in _manut:
					d.queue_free()
				_manut.clear()
				manut = Manut.NADA
	_mover_carga(delta)
	_mover_entregas(delta)


## A velocidade da ida de um drone em `de` até `alvo`, `t` s depois de sair: a de sempre (`MANUT_VEL`), mais devagar
## se assim ele chegasse antes de `IDA_MIN`. (Divide pela freada do `DroneManutencao.voar`, que nos últimos 4 m anda
## `l / 4` da velocidade: sem isso, a ida curta levava bem mais que os 2 s.)
func _vel_ida(de: Vector3, alvo: Vector3, t: float) -> float:
	if t >= IDA_MIN:
		return MANUT_VEL
	var l := de.distance_to(alvo)
	# (a 30 cm do alvo em `IDA_MIN`: dali o `voar` encosta sozinho)
	return minf(MANUT_VEL, maxf(0.0, l - 0.3) / (IDA_MIN - t) / clampf(l / 4.0, 0.25, 1.0))


## O conserto e a reposição andam `SOLDA` vezes mais rápido com a solda de resina (P4).
func _solda() -> float:
	return SOLDA if compradas.has("solda") else 1.0


## Os drones de manutenção voltam à base; `parou`: no meio do trabalho, que fica para a calma.
func _manut_volta(titulo: String, sub: String, parou := false) -> void:
	manut = Manut.VOLTANDO
	_instala_t = 0.0
	for d in _manut:
		d.soldando = false
		d.pintando = false
	if parou and _tem_trabalho():
		_retomar_t = RETOMA
	jogo.hud_jogo.noticia(titulo, sub, "conserto", HudJogo.CIANO)
	print("SONDA: %s (%s); %d de vida devolvidos, %d peças instaladas até aqui" % [titulo, sub, roundi(conserto_feito), instaladas])


## "2 peças e o conserto"
func _resumo_pedido() -> String:
	var partes: Array[String] = []
	if not pendentes.is_empty():
		partes.append("%d peça%s" % [pendentes.size(), "" if pendentes.size() == 1 else "s"])
	if quer_conserto:
		partes.append("o conserto" if corpo == null or corpo.destruido or corpo.ferida() or not armas.falta_repor() else "o que falta")
	if not pintura_pedida.is_empty():
		partes.append("a pintura")
	return " e ".join(partes)


## Onde o drone de manutenção `k` fica soldando: um de cada lado do casco, acima dele.
func _vaga_manut(k: int) -> Vector3:
	var a := corpo.andador
	var lado := -1.0 if k % 2 == 0 else 1.0
	return a.casco.global_position + a.global_basis.x * lado * 1.9 + Vector3(0, 1.5, 0)


## O casco sem as patas e sem a torre, no referencial dele: onde ficam os pontos do conserto.
func _caixa_do_casco() -> AABB:
	var a := corpo.andador
	var inv := a.casco.global_transform.affine_inverse()
	var caixa := AABB()
	var primeiro := true
	for mi: MeshInstance3D in a.casco.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or (a.torre and a.torre.is_ancestor_of(mi)):
			continue
		var da_pata := false
		for q: Node in a.quadris.values():
			if q and q.is_ancestor_of(mi):
				da_pata = true
				break
		if da_pata:
			continue
		var b: AABB = (inv * mi.global_transform) * mi.get_aabb()
		caixa = b if primeiro else caixa.merge(b)
		primeiro = false
	return _casco_caixa if primeiro else caixa


## O próximo ponto do conserto do drone `k` (os pares cuidam do lado esquerdo e das costas; os ímpares, do direito e
## da frente), sorteado: o lado do casco (mais vezes), o teto, as costas ou a frente, ou o joelho de uma pata.
func _novo_ponto_manut(k: int) -> void:
	var a := corpo.andador
	var s := -1.0 if k % 2 == 0 else 1.0
	var c := _casco_caixa
	var no: Node3D = a.casco
	var p: Vector3
	var fora: Vector3
	match randi() % 6:
		0, 1:
			p = Vector3(c.position.x if s < 0.0 else c.end.x, lerpf(c.position.y, c.end.y, randf_range(0.35, 0.8)),
					lerpf(c.position.z, c.end.z, randf_range(0.15, 0.85)))
			fora = Vector3(s, 0.6, 0)
		2:
			p = Vector3(c.get_center().x + s * c.size.x * randf_range(0.15, 0.4), c.end.y,
					lerpf(c.position.z, c.end.z, randf_range(0.2, 0.8)))
			fora = Vector3(s * 0.5, 1.0, 0)
		3:
			var atras := k % 2 == 0
			p = Vector3(c.get_center().x + s * c.size.x * randf_range(0.05, 0.3), lerpf(c.position.y, c.end.y, randf_range(0.35, 0.75)),
					c.end.z if atras else c.position.z)
			fora = Vector3(s * 0.3, 0.6, 1.0 if atras else -1.0)
		_:
			var nomes: Array = ["FE", "ME", "TE"] if s < 0.0 else ["FD", "MD", "TD"]
			var j: Node3D = a.canelas.get(nomes.pick_random())
			if j:
				no = j
				p = Vector3.ZERO
				fora = Vector3(s, 0.7, 0)
			else:
				p = Vector3(c.position.x if s < 0.0 else c.end.x, c.get_center().y, c.get_center().z)
				fora = Vector3(s, 0.6, 0)
	_manut_ponto[k] = [no, p, fora.normalized()]
	_manut_t[k] = randf_range(2.5, 4.5)


## O ponto do conserto do drone `k` agora: [onde o feixe encosta, onde o drone fica].
func _ponto_manut(k: int) -> Array:
	var m: Array = _manut_ponto[k]
	var ponto := (m[0] as Node3D).to_global(m[1])
	var fora := (corpo.andador.casco.global_basis * (m[2] as Vector3)).normalized()
	return [ponto, ponto + fora * 1.35 + Vector3(0, 0.35, 0)]


# ---------------------------------------------------------------- a pintura pelos drones (relatório §307)

## A oficina pede as tintas `quer` (a parte -> o esquema): o que for diferente do que está na sonda vira o pedido da
## pintura, e os drones de manutenção vêm (na luta ou com o drone fora, vêm quando acalmar). O mesmo que já está na
## sonda cancela o pedido daquela parte.
func pedir_pintura(quer: Dictionary) -> void:
	var tinha := not pintura_pedida.is_empty()
	pintura_pedida = {}
	for p: String in Pintura.PARTES:
		var e := String(quer.get(p, Pintura.de(p)))
		if e != Pintura.de(p):
			pintura_pedida[p] = e
	if _pinta_parte != "" and String(pintura_pedida.get(_pinta_parte, "")) != String(_pinta_malhas_e):
		_pinta_parar()
	if pintura_pedida.is_empty():
		if tinha:
			jogo.hud_jogo.noticia("pintura cancelada", "a sonda fica como está", "pincel", HudJogo.CIANO)
		return
	print("SONDA: pintura pedida %s" % JSON.stringify(pintura_pedida))
	if corpo == null or corpo.destruido:
		return
	if not luta and estado == Drone.GUARDADO:
		_chamar_manut()
		var falta := _falta_manut()
		jogo.hud_jogo.noticia("pintura pedida", ("os drones vêm da base · uns %d s" % ceili(maxf(IDA_MIN, falta / MANUT_VEL))) if falta > 4.0
				else "com a sonda parada, os drones pintam", "pincel", HudJogo.CIANO)
	else:
		_retomar_t = RETOMA
		jogo.hud_jogo.noticia("pintura pedida", "os drones vêm quando acalmar", "pincel", HudJogo.CIANO)


## As tintas que a sonda vai ter: as de agora com o pedido por cima (a oficina abre a grade nelas).
func tintas_pedidas() -> Dictionary:
	var t := Pintura.tintas.duplicate()
	t.merge(pintura_pedida, true)
	return t


## A sonda de novo nas tintas de agora, com a parte que os drones pintam no ponto em que está (a oficina chama depois
## de mostrar uma tinta na sonda).
func repintar() -> void:
	Pintura.pintar_sonda(self)
	for i in mini(_pinta_feitas, _pinta_malhas.size()):
		if is_instance_valid(_pinta_malhas[i]):
			Pintura.pintar_malha(_pinta_malhas[i], _pinta_malhas_e)



## A próxima parte do pedido, na ordem de `Pintura.PARTES`.
func _pinta_comecar() -> void:
	_pinta_parte = ""
	for p: String in Pintura.PARTES:
		if pintura_pedida.has(p):
			_pinta_parte = p
			break
	_pinta_malhas.clear()
	if _pinta_parte != "":
		_pinta_malhas = Pintura.malhas_da_parte(self, _pinta_parte)
	_pinta_malhas_e = String(pintura_pedida.get(_pinta_parte, ""))
	_pinta_feitas = 0
	_pinta_t = 0.0


## A parte no meio volta à tinta de agora (o pedido dela mudou).
func _pinta_parar() -> void:
	_pinta_parte = ""
	_pinta_malhas.clear()
	_pinta_feitas = 0
	_pinta_t = 0.0
	Pintura.pintar_sonda(self)


## Um passo da pintura, com a sonda parada: anda com os drones que estão pintando (um só, a metade), passa a tinta nas
## malhas até onde chegou e, no fim da parte, grava a tinta dela e passa para a próxima.
func _pintar(delta: float) -> void:
	if _pinta_parte == "" or not pintura_pedida.has(_pinta_parte) or String(pintura_pedida[_pinta_parte]) != _pinta_malhas_e:
		_pinta_comecar()
		if _pinta_parte == "":
			return
	var n := 0
	for d in _manut:
		if d.pintando:
			n += 1
	if n == 0:
		return
	_pinta_t = minf(1.0, _pinta_t + delta / PINTA_PARTE * float(n) / float(maxi(1, _manut.size())))
	var ate := ceili(_pinta_t * _pinta_malhas.size()) if _pinta_t < 1.0 else _pinta_malhas.size()
	while _pinta_feitas < ate:
		if is_instance_valid(_pinta_malhas[_pinta_feitas]):
			Pintura.pintar_malha(_pinta_malhas[_pinta_feitas], _pinta_malhas_e)
		_pinta_feitas += 1
	if _pinta_t < 1.0:
		return
	var e := _pinta_malhas_e
	Pintura.tintas[_pinta_parte] = e
	Pintura.gravar()
	pintura_pedida.erase(_pinta_parte)
	pinturas += 1
	print("SONDA: os drones pintaram %s de %s" % [_pinta_parte, e])
	_pinta_parte = ""
	_pinta_malhas.clear()
	_pinta_feitas = 0
	repintar()
	if pintura_pedida.is_empty():
		Som.toque3d(corpo.andador, "obra_pronta", corpo.andador.global_position, -6.0, 10.0, 80.0)
		jogo.hud_jogo.noticia("pintada", "a sonda na tinta %s" % Pintura.nome(e), "pincel", HudJogo.VERDE)


## Onde o drone `k` pinta agora: [onde a névoa encosta, onde o drone fica]. A próxima malha ainda sem a tinta do lado
## dele (os pares, o esquerdo; os ímpares, o direito; as do meio, qualquer um), e o drone um pouco para fora e acima
## dela; o ponto anda suave de uma malha para a outra (a névoa varre a peça).
func _ponto_pintura(k: int, delta: float) -> Array:
	var a := corpo.andador
	if _pinta_parte == "" or not pintura_pedida.has(_pinta_parte) or String(pintura_pedida[_pinta_parte]) != _pinta_malhas_e:
		_pinta_comecar()
	var s := -1.0 if k % 2 == 0 else 1.0
	var inv := a.global_transform.affine_inverse()
	var alvo := Vector3.INF
	var outro := Vector3.INF
	for i in range(_pinta_feitas, _pinta_malhas.size()):
		var mi := _pinta_malhas[i]
		if not is_instance_valid(mi) or not mi.is_visible_in_tree():
			continue
		var c := mi.global_transform * mi.get_aabb().get_center()
		var lx := (inv * c).x
		if signf(lx) == s or absf(lx) < 0.25:
			alvo = c
			break
		if not outro.is_finite():
			outro = c
	if not alvo.is_finite():
		alvo = outro if outro.is_finite() else a.casco.global_position + a.global_basis.x * s * 0.5
	if k < _pinta_ponto.size():
		var pp := _pinta_ponto[k]
		_pinta_ponto[k] = alvo if not pp.is_finite() or pp.distance_to(alvo) > 3.0 else pp.lerp(alvo, 1.0 - exp(-6.0 * delta))
		alvo = _pinta_ponto[k]
	# para fora: do meio do casco até o ponto, na horizontal (e do lado do drone, se o ponto está no meio)
	var fora := alvo - a.casco.global_position
	fora.y = 0.0
	if fora.length() < 0.4:
		fora = a.global_basis.x * s
	fora = fora.normalized()
	var vaga := alvo + fora * 1.3 + Vector3(0, 0.55, 0)
	vaga.y = maxf(vaga.y, TerrenoTeste.altura(vaga.x, vaga.z) + 0.6)
	for d in _manut:
		d.cor_tinta = Pintura.cores(_pinta_malhas_e)[0] if _pinta_malhas_e != "" else Color.WHITE
	return [alvo, vaga]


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
	sel = MenuOficina.SEL_MAPA  # (a oficina abre no mapa, cheio: relatório §330)
	jogo.camera.zoom = false  # a oficina tem a câmera dela; ao fechar, volta sem o zoom
	corpo.auto = true  # a sonda para enquanto escolhe (o controle vai para a lista)
	corpo.auto_comando = Vector2.ZERO
	corpo.auto_mira = Vector3.INF
	corpo.auto_metralha = false
	corpo.auto_foguete = false
	oficina.abrir()
	Som.ui("ui_clique")


func fechar_menu() -> void:
	if not menu:
		return
	menu = false
	oficina.fechar()
	if corpo:
		corpo.auto = false


## A linha `sel` da lista: a 0 é o conserto; as outras, as melhorias e os projetos da Terra (os fechados não se
## compram). Comprada, a peça entra nos pedidos e os drones de manutenção a trazem da base (relatório §151).
func comprar() -> void:
	if oficina.no_mapa():
		oficina.marcar_mapa()
		return
	if oficina.na_pintura():
		oficina.confirmar()
		return
	if sel == 0:
		var por := pedir_conserto()
		if por != "":
			Som.ui("ui_negado")
			jogo.hud_jogo.noticia("conserto", por, "conserto")
		return  # (pedido, a tela fica aberta: o card mostra o pedido apagado e os drones vindo, relatório §316)
	var m: Dictionary = _itens()[sel - 1]
	var id := String(m["id"])
	if compradas.has(id) or pendentes.has(id):
		Som.ui("ui_negado")
		return
	if _fechado(m):
		Som.ui("ui_negado")  # (o card mostra o cadeado e o lugar que o abre)
		return
	if xp < int(m["custo"]):
		Som.ui("ui_negado")  # (o card mostra quanto falta)
		return
	xp -= int(m["custo"])
	pendentes.append(id)
	_chamar_manut()
	jogo.hud_jogo.noticia("pedido: %s" % String(m["nome"]).to_lower(), "os drones da base trazem a peça", id if Icones.D.has(id) else "conserto", HudJogo.CIANO)
	print("SONDA: pediu %s; sobram %d de experiência" % [id, xp])


## O direcional do controle ou as setas do teclado, apertados agora (sem a repetição da tecla segurada); senão, zero.
static func _seta(event: InputEvent) -> Vector2:
	if event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_UP: return Vector2.UP
			JOY_BUTTON_DPAD_DOWN: return Vector2.DOWN
			JOY_BUTTON_DPAD_LEFT: return Vector2.LEFT
			JOY_BUTTON_DPAD_RIGHT: return Vector2.RIGHT
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_UP: return Vector2.UP
			KEY_DOWN: return Vector2.DOWN
			KEY_LEFT: return Vector2.LEFT
			KEY_RIGHT: return Vector2.RIGHT
	return Vector2.ZERO


## △ / E e o botão da vista do drone, antes do resto do jogo. Devolve se usou o evento.
func entrada(event: InputEvent) -> bool:
	if estado == Drone.CAIU:
		return false
	if menu:
		# o direcional e as setas: com o mapa, cima e baixo trocam a parte e os lados pulam de ponto; o analógico e
		# W A S D andam com a mira da carta (`TelaMapa._anda`)
		var seta := _seta(event)
		if oficina.no_mapa():
			if seta.y != 0.0:
				oficina.mover(seta)
				return true
			if seta.x != 0.0:
				oficina.pular_mapa(seta)
				return true
			for acao: String in ["frente", "tras", "esquerda", "direita", "ui_up", "ui_down", "ui_left", "ui_right"]:
				if event.is_action(acao):
					return true
		elif seta != Vector2.ZERO:
			oficina.mover(seta)
			return true
		for par: Array in [[["ui_up", "frente"], Vector2.UP], [["ui_down", "tras"], Vector2.DOWN],
				[["ui_left", "esquerda"], Vector2.LEFT], [["ui_right", "direita"], Vector2.RIGHT]]:
			for acao: String in par[0]:
				if event.is_action_pressed(acao):
					oficina.mover(par[1])
					return true
		if event.is_action_pressed("pular") or event.is_action_pressed("ui_accept"):
			comprar()
			return true
		if event.is_action_pressed("drone") or event.is_action_pressed("soltar") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("agir"):
			if not oficina.voltar():  # (com a grade das tintas aberta, o cancelar só a fecha)
				fechar_menu()
			return true
		return false
	if event.is_action_pressed("zoom"):  # (relatório §319)
		jogo.camera.alternar_zoom()
		return true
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
					jogo.hud_jogo.noticia("a horda vem atrás", "afaste-se %d m do lugar" % int(DESISTE), "inseto", HudJogo.VER)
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
	if cenarios and cenarios.entrada(event):
		return true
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
			jogo.hud_jogo.noticia("conserto e melhorias", por, "conserto")
		return true
	return false


# ---------------------------------------------------------------- a tela

## A tela da sonda (docs/VISUAL-HUD.md §7): a `TelaSonda` e, com o menu aberto, o `MenuOficina`.
func desenhar_tela(hud: HudJogo) -> void:
	TelaSonda.desenhar(self, hud)


## O lugar de id `id`, ou vazio.
func _lugar_id(id: int) -> Dictionary:
	for l in jogo.planeta.lugares:
		if int(l["id"]) == id:
			return l
	return {}


## As linhas da lista depois do conserto: as melhorias e os projetos da Terra, os fechados também.
func _itens() -> Array:
	return MELHORIAS + ArquivoTerra.PROJETOS


## Um projeto da Terra que o arquivo ainda não tem (fica apagado na lista, com o lugar que o abre); uma melhoria que a
## ficha ainda não abriu (com o cadeado e quantas perguntas abrem).
func _fechado(m: Dictionary) -> bool:
	if m.has("tipo"):
		return not ArquivoTerra.projeto_aberto(String(m["id"]))
	return travas and not teste and ficha().size() < int(m.get("ficha", 0))  # (relatório §270)
