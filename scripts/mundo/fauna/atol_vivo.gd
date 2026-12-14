extends EspecieFauna
## O atol-vivo (alagado, o gigante raro; relatório §318, no lugar da tartaruga-ilha da §310): a plataforma baixa e
## larga de seis lados, coberta de placas de seis lados, cristais e fungos, com três chaminés nas costas e quatro
## estabilizadores curtos dos lados. Não tem cabeça nem pescoço. Um só no planeta, no lago mais fundo que houver
## longe da base (`casa_gigante`). Fica quase todo debaixo d'água, parecendo uma formação de rocha: as placas
## respiram devagar, cada grupo no seu tempo, e os estabilizadores balançam. De tempos em tempos (e quando a sonda
## chega, uma vez de longe e outra de perto) ronca, solta um jato de vapor por cada chaminé, uma atrás da outra,
## afunda um palmo e volta devagar. Não foge de nada.
## O pivô do modelo fica na linha d'água de quando ele descansa (tools/fauna_alagado.py).

const FUNDO := 1.3  # m: a fundura que o lago precisa ter no meio
const FUNDO_VOLTA := 0.8  # m: e em volta, a `VOLTA` m do meio (debaixo da beira e dos estabilizadores)
const VOLTA := 6.5
const LONGE_BASE := 150.0
const ENTRE := Vector2(20.0, 40.0)  # s entre uma soltada de vapor e a outra
const JATOS: Array[float] = [0.9, 1.6, 2.3]  # s: quando cada chaminé solta o vapor
const AFUNDA := 0.22  # m que ele afunda depois dos jatos
const AFUNDA_DE := 1.0  # s: começa a afundar
const AFUNDA_ATE := 5.5  # s: chegou ao fundo
const SOBE_DE := 9.5  # s: começa a voltar
const SOBE_ATE := 18.0  # s: voltou
const VE_LONGE := 100.0  # m: a sonda chegando o faz soltar vapor uma vez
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
	sombra = ["Corpo", "Chamine_1", "Chamine_2", "Chamine_3", "Placas_A", "Placas_B", "Placas_C"]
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


## O lago do atol: varre o território de 16 em 16 m e fica com o ponto mais fundo (no meio e em volta) longe da
## base, dos lugares de estudo, dos ninhos e dos bandos; os mais perto da base valem um pouco mais (para ele ser
## achado).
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
			print("FAUNA: atol_vivo: o planeta não tem lago para ele")
			return Vector3.INF
		print("FAUNA: atol_vivo: sem lago de %.1f m de fundura; fica no mais fundo que há" % FUNDO)
		melhor = reserva
	print("FAUNA: atol_vivo: o lago a %d m da base, %.1f m de fundura no meio e %.1f m em volta (achado em %d ms)" % [
		roundi(Fauna._xz(melhor).length()), _fundura(melhor.x, melhor.z), _fundura_em_volta(melhor.x, melhor.z),
		Time.get_ticks_msec() - t0])
	return melhor


## Longe dos lugares de estudo e das casas dos bandos (as bóias não passeiam por dentro dele).
func _longe_dos_lugares(q: Vector3) -> bool:
	for l in fauna.lugares:
		if Fauna._xz((l["pos"] as Vector3) - q).length() < 35.0:
			return false
	for bd in fauna.bandos:
		if Fauna._xz(bd.casa - q).length() < 40.0:
			return false
	return true


# ---------------------------------------------------------------- a criatura

## Carrega de antemão os sons e as imagens dos efeitos (na carga do planeta, e não no primeiro jato).
var _aquecido := false


