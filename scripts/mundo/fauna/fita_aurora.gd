extends EspecieFauna
## A fita-aurora (relatório §318, o gelo; no lugar da mariposa-geada da §310): um núcleo fino de seis lados, escuro,
## com as faixas acesas, e dois anéis de membrana azul-gelo de ver através, um dentro do outro, que giram em eixos
## opostos como um giroscópio (o de fora tomba em volta de X, o de dentro em volta de Z, no outro sentido). Flutua
## devagar em volta das fontes de calor (a fissura quente e a chaminé de gás, os lugares de estudo de energia e de
## ar) e, onde não há uma perto, em volta dos tufos de cristal acesos (as fendas de luz do gelo), parando no ar um
## pouco, e deixa um rastro fino de pontos de luz que caem e apagam. Quando a sonda chega perto (ou nasce uma onda),
## os anéis disparam, o bando sobe depressa e vai embora, soltando mais brilho; fica rodando lá no alto (escondida)
## e só desce de volta com o sossego.
##
## A membrana da mariposa antiga sumia contra a neve de dia: aqui o núcleo, as nervuras e a borda de dentro são
## escuros, a borda de fora é acesa num azul forte e o rastro é pintado por cima (não somado), num azul que aparece
## na neve. O rastro é um sistema de partículas por bando, com os pontos soltos à mão. Som: `fauna_fita_aurora` (o
## susto: os anéis disparando, um zunido que sobe).

const CRISTAIS := ["cristal0", "cristal1", "cristal2"]
const CALOR := ["energia", "ar"]  # os lugares de estudo que são fonte de calor
const ALTO := Vector2(9.0, 13.0)  # m acima do chão: até onde sobem ao fugir
const MEIO_Y := 0.76  # m: o meio do núcleo acima do pivô do modelo
const GIRO := Vector2(1.1, -1.7)  # rad/s: o anel de fora e o de dentro, calmos

var _malha_brilho: Mesh
var _proc_brilho: ParticleProcessMaterial


## O que é de cada fita.
class Est:
	var y := 0.0  # a altura do pivô no mundo
	var quer_y := 0.0
	var por_cima := -INF  # a altura para passar por cima do que está no caminho
	var a1 := 0.0  # o ângulo do anel de fora
	var a2 := 0.0  # e o do de dentro
	var ritmo := 1.0  # quantas vezes mais depressa que calma os anéis giram
	var deita := 0.0  # o quanto ela se inclina para onde vai
	var rastro := 0.0  # s até o próximo ponto de luz
	var anel1: Node3D
	var anel2: Node3D


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(4, 6)
	espalha = 5.0
	espanta = 15.0
	foge_da_onda = true
	anima = 110.0
	desenho = 170.0
	sombra = ["Corpo", "Anel_1", "Anel_2"]
	passo = Vector2(0.9, 7.5)
	fuga = Vector2(26.0, 38.0)
	sossego = 7.0
	confere_solido = false  # (flutua)


const DAS_LUZES := 7.0  # m do tufo de cristal da casa: os outros tufos em volta dos quais o bando flutua
const LUZES := 3  # quantos, no máximo
const CHEGA_S := 8.2  # s: o caminho fácil (os 24 m, no plano, levam 7,1 s)
const PEDIDOS := 800  # casas pedidas antes de valer uma de caminho difícil
const PEDIDOS_CALOR := 300  # casas pedidas, desde que guarda bandos para as fontes de calor, até desistir delas
const CALOR_PERTO := 400.0  # m da base: só se guarda bando para as fontes de calor até aqui (as casas que faltam
# depois dos lugares são sorteadas até 330 m)
const PESO_CALOR := 0.05  # a fonte de calor vale como se estivesse a este tanto (ao quadrado) da distância: ~110 m
const DO_LAR := 25.0  # m: a casa fica até aqui do lar de caminho fácil em volta do qual o bando flutua (uma fonte de
# calor vale até uns 110 m)
const LAR_PERTO := 14.0  # m: sem caminho fácil, o lar é o tufo de cristal mais perto, até aqui

