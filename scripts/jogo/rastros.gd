class_name Rastros
extends Node3D
## Os rastros (docs/PLANO-SONDA.md, P5, passo 2; relatório §165): trilhas de pegadas no chão que saem de cada ninho
## para os `POR_NINHO` lugares mais perto dele. Pares de marcas escuras, como passos de inseto, seguindo o chão: fortes
## e cheias perto do ninho, fracas e falhando perto do lugar. Seguir uma trilha leva a um lugar, mesmo além do alcance
## dos sensores; segui-la ao contrário leva ao ninho.
##
## Barato: uma MultiMesh por trilha (até `MAX` marcas no mapa todo), sem sombra, e as marcas somem com a distância
## (`SOME`). Pela semente do planeta: o mesmo planeta tem as mesmas trilhas.

const POR_NINHO := 2
const PASSO := 0.9  # m entre dois pares de marcas
const LARGO := 0.56  # m entre a marca da esquerda e a da direita
const MARCA := Vector2(0.22, 0.4)  # m: a largura e o comprimento de uma marca
const FORTE := 0.95  # a força das marcas perto do ninho
const FRACO := 0.3  # e perto do lugar
const FALHA := 0.45  # perto do lugar, a parte das marcas que falta
## O chão pisado embaixo das marcas: uma mancha larga e fraca a cada `PISADO_A_CADA` pares, que deixa a trilha
## legível de longe (as marcas sozinhas somem na textura do chão).
const PISADO := Vector2(7.0, 5.0)  # o tamanho dela, em marcas
const PISADO_A_CADA := 2
const PISADO_FORCA := 0.3
const SOME := Vector2(70.0, 110.0)  # m: as marcas começam a sumir e somem de todo
const MAX := 4000  # marcas no mapa todo
const COR := Color(0.035, 0.025, 0.02)
const BASE_LIVRE := 50.0  # m: a clareira da base fica sem marcas

