class_name Descida
extends Node
## A descida (doc §30.1), que é a tela de carga: o módulo se solta do estágio, vira o escudo para o planeta e
## mergulha; o escudo esquenta e a tela pega fogo; num clarão a cena troca para dentro do ar do planeta, onde o
## módulo cai em brasa, atravessa as nuvens, acende os retrofoguetes e some na poeira do pouso. Enquanto isso,
## o jogo carrega: os scripts (um por quadro, na linha principal: a Godot não os compila fora dela), os modelos
## (numa thread), o relevo do Terrain3D (`TerrenoTeste.preparar`, numa thread) e a malha do chão da descida.
## Qualquer botão pula para o pouso depois que tudo carregou.

const JOGO := "res://scenes/jogo.tscn"
const SOLTA := 0.4  # quando o módulo se solta
const MERGULHO := 2.3  # quando começa a cair
const CLARAO := 5.0  # a troca para dentro do ar
const POUSO := 12.4  # a poeira cobre tudo
const ALTO := 1700.0  # de onde o módulo cai, já no ar do planeta
const RECURSOS := ["res://assets/vale/robo_v2.glb", "res://assets/vale/armas.glb"]
const CHAO_N := 257  # pontos de cada lado da malha do chão
const CHAO_LONGE := 9000.0  # até onde ela vai (a névoa engole antes)
## A descida de quem volta (Continuar, doc §119): mais curta, sem soltar o módulo, sem fogo e sem pouso.
const VOLTA_CLARAO := 3.2
const VOLTA_POUSO := 8.4
const VOLTA_DO_ALTO := Vector3(-140.0, ALTO, -640.0)  # de onde o olhar desce, já no ar
const COR_SINAL := Color(0.05, 0.08, 0.09)  # a cortina de quem volta: a tela escura da troca de câmera

var inicio: Inicio
var t := 0.0
var volta := false  # Continuar: a descida de quem volta
## Testes: a última descida, se foi a de quem volta e se o módulo se soltou da nave.
static var ultima := {}
var _foto := false
var _fotos := [[1.3, "inicio_2_solta"], [3.6, "inicio_3_mergulho"], [4.75, "inicio_4_brasa"], [6.0, "inicio_5_ar"],
	[8.2, "inicio_6_nuvens"], [10.2, "inicio_7_chao"], [11.8, "inicio_8_retro"]]
var _fotos_volta := [[1.6, "volta_1_mergulho"], [3.3, "volta_2_corte"], [4.6, "volta_3_ar"], [7.9, "volta_4_alto"]]
var _nave: Nave
var _estagio_vel := Vector3.ZERO
var _p0 := Vector3.ZERO  # onde a nave estava
var _cima := Vector3.UP  # para fora do planeta, na posição da nave
var _base_mod := Basis.IDENTITY
var _cam0 := Transform3D.IDENTITY
var _no_ar := false
var _fogo: ColorRect
var _fogo_mat: ShaderMaterial
var _cortina: Cortina
var _ar_raiz: Node3D
var _chao_tarefa := -1
var _chao_dados: Array = []
var _nuvens: Array[MeshInstance3D] = []
var _ruido: AudioStreamPlayer
var _vento: AudioStreamPlayer
var _jatos: AudioStreamPlayer
var _mat_chao: ShaderMaterial
var _poeira: GPUParticles3D
var _pulou := false
var _flora: Flora
var _flora_t0 := 0
# a carga
var _scripts: Array[String] = []
var _pedidos: Array[String] = []
var _cena: PackedScene
var _carregado := false
## Os modelos carregados na thread ficam presos aqui até o jogo pegar do cache (sem dono, a Godot os solta).
static var guardados: Array[Resource] = []
var _trocou := false


