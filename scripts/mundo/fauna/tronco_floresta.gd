extends RefCounted
## As árvores-tubo da floresta para as criaturas que vivem nelas (relatório §310 e §318: a cúpula-faro desliza pelo
## tronco e o disco-esporo sobe em volta dele; a haste-bifurcada fica perto delas e dos fungos). O ajudante comum das
## espécies da floresta: sem `class_name`, cada espécie o carrega com `preload`.
##
## O tronco é o do `tools/flora_alta.py` (`f_arvore`): a curva de Catmull-Rom por quatro pontos, torta para um lado
## (`TORTO`, o sorteio de lá), com o raio que afina para cima, e a boca no alto: o funil de casca por fora (`FUNIL`)
## e aceso por dentro (`DENTRO`). O caminho de um bicho é a linha que sobe o tronco num ângulo `ang` em volta dele,
## passa pelo funil de fora até a beira (`s_beira`) e desce por dentro da boca até o fundo (`s_fim`): `s` são os
## metros andados por essa linha, do pé (`PE`, acima das raízes) para cima. A tabela de cada árvore (o meio e o raio
## do tronco no mundo, de `PASSO` em `PASSO` m) é feita só para as que têm bicho.

const ALTO: Array[float] = [11.6, 15.6, 19.6]  # m: a altura do tronco de arvore0, 1 e 2
const TORTO: Array[Vector2] = [Vector2(0.8147728, 1.2149627), Vector2(0.0519627, 1.4094373), Vector2(0.2477653, -0.5405704)]
const PE := 2.0  # m (na árvore sem escala): abaixo disto são as raízes
const FUNIL: Array[Vector2] = [Vector2(0.5, -0.3), Vector2(0.85, 0.45), Vector2(1.6, 1.15), Vector2(1.95, 1.38)]
const DENTRO: Array[Vector2] = [Vector2(1.78, 1.32), Vector2(1.45, 1.12), Vector2(0.72, 0.5), Vector2(0.35, 0.05)]
const PASSO := 0.25  # m entre as amostras da tabela
const CELA := 24.0  # m: a grade para achar as árvores perto de um ponto
const META := "mata_floresta"

static var _perfis := {}  # k -> [os meios (PackedVector3Array), os raios, a amostra do começo do funil, a da beira]


## Uma árvore-tubo com colisão (arvore0, 1 ou 2).
class Arvore:
	var i := 0  # o número na lista
	var k := 0  # 0, 1, 2: a altura
	var xf := Transform3D.IDENTITY
	var pos := Vector3.ZERO  # o pé
	var esc := 1.0
	var topo := 0.0  # a altura da beira da boca, no mundo
	var bx := Vector3.RIGHT  # os eixos de lado da árvore, no mundo (o ângulo 0 e o de 90 graus em volta do tronco)
	var bz := Vector3.BACK
	var dono := ""  # a espécie que mora nela ("": ninguém)
	var casa := Vector3.INF  # a casa do bando que mora nela
	# a tabela (vazia até `Tronco.tabela`)
	var n := 0
	var c := PackedVector3Array()  # o meio do tronco no mundo
	var r := PackedFloat32Array()  # o raio no mundo
	var dc := PackedVector3Array()  # a derivada do meio por metro andado
	var dr := PackedFloat32Array()
	var s_boca := 0.0  # onde o funil começa
	var s_beira := 0.0  # a beira da boca
	var s_fim := 0.0  # o fundo da boca, por dentro


## A mata de um planeta: as árvores, a grade delas e a das plantas altas (as árvores e os fungos).
class Mata:
	var arvores: Array[Arvore] = []
	var grade := {}  # Vector2i -> Array de Arvore
	var plantas := {}  # Vector2i -> PackedVector3Array


