class_name TesteCaca
extends Node
## A bateria dos caçadores (doc §73, `--teste-caca`, sem janela):
## - os alvos de caça: o posto longe e o extrator dele são um grupo de barulho 2; o extrator dentro da base fica fora;
## - a horda se divide: a parte dos caçadores (25% com barulho 2) sai com o campo de caça dela;
## - os caçadores vão ao posto, param fora do alcance das torres, investem e derrubam o posto e o extrator;
## - sem alvo, o campo apaga e eles vêm para a base.
## As ondas da base saem da conta depois da divisão: o teste olha só os caçadores.
## No fim: "CACA OK" (código 0) ou a lista do que falhou (código 1).
## `fotografar` (`--foto-caca`, com janela): os caçadores esperando e atacando o posto, e a tela com o aviso:
## tools/capturas/caca_<n>_<nome>.png.

const ACELERA := 4.0

var j: Jogo
var cam: Camera3D
var _falhas: Array[String] = []
var _n := 0
var _estados: Array[int] = []


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
		_diz("  FALHOU: " + falha)


## No stderr (sai na hora; o stdout só sai no fim) e no stdout.
func _diz(t: String) -> void:
	print(t)
	printerr(t)


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


## Espera (em segundos de jogo) até `cond` dar certo ou passar `limite`. Devolve o tempo que levou (INF se não deu).
func _ate(cond: Callable, limite: float) -> float:
	var t := 0.0
	while t < limite:
		if cond.call():
			return t
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return INF


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _ao_mudar_caca(e: int, alvo: String) -> void:
	_estados.append(e)
	_diz("    (caçadores: %s, %s)" % [["saíram", "pararam", "investem", "derrubaram o alvo"][e], alvo])


## O canto de um posto perto da jazida `jz`, do lado do módulo, com a jazida dentro da rede dele. (-1, -1) se não achou.
func _lugar_do_posto(jz: Dictionary) -> Vector2i:
	var b := j.base
	var p: Vector3 = jz["pos"]
	var u := -Vector3(p.x, 0, p.z).normalized()
	var lado := Vector3(-u.z, 0, u.x)
	for d in range(10, 26, 2):
		for s in [0, 2, -2, 4, -4, 6, -6, 8, -8]:
			var c: Vector3 = p + u * float(d) + lado * float(s)
			var c0 := b.cel(c) - Vector2i(1, 1)
			if b.cabe("posto", c0, Vector2i(3, 3)) == "" and _plano(b.meio(c0, Vector2i(3, 3)), p) < Num.PREDIOS["posto"]["rede"] - 4.0:
				return c0
	return Vector2i(-1, -1)


## O posto na jazida de fora mais perto de um ninho, com o extrator dela, e um extrator dentro da base. {} se não deu.
func _montar() -> Dictionary:
	var b := j.base
	var pa := j.partida
	pa.metal = 100000
	pa.biomassa = 500
	pa.tempo = 99999.0
	pa.pesquisa.abertos.append("posto")
	var alvo := {}
	var melhor := INF
	for jz in b.jazidas:
		if int(jz["max"]) != Num.JAZIDA_LONGE:
			continue
		var kn := pa.ninho_perto(jz["pos"])
		var d := _plano(pa.ninhos.pos(kn), jz["pos"]) if kn >= 0 else 0.0
		if d < melhor and _lugar_do_posto(jz).x >= 0:
			melhor = d
			alvo = jz
	_ok(not alvo.is_empty(), "não achou lugar para o posto no anel de fora")
	if alvo.is_empty():
		return {}
	var posto := b.colocar("posto", _lugar_do_posto(alvo), Vector2i(3, 3))
	_ok(posto != null, "o posto não entrou")
	if posto == null:
		return {}
	posto.avancar(10000.0)
	await _segundos(0.3)
	var ext := b.colocar("extrator", alvo["cel"], Vector2i(2, 2))
	_ok(ext != null, "o extrator longe não entrou: \"%s\"" % b.cabe("extrator", alvo["cel"], Vector2i(2, 2)))
	if ext == null:
		return {}
	ext.avancar(10000.0)
	var jp := b.jazida_perto(Vector3(28, 0, -22), 6.0)
	var perto: Predio = b.colocar("extrator", jp["cel"], Vector2i(2, 2)) if not jp.is_empty() else null
	if perto:
		perto.avancar(10000.0)
	await _segundos(0.5)
	return {"posto": posto, "ext": ext, "perto": perto}


## O prédio caiu (ou já saiu da cena)?
static func _caiu(p) -> bool:
	return not is_instance_valid(p) or (p as Predio).caido


static func _vidas(ps: Array) -> String:
	var r: Array[String] = []
	for p in ps:
		r.append("caído" if _caiu(p) else "%.0f de %.0f" % [(p as Predio).vida, (p as Predio).vida_max])
	return ", ".join(r)


## A distância média dos insetos vivos ao ponto `p`.
func _dist_media(p: Vector3) -> float:
	var sim: Object = j.enxame.sim
	var ids: PackedInt32Array = sim.perto(p, 900.0, 2000)
	if ids.is_empty():
		return INF
	var soma := 0.0
	for i in ids:
		soma += _plano(sim.posicao(i), p)
	return soma / ids.size()