func comecar(fotografar := false) -> void:
	_foto = fotografar
	_nave = inicio.nave
	_p0 = _nave.global_position
	_cima = (_p0 - inicio.planeta.global_position).normalized()
	_cam0 = inicio.cam.global_transform
	volta = Salvo.continuar
	ultima = {"volta": volta, "soltou": false}
	_montar_fogo()
	_ruido = _som("motor_loop", -30.0, 0.5)
	_vento = _som("vento_loop", -40.0, 0.8)
	_jatos = _som("motor_loop", -40.0, 1.3)
	_comecar_carga()
	# a malha do chão visto do alto, numa thread; o grão dele também se faz sozinho, numa thread da Godot
	var m := Mundo.atual
	_mat_chao = Longe.material_chao(m)
	_chao_tarefa = WorkerThreadPool.add_task(func() -> void: _chao_dados = _calcular_chao(m), false, "chao da descida")
	_comecar_flora(m)


## As plantas e as pedras do lugar do pouso, só de enfeite (o jogo monta as dele, com colisão, e reaproveita este
## sorteio). Montam aos poucos desde o começo, uns ms por quadro, escondidas até a descida entrar no ar (doc §87):
## antes, montavam todas no quadro do clarão, que no alagado do PC travava 1,25 s com a tela branca.
func _comecar_flora(m: Mundo) -> void:
	_flora_t0 = Time.get_ticks_msec()
	_flora = Flora.new()
	_flora.name = "FloraDescida"
	_flora.so_desenho = true
	_flora.aos_poucos = true
	_flora.visible = false
	inicio.add_child(_flora)
	_flora.pronta.connect(func() -> void:
		ProvaPouso.nota("DESCIDA: %d plantas e pedras montadas aos poucos, prontas aos %.1f s (%d ms)" % [_flora.instancias, t, Time.get_ticks_msec() - _flora_t0]))
	_flora.montar(m, null)


func _process(delta: float) -> void:
	t += delta
	_carga()
	if t < _clarao():
		if volta:
			_orbita_volta()
		else:
			_orbita()
	else:
		if not _no_ar:
			_entrar_no_ar()
		if volta:
			_no_ar_volta()
		else:
			_no_ar_passo()
	for f in (_fotos_volta if volta else _fotos):
		if t >= float(f[0]) and f.size() == 2:
			f.append(true)
			if _foto:
				inicio.foto(f[1])
	if t >= _pouso() and _cortina == null:
		_cortina = Cortina.new()
		_cortina.cor = COR_SINAL if volta else cor_da_poeira(Mundo.atual)
		get_tree().root.add_child(_cortina)
		_cortina.fechar(0.7)
		if not volta:
			Som.toque3d(inicio, "pouso_pesado", inicio.cam.global_position, -4.0, 20.0, 200.0)
	if _cortina and _cortina.fechada() and _carregado and not _trocou:
		_trocar()


func _unhandled_input(ev: InputEvent) -> void:
	if _pulou or t < 1.0:
		return
	if ev.is_action_pressed("ui_accept") or ev.is_action_pressed("pular") or ev.is_action_pressed("ui_cancel"):
		_pulou = true
		if t < _pouso():
			t = _pouso()  # a poeira cobre na hora; o jogo entra quando terminar de carregar


func _clarao() -> float:
	return VOLTA_CLARAO if volta else CLARAO


func _pouso() -> float:
	return VOLTA_POUSO if volta else POUSO


# ---------------------------------------------------------------- na órbita

