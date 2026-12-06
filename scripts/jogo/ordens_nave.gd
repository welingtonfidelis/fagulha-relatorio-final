class_name OrdensNave
extends RefCounted
## A lista de pouso (doc §97, a F1 do plano): as ordens da nave para os primeiros minutos, uma de cada vez no canto
## da tela, com o botão certo. Cada ordem se marca sozinha, pelo que já está no jogo (fora de ordem também), e a
## lista some no primeiro marco. Depois dela fica o objetivo atual: o próximo marco, com as réguas. A pausa esconde e
## mostra o canto (as ordens seguem se marcando escondidas).

## [o que a nave pede, como fazer]. O como tem os botões (`Botoes`) e `%s`, o lado da próxima horda.
const ORDENS := [
	["Abra a visão do drone", "{drone} visão do drone: dali se constrói tudo"],
	["Ponha um extrator numa jazida", "carta Extrator, sobre os cristais azuis: o metal sai dali"],
	["Ligue um painel solar e um poste", "o painel dá energia; o poste leva a rede até os prédios"],
	["Erga uma torre e muros", "do lado da porta do módulo, o %s: a primeira horda vem de lá"],
	["Mande o primeiro relatório", "construa a antena; perto dela, {agir} e escolha o relatório"],
	["Estude um lugar", "os sensores apontam os lugares no alcance; perto de um, {agir} estuda"],
]
const MUROS := 4  # a ordem dos muros pede a torre e tantos muros (ou um portão)
const MOSTRA_FEITA := 2.5  # s que a ordem cumprida fica marcada antes da próxima

var feitas: Array[int] = []
var escondida := false  # a pausa tirou o canto da tela
var abriu_drone := false
var _feita_t := 0.0
var _ultima_feita := -1


## A ordem da vez (o índice em ORDENS), ou -1 se a lista acabou (todas feitas, ou o marco 1 já foi).
func atual(pesquisa: Pesquisa) -> int:
	if pesquisa.marco_feito:
		return -1
	for k in ORDENS.size():
		if not feitas.has(k):
			return k
	return -1


## A ordem para a tela: a cumprida há pouco (ainda marcada) ou a da vez; -1 se a lista acabou.
func na_tela(pesquisa: Pesquisa) -> int:
	if pesquisa.marco_feito:
		return -1
	return _ultima_feita if _feita_t > 0.0 else atual(pesquisa)


## Marca as ordens cumpridas pelo que há no jogo. Chamado de tempos em tempos pelo `Jogo` (`dt` em tempo de verdade).
## Devolve true se alguma ordem foi cumprida agora.
func conferir(base: Base, partida: Partida, dt: float) -> bool:
	_feita_t = maxf(0.0, _feita_t - dt)
	var pq := partida.pesquisa
	if pq.marco_feito or feitas.size() >= ORDENS.size():
		return false
	var tipos := {}
	var muros := 0
	for p in base.predios:
		if not is_instance_valid(p) or p == base.modulo or p.caido or not p.pronto:
			continue
		tipos[p.tipo] = true
		if p.tipo == "muro":
			muros += 1
		elif p.tipo == "portao":
			muros += MUROS
	var cumpre := [
		abriu_drone or tipos.size() > 0,
		tipos.has("extrator"),
		tipos.has("painel") and tipos.has("poste"),
		tipos.has("torre") and muros >= MUROS,
		pq.enviados > 0,
		pq.lugares.size() > 0,
	]
	var nova := false
	for k in cumpre.size():
		if bool(cumpre[k]) and not feitas.has(k):
			feitas.append(k)
			_ultima_feita = k
			_feita_t = MOSTRA_FEITA
			nova = true
	return nova


## O como da ordem `k`. A dos muros diz o lado: o da porta antes da primeira horda (doc §98), o da seta na sirene e,
## nas outras calmas, que a sirene escolhe.
static func como(k: int, partida: Partida) -> String:
	var t: String = ORDENS[k][1]
	if k != 3:
		return t
	if partida.fase == Partida.Fase.AVISO:
		return "do lado da seta, o %s: a horda vem de lá" % partida.nome_lado()
	if partida.ciclo == 0:
		return t % partida.nome_lado(Partida.PORTA)
	return "a sirene diz o lado da horda; o barulho da base a puxa"


## As réguas do próximo marco para o canto da tela, curtas: [texto, cumprida]. Vazio se não há próximo marco.
static func reguas(partida: Partida) -> Array:
	var pq := partida.pesquisa
	var m := pq.proximo_marco()
	if m.is_empty():
		return []
	var r := []
	for par in [[pq.especies.size(), int(m["especies"]), "espécies estudadas"],
			[pq.enviados, int(m["relatorios"]), "relatórios enviados"],
			[partida.dados, int(m["dados"]), "dados guardados"]]:
		r.append(["%s: %d de %d" % [par[2], mini(int(par[0]), int(par[1])), int(par[1])], int(par[0]) >= int(par[1])])
	r.append(["uma antena ligada", partida.antena_fator > 0.0])
	return r


func retrato() -> Dictionary:
	return {"feitas": feitas.duplicate(), "escondida": escondida, "abriu_drone": abriu_drone}


func restaurar(r: Dictionary) -> void:
	feitas.clear()
	for k in r.get("feitas", []):
		feitas.append(int(k))
	escondida = bool(r.get("escondida", false))
	abriu_drone = bool(r.get("abriu_drone", false))
	_feita_t = 0.0
	_ultima_feita = -1
