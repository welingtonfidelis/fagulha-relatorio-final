class_name EnxameNo
extends Node3D
## O enxame na cena (doc §20): guarda o `Enxame` (C++), roda o passo a 20 por segundo e desenha a cada quadro,
## interpolando entre os passos. Três MultiMesh: os de perto (malha detalhada, com sombra), os de longe (malha
## simples, sem sombra) e as carcaças.

const TICK := 0.05
const PASSOS_MAX := 3  # passos por quadro, no máximo, para não afundar quando o quadro demora

## O enxame da cena, para o tiro achar sem procurar na árvore.
static var atual: EnxameNo

var max_insetos := 20000
var max_perto := 1000
var max_carcacas := 6000
var dist_lod := 16.0  # o corredor tem 0,6 m: além disso a malha simples já basta

## A simulação em C++. `Object` para este script compilar mesmo se a extensão faltar (aí `montar` avisa).
var sim: Object
## Quem o enxame persegue e morde. Acima de `altura_voo` do chão, ninguém morde (doc §12.2).
var robo: Node3D
var altura_voo := 1.5  # o robô tem 1,2 m; o inseto, uns 0,6 m de altura
var dano_robo := 0.0
var dano_alvo := 0.0

var _acc := 0.0
var _mm_perto: MultiMeshInstance3D
var _mm_longe: MultiMeshInstance3D
var _mm_carc: MultiMeshInstance3D


## Monta o enxame sobre a grade do chão. `altura` recebe (x, z) e devolve a altura do chão ali.
func montar(origem: Vector2, passo: float, nx: int, nz: int, altura: Callable) -> bool:
	if not ClassDB.class_exists("Enxame"):
		push_error("Enxame: a extensão C++ não carregou (bin/enxame.gdextension)")
		return false
	sim = ClassDB.instantiate("Enxame")
	sim.configurar(max_insetos, max_perto, max_carcacas)
	var alturas := PackedFloat32Array()
	alturas.resize(nx * nz)
	for j in nz:
		var z := origem.y + (j + 0.5) * passo
		for i in nx:
			alturas[j * nx + i] = altura.call(origem.x + (i + 0.5) * passo, z)
	sim.definir_chao(origem.x, origem.y, passo, nx, nz, alturas)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/enxame/inseto.gdshader")
	_mm_perto = _multimesh(InsetoMalha.criar(InsetoMalha.PERTO), max_perto, mat, true)
	_mm_longe = _multimesh(InsetoMalha.criar(InsetoMalha.LONGE), max_insetos, mat, false)
	_mm_carc = _multimesh(InsetoMalha.criar(InsetoMalha.LONGE), max_carcacas, mat, false)
	sim.ligar_desenho(_mm_perto.multimesh.get_rid(), _mm_longe.multimesh.get_rid(), _mm_carc.multimesh.get_rid(), dist_lod)
	return true


func _multimesh(malha: Mesh, n: int, mat: Material, sombra: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O MultiMesh não sabe onde os insetos estão: a caixa cobre o mapa todo para não ser cortado.
	mi.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1000, 8000))
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	if sim == null:
		return
	_acc += delta
	var passos := 0
	while _acc >= TICK and passos < PASSOS_MAX:
		if is_instance_valid(robo):
			var p := robo.global_position
			sim.definir_robo(p, p.y - sim.altura(p.x, p.z) > altura_voo)
		sim.passo(TICK)
		dano_robo += sim.tirar_dano_robo()
		dano_alvo += sim.tirar_dano_alvo()
		_acc -= TICK
		passos += 1
	if _acc > TICK:
		_acc = 0.0
	var cam := get_viewport().get_camera_3d()
	sim.desenhar(_acc / TICK, cam.global_position if cam else Vector3.ZERO)


## Os números para a tela de teste (doc §22, Etapa 0).
func numeros() -> Dictionary:
	if sim == null:
		return {}
	return {
		"vivos": sim.vivos(),
		"fila": sim.na_fila(),
		"mortos": sim.mortos(),
		"perto": sim.desenhados_perto(),
		"carcaças": sim.carcacas(),
		"ms passo": snappedf(sim.ms_passo(), 0.01),
		"ms desenho": snappedf(sim.ms_desenho(), 0.01),
		"ms campo": snappedf(sim.ms_campo(), 0.01),
	}
