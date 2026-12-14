extends EspecieFauna
## O trípode-pistão (deserto, comum; relatório §318, no lugar do gafanhoto-mola): uma cápsula de seis lados, de pé,
## sobre três hastes hidráulicas a 120° (a camisa de quitina e a vareta acesa que entra e sai dela), com um bulbo
## aceso pendurado embaixo. Não tem asas, face nem frente: os três lados são iguais. Vai de uma formação de rocha a
## outra em saltos longos, em parábola: antes de cada salto as três hastes se comprimem como molas (as varetas somem
## nas camisas), soltam um estalo seco de metal e disparam; no ar ele gira em volta do próprio eixo, com as hastes
## juntas para baixo, e pousa amassando as três. Pousa em cima das pedras baixas e largas ou na areia ao pé das
## agulhas, dos afloramentos e das costelas; cada haste se ajusta ao desnível do pé dela. Com a sonda perto (ou uma
## onda nascendo), o bando inteiro salta para longe, dois saltos compridos seguidos, e fica arisco: se a sonda
## insiste, salta de novo.
##
## O salto é uma conta: nada de física (dois raios só ao escolher o pouso, para o arco não cruzar uma agulha).
##
## O modelo (tools/fauna_deserto.py): `Corpo` (sobe e desce), `Bulbo`, `Haste_1`…`Haste_3` (o pivô no ombro, a haste
## ao longo de -Y do nó) com `Pistao_1`…`Pistao_3` (o pivô no pé: fica em y = -comprimento).

const PECAS: Array[String] = ["agulha0", "agulha1", "agulha2", "afloramento0", "afloramento1", "pedra0", "pedra1", "pedra2",
	"costelas", "arco"]
const SOBE_EM: Array[String] = ["pedra0", "pedra1", "pedra2", "afloramento0", "afloramento1"]  # as de pousar em cima
const PERTO_PECAS := 22.0  # m: a casa tem pelo menos duas formações a menos disto
const PERTO := 60.0  # m da câmera: mais longe, sem a poeira e sem respirar
const OUVE := 85.0  # m da câmera: mais longe, sem o estalo
const POEIRA := Color(0.8, 0.63, 0.46, 0.55)
## As medidas do modelo (tools/fauna_deserto.py).
const OMBRO_Y := 0.70
const OMBRO_R := 0.16
const PE_R := 0.46
const COMP_MIN := 0.44
const COMP_MAX := 0.82
## As poses: a altura do ombro acima dos pés e o raio dos pés.
const DE_PE := Vector2(0.70, PE_R)
const ENCOLHE := Vector2(0.39, PE_R)
const ESTICA := Vector2(0.80, 0.34)
const NO_AR := Vector2(0.66, 0.2)
const TERCO := TAU / 3.0

var _pontos: Array = []  # {"c": o pé da peça (x, 0, z), "raio", "pd": a peça (se dá para pousar em cima)}
var _pontos_prontos := false
var _faces := {}  # nome da peça -> os triângulos da malha
var _yaw: Array[Basis] = []  # o giro de cada haste em volta da cápsula
var _dir: Array[Vector3] = []  # para onde cada haste abre
var _so_chao := false
var _tem_estalo := false


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(4, 7)
	espalha = 9.0
	espanta = 16.0
	fuga = Vector2(10.0, 15.0)  # m de cada salto de fuga
	sossego = 6.0
	rampa_max = 24.0
	desenho = 170.0
	sombra = ["Corpo", "Haste_1", "Haste_2", "Haste_3"]
	confere_solido = false  # (pousa em cima das pedras)
	for k in 3:
		var a := PI * 0.5 + k * TERCO
		_dir.append(Vector3(cos(a), 0.0, sin(a)))
		_yaw.append(Basis(Vector3.UP, atan2(-cos(a), -sin(a))))
	_tem_estalo = ResourceLoader.exists(Som.PASTA % "fauna_tripode_pistao_estalo")


# ---------------------------------------------------------------- onde mora e onde pousa

func _achar_pontos() -> void:
	_pontos_prontos = true
	for nome in PECAS:
		for pd: Dictionary in fauna.pecas([nome]):
			var c: Vector3 = pd["pos"]
			var p := {"c": Fauna._xz(c), "raio": minf(float(pd["raio"]), 3.0)}
			var alto := float(pd["topo"]) - fauna.chao(c.x, c.z)
			if nome in SOBE_EM and alto > 0.45 and alto < 3.4 and float(pd["raio"]) > 1.1:
				var q := pd.duplicate()
				q["nome"] = nome
				p["pd"] = q
			_pontos.append(p)


