class_name Paisagem
extends Node3D
## O que o planeta põe em volta do chão (doc §30): os lagos (água, ou gelo no planeta gelado), o clima que segue a
## câmera (chuva, neve, poeira, esporos) e a vegetação e as pedras do bioma (`Flora`). Os lagos de água fecham o
## chão para o enxame.

var mundo: Mundo
var cam: Camera3D
var _clima: Array[GPUParticles3D] = []
var flora: Flora
var _chuva_p: GPUParticles3D
var _chuva_t := 0.0
## A força do vento agora (doc §120; desde o relatório §245 em todo bioma): de 0,3 nas calmarias a 1 nas rajadas. A
## chuva fica mais densa e mais torta, a areia e a neve correm mais e mais grossas.
var rajada := 1.0
var _graos_p: GPUParticles3D  # a areia (ou a neve) que pula rente ao chão
## A tempestade do planeta agora, de 0 a 1 (relatório §356, `Eventos`): a rajada fica no máximo e tudo corre mais.
var tempestade := 0.0
var _esporos_p: GPUParticles3D
var _poeira_alfa := 0.0
var _neve_p: GPUParticles3D
var _poeira_p: GPUParticles3D
var _veus: Array[MeshInstance3D] = []  # o que o vento arrasta rente ao chão (`vento_chao.gdshader`)
const CAMADA_VEU := 1 << 19  # (a camada de desenho dos véus: o chão das partículas não os vê)


func montar(m: Mundo, camera: Camera3D, sim: Object, base: Object = null) -> void:
	mundo = m
	cam = camera
	if m.bioma == "padrao":
		return
	var t0 := Time.get_ticks_msec()
	if m.agua_nivel > -INF:
		_lagos(sim, base)
	if m.chuva > 0.0:
		_chuva(m.chuva)
	if m.neve > 0.0:
		_neve(m.neve)
	if m.poeira > 0.0:
		_poeira(m.poeira)
	if m.esporos > 0.0:
		_esporos(m.esporos)
	_vento_do_bioma()
	flora = Flora.new()
	flora.name = "Flora"
	add_child(flora)
	flora.montar(m, sim, base)
	print("PAISAGEM: %s (%s) montada em %d ms, %d plantas e pedras" % [m.nome, m.bioma, Time.get_ticks_msec() - t0, flora.instancias])


func _process(delta: float) -> void:
	if cam == null:
		return
	var p := cam.global_position
	var chao := TerrenoTeste.altura_rapida(p.x, p.z)
	# sob o teto da gruta do cofre não chove nem neva (relatório §352: no gelo, nevava no salão)
	var aberto := mundo == null or not mundo.dentro_da_gruta(p.x, p.z)
	for c in _clima:
		if c.visible != aberto:
			c.visible = aberto
		if c.has_meta("rente"):  # colada no chão embaixo de quem olha
			c.global_position = Vector3(p.x, chao + float(c.get_meta("rente")), p.z)
		else:
			c.global_position = Vector3(p.x, p.y + float(c.get_meta("alto", 0.0)), p.z)
	if not _veus.is_empty():
		var meio := Vector3(snappedf(p.x, 2.0), 0.0, snappedf(p.z, 2.0))  # (de 2 em 2 m: a grade não escorrega no relevo)
		for v in _veus:
			v.global_position = meio
			var mat := v.material_override as ShaderMaterial
			mat.set_shader_parameter("centro", p)
			mat.set_shader_parameter("forca", lerpf(0.45, 1.0, rajada))
	_rajadas(delta)


