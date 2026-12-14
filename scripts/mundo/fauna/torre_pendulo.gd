extends EspecieFauna
## A torre-pêndulo (floresta, relatório §318, a lista nova dele): o gigante raro, um só no planeta. A cúpula alta e
## estreita de placas de musgo, com a barriga acesa e o prumo que pende dela, anda por cima da copa das árvores-tubo
## em três pernas de telescópio, retas e sem joelho, como palafitas vivas. Não foge de nada e não para: vaga pela
## floresta, longe da base, um passo lento e pesado de cada vez. A perna do passo encolhe (os canos entram um no
## outro e a estaca sai do chão), vai para a frente e estica até cravar de novo; as outras duas seguram o corpo, que
## balança para o lado delas como um pêndulo de ponta-cabeça, afunda quando a estaca bate, e o prumo balança por
## baixo. Oito discos de esporo acesos rodam em volta do topo.
##
## As pernas são postas por código, sem física: o pé fica cravado onde pisou e o quadril anda com o corpo; a perna é
## a reta de um ao outro, e o comprimento dela é dos canos (`Perna_<A|B|C>`, o pivô no quadril, corre por -Y;
## `Meio_<..>`, filho dela, e `Ponta_<..>`, filha do meio, escorregam por -Y; `Pe_<..>`, a sapata, fica deitada no
## chão). Cada pé novo procura chão livre (um raio só ao escolher onde pisar). Os números são os do modelo
## (`tools/fauna_floresta.py`).

const ALTO := 36.0  # m: a barriga da cúpula acima do chão
const CANO := 15.0  # m: cada um dos três canos da perna
const ALCANCE := 3.0 * CANO - 2.0  # m: a perna quase toda esticada
const CURTA := CANO + 1.0  # m: a perna toda encolhida
const QUADRIL := Vector2(3.5, -0.3)  # o quadril no corpo: o raio e a altura
const PE_R := 11.0  # m do meio do corpo: onde o pé gosta de ficar
const ORDEM: Array[String] = ["A", "B", "C"]  # a ordem dos passos
const GRAUS: Array[float] = [-90.0, 30.0, 150.0]  # onde fica cada perna em volta do corpo (a A na frente)
const ANDA_V := 1.15  # m/s
const VIRA := 0.09  # rad/s
const T_PASSO := 3.2  # s com o pé no ar
const PAUSA := 0.7  # s entre um passo e o outro
const ENCOLHE := 0.2  # do comprimento: o quanto a perna do passo encolhe
const AVANCO := ANDA_V * (T_PASSO + (3.0 * (T_PASSO + PAUSA) - T_PASSO) * 0.5)  # m: o pé pousa adiante do lugar dele
const BALANCO := 2.0  # m: o corpo vai para o lado das pernas que o seguram
const LONGE_BASE := 170.0
const ESPOROS := 8
const TOPO := 16.5  # m acima da barriga: a boca do topo, que os esporos rodeiam
const SOM_PASSO := 280.0  # m: o alcance do som do pé
const SOM_CANTO := 420.0


## O andar do gigante.
class Andar:
	var pes: Array[Vector3] = []  # onde está cada pé (na ordem de `ORDEM`)
	var de := Vector3.ZERO  # o passo de agora: de onde saiu o pé...
	var para := Vector3.ZERO  # ... e onde vai cravar
	var no_ar := -1.0  # 0 a 1 no passo (negativo: os três no chão)
	var qual := 0
	var espera := 0.5
	var chao := 0.0  # a altura do chão debaixo do corpo (a média dos pés, alisada)
	var balanco := Vector3.ZERO
	var tranco := 0.0  # o corpo afunda quando a estaca bate
	var relogio := 0.0
	var canto := 15.0  # s até o próximo canto
	var quadro := 0
	var junta := 0.0
	var corpo := Transform3D.IDENTITY


