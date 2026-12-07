class_name Soldado
extends Node3D
## Um robô da tropa (doc §41). O corpo é um `TropaPatas` (o chassi de quatro patas com a carga, doc §135); quem diz para onde ir é a `Tropa`
## (o `posto` na roda da ordem e o `centro`, o ponto da ordem). Ele se vira sozinho, sem controle miúdo:
## - anda até o posto pelo caminho da grade (passa pelos portões, desvia de muro e prédio);
## - luta com o que entrar no alcance, se não estiver a mais de `TROPA_COLEIRA` do centro da ordem; para para atirar;
## - o chama chega perto do alvo; o antiaéreo só olha para os voadores; o reparador solda o prédio ou o robô ferido;
## - voltando à base (`recuando`), não para para lutar até chegar.
## No enxame ele é presa, como o coletor: `presa_ativa`, `raio_presa` e `levar_mordida`.

signal morreu(s: Soldado)

const COR_TIRO := Color(1.0, 0.78, 0.35)
const COR_CANHAO := Color(1.0, 0.45, 0.18)
const PENSA := 0.15  # s entre uma olhada em volta e outra
const VOADOR := 1.8  # m acima do chão: daí para cima o inseto conta como voador
const AFASTA := 1.45  # m: mais perto que isso de um vizinho, ele se afasta (as patas abertas têm uns 1,5 m)

var tipo := "atirador"
var ficha: Dictionary
var vida := -1.0  # (-1: cheia, ao nascer; o save põe a que tinha)
var vida_max := 50.0
var presa_ativa := true
var raio_presa := 0.45
var base: Base
var posto := Vector3.ZERO  # o lugar dele na roda da ordem
var centro := Vector3.ZERO  # o ponto da ordem (a coleira conta daqui)
## O posto de guarda dele, marcado na visão do drone (doc §114): fica ali, fora da roda da ordem da tropa, e luta
## com o que chegar perto dali. INF: segue a ordem da tropa.
var guarda := Vector3.INF
var recuando := false
var morto := false
var visual: TropaPatas
var alvo := Vector3.INF
var ferido: Node = null  # o reparador: o prédio ou o robô que ele está soldando
# testes
var tiros := 0
var mortos := 0
var soldou := 0.0
var curou := 0.0
var andou := 0.0
var metal_pago := 0

var _destino := Vector3.ZERO
var _caminho := PackedVector3Array()
var _passo := 0
var _caminho_para := Vector3.INF
var _caminho_t := 0.0
var _pensar_t := 0.0
var _espera := 0.0
var _sem_mordida := 99.0
var _morto_t := 0.0
var _vel := Vector3.ZERO
var _rumo := 0.0
var _fogo: CPUParticles3D
var _fogo_t := 0.0
var _faisca: CPUParticles3D
var _som_t := 0.0
var _metal_resto := 0.0
var _vizinhos: Array = []  # [posição] dos outros da tropa e do robô, que a Tropa passa: ele se afasta um pouco


func _init(t := "atirador") -> void:
	tipo = t
	name = "%s_%d" % [t, randi() % 100000]


func _ready() -> void:
	ficha = Num.TROPA[tipo]
	vida_max = float(ficha["vida"])
	vida = vida_max if vida <= 0.0 else minf(vida, vida_max)
	raio_presa = float(ficha["raio"])
	visual = TropaPatas.new(tipo)
	add_child(visual)
	_destino = global_position
	_pensar_t = randf() * PENSA


func nome() -> String:
	return String(TropaVisual.NOMES[tipo])


func levar_mordida(dano: float) -> void:
	if morto:
		return
	vida -= dano * float(ficha.get("mordida", 1.0))
	_sem_mordida = 0.0
	if vida <= 0.0:
		_morrer()


## O reparador cura a tropa de graça.
func curar(quanto: float) -> void:
	if morto:
		return
	vida = minf(vida_max, vida + quanto)


func ferido_demais() -> bool:
	return not morto and vida < vida_max * 0.7


