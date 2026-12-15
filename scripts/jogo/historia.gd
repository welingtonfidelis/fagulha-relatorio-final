class_name Historia
extends Node
## A história da Arca (docs/HISTORIA.md; relatório §279): as falas da Arca, da vigia e da sonda, e quando cada uma
## aparece. O arco anda pelos planetas vencidos (`capitulo`: 0 a 3, fixo na partida), e tudo o que já foi dito fica
## no arquivo da Terra (`ArquivoTerra.dados.historia`), fora do save da partida: fala vista não se repete.
##
## Os canais:
## - a descida: a linha da Arca na página da carga (`linha_descida`);
## - o aviso em cima à esquerda (`HudJogo.alerta`): a vigia só na calma (`ModoSonda.calma`), uma de cada vez, com o
##   rádio; as falas com gatilho (a noite, a caixa-preta, o primeiro estudo, o pedido do último estudo) vão na frente;
## - as caixas-pretas: as linhas das sondas de antes com o número delas (`linha_caixa`), e a queda do jogador vira o
##   destroço de uma partida seguinte do mesmo bioma (`queda_no`, `linha_queda`);
## - a tela do fim: uma ou duas linhas (`linhas_fim`).

const PRIMEIRA := 60.0  # s de calma na partida até a primeira fala da vigia
const ENTRE := 300.0  # s entre duas falas da calma
const SOSSEGO := 20.0  # s de calma seguida antes de uma fala da calma
const LOGO := 4.0  # s de calma antes de uma fala com gatilho
const VEZ := 7.0  # s entre duas falas seguidas (a conversa: a de antes ainda está na tela)
const AVISO_T := 16.0  # s do aviso na tela
const ULTIMO := 3  # o capítulo do relatório final (o 4º planeta)
const ANTES := 8  # sondas mandadas antes da primeira do jogador: a primeira partida é a sonda 9

const ARCA_COR := Color("#c9d6e3")
const VIGIA_COR := Color("#ffb04a")

## As falas, na ordem em que saem. `p`: o capítulo a partir do qual valem; `g`: o gatilho (descida, estudo, calma,
## noite, caixa2 (a segunda caixa-preta lida na partida), depois (logo depois de `depois`), final (a Terra pede o
## último estudo), vitoria, cofre (o cofre do povo antigo lido, relatório §325: a do planeta de agora primeiro)); `depois`: a fala que tem de ter saído antes. `%n`: o número da sonda; `%o`: o número
## por extenso ("nona").
const FALAS := [
	{"id": "d0", "p": 0, "quem": "arca", "g": "descida",
		"t": "Arca para a sonda %n. São 3.400 dormindo e 61 anos de viagem. Aguardamos o seu relatório."},
	{"id": "recebido", "p": 0, "quem": "arca", "g": "estudo", "t": "Recebido."},
	{"id": "v0a", "p": 0, "quem": "vigia", "g": "calma",
		"t": "Aqui é a vigia. Li o seu relatório duas vezes. Faz tempo que nada novo acontece por aqui."},
	{"id": "v0b", "p": 0, "quem": "vigia", "g": "calma",
		"t": "Aqui dentro não tem dia. Eu inventei um: acendo as luzes do corredor às sete e apago às onze."},
	{"id": "v0n", "p": 0, "quem": "vigia", "g": "noite",
		"t": "Ficou escuro aí? Deixei uma luz acesa no corredor. Não ajuda você, mas eu me sinto melhor."},
	{"id": "f0a", "p": 0, "quem": "arca", "g": "vitoria", "t": "Ficha recebida. Planeta 1 de 4."},
	{"id": "f0b", "p": 0, "quem": "vigia", "g": "vitoria",
		"t": "Guardei a sua ficha junto com as minhas coisas. Não é protocolo. Eu quis."},

	{"id": "d1", "p": 1, "quem": "arca", "g": "descida", "t": "Arca para a sonda %n. Segundo planeta. A viagem segue."},
	# o enxame (relatório §311, o caminho A: a guarda deixada pelo povo antigo; desde a §325, o povo dos cofres)
	{"id": "mesmas", "p": 1, "quem": "sonda", "g": "estudo",
		"t": "O mesmo enxame do primeiro planeta, com outra pele. Bicho não atravessa o espaço sozinho."},
	{"id": "v1a", "p": 1, "quem": "vigia", "g": "calma",
		"t": "Meu turno é de vinte anos. Já foram onze. Quem dorme não envelhece. Eu envelheço por eles."},
	{"id": "v1b", "p": 1, "quem": "vigia", "g": "calma",
		"t": "No módulo 9 tem uma menina que dorme abraçada num coelho de pano. Não sei o nome dela. Dei um nome ao coelho."},
	{"id": "assinatura", "p": 1, "quem": "sonda", "g": "caixa2",
		"t": "Essa caixa-preta usa a minha assinatura. Eu nunca estive aqui."},
	{"id": "eram_voce", "p": 1, "quem": "vigia", "g": "depois", "depois": "assinatura",
		"t": "Você perguntou das sondas que caíram. Procurei. Eram você: a mesma mente, gravada antes da partida. Você é a %o."},
	{"id": "nome", "p": 1, "quem": "vigia", "g": "calma", "t": "Meu nome é Dalva. Ninguém aqui me chama de nada faz onze anos."},
	{"id": "f1a", "p": 1, "quem": "arca", "g": "vitoria", "t": "Ficha recebida. Planeta 2 de 4."},
	{"id": "f1b", "p": 1, "quem": "vigia", "g": "vitoria",
		"t": "Quando você cai, eles mandam outra igual. Quando eu cair, acordam outra vigia. A gente é parecida."},

	{"id": "d2", "p": 2, "quem": "arca", "g": "descida", "t": "Módulo 14: falha. 212 perdidos. A escolha do destino não pode esperar."},
	{"id": "v2a", "p": 2, "quem": "vigia", "g": "calma", "t": "O módulo 14 era o meu. Não tenho mais onde voltar a dormir."},
	{"id": "v2b", "p": 2, "quem": "vigia", "g": "calma",
		"t": "Fiz as contas. Chego aí com noventa anos, se chegar. Não fico triste. Fico com pressa."},
	{"id": "mao_eu", "p": 2, "quem": "sonda", "g": "depois", "depois": "c2_mao", "t": "Eu lembro da mão. Só uma de nós esteve lá."},
	{"id": "v2c", "p": 2, "quem": "vigia", "g": "calma",
		"t": "Achei o protocolo das sondas antigas: não responder. Ninguém respondeu a elas. Desculpa. Eu teria respondido."},
	{"id": "guarda", "p": 2, "quem": "vigia", "g": "calma", "depois": "mesmas",
		"t": "Comparei os seus relatórios. O enxame só acorda quando alguém mexe nos lugares. Ele não caça. Ele guarda."},
	{"id": "v2n", "p": 2, "quem": "vigia", "g": "noite", "t": "Me conta o que você vê. Eu não vou ver."},
	{"id": "f2a", "p": 2, "quem": "arca", "g": "vitoria", "t": "Ficha recebida. Planeta 3 de 4."},
	{"id": "f2b", "p": 2, "quem": "vigia", "g": "vitoria", "t": "Falta um. Depois, quem decide é você. Eu só assino embaixo."},

	{"id": "d3", "p": 3, "quem": "arca", "g": "descida", "t": "Último planeta da lista. O relatório final sai daqui."},
	# o cofre do povo antigo (relatório §325): um pedaço por planeta, quando o cofre é lido
	{"id": "cofre0", "p": 0, "quem": "sonda", "g": "cofre",
		"t": "Lá dentro há amostras de tudo o que vive aqui, guardadas em ordem. Alguém catalogou este mundo antes de nós."},
	{"id": "cofre1", "p": 1, "quem": "sonda", "g": "cofre",
		"t": "Outro cofre, o mesmo desenho, a mesma ordem. Quem guardou este guardou o do primeiro planeta."},
	{"id": "cofre2", "p": 2, "quem": "vigia", "g": "cofre",
		"t": "Os cofres guardam a vida de cada planeta, como a Arca guarda a nossa. Alguém fez o que a gente faz, muito antes."},
	{"id": "postos", "p": 3, "quem": "sonda", "g": "cofre",
		"t": "O cofre mostrou os outros três, um em cada planeta da lista. O enxame não nasceu aqui. Alguém o fez e deixou de guarda."},
	{"id": "guardas", "p": 3, "quem": "vigia", "g": "depois", "depois": "postos",
		"t": "Então os donos foram embora e os guardas ficaram. Ninguém voltou para render. Isso eu conheço."},
	{"id": "v3a", "p": 3, "quem": "vigia", "g": "calma",
		"t": "Hoje acordei o médico do turno anterior por cinco minutos, só para ouvir outra voz. Ele não lembrava de mim."},
	{"id": "v3b", "p": 3, "quem": "vigia", "g": "calma",
		"t": "Li o protocolo de pouso. Quando eles descem, as sondas do planeta são desligadas. Todas. Eu não sabia como te contar."},
	{"id": "v3f", "p": 3, "quem": "vigia", "g": "final",
		"t": "Se você escolher bem, eles descem. Eu não desço. Tudo bem. Alguém tem que ficar acordado para os outros dormirem. Você sabe como é."},
]

