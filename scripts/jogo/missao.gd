class_name Missao
extends Node
## A missão da defesa do posto (docs/PLANO-DEFESA-DO-POSTO.md, relatório §147). Etapa M1: o lugar, em cinza, com a luz
## da noite.
##
## Um posto avançado num platô, à noite; a nave de resgate chega em `DURACAO` s e até lá o posto tem que ficar de pé.
## O relevo é o do `Mundo.da_missao()`: o platô em 0, a ponte de terra até o portão, o vale ao norte (-Z) e a crista a
## 215 m. O enxame só anda no platô e no vale (`Mundo.aberto_na_missao`); a horda nasce atrás da crista e aparece por
## cima dela.
##
## Aqui: o posto já montado (o muro em quadrado com o portão ao norte, as torres e as rampas até o alto do muro), a
## noite (os holofotes que seguem o bando, os sinalizadores que descem devagar sobre o vale, a névoa baixa), o robô no
## alto do muro olhando o vale, as ondas e a tela (o tempo até a nave). Abre pelo menu (Missão) ou com `--missao`.

static var ligada := false

const DURACAO := 600.0  # s até a nave chegar
const MURO_MEIO := 30.0  # o muro em quadrado, de -30 a +30 m em x e em z
const SAIDA_ZZ := 300.0  # a horda nasce a tanto ao norte, atrás da crista
const SAIDA_LARGURA := 90.0
const SAIDA_FUNDO := 30.0
## As ondas: [segundos, quantos de cada espécie]. A ordem das espécies é a do `EnxameNo.NOMES`: corredor, saltador,
## zumbidor, couraçado, cuspidor, rastejador, ferrão, escavador, vespa-bomba, matriz. Provisório: o roteiro da M6 troca.
const ONDAS := [
	[12.0, [40, 0, 0, 0, 0, 0, 0, 0, 0, 0]],
	[75.0, [120, 0, 0, 0, 0, 30, 0, 0, 0, 0]],
	[150.0, [220, 20, 0, 0, 0, 80, 0, 0, 0, 0]],
	[240.0, [320, 40, 20, 4, 0, 120, 20, 0, 0, 0]],
	[330.0, [450, 60, 30, 8, 20, 160, 40, 0, 0, 0]],
	[420.0, [600, 80, 40, 12, 30, 220, 60, 0, 6, 0]],
	[500.0, [700, 100, 50, 16, 40, 260, 80, 0, 10, 1]],
]
# a noite
const HOLOFOTES := [Vector3(-1.6, 4.9, -29.2), Vector3(3.6, 4.9, -29.2), Vector3(-29.0, 4.1, -29.0), Vector3(29.0, 4.1, -29.0)]
const HOLOFOTE_ENERGIA := 28.0
const HOLOFOTE_ALCANCE := 320.0
const ROBO_NO_MURO := Vector3(11.0, 3.6, -MURO_MEIO + 1.2)  # na passarela, entre o portão e a rampa leste
const SINAL_A_CADA := 7.0  # s entre um sinalizador e outro, com insetos vivos
const SINAL_MAX := 4
const SINAL_VIDA := 26.0
const SINAL_ALTO := 70.0  # a que altura acima do chão ele acende
const SINAL_DESCE := 1.6  # m/s

var jogo: Jogo
var tempo := 0.0
var ganhou := false
var _sim: Object
var _onda := 0
var _mortos0 := 0
var _holofotes: Array = []  # [cabeça (Node3D), fase da varredura, alvo atual]
var _sinais: Array = []  # [Node3D, OmniLight3D, idade, material]
var _sinal_t := 3.0
var _alvo_t := 0.0
var _denso := Vector3.INF
var _cinza: StandardMaterial3D


