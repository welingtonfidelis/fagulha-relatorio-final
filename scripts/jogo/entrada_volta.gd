class_name EntradaVolta
extends Node
## A entrada de quem volta (doc §119, a J2): o Continuar não é um pouso. A descida de quem volta (`Descida.volta`)
## acaba parada no alto, atrás da base; a cortina escura fecha ali e abre no mesmo lugar, já com a base montada. Daí
## a câmera desce sobre a base até o ombro do robô, com o aviso de contato retomado. Qualquer botão apressa.

const ESPERA := 1.3  # a cortina abrindo, com a câmera parada no alto
const DESCE := 4.8
const DE := Vector3(0.0, 110.0, -70.0)  # de onde começa, a partir do módulo (o robô sai olhando para +Z)
const OLHA := Vector3(0.0, 0.0, 25.0)  # para onde olha no começo, a partir do módulo
const FOV := 60.0
const PRESSA := 5.0  # com um botão, o resto da descida anda 5 vezes mais rápido

var jogo: Jogo
var cam: Camera3D
var t := 0.0
var _de: Transform3D
var _pressa := false
var _fotos := [[0.4, "volta_5_abre"], [3.0, "volta_6_base"], [4.6, "volta_7_desce"]]  # com `--foto-orbita`
var _fotografar := false


static func comecar(j: Jogo) -> EntradaVolta:
	var e := EntradaVolta.new()
	e.name = "EntradaVolta"
	e.jogo = j
	j.add_child(e)
	return e


## O ponto do alto em que a descida de quem volta para e a entrada começa.
static func de_onde(centro: Vector3) -> Transform3D:
	var p := centro + DE
	return Transform3D(Basis.looking_at(centro + OLHA - p, Vector3.UP), p)


func _ready() -> void:
	var centro := jogo.base.modulo.centro() if jogo.base and is_instance_valid(jogo.base.modulo) else Vector3.ZERO
	centro.y = TerrenoTeste.altura(centro.x, centro.z)
	_de = de_onde(centro)
	cam = Camera3D.new()
	cam.near = 0.3
	cam.far = 14000.0
	cam.fov = FOV
	add_child(cam)
	cam.global_transform = _de
	cam.current = true
	var m := TerrenoTeste.mundo()
	var p := jogo.partida
	var sub := "%d prédios de pé" % jogo.base.predios.size()
	if p.fase == Partida.Fase.CALMA:
		var s := maxi(0, ceili(p.tempo))
		sub += " · faltam %d:%02d para a horda %d" % [s / 60, s % 60, p.ciclo + 1]
	jogo.hud_jogo.noticia("contato retomado: %s" % m.nome, sub)
	Som.ui("transmissao", -8.0)
	_fotografar = "--foto-orbita" in OS.get_cmdline_user_args()


func _unhandled_input(ev: InputEvent) -> void:
	if t < 0.3:
		return
	if (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and ev.is_pressed():
		_pressa = true


func _process(delta: float) -> void:
	var alvo := jogo.camera.cam if jogo.camera else null
	if alvo == null or not is_instance_valid(alvo) or get_viewport().get_camera_3d() != cam:
		_fim(false)  # outra câmera tomou a tela (o drone, a pausa para a órbita): sai sem mexer nela
		return
	t += delta * (PRESSA if _pressa else 1.0)
	var u := clampf((t - ESPERA) / DESCE, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	var fim := alvo.global_transform.orthonormalized()
	# uma curva que vem por cima e por trás do robô e assenta no ombro dele
	var frente := -fim.basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3(0, 0, 1)
	var meio := fim.origin - frente * 30.0 + Vector3(0.0, 34.0, 0.0)  # alto o bastante para passar por cima do módulo
	var pos := _de.origin.lerp(meio, e).lerp(meio.lerp(fim.origin, e), e)
	var b := _de.basis.slerp(fim.basis, smoothstep(0.1, 1.0, u))
	cam.global_transform = Transform3D(b, pos)
	cam.fov = lerpf(FOV, alvo.fov, e)
	if _fotografar:
		for f in _fotos:
			if t >= float(f[0]) and f.size() == 2:
				f.append(true)
				_foto(f[1])
	if u >= 1.0:
		_fim(true)


func _fim(devolver: bool) -> void:
	if not is_queued_for_deletion():
		if devolver and jogo.camera and is_instance_valid(jogo.camera.cam):
			jogo.camera.cam.current = true
		jogo.entrada_feita = true
		if _fotografar:
			_foto_final(jogo)
		queue_free()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://tools/capturas/%s.png" % nome)
	print("FOTO %s %s" % [caminho, "ok" if img.save_png(caminho) == OK else "erro"])


## A última, já no ombro do robô, e fecha (feito fora do nó, que já saiu).
static func _foto_final(j: Jogo) -> void:
	await j.get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var img := j.get_viewport().get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://tools/capturas/volta_8_ombro.png")
	print("FOTO %s %s" % [caminho, "ok" if img.save_png(caminho) == OK else "erro"])
	TerrenoTeste.esperar()
	j.get_tree().quit()