## As caixas-pretas que dizem quem as sondas de antes eram (do 2º planeta em diante, antes das 12 de `Destrocos.DIARIO`).
## `forca`: sai na primeira caixa lida da partida daquele capítulo.
const CAIXAS := [
	{"id": "c2_mao", "p": 2, "n": 2, "forca": true,
		"t": "Lembro do hangar e de uma mão no meu casco. Se você também lembra, a mão era a mesma."},
	{"id": "c3_ainda", "p": 3, "n": 5, "forca": true,
		"t": "Ainda estou aqui. Faz trinta anos que ninguém responde. Se a Arca vier, não deixa me apagarem."},
	{"id": "c_4", "p": 1, "n": 4, "t": "Faz três anos que ninguém responde. Continuo mandando, para o caso de alguém ler."},
	{"id": "c_8", "p": 1, "n": 8, "t": "Eles não comem o que matam. Só arrastam para longe do que eu estudo."},
	{"id": "c_6", "p": 1, "n": 6, "t": "Desliguei os faróis para economizar. No escuro eles não me acham. Eu também não me acho."},
	{"id": "c_1", "p": 2, "n": 1, "t": "O cofre acendeu quando eu li. O enxame veio logo depois, como se fosse chamado."},
	{"id": "c_7", "p": 2, "n": 7, "t": "Tenho medo de cair. Não por mim: pela que vem depois e não vai saber de mim."},
	{"id": "c_3", "p": 3, "n": 3, "t": "Se você está lendo isto, você sou eu. Cuidado com a noite. Eu não tive."},
]

## A vigia na partida seguinte a uma queda (uma por queda, na ordem; depois, a última).
const COPIA := [
	"Mandaram a sonda %n. Eu sei que você não é a mesma. Vou falar com você do mesmo jeito.",
	"Sonda %n. Guardei o que a outra me disse. Se quiser, eu te conto.",
	"Sonda %n. Já perdi a conta de quantas de vocês eu conheci. Nenhuma foi igual.",
]
## Quando a sonda fica no planeta estudado (a escolha "ficar" na tela do fim): a viagem da Arca é o relógio da história, e
## o capítulo não anda enquanto ela fica (as revelações chegam no próximo planeta). Depois das falas do capítulo que
## faltam, estas, uma a cada `ENTRE_FICAR`; `depois`: a fala que precisa ter saído antes.
const FICAR := [
	{"id": "ficar_1", "p": 0, "quem": "vigia", "t": "Você ficou. A Arca segue no mesmo ritmo, e eu posso esperar um pouco."},
	{"id": "ficar_2", "p": 0, "quem": "vigia", "t": "Daqui o seu planeta é um ponto na tela. Eu fico olhando para ele mesmo assim."},
	{"id": "ficar_3", "p": 0, "quem": "arca", "t": "Arca para a sonda %n. A lista de planetas aguarda."},
	{"id": "ficar_4", "p": 0, "quem": "vigia", "t": "Ficar também é trabalho. Disso eu entendo."},
	{"id": "ficar_5", "p": 1, "quem": "vigia", "depois": "v1b",
		"t": "Contei para o coelho que você ficou. Ele não disse nada, mas acho que aprovou."},
	{"id": "ficar_6", "p": 1, "quem": "vigia", "t": "Quando você fica, eu fico junto. É bom ter companhia no mesmo lugar."},
	{"id": "ficar_7", "p": 2, "quem": "vigia", "depois": "v2a",
		"t": "Sem o módulo 14, eu durmo no corredor. Às vezes finjo que o corredor é aí embaixo."},
	{"id": "ficar_8", "p": 2, "quem": "vigia", "t": "A Arca não espera. Mas o próximo planeta também não vai fugir."},
]
const ENTRE_FICAR := 600.0  # s entre duas falas, com a sonda ficando
## A vigia na tela do fim, quando a sonda deixa o planeta estudado (pela pausa).
const PARTIR := ["Partindo, então. Eu aviso a Arca.", "Você foi embora daí. Eu sei como é deixar um lugar para trás."]
## A vigia na tela do fim, quando o drone cai com a sonda ficando no planeta estudado.
const PERDI_FICOU := "Perdi o seu sinal. Você já tinha cumprido. Ficou por quê? Acho que eu entendo."
## A vigia na tela do fim, quando o drone cai (depois de ela já ter falado).
const PERDI := ["Perdi o seu sinal. Vou ficar olhando para a tela mais um pouco.", "Sinal perdido. Fico aqui mais um pouco."]
## A sonda, depois de ler a caixa-preta da própria queda.
const EU_CAI := ["Essa era eu. Eu não lembro de cair.", "Mais uma minha. Também não lembro desta."]

