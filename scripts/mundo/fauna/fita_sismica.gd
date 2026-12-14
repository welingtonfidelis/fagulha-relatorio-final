extends EspecieFauna
## A fita-sísmica (deserto, o gigante raro; relatório §318, no lugar da arraia-das-dunas): uma fita de 15 m feita de
## dez lajes retangulares soltas, uma atrás da outra, ligadas por uma membrana de energia laranja. Não tem nadadeiras
## nem cabeça: só a fenda sensorial acesa na frente da primeira laje. Uma só no planeta, longe da base. "Nada" meio
## enterrada na areia: uma onda corre pela fita e as lajes sobem e somem na areia uma atrás da outra, levantando um
## rastro de poeira. De tempos em tempos (e quando a sonda chega perto pela primeira vez) sai inteira num arco lento,
## de preferência por cima de uma duna, e mergulha de volta com um estouro de areia. Não foge de nada.
##
## Anda por código: a primeira laje segue um rumo que vira devagar atrás de pontos sorteados em volta da casa,
## desviando do que é sólido e alto (as agulhas, o arco, as costelas, as pedras grandes, os lugares e os ninhos), pela
## lista deles e sem raio da física. As outras seguem o caminho dela: a trilha guarda um ponto a cada meio metro (o
## chão e a altura do arco ali), e cada laje e cada membrana fica entre dois pontos dela.
##
## O modelo (tools/fauna_deserto.py): `Placa_01`…`Placa_10` (o pivô 1,5 m abaixo do meio da laje) e `Elo_1`…`Elo_9`
## (a membrana: o pivô no meio, esticada pela escala em Z).

const SOLIDOS: Array[String] = ["agulha0", "agulha1", "agulha2", "arco", "costelas", "costelas_grandes", "pedra0", "pedra1",
	"pedra2", "afloramento0", "afloramento1"]
const N := 10
const LAJE := 1.22  # m: o comprimento de cada laje
const VAO := 0.33  # m: a membrana entre duas
const COMP := N * LAJE + (N - 1) * VAO
const PIVO := 1.5  # m: o pivô da laje, abaixo do meio dela
const MEIA := 1.5  # m: a meia largura
const PASSEIO := 62.0  # m: o raio do passeio em volta da casa
const NADA := 4.4  # m/s
const VIRA := 0.3  # rad/s: o mais depressa que ela vira
const DEGRAU := 2.2  # m de desnível em 5 m: mais do que isto é parede (a beira de uma mesa), não duna
## A onda que corre pela fita: a altura do meio da laje em relação ao chão (a laje tem 0,4 m: no fundo da onda
## só o alto dela fica de fora; na crista, flutua inteira acima da areia).
const ONDA_MEIO := 0.12
const ONDA_ALTO := 0.42
const ONDA_COMP := 10.5  # m de crista a crista
const ONDA_VEL := 1.9  # rad/s
## O arco.
const ARCO_VAO := 25.0  # m do chão ao chão
const ARCO_ALTO := 5.4
const ARCO_V := 5.6  # m/s
## A trilha.
const PASSO := 0.5  # m entre dois pontos
const GUARDA := 48  # pontos (24 m: a fita e uma folga)
const POEIRA := Color(1.15, 0.84, 0.6)  # (as fumaças da Kenney são cinza e ralas: a cor passa de 1 para a areia ler)

var _obst: Array = []  # [x, z, raio] do que ela não atravessa
var _obst_pronto := false
var _rastro: CPUParticles3D
var _rastro_mat: StandardMaterial3D
var _quadro := 0  # o último quadro em que ela se mexeu
var _s0 := PackedFloat32Array()  # onde começa e acaba cada laje, em metros atrás da frente
var _pts := PackedVector3Array()  # os pontos da fita neste quadro (a frente e o fim de cada laje)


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
	sombra = []
	for k in N:
		sombra.append("Placa_%02d" % (k + 1))
		_s0.append(k * (LAJE + VAO))
		_s0.append(k * (LAJE + VAO) + LAJE)
	_pts.resize(N * 2)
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


# ---------------------------------------------------------------- a fita

