class_name Num
extends RefCounted
## Os números de partida (doc §26, §27 e §28) num lugar só, como o `config.ts` do Outpost 7: o balanceador e os
## testes mexem aqui. Tempos em segundos, distâncias em metros, custos em metal (e biomassa, onde diz "bio").

const CELULA := 2.0  # a grade da base é a mesma do enxame

# ---- a partida (doc §5.2, §13, §16)
# §28: a primeira calma dava para murar tudo, pôr meia dúzia de torres e já abrir melhorias. Agora o começo é
# apertado: metal para um extrator e uma torre, e a calma curta.
const METAL_INICIAL := 150
const CALMA_PRIMEIRA := 300.0
const CALMA := 300.0
const AVISO := 45.0
const RESCALDO := 25.0  # o começo da calma que a tela chama de rescaldo
const SAVE_A_CADA := 30.0  # na calma, o jogo grava de tempos em tempos (doc §89): fechar à força perde no máximo isso
const CALMA_VOLTA := 30.0  # o save do meio da calma volta com pelo menos isso de calma (para se achar antes da sirene)
const HORDA_MAX := 300.0  # depois disso, quem sobrou recua
## Os comuns da §29 (a parte das vagas da horda; o resto é do corredor, nunca menos de CORREDOR_MIN).
const RASTEJADOR_PARTE := 0.25  # desde a primeira horda, crescendo um pouco a cada ciclo
const RASTEJADOR_MAX := 0.3
const MATILHA := 3  # rastejadores por vaga (era 2; a B6, doc §86: mais bichos sem dobrar a força)
const FERRAO_PARTE := 0.08  # desde a segunda
const FERRAO_MAX := 0.15
const CORREDOR_MIN := 0.25
const SAIDA_RAIO := 150.0  # de onde a horda sai, a partir do módulo (sem ninhos: as cenas de teste)
## O território do enxame (doc §37): os insetos não passam disto, a partir do módulo, e a base não constrói além. O
## mapa vai até a serra, a uns 860 m; o resto é para andar e achar coisas.
const TERRITORIO := 470.0
const SAIDA_TEMPO := 12.0  # a onda leva isso para sair das bocas do ninho (doc §37)
const SAIDA_RITMO_MIN := 3.0  # insetos por segundo, no mínimo
# A horda da §28: poucos e fortes. Dezenas no começo, algumas centenas no fim.
const HORDA_INICIAL := 12
const HORDA_CRESCE := 1.2  # por ciclo (§13)
const TETOS := [160, 380, 620, 800]  # o teto da horda em cada estágio, em vagas (§13; o 3 na §76, o 4 na §78; a B6, doc §86, subiu com a prova de carga: eram 150, 320, 520 e 650)
const ESTAGIO_SALTO := [1.0, 1.3, 1.6, 1.9]  # cada estágio multiplica a horda do ciclo
## O estágio 3 (doc §76). A matriz é a elite: cada uma conta como MATRIZ_VAGAS na conta da horda. Ela vem desde a
## segunda horda do estágio, uma; da quinta em diante, duas.
const MATRIZ_VAGAS := 10
const ESCAVADOR_PARTE := 0.05  # desde a primeira horda do estágio 3, crescendo
const ESCAVADOR_MAX := 0.10
const BOMBARDEIRO_PARTE := 0.04
const BOMBARDEIRO_MAX := 0.10
## O estágio 4 (doc §78): as matrizes ficam comuns (duas desde a primeira horda, até quatro) e entram as elites,
## insetos comuns maiores e mais duros, com as frestas roxas. A parte das elites cresce a cada ciclo do estágio e,
## com a horda no teto, o que passaria do teto vira elite: a horda para de crescer e fica mais forte (§13).
const ELITE_PARTE := 0.06  # na primeira horda do estágio 4
const ELITE_CRESCE := 0.02  # por ciclo do estágio
const ELITE_MAX := 0.4
const ELITE_TETO := 0.5  # cada 100% que a horda passaria do teto vira 50 pontos de elite
const MATRIZ_MAX := 4
## O túnel (doc §76): o monte estufa no chão tanto antes de o primeiro escavador sair (o aviso de todos). O sensor
## sísmico ouve desde que ele cava, a até SENSOR_ALCANCE da saída.
const TUNEL_AVISO := 6.0
const ONDA_INTERVALO := 45.0  # a horda vem em ondas, uma depois da outra, por lados diferentes
const FRENTE_LARGURA := 70.0  # a onda sai numa frente larga, não em fila
const FRENTE_FUNDO := 18.0
const ESPERA_MAX := 25.0  # depois que a onda chega, espera no máximo isso antes de investir

# ---- o robô
const ROBO_VIDA := 120.0
const ROBO_SARA := 6.0  # vida por segundo, depois de SARA_ESPERA s sem levar mordida
const SARA_ESPERA := 5.0
const CORPO_CUSTO := 50  # o módulo imprime um corpo novo (§16); a linha Cópia do cilindro baixa
const CORPO_TEMPO := 15.0