func _aquecer() -> void:
	if _aquecido:
		return
	_aquecido = true
	for nome: String in ["fauna_atol_vivo_ronco", "fauna_atol_vivo_vapor"]:
		if ResourceLoader.exists(Som.PASTA % nome):
			Som.stream(nome)
	load(EfeitosTiro.PASTA % "circle_02")
	_malha_vapor = QuadMesh.new()
	_malha_vapor.size = Vector2(3.0, 3.0)
	_rampa = Gradient.new()
	_rampa.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	_rampa.offsets = PackedFloat32Array([0.0, 0.06, 0.45, 1.0])
	_cresce = Curve.new()
	_cresce.add_point(Vector2(0.0, 0.3))
	_cresce.add_point(Vector2(0.35, 0.6))
	_cresce.add_point(Vector2(1.0, 1.0))
	for claro: float in [VAPOR_DIA, VAPOR_NOITE]:
		_vapor_mat(claro)


func _vapor_mat(claro: float) -> StandardMaterial3D:
	return EfeitosTiro.mat("smoke_07", Color(claro, claro * 1.02, claro * 1.05, 0.62), false, true)


func vestir(b: Bicho) -> void:
	_aquecer()
	var chamines: Array[Node3D] = []
	var bocas: Array[Node3D] = []
	var estabs: Array[Node3D] = []
	var eixos: Array[Vector3] = []
	var placas: Array[Node3D] = []
	for k in 3:
		chamines.append(b.partes["Chamine_%d" % (k + 1)] as Node3D)
		bocas.append(b.partes["Boca_%d" % (k + 1)] as Node3D)
		placas.append(b.partes["Placas_%s" % "ABC"[k]] as Node3D)
	for k in 4:
		var e := b.partes["Estab_%d" % (k + 1)] as Node3D
		estabs.append(e)
		# o estabilizador gira em volta do lado do casco em que está preso
		eixos.append(Vector3.UP.cross(Fauna._xz(e.position).normalized()))
	b.dados = {"chamines": chamines, "bocas": bocas, "estabs": estabs, "eixos": eixos, "placas": placas, "ev": -1.0,
		"passo": 0, "afundado": 0.0, "coice": [0.0, 0.0, 0.0], "viu_longe": false, "viu_perto": false, "sopro": 3.0}
	b.t = fauna.rng.randf_range(6.0, 16.0)


