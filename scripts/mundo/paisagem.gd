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
var rajada := 1.0  # a força da chuva agora (doc §120): de 0,3 nas calmarias a 1 nas rajadas
var _areia_p: GPUParticles3D
const AREIA_CALMA := 0.36  # a areia soprada usa tanto das partículas (a tempestade do jogo antigo usava todas)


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
	if m.bioma == "deserto":
		_areia()
	if m.esporos > 0.0:
		_esporos(m.esporos)
	flora = Flora.new()
	flora.name = "Flora"
	add_child(flora)
	flora.montar(m, sim, base)
	print("PAISAGEM: %s (%s) montada em %d ms, %d plantas e pedras" % [m.nome, m.bioma, Time.get_ticks_msec() - t0, flora.instancias])


func _process(delta: float) -> void:
	if cam == null:
		return
	var p := cam.global_position
	for c in _clima:
		if c.has_meta("rente"):  # colada no chão embaixo de quem olha
			c.global_position = Vector3(p.x, mundo.altura(p.x, p.z) + float(c.get_meta("rente")), p.z)
		else:
			c.global_position = Vector3(p.x, p.y + float(c.get_meta("alto", 0.0)), p.z)
	if _chuva_p:
		_rajadas(delta)


## A chuva em rajadas (doc §120, a J4): três ondas lentas somadas sobem e descem a força, sem repetir tão cedo; na
## rajada a chuva fica mais densa e mais torta.
func _rajadas(delta: float) -> void:
	_chuva_t += delta
	var t := _chuva_t
	var v := 0.5 * sin(t * TAU / 23.0) + 0.3 * sin(t * TAU / 9.7 + 1.3) + 0.2 * sin(t * TAU / 5.3 + 4.1)
	rajada = clampf(0.62 + 0.55 * v, 0.3, 1.0)
	_chuva_p.amount_ratio = rajada
	var pm := _chuva_p.process_material as ParticleProcessMaterial
	pm.direction = Vector3(0.05 + 0.35 * rajada, -1.0, 0.03 + 0.15 * rajada)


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
		return gelo
	var agua := ShaderMaterial.new()
	agua.shader = load("res://scripts/mundo/agua.gdshader")
	agua.set_shader_parameter("cor_raso", m.cor_plano.lerp(Color(0.3, 0.45, 0.42), 0.5))
	agua.set_shader_parameter("cor_fundo", Color(0.03, 0.07, 0.08))
	agua.set_shader_parameter("chuva", m.chuva)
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
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa
	pm.direction = Vector3(0.12, -1, 0.06)
	pm.spread = 2.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 28.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.particle_flag_align_y = true
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.55)
	var mat := _mat_particula(Color(0.78, 0.84, 0.9, 0.18))
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	q.material = mat
	p.draw_pass_1 = q


func _neve(forca: float) -> void:
	var caixa := Vector3(30, 2, 30)
	var p := _particulas(int(3500 * forca), 7.0, caixa, 12.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa
	pm.direction = Vector3(0.6, -1, 0.2)
	pm.spread = 15.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0.8, -0.6, 0.3)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.1)
	q.material = _mat_particula(Color(0.95, 0.97, 1.0, 0.9), 0.0, load("res://assets/fx/kenney/circle_05.png"), 0.8)
	p.draw_pass_1 = q


func _poeira(forca: float) -> void:
	var caixa := Vector3(60, 4, 60)
	var p := _particulas(int(50 * forca), 12.0, caixa, 2.0)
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
	p.draw_pass_1 = q


## A areia soprada rente ao chão (doc §122, a J3): fiapos finos e compridos correndo com o vento, em volta de quem
## olha, a um palmo do chão.
func _areia() -> void:
	var caixa := Vector3(20, 0.2, 20)
	var p := _particulas(900, 2.2, caixa, 0.0)
	p.amount_ratio = AREIA_CALMA
	_areia_p = p
	p.set_meta("rente", 0.3)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa
	var vento := Vector3(cos(mundo._vento), 0, sin(mundo._vento))
	pm.direction = vento
	pm.spread = 3.0
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 12.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var alfa := Gradient.new()
	alfa.set_color(0, Color(1, 1, 1, 0))
	alfa.set_color(1, Color(1, 1, 1, 0))
	alfa.add_point(0.25, Color(1, 1, 1, 1))
	alfa.add_point(0.7, Color(1, 1, 1, 1))
	var rampa := GradientTexture1D.new()
	rampa.gradient = alfa
	pm.color_ramp = rampa
	p.process_material = pm
	# o fiapo: duas tiras em cruz, uma deitada e uma em pé, as duas compridas na direção do vento (o vento não muda,
	# e as partículas não giram: a malha já vem virada)
	var cor := mundo.cor_plano.lightened(0.22)
	var mat := _mat_particula(Color(cor.r, cor.g, cor.b, 0.24), 0.0, null, 1.2)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lado := Vector3(-vento.z, 0, vento.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	for larg: Vector3 in [lado * 0.02, Vector3(0, 0.02, 0)]:
		var a := -vento * 0.7 - larg
		var b := vento * 0.7 - larg
		var c := vento * 0.7 + larg
		var d := -vento * 0.7 + larg
		for v in [a, b, c, a, c, d]:
			st.add_vertex(v)
	var fiapo := st.commit()
	fiapo.surface_set_material(0, mat)
	p.draw_pass_1 = fiapo


func _esporos(forca: float) -> void:
	var caixa := Vector3(35, 6, 35)
	var p := _particulas(int(700 * forca), 9.0, caixa, 3.0)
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
