extends EspecieFauna
## O escorpião-vela (deserto, comum; relatório §310): o corpo pequeno e chato com uma só placa nas costas, a vela
## laranja de varetas que capta calor. Fica parado em cima das pedras altas, girando devagar para a vela ficar de
## lado para o sol (de noite não gira: a vela baixa um pouco e acende). Com a sonda perto (ou uma onda nascendo),
## pula da pedra para a areia ao lado e se enterra; passado o sossego, sai da areia e volta para o alto.
##
## O bando mora onde há pedra alta por perto (as `pedra*` e os `afloramento*` da flora com mais de 60 cm): cada
## bicho ganha um poleiro no alto de uma delas, achado na malha da pedra (um raio para baixo, triângulo a
## triângulo, uma vez só ao nascer; a coluna de colisão é só um cilindro). Sem poleiro sobrando, fica no chão ao pé.
##
## O modelo (tools/fauna_deserto.py): `Corpo` (as placas, as patas e as pinças), `Vela` e `Cauda`.

const PEDRAS: Array[String] = ["pedra0", "pedra1", "pedra2", "afloramento0", "afloramento1"]
const ALTO_MIN := 0.6  # m: a pedra que serve de poleiro
const PERTO_PEDRA := 17.0  # m: a casa do bando tem uma pedra boa a menos disto
const PERTO := 45.0  # m da câmera: mais longe, sem os detalhes (a vela tremendo, a cauda, a poeira)
const GIRA := 0.22  # rad/s: o mais depressa que ele gira atrás do sol
const FUNDO := 0.85  # m: o quanto desce para sumir na areia
const POEIRA := Color(0.8, 0.63, 0.46, 0.6)

var _pedras: Array = []  # as pedras altas: {"pos", "raio", "topo", "xf", "nome"}
var _pedras_prontas := false
var _faces := {}  # nome da peça -> os triângulos da malha
var _casas := {}  # casa -> {"poleiros": [...], "usados": int}
var _poleiro := {}  # o ponto (x, 0, z) de um bicho -> {"y", "n", "pedra"}
var _so_chao := false
var _sol_q := -1
var _sol_dir := Vector3.RIGHT
var _dia := true
var _tem_sai := false


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 5)
	espalha = 5.0
	espanta = 14.0
	sossego = 8.0
	desenho = 150.0
	sombra = ["Corpo", "Vela"]
	confere_solido = false  # (mora em cima das pedras)
	_tem_sai = ResourceLoader.exists(Som.PASTA % "fauna_escorpiao_vela_sai")


# ---------------------------------------------------------------- as pedras e os poleiros

func _achar_pedras() -> void:
	_pedras_prontas = true
	for nome in PEDRAS:
		for d: Dictionary in fauna.pecas([nome]):
			var p: Vector3 = d["pos"]
			if float(d["topo"]) - fauna.chao(p.x, p.z) >= ALTO_MIN and fauna.no_territorio(p.x, p.z):
				var pd := d.duplicate()
				pd["nome"] = nome
				_pedras.append(pd)


## Há uma pedra alta, com a chegada livre, a menos de `r` m de `q`?
func _pedra_boa_perto(q: Vector3, r: float) -> bool:
	for d: Dictionary in _pedras:
		var p: Vector3 = d["pos"]
		if absf(p.x - q.x) < r and absf(p.z - q.z) < r and Fauna._xz(p - q).length() < r:
			if not d.has("livre"):
				d["livre"] = _chegada_livre(d)
			if bool(d["livre"]):
				return true
	return false


## Dá para chegar à pedra `pd` em linha reta, vindo do lado de fora do território: três raios da física lado a lado,
## em trechos de 4 m rentes ao chão. Uma pedra cercada de outras ficaria com o bando fora do alcance de quem anda
## reto até ele (o bot das fotos anda assim; e quem joga vê melhor o bando de um lado aberto).
func _chegada_livre(pd: Dictionary) -> bool:
	var c := Fauna._xz(pd["pos"])
	var u := c.normalized()
	var lado := Vector3(-u.z, 0.0, u.x)
	var r0 := float(pd["raio"]) + 2.5
	for dl: float in [0.0, 1.6, -1.6]:
		var a := c + u * r0 + lado * dl
		for k in 10:
			var b := a + u * 4.0
			if not fauna.raio(Vector3(a.x, fauna.chao(a.x, a.z) + 1.0, a.z), Vector3(b.x, fauna.chao(b.x, b.z) + 1.0, b.z)):
				return false
			if absf(fauna.chao(b.x, b.z) - fauna.chao(a.x, a.z)) > 3.3:
				return false  # (a parede de uma mesa)
			a = b
	return true


func casa_boa(q: Vector3) -> bool:
	if not (fauna.chao_bom(q.x, q.z, rampa_max) and fauna.livre(q)):
		return false
	if _so_chao:
		return true
	if not _pedras_prontas:
		_achar_pedras()
	return _pedra_boa_perto(q, PERTO_PEDRA)


## Os triângulos da malha de uma peça da flora (vazio se não achar: aí o poleiro vai pela caixa).
func _malha(nome: String) -> PackedVector3Array:
	if _faces.has(nome):
		return _faces[nome]
	var f := PackedVector3Array()
	if fauna.flora:
		for c in fauna.flora.get_children():
			if c is MultiMeshInstance3D and c.has_meta("tipo") and String(c.get_meta("tipo")) == nome:
				var m := (c as MultiMeshInstance3D).multimesh.mesh
				if m:
					f = m.get_faces()
				break
	_faces[nome] = f
	return f


## O alto da pedra `pd` em (x, z): [a altura no mundo, a normal], ou [] se o ponto cai fora dela.
func _alto_da_pedra(pd: Dictionary, x: float, z: float) -> Array:
	var faces := _malha(String(pd["nome"]))
	var xf: Transform3D = pd["xf"]
	if faces.is_empty():
		var c: Vector3 = pd["pos"]
		if Vector2(x - c.x, z - c.z).length() > 0.2:
			return []
		return [lerpf(c.y, float(pd["topo"]), 0.85), Vector3.UP]
	var inv := xf.affine_inverse()
	var o := inv * Vector3(x, float(pd["topo"]) + 2.0, z)
	var dir := inv.basis * Vector3.DOWN
	var melhor := -INF
	var normal := Vector3.UP
	for i in range(0, faces.size(), 3):
		var h: Variant = Geometry3D.ray_intersects_triangle(o, dir, faces[i], faces[i + 1], faces[i + 2])
		if h != null:
			var w: Vector3 = xf * (h as Vector3)
			if w.y > melhor:
				melhor = w.y
				normal = (xf.basis * (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i])).normalized()
	if melhor == -INF:
		return []
	return [melhor, normal if normal.y > 0.0 else -normal]


## Os poleiros do bando de `casa`: os pontos altos e pouco inclinados das pedras em volta, das mais perto para as
## mais longe.
func _poleiros(casa: Vector3) -> Array:
	var lista: Array = []
	# (primeiro as pedras de chegada livre, as que fizeram a casa valer)
	var perto := fauna.perto(_pedras, casa, PERTO_PEDRA + 4.0)
	var pedras := perto.filter(func(p: Dictionary) -> bool: return bool(p.get("livre", false)))
	pedras.append_array(perto.filter(func(p: Dictionary) -> bool: return not bool(p.get("livre", false))))
	for pd: Dictionary in pedras:
		var c: Vector3 = pd["pos"]
		var r := float(pd["raio"])
		# os lugares no alto: numa pedra pequena dois, um de cada lado do meio (ou só o meio); numa grande, o meio e
		# duas voltas
		var a0 := fauna.rng.randf() * TAU
		var pontos: Array[Vector3] = []
		if r <= 1.4:
			var v := Vector3(cos(a0), 0.0, sin(a0)) * maxf(r * 0.45, 0.48)
			pontos = [c + v, c - v, c]
		else:
			pontos.append(c)
			for k in 4:
				pontos.append(c + Vector3(cos(a0 + k * TAU / 4.0), 0.0, sin(a0 + k * TAU / 4.0)) * r * 0.4)
			for k in 4:
				var a1 := a0 + (k + 0.5) * TAU / 4.0
				pontos.append(c + Vector3(cos(a1), 0.0, sin(a1)) * r * 0.68)
		for q in pontos:
			var alto := _alto_da_pedra(pd, q.x, q.z)
			if alto.is_empty() or float(alto[0]) - fauna.chao(q.x, q.z) < 0.45 or (alto[1] as Vector3).y < 0.72:
				continue
			var junto := false
			for outro: Dictionary in lista:
				if Fauna._xz((outro["pos"] as Vector3) - q).length() < 0.9:
					junto = true
					break
			if not junto:
				lista.append({"pos": Vector3(q.x, 0.0, q.z), "y": float(alto[0]), "n": alto[1], "pedra": pd})
		if lista.size() >= 7:
			break
	return lista


