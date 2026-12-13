extends EspecieFauna
## O planador-folha (floresta, relatório §310): o lagarto chato de abas duras de folha e cauda de leme. O bando mora
## num grupo de árvores-tubo vizinhas. Cada um sobe o tronco até a beira da boca, no alto, espera um pouco, salta e
## plana numa espiral suave em volta do tronco vizinho, descendo até pousar nele; sobe de novo e repete.
##
## O susto (a sonda a menos de `espanta` m, ou uma onda): quem está alto salta na hora e plana para uma árvore mais
## longe, do lado oposto ao susto; quem está baixo sobe correndo pelo lado de trás do tronco até ter altura e salta.
## Pousado longe, fica chato na casca, de abas abertas como uma folha (escondido), até o sossego.
##
## O modelo: `Corpo`, `Aba_E` e `Aba_D` (giram em volta do eixo do corpo: de pé nas costas ao subir, abertas ao
## planar), `Cauda` (o leme). O pivô é a barriga (no tronco, a casca). No tronco, o `b.alvo` guarda onde ele está
## (x: os metros do pé, y: o ângulo) e o `b.rumo`, o rumo na casca; no ar, o `Voo`.

const Tronco := preload("res://scripts/mundo/fauna/tronco_floresta.gd")
const VIZINHA := Vector2(11.0, 46.0)  # m: de quão perto a quão longe fica a árvore do próximo voo
const SOBE := 1.15  # m/s tronco acima
const SOBE_FUGA := 3.4
const PLANA := 7.5  # m/s no ar
const ALTO_SALTO := 6.5  # m acima do chão: mais baixo, não salta (sobe primeiro)
const CAI := 0.3  # o quanto desce por metro até a árvore do pouso
const POSE_PERTO := 85.0  # m da câmera: mais longe, as abas e a cauda não mexem
const NA_BEIRA := 0.12  # m depois da beira da boca: em cima dela, de barriga para baixo
const PLANANDO := EXTRA  # o voo calmo (o do susto é FOGE)


## Um voo: a espiral em volta do tronco do pouso.
class Voo:
	var a: Tronco.Arvore  # a do pouso
	var s := 0.0  # onde pousa nela
	var ang := 0.0
	var meio := Vector3.ZERO  # o meio do tronco no pouso
	var rho0 := 0.0
	var rho1 := 0.0
	var th0 := 0.0
	var dth := 0.0  # rad em volta do tronco do pouso
	var y0 := 0.0
	var barriga := 0.0  # m: a volta mais larga (o voo de volta para a própria árvore)
	var u := 0.0
	var de := Transform3D.IDENTITY  # a pose do salto
	var ang_salto := 0.0  # o ângulo, na árvore do salto, de onde ele sai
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


## A casa: uma árvore-tubo sem bando com uma vizinha ao alcance de um voo.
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


