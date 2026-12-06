class_name TesteEstagio3
extends Node
## A bateria do estágio 3 (doc §76, `--teste-estagio3`, sem janela):
## - o marco 2: pede 6 espécies e 8 relatórios, sobe o planeta para o estágio 3 e abre a antiaérea e o sensor;
## - a mistura: o escavador e o bombardeiro desde a primeira horda do estágio 3, a matriz desde a segunda;
## - o escavador: cava longe da base, some embaixo da terra (não leva tiro), o túnel sai dentro da base, o chão estufa
##   `Num.TUNEL_AVISO` s antes e eles saem um depois do outro; o sensor ouve desde o começo, e sem ele, não;
## - a vespa-bomba: mergulha no prédio mais perto e estoura; perto da antiaérea, cai antes de chegar;
## - a matriz: solta crias; o tiro por trás (no saco) mata as de dentro, o da frente não; morta, para de soltar;
## - uma horda de verdade no estágio 3 traz as três espécies.
## No fim: "ESTAGIO3 OK" (código 0) ou a lista do que falhou (código 1).
## `fotografar` (`--foto-estagio3`, com janela): o monte estufando com a marca do sensor, os escavadores saindo, a
## vespa mergulhando e estourando, a antiaérea atirando, a matriz com as crias, os dois prédios e a tela com o aviso:
## tools/capturas/estagio3_<n>_<nome>.png.

const ACELERA := 4.0

var j: Jogo
var cam: Camera3D
var _falhas: Array[String] = []
var _n := 0
var _estufou_visto: Array[bool] = []
var _estouros: Array[Vector3] = []


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
		_diz("  FALHOU: " + falha)


func _diz(t: String) -> void:
	print(t)
	printerr(t)


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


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


## Põe um prédio pronto o mais perto possível de `perto` (procura em volta). null se não coube.
func _por(tipo: String, perto: Vector3) -> Predio:
	var b := j.base
	var tam: Vector2i = Num.PREDIOS[tipo]["tam"]
	var c := b.cel(perto) - Vector2i(tam.x / 2, tam.y / 2)
	for r in 12:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var c0 := c + Vector2i(dx, dz)
				if b.cabe(tipo, c0, tam) == "":
					var p := b.colocar(tipo, c0, tam)
					if p:
						p.avancar(10000.0)
						return p
	return null


## Um ponto livre do chão a `d` m do módulo, no rumo `a` (rad), com a volta livre.
func _livre(a: float, d: float) -> Vector3:
	var m := j.base.modulo.centro()
	for k in 40:
		var aa := a + (k % 2 * 2 - 1) * 0.05 * k
		var p := m + Vector3(sin(aa), 0, cos(aa)) * d
		p.y = TerrenoTeste.altura(p.x, p.z)
		if j.base.predio_em(j.base.cel(p)) == null:
			return p
	return m + Vector3(sin(a), 0, cos(a)) * d


func _montar() -> void:
	var pa := j.partida
	pa.metal = 100000
	pa.biomassa = 2000
	pa.tempo = 99999.0
	j.enxame.robo_ativo = false  # o robô fica de fora: os testes olham os insetos e os prédios