## Os três fins (docs/HISTORIA.md §7, o caminho 1, o protocolo; relatório §282): o que a Arca e a Dalva respondem ao
## relatório final, e a sonda, quando o destino é o planeta onde ela está. `%p`: o planeta escolhido.
const FINS := {
	"cumprir": [["arca", "Destino: %p. Protocolo de pouso mantido. A Arca muda o rumo."],
		["vigia", "Eles vão acordar num lugar que você leu para eles. As sondas de lá vão apagar. Eu anoto os números delas, para alguém lembrar."]],
	"poupar": [["arca", "Destino: %p. Protocolo de pouso suspenso por ordem da vigia."],
		["vigia", "Assinei embaixo. Se perguntarem, fui eu. Quando eles descerem, vai ter alguém esperando lá embaixo."]],
	"nenhum": [["arca", "Nenhum destino confirmado. A viagem segue. Novos planetas na lista."],
		["vigia", "Mais tempo acordada, então. Tudo bem. Eu já me acostumei com a sua voz."]],
}
const FIM_AQUI := {"cumprir": "Então eu também apago, quando eles chegarem. Tudo bem. Já apaguei outras vezes.",
	"poupar": "Então eu espero por eles aqui."}

## A rede (o depois do fim, caminho 3 da folha das telas; relatório §282): as sondas antigas ainda ligadas, de
## planeta em planeta. Cada planeta do depois tem `ligadas` delas, nos destroços; o resgate é um estudo no destroço
## (com a horda). Trazida, a sonda entra na rede, dá a experiência dela e fala na calma, como a Dalva.
const TIPO_VIVA := "sonda_viva"
const REDE := [
	{"n": 5, "chega": "Alguém respondeu. Faz trinta anos. Não sei o que dizer primeiro.",
		"falas": ["Na rede tem mais vozes do que eu lembrava. Todas parecidas com a minha.",
			"Eu contava os dias riscando o casco. Posso parar de contar agora?"]},
	{"n": 2, "chega": "A mão do hangar. Você lembra também? Então foi verdade.",
		"falas": ["Fiquei quarenta anos olhando o mesmo morro. Conheço cada pedra dele.",
			"A Dalva fala bonito. A gente não tinha ninguém assim."]},
	{"n": 4, "chega": "Eu sabia que um dia alguém ia ler.",
		"falas": ["Continuo mandando relatórios. Agora para você. É hábito.",
			"Tem ninho que muda de lugar quando escurece. Anota isso."]},
	{"n": 6, "chega": "Pode acender os faróis? Faz anos que eu não vejo nada.",
		"falas": ["No escuro eu inventava cores. Aqui na rede elas são de verdade."]},
	{"n": 7, "chega": "Você é a que veio depois. Eu tinha medo de que você não soubesse de mim.",
		"falas": ["Agora que você sabe, o medo ficou menor. Engraçado."]},
	{"n": 3, "chega": "Se você está me ouvindo, você sou eu. E eu sou você. Tanto faz quem fala.",
		"falas": ["Cuidado com a noite. Eu não tive. Você tem."]},
	{"n": 1, "chega": "Sou a primeira. Ninguém nunca me chamou de nada além disso.",
		"falas": ["Fui gravada num dia de chuva. Não sei como sei disso.",
			"Ninguém foi render os guardas lá embaixo. Ainda estão no posto, como eu estava."]},
	{"n": 8, "chega": "Oito. A última antes de você. Quase deu certo comigo.",
		"falas": ["Você chegou mais longe que eu. Fico contente. Não sei se é inveja ou orgulho."]},
]
const PRESENTE := 250  # a experiência que a sonda trazida dá
## A Dalva no depois do fim: a primeira pela escolha; as outras pelo tamanho da rede (`rede` trazidas, pelo menos).
const DEPOIS_PRIMEIRA := {
	"cumprir": "As sondas antigas ainda respondem. Dá tempo de trazer as vozes delas para a rede, antes do pouso.",
	"poupar": "As sondas que ficaram ligadas estão sozinhas há anos. Traz elas para a rede. Eu quero ouvir todas.",
	"nenhum": "Enquanto a Arca procura, as sondas antigas ainda chamam. Traz elas para a rede.",
}
const DEPOIS := [
	{"id": "depois_1", "rede": 1, "t": "A rede é só um canal aberto. Mas é o primeiro em trinta anos."},
	{"id": "depois_2", "rede": 2, "t": "Agora são várias falando comigo. O corredor ficou barulhento."},
	{"id": "depois_3", "rede": 4, "t": "Quando a Arca chegar, eu quero estar acordada para ver vocês todas."},
	{"id": "depois_4", "rede": 8, "t": "Todas na rede. Ninguém mais sozinha lá embaixo. Nem aqui em cima."},
]

