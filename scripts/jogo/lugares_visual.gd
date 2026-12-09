class_name LugaresVisual
## Como os lugares de pesquisa aparecem (doc §51): os modelos feitos no Blender (`tools/lugares.py`, um .glb por tipo
## em assets/lugares/) com os materiais do jogo trocados pelo nome, e o farol de cada um: a faixa de luz que sobe do
## lugar e a marca que flutua em cima, as duas vistas de qualquer canto do mapa (a névoa não as apaga), que somem
## com a sonda perto e apagam quando o lugar é lido (o `Planeta` acende: `acender`).

const CENAS := {
	"sonda": preload("res://assets/lugares/sonda.glb"),
	"ossada": preload("res://assets/lugares/ossada.glb"),
	"cristal": preload("res://assets/lugares/cristal.glb"),
	"ninho": preload("res://assets/lugares/ninho.glb"),
	"pedra": preload("res://assets/lugares/pedra.glb"),
	"resina": preload("res://assets/lugares/resina.glb"),
}
const AZUL := Color(0.42, 0.88, 1.0)
const SOME_PERTO := Vector2(18.0, 32.0)  # a faixa some com a sonda a menos de 18 m (inteira a mais de 32 m)
const MARCA_PERTO := Vector2(6.0, 16.0)  # a marca só fica fraca bem em cima
## O feixe de longe (doc §106, a G9): inteiro até 120 m, enfraquecendo até 300 m e apagado depois (a não ser nos
## 20 s depois de um escâner que chegou nele). Antes ele se via do mapa todo e os feixes enchiam o céu.
const FEIXE_LONGE := Vector3(120.0, 300.0, 330.0)  # começa a enfraquecer, o mais fraco, apagado
const FEIXE_FRACO := 0.35  # a força em 300 m
const REALCE := 20.0  # s de feixe depois do escâner

static var _mats := {}
static var _sh_lugar: Shader
static var _sh_resina: Shader
static var _sh_farol: Shader
static var _sh_marca: Shader
static var _mat_farol: ShaderMaterial
static var _mat_marca: ShaderMaterial
static var _malha_faixa: ArrayMesh


## Até os modelos dos biomas (docs/VISUAL-LUGARES.md §10, L2 a L6), os tipos novos usam o modelo de hoje mais perto.
const PROVISORIO := {
	"agua": "resina", "ar": "pedra", "solo": "pedra", "energia": "cristal", "abrigo": "pedra", "perigo": "ninho",
	"vidro": "cristal", "carapaca": "ossada", "preso": "cristal", "cascata": "cristal", "flor": "resina",
	"ambar": "resina", "ovo": "ninho", "nave": "sonda", "colosso": "ossada", "sob_gelo": "cristal", "colmeia": "ninho",
	"monolitos": "pedra",
}


## Põe o modelo do tipo em `v` (a origem no chão, no meio do lugar). Devolve a raiz do modelo.
static func montar(tipo: String, v: Node3D) -> Node3D:
	tipo = String(PROVISORIO.get(tipo, tipo))
	var cena: PackedScene = CENAS.get(tipo, CENAS["pedra"])
	var raiz := cena.instantiate() as Node3D
	raiz.name = "Modelo"
	v.add_child(raiz)
	_vestir(raiz)
	if tipo == "cristal":
		var luz := OmniLight3D.new()
		luz.light_color = Color(0.7, 0.4, 1.0)
		luz.light_energy = 1.2
		luz.omni_range = 10.0
		luz.position.y = 2.2
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 140.0
		luz.distance_fade_length = 40.0
		v.add_child(luz)
	return raiz


## A poeira do planeta muda de um para outro: os materiais guardados pegam a deste (a `Base` acerta antes).
static func preparar() -> void:
	for nome: String in _mats:
		var m := _mats[nome] as ShaderMaterial  # o "furo" é um StandardMaterial3D (no segundo jogo da sessão, parava aqui)
		if m and m.shader == _sh_lugar:
			m.set_shader_parameter("poeira", Acabamento.poeira)
			if nome == "terra":
				m.set_shader_parameter("cor", _cor_terra())
			elif nome == "chao":
				m.set_shader_parameter("cor", Acabamento.poeira * 0.92)