func _process(delta: float) -> void:
	if morto:
		_morto_t += delta
		if _morto_t > Num.TROPA_SOME * 0.6:
			visual.position.y -= delta * 0.12  # afunda devagar
		if _morto_t > Num.TROPA_SOME:
			queue_free()
		return
	if base == null:
		return
	if not visual.piso.is_valid():
		visual.piso = base.altura_piso  # os pés pisam no piso dos portões, como ele
	_sem_mordida += delta
	if _sem_mordida > Num.TROPA_SARA_ESPERA:
		vida = minf(vida_max, vida + Num.TROPA_SARA * delta)
	_espera -= delta
	_caminho_t -= delta
	_pensar_t -= delta
	if _pensar_t <= 0.0:
		_pensar_t = PENSA * randf_range(0.9, 1.2)
		_pensar()
	var parado := _mover(delta)
	_agir(delta, parado)
	visual.vel = _vel
	visual.rumo = _rumo
	visual.mirando = alvo.is_finite() and tipo != "reparador" or (tipo == "reparador" and ferido != null and parado)


# ---------------------------------------------------------------- pensar: o alvo e para onde ir

func _pensar() -> void:
	alvo = Vector3.INF
	ferido = null
	var aqui := Vector2(global_position.x, global_position.z)
	var no_posto := aqui.distance_to(Vector2(posto.x, posto.z)) < 2.0
	if recuando and no_posto:
		recuando = false
	_destino = posto
	if recuando:
		return
	var coleira := Num.TROPA_COLEIRA
	var tropa := get_parent() as Tropa
	if tipo == "reparador" and tropa and tropa.mutirao:
		# o mutirão depois da horda (doc §51): o prédio ferido mais perto, na base inteira
		ferido = _ferido_na_base()
		if ferido:
			_destino = _perto_do_ferido(ferido)
		return
	var longe_da_ordem := aqui.distance_to(Vector2(centro.x, centro.z))
	if longe_da_ordem > coleira + 2.0:
		return  # longe demais da ordem: primeiro volta para perto
	var sim: Object = base.sim
	if sim == null:
		return
	var alcance := float(ficha["alcance"])
	var olho := global_position + Vector3(0, visual.altura * 0.75, 0)
	match tipo:
		"reparador":
			ferido = _achar_ferido(coleira)
			if ferido:
				_destino = _perto_do_ferido(ferido)
			return
		"antiaereo":
			alvo = _voador_perto(olho, alcance)
		"chama":
			alvo = sim.mais_perto(olho, alcance + 6.0)  # vê um pouco além do fogo e chega perto
		_:
			alvo = sim.mais_perto(olho, alcance)
	if not alvo.is_finite():
		return
	if Vector2(alvo.x, alvo.z).distance_to(Vector2(centro.x, centro.z)) > coleira + alcance:
		alvo = Vector3.INF
		return
	_destino = global_position  # para para atirar
	if tipo == "chama":
		var d := Vector2(alvo.x - global_position.x, alvo.z - global_position.z)
		if d.length() > alcance * 0.75:
			var ir := global_position + Vector3(d.x, 0, d.y).normalized() * (d.length() - alcance * 0.6)
			var dc := Vector2(ir.x - centro.x, ir.z - centro.z)
			if dc.length() > coleira:  # não sai da coleira atrás do bicho
				dc = dc.normalized() * coleira
				ir = Vector3(centro.x + dc.x, 0, centro.z + dc.y)
			_destino = ir


## O voador mais perto (o zumbidor, a vespa-bomba), a até `alcance`. INF se nenhum.
func _voador_perto(de: Vector3, alcance: float) -> Vector3:
	var sim: Object = base.sim
	if sim.has_method("mais_perto_voa"):
		return sim.mais_perto_voa(de, alcance)  # o zumbidor e a vespa-bomba, mesmo baixa no mergulho (doc §76)
	var ids: PackedInt32Array = sim.perto(de, alcance, 24)
	var melhor := Vector3.INF
	var md := INF
	for i in ids:
		var p: Vector3 = sim.posicao(i)
		if p.y - float(sim.altura(p.x, p.z)) < VOADOR:
			continue
		var d := de.distance_squared_to(p)
		if d < md:
			md = d
			melhor = p
	return melhor


## O reparador: o robô da tropa mais ferido por perto, senão o prédio mais estragado perto da ordem.
func _achar_ferido(coleira: float) -> Node:
	var tropa := get_parent() as Tropa
	var pior: Node = null
	var menor := 0.7
	if tropa:
		for s in tropa.soldados:
			if s == self or not is_instance_valid(s) or s.morto:
				continue
			if Vector2(s.global_position.x - centro.x, s.global_position.z - centro.z).length() > coleira + 4.0:
				continue
			var f := s.vida / s.vida_max
			if f < menor:
				menor = f
				pior = s
	if pior:
		return pior
	if base.partida and base.partida.metal <= 0:
		return null  # sem metal, não solda prédio
	menor = 0.995
	for p in base.predios:
		if not is_instance_valid(p) or not p.pronto or p.caido or p.estr_id < 0:
			continue
		var meia := Vector2(p.tam.x, p.tam.y) * Num.CELULA * 0.5
		var d := Vector2(absf(p.centro().x - centro.x), absf(p.centro().z - centro.z)) - meia
		if Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() > coleira:
			continue
		var f := p.vida / p.vida_max
		if f < menor:
			menor = f
			pior = p
	return pior


