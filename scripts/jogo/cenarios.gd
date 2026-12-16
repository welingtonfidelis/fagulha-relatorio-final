class_name Cenarios
extends Node
## Os cenários de teste dele (relatório §342), para ele mesmo provar a soltura (§341) e as pedras de encosta (§340).
## Ligados pelo arquivo `user://cenarios` (no PC: ~/.local/share/godot/app_userdata/Fagulha- Relatório Final/cenarios)
## ou por `--cenarios`. Com o medidor aberto (F3, ou L1 e R1 juntos por 2 s), o direcional deixa de dar as ordens da
## sonda e monta o teste:
## - cima: uma jaula laranja (quatro paredes, o chão e a tampa) em volta da sonda, onde ela está. De novo: tira;
## - baixo: um muro laranja 2,4 m à frente dela. De novo: tira;
## - esquerda: leva a sonda para o morro mais íngreme do planeta, um pouco acima, de frente para a descida;
## - direita: leva a sonda para o alto da próxima das pedras de encosta que prendiam (as 8 de laje mais alta), de
##   frente para ela.
## O medidor mostra os pulos de soltura e o tamanho do rastro. Fora do teclado e do controle, nada muda no jogo.

const ARQUIVO := "user://cenarios"
const COR := Color(1.0, 0.55, 0.15, 0.22)
## As caixas da jaula no espaço da sonda: [meio, tamanho]. O casco são duas esferas de 0,65 m a 1,45 m de altura, a
## 0,3 m para a frente e para trás: a jaula deixa 10 cm de folga.
const JAULA := [[Vector3(0, 1.2, -1.15), Vector3(2.0, 3.4, 0.2)], [Vector3(0, 1.2, 1.15), Vector3(2.0, 3.4, 0.2)],
	[Vector3(-0.85, 1.2, 0), Vector3(0.2, 3.4, 2.5)], [Vector3(0.85, 1.2, 0), Vector3(0.2, 3.4, 2.5)],
	[Vector3(0, 0.6, 0), Vector3(1.5, 0.2, 2.1)], [Vector3(0, 2.3, 0), Vector3(1.5, 0.2, 2.1)]]
const MURO := [[Vector3(0, 1.5, -2.4), Vector3(6.0, 4.0, 0.3)]]

var modo: ModoSonda
var jaula: StaticBody3D
var muro: StaticBody3D
var _morro: Array = []  # [o ponto, para cima (na horizontal), graus]
var _pedras: Array = []  # [o eixo, o raio, para onde o chão sobe (ângulo)]
var _pedra_k := 0

static var _mat: StandardMaterial3D


## (nos bots só com `--cenarios`: o arquivo no Mac não mexe no direcional dos outros bots)
static func ligado() -> bool:
	var args := OS.get_cmdline_user_args()
	if "--cenarios" in args:
		return true
	return FileAccess.file_exists(ARQUIVO) and not "--foto-sonda" in args


## O que o medidor mostra.
static func ajuda() -> String:
	return "testes no direcional: cima jaula · baixo muro · esquerda morro íngreme · direita pedra de encosta"


## O direcional, com o medidor aberto. Devolve se usou o evento.
func entrada(event: InputEvent) -> bool:
	if not HudTeste.canto:
		return false
	var c := modo.corpo
	if c == null or c.destruido:
		return false
	if event.is_action_pressed("sonda_apoio"):
		if jaula:
			jaula = _tirar(jaula)
		else:
			jaula = _caixas(c.andador.global_transform, JAULA)
			print("CENARIOS: a jaula em volta da sonda em %s (rastro de %d lugares)" % [c.andador.global_position, c._rastro.size()])
	elif event.is_action_pressed("sonda_mina"):
		if muro:
			muro = _tirar(muro)
		else:
			muro = _caixas(c.andador.global_transform, MURO)
			print("CENARIOS: o muro à frente da sonda em %s" % c.andador.global_position)
	elif event.is_action_pressed("sonda_pulso"):
		_ir_morro()
	elif event.is_action_pressed("sonda_aranha"):
		_ir_pedra()
	else:
		return false
	return true


func _tirar(n: Node) -> StaticBody3D:
	n.queue_free()
	return null


## Caixas sólidas e laranja, meio transparentes, no espaço `xf` (o da sonda), na camada dos sólidos.
func _caixas(xf: Transform3D, lista: Array) -> StaticBody3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = COR
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var corpo := StaticBody3D.new()
	corpo.name = "Cenario"
	for c: Array in lista:
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = c[1]
		forma.shape = caixa
		forma.position = c[0]
		corpo.add_child(forma)
		var malha := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = c[1]
		bm.material = _mat
		malha.mesh = bm
		malha.position = c[0]
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corpo.add_child(malha)
	modo.jogo.add_child(corpo)
	corpo.global_transform = xf
	return corpo


