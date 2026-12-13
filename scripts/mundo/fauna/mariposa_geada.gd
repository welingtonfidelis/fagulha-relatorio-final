extends EspecieFauna
## A mariposa-geada (relatório §310, o gelo): o corpo peludo em blocos e quatro asas geométricas de ver através, com
## a borda acesa em azul-gelo. Mora junto dos tufos de cristal acesos (as luzes do gelo, perto dos lugares de estudo):
## voa devagar em volta deles, parando no ar um pouco, e deixa um rastro fino de pontos de luz que caem e apagam.
## Quando a sonda chega perto (ou nasce uma onda), o bando sobe depressa e voa para longe, batendo as asas rápido e
## soltando mais brilho; fica rodando lá no alto (escondida) e só desce de volta com o sossego.
##
## As asas batem girando os quatro nós (`Asa_FE`, `Asa_FD`, `Asa_TE`, `Asa_TD`) por um seno, as de trás um pouco
## atrasadas. O rastro é um sistema de partículas por bando, com os pontos soltos à mão (um por mariposa a cada
## 0,15 s). Som: `fauna_mariposa_geada` (o susto: o bater das asas e o tinir do gelo).

const CRISTAIS := ["cristal0", "cristal1", "cristal2"]
const ASAS := ["Asa_FE", "Asa_FD", "Asa_TE", "Asa_TD"]
const ALTO := Vector2(8.0, 12.0)  # m acima do chão: até onde sobem ao fugir

var _malha_brilho: Mesh
var _proc_brilho: ParticleProcessMaterial


## O que é de cada mariposa.
class Est:
	var y := 0.0  # a altura no mundo
	var quer_y := 0.0
	var por_cima := -INF  # a altura para passar por cima do cristal que está no caminho
	var bate := 0.0  # a fase das asas
	var ritmo := 15.0
	var rastro := 0.0  # s até o próximo ponto de luz
	var pronta := false
	var asas: Array[Node3D] = []


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(4, 6)
	espalha = 5.0
	espanta = 15.0
	foge_da_onda = true
	anima = 110.0
	desenho = 170.0
	sombra = ["Corpo"]
	passo = Vector2(1.3, 7.5)
	fuga = Vector2(26.0, 38.0)
	sossego = 7.0
	confere_solido = false  # (voa)


const DAS_LUZES := 7.0  # m do tufo de cristal da casa: os outros tufos em volta dos quais o bando voa
const LUZES := 3  # quantos, no máximo
const CHEGA_S := 8.2  # s: o caminho fácil (os 24 m, no plano, levam 7,1 s)
const PEDIDOS := 800  # casas pedidas antes de valer uma de caminho difícil
const DO_LAR := 25.0  # m: a casa fica até aqui da formação de caminho fácil em volta da qual o bando mora
const LAR_PERTO := 14.0  # m: sem caminho fácil, o lar é o tufo de cristal mais perto, até aqui

var _pedidos := 0
var _desde := -1  # ms: quando a primeira casa foi pedida
var _contou := false
var _faceis: Array[Dictionary] = []  # as formações (de `fauna.pecas`) aonde a sonda chega fácil
var _pesos: Array[float] = []  # o quanto cada uma parece mais longe na escolha (1: um tufo de cristal)
var _lares := {}  # a casa → a formação em volta da qual o bando dela mora (o lar)
var _casas_faceis: Array[Vector3] = []


## A casa: chão bom perto de uma formação aonde a sonda chega fácil (o lar do bando: é em volta dela que ele fica).
## Só se o planeta não der é que serve um tufo de cristal qualquer (`_serve_dificil`).
func casa_boa(q: Vector3) -> bool:
	_pedidos += 1
	if not (fauna.chao_bom(q.x, q.z, rampa_max) and fauna.livre(q)):
		return false
	var f := _lar_facil(q)
	if not f.is_empty():
		_lares[q] = f
		_casas_faceis.append(q)
		return true
	if not _serve_dificil(q):
		return false
	f = _cristal(q, LAR_PERTO)
	if f.is_empty() or not _vago(f["pos"]):
		return false
	_lares[q] = f
	return true


