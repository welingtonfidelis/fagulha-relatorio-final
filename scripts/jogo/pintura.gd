class_name Pintura
## A pintura das partes da sonda (relatório §268–§269): cada parte (o corpo, a torre, as armas, as patas e o drone) numa
## das tintas de `ESQUEMAS`. A tinta troca as três cores do modelo no `chapa.gdshaderinc` (`tinta_casco`,
## `tinta_laranja` e `tinta_grafite`, parâmetros de instância em sRGB; alfa 0 é a cor de fábrica). A escolha é do
## jogador e não da partida: fica em `ARQUIVO`, de uma partida para a outra, como o arquivo da Terra. A tela é a parte
## "pintura" do `MenuOficina` (o caminho A de tools/rascunhos_pintura.py).
##
## As tintas abrem aos poucos (relatório §270), pelo que já se fez em todas as partidas (o arquivo da Terra): de
## começo, só a de fábrica; a noite com `NOITE_ESTUDOS` estudos (no meio do primeiro planeta); a de cada bioma com o
## marco que só ele tem (o segundo de `Mundo.MARCOS`) estudado; o alerta com o primeiro planeta estudado até o fim; a
## marinha com `MARINHA_ESTUDOS` estudos (lá pelo terceiro planeta). Uma tinta nova mais ou menos a cada meia hora de
## jogo, quando a sonda de sempre começa a cansar. A que abre vem com a notícia e o ponto no pincel (`conferir`).

const ARQUIVO := "user://pintura.json"
const ARQUIVO_BOT := "user://pintura_bot.json"
const PARTES := ["corpo", "torre", "armas", "patas", "drone"]
## [id, nome, [casco, laranja, grafite] em sRGB]. A de fábrica tem as cores do modelo (tools/recon02.py `COR`), só para
## a ficha na tela.
const ESQUEMAS := [
	["fabrica", "fábrica", ["#ddd7c8", "#dd7631", "#3e4146"]],
	["deserto", "deserto", ["#c9a46a", "#7a3f1d", "#4a3f33"]],
	["gelo", "gelo", ["#e6edf2", "#3a7bd5", "#2f3a46"]],
	["floresta", "floresta", ["#66703f", "#c9a03a", "#2e3326"]],
	["alagado", "alagado", ["#6f7f79", "#2c9c8c", "#2b3433"]],
	["noite", "noite", ["#2f343b", "#c43a30", "#16181b"]],
	["alerta", "alerta", ["#e2b53a", "#232326", "#3e4146"]],
	["marinha", "marinha", ["#33506f", "#e3e1d8", "#1f2a38"]],
]
const UNIFORMES := ["tinta_casco", "tinta_laranja", "tinta_grafite"]
const NOITE_ESTUDOS := 5
const MARINHA_ESTUDOS := 30

static var caminho := ARQUIVO
static var tintas := {}  # a parte -> o id do esquema (a que falta, a de fábrica)
static var conhecidas: Array[String] = []  # as tintas que já abriram e tiveram a notícia
static var novas: Array[String] = []  # as abertas que o jogador ainda não viu na grade (o ponto no pincel)
static var _lido := false


## Os bots: o arquivo deles, zerado (a sonda de fábrica; nunca o do jogador).
static func usar_bot() -> void:
	caminho = ARQUIVO_BOT
	tintas = {}
	conhecidas.clear()
	novas.clear()
	_lido = true


static func ler() -> void:
	if _lido:
		return
	_lido = true
	tintas = {}
	conhecidas.clear()
	novas.clear()
	if not FileAccess.file_exists(caminho):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if not d is Dictionary:
		push_warning("Pintura: %s não abriu; a sonda fica de fábrica" % caminho)
		return
	var t: Dictionary = d.get("tintas", d)  # (o de antes da §270 era só as tintas)
	for p: String in PARTES:
		var e := String(t.get(p, "fabrica"))
		if indice(e) >= 0:
			tintas[p] = e
	for k: String in ["conhecidas", "novas"]:
		for e: Variant in d.get(k, []):
			if indice(String(e)) >= 0:
				(conhecidas if k == "conhecidas" else novas).append(String(e))


