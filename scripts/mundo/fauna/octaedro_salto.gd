extends EspecieFauna
## O octaedro-salto (relatório §318, o gelo; no lugar da pulga-de-gelo da §310): um cristal de oito faces de gelo de
## ver através, na armação de quitina branco-azulada, com o núcleo aceso solto no meio. Não tem perna nenhuma: o
## núcleo dá um pulso (incha, e um anel de luz abre no chão) e o cristal salta. Anda em bandos pequenos, de 6 a 9,
## meio enterrado na neve fofa (fica de fora a pirâmide de cima, com o núcleo aceso na linha da neve): remexe a neve,
## sai, dá uns pulinhos até outro ponto e afunda de novo. Quando a sonda chega perto (ou nasce uma onda), o bando
## estoura como pipoca: cada um salta para fora num instante um pouco diferente, bem alto, rodando no ar, e segue
## aos pulos para longe; lá, afunda até só a ponta ficar de fora (escondido) e espera o sossego para voltar.
##
## O cristal é igual de cabeça para baixo: nos pulinhos ele dá meia-volta no ar e cai de ponta trocada; no estouro,
## uma volta inteira. Sons: `fauna_octaedro_salto` (o susto do bando) e `fauna_octaedro_salto_pulso` (o pulso de
## cada um ao sair da neve).

const G := 15.0  # m/s²: a gravidade dos pulos
const MEIO := Vector3(0.0, 0.36, 0.0)  # o meio do cristal (ele roda em volta do núcleo)
const FUNDO := 0.6  # m: o quanto ele desce enterrado de todo (fica a ponta)
const PULSO_S := 0.24  # s: o anel de luz do pulso abrindo no chão

var _malha_neve: Mesh
var _proc_neve: ParticleProcessMaterial


## O que é de cada octaedro.
class Est:
	var y := 0.0  # a altura do pulo
	var vy := 0.0
	var vh := Vector3.ZERO  # a velocidade no chão durante o pulo
	var no_ar := false
	var giro := 0.0  # a volta no ar
	var vgiro := 0.0
	var eixo := Vector3.RIGHT  # em volta de que eixo (deitado) ele roda no ar
	var torto := Basis.IDENTITY  # o jeito torto de cada um na neve
	var fundo := 0.5  # 0 em cima da neve, 1 enterrado
	var quer := 0.5
	var espera := 0.0  # s até o próximo pulo
	var cava := 0.0  # s até a próxima remexida
	var quieto := false  # enterrado e parado: não mexe na malha
	var estoura := false  # o próximo pulo é o estouro para fora da neve
	var incha := 0.0  # o núcleo inchado pelo pulso (1 → 0)
	var volta := 0.0  # o núcleo girando
	var pulso_t := 0.0  # s que faltam do anel no chão
	var pulso_em := Vector3.ZERO
	var nucleo: Node3D
	var pulso: Node3D


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 5
	por_bando = Vector2i(6, 9)
	espalha = 3.2
	espanta = 13.0
	foge_da_onda = true
	anima = 90.0
	desenho = 130.0
	sombra = ["Corpo"]
	passo = Vector2(2.2, 5.0)
	fuga = Vector2(13.0, 21.0)
	sossego = 7.0
	rampa_max = 20.0


const CHEGA_S := 8.2  # s: o caminho fácil (os 24 m, no plano, levam 7,1 s)
const PEDIDOS := 800  # casas pedidas antes de valer uma de caminho difícil

var _pedidos := 0
var _desde := -1  # ms: quando a primeira casa foi pedida
var _casas_faceis: Array[Vector3] = []


## A casa: neve mais ou menos plana, aonde a sonda chega fácil.
func casa_boa(q: Vector3) -> bool:
	_pedidos += 1
	if not (_plano(q) and fauna.livre(q)) or _das_fitas(q):
		return false
	if _facil(q):
		_casas_faceis.append(q)
		return true
	return _serve_dificil(q)


## As fontes de calor são das fitas-aurora: enquanto elas quiserem a que fica perto de `q`, ninguém mais mora ali.
func _das_fitas(q: Vector3) -> bool:
	var fita := fauna.especie("fita_aurora")
	return fita != null and fita.has_method(&"quer_calor") and bool(fita.call(&"quer_calor", q))


## Chão bom e mais ou menos plano em volta (5 m para cada lado).
func _plano(q: Vector3) -> bool:
	if not fauna.chao_bom(q.x, q.z, 14.0):
		return false
	var h := fauna.chao(q.x, q.z)
	for d: Vector2 in [Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5)]:
		if absf(fauna.chao(q.x + d.x, q.z + d.y) - h) > 1.6:
			return false
	return true


