class_name CameraSonda
extends Node3D
## A câmera atrás e acima da sonda (relatório §149). Segue um ponto, o `foco`, que quem joga põe a cada passo da
## física (`seguir`): o meio do casco do corpo (`Pilotagem.FOCO`) ou, sem corpo, o drone (`ModoSonda`); e o desenha
## entre os dois últimos passos, para não dar trancos. O mouse e o analógico direito giram e inclinam; andando, a
## câmera fica um pouco para trás; não atravessa o chão nem o que for sólido; abre um pouco o campo de visão correndo
## e treme (`tremer`) nos tiros, nos estouros e na pancada. Com o zoom (`zoom`, relatório §319) fecha o campo de visão
## para ver longe.
## Veio da câmera do robô do Fagulha (`CameraVoo`), com as medidas de quando o robô ia escondido dentro da sonda e a
## câmera recuava para ver a máquina; o voo, a mira e a vista saíram com o robô.

## Do foco: o pivô fica `ALTO` m acima e `OMBRO` m à direita, e a câmera `LONGE` m atrás do pivô.
## (A sonda da folha dele tinha 45 % do tamanho da RECON-02, relatório §298: a câmera chegou a 64 % da distância. A
## do refino tem 70 %, §304: a câmera fica a 85 %, com os pés dentro do quadro.)
const ALTO := 3.7
const OMBRO := 0.41
const LONGE := 6.9
## No começo da partida a câmera sai de perto e sobe até a vista da sonda (em meio segundo, `SOBE`). Ela nasce a
## `LONGE_NASCE` m do pivô e corre para a distância da subida.
const ALTO_COMECO := 1.5
const LONGE_COMECO := 2.5
const LONGE_NASCE := 3.45
const SOBE := 7.0  # 1/s
const ACOMPANHA := 3.0  # 1/s: a distância chega na de agora
## Andando, a câmera fica para trás a velocidade sobre `ATRASO` (m), alisado no mesmo ritmo (1/s). O foco que pula
## mais de `CORTE` m (o corpo novo) corta o atraso.
const ATRASO := 16.0
const CORTE := 12.0
const FOV := 70.0
const FOV_CORRENDO := 3.0  # graus a mais acima de `CORRENDO` m/s (as pernas rápidas e a marcha de corrida)
const CORRENDO := 4.0
const SENS_MOUSE := 0.0025  # rad por pixel
const SENS_ANALOGICO := 2.8  # rad/s com o analógico no fim
const PITCH_MIN := deg_to_rad(-85.0)
const PITCH_MAX := deg_to_rad(75.0)
const TREMOR_CAI := 1.5  # por segundo
## O zoom (relatório §319): R3, V ou o botão do meio ligam e desligam (`alternar_zoom`, pela `ModoSonda`). O campo de
## visão fecha `ZOOM` vezes; a câmera vai para `LONGE_ZOOM` m do pivô, acima da sonda, que sai de baixo do quadro. As
## armas não mudam (ele, §319.1); o olhar fica mais lento pelo aumento elevado a `ZOOM_SENS` (no 4×, 31 % da
## velocidade: a imagem corre um pouco mais que sem o zoom, para varrer a paisagem; ele, §319.2). Entra e sai em ~0,3 s.
const ZOOM := 4.0
const LONGE_ZOOM := 1.0
const ZOOM_SENS := 0.85
const ZOOM_VEL := 10.0  # 1/s

## Os ajustes do jogador (`Preferencias`, doc §91): o multiplicador da sensibilidade, o vertical invertido e a força
## do tremor.
static var fator_sens := 1.0
static var inverter_y := false
static var tremor_fator := 1.0

var cam: Camera3D
var yaw := 0.0
var pitch := -0.12
## O ponto seguido e a velocidade dele, do último passo da física (`seguir`).
var foco := Vector3.ZERO
var foco_vel := Vector3.ZERO
var tremor := 0.0  # some sozinho; `tremer` sobe
var zoom := false
var zoom_k := 0.0  # 0 a 1: o quanto o zoom entrou, alisado

var _foco_ant := Vector3.ZERO
var _foco_fis := Vector3.ZERO
var _corte := true  # antes do primeiro passo da física não há de onde suavizar
var _pivo := Vector3.ZERO
var _pivo_ant := Vector3.ZERO
var _atraso := Vector3.ZERO  # quanto a câmera fica para trás, pela velocidade do foco
var _dist := LONGE_NASCE
var _subida := 0.0  # 0 a 1: a subida do começo
var _t := 0.0
var _fov_base := FOV  # o campo de visão sem o zoom (com a abertura da corrida), alisado


func _ready() -> void:
	# depois de quem põe o foco (`seguir`): a pilotagem vem antes por prioridade, e a `ModoSonda`, que segue o drone
	# sem corpo, tem a de sempre; empatada com ela, a ordem da árvore podia guardar o foco um passo atrasado
	process_physics_priority = 10
	cam = Camera3D.new()
	cam.near = 0.15
	cam.far = 14000.0
	cam.fov = FOV
	add_child(cam)
	cam.current = true


