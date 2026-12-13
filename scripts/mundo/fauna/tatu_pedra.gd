extends EspecieFauna
## O tatu-pedra (deserto, comum; relatório §310): a carapaça de quatro gomos grossos cor de areia e ferrugem, quatro
## patas curtas e a cabeça em cone, sem olhos. Anda devagar farejando o chão. Com a sonda perto (ou uma onda
## nascendo), fecha os gomos numa bola e rola ladeira abaixo: o caminho da bola é sorteado na hora do susto, passo a
## passo pela encosta do chão (o empurrão é para longe de quem assustou; no plano, é só ele), e para onde um raio da
## física acha algo sólido. Parada, a bola espera o sossego para abrir.
##
## O modelo (tools/fauna_deserto.py): `Casco` (o pivô no meio da esfera) com `Gomo_1`…`Gomo_4` (cada um gira em X: um
## por baixo do outro aberto, a volta inteira fechado), `Miolo` (a barriga, com a `Cabeca` e as `Pata_*`, que somem
## dentro da bola) e `Sombra` (a bola simples que faz a sombra de todos).

const RAIO := 0.336  # m: a bola fechada
const ABERTO: Array[float] = [-0.785, -0.117, 0.553, 1.222]  # rad em X de cada gomo, andando
const FECHADO: Array[float] = [-2.356, -0.785, 0.785, 2.356]
const C_ABERTO := 0.17  # m: a altura do meio do casco aberto
const ESCALA := Vector3(1.0, 0.88, 1.28)  # o casco aberto é mais comprido e mais baixo que a bola
const DT_ROLA := 0.12  # s: o passo da conta do caminho da bola
const PERTO := 55.0  # m da câmera: mais longe, sem os detalhes (as patas, a cabeça, a poeira)
const POEIRA := Color(0.78, 0.62, 0.46, 0.55)

var _tem_abre := false
var _tem_fareja := false


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 6)
	espalha = 5.5
	espanta = 14.0
	passo = Vector2(0.45, 0.0)
	sossego = 7.0
	desenho = 150.0
	sombra = []  # (a `Sombra` do modelo, posta em `vestir`)
	_tem_abre = ResourceLoader.exists(Som.PASTA % "fauna_tatu_pedra_abre")
	_tem_fareja = ResourceLoader.exists(Som.PASTA % "fauna_tatu_pedra_fareja")


func vestir(b: Bicho) -> void:
	var d := b.dados
	d["casco"] = b.partes.get("Casco")
	d["miolo"] = b.partes.get("Miolo")
	d["cab"] = b.partes.get("Cabeca")
	d["gomos"] = [b.partes.get("Gomo_1"), b.partes.get("Gomo_2"), b.partes.get("Gomo_3"), b.partes.get("Gomo_4")]
	d["patas"] = [b.partes.get("Pata_FE"), b.partes.get("Pata_TD"), b.partes.get("Pata_FD"), b.partes.get("Pata_TE")]
	d["tam"] = fauna.rng.randf_range(0.88, 1.15)
	d["f"] = 0.0  # 0 aberto, 1 a bola
	d["f_posto"] = -1.0
	d["rola"] = 0.0  # rad que a bola já rolou
	d["posto"] = false
	d["espera"] = 0.0
	d["ct"] = 0.0
	d["caminho"] = PackedVector3Array()
	d["poeira_t"] = 0.0
	d["fareja_t"] = fauna.rng.randf_range(2.0, 15.0)
	var so := b.partes.get("Sombra") as MeshInstance3D
	if so:
		so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var d := b.dados
	b.fase += dt
	match b.estado:
		CALMO:
			b.t -= dt
			if b.t <= 0.0:
				b.alvo = fauna.perto_da_casa(bd, b.pos, self)
				if Fauna._xz(b.alvo - b.pos).length() > 0.5:
					b.estado = ANDA
					b.vel = 0.0
				else:
					b.t = fauna.rng.randf_range(3.0, 8.0)
			_detalhes(b, d, 0.0)
		ANDA:
			ir(b, passo.x * float(d["tam"]), dt, 1.2)
			d["posto"] = false
			_detalhes(b, d, 1.0)
			if Fauna._xz(b.alvo - b.pos).length() < 0.3:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(2.0, 8.0)
				for pata: Node3D in d["patas"]:
					pata.rotation = Vector3.ZERO
		FOGE:
			d["posto"] = false
			d["espera"] = float(d["espera"]) - dt
			if float(d["espera"]) > 0.0:
				return
			var f := float(d["f"])
			if f < 1.0:
				d["f"] = minf(1.0, f + dt / 0.22)
				return
			_rolar(b, d, dt)
		ESCONDIDO:
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0:
				b.estado = EXTRA
				if _tem_abre and _perto(b.pos, PERTO):
					Som.toque3d(fauna, "fauna_tatu_pedra_abre", b.pos + Vector3.UP * 0.3, -12.0, 5.0, 60.0)
		EXTRA:  # abrindo
			d["posto"] = false
			d["f"] = maxf(0.0, float(d["f"]) - dt / 0.7)
			if float(d["f"]) <= 0.0:
				d["rola"] = 0.0
				b.estado = CALMO
				b.t = fauna.rng.randf_range(1.5, 5.0)


