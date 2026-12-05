class_name RascunhoArmadura
extends Node3D
## Rascunhos do andador pesado (Etapa 4, doc §7 e §43), para o usuário escolher a forma antes de fazer de verdade.
## São três formas, todas com uns 6 m, a metralhadora giratória, os foguetes e a escotilha nas costas (aberta, com o
## berço do robô dentro). A pintura é a da base: chapa clara, juntas escuras, laranja e luzes azuis.
## - "bipede": pernas de joelho invertido e a cabine em caixa, a metralhadora embaixo do lado direito;
## - "gorila": curvado, braços compridos (a metralhadora no direito, o punho no esquerdo), pernas grossas e curtas,
##   os foguetes no ombro;
## - "quatro": um tanque que anda em quatro patas, com a torre em cima.
## O usuário escolheu o C, mas achou 6 m grande demais perto do robô e dos insetos ("acho que 3m estaria bom"):
## - "quatro3": o C com 3 m. O casco cresce por dentro para o robô caber (entra agachado pela escotilha de trás) e a
##   barriga fica a 0,65 m do chão (o corredor passa embaixo e é pisado).
## Parado, só a forma: sem esqueleto nem animação (isso vem depois da escolha). A frente é -Z, como o robô.

const VARIANTES := ["bipede", "gorila", "quatro"]
const NOMES := {"bipede": "A · Bípede", "gorila": "B · Gorila", "quatro": "C · Quatro patas", "quatro3": "C · 3 m"}
const ESCOTILHA := Vector2(1.05, 1.45)  # a abertura: o robô de 1,2 m cabe em pé

var variante := "bipede"
## Onde fica a borda de baixo da escotilha (no espaço da armadura): a foto põe o robô ali, entrando.
var soleira := Vector3.ZERO
var _casco: ShaderMaterial
var _escuro: ShaderMaterial
var _laranja: ShaderMaterial
var _metal: ShaderMaterial
var _listras: ShaderMaterial
var _azul: StandardMaterial3D
var _fogo: StandardMaterial3D
var _dentro: StandardMaterial3D


func _init(v := "bipede") -> void:
	variante = v
	name = NOMES.get(v, v)


## Monta a armadura; `chao_y` é a altura do chão embaixo dela (a poeira sobe dali).
func montar(chao_y: float) -> void:
	_casco = Acabamento.chapa(Color(0.8, 0.79, 0.75), 0.35, 0.55, 0.5 if variante == "quatro3" else 0.9, chao_y, 0.9)
	_escuro = Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, chao_y, 0.7)
	_laranja = Acabamento.chapa(Color(0.92, 0.45, 0.14), 0.25, 0.5, 0.0, chao_y, 0.6)
	_metal = Acabamento.chapa(Color(0.32, 0.32, 0.34), 0.8, 0.32, 0.0, chao_y, 0.4)
	_listras = Acabamento.listras(chao_y)
	_azul = Acabamento.luz(Color(0.35, 0.8, 1.0), 2.6)
	_fogo = Acabamento.luz(Color(1.0, 0.45, 0.15), 2.2)
	_dentro = StandardMaterial3D.new()
	_dentro.albedo_color = Color(0.04, 0.05, 0.06)
	_dentro.emission_enabled = true
	_dentro.emission = Color(0.1, 0.25, 0.35)
	_dentro.emission_energy_multiplier = 0.6
	_dentro.roughness = 0.9
	match variante:
		"bipede":
			_bipede()
		"gorila":
			_gorila()
		"quatro":
			_quatro()
		"quatro3":
			_quatro3()


# ---------------------------------------------------------------- A: o bípede

