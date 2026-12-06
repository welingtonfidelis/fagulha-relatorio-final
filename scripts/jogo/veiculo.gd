class_name Veiculo
extends Andador
## O caça (doc §80, §82): o corpo dele, pilotado pela `Pilotagem` como as máquinas de patas. O casco, a porta, a
## torre, as armas, os materiais e a obra vêm do `Andador`; aqui ficam o voo e as peças que só ele tem. O desenho é o
## do rascunho do usuário (doc §82, `tools/veiculos.py`): o casco facetado com a cara dos sensores, os dois dutos VTOL
## dos lados, a traseira escura com o bocal, as aletas em X, os esquis e a arma única no queixo. (O buggy S1 saiu do
## jogo na §82: o leve é a primeira máquina.)
##
## Paira e cruza, com os dutos basculando nos mancais dos lados.
##   Quem pilota enche `comando` (x: de lado, y: frente), `subir` (-1 desce, 1 sobe), `quer_cruzeiro` e `rumo_quer`
##   (o rumo para onde o nariz vira, o da câmera). `ligado`: alguém dentro (as hélices giram; vazio, ele pousa).
##   Do chão, um toque decola até `CACA_DECOLA` m; segurando, sobe ou desce direto; descendo perto do chão, pousa. A
##   altura é contada de um chão suavizado embaixo dele, que olha um pouco à frente: passando um morro ele sobe junto,
##   sem copiar cada dobra do terreno (a 26 m/s elas faziam o caça vibrar).
##   Pairando ele esquenta (a luz da potência no bocal e nas frestas da traseira acende com o `calor`); cruzando ou pousado,
##   esfria. Fervendo, ele desce até `CACA_FERVE_ALTO` m e não sobe até esfriar pela metade.
##   No ar os esquis sobem para a barriga; os dutos deitam no cruzeiro e inclinam um pouco para onde ele anda.
##   Derrubado (sucata, `derrubar`), cai e fica torto no chão.
##   O desenho é suavizado entre os quadros de física (como o robô, `Armadura.pos_suave`): a câmera segue o robô
##   suavizado e, com o caça andando aos saltos de quadro em quadro, ele tremia na tela.
##
## A origem é o chão embaixo do meio (voando, o ponto embaixo do meio, na altura dele), e a frente é -Z.

## O tamanho do modelo (doc §82.8): ele achou o caça "pouco mais alto que o robo"; o `tools/veiculos.py` o exporta
## 1,35 vez maior, e as medidas daqui seguem.
const CACA_ESCALA := 1.35
const CACA_ESQUI_SOBE := 0.5 * CACA_ESCALA  # m: o esqui recolhido, colado na barriga
const CACA_ROTOR_DEITA := -1.45  # rad: o duto deitado para a frente, no cruzeiro
const CACA_CANHAO_BAIXO := -1.25  # a arma do queixo desce bastante (ele atira de cima)
const CACA_CANHAO_CHAO := -0.3  # pousado, ela não desce mais que isto (o cano não entra no chão)
const CACA_CANHAO_CIMA := 0.35
const CACA_CANO := 1.0 * CACA_ESCALA  # do pivô do cano até a boca
const CACA_DUTO_X := 1.52 * CACA_ESCALA  # o meio de cada duto, de lado
const SEGURA := 0.3  # s segurando X / ○ até contar como segurar (antes disso, é um toque)
const SOBE_FREIO := 9.0  # m/s² do caça mudando de subida
const CHAO_OLHA := 0.45  # s à frente em que o chão suavizado olha (sobe antes do morro)
const CHAO_SOBE := 5.0  # 1/s: o chão suavizado subindo
const CHAO_DESCE := 1.5  # 1/s: descendo
## As bocas dos mísseis: os casulos nos painéis de baixo dos lados, dois por dois (no espaço do casco).
const CACA_CASULO := Vector3(0.71, -0.29, -1.29) * CACA_ESCALA