func _orbita() -> void:
	var mod := _nave.modulo
	if t >= SOLTA and _nave.estagio.get_parent() == _nave:
		ultima["soltou"] = true
		var eixo := _nave.soltar()
		_estagio_vel = eixo * 0.9
		_base_mod = mod.global_transform.basis.orthonormalized()
		Som.toque3d(inicio, "trava", inicio.cam.global_position, -6.0, 20.0, 200.0)
		_ruido.play()
	if _nave.estagio.get_parent() != _nave:
		var dt := get_process_delta_time()
		_nave.estagio.global_position += _estagio_vel * dt
		_nave.estagio.rotate(Vector3(0.3, 1, 0.2).normalized(), dt * 0.25)
	# o módulo vira o escudo para o planeta
	var alvo := _base_para(-_cima)
	var vira := smoothstep(SOLTA, MERGULHO, t)
	if t >= SOLTA:
		var b := _base_mod.slerp(alvo, vira)
		mod.global_transform = Transform3D(b.scaled(Vector3.ONE * _nave.scale.x), mod.global_position)
	# e mergulha, cada vez mais rápido
	var u := clampf((t - MERGULHO) / (CLARAO - MERGULHO), 0.0, 1.0)
	var queda := 68.0 * pow(u, 2.4)
	var pos := _p0 - _cima * queda + _cima * 0.25 * vira
	if t >= SOLTA:
		mod.global_position = pos
	var calor := smoothstep(0.45, 0.97, u)
	_nave.calor(calor)
	_ruido.volume_db = lerpf(-24.0, -6.0, u)
	_ruido.pitch_scale = lerpf(0.5, 0.8, u)
	# a câmera vem para trás e acima do módulo, olhando para o planeta por cima dele
	var lado := _cima.cross(Vector3(0, 0, 1)).normalized()
	var perto := pos + _cima * 2.6 + lado * 3.2 + Vector3(0, 0.6, 0)
	var junta := smoothstep(0.0, MERGULHO + 0.4, t)
	var olhar := pos - _cima * 3.0
	var tf := _cam0.interpolate_with(Transform3D(Basis.looking_at(olhar - perto, _cima), perto), junta)
	var treme := _tremor(calor * 0.06)
	inicio.cam.global_transform = Transform3D(tf.basis, tf.origin + treme)
	_fogo_mat.set_shader_parameter("calor", calor)
	_fogo_mat.set_shader_parameter("clarao", smoothstep(CLARAO - 0.35, CLARAO, t))


## A de quem volta (doc §119): o módulo fica preso na nave. Quem desce é o olhar, que sai da órbita e mergulha
## direto para o planeta, com a tela em linhas de sinal, e corta para o ar num piscar escuro.
func _orbita_volta() -> void:
	var u := clampf((t - 0.3) / (VOLTA_CLARAO - 0.3), 0.0, 1.0)
	var pos := _p0 - _cima * (1.5 + 60.0 * pow(u, 2.2))
	var lado := _cima.cross(Vector3(0, 0, 1)).normalized()
	var perto := pos + _cima * 2.0 + lado * 1.4
	var olhar := pos - _cima * 6.0
	var junta := smoothstep(0.0, 1.4, t)
	inicio.cam.global_transform = _cam0.interpolate_with(Transform3D(Basis.looking_at(olhar - perto, lado), perto), junta)
	_fogo_mat.set_shader_parameter("sinal", 0.3 + 0.5 * u)
	_fogo_mat.set_shader_parameter("escuro", 1.0)
	_fogo_mat.set_shader_parameter("clarao", smoothstep(VOLTA_CLARAO - 0.3, VOLTA_CLARAO, t))


## A base de um corpo cujo -Y aponta para `para`.
func _base_para(para: Vector3) -> Basis:
	var y := -para.normalized()
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.1:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	return Basis(x, y, x.cross(y).normalized())


# ---------------------------------------------------------------- dentro do ar

func _entrar_no_ar() -> void:
	_no_ar = true
	var m := Mundo.atual
	inicio.planeta.visible = false
	if _nave.estagio.get_parent() != _nave:
		_nave.estagio.visible = false
	var ceu := m.material_ceu(0.7)
	inicio.env.sky.sky_material = ceu
	inicio.env.set_meta("ceu", ceu)
	inicio.env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	inicio.env.ambient_light_energy = m.ambiente
	inicio.env.fog_enabled = true
	inicio.env.fog_light_color = m.nevoa
	inicio.env.fog_density = 0.00025
	inicio.env.fog_aerial_perspective = 0.6
	inicio.env.fog_sky_affect = 0.15
	inicio.sol.rotation_degrees = m.sol_rotacao
	inicio.sol.light_color = m.sol_cor
	inicio.sol.light_energy = m.sol_energia
	inicio.sol.directional_shadow_max_distance = 400.0
	_ar_raiz = Node3D.new()
	_ar_raiz.name = "NoAr"
	inicio.add_child(_ar_raiz)
	if _chao_tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_chao_tarefa)
		_chao_tarefa = -1
	_montar_chao(m)
	_montar_nuvens(m)
	_montar_poeira(m)
	if volta:
		_nave.visible = false  # o módulo já está lá embaixo, na base
	_flora.visible = true  # a que montou aos poucos desde o começo (`_comecar_flora`)
	_vento.play()


