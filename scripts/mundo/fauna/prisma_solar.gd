extends EspecieFauna
## O prisma-solar (deserto, comum; relatório §318, no lugar do escorpião-vela): um tripé baixo de quitina fosca que
## sustenta uma vela vertical triangular de vidro laranja, cheia de veios acesos. Não tem cabeça nem olhos. Fica imóvel
## em cima das pedras altas, girando a vela devagar para ela ficar de frente para o sol (de noite não gira: a vela
## fecha um pouco e os veios aparecem mais). Com a sonda perto (ou uma onda nascendo), fecha a vela como um livro e
## afunda reto, onde está, até sumir; passado o sossego, sobe de volta no mesmo lugar e abre a vela.
##
## O bando mora onde há pedra alta por perto (as `pedra*` e os `afloramento*` da flora com mais de 60 cm): cada
## um ganha um poleiro no alto de uma delas, achado na malha da pedra (um raio para baixo, triângulo a triângulo,
## uma vez só ao nascer; a coluna de colisão é só um cilindro). Sem poleiro sobrando, fica na areia ao pé.
##
## O modelo (tools/fauna_deserto.py): `Corpo` (o tripé), `Mastro` (gira em Y atrás do sol) com `Vela_E` e `Vela_D`
## (as duas metades da vela: a dobradiça é o mastro).

const PEDRAS: Array[String] = ["pedra0", "pedra1", "pedra2", "afloramento0", "afloramento1"]
const ALTO_MIN := 0.6  # m: a pedra que serve de poleiro
const PERTO_PEDRA := 17.0  # m: a casa do bando tem uma pedra boa a menos disto
const PERTO := 50.0  # m da câmera: mais longe, sem os detalhes (o tremor da vela, a poeira)
const GIRA := 0.22  # rad/s: o mais depressa que a vela gira atrás do sol
const FUNDO := 1.78  # m: o quanto desce para sumir
const DOBRA := 1.48  # rad: cada metade da vela, fechada
const FECHA_T := 0.28  # s: fechar a vela
const AFUNDA_T := 0.8
const SOBE_T := 1.0
const ABRE_T := 0.7
const NOITE_DOBRA := 0.3  # a vela de noite: um pouco fechada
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
	espanta = 15.0
	sossego = 8.0
	desenho = 170.0
	sombra = ["Corpo", "Vela_E", "Vela_D"]
	confere_solido = false  # (mora em cima das pedras)
	_tem_sai = ResourceLoader.exists(Som.PASTA % "fauna_prisma_solar_sai")


## Há um poleiro deste bicho a menos de `r` m de `p`? (O trípode-pistão pergunta, para não pousar em cima dele.)
func poleiro_perto(p: Vector3, r: float) -> bool:
	for q: Vector3 in _poleiro:
		if absf(q.x - p.x) < r and absf(q.z - p.z) < r:
			return true
	return false


# ---------------------------------------------------------------- as pedras e os poleiros

func _achar_pedras() -> void:
	_pedras_prontas = true
	for nome in PEDRAS:
		for d: Dictionary in fauna.pecas([nome]):
			var p: Vector3 = d["pos"]
			if float(d["topo"]) - fauna.chao(p.x, p.z) >= ALTO_MIN and fauna.no_territorio(p.x, p.z):
				var pd := d.duplicate()
				pd["nome"] = nome
				pd["alto"] = float(d["topo"]) - fauna.chao(p.x, p.z)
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


## O tripé cabe inteiro no alto da pedra em `q`? (os três pés pisam pedra: nenhum fica no ar, e a vela, ao afundar,
## não sai pelo lado dela)
func _cabe(pd: Dictionary, q: Vector3, y: float) -> bool:
	if _malha(String(pd["nome"])).is_empty():
		return true  # (sem a malha da pedra não há como medir: vale o meio dela)
	for k in 6:
		var a := k * TAU / 6.0
		var h := _alto_da_pedra(pd, q.x + cos(a) * 0.45, q.z + sin(a) * 0.45)
		if h.is_empty() or float(h[0]) < y - 0.3:
			return false
	return true


