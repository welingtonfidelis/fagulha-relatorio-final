extends EspecieFauna
## O disco-esporo (floresta, relatório §318, a lista nova dele): o prato fundo de boca para baixo, rígido, com três
## bocais de lado por onde sopra e o pêndulo de equilíbrio que pende do meio. Não tem frente, cabeça, asas nem patas:
## fica sempre deitado no ar, e o pêndulo aponta para baixo. O bando mora num grupo de árvores-tubo vizinhas. Cada
## um sobe o tronco soprando, com a beira encostada na casca, rodando em volta dele num caracol; chega em cima da
## beira da boca acesa, paira um pouco, solta uma baforada (com uns esporos acesos) e plana numa espiral suave em
## volta do tronco vizinho, descendo até encostar nele; sobe de novo e repete.
##
## O susto (a sonda a menos de `espanta` m, ou uma onda): quem está alto solta-se na hora e plana para uma árvore
## mais longe, do lado oposto ao susto; quem está baixo sobe soprando forte pelo lado de trás do tronco até ter
## altura e se solta. Chegando, entra de lado na casca como uma orelha-de-pau, apaga os bocais e recolhe o pêndulo
## (escondido), até o sossego.
##
## O modelo: `Corpo` (o prato: gira em volta de Y), `Brilho` (filho dele, a luz dos bocais: apaga no disfarce) e
## `Pendulo` (o pivô no alto da vara: pende para baixo com o prato inclinado, e fica para trás nas curvas). O pivô do
## modelo é a ponta de baixo do pêndulo; a beira do prato fica `BEIRA` m acima. No tronco, o `b.alvo` guarda onde ele
## está (x: os metros do pé, y: o ângulo); no ar, o `Voo`. O `b.pos` é o meio da beira do prato.

const Tronco := preload("res://scripts/mundo/fauna/tronco_floresta.gd")
const VIZINHA := Vector2(8.0, 18.0)  # m: de quão perto a quão longe ficam as árvores do bando umas das outras
const FUGA_LONGE := 62.0  # m: até onde vai o voo do susto
const SOBE := 1.0  # m/s tronco acima
const RODA := 0.85  # m/s em volta do tronco
const SOBE_FUGA := 3.4
const PLANA := 6.5  # m/s no ar
const ALTO_SALTO := 6.5  # m acima do chão: mais baixo, não se solta (sobe primeiro)
const CAI := 0.3  # o quanto desce por metro até a árvore do pouso
const POSE_PERTO := 85.0  # m da câmera: mais longe, o prato não gira e o pêndulo não balança
const RAIO := 0.575  # m: o raio do prato
const BEIRA := 0.5  # m: a beira do prato acima do pivô do modelo
const FOLGA := 0.2  # m entre a beira e a casca (os bocais passam da beira e roçam o tronco)
const PAIRA := 0.5  # m acima da beira da boca, no alto
const ENTRA := 0.62  # do raio: o quanto entra de lado na casca, no disfarce
const PLANANDO := EXTRA  # o voo calmo (o do susto é FOGE)
const EMBAIXO := 9.0  # m: a sonda a menos disso (de lado) de um disco que plana, o bando foge
const ESPORO := Color(0.95, 0.4, 0.92)


## Um voo: a espiral em volta do tronco do pouso.
class Voo:
	var a: Tronco.Arvore  # a do pouso
	var s := 0.0  # onde encosta nela
	var ang := 0.0
	var meio := Vector3.ZERO  # o meio do tronco no pouso
	var rho0 := 0.0
	var rho1 := 0.0
	var th0 := 0.0
	var dth := 0.0  # rad em volta do tronco do pouso
	var y0 := 0.0
	var barriga := 0.0  # m: a volta mais larga (o voo de volta para a própria árvore)
	var u := 0.0
	var ang_salto := 0.0  # o ângulo, na árvore de saída, de onde ele se solta
	var fuga := false


var _grupos := {}  # o número de cada árvore do bando -> as árvores do bando
var _nascidos := {}  # o número da árvore da casa -> quantos já nasceram nela
var _perto := true
var _no_meio := false  # a sonda está no meio das árvores do bando da vez


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 3
	por_bando = Vector2i(3, 5)
	espalha = 20.0
	espanta = 16.0
	anima = 130.0
	desenho = 170.0
	sombra = []
	sossego = 8.0
	confere_solido = false