func _bipede() -> void:
	# a cabine: uma caixa com a frente em cunha e o convés em cima
	_caixa(self, Vector3(2.6, 1.9, 2.8), Vector3(0, 4.6, 0), _casco)
	_caixa(self, Vector3(2.4, 1.15, 0.32), Vector3(0, 4.45, -1.5), _casco, Vector3(0.55, 0, 0))
	_caixa(self, Vector3(2.0, 0.5, 2.2), Vector3(0, 3.5, 0.1), _escuro)
	_caixa(self, Vector3(2.2, 0.32, 2.0), Vector3(0, 5.7, 0.25), _casco)
	_caixa(self, Vector3(2.24, 0.1, 0.5), Vector3(0, 5.71, -0.55), _laranja)
	_caixa(self, Vector3(1.7, 0.16, 0.08), Vector3(0, 5.3, -1.42), _azul)  # o visor
	_caixa(self, Vector3(2.64, 0.14, 2.84), Vector3(0, 3.95, 0), _laranja)  # a faixa da cintura
	# o olho de cima e a antena
	_caixa(self, Vector3(0.6, 0.36, 0.55), Vector3(0.62, 6.04, -0.7), _escuro)
	_caixa(self, Vector3(0.3, 0.12, 0.06), Vector3(0.62, 6.06, -0.99), _azul)
	_cano(self, Vector3(-0.85, 5.86, 0.7), Vector3(-0.9, 6.75, 0.8), 0.025, _metal)
	_luzinha(Vector3(-0.9, 6.78, 0.8), _fogo)
	# as chaminés atrás
	for s in [-1.0, 1.0]:
		_cil(self, 0.13, 0.7, Vector3(s * 0.75, 6.0, 1.05), _metal, "y")
		_cil(self, 0.1, 0.06, Vector3(s * 0.75, 6.36, 1.05), _fogo, "y")
	_escotilha(Vector3(0, 4.62, 1.4))
	# as pernas: joelho para a frente, canela para trás, o pé de três dedos
	for s in [-1.0, 1.0]:
		var quadril := Vector3(s * 1.6, 3.85, 0.2)
		var joelho := Vector3(s * 1.72, 2.4, -0.85)
		var tornozelo := Vector3(s * 1.72, 0.95, 0.55)
		var pe := Vector3(s * 1.72, 0.28, 0.1)
		_junta(quadril, 0.42, 0.6)
		_barra(self, quadril, joelho, Vector2(0.55, 0.72), _casco)
		_barra(self, quadril + Vector3(s * 0.3, -0.05, -0.05), joelho + Vector3(s * 0.3, 0.1, 0.0), Vector2(0.08, 0.55), _laranja)
		_junta(joelho, 0.34, 0.66)
		_barra(self, joelho, tornozelo, Vector2(0.46, 0.56), _casco)
		_cano(self, quadril + Vector3(0, -0.4, 0.45), tornozelo + Vector3(0, 0.35, 0.32), 0.07, _metal)  # o pistão
		_junta(tornozelo, 0.27, 0.5)
		_barra(self, tornozelo, pe + Vector3(0, 0.12, 0), Vector2(0.36, 0.42), _escuro)
		_pe(pe, 1.0)
	# a metralhadora, embaixo do lado direito; os foguetes no ombro esquerdo
	_caixa(self, Vector3(0.55, 0.62, 1.1), Vector3(1.6, 4.0, -0.35), _escuro)
	_gatling(self, Vector3(1.6, 3.95, -0.95), Vector3(0, -0.03, -1), 1.9)
	_caixa(self, Vector3(0.5, 0.3, 0.6), Vector3(-1.2, 5.85, 0.05), _escuro)
	_foguetes(self, Vector3(-1.2, 6.25, -0.15), Vector3(0, 0.12, -1), 3, 3)
	for s in [-1.0, 1.0]:  # as luzes da frente
		_caixa(self, Vector3(0.22, 0.14, 0.06), Vector3(s * 1.05, 4.95, -1.43), _azul)


# ---------------------------------------------------------------- B: o gorila

