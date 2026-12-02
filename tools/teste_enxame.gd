extends SceneTree
## Bateria do enxame da Etapa 1 (doc §26), sem janela:
##   godot --headless --path . -s tools/teste_enxame.gd
## Confere, num chão plano: o muro mordido e derrubado, o saltador pulando o muro, o bote que gruda no robô e a
## sacudida da esquiva, o zumbidor caçando o robô no ar e o recuo da horda. Imprime "ENXAME OK" ou o que falhou.

var _falhas: Array[String] = []


func _initialize() -> void:
	if not ClassDB.class_exists("Enxame"):
		print("FALHOU: a extensão Enxame não carregou")
		quit(1)
		return
	_muro()
	_bote()
	_zumbidor()
	_recuo()
	if _falhas.is_empty():
		print("ENXAME OK")
		quit(0)
	else:
		for f in _falhas:
			print("FALHOU: " + f)
		quit(1)


func _novo() -> Object:
	var e: Object = ClassDB.instantiate("Enxame")
	e.configurar(4000, 500, 2000)
	var alt := PackedFloat32Array()
	alt.resize(128 * 128)
	e.definir_chao(-128.0, -128.0, 2.0, 128, 128, alt)
	e.definir_alvos(PackedVector3Array([Vector3.ZERO]))
	return e


func _conferir(ok: bool, o_que: String) -> void:
	print("  %s %s" % ["ok   " if ok else "ERRO ", o_que])
	if not ok:
		_falhas.append(o_que)


func _rodar(e: Object, segundos: float) -> void:
	for i in int(segundos / 0.05):
		e.passo(0.05)


## Um quadrado de muro de 20 m em volta do módulo: o enxame morde, derruba um trecho e chega ao módulo; os
## saltadores pulam o muro com a pilha alta.
func _muro() -> void:
	print("muro")
	var e := _novo()
	var modulo: int = e.estrutura(-4, -4, 4, 4, 3000.0, 1)
	var muros: Array[int] = []
	for k in 10:
		var x := -20.0 + k * 4.0
		muros.append(e.estrutura(x, -22, x + 4, -20, 200.0, 0))  # o lado norte, em trechos de 4 m
		muros.append(e.estrutura(x, 20, x + 4, 22, 2000.0, 0))
		muros.append(e.estrutura(-22, x, -20, x + 4, 2000.0, 0))
		muros.append(e.estrutura(20, x, 22, x + 4, 2000.0, 0))
	e.soltar(500, Vector3(0, 0, -90), 10.0, 0)
	e.soltar(80, Vector3(0, 0, -90), 10.0, 1)
	var saltos := 0
	var caidos := 0
	for i in 1800:  # 90 s
		e.passo(0.05)
		saltos += int(e.tirar_saltos_muro())
		caidos += (e.estruturas_caidas() as PackedInt32Array).size()
	var norte_ferido := false
	for k in 10:
		if e.vida_estrutura(muros[k * 4]) < 200.0:
			norte_ferido = true
	_conferir(norte_ferido, "o lado fraco (norte) do muro foi mordido")
	_conferir(caidos > 0, "um trecho do muro caiu (%d)" % caidos)
	_conferir(saltos > 0, "saltadores pularam o muro (%d)" % saltos)
	_conferir(e.vida_estrutura(modulo) < 3000.0, "o módulo foi mordido (vida %.0f)" % e.vida_estrutura(modulo))


## O robô parado no chão com saltadores perto: eles dão o bote e grudam; a esquiva sacode.
func _bote() -> void:
	print("bote")
	var e := _novo()
	e.definir_raio_robo(0.45)
	var robo := Vector3(40, 0, 40)
	e.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([0]))
	e.soltar(20, robo + Vector3(0, 0, 14), 3.0, 1)
	var grudados := 0
	for i in 80:  # 4 s
		e.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([0]))
		e.passo(0.05)
		grudados = maxi(grudados, int(e.presos(0)))
	_conferir(grudados > 0 and grudados <= 6, "saltadores grudaram no robô (%d, máximo 6)" % grudados)
	var dano: PackedFloat32Array = e.tirar_dano_presas()
	_conferir(dano.size() == 1 and dano[0] > 0.0, "os grudados morderam (%.1f)" % (dano[0] if dano.size() > 0 else 0.0))
	# o tiro não acerta quem está grudado
	var no_tiro: Vector3 = e.primeiro(robo + Vector3(-3, 0.6, 0), robo + Vector3(3, 0.6, 0), 0.4)
	var s: int = e.sacudir(0, 8.0, 0.2)
	_conferir(s > 0, "a esquiva sacudiu %d" % s)
	e.passo(0.05)
	_conferir(int(e.presos(0)) == 0, "ninguém ficou grudado depois da sacudida")
	_conferir(not no_tiro.is_finite() or no_tiro.distance_to(robo) > 0.5, "o tiro passa por quem está grudado")


## O robô voando a 20 m: os zumbidores sobem até ele e mordem; os corredores ficam embaixo sem morder.
func _zumbidor() -> void:
	print("zumbidor")
	var e := _novo()
	var robo := Vector3(-30, 20, 30)
	e.soltar(40, Vector3(-30, 0, -40), 6.0, 2)
	e.soltar(40, Vector3(-30, 0, 20), 4.0, 0)
	var dano := 0.0
	for i in 400:  # 20 s
		e.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([1]))
		e.passo(0.05)
		var d: PackedFloat32Array = e.tirar_dano_presas()
		dano += d[0]
	var alto := 0
	for k in e.perto(robo, 4.0, 200):
		if (e.posicao(k) as Vector3).y > 15.0:
			alto += 1
	_conferir(alto > 10, "zumbidores subiram até o robô (%d a mais de 15 m)" % alto)
	_conferir(dano > 0.0 and dano < 400.0, "só os zumbidores morderam no ar (dano %.1f)" % dano)


## A horda desiste: todos voltam para a borda e somem, sem carcaça.
func _recuo() -> void:
	print("recuo")
	var e := _novo()
	e.soltar(300, Vector3(0, 0, -30), 8.0, 0)
	e.soltar(30, Vector3(0, 0, -30), 8.0, 2)
	_rodar(e, 2.0)
	var mortos: int = e.mortos()
	e.recuar(Vector3(0, 0, -120))
	_rodar(e, 45.0)
	_conferir(int(e.vivos()) == 0, "todos recuaram e sumiram (vivos %d)" % e.vivos())
	_conferir(int(e.mortos()) == mortos, "recuar não conta como morte")