## As árvores sem outro bicho a um voo de `a`.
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
		var novo: Array[Tronco.Arvore] = [a]
		for v in _vizinhas(a):
			if novo.size() < 4 and v.dono == "":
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
	b.dados["abas"] = 0.9
	b.alvo = Vector3(fauna.rng.randf_range(0.5, a.s_beira - 1.0), fauna.rng.randf() * TAU, 0.0)
	b.rumo = 0.0
	b.estado = ANDA
	b.fase = fauna.rng.randf() * TAU


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	if not b.dados.has("a"):
		return
	if b == bd.bichos[0]:
		_perto = (fauna.camera_pos() - b.pos).length_squared() < POSE_PERTO * POSE_PERTO
		# O bando vigia de cima o meio das suas árvores: a sonda entrou ali, fogem todos (a regra da Fauna só vê quem
		# está a `espanta` de um bicho, e as árvores de um bando ficam a até um voo umas das outras).
		_no_meio = Fauna._xz(fauna.centro(bd) - s).length() < espanta
		if _no_meio and bd.sossego > 1.0:
			for q: Bicho in bd.bichos:
				if q.estado < FOGE:
					fauna.espantar(bd, s, "a sonda")
					break
	b.fase += dt
	var a: Tronco.Arvore = b.dados["a"]
	var voo: Voo = b.dados["voo"]
	var abas := 0.9  # o quanto as abas ficam de pé (rad)
	if voo != null:
		abas = 0.1
		var p := _no_voo(voo, voo.u)
		var corre := maxf(3.0, (_no_voo(voo, voo.u + 0.01) - p).length() * 100.0)
		voo.u += PLANA * dt / corre
		b.pos = p
		if voo.u >= 1.0:
			b.dados["a"] = voo.a
			b.alvo = Vector3(voo.s, voo.ang, 0.0)
			b.rumo = 0.0
			b.estado = ESCONDIDO if voo.fuga else ANDA
			b.dados["voo"] = null
	else:
		match b.estado:
			ANDA:
				b.alvo.x += SOBE * dt
				b.alvo.y += 0.1 * dt * (b.dados["gira"] as float)
				abas = 0.85 + 0.1 * sin(b.fase * 11.0)
				if b.alvo.x >= a.s_beira + NA_BEIRA:
					b.alvo.x = a.s_beira + NA_BEIRA
					b.estado = CALMO
					b.dados["plano"] = null
					b.t = fauna.rng.randf_range(1.5, 6.0)
			CALMO:  # em cima da beira da boca: escolhe o voo, dá a volta até o lado do salto, abre as abas e salta
				b.t -= dt
				abas = 0.25
				var plano: Voo = b.dados.get("plano")
				if plano == null:
					plano = _plano(b, a, false, Vector3.ZERO)
					b.dados["plano"] = plano
				var falta := angle_difference(b.alvo.y, plano.ang_salto)
				b.alvo.y += clampf(falta, -0.8 * dt, 0.8 * dt)
				b.rumo = lerp_angle(b.rumo, PI if absf(falta) < 0.15 else PI * 0.5 * signf(falta), minf(1.0, 6.0 * dt))
				if b.t <= 0.0 and absf(falta) < 0.03:
					_saltar(b, a, plano)
			FOGE:  # baixo demais para saltar: sobe pelo lado de trás
				b.alvo.x += SOBE_FUGA * dt
				var de: Vector3 = b.dados["de"]
				b.alvo.y = lerp_angle(b.alvo.y, Tronco.angulo(a, Fauna._xz(a.pos - de)), minf(1.0, 2.0 * dt))
				abas = 0.6 + 0.2 * sin(b.fase * 20.0)
				var p := Tronco.ponto(a, b.alvo.x, b.alvo.y)
				if p.y - a.pos.y > ALTO_SALTO or b.alvo.x >= a.s_beira - 0.2:
					_saltar(b, a, _plano(b, a, true, de))
			ESCONDIDO:
				abas = -0.04
				if bd.sossego > sossego and not _no_meio and Fauna._xz(b.pos - s).length() > espanta + 5.0:
					b.estado = ANDA
		if b.dados["voo"] == null:
			b.pos = Tronco.meio(a, b.alvo.x)
	if _perto:
		var agora: float = lerpf(b.dados["abas"], abas, minf(1.0, 6.0 * dt))
		if voo != null:
			agora += 0.035 * sin(b.fase * 9.0)
		b.dados["abas"] = agora
		var aba_d: Node3D = b.partes["Aba_D"]
		var aba_e: Node3D = b.partes["Aba_E"]
		var cauda: Node3D = b.partes["Cauda"]
		aba_d.rotation = Vector3(0.0, 0.0, agora)
		aba_e.rotation = Vector3(0.0, 0.0, -agora)
		cauda.rotation = Vector3(0.0, 0.25 * sin(b.fase * (2.2 if voo != null else 7.0)) * (1.0 if b.estado != ESCONDIDO else 0.0), 0.0)


## O plano de um voo saindo de `a`: a árvore do pouso (com `fuga`, a mais longe de `de`; sem vizinha, a própria,
## numa volta larga), onde pousa nela, o lado para que a espiral gira e o ângulo de `a` de onde ele sai.
func _plano(b: Bicho, a: Tronco.Arvore, fuga: bool, de: Vector3) -> Voo:
	var alvo: Tronco.Arvore = null
	if fuga:
		var longe := Fauna._xz(a.pos - de).normalized()
		var melhor := -INF
		for v in _vizinhas(a, 62.0):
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
	voo.fuga = fuga
	var de_onde := Tronco.ponto(a, b.alvo.x, b.alvo.y)
	voo.y0 = de_onde.y
	var gira: float = 1.0 if fauna.rng.randf() < 0.5 else -1.0
	if alvo == null:
		alvo = a
		voo.barriga = fauna.rng.randf_range(7.0, 11.0)
		voo.dth = gira * TAU * 1.25
	else:
		voo.dth = gira * fauna.rng.randf_range(0.8, 1.15) * TAU
	Tronco.tabela(alvo)
	voo.a = alvo
	# o pouso: mais baixo que o salto, pelo que o voo desce, e acima das raízes
	var longe_m := Fauna._xz(alvo.pos - a.pos).length() + voo.barriga * 2.0
	voo.s = clampf(de_onde.y - 2.5 - longe_m * CAI - alvo.c[0].y, 0.4, alvo.s_boca - 1.5)
	voo.meio = Tronco.meio(alvo, voo.s)
	voo.rho1 = Tronco.raio(alvo, voo.s)
	voo.ang_salto = b.alvo.y
	_de_onde(voo, a, de_onde)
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
			if fuga:
				bate -= 0.5 * Fauna._xz(_no_voo(voo, 0.03) - de_onde).normalized().dot(fora)
			if bate < menos:
				menos = bate
				melhor_g = g
		voo.dth = melhor_g
		if not fuga:
			# sai da beira virada para o primeiro rumo do voo (o rumo depende pouco do ponto: dois passos bastam)
			for passo_ in 2:
				var rumo0 := Fauna._xz(_no_voo(voo, 0.02) - _no_voo(voo, 0.0)).normalized()
				voo.ang_salto = Tronco.angulo(a, rumo0)
				_de_onde(voo, a, Tronco.ponto(a, b.alvo.x, voo.ang_salto) + rumo0 * 0.3)
	voo.ang = Tronco.angulo(alvo, Vector3(cos(voo.th0 + voo.dth), 0.0, sin(voo.th0 + voo.dth)))
	return voo


