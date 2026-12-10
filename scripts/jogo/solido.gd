class_name Solido
## O corpo sólido de um modelo parado, feito das malhas dele (relatório §219): os lugares de estudo e a sonda morta
## dos destroços e dos marcos "nave" não tinham colisão, e a sonda entrava neles. Um StaticBody3D na camada 1 (a do
## `_esbarrar` da `Pilotagem`, dos tiros e da câmera), filho de `raiz`, com as formas no espaço dela.
##
## - `exato`: uma forma só com os triângulos de todas as malhas (ConcavePolygonShape3D, dos dois lados). Para os
##   modelos dos lugares, que são leves (até uns 14 mil triângulos) e têm vão, arco e reentrância.
## - `caixas`: a caixa de cada malha (os oito cantos, já no lugar, como forma convexa). Para a sonda morta (68 mil
##   triângulos em uma centena de peças, quase todas compridas e retas). A casca convexa de verdade
##   (`create_convex_shape`) custava 0,7 s por sonda morta.
##
## Ficam de fora as malhas escondidas, as de `pular` (e tudo embaixo delas) e as superfícies com o material `sumido`
## (as bolas do vapor dos lugares, trocadas pelas partículas).


static func exato(raiz: Node3D, pular: Array[Node] = [], sumido: Material = null) -> StaticBody3D:
	var faces := PackedVector3Array()
	for mi in _malhas(raiz, pular):
		var rel := _relativo(mi, raiz)
		var m := mi.mesh
		var tudo := true
		if sumido:
			for s in m.get_surface_count():
				if mi.get_surface_override_material(s) == sumido:
					tudo = false
		if tudo:
			faces.append_array(rel * m.get_faces())
			continue
		var so := ArrayMesh.new()  # (as superfícies que contam, e o get_faces faz a conta em C++)
		for s in m.get_surface_count():
			if mi.get_surface_override_material(s) != sumido and m.surface_get_primitive_type(s) == Mesh.PRIMITIVE_TRIANGLES:
				so.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(s))
		if so.get_surface_count() > 0:
			faces.append_array(rel * so.get_faces())
	if faces.is_empty():
		return null
	var forma := ConcavePolygonShape3D.new()
	forma.backface_collision = true
	forma.set_faces(faces)
	var corpo := _corpo(raiz)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	return corpo


static func caixas(raiz: Node3D, pular: Array[Node] = []) -> StaticBody3D:
	var corpo: StaticBody3D = null
	for mi in _malhas(raiz, pular):
		var b := mi.mesh.get_aabb()
		if b.size.x < 0.02 and b.size.y < 0.02 and b.size.z < 0.02:
			continue
		b = b.grow(0.03)  # (as chapas finas: uma caixa chata vira uma casca sem volume)
		var cantos := PackedVector3Array()
		for k in 8:
			cantos.append(b.get_endpoint(k))
		var forma := ConvexPolygonShape3D.new()
		forma.points = _relativo(mi, raiz) * cantos  # (os pontos já no lugar: escala torta não vai para a forma)
		if corpo == null:
			corpo = _corpo(raiz)
		var cs := CollisionShape3D.new()
		cs.shape = forma
		corpo.add_child(cs)
	return corpo


static func _corpo(raiz: Node3D) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.name = "Solido"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	raiz.add_child(corpo)
	return corpo


## As malhas à mostra embaixo de `raiz`, menos as de `pular` e as que estão embaixo delas.
static func _malhas(raiz: Node3D, pular: Array[Node]) -> Array[MeshInstance3D]:
	var r: Array[MeshInstance3D] = []
	var pilha: Array[Node] = [raiz]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		if n != raiz and (pular.has(n) or (n is Node3D and not (n as Node3D).visible)):
			continue
		var mi := n as MeshInstance3D
		if mi and mi.mesh:
			r.append(mi)
		for f in n.get_children():
			pilha.append(f)
	return r


## A posição de `n` no espaço de `raiz`, subindo pelos pais (vale também fora da árvore).
static func _relativo(n: Node3D, raiz: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != raiz:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf
