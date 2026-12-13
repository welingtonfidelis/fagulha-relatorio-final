extends EspecieFauna
## O caranguejo-cristal (relatório §310, o gelo): a carapaça hexagonal chata com três cristais azuis nas costas e
## seis patas pontudas. Mora junto das formações de cristal (os tufos do gelo): fica imóvel encostado numa delas ou
## numa pedra, de barriga no chão e as patas recolhidas debaixo do casco, fingindo ser uma pedra com cristais. De vez
## em quando um deles se levanta e troca de lugar, andando de lado. Se a sonda chega perto ou o holofote bate nele
## (de noite), o bando se levanta e corre de lado, depressa, para longe; lá, cada um se abaixa de novo (escondido:
## outra pedra na neve) e só volta para o seu canto com o sossego.
##
## Sons: `fauna_caranguejo_cristal` (o susto) e `fauna_caranguejo_cristal_senta` (o casco batendo no gelo ao se
## abaixar depois da corrida).

const CRISTAIS := ["cristal0", "cristal1", "cristal2"]
const FORMACOES := ["cristal0", "cristal1", "cristal2", "pedra0", "pedra1", "agulha"]
const PATAS := ["Pata_E1", "Pata_E2", "Pata_E3", "Pata_D1", "Pata_D2", "Pata_D3"]
const BAIXA := 0.175  # m: o quanto o casco desce para deitar no chão
const HOLOFOTE := 45.0  # m: até onde a luz da sonda o assusta

var _postos: Array[Vector3] = []  # os cantos já tomados (ao nascer)


## O que é de cada caranguejo.
class Est:
	var canto := Vector3.ZERO  # o lugar dele, junto de uma formação
	var deita := 1.0  # 0 em pé, 1 de barriga no chão com as patas recolhidas
	var quer := 1.0
	var lado := 1.0  # o lado que vai na frente na corrida (+1: o direito)
	var quieto := false
	var patas: Array[Node3D] = []
	var bases: Array[Vector3] = []  # onde cada pata nasce
	var tenta := 0


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 5)
	espalha = 7.0
	espanta = 12.0
	foge_da_onda = true
	anima = 100.0
	desenho = 150.0
	sombra = ["Corpo"]
	passo = Vector2(1.5, 7.5)
	fuga = Vector2(16.0, 24.0)
	sossego = 8.0
	rampa_max = 20.0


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
	for par: Array in [[CRISTAIS, 1.0], [["pedra0", "pedra1", "agulha"], 3.0]]:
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


## Cada um nasce encostado numa formação perto da casa (um cristal, uma pedra, uma agulha de gelo).
func lugar_no_bando(casa: Vector3) -> Vector3:
	# (o lar do bando e as formações coladas nele: tufos de cristal, pedras e agulhas de gelo)
	var c := _lar(casa)
	var meio: Vector3 = c["pos"] if not c.is_empty() else casa
	var formas := fauna.perto(fauna.pecas(FORMACOES), meio, 5.0)
	for t in 24:
		if formas.is_empty():
			break
		var f: Dictionary = formas[fauna.rng.randi() % mini(formas.size(), 4)]
		var a := fauna.rng.randf() * TAU
		var r: float = float(f["raio"]) + 0.55 + 0.3 * (t / 8)
		var q := (f["pos"] as Vector3) + Vector3(cos(a), 0.0, sin(a)) * r
		q.y = 0.0
		if not (fauna.chao_bom(q.x, q.z, rampa_max + 6.0) and fauna.livre(q)):
			continue
		var vago := true
		for o in _postos:
			if Fauna._xz(o - q).length() < 1.6:
				vago = false
				break
		if vago:
			_postos.append(q)
			return q
	return super(casa)


func vestir(b: Bicho) -> void:
	var e := Est.new()
	e.canto = b.pos
	for n: String in PATAS:
		var p: Node3D = b.partes.get(n)
		if p:
			e.patas.append(p)
			e.bases.append(p.position)
	b.dados["e"] = e
	b.t = fauna.rng.randf_range(10.0, 50.0)
	_pose(b, e)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var e: Est = b.dados["e"]
	b.fase += dt
	if b == bd.bichos[0]:
		_ver_holofote(bd, dt, s)
	var assentado := e.deita == e.quer
	if not assentado:
		e.deita = move_toward(e.deita, e.quer, dt * (5.0 if e.quer < e.deita else 3.0))
		e.quieto = false
	match b.estado:
		CALMO:
			b.vel = 0.0
			if assentado and e.deita >= 1.0:
				e.quieto = true
			b.t -= dt
			if b.t <= 0.0:  # troca de lugar: outro ponto junto de uma formação da casa (ou volta para o canto)
				var q := e.canto
				if Fauna._xz(b.pos - e.canto).length() < 1.0 and fauna.rng.randf() < 0.7:
					q = _outro_canto(bd, b)
				if Fauna._xz(q - b.pos).length() > 0.6 and fauna.passa(b.pos, q):
					e.canto = q
					b.alvo = q
					b.estado = ANDA
					e.quer = 0.0
					_escolher_lado(b, e)
				else:
					e.tenta += 1
					if e.tenta >= 3:  # (não dá para voltar: fica com este canto)
						e.canto = b.pos
						e.tenta = 0
					b.t = fauna.rng.randf_range(6.0, 14.0)
		ANDA:
			if e.deita > 0.3:
				return
			if _de_lado(b, e, passo.x, dt, 3.0) < 0.25:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(25.0, 70.0)
				e.quer = 1.0
				e.tenta = 0
		FOGE:
			if e.deita > 0.4:  # (levanta primeiro)
				return
			var falta := _de_lado(b, e, passo.y, dt, 14.0)
			if falta < 0.4:
				b.estado = ESCONDIDO
				b.vel = 0.0
				e.quer = 1.0
				if b == bd.bichos[0]:
					fauna.som("fauna_caranguejo_cristal_senta", b.pos + Vector3.UP * 0.3, -10.0, 60.0)
		ESCONDIDO:
			if assentado and e.deita >= 1.0:
				e.quieto = true
			if bd.sossego > sossego and Fauna._xz(b.pos - s).length() > espanta + 5.0 \
					and Fauna._xz(_meio(bd) - s).length() > espanta + 8.0:
				b.estado = CALMO
				b.t = fauna.rng.randf_range(1.0, 7.0)