func lugar_no_bando(casa: Vector3) -> Vector3:
	if not _pedras_prontas:
		_achar_pedras()
	if not _casas.has(casa):
		_casas[casa] = {"poleiros": _poleiros(casa), "usados": 0}
	var c: Dictionary = _casas[casa]
	var lista: Array = c["poleiros"]
	var k := int(c["usados"])
	c["usados"] = k + 1
	if k < lista.size():
		var p: Dictionary = lista[k]
		_poleiro[p["pos"]] = p
		return p["pos"]
	# sem poleiro sobrando: no chão, ao pé da primeira pedra
	var pe := casa
	if not lista.is_empty():
		var pd: Dictionary = (lista[0] as Dictionary)["pedra"]
		pe = (pd["pos"] as Vector3) + fauna.fugir_de(pd["pos"], casa + Vector3(0.01, 0, 0)) * -(float(pd["raio"]) + 1.2)
		pe.y = 0.0
	_so_chao = true
	var antes := espalha
	espalha = 1.6
	var q := super.lugar_no_bando(pe if casa_boa(pe) else casa)
	espalha = antes
	_so_chao = false
	return q


# ---------------------------------------------------------------- o bicho

func vestir(b: Bicho) -> void:
	var d := b.dados
	d["vela"] = b.partes.get("Vela")
	d["cauda"] = b.partes.get("Cauda")
	d["tam"] = fauna.rng.randf_range(0.9, 1.25)
	d["desvio"] = fauna.rng.randf_range(-0.12, 0.12)
	d["k"] = fauna.rng.randf() * TAU
	d["posto"] = false
	d["rumo_posto"] = 0.0
	d["passo"] = 0
	d["pt"] = 0.0
	d["mexe"] = 0.0  # o tremor de cavar (rad)
	d["vela_f"] = 1.0
	d["so_cava"] = false
	var chao := fauna.chao(b.pos.x, b.pos.z)
	if _poleiro.has(b.pos):
		var p: Dictionary = _poleiro[b.pos]
		d["poleiro"] = Vector3(b.pos.x, float(p["y"]), b.pos.z)
		d["n"] = p["n"]
		d["pedra"] = p["pedra"]
	else:
		d["poleiro"] = Vector3(b.pos.x, chao, b.pos.z)
		d["n"] = fauna.normal(b.pos.x, b.pos.z)
	d["y"] = (d["poleiro"] as Vector3).y
	d["a"] = d["poleiro"]
	d["toca"] = d["poleiro"]


