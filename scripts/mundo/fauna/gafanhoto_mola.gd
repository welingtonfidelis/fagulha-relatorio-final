extends EspecieFauna
## O gafanhoto-mola (deserto, comum; relatório §310): o tórax comprido de seção triangular, as duas patas de trás
## grandes em Z e os élitros rígidos. Vai de um cacto ou de uma pedra a outro em saltos longos, em parábola: antes
## de cada salto ele se encolhe sobre as patas e solta um estalo seco; no ar, os élitros abrem e vibram e a faixa
## acesa das costas aparece. Com a sonda perto (ou uma onda nascendo), o bando inteiro salta para longe, dois saltos
## compridos seguidos, e fica arisco: se a sonda insiste, salta de novo.
##
## O bando mora onde há cactos (`bulbos`) e pedras por perto; os pousos são ao pé deles, em chão livre (um raio da
## física só ao escolher o pouso). O salto é uma conta: nada de física.
##
## O modelo (tools/fauna_deserto.py): `Corpo`, `Elitro_E/D`, `Coxa_E/D` com a `Canela_E/D` filha.

const PECAS: Array[String] = ["bulbos", "pedra0", "pedra1", "pedra2"]
const PERTO_PECAS := 16.0  # m: a casa tem pelo menos duas peças a menos disto
const PERTO := 60.0  # m da câmera: mais longe, sem a poeira
const OUVE := 85.0  # m da câmera: mais longe, sem o estalo
const POEIRA := Color(0.8, 0.63, 0.46, 0.55)
## As poses das patas de trás (rad em X): a coxa e a canela.
const POUSO := Vector2(0.0, 0.0)
const ENCOLHE := Vector2(-0.42, 0.46)
const ESTICA := Vector2(0.95, -1.75)
const NO_AR := Vector2(0.3, -0.5)

var _pontos: Array = []  # [o pé da peça, o raio dela]
var _pontos_prontos := false
var _so_chao := false
var _tem_estalo := false


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(4, 7)
	espalha = 8.0
	espanta = 16.0
	fuga = Vector2(8.0, 12.5)  # m de cada salto de fuga
	sossego = 6.0
	rampa_max = 24.0
	desenho = 160.0
	sombra = ["Corpo", "Coxa_E", "Coxa_D"]
	_tem_estalo = ResourceLoader.exists(Som.PASTA % "fauna_gafanhoto_mola_estalo")


func _achar_pontos() -> void:
	_pontos_prontos = true
	for d: Dictionary in fauna.pecas(PECAS):
		_pontos.append([Fauna._xz(d["pos"]), minf(float(d["raio"]), 2.5)])


func casa_boa(q: Vector3) -> bool:
	if not (fauna.chao_bom(q.x, q.z, rampa_max) and fauna.livre(q)):
		return false
	if _so_chao:
		return true
	if not _pontos_prontos:
		_achar_pontos()
	var n := 0
	for p: Array in _pontos:
		var c: Vector3 = p[0]
		if absf(c.x - q.x) < PERTO_PECAS and absf(c.z - q.z) < PERTO_PECAS and (c - Fauna._xz(q)).length() < PERTO_PECAS:
			n += 1
			if n >= 2:
				return true
	return false


func lugar_no_bando(casa: Vector3) -> Vector3:
	_so_chao = true
	var q := super.lugar_no_bando(casa)
	_so_chao = false
	return q