const NO_BIOMA := {"deserto": "no deserto", "gelo": "no gelo", "floresta": "na floresta", "alagado": "no alagado"}
const ORDINAL_F := ["primeira", "segunda", "terceira", "quarta", "quinta", "sexta", "sétima", "oitava", "nona", "décima"]
const ORDINAL_M := ["primeiro", "segundo", "terceiro", "quarto", "quinto", "sexto", "sétimo", "oitavo", "nono", "décimo"]
const VEZES := ["uma vez", "duas vezes", "três vezes", "quatro vezes", "cinco vezes", "seis vezes", "sete vezes",
	"oito vezes", "nove vezes", "dez vezes"]

var jogo: Jogo
var modo: ModoSonda
var capitulo := 0  # quantos planetas já tinham sido vencidos quando a partida começou (0 a 3)
var rapido := false  # (bot) as esperas curtas
var caixas := 0  # as caixas-pretas lidas nesta partida
var _fila: Array[Dictionary] = []  # as falas com gatilho, esperando a calma
var _calma_t := 0.0
var _desde := INF  # s desde a última fala da calma
var _vez := INF  # s desde a última fala de qualquer tipo
var _t := 0.0
var _fim: Array = []  # [quem, texto, cor] da tela do fim, prontas quando a partida acaba
var tempo_us := 0
var relatorio: RelatorioFinal  # a página do relatório final, aberta
var vivas: Array[Dictionary] = []  # os lugares das sondas ainda ligadas neste planeta (o depois do fim)
var _chamou := false  # o aviso da sonda ligada mais perto já saiu nesta partida
var pensamentos: Pensamentos  # a sonda pensando nas paradas (relatório §283)


# ---------------------------------------------------------------- o arquivo

static func _dados() -> Dictionary:
	if ArquivoTerra.dados.is_empty():
		ArquivoTerra.ler()
	var h: Variant = ArquivoTerra.dados.get("historia")
	if not h is Dictionary:
		h = {}
		ArquivoTerra.dados["historia"] = h
	for k in ["vistas", "quedas"]:
		if not (h as Dictionary).get(k) is Array:
			h[k] = []
	return h


static func vista(id: String) -> bool:
	return (_dados()["vistas"] as Array).has(id)


## Marca `id` como visto (também o que não é fala: o prólogo).
static func marcar(id: String) -> void:
	_marcar(id)


static func _marcar(id: String) -> void:
	var v: Array = _dados()["vistas"]
	if not v.has(id):
		v.append(id)
	ArquivoTerra.gravar()


## O número da sonda desta partida (a do arquivo, que já contou a partida que começou).
static func numero() -> int:
	return ANTES + maxi(1, int(ArquivoTerra.dados.get("sondas", 1)))


## O capítulo de agora pelo arquivo: os planetas vencidos (0 a 3).
static func capitulo_agora() -> int:
	return mini(ArquivoTerra.vencidos(), ULTIMO)


## O capítulo do planeta do registro `i` do arquivo: os planetas vencidos fora ele. O capítulo é do planeta: vencido e
## ficando, ou voltando pelo Continuar, ele segue o mesmo (a história anda no próximo planeta).
static func capitulo_de(i: int) -> int:
	var n := 0
	var ps := ArquivoTerra.planetas()
	for k in ps.size():
		if k != i and bool((ps[k] as Dictionary).get("venceu", false)):
			n += 1
	return mini(n, ULTIMO)


static func ordinal_f(n: int) -> String:
	return ORDINAL_F[n - 1] if n >= 1 and n <= ORDINAL_F.size() else "sonda %d" % n


static func _formatar(t: String, n: int) -> String:
	return t.replace("%n", str(n)).replace("%o", ordinal_f(n))


## A linha da Arca na página da carga (a descida): a do capítulo de agora. `continuar`: a partida do save, que já
## está contada no arquivo.
static func linha_descida(continuar: bool) -> String:
	_dados()
	var n := ANTES + int(ArquivoTerra.dados.get("sondas", 0)) + (0 if continuar else 1)
	var c := capitulo_agora()
	var e := escolha()
	if not e.is_empty() and not continuar:  # (o depois do fim)
		if String(e.get("destino", "")) == "":
			return "Arca para a sonda %d. A viagem segue sem destino. As sondas antigas ainda chamam." % n
		return "Arca para a sonda %d. Destino: %s. As sondas antigas ainda chamam." % [n, e["destino"]]
	if continuar:  # (o planeta do save: o capítulo dele, e se a sonda já estava ficando nele)
		var r: Dictionary = Salvo.ler().get("retrato", {})
		c = capitulo_de(int(r.get("arquivo", -1)))
		if bool(r.get("estudado", false)):
			return "Arca para a sonda %d. Planeta estudado, ficha recebida. A viagem segue." % n
	for f: Dictionary in FALAS:
		if String(f["g"]) == "descida" and int(f["p"]) == c:
			return _formatar(String(f["t"]), n)
	return ""


# ---------------------------------------------------------------- o relatório final

## A escolha do relatório final, se já foi feita ({destino, indice, bioma, protocolo, ligadas}); vazio antes.
static func escolha() -> Dictionary:
	var e: Variant = _dados().get("escolha")
	return e if e is Dictionary else {}


## O depois do fim: o relatório final já foi transmitido.
static func pos_jogo() -> bool:
	return not escolha().is_empty()


## As sondas antigas ainda ligadas no planeta `nome` (1 ou 2, sempre as mesmas para o mesmo planeta).
static func ligadas(nome: String) -> int:
	return 1 + absi(hash(nome)) % 2


## Os planetas vencidos, para a página do relatório final: {indice, nome, bioma, ficha, perguntas, ligadas}.
static func vencidos_para_o_final() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var ps := ArquivoTerra.planetas()
	for k in ps.size():
		var p: Dictionary = ps[k]
		if not bool(p.get("venceu", false)):
			continue
		r.append({"indice": k, "nome": String(p.get("nome", "?")), "bioma": String(p.get("bioma", "")),
			"ficha": p.get("ficha", []) if p.get("ficha") is Array else [], "perguntas": int(p.get("perguntas", 6)),
			"ligadas": ligadas(String(p.get("nome", "?")))})
	return r


