extends SceneTree
## Bateria do enxame (doc §26, §27 e §28), sem janela:
##   godot --headless --path . -s tools/teste_enxame.gd
## Confere, num chão plano: o muro mordido e derrubado, o saltador pulando o muro, o bote que gruda no robô e a
## sacudida da esquiva, o zumbidor caçando o robô no ar e o recuo da horda; na Etapa 2, a carapaça do couraçado,
## o ácido do cuspidor, o arco elétrico e o recolher das carcaças; na §28, a onda que chega aberta, espera fora
## do alcance das torres e investe junta (ou quando provocada), e o cerco em que só uns poucos atacam de cada vez;
## na §29, os comuns novos: a matilha de rastejadores (quatro mordem de cada vez) e o ferrão que pica de longe.
## Imprime "ENXAME OK" ou o que falhou.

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
	_couracado()
	_cuspidor()
	_cadeia()
	_carcacas()
	_queda()
	_ondas()
	_provocada()
	_cerco()
	_comuns()
	if _falhas.is_empty():
		print("ENXAME OK")
		quit(0)
	else:
		for f in _falhas:
			print("FALHOU: " + f)
		quit(1)


func _novo() -> Object:
	var e: Object = ClassDB.instantiate("Enxame")
	e.configurar(600, 2000)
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
	e.soltar(120, Vector3(0, 0, -90), 10.0, 0)
	e.soltar(40, Vector3(0, 0, -90), 10.0, 1)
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
	_conferir(grudados > 0 and grudados <= 3, "saltadores grudaram no robô (%d, máximo 3)" % grudados)
	var dano: PackedFloat32Array = e.tirar_dano_presas()
	_conferir(dano.size() == 1 and dano[0] > 0.0, "os grudados morderam (%.1f)" % (dano[0] if dano.size() > 0 else 0.0))
	# o tiro não acerta quem está grudado
	var no_tiro: Vector3 = e.primeiro(robo + Vector3(-3, 0.6, 0), robo + Vector3(3, 0.6, 0), 0.4)
	var s: int = e.sacudir(0, 8.0, 0.2)
	_conferir(s > 0, "a esquiva sacudiu %d" % s)
	e.passo(0.05)
	_conferir(int(e.presos(0)) == 0, "ninguém ficou grudado depois da sacudida")
	_conferir(not no_tiro.is_finite() or no_tiro.distance_to(robo) > 0.5, "o tiro passa por quem está grudado")


## O robô voando a 20 m: os zumbidores sobem até ele, rodam em volta e mergulham; os corredores embaixo não
## mordem.
func _zumbidor() -> void:
	print("zumbidor")
	var e := _novo()
	var robo := Vector3(-30, 20, 30)
	e.soltar(30, Vector3(-30, 0, 0), 6.0, 2)
	var dano := 0.0
	var alto := 0
	for i in 400:  # 20 s
		e.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([1]))
		e.passo(0.05)
		var d: PackedFloat32Array = e.tirar_dano_presas()
		dano += d[0]
		if i == 399:
			for k in e.perto(robo, 14.0, 200):
				if (e.posicao(k) as Vector3).y > 15.0:
					alto += 1
	_conferir(alto > 10, "zumbidores subiram até o robô (%d a mais de 15 m)" % alto)
	_conferir(dano > 0.0, "os zumbidores acertaram mergulhando (dano %.1f)" % dano)
	var c := _novo()
	c.soltar(30, Vector3(-30, 0, 24), 4.0, 0)
	dano = 0.0
	for i in 200:
		c.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([1]))
		c.passo(0.05)
		dano += (c.tirar_dano_presas() as PackedFloat32Array)[0]
	_conferir(dano == 0.0, "os do chão não morderam o robô no ar (dano %.1f)" % dano)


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