func _gorila() -> void:
	var tronco := Node3D.new()
	tronco.name = "Tronco"
	add_child(tronco)
	tronco.position = Vector3(0, 3.55, 0.1)
	tronco.rotation.x = -0.25  # curvado para a frente
	_caixa(tronco, Vector3(3.0, 2.2, 2.2), Vector3(0, 1.2, 0), _casco)
	_caixa(tronco, Vector3(2.2, 0.75, 1.7), Vector3(0, -0.1, 0.1), _escuro)
	_caixa(tronco, Vector3(3.04, 0.14, 2.24), Vector3(0, 0.45, 0), _laranja)
	for s in [-1.0, 1.0]:  # os ombros altos
		_caixa(tronco, Vector3(1.15, 1.05, 1.7), Vector3(s * 1.8, 1.95, -0.1), _casco)
		_caixa(tronco, Vector3(1.19, 0.12, 0.9), Vector3(s * 1.8, 2.48, -0.3), _laranja)
	# a cabine, baixa, entre os ombros
	_caixa(tronco, Vector3(1.4, 0.85, 1.1), Vector3(0, 1.15, -1.45), _casco)
	_caixa(tronco, Vector3(1.05, 0.16, 0.06), Vector3(0, 1.28, -2.02), _azul)
	_caixa(tronco, Vector3(1.2, 0.3, 0.2), Vector3(0, 0.72, -2.0), _escuro)
	for s in [-1.0, 1.0]:
		_cil(tronco, 0.13, 0.8, Vector3(s * 0.85, 2.6, 0.75), _metal, "y")
		_cil(tronco, 0.1, 0.06, Vector3(s * 0.85, 3.01, 0.75), _fogo, "y")
	_escotilha(Vector3(0, 1.2, 1.1), tronco)
	# os foguetes em cima do ombro esquerdo
	_foguetes(tronco, Vector3(-1.8, 2.85, -0.1), Vector3(0, 0.3, -1), 2, 3)
	# as pernas curtas e grossas
	for s in [-1.0, 1.0]:
		var quadril := Vector3(s * 1.15, 3.3, 0.35)
		var joelho := Vector3(s * 1.35, 1.9, -0.15)
		var tornozelo := Vector3(s * 1.35, 0.6, 0.2)
		_junta(quadril, 0.5, 0.8)
		_barra(self, quadril, joelho, Vector2(0.85, 0.95), _casco)
		_junta(joelho, 0.42, 0.9)
		_caixa(self, Vector3(0.75, 0.7, 0.18), joelho + Vector3(0, 0.05, -0.48), _laranja, Vector3(-0.2, 0, 0))
		_barra(self, joelho, tornozelo, Vector2(0.78, 0.85), _casco)
		_cano(self, quadril + Vector3(s * 0.5, -0.2, 0.3), tornozelo + Vector3(s * 0.45, 0.25, 0.3), 0.08, _metal)
		_cil(self, 0.72, 0.42, tornozelo + Vector3(0, -0.36, -0.05), _escuro, "y")  # o pé redondo, de pisar
		for k in 3:
			_caixa(self, Vector3(0.3, 0.26, 0.42), tornozelo + Vector3((k - 1) * 0.36, -0.42, -0.72), _metal)
	# os braços: o ombro sai do tronco curvado
	for s in [-1.0, 1.0]:
		var ombro: Vector3 = tronco.transform * Vector3(s * 2.45, 1.85, -0.25)
		var cotovelo := ombro + Vector3(s * 0.3, -1.55, -0.45)
		_junta(ombro, 0.5, 0.7)
		_barra(self, ombro, cotovelo, Vector2(0.62, 0.7), _casco)
		_junta(cotovelo, 0.38, 0.66)
		if s > 0.0:  # o direito é a metralhadora inteira, apontada para a frente
			var g := cotovelo + Vector3(0, -0.15, -0.55)
			_caixa(self, Vector3(0.75, 0.75, 1.0), cotovelo + Vector3(0, -0.12, -0.25), _escuro)
			_gatling(self, g, Vector3(0, -0.05, -1), 2.1)
		else:  # o esquerdo é o punho, quase no chão
			var punho := cotovelo + Vector3(s * 0.05, -1.25, -0.75)
			_barra(self, cotovelo, punho, Vector2(0.62, 0.7), _casco)
			_caixa(self, Vector3(0.95, 0.85, 1.0), punho + Vector3(0, -0.25, -0.15), _escuro)
			_caixa(self, Vector3(0.99, 0.18, 0.5), punho + Vector3(0, 0.1, -0.35), _listras)


