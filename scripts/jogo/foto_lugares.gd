class_name FotoLugares
extends Node
## Fotos dos lugares de pesquisa (doc §51): `godot --path . -- --foto-base --lugares`. Cada tipo de perto (com o
## robô a uns 13 m, e por isso a faixa do farol apagada), um lugar a 60 m e um a 15 m por trás do robô, os faróis
## vistos da base e do alto, e um de uns 900 m. Salva tools/capturas/lugares_<n>_<nome>.png e lugares_folha.png.

const TIPOS := ["sonda", "ossada", "cristal", "ninho", "pedra", "resina"]

var j: Jogo
var cam: Camera3D
var _n := 0
var _fotos: Array[String] = []


func fotografar(jogo: Jogo, camera: Camera3D) -> void:
	j = jogo
	cam = camera
	var mc := j.base.modulo.centro()
	var lugares: Array[Dictionary] = j.planeta.lugares
	print("LUGARES: %d no mapa" % lugares.size())
	for tipo: String in TIPOS:
		var l := _primeiro(tipo)
		if l.is_empty():
			print("  sem %s neste planeta" % tipo)
			continue
		var p: Vector3 = l["pos"]
		# de três quartos pela frente do modelo (a pedra tem os sinais na frente), com o robô a 13 m
		var frente := ((l["visual"] as Node3D).global_basis.z * Vector3(1, 0, 1)).normalized()
		var lado := frente.cross(Vector3.UP)
		_robo(p + frente * 12.0 - lado * 5.0)
		var dist := 10.5 if tipo != "ossada" and tipo != "sonda" else 13.5
		var de := p + frente * dist * 0.8 + lado * dist * 0.6 + Vector3(0, 4.5, 0)
		print("  %s: %s, %d dados, a %d m da base" % [tipo, l["nome"], int(l["dados"]), roundi(Vector2(p.x - mc.x, p.z - mc.z).length())])
		await _vista(tipo, de, p + Vector3(0, 1.6, 0))
	# um lugar a 60 m: a faixa e a marca inteiras
	var l0 := _mais_perto_da_base()
	var p0: Vector3 = l0["pos"]
	var rumo := Vector3(mc.x - p0.x, 0.0, mc.z - p0.z).normalized()
	_robo(p0 + rumo * 58.0)
	await _vista("a_60m", p0 + rumo * 64.0 + Vector3(0, 4.0, 0), p0 + Vector3(0, 14.0, 0))
	# a 15 m, por trás do robô: a faixa sumiu, a marca fraca em cima
	_robo(p0 + rumo * 15.0)
	await _vista("a_15m", p0 + rumo * 21.0 + rumo.cross(Vector3.UP) * 2.0 + Vector3(0, 3.2, 0), p0 + Vector3(0, 3.0, 0))
	# da porta do módulo, olhando para fora, em dois rumos
	_robo(mc + Vector3(0, 0, 9))
	for k in 2:
		var a := _rumo_com_mais(k)
		await _vista("da_base_%d" % (k + 1), mc + Vector3(0, 9.0, 0), mc + Vector3(sin(a), 0.0, cos(a)) * 300.0 + Vector3(0, 30, 0))
	await _vista("do_alto", mc + Vector3(0, 260, 380), mc + Vector3(0, 0, -150))
	# de longe: do outro lado da base, a uns 900 m de um lugar longe
	var lf := _mais_longe_da_base()
	var pf: Vector3 = lf["pos"]
	var volta := Vector3(mc.x - pf.x, 0.0, mc.z - pf.z).normalized()
	var de_longe := pf + volta * 900.0
	var ninhos: Array = TerrenoTeste.mundo().ninhos
	for k in 9:  # longe dos ninhos (a planta tem 22 m e tamparia a vista)
		var tenta := pf + volta.rotated(Vector3.UP, (k - 4) * 0.06) * 900.0
		var livre := true
		for n in ninhos:
			if Vector2(tenta.x, tenta.z).distance_to(n["pos"]) < 45.0:
				livre = false
		if livre:
			de_longe = tenta
			break
	_robo(de_longe)
	print("  de longe: %s a %d m" % [lf["nome"], roundi(Vector2(de_longe.x - pf.x, de_longe.z - pf.z).length())])
	await _vista("longe_900m", de_longe + volta * 8.0 + Vector3(0, 6.0, 0), pf + Vector3(0, 40.0, 0))
	_folha()
	print("FOTO LUGARES OK (%d fotos)" % _n)


