class_name Fauna
extends Node3D
## A fauna do planeta (relatório §273–§274; o caminho B da folha `tools/rascunhos_fauna.py`): bandos pequenos e
## ariscos de um bicho por bioma, perto dos lugares de estudo. O jeito de fugir avisa quem joga, sem nada na tela:
## - abrem caminho quando a sonda chega a `ESPANTA_SONDA` m (o bando todo foge dela);
## - quando uma onda nasce (`onda`, chamada pelo `ModoSonda`), os bandos perto dela ou do estudo fogem para longe de
##   onde ela nasceu, primeiro os mais perto dela: o barulho e a poeira mostram de que lado ela vem;
## - perto de ninho vivo não há bicho; com o ninho caído, um bando chega `VOLTA` s depois.
## Cada espécie foge do seu jeito: o aro (deserto) levanta e rola, a lente (gelo) recolhe as patas e desliza de
## barriga, o novelo (floresta) fecha os fios num caroço e cai, a boia (alagado) recolhe os olhos e afunda.
## Os modelos: `assets/fauna/<bicho>.glb` (tools/fauna_blender.py); os sons: `fauna_<bicho>` (tools/sons_fauna.py).
## Só os bandos a menos de `ANIMA` m da câmera se mexem; os outros ficam parados e somem pela distância de desenho.
## A sonda não fere os bichos, e eles não fecham o chão para ninguém. Eles desviam do que é sólido (as árvores e as
## pedras grandes, os lugares, os ninhos e os prédios): cada destino novo só vale se um raio da física chega até ele
## sem bater (`_passa`).

const BICHO := {"deserto": "aro", "gelo": "lente", "floresta": "novelo", "alagado": "boia"}
const BANDOS := 6
const POR_BANDO := Vector2i(5, 8)
const ESPALHA := 4.5  # m: o raio do bando em volta da casa
const DO_LUGAR := Vector2(22.0, 55.0)  # m: a casa de cada bando fica assim de longe de um lugar de estudo
const LONGE_BASE := 80.0
const LONGE_NINHO := 80.0
const ENTRE_BANDOS := 35.0
const RAMPA_MAX := 22.0  # graus: os de terra não moram em encosta
const ESPANTA_SONDA := 15.0
const ESPANTA_ONDA := 65.0  # m: fogem os bandos a menos disto de onde a onda nasce ou do lugar sob estudo
const ONDA_ATRASO := 12.0  # m/s: o susto anda do lado da onda para o outro
const FUGA := Vector2(16.0, 26.0)  # m que cada um corre
const SOSSEGO := 6.0  # s sem susto até o novelo e a boia se abrirem de novo
const VOLTA := 120.0  # s depois de o ninho cair, chega um bando
const ANIMA := 120.0  # m da câmera
const DESENHO := 140.0  # m: a distância de desenho
## Por bicho: a velocidade calma e a da fuga (m/s); o novelo e a boia se escondem no lugar.
const PASSO := {"aro": Vector2(1.6, 7.5), "lente": Vector2(0.9, 6.5), "novelo": Vector2(0.6, 0.0),
	"boia": Vector2(0.4, 1.5)}
const ARO_ALTO := 0.56  # m: o meio do aro de pé
const ARO_RAIO := 0.62  # m: o raio de rolar (com os espinhos)
const NOVELO_ALTO := 0.95
const SOMBRA := ["Corpo", "Miolo"]  # as partes que fazem sombra
var desvios := 0  # destinos recusados porque havia algo sólido no caminho (bot)
const SOLIDO := 1 | 2  # as camadas que eles não atravessam: o terreno e o que é sólido (1), as árvores (2)
const RAIO_ALTO := 0.7  # m acima do chão: a altura dos raios

enum {CALMO, ANDA, FOGE, ESCONDIDO}