const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform vec4 cor : source_color;
uniform vec2 some;
varying float forca;
varying float mole;
void vertex() {
	forca = INSTANCE_CUSTOM.r;
	mole = INSTANCE_CUSTOM.g;  // 1: o chão pisado, de borda macia
}
void fragment() {
	// uma gota comprida, mais escura na ponta da frente (a garra)
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q * vec2(1.0, 0.9));
	float a = (1.0 - smoothstep(mix(0.55, 0.0, mole), 1.0, r)) * mix(0.7 + 0.3 * smoothstep(0.2, -0.6, q.y), 1.0, mole) * forca;
	a *= 1.0 - smoothstep(some.x, some.y, length(VERTEX));
	ALBEDO = cor.rgb;
	ROUGHNESS = 1.0;
	ALPHA = a;
}
"""

## Uma por trilha: {ninho (k), lugar (id), de, ate (as pontas no chão), marcas, no}
var trilhas: Array[Dictionary] = []
var marcas := 0  # no mapa todo
var _mat: ShaderMaterial
var _malha: PlaneMesh


func montar(m: ModoSonda) -> void:
	var t0 := Time.get_ticks_usec()
	var ninhos := m.jogo.ninhos
	var lugares := m.jogo.planeta.lugares
	if ninhos == null or lugares.is_empty():
		return
	var mundo := TerrenoTeste.mundo()
	# as trilhas: de cada ninho aos lugares mais perto
	var pares: Array[Array] = []
	var total := 0.0
	for n: Dictionary in ninhos.lista:
		var np: Vector3 = n["pos"]
		var perto := lugares.duplicate()
		perto.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return Vector2(a["pos"].x - np.x, a["pos"].z - np.z).length() < Vector2(b["pos"].x - np.x, b["pos"].z - np.z).length())
		for i in mini(POR_NINHO, perto.size()):
			var l: Dictionary = perto[i]
			var dir := Vector3(l["pos"].x - np.x, 0, l["pos"].z - np.z)
			var len := dir.length()
			dir /= maxf(len, 0.01)
			var de := np + dir * (float(Ninhos.RAIO[n["tipo"]]) + 2.0)
			var ate: Vector3 = l["pos"] - dir * (float(m._raio_de.get(int(l["id"]), 2.0)) + 3.0)
			pares.append([n, l, de, ate])
			total += Vector2(ate.x - de.x, ate.z - de.z).length()
	var passo := maxf(PASSO, total * 2.5 / MAX)  # (mais espaçadas se o mapa tiver trilhas demais; o pisado conta)
	_preparar()
	for par in pares:
		var n: Dictionary = par[0]
		var l: Dictionary = par[1]
		var rng := RandomNumberGenerator.new()
		rng.seed = mundo.semente * 733 + int(n["k"]) * 97 + int(l["id"]) * 13
		var xf := _marcas(par[2], par[3], passo, rng, mundo, ninhos)
		var no := _multimesh(xf, "Trilha%d_%d" % [int(n["k"]), int(l["id"])])
		trilhas.append({"ninho": int(n["k"]), "lugar": int(l["id"]), "de": par[2], "ate": par[3], "marcas": xf.size(), "no": no})
		marcas += xf.size()
	print("SONDA: %d rastros (%d marcas, passo %.1f m) em %.1f ms" % [trilhas.size(), marcas, passo, (Time.get_ticks_usec() - t0) / 1000.0])


func _preparar() -> void:
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("cor", COR)
	_mat.set_shader_parameter("some", SOME)
	_malha = PlaneMesh.new()
	_malha.size = MARCA


## As marcas de uma trilha de `de` a `ate`: uma curva larga (o meio puxado para um lado) com um zigue-zague leve, um
## par de marcas a cada `passo` m, e o chão pisado embaixo. Devolve [Transform3D, força, macia] de cada marca.
func _marcas(de: Vector3, ate: Vector3, passo: float, rng: RandomNumberGenerator, mundo: Mundo, ninhos: Ninhos) -> Array:
	var r: Array = []
	var reta := Vector3(ate.x - de.x, 0, ate.z - de.z)
	var len := reta.length()
	if len < 4.0:
		return r
	var lado := Vector3(-reta.z, 0, reta.x) / len
	var meio := (de + ate) * 0.5 + lado * len * rng.randf_range(-0.18, 0.18)
	var fase := rng.randf() * TAU
	var n := int(len / passo)
	for i in n:
		var t := (i + 0.5) / n
		var p := de.lerp(meio, t).lerp(meio.lerp(ate, t), t)  # a curva de Bézier
		var tan := ((meio - de) * (1.0 - t) + (ate - meio) * t)
		tan.y = 0.0
		tan = tan.normalized()
		var perp := Vector3(-tan.z, 0, tan.x)
		p += perp * sin(t * len * 0.07 + fase) * 1.4
		if rng.randf() > lerpf(1.0, 1.0 - FALHA, t):
			continue
		var forca := lerpf(FORTE, FRACO, t) * rng.randf_range(0.8, 1.1)
		if i % PISADO_A_CADA == 0 and Vector2(p.x, p.z).length() >= BASE_LIVRE and mundo.agua(p.x, p.z) <= -INF and not _no_ninho(p, ninhos):
			var nc := _normal(p.x, p.z)
			var fc := (tan - nc * tan.dot(nc)).normalized()
			var bc := Basis(nc.cross(fc) * PISADO.x, nc, fc * PISADO.y)
			var pc := Vector3(p.x, TerrenoTeste.altura_rapida(p.x, p.z) + 0.03, p.z)
			r.append([Transform3D(bc, pc + nc * 0.02), PISADO_FORCA * lerpf(1.0, 0.5, t), 1.0])
		for s in [-1.0, 1.0]:
			var q: Vector3 = p + perp * s * LARGO * 0.5 + tan * s * 0.14 + Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06))
			if Vector2(q.x, q.z).length() < BASE_LIVRE or mundo.agua(q.x, q.z) > -INF or _no_ninho(q, ninhos):
				continue
			var nor := _normal(q.x, q.z)
			var frente := (tan - nor * tan.dot(nor)).normalized().rotated(nor, s * 0.3)
			var dir := nor.cross(frente)
			var b := Basis(dir, nor, frente)
			q.y = TerrenoTeste.altura_rapida(q.x, q.z) + 0.04
			r.append([Transform3D(b, q + nor * 0.02), forca, 0.0])
	return r


func _no_ninho(q: Vector3, ninhos: Ninhos) -> bool:
	for n: Dictionary in ninhos.lista:
		var p: Vector3 = n["pos"]
		if Vector2(q.x - p.x, q.z - p.z).length() < float(Ninhos.RAIO[n["tipo"]]) + 1.0:
			return true
	return false


## A normal do chão em (x, z), pela grade do Terrain3D.
static func _normal(x: float, z: float) -> Vector3:
	var e := 0.6
	var hx := TerrenoTeste.altura_rapida(x + e, z) - TerrenoTeste.altura_rapida(x - e, z)
	var hz := TerrenoTeste.altura_rapida(x, z + e) - TerrenoTeste.altura_rapida(x, z - e)
	return Vector3(-hx, 2.0 * e, -hz).normalized()


func _multimesh(xf: Array, nome: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _malha
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i][0])
		mm.set_instance_custom_data(i, Color(float(xf[i][1]), float(xf[i][2]), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