## Os poleiros do bando de `casa`: os pontos altos e pouco inclinados das pedras em volta, das mais altas para as
## mais baixas.
func _poleiros(casa: Vector3) -> Array:
	var lista: Array = []
	# (primeiro as pedras de chegada livre, as que fizeram a casa valer)
	var perto := fauna.perto(_pedras, casa, PERTO_PEDRA + 4.0)
	var mais_alta := func(a: Dictionary, b: Dictionary) -> bool: return float(a["alto"]) > float(b["alto"])
	var pedras := perto.filter(func(p: Dictionary) -> bool: return bool(p.get("livre", false)))
	pedras.sort_custom(mais_alta)
	var outras := perto.filter(func(p: Dictionary) -> bool: return not bool(p.get("livre", false)))
	outras.sort_custom(mais_alta)
	pedras.append_array(outras)
	# duas voltas: primeiro só onde o tripé cabe inteiro; se quase nada couber (pedras pequenas), também onde um pé
	# fica para fora
	for folgado: bool in [false, true]:
		for pd: Dictionary in pedras:
			var c: Vector3 = pd["pos"]
			var r := float(pd["raio"])
			# os lugares no alto: numa pedra pequena o meio, ou um de cada lado dele; numa grande, o meio e duas voltas
			var a0 := float(pd.get_or_add("a0", fauna.rng.randf() * TAU))
			var pontos: Array[Vector3] = []
			if r <= 1.4:
				var v := Vector3(cos(a0), 0.0, sin(a0)) * maxf(r * 0.45, 0.66)
				pontos = [c, c + v, c - v]
			else:
				pontos.append(c)
				for k in 4:
					pontos.append(c + Vector3(cos(a0 + k * TAU / 4.0), 0.0, sin(a0 + k * TAU / 4.0)) * r * 0.4)
				for k in 4:
					var a1 := a0 + (k + 0.5) * TAU / 4.0
					pontos.append(c + Vector3(cos(a1), 0.0, sin(a1)) * r * 0.68)
			for q in pontos:
				var alto := _alto_da_pedra(pd, q.x, q.z)
				if alto.is_empty() or float(alto[0]) - fauna.chao(q.x, q.z) < 0.45 or (alto[1] as Vector3).y < 0.82:
					continue
				if not folgado and not _cabe(pd, q, float(alto[0])):
					continue
				var junto := false
				for outro: Dictionary in lista:
					if Fauna._xz((outro["pos"] as Vector3) - q).length() < 1.3:
						junto = true
						break
				if not junto:
					lista.append({"pos": Vector3(q.x, 0.0, q.z), "y": float(alto[0]), "n": alto[1], "pedra": pd})
			if lista.size() >= 7:
				break
		if lista.size() >= 3:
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


# ---------------------------------------------------------------- a criatura

func vestir(b: Bicho) -> void:
	var d := b.dados
	d["mastro"] = b.partes.get("Mastro")
	d["vela_e"] = b.partes.get("Vela_E")
	d["vela_d"] = b.partes.get("Vela_D")
	d["tam"] = fauna.rng.randf_range(0.9, 1.25)
	d["desvio"] = fauna.rng.randf_range(-0.12, 0.12)
	d["k"] = fauna.rng.randf() * TAU
	d["posto"] = false
	d["giro"] = fauna.rng.randf() * TAU  # rad do mastro no mundo
	d["giro_posto"] = 99.0
	d["fecha"] = 0.0  # 0 a vela aberta, 1 fechada
	d["fecha_posto"] = -1.0
	d["passo"] = 0
	d["pt"] = 0.0
	d["treme"] = 0.0
	var chao := fauna.chao(b.pos.x, b.pos.z)
	if _poleiro.has(b.pos):
		var p: Dictionary = _poleiro[b.pos]
		d["poleiro"] = Vector3(b.pos.x, float(p["y"]), b.pos.z)
		d["n"] = p["n"]
	else:
		d["poleiro"] = Vector3(b.pos.x, chao, b.pos.z)
		d["n"] = fauna.normal(b.pos.x, b.pos.z)
	d["y"] = (d["poleiro"] as Vector3).y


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
				# a vela de frente para o sol (o Z do mastro aponta para ele; tanto faz o lado), com um vai e vem
				# lento em volta
				var r0 := atan2(sol.x, sol.z) + float(d["desvio"]) + 0.3 * sin(b.fase * 0.19 + float(d["k"]))
				var giro := float(d["giro"])
				if absf(angle_difference(giro, r0)) > PI * 0.5:
					r0 += PI
				d["giro"] = rotate_toward(giro, r0, GIRA * dt)
			d["fecha"] = move_toward(float(d["fecha"]), 0.0 if _dia else NOITE_DOBRA, 0.12 * dt)
		FOGE:
			d["pt"] = float(d["pt"]) + dt
			var t := float(d["pt"])
			if t < 0.0:
				return  # o susto: um instante parado
			match int(d["passo"]):
				0:  # fecha a vela
					d["fecha"] = minf(1.0, float(d["fecha"]) + dt / FECHA_T)
					if float(d["fecha"]) >= 1.0:
						_passo(d, 1)
						_poeira(b, d, 4, 0.8)
				1:  # afunda reto
					d["posto"] = false
					var u := minf(1.0, t / AFUNDA_T)
					d["y"] = (d["poleiro"] as Vector3).y - FUNDO * float(d["tam"]) * u * u
					d["treme"] = 0.05 * sin(t * 46.0) * (1.0 - u)
					if u >= 1.0:
						d["treme"] = 0.0
						b.no.visible = false
						b.estado = ESCONDIDO
						_poeira(b, d, 3, 0.6)
		ESCONDIDO:
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0:
				b.estado = EXTRA
				_passo(d, 0)
				d["pt"] = -fauna.rng.randf_range(0.0, 1.5)
		EXTRA:
			d["pt"] = float(d["pt"]) + dt
			var t := float(d["pt"])
			if t < 0.0:
				return
			match int(d["passo"]):
				0:  # sobe de volta, com a vela fechada
					if not b.no.visible:
						b.no.visible = true
						_poeira(b, d, 4, 0.8)
						if _tem_sai and _perto(b.pos, 60.0):
							Som.toque3d(fauna, "fauna_prisma_solar_sai", b.pos, -12.0, 5.0, 60.0)
					d["posto"] = false
					var u := minf(1.0, t / SOBE_T)
					var falta := (1.0 - u) * (1.0 - u)
					d["y"] = (d["poleiro"] as Vector3).y - FUNDO * float(d["tam"]) * falta
					d["treme"] = 0.04 * sin(t * 40.0) * (1.0 - u)
					if u >= 1.0:
						d["treme"] = 0.0
						_passo(d, 1)
				1:  # abre a vela
					d["fecha"] = maxf(0.0 if _dia else NOITE_DOBRA, float(d["fecha"]) - dt / ABRE_T)
					if t >= ABRE_T:
						b.estado = CALMO


