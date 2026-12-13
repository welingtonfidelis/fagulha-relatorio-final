extends EspecieFauna
## A arraia-das-dunas (deserto, o gigante raro; relatório §310): a pipa larga e chata, de 14 m de envergadura, com
## duas fitas compridas na cauda e as fendas laranja acesas nas beiras. Uma só no planeta, longe da base. Nada
## meio enterrada na areia, batendo as asas devagar (um seno na rotação dos nós) e levantando um rastro de poeira;
## de tempos em tempos (e quando a sonda chega perto pela primeira vez) sai inteira num salto lento, de preferência
## subindo uma duna, e mergulha de volta com um estouro de areia. Não foge de nada.
##
## Anda por código: um rumo que vira devagar atrás de pontos sorteados em volta da casa, desviando do que é sólido e
## alto (as agulhas, o arco, as costelas, as pedras grandes, os lugares e os ninhos), pela lista deles e sem raio da
## física. A altura e a inclinação vêm do chão (cinco leituras por quadro).
##
## O modelo (tools/fauna_deserto.py): `Corpo`, `Asa_E/D` com a `Ponta_E/D` filha, `Fita_E1`…`Fita_E4` e `Fita_D1`…
## (cada gomo filho do anterior).

const SOLIDOS: Array[String] = ["agulha0", "agulha1", "agulha2", "arco", "costelas", "costelas_grandes", "pedra0", "pedra1",
	"pedra2", "afloramento0", "afloramento1"]
const MEIA := 7.2  # m: a meia envergadura
const PASSEIO := 62.0  # m: o raio do passeio em volta da casa
const NADA := 4.6  # m/s
const VIRA := 0.38  # rad/s: o mais depressa que ela vira
const AFUNDA := 0.32  # m: o quanto a barriga fica dentro da areia, nadando
const DEGRAU := 2.2  # m de desnível em 5 m: mais do que isto é parede (a beira de uma mesa), não duna
const SALTO_T := 5.4  # s: o salto lento
const SALTO_H := 5.2  # m
const SALTO_V := 6.2  # m/s
const POEIRA := Color(0.82, 0.64, 0.46)

var _obst: Array = []  # [x, z, raio] do que ela não atravessa
var _obst_pronto := false
var _rastro: CPUParticles3D
var _rastro_mat: StandardMaterial3D
var _quadro := 0  # o último quadro em que ela se mexeu


func _init(nome: String, b: String) -> void:
	super(nome, b)
	gigante = true
	bandos = 1
	por_bando = Vector2i(1, 1)
	espanta = 0.0
	foge_da_onda = false
	anima = 400.0
	desenho = 600.0
	rampa_max = 26.0
	sombra = ["Corpo", "Asa_E", "Asa_D", "Ponta_E", "Ponta_D"]
	confere_solido = false  # (nada na areia: passa por cima das pedras baixas)


func som_susto() -> String:
	return ""


# ---------------------------------------------------------------- onde mora

func _achar_obstaculos() -> void:
	_obst_pronto = true
	for d: Dictionary in fauna.pecas(SOLIDOS):
		var p: Vector3 = d["pos"]
		if float(d["topo"]) - fauna.chao(p.x, p.z) > 0.9:
			_obst.append([p.x, p.z, clampf(float(d["raio"]), 1.0, 9.0)])
	for l: Dictionary in fauna.lugares:
		var p: Vector3 = l["pos"]
		_obst.append([p.x, p.z, 14.0])
	if fauna.ninhos:
		for n: Dictionary in fauna.ninhos.lista:
			var p: Vector3 = n["pos"]
			_obst.append([p.x, p.z, 26.0])


## Quantos obstáculos a menos de `r` m de `q` (contando o raio deles).
func _cheio(q: Vector3, r: float) -> int:
	var n := 0
	for o: Array in _obst:
		var dx := float(o[0]) - q.x
		var dz := float(o[1]) - q.z
		var rr := r + float(o[2])
		if dx * dx + dz * dz < rr * rr:
			n += 1
	return n


## O maior degrau do chão de `p` na direção `dir`, em `n` passos de 5 m (99 fora do território ou na água).
func _degrau(p: Vector3, dir: Vector3, n: int) -> float:
	var maior := 0.0
	var antes := fauna.chao(p.x, p.z)
	for k in n:
		var q := p + dir * 5.0 * (k + 1)
		if not fauna.no_territorio(q.x, q.z) or fauna.agua(q.x, q.z) > -INF:
			return 99.0
		var h := fauna.chao(q.x, q.z)
		maior = maxf(maior, absf(h - antes))
		antes = h
	return maior


