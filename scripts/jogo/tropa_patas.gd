class_name TropaPatas
extends Node3D
## A tropa de quatro patas (doc §135): o caminho U2 da folha da §134, "um chassi, cinco cargas", feito no Blender
## (`tools/tropa.py`) com uma peça por junta. O mesmo chassi para os cinco (o corpo branco com o visor e as duas
## lentes, quatro patas de duas partes com o pé redondo laranja); a função é a carga de cima: o canhão do atirador,
## os canhões e o radar do antiaéreo, os tanques e o bocal do chama, os morteiros do pesado (o chassi 1,3 vez maior)
## e o guindaste e o braço de solda do reparador.
##
## Quem dirige (o `Soldado`) enche as mesmas variáveis do `TropaVisual` de antes: `vel`, `rumo`, `mira_pitch`,
## `mirando` e `caido`; e lê `altura`, `boca()` e `costas()`.
##
## O andar é o trote: as patas em diagonal vão juntas (FE com TD, FD com TE), meio ciclo no chão e meio no ar. Cada pé
## no chão anda para trás junto com o chão (a velocidade do corpo mais o giro), e o do ar volta para a frente num arco;
## a passada cresce com a velocidade e o ciclo encurta. O pé pisa na altura do chão embaixo dele, a pata se dobra até
## ele (IK de duas juntas no plano dela, mais o giro do quadril, como no `Andador`) e o corpo acompanha a média dos
## pés (a altura e a inclinação), afundando um pouco a cada passada. Caído, as patas abrem, a barriga vai ao chão, a
## carga despenca e as lentes apagam.
##
## As peças de cada tipo viram, uma vez, malhas de uma superfície só (as cores nos vértices, na chapa da máquina)
## mais a das luzes; os soldados do mesmo tipo repartem as malhas e os materiais.

const CENAS := {
	"atirador": preload("res://assets/tropa/atirador.glb"),
	"chama": preload("res://assets/tropa/chama.glb"),
	"antiaereo": preload("res://assets/tropa/antiaereo.glb"),
	"pesado": preload("res://assets/tropa/pesado.glb"),
	"reparador": preload("res://assets/tropa/reparador.glb"),
}
const TIPOS := TropaVisual.TIPOS
const NOMES := TropaVisual.NOMES
## As cores dos materiais do Blender (em sRGB) e a aspereza; a chapa tira o metal da aspereza.
const CORES := {
	"casco": [Color(0.86, 0.85, 0.81), 0.55],
	"cinza": [Color(0.6, 0.61, 0.63), 0.5],
	"escuro": [Color(0.21, 0.21, 0.22), 0.5],
	"laranja": [Color(0.93, 0.47, 0.16), 0.5],
	"metal": [Color(0.46, 0.46, 0.48), 0.32],
	"vidro": [Color(0.1, 0.14, 0.22), 0.14],
	"borracha": [Color(0.09, 0.09, 0.09), 0.95],
}
const LUZES := {"luz_azul": Color(0.35, 0.8, 1.0), "luz_fogo": Color(1.0, 0.5, 0.18)}
const PATAS: Array[String] = ["FE", "FD", "TE", "TD"]  # frente/trás, esquerda/direita
const PAR_B: Array[String] = ["FD", "TE"]  # a outra diagonal: meio ciclo depois
## A carga em descanso aponta para cima (os canhões do antiaéreo, os morteiros): mirando, ela gira o que falta até a
## mira. E o quanto ela desce e sobe a partir do descanso, em rad.
const CARGA := {
	"atirador": {"base": 0.0, "desce": -0.3, "sobe": 0.62},
	"chama": {"base": 0.0, "desce": -0.3, "sobe": 0.3},
	"antiaereo": {"base": 0.663, "desce": -0.66, "sobe": 0.55},
	"pesado": {"base": 1.012, "desce": -1.3, "sobe": 0.2},
	"reparador": {"base": 0.0, "desce": -0.2, "sobe": 0.1},
}
const PERIODO_MIN := 0.26  # s do ciclo inteiro do trote, correndo
const PERIODO_MAX := 0.8
const ALTO_PASSO := 0.09  # m que o pé sobe no meio da passada (andando devagar; correndo sobe mais)
const CAI_TEMPO := 0.55
const TORNOZELO := 0.09  # m do chão ao tornozelo, parado (vezes `k`)