## A casa: uma árvore-tubo sem bando com uma vizinha perto (`VIZINHA`).
func casa_boa(q: Vector3) -> bool:
	return fauna.no_territorio(q.x, q.z) and _arvore(q) != null


func _arvore(q: Vector3) -> Tronco.Arvore:
	var m := Tronco.mata(fauna)
	for a in Tronco.arvores_perto(m, q, 12.0):
		if a.dono == id and a.casa == q:
			return a
		if a.dono == "" and _vizinhas(a).size() >= 1:
			return a
	return null


## As árvores sem outra espécie a até `longe` m de `a`.
func _vizinhas(a: Tronco.Arvore, longe := VIZINHA.y) -> Array[Tronco.Arvore]:
	var l: Array[Tronco.Arvore] = []
	for v in Tronco.arvores_perto(Tronco.mata(fauna), a.pos, longe):
		if v != a and (v.dono == "" or v.dono == id) and Fauna._xz(v.pos - a.pos).length() > VIZINHA.x:
			l.append(v)
	return l


## O bando se espalha pela árvore da casa e pelas vizinhas (até quatro).
func lugar_no_bando(casa: Vector3) -> Vector3:
	var a := _arvore(casa)
	if a == null:
		return casa
	if a.dono == "":
		a.dono = id
		a.casa = casa
		# (o bando fica junto: nenhuma árvore dele a mais de `VIZINHA.y` de outra. A Fauna espanta o bando quando a
		# sonda chega a `espanta` de um deles: espalhado, fugia de quem só passava ao largo)
		var novo: Array[Tronco.Arvore] = [a]
		for v in _vizinhas(a):
			if novo.size() < 4 and v.dono == "" and _junto(novo, v):
				v.dono = id
				novo.append(v)
		for v in novo:
			Tronco.tabela(v)
			_grupos[v.i] = novo
		_nascidos[a.i] = 0
	var grupo: Array = _grupos[a.i]
	var k: int = _nascidos[a.i]
	_nascidos[a.i] = k + 1
	return (grupo[k % grupo.size()] as Tronco.Arvore).pos


func _junto(grupo: Array[Tronco.Arvore], v: Tronco.Arvore) -> bool:
	for w in grupo:
		if Fauna._xz(w.pos - v.pos).length() > VIZINHA.y:
			return false
	return true


func vestir(b: Bicho) -> void:
	var perto := Tronco.arvores_perto(Tronco.mata(fauna), b.pos, 1.0)
	if perto.is_empty() or not _grupos.has(perto[0].i):
		b.no.visible = false
		return
	var a := perto[0]
	b.dados["a"] = a
	b.dados["grupo"] = _grupos[a.i]
	b.dados["voo"] = null
	b.dados["gira"] = 1.0 if fauna.rng.randf() < 0.5 else -1.0
	b.dados["cima"] = Vector3.UP  # para onde aponta o alto do prato (inclina nas curvas)
	b.dados["giro"] = fauna.rng.randf() * TAU  # o prato em volta de Y
	b.dados["dentro"] = 0.0  # 0 solto, 1 entrado na casca (o disfarce)
	b.dados["de"] = Vector3.ZERO
	b.alvo = Vector3(fauna.rng.randf_range(0.5, a.s_beira - 1.5), fauna.rng.randf() * TAU, 0.0)
	b.estado = ANDA
	if fauna.rng.randf() < 0.4:  # (uns já nascem no alto, cada um com a sua espera: o bando não voa todo junto)
		b.alvo.x = a.s_beira
		b.estado = CALMO
		b.t = fauna.rng.randf_range(1.0, 14.0)
	b.fase = fauna.rng.randf() * TAU