class Bicho:
	var no: Node3D
	var partes := {}
	var pos := Vector3.ZERO  # no chão (ou na água)
	var rumo := 0.0
	var alvo := Vector3.ZERO
	var vel := 0.0
	var estado := CALMO
	var t := 0.0
	var fase := 0.0
	var giro := 0.0  # o aro: o ângulo de rolar
	var deitado := 1.0  # o aro: 1 deitado, 0 de pé; a lente: 1 com as patas recolhidas
	var fecha := 0.0  # o novelo e a boia: 1 fechado, afundado


class Bando:
	var casa := Vector3.ZERO
	var bichos: Array[Bicho] = []
	var sossego := 99.0  # s desde o último susto
	var susto_em := -1.0  # s até o susto da onda chegar
	var susto_de := Vector3.ZERO
	var ninho := -1  # o ninho caído que o trouxe


var mundo: Mundo
var ninhos: Ninhos
var lugares: Array = []
var cam: Camera3D
var onde := func() -> Vector3: return Vector3.ZERO  # a sonda
var bicho := ""  # a espécie do planeta
var bandos: Array[Bando] = []
var sustos := 0  # quantas vezes um bando fugiu (bot)
var tempo_us := 0  # o custo do último quadro (bot)
var _cena: PackedScene
var _rng := RandomNumberGenerator.new()
var _voltas: Array = []  # [s que faltam, k do ninho]


func montar(m: Mundo, ns: Ninhos, ls: Array, camera: Camera3D, sonda: Callable) -> void:
	mundo = m
	ninhos = ns
	lugares = ls
	cam = camera
	onde = sonda
	bicho = String(BICHO.get(m.bioma, ""))
	var arq := "res://assets/fauna/%s.glb" % bicho
	if bicho == "" or not ResourceLoader.exists(arq):
		return
	_cena = load(arq)
	_rng.seed = m.semente * 31 + 7
	var t0 := Time.get_ticks_msec()
	# as casas perto dos lugares, dos mais perto da base para os mais longe
	var ordem := ls.duplicate()
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _xz(a["pos"]).length() < _xz(b["pos"]).length())
	for l in ordem:
		if bandos.size() >= BANDOS:
			break
		var c := _casa_perto(l["pos"], DO_LUGAR)
		if c != Vector3.INF:
			_novo_bando(c)
	# a boia sem água perto dos lugares: em qualquer lago do território
	for i in 60:
		if bandos.size() * 2 >= BANDOS:
			break
		var c := _casa_perto(Vector3.ZERO, Vector2(LONGE_BASE, 330.0))
		if c != Vector3.INF:
			_novo_bando(c)
	if ns:
		ns.caiu.connect(_ao_cair_ninho)
	print("FAUNA: %s, %d bandos, %d bichos, em %d ms" % [bicho, bandos.size(), contar(), Time.get_ticks_msec() - t0])


func contar() -> int:
	var n := 0
	for bd in bandos:
		n += bd.bichos.size()
	return n


## Uma onda nasceu em `de`, indo para o lugar `estudo`: os bandos perto de um ou do outro fogem de `de`, primeiro os
## mais perto dela.
func onda(de: Vector3, estudo: Vector3) -> void:
	for bd in bandos:
		var c := _centro(bd)
		var d_de := _xz(c - de).length()
		if d_de > ESPANTA_ONDA and _xz(c - estudo).length() > ESPANTA_ONDA:
			continue
		if bd.susto_em < 0.0:
			bd.susto_em = maxf(0.0, (d_de - 20.0) / ONDA_ATRASO)
			bd.susto_de = de


## O ninho `k` caiu: um bando chega perto dele depois de `VOLTA` s.
func _ao_cair_ninho(k: int) -> void:
	_voltas.append([VOLTA, k])


