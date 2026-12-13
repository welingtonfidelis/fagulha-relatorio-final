extends EspecieFauna
## O sapo-sino (alagado, comum; relatório §310): o corpo compacto em cunha, a boca larga e reta e a bolsa grande da
## garganta. Fica parado, meio afundado na água rasa (o pivô do modelo é a linha d'água, tools/fauna_alagado.py: a
## boca rente a ela, os olhos de fora). Em ritmo lento infla a garganta (a bolsa cresce, passa do verde-lodo ao
## dourado aceso e treme no auge), solta o som grave de sino e a água ondula em volta. Assustado, afunda: some
## debaixo d'água e volta num canto perto quando o sossego volta, primeiro os olhos.

const FUNDO := Vector2(0.2, 0.9)  # m: a água rasa em que ele fica
const MERGULHO := 1.15  # m que ele desce ao se esconder
const SOBE := 1.3  # s inflando
const SEGURA := 0.8  # s cheio, tremendo
const DESCE := 1.2  # s murchando
const PAUSA := Vector2(4.0, 9.0)  # s entre um canto e o outro
const MURCHO := 0.3  # a escala da bolsa vazia
const COR_MURCHO := Color(0.27, 0.31, 0.17)
const COR_CHEIO := Color(1.0, 0.74, 0.22)
const OUVE := 65.0  # m da câmera: mais longe, sem o som
const ANEL_PERTO := 60.0  # m da câmera: mais longe, sem os anéis na água


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 5)
	espalha = 4.5
	espanta = 14.0
	foge_da_onda = true
	anima = 100.0
	desenho = 130.0
	sombra = ["Corpo"]
	sossego = 7.0
	confere_solido = false  # (mora na água)


# ---------------------------------------------------------------- a água rasa

func _nivel() -> float:
	return fauna.mundo.agua_nivel


func _fundura(x: float, z: float) -> float:
	return _nivel() - fauna.chao(x, z)


## Um ponto bom para um sapo: água rasa do território, sem nada sólido em pé.
func _ponto_bom(q: Vector3) -> bool:
	var f := _fundura(q.x, q.z)
	if f < FUNDO.x or f > FUNDO.y or not fauna.no_territorio(q.x, q.z):
		return false
	var y := _nivel()
	return fauna.raio(Vector3(q.x, y + 3.0, q.z), Vector3(q.x, y + 0.2, q.z))


## A casa do bando: um ponto bom com mais água rasa em volta (a beira de um lago, não uma poça).
func casa_boa(q: Vector3) -> bool:
	if _nivel() == -INF or not _ponto_bom(q):
		return false
	var rasos := 0
	var molhados := 0
	for k in 8:
		var a := k * TAU / 8.0
		var f := _fundura(q.x + cos(a) * 2.5, q.z + sin(a) * 2.5)
		rasos += 1 if f >= FUNDO.x and f <= FUNDO.y else 0
		molhados += 1 if _fundura(q.x + cos(a) * 6.0, q.z + sin(a) * 6.0) > 0.1 else 0
	return rasos >= 3 and molhados >= 3


var _feitos: Array[Vector3] = []
var _feitos_casa := Vector3.INF


func lugar_no_bando(casa: Vector3) -> Vector3:
	if casa != _feitos_casa:
		_feitos_casa = casa
		_feitos.clear()
	var achado := casa
	for t in 24:
		var q := casa + Vector3(fauna.rng.randf_range(-1.0, 1.0), 0.0, fauna.rng.randf_range(-1.0, 1.0)) * espalha
		if not _ponto_bom(q):
			continue
		var longe := true
		for f in _feitos:
			if Fauna._xz(f - q).length() < 2.3:
				longe = false
				break
		if longe:
			achado = Vector3(q.x, 0.0, q.z)
			break
	_feitos.append(achado)
	return achado


## Um canto perto de `p` (dentro do bando) para voltar à tona.
func _canto_perto(bd: Fauna.Bando, eu: Bicho) -> Vector3:
	var p := eu.pos
	for t in 5:
		var a := fauna.rng.randf() * TAU
		var q := p + Vector3(cos(a), 0.0, sin(a)) * fauna.rng.randf_range(1.0, 3.0)
		if Fauna._xz(q - bd.casa).length() > espalha + 1.5 or not _ponto_bom(q):
			continue
		var livre_ := true
		for o in bd.bichos:
			if o != eu and Fauna._xz(o.pos - q).length() < 2.3:
				livre_ = false
				break
		if livre_:
			return Vector3(q.x, 0.0, q.z)
	return p


# ---------------------------------------------------------------- o bicho

## Carrega de antemão os sons e as imagens dos efeitos (na carga do planeta, e não no primeiro susto).
var _aquecido := false


func _aquecer() -> void:
	if _aquecido:
		return
	_aquecido = true
	for nome: String in ["fauna_sapo_sino", "fauna_sapo_sino_canto"]:
		if ResourceLoader.exists(Som.PASTA % nome):
			Som.stream(nome)
	load(EfeitosTiro.PASTA % "circle_02")


