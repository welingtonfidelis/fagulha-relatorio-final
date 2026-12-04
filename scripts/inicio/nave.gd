class_name Nave
extends Node3D
## A nave da órbita (doc §30.1): o módulo de pouso (o mesmo que fica no meio da base: branco, faixa laranja,
## cone, prato) preso pelo nariz ao estágio de órbita (folha dourada, dois painéis solares, o motor grande). Na
## descida o módulo se solta (`soltar`), vira o escudo térmico para a frente e desce sozinho; o escudo esquenta
## (`calor`) e solta plasma; perto do chão os retrofoguetes acendem (`retro`).
## Eixo: o módulo tem o escudo para -Y e o estágio fica em +Y, com o bocal do motor para +Y.

var modulo: Node3D
var estagio: Node3D
var _escudo_mat: StandardMaterial3D
var _plasma: GPUParticles3D
var _rastro: GPUParticles3D
var _retro: Array[GPUParticles3D] = []
var _chamas: Array[MeshInstance3D] = []
var _rcs: Array[GPUParticles3D] = []
var _motor: GPUParticles3D
var _luz_escudo: OmniLight3D
var _janela: OmniLight3D


func _ready() -> void:
	var branco := _mat(Color(0.82, 0.83, 0.85), 0.45, 0.35)
	var escuro := _mat(Color(0.18, 0.19, 0.21), 0.6, 0.45)
	var laranja := _mat(Color(0.95, 0.45, 0.12), 0.2, 0.5, Color(0.9, 0.35, 0.05) * 0.6)
	var ouro := _mat(Color(0.85, 0.6, 0.24), 0.3, 1.0)
	var painel := _mat(Color(0.05, 0.09, 0.2), 0.22, 0.7, Color(0.05, 0.12, 0.3) * 0.4)
	var moldura := _mat(Color(0.6, 0.62, 0.65), 0.4, 0.8)
	modulo = Node3D.new()
	modulo.name = "Modulo"
	add_child(modulo)
	estagio = Node3D.new()
	estagio.name = "Estagio"
	add_child(estagio)
	# ---- o módulo (as medidas do da base, em 1:10)
	_escudo_mat = _mat(Color(0.12, 0.1, 0.09), 0.85, 0.1)
	_escudo_mat.emission_enabled = true
	_escudo_mat.emission = Color(1.0, 0.45, 0.12)
	_escudo_mat.emission_energy_multiplier = 0.0
	var escudo := SphereMesh.new()
	escudo.radius = 0.4
	escudo.height = 0.24
	escudo.is_hemisphere = false
	_peca(modulo, escudo, _escudo_mat, Vector3(0, -0.02, 0))
	_peca(modulo, _cilindro(0.29, 0.35, 0.44), branco, Vector3(0, 0.24, 0))
	_peca(modulo, _cilindro(0.352, 0.352, 0.03, 24), laranja, Vector3(0, 0.1, 0))
	_peca(modulo, _cilindro(0.09, 0.29, 0.16), branco, Vector3(0, 0.54, 0))
	_peca(modulo, _cilindro(0.005, 0.005, 0.3, 6), escuro, Vector3(0.05, 0.62, 0))
	var prato := SphereMesh.new()
	prato.radius = 0.05
	prato.height = 0.035
	_peca(modulo, prato, branco, Vector3(-0.06, 0.58, 0.03), Vector3(0.6, 0, 0.3))
	# as pernas recolhidas, coladas no casco
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var dir := Vector3(sin(a), 0, cos(a))
		_peca(modulo, _caixa(Vector3(0.035, 0.36, 0.035)), escuro, dir * 0.345 + Vector3(0, 0.24, 0), Vector3(0, a, 0))
		_peca(modulo, _cilindro(0.045, 0.05, 0.02), escuro, dir * 0.36 + Vector3(0, 0.05, 0))
	# a porta (com a luz de dentro: o robô está lá)
	_peca(modulo, _caixa(Vector3(0.16, 0.22, 0.02)), _mat(Color(0.1, 0.1, 0.12), 0.5, 0.4, Color(1.0, 0.55, 0.2) * 0.6), Vector3(0, 0.22, 0.335))
	_janela = OmniLight3D.new()
	_janela.light_color = Color(1.0, 0.6, 0.3)
	_janela.light_energy = 0.4
	_janela.omni_range = 0.8
	_janela.position = Vector3(0, 0.25, 0.45)
	modulo.add_child(_janela)
	# ---- o estágio de órbita, preso no nariz do módulo
	_peca(estagio, _cilindro(0.12, 0.09, 0.1), escuro, Vector3(0, 0.67, 0))
	_peca(estagio, _cilindro(0.3, 0.3, 0.9, 20), ouro, Vector3(0, 1.17, 0))
	for y in [0.75, 1.17, 1.59]:
		_peca(estagio, _cilindro(0.31, 0.31, 0.04, 20), moldura, Vector3(0, y, 0))
	_peca(estagio, _cilindro(0.18, 0.3, 0.12), escuro, Vector3(0, 1.68, 0))
	# o bocal do motor
	_peca(estagio, _cilindro(0.22, 0.09, 0.32, 20), _mat(Color(0.25, 0.22, 0.2), 0.4, 0.9), Vector3(0, 1.9, 0))
	# os painéis solares, em duas asas
	for lado in [-1.0, 1.0]:
		_peca(estagio, _cilindro(0.015, 0.015, 0.5, 6), moldura, Vector3(lado * 0.52, 1.17, 0), Vector3(0, 0, PI * 0.5))
		for seg in 3:
			var x: float = lado * (0.88 + seg * 0.62)
			_peca(estagio, _caixa(Vector3(0.6, 0.012, 0.52)), painel, Vector3(x, 1.17, 0))
			_peca(estagio, _caixa(Vector3(0.6, 0.016, 0.02)), moldura, Vector3(x, 1.17, 0.26))
			_peca(estagio, _caixa(Vector3(0.6, 0.016, 0.02)), moldura, Vector3(x, 1.17, -0.26))
			_peca(estagio, _caixa(Vector3(0.02, 0.016, 0.52)), moldura, Vector3(x + lado * 0.3, 1.17, 0))
	# a antena de alto ganho
	_peca(estagio, _cilindro(0.01, 0.01, 0.35, 6), moldura, Vector3(0, 1.17, -0.45), Vector3(PI * 0.5, 0, 0))
	var antena := SphereMesh.new()
	antena.radius = 0.2
	antena.height = 0.08
	_peca(estagio, antena, branco, Vector3(0, 1.17, -0.66), Vector3(PI * 0.5, 0, 0))
	var pisca := OmniLight3D.new()
	pisca.light_color = Color(1.0, 0.2, 0.1)
	pisca.light_energy = 0.0
	pisca.omni_range = 0.6
	pisca.position = Vector3(0, 1.65, 0.32)
	pisca.name = "Pisca"
	estagio.add_child(pisca)
	_efeitos()


