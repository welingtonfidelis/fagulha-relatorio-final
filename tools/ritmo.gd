extends SceneTree
## O ritmo das compras num planeta (relatório §270): `godot --headless --path . -s tools/ritmo.gd`. Para cada bioma e
## `SEMENTES` sementes, monta os lugares do planeta (os de `Mundo.FAIXAS` até `Mundo.LUGARES_ATE`, com o nível da
## `ModoSonda` e a experiência de cada família; os da noite, como no `_horas_dos_lugares`, `XP_NOITE` vezes mais) e
## joga dois jogadores (a experiência de cada estudo vezes `GANHO`):
## - o completo: estuda o lugar não lido mais perto da base (de dentro para fora), todos, até o último estudo;
## - o direto: as seis perguntas e só os achados do caminho (os de nível 1); com a ficha completa, vai ao último estudo.
## Os dois leem `CARCACAS` carcaças ao longo do planeta (`ModoSonda.LER_XP` cada). A cada estudo, a experiência que
## juntou e o que dá para ter comprado (as melhorias na ordem em que abrem, com as travas pela ficha da colônia de
## `ModoSonda.MELHORIAS`). Imprime a média por estudo e em que estudo (e que fração do planeta) saem a primeira arma, a
## metade e a última, e todas as melhorias.

const SEMENTES := 25
const CARCACAS := 4
## A experiência que os jogos dele renderam a mais que a conta (os lugares da noite e as carcaças cedo): no deserto,
## 970 em 5 estudos, contra uns 690 aqui. `-- 1.0` para a conta pura.
var GANHO := 1.4


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.is_valid_float():
			GANHO = float(a)
	print("(a experiência vezes %.2f)" % GANHO)
	for jogador in ["completo", "direto"]:
		var por_estudo := {}  # k -> [soma da experiência, quantos, compras]
		var por_pergunta := {}  # a n-ésima pergunta -> [soma do estudo em que saiu, quantos]
		var marcos := {"primeira": [], "metade": [], "todas_armas": [], "tudo": [], "estudos": []}
		for bioma in Mundo.BIOMAS:
			for s in SEMENTES:
				var m := Mundo.novo(2000 + s * 53, bioma)
				var ls := _lugares(m)
				var ordem := _ordem(ls, jogador)
				var xp := 0
				var perguntas := 0
				var compradas: Array[String] = []
				var gasto := 0
				var n := ordem.size()
				marcos["estudos"].append(n)
				for k in n:
					var l: Dictionary = ordem[k]
					var g := _xp(l)
					if String(l["quando"]) == "noite":
						g = roundi(g * ModoSonda.XP_NOITE)
					xp += roundi(g * GANHO)
					if l["familia"] == "pergunta":
						perguntas += 1
						var pq: Array = por_pergunta.get_or_add(perguntas, [0.0, 0])
						pq[0] += k + 1
						pq[1] += 1
					if k % 3 == 1 and k / 3 < CARCACAS:
						xp += ModoSonda.LER_XP
					# compra o que dá, das mais baratas para as mais caras, com as travas
					# (a ordem de quem compra o que acabou de abrir: pela trava, as armas antes, as mais baratas antes)
					var itens: Array = ModoSonda.MELHORIAS.duplicate()
					itens.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _ordem_compra(a) < _ordem_compra(b))
					var antes := compradas.size()
					for it: Dictionary in itens:
						var id := String(it["id"])
						if compradas.has(id) or perguntas < int(it.get("ficha", 0)):
							continue
						if xp - gasto >= int(it["custo"]):
							gasto += int(it["custo"])
							compradas.append(id)
					var p: Array = por_estudo.get_or_add(k + 1, [0, 0, 0])
					p[0] += xp
					p[1] += 1
					p[2] += compradas.size() - antes
					var armas := compradas.filter(func(i: String) -> bool: return _parte(i) == "armas").size()
					var total_armas := ModoSonda.MELHORIAS.filter(func(it: Dictionary) -> bool: return String(it["parte"]) == "armas").size()
					var f := float(k + 1) / n
					if armas >= 1 and marcos["primeira"].size() < marcos["estudos"].size():
						marcos["primeira"].append(Vector2(k + 1, f))
					if armas >= total_armas / 2 and marcos["metade"].size() < marcos["estudos"].size():
						marcos["metade"].append(Vector2(k + 1, f))
					if armas >= total_armas and marcos["todas_armas"].size() < marcos["estudos"].size():
						marcos["todas_armas"].append(Vector2(k + 1, f))
					if compradas.size() >= ModoSonda.MELHORIAS.size() and marcos["tudo"].size() < marcos["estudos"].size():
						marcos["tudo"].append(Vector2(k + 1, f))
				for chave in ["primeira", "metade", "todas_armas", "tudo"]:
					if marcos[chave].size() < marcos["estudos"].size():
						marcos[chave].append(Vector2(INF, INF))
		print("== %s: %s estudos antes do último (média)" % [jogador, _media_n(marcos["estudos"])])
		var linha := ""
		var compras := ""
		for k: int in por_estudo:
			linha += "%d:%d " % [k, roundi(float(por_estudo[k][0]) / por_estudo[k][1])]
			compras += "%d:%.1f " % [k, float(por_estudo[k][2]) / por_estudo[k][1]]
		print("   experiência juntada por estudo: %s" % linha)
		print("   compras em cada estudo: %s" % compras)
		var pq := ""
		for n: int in por_pergunta:
			pq += "%dª:%.1f " % [n, float(por_pergunta[n][0]) / por_pergunta[n][1]]
		print("   as perguntas saem nos estudos: %s" % pq)
		for chave in ["primeira", "metade", "todas_armas", "tudo"]:
			print("   %s: %s" % [chave, _media_v(marcos[chave])])
	quit(0)


