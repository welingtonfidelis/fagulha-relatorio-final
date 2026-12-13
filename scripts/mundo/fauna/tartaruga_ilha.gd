extends EspecieFauna
## A tartaruga-ilha (alagado, o gigante raro; relatório §310): a carapaça enorme, baixa, de placas, com cristais,
## fungos e moitas nas costas, quatro nadadeiras em remo e a cabeça pesada. Uma só no planeta, no lago mais fundo que
## houver longe da base (`casa_gigante`). Cochila quase toda debaixo d'água, parecendo uma ilha pequena: o casco sobe e
## desce devagar com a respiração e as nadadeiras balançam. De tempos em tempos (e quando a sonda chega, uma vez de
## longe e outra de perto) ronca, ergue a cabeça, olha para a sonda, solta um jato de vapor pelas narinas e volta a
## cochilar. Não foge de nada.
## O pivô do modelo fica na linha d'água de quando ela cochila (tools/fauna_alagado.py).

const NADS: Array[String] = ["Nadadeira_FE", "Nadadeira_FD", "Nadadeira_TE", "Nadadeira_TD"]
const LADO: Array[float] = [-1.0, 1.0, -1.0, 1.0]
const FUNDO := 1.3  # m: a fundura que o lago precisa ter no meio
const FUNDO_VOLTA := 0.75  # m: e em volta, a `VOLTA` m do meio (debaixo das nadadeiras)
const VOLTA := 5.5
const LONGE_BASE := 150.0
const ENTRE := Vector2(20.0, 40.0)  # s entre uma erguida e a outra
const SOBE := 2.0  # s erguendo a cabeça
const VAPOR_EM := 1.9  # s: o jato de vapor
const OLHA := 7.5  # s: até quando fica erguida
const DESCE := 3.6  # s baixando
const CABECA_BAIXA := -0.16  # rad: cochilando, a cabeça logo abaixo da água
const CABECA_ALTA := 0.6
const VE_LONGE := 100.0  # m: a sonda chegando a acorda uma vez
const VE_PERTO := 38.0  # m: e outra, de perto

const VAPOR_DIA := 0.95  # o claro do vapor (de noite, quase apagado: a imagem não recebe luz)
const VAPOR_NOITE := 0.32

var _malha_vapor: QuadMesh
var _rampa: Gradient
var _cresce: Curve


func _init(nome: String, b: String) -> void:
	super(nome, b)
	gigante = true
	bandos = 1
	por_bando = Vector2i(1, 1)
	espanta = 0.0
	foge_da_onda = false
	anima = 400.0
	desenho = 600.0
	sombra = ["Corpo", "Cabeca"]
	confere_solido = false  # (mora na água)


## Nunca se assusta.
func som_susto() -> String:
	return ""


# ---------------------------------------------------------------- o lago

func _fundura(x: float, z: float) -> float:
	return fauna.mundo.agua_nivel - fauna.chao(x, z)


## A menor fundura em volta de (x, z), a `VOLTA` m.
func _fundura_em_volta(x: float, z: float) -> float:
	var m := INF
	for k in 8:
		var a := k * TAU / 8.0
		m = minf(m, _fundura(x + cos(a) * VOLTA, z + sin(a) * VOLTA))
	return m


func casa_boa(q: Vector3) -> bool:
	return fauna.mundo.agua_nivel > -INF and _fundura(q.x, q.z) >= FUNDO and _fundura_em_volta(q.x, q.z) >= FUNDO_VOLTA


## O lago da tartaruga: varre o território de 16 em 16 m e fica com o ponto mais fundo (no meio e em volta) longe
## da base, dos lugares de estudo, dos ninhos e dos bandos; os mais perto da base valem um pouco mais (para ela ser
## achada).
## Sem lago fundo o bastante, fica no mais fundo que houver, e avisa.
func casa_gigante() -> Vector3:
	if fauna.mundo.agua_nivel == -INF:
		return Vector3.INF
	var melhor := Vector3.INF
	var nota := -INF
	var reserva := Vector3.INF
	var nota_reserva := 0.5  # (com menos de meio metro de água, nem de reserva)
	var lim := 900.0
	var t0 := Time.get_ticks_msec()
	var x := -lim
	while x <= lim:
		var z := -lim
		while z <= lim:
			var r := sqrt(x * x + z * z)
			if r > LONGE_BASE:
				var f := _fundura(x, z)
				if f > 0.5 and fauna.no_territorio(x, z):
					var volta := _fundura_em_volta(x, z)
					var serve := f >= FUNDO and volta >= FUNDO_VOLTA
					var n := volta + 0.3 * f - r * 0.0012
					var n_reserva := minf(f, volta + 0.4)
					# (a conta dos vizinhos por último: é a mais cara)
					if (serve and n > nota) or (melhor == Vector3.INF and n_reserva > nota_reserva):
						var q := Vector3(x, 0.0, z)
						if _longe_dos_lugares(q) and fauna.longe_dos_ninhos(q):
							if serve:
								nota = n
								melhor = q
							else:
								nota_reserva = n_reserva
								reserva = q
			z += 16.0
		x += 16.0
	if melhor == Vector3.INF:
		if reserva == Vector3.INF:
			print("FAUNA: tartaruga_ilha: o planeta não tem lago para ela")
			return Vector3.INF
		print("FAUNA: tartaruga_ilha: sem lago de %.1f m de fundura; fica no mais fundo que há" % FUNDO)
		melhor = reserva
	print("FAUNA: tartaruga_ilha: o lago a %d m da base, %.1f m de fundura no meio e %.1f m em volta (achado em %d ms)" % [
		roundi(Fauna._xz(melhor).length()), _fundura(melhor.x, melhor.z), _fundura_em_volta(melhor.x, melhor.z),
		Time.get_ticks_msec() - t0])
	return melhor