func comecar(j: Jogo) -> void:
	jogo = j
	_sim = j.enxame.sim if j.enxame else null
	_mortos0 = int(_sim.mortos()) if _sim else 0
	_cinza = StandardMaterial3D.new()
	_cinza.albedo_color = Color(0.42, 0.42, 0.43)
	_cinza.roughness = 0.9
	_montar_posto()
	_montar_noite()
	_por_robo()
	# a sirene e o aviso de onde a horda vem; a primeira onda passa a partida para a horda
	j.partida.lado = -PI * 0.5
	j.partida.fase = Partida.Fase.AVISO
	j.partida.mudou.emit(j.partida.fase)
	print("MISSAO: o posto montado; a nave chega em %d s" % int(DURACAO))


# ---------------------------------------------------------------- o posto

## O muro em quadrado de 60 m em volta do módulo, com o portão no meio do lado norte; as quatro torres leves nos
## cantos, duas pesadas atrás do portão e duas antiaéreas perto do módulo; as rampas até o alto do muro dos dois lados
## do portão.
func _montar_posto() -> void:
	var b := jogo.base
	var a := b.cel(Vector3(-MURO_MEIO, 0, -MURO_MEIO))
	var z := b.cel(Vector3(MURO_MEIO - 0.1, 0, MURO_MEIO - 0.1))
	var portao := b.cel(Vector3(-2.0, 0, -MURO_MEIO))  # 3 células: de -2 a +4 m
	for i in range(a.x, z.x + 1):
		for jj in [a.y, z.y]:
			if jj == a.y and i >= portao.x and i < portao.x + 3:
				continue
			b.por_pronto("muro", Vector2i(i, jj), Vector2i(1, 1))
	for jj in range(a.y + 1, z.y):
		for i in [a.x, z.x]:
			b.por_pronto("muro", Vector2i(i, jj), Vector2i(1, 1))
	b.por_pronto("portao", portao, Vector2i(3, 1))
	for c: Vector2i in [Vector2i(a.x + 1, a.y + 1), Vector2i(z.x - 1, a.y + 1), Vector2i(a.x + 1, z.y - 1), Vector2i(z.x - 1, z.y - 1)]:
		b.por_pronto("torre", c, Vector2i(1, 1))
	for x: float in [-20.0, 20.0]:
		b.por_pronto("torre_pesada", b.cel(Vector3(x, 0, -22.0)), Vector2i(2, 2))
	for x: float in [-12.0, 12.0]:
		b.por_pronto("antiaerea", b.cel(Vector3(x, 0, 8.0)), Vector2i(2, 2))
	# as rampas: encostadas no lado de dentro do muro norte, subindo até o alto dele perto do portão
	var dentro := -MURO_MEIO + 2.0  # a face de dentro do muro norte
	_rampa(Vector3(6.0, 0, dentro), Vector3(17.0, 0, dentro))
	_rampa(Vector3(-4.0, 0, dentro), Vector3(-15.0, 0, dentro))


## Uma rampa cinza de `de` (no alto do muro) até `ate` (no chão), encostada no muro, com 2,4 m de largura.
func _rampa(de: Vector3, ate: Vector3) -> void:
	var alto := 3.0
	var comp := absf(ate.x - de.x)
	var largura := 2.4
	var espessura := 0.5
	var inclina := atan2(alto, comp)
	var corpo := StaticBody3D.new()
	corpo.name = "Rampa"
	add_child(corpo)
	var meio := Vector3((de.x + ate.x) * 0.5, alto * 0.5 - espessura * 0.5 * cos(inclina), de.z + largura * 0.5)
	var sobe := signf(de.x - ate.x)  # para que lado ela sobe
	corpo.global_transform = Transform3D(Basis(Vector3(0, 0, 1), inclina * sobe), meio)
	var tam := Vector3(sqrt(comp * comp + alto * alto), espessura, largura)
	var forma := BoxShape3D.new()
	forma.size = tam
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tam
	mi.mesh = caixa
	mi.material_override = _cinza
	corpo.add_child(mi)
	# o patamar no alto, colado no muro
	var patamar := StaticBody3D.new()
	add_child(patamar)
	patamar.global_position = Vector3(de.x + sobe * 1.0, alto - espessura * 0.5, de.z + largura * 0.5)
	var fp := BoxShape3D.new()
	fp.size = Vector3(2.0, espessura, largura)
	var cp := CollisionShape3D.new()
	cp.shape = fp
	patamar.add_child(cp)
	var mp := MeshInstance3D.new()
	var bp := BoxMesh.new()
	bp.size = fp.size
	mp.mesh = bp
	mp.material_override = _cinza
	patamar.add_child(mp)