# ---- os prédios. `tam` em células (x, z); a vida é a do C++ (o enxame morde). `energia`: o que rende (+) ou
# gasta (-) na rede; `rede`: o raio que ele cobre (o módulo e o poste); `ruido`: o que puxa a horda (§13);
# `projeto`: a pesquisa que o abre (sem ele, vem desde o começo).
const PREDIOS := {
	"modulo": {"nome": "Módulo de pouso", "custo": 0, "vida": 4000.0, "tam": Vector2i(4, 4), "obra": 0.0, "energia": 12, "rede": 44.0},
	"muro": {"nome": "Muro", "custo": 4, "vida": 400.0, "tam": Vector2i(1, 1), "obra": 1.2},
	"portao": {"nome": "Portão", "custo": 15, "vida": 300.0, "tam": Vector2i(3, 1), "obra": 5.0},
	"torre": {"nome": "Torre leve", "custo": 75, "vida": 300.0, "tam": Vector2i(1, 1), "obra": 10.0, "energia": -2},
	"extrator": {"nome": "Extrator", "custo": 70, "vida": 300.0, "tam": Vector2i(2, 2), "obra": 10.0, "energia": -3, "ruido": 1},
	"painel": {"nome": "Painel solar", "custo": 35, "vida": 150.0, "tam": Vector2i(2, 2), "obra": 4.0, "energia": 6},
	"poste": {"nome": "Poste", "custo": 10, "vida": 120.0, "tam": Vector2i(1, 1), "obra": 2.0, "rede": 20.0},
	"antena": {"nome": "Antena", "custo": 120, "vida": 250.0, "tam": Vector2i(2, 2), "obra": 12.0, "energia": -4},
	"cilindro": {"nome": "Cilindro de montagem", "custo": 150, "vida": 600.0, "tam": Vector2i(3, 2), "obra": 16.0, "energia": -5},
	"geotermico": {"nome": "Gerador geotérmico", "custo": 120, "vida": 400.0, "tam": Vector2i(2, 2), "obra": 14.0, "energia": 30, "ruido": 4, "projeto": "geotermico"},
	"digestor": {"nome": "Digestor", "custo": 90, "vida": 350.0, "tam": Vector2i(2, 2), "obra": 12.0, "energia": -4, "ruido": 1, "projeto": "digestor"},
	"forja": {"nome": "Forja", "custo": 120, "vida": 450.0, "tam": Vector2i(2, 2), "obra": 14.0, "energia": -6, "ruido": 2, "projeto": "forja"},
	"fabrica": {"nome": "Fábrica de combate", "custo": 140, "vida": 500.0, "tam": Vector2i(3, 2), "obra": 16.0, "energia": -5, "ruido": 2},
	# o posto avançado (doc §72): uma base menor longe do módulo, com rede própria, garagem e tremonha
	"posto": {"nome": "Posto avançado", "custo": 180, "vida": 900.0, "tam": Vector2i(3, 3), "obra": 22.0, "energia": 4, "rede": 32.0, "ruido": 1, "projeto": "posto"},
	# as respostas do estágio 3 (doc §76)
	"antiaerea": {"nome": "Torre antiaérea", "custo": 110, "vida": 320.0, "tam": Vector2i(2, 2), "obra": 12.0, "energia": -3, "projeto": "antiaerea"},
	"sensor": {"nome": "Sensor sísmico", "custo": 60, "vida": 150.0, "tam": Vector2i(1, 1), "obra": 6.0, "energia": -1, "projeto": "sensor"},
	# a resposta do estágio 4 (doc §78)
	"torre_pesada": {"nome": "Torre pesada", "custo": 160, "vida": 700.0, "tam": Vector2i(2, 2), "obra": 14.0, "energia": -4, "projeto": "torre_pesada"},
}
## A ordem dos prédios na visão do drone.
const MENU := ["muro", "portao", "torre", "extrator", "painel", "poste", "antena", "cilindro", "geotermico", "digestor", "forja", "fabrica", "posto", "antiaerea", "sensor", "torre_pesada"]
## Os que não precisam de rede (não gastam nada).
const SEM_REDE := ["modulo", "muro", "portao"]
const BASE_RAIO := 80.0  # até onde se põe muro e portão em volta do módulo (o resto vai onde a rede chega)
## O posto avançado (doc §72): vai a pelo menos POSTO_LONGE m do módulo e POSTO_ENTRE m de outro posto; põe muro e
## portão até POSTO_MURO m dele. Ele é um nó da rede por conta própria (o relé fala com o módulo sem cabo).
const POSTO_LONGE := 110.0
const POSTO_ENTRE := 60.0
const POSTO_MURO := 32.0  # o mesmo raio da rede dele: um anel só na visão do drone

## Os caçadores (doc §73): uma parte da horda vai atrás dos prédios fora da base, a mais de CACA_LONGE m do módulo
## (a mesma medida do arco de espera, no C++). Os prédios a até CACA_JUNTA m uns dos outros são um grupo, e o grupo
## de mais barulho é o alvo: os prédios barulhentos dele (o posto, o extrator, o geotérmico...). A parte da horda
## que vai sobe com o barulho do alvo (`caca_parte`); com menos de CACA_MIN insetos, não vai ninguém.
const CACA_LONGE := 120.0
const CACA_JUNTA := 40.0
const CACA_MIN := 5
const CACA_ATRASO := 10.0  # s depois da primeira onda
const CACA_NOMES := {"posto": "o posto", "extrator": "o extrator", "geotermico": "o geotérmico", "digestor": "o digestor", "forja": "a forja", "fabrica": "a fábrica"}
## O nome de cada prédio com o artigo, para dizer onde o túnel sai (doc §76): "perto da torre".
const NOMES_COM_ARTIGO := {"modulo": "o módulo", "torre": "a torre", "antiaerea": "a antiaérea", "sensor": "o sensor", "torre_pesada": "a torre pesada", "extrator": "o extrator",
	"painel": "o painel", "poste": "o poste", "antena": "a antena", "cilindro": "o cilindro", "geotermico": "o geotérmico",
	"digestor": "o digestor", "forja": "a forja", "fabrica": "a fábrica", "posto": "o posto"}


## A parte da horda que caça um alvo com `ruido_` de barulho: 20% com 1 (um posto sozinho), 25% com 2 (o posto e
## o extrator dele), até 40%.
static func caca_parte(ruido_: float) -> float:
	return clampf(0.15 + 0.05 * ruido_, 0.2, 0.4)
const MURO_MAX := 40  # células de muro numa linha só
const DEMOLIR_VOLTA := 0.5  # quanto do custo volta ao desmontar um prédio pronto
const CONSERTO := 0.02  # metal por ponto de vida consertado
## O teto do conserto (doc §96, a E3): consertar a vida inteira custa no máximo metade do custo do prédio. Antes o
## muro (4 de metal, 400 de vida) saía por 8 consertado e por 2 desmontado e refeito. O módulo não tem custo e
## segue no CONSERTO.
const CONSERTO_TETO := 0.5

# ---- o drone construtor
const DRONE_VEL := 16.0
const DRONE_ALTURA := 6.0
const DRONE_SOBE := 4.5  # o drone sai do pad subindo reto até 4,5 m acima dele, e desce por ali (doc §53)
const DRONE_POUSA := 3.0  # a velocidade de subir e descer do pad
const DRONE_CONSERTA := 160.0  # vida por segundo que o drone devolve soldando (o módulo inteiro em 25 s; doc §51)
const PERGUNTA_CONSERTO := 15.0  # s que a pergunta "consertar a base?" fica na tela depois da horda

