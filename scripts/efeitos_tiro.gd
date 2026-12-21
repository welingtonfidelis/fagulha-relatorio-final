class_name EfeitosTiro
extends RefCounted
## Efeitos dos tiros, com as imagens do Kenney Particle Pack (CC0) soltas pelo sistema de partículas da Godot:
## o clarão na boca da arma, o rastro das balas, as faíscas do impacto e a explosão com fumaça do míssil.
## Tudo se solta sozinho e nada faz sombra.

const PASTA := "res://assets/fx/kenney/%s.png"

static var _mats := {}
## A câmera do jogo (o `Jogo` põe): os estouros a tremem pela distância (doc §96).
static var camera: CameraSonda
static var contagem := {}  # nome do efeito -> quantas vezes saiu (testes)


## Material de uma imagem: `soma` acende (clarão, fogo), sem ela cobre (fumaça). `virado` encara a câmera.
static func mat(imagem: String, cor: Color, soma := true, virado := true) -> StandardMaterial3D:
	var chave := "%s|%s|%s|%s" % [imagem, cor.to_html(), soma, virado]
	if not _mats.has(chave):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if soma else BaseMaterial3D.BLEND_MODE_MIX
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		# "visceral/gota" vem de assets/fx/visceral (feitas por código, doc §49); o resto é da Kenney
		m.albedo_texture = load(("res://assets/fx/%s.png" % imagem) if "/" in imagem else (PASTA % imagem))
		m.albedo_color = cor
		m.vertex_color_use_as_albedo = true
		if virado:
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.billboard_keep_scale = true
		_mats[chave] = m
	return _mats[chave]


static func _soltar(no: Node, depois: float) -> void:
	no.get_tree().create_timer(depois).timeout.connect(no.queue_free)


static func _contar(nome: String) -> void:
	contagem[nome] = int(contagem.get(nome, 0)) + 1