func vestir(b: Bicho) -> void:
	if not _obst_pronto:
		_achar_obstaculos()
	var d := b.dados
	var lajes: Array = []
	for k in N:
		lajes.append(b.partes.get("Placa_%02d" % (k + 1)))
	var elos: Array = []
	for k in N - 1:
		elos.append(b.partes.get("Elo_%d" % (k + 1)))
	d["lajes"] = lajes
	d["elos"] = elos
	d["casa"] = b.pos
	d["ponto"] = b.pos
	d["ponto_t"] = 0.0
	d["gira"] = 0.0  # rad/s agora
	d["desvio"] = 0.0
	d["olha_t"] = 0.0
	d["perto"] = []
	d["perto_t"] = 0.0
	d["arco_em"] = fauna.rng.randf_range(14.0, 26.0)
	d["u"] = -1.0  # a fração do arco da frente (-1: nadando)
	d["viu"] = false  # a sonda já chegou perto (o arco de quem a recebe)
	d["sai"] = -1000.0  # o caminho andado quando a frente saiu da areia, e quando voltou
	d["entra"] = -1000.0
	d["sai_p"] = b.pos
	d["entra_p"] = b.pos
	d["fim_fora"] = false  # a ponta de trás ainda não mergulhou
	b.vel = NADA
	# a trilha: reta atrás da frente, no chão
	var frente := Vector3(-sin(b.rumo), 0.0, -cos(b.rumo))
	var trilha := PackedVector3Array()
	var arco := PackedFloat32Array()
	trilha.resize(GUARDA)
	arco.resize(GUARDA)
	var n0 := GUARDA - 1
	for i in GUARDA:
		var q := b.pos - frente * PASSO * (n0 - i)
		trilha[i] = Vector3(q.x, fauna.chao(q.x, q.z), q.z)
		arco[i] = 0.0
	d["trilha"] = trilha
	d["arco"] = arco
	d["n"] = n0  # o último ponto guardado (o caminho andado ali é n × PASSO)
	d["andou"] = n0 * PASSO
	_fazer_rastro()


## O rastro de poeira: um emissor só, que fica onde a fita rasga a areia.
func _fazer_rastro() -> void:
	if is_instance_valid(_rastro):
		return
	var p := CPUParticles3D.new()
	p.name = "RastroFita"
	p.amount = 120
	p.lifetime = 6.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(MEIA * 0.9, 0.15, 2.6)
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.4
	p.gravity = Vector3(0.0, 0.1, 0.0)
	p.damping_min = 0.4
	p.damping_max = 0.9
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.1
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.35))
	curva.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = curva
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 3.0)
	_rastro_mat = EfeitosTiro.mat("smoke_07", POEIRA, false, true).duplicate() as StandardMaterial3D
	q.material = _rastro_mat
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = desenho
	p.top_level = true
	fauna.add_child(p)
	_rastro = p
	fauna.get_tree().process_frame.connect(_vigiar)


## Longe da câmera a `Fauna` deixa a fita parada: o rastro para com ela.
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
	var andou := float(d["andou"])
	if u < 0.0:
		_nadar(b, d, dt, frente, s)
	else:
		# o arco: reto, sem virar
		b.vel = move_toward(b.vel, ARCO_V, 1.5 * dt)
		u += b.vel * dt / ARCO_VAO
		d["gira"] = lerpf(float(d["gira"]), 0.0, minf(1.0, 2.0 * dt))  # (a virada em que vinha se desfaz no ar)
		if u >= 1.0:
			u = -1.0
			d["arco_em"] = fauna.rng.randf_range(26.0, 44.0)
			d["ponto_t"] = 0.0
			d["entra"] = andou
			d["entra_p"] = b.pos
			d["fim_fora"] = true
			_estouro(b.pos, 1.0)
			_som("fauna_fita_sismica_mergulho", b.pos, -3.0)
		d["u"] = u
	var anda := b.vel * dt
	b.pos += frente * anda
	andou += anda
	d["andou"] = andou
	# a trilha: um ponto novo a cada `PASSO` m
	var n := int(d["n"])
	if andou >= (n + 1) * PASSO:
		n += 1
		d["n"] = n
		var trilha: PackedVector3Array = d["trilha"]
		var arcos: PackedFloat32Array = d["arco"]
		trilha[n % GUARDA] = Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z), b.pos.z)
		arcos[n % GUARDA] = _arco(u)
	_pose(b, d, u, andou)