## A mata da `fauna` (feita na primeira vez).
static func mata(fauna: Fauna) -> Mata:
	if fauna.has_meta(META):
		return fauna.get_meta(META)
	var m := Mata.new()
	for k in 3:
		for d: Dictionary in fauna.pecas(["arvore%d" % k]):
			var a := Arvore.new()
			a.i = m.arvores.size()
			a.k = k
			a.xf = d["xf"]
			a.pos = d["pos"]
			a.esc = a.xf.basis.get_scale().y
			a.bx = a.xf.basis.x.normalized()
			a.bz = a.xf.basis.z.normalized()
			a.topo = (a.xf * Vector3(TORTO[k].x, ALTO[k] + FUNIL[3].y, TORTO[k].y)).y
			m.arvores.append(a)
			var cela := _cela(a.pos)
			if not m.grade.has(cela):
				m.grade[cela] = []
			(m.grade[cela] as Array).append(a)
			_planta(m, a.pos)
	for d: Dictionary in fauna.pecas(["fungo0", "fungo1"]):
		_planta(m, d["pos"])
	fauna.set_meta(META, m)
	return m


static func _cela(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELA), floori(p.z / CELA))


static func _planta(m: Mata, p: Vector3) -> void:
	var cela := _cela(p)
	var l: PackedVector3Array = m.plantas.get(cela, PackedVector3Array())
	l.append(p)
	m.plantas[cela] = l


## As árvores a menos de `raio` m de `p` (no chão), das mais perto para as mais longe.
static func arvores_perto(m: Mata, p: Vector3, raio: float) -> Array[Arvore]:
	var achadas: Array[Arvore] = []
	var c := _cela(p)
	var v := ceili(raio / CELA)
	for dz in range(-v, v + 1):
		for dx in range(-v, v + 1):
			for a: Arvore in m.grade.get(c + Vector2i(dx, dz), []):
				if Fauna._xz(a.pos - p).length_squared() < raio * raio:
					achadas.append(a)
	achadas.sort_custom(func(a: Arvore, b: Arvore) -> bool:
		return Fauna._xz(a.pos - p).length_squared() < Fauna._xz(b.pos - p).length_squared())
	return achadas


## Há uma árvore ou um fungo a menos de `raio` m de `p`?
static func planta_perto(m: Mata, p: Vector3, raio: float) -> bool:
	var c := _cela(p)
	var v := ceili(raio / CELA)
	for dz in range(-v, v + 1):
		for dx in range(-v, v + 1):
			for q: Vector3 in m.plantas.get(c + Vector2i(dx, dz), PackedVector3Array()):
				if Fauna._xz(q - p).length_squared() < raio * raio:
					return true
	return false


## O perfil da árvore `k` sem escala: os meios e os raios pela linha do bicho, do pé ao fundo da boca.
static func _perfil(k: int) -> Array:
	if _perfis.has(k):
		return _perfis[k]
	var h := ALTO[k]
	var torto := Vector3(TORTO[k].x, 0.0, TORTO[k].y)
	var p: Array[Vector3] = [Vector3(0.0, -0.5, 0.0), Vector3(0.0, h * 0.3, 0.0) + torto * 0.3,
		Vector3(0.0, h * 0.65, 0.0) + torto * 0.75, Vector3(0.0, h, 0.0) + torto]
	p.push_front(p[0] + (p[0] - p[1]))
	p.push_back(p[4] + (p[4] - p[3]))
	var cs := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 40:
		var t := i / 39.0
		var u := t * 3.0
		var j := mini(int(u), 2)
		var s := u - j
		var q := 0.5 * (2.0 * p[j + 1] + (p[j + 2] - p[j]) * s + (2.0 * p[j] - 5.0 * p[j + 1] + 4.0 * p[j + 2] - p[j + 3]) * s * s
			+ (3.0 * p[j + 1] - p[j] - 3.0 * p[j + 2] + p[j + 3]) * s * s * s)
		if q.y < PE or q.y > h - 0.4:
			continue
		cs.append(q)
		rs.append((1.05 - 0.6 * t) * (1.0 + 0.09 * sin(t * h * 2.4)) * (1.0 + 0.5 * exp(-pow((t - 0.02) / 0.07, 2.0))))
	var topo: Vector3 = p[4]
	var boca := cs.size()
	for f in FUNIL:
		cs.append(topo + Vector3(0.0, f.y, 0.0))
		rs.append(f.x)
	var beira := cs.size() - 1
	for f in DENTRO:
		cs.append(topo + Vector3(0.0, f.y, 0.0))
		rs.append(f.x)
	_perfis[k] = [cs, rs, boca, beira]
	return _perfis[k]