## O robô no alto do muro, a leste do portão, na passarela (atrás do parapeito), olhando o vale.
func _por_robo() -> void:
	var a := jogo.armadura
	a.teleportar(ROBO_NO_MURO, Armadura.Estado.AR)
	jogo.camera.yaw = 0.0
	jogo.camera.pitch = -0.1


# ---------------------------------------------------------------- a noite

func _montar_noite() -> void:
	var we: WorldEnvironment = null
	for n in jogo.get_children():
		if n is WorldEnvironment:
			we = n
	if we and we.environment:
		var env := we.environment
		# a névoa baixa no vale e a névoa de volume, que mostra os fachos dos holofotes e a luz dos sinalizadores
		env.fog_height = -2.5
		env.fog_height_density = 0.03
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.01
		env.volumetric_fog_albedo = Color(0.55, 0.55, 0.62)
		env.volumetric_fog_length = 260.0
		env.volumetric_fog_ambient_inject = 0.0
		env.volumetric_fog_sky_affect = 0.0
		env.glow_intensity = 0.8
		env.glow_bloom = 0.06
	for k in HOLOFOTES.size():
		_holofote(HOLOFOTES[k], float(k) * 1.7)


func _holofote(onde: Vector3, fase: float) -> void:
	var cabeca := Node3D.new()
	cabeca.name = "Holofote"
	add_child(cabeca)
	cabeca.global_position = onde
	var corpo := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.32
	cil.bottom_radius = 0.38
	cil.height = 0.7
	corpo.mesh = cil
	corpo.rotation.x = PI * 0.5  # o eixo do cilindro ao longo do -Z da cabeça
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.18, 0.18, 0.19)
	m.roughness = 0.5
	corpo.material_override = m
	cabeca.add_child(corpo)
	# a lente: um disco só com a tampa da frente (de trás, quem está no muro não vê a mancha branca)
	var lente := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.3
	disco.bottom_radius = 0.3
	disco.height = 0.02
	disco.cap_bottom = false
	lente.mesh = disco
	lente.rotation.x = -PI * 0.5  # a tampa de cima (+Y) para a frente da cabeça (-Z)
	lente.position = Vector3(0, 0, -0.36)
	var ml := StandardMaterial3D.new()
	ml.albedo_color = Color(1.0, 0.96, 0.86)
	ml.emission_enabled = true
	ml.emission = Color(1.0, 0.95, 0.82)
	ml.emission_energy_multiplier = 6.0
	lente.material_override = ml
	cabeca.add_child(lente)
	var luz := SpotLight3D.new()
	luz.light_color = Color(1.0, 0.95, 0.85)
	luz.light_energy = HOLOFOTE_ENERGIA
	luz.spot_range = HOLOFOTE_ALCANCE
	luz.spot_angle = 5.5
	luz.spot_attenuation = 0.6
	luz.spot_angle_attenuation = 1.4
	luz.light_volumetric_fog_energy = 2.5
	luz.shadow_enabled = false
	luz.position = Vector3(0, 0, -0.4)
	cabeca.add_child(luz)
	_holofotes.append([cabeca, fase, _varredura(fase, 0.0)])


## Para onde o holofote olha sem bando à vista: varre o vale devagar, de um lado ao outro e de perto até a crista.
func _varredura(fase: float, t: float) -> Vector3:
	var zz := lerpf(90.0, Mundo.MISSAO_CRISTA, 0.5 + 0.5 * sin(t * 0.11 + fase * 1.3))
	var x := Mundo.missao_vale_x(zz) + Mundo.missao_vale_largura(zz) * 0.8 * sin(t * 0.23 + fase)
	return Vector3(x, Mundo.missao_piso(zz), -zz)