var rotores: Array[Node3D] = []  # os dutos E, D: basculam em x
var helices: Array[Node3D] = []  # giram em y
var pernas: Array[Node3D] = []  # os esquis E, D: sobem em y
var subir := 0.0  # -1 desce, 1 sobe (quem pilota)
var quer_cruzeiro := false
var rumo_quer := NAN  # o rumo (rotation.y) para onde o nariz vira; NAN fica como está
var ligado := false  # alguém pilotando: as hélices giram e ele obedece; vazio, ele pousa
var pousar := false  # pousa sozinho (o robô pediu para sair no ar)
var derrubado := false  # sucata: cai e fica torto
var alto := 0.0  # m acima do chão (o chão suavizado, no ar)
var alto_quer := 0.0
var vy := 0.0
var cruzeiro := 0.0  # 0 pairando, 1 cruzando (os rotores deitados)
var motor := 0.0  # 0 parado, 1 as hélices no giro
var calor := 0.0  # 0 frio, 1 fervendo
var fervendo := false
var _segura_t := 0.0
var _recolhe := 0.0  # 0 os esquis embaixo, 1 recolhidos
var _chao_suave := 0.0
var _helice_giro := 0.0
var _recuo: Array[float] = []  # o recuo de cada cano (0 a 1)
var _cano_z: Array[float] = []  # onde cada cano fica, sem recuo
var _esqui_y: Array[float] = []  # onde cada esqui fica, embaixo
var _poeira_t := 0.0
var decolagens := 0  # testes
var pousos := 0
## O desenho suavizado: o modelo (filho) vai para entre a pose do quadro de física anterior e a deste.
var _modelo: Node3D
var _modelo_repouso := Transform3D.IDENTITY
var _xf_ant := Transform3D.IDENTITY
var _xf_fis := Transform3D.IDENTITY
var _xf_ok := false


func _init(qual := "caca") -> void:
	super(qual)
	vel_frente = Num.CACA_VEL
	vel_re = Num.CACA_VEL
	giro_max = Num.CACA_GIRO
	raio_pes = 3.3  # por fora dos dutos
	canhao = torre.find_child("Canhao", true, false)
	armas.clear()
	armas.append(canhao)
	canos.clear()
	for l in ["E", "D"]:
		var c := canhao.find_child("Canos_" + l, true, false) as Node3D
		if c != null:  # a arma do rascunho tem um cano só
			canos.append(c)
			_cano_z.append(c.position.z)
			_recuo.append(0.0)
		rotores.append(casco.find_child("Rotor_" + l, true, false))
		helices.append(casco.find_child("Helice_" + l, true, false))
		var e := casco.find_child("Esqui_" + l, true, false) as Node3D
		pernas.append(e)
		_esqui_y.append(e.position.y)
	_modelo = casco
	while _modelo.get_parent() != self:
		_modelo = _modelo.get_parent() as Node3D
	_modelo_repouso = _modelo.transform


func _physics_process(delta: float) -> void:
	if not andando or delta <= 0.0:
		return
	_modelo.transform = _modelo_repouso  # a física lê as peças onde elas estão de verdade
	if not _iniciado:
		cravar()
	_voar(delta)
	_xf_ant = _xf_fis if _xf_ok else global_transform
	_xf_fis = global_transform
	_xf_ok = true


## O desenho entre o quadro de física anterior e este (a mesma fração que o robô usa, então a câmera e o caça andam
## juntos).
func _process(_delta: float) -> void:
	if not _xf_ok or not andando:
		return
	var xf := _xf_ant.interpolate_with(_xf_fis, Engine.get_physics_interpolation_fraction())
	_modelo.transform = global_transform.affine_inverse() * xf * _modelo_repouso


## Um salto (a vaga, tentar de novo): o desenho não passa varrendo do lugar antigo ao novo.
func cortar_suave() -> void:
	_xf_ant = global_transform
	_xf_fis = global_transform
	_xf_ok = true
	if _modelo:
		_modelo.transform = _modelo_repouso