## O mutirão: o prédio ferido mais perto dele em toda a base (o módulo primeiro). Sem nenhum, ou sem metal, o
## mutirão acaba para a tropa toda.
func _ferido_na_base() -> Predio:
	var tropa := get_parent() as Tropa
	if base.partida and base.partida.metal <= 0:
		tropa.mutirao = false
		return null
	var m := base.modulo
	if is_instance_valid(m) and m.pronto and not m.caido and m.estr_id >= 0 and m.vida < m.vida_max - 0.01:
		return m
	var melhor: Predio = null
	var md := INF
	for p in base.predios:
		if not is_instance_valid(p) or not p.pronto or p.caido or p.estr_id < 0 or p.vida >= p.vida_max - 0.01:
			continue
		var d := global_position.distance_squared_to(p.centro())
		if d < md:
			md = d
			melhor = p
	if melhor == null:
		tropa.mutirao = false
	return melhor


## Onde o reparador para para soldar: do lado do ferido, a 1,5 m da borda (do prédio) ou do corpo (do robô).
func _perto_do_ferido(f: Node) -> Vector3:
	if f is Soldado:
		var s := f as Soldado
		var d := global_position - s.global_position
		d.y = 0.0
		return s.global_position + (d.normalized() if d.length() > 0.1 else Vector3.BACK) * 1.4
	var p := f as Predio
	var meia := Vector2(p.tam.x, p.tam.y) * Num.CELULA * 0.5 + Vector2(1.3, 1.3)
	var c := p.centro()
	var q := Vector3(clampf(global_position.x, c.x - meia.x, c.x + meia.x), 0.0, clampf(global_position.z, c.z - meia.y, c.z + meia.y))
	if absf(q.x - c.x) < meia.x - 0.01 and absf(q.z - c.z) < meia.y - 0.01:
		q.x = c.x + meia.x * signf(global_position.x - c.x + 0.001)  # dentro do prédio: vai para a borda de fora
	return base.livre_perto(q)


# ---------------------------------------------------------------- andar

## Anda até `_destino` pelo caminho da grade. Devolve true se está parado no lugar.
func _mover(delta: float) -> bool:
	var vel := float(ficha["vel"])
	var falta := Vector2(_destino.x - global_position.x, _destino.z - global_position.z)
	var antes := global_position
	if falta.length() < 0.5:
		_caminho.clear()
		_vel = _vel.move_toward(Vector3.ZERO, delta * 14.0)
		_afastar(delta)
		_pisar()
		_virar_para_alvo(delta)
		return true
	# um caminho novo quando o destino mudou bastante (no máximo a cada 0,6 s)
	if (_caminho.is_empty() or _caminho_para.distance_to(_destino) > 2.5) and _caminho_t <= 0.0:
		_caminho_t = 0.6
		_caminho_para = _destino
		# em linha reta, se dá (o caso comum fora da base): o A* só para desviar de muro e prédio
		_caminho = PackedVector3Array([global_position, _destino]) if base._reta_livre(global_position, _destino) else base.caminho(global_position, _destino)
		if _caminho.is_empty():
			_caminho = PackedVector3Array([global_position, _destino])
		_passo = 1
	elif not _caminho.is_empty():
		_caminho[_caminho.size() - 1] = _destino  # o fim acompanha o destino que anda (seguindo o robô)
	if falta.length() > 12.0 or recuando:
		vel *= 1.45  # longe: corre
	var resta := vel * delta
	while resta > 0.0 and _passo < _caminho.size():
		var a := _caminho[_passo]
		var d := Vector2(a.x - global_position.x, a.z - global_position.z)
		var l := d.length()
		if l <= resta:
			global_position.x = a.x
			global_position.z = a.z
			resta -= l
			_passo += 1
		else:
			global_position += Vector3(d.x, 0.0, d.y) / l * resta
			resta = 0.0
	_afastar(delta)
	_pisar()
	var feito := global_position - antes
	feito.y = 0.0
	andou += feito.length()
	_vel = _vel.lerp(feito / maxf(delta, 0.0001), minf(1.0, delta * 10.0))
	if alvo.is_finite() or (ferido != null and falta.length() < 1.0):
		_virar_para_alvo(delta)
	elif _vel.length() > 0.4:
		_rumo = lerp_angle(_rumo, atan2(-_vel.x, -_vel.z), minf(1.0, delta * 8.0))
	return false


