extends EspecieFauna
## O sino-flutuante (alagado, comum; relatório §318, no lugar do sapo-sino da §310): o sino blindado de cinco lados,
## com a coroa em cima do órgão aceso, e embaixo, dentro d'água, a bexiga de cinco gomos. Não tem
## frente: fica meio afundado na água rasa (o pivô do modelo é a linha d'água, tools/fauna_alagado.py), boiando e
## rodando bem devagar. Em ritmo lento infla a bexiga (ela cresce para os lados, passa do roxo apagado ao dourado
## aceso e treme no auge), a coroa sobe, sai o som grave e a água ondula em anéis em volta. Assustado, esvazia a
## bexiga e afunda: some debaixo d'água e volta num canto perto quando o sossego volta, primeiro a coroa.

const FUNDO := Vector2(0.4, 1.3)  # m: a água rasa em que ele fica (a bexiga cheia desce 0,9 m)
const MERGULHO := 1.5  # m que ele desce ao se esconder
const SOBE := 1.5  # s inflando
const SEGURA := 0.9  # s cheio, tremendo
const DESCE := 1.4  # s murchando
const PAUSA := Vector2(4.0, 9.0)  # s entre um toque e o outro
const MURCHA := Vector3(0.42, 0.55, 0.42)  # a escala da bexiga vazia
const COR_MURCHA := Color(0.36, 0.31, 0.62)
const COR_CHEIA := Color(1.0, 0.72, 0.2)
const COROA_SOBE := 0.11  # m que a coroa sobe com a bexiga cheia
const OUVE := 65.0  # m da câmera: mais longe, sem o som
const ANEL_PERTO := 60.0  # m da câmera: mais longe, sem os anéis na água
const LONGE_DOS_OUTROS := 3.4  # m entre um e outro do bando


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 5)
	espalha = 5.5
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


## Um ponto bom para um sino: água rasa do território, sem nada sólido em pé.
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
			if Fauna._xz(f - q).length() < LONGE_DOS_OUTROS:
				longe = false
				break
		if longe:
			achado = Vector3(q.x, 0.0, q.z)
			break
	_feitos.append(achado)
	return achado


## Um canto perto de onde ele afundou (dentro do bando) para voltar à tona.
func _canto_perto(bd: Fauna.Bando, eu: Bicho) -> Vector3:
	var p := eu.pos
	for t in 5:
		var a := fauna.rng.randf() * TAU
		var q := p + Vector3(cos(a), 0.0, sin(a)) * fauna.rng.randf_range(1.5, 3.5)
		if Fauna._xz(q - bd.casa).length() > espalha + 1.5 or not _ponto_bom(q):
			continue
		var livre_ := true
		for o in bd.bichos:
			if o != eu and Fauna._xz(o.pos - q).length() < LONGE_DOS_OUTROS:
				livre_ = false
				break
		if livre_:
			return Vector3(q.x, 0.0, q.z)
	return p


# ---------------------------------------------------------------- a criatura

## Carrega de antemão os sons e as imagens dos efeitos (na carga do planeta, e não no primeiro susto).
var _aquecido := false


func _aquecer() -> void:
	if _aquecido:
		return
	_aquecido = true
	for nome: String in ["fauna_sino_flutuante", "fauna_sino_flutuante_toque"]:
		if ResourceLoader.exists(Som.PASTA % nome):
			Som.stream(nome)
	load(EfeitosTiro.PASTA % "circle_02")