## O couraçado: o tiro de frente quase não entra, o de trás entra mais; e a mordida dele abre o muro depressa.
func _couracado() -> void:
	print("couraçado")
	var e := _novo()
	e.soltar(1, Vector3(0, 0, -40), 0.1, 3)
	_rodar(e, 1.0)  # anda para +Z (o alvo): a frente olha para o módulo
	var p: Vector3 = e.posicao(0)
	var r: Dictionary = e.segmento(p + Vector3(0, 0.8, 6), p + Vector3(0, 0.8, -1), 0.3, 10.0)
	_conferir(r.get("blindado", false), "o tiro de frente bateu na carapaça")
	r = e.segmento(p + Vector3(0, 0.8, -6), p + Vector3(0, 0.8, 1), 0.3, 10.0)
	_conferir(not r.get("blindado", true), "o tiro de trás não bateu na carapaça")
	_conferir(int(e.vivos()) == 1, "dois tiros de 10 não matam um couraçado de vida 40 (só 17,5 entrou)")
	r = e.segmento(p + Vector3(0, 0.8, -6), p + Vector3(0, 0.8, 1), 0.3, 20.0)
	_conferir(int(e.vivos()) == 0, "o tiro forte nas costas mata")
	# a brecha: 10 couraçados contra um muro de 3000 e 10 corredores contra outro igual, por 15 s
	var b := _novo()
	b.estrutura(-4, -4, 4, 4, 9000.0, 1)
	var m1: int = b.estrutura(-30, -20, 30, -18, 3000.0, 0)
	b.soltar(10, Vector3(0, 0, -40), 4.0, 3)
	_rodar(b, 15.0)
	var c := _novo()
	c.estrutura(-4, -4, 4, 4, 9000.0, 1)
	var m2: int = c.estrutura(-30, -20, 30, -18, 3000.0, 0)
	c.soltar(10, Vector3(0, 0, -40), 4.0, 0)
	_rodar(c, 15.0)
	var v1: float = b.vida_estrutura(m1)
	var v2: float = c.vida_estrutura(m2)
	_conferir(v1 < v2 - 100.0, "os couraçados morderam o muro mais depressa (muro %.0f contra %.0f dos corredores)" % [v1, v2])


## O cuspidor para a uns 8 m do muro e cospe: o muro perde vida sem ninguém encostar nele; o robô perto leva ácido.
func _cuspidor() -> void:
	print("cuspidor")
	var e := _novo()
	e.estrutura(-4, -4, 4, 4, 9000.0, 1)
	var muro: int = e.estrutura(-30, -20, 30, -18, 1000.0, 0)
	e.soltar(6, Vector3(0, 0, -45), 3.0, 4)
	var viu := 0
	for i in 600:  # 30 s
		e.passo(0.05)
		viu = maxi(viu, (e.cuspes() as PackedVector3Array).size())
	var vida: float = e.vida_estrutura(muro)
	var perto := 0
	for k in e.perto(Vector3(0, 0, -19), 5.0, 100):
		perto += 1
	_conferir(viu > 0, "houve ácido no ar (%d de uma vez)" % viu)
	_conferir(vida < 1000.0, "o ácido corroeu o muro (vida %.0f)" % vida)
	_conferir(perto == 0, "os cuspidores ficaram longe do muro (%d a menos de 5 m)" % perto)
	_conferir((e.tirar_respingos() as PackedVector3Array).size() > 0, "os respingos foram contados")
	var r := _novo()
	r.soltar(3, Vector3(0, 0, -30), 2.0, 4)
	var robo := Vector3(0, 0, -15)
	var acido := 0.0
	for i in 300:
		r.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([0]))
		r.passo(0.05)
		var a: PackedFloat32Array = r.tirar_acido_presas()
		acido += a[0]
	_conferir(acido > 0.0, "o robô levou ácido (%.0f)" % acido)


## O arco elétrico pula de inseto em inseto, até o número de saltos.
func _cadeia() -> void:
	print("arco elétrico")
	var e := _novo()
	e.definir_alvos(PackedVector3Array([Vector3(0, 0, 200)]))
	e.soltar(30, Vector3(0, 0, 20), 4.0, 0)
	e.passo(0.05)
	var pts: PackedVector3Array = e.cadeia(Vector3(0, 0.8, 0), Vector3(0, 0.8, 40), 6.0, 6, 10.0)
	_conferir(pts.size() == 6, "o arco acertou 6 (%d)" % pts.size())
	_conferir(int(e.vivos()) == 24, "6 morreram (vivos %d)" % e.vivos())


## As carcaças ficam no chão e o coletor as recolhe como biomassa (o couraçado rende 3).
func _carcacas() -> void:
	print("carcaças")
	var e := _novo()
	e.definir_vida_carcaca(600.0)
	e.definir_alvos(PackedVector3Array([Vector3(0, 0, 200)]))
	e.soltar(10, Vector3(0, 0, 20), 3.0, 0)
	e.soltar(2, Vector3(0, 0, 20), 1.0, 3)
	e.passo(0.05)
	e.area(Vector3(0, 0.5, 20), 8.0, 50.0)
	_rodar(e, 60.0)
	# a explosão joga as carcaças para longe do centro (doc §112): a conta é num raio de 16 m
	_conferir(int(e.carcacas_em(Vector3(0, 0, 20), 16.0)) == 12, "12 carcaças ficaram depois de 60 s (%d)" % e.carcacas_em(Vector3(0, 0, 20), 16.0))
	var c: Vector3 = e.carcaca_perto(Vector3(0, 0, 0), 50.0)
	_conferir(c.is_finite() and c.distance_to(Vector3(0, 0, 20)) < 14.0, "a carcaça mais perto foi achada")
	var bio: int = e.recolher_carcacas(Vector3(0, 0, 20), 16.0, 100)
	_conferir(bio == 16, "recolheu 16 de biomassa (10 corredores e 2 couraçados; %d)" % bio)
	_conferir(int(e.carcacas()) == 0, "não sobrou carcaça (%d)" % e.carcacas())