var tipo := "atirador"
var altura := 1.1  # em metros
var escala := 1.0  # (o pesado já vem 1,3 vez maior do Blender)
var mirando := false
var vel := Vector3.ZERO
var rumo := 0.0
var mira_pitch := 0.0
var caido := false
## A altura do chão em (x, z): o `Soldado` passa a da base (com o piso dos portões). Sem ela, o relevo; com
## `sem_chao` (as miniaturas, num mundo à parte), o chão é plano na altura dele.
var piso: Callable
var sem_chao := false

var corpo: Node3D  # o que gira para o rumo
var casco: Node3D
var arma: Node3D
var radar: Node3D
var bocas: Array[Node3D] = []
var patas: Array[Pata] = []
var k := 1.0  # o tamanho do chassi (1,3 no pesado)

var _casco_y := 0.7
var _fase := 0.0
var _amp := 0.0
var _vl := Vector3.ZERO  # a velocidade no espaço do corpo, suavizada
var _giro := 0.0  # rad/s do rumo, suavizado
var _rumo_antes := INF
var _altura_corpo := 0.0
var _incl := Vector2.ZERO  # o pitch e o roll do corpo
var _queda := 0.0
var _queda_lado := 0.0
var _apagado := false
var _tiro := 0
var _malhas: Array[MeshInstance3D] = []
var _luzes: Array[MeshInstance3D] = []

static var _modelos := {}  # tipo -> {"partes": [...], "altura": float}
static var _mat: ShaderMaterial
static var _mat_caido: ShaderMaterial
static var _mat_luzes := {}
static var _mat_apagada: ShaderMaterial


class Pata:
	var nome := ""
	var coxa: Node3D
	var canela: Node3D
	var pe: Node3D
	var h := Vector3.ZERO  # o quadril, no espaço do casco
	var d0 := Vector3.RIGHT  # para onde a pata sai, no chão
	var lado := Vector3.FORWARD  # o eixo das juntas
	var l1 := 0.3
	var l2 := 0.8
	var a1 := 0.0
	var a2 := 0.0
	var casa := Vector3.ZERO  # o tornozelo em descanso, no espaço do corpo
	var fase := 0.0
	var dy := 0.0  # o chão embaixo do pé, em relação ao do meio


func _init(t := "atirador") -> void:
	tipo = t
	name = String(NOMES.get(t, t))