static func _cor_terra() -> Color:
	return Acabamento.poeira.lerp(Color(0.46, 0.34, 0.23), 0.35)


static func _vestir(no: Node) -> void:
	for f in no.get_children():
		if f is MeshInstance3D:
			var mi := f as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				var nome: String = m.resource_name if m != null else mi.mesh.surface_get_name(s)
				mi.set_surface_override_material(s, material(nome))
		_vestir(f)


## O material do jogo para o nome que veio do Blender.
static func material(nome: String) -> Material:
	if _mats.has(nome):
		return _mats[nome]
	var m: Material
	match nome:
		"casco":
			m = _lugar(Color(0.62, 0.6, 0.54), 0.45, 0.5, 0.25)
		"metal":
			m = _lugar(Color(0.3, 0.3, 0.31), 0.35, 0.85, 0.2)
		"laranja":
			m = _lugar(Color(0.72, 0.33, 0.11), 0.6, 0.15, 0.3)
		"queimado":
			m = _lugar(Color(0.085, 0.07, 0.06), 0.92, 0.15, 0.4, 0.8)
		"painel":
			m = _lugar(Color(0.04, 0.07, 0.15), 0.16, 0.6, 0.12, 0.3)
			(m as ShaderMaterial).set_shader_parameter("especular", 0.8)
		"luz_pisca":
			m = _lugar(Color(0.2, 0.05, 0.03), 0.4, 0.0, 0.0, 0.0)
			(m as ShaderMaterial).set_shader_parameter("brilho", Color(1.0, 0.22, 0.08))
			(m as ShaderMaterial).set_shader_parameter("brilho_forca", 7.0)
			(m as ShaderMaterial).set_shader_parameter("pisca", 1.7)
		"osso":
			m = _lugar(Color(0.8, 0.75, 0.63), 0.66, 0.0, 0.35)
		"cristal":
			m = _lugar(Color(0.36, 0.2, 0.55), 0.1, 0.3, 0.12, 0.25)
			(m as ShaderMaterial).set_shader_parameter("brilho", Color(0.65, 0.32, 1.0))
			(m as ShaderMaterial).set_shader_parameter("brilho_forca", 0.55)
			(m as ShaderMaterial).set_shader_parameter("borda", 2.2)
			(m as ShaderMaterial).set_shader_parameter("pulso", 1.1)
			(m as ShaderMaterial).set_shader_parameter("especular", 0.9)
		"rocha":
			m = _lugar(Color(0.27, 0.25, 0.23), 0.9, 0.0, 0.45, 1.0)
		"terra":
			m = _lugar(_cor_terra(), 0.95, 0.0, 0.45, 0.6)
		"chao":
			m = _lugar(Acabamento.poeira * 0.92, 0.97, 0.0, 0.4, 0.3)
		"casca":
			m = _lugar(Color(0.76, 0.74, 0.6), 0.35, 0.0, 0.25, 0.5)
		"inseto":
			m = _lugar(Color(0.07, 0.055, 0.04), 0.3, 0.3, 0.2, 0.2)
		"pedra":
			m = _lugar(Color(0.24, 0.25, 0.27), 0.82, 0.05, 0.35, 0.7)
		"glifo":
			m = _lugar(Color(0.05, 0.12, 0.11), 0.4, 0.0, 0.0, 0.0)
			(m as ShaderMaterial).set_shader_parameter("brilho", Color(0.35, 0.95, 0.85))
			(m as ShaderMaterial).set_shader_parameter("brilho_forca", 3.2)
			(m as ShaderMaterial).set_shader_parameter("pulso", 0.9)
		"resina":
			if _sh_resina == null:
				_sh_resina = load("res://scripts/jogo/lugar_resina.gdshader")
			var r := ShaderMaterial.new()
			r.shader = _sh_resina
			m = r
		"furo":
			var f := StandardMaterial3D.new()
			f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			f.albedo_color = Color(0.012, 0.008, 0.005)
			m = f
		_:
			m = _lugar(Color(0.5, 0.5, 0.5), 0.8)
	_mats[nome] = m
	return m