func _init(nome: String, b: String) -> void:
	super(nome, b)
	gigante = true
	bandos = 1
	espanta = 0.0
	foge_da_onda = false
	anima = 400.0
	desenho = 600.0
	sombra = ["Corpo", "Pendulo"]
	for n in ORDEM:
		sombra.append_array(["Perna_" + n, "Meio_" + n, "Ponta_" + n, "Pe_" + n])
	confere_solido = false


## Onde ela pode andar: dentro da floresta, longe da base, da serra e dos ninhos vivos.
func _pode(q: Vector3) -> bool:
	var r := Fauna._xz(q).length()
	return r > LONGE_BASE and r < fauna.mundo.raio_serra(q.x, q.z) - 70.0 and fauna.longe_dos_ninhos(q)


func casa_gigante() -> Vector3:
	for t in 120:
		var a := fauna.rng.randf() * TAU
		var r := fauna.rng.randf_range(LONGE_BASE + 30.0, fauna.mundo.raio_serra(cos(a) * 200.0, sin(a) * 200.0) - 90.0)
		var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if _pode(q) and fauna.chao_bom(q.x, q.z, 25.0):
			return q
	return Vector3.INF


func vestir(b: Bicho) -> void:
	var x := Andar.new()
	b.dados["x"] = x
	b.alvo = b.pos
	for i in 3:
		var q := b.pos + Basis(Vector3.UP, b.rumo) * (_lado(i) * PE_R)
		x.pes.append(_chao_livre(q))
		x.chao += x.pes[i].y / 3.0
	x.relogio = fauna.rng.randf() * 100.0
	for i in ESPOROS:
		var e: MeshInstance3D = b.partes.get("Esporo_%d" % (i + 1))
		if e:
			e.visibility_range_end = 280.0
	x.corpo = Transform3D(Basis(Vector3.UP, b.rumo), Vector3(b.pos.x, x.chao + ALTO, b.pos.z))
	_montar(b, x, 0.0)


## A direção da perna `i` no corpo (sem o rumo dele).
func _lado(i: int) -> Vector3:
	var g := deg_to_rad(GRAUS[i])
	return Vector3(cos(g), 0.0, sin(g))


## O chão livre mais perto de `q` para um pé (o próprio `q`, se não achar).
func _chao_livre(q: Vector3) -> Vector3:
	var p := q
	for t in 9:
		if t > 0:
			var a := t * 2.4
			p = q + Vector3(cos(a), 0.0, sin(a)) * (1.8 + 0.45 * t)
		if fauna.livre(p):
			break
		if t == 8:
			p = q
	return Vector3(p.x, fauna.chao(p.x, p.z), p.z)


func mover(b: Bicho, _bd: Fauna.Bando, dt: float, _s: Vector3) -> void:
	var x: Andar = b.dados.get("x")
	if x == null:
		return
	# longe da câmera, um quadro sim e outro não (ou dois não)
	x.quadro += 1
	x.junta += dt
	var d_cam := (fauna.camera_pos() - b.pos).length()
	var cada := 1 if d_cam < 160.0 else (2 if d_cam < 300.0 else 3)
	if x.quadro % cada != 0:
		return
	dt = minf(x.junta, 0.2)
	x.junta = 0.0
	x.relogio += dt
	# o rumo: vaga de um ponto ao outro
	if Fauna._xz(b.alvo - b.pos).length() < 12.0:
		_novo_destino(b)
	var para := b.alvo - b.pos
	b.rumo += clampf(angle_difference(b.rumo, atan2(-para.x, -para.z)), -VIRA * dt, VIRA * dt)
	var frente := Vector3(-sin(b.rumo), 0.0, -cos(b.rumo))
	b.pos += frente * ANDA_V * dt
	# o passo: uma perna de cada vez
	if x.no_ar < 0.0:
		x.espera -= dt
		if x.espera <= 0.0:
			x.de = x.pes[x.qual]
			x.para = _chao_livre(b.pos + Basis(Vector3.UP, b.rumo) * (_lado(x.qual) * PE_R) + frente * AVANCO)
			x.no_ar = 0.0
			if d_cam < SOM_PASSO:
				fauna.som("fauna_torre_pendulo_recolhe", x.de + Vector3.UP * 6.0, -1.0, SOM_PASSO)
	else:
		x.no_ar += dt / T_PASSO
		var t := minf(x.no_ar, 1.0)
		# a perna encolhe pelo próprio eixo (a estaca sai reta do chão), vai para a frente e estica até cravar
		var quadril := x.corpo * (_lado(x.qual) * QUADRIL.x + Vector3(0.0, QUADRIL.y, 0.0))
		var perna := (x.de - quadril).lerp(x.para - quadril, smoothstep(0.18, 0.82, t))
		var recolhe := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.7, 1.0, t))
		x.pes[x.qual] = quadril + perna * (1.0 - ENCOLHE * recolhe)
		if x.no_ar >= 1.0:
			x.pes[x.qual] = x.para
			x.no_ar = -1.0
			x.espera = PAUSA
			x.tranco = 1.0
			x.qual = (x.qual + 1) % 3
			if d_cam < SOM_PASSO:
				fauna.som("fauna_torre_pendulo_passo", x.para + Vector3.UP, 2.0, SOM_PASSO)
	# o canto, de vez em quando
	x.canto -= dt
	if x.canto <= 0.0:
		x.canto = fauna.rng.randf_range(28.0, 55.0)
		if d_cam < SOM_CANTO:
			fauna.som("fauna_torre_pendulo", x.corpo.origin, 0.0, SOM_CANTO)
	_montar(b, x, dt)