## Dois quadros cruzados com a imagem esticada ao longo de -Z do nó (rastro, chama): vistos de qualquer lado.
static func cruzado(imagem: String, cor: Color, largura: float, comprimento: float, centro_z := 0.0, soma := true) -> Node3D:
	var no := Node3D.new()
	for giro: float in [0.0, PI / 2.0]:
		var q := QuadMesh.new()
		q.size = Vector2(largura, comprimento)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat(imagem, cor, soma, false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# o quadro nasce de pé (Y); deita para o comprido ficar em -Z, com o alto da imagem para a frente
		mi.rotation = Vector3(-PI / 2.0, 0.0, giro)
		mi.rotation_order = EULER_ORDER_YXZ
		mi.position.z = centro_z
		no.add_child(mi)
	return no


## Clarão na boca da arma: a língua de fogo para a frente e um brilho curto.
static func clarao(pai: Node, onde: Vector3, dir: Vector3, tam := 1.0, imagem := "muzzle_01", cor := Color(1.0, 0.85, 0.45)) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite() or dir.length() < 0.01:
		return
	_contar("clarao")
	var no := cruzado(imagem, cor.lerp(Color.WHITE, 0.35), 0.55 * tam, 1.1 * tam, -0.5 * tam, imagem != "muzzle_01")
	no.top_level = true
	pai.add_child(no)
	no.look_at_from_position(onde, onde + dir, Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.RIGHT)
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 1.6 * tam
	luz.omni_range = 2.4 * tam
	luz.position.z = -0.4 * tam  # à frente da boca, para iluminar adiante e não o corpo
	luz.shadow_enabled = false
	no.add_child(luz)
	var tw := no.create_tween()
	tw.tween_property(no, "scale", Vector3(0.5, 0.5, 1.25), 0.09)
	tw.tween_callback(no.queue_free)


## O clarão da metralhadora (as torres, doc §48): a língua de fogo para a frente, colada na ponta do cano, uma
## estrela que encara a câmera (vista de qualquer lado, até de frente), um miolo branco e uma luz forte e curta.
static func clarao_metralha(pai: Node, onde: Vector3, dir: Vector3, tam := 1.0) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite() or dir.length() < 0.01:
		return
	_contar("clarao")
	var quente := Color(1.0, 0.62, 0.22)
	var no := cruzado("muzzle_04", quente, 0.42 * tam, 1.0 * tam, -0.42 * tam, true)
	no.top_level = true
	pai.add_child(no)
	no.look_at_from_position(onde, onde + dir, Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.RIGHT)
	no.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	for d: Array in [["star_06", Color(1.0, 0.72, 0.35), 0.95, -0.12], ["light_01", Color(1.0, 0.95, 0.8), 0.42, -0.05]]:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(d[2]) * tam
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat(String(d[0]), d[1], true, true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.z = float(d[3]) * tam
		no.add_child(mi)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.7, 0.35)
	luz.light_energy = 2.6 * tam
	luz.omni_range = 3.2 * tam
	luz.position.z = -0.5 * tam
	luz.shadow_enabled = false
	no.add_child(luz)
	no.scale = Vector3.ONE * randf_range(0.85, 1.15)
	var tw := no.create_tween()
	tw.tween_property(no, "scale", Vector3(0.35, 0.35, 0.7), 0.07)
	tw.tween_callback(no.queue_free)


## A fumacinha que sai da boca do cano depois do tiro, adianta um palmo e sobe devagar.
static func fumaca_boca(pai: Node, onde: Vector3, dir: Vector3, tam := 1.0) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite() or dir.length() < 0.01:
		return
	_contar("fumaca_boca")
	_leva(pai, onde + dir.normalized() * 0.12, "smoke_07", Color(0.66, 0.64, 0.6, 0.32), false, 3, 1.0, 0.42 * tam,
			Vector2(0.5, 1.6), Vector3(0, 0.7, 0), 14.0, 2.6, dir.normalized())


## O vapor do pistão do joelho (relatório §360; a garra da folha da §271): um sopro branco curto que sai do pistão para
## fora e sobe, mais forte com `forca` (0 a 1).
static func vapor(pai: Node, onde: Vector3, dir: Vector3, forca := 1.0) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite() or dir.length() < 0.01:
		return
	_contar("vapor")
	_leva(pai, onde, "smoke_07", Color(0.96, 0.97, 0.99, 0.6 + 0.25 * forca), false, 3 + roundi(2.0 * forca), 0.95,
			0.5 + 0.25 * forca, Vector2(1.6, 3.2) * (0.7 + 0.3 * forca), Vector3(0, 1.1, 0), 14.0, 2.6, dir.normalized())


## O chão que espirra do pé cravando no morro (relatório §360): torrões na cor do chão `cor`, para fora e morro abaixo
## (`dir`), que caem.
static func espirro(pai: Node, onde: Vector3, dir: Vector3, cor: Color, forca := 1.0) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite() or dir.length() < 0.01:
		return
	_contar("espirro")
	_leva(pai, onde + Vector3.UP * 0.08, "dirt_02", Color(cor.r, cor.g, cor.b, 0.85), false, 3 + roundi(4.0 * forca), 0.6,
			0.16, Vector2(1.6, 3.4), Vector3(0, -9.0, 0), 38.0, 0.8, dir.normalized())
	_leva(pai, onde + Vector3.UP * 0.1, "smoke_07", Color(cor.r, cor.g, cor.b, 0.3), false, 2, 0.9, 0.5 * (0.6 + 0.4 * forca),
			Vector2(0.4, 1.0), Vector3(0, 0.3, 0), 40.0, 2.2, dir.normalized())


## O risco de luz que o tiro deixa no ar, da boca da arma até onde vai bater: aparece e some num instante.
static func risco(pai: Node, de: Vector3, ate: Vector3, cor: Color, grosso := 1.0) -> void:
	var comp := minf(de.distance_to(ate), 110.0)  # até a bala mais longe (a da sonda vai a 100 m, relatório §338)
	if pai == null or not pai.is_inside_tree() or comp < 1.0:
		return
	var no := cruzado("trace_02", Color(cor.r, cor.g, cor.b, 0.55), 0.22 * grosso, comp, -comp * 0.5, true)
	no.top_level = true
	pai.add_child(no)
	var dir := (ate - de).normalized()
	no.look_at_from_position(de, de + dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	var tw := no.create_tween()
	tw.tween_property(no, "scale", Vector3(0.15, 0.15, 1.0), 0.16)
	tw.tween_callback(no.queue_free)


## O impacto de um tiro de laser, na cor dele: um anel que abre, um brilho e faíscas.
static func impacto_laser(pai: Node, onde: Vector3, cor: Color, tam := 1.0) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite():
		return
	_leva(pai, onde, "circle_02", cor, true, 1, 0.22, 1.5 * tam, Vector2.ZERO, Vector3.ZERO, 0.0, 2.4)
	_leva(pai, onde, "light_02", cor.lerp(Color.WHITE, 0.5), true, 1, 0.14, 1.6 * tam, Vector2.ZERO, Vector3.ZERO, 0.0, 1.4)
	_leva(pai, onde, "spark_06", cor.lerp(Color.WHITE, 0.3), true, 7, 0.35, 0.45 * tam, Vector2(3.0, 8.0), Vector3(0, -10.0, 0), 80.0, 0.3)
	_leva(pai, onde, "smoke_07", Color(0.6, 0.6, 0.62, 0.4), false, 2, 0.8, 0.6 * tam, Vector2(0.3, 0.8), Vector3(0, 0.8, 0), 40.0, 2.0)


## Uma leva de partículas que sai de uma vez e some.
static func _leva(pai: Node, onde: Vector3, imagem: String, cor: Color, soma: bool, quantas: int, vida: float, tam: float,
		vel: Vector2, gravidade: Vector3, abre: float, cresce := 1.0, dir := Vector3.UP) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = quantas
	p.lifetime = vida
	p.local_coords = false
	p.direction = dir
	p.spread = abre
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.gravity = gravidade
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1.0 / maxf(cresce, 0.01) if cresce > 1.0 else 1.0))
	curva.add_point(Vector2(1, 1.0 if cresce > 1.0 else cresce))
	p.scale_amount_curve = curva
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	q.material = mat(imagem, cor, soma, true)
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.use_fixed_seed = true
	p.seed = int(contagem.get("leva", 0)) * 7919 + 13
	_contar("leva")
	# a posição vai antes de entrar na cena: posta depois, as partículas nasciam no centro do mapa
	p.top_level = true
	p.position = onde
	p.emitting = true
	pai.add_child(p)
	_soltar(p, vida + 0.3)
	return p