## As mortes (doc §112, a H3): a carcaça da explosão voa para longe do centro e pousa no chão; a do tiro tomba
## perto de onde o bicho estava; a do fogo também (queimada).
func _queda() -> void:
	print("mortes")
	var e := _novo()
	e.definir_vida_carcaca(600.0)
	e.definir_alvos(PackedVector3Array([Vector3(0, 0, 200)]))
	e.soltar(1, Vector3(6, 0, 40), 0.1, 0)
	e.passo(0.05)
	var p: Vector3 = e.posicao(0)
	e.area(p - Vector3(2, 0, 0), 3.0, 999.0)
	_rodar(e, 0.15)
	var c: Vector3 = e.carcaca_perto(p, 20.0)
	_conferir(c.is_finite() and c.y > 0.3, "a carcaça da explosão sobe (%.2f m)" % c.y)
	_rodar(e, 3.0)
	c = e.carcaca_perto(p, 30.0)
	_conferir(c.is_finite() and c.x > p.x + 1.5 and absf(c.y) < 0.05,
			"a carcaça da explosão pousa longe do centro (%.1f m para o lado, a %.2f m do chão)" % [c.x - p.x, c.y])
	var e2 := _novo()
	e2.definir_vida_carcaca(600.0)
	e2.definir_alvos(PackedVector3Array([Vector3(0, 0, 200)]))
	e2.soltar(1, Vector3(-6, 0, 40), 0.1, 0)
	e2.soltar(1, Vector3(-16, 0, 40), 0.1, 0)
	e2.passo(0.05)
	var q: Vector3 = e2.posicao(0)
	var q2: Vector3 = e2.posicao(1)
	e2.cone(q + Vector3(0, 0.5, -3), Vector3(0, 0, 1), 0.3, 6.0, 999.0)
	e2.cone(q2 + Vector3(0, 0.5, -3), Vector3(0, 0, 1), 0.3, 6.0, 999.0, true)
	_rodar(e2, 3.0)
	c = e2.carcaca_perto(q, 4.0)
	_conferir(c.is_finite() and Vector2(c.x - q.x, c.z - q.z).length() < 1.5 and absf(c.y) < 0.05,
			"a carcaça do tiro tomba perto (%.1f m)" % Vector2(c.x - q.x, c.z - q.z).length())
	c = e2.carcaca_perto(q2, 4.0)
	_conferir(c.is_finite() and absf(c.y) < 0.05, "a carcaça do fogo fica no chão")


## A base num anel de muro de 10 m; a onda sai a 115 m numa frente de 70 m. Ela tem que abrir em volta da base,
## parar fora do alcance das torres (22 m além do muro) e investir junta.
func _ondas() -> void:
	print("ondas")
	var e := _novo()
	e.estrutura(-4, -4, 4, 4, 9000.0, 1)
	for k in 16:
		var a := k * TAU / 16.0
		var p := Vector3(cos(a), 0, sin(a)) * 10.0
		e.estrutura(p.x - 1, p.z - 1, p.x + 1, p.z + 1, 800.0, 0)
	e.definir_espera(30.0, 25.0)
	var de := Vector3(0, 0, -115)
	var onda: int = e.nova_onda(de)
	e.soltar_frente(50, de, Vector3(1, 0, 0), 70.0, 18.0, 0)
	e.soltar_frente(10, de, Vector3(1, 0, 0), 70.0, 18.0, 1)
	var parou := -1.0
	var investiu := -1.0
	var perto_demais := 0
	var angulos: Array[float] = []
	for i in 2400:  # até 120 s
		e.passo(0.05)
		var est: int = e.onda_estado(onda)
		if est == 1 and parou < 0.0:
			parou = i * 0.05
		if est == 2 and investiu < 0.0:
			investiu = i * 0.05
			# o retrato de quando investe: onde estavam os que esperavam
			var lim := float(e.raio_base()) + 22.0
			for k in e.perto(Vector3.ZERO, 200.0, 600):
				var q: Vector3 = e.posicao(k)
				var d := Vector2(q.x, q.z).length()
				if d < lim:
					perto_demais += 1
				angulos.append(atan2(q.x, -q.z))
			break
	_conferir(parou > 0.0, "a onda chegou e parou (%.0f s)" % parou)
	_conferir(investiu > parou and investiu - parou < 30.0, "a onda investiu junta (%.0f s depois de parar)" % (investiu - parou))
	_conferir(perto_demais == 0, "ninguém esperou ao alcance das torres (%d perto demais)" % perto_demais)
	angulos.sort()
	var abre := rad_to_deg(angulos[-1] - angulos[0]) if angulos.size() > 1 else 0.0
	_conferir(abre > 70.0, "a onda abriu em volta da base, não em fila (%.0f°)" % abre)
	var mordeu := false
	for i in 1200:  # 60 s
		e.passo(0.05)
		if e.vida_estrutura(0) < 9000.0:
			mordeu = true
			break
	_conferir(mordeu, "depois de investir, chegaram ao módulo")


