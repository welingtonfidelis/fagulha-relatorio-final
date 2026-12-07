class_name Tuneis
extends Node3D
## O túnel do escavador no chão (doc §76). O C++ diz onde fica a saída de cada túnel e quanto falta para o primeiro
## sair (`Enxame.tuneis`). O aviso de todos: nos últimos `Num.TUNEL_AVISO` segundos, o chão estufa num monte que
## racha aceso, treme, solta poeira e ronca. Com um sensor sísmico perto (`sensor`), o jogo sabe desde que o primeiro
## cavou: um anel vermelho no chão, um feixe que se vê da base inteira e a contagem em cima. Aberto, o monte vira um
## buraco com a terra em volta, que fica até o túnel fechar. A entrada, longe, é um buraco menor.

signal novo(id: int, saida: Vector3, visto: bool)  ## o primeiro cavou
signal revelado(id: int, saida: Vector3, falta: float)  ## um sensor passou a ouvir um túnel que já existia
signal estufou(id: int, saida: Vector3, visto: bool)  ## o monte apareceu (faltam `Num.TUNEL_AVISO` s)
signal abriu(id: int, saida: Vector3, visto: bool)  ## o primeiro saiu

const TERRA := Color(0.33, 0.25, 0.18)
const BRASA := Color(1.0, 0.42, 0.1)
const VERMELHO := Color(1.0, 0.18, 0.12)
const RAIOS := 7  # as rachaduras no chão em volta do monte (doc §113)
const RAIO_COMPRIDO := Vector2(2.6, 4.4)  # m, do monte para fora
const BATIDA := Vector2(1.1, 5.5)  # batidas por segundo, no começo do aviso e na hora de abrir
const VIBRA_PERTO := 35.0  # m: mais longe que isso o controle não sente

var enxame: EnxameNo
## O robô (o jogo põe): perto do monte, o controle vibra a cada batida (doc §113).
var robo: Node3D
## () -> bool: a visão do drone está aberta. O anel vermelho do sensor só aparece nela (doc §113).
var no_drone: Callable
## (Vector3) -> bool: um sensor sísmico com energia ouve este ponto. Sem ele, só o monte avisa.
var sensor: Callable
## id -> o túnel: "saida", "entrada", "falta", "dentro", "sairam", "visto", "estufou", "abriu" e os nós.
var lista := {}
var estufados := 0  # testes
var abertos := 0  # testes

var _mat_terra: StandardMaterial3D
var _mat_buraco: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	_mat_terra = StandardMaterial3D.new()
	_mat_terra.albedo_color = TERRA
	_mat_terra.roughness = 1.0
	_mat_buraco = StandardMaterial3D.new()
	_mat_buraco.albedo_color = Color(0.04, 0.03, 0.025)
	_mat_buraco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## O que falta para o túnel `id` abrir (negativo: há quanto tempo abriu), ou INF se ele não existe.
func falta(id: int) -> float:
	return float(lista[id]["falta"]) if lista.has(id) else INF


## Os túneis que o jogador sabe onde ficam: os que um sensor ouve, os que já estufaram e os abertos.
func conhecidos() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for d: Dictionary in lista.values():
		if bool(d["visto"]) or bool(d["estufou"]):
			r.append(d)
	return r


func _process(delta: float) -> void:
	if enxame == null or enxame.sim == null or not enxame.sim.has_method("tuneis"):
		return
	_t += delta
	var dados: PackedFloat32Array = enxame.sim.tuneis()
	var vistos := {}
	for k in range(0, dados.size(), 10):
		var id := int(dados[k])
		vistos[id] = true
		var saida := Vector3(dados[k + 1], dados[k + 2], dados[k + 3])
		var d: Dictionary = lista.get(id, {})
		var ouve: bool = sensor.is_valid() and bool(sensor.call(saida))
		if d.is_empty():
			d = {"id": id, "saida": saida, "entrada": Vector3(dados[k + 7], dados[k + 8], dados[k + 9]), "visto": ouve,
				"estufou": false, "abriu": false, "ronco": 0.0, "falta": dados[k + 4], "dentro": int(dados[k + 5]),
				"sairam": int(dados[k + 6])}
			_montar(d)
			lista[id] = d
			novo.emit(id, saida, ouve)
		elif ouve and not bool(d["visto"]):
			d["visto"] = true
			revelado.emit(id, saida, dados[k + 4])
		d["falta"] = dados[k + 4]
		d["dentro"] = int(dados[k + 5])
		d["sairam"] = int(dados[k + 6])
		if not bool(d["estufou"]) and float(d["falta"]) <= Num.TUNEL_AVISO:
			d["estufou"] = true
			estufados += 1
			estufou.emit(id, saida, bool(d["visto"]))
		if not bool(d["abriu"]) and float(d["falta"]) < 0.0:
			d["abriu"] = true
			abertos += 1
			_abrir(d)
			abriu.emit(id, saida, bool(d["visto"]))
		_animar(d, delta)
	for id: int in lista.keys():
		if not vistos.has(id):
			_fechar(lista[id])
			lista.erase(id)


