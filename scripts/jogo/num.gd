class_name Num
extends RefCounted
## Os números de partida (doc §26, §27 e §28) num lugar só, como o `config.ts` do Outpost 7: o balanceador e os
## testes mexem aqui. Tempos em segundos, distâncias em metros, custos em metal (e biomassa, onde diz "bio").

const CELULA := 2.0  # a grade da base é a mesma do enxame

# ---- a partida (doc §5.2, §13, §16)
# §28: a primeira calma dava para murar tudo, pôr meia dúzia de torres e já abrir melhorias. Agora o começo é
# apertado: metal para um extrator e uma torre, e a calma curta.
const METAL_INICIAL := 150
## O território do enxame (doc §37): os insetos não passam disto, a partir do módulo, e a base não constrói além. O
## mapa vai até a serra, a uns 860 m; o resto é para andar e achar coisas. Era 470 m; com os lugares espalhados
## (relatório §194) foi a 690 m, no mesmo mapa de 2 km.
const TERRITORIO := 690.0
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
## Os que não precisam de rede (não gastam nada).
const SEM_REDE := ["modulo", "muro", "portao"]
# ---- o drone construtor
const DRONE_VEL := 16.0
const DRONE_SOBE := 4.5  # o drone sai do pad subindo reto até 4,5 m acima dele, e desce por ali (doc §53)
const DRONE_POUSA := 3.0  # a velocidade de subir e descer do pad
# ---- a torre leve
## A torre leve (doc §96, a E4): por metal o atirador da tropa (35, anda, não gasta energia) rendia 50% mais. Ela
## ganhou o que só ela tem: mais alcance que o atirador (20 m) e mais dano por tiro. Eram 22 m e 1,6.
const TORRE_ALCANCE := 26.0
const TORRE_CADENCIA := 2.5  # tiros por segundo
const TORRE_DANO := 2.0  # o corredor tem 8 de vida: quatro tiros
const TORRE_GIRO := 5.0  # rad/s: a cabeça gira até o alvo (doc §53; antes ela pulava para ele a cada tiro)
const TORRE_FOLGA := 9.0  # graus: só atira com o cano até tanto fora do alvo
const TORRE_TROCA := 2.0  # m: o alvo de agora fica, a não ser que outro esteja tanto mais perto
# ---- a torre antiaérea e o sensor sísmico (doc §76): chegam com o marco 2
## A antiaérea só vê quem voa, mais longe que a torre leve: os dois canos soltam rajadas de estilhaço que estouram
## no alvo (uma área pequena), e a cabeça ergue os canos até o alto.
const ANTIAEREA_ALCANCE := 48.0
const ANTIAEREA_CADENCIA := 3.0  # tiros por segundo
const ANTIAEREA_DANO := 3.5  # cada estilhaço; o zumbidor tem 2,5 e a vespa 12: quatro tiros
## (os raios dos estouros cresceram 1,5 vez na E2, doc §96)
const ANTIAEREA_AREA := 2.4  # o raio do estilhaço
const ANTIAEREA_GIRO := 4.0  # rad/s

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
# ---- os coletores (doc §9.1)
const COLETOR_VIDA := 12.0
const COLETOR_VEL := 4.5
const COLETOR_VEL_CHEIO := 3.8
const COLETOR_CARGA := 15
const COLETOR_CARREGA := 3.0  # tempo parado no extrator (e juntando carcaça)
const COLETORES_INICIO := 0  # na base A3 (VISUAL-BASE §9) quem trabalha são os extratores da nave, só visuais

# ---- a energia (doc §10): a rede é o que rende menos o que gasta, sem bateria (nem noite, por enquanto)
const ENERGIA_PARA := 0.25  # abaixo disso (o que rende sobre o que gasta) os prédios param

# ---- a biomassa: as carcaças da horda, pelo digestor
const CARCACA_RAIO := 70.0  # até onde os coletores buscam carcaça, a partir do módulo
const CARCACA_CARGA := 12  # unidades de biomassa por viagem
const CARCACA_JUNTA := 6.0  # o raio em que o coletor junta as carcaças em volta de onde parou
const DIGESTOR_RITMO := 0.5  # biomassa por segundo, com a rede cheia
const DIGESTOR_TANQUE := 80

