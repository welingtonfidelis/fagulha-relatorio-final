extends EspecieFauna
## A cúpula-faro (floresta, relatório §318, a lista nova dele): a semiesfera achatada de casca escura que desliza
## sobre a base de geleia, com a esfera verde-ácido suspensa entre as três presas do topo. Não tem frente, cabeça nem
## patas. O bando mora numa árvore-tubo e desliza em fila indiana pelo tronco: sobe em caracol por um lado, dá meia
## volta no alto, desce em caracol pelo lado oposto e dá meia volta no pé, sem parar e sem uma cruzar com a outra (as
## duas pistas são a mesma hélice, uma a meia volta da outra). As esferas pulsam devagar, uma depois da outra, como
## uma onda que desce a fila.
##
## O susto (a sonda a menos de `espanta` m do pé da árvore, ou uma onda): a fila para e todas as esferas piscam
## juntas, no mesmo compasso (o alerta, com um tinido por piscada); depois de `ALERTA` s, deslizam depressa tronco
## acima, pelo lado oposto ao susto, ainda piscando, até sumir dentro da boca acesa da árvore (escondidas). Com o
## sossego, saem uma a uma pela beira da boca e descem de volta para a fila.
##
## O modelo: `Corpo` (a casca, as presas e o miolo apagado da esfera), `Base` (a geleia: ondula com o deslizar) e
## `Esfera` (a luz: pulsa; some para piscar). O pivô é o meio da base: no tronco, o ponto da casca (`Tronco.pose`).
## O `b.alvo` guarda onde a criatura está no tronco (x: os metros do pé, y: o ângulo) e o `b.rumo`, o rumo na casca.

const Tronco := preload("res://scripts/mundo/fauna/tronco_floresta.gd")
const DENTRO := 0.5  # m depois da beira da boca: dali para dentro, some
const VAO := 1.05  # m entre uma e outra na fila
const SOBE := 0.7  # a parte do caminho que sobe o tronco (o resto dá a volta nele)
const PASSEIO := 0.42  # m/s
const CORRIDA := 2.4  # m/s, tronco acima, no susto
const PISCA := 4.0  # piscadas por segundo, o bando todo junto (o compasso dos tinidos do som)
const ACESA := 0.6  # a parte de cada piscada em que a esfera está acesa
const ALERTA := 1.0  # s paradas, piscando, antes de fugir
const ARVORE_PERTO := 11.0  # m: a casa do bando tem uma árvore livre a menos disto
const RAIO_MIN := 0.55  # m: onde o tronco é mais fino que isto, a fila não sobe
const PERTO := 36.0  # m da câmera: mais longe, a geleia não ondula e a esfera não pulsa
const LONGE := 55.0  # m da câmera: mais longe, a fila anda a cada três quadros
const ESFERA_Y := 0.41  # m: o meio da esfera no modelo


## A fila de uma árvore.
class Fila:
	var a: Tronco.Arvore
	var bichos: Array = []
	var p := 0.0  # os metros andados pela primeira da fila
	var topo := 0.0  # um `p` em que a primeira chega ao alto da subida
	var entrada := -INF  # antes deste `p`, a criatura ainda desce da boca (a volta do esconderijo)
	var s0 := 0.5  # a volta: do pé...
	var s1 := 6.0  # ... até aqui
	var w := 1.0  # rad em volta do tronco por metro subido
	var ang0 := 0.0  # o ângulo da pista de subida no pé
	var ang1 := 0.0  # ... e no alto
	var helice := 8.0  # m de cada caracol
	var arco1 := 2.0  # m da meia volta do alto
	var arco0 := 2.5  # m da meia volta do pé
	var ang_fuga := 0.0
	var relogio := 0.0
	var pisca := false  # as esferas estão piscando
	var acesa := true
	var perto := true
	var pula := false  # este quadro não conta (longe da câmera)
	var dt := 0.0  # o tempo deste quadro da fila
	var junta := 0.0  # o tempo dos quadros pulados
	var quadro := 0


var _filas := {}  # o número da árvore -> a Fila


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(6, 9)
	espalha = 1.0
	espanta = 15.0
	anima = 95.0
	desenho = 125.0
	sombra = []
	sossego = 6.0
	confere_solido = false


## A casa: uma árvore-tubo sem bando a menos de `ARVORE_PERTO` m.
func casa_boa(q: Vector3) -> bool:
	return fauna.no_territorio(q.x, q.z) and _arvore(q) != null