# ---- a torre leve
## A torre leve (doc §96, a E4): por metal o atirador da tropa (35, anda, não gasta energia) rendia 50% mais. Ela
## ganhou o que só ela tem: mais alcance que o atirador (20 m) e mais dano por tiro. Eram 22 m e 1,6.
const TORRE_ALCANCE := 26.0
const TORRE_CADENCIA := 2.5  # tiros por segundo
const TORRE_DANO := 2.0  # o corredor tem 8 de vida: quatro tiros
const TORRE_GIRO := 5.0  # rad/s: a cabeça gira até o alvo (doc §53; antes ela pulava para ele a cada tiro)
const TORRE_FOLGA := 9.0  # graus: só atira com o cano até tanto fora do alvo
const TORRE_TROCA := 2.0  # m: o alvo de agora fica, a não ser que outro esteja tanto mais perto
const ESPERA_DIST := TORRE_ALCANCE + 8.0  # a onda para a isso além da borda da base, fora do alcance das torres

# ---- a torre antiaérea e o sensor sísmico (doc §76): chegam com o marco 2
## A antiaérea só vê quem voa, mais longe que a torre leve: os dois canos soltam rajadas de estilhaço que estouram
## no alvo (uma área pequena), e a cabeça ergue os canos até o alto.
const ANTIAEREA_ALCANCE := 48.0
const ANTIAEREA_CADENCIA := 3.0  # tiros por segundo
const ANTIAEREA_DANO := 3.5  # cada estilhaço; o zumbidor tem 2,5 e a vespa 12: quatro tiros
## (os raios dos estouros cresceram 1,5 vez na E2, doc §96)
const ANTIAEREA_AREA := 2.4  # o raio do estilhaço
const ANTIAEREA_GIRO := 4.0  # rad/s
const SENSOR_ALCANCE := 70.0  # m: ouve a saída de um túnel até aí

# ---- a torre pesada (doc §78): chega com o marco 3
## Um canhão de área: gira devagar, mira onde os insetos do chão estão mais juntos e solta uma granada em arco
## baixo, que estoura no alvo. O estouro não olha a couraça (a resposta ao couraçado e à matriz). Não vê quem voa e
## não atira perto de si.
const TORRE_PESADA_ALCANCE := 42.0
const TORRE_PESADA_MIN := 8.0  # m: mais perto que isto, não atira (o estouro a pegaria)
const TORRE_PESADA_DANO := 14.0  # o corredor tem 8, o couraçado 40 (vezes 2,5 nas elites)
const TORRE_PESADA_AREA := 5.25
const TORRE_PESADA_ESPERA := 2.4  # s entre um tiro e o próximo
const TORRE_PESADA_VEL := 55.0  # m/s, a granada
const TORRE_PESADA_GIRO := 1.4  # rad/s: devagar, o flanco dela é fraco

# ---- o extrator e as jazidas
const EXTRATOR_RITMO := 0.35  # metal por segundo, com a rede cheia
const EXTRATOR_DEPOSITO := 60
## Os anéis (doc §14 e §72): quanto mais longe, mais rica a jazida, em metal guardado e no teor, que multiplica o
## ritmo do extrator. [estoque, teor], entre eles em linha reta.
const JAZIDA_TEOR := [[400, 1.0], [900, 1.25], [2000, 1.5], [3000, 1.75], [5000, 2.25]]
## O anel de fora, sorteado por planeta (doc §72): JAZIDAS_LONGE jazidas de JAZIDA_LONGE de metal, uma em cada
## quarto da volta, de ANEL_FORA.x a ANEL_FORA.y m do módulo, e FISSURAS_LONGE fissuras de FISSURA_FORA.x a .y m.
const JAZIDAS_LONGE := 4
const JAZIDA_LONGE := 5000
const ANEL_FORA := Vector2(320.0, 430.0)
const FISSURAS_LONGE := 2
const FISSURA_FORA := Vector2(250.0, 420.0)
## Sem extrator (ou sem coletor) e sem metal para fazer um, o módulo raspa sucata até dar (doc §37): mais devagar que
## um extrator, para não valer a pena ficar sem.
const SUCATA_RITMO := 0.3

# ---- os coletores (doc §9.1)
const COLETOR_CUSTO := 40
const COLETOR_OBRA := 8.0  # o módulo imprime um
const COLETOR_VIDA := 12.0
const COLETOR_VEL := 4.5
const COLETOR_VEL_CHEIO := 3.8
const COLETOR_CARGA := 15
const COLETOR_CARREGA := 3.0  # tempo parado no extrator (e juntando carcaça)
const COLETORES_MAX := 12
const COLETORES_INICIO := 2

# ---- a visão do drone (doc §8.1)
const DRONE_TEMPO := 0.25  # o tempo corre a 25% com o drone aberto na sirene e na horda (na calma, normal: doc §96)

# ---- a energia (doc §10): a rede é o que rende menos o que gasta, sem bateria (nem noite, por enquanto)
const ENERGIA_PARA := 0.25  # abaixo disso (o que rende sobre o que gasta) os prédios param

# ---- a biomassa: as carcaças da horda, pelo digestor
const CARCACA_VIDA := 600.0  # quanto uma carcaça fica no chão (o C++ apaga depois)
const CARCACA_RAIO := 70.0  # até onde os coletores buscam carcaça, a partir do módulo
const CARCACA_CARGA := 12  # unidades de biomassa por viagem
const CARCACA_JUNTA := 6.0  # o raio em que o coletor junta as carcaças em volta de onde parou
const DIGESTOR_RITMO := 0.5  # biomassa por segundo, com a rede cheia
const DIGESTOR_TANQUE := 80

# ---- a regra de cada planeta (doc §125, a K2; `RegraPlaneta`)
const TEMPESTADE_ALCANCE := 0.7  # deserto: o alcance das torres com a tempestade cheia
const TEMPESTADE_DURA := 150.0  # s: começa com a sirene e pega boa parte da horda
const TEMPESTADE_SOBE := 8.0  # s para chegar e para passar
const TEMPESTADE_NEVOA := 8.0  # a névoa fica tantas vezes mais densa
const TEMPESTADE_SOL := 0.55  # e o sol, tanto mais fraco
const FLORESTA_CARGA := 1.5  # floresta: a biomassa de cada carcaça
const CHEIRO_POR_CARCACA := 0.05  # floresta: o barulho de cada carcaça no chão perto da base (20 = 1 de barulho)
const CHEIRO_MAX := 4.0  # o de um geotérmico
const CHEIRO_RAIO := 120.0  # m do módulo
const ALAGADO_PAINEL := 0.6
const ALAGADO_GEOTERMICO := 1.4
const GELO_SARA := 0.33  # gelo: o robô sara a tanto longe de um prédio ligado
const GELO_PERTO := 30.0  # m da borda do prédio

