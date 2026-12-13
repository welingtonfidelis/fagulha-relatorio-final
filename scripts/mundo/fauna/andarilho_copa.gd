extends EspecieFauna
## O andarilho-copa (floresta, relatório §310): o gigante raro, um só no planeta. O domo de casca e musgo, com a
## barriga acesa, anda por cima da copa das árvores-tubo em quatro pernas finas e altíssimas, de tronco. Não foge de
## nada e não para: vaga pela floresta, longe da base, um passo lento e pesado de cada vez (uma perna no ar, as
## outras três no chão), e o corpo balança para o lado das pernas que o seguram e afunda quando o pé bate. Oito
## bichinhos voam em volta do domo.
##
## As pernas são postas por código (a conta de dois ossos, sem física): o pé fica cravado onde pisou, e o quadril anda
## com o corpo. Cada pé novo procura chão livre (um raio só ao escolher onde pisar). Os números da perna são os do
## modelo (`tools/fauna_floresta.py`): `Coxa_<FE|FD|TE|TD>` (o pivô no quadril) e `Canela_<..>` (filha, o pivô no
## joelho) correm por -Y e o joelho dobra em volta do X da coxa; `Pe_<..>` (filho da canela) fica reto no chão.

const ALTO := 30.0  # m: a barriga do domo acima do chão
const COXA := 15.0
const CANELA := 18.0
const ALCANCE := COXA + CANELA - 0.4  # m: a perna quase esticada
const QUADRIL := Vector2(2.7, 0.3)  # o quadril no corpo: o raio e a altura
const PE_R := 9.5  # m do meio do corpo: onde o pé gosta de ficar
const ORDEM: Array[String] = ["TE", "FE", "TD", "FD"]  # a ordem dos passos (os de trás antes dos da frente)
const GRAUS: Array[float] = [135.0, -135.0, 45.0, -45.0]  # onde fica cada perna em volta do corpo
const ANDA_V := 1.3  # m/s
const VIRA := 0.1  # rad/s
const T_PASSO := 2.4  # s com o pé no ar
const PAUSA := 0.3  # s entre um passo e o outro
const LEVANTA := 4.5  # m: a altura do pé no meio do passo
const AVANCO := ANDA_V * (T_PASSO + (4.0 * (T_PASSO + PAUSA) - T_PASSO) * 0.5)  # m: o pé pousa adiante do lugar dele
const LONGE_BASE := 170.0
const VOADORES := 8
const SOM_PASSO := 280.0  # m: o alcance do som do pé
const SOM_CANTO := 420.0


## O andar do gigante.
class Andar:
	var pes: Array[Vector3] = []  # onde está cada pé (na ordem de `ORDEM`)
	var de := Vector3.ZERO  # o passo de agora: de onde saiu o pé...
	var para := Vector3.ZERO  # ... e onde vai pousar
	var no_ar := -1.0  # 0 a 1 no passo (negativo: os quatro no chão)
	var qual := 0
	var espera := 0.5
	var chao := 0.0  # a altura do chão debaixo do corpo (a média dos pés, alisada)
	var balanco := Vector3.ZERO
	var tranco := 0.0  # o corpo afunda quando o pé bate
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
	sombra = ["Corpo"]
	for n in ORDEM:
		sombra.append_array(["Coxa_" + n, "Canela_" + n, "Pe_" + n])
	confere_solido = false


## Onde ele pode andar: dentro da floresta, longe da base, da serra e dos ninhos vivos.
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
	for i in 4:
		var q := b.pos + Basis(Vector3.UP, b.rumo) * (_lado(i) * PE_R)
		x.pes.append(_chao_livre(q))
		x.chao += x.pes[i].y * 0.25
	x.relogio = fauna.rng.randf() * 100.0
	for i in VOADORES:
		var v: MeshInstance3D = b.partes.get("Voador_%d" % (i + 1))
		if v:
			v.visibility_range_end = 240.0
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
	# o passo: um pé de cada vez
	if x.no_ar < 0.0:
		x.espera -= dt
		if x.espera <= 0.0:
			x.de = x.pes[x.qual]
			x.para = _chao_livre(b.pos + Basis(Vector3.UP, b.rumo) * (_lado(x.qual) * PE_R) + frente * AVANCO)
			x.no_ar = 0.0
	else:
		x.no_ar += dt / T_PASSO
		var t := minf(x.no_ar, 1.0)
		x.pes[x.qual] = x.de.lerp(x.para, smoothstep(0.0, 1.0, t)) + Vector3.UP * LEVANTA * sin(PI * pow(t, 0.75))
		if x.no_ar >= 1.0:
			x.pes[x.qual] = x.para
			x.no_ar = -1.0
			x.espera = PAUSA
			x.tranco = 1.0
			x.qual = (x.qual + 1) % 4
			if d_cam < SOM_PASSO:
				fauna.som("fauna_andarilho_copa_passo", x.para + Vector3.UP, 2.0, SOM_PASSO)
	# o canto, de vez em quando
	x.canto -= dt
	if x.canto <= 0.0:
		x.canto = fauna.rng.randf_range(28.0, 55.0)
		if d_cam < SOM_CANTO:
			fauna.som("fauna_andarilho_copa", x.corpo.origin, 0.0, SOM_CANTO)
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