## Faz a tabela da árvore `a` (uma vez).
static func tabela(a: Arvore) -> void:
	if a.n > 0:
		return
	var perfil := _perfil(a.k)
	var cs: PackedVector3Array = perfil[0]
	var rs: PackedFloat32Array = perfil[1]
	# os metros andados até cada ponto do perfil, no mundo
	var soma := PackedFloat32Array([0.0])
	for i in range(1, cs.size()):
		var passo := Vector2((cs[i] - cs[i - 1]).length(), rs[i] - rs[i - 1]).length() * a.esc
		soma.append(soma[i - 1] + passo)
	a.s_boca = soma[perfil[2]]
	a.s_beira = soma[perfil[3]]
	a.s_fim = soma[soma.size() - 1]
	a.n = int(a.s_fim / PASSO) + 2
	var j := 0
	for i in a.n:
		var s := minf(i * PASSO, a.s_fim)
		while j < soma.size() - 2 and soma[j + 1] < s:
			j += 1
		var f := clampf((s - soma[j]) / maxf(0.001, soma[j + 1] - soma[j]), 0.0, 1.0)
		a.c.append(a.xf * cs[j].lerp(cs[j + 1], f))
		a.r.append(lerpf(rs[j], rs[j + 1], f) * a.esc)
	for i in a.n:
		var i0 := maxi(i - 1, 0)
		var i1 := mini(i + 1, a.n - 1)
		a.dc.append((a.c[i1] - a.c[i0]) / ((i1 - i0) * PASSO))
		a.dr.append((a.r[i1] - a.r[i0]) / ((i1 - i0) * PASSO))


## O ângulo em volta do tronco de `a` que olha na direção `dir` (do mundo).
static func angulo(a: Arvore, dir: Vector3) -> float:
	return atan2(dir.dot(a.bz), dir.dot(a.bx))


## O meio do tronco de `a` a `s` m do pé.
static func meio(a: Arvore, s: float) -> Vector3:
	var f := clampf(s / PASSO, 0.0, a.n - 1.001)
	var i := int(f)
	return a.c[i].lerp(a.c[i + 1], f - i)


## O raio do tronco de `a` a `s` m do pé.
static func raio(a: Arvore, s: float) -> float:
	var f := clampf(s / PASSO, 0.0, a.n - 1.001)
	var i := int(f)
	return lerpf(a.r[i], a.r[i + 1], f - i)


## O ponto da casca de `a` a `s` m do pé, no ângulo `ang`.
static func ponto(a: Arvore, s: float, ang: float) -> Vector3:
	var f := clampf(s / PASSO, 0.0, a.n - 1.001)
	var i := int(f)
	f -= i
	return a.c[i].lerp(a.c[i + 1], f) + (a.bx * cos(ang) + a.bz * sin(ang)) * lerpf(a.r[i], a.r[i + 1], f)


## Um bicho na casca de `a`, a `s` m do pé e no ângulo `ang`, com a barriga na casca (`folga` m acima dela) e a
## frente no rumo `rumo` (0: tronco acima; PI/2: dando a volta para o lado em que `ang` cresce; PI: tronco abaixo).
static func pose(a: Arvore, s: float, ang: float, rumo: float, folga := 0.0) -> Transform3D:
	var f := clampf(s / PASSO, 0.0, a.n - 1.001)
	var i := int(f)
	f -= i
	var co := cos(ang)
	var si := sin(ang)
	var fora := a.bx * co + a.bz * si
	var lado := a.bz * co - a.bx * si
	var sobe := (a.dc[i].lerp(a.dc[i + 1], f) + fora * lerpf(a.dr[i], a.dr[i + 1], f)).normalized()
	var nrm := sobe.cross(lado).normalized()
	lado = nrm.cross(sobe)
	var frente := sobe * cos(rumo) + lado * sin(rumo)
	return Transform3D(Basis(frente.cross(nrm), nrm, -frente),
		a.c[i].lerp(a.c[i + 1], f) + fora * lerpf(a.r[i], a.r[i + 1], f) + nrm * folga)
