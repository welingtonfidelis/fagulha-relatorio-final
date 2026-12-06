class_name TesteEstagio4
extends Node
## A bateria do estágio 4 (doc §78, `--teste-estagio4`, sem janela):
## - o marco 3: pede 9 espécies e 12 relatórios, sobe o planeta para o estágio 4 e abre a torre pesada;
## - a horda do estágio 4: o teto (`Num.TETOS`), 1,9 vez a do ciclo, as matrizes de 2 a 4 e a parte de elites (`Num.elites`);
## - as elites (C++): só dos comuns de uma onda (nem os soltos, nem a matriz), 2,5 vezes a vida e maiores;
## - a torre pesada: mira o meio do bando no chão (não o mais perto, nem quem voa, nem dentro de 8 m), estoura no
##   meio dele, mata couraçado sem olhar a couraça e gira devagar (o que vem por trás leva tempo);
## - uma horda de verdade no estágio 4 traz elites, na parte de `Num.elites`.
## No fim: "ESTAGIO4 OK" (código 0) ou a lista do que falhou (código 1).
## `fotografar` (`--foto-estagio4`, com janela): a torre pesada de perto, atirando, a granada no ar, o estouro no
## bando, as elites no meio dos comuns e a carta no menu do drone: tools/capturas/estagio4_<n>_<nome>.png.

const ACELERA := 4.0

var j: Jogo
var cam: Camera3D
var _falhas: Array[String] = []
var _n := 0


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


## Um ponto livre do chão a `d` m do módulo, no rumo `a` (rad).
func _livre(a: float, d: float) -> Vector3:
	var m := j.base.modulo.centro()
	for k in 40:
		var aa := a + (k % 2 * 2 - 1) * 0.05 * k
		var p := m + Vector3(sin(aa), 0, cos(aa)) * d
		p.y = TerrenoTeste.altura(p.x, p.z)
		if j.base.predio_em(j.base.cel(p)) == null:
			return p
	return m + Vector3(sin(a), 0, cos(a)) * d