static func _lugar(cor: Color, aspero := 0.7, metal := 0.0, detalhe := 0.3, sujeira := 1.0) -> ShaderMaterial:
	if _sh_lugar == null:
		_sh_lugar = load("res://scripts/jogo/lugar.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _sh_lugar
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("aspero", aspero)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("detalhe", detalhe)
	m.set_shader_parameter("sujeira", sujeira)
	m.set_shader_parameter("poeira", Acabamento.poeira)
	m.set_shader_parameter("ruido", Acabamento.ruido())
	return m


# ---------------------------------------------------------------- o farol

## O farol de um lugar: a faixa (mais alta quanto mais dados o lugar rende), a marca em cima do modelo, a `alto`
## metros, e uma luz azul fraca no pé. Fica debaixo de `v` (o estudo mede o lugar sem ele).
static func farol(dados: int, alto: float, semente: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Farol"
	if _mat_farol == null:
		_sh_farol = load("res://scripts/jogo/farol_lugar.gdshader")
		_mat_farol = ShaderMaterial.new()
		_mat_farol.shader = _sh_farol
		_sh_marca = load("res://scripts/jogo/marca_lugar.gdshader")
		_mat_marca = ShaderMaterial.new()
		_mat_marca.shader = _sh_marca
	var faixa := MeshInstance3D.new()
	faixa.name = "Faixa"
	faixa.mesh = _faixa()
	faixa.material_override = _mat_farol
	faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	faixa.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 260, 40))
	var fase := float(semente % 97) * 0.173
	faixa.set_instance_shader_parameter("altura", 70.0 + dados * 1.5)
	faixa.set_instance_shader_parameter("fase", fase)
	n.add_child(faixa)
	var marca := MeshInstance3D.new()
	marca.name = "Marca"
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	marca.mesh = q
	marca.material_override = _mat_marca
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.custom_aabb = AABB(Vector3(-45, -5, -45), Vector3(90, 90, 90))
	marca.position.y = alto + 1.8
	marca.set_instance_shader_parameter("fase", fase * 3.0)
	n.add_child(marca)
	var luz := OmniLight3D.new()
	luz.name = "Luz"
	luz.light_color = Color(0.5, 0.9, 1.0)
	luz.light_energy = 0.9
	luz.omni_range = 9.0
	luz.position.y = 2.0
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 160.0
	luz.distance_fade_length = 40.0
	n.add_child(luz)
	return n


## A faixa: um quadro vertical em fatias (u de um lado ao outro, v do pé ao topo); o shader vira e estica.
static func _faixa() -> ArrayMesh:
	if _malha_faixa:
		return _malha_faixa
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fatias := 24
	for k in fatias:
		var v0 := float(k) / fatias
		var v1 := float(k + 1) / fatias
		for q in [[0.0, v0], [1.0, v0], [1.0, v1], [0.0, v0], [1.0, v1], [0.0, v1]]:
			st.set_uv(Vector2(q[0], q[1]))
			st.add_vertex(Vector3(q[0] - 0.5, q[1], 0.0))
	_malha_faixa = st.commit()
	return _malha_faixa


## Acende o farol pela distância da sonda (0 a faixa toda apagada, perto; 1 inteira) e apaga o do lugar lido. De
## longe ele enfraquece e apaga (doc §106); `realce` (o escâner chegou nele há pouco) o acende de qualquer distância.
static func acender(f: Node3D, lido: bool, d: float, realce := false) -> void:
	var longe := 1.0 - (1.0 - FEIXE_FRACO) * smoothstep(FEIXE_LONGE.x, FEIXE_LONGE.y, d)
	longe *= 1.0 - smoothstep(FEIXE_LONGE.y, FEIXE_LONGE.z, d)
	if realce:
		longe = maxf(longe, 0.9)
	f.visible = not lido and longe > 0.01
	if not f.visible:
		return
	var faixa := f.get_node("Faixa") as GeometryInstance3D
	var marca := f.get_node("Marca") as GeometryInstance3D
	faixa.set_instance_shader_parameter("forca", smoothstep(SOME_PERTO.x, SOME_PERTO.y, d) * longe)
	marca.set_instance_shader_parameter("forca", lerpf(0.25, 1.0, smoothstep(MARCA_PERTO.x, MARCA_PERTO.y, d)) * longe)