# ---------------------------------------------------------------- C: as quatro patas

func _quatro() -> void:
	_caixa(self, Vector3(3.0, 1.7, 4.0), Vector3(0, 3.1, 0), _casco)
	_caixa(self, Vector3(2.4, 0.5, 3.4), Vector3(0, 2.1, 0), _escuro)
	_caixa(self, Vector3(2.8, 1.0, 0.3), Vector3(0, 3.0, -2.1), _casco, Vector3(0.6, 0, 0))
	_caixa(self, Vector3(3.04, 0.14, 4.04), Vector3(0, 2.6, 0), _laranja)
	_escotilha(Vector3(0, 3.05, 2.0))
	# a torre
	_cil(self, 1.0, 0.3, Vector3(0, 4.1, -0.3), _escuro, "y")
	_caixa(self, Vector3(2.0, 0.9, 2.2), Vector3(0, 4.68, -0.35), _casco)
	_caixa(self, Vector3(1.5, 0.14, 0.06), Vector3(0, 4.85, -1.46), _azul)
	_caixa(self, Vector3(2.04, 0.12, 0.8), Vector3(0, 5.1, 0.2), _laranja)
	_caixa(self, Vector3(0.5, 0.3, 0.45), Vector3(-0.55, 5.28, -0.6), _escuro)
	_caixa(self, Vector3(0.26, 0.1, 0.06), Vector3(-0.55, 5.3, -0.84), _azul)
	_cano(self, Vector3(0.7, 5.12, 0.6), Vector3(0.75, 5.9, 0.7), 0.025, _metal)
	_luzinha(Vector3(0.75, 5.93, 0.7), _fogo)
	for s in [-1.0, 1.0]:
		_gatling(self, Vector3(s * 0.55, 4.55, -1.5), Vector3(0, 0, -1), 1.7)
		_foguetes(self, Vector3(s * 1.38, 4.72, -0.3), Vector3(0, 0.15, -1), 3, 2)
		_cil(self, 0.12, 0.6, Vector3(s * 1.1, 4.25, 1.75), _metal, "y")
		_cil(self, 0.09, 0.06, Vector3(s * 1.1, 4.56, 1.75), _fogo, "y")
	# as patas: sobem para fora e descem até o chão
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var quadril := Vector3(sx * 1.55, 3.2, sz * 1.5)
			var joelho := Vector3(sx * 2.75, 4.25, sz * 2.25)
			var pe := Vector3(sx * 3.25, 0.25, sz * 2.75)
			_junta(quadril, 0.42, 0.55)
			_barra(self, quadril, joelho, Vector2(0.5, 0.62), _casco)
			_junta(joelho, 0.36, 0.6)
			_barra(self, joelho, pe + Vector3(0, 0.3, 0), Vector2(0.46, 0.5), _casco)
			_barra(self, joelho.lerp(pe, 0.18), joelho.lerp(pe, 0.42), Vector2(0.5, 0.54), _laranja)
			_cano(self, quadril + Vector3(0, 0.6, 0), joelho.lerp(pe, 0.3), 0.07, _metal)
			_cil(self, 0.5, 0.3, pe + Vector3(0, -0.05, 0), _escuro, "y")


# ---------------------------------------------------------------- C com 3 m