## O vento em rajadas (doc §120, a J4): três ondas lentas somadas sobem e descem a força, sem repetir tão cedo. Na
## rajada a chuva fica mais densa e mais torta; a areia e a neve rente ao chão, mais grossas e mais rápidas.
func _rajadas(delta: float) -> void:
	_chuva_t += delta
	var t := _chuva_t
	var v := 0.5 * sin(t * TAU / 23.0) + 0.3 * sin(t * TAU / 9.7 + 1.3) + 0.2 * sin(t * TAU / 5.3 + 4.1)
	rajada = clampf(0.62 + 0.55 * v, 0.3, 1.0)
	var ts := tempestade  # (relatório §356: na tempestade, a rajada no máximo e tudo mais rápido)
	rajada = lerpf(rajada, 1.0, ts)
	if _chuva_p:
		_chuva_p.amount_ratio = rajada
		var pm := _chuva_p.process_material as ParticleProcessMaterial
		pm.direction = Vector3(0.05 + 0.35 * rajada + 0.45 * ts, -1.0, 0.03 + 0.15 * rajada + 0.2 * ts)
	if _graos_p:
		_graos_p.amount_ratio = lerpf(0.25, 1.0, rajada)
		_graos_p.speed_scale = lerpf(0.75, 1.15, rajada) * (1.0 + 0.6 * ts)
	if _poeira_p:
		_poeira_p.speed_scale = lerpf(0.6, 1.3, rajada) * (1.0 + 1.2 * ts)
		var mp := (_poeira_p.draw_pass_1 as QuadMesh).material as StandardMaterial3D
		var a := lerpf(_poeira_alfa, 0.45, ts)
		if absf(mp.albedo_color.a - a) > 0.004:
			mp.albedo_color.a = a
	if _neve_p:
		var pn := _neve_p.process_material as ParticleProcessMaterial
		var vento := Vector3(cos(mundo._vento), 0, sin(mundo._vento))
		pn.gravity = vento * lerpf(0.4, 2.6, rajada) * (1.0 + 2.5 * ts) + Vector3(0, -0.6, 0)
		_neve_p.speed_scale = 1.0 + 0.8 * ts
	if _esporos_p:
		_esporos_p.speed_scale = 1.0 + 3.0 * ts


# ---------------------------------------------------------------- os lagos

func _lagos(sim: Object, base: Object) -> void:
	var nivel := mundo.agua_nivel
	var plano := MeshInstance3D.new()
	plano.name = "Lagos"
	var pm := PlaneMesh.new()
	pm.size = Vector2(Longe.ATE * 2.0, Longe.ATE * 2.0)  # também os lagos da paisagem ao longe
	pm.subdivide_width = 16
	pm.subdivide_depth = 16
	plano.mesh = pm
	plano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plano.material_override = material_lago(mundo)
	if mundo.lagos_de_gelo:
		plano.position = Vector3(0, nivel + 0.03, 0)  # gelo liso por cima do chão plano dos lagos
	else:
		plano.position = Vector3(0, nivel, 0)
		_fechar_lagos(sim, base, nivel)
	add_child(plano)


## O material dos lagos: gelo liso, ou a água (`agua.gdshader`). A descida usa o mesmo.
static func material_lago(m: Mundo) -> Material:
	if m.lagos_de_gelo:
		# o gelo liso, furado nas crateras das bocas dos ninhos (relatório §243)
		var gelo := ShaderMaterial.new()
		gelo.shader = load("res://scripts/mundo/lago_gelo.gdshader")
		var furos: Array[Vector4] = []
		for b: Array in m.bocas_com_cratera():
			if furos.size() < 12:
				var r := float(b[3]) * 0.85
				furos.append(Vector4(float(b[0]), float(b[1]), r * r, 0.0))
		gelo.set_shader_parameter("furos", furos)
		gelo.set_shader_parameter("n_furos", furos.size())
		m.furar_fendas(gelo)
		return gelo
	var agua := ShaderMaterial.new()
	agua.shader = load("res://scripts/mundo/agua.gdshader")
	agua.set_shader_parameter("cor_raso", m.cor_plano.lerp(Color(0.3, 0.45, 0.42), 0.5))
	agua.set_shader_parameter("cor_fundo", Color(0.03, 0.07, 0.08))
	agua.set_shader_parameter("chuva", m.chuva)
	m.furar_fendas(agua)
	return agua


const LONGE_LAGO := Num.TERRITORIO + 4.0  # fora disso o chão do enxame já está fechado
## A água mais funda que isto fecha o chão do enxame (relatório §167, pedido dele): os insetos comuns têm a cabeça a
## uns 1 m do chão e atravessam o raso, como a sonda. Antes eram 0,25 m, e o alagado virava um labirinto de ilhas.
const FUNDO_FECHA := 1.0


