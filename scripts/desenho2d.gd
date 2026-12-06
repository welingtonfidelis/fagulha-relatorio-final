class_name Desenho2D
extends RefCounted
## Os polígonos da tela (doc §88, a C2): uma função só para os que o HUD, o drone, a fábrica e a roda das armas
## desenham. Recusa os sem área (a seta de direção zero, os pontos todos juntos, um número infinito), que davam
## "Invalid polygon" no log; triângulo e quadrilátero vão direto, sem triangular; os maiores, só se a triangulação
## der certo.

const AREA_MIN := 0.02  # o dobro da área, em pixels quadrados: menos que isso não aparece


static func poligono(ci: CanvasItem, pts: PackedVector2Array, cor: Color) -> void:
	var n := pts.size()
	if n < 3 or cor.a <= 0.0:
		return
	var area := 0.0
	for i in n:
		var a := pts[i]
		if not a.is_finite():
			return
		var b := pts[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	if absf(area) < AREA_MIN:
		return
	if n <= 4:
		ci.draw_primitive(pts, PackedColorArray([cor]), PackedVector2Array())
	elif not Geometry2D.triangulate_polygon(pts).is_empty():
		ci.draw_colored_polygon(pts, cor)