func _no_ar_passo() -> void:
	var m := Mundo.atual
	var u := clampf((t - CLARAO) / (POUSO - CLARAO), 0.0, 1.0)
	var alto := 32.0 + (ALTO - 32.0) * pow(1.0 - u, 2.3)
	var longe := Vector3(-260.0, 0.0, -420.0) * pow(1.0 - u, 1.6)
	var pos := Vector3(longe.x, alto, longe.z)
	var mod := _nave.modulo
	# o escudo vai na frente enquanto cai rápido; perto do chão o módulo endireita
	var vel := Vector3(260.0 * 1.6 * pow(1.0 - u, 0.6), -(ALTO - 32.0) * 2.3 * pow(1.0 - u, 1.3), 420.0 * 1.6 * pow(1.0 - u, 0.6))
	var de_pe := smoothstep(0.62, 0.9, u)
	var b := _base_para(vel.normalized() if vel.length() > 0.5 else Vector3.DOWN).slerp(Basis.IDENTITY, de_pe)
	mod.global_transform = Transform3D(b.scaled(Vector3.ONE * 10.0), pos)
	var calor := 1.0 - smoothstep(0.05, 0.5, u)
	_nave.calor(calor)
	_nave.retro(u > 0.8)
	_poeira.emitting = alto < 140.0
	_poeira.amount_ratio = clampf(1.0 - (alto - 32.0) / 110.0, 0.15, 1.0)
	var ceu: ShaderMaterial = inicio.env.get_meta("ceu")
	ceu.set_shader_parameter("espaco", lerpf(0.7, 0.0, smoothstep(0.0, 0.45, u)))
	inicio.env.fog_density = lerpf(0.00025, m.nevoa_densidade * 0.6, smoothstep(0.3, 0.9, u))
	_ruido.volume_db = lerpf(-6.0, -30.0, smoothstep(0.1, 0.55, u))
	_vento.volume_db = lerpf(-8.0, -22.0, u)
	_jatos.volume_db = -8.0 if u > 0.8 else -60.0
	if u > 0.8 and not _jatos.playing:
		_jatos.play()
	# a câmera acompanha de cima e de lado, olhando o módulo e o chão embaixo dele
	var giro := u * 0.9
	var desvio := Vector3(cos(giro), 0, sin(giro)) * lerpf(42.0, 20.0, u) + Vector3(0, lerpf(30.0, 9.0, u), 0)
	var cam_p := pos + desvio + _tremor(calor * 1.4 + (0.25 if u > 0.8 else 0.0))
	var olhar := pos + Vector3(0, -lerpf(60.0, 8.0, u), 0)
	inicio.cam.global_transform = Transform3D(Basis.looking_at(olhar - cam_p, Vector3.UP), cam_p)
	inicio.cam.fov = lerpf(62.0, 55.0, u)
	_fogo_mat.set_shader_parameter("calor", calor * 0.8)
	_fogo_mat.set_shader_parameter("clarao", 1.0 - smoothstep(CLARAO, CLARAO + 0.5, t))
	# as nuvens viram de frente para a câmera
	for n in _nuvens:
		n.look_at(inicio.cam.global_position, Vector3.UP)