func casa_boa(q: Vector3) -> bool:
	if not (fauna.chao_bom(q.x, q.z, rampa_max) and fauna.livre(q)):
		return false
	if _so_chao:
		return true
	if not _pontos_prontos:
		_achar_pontos()
	var n := 0
	for p: Dictionary in _pontos:
		var c: Vector3 = p["c"]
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


## Os triângulos da malha de uma peça da flora (vazio se não achar).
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


## A altura do alto da pedra `pd` em (x, z), ou -INF se o ponto cai fora dela.
func _alto_da_pedra(pd: Dictionary, x: float, z: float) -> float:
	var faces := _malha(String(pd["nome"]))
	if faces.is_empty():
		return -INF
	var xf: Transform3D = pd["xf"]
	var inv := xf.affine_inverse()
	var o := inv * Vector3(x, float(pd["topo"]) + 2.0, z)
	var dir := inv.basis * Vector3.DOWN
	var melhor := -INF
	for i in range(0, faces.size(), 3):
		var h: Variant = Geometry3D.ray_intersects_triangle(o, dir, faces[i], faces[i + 1], faces[i + 2])
		if h != null:
			melhor = maxf(melhor, (xf * (h as Vector3)).y)
	return melhor


## Os pousos do bando: o alto das pedras baixas e largas em volta da casa (a altura do meio e a de seis pontos em
## volta, onde os pés caem) e a areia ao pé de cada formação. Feita uma vez, no primeiro salto.
func _pousos(bd: Fauna.Bando) -> Array:
	if bd.dados.has("pousos"):
		return bd.dados["pousos"]
	if not _pontos_prontos:
		_achar_pontos()
	var lista: Array = []
	var casa := Fauna._xz(bd.casa)
	var prisma := fauna.especie("prisma_solar")
	for p: Dictionary in _pontos:
		var c: Vector3 = p["c"]
		if (c - casa).length() > PERTO_PECAS + 2.0:
			continue
		if p.has("pd") and not (prisma != null and prisma.has_method("poleiro_perto") and prisma.call("poleiro_perto", c, 2.6)):
			var pd: Dictionary = p["pd"]
			var meio := _alto_da_pedra(pd, c.x, c.z)
			var anel := PackedFloat32Array()
			var certo := meio > -INF
			for j in 6:
				if not certo:
					break
				var h := _alto_da_pedra(pd, c.x + cos(j * TAU / 6.0) * PE_R * 1.25, c.z + sin(j * TAU / 6.0) * PE_R * 1.25)
				certo = h > -INF and absf(h - meio) < 0.3
				anel.append(h)
			if certo:
				lista.append({"pos": c, "y": meio, "anel": anel})
		# a areia ao pé: dois pontos em volta
		var a0 := fauna.rng.randf() * TAU
		for j in 2:
			var a := a0 + j * PI + fauna.rng.randf_range(-0.6, 0.6)
			var q := c + Vector3(cos(a), 0.0, sin(a)) * (float(p["raio"]) + fauna.rng.randf_range(0.9, 1.5))
			_so_chao = true
			var bom := casa_boa(q)
			_so_chao = false
			if bom:
				lista.append({"pos": q})
	bd.dados["pousos"] = lista
	return lista


## O pouso do próximo salto calmo: um dos pousos do bando que não tenha dono, ou um ponto perto da casa.
func _proximo(b: Bicho, bd: Fauna.Bando) -> Dictionary:
	var lista := _pousos(bd)
	var rng := fauna.rng
	for t in 5:
		var pouso: Dictionary
		if not lista.is_empty() and rng.randf() < 0.85:
			pouso = lista[rng.randi() % lista.size()]
		else:
			var q := bd.casa + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * espalha
			_so_chao = true
			var bom := casa_boa(q)
			_so_chao = false
			if not bom:
				continue
			pouso = {"pos": Vector3(q.x, 0.0, q.z)}
		var q: Vector3 = pouso["pos"]
		var longe := Fauna._xz(q - b.pos).length()
		if longe < 4.0 or longe > 19.0:
			continue
		var ocupado := false
		for o: Bicho in bd.bichos:
			if o != b and (Fauna._xz(o.pos - q).length() < 1.5 or Fauna._xz(o.alvo - q).length() < 1.5):
				ocupado = true
				break
		if not ocupado:
			return pouso
	return {}