func vestir(b: Bicho) -> void:
	_aquecer()
	var saco := b.partes["Saco"] as MeshInstance3D
	# a bolsa de cada sapo tem o seu material: a cor muda com o canto
	var m := StandardMaterial3D.new()
	m.albedo_color = COR_MURCHO
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission = COR_CHEIO
	m.emission_energy_multiplier = 0.0
	saco.material_override = m
	saco.scale = Vector3.ONE * MURCHO
	b.dados = {"saco": saco, "mat": m, "canto": -1.0, "anel": 0, "infla": 0.0, "infla_posta": 0.0, "fundo": 0.0,
		"atraso": 0.0, "volta": 0.0, "posto": Vector3.INF, "posto_y": INF}
	b.t = fauna.rng.randf_range(0.5, PAUSA.y)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var d: Dictionary = b.dados
	var infla: float = d["infla"]
	match b.estado:
		CALMO:
			var canto: float = d["canto"]
			if canto < 0.0:
				infla = move_toward(infla, 0.0, dt / DESCE)
				b.t -= dt
				if b.t <= 0.0:
					canto = 0.0
					d["anel"] = 0
					if Fauna._xz(b.pos - fauna.camera_pos()).length() < OUVE:
						fauna.som("fauna_sapo_sino_canto", Vector3(b.pos.x, _nivel() + 0.3, b.pos.z), -11.0, OUVE)
			else:
				canto += dt
				if canto < SOBE:
					infla = smoothstep(0.0, 1.0, canto / SOBE)
				elif canto < SOBE + SEGURA:
					infla = 1.0
				else:
					infla = 1.0 - smoothstep(0.0, 1.0, (canto - SOBE - SEGURA) / DESCE)
				# a água ondula em volta: três anéis, do meio da subida ao auge
				var n: int = d["anel"]
				if n < 3 and canto > SOBE * 0.6 + 0.5 * n:
					d["anel"] = n + 1
					_anel(b, 2.6 + 0.7 * n, 2.2)
				if canto >= SOBE + SEGURA + DESCE:
					canto = -1.0
					b.t = fauna.rng.randf_range(PAUSA.x, PAUSA.y)
			d["canto"] = canto
		FOGE:
			# engole o ar e afunda
			infla = move_toward(infla, 0.0, dt * 5.0)
			var atraso: float = d["atraso"] - dt
			d["atraso"] = atraso
			if atraso < 0.0:
				var fundo: float = d["fundo"]
				if fundo == 0.0:
					_anel(b, 1.8, 1.2)
				fundo = minf(1.0, fundo + dt / 0.55)
				d["fundo"] = fundo
				if fundo >= 1.0:
					b.estado = ESCONDIDO
					b.no.visible = false
		ESCONDIDO:
			if bd.sossego > sossego + float(d["volta"]) and Fauna._xz(b.pos - s).length() > espanta + 4.0:
				b.pos = _canto_perto(bd, b)
				b.estado = EXTRA
				b.no.visible = true
		EXTRA:
			# volta à tona devagar: primeiro os olhos
			var fundo2 := maxf(0.0, float(d["fundo"]) - dt / 2.2)
			d["fundo"] = fundo2
			if fundo2 <= 0.0:
				b.estado = CALMO
				d["canto"] = -1.0
				b.t = fauna.rng.randf_range(2.0, PAUSA.y)
	d["infla"] = infla
	# a bolsa: o tamanho, a cor e o brilho (só quando muda; cheia, treme como um sino tocado)
	if infla != float(d["infla_posta"]) or infla >= 1.0:
		d["infla_posta"] = infla
		var treme := 1.0 + (0.022 * sin(b.fase * 44.0) if infla >= 1.0 else 0.0)
		(d["saco"] as Node3D).scale = Vector3.ONE * lerpf(MURCHO, 1.0, infla) * treme
		var m: StandardMaterial3D = d["mat"]
		m.albedo_color = COR_MURCHO.lerp(COR_CHEIO, infla)
		m.emission_energy_multiplier = 1.5 * infla * infla


func pousar(b: Bicho) -> void:
	var d: Dictionary = b.dados
	var infla: float = d["infla"]
	var fundo: float = d["fundo"]
	var y := _nivel() + 0.1 * infla - MERGULHO * fundo  # (o ar na garganta o levanta um pouco)
	if y == float(d["posto_y"]) and b.pos == d["posto"]:
		return
	d["posto_y"] = y
	d["posto"] = b.pos
	var base := Basis(Vector3.UP, b.rumo) * Basis(Vector3.RIGHT, 0.12 * infla - 0.45 * sin(PI * fundo))
	b.no.global_transform = Transform3D(base, Vector3(b.pos.x, y, b.pos.z))


## O susto: cada um, num instante, afunda.
func espantar(bd: Fauna.Bando, _de: Vector3) -> void:
	for b in bd.bichos:
		if b.estado == ESCONDIDO:
			continue
		b.estado = FOGE
		b.dados["canto"] = -1.0
		b.dados["atraso"] = fauna.rng.randf_range(0.0, 0.4)
		b.dados["volta"] = fauna.rng.randf_range(0.0, 5.0)


## Um anel que abre na água em volta do sapo (só perto de quem olha).
func _anel(b: Bicho, raio_: float, tempo: float) -> void:
	if Fauna._xz(b.pos - fauna.camera_pos()).length() > ANEL_PERTO:
		return
	var frente := Basis(Vector3.UP, b.rumo) * Vector3(0.0, 0.0, -0.5)
	EfeitosTiro.anel_agua(fauna, Vector3(b.pos.x, _nivel(), b.pos.z) + frente, raio_, tempo, 0.3 if fauna.noite() else 0.8)