func rodar(jogo: Jogo) -> void:
	j = jogo
	var b := j.base
	var pa := j.partida
	var pq := pa.pesquisa
	var sim: Object = j.enxame.sim
	var m := b.modulo.centro()
	_diz("TESTE ESTAGIO3")
	_montar()
	j.enxame.estourou.connect(func(p: Vector3) -> void: _estouros.append(p))
	j.enxame.tuneis.estufou.connect(func(_id: int, _s: Vector3, visto: bool) -> void: _estufou_visto.append(visto))

	# ---- o marco 2
	var antes := b.cabe("antiaerea", b.cel(m + Vector3(-12, 0, -12)), Vector2i(2, 2))
	_ok(antes.begins_with("chega com o marco 2"), "a antiaérea devia esperar o marco 2: \"%s\"" % antes)
	_por("antena", m + Vector3(14, 0, -8))
	pq.marcos = 1
	pa.estagio = 2
	pq.enviados = 8
	for e in 6:
		if not pq.especies.has(e):
			pq.especies.append(e)
	pa.dados = 1000
	await _segundos(0.5)
	var falta := pq.falta_marco(pa.dados, true)
	_ok(falta == "", "o marco 2 devia poder ir: \"%s\"" % falta)
	var mot := pa.transmitir("marco")
	_ok(mot == "", "o marco 2 não começou: \"%s\"" % mot)
	Engine.time_scale = ACELERA
	var t_marco := await _ate(func() -> bool: return pa.estagio == 3, float(Num.MARCOS[1]["tempo"]) * 1.6)
	_ok(t_marco < INF and pq.marcos == 2 and pq.abertos.has("antiaerea") and pq.abertos.has("sensor"), "o marco 2 não subiu o estágio nem abriu os dois prédios (estágio %d, marcos %d)" % [pa.estagio, pq.marcos])
	_ok(int(pq.proximo_marco().get("dados", 0)) == int(Num.MARCOS[2]["dados"]) and pq.falta_marco(9999, true) != "", "depois do marco 2 vem o 3 (doc §78), que ainda pede mais")
	_diz("  o marco 2 foi em %.0f s de jogo: estágio %d, a antiaérea e o sensor abertos" % [t_marco, pa.estagio])

	# ---- a mistura
	var m2 := Num.mistura(6, 2, 3)
	var m3a := Num.mistura(6, 3, 6)
	var m3b := Num.mistura(7, 3, 6)
	var m3c := Num.mistura(11, 3, 6)
	_ok(m2.size() == 10 and m2[7] == 0 and m2[8] == 0 and m2[9] == 0, "no estágio 2 vieram espécies do 3: %s" % str(m2))
	_ok(m3a[7] > 0 and m3a[8] > 0 and m3a[9] == 0, "a primeira horda do estágio 3 devia ter escavador e bombardeiro, sem matriz: %s" % str(m3a))
	_ok(m3b[9] == 1 and m3c[9] == 2, "a matriz: uma da segunda horda em diante, duas da quinta: %s e %s" % [str(m3b), str(m3c)])
	_ok(Num.horda(6, 3) > Num.horda(6, 2), "o estágio 3 não aumentou a horda")
	_diz("  a mistura: estágio 2 %s; estágio 3, primeira horda %s, segunda %s" % [str(m2), str(m3a), str(m3b)])

	# ---- o sensor (a antiaérea entra depois da primeira vespa)
	var sensor := _por("sensor", m + Vector3(7, 0, 7))
	_ok(sensor != null, "o sensor não entrou")
	if sensor == null:
		_fim()
		return
	await _segundos(1.0)

	# ---- o escavador, com o sensor
	var rumo_e := 0.6
	var dir_e := Vector3(sin(rumo_e), 0, cos(rumo_e))
	var torre := _por("torre", m + dir_e * 22.0)
	_por("painel", m + dir_e * 15.0 + Vector3(dir_e.z, 0, -dir_e.x) * 5.0)
	await _segundos(1.0)
	var raio_b: float = sim.raio_base()
	var de := _livre(rumo_e, raio_b + 45.0)
	sim.soltar(4, de, 3.0, EnxameNo.ESCAVADOR)
	var t_cava := await _ate(func() -> bool: return j.enxame.cavadas >= 4, 8.0)
	_ok(t_cava < INF, "os escavadores não cavaram (%d de 4)" % j.enxame.cavadas)
	var tn: PackedFloat32Array = sim.tuneis()
	_ok(tn.size() == 10, "os quatro deviam usar um túnel só, há %d" % (tn.size() / 10))
	if tn.size() < 10:
		_fim()
		return
	var saida := Vector3(tn[1], tn[2], tn[3])
	var falta0 := tn[4]
	_ok(_plano(saida, m) < raio_b, "a saída ficou fora da base: a %.0f m do módulo, a base tem %.0f" % [_plano(saida, m), raio_b])
	await _ate(func() -> bool: return int(sim.vivos()) > 0 and int(sim.contar(de, 12.0)) == 0, 4.0)
	_ok(int(sim.contar(de, 12.0)) == 0 and int(sim.vivos_especie(EnxameNo.ESCAVADOR)) == 4 and not (sim.mais_perto(de, 12.0) as Vector3).is_finite(), "embaixo da terra, os escavadores ainda aparecem para o tiro")
	var lista: Array = j.enxame.tuneis.lista.values()
	_ok(lista.size() == 1 and bool(lista[0]["visto"]), "o sensor não ouviu o túnel")
	_diz("  cavaram a %.0f m do módulo (a base tem %.0f m); a saída fica a %.0f m dele, perto da torre; o sensor ouviu na hora, faltando %.0f s" % [_plano(de, m), raio_b, _plano(saida, m), falta0])
	var t_estufa := await _ate(func() -> bool: return j.enxame.tuneis.estufados >= 1, 40.0)
	var t_abre := await _ate(func() -> bool: return j.enxame.tuneis.abertos >= 1, 12.0)
	_ok(t_estufa < INF and t_abre < INF and absf(t_abre - Num.TUNEL_AVISO) < 1.0, "o chão devia estufar %.0f s antes de abrir: estufou %.1f, abriu %.1f s depois" % [Num.TUNEL_AVISO, t_estufa, t_abre])
	var t_sai := await _ate(func() -> bool: return j.enxame.saidas >= 4, 10.0)
	_ok(t_sai < INF, "os quatro não saíram (%d)" % j.enxame.saidas)
	await _segundos(0.5)
	var dentro := int(sim.contar(saida, 8.0))
	_ok(dentro >= 2, "saíram longe da saída: %d a até 8 m dela" % dentro)
	_diz("  o chão estufou e abriu %.1f s depois; os quatro saíram em %.1f s, %d ainda junto da saída" % [t_abre, t_sai, dentro])
	sim.limpar()
	await _segundos(1.5)

	# ---- o escavador, sem o sensor
	b.demolir(sensor)
	await _segundos(1.0)
	_estufou_visto.clear()
	sim.soltar(2, _livre(rumo_e + 0.4, raio_b + 40.0), 3.0, EnxameNo.ESCAVADOR)
	var t_e2 := await _ate(func() -> bool: return not _estufou_visto.is_empty(), 40.0)
	var lista2: Array = j.enxame.tuneis.lista.values()
	_ok(t_e2 < INF and not _estufou_visto[0] and lista2.size() == 1 and not bool(lista2[0]["visto"]), "sem o sensor, o túnel devia ser visto só pelo monte")
	_diz("  sem o sensor: ninguém ouviu, e o monte estufou %.0f s depois de cavarem" % t_e2)
	sim.limpar()
	await _segundos(1.0)

	# ---- a vespa-bomba, longe da antiaérea
	var rumo_b := rumo_e + PI
	var dir_b := Vector3(sin(rumo_b), 0, cos(rumo_b))
	var alvo := _por("cilindro", m + dir_b * 36.0)
	_ok(alvo != null, "o cilindro longe não entrou")
	if alvo == null:
		_fim()
		return
	await _segundos(1.0)
	var vida0 := alvo.vida
	_estouros.clear()
	sim.soltar(3, alvo.centro() + dir_b * 70.0 + Vector3(0, 8, 0), 4.0, EnxameNo.BOMBARDEIRO)
	var t_b := await _ate(func() -> bool: return j.enxame.estouros >= 3, 40.0)
	await _segundos(0.3)
	var no_alvo := 0
	for p in _estouros:
		if _plano(p, alvo.centro()) < 6.0:
			no_alvo += 1
	_ok(t_b < INF and no_alvo >= 2, "as vespas deviam estourar no cilindro: %d estouros, %d nele" % [_estouros.size(), no_alvo])
	_ok(vida0 - alvo.vida >= 2.0 * 150.0 - 1.0, "o cilindro devia perder 150 por vespa: perdeu %.0f" % (vida0 - alvo.vida))
	_ok(j.enxame.avisos_mergulho >= 3, "as vespas mergulharam sem o assobio (%d)" % j.enxame.avisos_mergulho)
	_diz("  três vespas mergulharam no cilindro a %.0f m do módulo em %.0f s: %d estouros nele, perdeu %.0f de vida; %d assobios de mergulho" % [_plano(alvo.centro(), m), t_b, no_alvo, vida0 - alvo.vida, j.enxame.avisos_mergulho])
	sim.limpar()
	if is_instance_valid(alvo) and not alvo.caido:
		b.demolir(alvo)
	await _segundos(1.0)
	var aa := _por("antiaerea", m - dir_e * 12.0)
	_ok(aa != null, "a antiaérea não entrou")
	if aa == null:
		_fim()
		return
	await _segundos(1.0)

	# ---- a vespa-bomba, contra a antiaérea
	var rumo_a := atan2(aa.centro().x - m.x, aa.centro().z - m.z)
	var dir_a := Vector3(sin(rumo_a), 0, cos(rumo_a))
	_estouros.clear()
	var e0 := j.enxame.estouros
	var tiros0 := aa.tiros
	sim.soltar(4, aa.centro() + dir_a * 95.0 + Vector3(0, 8, 0), 4.0, EnxameNo.BOMBARDEIRO)
	await _ate(func() -> bool: return j.enxame.estouros - e0 >= 4, 40.0)
	await _segundos(0.3)
	var no_ar := 0
	for p in _estouros:
		if _plano(p, aa.centro()) > 9.0:
			no_ar += 1
	_ok(aa.tiros > tiros0 and no_ar >= 1, "a antiaérea devia derrubar vespas antes do mergulho: %d tiros, %d de %d caíram longe" % [aa.tiros - tiros0, no_ar, _estouros.size()])
	_diz("  contra a antiaérea: %d tiros, %d de %d vespas caíram antes de chegar (a antiaérea tem %.0f de %.0f)" % [aa.tiros - tiros0, no_ar, _estouros.size(), aa.vida, aa.vida_max])
	sim.limpar()
	await _segundos(1.0)

	# ---- a matriz
	var rumo_m := rumo_e + PI * 0.5
	var de_m := _livre(rumo_m, raio_b + 30.0)
	sim.soltar(1, de_m, 1.0, EnxameNo.MATRIZ)
	await _segundos(0.3)
	var c0: int = sim.crias_total()
	_ok(c0 == 18, "a matriz devia nascer com 18 crias, tem %d" % c0)
	await _ate(func() -> bool: return int(sim.crias_total()) <= c0 - 6, 30.0)
	await _segundos(1.0)
	var soltas := c0 - int(sim.crias_total())
	var crias := int(sim.vivos_especie(EnxameNo.RASTEJADOR))
	_ok(soltas >= 6 and soltas % 3 == 0 and crias >= soltas - 3 and crias > 0, "a matriz devia soltar as crias em levas de 3: %d soltas, %d rastejadores vivos" % [soltas, crias])
	# mata as crias em volta e acha a matriz
	var i_m := _achar(EnxameNo.MATRIZ)
	_ok(i_m >= 0, "não achou a matriz")
	if i_m < 0:
		_fim()
		return
	var pm: Vector3 = sim.posicao(i_m)
	sim.area(pm, 14.0, 2.0)  # as crias morrem; os tiros vêm no mesmo quadro (sem cria nova no caminho)
	var rm: float = sim.rumo(i_m)
	var frente := Vector3(sin(rm), 0, cos(rm))
	var meio := pm + Vector3(0, 1.9, 0)
	var cria_antes: int = sim.crias_total()
	var blindado_atras := false
	for k in 5:
		var r: Dictionary = sim.segmento(meio - frente * 9.0, meio + frente * 2.0, 0.3, 0.1)
		blindado_atras = blindado_atras or bool(r.get("blindado", false))
	var depois_atras: int = sim.crias_total()
	var blindado_frente := true
	for k in 3:
		var r: Dictionary = sim.segmento(meio + frente * 9.0, meio - frente * 2.0, 0.3, 0.1)
		blindado_frente = blindado_frente and bool(r.get("blindado", false))
	var depois_frente: int = sim.crias_total()
	_ok(cria_antes - depois_atras == 5 and not blindado_atras, "os cinco tiros por trás deviam matar cinco crias no saco: de %d para %d" % [cria_antes, depois_atras])
	_ok(depois_frente == depois_atras and blindado_frente, "o tiro da frente não devia matar crias (e é blindado): de %d para %d" % [depois_atras, depois_frente])
	sim.area(sim.posicao(i_m) + Vector3(0, 1.5, 0), 3.0, 1000.0)
	await _segundos(0.5)
	var ras := int(sim.vivos_especie(EnxameNo.RASTEJADOR))
	_ok(int(sim.vivos_especie(EnxameNo.MATRIZ)) == 0 and int(sim.crias_total()) == 0, "a matriz não morreu")
	_ok(j.sons_jogo.passos_matriz > 0, "a matriz andou sem som de passo")
	await _segundos(10.0)
	_ok(int(sim.vivos_especie(EnxameNo.RASTEJADOR)) <= ras, "a matriz morta ainda soltou crias")
	_diz("  a matriz soltou %d crias em levas (%d vivas na hora); 5 tiros por trás mataram 5 no saco (de %d para %d), 3 pela frente, nenhuma; morta, parou" % [soltas, crias, cria_antes, depois_atras])
	sim.limpar()
	await _segundos(1.0)

	# ---- uma horda de verdade no estágio 3
	pa.ciclo = 8
	pa.ciclo_estagio = 7
	pa.rapido = true
	pa.antecipar()
	var t_h := await _ate(func() -> bool: return pa.fase == Partida.Fase.HORDA, 80.0)
	_ok(t_h < INF, "a horda do estágio 3 não começou")
	var mix := pa.mistura()
	var maior := [0, 0, 0]
	await _ate(func() -> bool:
		for k in 3:
			maior[k] = maxi(maior[k], int(sim.vivos_especie(EnxameNo.ESCAVADOR + k)))
		return (maior[0] > 0 and maior[1] > 0 and maior[2] > 0) or (pa._ondas.is_empty() and int(sim.na_fila()) == 0), 200.0)
	var n7: int = maior[0]
	var n8: int = maior[1]
	var n9: int = maior[2]
	_ok(n7 > 0 and n8 > 0 and n9 == 1, "a horda do estágio 3 devia trazer as três: %d escavadores, %d vespas, %d matriz" % [n7, n8, n9])
	_diz("  a horda do ciclo 9 no estágio 3 (%d insetos, a mistura %s): já vieram %d escavadores, %d vespas e %d matriz" % [pa.horda_total, str(mix), n7, n8, n9])
	_fim()