static func gravar() -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		push_warning("Pintura: não deu para gravar %s (erro %d)" % [caminho, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify({"tintas": tintas, "conhecidas": conhecidas, "novas": novas}, "\t"))


## A tinta da parte `p`.
static func de(p: String) -> String:
	return String(tintas.get(p, "fabrica"))


static func indice(id: String) -> int:
	for k in ESQUEMAS.size():
		if ESQUEMAS[k][0] == id:
			return k
	return -1


static func nome(id: String) -> String:
	var k := indice(id)
	return String(ESQUEMAS[k][1]) if k >= 0 else id


static func cores(id: String) -> Array[Color]:
	var out: Array[Color] = []
	var k := indice(id)
	for h: String in ESQUEMAS[maxi(k, 0)][2]:
		out.append(Color(h))
	return out


## O marco que abre a tinta `id` (as dos biomas), ou vazio.
static func marco(id: String) -> String:
	return String(Mundo.MARCOS[id][1]) if Mundo.MARCOS.has(id) else ""


## A tinta `id` está aberta (no teste com tudo liberado, todas).
static func aberta(id: String) -> bool:
	if ModoSonda.teste:
		return true
	match id:
		"fabrica":
			return true
		"noite":
			return ArquivoTerra.estudos() >= NOITE_ESTUDOS
		"alerta":
			return ArquivoTerra.vencidos() >= 1
		"marinha":
			return ArquivoTerra.estudos() >= MARINHA_ESTUDOS
	var m := marco(id)
	return m != "" and ArquivoTerra.lugares_do_tipo(m) > 0


## O que abre a tinta fechada `id`, para o card: [o ícone, o número] (os estudos que faltam; o marco do bioma; o
## planeta estudado até o fim).
static func falta(id: String) -> Array:
	match id:
		"noite":
			return ["lugar", str(maxi(1, NOITE_ESTUDOS - ArquivoTerra.estudos()))]
		"marinha":
			return ["lugar", str(maxi(1, MARINHA_ESTUDOS - ArquivoTerra.estudos()))]
		"alerta":
			return ["terra", ""]
	return [marco(id), ""]


## As tintas que abriram desde a última vez: a notícia de cada uma no `hud` e o ponto no pincel. Devolve as novas.
## (No teste com tudo liberado, nada: as tintas que ele abrir de verdade ainda vêm com a notícia.)
static func conferir(hud: HudJogo) -> Array[String]:
	var r: Array[String] = []
	if ModoSonda.teste:
		return r
	ler()
	for es: Array in ESQUEMAS:
		var e := String(es[0])
		if e == "fabrica" or conhecidas.has(e) or not aberta(e):
			continue
		conhecidas.append(e)
		novas.append(e)
		r.append(e)
	if r.is_empty():
		return r
	gravar()
	for e in r:
		if hud:
			hud.noticia("tinta nova: %s" % nome(e), "na oficina, no pincel", "pincel")
		print("PINTURA: abriu a tinta %s" % e)
	return r


## A grade das tintas abriu: as novas foram vistas (o ponto no pincel apaga).
static func visto() -> void:
	if novas.is_empty():
		return
	novas.clear()
	gravar()


# ---------------------------------------------------------------- no modelo

## A parte de uma malha da sonda, pelo nome dela e das juntas de cima (as do `recon02.glb`).
static func parte_da_malha(mi: Node, raiz: Node) -> String:
	var n: Node = mi
	while n != null and n != raiz:
		var s := String(n.name)
		for pre: String in ["Quadril", "Coxa", "Canela", "Pe_", "Pistao", "Dedo"]:
			if s.begins_with(pre):
				return "patas"
		for pre: String in ["Arma_", "Canos_", "Foguetes_", "Municao_", "Canhao", "Morteiros", "Bico", "Tampa_"]:
			if s.begins_with(pre):
				return "armas"
		if s == "Torre":
			return "torre"
		if s == "Casco":
			return "corpo"
		n = n.get_parent()
	return "corpo"


## Pinta as malhas de `raiz`: todas na parte `parte`, ou cada uma na dela (`parte_da_malha`). `quais` é a parte -> o
## esquema (vazio: as tintas do jogador).
static func pintar(raiz: Node, parte := "", quais := {}) -> void:
	if raiz == null:
		return
	var t: Dictionary = quais if not quais.is_empty() else tintas
	for mi: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		pintar_malha(mi as GeometryInstance3D, String(t.get(parte if parte != "" else parte_da_malha(mi, raiz), "fabrica")))


## Uma malha só no esquema `e` (os drones pintam peça por peça, relatório §307).
static func pintar_malha(mi: GeometryInstance3D, e: String) -> void:
	var cs := cores(e)
	for k in 3:
		var c: Color = cs[k] if e != "fabrica" else Color(0, 0, 0, 0)
		mi.set_instance_shader_parameter(UNIFORMES[k], Vector4(c.r, c.g, c.b, c.a))


## As malhas da parte `parte` da sonda de `modo`, de cima para baixo (pela altura do meio de cada uma).
static func malhas_da_parte(modo: ModoSonda, parte: String) -> Array[GeometryInstance3D]:
	var lista: Array[GeometryInstance3D] = []
	if parte == "drone":
		if modo.drone:
			for mi: Node in modo.drone.find_children("*", "MeshInstance3D", true, false):
				lista.append(mi as GeometryInstance3D)
	elif modo.corpo and modo.corpo.andador:
		var raiz: Node = modo.corpo.andador
		for mi: Node in raiz.find_children("*", "MeshInstance3D", true, false):
			if parte_da_malha(mi, raiz) == parte:
				lista.append(mi as GeometryInstance3D)
	var alto := func(mi: GeometryInstance3D) -> float:
		return (mi.global_transform * mi.get_aabb().get_center()).y
	lista.sort_custom(func(a: GeometryInstance3D, b: GeometryInstance3D) -> bool: return alto.call(a) > alto.call(b))
	return lista


## A sonda de `modo` inteira: o corpo e o drone.
static func pintar_sonda(modo: ModoSonda, quais := {}) -> void:
	if modo.corpo and modo.corpo.andador:
		pintar(modo.corpo.andador, "", quais)
	if modo.drone:
		pintar(modo.drone, "drone", quais)