func _passo(d: Dictionary, k: int) -> void:
	d["passo"] = k
	d["pt"] = 0.0


func pousar(b: Bicho) -> void:
	var d := b.dados
	if not bool(d["posto"]):
		d["posto"] = true
		var base := Basis(Quaternion(Vector3.UP, Vector3.UP.slerp(d["n"], 0.7).normalized())) * Basis(Vector3.UP,
			b.rumo + float(d["treme"]))
		b.no.global_transform = Transform3D(base.scaled(Vector3.ONE * float(d["tam"])), Vector3(b.pos.x, float(d["y"]), b.pos.z))
	var giro := float(d["giro"])
	if absf(giro - float(d["giro_posto"])) > 0.004:
		d["giro_posto"] = giro
		(d["mastro"] as Node3D).rotation = Vector3(0.0, giro - b.rumo, 0.0)
	var fecha := float(d["fecha"])
	if fecha != float(d["fecha_posto"]):
		d["fecha_posto"] = fecha
		var a := DOBRA * fecha * fecha * (3.0 - 2.0 * fecha)
		(d["vela_e"] as Node3D).rotation = Vector3(0.0, a, 0.0)
		(d["vela_d"] as Node3D).rotation = Vector3(0.0, -a, 0.0)


func espantar(bd: Fauna.Bando, _de: Vector3) -> void:
	for b: Bicho in bd.bichos:
		if b.estado == FOGE or b.estado == ESCONDIDO:
			continue
		var d := b.dados
		if b.estado == EXTRA and int(d["passo"]) == 0:
			# (ainda saindo: desce de novo de onde está)
			b.estado = FOGE
			_passo(d, 1)
			var falta := ((d["poleiro"] as Vector3).y - float(d["y"])) / (FUNDO * float(d["tam"]))
			d["pt"] = AFUNDA_T * sqrt(clampf(falta, 0.0, 1.0))
			continue
		b.estado = FOGE
		_passo(d, 0)
		d["pt"] = -fauna.rng.randf_range(0.0, 0.4)


func _poeira(b: Bicho, d: Dictionary, quantas: int, tam: float) -> void:
	if _perto(b.pos, PERTO + 15.0):
		EfeitosTiro._leva(fauna, Vector3(b.pos.x, (d["poleiro"] as Vector3).y + 0.12, b.pos.z), "smoke_10", POEIRA, false,
			quantas, 0.9, tam, Vector2(0.4, 1.3), Vector3(0, 0.5, 0), 70.0, 1.9)


func _perto(p: Vector3, r: float) -> bool:
	var c := fauna.camera_pos()
	var dx := p.x - c.x
	var dz := p.z - c.z
	return dx * dx + dz * dz < r * r