## O índice do primeiro inseto vivo da espécie `esp` (-1 se não há).
func _achar(esp: int) -> int:
	var sim: Object = j.enxame.sim
	var ids: PackedInt32Array = sim.perto(j.base.modulo.centro(), 900.0, 4000)
	for i in ids:
		if int(sim.especie(i)) == esp:
			return i
	return -1


func _fim() -> void:
	Engine.time_scale = 1.0
	if _falhas.is_empty():
		print("ESTAGIO3 OK")
		j.fechar(0)
	else:
		print("ESTAGIO3 FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			_diz("  - " + f)
		j.fechar(1)


# ---------------------------------------------------------------- fotos

func fotografar(jogo: Jogo) -> void:
	j = jogo
	_montar()
	var b := j.base
	var pa := j.partida
	var sim: Object = j.enxame.sim
	var m := b.modulo.centro()
	pa.pesquisa.abertos.append_array(["antiaerea", "sensor"])
	pa.pesquisa.marcos = 2
	pa.estagio = 3
	var rumo_e := 0.6
	var dir_e := Vector3(sin(rumo_e), 0, cos(rumo_e))
	var lado_e := Vector3(dir_e.z, 0, -dir_e.x)
	var sensor := _por("sensor", m + dir_e * 9.0 + lado_e * 6.0)
	var aa := _por("antiaerea", m - dir_e * 12.0 + lado_e * 6.0)
	_por("torre", m + dir_e * 22.0)
	_por("painel", m + dir_e * 15.0 + lado_e * 5.0)
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 55.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _segundos(1.5)
	# os dois prédios
	if aa and sensor:
		var meio := (aa.centro() + sensor.centro()) * 0.5
		await _vista("predios", meio + lado_e * 14.0 + dir_e * 3.0 + Vector3(0, 5.0, 0), meio + Vector3(0, 1.5, 0))
	# o túnel: o monte estufando, com a marca do sensor
	var raio_b: float = sim.raio_base()
	sim.soltar(3, _livre(rumo_e, raio_b + 45.0), 3.0, EnxameNo.ESCAVADOR)
	await _ate(func() -> bool: return int((sim.tuneis() as PackedFloat32Array).size()) >= 10, 8.0)
	var tn: PackedFloat32Array = sim.tuneis()
	var saida := Vector3(tn[1], tn[2], tn[3]) if tn.size() >= 10 else m + dir_e * 12.0
	var entrada := Vector3(tn[7], tn[8], tn[9]) if tn.size() >= 10 else m + dir_e * 60.0
	await _vista("cavando", entrada + lado_e * 7.0 - dir_e * 3.0 + Vector3(0, 3.0, 0), entrada + Vector3(0, 0.3, 0))
	Engine.time_scale = ACELERA
	await _ate(func() -> bool: return j.enxame.tuneis.falta(int(tn[0]) if tn.size() >= 10 else -1) <= 1.2, 40.0)
	Engine.time_scale = 1.0
	await _vista("monte", saida + lado_e * 7.5 + dir_e * 4.0 + Vector3(0, 3.5, 0), saida + Vector3(0, 0.6, 0))
	await _ate(func() -> bool: return j.enxame.saidas >= 2, 6.0)
	await _segundos(0.4)
	await _vista("saindo", saida + lado_e * 7.0 + dir_e * 5.0 + Vector3(0, 3.0, 0), saida + Vector3(0, 0.8, 0))
	# a vista de cima, com o feixe do sensor
	await _vista("feixe", m - dir_e * 30.0 + Vector3(0, 26.0, 0), saida)
	sim.limpar()
	await _segundos(1.0)
	# a vespa mergulhando no painel e estourando
	var alvo := _por("cilindro", m - lado_e * 40.0)
	if alvo:
		var pa_alvo := alvo.centro()
		sim.soltar(2, pa_alvo - lado_e * 60.0 + Vector3(0, 8, 0), 3.0, EnxameNo.BOMBARDEIRO)
		var e0 := j.enxame.estouros
		await _ate(func() -> bool: return _algum_mergulho(pa_alvo, 13.0), 20.0)
		await _vista("mergulho", pa_alvo + dir_e * 13.0 + lado_e * 3.0 + Vector3(0, 4.0, 0), pa_alvo + Vector3(0, 6.0, 0) - lado_e * 6.0)
		await _ate(func() -> bool: return j.enxame.estouros > e0, 10.0)
		await _segundos(0.12)
		await _vista("estouro", pa_alvo + dir_e * 16.0 + lado_e * 4.0 + Vector3(0, 6.0, 0), pa_alvo + Vector3(0, 2.0, 0), 2)
	sim.limpar()
	await _segundos(1.0)
	# a antiaérea atirando
	if aa:
		var pa_aa := aa.centro()
		var fora := (pa_aa - m)
		fora.y = 0.0
		fora = fora.normalized()
		sim.soltar(5, pa_aa + fora * 90.0 + Vector3(0, 8, 0), 6.0, EnxameNo.BOMBARDEIRO)
		var t0 := aa.tiros
		await _ate(func() -> bool: return aa.tiros >= t0 + 3, 30.0)
		await _vista("antiaerea", pa_aa - fora * 9.0 + lado_e * 7.0 + Vector3(0, 4.0, 0), pa_aa + fora * 20.0 + Vector3(0, 9.0, 0), 2)
	sim.limpar()
	await _segundos(1.0)
	# a matriz com as crias
	var de_m := _livre(rumo_e + PI * 0.5, raio_b + 34.0)
	sim.soltar(1, de_m, 1.0, EnxameNo.MATRIZ)
	Engine.time_scale = ACELERA
	await _ate(func() -> bool: return int(sim.crias_total()) <= 12, 40.0)
	Engine.time_scale = 1.0
	await _segundos(1.5)
	var i_m := _achar(EnxameNo.MATRIZ)
	if i_m >= 0:
		var pm: Vector3 = sim.posicao(i_m)
		var fr := (m - pm)
		fr.y = 0.0
		fr = fr.normalized()
		var lad := Vector3(fr.z, 0, -fr.x)
		await _vista("matriz", pm + lad * 10.0 + fr * 6.0 + Vector3(0, 4.0, 0), pm + Vector3(0, 1.5, 0))
	sim.limpar()
	await _segundos(1.0)
	# as mortes (doc §112): o fogo deixa carvão com brasas; a explosão joga longe, rodando
	var de_x := _livre(rumo_e - PI * 0.5, raio_b + 30.0)
	var fr_x := m - de_x
	fr_x.y = 0.0
	fr_x = fr_x.normalized()
	var lad_x := Vector3(fr_x.z, 0, -fr_x.x)
	sim.soltar(12, de_x, 4.0, EnxameNo.CORREDOR)
	await _segundos(0.3)
	sim.cone(de_x - lad_x * 7.0 + Vector3(0, 0.6, 0), lad_x, deg_to_rad(20.0), 8.0, 999.0, true)
	sim.area(de_x + lad_x * 2.5, 4.5, 999.0)
	await _vista("mortes_voando", de_x - fr_x * 10.0 + lad_x * 3.0 + Vector3(0, 2.5, 0), de_x + Vector3(0, 1.0, 0), 8)
	await _segundos(1.5)
	await _vista("mortes_chao", de_x - fr_x * 6.0 + lad_x * 2.0 + Vector3(0, 4.0, 0), de_x)
	sim.limpar()
	await _segundos(1.0)
	# a tela do robô, com o aviso do sensor e a marca na bússola
	var sensor2 := _por("sensor", m + Vector3(5, 0, 5)) if sensor == null or sensor.caido else sensor
	if sensor2:
		sim.soltar(2, _livre(rumo_e + 0.3, raio_b + 45.0), 3.0, EnxameNo.ESCAVADOR)
		await _ate(func() -> bool: return not j.enxame.tuneis.lista.is_empty(), 8.0)
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _esperar(40)
	_n += 1
	await j.foto("estagio3_%d_tela" % _n)
	j.fechar(0)


## Alguma vespa já mergulhou e está a menos de `d` m (no plano) de `p`?
func _algum_mergulho(p: Vector3, d: float) -> bool:
	var sim: Object = j.enxame.sim
	var ids: PackedInt32Array = sim.perto(p, d, 20)
	for i in ids:
		if int(sim.especie(i)) == EnxameNo.BOMBARDEIRO:
			return true
	return false


func _vista(nome: String, de: Vector3, para: Vector3, quadros := 12) -> void:
	_n += 1
	var chao := TerrenoTeste.altura(de.x, de.z) + 0.6
	de.y = maxf(de.y, chao)
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _esperar(quadros)
	await j.foto("estagio3_%d_%s" % [_n, nome])


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