## A sonda chega fácil até perto de `c` vindo de fora (de `espanta` + 25 m para lá da base, por onde se testa o
## susto)? O gelo é quase todo de cristas, e nelas ela anda devagar: o passo encurta de 8° a 20° de rampa, e acima de
## 26° ela vai de garra. Conta os segundos dos 24 m até perto de `espanta` e olha se há algo sólido no caminho.
func _facil(c: Vector3) -> bool:
	var u := Fauna._xz(c).normalized()
	var tempo := 0.0
	var d := espanta + 24.0
	while d > espanta:
		var p := c + u * d
		var r := fauna.rampa(p.x, p.z)
		tempo += 2.0 / (1.3 if r > 26.0 else lerpf(3.4, 2.2, smoothstep(8.0, 20.0, r)))
		if tempo > CHEGA_S:
			return false
		d -= 2.0
	var lado := Vector3(-u.z, 0.0, u.x)
	for k: float in [-1.4, 0.0, 1.4]:
		var antes := _acima(c + u * (espanta + 26.0) + lado * k)
		d = espanta + 22.0
		while d > espanta - 3.0:
			var p := _acima(c + u * d + lado * k)
			if not fauna.raio(antes, p):
				return false
			antes = p
			d -= 4.0
	return true


func _acima(p: Vector3) -> Vector3:
	return Vector3(p.x, fauna.chao(p.x, p.z) + 1.2, p.z)


## Uma casa aonde a sonda custa a chegar só serve depois de muito procurar (`PEDIDOS`: o planeta não deu coisa
## melhor), e nunca mais perto da base que os bandos de caminho fácil; com o jogo já andando (um bando que chega a um
## ninho caído), serve logo.
func _serve_dificil(q: Vector3) -> bool:
	if _desde < 0:
		_desde = Time.get_ticks_msec()
	if Time.get_ticks_msec() - _desde > 4000:
		return true
	if _pedidos < PEDIDOS:
		return false
	var perto := INF  # (o bando de caminho fácil mais perto da base, se há algum)
	for bd: Fauna.Bando in fauna.bandos:
		if bd.especie == self and _casas_faceis.has(bd.casa):
			perto = minf(perto, Fauna._xz(bd.casa).length())
	return perto == INF or Fauna._xz(q).length() > perto


## Cada um nasce num ponto da neve em volta da casa.
func lugar_no_bando(casa: Vector3) -> Vector3:
	for t in 10:
		var q := casa + Vector3(fauna.rng.randf_range(-1.0, 1.0), 0.0, fauna.rng.randf_range(-1.0, 1.0)) * espalha
		if fauna.chao_bom(q.x, q.z, rampa_max) and fauna.livre(q):
			return Vector3(q.x, 0.0, q.z)
	return casa