func _process(_delta: float) -> void:
	var pisca := estagio.get_node_or_null("Pisca") as OmniLight3D
	if pisca:
		pisca.light_energy = 2.0 if fmod(Time.get_ticks_msec() / 1000.0, 1.8) < 0.12 else 0.0


## O módulo se separa: o estágio vira filho do pai da nave, deriva para trás e gira devagar.
func soltar() -> Vector3:
	var pai := get_parent()
	var t := estagio.global_transform
	remove_child(estagio)
	pai.add_child(estagio)
	estagio.global_transform = t
	for r in _rcs:
		r.emitting = true
	return estagio.global_transform.basis.y


## 0 frio, 1 em brasa: o escudo acende e o plasma corre para trás.
func calor(q: float) -> void:
	_escudo_mat.emission_energy_multiplier = q * 6.0
	_plasma.emitting = q > 0.08
	_plasma.amount_ratio = clampf(q, 0.05, 1.0)
	_rastro.emitting = q > 0.25
	_luz_escudo.light_energy = q * 4.0


## Dentro do ar a nave fica em escala de verdade: o rastro (no mundo) cresce junto.
func escala_efeitos(f: float) -> void:
	var q := _rastro.draw_pass_1 as QuadMesh
	q.size *= f
	var pr := _rastro.process_material as ParticleProcessMaterial
	pr.initial_velocity_max *= f


func retro(ligado: bool) -> void:
	for r in _retro:
		r.emitting = ligado
	for c in _chamas:
		c.visible = ligado


func motor(ligado: bool) -> void:
	_motor.emitting = ligado


# ---------------------------------------------------------------- os efeitos

