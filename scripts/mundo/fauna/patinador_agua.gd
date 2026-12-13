extends EspecieFauna
## O patinador-água (alagado, comum; relatório §310): o núcleo em gota em cima de quatro pernas muito longas, cada uma
## com o disco flutuador na ponta. Mora em cima da água: desliza depressa aos impulsos (a remada joga as pernas para
## trás e ele escorrega até quase parar), para de repente e fica parado um tempo. Assustado, some deslizando pela água
## para o lado de lá do lago, em remadas fortes e seguidas, e fica de guarda até o sossego voltar.
## O pivô do modelo fica na linha d'água (tools/fauna_alagado.py): o bicho vai sempre em `mundo.agua_nivel`.

const PERNAS: Array[String] = ["Perna_FE", "Perna_FD", "Perna_TE", "Perna_TD"]
const REMADA: Array[float] = [0.32, -0.32, 0.5, -0.5]  # rad da remada inteira (para trás) em cada perna
const RASO := 0.12  # m: a fundura mínima para ele (o disco bóia em quase nada)
const ANEL_PERTO := 45.0  # m da câmera: mais longe, a remada não faz anel na água
const GUARDA := 2.5  # s parado, de guarda, depois de fugir


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(4, 6)
	espalha = 6.5
	espanta = 16.0
	foge_da_onda = true
	anima = 100.0
	desenho = 130.0
	sombra = ["Corpo"]
	fuga = Vector2(16.0, 24.0)
	sossego = 5.0
	confere_solido = false  # (mora na água: o `Fauna.livre` mede do chão do fundo)


# ---------------------------------------------------------------- a água

func _nivel() -> float:
	return fauna.mundo.agua_nivel


## Há água para ele em (x, z)? (Pela altura rápida do chão: o `Fauna.agua` refaz o relevo inteiro.)
func _molhado(x: float, z: float) -> bool:
	return fauna.chao(x, z) < _nivel() - RASO


## Um ponto bom para um patinador: água, dentro do território e nada sólido em pé (a raiz de uma árvore, uma pedra).
func _ponto_bom(q: Vector3) -> bool:
	if not _molhado(q.x, q.z) or not fauna.no_territorio(q.x, q.z):
		return false
	var y := _nivel()
	return fauna.raio(Vector3(q.x, y + 3.0, q.z), Vector3(q.x, y + 0.15, q.z))


## A casa do bando: um ponto bom com água em quase toda a volta (um lago em que caiba o bando).
func casa_boa(q: Vector3) -> bool:
	if _nivel() == -INF or not _ponto_bom(q):
		return false
	var n := 0
	for k in 8:
		var a := k * TAU / 8.0
		if _molhado(q.x + cos(a) * espalha * 0.8, q.z + sin(a) * espalha * 0.8):
			n += 1
	return n >= 6


## Cada um no seu canto do lago (a mais de 2,6 m dos outros do bando).
var _feitos: Array[Vector3] = []
var _feitos_casa := Vector3.INF


func lugar_no_bando(casa: Vector3) -> Vector3:
	if casa != _feitos_casa:
		_feitos_casa = casa
		_feitos.clear()
	var achado := casa
	for t in 24:
		var a := fauna.rng.randf() * TAU
		var q := casa + Vector3(cos(a), 0.0, sin(a)) * espalha * sqrt(fauna.rng.randf())
		if not _ponto_bom(q):
			continue
		var longe := true
		for f in _feitos:
			if Fauna._xz(f - q).length() < 2.6:
				longe = false
				break
		if longe:
			achado = Vector3(q.x, 0.0, q.z)
			break
	_feitos.append(achado)
	return achado


## Quantos metros de água há de `p` na direção `dir`, até `longe` (de 2 em 2 m, com a folga da beira).
func _ate_onde(p: Vector3, dir: Vector3, longe: float) -> float:
	var d := 2.0
	while d <= longe:
		var q := p + dir * d
		if not _molhado(q.x, q.z) or not fauna.no_territorio(q.x, q.z):
			return d - 2.8
		d += 2.0
	return longe


## Dá para deslizar reto de `a` até `b`: água o caminho todo e nada sólido na altura do corpo.
func _caminho(a: Vector3, b: Vector3) -> bool:
	var v := Fauna._xz(b - a)
	var longe := v.length()
	if longe < 0.5 or longe > espalha * 2.5:
		return false
	if _ate_onde(a, v / longe, longe + 1.0) < longe:
		return false
	var y := _nivel() + 0.3
	return fauna.raio(Vector3(a.x, y, a.z), Vector3(b.x, y, b.z))


## Um ponto do lago, perto da casa, para onde deslizar (ou `de`).
func _passeio(bd: Fauna.Bando, de: Vector3) -> Vector3:
	for t in 4:
		var a := fauna.rng.randf() * TAU
		var q := bd.casa + Vector3(cos(a), 0.0, sin(a)) * espalha * sqrt(fauna.rng.randf())
		if _caminho(de, q) and _sozinho(bd, de, q):
			return Vector3(q.x, 0.0, q.z)
	return de


## Nenhum outro do bando está (ou vai parar) a menos de 2,2 m de `q`.
func _sozinho(bd: Fauna.Bando, de: Vector3, q: Vector3) -> bool:
	for o in bd.bichos:
		if o.pos != de and (Fauna._xz(o.pos - q).length() < 2.2 or Fauna._xz(o.alvo - q).length() < 2.2):
			return false
	return true


## Para onde fugir de `de`: o rumo com mais água para longe do susto (os tortos valem menos).
func _fuga(p: Vector3, de: Vector3) -> Vector3:
	var dir := fauna.fugir_de(p, de)
	var longe := fauna.rng.randf_range(fuga.x, fuga.y)
	var lista: Array = []
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var v := dir.rotated(Vector3.UP, a)
		var d := _ate_onde(p, v, longe)
		if d > 1.5:
			lista.append([d * (1.0 - 0.2 * absf(a)), p + v * d * fauna.rng.randf_range(0.55, 1.0)])
	lista.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var y := _nivel() + 0.3
	for k in mini(3, lista.size()):
		var q: Vector3 = lista[k][1]
		if fauna.raio(Vector3(p.x, y, p.z), Vector3(q.x, y, q.z)):
			return Vector3(q.x, 0.0, q.z)
	return p


# ---------------------------------------------------------------- o bicho

## Carrega de antemão os sons e as imagens dos efeitos (na carga do planeta, e não no primeiro susto).
var _aquecido := false


func _aquecer() -> void:
	if _aquecido:
		return
	_aquecido = true
	for nome: String in ["fauna_patinador_agua"]:
		if ResourceLoader.exists(Som.PASTA % nome):
			Som.stream(nome)
	load(EfeitosTiro.PASTA % "circle_02")


