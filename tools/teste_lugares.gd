extends SceneTree
## Os lugares de estudo de cada planeta (relatório §194): `godot --headless --path . -s tools/teste_lugares.gd`. Para
## cada bioma e 25 sementes, confere que saem os lugares das `Mundo.FAIXAS`, todos até `Mundo.LUGARES_ATE`; as seis
## perguntas (a difícil do bioma no mais longe); os dois marcos a mais de `MARCO_DE` m e a `MARCOS_LONGE` m um do
## outro; os achados, um de cada tipo; e que nenhum par fica perto demais. Mede a distância de cada lugar ao vizinho
## mais perto. "LUGARES OK" ou a lista do que falhou.

const SEMENTES := 25
const PERTO_MIN := 60.0  # m: dois lugares nunca tão perto


func _initialize() -> void:
	var falhas: Array[String] = []
	var total := 0
	for f: Array in Mundo.FAIXAS:
		total += int(f[0])
	var vizinhos: Array[float] = []
	var longe := 0.0
	for bioma in Mundo.BIOMAS:
		for k in SEMENTES:
			var m := Mundo.novo(1000 + k * 37, bioma)
			var b := m.bioma_lugares()
			var nome := "%s %d" % [bioma, m.semente]
			if m.lugares.size() != total:
				falhas.append("%s: %d lugares (%d esperados)" % [nome, m.lugares.size(), total])
			var perguntas := {}
			var marcos: Array[Vector2] = []
			var achados := {}
			var mais_longe := -1.0
			var tipo_longe := ""
			for i in m.lugares.size():
				var l: Array = m.lugares[i]
				var p := Vector2(l[0], l[1])
				var d := p.length()
				longe = maxf(longe, d)
				if d > Mundo.LUGARES_ATE + 0.01:
					falhas.append("%s: um lugar a %.0f m" % [nome, d])
				if d > mais_longe:
					mais_longe = d
					tipo_longe = String(l[2])
				match String(l[4]):
					"pergunta":
						perguntas[String(l[2])] = true
					"marco":
						marcos.append(p)
						if d < Mundo.MARCO_DE:
							falhas.append("%s: o marco %s a %.0f m" % [nome, l[2], d])
					_:
						if achados.has(String(l[2])):
							falhas.append("%s: dois achados %s" % [nome, l[2]])
						achados[String(l[2])] = true
				var viz := INF
				for j in m.lugares.size():
					if j != i:
						viz = minf(viz, p.distance_to(Vector2(m.lugares[j][0], m.lugares[j][1])))
				vizinhos.append(viz)
				if viz < PERTO_MIN:
					falhas.append("%s: dois lugares a %.0f m" % [nome, viz])
			if perguntas.size() != Mundo.PERGUNTAS.size():
				falhas.append("%s: %d perguntas" % [nome, perguntas.size()])
			if tipo_longe != String(Mundo.DIFICIL[b]):
				falhas.append("%s: o mais longe é %s, não a difícil" % [nome, tipo_longe])
			if marcos.size() != 2:
				falhas.append("%s: %d marcos" % [nome, marcos.size()])
			elif marcos[0].distance_to(marcos[1]) < Mundo.MARCOS_LONGE:
				falhas.append("%s: os marcos a %.0f m um do outro" % [nome, marcos[0].distance_to(marcos[1])])
	vizinhos.sort()
	var soma := 0.0
	for v in vizinhos:
		soma += v
	if falhas.is_empty():
		print("LUGARES OK (%d planetas, %d lugares cada; o vizinho mais perto: mínimo %.0f m, mediana %.0f m, média %.0f m; o mais longe a %.0f m)" % [
			Mundo.BIOMAS.size() * SEMENTES, total, vizinhos[0], vizinhos[vizinhos.size() / 2], soma / vizinhos.size(), longe])
		quit(0)
	else:
		for f in falhas.slice(0, 25):
			print("  ", f)
		print("LUGARES FALHOU (%d)" % falhas.size())
		quit(1)
