extends EspecieFauna
## O besouro-lanterna (floresta, relatório §310): o corpo ovalado escuro com o bulbo traseiro aceso, verde-limão num
## bando e âmbar no outro. O bando mora numa árvore-tubo e anda em fila indiana pelo tronco: sobe em caracol até
## debaixo da boca, dá a volta e desce, sem parar. Com o susto (a sonda a menos de `espanta` m do pé da árvore, ou
## uma onda), os bulbos piscam todos juntos, a fila para um instante e sobe correndo pelo lado do tronco oposto ao
## susto, até sumir dentro da boca acesa da árvore (escondido). Com o sossego, saem um a um pela beira da boca e
## descem de volta para a fila.
##
## O modelo: `Corpo`, `Bulbo` (a casca de ver através), `Brilho_verde` e `Brilho_ambar` (o miolo aceso: fica um, que
## encolhe para piscar), `Pernas_A` e `Pernas_B` (os dois trios do passo de tripé). O pivô é a barriga: no tronco, o
## ponto da casca (`Tronco.pose`). O `b.alvo` guarda onde o bicho está no tronco (x: os metros do pé, y: o ângulo) e
## o `b.rumo`, o rumo dele na casca.

const Tronco := preload("res://scripts/mundo/fauna/tronco_floresta.gd")
const DENTRO := 0.35  # m depois da beira da boca: dali para dentro, some
const VAO := 0.85  # m entre um e outro na fila
const SOBE := 0.7  # a parte do passo que sobe o tronco (o resto dá a volta nele)
const PASSEIO := 0.6  # m/s
const CORRIDA := 2.8  # m/s, tronco acima, no susto
const PISCA := 3.4  # piscadas por segundo, o bando todo junto
const ARVORE_PERTO := 11.0  # m: a casa do bando tem uma árvore livre a menos disto
const PERTO := 32.0  # m da câmera: mais longe, as pernas não mexem
const Y_PERNAS := 0.06  # m: o pivô dos trios de pernas no modelo
const LONGE := 50.0  # m da câmera: mais longe, a fila anda a cada três quadros


## A fila de uma árvore.
class Fila:
	var a: Tronco.Arvore
	var bichos: Array = []
	var p := 0.0  # os metros andados pelo primeiro da fila
	var topo := 0.0  # um `p` em que a fila está no alto da volta
	var entrada := -INF  # antes deste `p`, o bicho ainda desce da boca (a volta do esconderijo)
	var s0 := 0.5  # a volta: do pé...
	var s1 := 6.0  # ... até aqui
	var volta := 0.9  # rad em volta do tronco por metro andado
	var ang0 := 0.0
	var ang_fuga := 0.0
	var relogio := 0.0
	var pisca := false  # os bulbos estão piscando
	var aceso := true
	var perto := true
	var pula := false  # este quadro não conta (longe da câmera)
	var dt := 0.0  # o tempo deste quadro da fila
	var junta := 0.0  # o tempo dos quadros pulados
	var verde := true
	var quadro := 0


var _filas := {}  # o número da árvore -> a Fila


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(6, 10)
	espalha = 1.0
	espanta = 14.0
	anima = 95.0
	desenho = 120.0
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