func _arvore(q: Vector3) -> Tronco.Arvore:
	for a in Tronco.arvores_perto(Tronco.mata(fauna), q, ARVORE_PERTO):
		if a.dono == "" or (a.dono == id and a.casa == q):
			return a
	return null


## Todas nascem na árvore do bando.
func lugar_no_bando(casa: Vector3) -> Vector3:
	var a := _arvore(casa)
	if a == null:
		return casa
	a.dono = id
	a.casa = casa
	return Vector3(a.pos.x, a.pos.y, a.pos.z)


func vestir(b: Bicho) -> void:
	var perto := Tronco.arvores_perto(Tronco.mata(fauna), b.pos, 1.0)
	if perto.is_empty():
		b.no.visible = false
		return
	var a := perto[0]
	var f: Fila = _filas.get(a.i)
	if f == null:
		Tronco.tabela(a)
		f = Fila.new()
		f.a = a
		f.s1 = minf(a.s_boca - 0.9, f.s0 + 8.5)
		while f.s1 > f.s0 + 2.5 and Tronco.raio(a, f.s1) < RAIO_MIN:
			f.s1 -= 0.5
		f.helice = (f.s1 - f.s0) / SOBE
		f.w = sqrt(1.0 - SOBE * SOBE) / SOBE / Tronco.raio(a, (f.s0 + f.s1) * 0.5)
		f.ang0 = fauna.rng.randf() * TAU
		f.ang1 = f.ang0 + f.w * (f.s1 - f.s0)
		f.arco1 = PI * Tronco.raio(a, f.s1)
		f.arco0 = PI * Tronco.raio(a, f.s0)
		f.p = fauna.rng.randf() * 30.0
		_filas[a.i] = f
	b.dados["f"] = a.i  # (o número da árvore, e não a Fila: a fila guarda a criatura, e as duas presas uma na outra vazavam)
	b.dados["i"] = f.bichos.size()
	b.dados["acesa"] = true
	f.bichos.append(b)
	b.fase = fauna.rng.randf() * TAU
	b.rumo = PI * 0.25
	_na_fila(f, b, f.p - f.bichos.size() * VAO + VAO, 0.0)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var f: Fila = _filas.get(b.dados.get("f", -1))
	if f == null:
		return
	var i: int = b.dados["i"]
	if i == 0:
		_fila(f, bd, dt, s)
	if f.pula:
		return
	dt = f.dt
	match b.estado:
		FOGE:
			b.t += dt
			if b.t > ALERTA + 0.05 * i:  # (paradas, piscando; depois, tronco acima, em três pistas do lado de trás)
				b.alvo.x += CORRIDA * dt
				b.alvo.y = lerp_angle(b.alvo.y, f.ang_fuga + (i % 3 - 1) * 0.8, minf(1.0, 1.6 * dt))
				b.rumo = lerp_angle(b.rumo, 0.0, minf(1.0, 8.0 * dt))
				_ondular(f, b, CORRIDA * dt)
				if b.alvo.x >= f.a.s_beira + DENTRO:
					b.estado = ESCONDIDO
					b.no.visible = false
		ESCONDIDO:
			pass
		_:
			_na_fila(f, b, f.p - i * VAO, dt)
	_esfera(f, b, i)