## Impacto de bala: um estalo claro, faíscas que saltam e caem, e um fio de fumaça.
static func impacto(pai: Node, onde: Vector3, tam := 1.0) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite():
		return
	_contar("impacto")
	_leva(pai, onde, "scorch_02", Color(1.0, 0.92, 0.7), false, 1, 0.14, 1.3 * tam, Vector2.ZERO, Vector3.ZERO, 0.0, 1.8)
	_leva(pai, onde, "light_01", Color(1.0, 0.75, 0.4), true, 9, 0.45, 0.16 * tam, Vector2(3.0, 7.0), Vector3(0, -14.0, 0), 70.0, 0.3)
	_leva(pai, onde, "smoke_07", Color(0.55, 0.55, 0.57, 0.5), false, 3, 0.9, 0.7 * tam, Vector2(0.4, 1.0), Vector3(0, 0.8, 0), 40.0, 2.2)


## Explosão: bola de fogo que abre e apaga, faíscas, um anel de calor e fumaça escura que sobe. No fundo de um
## lago, ela sai na superfície (P6).
static func explosao(pai: Node, onde: Vector3, raio: float) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite():
		return
	onde = Visceral.na_superficie(onde)
	_contar("explosao")
	_leva(pai, onde, "scorch_02", Color(1.0, 0.95, 0.8), false, 1, 0.16, raio * 1.6, Vector2.ZERO, Vector3.ZERO, 0.0, 2.2)
	_leva(pai, onde + Vector3(0, 0.3, 0), "fire_01", Color(1.0, 0.5, 0.12), false, 9, 0.6, raio * 1.05, Vector2(0.8, raio * 1.5), Vector3(0, 1.5, 0), 180.0, 1.9)
	_leva(pai, onde + Vector3(0, 0.3, 0), "fire_02", Color(1.0, 0.82, 0.35), false, 7, 0.45, raio * 0.85, Vector2(0.5, raio * 1.1), Vector3(0, 2.0, 0), 180.0, 1.6)
	_leva(pai, onde, "light_01", Color(1.0, 0.7, 0.3), true, 16, 0.7, 0.2, Vector2(5.0, 12.0), Vector3(0, -12.0, 0), 80.0, 0.3)
	_leva(pai, onde + Vector3(0, 0.5, 0), "smoke_10", Color(0.16, 0.15, 0.16, 0.9), false, 11, 2.8, raio * 1.1, Vector2(0.6, 2.4), Vector3(0, 1.6, 0), 75.0, 2.4)
	_leva(pai, onde + Vector3(0, 0.1, 0), "scorch_01", Color(1.0, 0.6, 0.3, 0.7), true, 1, 0.35, raio * 1.2, Vector2.ZERO, Vector3.ZERO, 0.0, 2.6)
	_mais_visto(pai, onde, raio, 0.8)