## A altura do arco na fração `u` (0 nadando).
func _arco(u: float) -> float:
	return ARCO_ALTO * 4.0 * u * (1.0 - u) if u > 0.0 else 0.0


## Nadando: o rumo atrás do ponto do passeio, desviando do que é sólido; e a hora do arco.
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
			var folga := float(o[2]) + MEIA + 3.0
			if adiante < -4.0 or adiante > 34.0 + folga:
				continue
			var de_lado := rel.dot(direita)
			if absf(de_lado) < folga:
				# vira para o lado de onde o obstáculo não está, mais forte quanto mais perto e mais de frente
				var forca := (1.0 - clampf(adiante / (34.0 + folga), 0.0, 1.0)) * (1.0 - absf(de_lado) / folga)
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
		# a hora do arco: a fita inteira já na areia, o caminho reto livre, de preferência com o chão subindo (a duna)
		var espera := float(d["arco_em"])
		var longe_sonda := Fauna._xz(b.pos - s).length()
		if not bool(d["viu"]) and longe_sonda < 105.0:
			d["viu"] = true
			espera = minf(espera, 7.0)
			d["paciencia"] = 2.0  # (quem chega vê o arco daí a pouco, com duna ou sem)
		elif bool(d["viu"]) and longe_sonda > 170.0:
			d["viu"] = false
		espera -= 0.2
		d["arco_em"] = espera
		if espera <= 0.0 and not bool(d["fim_fora"]) and absf(desvio) < 0.05 and _reto_livre(b.pos, frente, casa):
			var sobe := fauna.chao(b.pos.x + frente.x * 9.0, b.pos.z + frente.z * 9.0) - fauna.chao(b.pos.x, b.pos.z)
			if sobe > 0.35 or espera < -float(d.get("paciencia", 7.0)):
				d["paciencia"] = 7.0
				d["u"] = 0.0
				d["sai"] = float(d["andou"])
				d["sai_p"] = b.pos
				_estouro(b.pos, 0.7)
				_som("fauna_fita_sismica", b.pos, 0.0)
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


## O caminho reto do arco está livre: sem nada sólido na faixa, em chão bom e dentro do passeio.
func _reto_livre(p: Vector3, frente: Vector3, casa: Vector3) -> bool:
	var longe := ARCO_VAO + 8.0
	var fim := p + frente * longe
	if Fauna._xz(fim - casa).length() > PASSEIO + 14.0:
		return false
	if _degrau(p, frente, ceili(longe / 5.0)) >= DEGRAU:
		return false
	var direita := Vector3(-frente.z, 0.0, frente.x)
	for o: Array in _obst:
		var rel := Vector3(float(o[0]) - p.x, 0.0, float(o[1]) - p.z)
		var adiante := rel.dot(frente)
		if adiante > -6.0 and adiante < longe + 6.0 and absf(rel.dot(direita)) < float(o[2]) + MEIA + 3.0:
			return false
	return true


