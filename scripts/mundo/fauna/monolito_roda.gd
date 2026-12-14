extends EspecieFauna
## O monólito-roda (deserto, comum; relatório §318, no lugar do tatu-pedra): um anel de pé, grosso, de seis placas de
## pedra iguais em volta de um furo vazio. Não tem cabeça nem patas: anda devagar sobre três roletes pequenos que saem
## da placa de baixo. De tempos em tempos para, desce até encostar no chão e escuta a vibração dele: as placas
## pulsam uma atrás da outra em volta do anel. Com a sonda perto (ou uma onda nascendo), as seis placas se fecham sobre
## o furo, o miolo acende em âmbar, os roletes recolhem e ele sai rolando sobre a borda, como um pneu ladeira abaixo:
## o caminho é sorteado na hora do susto, passo a passo pela encosta do chão (o empurrão é para longe de quem
## assustou; no plano, é só ele), e para onde um raio da física acha algo sólido. Parada, a roda fica fechada e acesa
## até o sossego; aí abre e os roletes descem.
##
## O modelo (tools/fauna_deserto.py): `Anel` (o pivô no meio da roda: gira em X para rolar) com `Placa_1`…`Placa_6`
## (cada uma se afasta do meio, aberta), `Forro`, `Nucleo` (o miolo aceso, que cresce de 0 a 1 ao fechar) e `Sombra`;
## `Trem` (os garfos, que sobem para dentro da placa de baixo) com `Rolete_1`…`Rolete_3` (giram em X). As seis placas
## são iguais: a roda aberta sempre volta a um múltiplo de 60° sem ninguém notar.

const RAIO := 0.52  # m: a roda fechada
const ABRE := 0.09  # m: o quanto cada placa se afasta do meio, aberta
const FOLGA := 0.14  # m: a altura dos roletes (a roda aberta não encosta no chão)
const BASE := Vector3(0.0, -1.6, 0.0)  # o pivô das placas no `Anel` (tools/fauna_deserto.py, MR_BASE)
const R_ROLETE := 0.085
const SEXTO := TAU / 6.0
const DT_ROLA := 0.12  # s: o passo da conta do caminho da roda
const PERTO := 55.0  # m da câmera: mais longe, sem os detalhes (o pulso das placas, os roletes, a poeira)
const ESCUTA := 2.4  # s: a escuta do chão, ao parar
const POEIRA := Color(0.78, 0.62, 0.46, 0.55)

var _dir: Array[Vector3] = []  # para onde cada placa se afasta, no plano da roda
var _tem_abre := false
var _tem_bate := false


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 6)
	espalha = 6.0
	espanta = 15.0
	passo = Vector2(0.5, 0.0)
	sossego = 7.0
	desenho = 170.0
	sombra = []  # (a `Sombra` do modelo, posta em `vestir`)
	for k in 6:
		_dir.append(Vector3(0.0, -cos(k * SEXTO), sin(k * SEXTO)))
	_tem_abre = ResourceLoader.exists(Som.PASTA % "fauna_monolito_roda_abre")
	_tem_bate = ResourceLoader.exists(Som.PASTA % "fauna_monolito_roda_bate")


func vestir(b: Bicho) -> void:
	var d := b.dados
	d["anel"] = b.partes.get("Anel")
	d["nucleo"] = b.partes.get("Nucleo")
	d["trem"] = b.partes.get("Trem")
	var placas: Array = []
	for k in 6:
		placas.append(b.partes.get("Placa_%d" % (k + 1)))
	d["placas"] = placas
	d["roletes"] = [b.partes.get("Rolete_1"), b.partes.get("Rolete_2"), b.partes.get("Rolete_3")]
	d["tam"] = fauna.rng.randf_range(0.9, 1.2)
	d["f"] = 0.0  # 0 aberta nos roletes, 1 a roda fechada
	d["f_posto"] = -1.0
	d["rola"] = 0.0  # rad que a roda já rolou
	d["gira"] = 0.0  # rad dos roletes
	d["posto"] = false
	d["espera"] = 0.0
	d["ct"] = 0.0
	d["caminho"] = PackedVector3Array()
	d["poeira_t"] = 0.0
	d["escuta"] = ESCUTA + fauna.rng.randf_range(0.0, 6.0)  # s desde que parou (a escuta é o começo da parada)
	d["bateu"] = true
	d["desce"] = 0.0  # m: o quanto desceu para escutar
	d["pulso"] = 0.0  # a força do pulso das placas
	var so := b.partes.get("Sombra") as MeshInstance3D
	if so:
		so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	(d["nucleo"] as Node3D).visible = false


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var d := b.dados
	b.fase += dt
	match b.estado:
		CALMO:
			b.t -= dt
			_escutar(b, d, dt)
			if b.t <= 0.0 and float(d["escuta"]) >= ESCUTA:
				b.alvo = fauna.perto_da_casa(bd, b.pos, self)
				if Fauna._xz(b.alvo - b.pos).length() > 0.5:
					b.estado = ANDA
					b.vel = 0.0
				else:
					b.t = fauna.rng.randf_range(3.0, 8.0)
		ANDA:
			var anda := ir(b, passo.x * float(d["tam"]), dt, 0.8)
			d["posto"] = false
			d["gira"] = float(d["gira"]) + anda / (R_ROLETE * float(d["tam"]))
			d["pulso"] = 0.25 if _perto(b.pos, PERTO) else 0.0
			if Fauna._xz(b.alvo - b.pos).length() < 0.3:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(3.0, 9.0)
				d["escuta"] = 0.0
				d["bateu"] = false
		FOGE:
			d["posto"] = false
			d["espera"] = float(d["espera"]) - dt
			if float(d["espera"]) > 0.0:
				return
			var f := float(d["f"])
			if f < 1.0:
				d["f"] = minf(1.0, f + dt / 0.25)
				return
			_rolar(b, d, dt)
		ESCONDIDO:
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0:
				b.estado = EXTRA
				# (as seis placas são iguais: a volta que falta até um múltiplo de 60° é a única que se vê)
				d["rola"] = fposmod(float(d["rola"]) + SEXTO * 0.5, SEXTO) - SEXTO * 0.5
				if _tem_abre and _perto(b.pos, PERTO):
					Som.toque3d(fauna, "fauna_monolito_roda_abre", b.pos + Vector3.UP * 0.5, -12.0, 5.0, 60.0)
		EXTRA:  # abrindo: as placas soltam, os roletes descem e a roda sobe neles
			d["posto"] = false
			d["f"] = maxf(0.0, float(d["f"]) - dt / 0.9)
			d["rola"] = move_toward(float(d["rola"]), 0.0, 1.4 * dt)
			if float(d["f"]) <= 0.0:
				d["rola"] = 0.0
				b.estado = CALMO
				b.t = fauna.rng.randf_range(2.0, 5.0)
				d["escuta"] = 0.0
				d["bateu"] = false