func _quatro3() -> void:
	# o casco: 1,25 m de alto por dentro da escotilha, a barriga a 0,65 m do chão
	_caixa(self, Vector3(1.9, 1.25, 2.5), Vector3(0, 1.55, 0), _casco, Vector3.ZERO, 0.05)
	_caixa(self, Vector3(1.5, 0.3, 2.1), Vector3(0, 0.82, 0), _escuro, Vector3.ZERO, 0.05)
	_caixa(self, Vector3(1.8, 0.72, 0.18), Vector3(0, 1.5, -1.33), _casco, Vector3(0.6, 0, 0), 0.04)
	_caixa(self, Vector3(1.94, 0.09, 2.54), Vector3(0, 1.2, 0), _laranja, Vector3.ZERO, 0.03)
	for s in [-1.0, 1.0]:  # as luzes da frente
		_caixa(self, Vector3(0.16, 0.09, 0.04), Vector3(s * 0.7, 1.95, -1.27), _azul, Vector3.ZERO, 0.02)
	_escotilha(Vector3(0, 1.52, 1.25), self, Vector2(0.82, 1.05))
	# a torre, com as duas metralhadoras e as duas caixas de foguetes
	_cil(self, 0.62, 0.16, Vector3(0, 2.25, -0.15), _escuro, "y")
	_caixa(self, Vector3(1.3, 0.56, 1.4), Vector3(0, 2.6, -0.2), _casco, Vector3.ZERO, 0.05)
	_caixa(self, Vector3(1.0, 0.09, 0.04), Vector3(0, 2.7, -0.91), _azul, Vector3.ZERO, 0.02)
	_caixa(self, Vector3(1.32, 0.07, 0.5), Vector3(0, 2.86, 0.15), _laranja, Vector3.ZERO, 0.02)
	_caixa(self, Vector3(0.32, 0.2, 0.3), Vector3(-0.35, 2.98, -0.4), _escuro, Vector3.ZERO, 0.03)
	_caixa(self, Vector3(0.18, 0.06, 0.04), Vector3(-0.35, 3.0, -0.56), _azul, Vector3.ZERO, 0.01)
	_cano(self, Vector3(0.45, 2.88, 0.35), Vector3(0.48, 3.35, 0.4), 0.018, _metal)
	_luzinha(Vector3(0.48, 3.37, 0.4), _fogo, 0.04)
	for s in [-1.0, 1.0]:
		_gatling(self, Vector3(s * 0.36, 2.52, -0.95), Vector3(0, 0, -1), 0.95, 0.55)
		_foguetes(self, Vector3(s * 0.88, 2.64, -0.2), Vector3(0, 0.15, -1), 3, 2, 0.55)
		_cil(self, 0.07, 0.36, Vector3(s * 0.62, 2.4, 1.05), _metal, "y")
		_cil(self, 0.055, 0.04, Vector3(s * 0.62, 2.59, 1.05), _fogo, "y")
	# as patas
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var quadril := Vector3(sx * 0.98, 1.6, sz * 0.9)
			var joelho := Vector3(sx * 1.68, 2.25, sz * 1.38)
			var pe := Vector3(sx * 1.98, 0.14, sz * 1.7)
			_junta(quadril, 0.25, 0.34)
			_barra(self, quadril, joelho, Vector2(0.3, 0.38), _casco)
			_junta(joelho, 0.21, 0.36)
			_barra(self, joelho, pe + Vector3(0, 0.18, 0), Vector2(0.28, 0.31), _casco)
			_barra(self, joelho.lerp(pe, 0.18), joelho.lerp(pe, 0.42), Vector2(0.31, 0.34), _laranja)
			_cano(self, quadril + Vector3(0, 0.36, 0), joelho.lerp(pe, 0.3), 0.045, _metal)
			_cil(self, 0.3, 0.18, pe + Vector3(0, -0.03, 0), _escuro, "y")


# ---------------------------------------------------------------- as peças