## O estouro de uma granada ou de um míssil (partículas do Kenney Particle Pack): um clarão em estrela, a
## bola de fogo em duas camadas, riscos de faísca, torrões de terra que saltam e caem, um anel de choque
## que corre pelo chão, a coluna de fumaça e a marca de queimado. `raio` é o do dano.
static func estouro(pai: Node, onde: Vector3, raio: float) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite():
		return
	_contar("estouro")
	var r := raio * 0.5
	_leva(pai, onde + Vector3(0, 0.5, 0), "flare_01", Color(1.0, 0.95, 0.8), true, 1, 0.16, r * 5.0, Vector2.ZERO, Vector3.ZERO, 0.0, 1.6)
	# a bola de fogo soma luz (em mistura comum ela saía marrom e apagada no sol)
	_leva(pai, onde + Vector3(0, 0.6, 0), "flame_04", Color(1.0, 0.5, 0.14), true, 14, 0.6, r * 1.9, Vector2(1.0, r * 2.4), Vector3(0, 2.5, 0), 180.0, 2.2)
	_leva(pai, onde + Vector3(0, 0.7, 0), "fire_02", Color(1.0, 0.86, 0.45), true, 10, 0.42, r * 1.4, Vector2(0.6, r * 1.6), Vector3(0, 3.0, 0), 180.0, 1.8)
	_leva(pai, onde + Vector3(0, 0.3, 0), "spark_04", Color(1.0, 0.82, 0.5), true, 16, 0.55, r * 0.9, Vector2(r * 3.0, r * 6.5), Vector3(0, -6.0, 0), 85.0, 0.4)
	_leva(pai, onde + Vector3(0, 0.2, 0), "light_01", Color(1.0, 0.75, 0.35), true, 26, 1.0, 0.22, Vector2(6.0, 16.0), Vector3(0, -16.0, 0), 75.0, 0.3)
	_leva(pai, onde + Vector3(0, 0.2, 0), "dirt_02", Color(0.34, 0.27, 0.19), false, 12, 1.1, r * 0.4, Vector2(5.0, 11.0), Vector3(0, -20.0, 0), 50.0, 0.8)
	_leva(pai, onde + Vector3(0, 0.8, 0), "smoke_02", Color(0.2, 0.19, 0.19, 0.85), false, 9, 3.0, r * 1.5, Vector2(0.8, 2.6), Vector3(0, 2.4, 0), 60.0, 2.6)
	_leva(pai, onde + Vector3(0, 0.4, 0), "smoke_10", Color(0.62, 0.6, 0.58, 0.55), false, 6, 1.7, r * 1.8, Vector2(2.0, 4.5), Vector3(0, 0.4, 0), 88.0, 2.2)
	# o anel de choque e a marca de queimado ficam deitados no chão
	for dados in [["circle_02", Color(1.0, 0.85, 0.6, 0.9), true, 0.3, raio * 2.3], ["scorch_01", Color(0.08, 0.07, 0.06, 0.75), false, 0.7, raio * 1.3]]:
		var chao := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.orientation = PlaneMesh.FACE_Y
		chao.mesh = q
		var m := mat(dados[0], dados[1], dados[2], false).duplicate() as StandardMaterial3D
		chao.material_override = m
		chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chao.top_level = true
		chao.position = onde + Vector3(0, 0.12 if dados[2] else 0.06, 0)
		chao.scale = Vector3.ONE * float(dados[4]) * (0.25 if dados[2] else 1.0)
		pai.add_child(chao)
		var tw := chao.create_tween()
		tw.set_parallel(true)
		if dados[2]:
			tw.tween_property(chao, "scale", Vector3.ONE * float(dados[4]), float(dados[3])).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(m, "albedo_color:a", 0.0, float(dados[3]))
		else:
			tw.tween_property(m, "albedo_color:a", 0.0, 6.0).set_delay(1.5)
		tw.set_parallel(false)
		tw.tween_callback(chao.queue_free)
	_mais_visto(pai, onde, raio, 1.0)