## A de quem volta, no ar: o olhar desce do alto e de trás da base (o robô sai olhando para +Z) até o ponto em
## que a `EntradaVolta` começa, onde a cortina escura fecha. Sem módulo, sem retrofoguete e sem poeira.
func _no_ar_volta() -> void:
	var m := Mundo.atual
	var u := clampf((t - VOLTA_CLARAO) / (VOLTA_POUSO - VOLTA_CLARAO), 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 2.4)  # rápido no alto, assentando no fim
	var fim := EntradaVolta.de_onde(Vector3(0.0, m.altura(0.0, 0.0), 0.0))
	var pos := VOLTA_DO_ALTO.lerp(fim.origin, e)
	var olhar := fim.origin - fim.basis.z * 100.0
	inicio.cam.global_transform = Transform3D(Basis.looking_at(olhar - pos, Vector3.UP), pos)
	inicio.cam.fov = lerpf(66.0, EntradaVolta.FOV, u)
	var ceu: ShaderMaterial = inicio.env.get_meta("ceu")
	ceu.set_shader_parameter("espaco", lerpf(0.7, 0.0, smoothstep(0.0, 0.4, u)))
	inicio.env.fog_density = lerpf(0.00025, m.nevoa_densidade * 0.6, smoothstep(0.2, 0.8, u))
	_vento.volume_db = lerpf(-10.0, -24.0, u)
	_fogo_mat.set_shader_parameter("calor", 0.0)
	_fogo_mat.set_shader_parameter("clarao", 1.0 - smoothstep(VOLTA_CLARAO, VOLTA_CLARAO + 0.45, t))
	_fogo_mat.set_shader_parameter("sinal", 0.8 * (1.0 - smoothstep(VOLTA_CLARAO, VOLTA_CLARAO + 1.6, t)))
	for n in _nuvens:
		n.look_at(inicio.cam.global_position, Vector3.UP)


func _tremor(q: float) -> Vector3:
	q *= CameraVoo.tremor_fator
	if q <= 0.0:
		return Vector3.ZERO
	return Vector3(sin(t * 61.0) * 0.6 + sin(t * 37.0) * 0.4, sin(t * 53.0) * 0.5 + sin(t * 29.0) * 0.5, sin(t * 47.0)) * q


## Onde fica a linha `i` da malha do chão: fina no meio (~3,5 m entre os pontos, onde o módulo pousa) e cada vez
## mais larga até 9 km, onde a névoa já engoliu tudo. Assim o chão vai até o horizonte sem borda.
static func _chao_x(i: int) -> float:
	var s := float(i) / (CHAO_N - 1) * 2.0 - 1.0
	return CHAO_LONGE * (0.05 * s + 0.95 * s * s * s)


## As alturas, as normais e as cores do chão visto do alto, com a serra e a paisagem ao longe (doc §31).
static func _calcular_chao(m: Mundo) -> Array:
	var n := CHAO_N
	var xs := PackedFloat32Array()
	xs.resize(n)
	for i in n:
		xs[i] = _chao_x(i)
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for j in n:
		for i in n:
			var x := xs[i]
			var z := xs[j]
			hs[j * n + i] = m.altura(x, z)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	vs.resize(n * n)
	ns.resize(n * n)
	cs.resize(n * n)
	for j in n:
		var j0 := maxi(j - 1, 0)
		var j1 := mini(j + 1, n - 1)
		for i in n:
			var i0 := maxi(i - 1, 0)
			var i1 := mini(i + 1, n - 1)
			var k := j * n + i
			var gx := (hs[j * n + i1] - hs[j * n + i0]) / (xs[i1] - xs[i0])
			var gz := (hs[j1 * n + i] - hs[j0 * n + i]) / (xs[j1] - xs[j0])
			var nr := Vector3(-gx, 1.0, -gz).normalized()
			vs[k] = Vector3(xs[i], hs[k], xs[j])
			ns[k] = nr
			cs[k] = m.cor(xs[i], xs[j], hs[k], nr.y)
	var ids := PackedInt32Array()
	ids.resize((n - 1) * (n - 1) * 6)
	var q := 0
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			ids[q] = a
			ids[q + 1] = a + 1
			ids[q + 2] = a + n
			ids[q + 3] = a + 1
			ids[q + 4] = a + n + 1
			ids[q + 5] = a + n
			q += 6
	return [vs, ns, cs, ids]