func _process(delta: float) -> void:
	if jogo == null or jogo.partida == null:
		return
	var p := jogo.partida
	if p.fase != Partida.Fase.FIM and not ganhou:
		tempo += delta
		_soltar_ondas()
		if tempo >= DURACAO:
			_chegou_a_nave()
	_luzes(delta)
	_sinalizadores(delta)
	# no alto do muro (ou na rampa, já alto), a câmera sobe e recua para ver a horda de cima
	var r := jogo.armadura.global_position
	var no_anel := absf(absf(r.x) - MURO_MEIO + 1.0) < 2.5 or absf(absf(r.z) - MURO_MEIO + 1.0) < 2.5
	CameraVoo.no_muro = 1.0 if (r.y > 2.0 and no_anel) else 0.0


# ---------------------------------------------------------------- as ondas

func _soltar_ondas() -> void:
	while _onda < ONDAS.size() and tempo >= float(ONDAS[_onda][0]):
		_soltar(ONDAS[_onda][1])
		_onda += 1
		if jogo.partida.fase == Partida.Fase.AVISO:
			jogo.partida.fase = Partida.Fase.HORDA
			jogo.partida.mudou.emit(jogo.partida.fase)


func _soltar(quantos: Array) -> void:
	if _sim == null:
		return
	var zz := SAIDA_ZZ
	var onde := Vector3(Mundo.missao_vale_x(zz), Mundo.missao_piso(zz), -zz)
	var id: int = _sim.nova_onda(onde)
	var total := 0
	for esp in quantos.size():
		var n := int(quantos[esp])
		if n > 0:
			_sim.soltar_frente(n, onde, Vector3(1, 0, 0), SAIDA_LARGURA, SAIDA_FUNDO, esp)
			total += n
	_sim.investir(id)  # sem a espera em arco: a horda vem direto pelo vale
	jogo.partida.horda_total += total
	print("MISSAO: onda %d em %d s, %d insetos" % [_onda + 1, int(tempo), total])


func _chegou_a_nave() -> void:
	ganhou = true
	if _sim:
		_sim.recuar(Vector3(Mundo.missao_vale_x(SAIDA_ZZ), 0, -SAIDA_ZZ))
	print("MISSAO: a nave chegou; %s" % resumo())


func mortos() -> int:
	return (int(_sim.mortos()) - _mortos0) if _sim else 0


func resumo() -> String:
	return "aguentou %s · %d insetos mortos" % [_relogio(tempo), mortos()]


static func _relogio(s: float) -> String:
	var t := maxi(0, ceili(s))
	return "%d:%02d" % [t / 60, t % 60]


# ---------------------------------------------------------------- a luz

func _luzes(delta: float) -> void:
	_alvo_t -= delta
	if _alvo_t <= 0.0 and _sim:
		_alvo_t = 0.5
		var perto := Vector3(0, 0, -120.0)
		_denso = _sim.mais_denso(perto, 230.0, 12.0, 8.0)
	for k in _holofotes.size():
		var h: Array = _holofotes[k]
		var cabeca: Node3D = h[0]
		var quer := _varredura(float(h[1]), tempo)
		if _denso.is_finite():
			# os do portão seguem o bando; os dos cantos varrem em volta dele
			var espalha := 0.0 if k < 2 else 14.0
			quer = _denso + Vector3(espalha * sin(tempo * 0.7 + float(h[1])), 0, espalha * cos(tempo * 0.5 + float(h[1])))
		var alvo: Vector3 = (h[2] as Vector3).lerp(quer, 1.0 - exp(-1.6 * delta))
		h[2] = alvo
		if cabeca.global_position.distance_to(alvo) > 1.0:
			cabeca.look_at(alvo, Vector3.UP)


