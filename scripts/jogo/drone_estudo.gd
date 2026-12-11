class_name DroneEstudo
extends Node3D
## O drone escaneador da sonda (docs/PLANO-SONDA.md, relatório §149): a mente da sonda, a "fagulha". Sai do corpo
## para estudar um lugar e voa em volta dele; quando o corpo cai, volta à base e entra num corpo novo; quando ele
## cai, a sonda acaba. Quem manda onde ele vai é a `ModoSonda`; aqui ficam o corpo dele (a mente A da prancha, de
## chapas, com o olho num tubo de lente: docs/VISUAL-SONDA.md §8, `tools/recon02_glb.py`), o raio do estudo e a vida.
##
## Fora do corpo ele é presa do enxame (as quatro propriedades que o `EnxameNo` procura): perto do chão, qualquer
## inseto que chega nele morde.

signal mordido(dano: float)

const CENA := preload("res://assets/armaduras/mente.glb")
const VIDA := 100.0
const DANO := 0.3  # quanto de cada mordida passa para a vida dele (a do andador é inteira)
## O raio do escâner (pedido dele: "ele parece um cone"): dois leques de laser finos saindo da lente, um deitado e um
## em pé, varrendo para cima e para baixo / de um lado ao outro, com faixas correndo da lente para fora. Cada leque
## risca a sua linha acesa na superfície do que estiver na frente (o lugar, o chão) por um decalque projetado da lente,
## que atravessa o lugar todo (`alvo_fundo`). As linhas ficam em volta de `alvo`, que a `ModoSonda` passeia pelo lugar.
const LEQUE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 cor : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float forca = 1.0;
uniform float fase = 0.0;
void fragment() {
	float v = UV.y;  // 0 na lente, 1 na linha
	float u = (UV.x - 0.5) / max(v, 0.001) + 0.5;  // de um lado ao outro do leque, em qualquer v
	float lados = smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u);
	float faixas = 0.55 + 0.45 * sin(v * 46.0 - TIME * 14.0 + fase);
	float folha = (0.05 + 0.22 * v * v) * faixas * lados;
	float linha = smoothstep(0.97, 0.998, v) * (0.75 + 0.25 * lados) * 0.45;
	float lente = smoothstep(0.08, 0.0, v) * 0.6;
	ALBEDO = cor.rgb * (folha + linha * 2.6 + lente) * forca;
}
"""

var presa_ativa := false
var raio_presa := 0.45
var no_ar := false
var sem_grudar := true  # o saltador não sobe nele (doc §150): morde de baixo, como os outros
var vida := VIDA
var vida_max := VIDA  # o drone reforçado (relatório §151) tem mais
var protege := 1.0  # as placas de carapaça (relatório §215): o quanto da mordida passa, além do `DANO`
var mordidas := 0  # (as contas das fotos)

var raio_ligado := false  # o raio do estudo, do drone até `alvo`
var voando := false  # fora do encaixe: os jatos acesos
var pulso := false  # a melhoria do pulso: a faixa da cintura acesa
var alvo := Vector3.ZERO
var alvo_tam := Vector2(2.2, 1.7)  # m: as linhas do escâner (a deitada, a em pé), do tamanho do lugar
var alvo_fundo := 5.0  # m: até onde o decalque das linhas atravessa (o lugar inteiro)
## Voando solto, o corpo visível vai entre os dois últimos passos da física, como o foco da câmera
## (`CameraSonda.foco_suave`): quem move o drone (`ModoSonda`) só o move nos passos, e desenhado onde o último passo o
## deixou ele pulava na frente da câmera lisa (PLANO-SONDA §8, a câmera tremendo atrás dele voltando à base). Guardado
## no corpo, fica preso ao casco, que é desenhado nos passos.
var suave := false
var _vis: Node3D
var _fis := Vector3.ZERO
var _fis_ant := Vector3.ZERO
var _suave_ant := false
var _chamas: Node3D
var _luz: OmniLight3D
var _leques: Array[MeshInstance3D] = []  # o deitado e o em pé
var _mats_leque: Array[ShaderMaterial] = []
var _linhas: Array[Decal] = []  # as linhas acesas na superfície
var _mat_olho: StandardMaterial3D
var _mat_olho_fundo: StandardMaterial3D
var _mat_pupila: StandardMaterial3D
var _mat_pulso: StandardMaterial3D
var _t := 0.0
var _pisca := 0.0


func _ready() -> void:
	process_physics_priority = 10  # depois de quem o move, como a câmera
	_vis = Node3D.new()
	_vis.name = "Visivel"
	add_child(_vis)
	# o corpo: as chapas na chapa da máquina, sem a poeira do chão; o olho, o fundo dele, a pupila e a faixa do pulso
	# em materiais deste drone, que mudam de cor
	var modelo: Node3D = CENA.instantiate()
	_vis.add_child(modelo)
	Andador.vestir(modelo, Transform3D.IDENTITY, true)
	# a pele (relatório §248): a foto da chapa pintada e a tinta gasta nas quinas
	DronePadrao.pintar(modelo, "pecas", Andador._material("pecas_pele", false, true))
	_chamas = modelo.find_child("Chamas", true, false)
	_mat_olho = _brilho(Color(0.35, 0.85, 1.0), 3.0, Color(0.1, 0.1, 0.1))
	_mat_olho_fundo = _brilho(Color(0.18, 0.6, 0.8), 2.2, Color(0.05, 0.1, 0.12))
	_mat_pupila = _brilho(Color(0.03, 0.12, 0.16), 1.0, Color(0.03, 0.06, 0.08))
	_mat_pulso = _brilho(Color(0.35, 0.85, 1.0), 2.4, Color(0.1, 0.1, 0.1))
	for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			match m.resource_name if m else "":
				"olho":
					mi.set_surface_override_material(k, _mat_olho)
				"olho_fundo":
					mi.set_surface_override_material(k, _mat_olho_fundo)
				"pupila":
					mi.set_surface_override_material(k, _mat_pupila)
				"pulso":
					mi.set_surface_override_material(k, _mat_pulso)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(0.4, 0.85, 1.0)
	_luz.light_energy = 1.2
	_luz.omni_range = 5.0
	_luz.position = Vector3(0, -0.2, 0)
	_vis.add_child(_luz)
	# o raio do escâner: os dois leques (um triângulo da lente, em (0, 0, 0), à linha, de (-0,5, 0, 1) a (0,5, 0, 1);
	# o jogo estica ele a cada quadro)
	var tri := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(-0.5, 0, 1), Vector3(0.5, 0, 1)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0)])
	tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	sh.code = LEQUE
	for k in 2:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("fase", k * 2.1)
		var mi := MeshInstance3D.new()
		mi.name = "Leque%d" % k
		mi.mesh = tri
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
		mi.top_level = true
		mi.visible = false
		add_child(mi)
		_leques.append(mi)
		_mats_leque.append(m)
	# as linhas: um risco fino aceso com um halo fraco em volta (o meio de um degradê), projetado do lado da lente
	var g := Gradient.new()
	var halo := Color(0.12, 0.12, 0.12)
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.42, 0.5, 0.58, 0.8, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0), halo * 0.3, halo, Color(1, 1, 1), halo, halo * 0.3, Color(0, 0, 0)])
	var risco := GradientTexture2D.new()
	risco.gradient = g
	risco.width = 8
	risco.height = 32
	risco.fill_from = Vector2(0, 0)
	risco.fill_to = Vector2(0, 1)
	for k in 2:
		var dc := Decal.new()
		dc.name = "Linha%d" % k
		dc.texture_emission = risco
		dc.emission_energy = 4.0
		dc.modulate = Color(0.35, 0.85, 1.0)
		dc.albedo_mix = 0.0
		dc.normal_fade = 0.35
		dc.upper_fade = 0.05
		dc.lower_fade = 0.05
		dc.top_level = true
		dc.visible = false
		add_child(dc)
		_linhas.append(dc)


static func _brilho(cor: Color, forca: float, base: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = forca
	return m


func _physics_process(_delta: float) -> void:
	var p := global_position
	# saindo do corpo, ou num pulo grande (o corpo novo, o save), não há de onde alisar
	_fis_ant = _fis if suave and _suave_ant and p.distance_to(_fis) < 3.0 else p
	_fis = p
	_suave_ant = suave


## Onde o drone aparece neste quadro.
func pos_suave() -> Vector3:
	if not suave:
		return global_position
	return _fis_ant.lerp(_fis, Engine.get_physics_interpolation_fraction())


func _process(delta: float) -> void:
	_t += delta
	_vis.position = global_basis.inverse() * (pos_suave() - global_position) if suave else Vector3.ZERO
	_pisca = maxf(0.0, _pisca - delta * 3.0)
	var vermelho := Color(1.0, 0.25, 0.15)
	var azul := Color(0.35, 0.85, 1.0)
	var ferido := 1.0 - clampf(vida / vida_max, 0.0, 1.0)
	# ferido, o olho pisca vermelho; mordido agora, acende vermelho
	var cor := azul.lerp(vermelho, maxf(_pisca, ferido * (0.5 + 0.5 * sin(_t * 9.0)) if ferido > 0.5 else 0.0))
	_mat_olho.emission = cor
	_mat_olho_fundo.emission = cor * 0.55
	_mat_pupila.emission = cor * 0.12
	_luz.light_color = cor
	# a faixa da cintura: acesa com o pulso, pulsando devagar; sem ele, escura
	_mat_pulso.emission_energy_multiplier = (1.8 + 0.8 * sin(_t * 3.0)) if pulso else 0.0
	_mat_pulso.albedo_color = Color(0.1, 0.1, 0.1) if pulso else Color(0.07, 0.075, 0.08)
	if _chamas:
		_chamas.visible = voando
	_raio_escaner()


## Os dois leques do escâner, da lente embaixo do drone até as linhas em volta de `alvo`: a deitada sobe e desce, a
## em pé vai de um lado ao outro, em ritmos diferentes (a varredura nunca se repete igual).
func _raio_escaner() -> void:
	var ligado := raio_ligado and visible
	for mi in _leques:
		mi.visible = ligado
	for dc in _linhas:
		dc.visible = ligado
	if not ligado:
		return
	var de := _vis.global_position + Vector3(0, -0.29, 0)  # o escâner embaixo
	var d := alvo - de
	var l := d.length()
	if l < 0.3:
		for mi in _leques:
			mi.visible = false
		for dc in _linhas:
			dc.visible = false
		return
	var dir := d / l
	var lado := dir.cross(Vector3.UP)
	lado = lado.normalized() if lado.length() > 0.05 else Vector3.RIGHT
	var cima := lado.cross(dir).normalized()
	var pulso := 0.85 + 0.15 * sin(_t * 7.0)
	# a deitada: a linha de lado a lado, varrendo em altura
	var c0 := alvo + cima * sin(_t * 2.3) * alvo_tam.y * 0.35
	_leque(0, de, c0, lado * alvo_tam.x, pulso)
	# a em pé: a linha de cima a baixo, varrendo de lado
	var c1 := alvo + lado * sin(_t * 1.6 + 1.0) * alvo_tam.x * 0.35
	_leque(1, de, c1, cima * alvo_tam.y, pulso * 0.8)


## Estica o leque `k` da lente `de` até a linha de centro `c` e de comprimento/direção `linha`.
func _leque(k: int, de: Vector3, c: Vector3, linha: Vector3, forca: float) -> void:
	var z := c - de
	var y := linha.cross(z)
	y = y.normalized() * 0.01 if y.length() > 0.0001 else Vector3.UP * 0.01
	_leques[k].global_transform = Transform3D(Basis(linha, y, z), de)
	_mats_leque[k].set_shader_parameter("forca", forca)
	# o decalque da linha: projeta no -Y dele, então o +Y olha para a lente; o X vai ao longo da linha
	var cima := -z.normalized()
	var ao_longo := (linha - cima * linha.dot(cima)).normalized()
	var dc := _linhas[k]
	dc.global_transform = Transform3D(Basis(ao_longo, cima, ao_longo.cross(cima)), c)
	dc.size = Vector3(linha.length(), alvo_fundo, 0.3)
	dc.emission_energy = 4.0 * forca


## O `EnxameNo` chama a cada mordida.
func levar_mordida(dano: float) -> void:
	if not presa_ativa or vida <= 0.0:
		return
	var d := dano * DANO * protege
	vida = maxf(0.0, vida - d)
	mordidas += 1
	_pisca = 1.0
	mordido.emit(d)