## Põe no chão onde está agora, parado: pousado, frio e com os esquis embaixo.
func cravar() -> void:
	_iniciado = true
	vel = Vector3.ZERO
	giro = 0.0
	derrubado = false
	var chao := _chao(global_position.x, global_position.z)
	global_position.y = chao
	_chao_suave = chao
	casco.basis = Basis()
	casco.position.y = casco_y
	alto = 0.0
	alto_quer = 0.0
	vy = 0.0
	_segura_t = 0.0
	cruzeiro = 0.0
	calor = 0.0
	fervendo = false
	pousar = false
	_recolhe = 0.0
	for r in rotores:
		r.rotation.x = 0.0
	for i in pernas.size():
		pernas[i].position.y = _esqui_y[i]
	_luzes_calor()
	cortar_suave()


## Sucata: o caça cai e fica torto (o `Pilotagem` cuida do resto).
func derrubar() -> void:
	derrubado = true
	ligado = false
	comando = Vector2.ZERO
	vel = Vector3.ZERO


func raio_pes_agora() -> float:
	return raio_pes


## O caça está pousado (no chão, sem querer subir)?
func pousado() -> bool:
	return alto < 0.03 and alto_quer <= 0.0


## A altura de verdade acima do chão.
func altura_chao() -> float:
	return global_position.y - _chao(global_position.x, global_position.z)


## O quanto o motor ronca parado (pairando, ele ronca).
func ronco() -> float:
	return 0.55 * motor


# ---------------------------------------------------------------- o caça