## Põe o corpo, as pernas e os voadores no mundo.
func _montar(b: Bicho, x: Andar, dt: float) -> void:
	var giro := Basis(Vector3.UP, b.rumo)
	# o corpo: na altura dos pés, o mais alto que as pernas deixam; balança para longe do pé que está no ar
	var media := 0.0
	var teto := INF
	for i in 4:
		var pe := x.pes[i] if not (i == x.qual and x.no_ar >= 0.0) else x.para
		media += pe.y * 0.25
		var q := b.pos + x.balanco + giro * (_lado(i) * QUADRIL.x)
		var h := Fauna._xz(x.pes[i] - q).length()
		teto = minf(teto, x.pes[i].y + sqrt(maxf(9.0, ALCANCE * ALCANCE - h * h)) - QUADRIL.y)
	x.chao = lerpf(x.chao, media, minf(1.0, 0.7 * dt)) if dt > 0.0 else media
	var quer := Vector3.ZERO
	if x.no_ar >= 0.0:
		quer = -Fauna._xz(x.pes[x.qual] - b.pos).normalized() * 1.1
	x.balanco = x.balanco.lerp(quer, minf(1.0, 0.9 * dt))
	x.tranco = maxf(0.0, x.tranco - 1.6 * dt)
	var afunda := 0.45 * sin(PI * x.tranco) * x.tranco + 0.2 * sin(x.relogio * 0.7)
	var y := minf(x.chao + ALTO - afunda, teto)
	var raiz := Vector3(b.pos.x, x.chao, b.pos.z)
	b.no.global_transform = Transform3D(Basis.IDENTITY, raiz)
	var tomba := Basis.IDENTITY
	if x.balanco.length_squared() > 0.0001:
		tomba = Basis(Vector3.UP.cross(x.balanco).normalized(), x.balanco.length() * 0.05)
	tomba = tomba * Basis(giro.x, 0.02 * sin(x.relogio * 0.9))
	var corpo := Transform3D(tomba * giro, Vector3(b.pos.x, y, b.pos.z) + x.balanco)
	x.corpo = corpo
	(b.partes["Corpo"] as Node3D).transform = Transform3D(corpo.basis, corpo.origin - raiz)
	# as pernas: do quadril (que anda com o corpo) ao pé (cravado)
	for i in 4:
		var d := _lado(i)
		var quadril := corpo * (d * QUADRIL.x + Vector3(0.0, QUADRIL.y, 0.0))
		var pe := x.pes[i]
		var v := pe - quadril
		var dist := minf(v.length(), COXA + CANELA - 0.02)
		var n := v.normalized()
		var polo := (giro * d + Vector3(0.0, 0.35, 0.0)).normalized()
		var eixo := n.cross(polo).normalized()
		var m := eixo.cross(n)
		var ang := acos(clampf((COXA * COXA + dist * dist - CANELA * CANELA) / (2.0 * COXA * dist), -1.0, 1.0))
		var coxa_d := n * cos(ang) + m * sin(ang)
		var joelho := quadril + coxa_d * COXA
		var canela_d := (pe - joelho).normalized()
		var base_coxa := Basis(eixo, -coxa_d, eixo.cross(-coxa_d))
		var base_canela := Basis(eixo, -canela_d, eixo.cross(-canela_d).normalized())
		var nome := ORDEM[i]
		(b.partes["Coxa_" + nome] as Node3D).transform = Transform3D(base_coxa, quadril - raiz)
		(b.partes["Canela_" + nome] as Node3D).transform = Transform3D(base_coxa.inverse() * base_canela, Vector3(0.0, -COXA, 0.0))
		(b.partes["Pe_" + nome] as Node3D).global_transform = Transform3D(Basis(Vector3.UP, i * 1.3), joelho + canela_d * CANELA)
	# os bichinhos em volta do domo
	for i in VOADORES:
		var v: Node3D = b.partes.get("Voador_%d" % (i + 1))
		if v == null:
			continue
		var w := (0.42 + 0.06 * i) * (1.0 if i % 2 == 0 else -1.0)
		var a := x.relogio * w + i * 2.1
		var r := 5.6 + 0.8 * i + 1.2 * sin(a * 0.6 + i)
		var p := corpo.origin + Vector3(cos(a) * r, 0.5 + 0.75 * (i % 4) + 1.4 * sin(a * 1.3 + i * 0.7), sin(a) * r * 0.9)
		var rumo_v := Vector3(-sin(a), 0.25 * cos(a * 1.3 + i * 0.7), cos(a)) * signf(w)
		v.transform = Transform3D(Basis.looking_at(rumo_v, Vector3.UP) * Basis(Vector3.FORWARD, 0.6 * sin(x.relogio * 13.0 + i * 1.9)), p - raiz)


func pousar(_b: Bicho) -> void:
	pass  # (o `mover` já pôs tudo no mundo)


func espantar(_bd: Fauna.Bando, _de: Vector3) -> void:
	pass  # (não foge de nada)


func som_susto() -> String:
	return ""