## Da sirene até os caçadores soltos, só com eles (as ondas da base saem): devolve o id da onda deles, ou -1.
func _horda_so_de_cacadores() -> int:
	var pa := j.partida
	var sim: Object = j.enxame.sim
	pa.caca_mudou.connect(_ao_mudar_caca)
	pa.ciclo = 5
	pa.rapido = true
	pa.antecipar()
	var t_aviso := await _ate(func() -> bool: return pa.fase == Partida.Fase.AVISO, 30.0)
	_ok(t_aviso < INF and not pa.caca.is_empty(), "a sirene não escolheu o alvo dos caçadores")
	if t_aviso < INF:
		_diz("  a sirene: o alvo é %s" % pa.nome_caca(pa.caca))
	var t_horda := await _ate(func() -> bool: return pa.fase == Partida.Fase.HORDA, 60.0)
	_ok(t_horda < INF, "a horda não começou")
	var cacas := pa._ondas.filter(func(o: Array) -> bool: return o.size() > 4)
	_ok(cacas.size() == 1, "a horda devia ter uma onda de caçadores, tem %d" % cacas.size())
	if cacas.is_empty():
		return -1
	var n_caca := 0
	for q in cacas[0][2]:
		n_caca += int(q)
	var esperado := roundi(pa.horda_total * Num.caca_parte(2.0))
	_ok(n_caca == esperado, "os caçadores são %d, deviam ser %d (25%% de %d)" % [n_caca, esperado, pa.horda_total])
	_diz("  a horda de %d: %d caçadores (%d%%) e %d onda(s) para a base" % [pa.horda_total, n_caca, roundi(100.0 * Num.caca_parte(2.0)), Num.ondas(pa.ciclo)])
	# só os caçadores daqui em diante
	pa._ondas = cacas
	pa._soltas.clear()
	sim.limpar()
	var t_sai := await _ate(func() -> bool: return _estados.has(0), 40.0)
	var id := -1
	for s: Array in pa._soltas:
		if s.size() > 3:
			id = int(s[0])
	_ok(t_sai < INF and id >= 0 and int(sim.onda_campo(id)) > 0, "os caçadores não saíram com o campo deles (onda %d, campo %d)" % [id, int(sim.onda_campo(id)) if id >= 0 else -1])
	return id


func rodar(jogo: Jogo) -> void:
	j = jogo
	var b := j.base
	var pa := j.partida
	var sim: Object = j.enxame.sim
	_diz("TESTE CACA")
	var m := await _montar()
	if m.is_empty():
		_fim()
		return
	var posto: Predio = m["posto"]
	var ext: Predio = m["ext"]

	# ---- os alvos de caça
	var gs := b.alvos_de_caca()
	_ok(gs.size() == 1, "devia haver um grupo para caçar, há %d" % gs.size())
	if gs.is_empty():
		_fim()
		return
	var g: Dictionary = gs[0]
	var nos: Array = g["predios"]
	_ok(is_equal_approx(float(g["ruido"]), 2.0) and nos.size() == 2 and nos.has(posto) and nos.has(ext) and g["nome"] == "o posto",
		"o grupo devia ser o posto e o extrator dele, com barulho 2: %s, barulho %.0f, %d prédios" % [g["nome"], float(g["ruido"]), nos.size()])
	_ok(m["perto"] == null or not nos.has(m["perto"]), "o extrator dentro da base entrou na caça")
	_diz("  o alvo: %s, a %d m do módulo, barulho %.0f, %d prédios, raio %.0f m; o extrator de perto ficou fora" % [pa.nome_caca(g), roundi(_plano(g["centro"], b.modulo.centro())), float(g["ruido"]), nos.size(), float(g["raio"])])
	_ok(is_equal_approx(Num.caca_parte(1.0), 0.2) and is_equal_approx(Num.caca_parte(2.0), 0.25) and is_equal_approx(Num.caca_parte(9.0), 0.4), "a parte dos caçadores pelo barulho mudou")

	# ---- a horda se divide, e os caçadores saem
	Engine.time_scale = ACELERA
	var id := await _horda_so_de_cacadores()
	if id < 0:
		_fim()
		return
	var kn := pa.ninho_perto(posto.centro())
	var de_onde := _plano(pa.ninhos.pos(kn), posto.centro()) if kn >= 0 else 0.0

	# ---- chegam ao posto e param fora do alcance das torres
	var raio := float(g["raio"])
	var t_param := await _ate(func() -> bool: return _estados.has(1), 300.0)
	_ok(t_param < INF, "os caçadores não pararam perto do posto")
	await _segundos(4.0)
	var perto_n := int(sim.contar(g["centro"], raio + Num.ESPERA_DIST + 15.0))
	var longe_base := int(sim.contar(b.modulo.centro(), 150.0))
	_ok(perto_n >= 3 and longe_base == 0, "parados: %d perto do posto e %d perto da base" % [perto_n, longe_base])
	_diz("  saíram do ninho a %d m do posto e pararam perto dele em %.0f s: %d a até %d m dele, nenhum na base" % [roundi(de_onde), t_param, perto_n, roundi(raio + Num.ESPERA_DIST + 15.0)])

	# ---- investem e derrubam o posto e o extrator
	var t_inv := await _ate(func() -> bool: return _estados.has(2), 120.0)
	_ok(t_inv < INF, "os caçadores não investiram")
	var os_dois := [posto, ext]  # num Array: a função de baixo não guarda o prédio que sai da cena
	var t_cai := await _ate(func() -> bool: return _caiu(os_dois[0]) and _caiu(os_dois[1]), 240.0)
	if t_cai == INF:
		_ok(false, "os caçadores não derrubaram o posto e o extrator (%s, %d vivos)" % [_vidas(os_dois), int(sim.vivos())])
	_diz("  investiram e derrubaram o posto e o extrator em %.0f s (%d caçadores vivos)" % [t_cai, int(sim.vivos())])
	# o alarme de prédio caído (doc §117, a I3): tocou, e não mais que um a cada 3 s
	var alarmes := int(Som.contagem.get("alarme_predio", 0))
	_ok(alarmes >= 1 and alarmes <= b.caidos, "%d prédios caíram e o alarme tocou %d vezes" % [b.caidos, alarmes])
	_diz("  o alarme de prédio caído tocou %d vezes para %d caídos" % [alarmes, b.caidos])

	# ---- sem alvo, vêm para a base
	var t3 := await _ate(func() -> bool: return _estados.has(3), 5.0)
	_ok(t3 < INF and int(sim.onda_campo(id)) == 0, "com o alvo no chão, o campo dos caçadores não apagou (campo %d)" % int(sim.onda_campo(id)))
	var d0 := _dist_media(b.modulo.centro())
	await _segundos(25.0)
	var d1 := _dist_media(b.modulo.centro())
	_ok(d1 < d0 - 40.0 or int(sim.vivos()) == 0, "sem alvo, os caçadores não vieram para a base (de %.0f a %.0f m)" % [d0, d1])
	_diz("  sem alvo, vieram para a base: a distância média ao módulo foi de %.0f a %.0f m em 25 s" % [d0, d1])
	_fim()