## O que faz o estouro ser visto (doc §96, a E2): o clarão de dois quadros (uma luz forte que cai depressa e uma
## estrela branca do tamanho do estouro), o anel de poeira que corre rente ao chão e o tremor da câmera pela
## distância do que ela segue. `forca` é 1 no estouro das armas de mão e 0,8 nos das máquinas.
static func _mais_visto(pai: Node, onde: Vector3, raio: float, forca: float) -> void:
	_leva(pai, onde + Vector3(0, 0.6, 0), "flare_01", Color(1.0, 1.0, 0.95), true, 1, 0.035, raio * 3.2, Vector2.ZERO, Vector3.ZERO, 0.0, 1.0)
	_leva(pai, onde + Vector3(0, 0.3, 0), "smoke_10", Color(0.6, 0.55, 0.48, 0.7), false, 18, 1.8, raio * 0.55, Vector2(raio * 2.0, raio * 3.4), Vector3(0, 0.3, 0), 88.0, 2.6)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.68, 0.32)
	luz.light_energy = 16.0 * forca
	luz.omni_range = raio * 3.5
	luz.shadow_enabled = false
	luz.top_level = true
	pai.add_child(luz)
	luz.global_position = onde + Vector3(0, 0.8, 0)
	var tl := luz.create_tween()
	tl.tween_property(luz, "light_energy", 6.0 * forca, 0.035)
	tl.tween_property(luz, "light_energy", 0.0, 0.4)
	tl.tween_callback(luz.queue_free)
	if camera != null and is_instance_valid(camera) and camera.is_inside_tree():
		var d := camera.foco.distance_to(onde)
		var t := 0.2 * sqrt(raio) * forca * clampf(1.0 - d / (20.0 + raio * 4.0), 0.0, 1.0)
		camera.tremer(minf(t, 0.8))


## A pancada de uma máquina no chão (doc §67): a poeira que corre em roda rente ao chão, os torrões que saltam,
## o anel de choque que abre até `raio` e a marca no chão. Sem fogo: é a batida das patas.
static func onda_poeira(pai: Node, onde: Vector3, raio: float) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite():
		return
	_contar("onda_poeira")
	_leva(pai, onde + Vector3(0, 0.35, 0), "smoke_10", Color(0.62, 0.57, 0.5, 0.75), false, 22, 1.5, raio * 0.5, Vector2(raio * 1.8, raio * 3.0), Vector3(0, 0.4, 0), 86.0, 2.2)
	_leva(pai, onde + Vector3(0, 0.6, 0), "smoke_02", Color(0.55, 0.5, 0.45, 0.6), false, 8, 2.2, raio * 0.6, Vector2(0.5, 1.6), Vector3(0, 0.8, 0), 70.0, 2.4)
	_leva(pai, onde + Vector3(0, 0.2, 0), "dirt_02", Color(0.34, 0.27, 0.19), false, 18, 1.0, 0.35, Vector2(4.0, 9.0), Vector3(0, -20.0, 0), 70.0, 0.8)
	for dados in [["circle_02", Color(0.9, 0.85, 0.75, 0.8), true, 0.35, raio * 2.2], ["scorch_01", Color(0.1, 0.09, 0.07, 0.45), false, 0.7, raio * 1.6]]:
		var chao := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.orientation = PlaneMesh.FACE_Y
		chao.mesh = q
		var m := mat(dados[0], dados[1], dados[2], false).duplicate() as StandardMaterial3D
		chao.material_override = m
		chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chao.top_level = true
		chao.position = onde + Vector3(0, 0.12 if dados[2] else 0.06, 0)
		chao.scale = Vector3.ONE * float(dados[4]) * (0.2 if dados[2] else 1.0)
		pai.add_child(chao)
		var tw := chao.create_tween()
		tw.set_parallel(true)
		if dados[2]:
			tw.tween_property(chao, "scale", Vector3.ONE * float(dados[4]), float(dados[3])).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(m, "albedo_color:a", 0.0, float(dados[3]))
		else:
			tw.tween_property(m, "albedo_color:a", 0.0, 5.0).set_delay(1.5)
		tw.set_parallel(false)
		tw.tween_callback(chao.queue_free)


## A descarga da sonda (□ / X, relatório §225): o raio que desce por cada pata (`pernas`: [quadril, joelho, pé] de
## cada uma), os raios rentes ao chão que correm dos pés até `raio`, o anel azul que abre, os arcos que pulam nos
## insetos (`alvos`), as faíscas nos pés e o clarão.
const AZUL_DESCARGA := Color(0.45, 0.85, 1.0)