func mover(b: Bicho, _bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var d: Dictionary = b.dados
	var ev: float = d["ev"]
	var dist := Fauna._xz(b.pos - s).length()
	var coice: Array = d["coice"]
	var chamines: Array[Node3D] = d["chamines"]
	if ev < 0.0:
		# descansando: a cada respiração, um anel largo abre na água em volta do casco
		var sopro: float = d["sopro"] - dt
		if sopro <= 0.0:
			sopro = fauna.rng.randf_range(6.0, 10.0)
			_anel(b, 10.0, 5.0, 0.7)
		d["sopro"] = sopro
		b.t -= dt
		var solta := b.t <= 0.0
		# a sonda chegando: solta o vapor uma vez de longe e outra de perto
		if dist < VE_LONGE:
			if not d["viu_longe"]:
				d["viu_longe"] = true
				solta = true
		elif dist > VE_LONGE + 40.0:
			d["viu_longe"] = false
		if dist < VE_PERTO:
			if not d["viu_perto"]:
				d["viu_perto"] = true
				solta = true
		elif dist > VE_PERTO + 25.0:
			d["viu_perto"] = false
		if solta:
			ev = 0.0
			d["passo"] = 0
			b.estado = EXTRA
			# o ronco, lá de dentro
			fauna.som("fauna_atol_vivo_ronco", b.no.global_position + Vector3.UP, -3.0, 220.0)
			_anel(b, 9.0, 3.5, 1.0)
	else:
		ev += dt
		var passo_: int = d["passo"]
		if passo_ < 3 and ev > JATOS[passo_]:
			# o jato de cada chaminé, uma atrás da outra; a chaminé dá o coice
			d["passo"] = passo_ + 1
			coice[passo_] = 1.0
			var bocas: Array[Node3D] = d["bocas"]
			_vapor(chamines[passo_], bocas[passo_])
		elif passo_ == 3 and ev > AFUNDA_DE + 1.6:
			d["passo"] = 4
			_anel(b, 13.0, 4.5, 1.0)  # a água que fecha em volta de quem afunda
		elif passo_ == 4 and ev > SOBE_DE + 1.5:
			d["passo"] = 5
			_anel(b, 11.0, 5.0, 0.8)
		if ev > SOBE_ATE:
			ev = -1.0
			b.t = fauna.rng.randf_range(ENTRE.x, ENTRE.y)
			b.estado = CALMO
	d["ev"] = ev
	var afundado := 0.0
	if ev >= 0.0:
		afundado = smoothstep(AFUNDA_DE, AFUNDA_ATE, ev) if ev < SOBE_DE else 1.0 - smoothstep(SOBE_DE, SOBE_ATE, ev)
	d["afundado"] = afundado
	# as chaminés: o coice do jato (encolhe e volta)
	for k in 3:
		var c: float = coice[k]
		if c > 0.0:
			c = maxf(0.0, c - dt / 1.4)
			coice[k] = c
			var aperta := sin(PI * c) * c
			chamines[k].scale = Vector3(1.0 + 0.05 * aperta, 1.0 - 0.1 * aperta, 1.0 + 0.05 * aperta)
	# as placas respiram devagar, cada grupo no seu tempo; os estabilizadores balançam e, afundando, apertam a água
	var placas: Array[Node3D] = d["placas"]
	for k in 3:
		placas[k].position.y = 0.04 * sin(b.fase * 0.5 + k * TAU / 3.0)
	var estabs: Array[Node3D] = d["estabs"]
	var eixos: Array[Vector3] = d["eixos"]
	for k in 4:
		estabs[k].basis = Basis(eixos[k], 0.06 * sin(b.fase * 0.55 + k * 1.9) - 0.1 * afundado)


func pousar(b: Bicho) -> void:
	var afundado: float = b.dados.get("afundado", 0.0)
	# sobe e desce de leve com a respiração (a formação de rocha cresce e encolhe na linha d'água)
	var y := fauna.mundo.agua_nivel + 0.05 * sin(b.fase * 0.42) - AFUNDA * afundado
	var base := Basis(Vector3.UP, b.rumo + 0.012 * sin(b.fase * 0.13)) * Basis(Vector3.RIGHT, 0.008 * sin(b.fase * 0.31))
	b.no.global_transform = Transform3D(base, Vector3(b.pos.x, y, b.pos.z))


# ---------------------------------------------------------------- os efeitos

## Um anel grande que abre na água em volta do casco (só a menos de 180 m de quem olha).
func _anel(b: Bicho, raio_: float, tempo: float, forca: float) -> void:
	if Fauna._xz(b.pos - fauna.camera_pos()).length() > 180.0:
		return
	EfeitosTiro.anel_agua(fauna, Vector3(b.pos.x, fauna.mundo.agua_nivel, b.pos.z), raio_, tempo,
			forca * (0.3 if fauna.noite() else 0.8))


## O jato de vapor de uma chaminé: para cima, no rumo dela, abrindo e subindo.
func _vapor(chamine: Node3D, boca: Node3D) -> void:
	var claro := VAPOR_NOITE if fauna.noite() else VAPOR_DIA
	var dir := (boca.global_position - chamine.global_position).normalized()
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.5
	p.amount = 46
	p.lifetime = 3.4
	p.local_coords = false
	p.direction = dir
	p.spread = 6.0
	p.initial_velocity_min = 7.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector3(0.0, 0.9, 0.0)
	p.damping_min = 1.4
	p.damping_max = 2.4
	p.angle_max = 360.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.45
	p.scale_amount_curve = _cresce
	p.color_ramp = _rampa
	p.mesh = _malha_vapor
	p.material_override = _vapor_mat(claro)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.top_level = true
	p.position = boca.global_position
	p.emitting = true
	fauna.add_child(p)
	fauna.get_tree().create_timer(p.lifetime + 0.4).timeout.connect(p.queue_free)
	fauna.som("fauna_atol_vivo_vapor", boca.global_position, -3.0, 220.0)