## De onde vem o sol, no plano do chão (uma conta por quadro para todos).
func _sol() -> Vector3:
	var q := Engine.get_process_frames()
	if q != _sol_q:
		_sol_q = q
		var dn := fauna.dia_noite()
		if dn == null:
			_dia = true
			var z0 := Basis.from_euler(fauna.mundo.sol_rotacao * PI / 180.0).z
			_sol_dir = Vector3(z0.x, 0.0, z0.z).normalized()
		else:
			_dia = not dn.noite() and is_instance_valid(dn._sol)
			if _dia:
				var z := dn._sol.global_basis.z
				if absf(z.x) + absf(z.z) > 0.05:
					_sol_dir = Vector3(z.x, 0.0, z.z).normalized()
	return _sol_dir


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var d := b.dados
	b.fase += dt
	match b.estado:
		CALMO, ANDA:
			var sol := _sol()
			if _dia:
				# a vela de lado para o sol (o X do corpo aponta para ele), com um vai e vem lento em volta
				var r0 := atan2(-sol.z, sol.x) + float(d["desvio"]) + 0.3 * sin(b.fase * 0.19 + float(d["k"]))
				if absf(angle_difference(b.rumo, r0)) > PI * 0.5:
					r0 += PI
				b.rumo = rotate_toward(b.rumo, r0, GIRA * dt)
				if absf(angle_difference(b.rumo, float(d["rumo_posto"]))) > 0.004:
					d["posto"] = false
			var vela_f := move_toward(float(d["vela_f"]), 1.0 if _dia else 0.8, 0.1 * dt)
			var perto := _perto(b.pos, PERTO)
			if vela_f != float(d["vela_f"]) or perto:
				d["vela_f"] = vela_f
				var vela: Node3D = d["vela"]
				vela.scale = Vector3(1.0, vela_f, 1.0)
				if perto:
					vela.rotation = Vector3(0.0, 0.0, 0.05 * sin(b.fase * 1.7 + float(d["k"])))
					(d["cauda"] as Node3D).rotation = Vector3(0.14 * sin(b.fase * 0.9 + float(d["k"])), 0.0, 0.0)
		FOGE:
			d["posto"] = false
			d["pt"] = float(d["pt"]) + dt
			var t := float(d["pt"])
			match int(d["passo"]):
				0:  # o susto: um instante parado
					if t >= 0.0:
						_passo(d, 2 if bool(d["so_cava"]) else 1)
				1:  # o pulo da pedra para a areia
					var a: Vector3 = d["a"]
					var toca: Vector3 = d["toca"]
					var dur := 0.38 + 0.07 * Fauna._xz(toca - a).length()
					var u := minf(1.0, t / dur)
					_pular(b, d, a, toca, u)
					if u >= 1.0:
						_passo(d, 2)
						_poeira(b.pos, 5, 0.9)
				2:  # cavando
					var u := minf(1.0, t / 0.75)
					d["y"] = (d["toca"] as Vector3).y - FUNDO * float(d["tam"]) * u * u
					d["mexe"] = 0.4 * sin(t * 30.0)
					if u >= 1.0:
						d["mexe"] = 0.0
						b.no.visible = false
						b.estado = ESCONDIDO
						_poeira(b.pos, 3, 0.7)
		ESCONDIDO:
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0:
				b.estado = EXTRA
				b.no.visible = true
				_passo(d, 0)
				d["pt"] = -fauna.rng.randf_range(0.0, 1.5)
				d["posto"] = false
		EXTRA:
			d["posto"] = false
			d["pt"] = float(d["pt"]) + dt
			var t := float(d["pt"])
			if t < 0.0:
				return
			match int(d["passo"]):
				0:  # saindo da areia
					if t < dt * 1.5:
						_poeira(b.pos, 4, 0.8)
						if _tem_sai and _perto(b.pos, 60.0):
							Som.toque3d(fauna, "fauna_escorpiao_vela_sai", b.pos, -12.0, 5.0, 60.0)
					var u := minf(1.0, t / 0.8)
					d["y"] = (d["toca"] as Vector3).y - FUNDO * float(d["tam"]) * (1.0 - u) * (1.0 - u)
					d["mexe"] = 0.3 * sin(t * 26.0) * (1.0 - u)
					if u >= 1.0:
						d["mexe"] = 0.0
						_passo(d, 1)
				1:  # de volta para o alto
					var toca: Vector3 = d["toca"]
					var alto: Vector3 = d["poleiro"]
					var dur := 0.42 + 0.07 * Fauna._xz(toca - alto).length()
					var u := minf(1.0, t / dur)
					_pular(b, d, toca, alto, u)
					if u >= 1.0:
						b.estado = CALMO


