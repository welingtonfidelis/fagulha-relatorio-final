class_name ArquivoTerra
extends RefCounted
## O arquivo da Terra (docs/PLANO-SONDA.md, P4; relatório §163): o que as sondas mandaram, de uma partida para a
## outra, em `ARQUIVO` (fora do save da partida). A `ModoSonda` grava na hora de cada transmissão. Guarda:
##   - as espécies lidas (numa carcaça, com o drone), com o planeta e a data;
##   - quantos lugares de cada tipo foram estudados, no total e por bioma (`por_bioma`, relatório §215);
##   - os projetos que a Terra mandou: o primeiro estudo de cada tipo de lugar, em qualquer partida, abre um
##     (`PROJETOS`), que daí em diante se compra com a experiência de cada partida;
##   - um registro por partida (o planeta, o bioma, os estudos, a experiência, os mortos, os corpos, se venceu);
##   - quantas sondas a Terra já mandou;
##   - as caixas-pretas lidas nos destroços das sondas de antes (P5) e as linhas do diário que elas deram.
## Os bots usam `ARQUIVO_BOT`, zerado no começo deles (`usar_bot`): nunca tocam no do jogador.

const ARQUIVO := "user://arquivo_terra.json"
const ARQUIVO_BOT := "user://arquivo_terra_bot.json"
const VERSAO := 1

## As espécies, na ordem do `EnxameNo.NOMES`: o nome na tela, a vida (a do C++, `enxame/src/enxame.cpp`), a
## blindagem da frente e das costas (o quanto do dano passa; 1 sem) e o ponto fraco (GDD §8).
const ESPECIES := [
	{"nome": "Corredor", "vida": 8.0, "frente": 1.0, "costas": 1.0, "fraco": "frágil sozinho, perigoso em massa: rajadas na frente do bando e a descarga quando ele cerca"},
	{"nome": "Saltador", "vida": 4.0, "frente": 1.0, "costas": 1.0, "fraco": "pula para alcançar o drone: derrube-o antes do pulo, perto do drone"},
	{"nome": "Zumbidor", "vida": 2.5, "frente": 1.0, "costas": 1.0, "fraco": "voa em nuvem e pega o drone no alto; duas balas bastam: mire acima da horda"},
	{"nome": "Couraçado", "vida": 40.0, "frente": 0.25, "costas": 1.5, "fraco": "a frente é blindada e as costas não: o canhão, os estouros ou o tiro por trás"},
	{"nome": "Cuspidor", "vida": 10.0, "frente": 1.0, "costas": 1.0, "fraco": "para longe e cospe ácido no drone: mire nele primeiro"},
	{"nome": "Rastejador", "vida": 3.0, "frente": 1.0, "costas": 1.0, "fraco": "pequeno, vem em matilha colado nas patas: a descarga, os estouros e o lança-chamas"},
	{"nome": "Ferrão", "vida": 10.0, "frente": 1.0, "costas": 1.0, "fraco": "pica com a cauda de mais longe que os outros: não o deixe parar perto do drone"},
	{"nome": "Escavador", "vida": 8.0, "frente": 1.0, "costas": 1.0, "fraco": "cava por baixo e sai perto: atire quando ele sai da terra"},
	{"nome": "Vespa-bomba", "vida": 12.0, "frente": 1.0, "costas": 1.0, "fraco": "voa e estoura em quem está perto: derrube-a longe do drone"},
	{"nome": "Matriz", "vida": 200.0, "frente": 0.7, "costas": 2.0, "fraco": "lenta, dura de frente e solta crias: o saco atrás é fraco, o canhão por trás"},
]
## Os projetos da Terra: `tipo` é o lugar cujo primeiro estudo abre o projeto. Comprados com a experiência da partida,
## pelo menu do conserto e das melhorias; os drones de manutenção trazem como as outras peças (`ModoSonda._aplicar`).
const PROJETOS := [
	{"id": "casco", "tipo": "nave", "parte": "projetos", "nome": "Casco das sondas antigas", "custo": 200, "texto": "+25% de vida no corpo"},
	{"id": "pontos_fracos", "tipo": "ossada", "parte": "projetos", "nome": "Pontos fracos", "custo": 250, "texto": "+15% de dano das metralhadoras"},
	{"id": "bateria", "tipo": "cristal", "parte": "projetos", "nome": "Bateria de cristal", "custo": 200, "texto": "+25% de vida no drone"},
	{"id": "cheiro", "tipo": "perigo", "parte": "projetos", "nome": "Cheiro de ninho", "custo": 150, "texto": "os bandos da noite vêm com metade dos insetos"},
	{"id": "tripe", "tipo": "pedra", "parte": "projetos", "nome": "Tripé firme", "custo": 250, "texto": "as mordidas tiram 15% menos do corpo"},
	{"id": "solda", "tipo": "resina", "parte": "projetos", "nome": "Solda de resina", "custo": 150, "texto": "o conserto e a reposição na metade do tempo"},
	# os achados só de um bioma (docs/VISUAL-LUGARES.md §8.3, L7; relatório §215): o arquivo só se completa jogando os
	# quatro biomas. O id é o tipo do lugar (o ícone é o mesmo).
	{"id": "vidro", "tipo": "vidro", "parte": "projetos", "nome": "Lente de vidro de raio", "custo": 200, "texto": "o canhão recarrega 30% mais rápido"},
	{"id": "carapaca", "tipo": "carapaca", "parte": "projetos", "nome": "Placas de carapaça", "custo": 200, "texto": "as mordidas tiram 25% menos do drone"},
	{"id": "preso", "tipo": "preso", "parte": "projetos", "nome": "O frio que trava", "custo": 200, "texto": "as ondas do estudo chegam 25% mais espaçadas"},
	{"id": "cascata", "tipo": "cascata", "parte": "projetos", "nome": "Água de cascata", "custo": 150, "texto": "as metralhadoras levam 30% mais tempo para ferver"},
	{"id": "flor", "tipo": "flor", "parte": "projetos", "nome": "Visgo da flor", "custo": 150, "texto": "+40% na área das minas"},
	{"id": "ambar", "tipo": "ambar", "parte": "projetos", "nome": "Âmbar dos insetos", "custo": 250, "texto": "+15% de experiência nos estudos"},
	{"id": "ovo", "tipo": "ovo", "parte": "projetos", "nome": "O ovo aberto", "custo": 250, "texto": "as ondas do estudo vêm com 15% menos insetos"},
]