## Um ponto novo para onde ir: adiante, mais ou menos no rumo de agora; se não der, de volta para o meio da floresta.
func _novo_destino(b: Bicho) -> void:
	var rumo := atan2(-cos(b.rumo), -sin(b.rumo))  # (o ângulo do mundo: x = cos, z = sin)
	for t in 14:
		var a := rumo + fauna.rng.randf_range(-1.0, 1.0) * (1.0 if t < 8 else PI)
		var q := b.pos + Vector3(cos(a), 0.0, sin(a)) * fauna.rng.randf_range(80.0, 170.0)
		if _pode(q) and _pode(b.pos.lerp(q, 0.33)) and _pode(b.pos.lerp(q, 0.66)):
			b.alvo = q
			return
	var a0 := atan2(b.pos.z, b.pos.x) + 0.5
	var r0 := lerpf(LONGE_BASE + 60.0, fauna.mundo.raio_serra(cos(a0) * 200.0, sin(a0) * 200.0) - 130.0, 0.5)
	b.alvo = Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)


## Põe o corpo, o prumo, as pernas e os esporos no mundo.
func _montar(b: Bicho, x: Andar, dt: float) -> void:
	var giro := Basis(Vector3.UP, b.rumo)
	# o corpo: na altura dos pés, o mais alto que as pernas deixam; balança para longe da perna que está no ar
	var media := 0.0
	var teto := INF
	for i in 3:
		var pe := x.pes[i] if not (i == x.qual and x.no_ar >= 0.0) else x.para
		media += pe.y / 3.0
		if i == x.qual and x.no_ar >= 0.0:
			continue
		var q := b.pos + x.balanco + giro * (_lado(i) * QUADRIL.x)
		var h := Fauna._xz(x.pes[i] - q).length()
		teto = minf(teto, x.pes[i].y + sqrt(maxf(9.0, ALCANCE * ALCANCE - h * h)) - QUADRIL.y)
	x.chao = lerpf(x.chao, media, minf(1.0, 0.7 * dt)) if dt > 0.0 else media
	var quer := Vector3.ZERO
	if x.no_ar >= 0.0:
		quer = -Fauna._xz(x.pes[x.qual] - b.pos).normalized() * BALANCO
	x.balanco = x.balanco.lerp(quer, minf(1.0, 0.8 * dt))
	x.tranco = maxf(0.0, x.tranco - 1.3 * dt)
	var afunda := 0.6 * sin(PI * x.tranco) * x.tranco + 0.25 * sin(x.relogio * 0.7)
	var y := minf(x.chao + ALTO - afunda, teto)
	var raiz := Vector3(b.pos.x, x.chao, b.pos.z)
	b.no.global_transform = Transform3D(Basis.IDENTITY, raiz)
	# (o corpo tomba para o lado em que vai e balança devagar de um lado para o outro: o pêndulo de ponta-cabeça)
	var tomba := Basis.IDENTITY
	if x.balanco.length_squared() > 0.0001:
		tomba = Basis(Vector3.UP.cross(x.balanco).normalized(), x.balanco.length() * 0.035)
	tomba = tomba * Basis(giro.z, 0.045 * sin(x.relogio * 0.62)) * Basis(giro.x, 0.02 * sin(x.relogio * 0.9))
	var corpo := Transform3D(tomba * giro, Vector3(b.pos.x, y, b.pos.z) + x.balanco)
	x.corpo = corpo
	(b.partes["Corpo"] as Node3D).transform = Transform3D(corpo.basis, corpo.origin - raiz)
	# o prumo: pende para baixo (desfaz o tombo do corpo) e balança, mais largo logo depois de a estaca bater
	var larga := 1.0 + 1.2 * x.tranco
	var pende := Basis(Vector3.RIGHT, 0.13 * larga * sin(x.relogio * 0.95)) * Basis(Vector3.BACK, 0.09 * larga * sin(x.relogio * 0.71 + 1.0))
	(b.partes["Pendulo"] as Node3D).basis = corpo.basis.inverse() * pende
	# as pernas: a reta do quadril (que anda com o corpo) ao pé (cravado); os canos escorregam um no outro
	for i in 3:
		var d := _lado(i)
		var quadril := corpo * (d * QUADRIL.x + Vector3(0.0, QUADRIL.y, 0.0))
		var pe := x.pes[i]
		var v := pe - quadril
		var comp := clampf(v.length(), CURTA, 3.0 * CANO - 0.5)
		var n := v.normalized()
		var eixo := n.cross((giro * d + Vector3(0.0, 0.35, 0.0)).normalized()).normalized()
		var base := Basis(eixo, -n, eixo.cross(-n))
		var sai := (comp - CANO) * 0.5  # o quanto cada cano sai do de cima
		var nome := ORDEM[i]
		(b.partes["Perna_" + nome] as Node3D).transform = Transform3D(base, quadril - raiz)
		(b.partes["Meio_" + nome] as Node3D).position = Vector3(0.0, -sai, 0.0)
		(b.partes["Ponta_" + nome] as Node3D).position = Vector3(0.0, -sai, 0.0)
		# (a sapata fica deitada, no fim da perna: no chão quando cravada)
		(b.partes["Pe_" + nome] as Node3D).global_transform = Transform3D(Basis(Vector3.UP, i * 1.3), quadril + n * comp)
	# os discos de esporo em volta do topo: rodam deitados, sobem e descem, cada um no seu compasso
	var topo := corpo * Vector3(0.0, TOPO, 0.0)
	for i in ESPOROS:
		var e: Node3D = b.partes.get("Esporo_%d" % (i + 1))
		if e == null:
			continue
		var w := (0.36 + 0.05 * i) * (1.0 if i % 2 == 0 else -1.0)
		var a := x.relogio * w + i * 2.1
		var r := 5.5 + 0.9 * i + 1.3 * sin(a * 0.6 + i)
		var p := topo + Vector3(cos(a) * r, -3.0 + 1.1 * (i % 4) + 1.6 * sin(a * 1.3 + i * 0.7), sin(a) * r * 0.9)
		e.transform = Transform3D(Basis(Vector3.UP, x.relogio * 1.7 * signf(w) + i) * Basis(Vector3.RIGHT, 0.16 * sin(a * 1.3 + i)),
			p - raiz)


func pousar(_b: Bicho) -> void:
	pass  # (o `mover` já pôs tudo no mundo)


func espantar(_bd: Fauna.Bando, _de: Vector3) -> void:
	pass  # (não foge de nada)


func som_susto() -> String:
	return ""
