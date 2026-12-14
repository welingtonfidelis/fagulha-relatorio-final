extends EspecieFauna
## O cacho-ciano (alagado, comum; relatório §318, no lugar da lesma-bolha da §310): quatro esferas de ver através numa
## fila deitada, ligadas por três anéis de quitina escura, com um órgão aceso dentro de cada esfera. Não tem cabeça
## nem cauda: as duas pontas são iguais, e para voltar ele não vira, só inverte a onda. Rasteja devagar pela margem
## lodosa (o chão seco logo acima da água) por contração: uma onda corre pela fila, cada esfera se achata e segura o
## chão enquanto as outras avançam. De tempos em tempos para, infla as esferas uma atrás da outra (o órgão cresce
## junto) e solta uma nuvem pequena de esporos que brilham. Assustado, murcha e se enfia no lodo; volta quando o
## sossego volta.
## O pivô do modelo fica no chão, embaixo do meio da fila; a fila vai ao longo de Z (tools/fauna_alagado.py).

const SAINDO := 5  # (depois do EXTRA da base) saindo do lodo
const MARGEM := Vector2(0.06, 1.25)  # m acima da água: a faixa de lodo em que ele mora
const AFUNDA := 0.5  # m que ele desce no lodo (murcho, tem um palmo de altura)
const ESPOROS := Vector2(12.0, 26.0)  # s entre uma nuvem e a outra
const EFEITO_PERTO := 70.0  # m da câmera: mais longe, sem a nuvem e sem o som
const REPOUSO := 0.5  # o quanto as esferas ficam cheias no descanso (0: murchas; 1: infladas)
const INFLADA := 1.18  # a escala da esfera inflada (os anéis ainda aparecem entre elas)
const ONDA := 0.07  # m que cada esfera vai e volta na fila ao rastejar
const ONDA_ENTRE := 1.3  # rad da onda entre uma esfera e a vizinha
const VIRA := 0.8  # rad/s
const COR_PELE := Color(0.3, 0.82, 0.92, 0.4)
const COR_BRILHO := Color(0.2, 0.9, 1.0)

var _malha_esporo: QuadMesh
var _malha_lodo: QuadMesh
static var _rampa: Gradient


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 5)
	espalha = 6.0
	espanta = 13.0
	foge_da_onda = true
	anima = 90.0
	desenho = 120.0
	sombra = ["Anel_1", "Anel_2", "Anel_3"]
	passo = Vector2(0.3, 0.3)
	sossego = 6.0
	rampa_max = 20.0


# ---------------------------------------------------------------- a margem

func _nivel() -> float:
	return fauna.mundo.agua_nivel


## A margem lodosa: chão seco logo acima da água, sem encosta forte, sem nada sólido em pé e com água por perto.
func casa_boa(q: Vector3) -> bool:
	var nivel := _nivel()
	if nivel == -INF or not fauna.no_territorio(q.x, q.z):
		return false
	var h := fauna.chao(q.x, q.z) - nivel
	if h < MARGEM.x or h > MARGEM.y or fauna.rampa(q.x, q.z) > rampa_max:
		return false
	for k in 12:
		var a := k * TAU / 6.0
		var r := 4.5 if k < 6 else 9.0
		if fauna.chao(q.x + cos(a) * r, q.z + sin(a) * r) < nivel - 0.05:
			return fauna.livre(q)
	return false


## Cada um no seu canto da margem (longe dos outros do bando).
var _feitos: Array[Vector3] = []
var _feitos_casa := Vector3.INF


func lugar_no_bando(casa: Vector3) -> Vector3:
	if casa != _feitos_casa:
		_feitos_casa = casa
		_feitos.clear()
	var achado := casa
	for t in 24:
		var q := casa + Vector3(fauna.rng.randf_range(-1.0, 1.0), 0.0, fauna.rng.randf_range(-1.0, 1.0)) * espalha
		if not casa_boa(q):
			continue
		var longe := true
		for f in _feitos:
			if Fauna._xz(f - q).length() < 2.8:
				longe = false
				break
		if longe:
			achado = Vector3(q.x, 0.0, q.z)
			break
	_feitos.append(achado)
	return achado


## Um ponto da margem a poucos metros dele (ele é lento), dentro do bando, que dá para chegar e longe dos outros (ou
## onde ele está).
func _passeio(bd: Fauna.Bando, eu: Bicho) -> Vector3:
	for t in 6:
		var a := fauna.rng.randf() * TAU
		var q := eu.pos + Vector3(cos(a), 0.0, sin(a)) * fauna.rng.randf_range(1.5, 4.0)
		if Fauna._xz(q - bd.casa).length() > espalha * 1.4 or not casa_boa(q):
			continue
		var livre_ := true
		for o in bd.bichos:
			if o != eu and (Fauna._xz(o.pos - q).length() < 2.7 or Fauna._xz(o.alvo - q).length() < 2.7):
				livre_ = false
				break
		if livre_ and fauna.passa(eu.pos, q):
			return Vector3(q.x, 0.0, q.z)
	return eu.pos


# ---------------------------------------------------------------- a criatura

## Carrega de antemão os sons e as imagens dos efeitos (na carga do planeta, e não no primeiro susto).
var _aquecido := false


func _aquecer() -> void:
	if _aquecido:
		return
	_aquecido = true
	for nome: String in ["fauna_cacho_ciano", "fauna_cacho_ciano_esporos"]:
		if ResourceLoader.exists(Som.PASTA % nome):
			Som.stream(nome)
	_malha_esporo = QuadMesh.new()
	_malha_esporo.size = Vector2(0.2, 0.2)
	_malha_esporo.material = EfeitosTiro.mat("light_01", Color(0.4, 0.95, 1.0), true, true)
	_malha_lodo = QuadMesh.new()
	_malha_lodo.size = Vector2(0.55, 0.55)
	_malha_lodo.material = EfeitosTiro.mat("dirt_02", Color(0.2, 0.17, 0.12, 0.8), false, true)


func vestir(b: Bicho) -> void:
	_aquecer()
	var esferas: Array[Node3D] = []
	var miolos: Array[Node3D] = []
	var aneis: Array[Node3D] = []
	var z0: Array[float] = []
	# a pele das esferas de cada cacho tem o seu material: de ver através, e acende quando elas enchem
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = COR_PELE
	m.roughness = 0.15
	m.metallic_specular = 0.7
	m.emission_enabled = true
	m.emission = COR_BRILHO
	m.emission_energy_multiplier = 0.0
	m.rim_enabled = true  # (a beira da bolha pega a luz: lê-se a esfera, e o meio fica de ver através)
	m.rim = 0.7
	m.rim_tint = 0.4
	for i in 4:
		var e := b.partes["Esfera_%d" % (i + 1)] as MeshInstance3D
		e.material_override = m
		esferas.append(e)
		z0.append(e.position.z)
		miolos.append(b.partes["Miolo_%d" % (i + 1)] as Node3D)
	for i in 3:
		aneis.append(b.partes["Anel_%d" % (i + 1)] as Node3D)
	b.dados = {"esferas": esferas, "miolos": miolos, "aneis": aneis, "z0": z0, "anel_y": aneis[0].position.y,
		"cheia": [REPOUSO, REPOUSO, REPOUSO, REPOUSO], "esp": -1.0, "mat": m, "brilho": -1.0,
		"prox": fauna.rng.randf_range(2.0, ESPOROS.y), "afunda": 0.0, "atraso": 0.0, "volta": 0.0,
		"onda": fauna.rng.randf() * TAU, "forca": 0.0, "sentido": 1.0, "anda_t": 0.0, "quadro": fauna.rng.randi() % 3,
		"base": Basis.IDENTITY, "base_em": Vector3.INF, "base_rumo": 0.0, "posto": Vector3.INF, "posto_af": -1.0,
		"posto_rumo": 0.0, "soltou": false}
	b.t = fauna.rng.randf_range(0.5, 8.0)
	_posar(b, _media(b.dados["cheia"]))


func _media(cheia: Array) -> float:
	return (float(cheia[0]) + float(cheia[1]) + float(cheia[2]) + float(cheia[3])) * 0.25


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var d: Dictionary = b.dados
	var cheia: Array = d["cheia"]
	var esp: float = d["esp"]
	var rasteja := false
	match b.estado:
		CALMO, ANDA:
			if esp >= 0.0:
				# a nuvem de esporos: parado, as esferas enchem uma atrás da outra, soltam e murcham
				esp += dt
				b.vel = move_toward(b.vel, 0.0, 2.0 * dt)
				if esp < 2.6:
					for i in 4:
						cheia[i] = move_toward(cheia[i], 1.0 if esp > 0.3 * i else REPOUSO, dt / 2.4)
				elif not d["soltou"]:
					d["soltou"] = true
					_esporos(b)
				elif esp > 3.0:
					for i in 4:
						cheia[i] = move_toward(cheia[i], REPOUSO * 0.75, dt / 2.4)
					if esp > 4.6:
						esp = -1.0
						d["prox"] = fauna.rng.randf_range(ESPOROS.x, ESPOROS.y)
				d["esp"] = esp
			else:
				var prox: float = d["prox"] - dt
				d["prox"] = prox
				if prox <= 0.0:
					d["esp"] = 0.0
					d["soltou"] = false
					b.estado = CALMO
					b.t = fauna.rng.randf_range(5.0, 9.0)
				elif b.estado == CALMO:
					b.vel = move_toward(b.vel, 0.0, 2.0 * dt)
					b.t -= dt
					if b.t <= 0.0:
						b.alvo = _passeio(bd, b)
						b.estado = ANDA
						d["anda_t"] = 0.0
				else:
					rasteja = true
					_rastejar(b, d, dt)
					d["anda_t"] = float(d["anda_t"]) + dt
					if Fauna._xz(b.alvo - b.pos).length() < 0.3 or float(d["anda_t"]) > 40.0:
						b.estado = CALMO
						b.t = fauna.rng.randf_range(3.0, 10.0)
				for i in 4:  # as esferas respiram, cada uma no seu tempo
					cheia[i] = move_toward(cheia[i], REPOUSO + 0.06 * sin(b.fase * 0.9 + i * 1.7), dt * 0.25)
		FOGE:
			# murcha depressa e se enfia no lodo
			var atraso: float = d["atraso"] - dt
			d["atraso"] = atraso
			for i in 4:
				cheia[i] = move_toward(cheia[i], 0.0, dt * 2.5)
			if atraso < 0.0:
				var antes: float = d["afunda"]
				if antes == 0.0:
					_lodo(b)
				d["afunda"] = minf(1.0, antes + dt / 1.1)
				if float(d["afunda"]) >= 1.0:
					b.estado = ESCONDIDO
					b.no.visible = false
		ESCONDIDO:
			if bd.sossego > sossego + float(d["volta"]) and Fauna._xz(b.pos - s).length() > espanta + 4.0:
				b.estado = SAINDO
				b.no.visible = true
		SAINDO:
			d["afunda"] = maxf(0.0, float(d["afunda"]) - dt / 2.4)
			for i in 4:
				cheia[i] = move_toward(cheia[i], REPOUSO, dt * 0.22)
			if float(d["afunda"]) <= 0.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(2.0, 6.0)
				d["prox"] = maxf(float(d["prox"]), 4.0)
	if b.estado == ESCONDIDO:
		return
	var forca: float = move_toward(d["forca"], 1.0 if rasteja else 0.0, dt * 1.5)
	d["forca"] = forca
	# as poses custam: parado no descanso (só respirando), uma vez a cada três quadros
	var quadro: int = int(d["quadro"]) + 1
	d["quadro"] = quadro
	if forca <= 0.0 and b.estado == CALMO and esp < 0.0 and quadro % 3 != 0:
		return
	_posar(b, _media(cheia))


## Rasteja até `b.alvo` pelo próprio eixo: vira devagar, e só avança quando a fila aponta para lá. As duas pontas são
## iguais: se o destino fica para trás, vai de ré (a onda corre para o outro lado).
func _rastejar(b: Bicho, d: Dictionary, dt: float) -> void:
	var para := Fauna._xz(b.alvo - b.pos)
	var dist := para.length()
	if dist < 0.01:
		return
	var erro := wrapf(atan2(-para.x, -para.z) - b.rumo, -PI, PI)
	var sentido: float = d["sentido"]
	if float(d["anda_t"]) == 0.0:
		sentido = 1.0 if absf(erro) <= PI * 0.5 else -1.0
		d["sentido"] = sentido
	if sentido < 0.0:
		erro = wrapf(erro + PI, -PI, PI)
	var vira := clampf(erro, -VIRA * dt, VIRA * dt)
	b.rumo = wrapf(b.rumo + vira, -PI, PI)
	var alinhado := clampf(cos(erro), 0.0, 1.0)
	b.vel = move_toward(b.vel, passo.x * alinhado * alinhado * clampf(dist / 0.6, 0.3, 1.0), 0.6 * dt)
	var anda := minf(b.vel * dt, dist)
	b.pos += Basis(Vector3.UP, b.rumo) * Vector3(0.0, 0.0, -sentido) * anda
	# a onda anda com o chão que passa (a esfera que segura o chão não escorrega) e um pouco com a virada
	d["onda"] = wrapf(float(d["onda"]) + anda / ONDA + absf(vira) * 2.5, 0.0, TAU)


## As poses: cada esfera no seu lugar da fila (a onda), o tamanho pelo quanto está cheia (murcha é uma almofada baixa;
## inflada, uma bola maior), o órgão aceso e os anéis no meio das vizinhas.
func _posar(b: Bicho, media: float) -> void:
	var d: Dictionary = b.dados
	var cheia: Array = d["cheia"]
	var esferas: Array[Node3D] = d["esferas"]
	var miolos: Array[Node3D] = d["miolos"]
	var aneis: Array[Node3D] = d["aneis"]
	var z0: Array[float] = d["z0"]
	var forca: float = d["forca"]
	var onda: float = d["onda"]
	var sentido: float = d["sentido"]
	# a fila estica quando as esferas inflam (os anéis continuam à mostra entre elas) e encolhe quando murcham
	var estica := 1.0 + 0.16 * clampf((media - REPOUSO) / (1.0 - REPOUSO), 0.0, 1.0) \
			- 0.2 * clampf((REPOUSO - media) / REPOUSO, 0.0, 1.0)
	var z_antes := 0.0
	var alto_antes := 1.0
	for i in 4:
		var c: float = cheia[i]
		var lado := 1.0
		var alto := 1.0
		if c >= REPOUSO:
			lado = lerpf(1.0, INFLADA, (c - REPOUSO) / (1.0 - REPOUSO))
			if c > 0.94:
				lado *= 1.0 + 0.02 * sin(b.fase * 31.0 + i)  # cheia, treme
			alto = lado
		else:
			lado = lerpf(0.74, 1.0, c / REPOUSO)
			alto = lerpf(0.26, 1.0, c / REPOUSO)
		# a onda: `j` conta da ponta que vai na frente; a esfera parada no chão (segura) fica baixa e larga
		var j := float(i) if sentido > 0.0 else float(3 - i)
		var f := onda + ONDA_ENTRE * j
		var segura := -cos(f) * forca
		var z: float = z0[i] * estica - sentido * ONDA * forca * sin(f)
		lado *= 1.0 + 0.06 * segura
		alto *= 1.0 - 0.07 * segura
		var e := esferas[i]
		e.position.z = z
		e.scale = Vector3(lado, alto, lado)
		miolos[i].scale = Vector3.ONE * lerpf(0.55, 1.5, c * c) / maxf(lado, 0.5)
		if i > 0:
			var a := aneis[i - 1]
			a.position = Vector3(0.0, float(d["anel_y"]) * minf(1.0, 0.5 * (alto + alto_antes)), 0.5 * (z + z_antes))
		z_antes = z
		alto_antes = alto
	if absf(media - float(d["brilho"])) > 0.01:
		d["brilho"] = media
		var m: StandardMaterial3D = d["mat"]
		var cheio := clampf((media - REPOUSO) / (1.0 - REPOUSO), 0.0, 1.0)
		m.emission_energy_multiplier = 0.05 + 0.8 * cheio * cheio
		m.albedo_color.a = lerpf(COR_PELE.a, 0.6, cheio)


func pousar(b: Bicho) -> void:
	var d: Dictionary = b.dados
	var afunda: float = d["afunda"]
	if b.pos == d["posto"] and afunda == float(d["posto_af"]) and b.rumo == float(d["posto_rumo"]):
		return
	d["posto"] = b.pos
	d["posto_af"] = afunda
	d["posto_rumo"] = b.rumo
	# a base deitada no relevo custa cinco alturas: só de 20 em 20 cm (ou quando vira)
	if b.pos.distance_squared_to(d["base_em"]) > 0.04 or absf(b.rumo - float(d["base_rumo"])) > 0.03:
		d["base"] = fauna.assentar(Basis(Vector3.UP, b.rumo), b.pos, 1.0)
		d["base_em"] = b.pos
		d["base_rumo"] = b.rumo
	var base: Basis = d["base"]
	b.no.global_transform = Transform3D(base, Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.02 - AFUNDA * afunda, b.pos.z))


## O susto: murcham e se enfiam no lodo, cada um no seu instante.
func espantar(bd: Fauna.Bando, _de: Vector3) -> void:
	for b in bd.bichos:
		if b.estado == ESCONDIDO:
			continue
		b.estado = FOGE
		b.vel = 0.0
		b.dados["esp"] = -1.0
		b.dados["atraso"] = fauna.rng.randf_range(0.0, 0.35)
		b.dados["volta"] = fauna.rng.randf_range(0.0, 5.0)


# ---------------------------------------------------------------- os efeitos

func _perto_de_quem_olha(p: Vector3) -> bool:
	return Fauna._xz(p - fauna.camera_pos()).length() < EFEITO_PERTO


## A nuvem pequena de esporos que brilham, saindo das quatro esferas.
func _esporos(b: Bicho) -> void:
	if not _perto_de_quem_olha(b.pos):
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.75
	p.amount = 18
	p.lifetime = 4.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.15, 0.1, 0.95)
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0.0, 0.12, 0.0)
	p.damping_min = 0.35
	p.damping_max = 0.7
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.2
	p.color_ramp = _some()
	p.mesh = _malha_esporo
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_soltar(p, Transform3D(b.no.global_basis, b.no.global_position + b.no.global_basis.y * 0.8))
	fauna.som("fauna_cacho_ciano_esporos", b.no.global_position + Vector3.UP * 0.6, -9.0, EFEITO_PERTO)


## O lodo que espirra quando ele se enfia.
func _lodo(b: Bicho) -> void:
	if not _perto_de_quem_olha(b.pos):
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 6
	p.lifetime = 0.9
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.1, 0.02, 0.9)
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0.0, -5.0, 0.0)
	p.angle_max = 360.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	p.color_ramp = _some()
	p.mesh = _malha_lodo
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_soltar(p, Transform3D(b.no.global_basis, b.no.global_position + Vector3.UP * 0.15))


## A rampa das partículas: aparecem, ficam e somem.
static func _some() -> Gradient:
	if _rampa == null:
		_rampa = Gradient.new()
		_rampa.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
		_rampa.offsets = PackedFloat32Array([0.0, 0.08, 0.6, 1.0])
	return _rampa


## Põe as partículas no mundo (a posição antes de entrar na cena, como no `EfeitosTiro`) e as solta no fim.
func _soltar(p: CPUParticles3D, onde: Transform3D) -> void:
	p.top_level = true
	p.transform = onde
	p.emitting = true
	fauna.add_child(p)
	fauna.get_tree().create_timer(p.lifetime + 0.4).timeout.connect(p.queue_free)