func vestir(b: Bicho) -> void:
	_aquecer()
	var bexiga := b.partes["Bexiga"] as MeshInstance3D
	var coroa := b.partes["Coroa"] as Node3D
	# a bexiga de cada sino tem o seu material: a cor muda com o toque. É opaca: a água do jogo grava a profundidade
	# e uma pele de ver através debaixo dela não se desenha; o ar de ver através vem da água por cima e do brilho.
	var m := StandardMaterial3D.new()
	m.albedo_color = COR_MURCHA
	m.roughness = 0.2
	m.metallic_specular = 0.6
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.5
	m.emission_enabled = true
	m.emission = COR_CHEIA
	m.emission_energy_multiplier = 0.0
	bexiga.material_override = m
	bexiga.scale = MURCHA
	b.dados = {"bexiga": bexiga, "coroa": coroa, "coroa_y": coroa.position.y, "corpo": b.partes["Corpo"] as Node3D,
		"mat": m, "toque": -1.0, "anel": 0, "infla": 0.0, "infla_posta": 0.0, "fundo": 0.0, "atraso": 0.0, "volta": 0.0,
		"giro": fauna.rng.randf_range(0.06, 0.16) * (1.0 if fauna.rng.randf() < 0.5 else -1.0),
		"tomba": fauna.rng.randf() * TAU}
	b.t = fauna.rng.randf_range(0.5, PAUSA.y)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var d: Dictionary = b.dados
	var infla: float = d["infla"]
	match b.estado:
		CALMO:
			var toque: float = d["toque"]
			if toque < 0.0:
				infla = move_toward(infla, 0.0, dt / DESCE)
				b.t -= dt
				if b.t <= 0.0:
					toque = 0.0
					d["anel"] = 0
					if Fauna._xz(b.pos - fauna.camera_pos()).length() < OUVE:
						fauna.som("fauna_sino_flutuante_toque", Vector3(b.pos.x, _nivel() + 0.3, b.pos.z), -11.0, OUVE)
			else:
				toque += dt
				if toque < SOBE:
					infla = smoothstep(0.0, 1.0, toque / SOBE)
				elif toque < SOBE + SEGURA:
					infla = 1.0
				else:
					infla = 1.0 - smoothstep(0.0, 1.0, (toque - SOBE - SEGURA) / DESCE)
				# as ondas na água, uma dentro da outra: três anéis, do meio da subida ao auge
				var n: int = d["anel"]
				if n < 3 and toque > SOBE * 0.6 + 0.5 * n:
					d["anel"] = n + 1
					_anel(b, 3.2 + 0.8 * n, 2.4)
				if toque >= SOBE + SEGURA + DESCE:
					toque = -1.0
					b.t = fauna.rng.randf_range(PAUSA.x, PAUSA.y)
			d["toque"] = toque
			b.rumo = wrapf(b.rumo + float(d["giro"]) * dt, -PI, PI)  # (roda bem devagar, à deriva)
		FOGE:
			# esvazia a bexiga e afunda
			infla = move_toward(infla, 0.0, dt * 4.0)
			var atraso: float = d["atraso"] - dt
			d["atraso"] = atraso
			if atraso < 0.0:
				var fundo: float = d["fundo"]
				if fundo == 0.0:
					_anel(b, 2.4, 1.3)
				fundo = minf(1.0, fundo + dt / 0.7)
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
			# volta à tona devagar: primeiro a coroa
			var fundo2 := maxf(0.0, float(d["fundo"]) - dt / 2.4)
			d["fundo"] = fundo2
			if fundo2 <= 0.0:
				b.estado = CALMO
				d["toque"] = -1.0
				b.t = fauna.rng.randf_range(2.0, PAUSA.y)
	d["infla"] = infla
	# a bexiga: o tamanho, a cor e o brilho (só quando muda; cheia, o sino inteiro vibra como um sino tocado)
	if infla != float(d["infla_posta"]) or infla >= 1.0:
		d["infla_posta"] = infla
		var vibra := sin(b.fase * 44.0) if infla >= 1.0 else 0.0
		(d["bexiga"] as Node3D).scale = MURCHA.lerp(Vector3.ONE, infla) * (1.0 + 0.02 * vibra)
		(d["coroa"] as Node3D).position.y = float(d["coroa_y"]) + COROA_SOBE * infla + 0.012 * vibra
		(d["corpo"] as Node3D).scale = Vector3(1.0 + 0.008 * vibra, 1.0, 1.0 + 0.008 * vibra)
		var m: StandardMaterial3D = d["mat"]
		m.albedo_color = COR_MURCHA.lerp(COR_CHEIA, infla)
		m.emission_energy_multiplier = 1.3 * infla * infla * (1.0 + 0.3 * vibra)


func pousar(b: Bicho) -> void:
	var d: Dictionary = b.dados
	if b.estado == ESCONDIDO:
		return
	var infla: float = d["infla"]
	var fundo: float = d["fundo"]
	# bóia subindo e descendo de leve; o ar na bexiga o levanta um pouco; ao afundar, tomba para um lado
	var y := _nivel() + 0.03 * sin(b.fase * 1.3) + 0.1 * infla - MERGULHO * fundo
	var base := Basis(Vector3.UP, b.rumo)
	if fundo > 0.0:
		var t: float = d["tomba"]
		base = Basis(Vector3(cos(t), 0.0, sin(t)), 0.3 * sin(PI * fundo)) * base
	b.no.global_transform = Transform3D(base, Vector3(b.pos.x, y, b.pos.z))


## O susto: cada um, num instante, afunda.
func espantar(bd: Fauna.Bando, _de: Vector3) -> void:
	for b in bd.bichos:
		if b.estado == ESCONDIDO:
			continue
		b.estado = FOGE
		b.dados["toque"] = -1.0
		b.dados["atraso"] = fauna.rng.randf_range(0.0, 0.4)
		b.dados["volta"] = fauna.rng.randf_range(0.0, 5.0)
		b.dados["tomba"] = fauna.rng.randf() * TAU


## Um anel que abre na água em volta do sino (só perto de quem olha).
func _anel(b: Bicho, raio_: float, tempo: float) -> void:
	if Fauna._xz(b.pos - fauna.camera_pos()).length() > ANEL_PERTO:
		return
	EfeitosTiro.anel_agua(fauna, Vector3(b.pos.x, _nivel(), b.pos.z), raio_, tempo, 0.3 if fauna.noite() else 0.8)