## A escotilha nas costas: a moldura em listras, o escuro de dentro com o berço e a luz, e a porta aberta para cima.
## `centro` é o meio da abertura, na face de trás.
func _escotilha(centro: Vector3, pai: Node3D = self, a := ESCOTILHA) -> void:
	_caixa(pai, Vector3(a.x + 0.2, a.y + 0.2, 0.08), centro + Vector3(0, 0, 0.02), _listras)
	_caixa(pai, Vector3(a.x, a.y, 0.1), centro + Vector3(0, 0, 0.05), _dentro)
	_caixa(pai, Vector3(a.x * 0.55, a.y * 0.55, 0.04), centro + Vector3(0, -a.y * 0.12, 0.1), _escuro)  # o berço
	_caixa(pai, Vector3(a.x * 0.8, 0.05, 0.04), centro + Vector3(0, a.y * 0.42, 0.1), _azul)
	var dobra := Node3D.new()
	pai.add_child(dobra)
	dobra.position = centro + Vector3(0, a.y * 0.5 + 0.08, 0.1)
	dobra.rotation.x = -1.3  # aberta para cima e para fora
	_caixa(dobra, Vector3(a.x + 0.16, a.y + 0.14, 0.14), Vector3(0, -(a.y + 0.14) * 0.5, 0.0), _casco)
	_caixa(dobra, Vector3(a.x * 0.7, 0.1, 0.02), Vector3(0, -a.y * 0.75, -0.08), _laranja)
	for s in [-1.0, 1.0]:  # os pistões da porta
		_cano(pai, centro + Vector3(s * (a.x * 0.5 + 0.05), a.y * 0.1, 0.06), dobra.position + dobra.basis * Vector3(s * (a.x * 0.5 + 0.02), -a.y * 0.55, 0.0), 0.03, _metal)
	var local: Vector3 = centro + Vector3(0, -a.y * 0.5, 0.3)
	soleira = (pai.transform * local) if pai != self else local


## Uma caixa chanfrada de tamanho `t` em `pos`, girada por `giro` (em radianos, XYZ).
func _caixa(pai: Node3D, t: Vector3, pos: Vector3, mat: Material, giro := Vector3.ZERO, k := 0.07) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Acabamento.caixa(t, k)
	mi.material_override = mat
	pai.add_child(mi)
	mi.position = pos
	mi.rotation = giro
	return mi


## Uma barra de seção `seção` (x de lado, y de frente) de `a` até `b`, com o lado sempre para o lado (eixo X).
func _barra(pai: Node3D, a: Vector3, b: Vector3, secao: Vector2, mat: Material) -> MeshInstance3D:
	var d := b - a
	var mi := MeshInstance3D.new()
	mi.mesh = Acabamento.caixa(Vector3(secao.x, d.length(), secao.y), 0.06)
	mi.material_override = mat
	pai.add_child(mi)
	mi.position = (a + b) * 0.5
	var y := d.normalized()
	var x0 := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK
	var x := (x0 - y * y.dot(x0)).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	return mi


## Um cilindro deitado no eixo `eixo` ("x", "y" ou "z").
func _cil(pai: Node3D, r: float, h: float, pos: Vector3, mat: Material, eixo := "x") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Acabamento.cilindro(r, r, h, 18)
	mi.material_override = mat
	pai.add_child(mi)
	mi.position = pos
	match eixo:
		"x":
			mi.rotation.z = PI * 0.5
		"z":
			mi.rotation.x = PI * 0.5
	return mi