## Dá para nadar reto de `a` até `b`: sem degrau forte no chão.
func _suave(a: Vector3, b: Vector3) -> bool:
	var d := Fauna._xz(b - a)
	var longe := d.length()
	if longe < 1.0:
		return true
	return _degrau(a, d / longe, ceili(longe / 5.0)) < DEGRAU


## A casa: uma planície aberta (as mesas e as encostas fortes ficam de fora), a mais de 150 m da base mesmo no canto
## do passeio, com o mínimo de coisa sólida em volta (a melhor de umas dezenas de sorteios).
func casa_gigante() -> Vector3:
	if not _obst_pronto:
		_achar_obstaculos()
	var melhor := Vector3.INF
	var nota := INF
	for t in 120:
		var a := fauna.rng.randf() * TAU
		var borda: float = fauna.mundo.raio_serra(cos(a) * 200.0, sin(a) * 200.0)
		var r_max := borda - PASSEIO - 30.0
		var r_min := 150.0 + PASSEIO
		if r_max < r_min:
			r_min = maxf(150.0, r_max - 5.0)
		var r := fauna.rng.randf_range(r_min, maxf(r_min + 1.0, r_max))
		var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if not fauna.chao_bom(q.x, q.z, 14.0) or _cheio(q, 12.0) > 0:
			continue
		# o chão do passeio: em quantos dos doze rumos ela nada até a beira sem degrau
		var ruim := 0
		for k in 12:
			var dir := Vector3(cos(k * TAU / 12.0), 0.0, sin(k * TAU / 12.0))
			if _degrau(q, dir, int(PASSEIO / 5.0)) >= DEGRAU:
				ruim += 1
		var n := _cheio(q, PASSEIO) * 1.0 + ruim * 4.0
		if n < nota:
			nota = n
			melhor = q
	return melhor


# ---------------------------------------------------------------- o bicho

func vestir(b: Bicho) -> void:
	if not _obst_pronto:
		_achar_obstaculos()
	var d := b.dados
	d["asas"] = [b.partes.get("Asa_E"), b.partes.get("Asa_D"), b.partes.get("Ponta_E"), b.partes.get("Ponta_D")]
	var fitas: Array = []
	for lado: String in ["E", "D"]:
		for k in 4:
			fitas.append(b.partes.get("Fita_%s%d" % [lado, k + 1]))
	d["fitas"] = fitas
	d["casa"] = b.pos
	d["ponto"] = b.pos
	d["ponto_t"] = 0.0
	d["gira"] = 0.0  # rad/s agora
	d["desvio"] = 0.0
	d["olha_t"] = 0.0
	d["perto"] = []
	d["perto_t"] = 0.0
	d["salto_em"] = fauna.rng.randf_range(14.0, 26.0)
	d["u"] = -1.0  # a fração do salto (-1: nadando)
	d["viu"] = false  # a sonda já chegou perto (o salto de quem a recebe)
	d["y"] = fauna.chao(b.pos.x, b.pos.z)
	d["frente"] = 0.0
	d["lado"] = 0.0
	d["mergulhou"] = true
	b.vel = NADA
	_fazer_rastro()


## O rastro de poeira: um emissor só, atrás dela, ao longo da envergadura.
func _fazer_rastro() -> void:
	if is_instance_valid(_rastro):
		return
	var p := CPUParticles3D.new()
	p.name = "RastroArraia"
	p.amount = 64
	p.lifetime = 4.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(MEIA * 0.75, 0.15, 1.2)
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0.0, 0.12, 0.0)
	p.damping_min = 0.4
	p.damping_max = 0.9
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.9
	p.scale_amount_max = 1.9
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.35))
	curva.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = curva
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(3.6, 3.6)
	_rastro_mat = EfeitosTiro.mat("smoke_07", POEIRA, false, true).duplicate() as StandardMaterial3D
	q.material = _rastro_mat
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = desenho
	p.top_level = true
	fauna.add_child(p)
	_rastro = p
	fauna.get_tree().process_frame.connect(_vigiar)


## Longe da câmera a `Fauna` deixa a arraia parada: o rastro para com ela.
func _vigiar() -> void:
	if not is_instance_valid(_rastro):
		# (o planeta foi desmontado: solta o sinal, que seguraria esta espécie viva)
		var arvore := Engine.get_main_loop() as SceneTree
		if arvore and arvore.process_frame.is_connected(_vigiar):
			arvore.process_frame.disconnect(_vigiar)
	elif _rastro.emitting and Engine.get_process_frames() - _quadro > 3:
		_rastro.emitting = false