# ---- os dados (doc §10 e §11)
const DADOS_ESPECIE := 15  # a primeira leitura de cada espécie
const DADOS_HORDA := 10  # cada horda vencida: 10 + 3 por ciclo
const DADOS_HORDA_CICLO := 3
const ESCANER_ALCANCE := [25.0, 40.0, 60.0, 90.0]  # pelo nível dos sensores
# o estudo de perto de um lugar (doc §51): △ / E a até ESTUDO_ALCANCE m da borda dele; leva ESTUDO_TEMPO s mais
# ESTUDO_TEMPO_DADO por dado que ele rende (3,6 s num de 12, 6,5 s num de 70); andar mais que ESTUDO_FOLGA perde
const ESTUDO_ALCANCE := 5.0
const ESTUDO_TEMPO := 3.0
const ESTUDO_TEMPO_DADO := 0.05
const ESTUDO_FOLGA := 0.45
const RELATORIO_CUSTO := 50
const RELATORIO_SOBE := 25  # cada relatório enviado encarece o próximo
const RELATORIO_TEMPO := 20.0  # transmitindo na antena (com a rede cheia)
## O marco 1 (§11): conta a primeira parte da história e sobe o planeta para o estágio 2.
## Os marcos (doc §11, §27 e §76): cada um conta uma parte da história e sobe o planeta um estágio. O 2 traz, de
## resposta da colônia, os projetos de `abre` (sem crédito).
const MARCOS := [
	{"dados": 200, "especies": 3, "relatorios": 4, "tempo": 40.0, "abre": [],
		"texto": "O primeiro relatório grande: conta o que a sonda achou aqui e sobe o planeta para o estágio 2 (hordas maiores, o couraçado e o cuspidor)."},
	{"dados": 400, "especies": 6, "relatorios": 8, "tempo": 60.0, "abre": ["antiaerea", "sensor"],
		"texto": "O segundo relatório grande: conta o que a sonda leu do enxame e sobe o planeta para o estágio 3 (hordas maiores, o escavador, a vespa-bomba e a matriz). A colônia responde com a torre antiaérea e o sensor sísmico."},
	{"dados": 700, "especies": 9, "relatorios": 12, "tempo": 80.0, "abre": ["torre_pesada", "caca"],
		"texto": "O terceiro relatório grande: conta como o enxame se defende e sobe o planeta para o estágio 4 (as hordas mais fortes, as elites e mais matrizes). A colônia responde com a torre pesada e o caça."},
]
const MARCO: Dictionary = MARCOS[0]  # o primeiro (os testes da Etapa 2)

## Os projetos que os créditos dos relatórios abrem (de 1 a 3 créditos, `PROJETO_CREDITOS`). "linha" abre uma linha do cilindro; "arma", uma arma
## da Forja; "predio", um prédio da visão do drone.
const PROJETOS := {
	"geotermico": {"titulo": "Gerador geotérmico", "tipo": "predio", "texto": "energia forte, só nas fissuras; faz barulho"},
	"digestor": {"titulo": "Digestor", "tipo": "predio", "texto": "os coletores trazem carcaças e ele faz biomassa"},
	"forja": {"titulo": "Forja", "tipo": "predio", "texto": "armas novas e munição pesada"},
	"posto": {"titulo": "Posto avançado", "tipo": "predio", "texto": "uma base menor longe do módulo: rede própria, garagem e tremonha dos coletores, munição"},
	"chassi": {"titulo": "Chassi", "tipo": "linha", "texto": "vida e blindagem do robô"},
	"motor": {"titulo": "Motor", "tipo": "linha", "texto": "esquiva, pulo e pulo duplo"},
	"dissipador": {"titulo": "Dissipador", "tipo": "linha", "texto": "esfria mais depressa e os golpes esquentam menos"},
	"encaixes": {"titulo": "Encaixes", "tipo": "linha", "texto": "mais armas na roda (de 2 até 6)"},
	"sensores": {"titulo": "Sensores", "tipo": "linha", "texto": "os sensores alcançam mais longe"},
	"copia": {"titulo": "Cópia", "tipo": "linha", "texto": "o corpo novo sai mais barato e mais depressa"},
	"lanca_chamas": {"titulo": "Lança-chamas", "tipo": "arma", "texto": "cone curto de fogo; esquenta rápido"},
	"arco": {"titulo": "Arco elétrico", "tipo": "arma", "texto": "o raio pula de inseto em inseto, até 6"},
	"morteiro": {"titulo": "Morteiro de ombro", "tipo": "arma", "texto": "estouro grande e lento, bom na pilha do muro"},
	"antiaereo": {"titulo": "Antiaéreo", "tipo": "tropa", "texto": "o robô da tropa que derruba os voadores com mísseis"},
	"comando": {"titulo": "Comando", "tipo": "tropa", "texto": "a tropa sobe de 8 para 16 robôs"},
	# as máquinas (doc §71): cada projeto deixa o drone construir uma; o do andador só aparece com o leve
	# comprado, e o do cerco com o andador. O leve (doc §82) é a primeira e a mais barata, aberta desde o começo,
	# sem pesquisa ("livre"): não está na lista da pesquisa
	"leve": {"titulo": "Mecha leve", "tipo": "maquina", "texto": "o primeiro mecha: rápido, seis patas de aranha e a arma no teto", "livre": true},
	"andador": {"titulo": "Andador", "tipo": "maquina", "texto": "o mecha médio: duas metralhadoras, foguetes e a pancada"},
	"cerco": {"titulo": "Cerco", "tipo": "maquina", "texto": "o tanque de cerco: canhão, metralhadora e morteiros, ancorado"},
	# as respostas do estágio 3 (doc §76): não estão na lista da pesquisa; o marco 2 abre as duas
	"antiaerea": {"titulo": "Torre antiaérea", "tipo": "predio", "texto": "só contra quem voa, até 48 m: o zumbidor e a vespa-bomba", "marco": 2},
	"sensor": {"titulo": "Sensor sísmico", "tipo": "predio", "texto": "ouve o escavador cavando e mostra onde ele vai sair", "marco": 2},
	# a resposta do estágio 4 (doc §78): o marco 3 abre
	"torre_pesada": {"titulo": "Torre pesada", "tipo": "predio", "texto": "canhão de área até 42 m: estoura no meio do bando e não olha a couraça", "marco": 3},
	# o caça (doc §80), na linha dele, fora da fila dos mechas: abre com o marco 3, junto da torre pesada. Não está
	# na lista da pesquisa. O buggy saiu (doc §82): o leve é a máquina do começo
	"caca": {"titulo": "Caça", "tipo": "maquina", "texto": "paira e cruza nos dois dutos: a arma do queixo e os mísseis; esquenta pairando", "marco": 3},
}
const PROJETOS_ORDEM := ["geotermico", "digestor", "forja", "posto", "chassi", "motor", "dissipador", "encaixes", "sensores", "copia", "lanca_chamas", "arco", "morteiro", "antiaereo", "comando", "andador", "cerco"]
## A pesquisa em faixas (doc §126, a K3): o que muda o começo da partida custa um crédito, o que muda o meio dois, e
## o que muda o fim três. Antes eram todos de um crédito, e no fim da partida o jogador tinha quase tudo.
const PROJETO_CREDITOS := {"geotermico": 1, "digestor": 1, "chassi": 1, "sensores": 1, "lanca_chamas": 1, "arco": 1,
	"forja": 2, "posto": 2, "motor": 2, "dissipador": 2, "encaixes": 2, "morteiro": 2, "antiaereo": 2, "andador": 2,
	"copia": 3, "comando": 3, "cerco": 3}