func _process(delta: float) -> void:
	if bandos.is_empty() and _voltas.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	for v in _voltas:
		v[0] -= delta
		if v[0] <= 0.0:
			_chegar_ao_ninho(int(v[1]))
	_voltas = _voltas.filter(func(v: Array) -> bool: return v[0] > 0.0)
	var s: Vector3 = onde.call()
	var c := cam.global_position if is_instance_valid(cam) else s
	for bd in bandos:
		var perto := _xz(_centro(bd) - c).length() < ANIMA
		if bd.susto_em >= 0.0:
			bd.susto_em -= delta
			if bd.susto_em < 0.0 and perto:  # (longe de quem olha, o susto se perde)
				_espantar(bd, bd.susto_de, "a onda")
		if not perto:
			continue
		bd.sossego += delta
		for b in bd.bichos:
			if b.estado < FOGE and _xz(b.pos - s).length() < ESPANTA_SONDA:
				_espantar(bd, s, "a sonda")
				break
		for b in bd.bichos:
			_mover(b, bd, delta, s)
			_pousar(b)
	tempo_us = Time.get_ticks_usec() - t0


# ---------------------------------------------------------------- o susto

func _espantar(bd: Bando, de: Vector3, porque: String) -> void:
	sustos += 1
	bd.sossego = 0.0
	bd.susto_em = -1.0
	for b in bd.bichos:
		var dir := _xz(b.pos - de)
		if dir.length() < 0.1:
			dir = Vector3(cos(_rng.randf() * TAU), 0.0, sin(_rng.randf() * TAU))
		dir = dir.normalized().rotated(Vector3.UP, _rng.randf_range(-0.35, 0.35))
		var longe := _rng.randf_range(FUGA.x, FUGA.y) * (0.4 if bicho == "boia" else 1.0)
		b.alvo = _destino(b.pos, dir, longe)
		b.estado = ESCONDIDO if bicho in ["novelo", "boia"] else FOGE
		b.t = 0.0
	var c := _centro(bd)
	Som.toque3d(self, "fauna_" + bicho, c + Vector3.UP * 0.5, -6.0, 10.0, 110.0)
	if bicho in ["aro", "lente"]:
		for i in mini(3, bd.bichos.size()):
			EfeitosTiro.fumaca_boca(self, bd.bichos[i].pos + Vector3.UP * 0.1, Vector3.UP, 0.9)
	print("FAUNA: um bando de %s fugiu de %s (%d bichos, a %d m da base)" % [bicho, porque, bd.bichos.size(),
		roundi(_xz(c).length())])


## Onde o bicho em `p` para, correndo `longe` m em `dir`: o rumo mais perto dele que dá em chão bom.
func _destino(p: Vector3, dir: Vector3, longe: float) -> Vector3:
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2]:
		for k: float in [1.0, 0.6]:
			var q := p + dir.rotated(Vector3.UP, a) * longe * k
			if _chao_bom(q.x, q.z, 30.0) and _passa(p, q):
				return Vector3(q.x, 0.0, q.z)
	return p


# ---------------------------------------------------------------- o andar