## Longe dos lugares de estudo e das casas dos bandos (os patinadores não passeiam por dentro dela).
func _longe_dos_lugares(q: Vector3) -> bool:
	for l in fauna.lugares:
		if Fauna._xz((l["pos"] as Vector3) - q).length() < 35.0:
			return false
	for bd in fauna.bandos:
		if Fauna._xz(bd.casa - q).length() < 40.0:
			return false
	return true


# ---------------------------------------------------------------- o bicho

## Carrega de antemão os sons e as imagens dos efeitos (na carga do planeta, e não no primeiro susto).
var _aquecido := false


func _aquecer() -> void:
	if _aquecido:
		return
	_aquecido = true
	for nome: String in ["fauna_tartaruga_ilha_ronco", "fauna_tartaruga_ilha_vapor"]:
		if ResourceLoader.exists(Som.PASTA % nome):
			Som.stream(nome)
	load(EfeitosTiro.PASTA % "circle_02")
	_malha_vapor = QuadMesh.new()
	_malha_vapor.size = Vector2(3.2, 3.2)
	_rampa = Gradient.new()
	_rampa.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	_rampa.offsets = PackedFloat32Array([0.0, 0.06, 0.45, 1.0])
	_cresce = Curve.new()
	_cresce.add_point(Vector2(0.0, 0.32))
	_cresce.add_point(Vector2(0.35, 0.6))
	_cresce.add_point(Vector2(1.0, 1.0))
	for claro: float in [VAPOR_DIA, VAPOR_NOITE]:
		_vapor_mat(claro)


func _vapor_mat(claro: float) -> StandardMaterial3D:
	return EfeitosTiro.mat("smoke_07", Color(claro, claro * 1.02, claro * 1.05, 0.62), false, true)


func vestir(b: Bicho) -> void:
	_aquecer()
	var nads: Array[Node3D] = []
	for nome in NADS:
		nads.append(b.partes[nome] as Node3D)
	b.dados = {"cab": b.partes["Cabeca"] as Node3D, "narina": b.partes["Narina"] as Node3D, "nads": nads, "ev": -1.0,
		"passo": 0, "ergue": 0.0, "olha": 0.0, "viu_longe": false, "viu_perto": false, "sopro": 3.0}
	b.t = fauna.rng.randf_range(6.0, 16.0)