## Os pares de escolha (doc §126): abrir um tranca o outro até o fim da partida. A arma do bando (o fogo ou o raio),
## o corpo do robô (o salto, ou o calor: o voo saiu na §138) e o fim da partida (o corpo barato, ou a tropa de 16).
const PARES := [["lanca_chamas", "arco"], ["motor", "dissipador"], ["copia", "comando"]]


static func creditos_de(projeto: String) -> int:
	return int(PROJETO_CREDITOS.get(projeto, 1))


## O outro projeto do par de `projeto`, ou "" se ele não tem par.
static func par_de(projeto: String) -> String:
	for p: Array in PARES:
		if p[0] == projeto:
			return p[1]
		if p[1] == projeto:
			return p[0]
	return ""


# ---- o cilindro de montagem (doc §6.3): seis linhas de três níveis
const LINHAS := ["chassi", "motor", "dissipador", "encaixes", "sensores", "copia"]
const LINHA_CUSTO := [{"metal": 90, "bio": 0}, {"metal": 160, "bio": 25}, {"metal": 260, "bio": 60}]
const LINHA_TEMPO := 4.0  # os braços do teto trocam as peças
const CHASSI_VIDA := [120.0, 145.0, 170.0, 200.0]
const CHASSI_BLINDAGEM := [0.0, 25.0, 50.0, 80.0]
const BLINDAGEM_ESPERA := 8.0  # sem levar dano, a blindagem volta
const BLINDAGEM_VOLTA := 10.0  # por segundo
const ACIDO_BLINDAGEM := 2.0  # o ácido come a blindagem em dobro
const MOTOR_PECAS := ["bocais", "amortecedores", "jatos"]  # as melhorias do Fagulha, uma por nível (as asas saíram com o voo)
const DISSIPADOR_PECAS := ["radiador", "celulas", "radiador2"]
const ENCAIXES := [2, 3, 4, 6]
# o corpo novo (doc §128, a K5): a morte fica mais cara no fim. O preço é o da base mais o do chassi (um
# corpo melhor custa mais para imprimir), e a cópia tira uma parte dele. Sem chassi e sem cópia, 50, como antes.
const COPIA_BASE := 50
const COPIA_FATOR := [1.0, 0.8, 0.6, 0.4]  # pelo nível da cópia (eram 50, 40, 30 e 20 de metal)
const CORPO_CHASSI := [0, 40, 90, 150]  # de metal a mais, pelo nível do chassi
const COPIA_TEMPO := [15.0, 12.0, 9.0, 7.0]
const CORPO_CHASSI_TEMPO := [0.0, 2.0, 4.0, 6.0]  # s a mais, pelo nível do chassi
const SENSORES_FINO := 1.25  # o terceiro nível dos sensores lê mais dados de cada lugar
## O que cada nível faz, para a tela do cilindro.
const LINHA_TEXTO := {
	"chassi": ["vida 145 e blindagem 25; o corpo novo custa 40 a mais", "vida 170 e blindagem 50; o corpo novo custa 90 a mais",
		"vida 200 e blindagem 80; o corpo novo custa 150 a mais"],
	"motor": ["bocais largos: a esquiva vai mais longe", "molas: pula mais alto e pousa sem tranco", "jatos de salto: o pulo duplo sobe mais"],
	"dissipador": ["radiador de aletas: esfria mais depressa", "células: esfria o dobro no chão", "radiador duplo: os golpes esquentam a metade"],
	"encaixes": ["3 armas na roda", "4 armas na roda", "6 armas na roda"],
	"sensores": ["sensores até 40 m", "sensores até 60 m e todos os lugares na bússola", "sensores até 90 m e leitura fina (+25% de dados)"],
	"copia": ["corpo novo 20% mais barato, em 12 s", "corpo novo 40% mais barato, em 9 s", "corpo novo 60% mais barato, em 7 s"],
}

# ---- a Forja (doc §6.2 e §8.2)
const FORJA_ARMAS := {
	"duplo": {"metal": 40, "bio": 0},
	"precisao": {"metal": 60, "bio": 0},
	"canhao": {"metal": 90, "bio": 10},
	"misseis": {"metal": 110, "bio": 20},
	"lanca_chamas": {"metal": 80, "bio": 15, "projeto": "lanca_chamas"},
	"arco": {"metal": 90, "bio": 20, "projeto": "arco"},
	"morteiro": {"metal": 100, "bio": 25, "projeto": "morteiro"},
}
const FORJA_ORDEM := ["duplo", "precisao", "canhao", "misseis", "lanca_chamas", "arco", "morteiro"]
## A munição pelo módulo (doc §52): perto dele (do meio, no plano), o robô repõe os lançadores sozinho, uma
## unidade por vez, pagando só metal (a Forja vende em pacote, com biomassa).
const MUNICAO_RAIO := 14.0
const MUNICAO_PASSO := 0.45  # s por unidade
const MUNICAO_PRECO := {"granadas": 4, "misseis": 2, "morteiros": 3}  # metal por unidade
const FORJA_MUNICAO := {
	"granadas": {"titulo": "Granadas", "leva": 3, "metal": 10, "bio": 6, "max": 9},
	"misseis": {"titulo": "Mísseis", "leva": 8, "metal": 15, "bio": 10, "max": 24},
	"morteiros": {"titulo": "Morteiros", "leva": 6, "metal": 15, "bio": 12, "max": 18},
}
const FORJA_TEMPO := 3.0
const PERTO_PREDIO := 4.5  # quão perto da borda do prédio o robô usa (triângulo / E)