## Outro canto junto de uma formação da casa, longe dos cantos dos outros (ou o dele mesmo, se não achar).
func _outro_canto(bd: Fauna.Bando, b: Bicho) -> Vector3:
	var n := _postos.size()
	var q := lugar_no_bando(bd.casa)
	_postos.resize(n)  # (a lista dos cantos tomados é só do nascimento)
	for o: Bicho in bd.bichos:
		if o != b and Fauna._xz(((o.dados["e"] as Est).canto) - q).length() < 1.6:
			return (b.dados["e"] as Est).canto
	return q


## Anda de lado até `b.alvo` (o corpo atravessado no caminho). Devolve o que falta.
func _de_lado(b: Bicho, e: Est, v_max: float, dt: float, acel: float) -> float:
	var d := Fauna._xz(b.alvo - b.pos)
	var dist := d.length()
	if dist < 0.02:
		return 0.0
	d /= dist
	b.vel = move_toward(b.vel, v_max * clampf(dist / 2.0, 0.3, 1.0), acel * dt)
	b.pos += d * minf(b.vel * dt, dist)
	# o lado `e.lado` do corpo aponta para onde ele vai
	var rumo := atan2(-d.z, d.x) + (0.0 if e.lado > 0.0 else PI)
	b.rumo = lerp_angle(b.rumo, rumo, minf(1.0, 10.0 * dt))
	return dist


## O lado que vai na frente: o que já está mais virado para o alvo.
func _escolher_lado(b: Bicho, e: Est) -> void:
	var d := Fauna._xz(b.alvo - b.pos)
	var direita := Basis(Vector3.UP, b.rumo).x
	e.lado = 1.0 if direita.dot(d) >= 0.0 else -1.0


func pousar(b: Bicho) -> void:
	var e: Est = b.dados["e"]
	if e.quieto:
		return
	_pose(b, e)


func _pose(b: Bicho, e: Est) -> void:
	var chao := fauna.chao(b.pos.x, b.pos.z)
	var anda := clampf(b.vel / passo.y, 0.0, 1.0)
	var sobe := 0.03 * anda * sin(b.fase * 24.0)
	b.no.global_transform = Transform3D(fauna.assentar(Basis(Vector3.UP, b.rumo), b.pos, 1.0),
		Vector3(b.pos.x, chao - BAIXA * e.deita + sobe, b.pos.z))
	# as patas: recolhidas (menores e dobradas para baixo do casco) ou no passo de lado, três de cada vez
	var esc := lerpf(1.0, 0.42, e.deita)
	var ritmo := b.fase * (9.0 + 16.0 * anda)
	for i in e.patas.size():
		var lado := -1.0 if i < 3 else 1.0
		var f := ritmo + (PI if (i % 2 == 0) == (i < 3) else 0.0)
		var ergue := lado * (0.22 * e.deita + anda * 0.3 * maxf(0.0, sin(f)))
		var abre := anda * 0.22 * cos(f) * e.lado
		e.patas[i].transform = Transform3D(Basis(Vector3.BACK, ergue + abre * lado).scaled(Vector3(esc, esc, esc)), e.bases[i])


func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b: Bicho in bd.bichos:
		var e: Est = b.dados["e"]
		b.alvo = _destino(b.pos, fauna.fugir_de(b.pos, de), fauna.rng.randf_range(fuga.x, fuga.y))
		b.estado = FOGE
		e.quer = 0.0
		e.quieto = false
		_escolher_lado(b, e)


## Onde ele para, correndo `longe` m em `dir`: chão bom que um raio alcança (sem pedir o cristal por perto, como a
## `casa_boa` pede). `p` se não há saída.
func _destino(p: Vector3, dir: Vector3, longe: float) -> Vector3:
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2]:
		for k: float in [1.0, 0.6]:
			var q := p + dir.rotated(Vector3.UP, a) * longe * k
			if fauna.chao_bom(q.x, q.z, rampa_max + 4.0) and fauna.passa(p, q):
				return Vector3(q.x, 0.0, q.z)
	return p


## De noite, o holofote da sonda batendo num deles assusta o bando (conferido umas quatro vezes por segundo).
func _ver_holofote(bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	var t: float = float(bd.dados.get("luz_t", 0.0)) - dt
	if t > 0.0:
		bd.dados["luz_t"] = t
		return
	bd.dados["luz_t"] = 0.25
	if not fauna.noite() or Fauna._xz(_meio(bd) - s).length() > HOLOFOTE + 30.0:
		return
	for b: Bicho in bd.bichos:
		if b.estado < FOGE and Fauna._xz(b.pos - s).length() < HOLOFOTE \
				and fauna.iluminado(Vector3(b.pos.x, fauna.chao(b.pos.x, b.pos.z) + 0.3, b.pos.z)):
			fauna.espantar(bd, s, "o holofote")
			return