func mover(b: Bicho, _bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var d := b.dados
	b.fase += dt
	_quadro = Engine.get_process_frames()
	var frente := Vector3(-sin(b.rumo), 0.0, -cos(b.rumo))
	var u := float(d["u"])
	if u < 0.0:
		_nadar(b, d, dt, frente, s)
	else:
		# o salto: reto, sem virar
		u += dt / SALTO_T
		b.vel = move_toward(b.vel, SALTO_V, 2.0 * dt)
		d["gira"] = lerpf(float(d["gira"]), 0.0, minf(1.0, 2.0 * dt))  # (a virada em que vinha se desfaz no ar)
		if u > 0.9 and not bool(d["mergulhou"]):
			d["mergulhou"] = true
			_estouro(b.pos + frente * 3.0, 1.0)
			_som("fauna_arraia_dunas_mergulho", b.pos, -3.0)
		if u >= 1.0:
			u = -1.0
			d["salto_em"] = fauna.rng.randf_range(24.0, 42.0)
			d["ponto_t"] = 0.0
		d["u"] = u
	b.pos += frente * b.vel * dt
	_pose(b, d, dt, frente)


## Nadando: o rumo atrás do ponto do passeio, desviando do que é sólido; e a hora do salto.
func _nadar(b: Bicho, d: Dictionary, dt: float, frente: Vector3, s: Vector3) -> void:
	b.vel = move_toward(b.vel, NADA, 1.0 * dt)
	var casa: Vector3 = d["casa"]
	# os obstáculos por perto (a lista curta, refeita de vez em quando)
	d["perto_t"] = float(d["perto_t"]) - dt
	if float(d["perto_t"]) <= 0.0:
		d["perto_t"] = 4.0
		var lista: Array = []
		for o: Array in _obst:
			var dx := float(o[0]) - b.pos.x
			var dz := float(o[1]) - b.pos.z
			if dx * dx + dz * dz < 80.0 * 80.0:
				lista.append(o)
		d["perto"] = lista
	# o ponto do passeio
	d["ponto_t"] = float(d["ponto_t"]) - dt
	var ponto: Vector3 = d["ponto"]
	if float(d["ponto_t"]) <= 0.0 or Fauna._xz(ponto - b.pos).length() < 14.0:
		ponto = _novo_ponto(b, casa, frente)
		d["ponto"] = ponto
		d["ponto_t"] = 45.0
	# olhar adiante, cinco vezes por segundo
	d["olha_t"] = float(d["olha_t"]) - dt
	if float(d["olha_t"]) <= 0.0:
		d["olha_t"] = 0.2
		var direita := Vector3(-frente.z, 0.0, frente.x)
		var desvio := 0.0
		for o: Array in d["perto"]:
			var rel := Vector3(float(o[0]) - b.pos.x, 0.0, float(o[1]) - b.pos.z)
			var adiante := rel.dot(frente)
			var folga := float(o[2]) + MEIA + 2.0
			if adiante < -4.0 or adiante > 38.0 + folga:
				continue
			var de_lado := rel.dot(direita)
			if absf(de_lado) < folga:
				# vira para o lado de onde o obstáculo não está, mais forte quanto mais perto e mais de frente
				var forca := (1.0 - clampf(adiante / (38.0 + folga), 0.0, 1.0)) * (1.0 - absf(de_lado) / folga)
				desvio += (1.0 if de_lado >= 0.0 else -1.0) * forca * 2.4
		# o chão adiante: com degrau forte (a beira de uma mesa, uma encosta), vira para o lado mais suave
		if _degrau(b.pos, frente, 3) >= DEGRAU:
			var esq := _degrau(b.pos, frente.rotated(Vector3.UP, 0.8), 3)
			var dir := _degrau(b.pos, frente.rotated(Vector3.UP, -0.8), 3)
			if esq >= DEGRAU and dir >= DEGRAU:
				desvio += 2.2 if float(d["gira"]) >= 0.0 else -2.2  # (sem saída dos dois lados: segue virando)
			else:
				desvio += 1.6 if esq <= dir else -1.6
		if Fauna._xz(b.pos - casa).length() > PASSEIO + 18.0:
			d["ponto"] = casa
			d["ponto_t"] = 20.0
		d["desvio"] = clampf(desvio, -2.4, 2.4)
		# a hora do salto: o caminho reto livre, de preferência com o chão subindo (a duna)
		var espera := float(d["salto_em"])
		var longe_sonda := Fauna._xz(b.pos - s).length()
		if not bool(d["viu"]) and longe_sonda < 105.0:
			d["viu"] = true
			espera = minf(espera, 1.2)
			d["paciencia"] = 2.0  # (quem chega vê o salto logo, com duna ou sem)
		elif bool(d["viu"]) and longe_sonda > 170.0:
			d["viu"] = false
		espera -= 0.2
		d["salto_em"] = espera
		if espera <= 0.0 and absf(desvio) < 0.05 and _reto_livre(b.pos, frente, casa):
			var sobe := fauna.chao(b.pos.x + frente.x * 9.0, b.pos.z + frente.z * 9.0) - fauna.chao(b.pos.x, b.pos.z)
			if sobe > 0.35 or espera < -float(d.get("paciencia", 7.0)):
				d["paciencia"] = 7.0
				d["u"] = 0.0
				d["mergulhou"] = false
				_estouro(b.pos, 0.7)
				_som("fauna_arraia_dunas", b.pos, 0.0)
	# o rumo: atrás do ponto, mais o desvio; a virada tem peso
	var para := Fauna._xz(ponto - b.pos)
	var quer := atan2(-para.x, -para.z)
	# (o desvio positivo: o obstáculo está à direita, e ela vira à esquerda, que é o rumo crescendo)
	var falta := clampf(angle_difference(b.rumo, quer) + float(d["desvio"]), -PI, PI)
	var gira := clampf(falta * 0.8, -VIRA, VIRA)
	d["gira"] = lerpf(float(d["gira"]), gira, minf(1.0, 1.6 * dt))
	b.rumo += float(d["gira"]) * dt


## Um ponto novo do passeio: em volta da casa, em chão bom, de preferência sem pedir meia-volta.
func _novo_ponto(b: Bicho, casa: Vector3, frente: Vector3) -> Vector3:
	var melhor := casa
	var nota := -INF
	for t in 10:
		var a := fauna.rng.randf() * TAU
		var q := casa + Vector3(cos(a), 0.0, sin(a)) * fauna.rng.randf_range(0.35, 1.0) * PASSEIO
		if not fauna.chao_bom(q.x, q.z, rampa_max) or _cheio(q, 9.0) > 0:
			continue
		var para := Fauna._xz(q - b.pos)
		if para.length() < 30.0 or not _suave(b.pos, q):
			continue
		var n := para.normalized().dot(frente) + fauna.rng.randf() * 0.6
		if n > nota:
			nota = n
			melhor = q
	return melhor


## O caminho reto do salto está livre: sem nada sólido na faixa, em chão bom e dentro do passeio.
func _reto_livre(p: Vector3, frente: Vector3, casa: Vector3) -> bool:
	var longe := SALTO_V * SALTO_T + 8.0
	var fim := p + frente * longe
	if Fauna._xz(fim - casa).length() > PASSEIO + 14.0:
		return false
	if _degrau(p, frente, ceili(longe / 5.0)) >= DEGRAU:
		return false
	var direita := Vector3(-frente.z, 0.0, frente.x)
	for o: Array in _obst:
		var rel := Vector3(float(o[0]) - p.x, 0.0, float(o[1]) - p.z)
		var adiante := rel.dot(frente)
		if adiante > -6.0 and adiante < longe + 6.0 and absf(rel.dot(direita)) < float(o[2]) + MEIA + 1.5:
			return false
	return true


## A altura, a inclinação pelo chão, as asas e as fitas.
func _pose(b: Bicho, d: Dictionary, dt: float, frente: Vector3) -> void:
	var u := float(d["u"])
	var direita := Vector3(-frente.z, 0.0, frente.x)
	var x := b.pos.x
	var z := b.pos.z
	var chao := fauna.chao(x, z)
	var h_f := fauna.chao(x + frente.x * 4.0, z + frente.z * 4.0)
	var h_t := fauna.chao(x - frente.x * 4.0, z - frente.z * 4.0)
	var h_d := fauna.chao(x + direita.x * 4.5, z + direita.z * 4.5)
	var h_e := fauna.chao(x - direita.x * 4.5, z - direita.z * 4.5)
	var t := b.fase
	var fora := 0.0  # 0 nadando, 1 no alto do salto
	var tomba := clampf(atan2(h_f - h_t, 8.0), -0.4, 0.4)
	var alto := -AFUNDA + 0.12 * sin(t * 0.9)
	if u >= 0.0:
		var arco := 4.0 * u * (1.0 - u)
		fora = smoothstep(0.0, 0.35, arco)
		alto = lerpf(alto, 0.0, fora) + SALTO_H * arco
		tomba += atan2(SALTO_H * 4.0 * (1.0 - 2.0 * u), SALTO_V * SALTO_T) * 0.9
	# a inclinação segue o chão com atraso (o corpo é grande)
	d["frente"] = lerpf(float(d["frente"]), tomba, minf(1.0, 2.5 * dt))
	d["lado"] = lerpf(float(d["lado"]), clampf(atan2(h_d - h_e, 9.0), -0.3, 0.3) + float(d["gira"]) * 0.35, minf(1.0, 2.0 * dt))
	d["y"] = lerpf(float(d["y"]), (chao + h_f + h_t) / 3.0, minf(1.0, 4.0 * dt))
	var base := Basis(Vector3.UP, b.rumo) * Basis(Vector3.RIGHT, float(d["frente"])) * Basis(Vector3.BACK, float(d["lado"]))
	b.no.global_transform = Transform3D(base, Vector3(x, float(d["y"]) + alto, z))
	# as asas: a onda vai do casco para a ponta
	var w := t * 1.45
	var a1 := lerpf(0.04, 0.16, fora) + lerpf(0.11, 0.26, fora) * sin(w)
	var a2 := lerpf(0.07, 0.2, fora) + lerpf(0.2, 0.34, fora) * sin(w - 1.0)
	var asas: Array = d["asas"]
	(asas[0] as Node3D).rotation = Vector3(0.0, 0.0, -a1)
	(asas[1] as Node3D).rotation = Vector3(0.0, 0.0, a1)
	(asas[2] as Node3D).rotation = Vector3(0.0, 0.0, -a2)
	(asas[3] as Node3D).rotation = Vector3(0.0, 0.0, a2)
	# as fitas: a onda corre para a ponta; no ar, pendem
	var fitas: Array = d["fitas"]
	var gira := float(d["gira"])
	for k in 8:
		var i := k % 4
		var lado := 1.0 if k < 4 else -1.0
		var onda := sin(t * 2.1 - i * 0.95 + (0.0 if k < 4 else 0.6))
		(fitas[k] as Node3D).rotation = Vector3(0.05 * sin(t * 1.3 - i * 0.8) + (0.16 if i == 0 else 0.07) * fora - (float(d["frente"]) * 0.5 if i == 0 else 0.0),
			(0.1 + 0.05 * i) * onda - gira * 0.5 + (0.05 * lado if i == 0 else 0.0), 0.0)
	# o rastro
	if is_instance_valid(_rastro):
		_rastro.global_transform = Transform3D(Basis(Vector3.UP, b.rumo), Vector3(x, chao + 0.4, z) - frente * 2.5)
		_rastro.emitting = fora < 0.25
		if Engine.get_process_frames() % 120 == 0:
			var dn := fauna.dia_noite()
			var claro: float = lerpf(0.3, 1.0, dn.luz) if dn else 1.0
			_rastro_mat.albedo_color = Color(POEIRA.r * claro, POEIRA.g * claro, POEIRA.b * claro, 1.0)


## O estouro de areia de sair e de mergulhar.
func _estouro(p: Vector3, forca: float) -> void:
	var dn := fauna.dia_noite()
	var claro: float = lerpf(0.3, 1.0, dn.luz) if dn else 1.0
	var cor := Color(POEIRA.r * claro, POEIRA.g * claro, POEIRA.b * claro, 0.7)
	var q := Vector3(p.x, fauna.chao(p.x, p.z) + 0.5, p.z)
	EfeitosTiro._leva(fauna, q, "smoke_10", cor, false, int(22 * forca), 2.8, 5.0, Vector2(3.0, 8.0) * forca, Vector3(0, -1.5, 0), 80.0, 2.2)
	EfeitosTiro._leva(fauna, q, "smoke_02", cor, false, int(10 * forca), 3.4, 6.5, Vector2(1.0, 3.0), Vector3(0, 0.3, 0), 60.0, 2.0)
	EfeitosTiro._leva(fauna, q, "dirt_02", Color(cor.r * 0.6, cor.g * 0.55, cor.b * 0.5), false, int(20 * forca), 1.6, 0.6,
		Vector2(5.0, 12.0), Vector3(0, -16.0, 0), 55.0, 0.8)


func _som(nome: String, p: Vector3, db: float) -> void:
	if ResourceLoader.exists(Som.PASTA % nome):
		Som.toque3d(fauna, nome, p + Vector3.UP * 2.0, db, 40.0, 420.0)


func pousar(_b: Bicho) -> void:
	pass  # (a pose é de `mover`, com a inclinação e a altura do salto)


func espantar(_bd: Fauna.Bando, _de: Vector3) -> void:
	pass