# ---------------------------------------------------------------- a criatura

func vestir(b: Bicho) -> void:
	var d := b.dados
	d["corpo"] = b.partes.get("Corpo")
	d["bulbo"] = b.partes.get("Bulbo")
	d["hastes"] = [b.partes.get("Haste_1"), b.partes.get("Haste_2"), b.partes.get("Haste_3")]
	d["pistoes"] = [b.partes.get("Pistao_1"), b.partes.get("Pistao_2"), b.partes.get("Pistao_3")]
	d["tam"] = fauna.rng.randf_range(1.1, 1.4)
	d["posto"] = false
	d["y"] = fauna.chao(b.pos.x, b.pos.z)
	d["dy"] = PackedFloat32Array([0.0, 0.0, 0.0])  # o desnível de cada pé (m do modelo)
	d["pose"] = DE_PE
	d["vale_dy"] = 1.0
	d["gira"] = 0.0  # rad a mais em volta do eixo, no ar
	d["tomba"] = 0.0
	d["eixo"] = Vector3.RIGHT
	d["sf"] = 0  # 0 pousado, 1 comprimindo, 2 no ar, 3 pousando
	d["st"] = 0.0
	d["pulos"] = 0
	d["espera"] = 0.0
	d["de"] = Vector3.ZERO
	b.alvo = b.pos
	b.t = fauna.rng.randf_range(0.5, 8.0)
	if _assentar(b, d, {"pos": b.pos}):
		d["y"] = (d["p1"] as Vector3).y
		d["dy"] = d["dy1"]


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var d := b.dados
	match b.estado:
		CALMO:
			b.t -= dt
			if b.t <= 0.0:
				var pouso := _proximo(b, bd)
				if pouso.is_empty() or not _saltar(b, d, pouso, false):
					b.t = fauna.rng.randf_range(2.0, 5.0)
				else:
					b.estado = ANDA
			elif _perto(b.pos, PERTO):
				# respira: a cápsula sobe e desce um nada nas hastes, e o bulbo pulsa (só eles: as hastes não mexem)
				b.fase += dt
				var r := sin(b.fase * 1.4)
				(d["corpo"] as Node3D).position.y = DE_PE.x - OMBRO_Y + 0.016 * r
				(d["bulbo"] as Node3D).scale = Vector3(1.0 - 0.06 * r, 1.0 + 0.1 * r, 1.0 - 0.06 * r)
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
			if not _fugir(b, d):
				b.estado = ESCONDIDO
		ESCONDIDO:  # arisco: parado, atento à sonda
			var longe := Fauna._xz(b.pos - s).length()
			if longe < espanta * 0.7:
				d["de"] = s
				d["pulos"] = 1
				d["espera"] = fauna.rng.randf_range(0.0, 0.3)
				b.estado = FOGE
			elif bd.sossego > sossego and longe > espanta + 5.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(1.0, 6.0)


## Um salto de fuga: para longe de quem assustou, na areia, por um arco livre.
func _fugir(b: Bicho, d: Dictionary) -> bool:
	var dir := fauna.fugir_de(b.pos, d["de"])
	var longe := fauna.rng.randf_range(fuga.x, fuga.y)
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		for k: float in [1.0, 0.65]:
			var q := b.pos + dir.rotated(Vector3.UP, a) * longe * k
			_so_chao = true
			var bom := casa_boa(q)
			_so_chao = false
			if bom and _saltar(b, d, {"pos": Vector3(q.x, 0.0, q.z)}, true):
				return true
	return false