## A formação de caminho fácil mais perto de `q` (até `DO_LAR` m) que ainda não é o lar de nenhum bando.
func _lar_facil(q: Vector3) -> Dictionary:
	if not _contou:
		_contar_faceis()
	var melhor := {}
	var d2 := DO_LAR * DO_LAR
	for k in _faceis.size():
		var p: Vector3 = _faceis[k]["pos"]
		var dd := ((p.x - q.x) * (p.x - q.x) + (p.z - q.z) * (p.z - q.z)) * _pesos[k]
		if dd < d2 and _vago(p):
			d2 = dd
			melhor = _faceis[k]
	return melhor


## Nenhum bando (de qualquer espécie) mora em volta de `p`.
func _vago(p: Vector3) -> bool:
	for bd: Fauna.Bando in fauna.bandos:
		if Fauna._xz(fauna.centro(bd) - p).length() < 9.0:
			return false
	return true


## Conta, uma vez, as formações do planeta aonde a sonda chega fácil.
func _contar_faceis() -> void:
	_contou = true
	for par: Array in [[CRISTAIS, 1.0]]:
		for d: Dictionary in fauna.pecas(par[0]):
			var p: Vector3 = d["pos"]
			var r := Fauna._xz(p).length()
			if r > Fauna.LONGE_BASE and r < 620.0 and fauna.chao_bom(p.x, p.z, 26.0) and _facil(p):
				_faceis.append(d)
				_pesos.append(par[1])


## O lar do bando da casa `casa` (vazio se ela não tem formação nenhuma por perto).
func _lar(casa: Vector3) -> Dictionary:
	if not _lares.has(casa):
		_lares[casa] = _cristal(casa, 16.0)
	return _lares[casa]


## O meio do bando: o lar dele (ou a casa, sem lar).
func _meio(bd: Fauna.Bando) -> Vector3:
	var f := _lar(bd.casa)
	return (f["pos"] as Vector3) if not f.is_empty() else bd.casa


## O tufo de cristal mais perto de `q`, a menos de `r` m (vazio se nenhum).
func _cristal(q: Vector3, r: float) -> Dictionary:
	var melhor := {}
	var d2 := r * r
	for d: Dictionary in fauna.pecas(CRISTAIS):
		var p: Vector3 = d["pos"]
		var dd := (p.x - q.x) * (p.x - q.x) + (p.z - q.z) * (p.z - q.z)
		if dd < d2:
			d2 = dd
			melhor = d
	return melhor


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


## Cada uma nasce voando em volta do tufo de cristal da casa.
func lugar_no_bando(casa: Vector3) -> Vector3:
	var c := _lar(casa)
	if c.is_empty():
		return casa + Vector3(fauna.rng.randf_range(-1.0, 1.0), 0.0, fauna.rng.randf_range(-1.0, 1.0)) * espalha
	var a := fauna.rng.randf() * TAU
	var r := float(c["raio"]) * 0.6 + fauna.rng.randf_range(0.8, 3.0)
	var p: Vector3 = c["pos"]
	return Vector3(p.x + cos(a) * r, 0.0, p.z + sin(a) * r)


func vestir(b: Bicho) -> void:
	var e := Est.new()
	for n: String in ASAS:
		var a: Node3D = b.partes.get(n)
		if a:
			e.asas.append(a)
	e.y = fauna.chao(b.pos.x, b.pos.z) + fauna.rng.randf_range(1.4, 3.0)
	e.quer_y = e.y
	e.bate = fauna.rng.randf() * TAU
	b.dados["e"] = e
	b.t = fauna.rng.randf_range(0.0, 3.0)