func _efeitos() -> void:
	var fogo: Texture2D = load("res://assets/fx/kenney/fire_01.png")
	var fumo: Texture2D = load("res://assets/fx/kenney/smoke_04.png")
	var luz: Texture2D = load("res://assets/fx/kenney/light_01.png")
	# o plasma: língua de fogo que nasce no escudo e corre por cima do casco (+Y do módulo)
	_plasma = _particulas(modulo, 260, 0.45, fogo, Color(1.0, 0.55, 0.25), 5.0, 0.55)
	_plasma.position = Vector3(0, -0.06, 0)
	var pm := _plasma.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 0.42
	pm.emission_ring_inner_radius = 0.2
	pm.emission_ring_height = 0.02
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 18.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 5.5
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	_plasma.local_coords = true
	# o rastro comprido, no mundo
	_rastro = _particulas(modulo, 220, 1.6, luz, Color(1.0, 0.65, 0.35), 3.0, 1.2)
	_rastro.position = Vector3(0, 0.2, 0)
	var pr := _rastro.process_material as ParticleProcessMaterial
	pr.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pr.emission_sphere_radius = 0.3
	pr.initial_velocity_min = 0.0
	pr.initial_velocity_max = 0.3
	pr.scale_min = 0.8
	pr.scale_max = 1.6
	_luz_escudo = OmniLight3D.new()
	_luz_escudo.light_color = Color(1.0, 0.5, 0.2)
	_luz_escudo.light_energy = 0.0
	_luz_escudo.omni_range = 3.0
	_luz_escudo.position = Vector3(0, -0.4, 0)
	modulo.add_child(_luz_escudo)
	# os retrofoguetes: quatro jatos para baixo, entre as pernas
	for k in 4:
		var a := k * PI * 0.5
		var r := _particulas(modulo, 90, 0.3, luz, Color(1.0, 0.72, 0.45), 4.0, 0.42)
		r.position = Vector3(sin(a) * 0.25, -0.05, cos(a) * 0.25)
		var prr := r.process_material as ParticleProcessMaterial
		prr.direction = Vector3(0, -1, 0)
		prr.spread = 5.0
		prr.initial_velocity_min = 6.0
		prr.initial_velocity_max = 8.0
		r.local_coords = true
		_retro.append(r)
		# a chama: um cone aceso, mais quente no bocal e sumindo na ponta
		var chama := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.06
		cone.bottom_radius = 0.012
		cone.height = 0.75
		cone.radial_segments = 12
		cone.rings = 1
		chama.mesh = cone
		chama.material_override = _mat_chama()
		chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chama.position = r.position + Vector3(0, -0.4, 0)
		chama.visible = false
		modulo.add_child(chama)
		_chamas.append(chama)
	# o motor do estágio
	_motor = _particulas(estagio, 120, 0.5, fogo, Color(0.6, 0.75, 1.0), 4.0, 0.45)
	_motor.position = Vector3(0, 2.05, 0)
	var pmo := _motor.process_material as ParticleProcessMaterial
	pmo.direction = Vector3(0, 1, 0)
	pmo.spread = 5.0
	pmo.initial_velocity_min = 4.0
	pmo.initial_velocity_max = 6.0
	_motor.local_coords = true
	# os jatinhos de manobra (RCS), que soltam a nave
	for lado in [-1.0, 1.0]:
		var r := _particulas(modulo, 24, 0.6, fumo, Color(0.9, 0.92, 0.95), 0.0, 0.18)
		r.position = Vector3(lado * 0.3, 0.5, 0)
		r.one_shot = true
		var prc := r.process_material as ParticleProcessMaterial
		prc.direction = Vector3(lado, 0.3, 0)
		prc.spread = 20.0
		prc.initial_velocity_min = 1.5
		prc.initial_velocity_max = 2.5
		_rcs.append(r)


var _chama_mat: ShaderMaterial


func _mat_chama() -> ShaderMaterial:
	if _chama_mat:
		return _chama_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float v = UV.y;  // 0 no bocal, 1 na ponta
	float borda = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float pulso = 0.85 + 0.15 * sin(TIME * 70.0 + UV.x * 18.0);
	vec3 cor = mix(vec3(1.0, 0.95, 0.85), vec3(1.0, 0.45, 0.12), smoothstep(0.0, 0.6, v));
	ALBEDO = cor * (1.0 - v) * (1.0 - v) * borda * borda * pulso * 2.2;
}
"""
	_chama_mat = ShaderMaterial.new()
	_chama_mat.shader = sh
	return _chama_mat


func _particulas(pai: Node3D, qtd: int, vida: float, tex: Texture2D, cor: Color, brilho: float, tam: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = qtd
	p.lifetime = vida
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3.ZERO
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.6))
	curva.add_point(Vector2(1, 1.4))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if brilho > 0.0 else BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	mat.albedo_color = cor * (1.0 + brilho * 0.3) if brilho > 0.0 else cor
	mat.disable_receive_shadows = true
	q.material = mat
	p.draw_pass_1 = q
	pai.add_child(p)
	return p


# ---------------------------------------------------------------- peças

func _mat(cor: Color, aspero := 0.6, metal := 0.3, brilho := Color(0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = aspero
	m.metallic = metal
	if brilho != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = brilho
	return m


func _peca(pai: Node3D, malha: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


func _caixa(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


func _cilindro(r_cima: float, r_baixo: float, h: float, lados := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_cima
	c.bottom_radius = r_baixo
	c.height = h
	c.radial_segments = lados
	c.rings = 1
	return c
