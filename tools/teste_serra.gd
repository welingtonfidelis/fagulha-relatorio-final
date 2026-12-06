extends SceneTree
## A serra irregular (doc §124, a J1): `godot --headless --path . -s tools/teste_serra.gd`. Para cada bioma e 25
## sementes, confere que o pé da serra fica entre `Mundo.SERRA_MIN` e `SERRA_MAX`, que há de 3 a 5 vales e de 2 a
## 4 braços, que o pé da serra fica dentro do quadrado do Terrain3D (`Mundo.teto_serra`), que nenhum ponto do jogo
## (jazida, fissura, lugar, ninho) fica a menos de 40 m do pé da serra na direção dele, que os 24 lugares saem todos,
## e que o relevo de sempre (o das baterias) segue redondo. "SERRA OK" ou a lista do que falhou.

const SEMENTES := 25


func _initialize() -> void:
	var falhas: Array[String] = []
	var menor := INF
	var maior := 0.0
	var dentro := 0  # pontos que precisaram empurrar a serra para trás
	var nos_vales := 0  # lugares além do pé da serra redonda (no fundo de um vale)
	var area := 0.0  # a soma do chão de dentro da serra, em km²
	for bioma in Mundo.BIOMAS:
		for k in SEMENTES:
			var m := Mundo.novo(1000 + k * 37, bioma)
			if m.vales.size() < 3 or m.vales.size() > 5 or m.bracos.size() < 2 or m.bracos.size() > 4:
				falhas.append("%s %d: %d vales e %d braços" % [bioma, m.semente, m.vales.size(), m.bracos.size()])
			for i in Mundo.DIRECOES:
				var a := i * TAU / Mundo.DIRECOES
				var r := m.raio_serra(cos(a), sin(a))
				area += 0.5 * r * r * TAU / Mundo.DIRECOES / 1e6
				menor = minf(menor, r)
				maior = maxf(maior, r)
				if r < Mundo.SERRA_MIN - 0.01 or r > Mundo.teto_serra(a) + 0.01:
					falhas.append("%s %d: o pé da serra a %.0f m no ângulo %.1f" % [bioma, m.semente, r, rad_to_deg(a)])
					break
			if m.lugares.size() != 24:
				falhas.append("%s %d: %d lugares" % [bioma, m.semente, m.lugares.size()])
			for l: Array in m.lugares:
				if Vector2(l[0], l[1]).length() > Mundo.SERRA_R + Mundo.SERRA_VAR:
					nos_vales += 1
			for p in m.pontos():
				var d := p.length()
				if d < 1.0:
					continue
				var r := m.raio_serra(p.x, p.y)
				if r < d + 40.0:
					falhas.append("%s %d: o ponto (%.0f, %.0f) a %.0f m do módulo e a serra a %.0f m" % [bioma, m.semente, p.x, p.y, d, r])
				elif r < d + Mundo.PONTO_FOLGA + 1.0:
					dentro += 1
	var p := Mundo.padrao()
	var area_padrao := 0.0
	for i in Mundo.DIRECOES:
		var a := i * TAU / Mundo.DIRECOES
		var r := p.raio_serra(cos(a), sin(a))
		area_padrao += 0.5 * r * r * TAU / Mundo.DIRECOES / 1e6
		if absf(r - Mundo.SERRA_R) > Mundo.SERRA_VAR + 0.01:
			falhas.append("o relevo de sempre deixou de ser redondo: %.0f m no ângulo %.1f" % [r, rad_to_deg(a)])
			break
	if falhas.is_empty():
		print("SERRA OK (%d planetas; o pé da serra de %.0f a %.0f m; %d pontos seguraram um braço; %d lugares no fundo de um vale; o chão de dentro com %.2f km² em média, e %.2f km² no relevo de sempre)" % [
			Mundo.BIOMAS.size() * SEMENTES, menor, maior, dentro, nos_vales, area / (Mundo.BIOMAS.size() * SEMENTES), area_padrao])
		quit(0)
	else:
		for f in falhas.slice(0, 20):
			print("  ", f)
		print("SERRA FALHOU (%d)" % falhas.size())
		quit(1)