func _montar_chao(m: Mundo) -> void:
	if _chao_dados.is_empty():
		_chao_dados = _calcular_chao(m)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _chao_dados[0]
	arr[Mesh.ARRAY_NORMAL] = _chao_dados[1]
	arr[Mesh.ARRAY_COLOR] = _chao_dados[2]
	arr[Mesh.ARRAY_INDEX] = _chao_dados[3]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _mat_chao
	_ar_raiz.add_child(mi)
	# o chão além, embaixo da névoa, até o horizonte
	var fora := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60000, 60000)
	fora.mesh = pm
	var mf := StandardMaterial3D.new()
	mf.albedo_color = m.cor_plano.lerp(m.cor_encosta, 0.3)
	mf.roughness = 1.0
	fora.material_override = mf
	fora.position = Vector3(0, -2.0, 0)
	fora.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ar_raiz.add_child(fora)
	if m.agua_nivel > -INF:
		var agua := MeshInstance3D.new()
		var ap := PlaneMesh.new()
		ap.size = Vector2(CHAO_LONGE * 2.0, CHAO_LONGE * 2.0)
		ap.subdivide_width = 16
		ap.subdivide_depth = 16
		agua.mesh = ap
		agua.material_override = Paisagem.material_lago(m)
		agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		agua.position = Vector3(0, m.agua_nivel + (0.03 if m.lagos_de_gelo else 0.0), 0)
		_ar_raiz.add_child(agua)
	# o módulo da descida em escala de verdade: a nave inteira vai junto (o estágio ficou na órbita)
	_nave.scale = Vector3.ONE
	_nave.global_position = Vector3.ZERO
	_nave.escala_efeitos(7.0)


## A poeira que os retrofoguetes levantam do chão quando o módulo chega perto.
func _montar_poeira(m: Mundo) -> void:
	var fumo: Texture2D = load("res://assets/fx/kenney/smoke_04.png")
	var cor := m.cor_plano.lerp(m.nevoa, 0.3).lightened(0.25)
	_poeira = _nave._particulas(_ar_raiz, 220, 3.2, fumo, Color(cor.r, cor.g, cor.b, 0.95), 0.0, 22.0)
	_poeira.position = Vector3(0, 1.0, 0)
	_poeira.visibility_aabb = AABB(Vector3(-160, -10, -160), Vector3(320, 80, 320))
	var pp := _poeira.process_material as ParticleProcessMaterial
	pp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pp.emission_ring_axis = Vector3.UP
	pp.emission_ring_radius = 16.0
	pp.emission_ring_inner_radius = 3.0
	pp.emission_ring_height = 1.0
	pp.direction = Vector3(0, 1, 0)
	pp.spread = 25.0
	pp.initial_velocity_min = 1.0
	pp.initial_velocity_max = 5.0
	pp.radial_velocity_min = 16.0
	pp.radial_velocity_max = 34.0
	pp.damping_min = 5.0
	pp.damping_max = 9.0
	pp.gravity = Vector3(0, 0.8, 0)
	pp.scale_min = 0.6
	pp.scale_max = 1.4
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pp.color_ramp = gt