## Onde ficam a cápsula e os três pés no pouso: `p1` (o ponto de referência, com a altura) e `dy1` (o desnível de
## cada pé em relação a ele). False se o lugar é torto demais para as hastes.
func _assentar(b: Bicho, d: Dictionary, pouso: Dictionary) -> bool:
	var q: Vector3 = pouso["pos"]
	var tam := float(d["tam"])
	var meio: float
	var pes := PackedFloat32Array()
	if pouso.has("anel"):
		meio = float(pouso["y"])
		var anel: PackedFloat32Array = pouso["anel"]
		for k in 3:
			# (o pé k fica no ângulo a_k - rumo do mundo; a altura vem dos dois pontos do anel em volta dele)
			var a := fposmod(PI * 0.5 + k * TERCO - b.rumo, TAU) / (TAU / 6.0)
			var j := int(a) % 6
			pes.append(lerpf(anel[j], anel[(j + 1) % 6], a - floorf(a)))
	else:
		meio = fauna.chao(q.x, q.z)
		var giro := Basis(Vector3.UP, b.rumo)
		for k in 3:
			var pe := q + giro * _dir[k] * (PE_R * tam)
			pes.append(fauna.chao(pe.x, pe.z))
	var baixo := minf(pes[0], minf(pes[1], pes[2]))
	var alto := maxf(pes[0], maxf(pes[1], pes[2]))
	if alto - baixo > 0.36 * tam or meio - baixo > 0.3 * tam:
		return false
	var y := baixo + 0.06 * tam
	d["p1"] = Vector3(q.x, y, q.z)
	d["dy1"] = PackedFloat32Array([(pes[0] - y) / tam, (pes[1] - y) / tam, (pes[2] - y) / tam])
	return true


## O arco de `p0` a `p1`, com o alto `h`, não cruza nada sólido (dois raios pela ponta do arco).
func _arco_livre(p0: Vector3, p1: Vector3, h: float) -> bool:
	var topo := (p0 + p1) * 0.5
	topo.y = maxf(p0.y, p1.y) + h
	var a := p0 + Vector3.UP * 1.3
	var c := p1 + Vector3.UP * 1.3
	return fauna.raio(a, topo) and fauna.raio(topo, c)


func _saltar(b: Bicho, d: Dictionary, pouso: Dictionary, rapido: bool) -> bool:
	if not _assentar(b, d, pouso):
		return false
	var p0 := Vector3(b.pos.x, float(d["y"]), b.pos.z)
	var p1: Vector3 = d["p1"]
	var longe := Fauna._xz(p1 - p0).length()
	var h := 1.0 + 0.22 * longe
	if not _arco_livre(p0, p1, h):
		fauna.desvios += 1
		return false
	d["p0"] = p0
	d["dur"] = 0.6 + 0.065 * longe
	d["h"] = h
	d["prep"] = 0.3 if rapido else 0.62
	d["estalou"] = false
	d["voltas"] = TERCO * (2 + int(longe / 6.0))  # (os três lados são iguais: um terço de volta não se nota no pouso)
	var anda := Fauna._xz(p1 - p0)
	d["eixo"] = Vector3.UP.cross(anda.normalized()) if longe > 0.1 else Vector3.RIGHT
	d["sf"] = 1
	d["st"] = 0.0
	b.alvo = Vector3(p1.x, 0.0, p1.z)
	return true


## Um quadro do salto; devolve true quando ele acabou (pousado).
func _salto(b: Bicho, d: Dictionary, dt: float) -> bool:
	d["posto"] = false
	d["st"] = float(d["st"]) + dt
	var t := float(d["st"])
	var p0: Vector3 = d["p0"]
	var p1: Vector3 = d["p1"]
	match int(d["sf"]):
		1:  # as hastes se comprimem, a trava estala e solta
			var prep := float(d["prep"])
			var k := minf(1.0, t / (prep * 0.7))
			d["pose"] = DE_PE.lerp(ENCOLHE, k * k * (3.0 - 2.0 * k))
			if not bool(d["estalou"]) and t >= prep - 0.1:
				d["estalou"] = true
				if _tem_estalo and _perto(b.pos, OUVE):
					Som.toque3d(fauna, "fauna_tripode_pistao_estalo", b.pos + Vector3.UP * 0.5, -4.0, 7.0, OUVE + 10.0)
			if t >= prep:
				d["sf"] = 2
				d["st"] = 0.0
				_poeira(b.pos, float(d["y"]), 3)
		2:  # no ar: a parábola, girando em volta do eixo
			var dur := float(d["dur"])
			var u := minf(1.0, t / dur)
			var h := float(d["h"])
			b.pos = Vector3(lerpf(p0.x, p1.x, u), 0.0, lerpf(p0.z, p1.z, u))
			d["y"] = lerpf(p0.y, p1.y, u) + h * 4.0 * u * (1.0 - u)
			d["gira"] = float(d["voltas"]) * u * u * (3.0 - 2.0 * u)
			d["tomba"] = 0.42 * (1.0 - 2.0 * u) * smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.92, 1.0, u))
			# as hastes disparam, juntam-se para baixo no alto e abrem de novo para o pouso
			if u < 0.1:
				d["pose"] = ENCOLHE.lerp(ESTICA, u / 0.1)
				d["vale_dy"] = 1.0 - u / 0.1
			elif u < 0.3:
				d["pose"] = ESTICA.lerp(NO_AR, (u - 0.1) / 0.2)
				d["vale_dy"] = 0.0
				d["dy"] = d["dy1"]
			elif u < 0.72:
				d["pose"] = NO_AR
			else:
				var k := (u - 0.72) / 0.28
				d["pose"] = NO_AR.lerp(Vector2(0.76, PE_R), k)
				d["vale_dy"] = k
			if u >= 1.0:
				d["sf"] = 3
				d["st"] = 0.0
				d["y"] = p1.y
				d["gira"] = 0.0
				d["tomba"] = 0.0
				d["vale_dy"] = 1.0
				_poeira(b.pos, p1.y, 4)
		3:  # o pouso: as três hastes amassam e voltam
			var k := minf(1.0, t / 0.34)
			var m := sin(PI * minf(1.0, k * 1.25)) if k < 0.8 else 0.0
			d["pose"] = Vector2(lerpf(0.76, DE_PE.x, minf(1.0, k * 2.0)) - 0.27 * m, PE_R)
			if k >= 1.0:
				d["sf"] = 0
				d["pose"] = DE_PE
				return true
	return false


func pousar(b: Bicho) -> void:
	var d := b.dados
	if bool(d["posto"]):
		return
	d["posto"] = int(d["sf"]) == 0
	var tam := float(d["tam"])
	var base := Basis(Vector3.UP, b.rumo + float(d["gira"]))
	if float(d["tomba"]) != 0.0:
		base = Basis(d["eixo"], float(d["tomba"])) * base
	b.no.global_transform = Transform3D(base.scaled(Vector3.ONE * tam), Vector3(b.pos.x, float(d["y"]), b.pos.z))
	# a cápsula e as três hastes: a altura do ombro e o raio dos pés dão o ângulo e o comprimento de cada uma
	var pose: Vector2 = d["pose"]
	(d["corpo"] as Node3D).position.y = pose.x - OMBRO_Y
	var dy: PackedFloat32Array = d["dy"]
	var vale := float(d["vale_dy"])
	var hastes: Array = d["hastes"]
	var pistoes: Array = d["pistoes"]
	var dx := pose.y - OMBRO_R
	for k in 3:
		var h := pose.x - dy[k] * vale
		(hastes[k] as Node3D).basis = _yaw[k] * Basis(Vector3.RIGHT, atan2(dx, h))
		(pistoes[k] as Node3D).position = Vector3(0.0, -clampf(sqrt(dx * dx + h * h), COMP_MIN, COMP_MAX), 0.0)
	# o bulbo amassa com as hastes e estica no disparo
	var cheio := clampf((pose.x - ENCOLHE.x) / (DE_PE.x - ENCOLHE.x), 0.0, 1.4)
	var largo := lerpf(1.3, 1.0, minf(cheio, 1.0))
	(d["bulbo"] as Node3D).scale = Vector3(largo, lerpf(0.45, 1.0, cheio), largo)


func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b: Bicho in bd.bichos:
		var d := b.dados
		d["de"] = de
		d["pulos"] = 2
		if int(d["sf"]) == 0:
			d["espera"] = fauna.rng.randf_range(0.0, 0.45)
		b.estado = FOGE
		b.t = 0.0


func _poeira(p: Vector3, y: float, quantas: int) -> void:
	if _perto(p, PERTO):
		EfeitosTiro._leva(fauna, Vector3(p.x, y + 0.12, p.z), "smoke_10", POEIRA, false, quantas, 0.8, 0.6,
			Vector2(0.4, 1.2), Vector3(0, 0.4, 0), 75.0, 1.8)


func _perto(p: Vector3, r: float) -> bool:
	var c := fauna.camera_pos()
	var dx := p.x - c.x
	var dz := p.z - c.z
	return dx * dx + dz * dz < r * r
