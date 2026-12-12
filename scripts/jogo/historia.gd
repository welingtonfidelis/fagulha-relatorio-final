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
## último estudo), vitoria); `depois`: a fala que tem de ter saído antes. `%n`: o número da sonda; `%o`: o número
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
	{"id": "v2n", "p": 2, "quem": "vigia", "g": "noite", "t": "Me conta o que você vê. Eu não vou ver."},
	{"id": "f2a", "p": 2, "quem": "arca", "g": "vitoria", "t": "Ficha recebida. Planeta 3 de 4."},
	{"id": "f2b", "p": 2, "quem": "vigia", "g": "vitoria", "t": "Falta um. Depois, quem decide é você. Eu só assino embaixo."},

	{"id": "d3", "p": 3, "quem": "arca", "g": "descida", "t": "Último planeta da lista. O relatório final sai daqui."},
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
	{"id": "c_6", "p": 1, "n": 6, "t": "Desliguei os faróis para economizar. No escuro eles não me acham. Eu também não me acho."},
	{"id": "c_7", "p": 2, "n": 7, "t": "Tenho medo de cair. Não por mim: pela que vem depois e não vai saber de mim."},
	{"id": "c_3", "p": 3, "n": 3, "t": "Se você está lendo isto, você sou eu. Cuidado com a noite. Eu não tive."},
]

## A vigia na partida seguinte a uma queda (uma por queda, na ordem; depois, a última).
const COPIA := [
	"Mandaram a sonda %n. Eu sei que você não é a mesma. Vou falar com você do mesmo jeito.",
	"Sonda %n. Guardei o que a outra me disse. Se quiser, eu te conto.",
	"Sonda %n. Já perdi a conta de quantas de vocês eu conheci. Nenhuma foi igual.",
]
## A vigia na tela do fim, quando o drone cai (depois de ela já ter falado).
const PERDI := ["Perdi o seu sinal. Vou ficar olhando para a tela mais um pouco.", "Sinal perdido. Fico aqui mais um pouco."]
## A sonda, depois de ler a caixa-preta da própria queda.
const EU_CAI := ["Essa era eu. Eu não lembro de cair.", "Mais uma minha. Também não lembro desta."]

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
	for f: Dictionary in FALAS:
		if String(f["g"]) == "descida" and int(f["p"]) == c:
			return _formatar(String(f["t"]), n)
	return ""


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
	capitulo = capitulo_agora()
	_dados()
	j.partida.acabou.connect(_acabou)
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
	if _vez < (1.0 if rapido else VEZ):
		pass
	elif not _fila.is_empty() and _calma_t >= logo:
		_mostrar(_fila.pop_front())
	elif _calma_t >= (2.0 if rapido else SOSSEGO) and _desde >= (6.0 if rapido else ENTRE) \
			and _t >= (2.0 if rapido else PRIMEIRA):
		var f := _proxima("calma")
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
	if jogo.partida.venceu:
		for f: Dictionary in FALAS:
			if String(f["g"]) == "vitoria" and int(f["p"]) == capitulo:
				_fim.append(_linha_fim(String(f["quem"]), _formatar(String(f["t"]), numero())))
				_marcar(String(f["id"]))
		return
	_anotar_queda()
	if _vigia_falou():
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