## As lajes e as membranas pela trilha: cada ponto da fita fica `s` m atrás da frente, no chão guardado ali, com a
## onda que corre por ela e a altura do arco de quando a frente passou.
func _pose(b: Bicho, d: Dictionary, u: float, andou: float) -> void:
	var trilha: PackedVector3Array = d["trilha"]
	var arcos: PackedFloat32Array = d["arco"]
	var n := int(d["n"])
	var base := n * PASSO
	var frente := Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z), b.pos.z)
	var arco_f := _arco(u)
	var resto := maxf(andou - base, 0.001)
	var fase := b.fase * ONDA_VEL
	var k_onda := TAU / ONDA_COMP
	var baixo := 99.0  # a laje mais perto do chão (onde o rastro fica)
	b.no.global_position = frente
	for i in N * 2:
		var s := _s0[i]
		var tau := andou - s
		var p: Vector3
		var ar: float
		if tau >= base:
			var f := (tau - base) / resto
			p = trilha[n % GUARDA].lerp(frente, f)
			ar = lerpf(arcos[n % GUARDA], arco_f, f)
		else:
			var x := tau / PASSO
			var j := int(x)
			var f := x - j
			p = trilha[j % GUARDA].lerp(trilha[(j + 1) % GUARDA], f)
			ar = lerpf(arcos[j % GUARDA], arcos[(j + 1) % GUARDA], f)
		# a onda morre no arco (a fita sai inteira) e é menor na frente (a fenda fica quase sempre de fora)
		var fora := clampf(ar / 1.2, 0.0, 1.0)
		var onda := ONDA_MEIO + ONDA_ALTO * sin(k_onda * s - fase) * minf(1.0, 0.35 + s / 5.0)
		p.y += lerpf(onda, 0.25, fora) + ar
		_pts[i] = p
	# as lajes
	var lajes: Array = d["lajes"]
	var lado_antes := Vector3.ZERO
	var elos: Array = d["elos"]
	var gira := float(d["gira"])
	for k in N:
		var a := _pts[k * 2]
		var c := _pts[k * 2 + 1]
		var z := (c - a).normalized()
		var x := Vector3.UP.cross(z).normalized()
		# (inclina para dentro da curva, mais na frente)
		x = x.rotated(z, gira * 0.5 * (1.0 - k / float(N)))
		var y := z.cross(x)
		var meio := (a + c) * 0.5
		(lajes[k] as Node3D).global_transform = Transform3D(Basis(x, y, z), meio - y * PIVO)
		if k > 0:
			# a membrana, do fim da laje da frente até o começo desta
			var e0 := _pts[k * 2 - 1]
			var ez := a - e0
			var longo := maxf(ez.length(), 0.01)
			ez /= longo
			var ex := (lado_antes + x).normalized()
			var ey := ez.cross(ex).normalized()
			ex = ey.cross(ez)
			(elos[k - 1] as Node3D).global_transform = Transform3D(Basis(ex, ey, ez * (longo / VAO)), (e0 + a) * 0.5)
		lado_antes = x
		if k >= 6:
			baixo = minf(baixo, absf(meio.y - fauna.chao(meio.x, meio.z)))
	# o rastro: onde a fita rasga a areia (saindo no arco, entrando depois dele, ou no fim dela nadando)
	if is_instance_valid(_rastro):
		var onde := _pts[N * 2 - 6]
		var solta := baixo < 1.0
		var sai := float(d["sai"])
		var entra := float(d["entra"])
		if andou - sai < COMP:
			onde = d["sai_p"]
			solta = true
		elif andou - entra < COMP and entra > sai:
			onde = d["entra_p"]
			solta = true
		elif bool(d["fim_fora"]) and entra > sai:
			# a ponta de trás acabou de mergulhar
			d["fim_fora"] = false
			_estouro(d["entra_p"], 0.5)
		elif u >= 0.0 or bool(d["fim_fora"]):
			solta = false
		_rastro.global_transform = Transform3D(Basis(Vector3.UP, b.rumo), Vector3(onde.x, fauna.chao(onde.x, onde.z) + 0.4, onde.z))
		_rastro.emitting = solta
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
	EfeitosTiro._leva(fauna, q, "smoke_10", cor, false, int(18 * forca), 2.6, 4.0, Vector2(2.5, 7.0) * forca, Vector3(0, -1.5, 0), 80.0, 2.2)
	EfeitosTiro._leva(fauna, q, "smoke_02", cor, false, int(8 * forca), 3.2, 5.0, Vector2(1.0, 3.0), Vector3(0, 0.3, 0), 60.0, 2.0)
	EfeitosTiro._leva(fauna, q, "dirt_02", Color(cor.r * 0.6, cor.g * 0.55, cor.b * 0.5), false, int(16 * forca), 1.6, 0.5,
		Vector2(4.0, 10.0), Vector3(0, -16.0, 0), 55.0, 0.8)


func _som(nome: String, p: Vector3, db: float) -> void:
	if ResourceLoader.exists(Som.PASTA % nome):
		Som.toque3d(fauna, nome, p + Vector3.UP * 2.0, db, 40.0, 420.0)


func pousar(_b: Bicho) -> void:
	pass  # (a pose é de `mover`, laje por laje)


func espantar(_bd: Fauna.Bando, _de: Vector3) -> void:
	pass