static var caminho := ARQUIVO
static var dados := {}
static var _partida := -1  # o registro da partida de agora em `dados.planetas`


## Os bots: o arquivo deles, zerado (sem `zerar`, o que já está nele: a volta do bot do save).
static func usar_bot(zerar := true) -> void:
	caminho = ARQUIVO_BOT
	if not zerar:
		return
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	dados = _vazio()
	_partida = -1


static func _vazio() -> Dictionary:
	return {"versao": VERSAO, "sondas": 0, "especies": {}, "lugares": {}, "por_bioma": {}, "projetos": [], "planetas": [], "caixas": 0,
		"diarios": [], "historia": {"vistas": [], "quedas": []}}


## Lê do disco (o arquivo que falta, ou estragado, vale vazio).
static func ler() -> void:
	dados = _vazio()
	_partida = -1
	if not FileAccess.file_exists(caminho):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if not d is Dictionary:
		push_warning("ArquivoTerra: %s não abriu; começa vazio" % caminho)
		return
	for k in ["especies", "lugares", "por_bioma", "projetos", "planetas", "diarios"]:
		if (d as Dictionary).has(k) and typeof(d[k]) == typeof(dados[k]):
			dados[k] = d[k]
	dados["sondas"] = int((d as Dictionary).get("sondas", 0))  # (o JSON devolve os números como float)
	dados["caixas"] = int((d as Dictionary).get("caixas", 0))
	dados["diarios"] = (dados["diarios"] as Array).map(func(i: Variant) -> int: return int(i))
	if (d as Dictionary).get("historia") is Dictionary:  # (relatório §279)
		dados["historia"] = d["historia"]