var _pedidos := 0
var _guarda_em := -1  # o pedido em que os bandos começaram a ser guardados para o calor
var _desde := -1  # ms: quando a primeira casa foi pedida
var _contou := false
var _faceis: Array[Dictionary] = []  # as formações (de `fauna.pecas`) aonde a sonda chega fácil
var _pesos: Array[float] = []  # o quanto cada uma parece mais longe na escolha (1: um tufo de cristal)
var _lares := {}  # a casa → a formação em volta da qual o bando dela mora (o lar)


## A casa: chão bom perto de uma formação aonde a sonda chega fácil (o lar do bando: é em volta dela que ele fica).
## Só se o planeta não der é que serve um tufo de cristal qualquer (`_serve_dificil`).
func casa_boa(q: Vector3) -> bool:
	_pedidos += 1
	if _desde < 0:
		_desde = Time.get_ticks_msec()
	# (elas flutuam: perto de uma fonte de calor, entre cristas, a encosta da casa não importa)
	if not (fauna.chao_bom(q.x, q.z, 75.0) and fauna.livre(q)):
		return false
	var f := _lar_facil(q)
	if not f.has("calor") and not fauna.chao_bom(q.x, q.z, rampa_max):
		return false
	if not f.is_empty():
		if not f.has("calor") and _guarda_calor():
			return false
		_lares[q] = f
		return true
	if _guarda_calor() or not _serve_dificil(q):
		return false
	f = _cristal(q, LAR_PERTO)
	if f.is_empty() or not _vago(f["pos"]):
		return false
	_lares[q] = f
	return true


## O bando da espécie mais perto da base (INF se não há nenhum): é nele que se testa o susto, e por isso uma fonte
## de calor aonde a sonda custa a chegar só vira lar mais longe da base que ele.
func _mais_perto() -> float:
	var perto := INF
	for bd: Fauna.Bando in fauna.bandos:
		if bd.especie == self:
			perto = minf(perto, Fauna._xz(bd.casa).length())
	return perto


## Os últimos bandos ficam guardados para as fontes de calor ainda vagas e perto o bastante (enquanto o planeta não
## mostrar que não dá: `PEDIDOS_CALOR`), desde que já haja um bando mais perto da base para o susto.
func _guarda_calor() -> bool:
	if _desde >= 0 and Time.get_ticks_msec() - _desde > 4000:
		return false
	if _guarda_em >= 0 and _pedidos - _guarda_em > PEDIDOS_CALOR:
		return false
	if not _contou:
		_contar_faceis()
	var quentes := 0
	var facil := false
	for f: Dictionary in _faceis:
		if f.has("calor") and Fauna._xz(f["pos"]).length() < CALOR_PERTO and _vago(f["pos"]):
			quentes += 1
			facil = facil or bool(f["facil"])
	if not (quentes > 0 and bandos - fauna.quantos(self) <= quentes and (facil or _mais_perto() < INF)):
		return false
	if _guarda_em < 0:
		_guarda_em = _pedidos
	return true


## A formação de caminho fácil mais perto de `q` (até `DO_LAR` m) que ainda não é o lar de nenhum bando.
func _lar_facil(q: Vector3) -> Dictionary:
	if not _contou:
		_contar_faceis()
	var melhor := {}
	var d2 := DO_LAR * DO_LAR
	var atras := Fauna._xz(q).length() > _mais_perto()
	for k in _faceis.size():
		var f := _faceis[k]
		if f.has("calor") and not (bool(f["facil"]) or atras):
			continue
		var p: Vector3 = f["pos"]
		var dd := ((p.x - q.x) * (p.x - q.x) + (p.z - q.z) * (p.z - q.z)) * _pesos[k]
		if dd < d2 and _vago(p):
			d2 = dd
			melhor = f
	return melhor