func _mover(b: Bicho, bd: Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var passo: Vector2 = PASSO[bicho]
	match b.estado:
		CALMO:
			b.vel = move_toward(b.vel, 0.0, 3.0 * dt)
			b.giro += 0.15 * dt * b.deitado  # (o aro deitado gira devagar)
			b.t -= dt
			if b.t <= 0.0:
				b.alvo = _perto_da_casa(bd, b.pos)
				b.estado = ANDA
		ANDA:
			_ir(b, passo.x, dt)
			if _xz(b.alvo - b.pos).length() < 0.3:
				b.estado = CALMO
				b.t = _rng.randf_range(5.0, 14.0)
		FOGE:
			var falta := _xz(b.alvo - b.pos).length()
			_ir(b, passo.y * clampf(falta / 6.0, 0.35, 1.0), dt, 8.0)
			if falta < 0.4:
				b.estado = CALMO
				b.t = _rng.randf_range(4.0, 9.0)
		ESCONDIDO:
			if passo.y > 0.0:  # a boia anda embaixo d'água, para longe
				_ir(b, passo.y, dt)
			if bd.sossego > SOSSEGO and _xz(b.pos - s).length() > ESPANTA_SONDA + 5.0:
				b.estado = CALMO
				b.t = _rng.randf_range(3.0, 8.0)
	# as poses: o aro de pé para andar, a lente com as patas recolhidas na fuga, o novelo e a boia fechados
	match bicho:
		"aro":
			var de_pe := b.estado in [ANDA, FOGE]
			b.deitado = move_toward(b.deitado, 0.0 if de_pe else 1.0, (6.0 if b.estado == FOGE else 2.0) * dt)
		"lente":
			b.deitado = move_toward(b.deitado, 1.0 if b.estado == FOGE else 0.0, 5.0 * dt)
		_:
			b.fecha = move_toward(b.fecha, 1.0 if b.estado == ESCONDIDO else 0.0,
				(3.5 if b.estado == ESCONDIDO else 1.2) * dt)


func _ir(b: Bicho, v_max: float, dt: float, acel := 3.0) -> void:
	var d := _xz(b.alvo - b.pos)
	var dist := d.length()
	if dist < 0.01:
		return
	var v := v_max
	if bicho == "aro":
		v *= 1.0 - b.deitado  # (o aro levanta antes de rolar)
	b.vel = move_toward(b.vel, v, acel * dt)
	var anda := minf(b.vel * dt, dist)
	b.pos += d / dist * anda
	b.rumo = lerp_angle(b.rumo, atan2(-d.x, -d.z), minf(1.0, 6.0 * dt))
	b.giro -= anda / ARO_RAIO


func _pousar(b: Bicho) -> void:
	var chao := TerrenoTeste.altura_rapida(b.pos.x, b.pos.z)
	var yaw := Basis(Vector3.UP, b.rumo)
	match bicho:
		"aro":
			var alto := lerpf(ARO_ALTO, 0.1, b.deitado)
			b.no.global_transform = Transform3D(_assentar(yaw, b.pos, b.deitado)
				* Basis(Vector3.BACK, b.deitado * PI * 0.5) * Basis(Vector3.RIGHT, b.giro),
				Vector3(b.pos.x, chao + alto, b.pos.z))
		"lente":
			b.no.global_transform = Transform3D(_assentar(yaw, b.pos, 1.0), Vector3(b.pos.x, chao, b.pos.z))
			var rema := 0.0 if b.estado != ANDA else sin(b.fase * 5.0)
			for nome: String in ["FE", "FD", "TE", "TD"]:
				var p: Node3D = b.partes.get("Pata_" + nome)
				if p == null:
					continue
				var lado := 1.0 if nome.ends_with("D") else -1.0
				var par := 1.0 if nome in ["FE", "TD"] else -1.0
				# recolhida: a pata sobe um pouco e deita para trás, como um trenó; andando, rema
				p.basis = Basis(Vector3.UP, -lado * b.deitado * 0.9) * Basis(Vector3.BACK, lado * b.deitado * 0.3) \
					* Basis(Vector3.UP, rema * par * 0.4 + sin(b.fase * 1.3 + par) * 0.05)
		"novelo":
			var alto := lerpf(NOVELO_ALTO + 0.07 * sin(b.fase * 1.7), 0.16, b.fecha)
			b.no.global_transform = Transform3D(yaw, Vector3(b.pos.x, chao + alto, b.pos.z))
			var fios: Node3D = b.partes.get("Fios")
			if fios:
				fios.basis = Basis(Vector3.UP, b.fase * 0.35) * Basis(Vector3.RIGHT, 0.25 * sin(b.fase * 0.6)) \
					* Basis.from_scale(Vector3.ONE * lerpf(1.0, 0.3, b.fecha))
			var caroco: Node3D = b.partes.get("Caroco")
			if caroco:
				caroco.visible = b.fecha > 0.05
				caroco.scale = Vector3.ONE * maxf(0.05, b.fecha)
		"boia":
			var agua := mundo.agua_nivel if mundo.agua_nivel > -INF else chao
			var alto := lerpf(0.03 * sin(b.fase * 1.4), -0.95, b.fecha)
			b.no.global_transform = Transform3D(yaw * Basis(Vector3.RIGHT, 0.04 * sin(b.fase * 1.1)),
				Vector3(b.pos.x, agua + alto, b.pos.z))
			for i in 3:
				var o: Node3D = b.partes.get("Olho_%d" % (i + 1))
				if o:
					o.basis = Basis(Vector3.RIGHT, 0.18 * sin(b.fase * 1.3 + i * 2.1)) \
						* Basis.from_scale(Vector3(1.0, lerpf(1.0, 0.15, b.fecha), 1.0))


## A base do bicho inclinada pelo chão em `p` (`quanto`: 0 reto, 1 colado no chão).
func _assentar(yaw: Basis, p: Vector3, quanto: float) -> Basis:
	if quanto < 0.01:
		return yaw
	var n := _normal(p.x, p.z)
	return Basis(Quaternion(Vector3.UP, Vector3.UP.slerp(n, quanto).normalized())) * yaw


# ---------------------------------------------------------------- os bandos

func _novo_bando(casa: Vector3, ninho := -1) -> Bando:
	var bd := Bando.new()
	bd.casa = casa
	bd.ninho = ninho
	var n := _rng.randi_range(POR_BANDO.x, POR_BANDO.y)
	for i in n:
		var b := Bicho.new()
		b.pos = casa
		for t in 8:
			var q := casa + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)) * ESPALHA
			if _chao_bom(q.x, q.z) and _livre(q):
				b.pos = Vector3(q.x, 0.0, q.z)
				break
		b.rumo = _rng.randf() * TAU
		b.t = _rng.randf_range(1.0, 10.0)
		b.fase = _rng.randf() * 10.0
		b.giro = _rng.randf() * TAU
		b.no = _cena.instantiate() as Node3D
		add_child(b.no)
		_vestir(b)
		bd.bichos.append(b)
		_pousar(b)
	bandos.append(bd)
	return bd