func vestir(b: Bicho) -> void:
	var d := b.dados
	d["el_e"] = b.partes.get("Elitro_E")
	d["el_d"] = b.partes.get("Elitro_D")
	d["coxas"] = [b.partes.get("Coxa_E"), b.partes.get("Coxa_D")]
	d["canelas"] = [b.partes.get("Canela_E"), b.partes.get("Canela_D")]
	d["tam"] = fauna.rng.randf_range(0.9, 1.15)
	d["posto"] = false
	d["y"] = fauna.chao(b.pos.x, b.pos.z)
	d["sobe"] = 0.0
	d["tomba"] = 0.0  # rad: o nariz para cima
	d["sf"] = 0  # 0 pousado, 1 encolhendo, 2 no ar, 3 pousando
	d["st"] = 0.0
	d["pulos"] = 0
	d["espera"] = 0.0
	d["de"] = Vector3.ZERO
	b.t = fauna.rng.randf_range(0.5, 8.0)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var d := b.dados
	match b.estado:
		CALMO:
			b.t -= dt
			if b.t <= 0.0:
				var q := _proximo(b, bd)
				if q == Vector3.INF:
					b.t = fauna.rng.randf_range(2.0, 5.0)
				else:
					_saltar(b, d, q, false)
					b.estado = ANDA
		ANDA:
			if _salto(b, d, dt):
				b.estado = CALMO
				b.t = fauna.rng.randf_range(2.5, 9.0)
		FOGE:
			if int(d["sf"]) != 0:
				_salto(b, d, dt)
				return
			d["espera"] = float(d["espera"]) - dt
			if float(d["espera"]) > 0.0:
				return
			if int(d["pulos"]) <= 0:
				b.estado = ESCONDIDO
				return
			d["pulos"] = int(d["pulos"]) - 1
			_so_chao = true
			var q := fauna.destino(b.pos, fauna.fugir_de(b.pos, d["de"]), fauna.rng.randf_range(fuga.x, fuga.y), self, false)
			_so_chao = false
			if Fauna._xz(q - b.pos).length() < 1.0:
				b.estado = ESCONDIDO
			else:
				_saltar(b, d, q, true)
		ESCONDIDO:  # arisco: parado, de olho na sonda
			var longe := Fauna._xz(b.pos - s).length()
			if longe < espanta * 0.7:
				d["de"] = s
				d["pulos"] = 1
				d["espera"] = fauna.rng.randf_range(0.0, 0.3)
				b.estado = FOGE
			elif bd.sossego > sossego and longe > espanta + 5.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(1.0, 6.0)


## O pouso do próximo salto calmo: ao pé de um cacto ou de uma pedra do bando, ou um ponto perto da casa.
func _proximo(b: Bicho, bd: Fauna.Bando) -> Vector3:
	if not bd.dados.has("pecas"):
		if not _pontos_prontos:
			_achar_pontos()
		bd.dados["pecas"] = _pontos.filter(func(p: Array) -> bool: return ((p[0] as Vector3) - Fauna._xz(bd.casa)).length() < 20.0)
	var lista: Array = bd.dados["pecas"]
	var rng := fauna.rng
	for t in 5:
		var q: Vector3
		if not lista.is_empty() and rng.randf() < 0.75:
			var pc: Array = lista[rng.randi() % lista.size()]
			var a := rng.randf() * TAU
			q = (pc[0] as Vector3) + Vector3(cos(a), 0.0, sin(a)) * (float(pc[1]) + rng.randf_range(0.5, 1.1))
		else:
			q = bd.casa + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * espalha
		var longe := Fauna._xz(q - b.pos).length()
		if longe < 3.5 or longe > 15.0:
			continue
		_so_chao = true
		var certo := casa_boa(q)
		_so_chao = false
		if certo:
			return Vector3(q.x, 0.0, q.z)
	return Vector3.INF


func _saltar(b: Bicho, d: Dictionary, q: Vector3, rapido: bool) -> void:
	var p0 := Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z), b.pos.z)
	var p1 := Vector3(q.x, fauna.chao(q.x, q.z), q.z)
	var longe := Fauna._xz(p1 - p0).length()
	d["p0"] = p0
	d["p1"] = p1
	d["dur"] = 0.55 + 0.07 * longe
	d["h"] = 0.8 + 0.23 * longe
	d["prep"] = 0.26 if rapido else 0.5
	d["estalou"] = false
	d["sf"] = 1
	d["st"] = 0.0
	b.alvo = q