## Nenhum bando (de qualquer espécie) mora em volta de `p`.
func _vago(p: Vector3) -> bool:
	for bd: Fauna.Bando in fauna.bandos:
		if Fauna._xz(fauna.centro(bd) - p).length() < 9.0:
			return false
	return true


## Conta, uma vez, os lares do planeta: as fontes de calor (os lugares de estudo de energia, a fissura quente, e de
## ar, a chaminé), que valem como se estivessem bem mais perto, e os tufos de cristal acesos aonde a sonda chega fácil.
## Os lugares de estudo do gelo ficam entre cristas, e a sonda quase nunca chega fácil a eles: a fonte de calor
## difícil só vira lar atrás de outro bando da espécie (`_lar_facil`).
func _contar_faceis() -> void:
	_contou = true
	for l: Dictionary in fauna.lugares:
		var tipo := String(l.get("tipo", ""))
		if not (tipo in CALOR):
			continue
		var p: Vector3 = l.get("centro", l["pos"])
		if Fauna._xz(p).length() < Fauna.LONGE_BASE:
			continue
		p.y = fauna.chao(p.x, p.z)
		var m: Dictionary = LugaresMedidas.D.get(fauna.mundo.bioma, {}).get(tipo, {})
		_faceis.append({"pos": p, "topo": p.y + minf(float(m.get("alto", 2.4)), 3.4), "raio": float(m.get("rn", 4.5)),
				"calor": true, "facil": _facil(p)})
		_pesos.append(PESO_CALOR)
	for d: Dictionary in fauna.pecas(CRISTAIS):
		var p: Vector3 = d["pos"]
		var r := Fauna._xz(p).length()
		if r > Fauna.LONGE_BASE and r < 620.0 and fauna.chao_bom(p.x, p.z, 26.0) and _facil(p):
			_faceis.append(d)
			_pesos.append(1.0)


## As outras espécies do gelo perguntam: a casa `q` fica colada (40 m) numa fonte de calor que as fitas ainda querem
## (vaga, com bandos de fita por nascer)? Se sim, elas deixam o lugar para as fitas.
func quer_calor(q: Vector3) -> bool:
	if fauna.quantos(self) >= bandos:
		return false
	if not _contou:
		_contar_faceis()
	for f: Dictionary in _faceis:
		if f.has("calor") and Fauna._xz((f["pos"] as Vector3) - q).length() < 40.0 and _vago(f["pos"]):
			return true
	return false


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
## melhor), e nunca mais perto da base que os bandos que já existem; com o jogo já andando (um bando que chega a um
## ninho caído), serve logo.
func _serve_dificil(q: Vector3) -> bool:
	if _desde < 0:
		_desde = Time.get_ticks_msec()
	if Time.get_ticks_msec() - _desde > 4000:
		return true
	if _pedidos < PEDIDOS:
		return false
	# (nunca mais perto da base que os bandos que já existem: o susto se testa no mais perto)
	return Fauna._xz(q).length() > _mais_perto() or fauna.quantos(self) == 0


## Cada uma nasce flutuando em volta do lar do bando.
func lugar_no_bando(casa: Vector3) -> Vector3:
	var c := _lar(casa)
	if c.is_empty():
		return casa + Vector3(fauna.rng.randf_range(-1.0, 1.0), 0.0, fauna.rng.randf_range(-1.0, 1.0)) * espalha
	var a := fauna.rng.randf() * TAU
	var r := float(c["raio"]) * 0.6 + fauna.rng.randf_range(1.0, 3.5)
	if c.has("calor"):  # (por fora da fissura ou da chaminé)
		r = float(c["raio"]) + fauna.rng.randf_range(1.2, 5.0)
	var p: Vector3 = c["pos"]
	return Vector3(p.x + cos(a) * r, 0.0, p.z + sin(a) * r)


