extends SceneTree
## As rampas dos planetas (relatório §271, a escalada): `godot --headless --path . -s tools/rampas.gd`. Para cada bioma
## e `SEMENTES` sementes, mede a inclinação do chão (`Mundo.altura`, diferenças de `PASSO` m) numa grade de `GRADE` m até
## `Mundo.SERRA_MIN` (a borda), e conta quanto da área está em cada faixa (de 10 em 10° a partir de 20°).

const SEMENTES := 6
const GRADE := 6.0
const PASSO := 1.5
const FAIXAS := [20.0, 30.0, 40.0, 50.0, 60.0]


func _initialize() -> void:
	for bioma in Mundo.BIOMAS:
		var conta: Array[int] = []
		conta.resize(FAIXAS.size() + 1)
		var total := 0
		var maior := 0.0
		for s in SEMENTES:
			var m := Mundo.novo(3000 + s * 71, bioma)
			var r := Mundo.SERRA_MIN - 20.0  # dentro da serra (a serra é a borda do mapa)
			var x := -r
			while x <= r:
				var z := -r
				while z <= r:
					if Vector2(x, z).length() <= r:
						var dx := (m.altura(x + PASSO, z) - m.altura(x - PASSO, z)) / (2.0 * PASSO)
						var dz := (m.altura(x, z + PASSO) - m.altura(x, z - PASSO)) / (2.0 * PASSO)
						var ang := rad_to_deg(atan(Vector2(dx, dz).length()))
						maior = maxf(maior, ang)
						var k := 0
						while k < FAIXAS.size() and ang >= FAIXAS[k]:
							k += 1
						conta[k] += 1
						total += 1
					z += GRADE
				x += GRADE
		var txt := ""
		for k in conta.size():
			var de := "0" if k == 0 else "%d" % int(FAIXAS[k - 1])
			var ate := "%d°" % int(FAIXAS[k]) if k < FAIXAS.size() else "+"
			txt += "%s–%s: %.2f%%  " % [de, ate, 100.0 * conta[k] / total]
		print("RAMPAS %s: %s (a mais íngreme: %d°)" % [bioma, txt, roundi(maior)])
	quit(0)