# ---- a tropa (doc §41). `alcance` em m, `dano` por tiro, `cadencia` em s entre tiros, `vel` em m/s; `mordida`: a
# parte da mordida que passa (o pesado aguenta mais); `projeto`: a pesquisa que abre o tipo (sem ele, desde o começo).
const TROPA := {
	"atirador": {"metal": 35, "bio": 0, "tempo": 12.0, "vida": 50.0, "alcance": 20.0, "dano": 1.1, "cadencia": 0.4, "vel": 5.2, "raio": 0.45,
		"texto": "fuzil de alcance médio; o grosso da tropa"},
	"chama": {"metal": 55, "bio": 10, "tempo": 16.0, "vida": 75.0, "alcance": 7.0, "dano": 0.9, "cadencia": 0.125, "vel": 5.0, "raio": 0.5,
		"abre": 15.0, "projeto": "lanca_chamas", "texto": "cone de fogo curto: limpa a massa que chega perto"},
	"antiaereo": {"metal": 60, "bio": 0, "tempo": 16.0, "vida": 45.0, "alcance": 32.0, "dano": 3.0, "cadencia": 0.6, "vel": 5.0, "raio": 0.45,
		"area": 2.25, "projeto": "antiaereo", "texto": "mísseis só nos voadores"},
	"pesado": {"metal": 90, "bio": 20, "tempo": 24.0, "vida": 180.0, "alcance": 18.0, "dano": 6.0, "cadencia": 1.6, "vel": 3.8, "raio": 0.7,
		"area": 3.75, "mordida": 0.5, "texto": "canhão de estouro; aguenta a mordida e segura a brecha"},
	"reparador": {"metal": 50, "bio": 0, "tempo": 16.0, "vida": 45.0, "alcance": 14.0, "dano": 0.0, "cadencia": 0.0, "vel": 5.2, "raio": 0.45,
		"conserta": 15.0, "cura": 6.0, "texto": "solda prédios (ao preço do conserto) e a tropa (de graça); sem arma"},
}
const TROPA_ORDEM := ["atirador", "chama", "antiaereo", "pesado", "reparador"]
const TROPA_TETO := [8, 16]  # sem e com o projeto Comando
const TROPA_FILA := 5  # por fábrica
const TROPA_COLEIRA := 14.0  # o quanto um robô da tropa se afasta do ponto da ordem para lutar
const TROPA_SARA := 2.0  # vida por segundo, depois de TROPA_SARA_ESPERA s sem mordida
const TROPA_SARA_ESPERA := 6.0
const TROPA_SEGUE_REFAZ := 4.5  # m que o robô anda antes de a tropa que o segue refazer os postos (doc §53)
const TROPA_MARCA := 40.0  # marcar com a tropa a até isso do robô manda ela para a marca
const TROPA_SOME := 20.0  # o robô caído afunda e some

# ---- o andador pesado pilotável (doc §50). Escolhas para o usuário confirmar jogando.
const ANDADOR_VIDA := 800.0  # o robô tem 120; o corredor morde 6
const ANDADOR_RAIO := 1.9  # o raio dele como presa do enxame (o casco de seis patas vai a 1,6 m do meio)
const ANDADOR_PERTO := 3.2  # a essa distância do meio dele o robô pode entrar
const ANDADOR_ALCANCE := 70.0  # m: a metralhadora dupla
const ANDADOR_DANO := 2.0  # por bala (o corredor tem 8: quatro balas)
const ANDADOR_CADENCIA := 14.0  # balas por segundo, somando os dois canos
const SONDA_MORDIDA := 0.4  # a sonda (relatório §149): o quanto de cada mordida passa para o corpo (o andador era para lutar com torres e tropa)
const SONDA_CADENCIA := 0.7  # a sonda (relatório §149): cada metralhadora atira 0,7 da cadência das duas juntas
const ANDADOR_GIRA := 0.35  # s para os canos pegarem velocidade antes da primeira bala
const ANDADOR_FOGUETES := 12  # seis em cada caixa
const ANDADOR_FOGUETE_DANO := 16.0
const ANDADOR_FOGUETE_AREA := 6.0
const ANDADOR_FOGUETE_VEL := 42.0  # m/s
const ANDADOR_FOGUETE_ESPERA := 0.45  # s entre um foguete e o próximo
const ANDADOR_RECARGA := 6.0  # s para as duas caixas encherem de novo, depois de esvaziar
const ANDADOR_REPOE_APOS := 2.0  # s sem soltar foguete para as caixas pela metade começarem a encher (doc §52)
const ANDADOR_REPOE := 0.5  # s por foguete, enchendo aos poucos (as 12 em 6 s, como a recarga das vazias)
const ANDADOR_PISAO_RAIO := 1.1
const ANDADOR_PISAO_DANO := 40.0  # o couraçado tem 40
const ANDADOR_TORRE_GIRO := 1.8  # rad/s: a torre segue a mira (era 2,4; mais devagar na E1, doc §95: o robô é o herói)
## O calor da metralhadora do andador e do cerco (doc §95, a E1; o pedido da §53.4, "com um limite de temperatura
## maior"): a rajada do robô ferve em uns 3 s de gatilho; esta, em 8. Fervendo, ela para até esfriar até
## METRALHA_VOLTA (uns 2,4 s). A arma leve do leve não esquenta: é fraca e de um cano só.
const METRALHA_CALOR := 8.0  # s de fogo seguido, de fria a fervendo
const METRALHA_ESFRIA := 3.0  # s de fervendo a fria, sem atirar
const METRALHA_VOLTA := 0.2  # fervendo, volta a atirar abaixo disto
const METRALHA_PAUSA := 0.3  # s depois do último tiro até começar a esfriar
## O cerco (doc §57, §61): mais vida e mais lento para mirar. O canhão atira devagar e forte, de longe, em qualquer
## hora; os morteiros sobem em arco e só ancorado.
const CERCO_VIDA := 1200.0
const CERCO_RAIO := 2.1  # como presa do enxame (o casco vai a 1,85 m do meio)
const CERCO_PERTO := 3.6
const CERCO_TORRE_GIRO := 1.4  # rad/s
const CERCO_CANHAO_ALCANCE := 160.0  # m
const CERCO_CANHAO_DANO := 60.0  # o couraçado tem 40
const CERCO_CANHAO_AREA := 4.5
const CERCO_CANHAO_ESPERA := 2.2  # s entre um tiro e o próximo
const CERCO_CANHAO_VEL := 140.0  # m/s, a granada
const CERCO_MORTEIROS := 6  # um em cada tubo
const CERCO_MORTEIRO_DANO := 35.0
const CERCO_MORTEIRO_AREA := 7.5
const CERCO_MORTEIRO_MIN := 18.0  # m: mais perto que isto, cai em 18 m
const CERCO_MORTEIRO_MAX := 140.0
const CERCO_MORTEIRO_ESPALHA := 4.0  # m em volta da mira
const CERCO_MORTEIRO_ESPERA := 0.25  # s entre um tubo e o próximo
const CERCO_MORTEIRO_RECARGA := 8.0  # s para os seis tubos encherem de novo, depois de esvaziar
const CERCO_MORTEIRO_REPOE_APOS := 3.0  # s sem atirar para os tubos pela metade começarem a encher
const CERCO_MORTEIRO_REPOE := 1.3  # s por morteiro, enchendo aos poucos
const CERCO_CADENCIA := 7.0  # balas por segundo da metralhadora do cerco (doc §67): uma só, a metade do andador