## O meio da beira do prato junto do tronco de `a`, a `s` m do pé e no ângulo `ang`: de lado, com a beira na casca;
## chegando à boca, sobe e fica em cima da beira dela, um pouco para fora. `dentro`: os metros que entra na casca.
func _no_tronco(a: Tronco.Arvore, s: float, ang: float, dentro := 0.0) -> Vector3:
	var k := smoothstep(a.s_beira - 0.6, a.s_beira, s)
	return Tronco.ponto(a, s, ang) + (a.bx * cos(ang) + a.bz * sin(ang)) * ((RAIO + FOLGA) * (1.0 - 0.6 * k * k) - dentro) \
		+ Vector3(0.0, PAIRA * k, 0.0)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	if not b.dados.has("a"):
		return
	if b == bd.bichos[0]:
		_perto = (fauna.camera_pos() - b.pos).length_squared() < POSE_PERTO * POSE_PERTO
		# O bando vigia de cima o meio das suas árvores: a sonda entrou ali, fogem todos (a regra da Fauna só vê quem
		# está a `espanta` de um deles, e as árvores de um bando ficam a até um voo umas das outras).
		# Quem plana (`PLANANDO`) a Fauna não espanta: aqui, foge também se a sonda passa quase embaixo dele.
		_no_meio = Fauna._xz(fauna.centro(bd) - s).length() < espanta
		if bd.sossego > 1.0:
			for q: Bicho in bd.bichos:
				if q.estado == FOGE or q.estado == ESCONDIDO:
					continue
				if _no_meio or (q.estado == PLANANDO and Fauna._xz(q.pos - s).length() < EMBAIXO):
					fauna.espantar(bd, s, "a sonda")
					break
	b.fase += dt
	var a: Tronco.Arvore = b.dados["a"]
	var voo: Voo = b.dados["voo"]
	var roda := 0.5  # rad/s: o prato em volta de Y
	var dentro := 0.0
	if voo != null:
		roda = 1.3
		var p := _no_voo(voo, voo.u)
		var corre := maxf(3.0, (_no_voo(voo, voo.u + 0.01) - p).length() * 100.0)
		voo.u += PLANA * dt / corre
		if voo.u >= 1.0:
			b.dados["a"] = voo.a
			b.alvo = Vector3(voo.s, voo.ang, 0.0)
			b.estado = ESCONDIDO if voo.fuga else ANDA
			b.dados["gira"] = signf(voo.dth)
			b.dados["voo"] = null
	else:
		match b.estado:
			ANDA:  # sobe soprando, rodando em volta do tronco
				roda = 2.6
				b.alvo.x += SOBE * dt
				b.alvo.y += RODA / (Tronco.raio(a, b.alvo.x) + RAIO) * dt * float(b.dados["gira"])
				if b.alvo.x >= a.s_beira:
					b.alvo.x = a.s_beira
					b.estado = CALMO
					b.dados["plano"] = null
					b.t = fauna.rng.randf_range(2.0, 8.0)
			CALMO:  # em cima da beira da boca: escolhe o voo, dá a volta até o lado da saída e se solta
				b.t -= dt
				var plano: Voo = b.dados.get("plano")
				if plano == null:
					plano = _plano(b, a, false, Vector3.ZERO)
					b.dados["plano"] = plano
				var falta := angle_difference(b.alvo.y, plano.ang_salto)
				b.alvo.y += clampf(falta, -0.8 * dt, 0.8 * dt)
				if b.t <= 0.0 and absf(falta) < 0.03:
					_soltar(b, plano)
			FOGE:  # baixo demais para se soltar: sobe pelo lado de trás
				roda = 6.0
				b.alvo.x += SOBE_FUGA * dt
				var de: Vector3 = b.dados["de"]
				b.alvo.y = lerp_angle(b.alvo.y, Tronco.angulo(a, Fauna._xz(a.pos - de)), minf(1.0, 2.0 * dt))
				if _no_tronco(a, b.alvo.x, b.alvo.y).y - a.pos.y > ALTO_SALTO or b.alvo.x >= a.s_beira - 0.2:
					_soltar(b, _plano(b, a, true, de))
			ESCONDIDO:
				roda = 0.0
				dentro = 1.0
				if bd.sossego > sossego and not _no_meio and Fauna._xz(b.pos - s).length() > espanta + 5.0:
					b.estado = ANDA
	# o disfarce: entra na casca, apaga os bocais e recolhe o pêndulo
	var era: float = b.dados["dentro"]
	if era != dentro:
		var agora := move_toward(era, dentro, 2.2 * dt)
		b.dados["dentro"] = agora
		var brilho: Node3D = b.partes.get("Brilho")
		if brilho:
			brilho.visible = agora < 0.5
		(b.partes["Pendulo"] as Node3D).scale = Vector3(1.0, 1.0 - 0.72 * agora, 1.0)
	if _perto and roda > 0.0:
		b.dados["giro"] = fposmod(float(b.dados["giro"]) + roda * dt * float(b.dados["gira"]), TAU)
		(b.partes["Corpo"] as Node3D).rotation.y = b.dados["giro"]