func _montar(d: Dictionary) -> void:
	var no := Node3D.new()
	no.top_level = true
	add_child(no)
	no.global_position = d["saida"]
	d["no"] = no
	# o monte: meia esfera de terra, com as rachaduras acesas por cima
	var monte := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 1.7
	esfera.height = 1.7  # na meia esfera, a altura igual ao raio (senão ela estica)
	esfera.is_hemisphere = true
	esfera.radial_segments = 20
	esfera.rings = 8
	monte.mesh = esfera
	monte.material_override = _mat_terra
	monte.scale = Vector3(0.01, 0.01, 0.01)
	monte.visible = false
	no.add_child(monte)
	d["monte"] = monte
	var mat_racha := StandardMaterial3D.new()
	mat_racha.albedo_color = BRASA
	mat_racha.emission_enabled = true
	mat_racha.emission = BRASA
	mat_racha.emission_energy_multiplier = 0.5
	mat_racha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d["mat_racha"] = mat_racha
	# as rachaduras na pele da meia esfera (raio 1,7), em dois anéis: retas curtas, um pouco acima dela, que a
	# curva não engole
	for k in 14:
		var dentro := k < 8
		var a := TAU * (k if dentro else k - 8) / (8.0 if dentro else 6.0) + randf_range(-0.2, 0.2) + (0.0 if dentro else 0.3)
		var r := 0.85 if dentro else 1.3
		var h := sqrt(1.7 * 1.7 - r * r)
		var racha := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.12, 0.08, randf_range(0.55, 0.8))
		racha.mesh = caixa
		racha.material_override = mat_racha
		racha.position = Vector3(sin(a) * r, h + 0.05, cos(a) * r)
		racha.rotation = Vector3(-atan(r / h), a, 0.0)
		monte.add_child(racha)
	var topo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.35
	disco.bottom_radius = 0.35
	disco.height = 0.12
	topo.mesh = disco
	topo.material_override = mat_racha
	topo.position = Vector3(0, 1.68, 0)
	monte.add_child(topo)
	# as rachaduras no chão (doc §113, a H6): raios que saem do pé do monte e crescem até a hora, cada um com um
	# galho, seguindo a ladeira do chão
	var rachas := Node3D.new()
	rachas.visible = false
	no.add_child(rachas)
	d["rachas"] = rachas
	var pontas: Array[Vector3] = []
	var pivos: Array[Node3D] = []
	var y0 := TerrenoTeste.altura(no.global_position.x, no.global_position.z)
	for k in RAIOS:
		var a := TAU * k / RAIOS + randf_range(-0.25, 0.25)
		var comp := randf_range(RAIO_COMPRIDO.x, RAIO_COMPRIDO.y)
		var pivo := Node3D.new()
		pivo.position = Vector3(sin(a) * 1.3, 0.04, cos(a) * 1.3)
		var fim := no.global_position + Vector3(sin(a), 0, cos(a)) * (1.3 + comp)
		var y1 := TerrenoTeste.altura(fim.x, fim.z)
		pivo.position.y = TerrenoTeste.altura(no.global_position.x + pivo.position.x, no.global_position.z + pivo.position.z) - y0 + 0.04
		pivo.rotation = Vector3(-atan2(y1 - y0 - pivo.position.y, comp), a, 0.0)
		rachas.add_child(pivo)
		pivos.append(pivo)
		# cada raio em três trechos que quebram de leve para os lados e afinam na ponta, e um galho fino que sai
		# do primeiro joelho: rachadura, não risco reto
		var junta: Node3D = pivo
		for parte in 3:
			var c := comp / 3.0
			var seg := MeshInstance3D.new()
			var caixa := BoxMesh.new()
			caixa.size = Vector3([0.13, 0.085, 0.05][parte], 0.04, c + 0.04)
			seg.mesh = caixa
			seg.material_override = mat_racha
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.position = Vector3(0, 0, c * 0.5)
			junta.add_child(seg)
			var prox := Node3D.new()
			prox.position = Vector3(0, 0, c)
			prox.rotation.y = randf_range(0.2, 0.45) * (1.0 if randf() < 0.5 else -1.0)
			junta.add_child(prox)
			if parte == 0:
				var galho := MeshInstance3D.new()
				var gc := comp * randf_range(0.3, 0.45)
				var gcaixa := BoxMesh.new()
				gcaixa.size = Vector3(0.045, 0.04, gc)
				galho.mesh = gcaixa
				galho.material_override = mat_racha
				galho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var b := Node3D.new()
				b.position = Vector3(0, 0, c)
				b.rotation.y = -signf(prox.rotation.y) * randf_range(0.5, 0.85)
				galho.position = Vector3(0, 0, gc * 0.5)
				b.add_child(galho)
				junta.add_child(b)
			junta = prox
		pontas.append(Vector3(sin(a) * (1.3 + comp * 0.9), 0.1, cos(a) * (1.3 + comp * 0.9)))
	d["pontas"] = pontas
	d["pivos"] = pivos
	# o ronco grave do escavador cavando (doc §116, a I2): cresce até a hora e some quando o túnel abre
	var ronco := Som.laco3d(no, "escavador_ronco_loop", -40.0, 7.0, 75.0)
	d["ronco_laco"] = ronco  # ("ronco" é o tempo até a próxima pancada no chão, da §113)
	d["fase"] = 0.0
	var luz := OmniLight3D.new()
	luz.light_color = BRASA
	luz.light_energy = 0.0
	luz.omni_range = 6.0
	luz.position = Vector3(0, 1.2, 0)
	no.add_child(luz)
	d["luz"] = luz
	var poeira := CPUParticles3D.new()
	poeira.amount = 24
	poeira.lifetime = 1.6
	poeira.emitting = false
	poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	poeira.emission_sphere_radius = 1.4
	poeira.direction = Vector3(0, 1, 0)
	poeira.spread = 60.0
	poeira.initial_velocity_min = 0.6
	poeira.initial_velocity_max = 1.8
	poeira.gravity = Vector3(0, -0.6, 0)
	poeira.scale_amount_min = 0.4
	poeira.scale_amount_max = 0.9
	# um cartão de poeira (doc §111, a H7), não mais uma bolinha
	poeira.angle_min = 0.0
	poeira.angle_max = 360.0
	poeira.mesh = Base.cartao_fumaca(Color(0.52, 0.45, 0.36), 0.5, 0.8)
	poeira.position = Vector3(0, 0.6, 0)
	no.add_child(poeira)
	d["poeira"] = poeira
	# a marca do sensor: o anel no chão, o feixe e a contagem
	var marca := Node3D.new()
	marca.visible = false
	no.add_child(marca)
	d["marca"] = marca
	var mat_marca := StandardMaterial3D.new()
	mat_marca.albedo_color = Color(VERMELHO, 0.85)
	mat_marca.emission_enabled = true
	mat_marca.emission = VERMELHO
	mat_marca.emission_energy_multiplier = 2.0
	mat_marca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_marca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_marca.cull_mode = BaseMaterial3D.CULL_DISABLED
	d["mat_marca"] = mat_marca
	var anel := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 2.8
	toro.outer_radius = 3.2
	toro.rings = 40
	toro.ring_segments = 6
	anel.mesh = toro
	anel.material_override = mat_marca
	anel.scale = Vector3(1.0, 0.25, 1.0)
	anel.position = Vector3(0, 0.15, 0)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.add_child(anel)
	d["anel"] = anel
	var feixe := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.05
	cil.bottom_radius = 0.22
	cil.height = 30.0
	cil.radial_segments = 8
	feixe.mesh = cil
	var mat_feixe := mat_marca.duplicate() as StandardMaterial3D
	mat_feixe.albedo_color = Color(VERMELHO, 0.35)
	mat_feixe.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	feixe.material_override = mat_feixe
	feixe.position = Vector3(0, 15.0, 0)
	feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.add_child(feixe)
	var rotulo := Label3D.new()
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.fixed_size = true
	rotulo.pixel_size = 0.0011
	rotulo.font_size = 30
	rotulo.outline_size = 8
	rotulo.modulate = Color(1.0, 0.55, 0.45)
	rotulo.position = Vector3(0, 4.5, 0)
	marca.add_child(rotulo)
	d["rotulo"] = rotulo
	# a entrada, lá fora: um buraco pequeno com a terra em volta
	var ent := Node3D.new()
	ent.top_level = true
	add_child(ent)
	ent.global_position = d["entrada"]
	_buraco(ent, 0.9)
	d["no_entrada"] = ent


