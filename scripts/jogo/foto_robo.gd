class_name FotoRobo
extends Node
## Fotos do nosso robô como ele é hoje, para ele rascunhar uma versão mais adulta (doc §135): `godot --path . --
## --foto-robo`, em tools/capturas/robo/NN_nome.png (a folha: python3 tools/folha_telas.py robo). O robô de
## verdade (`Armadura`, o modelo do vale com as peças das melhorias), num chão plano perto do módulo:
## - de corpo inteiro: de frente, em 3/4, de lado, de costas e em 3/4 de costas;
## - o rosto de perto, mirando com a pistola, no pulo duplo com os jatos, andando e sentado;
## - com as armas (os lançadores e a arma dupla), de frente e de costas; os lançadores de perto e cada arma do
##   punho para fora (doc §139);
## - a escala: ao lado de um robô da tropa e de um corredor;
## - e na tela do jogo, pela câmera de sempre, com o HUD.

var j: Jogo
var cam: Camera3D
var _n := 0
var giro := 0.0  # para onde o robô olha (a frente dele)
var p := Vector3.ZERO  # onde ele está


func fotografar(jogo: Jogo) -> void:
	j = jogo
	j.partida.tempo = 99999.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/robo"))
	var c := j.base.modulo.centro()
	# o lugar: a volta do módulo onde o chão é mais plano, a 30 m
	var melhor := INF
	var dir := Vector3.FORWARD
	for k in 16:
		var d := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
		var q := c + d * 30.0
		var h0 := TerrenoTeste.altura(q.x, q.z)
		var v := 0.0
		for o: Vector3 in [Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
			v += absf(TerrenoTeste.altura(q.x + o.x, q.z + o.z) - h0)
		if v < melhor:
			melhor = v
			dir = d
	p = c + dir * 30.0
	p.y = TerrenoTeste.altura(p.x, p.z) + 0.05
	# o robô de costas para o módulo, olhando para fora
	giro = atan2(-dir.x, -dir.z)
	await _por_robo()
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.fov = 34.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _segundos(1.5)
	var a := Porte.alto()
	var meio := p + Vector3(0, a * 0.5, 0)
	await _vista("frente", 0.0, 3.6, a * 0.55, meio)
	await _vista("tres_quartos", 0.7, 3.6, a * 0.65, meio)
	await _vista("lado", PI * 0.5, 3.6, a * 0.5, meio)
	# as pernas de perto, de lado (doc §139): o pé bipartido, a joelheira curva e o atuador do joelho
	await _vista("pernas_lado", PI * 0.5 + 0.25, 1.5, a * 0.22, p + Vector3(0, a * 0.24, 0))
	await _vista("costas", PI, 3.6, a * 0.6, meio)
	await _vista("tres_quartos_costas", PI - 0.7, 3.6, a * 0.75, meio)
	await _vista("rosto", 0.35, 1.7, a * 0.84, p + Vector3(0, a * 0.78, 0))
	# mirando: o L2 segurado, o braço com a pistola para a frente
	j.camera.yaw = giro
	Input.action_press("mirar")
	await _segundos(0.8)
	await _vista("mirando", 0.9, 3.4, a * 0.7, meio)
	Input.action_release("mirar")
	await _segundos(0.5)
	# no pulo duplo: subindo com os jatos dos pés acesos (o voo saiu, doc §138)
	j.armadura.teleportar(p + Vector3(0, 1.6, 0), Armadura.Estado.AR, Vector3(0, Ajustes.PULO_DUPLO, 0))
	j.armadura.impulso = 1.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ar := j.armadura.global_position + Vector3(0, a * 0.5, 0)
	await _vista_em("pulo_duplo", ar + _rumo(0.8) * 4.2 + Vector3(0, -0.6, 0), ar)
	await _por_robo()
	# andando (no meio da passada) e sentado (doc §136: as pernas do RECON-01 são mais longas)
	Input.action_press("frente")
	await _segundos(0.9)
	var anda := j.armadura.global_position + Vector3(0, a * 0.5, 0)
	await _vista_em("andando", anda + _rumo(PI * 0.5) * 3.6 + Vector3(0, a * 0.1, 0), anda)
	var joelhos := j.armadura.global_position + Vector3(0, a * 0.24, 0)
	await _vista_em("andando_pernas", joelhos + _rumo(PI * 0.5) * 1.5, joelhos)
	Input.action_release("frente")
	await _por_robo()
	# sentado no chão: a pose da espera (abaixar saiu do jogo; sentar só fica ligado durante a foto)
	Armadura.pode_sentar = true
	j.armadura.postura = 2
	await _segundos(1.6)
	await _vista("sentado", 0.9, 3.4, a * 0.45, p + Vector3(0, a * 0.3, 0))
	j.armadura.postura = 0
	Armadura.pode_sentar = false
	await _segundos(1.0)
	await _por_robo()
	# com as armas: os dois lançadores da mochila e a arma dupla, uma em cada punho (o RECON-01 só veste as armas,
	# doc §137)
	j.armadura.visual.vestir_melhorias(["lanca_misseis", "lanca_granadas", "arma_duplo"])
	await _segundos(0.6)
	await _vista("armas_frente", 0.6, 3.6, a * 0.65, meio)
	await _vista("armas_costas", PI - 0.6, 3.6, a * 0.75, meio)
	# de perto (doc §139): os lançadores nas costas e cada arma do punho para fora, com o braço parado; a câmera pela
	# frente de verdade do robô (depois de andar e sentar ele pode ter ficado um pouco virado)
	giro = j.armadura.visual.rotation.y
	var ombros := p + Vector3(0, a * 0.8, 0)
	await _vista_em("lancadores", ombros + _rumo(PI - 0.8) * 1.6 + Vector3(0, a * 0.25, 0), ombros)
	# as armas com o L2 segurado: o braço na pose de tiro, a arma apontada para a frente, vista de lado
	var v := j.armadura.visual
	v.arma_vitrine = 1.0
	j.camera.yaw = giro
	Input.action_press("mirar")
	for arma: String in ["pistola", "rajada", "canhao", "precisao"]:
		v.vestir_melhorias(["arma_" + arma])
		await _segundos(0.6)
		var mao := (v.j["punhoD"] as Node3D).global_position
		await _vista_em("arma_" + arma, mao + _rumo(-1.2) * 1.2 + Vector3(0, a * 0.08, 0), mao + _rumo(0) * 0.25)
	Input.action_release("mirar")
	v.arma_vitrine = -1.0
	await _segundos(0.3)
	# a escala: um robô da tropa (o atirador) e um corredor ao lado
	var lado := _rumo(PI * 0.5)
	var fab := _fabrica()
	if fab:
		if j.tropa.nascer("atirador", fab):
			var s: Node3D = j.tropa.vivos().back()
			s.global_position = p + lado * 1.6
			s.set_physics_process(false)
			s.set_process(false)
	var sim: Object = j.enxame.sim
	sim.soltar(1, p - lado * 2.6, 0.1, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _vista("escala", 0.1, 8.0, a * 0.8, meio)
	sim.limpar()
	# a tela do jogo: a câmera de sempre, atrás do robô, com o HUD
	j.camera.yaw = giro
	j.camera.pitch = -0.12
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _segundos(1.2)
	_n += 1
	var caminho := await j.foto("robo/%02d_na_tela_do_jogo" % _n)
	print("FOTO ROBO OK (%d fotos)" % _n)
	j.fechar(0 if caminho != "" else 1)


## O robô no lugar, olhando para `giro`: ele guarda o rumo de quando andou ou mirou, então mira um instante com a
## câmera do jogo virada para lá.
func _por_robo() -> void:
	j.camera.yaw = giro
	j.camera.pitch = -0.1
	j.armadura.teleportar(p, Armadura.Estado.CHAO)
	Input.action_press("mirar")
	await _segundos(0.4)
	Input.action_release("mirar")
	await _segundos(0.4)


## A direção (no chão) a `ang` da frente do robô (a frente do modelo é o -z dele), girando para a esquerda dele.
func _rumo(ang: float) -> Vector3:
	var g := giro + ang
	return Vector3(-sin(g), 0, -cos(g))


## Uma foto da câmera a `dist` do robô, na direção `ang` da frente dele, à altura `alto`, olhando para `alvo`.
func _vista(nome: String, ang: float, dist: float, alto: float, alvo: Vector3) -> void:
	await _vista_em(nome, p + _rumo(ang) * dist + Vector3(0, alto, 0), alvo)


func _vista_em(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	for i in 4:
		await get_tree().process_frame
	_n += 1
	await j.foto("robo/%02d_%s" % [_n, nome])


func _fabrica() -> Predio:
	var lista := j.base.prontos("fabrica")
	if not lista.is_empty():
		return lista[0]
	var m := j.base.cel(j.base.modulo.centro())
	var tam: Vector2i = Num.PREDIOS["fabrica"]["tam"]
	j.partida.metal = 5000
	j.partida.biomassa = 500
	for r in 10:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cel := m + Vector2i(6 + dx, 9 + dy)
				if j.base.cabe("fabrica", cel, tam) == "":
					var f := j.base.colocar("fabrica", cel, tam)
					if f:
						f.avancar(10000.0)
						return f
	return null


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


## A altura do robô em metros.
class Porte:
	static func alto() -> float:
		return 2.6 * Armadura.porte