## O plano de um voo saindo de `a`: a árvore do pouso (com `fuga`, a mais longe de `de`; sem vizinha, a própria,
## numa volta larga), onde encosta nela, o lado para que a espiral gira e o ângulo de `a` de onde ele se solta.
func _plano(b: Bicho, a: Tronco.Arvore, fuga_: bool, de: Vector3) -> Voo:
	var alvo: Tronco.Arvore = null
	if fuga_:
		var longe := Fauna._xz(a.pos - de).normalized()
		var melhor := -INF
		for v in _vizinhas(a, FUGA_LONGE):
			var para := Fauna._xz(v.pos - a.pos)
			var nota := para.normalized().dot(longe) * 30.0 + minf(para.length(), 40.0) + fauna.rng.randf() * 8.0
			if nota > melhor:
				melhor = nota
				alvo = v
	else:
		var grupo: Array = b.dados["grupo"]
		var outras := grupo.filter(func(v: Tronco.Arvore) -> bool: return v != a)
		if not outras.is_empty():
			alvo = outras[fauna.rng.randi() % outras.size()]
	var voo := Voo.new()
	voo.fuga = fuga_
	var de_onde := _no_tronco(a, b.alvo.x, b.alvo.y)
	var gira: float = 1.0 if fauna.rng.randf() < 0.5 else -1.0
	if alvo == null:
		alvo = a
		voo.barriga = fauna.rng.randf_range(7.0, 11.0)
		voo.dth = gira * TAU * 1.25
	else:
		voo.dth = gira * fauna.rng.randf_range(0.8, 1.15) * TAU
	Tronco.tabela(alvo)
	voo.a = alvo
	# o pouso: mais baixo que a saída, pelo que o voo desce, e acima das raízes
	var longe_m := Fauna._xz(alvo.pos - a.pos).length() + voo.barriga * 2.0
	voo.s = clampf(de_onde.y - 2.5 - longe_m * CAI - alvo.c[0].y, 0.4, alvo.s_boca - 1.5)
	voo.meio = Tronco.meio(alvo, voo.s)
	voo.rho1 = Tronco.raio(alvo, voo.s) + RAIO + FOLGA
	voo.ang_salto = b.alvo.y
	_de_onde(voo, de_onde)
	if alvo != a:
		# o lado da espiral que bate em menos árvores (e, na fuga, que sai para fora do próprio tronco)
		var fora := Fauna._xz(de_onde - Tronco.meio(a, b.alvo.x)).normalized()
		var perto := Tronco.arvores_perto(Tronco.mata(fauna), voo.meio, voo.rho0 + 4.0)
		var melhor_g := 0.0
		var menos := INF
		for g: float in [voo.dth, -voo.dth]:
			voo.dth = g
			var bate := 0.0
			for k in range(1, 12):
				var q := _no_voo(voo, k / 12.0 * 0.9)
				for v in perto:
					if v != alvo and q.y < v.topo + 1.5 and Fauna._xz(q - v.pos).length() < 2.6 * v.esc:
						bate += 1.0
			if fuga_:
				bate -= 0.5 * Fauna._xz(_no_voo(voo, 0.03) - de_onde).normalized().dot(fora)
			if bate < menos:
				menos = bate
				melhor_g = g
		voo.dth = melhor_g
		if not fuga_:
			# sai da beira do lado do primeiro rumo do voo (o rumo depende pouco do ponto: dois passos bastam)
			for passo_ in 2:
				var rumo0 := Fauna._xz(_no_voo(voo, 0.02) - _no_voo(voo, 0.0)).normalized()
				voo.ang_salto = Tronco.angulo(a, rumo0)
				_de_onde(voo, _no_tronco(a, b.alvo.x, voo.ang_salto))
	voo.ang = Tronco.angulo(alvo, Vector3(cos(voo.th0 + voo.dth), 0.0, sin(voo.th0 + voo.dth)))
	return voo


## O começo da espiral de `voo` em `p`.
func _de_onde(voo: Voo, p: Vector3) -> void:
	var d0 := Fauna._xz(p - voo.meio)
	voo.rho0 = maxf(d0.length(), 0.5)
	voo.th0 = atan2(d0.z, d0.x)
	voo.y0 = p.y