## Os lugares do planeta: o nível (`ModoSonda._lugares`), a família, o tipo e a hora (`_horas_dos_lugares`).
func _lugares(m: Mundo) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in m.lugares.size():
		var l: Array = m.lugares[i]
		var d := Vector2(l[0], l[1]).length()
		if d > Mundo.LUGARES_ATE:
			continue
		out.append({"id": i, "d": d, "tipo": String(l[2]), "familia": String(l[4]),
			"nivel": clampi(1 + int((d - ModoSonda.NIVEL_DE) / ModoSonda.NIVEL_PASSO), 1, 4), "quando": "sempre"})
	var dificil: String = Mundo.DIFICIL[m.bioma_lugares()]
	var noite := 0
	var livres: Array[Dictionary] = []
	for l in out:
		if l["familia"] == "pergunta" and l["tipo"] == dificil:
			if dificil == "agua" and m.bioma_lugares() == "deserto":
				l["quando"] = "noite"
				noite += 1
			continue
		if int(l["nivel"]) < 2:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = m.semente * 613 + int(l["id"]) * 37 + 5
		var x := rng.randf()
		if x < ModoSonda.SO_NOITE:
			l["quando"] = "noite"
			noite += 1
		elif x >= ModoSonda.SO_NOITE + ModoSonda.SO_DIA:
			livres.append(l)
	livres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["nivel"]) > int(b["nivel"]))
	while noite < 2 and not livres.is_empty():
		livres.pop_front()["quando"] = "noite"
		noite += 1
	return out


## A ordem dos estudos de cada jogador, até a ficha completa (a sexta pergunta); o completo segue até o fim.
func _ordem(ls: Array[Dictionary], jogador: String) -> Array[Dictionary]:
	var todos := ls.duplicate()
	todos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	var out: Array[Dictionary] = []
	var perguntas := 0
	for l: Dictionary in todos:
		if jogador == "direto" and l["familia"] != "pergunta" and int(l["nivel"]) > 1:
			continue
		out.append(l)
		if l["familia"] == "pergunta":
			perguntas += 1
		if perguntas >= 6 and jogador == "direto":
			break
	return out


func _ordem_compra(it: Dictionary) -> float:
	return int(it.get("ficha", 0)) * 10000.0 + (0.0 if String(it["parte"]) == "armas" else 5000.0) + int(it["custo"])


func _xp(l: Dictionary) -> int:
	var n := int(l["nivel"])
	match String(l["familia"]):
		"achado":
			return n * ModoSonda.ACHADO_XP
		"marco":
			return roundi(n * ModoSonda.XP_NIVEL * ModoSonda.MARCO_XP)
	return n * ModoSonda.XP_NIVEL


func _parte(id: String) -> String:
	for it: Dictionary in ModoSonda.MELHORIAS:
		if String(it["id"]) == id:
			return String(it["parte"])
	return ""


func _media_n(a: Array) -> String:
	var s := 0.0
	for v in a:
		s += float(v)
	return "%.1f" % (s / a.size())


func _media_v(a: Array) -> String:
	var s := Vector2.ZERO
	var nunca := 0
	for v: Vector2 in a:
		if is_inf(v.x):
			nunca += 1
			continue
		s += v
	var n := a.size() - nunca
	if n == 0:
		return "nunca"
	return "no estudo %.1f (%d%% do planeta)%s" % [s.x / n, roundi(s.y / n * 100.0), " · nunca em %d de %d" % [nunca, a.size()] if nunca > 0 else ""]