## As luzes do bando: o tufo de cristal da casa e os colados nele, cada um [o pé, a altura do topo no mundo, o raio].
func _luzes(bd: Fauna.Bando) -> Array:
	if bd.dados.has("luzes"):
		return bd.dados["luzes"]
	var ls: Array = []
	var c := _lar(bd.casa)
	if not c.is_empty():
		for d: Dictionary in fauna.perto(fauna.pecas(CRISTAIS), c["pos"], DAS_LUZES):
			if ls.size() < LUZES:
				ls.append([d["pos"], float(d["topo"]), float(d["raio"])])
	if ls.is_empty():
		var p := Vector3(bd.casa.x, fauna.chao(bd.casa.x, bd.casa.z), bd.casa.z)
		ls.append([p, p.y + 1.5, 0.5])
	bd.dados["luzes"] = ls
	return ls


## Outro ponto em volta de uma das luzes (quase sempre a mais perto dela).
func _novo_ponto(b: Bicho, bd: Fauna.Bando, e: Est) -> void:
	var ls := _luzes(bd)
	var l: Array = ls[0]
	if fauna.rng.randf() < 0.25:
		l = ls[fauna.rng.randi() % ls.size()]
	else:
		for o: Array in ls:
			if Fauna._xz((o[0] as Vector3) - b.pos).length_squared() < Fauna._xz((l[0] as Vector3) - b.pos).length_squared():
				l = o
	var c: Vector3 = l[0]
	var topo: float = l[1]
	var raio: float = l[2]
	var a := fauna.rng.randf() * TAU
	var r := raio * 0.6 + fauna.rng.randf_range(0.5, 2.6)
	b.alvo = Vector3(c.x + cos(a) * r, 0.0, c.z + sin(a) * r)
	e.quer_y = maxf(fauna.chao(b.alvo.x, b.alvo.z) + 0.9, fauna.rng.randf_range(c.y + 1.0, topo + 1.4))
	# o cristal fica no meio do caminho? passa por cima dele
	e.por_cima = -INF
	var d := Fauna._xz(b.alvo - b.pos)
	var comp := d.length()
	if comp > 0.5:
		var u := clampf(Fauna._xz(c - b.pos).dot(d) / (comp * comp), 0.0, 1.0)
		if Fauna._xz(b.pos + d * u - c).length() < raio * 0.7 + 0.5:
			e.por_cima = topo + 0.7


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var e: Est = b.dados["e"]
	var sobe := 1.3
	var ritmo := 15.0
	var solta := 0.15
	match b.estado:
		CALMO:  # parada no ar
			b.vel = move_toward(b.vel, 0.0, 2.0 * dt)
			b.t -= dt
			if b.t <= 0.0:
				_novo_ponto(b, bd, e)
				b.estado = ANDA
		ANDA:
			var falta := Fauna._xz(b.alvo - b.pos).length()
			ir(b, passo.x * clampf(falta / 5.0, 1.0, 3.5), dt, 1.5)
			if falta > 5.0:
				ritmo = 21.0
				sobe = 3.0
			if falta < 0.35:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(1.5, 6.0)
				e.por_cima = -INF
		FOGE:
			var falta := Fauna._xz(b.alvo - b.pos).length()
			ir(b, passo.y, dt, 9.0)
			ritmo = 34.0
			sobe = 6.5
			solta = 0.045
			if falta < 1.5:
				b.estado = ESCONDIDO
		ESCONDIDO:  # rodando devagar lá no alto
			b.rumo += 0.55 * dt
			b.vel = move_toward(b.vel, 1.5, 4.0 * dt)
			b.pos += Basis(Vector3.UP, b.rumo) * Vector3(0.0, 0.0, -b.vel * dt)
			ritmo = 19.0
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0 \
					and Fauna._xz(_meio(bd) - s).length() > espanta + 8.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(0.2, 4.0)
	e.ritmo = move_toward(e.ritmo, ritmo, 40.0 * dt)
	e.bate += e.ritmo * dt
	e.y = move_toward(e.y, maxf(e.quer_y, e.por_cima), sobe * dt)
	# o rastro: um ponto de luz cai de trás dela
	e.rastro -= dt
	if e.rastro <= 0.0:
		e.rastro = solta * fauna.rng.randf_range(0.7, 1.3)
		var ps: GPUParticles3D = bd.dados.get("brilho")
		if ps == null:
			ps = _nuvem(_meio(bd))
			bd.dados["brilho"] = ps
		var tras := Basis(Vector3.UP, b.rumo).z
		ps.emit_particle(Transform3D(Basis(), Vector3(b.pos.x, e.y + 0.2, b.pos.z) + tras * 0.3),
			Vector3(fauna.rng.randf_range(-0.25, 0.25), fauna.rng.randf_range(-0.3, 0.1), fauna.rng.randf_range(-0.25, 0.25)),
			Color.WHITE, Color.WHITE, GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)