func vestir(b: Bicho) -> void:
	_aquecer()
	var pernas: Array[Node3D] = []
	for nome in PERNAS:
		pernas.append(b.partes[nome] as Node3D)
	var corpo := b.partes["Corpo"] as Node3D
	b.dados = {"pernas": pernas, "corpo": corpo, "corpo_y": corpo.position.y, "rema": 0.0, "rema_posta": -1.0,
		"imp": 0.0, "n": 0, "dir": Vector3.FORWARD, "atraso": -1.0, "de": Vector3.ZERO, "posto": Vector3.INF, "posto_rumo": 0.0}
	b.t = fauna.rng.randf_range(0.5, 6.0)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, _s: Vector3) -> void:
	b.fase += dt
	var d: Dictionary = b.dados
	var rema: float = d["rema"]
	match b.estado:
		CALMO:
			b.vel *= exp(-7.0 * dt)  # para de repente
			b.t -= dt
			if b.t <= 0.0:
				b.alvo = _passeio(bd, b.pos)
				b.estado = ANDA
				d["imp"] = 0.0
				d["n"] = fauna.rng.randi_range(1, 4)  # quantos impulsos antes de parar de novo
		ANDA, FOGE:
			var foge := b.estado == FOGE
			var atraso: float = d["atraso"]
			if atraso >= 0.0:  # o susto chega a cada um num instante (e a conta do rumo não cai toda num quadro)
				atraso -= dt
				d["atraso"] = atraso
				if atraso < 0.0:
					b.alvo = _fuga(b.pos, d["de"])
					d["imp"] = 0.0
			else:
				var para := Fauna._xz(b.alvo - b.pos)
				var falta := para.length()
				if falta < 0.4:
					b.vel *= exp(-7.0 * dt)
					if not foge:
						b.estado = CALMO
						b.t = fauna.rng.randf_range(1.0, 5.0)
					elif bd.sossego > GUARDA:  # (de guarda, parado, até o sossego voltar)
						b.estado = CALMO
						b.t = fauna.rng.randf_range(2.0, 6.0)
				else:
					var imp: float = d["imp"] - dt
					if imp <= 0.0:
						if not foge and int(d["n"]) <= 0:
							b.alvo = b.pos  # a parada de repente, no meio do caminho
						else:
							# o impulso: a remada joga as pernas para trás e ele escorrega
							d["n"] = int(d.get("n", 0)) - 1
							b.vel = (9.5 if foge else fauna.rng.randf_range(3.2, 4.8)) * clampf(falta / 2.5, 0.4, 1.0)
							imp = 0.42 if foge else fauna.rng.randf_range(0.6, 1.2)
							rema = 1.0
							d["dir"] = para / falta
							_anel(b.pos, foge)
					d["imp"] = imp
					b.vel *= exp(-(1.7 if foge else 2.4) * dt)
					var dir: Vector3 = d["dir"]
					var q := b.pos + dir * minf(b.vel * dt, falta)
					if _molhado(q.x, q.z):
						b.pos = q
					else:  # a beira chegou antes: fica onde está
						b.alvo = b.pos
						b.vel = 0.0
					b.rumo = lerp_angle(b.rumo, atan2(-dir.x, -dir.z), minf(1.0, 12.0 * dt))
	rema = move_toward(rema, 0.0, dt * (3.0 if b.estado == FOGE else 1.8))
	d["rema"] = rema
	# as pernas e o corpo: só quando a remada muda (parado, o corpo balança de leve)
	if rema != float(d["rema_posta"]):
		d["rema_posta"] = rema
		var r := rema * rema * (3.0 - 2.0 * rema)
		var pernas: Array[Node3D] = d["pernas"]
		for i in 4:
			pernas[i].rotation.y = REMADA[i] * r
	var corpo: Node3D = d["corpo"]
	corpo.position.y = float(d["corpo_y"]) + 0.014 * sin(b.fase * 2.1) - 0.05 * rema
	corpo.rotation.x = 0.16 * rema


func pousar(b: Bicho) -> void:
	var d: Dictionary = b.dados
	if b.pos == d.get("posto", Vector3.INF) and b.rumo == float(d.get("posto_rumo", 0.0)):
		return
	d["posto"] = b.pos
	d["posto_rumo"] = b.rumo
	b.no.global_transform = Transform3D(Basis(Vector3.UP, b.rumo), Vector3(b.pos.x, _nivel(), b.pos.z))


## O susto: cada um, num instante, sai deslizando para longe pela água.
func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b in bd.bichos:
		b.estado = FOGE
		b.alvo = b.pos
		b.dados["de"] = de
		b.dados["atraso"] = fauna.rng.randf_range(0.0, 0.25)


## O anel que a remada deixa na água (só perto de quem olha).
func _anel(p: Vector3, forte: bool) -> void:
	if Fauna._xz(p - fauna.camera_pos()).length() > ANEL_PERTO:
		return
	EfeitosTiro.anel_agua(fauna, Vector3(p.x, _nivel(), p.z), 1.5 if forte else 1.0, 1.1, 0.3 if fauna.noite() else 0.8)