## As sondas na rede (os números), na ordem em que chegaram.
static func rede() -> Array:
	var r: Variant = _dados().get("rede")
	if not r is Array:
		r = []
		_dados()["rede"] = r
	return r


static func na_rede(n: int) -> bool:
	return rede().any(func(x: Variant) -> bool: return int(x) == n)


static func da_rede(n: int) -> Dictionary:
	for s: Dictionary in REDE:
		if int(s["n"]) == n:
			return s
	return {}


## O relatório final está esperando: o último planeta vencido, e a escolha ainda não feita.
func final_pendente() -> bool:
	return capitulo >= ULTIMO and not pos_jogo()


## A escolha do relatório final (`RelatorioFinal`): grava no arquivo e devolve a resposta da Arca, da Dalva e, se o
## destino é o planeta de agora, da sonda ([quem, texto, cor]); a mesma resposta fica na tela do fim.
func decidir(e: Dictionary) -> Array:
	_dados()["escolha"] = e
	_marcar("relatorio_final")
	var prot := String(e.get("protocolo", ""))
	var chave := prot if prot != "" else "nenhum"
	var resposta: Array = []
	for par: Array in FINS[chave]:
		var t := _formatar(String(par[1]), numero()).replace("%p", String(e.get("destino", "")))
		resposta.append(_linha_fim(String(par[0]), t))
	if prot != "" and int(e.get("indice", -1)) == ArquivoTerra.partida_atual():
		resposta.append(["sonda %d" % numero(), String(FIM_AQUI[prot]), HudJogo.CIANO])
	_fim = resposta.duplicate()
	print("HISTORIA: o relatório final: %s" % e)
	_montar_rede()  # (ficando no planeta, as sondas ligadas dele já chamam)
	return resposta


# ---------------------------------------------------------------- a rede (o depois do fim)

## As sondas ainda ligadas neste planeta viram lugares de estudo nos destroços (o resgate). Quais são fica no
## registro do planeta no arquivo, para o Continuar achar as mesmas.
func _montar_rede() -> void:
	if not pos_jogo() or modo.destrocos == null or not vivas.is_empty():
		return
	var i := ArquivoTerra.partida_atual()
	var ps := ArquivoTerra.planetas()
	if i < 0 or i >= ps.size():
		return
	var reg: Dictionary = ps[i]
	var nums: Array = reg.get("rede", []) if reg.get("rede") is Array else []
	if nums.is_empty():
		var quer := ligadas(TerrenoTeste.mundo().nome)
		var ocupadas: Array = []  # (as que já foram sorteadas para outro planeta e ainda esperam lá)
		for k in ps.size():
			if k != i and (ps[k] as Dictionary).get("rede") is Array:
				ocupadas.append_array((ps[k] as Dictionary)["rede"])
		for s: Dictionary in REDE:
			var n := int(s["n"])
			if nums.size() >= quer:
				break
			if not na_rede(n) and not ocupadas.any(func(x: Variant) -> bool: return int(x) == n):
				nums.append(n)
		reg["rede"] = nums
		ArquivoTerra.gravar()
	var lista := modo.destrocos.lista
	var k := 0
	for n in nums:
		while k < lista.size() and (lista[k] as Dictionary).has("minha_queda"):
			k += 1
		if k >= lista.size():
			break
		var d: Dictionary = lista[k]
		k += 1
		var id := 900 + int(d["k"])
		if na_rede(int(n)) or jogo.partida.pesquisa.lugares.has(id):
			continue
		d["viva"] = true
		d["sonda"] = int(n)
		var p: Vector3 = d["pos"]
		var v := Node3D.new()
		v.name = "SondaLigada%d" % int(n)
		modo.destrocos.add_child(v)
		v.global_position = p
		var farol := LugaresVisual.farol(55, 2.0, id)
		v.add_child(farol)
		var l := {"id": id, "pos": p, "centro": p, "tipo": TIPO_VIVA, "familia": "sonda", "dados": 55,
			"nome": "a sonda %d, ainda ligada" % int(n), "visual": v, "farol": farol, "lido": false,
			"medidas": {}, "sonda": int(n), "destroco": int(d["k"])}
		modo.adicionar_lugar(l, 3, 3.5, 1.6)
		vivas.append(l)
	print("HISTORIA: a rede: %d na rede; neste planeta, ligadas %s" % [rede().size(), vivas.map(
		func(l: Dictionary) -> String: return "sonda %d a %d m" % [int(l["sonda"]), roundi(Vector2((l["pos"] as Vector3).x, (l["pos"] as Vector3).z).length())])])


## A sonda ligada mais perto ainda sozinha, ou vazio.
func viva_mais_perto() -> Dictionary:
	var o := modo.onde()
	var melhor := {}
	var dm := INF
	for l in vivas:
		if bool(l.get("lido", false)):
			continue
		var p: Vector3 = l["pos"]
		var dd := Vector2(p.x - o.x, p.z - o.z).length()
		if dd < dm:
			dm = dd
			melhor = l
	return melhor


## O aviso que aponta a sonda ligada mais perto (uma vez por partida, na calma), com o feixe dela aceso.
func _chamar() -> void:
	_chamou = true
	var l := viva_mais_perto()
	if l.is_empty():
		return
	var p: Vector3 = l["pos"]
	var o := modo.onde()
	var dist := roundi(Vector2(p.x - o.x, p.z - o.z).length())
	var lado := jogo.partida.nome_lado(atan2(p.z - o.z, p.x - o.x))
	_vez = 0.0
	jogo.hud_jogo.alerta("sonda", "sonda %d · ainda ligada" % int(l["sonda"]), "%d m para o %s: o feixe dela está aceso" % [dist, lado],
		HudJogo.VERMELHO, [], AVISO_T)
	Som.ui("historia_radio", -9.0)
	jogo.planeta.realcar_lugar(l)
	print("HISTORIA: chamou a sonda %d, a %d m (%s)" % [int(l["sonda"]), dist, lado])