## Um tiro num inseto que espera faz a onda inteira investir.
func _provocada() -> void:
	print("onda provocada")
	var e := _novo()
	e.estrutura(-4, -4, 4, 4, 9000.0, 1)
	e.definir_espera(30.0, 600.0)
	var de := Vector3(0, 0, -110)
	var onda: int = e.nova_onda(de)
	e.soltar_frente(30, de, Vector3(1, 0, 0), 50.0, 10.0, 0)
	var t := 0
	while int(e.esperando()) < 5 and t < 1200:
		e.passo(0.05)
		t += 1
	_conferir(int(e.onda_estado(onda)) == 1, "a onda está esperando (estado %d)" % e.onda_estado(onda))
	var alvo: Vector3 = e.mais_perto(Vector3(0, 0, -60), 80.0)
	e.area(alvo, 1.0, 1.0)
	e.passo(0.05)
	e.passo(0.05)
	_conferir(int(e.onda_estado(onda)) == 2, "o tiro provocou a onda: ela investe")


## Vinte corredores em volta do robô parado: no máximo três atacam de cada vez; os outros rodeiam.
func _cerco() -> void:
	print("cerco")
	var e := _novo()
	var robo := Vector3(40, 0, 40)
	e.soltar(20, robo + Vector3(0, 0, 12), 5.0, 0)
	var max_vez := 0
	var dano := 0.0
	var colados := 0
	for i in 200:  # 10 s
		e.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([0]))
		e.passo(0.05)
		max_vez = maxi(max_vez, int(e.atacantes(0)))
		dano += (e.tirar_dano_presas() as PackedFloat32Array)[0]
		if i == 199:
			colados = (e.perto(robo, 2.2, 100) as PackedInt32Array).size()
	var roda: int = (e.perto(robo, 9.0, 100) as PackedInt32Array).size()
	_conferir(max_vez > 0 and max_vez <= 3, "no máximo três com a vez (%d)" % max_vez)
	_conferir(dano > 0.0, "quem tem a vez acertou (dano %.0f)" % dano)
	_conferir(colados <= 4, "só uns poucos colados no robô (%d)" % colados)
	_conferir(roda >= 12, "os outros cercam em volta (%d a até 9 m)" % roda)


## Os comuns da §29: os rastejadores mordem em quatro de cada vez; o ferrão para mais longe que o corredor e pica
## dali (a cauda alcança).
func _comuns() -> void:
	print("comuns")
	var robo := Vector3(40, 0, 40)
	var e := _novo()
	e.soltar(10, robo + Vector3(0, 0, 10), 3.0, 5)
	var max_vez := 0
	var dano := 0.0
	for i in 160:  # 8 s
		e.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([0]))
		e.passo(0.05)
		max_vez = maxi(max_vez, int(e.atacantes(0)))
		dano += (e.tirar_dano_presas() as PackedFloat32Array)[0]
	_conferir(max_vez == 4, "quatro rastejadores com a vez (%d)" % max_vez)
	_conferir(dano > 0.0, "os rastejadores morderam (dano %.0f)" % dano)
	var parou := {}
	for esp in [0, 6]:
		e = _novo()
		e.soltar(1, robo + Vector3(0, 0, 12), 0.0, esp)
		var perto := INF
		dano = 0.0
		for i in 160:
			e.definir_presas(PackedVector3Array([robo]), PackedFloat32Array([0.45]), PackedByteArray([0]))
			e.passo(0.05)
			var p: Vector3 = e.posicao(0)
			if i > 5:
				perto = minf(perto, Vector2(p.x - robo.x, p.z - robo.z).length())
			dano += (e.tirar_dano_presas() as PackedFloat32Array)[0]
		parou[esp] = perto
		_conferir(dano > 0.0, "a espécie %d acertou o robô (dano %.0f)" % [esp, dano])
	print("  o corredor parou a %.1f m do robô; o ferrão, a %.1f m" % [parou[0], parou[6]])
	_conferir(parou[6] > parou[0] + 0.3, "o ferrão pica de mais longe que o corredor (%.1f m contra %.1f m)" % [parou[6], parou[0]])