## Empurra um pouco para longe dos outros da tropa e do robô (não se empilham nem entram no jogador).
func _afastar(delta: float) -> void:
	var empurra := Vector3.ZERO
	for p: Vector3 in _vizinhos:
		var d := global_position - p
		d.y = 0.0
		var l := d.length()
		if l < AFASTA and l > 0.001:
			empurra += d / l * (AFASTA - l)
	if empurra.length() > 0.0:
		global_position += empurra.limit_length(1.0) * minf(1.0, delta * 6.0)


func _pisar() -> void:
	global_position.y = base.altura_piso(global_position.x, global_position.z)


func _virar_para_alvo(delta: float) -> void:
	var p := alvo
	if not p.is_finite() and ferido and is_instance_valid(ferido):
		p = (ferido as Node3D).global_position
	if not p.is_finite():
		return
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	_rumo = lerp_angle(_rumo, atan2(-d.x, -d.z), minf(1.0, delta * 9.0))
	var olho := global_position + Vector3(0, visual.altura * 0.75, 0)
	var dv := p - olho
	visual.mira_pitch = clampf(atan2(dv.y, Vector2(dv.x, dv.z).length()), -0.6, 1.2)


## Virado para `p` (no giro), com folga.
func _de_frente(p: Vector3) -> bool:
	var d := p - global_position
	return absf(angle_difference(_rumo, atan2(-d.x, -d.z))) < 0.35


# ---------------------------------------------------------------- agir: atirar, queimar, soldar

func _agir(delta: float, parado: bool) -> void:
	_som_t -= delta
	_fogo_t -= delta
	if _fogo and _fogo_t <= 0.0:
		_fogo.emitting = false
	if tipo == "reparador":
		_soldar(delta, parado)
		return
	if not alvo.is_finite() or _espera > 0.0 or base.sim == null:
		return
	if not _de_frente(alvo):
		return
	var sim: Object = base.sim
	var boca := visual.boca()
	match tipo:
		"atirador":
			if not parado:
				return
			var dir := (alvo - boca).normalized()
			var r: Dictionary = sim.segmento(boca, alvo + dir * 1.5, 0.25, float(ficha["dano"]))
			var fim: Vector3 = r.get("ponto", alvo)
			SonsJogo.acerto(self, r, boca)
			# o clarão na boca, o risco mais grosso e o brilho no acerto (doc §52: o tiro da tropa quase não se via)
			EfeitosTiro.clarao(get_parent(), boca, dir, 0.38, "muzzle_03", COR_TIRO)
			EfeitosTiro.risco(get_parent(), boca, fim, COR_TIRO, 0.65)
			if r.has("ponto") and tiros % 2 == 0:
				EfeitosTiro.impacto_laser(get_parent(), fim, COR_TIRO, 0.4)
			if bool(r.get("morreu", false)):
				mortos += 1
			if _som_t <= 0.0:
				_som_t = 0.25
				Som.toque3d(self, "laser_rajada", boca, 0.0, 12.0, 130.0)
			_espera = float(ficha["cadencia"]) * randf_range(0.9, 1.15)
		"pesado":
			if not parado:
				return
			var dir := (alvo - boca).normalized()
			var r: Dictionary = sim.segmento(boca, alvo + dir * 1.5, 0.35, float(ficha["dano"]))
			var fim: Vector3 = r.get("ponto", alvo)
			var n := int(sim.area(fim, float(ficha["area"]), float(ficha["dano"]) * 0.5))
			if bool(r.get("morreu", false)):
				n += 1
			mortos += n
			SonsJogo.mortes(self, fim, n)
			EfeitosTiro.risco(get_parent(), boca, fim, COR_CANHAO, 1.6)
			EfeitosTiro.clarao(get_parent(), boca, dir, 0.7, "muzzle_05", COR_CANHAO)
			EfeitosTiro.explosao(get_parent(), fim, float(ficha["area"]) * 0.7)
			Visceral.cratera(self, fim, float(ficha["area"]) * 0.7)
			Som.toque3d(self, "canhao_tiro", boca, -1.0, 15.0, 190.0)
			_espera = float(ficha["cadencia"]) * randf_range(0.95, 1.1)
		"chama":
			var dist := global_position.distance_to(alvo)
			if dist > float(ficha["alcance"]) + 0.5:
				return
			var dir := (alvo + Vector3(0, 0.3, 0) - boca).normalized()
			var queimou := int(sim.cone(boca, dir, deg_to_rad(float(ficha["abre"])), float(ficha["alcance"]), float(ficha["dano"]), true))
			mortos += queimou
			SonsJogo.mortes(self, boca + dir * float(ficha["alcance"]) * 0.6, queimou)
			_chamas(boca, dir)
			if _som_t <= 0.0:
				_som_t = 0.32
				Som.toque3d(self, "chama", boca, -2.0, 10.0, 90.0)
			_espera = float(ficha["cadencia"])
		"antiaereo":
			var costas := visual.costas()
			_missil(costas, alvo)
			EfeitosTiro.clarao(get_parent(), costas, Vector3.UP, 0.5, "muzzle_01", Color(1.0, 0.7, 0.35))
			EfeitosTiro.fumaca_boca(get_parent(), costas, Vector3.UP, 0.8)
			Som.toque3d(self, "missil_sai", global_position, -2.0, 11.0, 140.0)
			_espera = float(ficha["cadencia"]) * randf_range(0.9, 1.2)
	tiros += 1