## Solta-se do tronco pelo plano `voo`: a baforada dos bocais e uns esporos acesos que ficam caindo.
func _soltar(b: Bicho, voo: Voo) -> void:
	_de_onde(voo, b.pos)
	b.dados["voo"] = voo
	b.dados["plano"] = null
	b.estado = FOGE if voo.fuga else PLANANDO
	if _perto:
		fauna.som("fauna_disco_esporo_sopro", b.pos, -9.0, 70.0)
		EfeitosTiro._leva(fauna, b.pos, "light_01", ESPORO, true, 7, 1.6, 0.22, Vector2(0.5, 1.6), Vector3(0.0, -0.5, 0.0),
			75.0, 0.4, Vector3.DOWN)


## O ponto do voo em `u` (0 na saída, 1 no pouso): a espiral que fecha em volta do tronco do pouso, descendo.
func _no_voo(v: Voo, u: float) -> Vector3:
	var rho := lerpf(v.rho0, v.rho1, u) + v.barriga * sin(PI * u)
	var th := v.th0 + v.dth * (0.3 * u + 0.7 * u * u)
	return Vector3(v.meio.x + rho * cos(th), lerpf(v.y0, v.meio.y, u * (0.55 + 0.45 * u)), v.meio.z + rho * sin(th))


func pousar(b: Bicho) -> void:
	if not b.dados.has("a"):
		return
	var voo: Voo = b.dados["voo"]
	var p: Vector3
	var quer := Vector3.UP
	var puxa := Vector3.ZERO  # para onde o pêndulo fica para trás
	if voo == null:
		var dentro: float = b.dados["dentro"]
		if b.estado == ESCONDIDO and dentro >= 1.0 and b.dados.get("quieto", false):
			return
		b.dados["quieto"] = b.estado == ESCONDIDO and dentro >= 1.0
		p = _no_tronco(b.dados["a"], b.alvo.x, b.alvo.y, RAIO * ENTRA * dentro)
	else:
		# no ar: deitado para dentro da curva; no fim, chega ao lugar dele no tronco
		p = _no_voo(voo, voo.u)
		var para := Fauna._xz(voo.meio - p)
		var rho := maxf(para.length(), 1.0)
		quer = (Vector3.UP + para / rho * clampf(4.0 / rho, 0.06, 0.5)).normalized()
		puxa = -para / rho * clampf(3.0 / rho, 0.05, 0.3)
		if voo.u > 0.86:
			p = p.lerp(_no_tronco(voo.a, voo.s, voo.ang), smoothstep(0.86, 1.0, voo.u))
	b.pos = p
	if not _perto and voo == null:
		b.no.global_transform = Transform3D(Basis.IDENTITY, p - Vector3(0.0, BEIRA, 0.0))
		return
	var cima: Vector3 = (b.dados["cima"] as Vector3).lerp(quer, 0.06).normalized()
	b.dados["cima"] = cima
	var base := Basis(Quaternion(Vector3.UP, cima))
	b.no.global_transform = Transform3D(base, p - cima * BEIRA)
	if _perto:
		# o pêndulo pende para baixo (desfaz a inclinação do prato), balança um pouco e fica para trás nas curvas
		var pende := (Vector3.DOWN + puxa + Vector3(0.05 * sin(b.fase * 2.3), 0.0, 0.05 * sin(b.fase * 1.9 + 1.0))).normalized()
		(b.partes["Pendulo"] as Node3D).basis = base.inverse() * Basis(Quaternion(Vector3.DOWN, pende)) \
			* Basis.from_scale(Vector3(1.0, 1.0 - 0.72 * float(b.dados["dentro"]), 1.0))


## O susto: quem está alto solta-se já; quem está baixo sobe primeiro. Quem já plana, continua e se esconde ao pousar.
func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	for b: Bicho in bd.bichos:
		if not b.dados.has("a") or b.estado == FOGE or b.estado == ESCONDIDO:
			continue
		var voo: Voo = b.dados["voo"]
		b.dados["de"] = de
		if voo != null:
			voo.fuga = true
			b.estado = FOGE
			continue
		var a: Tronco.Arvore = b.dados["a"]
		b.estado = FOGE
		if _no_tronco(a, b.alvo.x, b.alvo.y).y - a.pos.y > ALTO_SALTO:
			_soltar(b, _plano(b, a, true, de))