func _passo(d: Dictionary, k: int) -> void:
	d["passo"] = k
	d["pt"] = 0.0


## O pulo de `a` até `ate` (os dois com a altura), na fração `u`.
func _pular(b: Bicho, d: Dictionary, a: Vector3, ate: Vector3, u: float) -> void:
	var anda := Fauna._xz(ate - a)
	var longe := anda.length()
	b.pos = Vector3(lerpf(a.x, ate.x, u), 0.0, lerpf(a.z, ate.z, u))
	d["y"] = lerpf(a.y, ate.y, u) + (0.3 + 0.12 * longe) * 4.0 * u * (1.0 - u)
	if longe > 0.2:
		b.rumo = lerp_angle(b.rumo, atan2(-anda.x, -anda.z), minf(1.0, 3.0 * u))


func pousar(b: Bicho) -> void:
	var d := b.dados
	if bool(d["posto"]):
		return
	d["posto"] = true
	d["rumo_posto"] = b.rumo
	var base := Basis(Vector3.UP, b.rumo + float(d["mexe"]))
	if b.estado < FOGE:
		base = Basis(Quaternion(Vector3.UP, Vector3.UP.slerp(d["n"], 0.7).normalized())) * base
	b.no.global_transform = Transform3D(base.scaled(Vector3.ONE * float(d["tam"])), Vector3(b.pos.x, float(d["y"]), b.pos.z))


func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b: Bicho in bd.bichos:
		if b.estado == FOGE or b.estado == ESCONDIDO:
			continue
		var d := b.dados
		d["a"] = Vector3(b.pos.x, float(d["y"]), b.pos.z)
		d["toca"] = _toca(b, d, de)
		# (quem já está na areia só cava)
		d["so_cava"] = Fauna._xz((d["toca"] as Vector3) - (d["a"] as Vector3)).length() < 0.15
		b.estado = FOGE
		_passo(d, 0)
		d["pt"] = -fauna.rng.randf_range(0.0, 0.4)


## Onde ele se enterra: na areia ao pé da pedra, do lado de lá de quem assustou.
func _toca(b: Bicho, d: Dictionary, de: Vector3) -> Vector3:
	if not d.has("pedra"):
		return Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z), b.pos.z)
	var pd: Dictionary = d["pedra"]
	var pc := Fauna._xz(pd["pos"])
	var alto := Fauna._xz(d["poleiro"])
	var fora := alto - pc
	var dir := fauna.fugir_de(alto, de)
	if fora.length() > 0.2:
		dir = (fora.normalized() * 0.7 + dir).normalized()
	var longe := float(pd["raio"]) + 0.45
	var q := pc + dir * longe
	for a: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.3, -2.3, PI]:
		var t := pc + dir.rotated(Vector3.UP, a) * longe
		if fauna.no_territorio(t.x, t.z) and fauna.rampa(t.x, t.z) < 38.0 and fauna.livre(t):
			q = t
			break
	return Vector3(q.x, fauna.chao(q.x, q.z), q.z)


func _poeira(p: Vector3, quantas: int, tam: float) -> void:
	if _perto(p, PERTO + 15.0):
		EfeitosTiro._leva(fauna, Vector3(p.x, fauna.chao(p.x, p.z) + 0.12, p.z), "smoke_10", POEIRA, false, quantas, 0.9,
			tam, Vector2(0.4, 1.3), Vector3(0, 0.5, 0), 70.0, 1.9)


func _perto(p: Vector3, r: float) -> bool:
	var c := fauna.camera_pos()
	var dx := p.x - c.x
	var dz := p.z - c.z
	return dx * dx + dz * dz < r * r