## O começo da espiral de `voo` em `p`.
func _de_onde(voo: Voo, a: Tronco.Arvore, p: Vector3) -> void:
	var d0 := Fauna._xz(p - voo.meio)
	voo.rho0 = maxf(d0.length(), 0.5)
	voo.th0 = atan2(d0.z, d0.x)
	voo.y0 = p.y


## Salta de `a` pelo plano `voo`.
func _saltar(b: Bicho, a: Tronco.Arvore, voo: Voo) -> void:
	voo.de = Tronco.pose(a, b.alvo.x, b.alvo.y, b.rumo)
	b.dados["voo"] = voo
	b.dados["plano"] = null
	b.estado = FOGE if voo.fuga else PLANANDO
	if _perto:
		fauna.som("fauna_planador_folha_salto", voo.de.origin, -9.0, 70.0)


## O ponto do voo em `u` (0 no salto, 1 no pouso): a espiral que fecha em volta do tronco do pouso, descendo.
func _no_voo(v: Voo, u: float) -> Vector3:
	var rho := lerpf(v.rho0, v.rho1, u) + v.barriga * sin(PI * u)
	var th := v.th0 + v.dth * (0.3 * u + 0.7 * u * u)
	return Vector3(v.meio.x + rho * cos(th), lerpf(v.y0, v.meio.y, u * (0.55 + 0.45 * u)), v.meio.z + rho * sin(th))


func pousar(b: Bicho) -> void:
	if not b.dados.has("a"):
		return
	var voo: Voo = b.dados["voo"]
	if voo == null:
		if b.estado == ESCONDIDO and b.dados.get("quieto", false):
			return
		b.dados["quieto"] = b.estado == ESCONDIDO
		b.no.global_transform = Tronco.pose(b.dados["a"], b.alvo.x, b.alvo.y, b.rumo)
		return
	# no ar: a frente pelo rumo do voo, deitado para dentro da curva; no fim, vira para a pose do pouso
	var p := _no_voo(voo, voo.u)
	var frente := (_no_voo(voo, voo.u + 0.01) - p).normalized()
	var dentro := Fauna._xz(voo.meio - p)
	var rho := maxf(dentro.length(), 1.0)
	var cima := (Vector3.UP + dentro / rho * clampf(5.5 / rho, 0.08, 0.9)).normalized()
	var base := Basis.looking_at(frente, cima)
	var falta := (1.0 - voo.u) * rho * absf(voo.dth) * 1.2 + rho - voo.rho1  # (mais ou menos os metros até o pouso)
	if falta < 3.0:
		var pouso := Tronco.pose(voo.a, voo.s, voo.ang, 0.0)
		var w := smoothstep(3.0, 0.3, falta)
		base = Basis(base.get_rotation_quaternion().slerp(pouso.basis.get_rotation_quaternion(), w))
		p = p.lerp(pouso.origin, w * w)
	elif voo.u < 0.06:
		base = Basis(voo.de.basis.get_rotation_quaternion().slerp(base.get_rotation_quaternion(), smoothstep(0.0, 0.06, voo.u)))
	b.no.global_transform = Transform3D(base, p)


## O susto: quem está alto salta já; quem está baixo sobe primeiro. Quem já plana, continua e se esconde ao pousar.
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
		if Tronco.ponto(a, b.alvo.x, b.alvo.y).y - a.pos.y > ALTO_SALTO:
			_saltar(b, a, _plano(b, a, true, de))