## A escuta do chão, no começo de cada parada: a roda desce até encostar, bate e as placas pulsam em volta.
func _escutar(b: Bicho, d: Dictionary, dt: float) -> void:
	var t := float(d["escuta"])
	var perto := _perto(b.pos, PERTO)
	if t >= ESCUTA:
		# parada de vez: só o pulso fraco, de perto
		if perto:
			d["pulso"] = 0.18
			d["posto"] = false
		elif float(d["pulso"]) != 0.0 or float(d["desce"]) != 0.0:
			d["pulso"] = 0.0
			d["desce"] = 0.0
			d["posto"] = false
		return
	t += dt
	d["escuta"] = t
	d["posto"] = false
	var baixo := smoothstep(0.25, 0.5, t) * (1.0 - smoothstep(ESCUTA - 0.5, ESCUTA - 0.1, t))
	d["desce"] = FOLGA * baixo
	d["pulso"] = 0.18 + 0.82 * baixo
	if not bool(d["bateu"]) and t >= 0.5:
		d["bateu"] = true
		if perto:
			if _tem_bate and _perto(b.pos, 40.0):
				Som.toque3d(fauna, "fauna_monolito_roda_bate", b.pos + Vector3.UP * 0.2, -11.0, 4.0, 45.0)
			EfeitosTiro._leva(fauna, Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.08, b.pos.z), "smoke_10", POEIRA,
				false, 3, 0.9, 0.5, Vector2(0.4, 1.0), Vector3(0, 0.3, 0), 80.0, 1.6)


## A roda segue o caminho sorteado no susto.
func _rolar(b: Bicho, d: Dictionary, dt: float) -> void:
	var pts: PackedVector3Array = d["caminho"]
	d["ct"] = float(d["ct"]) + dt
	var u := float(d["ct"]) / DT_ROLA
	var i := int(u)
	if i >= pts.size() - 1:
		if pts.size() > 0:
			b.pos = pts[pts.size() - 1]
		b.estado = ESCONDIDO
		b.vel = 0.0
		return
	var antes := b.pos
	b.pos = pts[i].lerp(pts[i + 1], u - i)
	var anda := b.pos - antes
	var passo_m := anda.length()
	b.vel = passo_m / maxf(dt, 0.001)
	d["rola"] = float(d["rola"]) + passo_m / (RAIO * float(d["tam"]))
	if passo_m > 0.001:
		b.rumo = lerp_angle(b.rumo, atan2(-anda.x, -anda.z), minf(1.0, 10.0 * dt))
	# a poeira da roda
	d["poeira_t"] = float(d["poeira_t"]) - dt
	if float(d["poeira_t"]) <= 0.0 and b.vel > 1.5 and _perto(b.pos, PERTO):
		d["poeira_t"] = 0.35
		EfeitosTiro._leva(fauna, Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.15, b.pos.z), "smoke_10", POEIRA,
			false, 3, 0.9, 0.8, Vector2(0.3, 0.9), Vector3(0, 0.5, 0), 60.0, 2.0)