func _vestir(b: Bicho) -> void:
	for f in b.no.find_children("*", "", true, false):
		if f is Node3D:
			b.partes[String(f.name)] = f
		if f is MeshInstance3D:
			var mi := f as MeshInstance3D
			if not mi.mesh.has_meta("vestida"):
				for s in mi.mesh.get_surface_count():
					var mat := mi.mesh.surface_get_material(s)
					var nome_m: String = mat.resource_name if mat != null else mi.mesh.surface_get_name(s)
					mi.mesh.surface_set_material(s, LugaresVisual._material_bioma(nome_m, mat as BaseMaterial3D))
				mi.mesh.set_meta("vestida", true)
			mi.visibility_range_end = DESENHO
			mi.visibility_range_end_margin = 10.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if String(mi.name) in SOMBRA \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var caroco: Node3D = b.partes.get("Caroco")
	if caroco:
		caroco.visible = false


func _perto_da_casa(bd: Bando, de: Vector3) -> Vector3:
	for t in 6:
		var q := bd.casa + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)) * ESPALHA
		if _chao_bom(q.x, q.z) and _passa(de, q):
			return Vector3(q.x, 0.0, q.z)
	# (a casa atrás de um sólido: fica onde está até o próximo sorteio)
	return de


## Um bando chega perto do ninho `k` caído.
func _chegar_ao_ninho(k: int) -> void:
	if ninhos == null or k < 0 or k >= ninhos.lista.size() or _cena == null:
		return
	var c := _casa_perto(ninhos.lista[k]["pos"], Vector2(35.0, 60.0), true)
	if c == Vector3.INF:
		print("FAUNA: o ninho %d caiu, mas não há chão bom perto para um bando" % k)
		return
	var bd := _novo_bando(c, k)
	print("FAUNA: um bando de %s chegou perto do ninho %d caído (%d bichos)" % [bicho, k, bd.bichos.size()])


## Uma casa a `faixa` m de `p`, ou INF.
func _casa_perto(p: Vector3, faixa: Vector2, perto_de_ninho := false) -> Vector3:
	for t in 28:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(faixa.x, faixa.y)
		var q := Vector3(p.x + cos(a) * r, 0.0, p.z + sin(a) * r)
		if _xz(q).length() < LONGE_BASE or not _chao_bom(q.x, q.z) or not _livre(q):
			continue
		var livre := true
		for l in lugares:
			if _xz((l["pos"] as Vector3) - q).length() < 15.0:
				livre = false
				break
		for bd in bandos:
			if _xz(bd.casa - q).length() < ENTRE_BANDOS:
				livre = false
				break
		if livre and (perto_de_ninho or _longe_dos_ninhos(q)):
			return q
	return Vector3.INF