func vestir(b: Bicho) -> void:
	var e := Est.new()
	e.nucleo = b.partes.get("Nucleo")
	e.pulso = b.partes.get("Pulso")
	if e.pulso:
		e.pulso.visible = false
	e.fundo = fauna.rng.randf_range(0.4, 0.55)
	e.quer = e.fundo
	e.cava = fauna.rng.randf_range(0.5, 4.0)
	e.volta = fauna.rng.randf() * TAU
	var a := fauna.rng.randf() * TAU
	e.torto = Basis(Vector3(cos(a), 0.0, sin(a)), fauna.rng.randf_range(0.05, 0.3))
	b.dados["e"] = e
	b.t = fauna.rng.randf_range(2.0, 14.0)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var e: Est = b.dados["e"]
	# o núcleo: gira devagar e bate de leve; no pulso, incha e dispara
	e.incha = maxf(0.0, e.incha - 4.0 * dt)
	e.volta += dt * (1.2 + 14.0 * e.incha)
	if e.nucleo:
		var bate := 1.0 + 0.08 * sin(e.volta * 2.6) + 0.75 * e.incha
		e.nucleo.basis = Basis(Vector3.UP, e.volta).scaled(Vector3(bate, bate, bate))
	if e.pulso_t > 0.0:
		e.pulso_t -= dt
		if e.pulso_t <= 0.0 and e.pulso:
			e.pulso.visible = false
	if e.no_ar:
		_voar(b, bd, e, dt)
		return
	var assentado := e.fundo == e.quer
	if not assentado:
		e.fundo = move_toward(e.fundo, e.quer, dt * (4.0 if e.quer < e.fundo else 1.6))
		e.quieto = false
	match b.estado:
		CALMO:
			b.t -= dt
			e.cava -= dt
			if e.cava <= 0.0:  # remexe a neve: sobe um pouco, vira e afunda de novo, e uns flocos saltam
				e.cava = fauna.rng.randf_range(1.5, 5.0)
				e.fundo = maxf(0.15, e.fundo - 0.2)
				e.quer = fauna.rng.randf_range(0.4, 0.55)
				b.rumo += fauna.rng.randf_range(-0.8, 0.8)
				e.incha = maxf(e.incha, 0.35)
				_flocos(bd, b.pos, 3, 1.2)
			elif assentado:
				e.quieto = true
			if b.t <= 0.0:
				b.alvo = fauna.perto_da_casa(bd, b.pos, self)
				b.estado = ANDA
				e.quer = 0.0
				e.espera = 0.25
		ANDA:
			var falta := Fauna._xz(b.alvo - b.pos)
			if falta.length() < 0.45:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(5.0, 16.0)
				e.quer = fauna.rng.randf_range(0.4, 0.55)
				e.cava = 0.4
				return
			e.espera -= dt
			if e.espera <= 0.0 and e.fundo < 0.05:  # um pulinho (meia-volta no ar)
				_pular(b, e, falta.normalized() * passo.x, fauna.rng.randf_range(2.4, 3.2), 0.5)
		FOGE:
			e.espera -= dt
			if e.espera > 0.0:
				return
			var falta := Fauna._xz(b.alvo - b.pos)
			if falta.length() < 1.2:
				b.estado = ESCONDIDO  # afunda até só a ponta ficar de fora
				e.quer = 1.0
				_flocos(bd, b.pos, 3, 1.6)
				return
			if e.estoura:  # o estouro: sai da neve quase reto para cima, num rumo qualquer
				e.estoura = false
				e.fundo = 0.0
				e.quer = 0.0
				_flocos(bd, b.pos, 7, 3.0)
				fauna.som("fauna_octaedro_salto_pulso", b.pos + Vector3.UP * 0.3, -9.0, 70.0)
				var a := fauna.rng.randf() * TAU
				_pular(b, e, falta.normalized() * 1.6 + Vector3(cos(a), 0.0, sin(a)) * 1.2, fauna.rng.randf_range(6.5, 9.0), 1.0)
			else:
				var v := passo.y * fauna.rng.randf_range(0.8, 1.25)
				var vy := fauna.rng.randf_range(4.5, 7.0)
				v = minf(v, falta.length() / (2.0 * vy / G))  # (o último pulo cai no alvo)
				_pular(b, e, falta.normalized() * v, vy, 1.0)
		ESCONDIDO:
			if assentado:
				e.quieto = true
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0 \
					and Fauna._xz(bd.casa - s).length() > espanta + 5.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(0.5, 6.0)
				e.cava = b.t + 1.0


## O pulso do núcleo: sai do chão com a velocidade `vh` (no chão) e `vy` (para cima), dando `voltas` no ar (meia:
## cai de ponta trocada, e é igual).
func _pular(b: Bicho, e: Est, vh: Vector3, vy: float, voltas: float) -> void:
	e.no_ar = true
	e.quieto = false
	e.vh = vh
	e.vy = vy
	e.y = 0.0
	e.giro = 0.0
	e.vgiro = voltas * TAU / (2.0 * vy / G) * (1.0 if fauna.rng.randf() < 0.5 else -1.0)
	var a := fauna.rng.randf() * TAU
	e.eixo = Vector3(cos(a), 0.0, sin(a))
	e.incha = 1.0
	if e.pulso:
		e.pulso_t = PULSO_S
		e.pulso_em = Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.04, b.pos.z)
		e.pulso.visible = true


func _voar(b: Bicho, bd: Fauna.Bando, e: Est, dt: float) -> void:
	b.pos += e.vh * dt
	e.y += e.vy * dt
	e.vy -= G * dt
	e.giro += e.vgiro * dt
	if e.y <= 0.0 and e.vy < 0.0:  # caiu
		e.y = 0.0
		e.no_ar = false
		e.giro = 0.0
		if b.estado == FOGE:
			e.espera = fauna.rng.randf_range(0.02, 0.12)
			_flocos(bd, b.pos, 2, 1.5)
		else:
			e.espera = fauna.rng.randf_range(0.2, 0.6)
			_flocos(bd, b.pos, 1, 1.0)