## Fecha para o enxame as células de 2 m na água funda, mais que `FUNDO_FECHA` (a grade do enxame é a de
## `Jogo._montar_enxame`).
func _fechar_lagos(sim: Object, base: Object, nivel: float) -> void:
	var passo := 2.0
	var n := int(Base.LADO / passo)
	var fechadas := 0
	for j in n:
		for i in n:
			var x := Base.ORIGEM + (i + 0.5) * passo
			var z := Base.ORIGEM + (j + 0.5) * passo
			if x * x + z * z > LONGE_LAGO * LONGE_LAGO:
				continue  # fora do território o chão já está fechado
			if TerrenoTeste.altura_rapida(x, z) < nivel - FUNDO_FECHA:
				if sim:
					sim.call("bloquear", x - 0.9, z - 0.9, x + 0.9, z + 0.9, true)
				if base:
					base.call("fechar_chao", x - 0.9, z - 0.9, x + 0.9, z + 0.9)
				fechadas += 1
	print("PAISAGEM: %d células de lago fechadas ao enxame" % fechadas)


# ---------------------------------------------------------------- o clima

func _particulas(qtd: int, vida: float, caixa: Vector3, alto: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = qtd
	p.lifetime = vida
	p.preprocess = vida
	p.local_coords = false
	p.visibility_aabb = AABB(-caixa - Vector3(0, 30, 0), caixa * 2.0 + Vector3(0, 60, 0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.set_meta("alto", alto)
	add_child(p)
	_clima.append(p)
	return p


## `some_ate`: perto da câmera a partícula some (até lá invisível, inteira ao dobro mais 1 m). O clima nasce numa caixa
## em volta da câmera, e um esporo aceso que passava colado nela virava uma bola branca enorme por um instante, ainda
## mais com o robô voando (doc §38.3).
func _mat_particula(cor: Color, brilho := 0.0, textura: Texture2D = null, some_ate := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if some_ate > 0.0:
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = some_ate
		mat.distance_fade_max_distance = some_ate * 2.0 + 1.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = cor
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.disable_receive_shadows = true
	if textura:
		mat.albedo_texture = textura
	if brilho > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(cor.r, cor.g, cor.b)
		mat.emission_energy_multiplier = brilho
	return mat


func _chuva(forca: float) -> void:
	var caixa := Vector3(28, 1, 28)
	var p := _particulas(int(5000 * forca), 1.0, caixa, 14.0)
	_chuva_p = p
	# (§245) a gota some no chão, e lá respinga
	_chao_das_particulas()
	var resp := _particulas(int(2600 * forca), 0.32, caixa, 0.0)
	resp.emitting = false
	resp.set_meta("alto", -1000.0)  # (o respingo nasce onde a gota bateu: o lugar dele não importa)
	resp.visibility_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	var pr := ParticleProcessMaterial.new()
	pr.direction = Vector3.UP
	pr.spread = 55.0
	pr.initial_velocity_min = 0.9
	pr.initial_velocity_max = 2.2
	pr.gravity = Vector3(0, -9.8, 0)
	pr.scale_min = 0.5
	pr.scale_max = 1.2
	var alfa_r := Gradient.new()
	alfa_r.set_color(0, Color(1, 1, 1, 1))
	alfa_r.set_color(1, Color(1, 1, 1, 0))
	var rampa_r := GradientTexture1D.new()
	rampa_r.gradient = alfa_r
	pr.color_ramp = rampa_r
	resp.process_material = pr
	var qr := QuadMesh.new()
	qr.size = Vector2(0.05, 0.05)
	qr.material = _mat_particula(Color(0.82, 0.88, 0.92, 0.45), 0.0, load("res://assets/fx/kenney/circle_05.png"), 0.6)
	resp.draw_pass_1 = qr
	p.sub_emitter = p.get_path_to(resp)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa
	pm.direction = Vector3(0.12, -1, 0.06)
	pm.spread = 2.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 28.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.particle_flag_align_y = true
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	pm.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
	pm.sub_emitter_amount_at_collision = 1
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.55)
	var mat := _mat_particula(Color(0.78, 0.84, 0.9, 0.18), 0.0, null, 1.5)  # (a gota colada na câmera virava um risco enorme)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	q.material = mat
	p.draw_pass_1 = q


func _neve(forca: float) -> void:
	var caixa := Vector3(30, 2, 30)
	var p := _particulas(int(5200 * forca), 7.0, caixa, 12.0)
	_neve_p = p
	_chao_das_particulas()
	var pm := ParticleProcessMaterial.new()
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa
	pm.direction = Vector3(0.6, -1, 0.2)
	pm.spread = 15.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0.8, -0.6, 0.3)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.9
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.35
	pm.scale_max = 1.6
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.2)
	q.material = _mat_particula(Color(0.97, 0.98, 1.0, 1.0), 0.0, load("res://assets/fx/kenney/circle_05.png"), 0.8)
	p.draw_pass_1 = q


func _poeira(forca: float) -> void:
	var caixa := Vector3(60, 4, 60)
	var p := _particulas(int(50 * forca), 12.0, caixa, 2.0)
	_poeira_p = p
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa
	var vento := Vector3(cos(mundo._vento), 0, sin(mundo._vento))
	pm.direction = vento
	pm.spread = 10.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 5.0
	pm.gravity = Vector3.ZERO
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = 0.7
	pm.scale_max = 1.6
	var alfa := Gradient.new()
	alfa.set_color(0, Color(1, 1, 1, 0))
	alfa.set_color(1, Color(1, 1, 1, 0))
	alfa.add_point(0.3, Color(1, 1, 1, 1))
	alfa.add_point(0.7, Color(1, 1, 1, 1))
	var rampa := GradientTexture1D.new()
	rampa.gradient = alfa
	pm.color_ramp = rampa
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(14, 7)
	var cor := mundo.nevoa
	q.material = _mat_particula(Color(cor.r, cor.g, cor.b, 0.13), 0.0, load("res://assets/fx/kenney/smoke_04.png"), 4.0)
	_poeira_alfa = 0.13
	p.draw_pass_1 = q


## O vento de cada bioma rente ao chão (relatório §245; antes, no deserto, eram fiapos retos correndo a um palmo do
## chão, doc §122): os véus do `vento_chao.gdshader` (a areia em fios, a neve solta, a névoa baixa) e, no deserto e no
## gelo, os grãos que pulam e quicam no chão com o vento.
func _vento_do_bioma() -> void:
	match mundo.bioma:
		"deserto":
			var areia := mundo.cor_plano.lightened(0.38)
			_veu(areia, [
				{"linhas": true, "sobre": 0.04, "alfa": 0.85, "velocidade": 8.0, "escala": 6.0, "alonga": 9.0, "espessura": 0.1,
					"fios": 0.5, "macio": 0.12, "torce": 0.6, "torce_escala": 6.0, "fase": 0.0, "calma": 0.15},
				{"linhas": true, "sobre": 0.16, "alfa": 0.6, "velocidade": 10.5, "escala": 4.0, "alonga": 10.0, "espessura": 0.12,
					"fios": 0.52, "macio": 0.14, "torce": 1.0, "torce_escala": 4.0, "fase": 0.31, "calma": 0.15},
				{"sobre": 0.45, "alfa": 0.2, "velocidade": 12.0, "escala": 1.4, "alonga": 6.0, "fios": 0.55, "macio": 0.25,
					"torce": 2.5, "torce_escala": 2.0, "fase": 0.67, "calma": 0.1},
			])
			_graos(1400, areia, Vector2(5.0, 9.0), 0.1)
		"gelo":
			# a neve solta: os fios rente ao chão e, por cima, o véu branco que corre e esconde o chão em ondas (no
			# branco, o que se vê é ele passando pelas pedras e pelas sombras)
			var neve := Color(0.95, 0.97, 1.0)
			_veu(neve, [
				{"linhas": true, "sobre": 0.04, "alfa": 0.9, "velocidade": 6.5, "escala": 5.0, "alonga": 9.0, "espessura": 0.12,
					"fios": 0.48, "macio": 0.14, "torce": 0.8, "torce_escala": 5.0, "fase": 0.11, "calma": 0.2},
				{"sobre": 0.35, "alfa": 0.6, "velocidade": 8.5, "escala": 1.8, "alonga": 5.0, "fios": 0.5, "macio": 0.25,
					"torce": 2.2, "torce_escala": 2.5, "fase": 0.47, "calma": 0.35, "encosta": 0.6},
				{"sobre": 1.1, "alfa": 0.32, "velocidade": 10.0, "escala": 1.0, "alonga": 4.0, "fios": 0.52, "macio": 0.3,
					"torce": 3.0, "torce_escala": 1.5, "fase": 0.83, "calma": 0.3, "encosta": 1.2},
			])
			_graos(900, neve, Vector2(4.0, 7.0), 0.08)
		"alagado":
			var nevoa := mundo.nevoa.lerp(Color(0.88, 0.92, 0.92), 0.45)
			_veu(nevoa, [
				{"sobre": 0.4, "alfa": 0.48, "velocidade": 0.9, "escala": 0.45, "alonga": 2.5, "fios": 0.42, "macio": 0.35,
					"torce": 4.0, "torce_escala": 0.8, "fase": 0.2, "calma": 0.6, "encosta": 0.8},
				{"sobre": 1.4, "alfa": 0.3, "velocidade": 0.6, "escala": 0.3, "alonga": 2.0, "fios": 0.45, "macio": 0.35,
					"torce": 6.0, "torce_escala": 0.6, "fase": 0.73, "calma": 0.6, "encosta": 1.5},
			], 55.0)
		"floresta":
			var nevoa := mundo.nevoa.lerp(Color(0.7, 0.85, 0.85), 0.35)
			_veu(nevoa, [
				{"sobre": 0.4, "alfa": 0.38, "velocidade": 0.6, "escala": 0.4, "alonga": 2.2, "fios": 0.44, "macio": 0.35,
					"torce": 4.0, "torce_escala": 0.8, "fase": 0.4, "calma": 0.6, "encosta": 0.8},
				{"sobre": 1.6, "alfa": 0.22, "velocidade": 0.4, "escala": 0.28, "alonga": 2.0, "fios": 0.46, "macio": 0.35,
					"torce": 6.0, "torce_escala": 0.6, "fase": 0.9, "calma": 0.6, "encosta": 1.5},
			], 55.0)


static var _ruido: NoiseTexture2D


## O ruído dos véus: liso, sem emenda, com mipmaps (de longe os fios viram névoa em vez de chiar).
static func _ruido_vento() -> NoiseTexture2D:
	if _ruido == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.012
		fn.fractal_octaves = 4
		_ruido = NoiseTexture2D.new()
		_ruido.width = 512
		_ruido.height = 512
		_ruido.seamless = true
		_ruido.generate_mipmaps = true
		_ruido.noise = fn
	return _ruido


## As camadas do véu rente ao chão, uma grade de `raio` em volta de quem olha (`_process` a leva de 2 em 2 m).
func _veu(cor: Color, camadas: Array, raio := 45.0) -> void:
	var alt := TerrenoTeste.textura_altura()
	if alt == null:
		return
	var malha := PlaneMesh.new()
	malha.size = Vector2(raio * 2.0 + 8.0, raio * 2.0 + 8.0)
	malha.subdivide_width = int(raio)
	malha.subdivide_depth = int(raio)
	var vento := Vector2(cos(mundo._vento), sin(mundo._vento))
	var shader: Shader = load("res://scripts/mundo/vento_chao.gdshader")
	for c: Dictionary in camadas:
		var mi := MeshInstance3D.new()
		mi.name = "Veu"
		mi.mesh = malha
		mi.layers = CAMADA_VEU
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-raio - 8.0, -400.0, -raio - 8.0), Vector3(raio * 2.0 + 16.0, 800.0, raio * 2.0 + 16.0))
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("altura", alt)
		mat.set_shader_parameter("alt_origem", Vector2(TerrenoTeste.ORIGEM - 0.5 * TerrenoTeste.PASSO, TerrenoTeste.ORIGEM - 0.5 * TerrenoTeste.PASSO))
		mat.set_shader_parameter("alt_lado", TerrenoTeste.LADO)
		mat.set_shader_parameter("ruido", _ruido_vento())
		mat.set_shader_parameter("raio", raio)
		mat.set_shader_parameter("vento", vento)
		mat.set_shader_parameter("cor", cor)
		for chave: String in c:
			mat.set_shader_parameter(chave, c[chave])
		if "--veu-teste" in OS.get_cmdline_user_args():
			mat.set_shader_parameter("cor", Color.RED)
			mat.set_shader_parameter("alfa", 3.0)
			mat.set_shader_parameter("calma", 1.0)
		mi.material_override = mat
		add_child(mi)
		_veus.append(mi)