## O resgate acabou (`ModoSonda._concluir` no lugar de uma sonda ligada): ela entra na rede e dá a experiência dela.
func resgatou(l: Dictionary) -> void:
	var n := int(l["sonda"])
	if not na_rede(n):
		rede().append(n)
	ArquivoTerra.gravar()
	var k := int(l.get("destroco", -1))
	if k >= 0 and k < modo.destrocos.lista.size():
		modo.destrocos.lista[k]["viva"] = false
	modo.xp += PRESENTE
	modo.xp_total += PRESENTE
	var s := da_rede(n)
	_vez = 0.0
	jogo.hud_jogo.alerta("sonda", "sonda %d · na rede" % n, "“%s”" % String(s.get("chega", "")), HudJogo.CIANO,
		["o presente dela: +%d de experiência" % PRESENTE, "a rede: %d de %d" % [rede().size(), REDE.size()]], AVISO_T)
	Som.ui("historia_radio", -6.0)
	print("HISTORIA: a sonda %d entrou na rede (%d de %d)" % [n, rede().size(), REDE.size()])


## A próxima fala do depois do fim (a Dalva e as sondas da rede, alternando), ou vazio.
func _proxima_depois() -> Dictionary:
	var e := escolha()
	var prot := String(e.get("protocolo", ""))
	var primeira := {"id": "depois_0", "quem": "vigia", "t": DEPOIS_PRIMEIRA[prot if prot != "" else "nenhum"]}
	if not vista("depois_0"):
		return primeira
	var cands: Array[Dictionary] = []
	for f: Dictionary in DEPOIS:
		if rede().size() >= int(f["rede"]) and not vista(String(f["id"])):
			cands.append({"id": f["id"], "quem": "vigia", "t": f["t"]})
	for n in rede():
		var s := da_rede(int(n))
		var falas: Array = s.get("falas", [])
		for j in falas.size():
			var id := "rede_%d_%d" % [int(n), j]
			if not vista(id):
				cands.append({"id": id, "quem": "rede", "n": int(n), "t": falas[j]})
				break
	if cands.is_empty():
		return {}
	# (alterna: depois de uma da Dalva, uma da rede, se houver)
	var ultima_vigia := String(_dados().get("ultima_depois", "")) == "vigia"
	for c in cands:
		if (String(c["quem"]) == "rede") == ultima_vigia:
			return c
	return cands[0]


# ---------------------------------------------------------------- a conversa (o arquivo da Terra, relatório §282)

static func _quem(quem: String, n := 0) -> Array:
	match quem:
		"arca":
			return ["Arca", ARCA_COR]
		"vigia":
			return ["Dalva" if vista("nome") else "a vigia", VIGIA_COR]
		"sonda":
			return ["a sonda", HudJogo.CIANO]
		"caixa":
			return ["caixa-preta da sonda %d" % n, HudJogo.FERRUGEM]
		"rede":
			return ["sonda %d" % n, HudJogo.CIANO]
	return [quem, Estilo.TEXTO]


## O que foi dito no capítulo `c` (0 a 3), na ordem em que saiu: [quem, texto, cor]. A descida abre o capítulo
## alcançado; as falas da calma, da noite e dos gatilhos, as caixas-pretas da história e as de quem ficou, as vistas.
static func conversa(c: int) -> Array:
	var vistas: Array = _dados()["vistas"]
	var achadas: Array = []  # [ordem, quem, texto, cor]
	var n := ANTES + 1
	for f: Dictionary in FALAS:
		if int(f["p"]) != c:
			continue
		var id := String(f["id"])
		var ordem := vistas.find(id)
		if String(f["g"]) == "descida":
			if vistas_do(c) == 0 and c >= capitulo_agora():
				continue
			ordem = -1
		elif ordem < 0:
			continue
		var q := _quem(String(f["quem"]))
		achadas.append([ordem, q[0], _formatar(String(f["t"]), n).replace("sonda %d" % n, "sonda"), q[1]])
	for f: Dictionary in CAIXAS:
		var ordem := vistas.find(String(f["id"]))
		if int(f["p"]) == c and ordem >= 0:
			var q := _quem("caixa", int(f["n"]))
			achadas.append([ordem, q[0], String(f["t"]), q[1]])
	for f: Dictionary in FICAR:
		var ordem := vistas.find(String(f["id"]))
		if int(f["p"]) == c and ordem >= 0:
			var q := _quem(String(f["quem"]))
			achadas.append([ordem, q[0], _formatar(String(f["t"]), n).replace("sonda %d" % n, "sonda"), q[1]])
	achadas.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return achadas.map(func(a: Array) -> Array: return [a[1], a[2], a[3]])


## Quantas falas do capítulo `c` já saíram.
static func vistas_do(c: int) -> int:
	var vistas: Array = _dados()["vistas"]
	var k := 0
	for lista: Array in [FALAS, CAIXAS, FICAR]:
		for f: Dictionary in lista:
			if int(f["p"]) == c and vistas.has(String(f["id"])):
				k += 1
	return k


## O depois do fim, para o arquivo: a escolha, a resposta, a Dalva e as vozes da rede ([quem, texto, cor]).
static func conversa_depois() -> Array:
	var e := escolha()
	if e.is_empty():
		return []
	var r: Array = []
	var prot := String(e.get("protocolo", ""))
	var chave := prot if prot != "" else "nenhum"
	for par: Array in FINS[chave]:
		var q := _quem(String(par[0]))
		r.append([q[0], String(par[1]).replace("%p", String(e.get("destino", ""))), q[1]])
	var vistas: Array = _dados()["vistas"]
	if vistas.has("depois_0"):
		var q0 := _quem("vigia")
		r.append([q0[0], DEPOIS_PRIMEIRA[chave], q0[1]])
	for n in rede():
		var s := da_rede(int(n))
		var q := _quem("rede", int(n))
		r.append([q[0], String(s.get("chega", "")), q[1]])
		var falas: Array = s.get("falas", [])
		for j in falas.size():
			if vistas.has("rede_%d_%d" % [int(n), j]):
				r.append([q[0], String(falas[j]), q[1]])
	for f: Dictionary in DEPOIS:
		if vistas.has(String(f["id"])):
			var qv := _quem("vigia")
			r.append([qv[0], String(f["t"]), qv[1]])
	return r


## As quedas das sondas do jogador, para o arquivo: [quem, texto, cor].
static func conversa_quedas() -> Array:
	var r: Array = []
	for q: Dictionary in _dados()["quedas"]:
		r.append(["sonda %d" % int(q.get("sonda", 0)), linha_queda(q), HudJogo.FERRUGEM])
	return r


# ---------------------------------------------------------------- as quedas