## Todos nascem na árvore do bando.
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
		f.s1 = minf(a.s_boca - 0.8, f.s0 + 8.5)
		f.volta = 0.7 / Tronco.raio(a, (f.s0 + f.s1) * 0.5)
		f.ang0 = fauna.rng.randf() * TAU
		f.p = fauna.rng.randf() * 30.0
		f.verde = _filas.size() % 2 == 0
		_filas[a.i] = f
	b.dados["f"] = a.i  # (o número da árvore, e não a Fila: a fila guarda o bicho, e os dois presos um no outro vazavam)
	b.dados["i"] = f.bichos.size()
	f.bichos.append(b)
	# a cor do bando: verde-limão ou âmbar
	var fora := "Brilho_ambar" if f.verde else "Brilho_verde"
	if b.partes.has(fora):
		(b.partes[fora] as Node3D).queue_free()
		b.partes.erase(fora)
	b.dados["brilho"] = b.partes.get("Brilho_verde", b.partes.get("Brilho_ambar"))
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
			if b.t > 0.4 + 0.04 * i:  # (parados um instante, piscando; depois, tronco acima)
				b.alvo.x += CORRIDA * dt
				b.alvo.y = lerp_angle(b.alvo.y, f.ang_fuga, minf(1.0, 1.6 * dt))
				b.rumo = lerp_angle(b.rumo, 0.0, minf(1.0, 8.0 * dt))
				_pernas(f, b, CORRIDA * dt)
				if b.alvo.x >= f.a.s_beira + DENTRO:
					b.estado = ESCONDIDO
					b.no.visible = false
		ESCONDIDO:
			pass
		_:
			_na_fila(f, b, f.p - i * VAO, dt)
	# o bulbo: pisca com o bando (o miolo encolhe)
	if f.pisca or b.vel < 0.5:
		var aceso := f.aceso or not f.pisca
		if aceso != (b.vel > 0.5):
			b.vel = 1.0 if aceso else 0.0
			var brilho: Node3D = b.dados["brilho"]
			if brilho:
				brilho.scale = Vector3.ONE * (1.0 if aceso else 0.22)


## O quadro da fila inteira (quem chama é o primeiro dela).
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
	f.p += PASSEIO * f.dt
	var todos_dentro := true
	var algum_foge := false
	for b: Bicho in f.bichos:
		if b.estado != ESCONDIDO:
			todos_dentro = false
		if b.estado == FOGE:
			algum_foge = true
	# piscam enquanto fogem
	f.pisca = algum_foge
	f.aceso = fmod(f.relogio * PISCA, 1.0) < 0.5
	if todos_dentro and bd.sossego > sossego and Fauna._xz(f.a.pos - s).length() > espanta + 5.0:
		# a volta: a fila sai da boca, o primeiro na frente
		f.topo = f.p + (f.a.s_beira + DENTRO - f.s1) / SOBE + 0.3
		f.entrada = f.topo
		for b: Bicho in f.bichos:
			b.estado = CALMO
			b.rumo = PI


## O lugar do bicho na volta da fila, a `q` m andados.
func _na_fila(f: Fila, b: Bicho, q: float, dt: float) -> void:
	var s_: float
	var sobe := false
	if q < f.entrada:
		s_ = f.s1 + (f.entrada - q) * SOBE
	else:
		var meia := (f.s1 - f.s0) / SOBE
		var x := fposmod(q - f.topo, 2.0 * meia)
		sobe = x >= meia
		s_ = f.s0 + (x - meia) * SOBE if sobe else f.s1 - x * SOBE
	b.alvo.x = s_
	b.alvo.y = f.ang0 + q * f.volta
	b.rumo = lerp_angle(b.rumo, PI * 0.25 if sobe else PI * 0.75, minf(1.0, 5.0 * dt))
	var some := s_ > f.a.s_beira + DENTRO
	if b.no.visible == some:
		b.no.visible = not some
	_pernas(f, b, PASSEIO * dt)


## O passo de tripé: os dois trios vão e vêm, um de cada vez no ar.
func _pernas(f: Fila, b: Bicho, andou: float) -> void:
	if not f.perto or andou <= 0.0:
		return
	b.fase += andou * 26.0
	var vai := sin(b.fase)
	var alto := maxf(0.0, cos(b.fase))
	var a: Node3D = b.partes.get("Pernas_A")
	var c: Node3D = b.partes.get("Pernas_B")
	if a and c:
		a.position = Vector3(0.0, Y_PERNAS + 0.012 * alto, 0.022 * vai)
		c.position = Vector3(0.0, Y_PERNAS + 0.012 * maxf(0.0, -cos(b.fase)), -0.022 * vai)


func pousar(b: Bicho) -> void:
	var f: Fila = _filas.get(b.dados.get("f", -1))
	if f == null or f.pula or not b.no.visible:
		return
	var xf := Tronco.pose(f.a, b.alvo.x, b.alvo.y, b.rumo)
	b.no.global_transform = xf
	b.pos.y = xf.origin.y


## O susto: piscam juntos e sobem pelo lado do tronco oposto a quem assustou.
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