## Um cano redondo de `a` até `b`.
func _cano(pai: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var d := b - a
	var mi := MeshInstance3D.new()
	mi.mesh = Acabamento.cilindro(r, r, d.length(), 10)
	mi.material_override = mat
	pai.add_child(mi)
	mi.position = (a + b) * 0.5
	mi.basis = TropaVisual._apontar(d.normalized())


## Uma junta: o cilindro escuro deitado de lado, com as tampas laranja.
func _junta(pos: Vector3, r: float, larg: float) -> void:
	_cil(self, r, larg, pos, _escuro, "x")
	_cil(self, r * 0.55, larg + 0.08, pos, _laranja, "x")


func _luzinha(pos: Vector3, mat: Material, r := 0.06) -> void:
	var mi := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	mi.mesh = b
	mi.material_override = mat
	add_child(mi)
	mi.position = pos


## O pé de três dedos e o esporão de trás.
func _pe(pos: Vector3, tam: float) -> void:
	_caixa(self, Vector3(0.85, 0.24, 1.0) * tam, pos + Vector3(0, -0.06, -0.1), _casco)
	for k in 3:
		var x := (k - 1) * 0.34 * tam
		var giro := Vector3(0, -(k - 1) * 0.25, 0)
		_caixa(self, Vector3(0.26, 0.2, 0.7) * tam, pos + Vector3(x * 1.2, -0.1, -0.85 * tam), _metal, giro)
		_caixa(self, Vector3(0.27, 0.08, 0.16) * tam, pos + Vector3(x * 1.35, -0.02, -1.15 * tam), _laranja, giro)
	_caixa(self, Vector3(0.26, 0.2, 0.55) * tam, pos + Vector3(0, -0.1, 0.62 * tam), _metal)


## A metralhadora giratória: seis canos em volta do eixo, a caixa do motor atrás e a esteira da munição.
func _gatling(pai: Node3D, pos: Vector3, dir: Vector3, comp: float, k := 1.0) -> void:
	var g := Node3D.new()
	pai.add_child(g)
	g.position = pos
	g.basis = Basis.looking_at(dir.normalized(), Vector3.UP)
	_cil(g, 0.34 * k, 0.7 * k, Vector3(0, 0, 0.15 * k), _escuro, "z")
	_cil(g, 0.36 * k, 0.12 * k, Vector3(0, 0, -0.18 * k), _laranja, "z")
	var meio := -0.25 * k - comp * 0.5
	_cil(g, 0.07 * k, comp, Vector3(0, 0, meio), _escuro, "z")
	for i in 6:
		var a := TAU * i / 6.0
		_cil(g, 0.058 * k, comp, Vector3(cos(a), sin(a), 0) * 0.17 * k + Vector3(0, 0, meio), _metal, "z")
	_cil(g, 0.27 * k, 0.09 * k, Vector3(0, 0, -0.25 * k - comp * 0.45), _escuro, "z")
	_cil(g, 0.26 * k, 0.12 * k, Vector3(0, 0, -0.2 * k - comp), _escuro, "z")
	_caixa(g, Vector3(0.55, 0.55, 0.65) * k, Vector3(0, 0, 0.75 * k), _casco, Vector3.ZERO, 0.07 * k)
	_caixa(g, Vector3(0.2, 0.42, 0.75) * k, Vector3(0.4, -0.08, 0.4) * k, _metal, Vector3.ZERO, 0.07 * k)


## A caixa de foguetes: `linhas` × `colunas` tubos na frente, cada um com a ponta laranja.
func _foguetes(pai: Node3D, pos: Vector3, dir: Vector3, linhas: int, colunas: int, k := 1.0) -> void:
	var f := Node3D.new()
	pai.add_child(f)
	f.position = pos
	f.basis = Basis.looking_at(dir.normalized(), Vector3.UP)
	var passo := 0.3 * k
	var w := colunas * passo + 0.2 * k
	var h := linhas * passo + 0.2 * k
	var d := 1.15 * k
	_caixa(f, Vector3(w, h, d), Vector3.ZERO, _casco, Vector3.ZERO, 0.07 * k)
	_caixa(f, Vector3(w + 0.02, 0.12 * k, d * 0.5), Vector3(0, -h * 0.5 + 0.12 * k, 0.15 * k), _listras, Vector3.ZERO, 0.03)
	for i in linhas:
		for j in colunas:
			var p := Vector3((j - (colunas - 1) * 0.5) * passo, (i - (linhas - 1) * 0.5) * passo, -d * 0.5)
			_cil(f, 0.115 * k, 0.08 * k, p + Vector3(0, 0, -0.02 * k), _escuro, "z")
			var ponta := MeshInstance3D.new()
			ponta.mesh = Acabamento.cilindro(0.0, 0.075 * k, 0.16 * k, 10)
			ponta.material_override = _laranja
			f.add_child(ponta)
			ponta.position = p + Vector3(0, 0, -0.04 * k)
			ponta.rotation.x = -PI * 0.5