func vestir(b: Bicho) -> void:
	var e := Est.new()
	e.anel1 = b.partes.get("Anel_1")
	e.anel2 = b.partes.get("Anel_2")
	e.y = fauna.chao(b.pos.x, b.pos.z) + fauna.rng.randf_range(0.8, 2.4)
	e.quer_y = e.y
	e.a1 = fauna.rng.randf() * TAU
	e.a2 = fauna.rng.randf() * TAU
	b.dados["e"] = e
	b.t = fauna.rng.randf_range(0.0, 3.0)


## As luzes do bando, cada uma [o pé, a altura do topo no mundo, o raio, é fonte de calor?]: a fonte de calor, ou o
## tufo de cristal da casa e os colados nele.
func _luzes(bd: Fauna.Bando) -> Array:
	if bd.dados.has("luzes"):
		return bd.dados["luzes"]
	var ls: Array = []
	var c := _lar(bd.casa)
	if c.has("calor"):
		ls.append([c["pos"], float(c["topo"]), float(c["raio"]), true])
	elif not c.is_empty():
		for d: Dictionary in fauna.perto(fauna.pecas(CRISTAIS), c["pos"], DAS_LUZES):
			if ls.size() < LUZES:
				ls.append([d["pos"], float(d["topo"]), float(d["raio"]), false])
	if ls.is_empty():
		var p := Vector3(bd.casa.x, fauna.chao(bd.casa.x, bd.casa.z), bd.casa.z)
		ls.append([p, p.y + 1.5, 0.5, false])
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
	var calor: bool = l[3]
	var a := fauna.rng.randf() * TAU
	var r := raio * 0.6 + fauna.rng.randf_range(0.9, 3.0)
	if calor:  # (dá a volta na fonte de calor por fora, sem cortar pelo meio dela)
		var de := Fauna._xz(b.pos - c)
		a = atan2(de.z, de.x) + fauna.rng.randf_range(-1.2, 1.2)
		r = raio + fauna.rng.randf_range(1.2, 5.5)
	b.alvo = Vector3(c.x + cos(a) * r, 0.0, c.z + sin(a) * r)
	var chao := fauna.chao(b.alvo.x, b.alvo.z)
	e.quer_y = maxf(chao + 0.6, fauna.rng.randf_range(c.y + 0.6, minf(topo, c.y + 3.2) + 0.8))
	# a luz fica no meio do caminho? passa por cima dela
	e.por_cima = -INF
	var d := Fauna._xz(b.alvo - b.pos)
	var comp := d.length()
	if comp > 0.5:
		var u := clampf(Fauna._xz(c - b.pos).dot(d) / (comp * comp), 0.0, 1.0)
		if not calor and Fauna._xz(b.pos + d * u - c).length() < raio * 0.7 + 0.9:
			e.por_cima = topo + 0.5


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var e: Est = b.dados["e"]
	var sobe := 0.8
	var ritmo := 1.0
	var solta := 0.22
	match b.estado:
		CALMO:  # parada no ar
			b.vel = move_toward(b.vel, 0.0, 1.5 * dt)
			b.t -= dt
			if b.t <= 0.0:
				_novo_ponto(b, bd, e)
				b.estado = ANDA
		ANDA:
			var falta := Fauna._xz(b.alvo - b.pos).length()
			ir(b, passo.x * clampf(falta / 5.0, 1.0, 4.0), dt, 1.0)
			if falta > 6.0:  # (voltando de longe)
				ritmo = 2.2
				sobe = 3.0
			if falta < 0.35:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(2.0, 7.0)
				e.por_cima = -INF
		FOGE:
			var falta := Fauna._xz(b.alvo - b.pos).length()
			ir(b, passo.y, dt, 9.0)
			ritmo = 8.0
			sobe = 6.5
			solta = 0.05
			if falta < 1.5:
				b.estado = ESCONDIDO
		ESCONDIDO:  # rodando devagar lá no alto
			b.rumo += 0.5 * dt
			b.vel = move_toward(b.vel, 1.4, 4.0 * dt)
			b.pos += Basis(Vector3.UP, b.rumo) * Vector3(0.0, 0.0, -b.vel * dt)
			ritmo = 2.6
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0 \
					and Fauna._xz(_meio(bd) - s).length() > espanta + 8.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(0.2, 4.0)
	e.ritmo = move_toward(e.ritmo, ritmo, 9.0 * dt)
	e.a1 = fposmod(e.a1 + GIRO.x * e.ritmo * dt, TAU)
	e.a2 = fposmod(e.a2 + GIRO.y * e.ritmo * dt, TAU)
	e.y = move_toward(e.y, maxf(e.quer_y, e.por_cima), sobe * dt)
	b.fase += dt
	# o rastro: um ponto de luz fica para trás e cai devagar
	e.rastro -= dt
	if e.rastro <= 0.0:
		e.rastro = solta * fauna.rng.randf_range(0.7, 1.3)
		var ps: GPUParticles3D = bd.dados.get("brilho")
		if ps == null:
			ps = _nuvem(_meio(bd))
			bd.dados["brilho"] = ps
		var a := fauna.rng.randf() * TAU
		ps.emit_particle(Transform3D(Basis(), Vector3(b.pos.x + cos(a) * 0.3, e.y + MEIO_Y + fauna.rng.randf_range(-0.35, 0.2),
				b.pos.z + sin(a) * 0.3)),
			Vector3(fauna.rng.randf_range(-0.12, 0.12), fauna.rng.randf_range(-0.2, 0.05), fauna.rng.randf_range(-0.12, 0.12)),
			Color.WHITE, Color.WHITE, GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)


