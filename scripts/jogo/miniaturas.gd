class_name Miniaturas
extends Node
## As miniaturas do menu do drone (doc §33): cada prédio (e o coletor) é montado de verdade, com o mesmo código do
## jogo, num mundo à parte, fotografado uma vez de três quartos e guardado como textura. Assim o menu mostra o que
## vai sair no chão. Sem tela (as baterias), não há o que fotografar e o menu desenha só os nomes.

const TAM := Vector2i(224, 168)

static var texturas := {}  # tipo -> Texture2D


## Fotografa os `tipos` que ainda não têm miniatura. Leva uns quadros; o menu usa as que já ficaram prontas.
func gerar(tipos: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vistas: Array[SubViewport] = []
	var nomes: Array[String] = []
	for t: String in tipos:
		if texturas.has(t):
			continue
		vistas.append(_vista(t))
		nomes.append(t)
	if vistas.is_empty():
		return
	# dois quadros: o primeiro desenha (as sombras e os materiais compilam), o segundo sai limpo
	for i in 3:
		await RenderingServer.frame_post_draw
	for k in vistas.size():
		var img := vistas[k].get_texture().get_image()
		if img and not img.is_empty():
			texturas[nomes[k]] = ImageTexture.create_from_image(img)
		vistas[k].queue_free()


func _vista(tipo: String) -> SubViewport:
	var v := SubViewport.new()
	v.size = TAM
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var raiz := Node3D.new()
	v.add_child(raiz)
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	amb.environment = e
	raiz.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(35.0), 0.0)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	raiz.add_child(sol)
	var contra := DirectionalLight3D.new()  # a luz de trás, que separa o contorno do fundo
	contra.rotation = Vector3(deg_to_rad(-20.0), deg_to_rad(200.0), 0.0)
	contra.light_energy = 0.45
	contra.light_color = Color(0.7, 0.85, 1.0)
	raiz.add_child(contra)
	var modelo := Node3D.new()
	raiz.add_child(modelo)
	_montar(modelo, tipo)
	var cam := Camera3D.new()
	cam.fov = 30.0
	raiz.add_child(cam)
	var caixa := _caixa(modelo)
	var meio := caixa.get_center()
	var raio := maxf(caixa.size.length() * 0.5, 0.5)
	var de := Vector3(0.95, 0.72, 1.25).normalized()
	cam.position = meio + de * raio / sin(deg_to_rad(cam.fov * 0.5)) * 0.92
	cam.look_at(meio, Vector3.UP)
	cam.current = true
	return v


func _montar(pai: Node3D, tipo: String) -> void:
	if tipo == "coletor":
		var c := Coletor.new()
		c.process_mode = Node.PROCESS_MODE_DISABLED
		pai.add_child(c)
		c.visible = true
		return
	var d: Dictionary = Num.PREDIOS[tipo]
	var tam := Vector2i(int(d["tam"].x), int(d["tam"].y))
	# o muro: três células em linha, o pilar e dois painéis
	var celulas: Array[Vector2i] = [Vector2i.ZERO]
	if tipo == "muro":
		celulas.append_array([Vector2i(1, 0), Vector2i(2, 0)])
	for c in celulas:
		var p := Predio.new()
		p.miniatura = true
		p.process_mode = Node.PROCESS_MODE_DISABLED
		pai.add_child(p)
		p.position = Vector3(c.x * Num.CELULA, 0, c.y * Num.CELULA)
		p.montar(tipo, c, tam, null, true)


## A caixa que envolve as malhas do modelo.
func _caixa(no: Node3D) -> AABB:
	var caixa := AABB()
	var primeira := true
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		caixa = b if primeira else caixa.merge(b)
		primeira = false
	return caixa