# ---- o leve aracnídeo (doc §69; a ordem de compra no §68): o primeiro mecha que o jogador compra (§67.1). Rápido e
# frágil, seis patas de aranha, a arma leve na torre do teto (360°, doc §70) e o sensor na cabeça; o motor no máximo e as luzes da potência
# são do `Andador` (`vel_potencia`). Escolhas para o usuário confirmar jogando.
const LEVE_VIDA := 350.0  # menos da metade do andador (800); o robô tem 120
const LEVE_RAIO := 1.3  # como presa do enxame (o casco vai a 1 m do meio)
const LEVE_PERTO := 2.9  # a essa distância do meio dele o robô pode entrar
const LEVE_TORRE_GIRO := 4.5  # rad/s: a arma do teto segue a mira depressa, os 360° (doc §70)
const LEVE_CADENCIA := 9.0  # balas por segundo da arma leve: um cano, quase sem esperar
const LEVE_GIRA := 0.06  # s até a primeira bala
const LEVE_PISAO_RAIO := 0.6
const LEVE_PISAO_DANO := 12.0  # as garras pequenas: o corredor (8) morre, o couraçado (40) não
const LEVE_SENSOR := 2.0  # pilotando o leve, a bússola vê os ninhos ao dobro e todos os lugares de pesquisa

# ---- as máquinas compradas (doc §71, a Etapa 4.1): a partida começa sem nenhuma. A pesquisa abre o projeto de cada
# uma, e a carta Máquina da visão do drone a paga: o drone (com o guindaste) a constrói na vaga. Uma de cada.
const MAQUINAS_ORDEM := ["leve", "andador", "cerco"]  # a fila de compra dos mechas (doc §68.4)
## Os veículos (doc §80): na linha deles, fora da fila (o caça com o marco 3; o buggy saiu na §82).
const VEICULOS := ["caca"]
const MAQUINAS := ["leve", "andador", "cerco", "caca"]  # todas, com uma vaga cada
const MAQUINA_CUSTO := {"leve": {"metal": 150, "bio": 20}, "andador": {"metal": 300, "bio": 40}, "cerco": {"metal": 450, "bio": 60},
	"caca": {"metal": 600, "bio": 80}}
const MAQUINA_OBRA := 60.0  # s do drone soldando na vaga

# ---- o caça C1 · Gavião (doc §79, §80): paira e cruza, com os rotores basculando. Pairando ele esquenta; fervendo,
# desce até perto do chão e não sobe enquanto não esfriar. No ar, só quem voa morde. Escolhas para o usuário
# confirmar jogando.
const CACA_VIDA := 520.0
const CACA_RAIO := 2.6  # como presa do enxame
const CACA_PERTO := 3.8  # da rampa (atrás) o robô entra; a essa distância do meio a tela convida
const CACA_VEL := 9.0  # m/s pairando, para qualquer lado
const CACA_CRUZEIRO := 26.0  # m/s para a frente, com os rotores deitados (Shift, ou o analógico até o fim)
const CACA_ACELERA := 7.0  # m/s²
const CACA_SOBE := 5.0  # m/s subindo ou descendo
const CACA_DECOLA := 7.0  # m acima do chão: a altura em que ele fica depois de decolar
const CACA_ALTO_MAX := 35.0
const CACA_FERVE_ALTO := 2.5  # fervendo, ele desce até aqui
const CACA_GIRO := 1.8  # rad/s: o nariz vira para onde a câmera olha
const CACA_AQUECE := 45.0  # s pairando até ferver
const CACA_ESFRIA := 15.0  # s cruzando até esfriar de todo (pousado, a metade)
const CACA_NO_AR := 2.0  # m: acima disso, o enxame do chão não morde
const CACA_TORRE_GIRO := 3.2  # rad/s: o berço do canhão embaixo do nariz
const CACA_CADENCIA := 6.0  # tiros por segundo da arma do queixo
const CACA_CANHAO_DANO := 5.0  # cada granadinha; estoura em volta (o zumbidor tem 2,5)
const CACA_CANHAO_AREA := 2.7
const CACA_ALCANCE := 110.0
const CACA_MISSEIS := 8  # quatro em cada casulo; o dano e o estouro são os dos foguetes do andador
const CACA_MISSIL_ESPERA := 0.35  # s entre um míssil e o próximo
const CACA_RECARGA := 8.0  # s para os dois casulos encherem, vazios (sem atirar, enchem um por vez)

# ---- o hangar, a sucata e o conserto das máquinas (doc §66). Escolhas para o usuário confirmar jogando.
const HANGAR_RAIO := 2.0  # m da vaga: a máquina parada ali está no hangar (o guindaste conserta e a munição enche)
const HANGAR_CONSERTA := 80.0  # vida por segundo que o guindaste devolve (o andador inteiro em 10 s)
const SUCATA_CONSERTO := 5.0  # a sucata custa 5 vezes o conserto por ponto de vida (o andador 80 de metal, o cerco 120)
const SUCATA_SOLDA := 0.25  # e solda a um quarto do ritmo (pelo drone, o andador leva 20 s e o cerco 30 s)

# ---- a pancada das máquinas (□ / X, doc §67): o casco sobe e bate as patas no chão, em roda
const MAQUINA_PANCADA_ESPERA := 8.0  # s entre uma e outra
const MAQUINA_PANCADA_DANO := 12.0  # o corredor tem 8: os pequenos morrem; os grandes voam para fora, tontos
const MAQUINA_PANCADA_FOLGA := 1.3  # m além dos pés que a onda ainda pega
const MAQUINA_PANCADA_FORCA := 12.0  # m/s com que joga para fora quem sobrou (mais forte perto do meio)