func pousar(b: Bicho) -> void:
	var e: Est = b.dados["e"]
	var y := maxf(e.y, fauna.chao(b.pos.x, b.pos.z) + 0.25) + 0.09 * sin(b.fase * 1.3)
	# inclina-se para onde vai (em volta do meio do núcleo)
	e.deita = lerpf(e.deita, 0.5 * clampf(b.vel / passo.y, 0.0, 1.0), 0.08)
	var base := Basis(Vector3.UP, b.rumo) * Basis(Vector3.RIGHT, -e.deita)
	b.no.global_transform = Transform3D(base, Vector3(b.pos.x, y + MEIO_Y, b.pos.z) - base * Vector3(0.0, MEIO_Y, 0.0))
	if e.anel1:
		e.anel1.basis = Basis(Vector3.RIGHT, e.a1)
	if e.anel2:
		e.anel2.basis = Basis(Vector3.BACK, e.a2)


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
		q.size = Vector2(0.1, 0.1)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.3, Color(1, 1, 1, 0.75))
		var tx := GradientTexture2D.new()
		tx.gradient = g
		tx.fill = GradientTexture2D.FILL_RADIAL
		tx.fill_from = Vector2(0.5, 0.5)
		tx.fill_to = Vector2(0.5, 0.0)
		tx.width = 32
		tx.height = 32
		# (pintado por cima, não somado: somado, o brilho some contra a neve de dia)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(0.25, 0.8, 1.0)
		mat.albedo_texture = tx
		q.material = mat
		_malha_brilho = q
		_proc_brilho = ParticleProcessMaterial.new()
		_proc_brilho.gravity = Vector3(0.0, -0.3, 0.0)
		_proc_brilho.damping_min = 0.3
		_proc_brilho.damping_max = 0.6
		_proc_brilho.scale_min = 0.6
		_proc_brilho.scale_max = 1.4
		var rampa := Gradient.new()
		rampa.set_color(0, Color(1, 1, 1, 1))
		rampa.set_color(1, Color(0.5, 0.75, 1.0, 0.0))
		rampa.add_point(0.6, Color(0.8, 0.95, 1.0, 0.7))
		var rt := GradientTexture1D.new()
		rt.gradient = rampa
		_proc_brilho.color_ramp = rt
	var p := GPUParticles3D.new()
	p.amount = 110
	p.lifetime = 2.4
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