func _chamas(boca: Vector3, dir: Vector3) -> void:
	if _fogo == null:
		_fogo = CPUParticles3D.new()
		_fogo.top_level = true
		_fogo.amount = 48
		_fogo.lifetime = 0.42
		_fogo.local_coords = false
		_fogo.direction = Vector3(0, 0, -1)
		_fogo.spread = 9.0
		_fogo.initial_velocity_min = 12.0
		_fogo.initial_velocity_max = 15.0
		_fogo.gravity = Vector3(0, 2.5, 0)
		_fogo.damping_min = 8.0
		_fogo.damping_max = 11.0
		_fogo.angle_min = -180.0
		_fogo.angle_max = 180.0
		_fogo.scale_amount_min = 0.35
		_fogo.scale_amount_max = 0.55
		var curva := Curve.new()
		curva.add_point(Vector2(0, 0.35))
		curva.add_point(Vector2(1, 2.4))
		_fogo.scale_amount_curve = curva
		var cores := Gradient.new()
		cores.set_color(0, Color(1.0, 0.85, 0.45, 0.75))
		cores.add_point(0.3, Color(1.0, 0.48, 0.12, 0.6))
		cores.add_point(0.7, Color(0.7, 0.16, 0.04, 0.3))
		cores.set_color(cores.get_point_count() - 1, Color(0.25, 0.05, 0.02, 0.0))
		_fogo.color_ramp = cores
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		q.material = EfeitosTiro.mat("flame_04", Color(2.4, 1.9, 1.4, 1.0))
		_fogo.mesh = q
		add_child(_fogo)
	_fogo.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.BACK), boca)
	_fogo.emitting = true
	_fogo_t = 0.25


## O míssil do antiaéreo: sobe das costas, curva e persegue o voador mais perto do alvo até estourar nele.
func _missil(de: Vector3, para: Vector3) -> void:
	var m := Node3D.new()
	var corpo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.035
	cm.height = 0.3
	cm.radial_segments = 8
	corpo.mesh = cm
	corpo.rotation.x = PI * 0.5
	corpo.material_override = Acabamento.luz(Color(0.95, 0.4, 0.2), 2.0, Color(0.7, 0.7, 0.72))
	m.add_child(corpo)
	EfeitosTiro.rastro_fumaca(m)
	get_parent().add_child(m)
	m.global_position = de
	var sim: Object = base.sim
	var subida := de + Vector3(0, 3.5, 0) + (para - de).normalized() * 1.5
	var fim := [para]
	var dano := float(ficha["dano"])
	var area := float(ficha["area"])
	var tw := m.create_tween()
	# estoura no voador: no fim do caminho ou antes, quando passa a menos de um passo de algum (a espoleta de
	# proximidade; o zumbidor anda a 11 m/s e o míssil não acerta o ponto exato)
	var estoura := func(onde: Vector3) -> void:
		if not is_instance_valid(m) or m.is_queued_for_deletion():
			return
		tw.kill()
		if is_instance_valid(self) and sim:
			var n := int(sim.area(onde, area, dano))
			mortos += n
			SonsJogo.mortes(m.get_parent(), onde, n)
		EfeitosTiro.impacto(m.get_parent(), onde, 0.7)
		m.queue_free()
	var passo := func(k: float) -> void:
		var a1 := de.lerp(subida, k)
		var b1 := subida.lerp(fim[0], k)
		var onde := a1.lerp(b1, k)
		if sim and k > 0.25:  # depois da subida, persegue o voador mais perto de onde ia
			var ids: PackedInt32Array = sim.perto(fim[0], 8.0, 8)
			var md := INF
			var junto := false
			for i in ids:
				var p: Vector3 = sim.posicao(i) + Vector3(0, 0.3, 0)
				if p.y - float(sim.altura(p.x, p.z)) < VOADOR * 0.5:
					continue
				if p.distance_to(onde) < area + 0.6:
					junto = true
				var d := p.distance_squared_to(fim[0])
				if d < md:
					md = d
					fim[0] = p
			if junto:
				estoura.call(onde)
				return
		var para_onde := (b1 - a1)
		if para_onde.length() > 0.01 and absf(para_onde.normalized().y) < 0.995:
			m.look_at_from_position(onde, onde + para_onde, Vector3.UP)
		else:
			m.global_position = onde
	tw.tween_method(passo, 0.0, 1.0, clampf(de.distance_to(para) / 38.0 + 0.25, 0.4, 1.4)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: estoura.call(fim[0]))