## Uma onda de `n` insetos da espécie `esp` em `onde` (como a horda solta: entram na onda e podem ser elite).
func _onda(onde: Vector3, n: int, esp: int) -> void:
	var sim: Object = j.enxame.sim
	var m := j.base.modulo.centro()
	var fora := onde - m
	fora.y = 0.0
	fora = fora.normalized()
	sim.nova_onda(onde)
	sim.soltar_frente(n, onde, Vector3(fora.z, 0, -fora.x), 10.0, 4.0, esp)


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
	_diz("TESTE ESTAGIO4")
	_montar()

	# ---- o marco 3
	var antes := b.cabe("torre_pesada", b.cel(m + Vector3(-12, 0, -12)), Vector2i(2, 2))
	_ok(antes.begins_with("chega com o marco 3"), "a torre pesada devia esperar o marco 3: \"%s\"" % antes)
	_por("antena", m + Vector3(14, 0, -8))
	pq.marcos = 2
	pa.estagio = 3
	pq.enviados = 12
	for e in 8:
		if not pq.especies.has(e):
			pq.especies.append(e)
	pa.dados = 2000
	await _segundos(0.5)
	var falta := pq.falta_marco(pa.dados, true)
	_ok(falta.contains("espécies lidas 8 de 9"), "o marco 3 devia pedir a nona espécie: \"%s\"" % falta)
	pq.especies.append(8)
	falta = pq.falta_marco(pa.dados, true)
	_ok(falta == "", "o marco 3 devia poder ir: \"%s\"" % falta)
	var mot := pa.transmitir("marco")
	_ok(mot == "", "o marco 3 não começou: \"%s\"" % mot)
	Engine.time_scale = ACELERA
	var t_marco := await _ate(func() -> bool: return pa.estagio == 4, float(Num.MARCOS[2]["tempo"]) * 1.6)
	Engine.time_scale = 1.0
	_ok(t_marco < INF and pq.marcos == 3 and pq.abertos.has("torre_pesada"), "o marco 3 não subiu o estágio nem abriu a torre pesada (estágio %d, marcos %d)" % [pa.estagio, pq.marcos])
	_ok(pq.proximo_marco().is_empty() and pq.falta_marco(9999, true) != "", "depois do marco 3 não devia haver outro")
	_ok(pa.dados == 2000 - int(Num.MARCOS[2]["dados"]), "o marco 3 devia gastar %d dados: sobraram %d" % [int(Num.MARCOS[2]["dados"]), pa.dados])
	_diz("  o marco 3 foi em %.0f s de jogo: estágio %d, a torre pesada aberta" % [t_marco, pa.estagio])
	# a cor dos insetos pelo estágio (doc §127, a K4): a casca e a brasa do estágio 4 nos materiais do enxame
	await get_tree().process_frame
	await get_tree().process_frame
	var en := j.enxame
	var casca: Variant = en._mats_corpo[0].get_shader_parameter("casca_tom") if not en._mats_corpo.is_empty() else null
	_ok(en.estagio == 4 and casca == EnxameNo.ESTAGIO_CASCA[3], "os insetos não mudaram de cor no estágio 4 (estágio %d, casca %s)" % [en.estagio, casca])
	_diz("  a cor do estágio 4 nos %d materiais do enxame: casca %s" % [en._mats_corpo.size(), casca])

	# ---- a horda do estágio 4 (as contas)
	var h3 := Num.horda(10, 3)
	var h4 := Num.horda(10, 4)
	var teto4 := Num.horda(40, 4, 3.0)
	var m4a := Num.mistura(12, 4, 12)
	var m4b := Num.mistura(18, 4, 12)
	var m4c := Num.mistura(40, 4, 12)
	_ok(h4 > h3, "o estágio 4 não aumentou a horda: %d contra %d" % [h4, h3])
	_ok(teto4 == int(Num.TETOS[3]), "o teto do estágio 4 devia ser %d: %d" % [int(Num.TETOS[3]), teto4])
	_ok(m4a[9] == 2 and m4b[9] == 4 and m4c[9] <= Num.MATRIZ_MAX, "as matrizes do estágio 4: 2 na primeira, até %d: %s, %s, %s" % [Num.MATRIZ_MAX, str(m4a), str(m4b), str(m4c)])
	var e3 := Num.elites(20, 3, 12)
	var e4a := Num.elites(12, 4, 12)
	var e4b := Num.elites(17, 4, 12)
	var e4c := Num.elites(40, 4, 12, 3.0)
	_ok(e3 == 0.0, "o estágio 3 não devia ter elites: %.2f" % e3)
	_ok(is_equal_approx(e4a, Num.ELITE_PARTE) and e4b > e4a and e4c <= Num.ELITE_MAX and e4c > e4b, "as elites: %.2f na primeira, crescendo (%.2f), até %.2f (%.2f)" % [e4a, e4b, Num.ELITE_MAX, e4c])
	_diz("  a horda do ciclo 11: %d no estágio 3, %d no 4; teto %d. Matrizes %d, %d, %d. Elites %.0f%% na primeira horda, %.0f%% na sexta, %.0f%% no teto" % [h3, h4, teto4, m4a[9], m4b[9], m4c[9], e4a * 100.0, e4b * 100.0, e4c * 100.0])

	# ---- as elites (C++)
	var rumo_e := 0.9
	var raio_b: float = sim.raio_base()
	var longe := _livre(rumo_e, raio_b + 70.0)
	sim.definir_elites(1.0)
	sim.soltar(12, longe, 4.0, EnxameNo.CORREDOR)
	await _segundos(0.3)
	_ok(int(sim.vivos_elite()) == 0, "os soltos fora de onda não deviam ser elite: %d" % int(sim.vivos_elite()))
	sim.limpar()
	await _segundos(0.3)
	sim.definir_elites(0.5)
	_onda(longe, 60, EnxameNo.CORREDOR)
	_onda(longe + Vector3(8, 0, 0), 1, EnxameNo.MATRIZ)
	await _segundos(0.4)
	var el: int = sim.vivos_elite()
	var vivos: int = sim.vivos()
	var matriz_elite := false
	var i_m := _achar(EnxameNo.MATRIZ)
	if i_m >= 0:
		matriz_elite = bool(sim.elite(i_m))
	_ok(el >= 18 and el <= 42, "com a metade, a onda de 60 devia ter umas 30 elites: %d" % el)
	_ok(i_m >= 0 and not matriz_elite, "a matriz não devia ser elite")
	# 9 de dano: mata o corredor comum (8) e não a elite (20)
	sim.area(longe + Vector3(0, 1, 0), 40.0, 9.0)
	await _segundos(0.3)
	var cor_vivos := int(sim.vivos_especie(EnxameNo.CORREDOR))
	_ok(cor_vivos == el, "o golpe de 9 devia deixar só as elites vivas: %d de %d elites" % [cor_vivos, el])
	# mais 12: as elites (20 de vida) caem
	sim.area(longe + Vector3(0, 1, 0), 40.0, 12.0)
	await _segundos(0.3)
	_ok(int(sim.vivos_especie(EnxameNo.CORREDOR)) == 0, "as elites deviam cair com 21 de dano")
	sim.limpar()
	sim.definir_elites(0.0)
	_onda(longe, 30, EnxameNo.CORREDOR)
	await _segundos(0.4)
	_ok(int(sim.vivos_elite()) == 0, "sem elites ligadas, a onda nova não devia ter elite: %d" % int(sim.vivos_elite()))
	_diz("  as elites: %d de 60 na onda com a metade (%d vivos com a matriz); os soltos fora de onda e a matriz, nenhuma; o golpe de 9 deixou as %d elites vivas" % [el, vivos, cor_vivos])
	sim.limpar()
	await _segundos(0.5)

	# ---- a torre pesada: a mira
	var dir_t := Vector3(sin(rumo_e), 0, cos(rumo_e))
	var lado := Vector3(dir_t.z, 0, -dir_t.x)
	for k in 3:
		_por("painel", m - dir_t * 10.0 + lado * (k * 4.0 - 4.0))
	var tp := _por("torre_pesada", m + dir_t * 10.0)
	_ok(tp != null, "a torre pesada não entrou")
	if tp == null:
		_fim()
		return
	await _segundos(1.0)
	_ok(tp.fator > 0.0, "a torre pesada está sem energia")
	var meio := tp._cabeca.global_position
	var tc := tp.centro()
	# um bando de 12 a 30 m e um corredor sozinho a 18 m, do outro lado: ela escolhe o bando
	var bando_p := _livre(rumo_e, _plano(tc, m) + 30.0)
	var so_p := tc - dir_t * 18.0
	sim.soltar(12, bando_p, 2.0, EnxameNo.CORREDOR)
	sim.soltar(1, so_p, 0.5, EnxameNo.CORREDOR)
	sim.soltar(6, tc + lado * 4.0 + Vector3(0, 6, 0), 2.0, EnxameNo.ZUMBIDOR)
	# uns três passos do enxame (ele anda no `_process`): dois quadros de física podiam cair antes de um passo no PC
	# ocupado, e a mira não via o bando ainda (doc §83.6)
	await _segundos(0.15)
	var c: Vector3 = sim.mais_denso(meio, Num.TORRE_PESADA_ALCANCE, Num.TORRE_PESADA_MIN, Num.TORRE_PESADA_AREA)
	_ok(c.is_finite() and _plano(c, bando_p) < 4.0, "a mira devia ir ao bando: %s, o bando em %s" % [str(c), str(bando_p)])
	sim.limpar()
	await get_tree().physics_frame
	# só os de dentro dos 8 m e os que voam: nada
	sim.soltar(8, tc + lado * 5.0, 1.5, EnxameNo.CORREDOR)
	sim.soltar(6, tc + dir_t * 20.0 + Vector3(0, 6, 0), 2.0, EnxameNo.ZUMBIDOR)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var nada: Vector3 = sim.mais_denso(meio, Num.TORRE_PESADA_ALCANCE, Num.TORRE_PESADA_MIN, Num.TORRE_PESADA_AREA)
	_ok(not nada.is_finite(), "dentro de 8 m e no ar não devia haver alvo: %s" % str(nada))
	_diz("  a mira: o bando de 12 a 30 m, não o corredor sozinho a 18 m nem os zumbidores; dentro de 8 m e no ar, nada")
	sim.limpar()
	await _segundos(0.5)

	# ---- a torre pesada: o bando chegando
	var g0 := tp.granadas
	var mortos0 := tp.mortos_area
	var est0 := tp.estouros
	sim.soltar(40, _livre(rumo_e, _plano(tc, m) + 50.0), 6.0, EnxameNo.CORREDOR)
	await _ate(func() -> bool: return int(sim.vivos_especie(EnxameNo.CORREDOR)) > 0, 3.0)
	Engine.time_scale = ACELERA
	# até o bando cair ou chegar aos 8 m dela (dali para dentro ela não atira: é o trabalho das torres leves)
	await _ate(func() -> bool:
		return int(sim.vivos_especie(EnxameNo.CORREDOR)) <= 6 or sim.mais_denso(meio, Num.TORRE_PESADA_MIN + 2.0, 0.0, Num.TORRE_PESADA_AREA).is_finite(), 30.0)
	Engine.time_scale = 1.0
	var gr := tp.granadas - g0
	var es := tp.estouros - est0
	var mo := tp.mortos_area - mortos0
	_ok(es >= 2 and mo >= 20 and mo >= es * 3, "a torre pesada devia matar o bando aos montes: %d granadas, %d estouros, %d mortos" % [gr, es, mo])
	_diz("  o bando de 40 corredores: %d granadas, %d estouros, %d mortos (%.1f por estouro)" % [gr, es, mo, float(mo) / maxf(1.0, float(es))])
	sim.limpar()
	await _segundos(1.0)

	# ---- a torre pesada: o couraçado (a granada não olha a couraça)
	# a regra, exata: três estouros de 14 matam o couraçado (40 de vida), dois não, venha de onde vier; longe da torre
	var p_c := _livre(rumo_e + PI * 0.75, raio_b + 60.0)
	sim.soltar(1, p_c, 0.5, EnxameNo.COURACADO)
	await _ate(func() -> bool: return int(sim.vivos_especie(EnxameNo.COURACADO)) > 0, 3.0)
	var i_c := _achar(EnxameNo.COURACADO)
	var vivo_dois := false
	if i_c >= 0:
		var pc: Vector3 = sim.posicao(i_c)
		var rc: float = sim.rumo(i_c)
		var frente_c := Vector3(sin(rc), 0, cos(rc))
		sim.area(pc + frente_c * 2.0 + Vector3(0, 0.5, 0), Num.TORRE_PESADA_AREA, Num.TORRE_PESADA_DANO)  # pela frente
		sim.area(pc + frente_c * 2.0 + Vector3(0, 0.5, 0), Num.TORRE_PESADA_AREA, Num.TORRE_PESADA_DANO)
		vivo_dois = int(sim.vivos_especie(EnxameNo.COURACADO)) == 1
		sim.area(pc - frente_c * 2.0 + Vector3(0, 0.5, 0), Num.TORRE_PESADA_AREA, Num.TORRE_PESADA_DANO)  # por trás
	_ok(i_c >= 0 and vivo_dois and int(sim.vivos_especie(EnxameNo.COURACADO)) == 0, "três estouros deviam matar o couraçado e dois não (vivo depois de dois: %s)" % str(vivo_dois))
	sim.limpar()
	await _segundos(0.5)
	# no jogo: seis couraçados vindo de fora do alcance
	var est1 := tp.estouros
	sim.soltar(6, _livre(rumo_e, _plano(tc, m) + 48.0), 2.5, EnxameNo.COURACADO)
	await _ate(func() -> bool: return int(sim.vivos_especie(EnxameNo.COURACADO)) > 0, 3.0)
	Engine.time_scale = ACELERA
	await _ate(func() -> bool:
		return int(sim.vivos_especie(EnxameNo.COURACADO)) == 0 or sim.mais_denso(meio, Num.TORRE_PESADA_MIN + 1.0, 0.0, Num.TORRE_PESADA_AREA).is_finite(), 40.0)
	Engine.time_scale = 1.0
	var cour := int(sim.vivos_especie(EnxameNo.COURACADO))
	var es_c := tp.estouros - est1
	_ok(cour <= 4 and es_c >= 3, "a torre pesada devia matar ao menos dois couraçados: sobraram %d de 6 (%d estouros)" % [cour, es_c])
	_diz("  o couraçado: dois estouros pela frente não matam, o terceiro (por trás) mata. Seis vindo de 48 m: %d estouros antes de chegarem aos 9 m, sobraram %d" % [es_c, cour])
	sim.limpar()
	await _segundos(1.0)

	# ---- a torre pesada: gira devagar (o bando por trás)
	if not is_instance_valid(tp) or tp.caido:
		_ok(false, "a torre pesada caiu antes do teste do giro")
		_fim()
		return
	var olha: float = tp._cabeca.rotation.y
	var atras := Vector3(-sin(olha), 0, -cos(olha))
	var p_atras := tc + atras * 26.0
	p_atras.y = TerrenoTeste.altura(p_atras.x, p_atras.z)
	var g2 := tp.granadas
	sim.soltar(14, p_atras, 2.0, EnxameNo.RASTEJADOR)
	var t_giro := await _ate(func() -> bool: return tp.granadas > g2, 10.0)
	_ok(t_giro >= 1.6 and t_giro < 6.0, "o bando por trás devia levar uns 2 s para ser atirado: %.1f s" % t_giro)
	_diz("  o bando por trás: o primeiro tiro em %.1f s (a cabeça gira %.1f rad/s)" % [t_giro, Num.TORRE_PESADA_GIRO])
	sim.limpar()
	await _segundos(1.0)

	# ---- uma horda de verdade no estágio 4
	pa.ciclo = 13
	pa.ciclo_estagio = 11
	pa.rapido = true
	pa.antecipar()
	var t_h := await _ate(func() -> bool: return pa.fase == Partida.Fase.HORDA, 80.0)
	_ok(t_h < INF, "a horda do estágio 4 não começou")
	var mix := pa.mistura()
	var parte := Num.elites(pa.ciclo, pa.estagio, pa.ciclo_estagio, pa.pressao)
	Engine.time_scale = 2.0
	var el_h := 0
	var comuns := 0
	var vv := 0
	var t_amostra := 0.0
	# conta enquanto as ondas saem (as crias soltas pela matriz nunca são elite: ficam de fora da conta)
	while t_amostra < 120.0:
		await _segundos(2.0)
		t_amostra += 2.0
		var c_ag := 0
		for esp in 9:
			c_ag += int(sim.vivos_especie(esp))
		c_ag -= maxi(0, 18 * int(sim.vivos_especie(EnxameNo.MATRIZ)) - int(sim.crias_total()))  # as crias soltas
		var e_ag := int(sim.vivos_elite())
		_diz("    t %.0f: fase %d, %d vivos, %d comuns sem as crias, %d elites, fila %d, mortos %d" % [t_amostra, pa.fase, int(sim.vivos()), c_ag, e_ag, int(sim.na_fila()), int(sim.mortos())])
		if c_ag > comuns:
			comuns = c_ag
			el_h = e_ag
			vv = int(sim.vivos())
		if pa._ondas.is_empty() and int(sim.na_fila()) == 0:
			break
	Engine.time_scale = 1.0
	var frac := float(el_h) / maxf(1.0, float(comuns))
	_ok(el_h > 0 and absf(frac - parte) < 0.12, "a horda do estágio 4 devia ter uns %.0f%% de elites: %d de %d (%.0f%%)" % [parte * 100.0, el_h, comuns, frac * 100.0])
	_ok(int(sim.vivos_especie(EnxameNo.MATRIZ)) >= 1, "a horda do estágio 4 devia trazer matriz")
	_diz("  a horda do ciclo 14 no estágio 4 (%d insetos, a mistura %s): %d elites de %d comuns vivos, sem as crias (%.0f%%; a conta pede %.0f%%), %d vivos ao todo" % [pa.horda_total, str(mix), el_h, comuns, frac * 100.0, parte * 100.0, vv])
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
		print("ESTAGIO4 OK")
		j.fechar(0)
	else:
		print("ESTAGIO4 FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			_diz("  - " + f)
		j.fechar(1)


func fotografar(jogo: Jogo) -> void:
	j = jogo
	_montar()
	var b := j.base
	var pa := j.partida
	var sim: Object = j.enxame.sim
	var m := b.modulo.centro()
	pa.pesquisa.abertos.append_array(["antiaerea", "sensor", "torre_pesada"])
	pa.pesquisa.marcos = 3
	pa.estagio = 4
	var rumo_e := 0.6
	var dir_e := Vector3(sin(rumo_e), 0, cos(rumo_e))
	var lado_e := Vector3(dir_e.z, 0, -dir_e.x)
	for k in 3:
		_por("painel", m - dir_e * 10.0 + lado_e * (k * 4.0 - 4.0))
	var tp := _por("torre_pesada", m + dir_e * 11.0)
	_por("torre", m + dir_e * 12.0 - lado_e * 8.0)
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 55.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _segundos(1.5)
	if tp == null:
		j.fechar(1)
		return
	var tc := tp.centro()
	# a torre de perto, de dois lados
	await _vista("torre", tc + dir_e * 8.0 + lado_e * 6.5 + Vector3(0, 3.8, 0), tc + Vector3(0, 2.4, 0))
	await _vista("torre_tras", tc - dir_e * 3.5 + lado_e * 8.0 + Vector3(0, 5.0, 0), tc + Vector3(0, 2.4, 0))
	# atirando: o bando chegando, a granada no ar e o estouro
	var raio_b: float = sim.raio_base()
	var bando := tc + dir_e * 48.0
	bando.y = TerrenoTeste.altura(bando.x, bando.z)
	sim.soltar(45, bando, 7.0, EnxameNo.CORREDOR)
	sim.soltar(8, bando + lado_e * 6.0, 3.0, EnxameNo.COURACADO)
	var g0 := tp.granadas
	await _ate(func() -> bool: return tp.granadas > g0, 30.0)
	await _segundos(0.18)
	await _vista("tiro", tc - dir_e * 5.0 + lado_e * 8.0 + Vector3(0, 3.0, 0), tc + dir_e * 14.0 + Vector3(0, 3.0, 0), 2)
	var e0 := tp.estouros
	await _ate(func() -> bool: return tp.estouros > e0, 6.0)
	await _segundos(0.1)
	var alvo := tp.ultimo_estouro if tp.ultimo_estouro.is_finite() else bando
	await _vista("estouro", alvo - dir_e * 12.0 + lado_e * 9.0 + Vector3(0, 6.0, 0), alvo + Vector3(0, 1.0, 0), 2)
	await _segundos(1.0)
	await _vista("crateras", alvo - dir_e * 10.0 + lado_e * 6.0 + Vector3(0, 9.0, 0), alvo)
	sim.limpar()
	await _segundos(1.0)
	# as elites no meio dos comuns, de perto (longe da torre)
	var longe := _livre(rumo_e + PI * 0.6, raio_b + 30.0)
	sim.definir_elites(0.35)
	_onda(longe, 30, EnxameNo.CORREDOR)
	_onda(longe + Vector3(3, 0, 3), 8, EnxameNo.COURACADO)
	_onda(longe + Vector3(-3, 0, 3), 8, EnxameNo.FERRAO)
	await _segundos(1.0)
	sim.definir_elites(0.0)
	await _segundos(1.5)
	var i := _achar(EnxameNo.CORREDOR)
	var pc: Vector3 = sim.posicao(i) if i >= 0 else longe
	var fr := (m - pc)
	fr.y = 0.0
	fr = fr.normalized()
	var lad := Vector3(fr.z, 0, -fr.x)
	await _vista("elites", pc + fr * 9.0 + lad * 6.0 + Vector3(0, 4.0, 0), pc + Vector3(0, 0.8, 0))
	await _segundos(1.5)
	i = _achar(EnxameNo.CORREDOR)
	pc = sim.posicao(i) if i >= 0 else pc
	await _vista("elites_perto", pc + fr * 4.5 + lad * 3.0 + Vector3(0, 2.2, 0), pc + Vector3(0, 0.6, 0))
	sim.limpar()
	await _segundos(0.5)
	# a cor dos insetos em cada estágio (doc §127, a K4): o mesmo bando, sem elites
	_onda(longe, 24, EnxameNo.CORREDOR)
	_onda(longe + Vector3(3, 0, 3), 6, EnxameNo.COURACADO)
	_onda(longe + Vector3(-3, 0, 3), 6, EnxameNo.FERRAO)
	await _segundos(2.0)
	for e in range(1, 5):
		pa.estagio = e
		i = _achar(EnxameNo.CORREDOR)
		pc = sim.posicao(i) if i >= 0 else pc
		await _vista("cor_%d" % e, pc + fr * 7.0 + lad * 5.0 + Vector3(0, 3.4, 0), pc + Vector3(0, 0.7, 0), 4)
	pa.estagio = 4
	sim.limpar()
	await _segundos(0.5)
	# o menu do drone com a carta nova
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	j.drone.abrir()
	await _esperar(30)
	j.drone._escolher(VistaDrone.OPCOES.find("torre_pesada"))
	await _esperar(30)
	_n += 1
	await j.foto("estagio4_%d_menu" % _n)
	j.fechar(0)


func _vista(nome: String, de: Vector3, para: Vector3, quadros := 12) -> void:
	_n += 1
	var chao := TerrenoTeste.altura(de.x, de.z) + 0.6
	de.y = maxf(de.y, chao)
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	await _esperar(quadros)
	await j.foto("estagio4_%d_%s" % [_n, nome])


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame
