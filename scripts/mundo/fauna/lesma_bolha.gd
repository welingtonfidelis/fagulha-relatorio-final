extends EspecieFauna
## A lesma-bolha (alagado, comum; relatório §310): o corpo comprido de faixas de quitina, sem pernas, com três bolsas
## de ver através nas costas. Rasteja devagar pela margem lodosa (o chão seco logo acima da água); de tempos em
## tempos para, infla as bolsas uma atrás da outra (o miolo aceso cresce junto) e solta uma nuvem pequena de esporos
## que brilham. Assustada, murcha as bolsas e se enfia no lodo; volta quando o sossego volta.
## O pivô do modelo fica no chão (tools/fauna_alagado.py).

const SAINDO := 5  # (depois do EXTRA da base) saindo do lodo
const MARGEM := Vector2(0.06, 1.25)  # m acima da água: a faixa de lodo em que ela mora
const AFUNDA := 0.62  # m que ela desce no lodo
const ESPOROS := Vector2(12.0, 26.0)  # s entre uma nuvem e a outra
const EFEITO_PERTO := 70.0  # m da câmera: mais longe, sem a nuvem e sem o som
const REPOUSO := 0.3  # o quanto as bolsas ficam cheias no descanso
const COR_BOLSA := Color(0.3, 0.9, 0.74, 0.5)
const COR_BRILHO := Color(0.2, 1.0, 0.66)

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
	sombra = ["Corpo"]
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


## Cada uma no seu canto da margem (longe mais de 1,2 m das outras do bando).
var _feitas: Array[Vector3] = []
var _feitas_casa := Vector3.INF


func lugar_no_bando(casa: Vector3) -> Vector3:
	if casa != _feitas_casa:
		_feitas_casa = casa
		_feitas.clear()
	var achado := casa
	for t in 24:
		var q := casa + Vector3(fauna.rng.randf_range(-1.0, 1.0), 0.0, fauna.rng.randf_range(-1.0, 1.0)) * espalha
		if not casa_boa(q):
			continue
		var longe := true
		for f in _feitas:
			if Fauna._xz(f - q).length() < 2.3:
				longe = false
				break
		if longe:
			achado = Vector3(q.x, 0.0, q.z)
			break
	_feitas.append(achado)
	return achado


## Um ponto da margem perto da casa, que dá para chegar e longe das outras do bando (ou onde ela está).
func _passeio(bd: Fauna.Bando, eu: Bicho) -> Vector3:
	for t in 5:
		var q := bd.casa + Vector3(fauna.rng.randf_range(-1.0, 1.0), 0.0, fauna.rng.randf_range(-1.0, 1.0)) * espalha
		if Fauna._xz(q - eu.pos).length() > 4.0:
			q = eu.pos + Fauna._xz(q - eu.pos).normalized() * 4.0  # (um passeio curto: ela é lenta)
		var livre_ := true
		for o in bd.bichos:
			if o != eu and (Fauna._xz(o.pos - q).length() < 2.2 or Fauna._xz(o.alvo - q).length() < 2.2):
				livre_ = false
				break
		if livre_ and casa_boa(q) and fauna.passa(eu.pos, q):
			return Vector3(q.x, 0.0, q.z)
	return eu.pos


# ---------------------------------------------------------------- o bicho

## Carrega de antemão os sons e as imagens dos efeitos (na carga do planeta, e não no primeiro susto).
var _aquecido := false


func _aquecer() -> void:
	if _aquecido:
		return
	_aquecido = true
	for nome: String in ["fauna_lesma_bolha", "fauna_lesma_bolha_esporos"]:
		if ResourceLoader.exists(Som.PASTA % nome):
			Som.stream(nome)
	_malha_esporo = QuadMesh.new()
	_malha_esporo.size = Vector2(0.2, 0.2)
	_malha_esporo.material = EfeitosTiro.mat("light_01", Color(0.4, 1.0, 0.72), true, true)
	_malha_lodo = QuadMesh.new()
	_malha_lodo.size = Vector2(0.55, 0.55)
	_malha_lodo.material = EfeitosTiro.mat("dirt_02", Color(0.2, 0.17, 0.12, 0.8), false, true)


func vestir(b: Bicho) -> void:
	_aquecer()
	var bolsas: Array[Node3D] = []
	var miolos: Array[Node3D] = []
	for i in 3:
		bolsas.append(b.partes["Bolsa_%d" % (i + 1)] as Node3D)
		miolos.append(b.partes["Miolo_%d" % (i + 1)] as Node3D)
	# a pele das bolsas de cada lesma tem o seu material: de ver através, e acende quando elas enchem
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = COR_BOLSA
	m.roughness = 0.15
	m.metallic_specular = 0.7
	m.emission_enabled = true
	m.emission = COR_BRILHO
	m.emission_energy_multiplier = 0.0
	for bo in bolsas:
		var mi := bo as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(k) is StandardMaterial3D:  # (a membrana `transl_*`; o colar é `pecas`)
				mi.set_surface_override_material(k, m)
	b.dados = {"bolsas": bolsas, "miolos": miolos, "corpo": b.partes["Corpo"] as Node3D,
		"cabeca": b.partes["Cabeca"] as Node3D, "cheia": [REPOUSO, REPOUSO, REPOUSO], "esp": -1.0, "mat": m, "brilho": -1.0,
		"prox": fauna.rng.randf_range(2.0, ESPOROS.y), "afunda": 0.0, "atraso": 0.0, "volta": 0.0,
		"base": Basis.IDENTITY, "base_em": Vector3.INF, "base_rumo": 0.0, "posto": Vector3.INF, "posto_af": -1.0,
		"posto_rumo": 0.0, "soltou": false}
	b.t = fauna.rng.randf_range(0.5, 8.0)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var d: Dictionary = b.dados
	var cheia: Array = d["cheia"]
	var alvo_cheia := REPOUSO  # (cada bolsa vai para o seu; este é o de todas no descanso)
	var pressa := 0.6
	var esp: float = d["esp"]
	match b.estado:
		CALMO, ANDA:
			if esp >= 0.0:
				# a nuvem de esporos: parada, as bolsas enchem uma atrás da outra, soltam e murcham
				esp += dt
				b.vel = move_toward(b.vel, 0.0, 2.0 * dt)
				if esp < 2.2:
					for i in 3:
						cheia[i] = move_toward(cheia[i], 1.0 if esp > 0.3 * i else REPOUSO, dt / 1.3)
				elif not d["soltou"]:
					d["soltou"] = true
					_esporos(b)
				elif esp > 2.6:
					for i in 3:
						cheia[i] = move_toward(cheia[i], REPOUSO * 0.6, dt / 1.1)
					if esp > 4.2:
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
				else:
					ir(b, passo.x, dt, 0.6)
					if Fauna._xz(b.alvo - b.pos).length() < 0.25:
						b.estado = CALMO
						b.t = fauna.rng.randf_range(3.0, 10.0)
				for i in 3:  # as bolsas respiram, cada uma no seu tempo
					cheia[i] = move_toward(cheia[i], REPOUSO + 0.07 * sin(b.fase * 0.9 + i * 1.7), dt * 0.25)
		FOGE:
			# murcha depressa e se enfia no lodo
			var atraso: float = d["atraso"] - dt
			d["atraso"] = atraso
			for i in 3:
				cheia[i] = move_toward(cheia[i], 0.0, dt * 3.0)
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
			for i in 3:
				cheia[i] = move_toward(cheia[i], REPOUSO, dt * 0.2)
			if float(d["afunda"]) <= 0.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(2.0, 6.0)
				d["prox"] = maxf(float(d["prox"]), 4.0)
	if b.estado == ESCONDIDO:
		return
	# as poses: as bolsas (murchas são almofadas baixas; cheias, bolas), o miolo aceso e o corpo que estica
	var bolsas: Array[Node3D] = d["bolsas"]
	var miolos: Array[Node3D] = d["miolos"]
	var media := 0.0
	for i in 3:
		var c: float = cheia[i]
		media += c / 3.0
		var treme := 1.0 + (0.025 * sin(b.fase * 31.0 + i) if c > 0.9 else 0.0)
		var lado := lerpf(0.62, 1.0, c) * treme
		bolsas[i].scale = Vector3(lado, lerpf(0.2, 1.0, c) * treme, lado)
		miolos[i].scale = Vector3.ONE * lerpf(0.45, 1.5, c * c)
	if absf(media - float(d["brilho"])) > 0.01:
		d["brilho"] = media
		var m: StandardMaterial3D = d["mat"]
		m.emission_energy_multiplier = 0.06 + 1.5 * media * media
		m.albedo_color.a = lerpf(0.42, 0.7, media)
	var anda := clampf(b.vel / maxf(0.01, passo.x), 0.0, 1.0)
	(d["corpo"] as Node3D).scale = Vector3(1.0 - 0.03 * anda * sin(b.fase * 4.0), 1.0, 1.0 + 0.06 * anda * sin(b.fase * 4.0))
	(d["cabeca"] as Node3D).rotation = Vector3(0.08 * sin(b.fase * 0.7), 0.28 * sin(b.fase * 0.53 + 1.0), 0.0)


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
	if afunda > 0.0:
		base = base * Basis(Vector3.RIGHT, -0.3 * afunda)  # entra de cabeça
	b.no.global_transform = Transform3D(base, Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.04 - AFUNDA * afunda, b.pos.z))


## O susto: murcham e se enfiam no lodo, cada uma no seu instante.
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


## A nuvem pequena de esporos que brilham, saindo das três bolsas.
func _esporos(b: Bicho) -> void:
	if not _perto_de_quem_olha(b.pos):
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.75
	p.amount = 16
	p.lifetime = 4.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.12, 0.08, 0.42)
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
	_soltar(p, Transform3D(b.no.global_basis, b.no.global_position + b.no.global_basis.y * 0.75))
	fauna.som("fauna_lesma_bolha_esporos", b.no.global_position + Vector3.UP * 0.6, -9.0, EFEITO_PERTO)


## O lodo que espirra quando ela se enfia.
func _lodo(b: Bicho) -> void:
	if not _perto_de_quem_olha(b.pos):
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 5
	p.lifetime = 0.9
	p.local_coords = false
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
	_soltar(p, Transform3D(Basis.IDENTITY, b.no.global_position + Vector3.UP * 0.15))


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