## O reparador: parado do lado do ferido, solda. O prédio custa o conserto (§38.4); a tropa, nada.
func _soldar(delta: float, parado: bool) -> void:
	var soldando := false
	if ferido and is_instance_valid(ferido) and parado:
		var onde := (ferido as Node3D).global_position
		if ferido is Soldado:
			var s := ferido as Soldado
			if not s.morto and global_position.distance_to(onde) < 2.6:
				var q := float(ficha["cura"]) * delta
				s.curar(q)
				curou += q
				soldando = true
		elif ferido is Predio:
			var p := ferido as Predio
			if p.pronto and not p.caido and p.estr_id >= 0 and p.vida < p.vida_max:
				var q := minf(float(ficha["conserta"]) * delta, p.vida_max - p.vida)
				_metal_resto += q * Num.CONSERTO
				var paga := floori(_metal_resto)
				if paga > 0:
					if base.partida == null or not base.partida.gastar(paga):
						ferido = null
						return
					_metal_resto -= paga
					metal_pago += paga
				p.vida = minf(p.vida_max, p.vida + q)
				base.sim.definir_vida_estrutura(p.estr_id, p.vida)
				soldou += q
				soldando = true
	_faiscas(soldando)
	if soldando and _som_t <= 0.0:
		_som_t = 0.6
		Som.toque3d(self, "solda", global_position, -14.0, 5.0, 40.0)


func _faiscas(ligar: bool) -> void:
	if _faisca == null:
		if not ligar:
			return
		_faisca = CPUParticles3D.new()
		_faisca.amount = 14
		_faisca.lifetime = 0.35
		_faisca.local_coords = false
		_faisca.direction = Vector3.UP
		_faisca.spread = 70.0
		_faisca.initial_velocity_min = 1.5
		_faisca.initial_velocity_max = 3.5
		_faisca.gravity = Vector3(0, -9.0, 0)
		_faisca.scale_amount_min = 0.5
		_faisca.scale_amount_max = 1.0
		var b := BoxMesh.new()
		b.size = Vector3(0.03, 0.03, 0.03)
		b.material = Acabamento.luz(Color(0.7, 0.85, 1.0), 4.0)
		_faisca.mesh = b
		add_child(_faisca)
	_faisca.emitting = ligar
	if ligar:
		_faisca.global_position = visual.boca()


# ---------------------------------------------------------------- cair

func _morrer() -> void:
	morto = true
	presa_ativa = false
	alvo = Vector3.INF
	ferido = null
	_vel = Vector3.ZERO
	visual.vel = Vector3.ZERO
	visual.mirando = false
	visual.caido = true
	if _fogo:
		_fogo.emitting = false
	if _faisca:
		_faisca.emitting = false
	EfeitosTiro.impacto(get_parent(), global_position + Vector3(0, 0.7, 0), 1.2)
	Som.toque3d(self, "golpe_chao", global_position, -8.0, 8.0, 90.0)
	morreu.emit(self)


## Põe o robô parado num lugar (o save, os testes).
func colocar(p: Vector3) -> void:
	global_position = p
	_destino = p
	posto = p
	_caminho.clear()
	if base:
		_pisar()