func _montar_nuvens(m: Mundo) -> void:
	var tex: Texture2D = load("res://assets/fx/kenney/smoke_04.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = m.semente
	var quantas := 34 + int(m.chuva * 20.0)
	var cor := Color(1, 1, 1).lerp(m.nevoa, 0.35)
	if m.chuva > 0.0:
		cor = m.nevoa.darkened(0.1)
	for k in quantas:
		var u := rng.randf()
		var alto := lerpf(650.0, 1050.0, rng.randf())
		# perto do caminho do módulo (que vem de -260, -420 até o centro)
		var ao_longo := Vector3(-260.0, 0, -420.0) * rng.randf_range(0.15, 0.6)
		var p := ao_longo + Vector3(rng.randf_range(-500, 500), alto, rng.randf_range(-500, 500))
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		var tam := rng.randf_range(260.0, 520.0)
		q.size = Vector2(tam, tam * 0.6)
		mi.mesh = q
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.albedo_color = Color(cor.r, cor.g, cor.b, rng.randf_range(0.55, 0.85))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_receive_shadows = true
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = p
		mi.rotation.z = u * TAU
		_ar_raiz.add_child(mi)
		_nuvens.append(mi)


# ---------------------------------------------------------------- a tela pegando fogo

func _montar_fogo() -> void:
	_fogo = ColorRect.new()
	_fogo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fogo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fogo_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float calor = 0.0;
uniform float clarao = 0.0;
uniform float sinal = 0.0;  // quem volta (doc §119): linhas e chuvisco da troca de câmera
uniform float escuro = 0.0;  // o clarão escuro em vez de branco
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float r(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 c = UV - 0.5;
	float borda = smoothstep(0.25, 0.75, length(c * vec2(1.4, 1.0)));
	float chama = r(UV * vec2(6.0, 3.0) + vec2(0.0, -TIME * 3.0)) * 0.6 + r(UV * vec2(14.0, 7.0) + vec2(0.0, -TIME * 6.0)) * 0.4;
	vec3 fogo = mix(vec3(1.0, 0.35, 0.08), vec3(1.0, 0.85, 0.55), chama);
	float a = clamp(max(borda * calor * (0.55 + 0.45 * chama), clarao), 0.0, 1.0);
	vec3 cor = mix(fogo, mix(vec3(1.0, 0.95, 0.85), vec3(0.02, 0.04, 0.05), escuro), clarao);
	float linha = 0.5 + 0.5 * sin(UV.y * 900.0 - TIME * 40.0);
	float chuvisco = h(floor(UV * vec2(240.0, 135.0)) + floor(TIME * 30.0));
	float s = sinal * (0.1 * linha + 0.12 * chuvisco + 0.12 * borda);
	float total = a + s * (1.0 - a);
	vec3 junto = (cor * a + vec3(0.3, 0.75, 0.72) * s * (1.0 - a)) / max(total, 0.0001);
	COLOR = vec4(junto, total);
}
"""
	_fogo_mat.shader = sh
	_fogo.material = _fogo_mat
	inicio.tela.add_child(_fogo)


func _som(nome: String, db: float, tom: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = Som.laco_stream(nome)
	p.volume_db = db
	p.pitch_scale = tom
	p.bus = Preferencias.bus("ambiente")
	add_child(p)
	return p


# ---------------------------------------------------------------- a carga

func _comecar_carga() -> void:
	TerrenoTeste.preparar()
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var arq := String(c["path"])
		if arq.begins_with("res://scripts/"):
			_scripts.append(arq)
	var pedidos: Array[String] = []
	pedidos.append_array(RECURSOS)
	for nome in EnxameNo.NOMES:
		pedidos.append("res://assets/insetos/%s.glb" % nome)
	for p in pedidos:
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			_pedidos.append(p)


## Um passo da carga por quadro: um script compilado, ou a conferência dos modelos; no fim, a cena do jogo.
func _carga() -> void:
	if _carregado:
		return
	if not _scripts.is_empty():
		load(_scripts.pop_back())
		return
	for p in _pedidos:
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	guardados.clear()
	for p in _pedidos:
		guardados.append(ResourceLoader.load_threaded_get(p))  # fica no cache para o jogo
	_pedidos.clear()
	_cena = load(JOGO)
	_carregado = true
	ProvaPouso.nota("DESCIDA: carregado aos %.1f s" % t)


## A cor da cortina do pouso: a da poeira que os retrofoguetes levantam, um pouco mais escura (doc §87). Antes era a
## névoa clareada, quase branca, e a tela parada parecia um branco travado.
static func cor_da_poeira(m: Mundo) -> Color:
	return m.cor_plano.lerp(m.nevoa, 0.3).darkened(0.12)


## Troca a órbita pelo jogo debaixo da cortina. O jogo monta em etapas, parado, um quadro entre as partes pesadas
## (doc §87), com a cortina mostrando o andamento; ela abre quando ele avisa que terminou.
func _trocar() -> void:
	_trocou = true
	var jogo := _cena.instantiate() as Jogo
	jogo.em_etapas = true
	jogo.process_mode = Node.PROCESS_MODE_DISABLED  # o jogo volta a andar no fim da montagem
	jogo.etapa.connect(_cortina.progresso)
	var raiz := get_tree().root
	inicio.visible = false
	raiz.add_child(jogo)  # monta até a primeira etapa; o resto vem nos quadros seguintes
	get_tree().current_scene = jogo
	_cortina.abrir_quando(jogo, 4, 1.3, _foto)
	inicio.queue_free()