## O ponto que a câmera segue e a velocidade dele; quem joga chama a cada passo da física.
func seguir(ponto: Vector3, vel: Vector3) -> void:
	foco = ponto
	foco_vel = vel


## A câmera treme pelo menos `q` (some em `TREMOR_CAI` por segundo).
func tremer(q: float) -> void:
	tremor = maxf(tremor, q)


## Liga ou desliga o zoom (relatório §319).
func alternar_zoom() -> void:
	zoom = not zoom
	Som.ui("ui_clique", -14.0)


## Quantas vezes o zoom aumenta agora (1 sem zoom; `ZOOM` com ele todo).
func aumento() -> float:
	return lerpf(1.0, ZOOM, zoom_k)


## Para onde o meio da tela aponta.
func mira() -> Vector3:
	return -Basis.from_euler(Vector3(pitch, yaw, 0.0)).z


## Onde o foco aparece neste quadro: entre os dois últimos passos da física.
func foco_suave() -> Vector3:
	if _corte:
		return foco
	return _foco_ant.lerp(_foco_fis, Engine.get_physics_interpolation_fraction())


func _physics_process(delta: float) -> void:
	tremor = maxf(0.0, tremor - delta * TREMOR_CAI)
	_foco_ant = foco if _corte else _foco_fis
	_foco_fis = foco
	_corte = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := SENS_MOUSE * fator_sens * pow(aumento(), -ZOOM_SENS)
		yaw -= mm.relative.x * sens
		pitch -= mm.relative.y * sens * (-1.0 if inverter_y else 1.0)
		pitch = clampf(pitch, PITCH_MIN, PITCH_MAX)


func _process(delta: float) -> void:
	_t += delta
	var olhar := Input.get_vector("olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo")
	olhar *= olhar.length()  # curva: precisão no meio, rapidez no fim
	zoom_k = lerpf(zoom_k, 1.0 if zoom else 0.0, 1.0 - exp(-ZOOM_VEL * delta))
	if absf(zoom_k - (1.0 if zoom else 0.0)) < 0.002:
		zoom_k = 1.0 if zoom else 0.0
	var sens := SENS_ANALOGICO * fator_sens * pow(aumento(), -ZOOM_SENS)
	yaw -= olhar.x * sens * delta
	pitch -= olhar.y * sens * 0.75 * delta * (-1.0 if inverter_y else 1.0)
	pitch = clampf(pitch, PITCH_MIN, PITCH_MAX)
	_subida = lerpf(_subida, 1.0, 1.0 - exp(-SOBE * delta))
	var alvo_pivo := foco_suave() + Vector3(0.0, lerpf(ALTO_COMECO, ALTO, _subida), 0.0)
	# O atraso é o que a velocidade pede, alisado. Seguindo a posição com `lerp`, a distância do atraso mudava com o
	# tempo de cada quadro, e o que a câmera segue dava trancos na tela (visto no PC e no Mac, 2026-11-18).
	_atraso = _atraso.lerp(foco_vel / ATRASO, 1.0 - exp(-ATRASO * delta))
	if alvo_pivo.distance_to(_pivo_ant) > CORTE:
		_atraso = Vector3.ZERO
		zoom = false  # o corpo novo nasce sem o zoom
	_pivo_ant = alvo_pivo
	_pivo = alvo_pivo - _atraso
	_dist = lerpf(_dist, lerpf(LONGE_COMECO, LONGE, _subida), 1.0 - exp(-ACOMPANHA * delta))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var origem := _pivo + b * Vector3(OMBRO, 0.0, 0.0)
	var desejado := origem + b * Vector3(0.0, 0.0, lerpf(_dist, LONGE_ZOOM, zoom_k))
	# o chão e o que for sólido (prédios, ninhos, pedras) seguram a câmera
	var q := PhysicsRayQueryParameters3D.create(origem, desejado, 1 | 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var ponto: Vector3 = hit["position"]
		var dir := (desejado - origem).normalized()
		desejado = origem + dir * maxf(0.4, origem.distance_to(ponto) - 0.35)
	desejado.y = maxf(desejado.y, TerrenoTeste.altura(desejado.x, desejado.z) + 0.6)
	global_position = desejado
	global_basis = b
	var fov_alvo := FOV + (FOV_CORRENDO if foco_vel.length() > CORRENDO else 0.0)
	_fov_base = lerpf(_fov_base, fov_alvo, 1.0 - exp(-3.0 * delta))
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_fov_base * 0.5)) / aumento()))
	var tr := Vector3(sin(_t * 37.0) + sin(_t * 23.0) * 0.5, cos(_t * 31.0) + sin(_t * 17.0) * 0.5, 0.0)
	cam.position = tr * tremor * tremor_fator * 0.12