func _fim() -> void:
	Engine.time_scale = 1.0
	if _falhas.is_empty():
		print("CACA OK")
		j.fechar(0)
	else:
		print("CACA FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			_diz("  - " + f)
		j.fechar(1)


# ---------------------------------------------------------------- fotos

func fotografar(jogo: Jogo) -> void:
	j = jogo
	var m := await _montar()
	if m.is_empty():
		j.fechar(1)
		return
	var posto: Predio = m["posto"]
	var b := j.base
	# duas torres e um trecho de muro do lado de fora do posto
	var fora := (posto.centro() - b.modulo.centro()).normalized()
	var lado := Vector3(-fora.z, 0, fora.x)
	for k in range(-5, 6):
		var mu := b.colocar("muro", b.cel(posto.centro() + fora * 14.0 + lado * k * 2.0), Vector2i.ONE)
		if mu:
			mu.avancar(10000.0)
	for s in [-1.0, 1.0]:
		var t := b.colocar("torre", b.cel(posto.centro() + fora * 9.0 + lado * s * 7.0), Vector2i.ONE)
		if t:
			t.avancar(10000.0)
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 55.0
	j.add_child(cam)
	var p := posto.centro()
	Engine.time_scale = ACELERA
	var id := await _horda_so_de_cacadores()
	if id < 0:
		j.fechar(1)
		return
	await _ate(func() -> bool: return _estados.has(1), 300.0)
	Engine.time_scale = 1.0
	await _segundos(3.0)
	var onde := Vector3.ZERO
	var ids: PackedInt32Array = j.enxame.sim.perto(p, 80.0, 200)
	for i in ids:
		onde += j.enxame.sim.posicao(i)
	onde = onde / maxf(1.0, ids.size()) if not ids.is_empty() else p + fora * 40.0
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	var rumo := Vector3(onde.x - p.x, 0.0, onde.z - p.z).normalized()
	await _vista("esperando", p - rumo * 16.0 + Vector3(0, 14.0, 0), onde)
	Engine.time_scale = ACELERA
	await _ate(func() -> bool: return _estados.has(2), 120.0)
	await _ate(func() -> bool: return int(j.enxame.sim.contar(p, 12.0)) >= 3, 60.0)
	Engine.time_scale = 1.0
	await _segundos(1.0)
	await _vista("atacando", p + lado * 14.0 - fora * 6.0 + Vector3(0, 9.0, 0), p)
	# a tela do robô perto do módulo, com a bússola (o posto caçado pisca em vermelho)
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _esperar(30)
	_n += 1
	await j.foto("caca_%d_tela" % _n)
	j.fechar(0)


func _vista(nome: String, de: Vector3, para: Vector3) -> void:
	_n += 1
	var chao := TerrenoTeste.altura(de.x, de.z) + 0.6
	de.y = maxf(de.y, chao)
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _esperar(12)
	await j.foto("caca_%d_%s" % [_n, nome])


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