func pousar(b: Bicho) -> void:
	var e: Est = b.dados["e"]
	var s1 := sin(e.bate)
	var s2 := sin(e.bate - 0.7)
	var y := maxf(e.y, fauna.chao(b.pos.x, b.pos.z) + 0.6) - 0.06 * s1
	# o nariz para cima parada, deitada para a frente voando depressa
	var empina := 0.32 - 0.4 * clampf(b.vel / passo.y, 0.0, 1.0)
	b.no.global_transform = Transform3D(Basis(Vector3.UP, b.rumo) * Basis(Vector3.RIGHT, empina), Vector3(b.pos.x, y, b.pos.z))
	if e.asas.size() == 4:
		var a1 := 0.2 + 0.8 * s1
		var a2 := 0.12 + 0.7 * s2
		e.asas[0].basis = Basis(Vector3.BACK, -a1)
		e.asas[1].basis = Basis(Vector3.BACK, a1)
		e.asas[2].basis = Basis(Vector3.BACK, -a2)
		e.asas[3].basis = Basis(Vector3.BACK, a2)


func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b: Bicho in bd.bichos:
		var e: Est = b.dados["e"]
		var dir := fauna.fugir_de(b.pos, de)
		var longe := fauna.rng.randf_range(fuga.x, fuga.y)
		var q := b.pos + dir * longe
		for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0]:
			q = b.pos + dir.rotated(Vector3.UP, a) * longe
			if fauna.no_territorio(q.x, q.z):
				break
		b.alvo = Vector3(q.x, 0.0, q.z)
		e.quer_y = fauna.chao(q.x, q.z) + fauna.rng.randf_range(ALTO.x, ALTO.y)
		e.por_cima = -INF
		b.estado = FOGE


# ---------------------------------------------------------------- o rastro

func _nuvem(casa: Vector3) -> GPUParticles3D:
	if _malha_brilho == null:
		var q := QuadMesh.new()
		q.size = Vector2(0.085, 0.085)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.22, Color(1, 1, 1, 0.45))
		var tx := GradientTexture2D.new()
		tx.gradient = g
		tx.fill = GradientTexture2D.FILL_RADIAL
		tx.fill_from = Vector2(0.5, 0.5)
		tx.fill_to = Vector2(0.5, 0.0)
		tx.width = 32
		tx.height = 32
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(0.55, 0.9, 1.0)
		mat.albedo_texture = tx
		q.material = mat
		_malha_brilho = q
		_proc_brilho = ParticleProcessMaterial.new()
		_proc_brilho.gravity = Vector3(0.0, -0.45, 0.0)
		_proc_brilho.damping_min = 0.4
		_proc_brilho.damping_max = 0.8
		_proc_brilho.scale_min = 0.6
		_proc_brilho.scale_max = 1.4
		var rampa := Gradient.new()
		rampa.set_color(0, Color(1, 1, 1, 1))
		rampa.set_color(1, Color(0.6, 0.8, 1.0, 0.0))
		rampa.add_point(0.6, Color(0.8, 0.95, 1.0, 0.7))
		var rt := GradientTexture1D.new()
		rt.gradient = rampa
		_proc_brilho.color_ramp = rt
	var p := GPUParticles3D.new()
	p.amount = 140
	p.lifetime = 1.9
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-60, -15, -60), Vector3(120, 45, 120))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = _proc_brilho
	p.draw_pass_1 = _malha_brilho
	p.visibility_range_end = desenho
	fauna.add_child(p)
	p.global_position = Vector3(casa.x, fauna.chao(casa.x, casa.z), casa.z)
	return p