func pousar(b: Bicho) -> void:
	var e: Est = b.dados["e"]
	if e.quieto:
		return
	var base := Basis(Vector3.UP, b.rumo) * e.torto
	var p := Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + e.y - e.fundo * FUNDO, b.pos.z)
	if e.no_ar:
		var gira := Basis(e.eixo, e.giro) * base
		b.no.global_transform = Transform3D(gira, p + MEIO - gira * MEIO)
	else:
		b.no.global_transform = Transform3D(base, p)
	if e.pulso_t > 0.0 and e.pulso:  # o anel do pulso fica no chão, de onde ele saltou, e abre
		var k := lerpf(2.5, 0.7, e.pulso_t / PULSO_S)
		e.pulso.global_transform = Transform3D(Basis.from_scale(Vector3(k, 1.0, k)), e.pulso_em)


func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	# os mais perto do susto estouram primeiro
	var perto_ := INF
	for b: Bicho in bd.bichos:
		perto_ = minf(perto_, Fauna._xz(b.pos - de).length())
	for b: Bicho in bd.bichos:
		var e: Est = b.dados["e"]
		b.alvo = _destino(b.pos, fauna.fugir_de(b.pos, de), fauna.rng.randf_range(fuga.x, fuga.y))
		if b.alvo == b.pos:  # (sem saída: salta no lugar mesmo e afunda ali perto)
			var a := fauna.rng.randf() * TAU
			b.alvo = b.pos + Vector3(cos(a), 0.0, sin(a)) * 1.5
		if b.estado != FOGE:
			e.espera = (Fauna._xz(b.pos - de).length() - perto_) * 0.07 + fauna.rng.randf_range(0.0, 0.35)
			e.estoura = true
		b.estado = FOGE
		e.quieto = false


## Onde ele para, saltando `longe` m em `dir`: chão bom que um raio alcança (sem pedir o plano da casa). `p` se não
## há saída.
func _destino(p: Vector3, dir: Vector3, longe: float) -> Vector3:
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2]:
		for k: float in [1.0, 0.6]:
			var q := p + dir.rotated(Vector3.UP, a) * longe * k
			if fauna.chao_bom(q.x, q.z, 26.0) and fauna.passa(p, q):
				return Vector3(q.x, 0.0, q.z)
	return p


# ---------------------------------------------------------------- os flocos de neve

## `n` flocos saltam de `p` (a neve que eles remexem e levantam): um sistema de partículas por bando, soltas à mão.
func _flocos(bd: Fauna.Bando, p: Vector3, n: int, forca: float) -> void:
	var ps: GPUParticles3D = bd.dados.get("neve")
	if ps == null:
		ps = _nuvem(bd.casa)
		bd.dados["neve"] = ps
	var chao := fauna.chao(p.x, p.z)
	for i in n:
		var a := fauna.rng.randf() * TAU
		var v := Vector3(cos(a), 0.0, sin(a)) * fauna.rng.randf_range(0.3, 1.0) * forca
		v.y = fauna.rng.randf_range(0.8, 1.6) * forca
		ps.emit_particle(Transform3D(Basis(), Vector3(p.x, chao + 0.05, p.z)), v, Color.WHITE, Color.WHITE,
			GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)


func _nuvem(casa: Vector3) -> GPUParticles3D:
	if _malha_neve == null:
		var q := SphereMesh.new()
		q.radius = 0.025
		q.height = 0.05
		q.radial_segments = 5
		q.rings = 2
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.93, 0.96, 1.0)
		mat.roughness = 0.9
		q.material = mat
		_malha_neve = q
		_proc_neve = ParticleProcessMaterial.new()
		_proc_neve.gravity = Vector3(0.0, -9.0, 0.0)
		_proc_neve.scale_min = 0.6
		_proc_neve.scale_max = 1.5
		var c := Curve.new()
		c.add_point(Vector2(0.0, 1.0))
		c.add_point(Vector2(0.7, 0.9))
		c.add_point(Vector2(1.0, 0.0))
		var ct := CurveTexture.new()
		ct.curve = c
		_proc_neve.scale_curve = ct
	var p := GPUParticles3D.new()
	p.amount = 64
	p.lifetime = 0.9
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-45, -12, -45), Vector3(90, 30, 90))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = _proc_neve
	p.draw_pass_1 = _malha_neve
	p.visibility_range_end = desenho
	fauna.add_child(p)
	p.global_position = Vector3(casa.x, fauna.chao(casa.x, casa.z), casa.z)
	return p