func _voar(delta: float) -> void:
	var chao := _chao(global_position.x, global_position.z)
	motor = move_toward(motor, 1.0 if ligado and not derrubado else 0.0, delta * (0.9 if ligado else 0.35))
	# a altura que ele quer: um toque decola até 7 m (mesmo com o motor ainda girando: ele sobe quando o motor pegar);
	# segurando, sobe ou desce direto e, soltando, para ali
	var antes := alto_quer
	_segura_t = _segura_t + delta if subir != 0.0 else 0.0
	var segura := false
	if derrubado or not ligado or pousar:
		alto_quer = 0.0
	elif subir > 0.0 and alto_quer < 0.3:
		alto_quer = Num.CACA_DECOLA
	elif subir < 0.0 and alto < 1.2 and _segura_t > SEGURA:
		alto_quer = 0.0  # descendo perto do chão, pousa
	elif motor > 0.6 and _segura_t > SEGURA and not (fervendo and subir > 0.0):
		segura = true
	if fervendo and alto_quer > Num.CACA_FERVE_ALTO:
		alto_quer = maxf(Num.CACA_FERVE_ALTO, alto_quer - 3.0 * delta)
	# subindo ou descendo
	var vy_quer: float
	if segura:
		vy_quer = subir * Num.CACA_SOBE
		if alto >= Num.CACA_ALTO_MAX and subir > 0.0:
			vy_quer = 0.0
		alto_quer = alto + vy * absf(vy) / (2.0 * SOBE_FREIO)  # onde ele para, se soltar agora
	else:
		vy_quer = clampf((alto_quer - alto) * 1.6, -Num.CACA_SOBE, Num.CACA_SOBE)
	alto_quer = clampf(alto_quer, 0.0, Num.CACA_ALTO_MAX)
	if antes <= 0.0 and alto_quer > 0.0:
		decolagens += 1
	if motor < 0.6:
		vy_quer = minf(vy_quer, 0.0)  # o motor ainda não pegou: não levanta
	if derrubado:
		vy_quer = -14.0
	vy = move_toward(vy, vy_quer, (30.0 if derrubado else SOBE_FREIO) * delta)
	var estava_no_ar := alto >= 0.03  # a altura de `pousado()`: o △ no ar sai logo que ele encosta
	alto = maxf(0.0, alto + vy * delta)
	if alto <= 0.0:
		vy = maxf(vy, 0.0)
	if estava_no_ar and alto < 0.03 and vy <= 0.0:
		pousos += 1
		if is_inside_tree():
			EfeitosTiro.onda_poeira(self, Vector3(global_position.x, chao, global_position.z), 3.0)
	var voando := alto > 0.4 and not derrubado
	# andando: pairando, para qualquer lado; no cruzeiro, para a frente e bem mais depressa
	var c := comando.limit_length(1.0) if voando else Vector2.ZERO
	cruzeiro = move_toward(cruzeiro, 1.0 if voando and quer_cruzeiro and c.y > 0.5 else 0.0, delta * 0.9)
	var frente := -global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var lado := Vector3(-frente.z, 0.0, frente.x)
	var vf := c.y * (lerpf(Num.CACA_VEL, Num.CACA_CRUZEIRO, cruzeiro) if c.y > 0.0 else Num.CACA_VEL)
	var vl := c.x * Num.CACA_VEL * (1.0 - 0.7 * cruzeiro)
	vel = vel.move_toward(frente * vf + lado * vl, Num.CACA_ACELERA * lerpf(1.0, 1.5, cruzeiro) * delta)
	if not voando and alto <= 0.0:
		vel = Vector3.ZERO
	# o nariz vira para o rumo pedido (a câmera)
	var giro_quer := 0.0
	if voando and is_finite(rumo_quer):
		giro_quer = clampf(wrapf(rumo_quer - global_rotation.y, -PI, PI) * 3.0, -giro_max, giro_max)
	giro = move_toward(giro, giro_quer, giro_max * 4.0 * delta)
	global_position.x += vel.x * delta
	global_position.z += vel.z * delta
	rotate_y(giro * delta)
	# no ar, o chão suavizado: olha um pouco à frente e sobe depressa antes do morro, desce devagar depois dele, e
	# nunca deixa o caça mais perto do chão de verdade que metade da altura (antes ele subia na hora em cada dobra
	# do terreno, e a 26 m/s isso tremia)
	var adiante := global_position + vel * CHAO_OLHA
	var quer_chao := maxf(chao, _chao(adiante.x, adiante.z))
	var taxa := CHAO_SOBE if quer_chao > _chao_suave else CHAO_DESCE
	_chao_suave = lerpf(_chao_suave, quer_chao, 1.0 - exp(-taxa * delta))
	_chao_suave = maxf(_chao_suave, chao - 0.5 * alto)
	global_position.y = lerpf(chao, _chao_suave, smoothstep(0.0, 1.5, alto)) + alto
	no_ar = global_position.y - chao > Num.CACA_NO_AR
	_calor(delta, voando)
	_pose_voo(delta, vf, vl)


func _calor(delta: float, voando: bool) -> void:
	if voando and cruzeiro < 0.5:
		calor += delta / Num.CACA_AQUECE
	elif voando:
		calor -= delta / Num.CACA_ESFRIA
	else:
		calor -= delta / (Num.CACA_ESFRIA * 0.5)
	calor = clampf(calor, 0.0, 1.0)
	if calor >= 1.0:
		fervendo = true
	elif fervendo and calor < 0.5:
		fervendo = false
	_luzes_calor()


## As luzes do calor (o bocal e as frestas da traseira): apagadas frias, acesas com o calor e pulsando fervendo.
func _luzes_calor() -> void:
	if _mat_potencia == null:
		return
	var pulso := 1.0 + (0.35 * sin(Time.get_ticks_msec() * 0.02) if fervendo else 0.0)
	_mat_potencia.set_shader_parameter("brilho_forca", lerpf(LUZ_PARADA, LUZ_MAXIMA, calor * calor) * pulso)