## O buraco: o disco escuro e a terra jogada em volta, em torrões.
func _buraco(pai: Node3D, r: float) -> void:
	var furo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = r
	disco.bottom_radius = r * 0.8
	disco.height = 0.05
	disco.radial_segments = 18
	furo.mesh = disco
	furo.material_override = _mat_buraco
	furo.position = Vector3(0, 0.04, 0)
	pai.add_child(furo)
	var borda := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = r * 0.95
	toro.outer_radius = r * 1.9
	toro.rings = 20
	toro.ring_segments = 8
	borda.mesh = toro
	borda.material_override = _mat_terra
	borda.scale = Vector3(1.0, 0.55, 1.0)
	pai.add_child(borda)
	for k in 7:
		var a := TAU * k / 7.0 + randf_range(-0.3, 0.3)
		var torrao := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = randf_range(0.16, 0.3) * r * 1.6
		b.height = b.radius * 1.5
		b.radial_segments = 6
		b.rings = 3
		torrao.mesh = b
		torrao.material_override = _mat_terra
		var dist := r * randf_range(1.7, 2.6)
		torrao.position = Vector3(sin(a) * dist, 0.08, cos(a) * dist)
		pai.add_child(torrao)


func _abrir(d: Dictionary) -> void:
	var no: Node3D = d["no"]
	(d["monte"] as Node3D).visible = false
	(d["poeira"] as CPUParticles3D).emitting = false
	var aberto := Node3D.new()
	no.add_child(aberto)
	_buraco(aberto, 1.5)
	d["aberto"] = aberto
	var luz: OmniLight3D = d["luz"]
	luz.light_energy = 2.5
	luz.position = Vector3(0, 0.4, 0)