func _ready() -> void:
	var modelo := _modelo(tipo)
	altura = float(modelo["altura"])
	k = 1.3 if tipo == "pesado" else 1.0
	corpo = Node3D.new()
	corpo.name = "Corpo"
	add_child(corpo)
	var nos: Array[Node3D] = []
	for parte: Dictionary in modelo["partes"]:
		var no: Node3D
		if parte["malha"] != null:
			var mi := MeshInstance3D.new()
			mi.mesh = parte["malha"]
			mi.set_surface_override_material(0, _mat)
			for s in range(1, mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s, _mat_luzes[parte["luzes"][s - 1]])
			mi.set_instance_shader_parameter("repouso", parte["repouso"])
			mi.set_meta("luzes", parte["luzes"])
			if String(parte["nome"]).begins_with("Pe_"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # o pé redondo, rente ao chão
			_malhas.append(mi)
			if mi.mesh.get_surface_count() > 1:
				_luzes.append(mi)
			no = mi
		else:
			no = Node3D.new()
		no.name = parte["nome"]
		no.transform = parte["xf"]
		var pai: int = parte["pai"]
		(corpo if pai < 0 else nos[pai]).add_child(no)
		nos.append(no)
	casco = corpo.get_node("Casco")
	_casco_y = casco.position.y
	arma = casco.get_node_or_null("Arma")
	radar = casco.get_node_or_null("Radar")
	for b in ["Boca", "Boca_2"]:
		var no := arma.get_node_or_null(b) if arma else null
		if no:
			bocas.append(no)
	for nome in PATAS:
		var p := Pata.new()
		p.nome = nome
		p.coxa = casco.get_node("Coxa_" + nome)
		p.canela = p.coxa.get_node("Canela_" + nome)
		p.pe = p.canela.get_node("Pe_" + nome)
		p.h = p.coxa.position
		var kn := p.canela.position
		var a := p.pe.position
		var fora := kn + a
		p.d0 = Vector3(fora.x, 0, fora.z).normalized()
		p.lado = Vector3(p.d0.z, 0, -p.d0.x)
		p.l1 = Vector2(kn.dot(p.d0), kn.y).length()
		p.l2 = Vector2(a.dot(p.d0), a.y).length()
		p.a1 = atan2(kn.y, kn.dot(p.d0))
		p.a2 = atan2(a.y, a.dot(p.d0))
		p.casa = casco.position + p.h + kn + a
		p.fase = 0.5 if nome in PAR_B else 0.0
		patas.append(p)
	_fase = randf()


## As peças do tipo `t`, feitas uma vez: a hierarquia do .glb, cada malha juntada numa superfície de cor nos vértices
## (mais uma por cor de luz), e a altura do robô parado.
static func _modelo(t: String) -> Dictionary:
	if _modelos.has(t):
		return _modelos[t]
	_materiais()
	var cena: Node3D = (CENAS[t] as PackedScene).instantiate()
	var partes: Array = []
	var topo := 0.0
	_ler(cena, -1, Transform3D.IDENTITY, partes)
	for parte: Dictionary in partes:
		if parte["malha"] != null:
			var c: AABB = parte["global"] * (parte["malha"] as Mesh).get_aabb()
			topo = maxf(topo, c.end.y)
		parte.erase("global")
	cena.free()
	var m := {"partes": partes, "altura": topo}
	_modelos[t] = m
	return m


static func _ler(no: Node, pai: int, xf: Transform3D, partes: Array) -> void:
	for f in no.get_children():
		if not f is Node3D:
			continue
		var n3 := f as Node3D
		var g := xf * n3.transform
		var parte := {"nome": String(n3.name), "pai": pai, "xf": n3.transform, "malha": null, "repouso": g.origin,
			"global": g, "luzes": []}
		if n3 is MeshInstance3D and (n3 as MeshInstance3D).mesh != null:
			var junta := _juntar((n3 as MeshInstance3D).mesh)
			parte["malha"] = junta[0]
			parte["luzes"] = junta[1]
		partes.append(parte)
		_ler(n3, partes.size() - 1, g, partes)


## Uma malha do Blender (uma superfície por material) vira uma superfície de chapa com as cores nos vértices (a
## aspereza no alfa) mais uma por cor de luz. Devolve [a malha, os nomes das luzes].
static func _juntar(m: Mesh) -> Array:
	var chapa := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
	var luzes := {}
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		var nome := mat.resource_name if mat else "casco"
		var arr := m.surface_get_arrays(s)
		var destino: Array
		var cor := Color.WHITE
		if LUZES.has(nome):
			if not luzes.has(nome):
				luzes[nome] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
			destino = luzes[nome]
		else:
			destino = chapa
			var c: Array = CORES.get(nome, CORES["casco"])
			cor = c[0]
			cor.a = c[1]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(vs.size())
			for i in vs.size():
				idx[i] = i
		var base := (destino[0] as PackedVector3Array).size()
		destino[0].append_array(vs)
		destino[1].append_array(ns)
		var cs := PackedColorArray()
		cs.resize(vs.size())
		cs.fill(cor)
		destino[2].append_array(cs)
		var ix := PackedInt32Array()
		ix.resize(idx.size())
		for i in idx.size():
			ix[i] = idx[i] + base
		destino[3].append_array(ix)
	var malha := ArrayMesh.new()
	var nomes: Array = []
	for grupo: Array in [chapa] + luzes.values():
		if (grupo[0] as PackedVector3Array).is_empty():
			if grupo == chapa:
				# só luz (não acontece hoje): uma superfície vazia não vale; a chapa fica com um triângulo nulo
				grupo[0] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
				grupo[1] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
				grupo[2] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
				grupo[3] = PackedInt32Array([0, 1, 2])
			else:
				continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = grupo[0]
		a[Mesh.ARRAY_NORMAL] = grupo[1]
		a[Mesh.ARRAY_COLOR] = grupo[2]
		a[Mesh.ARRAY_INDEX] = grupo[3]
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for nome: String in luzes:
		nomes.append(nome)
	return [malha, nomes]


static func _materiais() -> void:
	if _mat != null:
		return
	_mat = _chapa()
	_mat_caido = _chapa()
	_mat_caido.set_shader_parameter("queimado", 0.55)
	_mat_caido.set_shader_parameter("estrago", 0.6)
	for nome: String in LUZES:
		var m := Acabamento.chapa(Color(0.1, 0.1, 0.1), 0.0, 0.4, 0.0, 0.0, 0.0)
		m.set_shader_parameter("brilho", LUZES[nome])
		m.set_shader_parameter("brilho_forca", 2.6)
		_mat_luzes[nome] = Acabamento.maquina(m)
	_mat_apagada = Acabamento.maquina(Acabamento.chapa(Color(0.06, 0.07, 0.08), 0.3, 0.3, 0.0, 0.0, 0.0))


static func _chapa() -> ShaderMaterial:
	var m := Acabamento.chapa(Color.WHITE, 0.3, 0.5, 0.0, 0.0, 0.7)
	m.set_shader_parameter("cor_vertice", 1.0)
	return Acabamento.maquina(m)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	if dt <= 0.0:
		return
	# o rumo e o giro (para os pés não escorregarem quando ele vira no lugar)
	if not is_finite(_rumo_antes):
		_rumo_antes = rumo
	var giro := angle_difference(_rumo_antes, rumo) / dt
	_rumo_antes = rumo
	var kk := 1.0 - exp(-10.0 * dt)
	_giro = lerpf(_giro, clampf(giro, -8.0, 8.0), kk)
	corpo.rotation.y = rumo
	var vl := corpo.global_basis.inverse() * vel
	vl.y = 0.0
	_vl = _vl.lerp(vl, 1.0 - exp(-8.0 * dt))
	_queda = move_toward(_queda, 1.0 if caido else 0.0, dt / CAI_TEMPO)
	if caido != _apagado:
		_queda_lado = randf_range(-1.0, 1.0) if caido else 0.0
		_apagar(caido)
	_trote(dt)
	_carga(dt)


## As patas e o corpo (veja a doc da classe).
func _trote(dt: float) -> void:
	var v := _vl.length()
	var s := maxf(v, absf(_giro) * 0.8 * k)
	var quer := clampf(s / 0.35, 0.0, 1.0) * (1.0 - _queda)
	_amp = move_toward(_amp, quer, dt * 4.0)
	var passo := clampf(0.25 + 0.1 * s, 0.25, 0.8) * k
	var periodo := clampf(2.0 * passo / maxf(s, 0.05), PERIODO_MIN, PERIODO_MAX)
	if _amp > 0.001:
		_fase = fmod(_fase + dt / periodo, 1.0)
	var alto := (ALTO_PASSO + 0.012 * v) * k * _amp
	var xf := corpo.global_transform
	var y0 := global_position.y
	var media := 0.0
	var frente := 0.0
	var tras := 0.0
	var esq := 0.0
	var dir := 0.0
	var no_ar := 0.0
	var pes: Array[Vector3] = []
	for p in patas:
		var r := Vector3(p.casa.x, 0.0, p.casa.z)
		var vp := _vl + Vector3(_giro * r.z, 0.0, -_giro * r.x)
		var l := vp * periodo * 0.5
		var q := fmod(_fase + p.fase, 1.0)
		var o: Vector3
		var sobe := 0.0
		if q < 0.5:
			o = l * (0.5 - q * 2.0)
		else:
			var w := (q - 0.5) * 2.0
			o = l * (-0.5 + smoothstep(0.0, 1.0, w))
			sobe = sin(PI * w) * alto
			no_ar += sin(PI * w) * _amp * 0.5
		var pe := p.casa + o
		# caído: os pés escorregam para fora
		pe += p.d0 * 0.22 * k * _queda
		if _queda < 1.0:  # caído de vez, afunda junto com o corpo
			var no_mundo := xf * Vector3(pe.x, 0.0, pe.z)
			p.dy = clampf(_chao(no_mundo.x, no_mundo.z) - y0, -0.45 * k, 0.45 * k)
		pe.y = p.casa.y + p.dy + sobe
		pes.append(pe)
		media += p.dy * 0.25
		if p.nome[0] == "F":
			frente += p.dy * 0.5
		else:
			tras += p.dy * 0.5
		if p.nome[1] == "E":
			esq += p.dy * 0.5
		else:
			dir += p.dy * 0.5
	# o corpo: a média dos pés, a inclinação deles, o afundar das passadas e, caído, a barriga no chão
	var vao_z := absf(patas[0].casa.z) * 2.0
	var vao_x := absf(patas[0].casa.x) * 2.0
	var kk := 1.0 - exp(-12.0 * dt)
	_altura_corpo = lerpf(_altura_corpo, media, kk)
	var incl := Vector2(atan2(frente - tras, vao_z), atan2(dir - esq, vao_x))
	incl += Vector2(0.06, 0.2 * _queda_lado) * _queda
	_incl = _incl.lerp(incl, kk)
	var desce := 0.03 * k * no_ar + (_casco_y - 0.21 * k) * smoothstep(0.0, 1.0, _queda)
	casco.position.y = _casco_y + _altura_corpo - desce
	casco.basis = Basis.from_euler(Vector3(_incl.x - clampf(_vl.z, -6.0, 6.0) * 0.006, 0.0, _incl.y))
	var inv := casco.transform.affine_inverse()
	for i in patas.size():
		_dobrar(patas[i], inv * pes[i])


## A IK de uma pata (a do `Andador`, com o quadril e a coxa numa junta só): gira a coxa para o lado do pé e dobra a
## coxa e a canela no plano dela até o tornozelo chegar em `alvo` (no espaço do casco). O pé fica reto.
func _dobrar(p: Pata, alvo: Vector3) -> void:
	var r := alvo - p.h
	var psi := wrapf(atan2(r.x, r.z) - atan2(p.d0.x, p.d0.z), -PI, PI)
	var du := Vector2(r.x, r.z).length()
	var dy := r.y
	var dist := clampf(Vector2(du, dy).length(), absf(p.l1 - p.l2) + 0.01, p.l1 + p.l2 - 0.01)
	var base := atan2(dy, du)
	var abre := acos(clampf((p.l1 * p.l1 + dist * dist - p.l2 * p.l2) / (2.0 * p.l1 * dist), -1.0, 1.0))
	var t1 := base + abre  # o joelho para cima
	var joelho := Vector2(cos(t1), sin(t1)) * p.l1
	var t2 := atan2(dy - joelho.y, du - joelho.x)
	p.coxa.basis = Basis(Vector3.UP, psi) * Basis(p.lado, -(t1 - p.a1))
	p.canela.basis = Basis(p.lado, -((t2 - p.a2) - (t1 - p.a1)))
	p.pe.basis = Basis(p.lado, t2 - p.a2)


func _chao(x: float, z: float) -> float:
	if piso.is_valid():
		return piso.call(x, z)
	if sem_chao:
		return global_position.y
	return TerrenoTeste.altura_rapida(x, z)


## A carga: sobe e desce até a mira (ou volta ao descanso); o radar gira; o braço de solda trabalha.
func _carga(dt: float) -> void:
	if radar and not caido:
		radar.rotation.y = wrapf(radar.rotation.y + dt * 2.4, -PI, PI)
	if arma == null:
		return
	var c: Dictionary = CARGA[tipo]
	var quer := 0.0
	if _queda > 0.0:
		quer = float(c["desce"]) * _queda
	elif mirando:
		if tipo == "reparador":
			quer = -0.08 + 0.07 * sin(Time.get_ticks_msec() * 0.011)
		else:
			quer = clampf(mira_pitch - float(c["base"]), float(c["desce"]), float(c["sobe"]))
	arma.rotation.x = move_toward(arma.rotation.x, quer, dt * (6.0 if caido else 3.0))


## Caído: a chapa escurece e as lentes apagam (materiais repartidos por todos os caídos); de pé de novo, volta.
func _apagar(sim: bool) -> void:
	_apagado = sim
	for mi in _malhas:
		mi.set_surface_override_material(0, _mat_caido if sim else _mat)
	for mi in _luzes:
		var nomes: Array = mi.get_meta("luzes")
		for s in range(1, mi.mesh.get_surface_count()):
			mi.set_surface_override_material(s, _mat_apagada if sim else _mat_luzes[nomes[s - 1]])


## De onde sai o tiro: a boca da carga (no pesado, um morteiro de cada vez; no reparador, a ponta do maçarico).
func boca() -> Vector3:
	if bocas.is_empty():
		return global_position + Vector3(0, altura * 0.6, 0)
	if tipo == "pesado" and bocas.size() > 1:
		_tiro += 1
		return bocas[_tiro % bocas.size()].global_position
	return bocas[0].global_position


## De onde sai o míssil do antiaéreo: a boca de um canhão de cada vez.
func costas() -> Vector3:
	if bocas.is_empty():
		return global_position + Vector3(0, altura * 0.85, 0)
	_tiro += 1
	return bocas[_tiro % bocas.size()].global_position