func _longe_dos_ninhos(q: Vector3) -> bool:
	if ninhos == null:
		return true
	for n in ninhos.lista:
		if not n["morto"] and _xz((n["pos"] as Vector3) - q).length() < LONGE_NINHO:
			return false
	return true


## O chão serve ao bicho do planeta: dentro do território, longe da base, na água (a boia) ou fora dela e sem
## encosta (os outros). `rampa`: a encosta máxima.
func _chao_bom(x: float, z: float, rampa := RAMPA_MAX) -> bool:
	var r := Vector2(x, z).length()
	if r < LONGE_BASE * 0.75 or r > mundo.raio_serra(x, z) - 20.0:
		return false
	var agua := mundo.agua(x, z)
	if bicho == "boia":
		return agua > -INF and agua - TerrenoTeste.altura_rapida(x, z) > 0.3
	if agua > -INF:
		return false
	var n := _normal(x, z)
	return rad_to_deg(acos(clampf(n.y, -1.0, 1.0))) < rampa


## Nada sólido em pé em `q` (o raio desce de 3 m até perto do chão).
func _livre(q: Vector3) -> bool:
	var y := _base_y(q)
	return _raio(Vector3(q.x, y + 3.0, q.z), Vector3(q.x, y + 0.3, q.z))


## O bicho em `a` chega a `b` andando reto sem bater em nada sólido.
func _passa(a: Vector3, b: Vector3) -> bool:
	if _raio(Vector3(a.x, _base_y(a) + RAIO_ALTO, a.z), Vector3(b.x, _base_y(b) + RAIO_ALTO, b.z)) and _livre(b):
		return true
	desvios += 1
	return false


func _raio(de: Vector3, ate: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(de, ate, SOLIDO)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return true
	# o terreno está na mesma camada dos sólidos: um raio que bate no próprio chão (uma lombada no caminho) não é
	# um obstáculo; a rampa do destino já foi vista em `_chao_bom`
	var h: Vector3 = r["position"]
	return h.y < TerrenoTeste.altura_rapida(h.x, h.z) + 0.35


## A altura de onde o bicho anda: o chão, ou a água da boia.
func _base_y(q: Vector3) -> float:
	if bicho == "boia" and mundo.agua_nivel > -INF:
		return mundo.agua_nivel
	return TerrenoTeste.altura_rapida(q.x, q.z)


## Quantos bichos estão dentro de algo sólido agora (bot).
func presos() -> int:
	var n := 0
	for bd in bandos:
		for b in bd.bichos:
			if not _livre(b.pos):
				n += 1
				var y := _base_y(b.pos)
				var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
					Vector3(b.pos.x, y + 3.0, b.pos.z), Vector3(b.pos.x, y + 0.3, b.pos.z), SOLIDO))
				var o: Object = r.get("collider")
				print("FAUNA: um %s dentro de %s (%s) em %s, %.1f m acima do chão, estado %d" % [bicho,
					o.name if o is Node else str(o), (o.get_parent().name if o is Node and o.get_parent() else "-"),
					b.pos.round(), (r["position"] as Vector3).y - y, b.estado])
	return n


func _normal(x: float, z: float) -> Vector3:
	var dx := TerrenoTeste.altura_rapida(x + 1.0, z) - TerrenoTeste.altura_rapida(x - 1.0, z)
	var dz := TerrenoTeste.altura_rapida(x, z + 1.0) - TerrenoTeste.altura_rapida(x, z - 1.0)
	return Vector3(-dx, 2.0, -dz).normalized()


func _centro(bd: Bando) -> Vector3:
	var c := Vector3.ZERO
	for b in bd.bichos:
		c += b.pos
	return c / maxf(1.0, bd.bichos.size())


static func _xz(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