## Põe a sonda em `p` (no chão), de frente para `olha`, parada e cravada, como no Continuar.
func _ir(p: Vector3, olha: Vector3) -> void:
	if jaula:
		jaula = _tirar(jaula)
	if muro:
		muro = _tirar(muro)
	var c := modo.corpo
	var an := c.andador
	p.y = TerrenoTeste.altura(p.x, p.z)
	var d := olha - p
	var rumo := atan2(-d.x, -d.z)
	an.global_transform = Transform3D(Basis(Vector3.UP, rumo), p)
	an.vel = Vector3.ZERO
	an.giro = 0.0
	an.cravar()
	c._livre = Vector3.INF
	modo.jogo.camera.yaw = rumo


func _ir_morro() -> void:
	if _morro.is_empty():
		_achar_morro()
	var meio: Vector3 = _morro[0]
	var sobe: Vector3 = _morro[1]
	_ir(meio + sobe * 1.5, meio - sobe * 10.0)
	print("CENARIOS: no morro mais íngreme do planeta, %.0f° em (%.0f, %.0f)" % [float(_morro[2]), meio.x, meio.z])


## O ponto mais íngreme do território: numa grade de 6 m, depois de 1 m em volta do melhor.
func _achar_morro() -> void:
	var t0 := Time.get_ticks_msec()
	var m := TerrenoTeste.mundo()
	var melhor := [-1.0, 0.0, 0.0, Vector3.FORWARD]
	for passo in [6.0, 1.0]:
		var de := Vector2(-1100.0, -1100.0)
		var ate := Vector2(1100.0, 1100.0)
		if passo < 6.0:
			de = Vector2(float(melhor[1]) - 6.0, float(melhor[2]) - 6.0)
			ate = Vector2(float(melhor[1]) + 6.0, float(melhor[2]) + 6.0)
		var x := de.x
		while x <= ate.x:
			var z := de.y
			while z <= ate.y:
				var r := Vector2(x, z).length()
				if r > Mundo.BASE_RAIO + 10.0 and r < m.limite(x, z) - 40.0:
					var hx := (TerrenoTeste.altura(x + 1.5, z) - TerrenoTeste.altura(x - 1.5, z)) / 3.0
					var hz := (TerrenoTeste.altura(x, z + 1.5) - TerrenoTeste.altura(x, z - 1.5)) / 3.0
					var g := Vector2(hx, hz).length()
					if g > float(melhor[0]):
						melhor = [g, x, z, Vector3(hx, 0.0, hz) / maxf(g, 0.001)]
				z += passo
			x += passo
	_morro = [Vector3(float(melhor[1]), 0.0, float(melhor[2])), melhor[3], rad_to_deg(atan(float(melhor[0])))]
	print("CENARIOS: o morro mais íngreme achado em %d ms" % (Time.get_ticks_msec() - t0))


func _ir_pedra() -> void:
	if _pedras.is_empty():
		_achar_pedras()
	if _pedras.is_empty():
		print("CENARIOS: nenhuma pedra de encosta das que prendiam neste planeta")
		return
	var p: Array = _pedras[_pedra_k % _pedras.size()]
	_pedra_k += 1
	var e: Vector3 = p[0]
	var fora := Vector3(cos(float(p[2])), 0.0, sin(float(p[2])))
	_ir(e + fora * (float(p[1]) + 5.0), e)
	print("CENARIOS: acima da pedra de encosta %d de %d, em (%.0f, %.0f), raio %.1f m" % [(_pedra_k - 1) % _pedras.size() + 1,
		_pedras.size(), e.x, e.z, float(p[1])])


## As colunas da flora de encosta em que o topo fica entre a barriga de quem vem de cima e a de quem está embaixo (as
## que prendiam antes da §340, como no bot `--pedras`), as 8 de laje mais alta.
func _achar_pedras() -> void:
	var fl := modo.jogo.get_node_or_null("Paisagem/Flora") as Flora
	if fl == null:
		return
	var barriga := Pilotagem.CASCO_ALTO - Pilotagem.COLISAO
	var todas: Array = []
	for cs: CollisionShape3D in fl.get_node("Colisao").get_children():
		var cil := cs.shape as CylinderShape3D
		if cil == null or cil.radius < 0.5:
			continue
		var e := cs.global_position
		var longe := Vector2(e.x, e.z).length()
		if longe < 60.0 or longe > Num.TERRITORIO - 30.0:
			continue
		var topo := e.y + cil.height * 0.5
		var alto := -INF
		var baixo := INF
		var a_alto := 0.0
		for k in 16:
			var a := k * TAU / 16.0
			var g := TerrenoTeste.altura(e.x + cos(a) * (cil.radius + 1.0), e.z + sin(a) * (cil.radius + 1.0))
			if g > alto:
				alto = g
				a_alto = a
			baixo = minf(baixo, g)
		if alto + barriga > topo + 0.1 and baixo + barriga < topo - 0.1:
			todas.append([e, cil.radius, a_alto, topo - baixo - barriga])
	todas.sort_custom(func(x: Array, y: Array) -> bool: return float(x[3]) > float(y[3]))
	_pedras = todas.slice(0, 8)