## Um quadro do salto; devolve true quando ele acabou (pousado).
func _salto(b: Bicho, d: Dictionary, dt: float) -> bool:
	d["posto"] = false
	d["st"] = float(d["st"]) + dt
	var t := float(d["st"])
	var p0: Vector3 = d["p0"]
	var p1: Vector3 = d["p1"]
	match int(d["sf"]):
		1:  # encolhe sobre as patas, vira para o pouso e estala
			var prep := float(d["prep"])
			var k := minf(1.0, t / prep)
			var anda := p1 - p0
			b.rumo = lerp_angle(b.rumo, atan2(-anda.x, -anda.z), minf(1.0, 9.0 * dt))
			d["sobe"] = -0.08 * k
			d["tomba"] = 0.12 * k
			_patas(d, POUSO.lerp(ENCOLHE, k))
			if not bool(d["estalou"]) and t >= prep - 0.16:
				d["estalou"] = true
				if _tem_estalo and _perto(b.pos, OUVE):
					Som.toque3d(fauna, "fauna_gafanhoto_mola_estalo", b.pos + Vector3.UP * 0.3, -5.0, 7.0, OUVE + 10.0)
			if k >= 1.0:
				d["sf"] = 2
				d["st"] = 0.0
				_poeira(b.pos, 3)
		2:  # no ar: a parábola
			var dur := float(d["dur"])
			var u := minf(1.0, t / dur)
			var h := float(d["h"])
			b.pos = Vector3(lerpf(p0.x, p1.x, u), 0.0, lerpf(p0.z, p1.z, u))
			d["y"] = lerpf(p0.y, p1.y, u) + h * 4.0 * u * (1.0 - u)
			d["sobe"] = 0.0
			var sobe_v := (p1.y - p0.y + h * 4.0 * (1.0 - 2.0 * u)) / dur
			var anda_v := Fauna._xz(p1 - p0).length() / dur
			d["tomba"] = atan2(sobe_v, anda_v) * 0.75
			# as patas esticam no impulso, relaxam no alto e se armam para o pouso
			if u < 0.14:
				_patas(d, ENCOLHE.lerp(ESTICA, u / 0.14))
			elif u < 0.7:
				_patas(d, ESTICA.lerp(NO_AR, (u - 0.14) / 0.56))
			else:
				_patas(d, NO_AR.lerp(ENCOLHE * 0.6, (u - 0.7) / 0.3))
			# os élitros abrem e vibram
			var abre := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.86, 1.0, u))
			var vibra := 0.11 * sin(t * 58.0) * abre
			(d["el_e"] as Node3D).rotation = Vector3(-0.5 * abre + vibra, -0.9 * abre, 0.35 * abre)
			(d["el_d"] as Node3D).rotation = Vector3(-0.5 * abre - vibra, 0.9 * abre, -0.35 * abre)
			if u >= 1.0:
				d["sf"] = 3
				d["st"] = 0.0
				d["y"] = p1.y
				_poeira(b.pos, 4)
		3:  # o pouso: amassa e volta
			var k := minf(1.0, t / 0.24)
			var m := sin(PI * k)
			d["sobe"] = -0.07 * m
			d["tomba"] = -0.1 * m
			_patas(d, (ENCOLHE * 0.6).lerp(POUSO, k))
			if k >= 1.0:
				d["sf"] = 0
				d["sobe"] = 0.0
				d["tomba"] = 0.0
				(d["el_e"] as Node3D).rotation = Vector3.ZERO
				(d["el_d"] as Node3D).rotation = Vector3.ZERO
				return true
	return false


func _patas(d: Dictionary, pose: Vector2) -> void:
	var coxas: Array = d["coxas"]
	var canelas: Array = d["canelas"]
	var a := Vector3(pose.x, 0.0, 0.0)
	var c := Vector3(pose.y, 0.0, 0.0)
	(coxas[0] as Node3D).rotation = a
	(coxas[1] as Node3D).rotation = a
	(canelas[0] as Node3D).rotation = c
	(canelas[1] as Node3D).rotation = c


func pousar(b: Bicho) -> void:
	var d := b.dados
	if bool(d["posto"]):
		return
	var no_chao := int(d["sf"]) == 0
	d["posto"] = no_chao
	var base := Basis(Vector3.UP, b.rumo)
	if no_chao:
		d["y"] = fauna.chao(b.pos.x, b.pos.z)
		base = fauna.assentar(base, b.pos, 0.8)
	else:
		base = base * Basis(Vector3.RIGHT, float(d["tomba"]))
	b.no.global_transform = Transform3D(base.scaled(Vector3.ONE * float(d["tam"])),
		Vector3(b.pos.x, float(d["y"]) + float(d["sobe"]), b.pos.z))


func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b: Bicho in bd.bichos:
		var d := b.dados
		d["de"] = de
		d["pulos"] = 2
		if int(d["sf"]) == 0:
			d["espera"] = fauna.rng.randf_range(0.0, 0.45)
		b.estado = FOGE
		b.t = 0.0


func _poeira(p: Vector3, quantas: int) -> void:
	if _perto(p, PERTO):
		EfeitosTiro._leva(fauna, Vector3(p.x, fauna.chao(p.x, p.z) + 0.12, p.z), "smoke_10", POEIRA, false, quantas, 0.8,
			0.6, Vector2(0.4, 1.2), Vector3(0, 0.4, 0), 75.0, 1.8)


func _perto(p: Vector3, r: float) -> bool:
	var c := fauna.camera_pos()
	var dx := p.x - c.x
	var dz := p.z - c.z
	return dx * dx + dz * dz < r * r