# ---- a regra de cada planeta (doc §125, a K2; `RegraPlaneta`)
const FLORESTA_CARGA := 1.5  # floresta: a biomassa de cada carcaça
const ALAGADO_PAINEL := 0.6
const ALAGADO_GEOTERMICO := 1.4

# ---- os sensores (doc §10 e §11)
const ESCANER_ALCANCE := 25.0  # m em volta da sonda

# ---- o andador, o corpo da sonda (doc §50; relatório §149).
const ANDADOR_VIDA := 800.0  # o corredor morde 6
const ANDADOR_RAIO := 1.85  # o raio dele como presa do enxame (os pés da sonda do refino vão a 1,7 m do meio, §304)
const ANDADOR_ALCANCE := 200.0  # m: a metralhadora (era 70; pedido dele, relatório §338)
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
## O pé que desce esmaga só os pequenos (relatório §225): era 40 num raio de 1,1 m, e passar por cima do bando
## matava mais que atirar (o couraçado, com 40, morria numa pisada). Agora o saltador (4) e o rastejador (3) morrem;
## o corredor (8) aguenta uma pisada; o resto quase não sente.
const ANDADOR_PISAO_RAIO := 0.9
const ANDADOR_PISAO_DANO := 4.0
const ANDADOR_TORRE_INCLINA := 0.7  # rad/s: a torre inclina na bola até a altura da mira (relatório §202)
const ANDADOR_TORRE_GIRO := 1.8  # rad/s: a torre segue a mira (era 2,4; mais devagar na E1, doc §95: o robô é o herói)
## O calor da metralhadora do andador (doc §95, a E1; o pedido da §53.4, "com um limite de temperatura maior"): a
## rajada do robô ferve em uns 3 s de gatilho; esta, em 8. Fervendo, ela para até esfriar até METRALHA_VOLTA (uns
## 2,4 s).
const METRALHA_CALOR := 8.0  # s de fogo seguido, de fria a fervendo
const METRALHA_ESFRIA := 3.0  # s de fervendo a fria, sem atirar
const METRALHA_VOLTA := 0.2  # fervendo, volta a atirar abaixo disto
const METRALHA_PAUSA := 0.3  # s depois do último tiro até começar a esfriar
## O canhão e o morteiro das armas da sonda (relatório §155): os números do cerco de antes (doc §61).
const CERCO_CANHAO_ALCANCE := 160.0  # m
const CERCO_CANHAO_DANO := 60.0  # o couraçado tem 40
const CERCO_CANHAO_AREA := 4.5
const CERCO_CANHAO_VEL := 140.0  # m/s, a granada
const CERCO_MORTEIRO_DANO := 35.0
const CERCO_MORTEIRO_AREA := 7.5

# ---- a descarga da sonda (□ / X, relatório §225; no lugar da pancada do doc §67): os pés cravam e um raio desce
# pelas patas. É defesa de última linha, para quando o jogador não consegue manter distância, e não arma: quase não
# mata, só deixa o bando tonto um instante (o tonto do enxame, 1,2 s) para a sonda sair dali.
const DESCARGA_ESPERA := 8.0  # s entre uma e outra (12 era muito, ele em 2026-12-10)
const DESCARGA_RAIO := 5.0  # m do meio da sonda (os pés ficam a 2,9)
const DESCARGA_DANO := 3.0  # o rastejador tem 3: só ele morre; o corredor (8) e o resto levam o choque
const DESCARGA_FORCA := 2.5  # m/s: o choque faz pular e afasta um pouco (a pancada jogava a 12)

# ---- a sonda se suja (relatório §227, P6): começa limpa; o barro sobe andando, a gosma com os insetos de perto, e a
# água limpa um pouco. De 0 a 1 cada um.
const BARRO_POR_METRO := 1.0 / 900.0  # andando: 900 m num bioma comum até o barro chegar à barriga
const BARRO_BIOMA := {"alagado": 2.0, "floresta": 1.4, "deserto": 0.8, "gelo": 0.5}  # o resto, 1
const BARRO_CORRENDO := 1.5  # na marcha de corrida espirra mais
const GOSMA_PISAO := 0.03  # cada inseto esmagado pelos pés
const GOSMA_DESCARGA := 0.02  # cada um morto pela descarga, colado nela
const GOSMA_MORDIDA := 0.0015  # cada mordida (o bando grudado suja as patas)
const AGUA_LIMPA := Vector2(0.06, 0.05)  # por segundo com os pés na água: o barro e a gosma ("limpa um pouco")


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