func pousar(b: Bicho) -> void:
	var d := b.dados
	if bool(d["posto"]):
		return
	d["posto"] = b.estado == ESCONDIDO or (b.estado == CALMO and float(d["escuta"]) >= ESCUTA and float(d["pulso"]) == 0.0)
	var f := float(d["f"])
	var tam := float(d["tam"])
	var chao := fauna.chao(b.pos.x, b.pos.z)
	# (aberta, deita um pouco pelo chão; fechada, roda de pé)
	var base := fauna.assentar(Basis(Vector3.UP, b.rumo), b.pos, 0.6 * (1.0 - f))
	b.no.global_transform = Transform3D(base.scaled(Vector3.ONE * tam), Vector3(b.pos.x, chao, b.pos.z))
	var e := f * f * (3.0 - 2.0 * f)
	var anel: Node3D = d["anel"]
	var desce := float(d["desce"]) * (1.0 - e)
	anel.position.y = lerpf(RAIO + ABRE + FOLGA, RAIO, e) - desce + 0.12 * sin(PI * f)  # (o pulinho de fechar)
	anel.rotation = Vector3(-float(d["rola"]), 0.0, 0.0)
	# as placas: afastadas do meio, com o pulso que corre em volta do anel
	var placas: Array = d["placas"]
	var pulso := float(d["pulso"]) * (1.0 - e)
	var aberto := ABRE * (1.0 - e)
	if pulso > 0.0:
		var w := b.fase * 5.0
		for k in 6:
			(placas[k] as Node3D).position = BASE + _dir[k] * (aberto + 0.05 * pulso * maxf(0.0, sin(w - k * SEXTO)))
	elif f != float(d["f_posto"]) or float(d.get("pulso_posto", 0.0)) != 0.0:
		for k in 6:
			(placas[k] as Node3D).position = BASE + _dir[k] * aberto
	d["pulso_posto"] = pulso
	if f != float(d["f_posto"]):
		d["f_posto"] = f
		var nucleo: Node3D = d["nucleo"]
		nucleo.visible = e > 0.02
		if nucleo.visible:
			nucleo.scale = Vector3.ONE * e
	# os roletes: recolhem para dentro da placa de baixo (na escuta, só o quanto a roda desce)
	var trem: Node3D = d["trem"]
	trem.visible = f < 0.9
	if trem.visible:
		trem.position.y = 0.17 * e + desce * 0.75
		if b.estado == ANDA:
			var gira := Vector3(-float(d["gira"]), 0.0, 0.0)
			for r: Node3D in d["roletes"]:
				r.rotation = gira


func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b: Bicho in bd.bichos:
		var d := b.dados
		if b.estado == FOGE and (d["caminho"] as PackedVector3Array).size() > 2:
			continue  # já está rolando
		var dir := fauna.fugir_de(b.pos, de)
		var melhor := _caminho(b.pos, dir)
		for a: float in [0.9, -0.9, 1.9, -1.9]:
			if melhor.size() >= 12:
				break
			var outro := _caminho(b.pos, dir.rotated(Vector3.UP, a))
			if outro.size() > melhor.size():
				melhor = outro
		d["caminho"] = melhor
		d["ct"] = 0.0
		d["espera"] = fauna.rng.randf_range(0.0, 0.35) if float(d["f"]) < 1.0 else 0.0
		d["desce"] = 0.0
		d["pulso"] = 0.0
		d["escuta"] = ESCUTA
		b.estado = FOGE
		b.t = 0.0
		if _perto(b.pos, PERTO):
			EfeitosTiro._leva(fauna, Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.2, b.pos.z), "smoke_10", POEIRA,
				false, 4, 0.8, 0.8, Vector2(0.5, 1.4), Vector3(0, 0.6, 0), 75.0, 1.8)


## O caminho da roda a partir de `p0`, empurrada para `dir`: a encosta a acelera, o atrito a segura. Um ponto a cada
## `DT_ROLA` s; acaba onde ela para, onde sai do território ou onde um raio acha algo sólido.
func _caminho(p0: Vector3, dir: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array([Vector3(p0.x, 0.0, p0.z)])
	var v := dir * 6.2
	var p := pts[0]
	var certo := 0  # o último ponto conferido
	for i in 72:
		var n := fauna.normal(p.x, p.z)
		v += Vector3(n.x, 0.0, n.z) * (15.0 * DT_ROLA)
		v -= v * (0.55 * DT_ROLA)
		var vel := v.length()
		if vel > 9.5:
			v *= 9.5 / vel
		if i > 5 and vel < 0.8:
			break
		p += v * DT_ROLA
		pts.append(p)
		if i % 5 == 4:
			if not _vale(pts[certo], p):
				pts.resize(certo + 1)
				return pts
			certo = pts.size() - 1
	if pts.size() - 1 > certo and not _vale(pts[certo], pts[pts.size() - 1]):
		pts.resize(certo + 1)
	return pts


func _vale(a: Vector3, b: Vector3) -> bool:
	return fauna.no_territorio(b.x, b.z) and fauna.agua(b.x, b.z) == -INF and fauna.passa(a, b)


func _perto(p: Vector3, r: float) -> bool:
	var c := fauna.camera_pos()
	var dx := p.x - c.x
	var dz := p.z - c.z
	return dx * dx + dz * dz < r * r
