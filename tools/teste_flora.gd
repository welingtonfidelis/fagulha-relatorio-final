extends SceneTree
## O sorteio guardado da flora (doc §87): `godot --headless --path . -s tools/teste_flora.gd`. Em cada bioma, monta a
## flora da descida (só o desenho, que guarda o sorteio), a do jogo com o sorteio guardado e outra do jogo sorteando
## de novo; as duas do jogo têm de sair iguais (as cópias e as colunas de colisão). Imprime "FLORA OK" ou o que
## mudou.

var _erros: Array[String] = []


func _initialize() -> void:
	for bioma: String in Mundo.BIOMAS:
		var m := Mundo.novo(424242, bioma)
		var descida := _flora(m, true)
		var guardada := _flora(m, false)
		var nova := _flora(m, false)  # o jogo apagou o sorteio guardado: esta sorteia tudo de novo
		_comparar(bioma, guardada, nova)
		_ok(descida.instancias == nova.instancias, "%s: a descida tem %d cópias e o jogo %d" % [bioma, descida.instancias, nova.instancias])
		print("FLORA %s: %d cópias, %d colunas" % [bioma, nova.instancias, nova.get_node("Colisao").get_child_count()])
		for f in [descida, guardada, nova]:
			f.free()
	if _erros.is_empty():
		print("FLORA OK")
	else:
		for e in _erros:
			print("FLORA FALHOU: " + e)
	quit(0 if _erros.is_empty() else 1)


func _flora(m: Mundo, so_desenho: bool) -> Flora:
	var f := Flora.new()
	f.so_desenho = so_desenho
	f.montar(m, null)
	return f


func _comparar(bioma: String, a: Flora, b: Flora) -> void:
	_ok(a.instancias == b.instancias, "%s: %d cópias com o sorteio guardado e %d sorteando de novo" % [bioma, a.instancias, b.instancias])
	var ma := a.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	var mb := b.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	_ok(ma.size() == mb.size(), "%s: %d blocos e %d blocos" % [bioma, ma.size(), mb.size()])
	for k in mini(ma.size(), mb.size()):
		var x: MultiMesh = ma[k].multimesh
		var y: MultiMesh = mb[k].multimesh
		if x.instance_count != y.instance_count:
			_ok(false, "%s: o bloco %d tem %d e %d cópias" % [bioma, k, x.instance_count, y.instance_count])
			continue
		for i in x.instance_count:
			if not x.get_instance_transform(i).is_equal_approx(y.get_instance_transform(i)):
				_ok(false, "%s: a cópia %d do bloco %d mudou de lugar" % [bioma, i, k])
				break
		_ok(x.mesh.get_aabb().is_equal_approx(y.mesh.get_aabb()), "%s: a malha do bloco %d mudou" % [bioma, k])
	var ca := a.get_node("Colisao").get_children()
	var cb := b.get_node("Colisao").get_children()
	_ok(ca.size() == cb.size(), "%s: %d colunas e %d colunas" % [bioma, ca.size(), cb.size()])
	for k in mini(ca.size(), cb.size()):
		var p: CollisionShape3D = ca[k]
		var q: CollisionShape3D = cb[k]
		var rp := (p.shape as CylinderShape3D).radius
		var rq := (q.shape as CylinderShape3D).radius
		if not p.position.is_equal_approx(q.position) or not is_equal_approx(rp, rq):
			_ok(false, "%s: a coluna %d mudou" % [bioma, k])
			break


func _ok(cond: bool, erro: String) -> void:
	if not cond:
		_erros.append(erro)