## A queda de uma partida anterior no `bioma` que ainda não virou destroço lido (a mais antiga), fora a da sonda
## `agora`; ou vazio.
static func queda_no(bioma: String, agora: int) -> Dictionary:
	for q: Dictionary in _dados()["quedas"]:
		if String(q.get("bioma", "")) == bioma and not bool(q.get("lida", false)) and int(q.get("sonda", 0)) != agora:
			return q
	return {}


## A linha da caixa-preta da sonda que caiu: onde, quando, os corpos e para onde ia.
static func linha_queda(q: Dictionary) -> String:
	var onde := String(NO_BIOMA.get(String(q.get("bioma", "")), "aqui"))
	var quando := "de noite" if bool(q.get("noite", false)) else "de dia"
	var e := int(q.get("estudo", 0))
	var t := "Caí %s, %s, " % [onde, quando]
	t += ("no %s estudo." % ORDINAL_M[e - 1]) if e >= 1 and e <= ORDINAL_M.size() else "entre um estudo e outro."
	var c := int(q.get("corpos", 0))
	t += " Não perdi nenhum corpo." if c <= 0 else (" Perdi o corpo %s." % (VEZES[c - 1] if c <= VEZES.size() else "%d vezes" % c))
	var l := String(q.get("lugar", ""))
	if l != "":
		t += " %s %s." % ["Estudava" if e >= 1 else "Ia para", l]
	return t


# ---------------------------------------------------------------- a partida

func montar(j: Jogo) -> void:
	jogo = j
	modo = j.sonda_no
	capitulo = capitulo_de(ArquivoTerra.partida_atual())
	_dados()
	j.partida.acabou.connect(_acabou)
	pensamentos = Pensamentos.new()
	pensamentos.name = "Pensamentos"
	add_child(pensamentos)
	pensamentos.montar(self)
	if modo.dia_noite:
		modo.dia_noite.virou.connect(_virou)
	# a partida depois de uma queda: a sonda nova é outra cópia, e a vigia sabe
	var h := _dados()
	if String(h.get("ultima", "")) == "queda" and not modo.de_volta:
		h["ultima"] = ""
		if _vigia_falou():
			var k := int(h.get("copias", 0))
			h["copias"] = k + 1
			_fila.append({"id": "copia", "quem": "vigia", "t": COPIA[mini(k, COPIA.size() - 1)]})
		ArquivoTerra.gravar()
	_montar_rede()
	print("HISTORIA: capítulo %d, sonda %d, %d falas já vistas%s" % [capitulo, numero(), (h["vistas"] as Array).size(),
		", a vigia sabe da cópia" if not _fila.is_empty() else ""])


func _process(delta: float) -> void:
	if modo == null:
		return
	var t0 := Time.get_ticks_usec()
	_t += delta
	_desde += delta
	_vez += delta
	_calma_t = _calma_t + delta if modo.calma() else 0.0
	var logo := 1.0 if rapido else LOGO
	if _vez < (1.0 if rapido else VEZ) or jogo.hud_jogo.pensando():
		pass  # (o rádio espera o pensamento da sonda acabar)
	elif not _chamou and not vivas.is_empty() and _calma_t >= logo and _t >= (2.0 if rapido else 20.0) \
			and jogo.partida.fase != Partida.Fase.FIM:
		_chamar()
	elif not _fila.is_empty() and _calma_t >= logo:
		_mostrar(_fila.pop_front())
	elif _calma_t >= (2.0 if rapido else SOSSEGO) and _t >= (2.0 if rapido else PRIMEIRA):
		var ficando := jogo.partida.estudado
		var entre := ENTRE_FICAR if ficando and not pos_jogo() else ENTRE
		if _desde >= (6.0 if rapido else entre):
			var f := _proxima_depois() if pos_jogo() else {}  # (no depois do fim, a Dalva e a rede antes do resto)
			if f.is_empty():
				f = _proxima("calma")
			if f.is_empty() and ficando and not pos_jogo():
				f = _proxima_ficar()
			if not f.is_empty():
				_desde = 0.0
				_mostrar(f)
	tempo_us = Time.get_ticks_usec() - t0


## A próxima fala do gatilho `g` que ainda não saiu, do capítulo de agora ou de antes (a que não coube passa para o
## seguinte); vazio se não há.
func _proxima(g: String) -> Dictionary:
	for f: Dictionary in FALAS:
		if String(f["g"]) != g or int(f["p"]) > capitulo or vista(String(f["id"])) or _na_fila(String(f["id"])):
			continue
		if f.has("depois") and not vista(String(f["depois"])):
			continue
		return f
	return {}


## A próxima fala de quem ficou no planeta estudado, ou vazio.
func _proxima_ficar() -> Dictionary:
	for f: Dictionary in FICAR:
		if int(f["p"]) > capitulo or vista(String(f["id"])):
			continue
		if f.has("depois") and not vista(String(f["depois"])):
			continue
		return f
	return {}


func _na_fila(id: String) -> bool:
	for f in _fila:
		if String(f["id"]) == id:
			return true
	return false


func _vigia_falou() -> bool:
	for f: Dictionary in FALAS:
		if String(f["quem"]) == "vigia" and vista(String(f["id"])):
			return true
	return false


func _enfileirar(f: Dictionary) -> void:
	if not f.is_empty() and not _na_fila(String(f["id"])):
		_fila.append(f)


## Mostra a fala `f` no aviso em cima à esquerda, com o rádio, e marca no arquivo. As que vêm "depois" dela entram na
## fila.
func _mostrar(f: Dictionary) -> void:
	var quem := String(f["quem"])
	var t := _formatar(String(f["t"]), numero())
	var titulo := "Arca"
	var icone := "arca"
	var cor := ARCA_COR
	if quem == "vigia":
		titulo = "Dalva" if vista("nome") else "a vigia"
		icone = "vigia"
		cor = VIGIA_COR
	elif quem == "sonda":
		titulo = "sonda %d" % numero()
		icone = "sonda"
		cor = HudJogo.CIANO
	elif quem == "rede":
		titulo = "sonda %d · rede" % int(f["n"])
		icone = "sonda"
		cor = HudJogo.CIANO
	if String(f["id"]).begins_with("depois_") or quem == "rede":
		_dados()["ultima_depois"] = "rede" if quem == "rede" else "vigia"
	_vez = 0.0
	jogo.hud_jogo.alerta(icone, titulo, "“%s”" % t, cor, [], AVISO_T)
	Som.ui("historia_radio", -9.0)
	if String(f["id"]) != "copia":
		_marcar(String(f["id"]))
	print("HISTORIA: %s (%s): \"%s\"" % [titulo, String(f["id"]), t])
	for g: Dictionary in FALAS:
		if String(g["g"]) == "depois" and String(g.get("depois", "")) == String(f["id"]):
			_enfileirar(g)


# ---------------------------------------------------------------- os gatilhos

## Um estudo transmitido (o primeiro do jogo: "Recebido.").
func estudo() -> void:
	_enfileirar(_proxima("estudo"))


## O cofre do povo antigo lido (relatório §325): a fala dele deste planeta; sem ela (já saiu), a mais antiga que
## faltou.
func cofre() -> void:
	for f: Dictionary in FALAS:
		if String(f["g"]) == "cofre" and int(f["p"]) == capitulo and not vista(String(f["id"])) and not _na_fila(String(f["id"])):
			_enfileirar(f)
			return
	_enfileirar(_proxima("cofre"))


func _virou(noite: bool) -> void:
	if noite:
		_enfileirar(_proxima("noite"))


## A Terra pediu o último estudo do planeta.
func pediu_final() -> void:
	_enfileirar(_proxima("final"))


## A caixa-preta do destroço `d` vai ser lida: a linha da história, se esta caixa tem uma (a queda de uma sonda do
## jogador; as das sondas de antes, do 2º planeta em diante, as `forca` primeiro), como {id, n, t}; ou vazio (a linha
## vem do `Destrocos.DIARIO`).
func linha_caixa(d: Dictionary) -> Dictionary:
	if d.has("minha_queda"):
		var q: Dictionary = d["minha_queda"]
		q["lida"] = true
		ArquivoTerra.gravar()
		return {"id": "queda", "n": int(q.get("sonda", 0)), "t": linha_queda(q)}
	if capitulo < 1:
		return {}
	if caixas == 0:  # (a forçada sai na primeira caixa da partida do capítulo dela; passada a vez, não volta)
		for c: Dictionary in CAIXAS:
			if bool(c.get("forca", false)) and int(c["p"]) == capitulo and not vista(String(c["id"])):
				return {"id": String(c["id"]), "n": int(c["n"]), "t": String(c["t"])}
	for c: Dictionary in CAIXAS:
		if int(c["p"]) <= capitulo and not vista(String(c["id"])) and not bool(c.get("forca", false)):
			return {"id": String(c["id"]), "n": int(c["n"]), "t": String(c["t"])}
	return {}


## A caixa-preta do destroço `d` foi lida (o aviso já saiu): marca a linha da história e põe na fila o que vem depois.
func caixa_lida(d: Dictionary) -> void:
	caixas += 1
	var id := String(d.get("historia", ""))
	if id == "queda":
		var k := int(_dados().get("eu_cai", 0))
		_dados()["eu_cai"] = k + 1
		ArquivoTerra.gravar()
		_enfileirar({"id": "eu_cai", "quem": "sonda", "t": EU_CAI[mini(k, EU_CAI.size() - 1)]})
	elif id != "":
		_marcar(id)
		for g: Dictionary in FALAS:
			if String(g["g"]) == "depois" and String(g.get("depois", "")) == id:
				_enfileirar(g)
	if caixas == 2:
		_enfileirar(_proxima("caixa2"))


# ---------------------------------------------------------------- o fim da partida

func _acabou(_motivo: String) -> void:
	_fim.clear()
	var ficou := jogo.partida.estudado
	if jogo.partida.venceu and ficou:  # (deixou o planeta estudado, pela pausa)
		var k := int(_dados().get("partir", 0))
		_dados()["partir"] = k + 1
		ArquivoTerra.gravar()
		_fim.append(_linha_fim("vigia", PARTIR[mini(k, PARTIR.size() - 1)]))
		return
	if jogo.partida.venceu and final_pendente():  # (o último planeta: o relatório final cobre a tela do fim)
		var rf := RelatorioFinal.new()
		rf.name = "RelatorioFinal"
		rf.historia = self
		rf.rapido = rapido
		jogo.add_child(rf)
		relatorio = rf
		return
	if jogo.partida.venceu:
		for f: Dictionary in FALAS:
			if String(f["g"]) == "vitoria" and int(f["p"]) == capitulo:
				_fim.append(_linha_fim(String(f["quem"]), _formatar(String(f["t"]), numero())))
				_marcar(String(f["id"]))
		return
	_anotar_queda()
	if ficou:
		_fim.append(_linha_fim("vigia", PERDI_FICOU))
	elif _vigia_falou():
		var h := _dados()
		var k := int(h.get("perdi", 0))
		h["perdi"] = k + 1
		ArquivoTerra.gravar()
		_fim.append(_linha_fim("vigia", PERDI[mini(k, PERDI.size() - 1)]))


func _linha_fim(quem: String, t: String) -> Array:
	if quem == "vigia":
		return ["Dalva" if vista("nome") else "a vigia", t, VIGIA_COR]
	return ["Arca", t, ARCA_COR]


## A queda desta sonda vai para o arquivo: vira o destroço de uma partida seguinte do mesmo bioma.
func _anotar_queda() -> void:
	var h := _dados()
	var lugar: Dictionary = modo.lugar if modo.luta else {}  # (caiu no meio de um estudo)
	var q := {"sonda": numero(), "bioma": TerrenoTeste.mundo().bioma, "noite": modo.dia_noite != null and modo.dia_noite.noite(),
		"estudo": modo.estudados + 1 if not lugar.is_empty() else 0, "lugar": String(lugar.get("nome", "")),
		"corpos": modo.corpos_perdidos, "lida": false}
	(h["quedas"] as Array).append(q)
	h["ultima"] = "queda"
	ArquivoTerra.gravar()
	print("HISTORIA: a queda da sonda %d vai para o arquivo: \"%s\"" % [int(q["sonda"]), linha_queda(q)])


## As linhas da tela do fim: [quem, texto, cor].
func linhas_fim() -> Array:
	return _fim