static func gravar() -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		push_warning("ArquivoTerra: não deu para gravar %s (erro %d)" % [caminho, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify(dados, "\t"))


static func hoje() -> String:
	return Time.get_date_string_from_system()


# ---------------------------------------------------------------- as espécies

static func tem_especie(esp: int) -> bool:
	return (dados["especies"] as Dictionary).has(EnxameNo.NOMES[esp])


## A espécie lida numa carcaça entra no arquivo. Devolve se era nova.
static func ler_especie(esp: int, planeta: String) -> bool:
	if tem_especie(esp):
		return false
	dados["especies"][EnxameNo.NOMES[esp]] = {"planeta": planeta, "data": hoje()}
	gravar()
	return true


static func especies_lidas() -> int:
	var n := 0
	for e in EnxameNo.NOMES.size():
		if EnxameNo.ativa(e) and tem_especie(e):
			n += 1
	return n  # (as que saíram, `EnxameNo.FORA`, não contam: um arquivo antigo pode ter lido alguma)


## "vida 8 · 4 balas"; com blindagem, "· de frente 80, por trás 14" (a bala da sonda faz `Num.ANDADOR_DANO`).
static func vida_texto(esp: int) -> String:
	var e: Dictionary = ESPECIES[esp]
	var v := float(e["vida"])
	var t := "vida %s · %s" % [_numero(v), _balas(v)]
	if float(e["frente"]) != 1.0 or float(e["costas"]) != 1.0:
		t += " · de frente %d, por trás %d" % [ceili(v / (Num.ANDADOR_DANO * float(e["frente"]))), ceili(v / (Num.ANDADOR_DANO * float(e["costas"])))]
	return t


static func _balas(v: float) -> String:
	var n := ceili(v / Num.ANDADOR_DANO)
	return "%d bala%s" % [n, "" if n == 1 else "s"]


static func _numero(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else ("%.1f" % v).replace(".", ",")


# ---------------------------------------------------------------- os lugares e os projetos

## Os estudos de todas as partidas (as tintas da `Pintura` abrem com eles).
static func estudos() -> int:
	var n := 0
	for v: Variant in (dados["lugares"] as Dictionary).values():
		n += int(v)
	return n


static func lugares_do_tipo(tipo: String) -> int:
	return int((dados["lugares"] as Dictionary).get(tipo, 0))


## Os lugares do tipo `tipo` estudados nos planetas do `bioma` (desde a §215; os de antes contam só no total).
static func lugares_no_bioma(bioma: String, tipo: String) -> int:
	return int(((dados["por_bioma"] as Dictionary).get(bioma, {}) as Dictionary).get(tipo, 0))


## Um lugar do tipo `tipo` foi estudado (a transmissão). Se é o primeiro do tipo, a Terra responde com o projeto
## dele: devolve o projeto aberto agora, ou vazio. Não grava (a `ModoSonda` grava a transmissão inteira).
static func estudou_lugar(tipo: String) -> Dictionary:
	dados["lugares"][tipo] = lugares_do_tipo(tipo) + 1
	if _partida >= 0 and _partida < planetas().size():
		var b := String((planetas()[_partida] as Dictionary).get("bioma", ""))
		if b != "":
			((dados["por_bioma"] as Dictionary).get_or_add(b, {}) as Dictionary)[tipo] = lugares_no_bioma(b, tipo) + 1
	var p := projeto_do_tipo(tipo)
	if p.is_empty() or projeto_aberto(String(p["id"])):
		return {}
	(dados["projetos"] as Array).append(String(p["id"]))
	return p


static func projeto_aberto(id: String) -> bool:
	return (dados["projetos"] as Array).has(id)


static func projeto(id: String) -> Dictionary:
	for p: Dictionary in PROJETOS:
		if p["id"] == id:
			return p
	return {}


static func projeto_do_tipo(tipo: String) -> Dictionary:
	for p: Dictionary in PROJETOS:
		if p["tipo"] == tipo:
			return p
	return {}


# ---------------------------------------------------------------- as caixas-pretas (P5)

## A caixa-preta de um destroço foi lida e deu a linha `i` do diário (`Destrocos.DIARIO`).
static func ler_caixa(i: int) -> void:
	dados["caixas"] = int(dados.get("caixas", 0)) + 1
	var lidas: Array = dados.get_or_add("diarios", [])
	if not lidas.has(i):
		lidas.append(i)
	gravar()


## Uma caixa-preta lida com a linha da história (`Historia.linha_caixa`), fora do diário.
static func contar_caixa() -> void:
	dados["caixas"] = int(dados.get("caixas", 0)) + 1
	gravar()


## As linhas do diário já lidas, em qualquer partida.
static func diarios() -> Array:
	return dados.get("diarios", [])


# ---------------------------------------------------------------- as partidas

## Uma sonda nova a caminho de um planeta: o registro da partida, gravado já (se ela se perde sem fim, fica assim).
static func comecar_partida(nome: String, bioma: String) -> void:
	dados["sondas"] = int(dados["sondas"]) + 1
	(dados["planetas"] as Array).append({"nome": nome, "bioma": bioma, "data": hoje(), "estudos": 0, "xp": 0, "mortos": 0,
		"corpos": 1, "tempo": 0, "venceu": false, "acabou": false})
	_partida = (dados["planetas"] as Array).size() - 1
	gravar()


## A partida do save (Continuar, relatório §166): segue no registro `i`, se ele é desta partida (o mesmo planeta e
## ainda sem fim; vencida e ficando, também). Sem ele, conta uma sonda nova, como `comecar_partida`.
static func continuar_partida(i: int, nome: String, bioma: String) -> void:
	var ps := planetas()
	if i >= 0 and i < ps.size():
		var p: Dictionary = ps[i]
		if String(p.get("nome", "")) == nome and String(p.get("bioma", "")) == bioma and (not bool(p.get("acabou", false)) or bool(p.get("venceu", false))):
			_partida = i
			return
	comecar_partida(nome, bioma)


## O índice do registro da partida de agora (o save guarda).
static func partida_atual() -> int:
	return _partida


## Junta `campos` ao registro da partida de agora e grava.
static func anotar_partida(campos: Dictionary) -> void:
	if _partida < 0 or _partida >= (dados["planetas"] as Array).size():
		return
	(dados["planetas"][_partida] as Dictionary).merge(campos, true)
	gravar()


static func planetas() -> Array:
	if dados.is_empty():  # (a página da carga do Continuar pergunta antes do jogo ler o arquivo)
		ler()
	return dados["planetas"]


static func vencidos() -> int:
	return planetas().filter(func(p: Dictionary) -> bool: return bool(p.get("venceu", false))).size()