func mover(b: Bicho, _bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var d: Dictionary = b.dados
	var ev: float = d["ev"]
	var dist := Fauna._xz(b.pos - s).length()
	var cab: Node3D = d["cab"]
	if ev < 0.0:
		# cochilando: a cada respiração, um anel largo abre na água em volta do casco
		var sopro: float = d["sopro"] - dt
		if sopro <= 0.0:
			sopro = fauna.rng.randf_range(6.0, 10.0)
			if Fauna._xz(b.pos - fauna.camera_pos()).length() < 180.0:
				EfeitosTiro.anel_agua(fauna, Vector3(b.pos.x, fauna.mundo.agua_nivel, b.pos.z), 9.0, 5.0,
						0.2 if fauna.noite() else 0.55)
		d["sopro"] = sopro
		b.t -= dt
		var acorda := b.t <= 0.0
		# a sonda chegando: ergue a cabeça para ver, uma vez de longe e outra de perto
		if dist < VE_LONGE:
			if not d["viu_longe"]:
				d["viu_longe"] = true
				acorda = true
		elif dist > VE_LONGE + 40.0:
			d["viu_longe"] = false
		if dist < VE_PERTO:
			if not d["viu_perto"]:
				d["viu_perto"] = true
				acorda = true
		elif dist > VE_PERTO + 25.0:
			d["viu_perto"] = false
		if acorda:
			ev = 0.0
			d["passo"] = 0
			b.estado = EXTRA
	else:
		ev += dt
		var passo_: int = d["passo"]
		if passo_ == 0 and ev > 0.25:
			# o ronco, e a água que abre em volta da cabeça que sobe
			d["passo"] = 1
			fauna.som("fauna_tartaruga_ilha_ronco", cab.global_position + Vector3.UP, -3.0, 220.0)
			_anel(cab, 7.0, 3.5)
		elif passo_ == 1 and ev > 1.3:
			d["passo"] = 2
			_anel(cab, 5.0, 3.0)
		elif passo_ == 2 and ev > VAPOR_EM:
			d["passo"] = 3
			_vapor(d["narina"], cab)
		elif passo_ == 3 and ev > OLHA + DESCE * 0.75:
			d["passo"] = 4
			_anel(cab, 6.0, 3.5)
		if ev > OLHA + DESCE:
			ev = -1.0
			b.t = fauna.rng.randf_range(ENTRE.x, ENTRE.y)
			b.estado = CALMO
	d["ev"] = ev
	var ergue := 0.0
	if ev >= 0.0:
		ergue = smoothstep(0.0, 1.0, ev / SOBE) if ev < OLHA else 1.0 - smoothstep(0.0, 1.0, (ev - OLHA) / DESCE)
	d["ergue"] = ergue
	# a cabeça: erguida, vira para a sonda
	var olha_alvo := 0.0
	if ergue > 0.3 and dist < 180.0:
		var para := s - b.pos
		olha_alvo = clampf(wrapf(atan2(-para.x, -para.z) - b.rumo, -PI, PI), -0.6, 0.6)
	var olha: float = lerpf(d["olha"], olha_alvo * ergue, 1.0 - exp(-1.3 * dt))
	d["olha"] = olha
	cab.rotation = Vector3(lerpf(CABECA_BAIXA, CABECA_ALTA, ergue) + 0.025 * sin(b.fase * 0.6), olha, 0.0)
	# as nadadeiras balançam devagar; com a cabeça erguida, sobem até quase a tona e remam
	var nads: Array[Node3D] = d["nads"]
	for i in 4:
		var f := b.fase * 0.45 + i * 1.9
		nads[i].rotation = Vector3(0.0, LADO[i] * (0.07 * sin(f * 0.8) + 0.16 * ergue * sin(b.fase * 1.1 + i)),
			LADO[i] * (0.04 + 0.04 * sin(f) + 0.15 * ergue))


func pousar(b: Bicho) -> void:
	var ergue: float = b.dados.get("ergue", 0.0)
	# o casco sobe e desce com a respiração (a ilha cresce e encolhe na linha d'água)
	var y := fauna.mundo.agua_nivel + 0.07 * sin(b.fase * 0.42) + 0.1 * ergue
	var base := Basis(Vector3.UP, b.rumo + 0.015 * sin(b.fase * 0.13)) * Basis(Vector3.RIGHT, 0.012 * sin(b.fase * 0.31) + 0.02 * ergue)
	b.no.global_transform = Transform3D(base, Vector3(b.pos.x, y, b.pos.z))


# ---------------------------------------------------------------- os efeitos

## Um anel grande que abre na água em volta da cabeça.
func _anel(cab: Node3D, raio_: float, tempo: float) -> void:
	var p := cab.global_transform * Vector3(0.0, 0.0, -2.0)
	EfeitosTiro.anel_agua(fauna, Vector3(p.x, fauna.mundo.agua_nivel, p.z), raio_, tempo, 0.3 if fauna.noite() else 0.8)


## O jato de vapor pelas narinas: para a frente e para cima, abrindo e subindo.
func _vapor(narina: Node3D, cab: Node3D) -> void:
	var claro := VAPOR_NOITE if fauna.noite() else VAPOR_DIA
	var dir := (Fauna._xz(-cab.global_basis.z).normalized() * 0.75 + Vector3.UP * 0.66).normalized()
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.4
	p.amount = 40
	p.lifetime = 3.2
	p.local_coords = false
	p.direction = dir
	p.spread = 8.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0.0, 0.9, 0.0)
	p.damping_min = 1.3
	p.damping_max = 2.2
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	p.scale_amount_curve = _cresce
	p.color_ramp = _rampa
	p.mesh = _malha_vapor
	p.material_override = _vapor_mat(claro)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.top_level = true
	p.position = narina.global_position
	p.emitting = true
	fauna.add_child(p)
	fauna.get_tree().create_timer(p.lifetime + 0.4).timeout.connect(p.queue_free)
	fauna.som("fauna_tartaruga_ilha_vapor", narina.global_position, -2.0, 220.0)