static func descarga(pai: Node, onde: Vector3, raio: float, pernas: Array, alvos: Array) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite():
		return
	_contar("descarga")
	var az := AZUL_DESCARGA
	var pes: Array[Vector3] = []
	for perna in pernas:
		var pts: PackedVector3Array = perna
		if pts.size() < 2 or not pts[pts.size() - 1].is_finite():
			continue
		var pe := pts[pts.size() - 1]
		pes.append(pe)
		raio_eletrico(pai, pts, az, 0.2, 0.45, 0.14, 3)
		for junta in pts:  # as patas acesas: o brilho em cada junta
			_leva(pai, junta, "light_02", az, true, 1, 0.45, 1.4, Vector2.ZERO, Vector3.ZERO, 0.0, 1.3)
		_leva(pai, pe + Vector3(0, 0.12, 0), "spark_04", az.lerp(Color.WHITE, 0.4), true, 9, 0.45, 0.32, Vector2(2.0, 6.0), Vector3(0, -9.0, 0), 70.0, 0.4)
	# os raios rentes ao chão: de cada pé para fora, até a borda
	for pe in pes:
		var fora := Vector3(pe.x - onde.x, 0.0, pe.z - onde.z)
		if fora.length() < 0.1:
			continue
		fora = fora.normalized()
		var rente := PackedVector3Array()
		var d0 := Vector2(pe.x - onde.x, pe.z - onde.z).length()
		for k in 6:
			var d := lerpf(d0, raio, k / 5.0)
			var p := onde + fora * d
			rente.append(Vector3(p.x, TerrenoTeste.altura_rapida(p.x, p.z) + 0.12, p.z))
		raio_eletrico(pai, rente, az, 0.13, 0.4, 0.3, 2)
	# os arcos nos insetos: do pé mais perto até o bicho
	for alvo in alvos:
		var a: Vector3 = alvo
		if not a.is_finite():
			continue
		var melhor := onde
		for pe in pes:
			if pe.distance_squared_to(a) < melhor.distance_squared_to(a):
				melhor = pe
		raio_eletrico(pai, PackedVector3Array([melhor + Vector3(0, 0.1, 0), a + Vector3(0, 0.45, 0)]), az, 0.09, 0.4, 0.22, 2)
		_leva(pai, a + Vector3(0, 0.45, 0), "spark_06", az.lerp(Color.WHITE, 0.3), true, 4, 0.3, 0.3, Vector2(1.5, 4.0), Vector3(0, -6.0, 0), 80.0, 0.4)
	# o anel azul que abre no chão
	for dados in [["circle_02", Color(az.r, az.g, az.b, 1.0), 0.16, raio * 2.1], ["circle_05", Color(az.r, az.g, az.b, 0.7), 0.24, raio * 1.6]]:
		var chao := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.orientation = PlaneMesh.FACE_Y
		chao.mesh = q
		var m := mat(dados[0], dados[1], true, false).duplicate() as StandardMaterial3D
		chao.material_override = m
		chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chao.top_level = true
		chao.position = onde + Vector3(0, 0.15, 0)
		chao.scale = Vector3.ONE * float(dados[3]) * 0.3
		pai.add_child(chao)
		var tw := chao.create_tween()
		tw.set_parallel(true)
		tw.tween_property(chao, "scale", Vector3.ONE * float(dados[3]), float(dados[2])).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
		tw.set_parallel(false)
		tw.tween_callback(chao.queue_free)
	# o clarão azul
	var luz := OmniLight3D.new()
	luz.light_color = az
	luz.light_energy = 5.0
	luz.omni_range = raio * 2.2
	luz.shadow_enabled = false
	luz.top_level = true
	luz.position = onde + Vector3(0, 1.5, 0)
	pai.add_child(luz)
	var tl := luz.create_tween()
	tl.tween_property(luz, "light_energy", 0.0, 0.4)
	tl.tween_callback(luz.queue_free)


