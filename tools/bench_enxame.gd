extends SceneTree
## Mede a simulação do enxame sem janela (doc §22, Etapa 0).
##   godot --headless --path . -s tools/bench_enxame.gd -- 20000
## Solta N corredores em 8 pontos a 230 m do centro, num chão de 512 m com morros e paredes, e mede o passo
## enquanto eles chegam ao alvo e ao robô. Depois mede tiros (segmento) e estouros (área).

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 20000
	if not ClassDB.class_exists("Enxame"):
		print("FALHOU: a extensão Enxame não carregou")
		quit(1)
		return
	var e: Object = ClassDB.instantiate("Enxame")
	e.configurar(n, 1500, 6000)
	var nx := 256
	var passo := 2.0
	var o := -256.0
	var alt := PackedFloat32Array()
	alt.resize(nx * nx)
	for j in nx:
		for i in nx:
			var x := o + (i + 0.5) * passo
			var z := o + (j + 0.5) * passo
			alt[j * nx + i] = 4.0 * sin(x * 0.03) * cos(z * 0.025) + 2.0 * sin(z * 0.07)
	e.definir_chao(o, o, passo, nx, nx, alt)
	# Um anel de muro com quatro vãos em volta do alvo, como uma base.
	for k in 4:
		var a := k * PI * 0.5
		var c := Vector2(cos(a), sin(a)) * 40.0
		var t := Vector2(-sin(a), cos(a))
		var p0 := c - t * 40.0
		var p1 := c - t * 6.0
		e.bloquear(minf(p0.x, p1.x) - 1, minf(p0.y, p1.y) - 1, maxf(p0.x, p1.x) + 1, maxf(p0.y, p1.y) + 1, true)
	e.definir_alvos(PackedVector3Array([Vector3.ZERO]))
	e.definir_robo(Vector3(60, 0, 10), false)
	for k in 8:
		var a := k * TAU / 8.0
		e.soltar(n / 8, Vector3(cos(a), 0, sin(a)) * 230.0, 25.0, 0)

	# 70 s de jogo: os primeiros ~40 s eles atravessam o mapa; no fim, estão amontoados no muro e no alvo.
	var chegando := PackedFloat32Array()
	var amontoados := PackedFloat32Array()
	var tick := 0
	while tick < 1400:
		e.passo(0.05)
		var ms: float = e.ms_passo()
		if e.vivos() >= n and chegando.size() < 300:
			chegando.append(ms)
		if tick >= 1100:
			amontoados.append(ms)
		tick += 1
	print("ENXAME n=%d vivos=%d ticks=%d" % [n, e.vivos(), tick])
	print("  passo atravessando o mapa: %s" % _resumo(chegando))
	print("  passo amontoados no fim:   %s" % _resumo(amontoados))
	print("  campo de fluxo: %.2f ms" % e.ms_campo())
	print("  dano no alvo %.0f, no robô %.0f" % [e.tirar_dano_alvo(), e.tirar_dano_robo()])

	# Tiros: 2000 segmentos de 2 m atravessando a massa perto do alvo.
	var t0 := Time.get_ticks_usec()
	var acertos := 0
	for s in 2000:
		var a := s * 0.0031
		var de := Vector3(cos(a) * 50.0, 0.5, sin(a) * 50.0)
		var ate := de.move_toward(Vector3(0, 0.5, 0), 60.0)
		var r: Dictionary = e.segmento(de, ate, 0.1, 1.0)
		if not r.is_empty():
			acertos += 1
	var ms_tiros := (Time.get_ticks_usec() - t0) / 1000.0
	# Estouros: 200 áreas de 5 m.
	t0 = Time.get_ticks_usec()
	var mortos_area := 0
	for s in 200:
		var a := s * 0.37
		mortos_area += e.area(Vector3(cos(a) * 45.0, 0.5, sin(a) * 45.0), 5.0, 3.6)
	var ms_area := (Time.get_ticks_usec() - t0) / 1000.0
	print("  2000 tiros de 60 m: %.2f ms (%d acertos)" % [ms_tiros, acertos])
	print("  200 estouros de 5 m: %.2f ms (%d mortos)" % [ms_area, mortos_area])
	e.passo(0.05)
	print("  depois dos tiros: vivos %d, mortos %d, carcaças %d" % [e.vivos(), e.mortos(), e.carcacas()])
	print("BENCH OK")
	quit()


func _resumo(t: PackedFloat32Array) -> String:
	if t.is_empty():
		return "sem amostras"
	var o := t.duplicate()
	o.sort()
	var soma := 0.0
	for v in o:
		soma += v
	return "média %.2f ms, p95 %.2f ms, pico %.2f ms (%d ticks)" % [soma / o.size(), o[int(o.size() * 0.95)], o[o.size() - 1], o.size()]
