extends SceneTree
## A peça que cresce (doc §88, a C5): `godot --headless --path . -s tools/teste_cabe.gd`. Solta mais bichos de uma
## espécie do que o CABE dela (900 corredores para 400, 60 matrizes para 16), mata as matrizes, e confere que todos
## saem no desenho, vivos e carcaças, sem nada cortado. Imprime "CABE OK" ou o que falhou.

const CORREDOR := 0
const MATRIZ := 9
var _falhas: Array[String] = []


func _initialize() -> void:
	var no := EnxameNo.new()
	root.add_child(no)
	if not no.montar(Vector2(-150, -150), 2.0, 150, 150, func(_x: float, _z: float) -> float: return 0.0):
		print("CABE FALHOU: o enxame não montou")
		quit(1)
		return
	var sim: Object = no.sim
	sim.soltar(900, Vector3(-40, 0, -40), 30.0, CORREDOR)
	sim.soltar(60, Vector3(60, 0, 60), 20.0, MATRIZ)
	await _quadros(30)
	_conferir(sim, CORREDOR, "torax", 1)
	_conferir(sim, CORREDOR, "coxa_0", 2)
	_conferir(sim, MATRIZ, "torax", 1)
	var vivas: int = sim.vivos_especie(MATRIZ)
	sim.area(Vector3(60, 0, 60), 40.0, 1e6)
	await _quadros(10)
	var carcacas: int = sim.desenhados_peca(MATRIZ, "carcaca")
	_ok(carcacas >= vivas, "%d matrizes mortas e %d carcaças desenhadas" % [vivas, carcacas])
	_ok(sim.capacidade_peca(MATRIZ, "carcaca") > EnxameNo.CABE[MATRIZ] * 3, "a carcaça da matriz não cresceu")
	var cortes: int = sim.tirar_cortes()
	_ok(cortes == 0, "%d cópias cortadas" % cortes)
	print("CABE: %d corredores (cabem %d), %d matrizes (cabem %d), %d carcaças de matriz" % [
		sim.desenhados_peca(CORREDOR, "torax"), sim.capacidade_peca(CORREDOR, "torax"), vivas,
		sim.capacidade_peca(MATRIZ, "torax"), carcacas])
	if _falhas.is_empty():
		print("CABE OK")
	else:
		for f in _falhas:
			print("CABE FALHOU: " + f)
	quit(0 if _falhas.is_empty() else 1)


func _conferir(sim: Object, esp: int, peca: String, por: int) -> void:
	var vivos: int = sim.vivos_especie(esp)
	var feitos: int = sim.desenhados_peca(esp, peca)
	_ok(vivos > EnxameNo.CABE[esp], "a espécie %d só tem %d vivos (o CABE é %d)" % [esp, vivos, EnxameNo.CABE[esp]])
	_ok(feitos == vivos * por, "espécie %d, peça %s: %d vivos e %d cópias desenhadas" % [esp, peca, vivos, feitos])


func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