## O quadro da fila inteira (quem chama é a primeira dela).
func _fila(f: Fila, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	f.quadro += 1
	f.junta += dt
	var d2 := (fauna.camera_pos() - f.a.pos).length_squared()
	f.perto = d2 < PERTO * PERTO
	f.pula = d2 > LONGE * LONGE and f.quadro % 3 != 0
	if f.pula:
		return
	f.dt = minf(f.junta, 0.25)
	f.junta = 0.0
	f.relogio += f.dt
	var todas_dentro := true
	var alguma_foge := false
	for b: Bicho in f.bichos:
		if b.estado != ESCONDIDO:
			todas_dentro = false
		if b.estado == FOGE:
			alguma_foge = true
	if not alguma_foge:
		f.p += PASSEIO * f.dt
	# piscam juntas enquanto fogem
	f.pisca = alguma_foge
	f.acesa = fmod(f.relogio * PISCA, 1.0) < ACESA
	if todas_dentro and bd.sossego > sossego and Fauna._xz(f.a.pos - s).length() > espanta + 5.0:
		# a volta: a fila sai da boca, a primeira na frente
		f.topo = f.p + (f.a.s_beira + DENTRO - f.s1) / SOBE + 0.3
		f.entrada = f.topo
		for b: Bicho in f.bichos:
			b.estado = CALMO
			b.rumo = PI


## O lugar da criatura na volta da fila, a `q` m andados: a meia volta do alto, o caracol que desce, a meia volta do
## pé e o caracol que sobe (as duas pistas a meia volta uma da outra: não se cruzam).
func _na_fila(f: Fila, b: Bicho, q: float, dt: float) -> void:
	var s_: float
	var ang: float
	var rumo: float
	if q < f.entrada:
		var falta := f.entrada - q
		s_ = f.s1 + falta * SOBE
		ang = f.ang1 - falta * 0.35
		rumo = PI * 0.82
	else:
		var x := fposmod(q - f.topo, 2.0 * f.helice + f.arco1 + f.arco0)
		if x < f.arco1:
			s_ = f.s1
			ang = f.ang1 + PI * x / f.arco1
			rumo = PI * 0.5
		elif x < f.arco1 + f.helice:
			var u := (x - f.arco1) / f.helice
			s_ = lerpf(f.s1, f.s0, u)
			ang = f.ang1 + PI - f.w * (f.s1 - f.s0) * u
			rumo = -PI * 0.75
		elif x < f.arco1 + f.helice + f.arco0:
			s_ = f.s0
			ang = f.ang0 + PI + PI * (x - f.arco1 - f.helice) / f.arco0
			rumo = PI * 0.5
		else:
			var u := (x - f.arco1 - f.helice - f.arco0) / f.helice
			s_ = lerpf(f.s0, f.s1, u)
			ang = f.ang0 + f.w * (f.s1 - f.s0) * u
			rumo = PI * 0.25
	b.alvo.x = s_
	b.alvo.y = ang
	b.rumo = lerp_angle(b.rumo, rumo, minf(1.0, 4.0 * dt))
	var some := s_ > f.a.s_beira + DENTRO
	if b.no.visible == some:
		b.no.visible = not some
	_ondular(f, b, PASSEIO * dt)


## A geleia ondula com o deslizar: estica e encolhe no rumo em que vai.
func _ondular(f: Fila, b: Bicho, andou: float) -> void:
	if not f.perto or andou <= 0.0:
		return
	b.fase += andou * 9.0
	var onda := sin(b.fase)
	var base: Node3D = b.partes.get("Base")
	if base:
		base.scale = Vector3(1.0 - 0.05 * onda, 1.0, 1.0 + 0.08 * onda)


## A esfera: pulsa devagar, uma depois da outra pela fila; no alerta, piscam todas juntas (some e volta maior).
func _esfera(f: Fila, b: Bicho, i: int) -> void:
	var esfera: Node3D = b.partes.get("Esfera")
	if esfera == null:
		return
	var acesa := f.acesa or not f.pisca or b.estado == ESCONDIDO
	if acesa != b.dados["acesa"]:
		b.dados["acesa"] = acesa
		esfera.visible = acesa
	if f.pisca:
		if b.dados.get("pulso", 0.0) != 1.4:
			b.dados["pulso"] = 1.4
			esfera.scale = Vector3.ONE * 1.4
	elif f.perto:
		var pulso := sin(f.relogio * 5.2 - i * 0.8)
		b.dados["pulso"] = pulso
		esfera.scale = Vector3.ONE * (1.0 + 0.16 * pulso)
		esfera.position.y = ESFERA_Y + 0.016 * sin(f.relogio * 2.6 - i * 0.8)
	elif b.dados.get("pulso", 0.0) != 0.0:
		b.dados["pulso"] = 0.0
		esfera.scale = Vector3.ONE


func pousar(b: Bicho) -> void:
	var f: Fila = _filas.get(b.dados.get("f", -1))
	if f == null or f.pula or not b.no.visible:
		return
	var xf := Tronco.pose(f.a, b.alvo.x, b.alvo.y, b.rumo)
	b.no.global_transform = xf
	b.pos.y = xf.origin.y


## O susto: piscam juntas e sobem pelo lado do tronco oposto a quem assustou.
func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	if bd.bichos.is_empty() or not (bd.bichos[0] as Bicho).dados.has("f"):
		return
	var f: Fila = _filas[(bd.bichos[0] as Bicho).dados["f"]]
	f.ang_fuga = Tronco.angulo(f.a, Fauna._xz(f.a.pos - de))
	f.relogio = 0.0  # (a primeira piscada com o primeiro tinido do som)
	for b: Bicho in bd.bichos:
		if b.estado < FOGE:
			b.estado = FOGE
			b.t = 0.0