func _fechar(d: Dictionary) -> void:
	for nome in ["no", "no_entrada"]:
		var n: Node3D = d.get(nome)
		if n == null or not is_instance_valid(n):
			continue
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(1.0, 0.05, 1.0), 2.0)
		tw.tween_callback(n.queue_free)


## Uma batida do monte (doc §113): um jato de poeira de uma das rachaduras (do meio do aviso em diante) e, com o
## robô a menos de `VIBRA_PERTO` m, um baque no controle, mais forte perto e perto da hora.
func _batida(d: Dictionary, k: float) -> void:
	var no: Node3D = d["no"]
	if k > 0.4:
		var pontas: Array = d["pontas"]
		var p: Vector3 = no.global_position + (pontas[randi() % pontas.size()] as Vector3)
		EfeitosTiro._leva(self, p, "smoke_07", Color(0.55, 0.47, 0.37, 0.7), false, 5, 1.1, 0.9, Vector2(2.0, 4.5),
				Vector3(0, -1.5, 0), 14.0, 2.2, Vector3.UP)
	if robo and is_instance_valid(robo):
		var dist := robo.global_position.distance_to(no.global_position)
		if dist < VIBRA_PERTO:
			Vibra.baque(k * (1.0 - dist / VIBRA_PERTO))


func _animar(d: Dictionary, delta: float) -> void:
	var f: float = d["falta"]
	var visto: bool = d["visto"]
	var monte: MeshInstance3D = d["monte"]
	var luz: OmniLight3D = d["luz"]
	var mat_racha: StandardMaterial3D = d["mat_racha"]
	# a marca do sensor: o anel pulsa e a contagem desce
	var marca: Node3D = d["marca"]
	marca.visible = visto
	# o anel vermelho no chão é coisa do mapa: só na visão do drone (doc §113); o feixe e a contagem ficam
	(d["anel"] as Node3D).visible = no_drone.is_valid() and bool(no_drone.call())
	if visto:
		var pulso := 0.5 + 0.5 * sin(_t * TAU * (2.0 if f < Num.TUNEL_AVISO else 1.0))
		(d["mat_marca"] as StandardMaterial3D).emission_energy_multiplier = 1.0 + 2.5 * pulso
		(d["anel"] as Node3D).scale = Vector3(1.0 + 0.12 * pulso, 0.25, 1.0 + 0.12 * pulso)
		var rot: Label3D = d["rotulo"]
		if f >= 0.0:
			rot.text = "TÚNEL  %d s" % ceili(f)
		else:
			rot.text = "TÚNEL ABERTO"
	# o laço pode já ter saído da árvore (o estágio 4 da bateria às vezes o pega liberado): sem ele, só não ronca
	var ronco_v: Variant = d.get("ronco_laco")
	var ronco: AudioStreamPlayer3D = ronco_v if is_instance_valid(ronco_v) else null
	if ronco == null and ronco_v != null:
		d.erase("ronco_laco")
	if bool(d["abriu"]):
		if ronco and ronco.playing:
			ronco.volume_db -= delta * 25.0
			if ronco.volume_db < -40.0:
				ronco.stop()
		luz.light_energy = maxf(0.6, luz.light_energy - delta * 1.5)
		(d["rachas"] as Node3D).visible = true
		for pv: Node3D in d["pivos"]:
			pv.scale = Vector3.ONE
		return
	# o monte: aparece no aviso e cresce até a hora; perto dela, treme
	var k := clampf(1.0 - f / Num.TUNEL_AVISO, 0.0, 1.0)
	monte.visible = k > 0.0
	if k <= 0.0:
		return
	var tremor := 0.06 * k * k
	if ronco:
		ronco.volume_db = lerpf(-16.0, -2.0, k)
		ronco.pitch_scale = lerpf(0.85, 1.1, k)
	# a terra pulsa como um coração, cada vez mais rápido (doc §113): cada batida estufa o monte, acende as
	# rachaduras, solta um jato de poeira de uma delas e, com o robô perto, bate no controle
	var antes := float(d["fase"])
	d["fase"] = antes + delta * lerpf(BATIDA.x, BATIDA.y, k * k)
	var bate := pow(maxf(0.0, sin(float(d["fase"]) * TAU)), 6.0)
	if floorf(float(d["fase"])) > floorf(antes):
		_batida(d, k)
	var inchar := 1.0 + 0.09 * bate * (0.4 + 0.6 * k)
	monte.scale = Vector3(0.45 + 0.55 * k, 0.15 + 0.7 * k, 0.45 + 0.55 * k) * inchar
	monte.position = Vector3(randf_range(-tremor, tremor), -0.15 + randf_range(-tremor, tremor), randf_range(-tremor, tremor))
	mat_racha.emission_energy_multiplier = (0.4 + 3.6 * k) * (0.6 + 0.25 * sin(_t * 17.0) + 0.6 * bate)
	# as rachaduras do chão nascem na metade do aviso e crescem até a hora
	var rachas: Node3D = d["rachas"]
	var kr := clampf((k - 0.3) / 0.7, 0.0, 1.0)
	rachas.visible = kr > 0.0
	for pv: Node3D in d["pivos"]:
		pv.scale = Vector3(1.0, 1.0, maxf(0.01, kr))  # cada raio cresce no próprio comprimento
	luz.light_energy = 2.2 * k
	(d["poeira"] as CPUParticles3D).emitting = k > 0.25
	d["ronco"] = float(d["ronco"]) - delta
	if float(d["ronco"]) <= 0.0:
		d["ronco"] = lerpf(1.1, 0.45, k)
		Som.toque3d(self, "golpe_chao", d["saida"], -16.0 + 10.0 * k, 6.0, 70.0)