## A bola segue o caminho sorteado no susto.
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
	# a poeira da bola
	d["poeira_t"] = float(d["poeira_t"]) - dt
	if float(d["poeira_t"]) <= 0.0 and b.vel > 1.5 and _perto(b.pos, PERTO):
		d["poeira_t"] = 0.4
		EfeitosTiro._leva(fauna, Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.15, b.pos.z), "smoke_10", POEIRA,
			false, 3, 0.9, 0.7, Vector2(0.3, 0.9), Vector3(0, 0.5, 0), 60.0, 2.0)


## As patas e a cabeça farejando (só perto da câmera): `anda` 1 andando, 0 parado.
func _detalhes(b: Bicho, d: Dictionary, anda: float) -> void:
	if float(d["f"]) > 0.0 or not _perto(b.pos, PERTO):
		return
	var cab: Node3D = d["cab"]
	var t := b.fase
	# a cabeça baixa e vai de um lado para o outro, com o tremor curto de quem fareja
	var fareja := sin(t * 0.7) * 0.5 + 0.5
	cab.rotation = Vector3(-0.16 * fareja + 0.035 * sin(t * 17.0) * fareja, 0.3 * sin(t * 1.1), 0.0)
	if anda > 0.0:
		var patas: Array = d["patas"]
		var w := t * 9.0
		for k in 4:
			(patas[k] as Node3D).rotation = Vector3(0.45 * sin(w + (PI if k >= 2 else 0.0)), 0.0, 0.0)
		(d["casco"] as Node3D).position.y = C_ABERTO + 0.008 * sin(w * 2.0)
	d["fareja_t"] = float(d["fareja_t"]) - fauna.get_process_delta_time()
	if float(d["fareja_t"]) <= 0.0:
		d["fareja_t"] = fauna.rng.randf_range(7.0, 20.0)
		if _tem_fareja and _perto(b.pos, 28.0):
			Som.toque3d(fauna, "fauna_tatu_pedra_fareja", b.pos + Vector3.UP * 0.2, -14.0, 3.0, 32.0)


func pousar(b: Bicho) -> void:
	var d := b.dados
	if bool(d["posto"]):
		return
	d["posto"] = b.estado == CALMO or b.estado == ESCONDIDO
	var f := float(d["f"])
	var tam := float(d["tam"])
	var chao := fauna.chao(b.pos.x, b.pos.z)
	var base := fauna.assentar(Basis(Vector3.UP, b.rumo), b.pos, 1.0 - f)
	b.no.global_transform = Transform3D(base.scaled(Vector3.ONE * tam), Vector3(b.pos.x, chao, b.pos.z))
	var casco: Node3D = d["casco"]
	if f != float(d["f_posto"]):
		d["f_posto"] = f
		var e := f * f * (3.0 - 2.0 * f)
		casco.scale = ESCALA.lerp(Vector3.ONE, e)
		casco.position.y = lerpf(C_ABERTO, RAIO, e) + 0.1 * sin(PI * f)  # o pulinho de fechar
		var gomos: Array = d["gomos"]
		for k in 4:
			(gomos[k] as Node3D).rotation = Vector3(lerpf(ABERTO[k], FECHADO[k], e), 0.0, 0.0)
		var miolo: Node3D = d["miolo"]
		miolo.visible = f < 0.97
		if miolo.visible:
			miolo.scale = Vector3.ONE * maxf(0.02, 1.0 - e)
	if f > 0.0:
		casco.rotation = Vector3(-float(d["rola"]) * f, 0.0, 0.0)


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
		b.estado = FOGE
		b.t = 0.0
		if _perto(b.pos, PERTO):
			EfeitosTiro._leva(fauna, Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.2, b.pos.z), "smoke_10", POEIRA,
				false, 4, 0.8, 0.8, Vector2(0.5, 1.4), Vector3(0, 0.6, 0), 75.0, 1.8)


## O caminho da bola a partir de `p0`, empurrada para `dir`: a encosta a acelera, o atrito a segura. Um ponto a cada
## `DT_ROLA` s; acaba onde ela para, onde sai do território ou onde um raio acha algo sólido.
func _caminho(p0: Vector3, dir: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array([Vector3(p0.x, 0.0, p0.z)])
	var v := dir * 5.6
	var p := pts[0]
	var certo := 0  # o último ponto conferido
	for i in 64:
		var n := fauna.normal(p.x, p.z)
		v += Vector3(n.x, 0.0, n.z) * (15.0 * DT_ROLA)
		v -= v * (0.62 * DT_ROLA)
		var vel := v.length()
		if vel > 9.0:
			v *= 9.0 / vel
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