func _sinalizadores(delta: float) -> void:
	_sinal_t -= delta
	var vivos := int(_sim.vivos()) if _sim else 0
	if _sinal_t <= 0.0 and _sinais.size() < SINAL_MAX and (vivos > 0 or tempo < 20.0) and not ganhou:
		_sinal_t = SINAL_A_CADA
		var alvo := _denso
		if not alvo.is_finite():
			var zz := randf_range(90.0, Mundo.MISSAO_CRISTA)
			alvo = Vector3(Mundo.missao_vale_x(zz) + randf_range(-20.0, 20.0), Mundo.missao_piso(zz), -zz)
		else:
			alvo += Vector3(randf_range(-15.0, 15.0), 0, randf_range(-30.0, 10.0))
		_soltar_sinal(alvo)
	var fica: Array = []
	for s: Array in _sinais:
		var no: Node3D = s[0]
		var luz: OmniLight3D = s[1]
		var idade := float(s[2]) + delta
		s[2] = idade
		if idade >= SINAL_VIDA or not is_instance_valid(no):
			if is_instance_valid(no):
				no.queue_free()
			continue
		no.global_position += Vector3(sin(idade * 0.8) * 0.4, -SINAL_DESCE, cos(idade * 0.6) * 0.3) * delta
		# acende rápido, treme como fogo e apaga nos últimos segundos
		var brilho := smoothstep(0.0, 0.5, idade) * (1.0 - smoothstep(SINAL_VIDA - 4.0, SINAL_VIDA, idade))
		var treme := 0.85 + 0.15 * sin(idade * 23.0) * sin(idade * 7.3)
		luz.light_energy = 5.5 * brilho * treme
		(s[3] as StandardMaterial3D).emission_energy_multiplier = 14.0 * brilho * treme
		fica.append(s)
	_sinais = fica


func _soltar_sinal(alvo: Vector3) -> void:
	var no := Node3D.new()
	no.name = "Sinalizador"
	add_child(no)
	no.global_position = alvo + Vector3(0, SINAL_ALTO, 0)
	var bola := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.35
	esfera.height = 0.7
	bola.mesh = esfera
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.8, 0.55)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.72, 0.4)
	m.emission_energy_multiplier = 0.0
	bola.material_override = m
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(bola)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.74, 0.48)
	luz.omni_range = 95.0
	luz.omni_attenuation = 0.9
	luz.light_energy = 0.0
	luz.light_volumetric_fog_energy = 1.5
	luz.shadow_enabled = false
	no.add_child(luz)
	_sinais.append([no, luz, 0.0, m])
	Som.toque3d(self, "morteiro_tubo", Vector3(0, 2.0, -20.0), -10.0, 20.0, 200.0)


# ---------------------------------------------------------------- a tela

## O alto da tela da missão (o `HudJogo` chama): o tempo até a nave e os mortos; na chegada da nave, o fim.
func desenhar_tela(hud: Control) -> void:
	var w := hud.size.x
	if ganhou:
		hud.draw_rect(Rect2(Vector2.ZERO, hud.size), Color(0.02, 0.03, 0.05, 0.55))
		var y := hud.size.y * 0.38
		hud.call("escrever", Vector2(w * 0.5, y), "A NAVE CHEGOU", 44, Color(0.55, 0.85, 1.0), true)
		hud.call("escrever", Vector2(w * 0.5, y + 40.0), "o posto aguentou", 20, Color(1, 1, 1, 0.9), true)
		hud.call("escrever", Vector2(w * 0.5, y + 70.0), "%d insetos mortos" % mortos(), 16, Color(1, 1, 1, 0.7), true)
		hud.call("_botoes", w * 0.5, y + 120.0, "{pular} começa a missão de novo", 18, Color(1, 1, 1, 0.95))
		return
	var falta := DURACAO - tempo
	var cor := Color(1, 1, 1, 0.95) if falta > 60.0 else Color(1.0, 0.62, 0.25)
	hud.call("escrever", Vector2(w * 0.5, 40.0), "A NAVE CHEGA EM %s" % _relogio(falta), 26, cor, true)
	var vivos := int(_sim.vivos()) + int(_sim.na_fila()) if _sim else 0
	hud.call("escrever", Vector2(w * 0.5, 64.0), "%d mortos · %d no vale" % [mortos(), vivos], 15, Color(1, 1, 1, 0.75), true)


func _unhandled_input(event: InputEvent) -> void:
	if ganhou and (event.is_action_pressed("pular") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		jogo.tentar_de_novo()