## O casco inclina para onde anda e para o lado da curva; os dutos deitam no cruzeiro; os esquis recolhem no ar; as
## hélices giram; os canos voltam do recuo.
func _pose_voo(delta: float, vf: float, vl: float) -> void:
	var k := 1.0 - exp(-4.0 * delta)
	var frente := -global_basis.z
	var vai := clampf(vel.dot(frente) / Num.CACA_VEL, -1.0, 1.0)
	var de_lado := clampf(vel.dot(global_basis.x) / Num.CACA_VEL, -1.0, 1.0)
	var pitch := -vai * 0.12 * (1.0 - cruzeiro) - 0.04 * cruzeiro
	var roll := -de_lado * 0.16 + giro * 0.1
	var balanca := sin(Time.get_ticks_msec() * 0.0017) * 0.015 * smoothstep(0.4, 2.0, alto)
	if derrubado and alto <= 0.0:
		pitch = 0.1
		roll = 0.18
	casco.basis = casco.basis.slerp(Basis.from_euler(Vector3(pitch + balanca, 0.0, roll + balanca * 0.6)), k).orthonormalized()
	var quer_rotor := lerpf(-0.3 * clampf(vf / Num.CACA_VEL, -1.0, 1.0) - 0.15 * absf(vl) / Num.CACA_VEL, CACA_ROTOR_DEITA, cruzeiro)
	for r in rotores:
		r.rotation.x = lerpf(r.rotation.x, quer_rotor, k)
	_recolhe = move_toward(_recolhe, 1.0 if alto > 1.5 and not derrubado else 0.0, delta * 1.4)
	for i in pernas.size():
		pernas[i].position.y = _esqui_y[i] + CACA_ESQUI_SOBE * smoothstep(0.0, 1.0, _recolhe)
	_helice_giro = 55.0 * motor
	for i in helices.size():
		var h := helices[i]
		h.rotation.y = wrapf(h.rotation.y + (_helice_giro if i == 0 else -_helice_giro) * delta, -PI, PI)
	for i in canos.size():
		_recuo[i] = move_toward(_recuo[i], 0.0, delta * 6.0)
		canos[i].position.z = _cano_z[i] + 0.14 * CACA_ESCALA * _recuo[i]
	# a poeira dos rotores, baixo
	_poeira_t -= delta
	if motor > 0.5 and alto < 6.0 and _poeira_t <= 0.0 and is_inside_tree():
		_poeira_t = 0.16
		for s: float in [-1.0, 1.0]:
			var p := global_transform * Vector3(s * CACA_DUTO_X, 0.0, 0.2 * CACA_ESCALA)
			p.y = _chao(p.x, p.z) + 0.1
			var fora := (global_basis.x * s + Vector3.UP * 0.3).normalized()
			EfeitosTiro.fumaca_boca(self, p, fora, 1.1 * (1.0 - alto / 6.0) + 0.3)


## O cano `k` recua (o tiro da arma do queixo).
func recuar(k: int) -> void:
	if k < _recuo.size():
		_recuo[k] = 1.0


# ---------------------------------------------------------------- as armas

## O berço e a arma do queixo, que desce bastante no ar (ele atira de cima); pousado, pouco (o cano é comprido).
func mirar(rumo: float, pitch: float) -> void:
	torre.rotation.y = rumo
	var baixo := lerpf(CACA_CANHAO_CHAO, CACA_CANHAO_BAIXO, smoothstep(0.3, 1.5, alto))
	canhao.rotation.x = clampf(pitch, baixo, CACA_CANHAO_CIMA)


func ponta(k: int) -> Vector3:
	return canos[k].to_global(Vector3(0, 0, -CACA_CANO))


## Os canos do caça não giram (recuam).
func girar_canos(_quer: float, _delta: float) -> void:
	pass


## A boca do míssil `n` (0 a 3) do casulo `k` (0 o esquerdo, 1 o direito), no mundo.
func boca_foguete(k: int, n: int) -> Vector3:
	var s := -1.0 if k == 0 else 1.0
	var l := CACA_CASULO * Vector3(s, 1, 1) + Vector3(((n % 2) - 0.5) * 0.14, (n / 2 - 0.5) * 0.14, 0.0) * CACA_ESCALA
	return casco.to_global(l)


func rumo_foguete(_k: int) -> Vector3:
	return -casco.global_basis.z.normalized()