## Um raio que passa por `pontos` (o mundo), quebrado em zigue-zague de `desvio` m: duas fitas cruzadas que acendem
## (o miolo branco e a borda da cor, acima de 1 para brilhar), e mais `piscas` - 1 raios tortos de outro jeito, um
## depois do outro, para piscar. Some em `vida` s.
static func raio_eletrico(pai: Node, pontos: PackedVector3Array, cor: Color, largura: float, vida: float, desvio := 0.18, piscas := 2) -> void:
	if pai == null or not pai.is_inside_tree() or pontos.size() < 2:
		return
	for volta in piscas:
		var zig := PackedVector3Array()
		for k in pontos.size() - 1:
			var a := pontos[k]
			var b := pontos[k + 1]
			var n := maxi(2, ceili(a.distance_to(b) / 0.35))
			var dir := (b - a).normalized()
			var lado := dir.cross(Vector3.UP)
			if lado.length() < 0.1:
				lado = dir.cross(Vector3.RIGHT)
			lado = lado.normalized()
			var cima := dir.cross(lado).normalized()
			for i in n:
				var t := float(i) / n
				var p := a.lerp(b, t)
				if i > 0:
					p += lado * randf_range(-desvio, desvio) + cima * randf_range(-desvio, desvio) * 0.6
				zig.append(p)
		zig.append(pontos[pontos.size() - 1])
		for camada in [[Color(cor.r * 1.8, cor.g * 1.8, cor.b * 1.8, 0.85), largura], [Color(1.6, 1.8, 2.0, 1.0), largura * 0.38]]:
			var im := ImmediateMesh.new()
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = camada[0]
			var w: float = camada[1]
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, m)
			for k in zig.size() - 1:
				var a := zig[k]
				var b := zig[k + 1]
				var dir := (b - a).normalized()
				var l1 := dir.cross(Vector3.UP)
				if l1.length() < 0.1:
					l1 = dir.cross(Vector3.RIGHT)
				l1 = l1.normalized() * w * 0.5
				var l2 := dir.cross(l1).normalized() * w * 0.5
				for l in [l1, l2]:
					im.surface_add_vertex(a - l)
					im.surface_add_vertex(a + l)
					im.surface_add_vertex(b + l)
					im.surface_add_vertex(a - l)
					im.surface_add_vertex(b + l)
					im.surface_add_vertex(b - l)
			im.surface_end()
			var mi := MeshInstance3D.new()
			mi.mesh = im
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.top_level = true
			pai.add_child(mi)
			mi.global_transform = Transform3D.IDENTITY
			mi.visible = volta == 0
			var tw := mi.create_tween()
			var comeca := vida * 0.28 * volta  # cada raio torto acende quando o de antes começa a apagar
			if volta > 0:
				tw.tween_interval(comeca)
				tw.tween_callback(func() -> void: mi.visible = true)
			tw.tween_property(m, "albedo_color:a", 0.0, vida - comeca).set_ease(Tween.EASE_IN)
			tw.tween_callback(mi.queue_free)


## O anel que abre na superfície da água (P6): um círculo deitado que cresce até `raio` em `tempo` s e apaga.
static func anel_agua(pai: Node, onde: Vector3, raio: float, tempo: float, claro := 1.0) -> void:
	if pai == null or not pai.is_inside_tree() or not onde.is_finite():
		return
	_contar("anel_agua")
	var chao := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.orientation = PlaneMesh.FACE_Y
	chao.mesh = q
	var m := mat("circle_02", Color(0.85 * claro, 0.93 * claro, 1.0 * claro, 0.5), false, false).duplicate() as StandardMaterial3D
	chao.material_override = m
	chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chao.top_level = true
	chao.position = onde + Vector3(0, 0.04, 0)
	chao.scale = Vector3.ONE * raio * 0.15
	pai.add_child(chao)
	var tw := chao.create_tween()
	tw.set_parallel(true)
	tw.tween_property(chao, "scale", Vector3.ONE * raio * 2.0, tempo).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "albedo_color:a", 0.0, tempo).set_ease(Tween.EASE_IN)
	tw.set_parallel(false)
	tw.tween_callback(chao.queue_free)


## Fumaça contínua atrás de um míssil (filha dele; as partículas ficam para trás no mundo).
static func rastro_fumaca(pai: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.amount = 22
	p.lifetime = 0.9
	p.local_coords = false
	p.direction = Vector3(0, 0, 1)
	p.spread = 12.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.5
	p.gravity = Vector3(0, 0.5, 0)
	p.angle_max = 360.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.35))
	curva.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = curva
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 0.8, 0.6, 0.9), Color(0.8, 0.8, 0.8, 0.6), Color(0.6, 0.6, 0.6, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	q.material = mat("smoke_07", Color(0.7, 0.7, 0.72, 0.6), false, true)
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.z = 0.45
	pai.add_child(p)