func _primeiro(tipo: String) -> Dictionary:
	var mc := j.base.modulo.centro()
	var melhor := {}
	var md := INF
	for l in j.planeta.lugares:
		if String(l["tipo"]) != tipo:
			continue
		var d := Vector2((l["pos"] as Vector3).x - mc.x, (l["pos"] as Vector3).z - mc.z).length()
		if d < md:
			md = d
			melhor = l
	return melhor


func _mais_perto_da_base() -> Dictionary:
	return j.planeta.mais_perto(j.base.modulo.centro(), [] as Array[int])


func _mais_longe_da_base() -> Dictionary:
	var mc := j.base.modulo.centro()
	var melhor := {}
	var md := -1.0
	for l in j.planeta.lugares:
		var d := Vector2((l["pos"] as Vector3).x - mc.x, (l["pos"] as Vector3).z - mc.z).length()
		if d > md and d < 700.0:
			md = d
			melhor = l
	return melhor if not melhor.is_empty() else j.planeta.lugares[0]


## O rumo (ângulo em volta do módulo) com mais lugares num leque de 60°; o segundo, longe do primeiro.
func _rumo_com_mais(qual: int) -> float:
	var mc := j.base.modulo.centro()
	var melhor := 0.0
	var mais := -1
	var primeiro := -100.0
	if qual == 1:
		primeiro = _rumo_com_mais(0)
	for k in 36:
		var a := k * TAU / 36.0
		if absf(wrapf(a - primeiro, -PI, PI)) < PI * 0.5:
			continue
		var n := 0
		for l in j.planeta.lugares:
			var b := atan2((l["pos"] as Vector3).x - mc.x, (l["pos"] as Vector3).z - mc.z)
			if absf(wrapf(b - a, -PI, PI)) < PI / 6.0:
				n += 1
		if n > mais:
			mais = n
			melhor = a
	return melhor


func _robo(onde: Vector3) -> void:
	onde.y = TerrenoTeste.altura(onde.x, onde.z) + 0.3
	j.armadura.teleportar(onde, Armadura.Estado.CHAO)


func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	_n += 1
	de.y = maxf(de.y, TerrenoTeste.altura(de.x, de.z) + 1.0)
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _segundos(1.2)
	var caminho := await j.foto("lugares_%d_%s" % [_n, nome])
	if caminho != "":
		_fotos.append(caminho)


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _folha() -> void:
	if _fotos.is_empty():
		return
	var larg := 640
	var imgs: Array[Image] = []
	for f in _fotos:
		var img := Image.load_from_file(f)
		if img == null:
			return
		img.resize(larg, int(img.get_height() * float(larg) / img.get_width()), Image.INTERPOLATE_LANCZOS)
		imgs.append(img)
	var alt := imgs[0].get_height()
	var linhas := (imgs.size() + 2) / 3
	var folha := Image.create(larg * 3, alt * linhas, false, imgs[0].get_format())
	folha.fill(Color(0.08, 0.08, 0.09))
	for k in imgs.size():
		folha.blit_rect(imgs[k], Rect2i(Vector2i.ZERO, imgs[k].get_size()), Vector2i((k % 3) * larg, (k / 3) * alt))
	var caminho := _fotos[0].get_base_dir().path_join("lugares_folha.png")
	folha.save_png(caminho)
	print("FOLHA %s" % caminho)