## O chão que as partículas do clima enxergam (relatório §245): o relevo, as pedras, as plantas e a água em volta de
## quem olha, num mapa de altura que segue a câmera. A chuva e a neve somem nele (a chuva respinga) e os grãos de
## areia quicam.
var _chao_p: GPUParticlesCollisionHeightField3D


func _chao_das_particulas() -> void:
	if _chao_p:
		return
	_chao_p = GPUParticlesCollisionHeightField3D.new()
	_chao_p.size = Vector3(64, 120, 64)
	_chao_p.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	_chao_p.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	_chao_p.follow_camera_enabled = true
	_chao_p.heightfield_mask = 0xFFFFF & ~CAMADA_VEU
	add_child(_chao_p)


## Os grãos (de areia ou de neve) que o vento leva aos pulos rente ao chão: nascem numa caixa em volta de quem olha,
## saem quase deitados na direção do vento, caem e quicam no chão (`_chao_das_particulas`), e o tamanho é o de um
## risquinho esticado na velocidade.
func _graos(qtd: int, cor: Color, vel: Vector2, largura: float) -> void:
	_chao_das_particulas()
	var caixa := Vector3(16, 1.2, 16)
	var p := _particulas(qtd, 1.8, caixa, 0.0)
	p.set_meta("rente", 0.9)
	p.collision_base_size = 0.02
	_graos_p = p
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa
	var vento := Vector3(cos(mundo._vento), 0, sin(mundo._vento))
	pm.direction = (vento + Vector3(0, 0.22, 0)).normalized()
	pm.spread = 9.0
	pm.initial_velocity_min = vel.x
	pm.initial_velocity_max = vel.y
	pm.gravity = vento * 2.5 + Vector3(0, -7.0, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_noise_scale = 2.5
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
	pm.collision_bounce = 0.35
	pm.collision_friction = 0.15
	pm.particle_flag_align_y = true
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	var alfa := Gradient.new()
	alfa.set_color(0, Color(1, 1, 1, 0))
	alfa.set_color(1, Color(1, 1, 1, 0))
	alfa.add_point(0.15, Color(1, 1, 1, 1))
	alfa.add_point(0.75, Color(1, 1, 1, 1))
	var rampa := GradientTexture1D.new()
	rampa.gradient = alfa
	pm.color_ramp = rampa
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(largura * 0.25, largura * 1.6)
	var mat := _mat_particula(Color(cor.r, cor.g, cor.b, 0.75), 0.0, load("res://assets/fx/kenney/circle_05.png"), 0.8)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	q.material = mat
	p.draw_pass_1 = q


func _esporos(forca: float) -> void:
	var caixa := Vector3(35, 6, 35)
	var p := _particulas(int(700 * forca), 9.0, caixa, 3.0)
	_esporos_p = p
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3(0, 0.05, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 4.0
	pm.hue_variation_min = -0.12
	pm.hue_variation_max = 0.12
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var alfa := Gradient.new()
	alfa.set_color(0, Color(1, 1, 1, 0))
	alfa.set_color(1, Color(1, 1, 1, 0))
	alfa.add_point(0.2, Color(1, 1, 1, 1))
	alfa.add_point(0.8, Color(1, 1, 1, 1))
	var rampa := GradientTexture1D.new()
	rampa.gradient = alfa
	pm.color_ramp = rampa
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	q.material = _mat_particula(Color(0.5, 1.0, 0.85, 0.9), 3.0, load("res://assets/fx/kenney/circle_05.png"), 2.5)
	p.draw_pass_1 = q