## O tamanho da horda no ciclo `c` (0 é a primeira) no `estagio` (1 ou 2), com a `pressao` do barulho da
## base (1 é neutro; de 0,85 a 1,3, §13).
## O teor de uma jazida com `estoque` de metal (doc §72): multiplica o ritmo do extrator.
static func teor(estoque: int) -> float:
	var t: Array = JAZIDA_TEOR
	if estoque <= int(t[0][0]):
		return float(t[0][1])
	for k in range(1, t.size()):
		if estoque <= int(t[k][0]):
			var f := float(estoque - int(t[k - 1][0])) / float(int(t[k][0]) - int(t[k - 1][0]))
			return lerpf(float(t[k - 1][1]), float(t[k][1]), f)
	return float(t[t.size() - 1][1])


static func horda(c: int, estagio := 1, pressao_ := 1.0) -> int:
	var b := HORDA_INICIAL * pow(HORDA_CRESCE, c) * float(ESTAGIO_SALTO[clampi(estagio - 1, 0, ESTAGIO_SALTO.size() - 1)])
	return mini(int(TETOS[clampi(estagio - 1, 0, TETOS.size() - 1)]), roundi(b * pressao_))


## Em quantas ondas a horda do ciclo `c` vem: uma no começo, depois duas e, do sexto ciclo em diante, três.
static func ondas(c: int) -> int:
	return 1 if c < 2 else (2 if c < 5 else 3)


## A mistura de espécies no ciclo `c`: [corredores, saltadores, zumbidores, couraçados, cuspidores, rastejadores,
## ferrões, escavadores, bombardeiros, matrizes]. Os dois comuns da §29 variam a mesma horda desde cedo: o rastejador vem desde a primeira, em matilha
## (cada vaga dele na conta da horda são `MATILHA` bichos, porque ele é fraco), e o ferrão entra no segundo ciclo.
## O saltador entra no segundo ciclo e o zumbidor no quarto ("no fim do estágio 1", §13). No estágio 2 (desde o
## ciclo `c_estagio`) vêm o couraçado e o cuspidor, crescendo a cada ciclo. No estágio 3 (doc §76) eles já vêm na
## parte cheia, e entram o escavador e o bombardeiro, crescendo, e a matriz (`MATRIZ_VAGAS` vagas cada). O corredor
## fica com o resto, nunca menos de `CORREDOR_MIN` das vagas.
static func mistura(c: int, estagio := 1, c_estagio := 0, pressao_ := 1.0) -> Array[int]:
	var total := horda(c, estagio, pressao_)
	var p := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	p[1] = 0.0 if c < 1 else minf(0.25, 0.08 + 0.03 * (c - 1))
	p[2] = 0.0 if c < 3 else minf(0.15, 0.06 + 0.02 * (c - 3))
	if estagio >= 2:
		var k := maxi(0, c - c_estagio) if estagio == 2 else 99
		p[3] = minf(0.12, 0.05 + 0.015 * k)
		p[4] = minf(0.10, 0.04 + 0.015 * k)
	p[5] = minf(RASTEJADOR_MAX, RASTEJADOR_PARTE + 0.015 * c)
	p[6] = 0.0 if c < 1 else minf(FERRAO_MAX, FERRAO_PARTE + 0.02 * (c - 1))
	var matrizes := 0
	if estagio >= 3:
		var k3 := maxi(0, c - c_estagio) if estagio == 3 else 99
		p[7] = minf(ESCAVADOR_MAX, ESCAVADOR_PARTE + 0.015 * k3)
		p[8] = minf(BOMBARDEIRO_MAX, BOMBARDEIRO_PARTE + 0.015 * k3)
		if estagio == 3:
			matrizes = 0 if k3 < 1 else (1 if k3 < 4 else 2)
		else:  # o estágio 4 (doc §78): duas desde a primeira horda, mais uma a cada três ciclos
			matrizes = mini(MATRIZ_MAX, 2 + maxi(0, c - c_estagio) / 3)
		matrizes = mini(matrizes, total / (MATRIZ_VAGAS * 3))
	var resto := total - matrizes * MATRIZ_VAGAS
	var outros := 0.0
	for e in range(1, 9):
		outros += p[e]
	var corta := minf(1.0, (1.0 - CORREDOR_MIN) / maxf(0.001, outros))
	var n: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var vagas := 0
	for e in range(1, 9):
		n[e] = roundi(resto * p[e] * corta)
		vagas += n[e]
	n[0] = maxi(0, resto - vagas)
	n[5] *= MATILHA
	n[9] = matrizes
	return n


## A parte da horda que vem como elite (doc §78): nada antes do estágio 4; nele, `ELITE_PARTE` crescendo
## `ELITE_CRESCE` por ciclo e, com a horda no teto, o que passaria dele (cada 100% a mais, `ELITE_TETO`), até
## `ELITE_MAX`. A matriz e as crias não contam (o C++ só faz elite dos comuns da horda).
static func elites(c: int, estagio := 1, c_estagio := 0, pressao_ := 1.0) -> float:
	if estagio < 4:
		return 0.0
	var k := maxi(0, c - c_estagio)
	var cru := HORDA_INICIAL * pow(HORDA_CRESCE, c) * float(ESTAGIO_SALTO[clampi(estagio - 1, 0, ESTAGIO_SALTO.size() - 1)]) * pressao_
	var teto := float(TETOS[clampi(estagio - 1, 0, TETOS.size() - 1)])
	var passa := maxf(0.0, cru / teto - 1.0)
	return minf(ELITE_MAX, ELITE_PARTE + ELITE_CRESCE * k + ELITE_TETO * passa)


## A pressão do barulho: 0,85 com a base calada, 1 com três extratores, até 1,3 (§13). `ruido` é a soma do
## barulho dos prédios prontos.
static func pressao(ruido: float) -> float:
	return clampf(0.85 + 0.05 * ruido, 0.85, 1.3)


## O custo do próximo relatório, com `enviados` já enviados.
## Quanto tempo leva o estudo de um lugar que rende `dados` (doc §51).
static func estudo_tempo(dados: int) -> float:
	return ESTUDO_TEMPO + ESTUDO_TEMPO_DADO * dados


static func custo_relatorio(enviados: int) -> int:
	return RELATORIO_CUSTO + RELATORIO_SOBE * enviados
