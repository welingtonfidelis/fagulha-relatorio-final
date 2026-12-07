class_name Andador
extends Node3D
## O andador pesado (Etapa 4, doc §45, §57): o C com 3 m e seis patas, feito no Blender (`tools/andador.py`) com uma
## peça por junta, cada uma com a origem no próprio pivô. Aqui ele ganha o acabamento da base (a chapa no espaço da
## máquina, que não escorrega quando as patas mexem) e as juntas com nome, para andar, mirar e abrir a porta.
##
## `Andador.new("cerco")` é o cerco de seis patas (o F2 da §56): o mesmo andar, com o canhão na torre, os morteiros
## atrás e o `ancora` (abre as patas, deita a barriga no chão e levanta os morteiros; ancorado, não anda).
##
## `Andador.new("leve")` é o leve aracnídeo (doc §69), da folha dele: seis patas finas de aranha em três partes
## (o fêmur, a tíbia e o tarso com o espinho, que fica reto com a pata), em tripé como as outras, bem mais rápido e
## ágil, com a arma leve na torre do teto, que gira os 360° (doc §70). A porta é a traseira inteira, que sobe por
## cima. Com o motor no máximo (`potencia`), ele corre mais e as luzes da potência acendem.
##
## O caça (doc §79, §80) é um `Veiculo`, que estende este: o mesmo casco, porta, torre, armas e materiais,
## sem as patas.
##
## A origem é o chão embaixo do meio do casco, e a frente é -Z, como o robô.
##
## O andar (doc §47): quem pilota enche `comando` (x: virar, y: frente) e ele anda como um tanque, pesado (acelera
## e vira devagar). As patas andam em tripé, três de cada vez (FE, MD e TE; FD, ME e TD): cada pé fica cravado no
## chão enquanto o corpo passa e, quando fica para trás, sobe num arco e cai adiante, no lugar de descanso mais
## o caminho de meio passo. Cada pata se dobra até o pé (IK de duas juntas no plano dela, mais o giro do quadril),
## e o casco acompanha o chão (a altura e a inclinação pela média dos pés) e afunda um pouco a cada passada.

const CENAS := {
	"andador": preload("res://assets/armaduras/andador.glb"),
	"cerco": preload("res://assets/armaduras/cerco.glb"),
	"leve": preload("res://assets/armaduras/leve.glb"),
	"caca": preload("res://assets/armaduras/caca.glb"),
}
const PATAS: Array[String] = ["FE", "FD", "ME", "MD", "TE", "TD"]  # frente/meio/trás, esquerda/direita
const TRIPE_A: Array[String] = ["FE", "MD", "TE"]  # o grupo 0; o outro tripé é o grupo 1
## Por onde o robô entra, no espaço de cada um. O andador (o R1, doc §59) entra pela frente: a capota de vidro da
## cápsula abre para a frente e para cima e a soleira é o para-choque embaixo dela. O cerco (o tanque F2, doc §57 e
## §60) entra pela escotilha de trás, como o C (ainda não é pilotável).
## O leve entra por trás (doc §69): a traseira inteira sobe por cima, como a escotilha do cerco.
## O caça entra pela rampa de trás, que desce até o chão.
const SOLEIRAS := {"andador": Vector3(0, 1.06, -1.6), "cerco": Vector3(0, 0.97, 1.9), "leve": Vector3(0, 1.02, 1.3), "caca": Vector3(0, 0.06, 1.74)}
const ENTRADAS := {"andador": -1.0, "cerco": 1.0, "leve": 1.0, "caca": 1.0}  # de que lado fica a porta: -1 na frente, 1 atrás (0: de lado)
const SAIDAS := {}  # para fora da porta, no espaço da máquina, quando a porta é de lado (as outras: z, pela `ENTRADAS`)
## Onde o robô some, no espaço do casco.
const BANCOS := {"andador": Vector3(0, -0.45, -1.0), "cerco": Vector3(0, -0.5, 0.35), "leve": Vector3(0, -0.15, 0.2), "caca": Vector3(0, -0.47, 0.4)}
const ABRE := {"andador": 1.3, "cerco": -1.45, "leve": -1.5, "caca": 0.77}  # rad da porta aberta (a capota sobe para a frente; as de trás, para trás; a rampa do caça desce)

var tipo := "andador"
var soleira := Vector3(0, 1.06, -1.6)
var entrada := -1.0
var saida := Vector3(0, 0, -1)  # para fora da porta, no espaço da máquina
var banco := Vector3(0, -0.45, -1.0)
var raio_pes := 2.9  # m do meio até o pé mais longe, parado (o robô contorna por fora disso)
var casco_y := 1.55  # a altura do pivô do casco, parado (vem do modelo)

## O andar dos pesados (o andador e o cerco). O leve tem o dele (`_init`); quem lê usa as variáveis embaixo.
const VEL_FRENTE := 3.4  # m/s: o robô corre bem mais; o andador é para segurar a brecha
const VEL_RE := 1.6
const GIRO := 0.95  # rad/s
const ACELERA := 2.6  # m/s²
const GIRO_ACELERA := 2.2  # rad/s²
const PASSO_ALTO := 0.32  # quanto o pé sobe no meio da passada
const LIMIAR := 0.18  # o pé sai do lugar quando está mais longe que isto de onde deveria estar
const ACERTO := 0.06  # parado, ainda acerta os pés que ficaram a mais que isto do descanso
const RAIO_MIN := 1.15  # no ar, o pé não chega mais perto que isto do quadril (a pata não dobra tanto)
var vel_frente := VEL_FRENTE
var vel_re := VEL_RE
var giro_max := GIRO
var acelera := ACELERA
var giro_acelera := GIRO_ACELERA
var passo_alto := PASSO_ALTO
var passo_lento := 0.62  # s de uma passada, parado e na velocidade de frente
var passo_rapido := 0.42
var raio_min := RAIO_MIN
## O motor no máximo do leve (doc §69): quem pilota põe `potencia` de 0 a 1 e a frente vai de `vel_frente` até
## `vel_potencia`, acelerando com `acelera_potencia`. As passadas encurtam, o casco deita o nariz e as luzes da
## potência (`luz_potencia` no modelo) acendem. Não empurra sozinho: é o analógico que manda andar.
var potencia := 0.0
var vel_potencia := 0.0  # 0: sem potência máxima
var acelera_potencia := 0.0
var _mat_potencia: ShaderMaterial  # as luzes da potência deste leve (uma cópia só dele)
var topo := 0.0  # m: o ponto mais alto da máquina parada (a obra sobe até ele, doc §71)
var _pecas: Array[MeshInstance3D] = []  # as malhas do modelo (com a chapa da máquina)

const AGACHA := 0.55  # m que o casco desce agachado (para o robô alcançar a porta)
const PONTA_CANO := 0.58  # do pivô dos canos até a boca, para a frente
const ARMA_BAIXO := -0.45  # rad: o quanto as armas descem (os insetos chegam perto dos pés)
const ARMA_CIMA := 0.6
## A arma do teto do leve (doc §70) desce menos para a frente e para trás: o cano passaria pela cabeça e pela
## traseira. Para os lados ela desce os `ARMA_BAIXO` de sempre.
const LEVE_ARMA_BAIXO := -0.3
const CANHAO_BAIXO := -0.08  # o canhão do cerco: quase não desce, e sobe bem (tiro de longe)
const CANHAO_CIMA := 0.42

## A ancoragem do cerco (doc §57): as patas abrem até `ANCORA_ABRE` m do quadril (no chão), os pés cravam
## `ANCORA_CRAVA` m e o casco desce `ANCORA_DESCE` m, até a barriga encostar no chão. Os morteiros levantam
## `MORTEIRO_SOBE` rad em volta da dobradiça de trás.
const ANCORA_ABRE := 2.15
const ANCORA_CRAVA := 0.12
const ANCORA_DESCE := 0.8
# a pancada (doc §67): o casco sobe, desce batendo (as patas cravadas seguram) e volta
const PANCADA_SOBE := 0.2  # s subindo
const PANCADA_BATE := 0.29  # s: o casco no fundo, a hora da onda
const PANCADA_FIM := 0.7
const PANCADA_ALTO := 0.32  # m que o casco sobe
const PANCADA_FUNDO := 0.14  # m que ele passa do normal na batida
const ANCORA_TEMPO := 1.6  # s para o casco descer (ou subir) inteiro
const MORTEIRO_SOBE := 1.42

signal pisou(pata: String, onde: Vector3)  # um pé chegou ao chão (a poeira, o som, o pisão nos insetos)
signal mordido(dano: float)  # o enxame mordeu (quem pilota tira da vida)

var comando := Vector2.ZERO  # x: virar (+ para a direita), y: frente (+) ou ré (-); entre -1 e 1
var andando := true  # falso: as patas ficam como estão (as fotos paradas)
var agacha := 0.0  # 0 de pé, 1 agachado (o casco desce `AGACHA`, as patas dobram)
var ancora := 0.0  # o cerco: 0 andando, 1 ancorado (os pés abrem; depois o casco desce)
var vel := Vector3.ZERO  # no mundo
var giro := 0.0  # rad/s, + para a esquerda (o giro da Godot em y)
var patas: Array[Pata] = []
var _vez := 0  # o grupo diagonal que pode dar o próximo passo
var _iniciado := false
var _agacha := 0.0
var _ancora := 0.0  # o quanto o casco já desceu (vai atrás de `ancora` quando os pés estão no lugar)
var _pancada_t := -1.0  # s desde o começo da pancada (< 0: nenhuma)
var _pancada_y := 0.0  # o quanto a pancada pôs no casco no quadro anterior
var _giro_canos := 0.0  # rad/s dos canos (a metralhadora gira antes de atirar)
var _mats_meus := {}  # o material de todos -> a cópia deste andador (o estrago é só dele)

## Presa do enxame (doc §50): quem pilota liga `presa_ativa`; o enxame persegue e morde num raio maior que o do
## robô, e a mordida sai pelo sinal `mordido`.
var raio_presa := 1.7
var presa_ativa := false
var no_ar := false  # o caça voando (doc §80): o enxame do chão não morde, e quem voa vem atrás

## Os pés não pisam dentro do que é sólido (doc §66): o lugar de cair que cai num muro, prédio, ninho ou pedra
## encolhe para perto do quadril ou gira em volta dele (até 60°) até achar chão livre. `excluir`: o robô
## (escondido dentro dela). Desligado nas fotos e rascunhos sem mundo.
var pes_desviam := true
var excluir: Array[RID] = []
var desvios := 0  # testes: os pés que encolheram ou giraram para não pisar num sólido
var _livres := {}  # o lugar (arredondado a 10 cm) -> livre?, neste quadro de física
var _livres_quadro := -1
var _consulta: PhysicsShapeQueryParameters3D


## Uma pata: as quatro peças, a geometria de descanso (no espaço do casco) e onde o pé está no mundo.
class Pata:
	var nome := ""
	var grupo := 0
	var quadril: Node3D
	var coxa: Node3D
	var canela: Node3D
	var pe: Node3D
	var h := Vector3.ZERO  # o quadril, no casco
	var j := Vector3.ZERO  # a coxa, no quadril
	var d0 := Vector3.ZERO  # para fora, no chão
	var lado := Vector3.ZERO  # o eixo das juntas
	var l1 := 0.0  # coxa: do pivô da coxa ao joelho
	var l2 := 0.0  # canela: do joelho ao tornozelo
	var a1 := 0.0  # o ângulo da coxa parada, no plano da pata (para cima de fora)
	var a2 := 0.0  # o da canela
	var casa := Vector3.ZERO  # o tornozelo parado, no espaço do andador
	var casa_ancora := Vector3.ZERO  # o tornozelo ancorado (o cerco): bem mais aberto e cravado
	var pe_mundo := Vector3.ZERO  # o tornozelo agora (cravado ou no ar)
	var de := Vector3.ZERO
	var para := Vector3.ZERO
	var t := -1.0  # no ar: de 0 a 1; cravado: -1

var casco: Node3D
var porta: Node3D
var torre: Node3D
var armas: Array[Node3D] = []  # E, D: sobem e descem (giram em x); no cerco, o canhão e a metralhadora
var metralhas: Array[Node3D] = []  # as metralhadoras: E e D no andador, só a D no cerco (doc §67)
var canos: Array[Node3D] = []  # os seis canos de cada metralhadora, giram em z
var foguetes: Array[Node3D] = []
var canhao: Node3D  # o cerco: o canhão (está também em `armas`, para o `mirar`)
var morteiros: Node3D  # o cerco: o caixote dos morteiros
var quadris := {}  # "FE" -> o quadril (gira em y)
var coxas := {}  # a junta do quadril
var canelas := {}  # o joelho
var pes := {}  # o tornozelo

static var _mats := {}
const LUZ_PARADA := 0.35  # o brilho das luzes da potência com o motor normal
const LUZ_MAXIMA := 5.0  # e no máximo (pulsando um pouco)


func _init(qual := "andador") -> void:
	tipo = qual
	soleira = SOLEIRAS[tipo]
	entrada = ENTRADAS[tipo]
	saida = SAIDAS.get(tipo, Vector3(0, 0, entrada))
	banco = BANCOS[tipo]
	var modelo: Node3D = (CENAS[tipo] as PackedScene).instantiate()
	add_child(modelo)
	casco = modelo.find_child("Casco", true, false)
	casco_y = casco.position.y
	porta = casco.find_child("Porta", true, false)
	torre = casco.find_child("Torre", true, false)
	if tipo == "leve":
		vel_frente = 7.0  # o robô corre a 7,5
		vel_re = 3.2
		giro_max = 2.2
		acelera = 8.0
		giro_acelera = 6.0
		passo_alto = 0.34
		passo_lento = 0.42
		passo_rapido = 0.24
		raio_min = 0.9
		vel_potencia = 13.0
		acelera_potencia = 11.0
	if tipo == "cerco":
		canhao = torre.find_child("Canhao", true, false)
		morteiros = casco.find_child("Morteiros", true, false)
		armas.append(canhao)
	else:
		for l in ["E", "D"]:
			var f: Node3D = torre.find_child("Foguetes_" + l, true, false)
			if f:
				foguetes.append(f)
	for l in ["E", "D"]:
		var arma: Node3D = torre.find_child("Arma_" + l, true, false)
		if arma:
			armas.append(arma)
			metralhas.append(arma)
			canos.append(torre.find_child("Canos_" + l, true, false))
	_vestir(modelo, Transform3D.IDENTITY)
	if casco.find_child("Quadril_FE", true, false) == null:
		return  # sem patas: o caça (`Veiculo`)
	for p in PATAS:
		quadris[p] = casco.find_child("Quadril_" + p, true, false)
		coxas[p] = casco.find_child("Coxa_" + p, true, false)
		canelas[p] = casco.find_child("Canela_" + p, true, false)
		pes[p] = casco.find_child("Pe_" + p, true, false)
	var cy := casco.position.y
	for nome in PATAS:
		var p := Pata.new()
		p.nome = nome
		p.grupo = 0 if nome in TRIPE_A else 1
		p.quadril = quadris[nome]
		p.coxa = coxas[nome]
		p.canela = canelas[nome]
		p.pe = pes[nome]
		p.h = p.quadril.position
		p.j = p.coxa.position
		p.d0 = Vector3(p.j.x, 0, p.j.z).normalized()
		p.lado = Vector3(p.d0.z, 0, -p.d0.x)
		var k := p.canela.position
		var a := p.pe.position
		p.l1 = Vector2(k.dot(p.d0), k.y).length()
		p.l2 = Vector2(a.dot(p.d0), a.y).length()
		p.a1 = atan2(k.y, k.dot(p.d0))
		p.a2 = atan2(a.y, a.dot(p.d0))
		p.casa = p.h + p.j + k + a + Vector3(0, cy, 0)
		var hq := p.h + Vector3(0, cy, 0)
		p.casa_ancora = Vector3(hq.x, p.casa.y - ANCORA_CRAVA, hq.z) + p.d0 * ANCORA_ABRE
		patas.append(p)
	raio_pes = 0.0
	for p in patas:
		raio_pes = maxf(raio_pes, Vector2(p.casa.x, p.casa.z).length())


## Troca os materiais do Blender (pelo nome) pelos do jogo e diz a cada peça onde ela fica na máquina parada.
func _vestir(no: Node, xf: Transform3D) -> void:
	for f in no.get_children():
		if not f is Node3D:
			continue
		var x: Transform3D = xf * (f as Node3D).transform
		if f is MeshInstance3D:
			var mi := f as MeshInstance3D
			# as patas são vigas tortas: as juntas de placa (alinhadas com a máquina) cortariam elas de viés
			var liso := mi.name.begins_with("Coxa") or mi.name.begins_with("Canela") \
					or (tipo == "leve" and mi.name.begins_with("Pe"))  # o tarso do leve também é viga
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				var nome: String = m.resource_name if m != null else mi.mesh.surface_get_name(s)
				if nome == "luz_potencia":
					# as luzes da potência mudam com o motor deste leve: uma cópia só dele
					if _mat_potencia == null:
						_mat_potencia = _luz(Color(0.1, 0.1, 0.1), Color(1.0, 0.55, 0.15), LUZ_PARADA)
						Acabamento.maquina(_mat_potencia)
					mi.set_surface_override_material(s, _mat_potencia)
					continue
				mi.set_surface_override_material(s, _material(nome, liso))
			mi.set_instance_shader_parameter("repouso", x.origin)
			topo = maxf(topo, (x * mi.mesh.get_aabb()).end.y)
			_pecas.append(mi)
		_vestir(f, x)


static func _material(nome: String, liso: bool) -> ShaderMaterial:
	var chave := nome + ("_liso" if liso else "")
	if _mats.has(chave):
		return _mats[chave]
	var m: ShaderMaterial
	match nome:
		"casco":
			# pouca poeira: as manchas do ruído são do tamanho de um prédio e, num casco de 2 m, virariam camuflagem
			m = Acabamento.chapa(Color(0.8, 0.79, 0.75), 0.35, 0.55, 0.0 if liso else 0.5, 0.0, 0.4)
		"escuro":
			m = Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, 0.0, 0.7)
		"laranja":
			m = Acabamento.chapa(Color(0.92, 0.45, 0.14), 0.25, 0.5, 0.0, 0.0, 0.6)
		"metal":
			m = Acabamento.chapa(Color(0.4, 0.4, 0.42), 0.8, 0.3, 0.0, 0.0, 0.4)
		"listras":
			m = Acabamento.listras(0.0)
		"borracha":
			m = Acabamento.chapa(Color(0.08, 0.08, 0.08), 0.0, 0.95, 0.0, 0.0, 1.3)
		"ferrugem":  # a ponta das patas da sonda (doc §148)
			m = Acabamento.chapa(Color(0.56, 0.29, 0.15), 0.3, 0.6, 0.0, 0.0, 0.8)
		# as luzes também na chapa (com brilho), para sumirem junto nas fotos em corte
		"luz_azul":
			m = _luz(Color(0.1, 0.1, 0.1), Color(0.35, 0.8, 1.0), 2.6)
		"luz_fogo":
			m = _luz(Color(0.1, 0.1, 0.1), Color(1.0, 0.45, 0.15), 2.2)
		_:  # "dentro": o escuro lá dentro, com um resto de luz das telas
			m = _luz(Color(0.02, 0.025, 0.03), Color(0.05, 0.12, 0.16), 0.25)
	Acabamento.maquina(m)
	_mats[chave] = m
	return m


static func _luz(base: Color, cor: Color, forca: float) -> ShaderMaterial:
	var m := Acabamento.chapa(base, 0.0, 0.4, 0.0, 0.0, 0.0)
	m.set_shader_parameter("brilho", cor)
	m.set_shader_parameter("brilho_forca", forca)
	return m


## A foto em corte (doc §46): o casco e a porta somem do lado esquerdo do plano x (no espaço do andador), e dá para
## ver quem está lá dentro. `x` grande (100) desliga.
func cortar(x := 0.0) -> void:
	for mi in [casco, porta]:
		if mi != null:
			(mi as MeshInstance3D).set_instance_shader_parameter("corte", x if x < 99.0 else -100.0)


## Em obra (doc §71): a máquina aparece até a altura `y` (no espaço dela parada), com a solda brilhando na beira.
## 100 (ou mais) mostra inteira.
func obrar(y: float) -> void:
	for mi in _pecas:
		mi.set_instance_shader_parameter("sobe", y if y < 99.0 else 100.0)


# ---------------------------------------------------------------- o andar

func _physics_process(delta: float) -> void:
	if not andando or delta <= 0.0:
		return
	if not _iniciado:
		cravar()
	_luzes()
	# o corpo: acelera devagar até o que o comando pede, e anda como um tanque (só para a frente e para trás)
	var c := comando.limit_length(1.0)
	if ancora > 0.0 or _ancora > 0.0:
		c = Vector2.ZERO  # ancorado (ou ancorando), não anda
	var frente := -global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var pot := clampf(potencia, 0.0, 1.0) if vel_potencia > 0.0 else 0.0
	var v := c.y * (lerpf(vel_frente, vel_potencia, pot) if c.y > 0.0 else vel_re)
	var a := lerpf(acelera, acelera_potencia, pot) if pot > 0.0 else acelera
	var quer := frente * v
	vel = vel.move_toward(quer, a * delta)
	giro = move_toward(giro, -c.x * giro_max, giro_acelera * delta)
	global_position += vel * delta
	rotate_y(giro * delta)
	_passadas(delta)
	_corpo(delta)
	for p in patas:
		_dobrar(p)


## Crava os seis pés no chão onde estão agora (no descanso, ou ancorados). Chame depois de pôr o andador no
## lugar.
func cravar() -> void:
	_iniciado = true
	_ancora = 1.0 if ancora > 0.5 else 0.0
	for p in patas:
		p.pe_mundo = _no_chao(global_transform * _casa(p), _casa(p).y)
		p.t = -1.0
	global_position.y = _altura_media()
	for p in patas:
		_dobrar(p)


## A altura do chão no mundo (o relevo do planeta; 0 fora dele).
func _chao(x: float, z: float) -> float:
	return TerrenoTeste.altura_rapida(x, z)


func _no_chao(q: Vector3, acima := -1.0) -> Vector3:
	if acima < 0.0:
		acima = patas[0].casa.y if not patas.is_empty() else 0.42
	return Vector3(q.x, _chao(q.x, q.z) + acima, q.z)


## O descanso do pé de `p` agora: o de pé ou o ancorado (o cerco).
func _casa(p: Pata) -> Vector3:
	return p.casa_ancora if ancora > 0.5 or _ancora > 0.001 else p.casa


func _altura_media() -> float:
	var y := 0.0
	for p in patas:
		y += p.pe_mundo.y - _casa(p).y
	return y / maxf(1.0, patas.size())


## O tempo de uma passada: mais curta quando ele anda depressa (no máximo, mais curta ainda).
func _tempo_passo() -> float:
	var v := vel.length()
	var t := lerpf(passo_lento, passo_rapido, clampf(v / vel_frente, 0.0, 1.0))
	if v > vel_frente:
		t *= sqrt(vel_frente / v)
	return t


## Onde o pé de `p` deve cair agora: o descanso, levado adiante meio passo pelo andar e pelo giro.
func _alvo(p: Pata) -> Vector3:
	var meio := _tempo_passo() * 0.5
	var xf := Transform3D(global_basis, global_position)
	# o giro em volta do meio do andador, não da origem do mundo
	var casa := _casa(p)
	var q := _no_chao(xf.origin + vel * meio + Basis(Vector3.UP, giro * meio) * (xf * casa - xf.origin), casa.y)
	if not pes_desviam or _livre(q):
		return q
	# dentro de um sólido: procura chão livre em volta do quadril, primeiro encolhendo a pata, depois girando o pé
	# para a frente ou para trás (15° por vez, até 60°), sempre ao alcance dela; o primeiro livre é o mais perto
	var hq := casco.global_transform * p.h
	var v := Vector2(q.x - hq.x, q.z - hq.z)
	var r := v.length()
	if r < 0.01:
		return q
	v /= r
	var raios: Array[float] = [r]
	if r > raio_min + 0.05:
		raios.append_array([lerpf(r, raio_min, 0.5), raio_min])
	for k in range(0, 5):
		for raio in raios:
			for lado in ([1.0] if k == 0 else [1.0, -1.0]):
				if k == 0 and raio == r:
					continue  # o próprio q
				var w := v.rotated(lado * deg_to_rad(15.0 * k)) * raio
				var q2 := _no_chao(Vector3(hq.x + w.x, 0.0, hq.z + w.y), casa.y)
				if _livre(q2):
					desvios += 1
					return q2
	return q


## O pé cabe em `q` (o tornozelo) sem entrar num sólido? Só os corpos do mundo (prédios, muros, ninhos e pedras);
## o chão não conta.
func _livre(q: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var quadro := Engine.get_physics_frames()
	if quadro != _livres_quadro:
		_livres.clear()
		_livres_quadro = quadro
	var chave := Vector3i(roundi(q.x * 10.0), roundi(q.y * 10.0), roundi(q.z * 10.0))
	if _livres.has(chave):
		return _livres[chave]
	if _consulta == null:
		_consulta = PhysicsShapeQueryParameters3D.new()
		var esfera := SphereShape3D.new()
		esfera.radius = 0.32
		_consulta.shape = esfera
		_consulta.collision_mask = 1 | 2
	_consulta.exclude = excluir
	_consulta.transform = Transform3D(Basis(), q + Vector3.UP * 0.15)
	var livre := true
	for h in get_world_3d().direct_space_state.intersect_shape(_consulta, 6):
		var c: Object = h.get("collider")
		if c != null and not c.is_class("Terrain3D"):
			livre = false
			break
	_livres[chave] = livre
	return livre


func _passadas(delta: float) -> void:
	var tp := _tempo_passo()
	var no_ar := false
	for p in patas:
		if p.t < 0.0:
			continue
		no_ar = true
		p.t = minf(1.0, p.t + delta / tp)
		p.para = _alvo(p)
		var k := smoothstep(0.0, 1.0, p.t)
		p.pe_mundo = p.de.lerp(p.para, k) + Vector3.UP * passo_alto * sin(PI * p.t)
		# virando, a reta entre a saída e a chegada corta a curva por dentro: empurra o pé para fora
		var hq := casco.global_transform * p.h
		var fora := Vector2(p.pe_mundo.x - hq.x, p.pe_mundo.z - hq.z)
		if fora.length() < raio_min and fora.length() > 0.001:
			fora = fora.normalized() * raio_min
			p.pe_mundo.x = hq.x + fora.x
			p.pe_mundo.z = hq.z + fora.y
		if p.t >= 1.0:
			p.t = -1.0
			p.pe_mundo = p.para
			pisou.emit(p.nome, p.para)
	if no_ar:
		return
	# todos cravados: o grupo da vez sobe se algum pé dele ficou para trás; se não, tenta o outro
	var parado := vel.length() < 0.05 and absf(giro) < 0.02
	var limiar := ACERTO if parado else LIMIAR
	for tentativa in 2:
		var g := (_vez + tentativa) % 2
		var precisa := false
		for p in patas:
			if p.grupo == g and p.pe_mundo.distance_to(_alvo(p)) > limiar:
				precisa = true
		if precisa:
			for p in patas:
				if p.grupo == g:
					p.t = 0.0
					p.de = p.pe_mundo
					p.para = _alvo(p)
			_vez = 1 - g
			return


## O casco: a altura e a inclinação pela média dos pés, e um afundar leve a cada passada.
func _corpo(delta: float) -> void:
	var y := 0.0
	var frente := 0.0
	var tras := 0.0
	var esq := 0.0
	var dir := 0.0
	var afunda := 0.0
	var no_ar := false
	var n := float(patas.size())
	for p in patas:
		var chao := (p.de.y if p.t >= 0.0 else p.pe_mundo.y) - _casa(p).y  # o pé no ar conta de onde saiu
		y += chao / n
		if p.nome[0] == "F":
			frente += chao * 0.5
		elif p.nome[0] == "T":
			tras += chao * 0.5
		if p.nome[1] == "E":
			esq += chao * 2.0 / n
		else:
			dir += chao * 2.0 / n
		if p.t >= 0.0:
			afunda = maxf(afunda, sin(PI * p.t))
			no_ar = true
	var k := 1.0 - exp(-8.0 * delta)
	_agacha = move_toward(_agacha, clampf(agacha, 0.0, 1.0), delta * 1.6)
	# o cerco desce só com os pés já abertos (e, para levantar, sobe antes de fechar as patas)
	var quer_ancora := clampf(ancora, 0.0, 1.0)
	if quer_ancora > _ancora and (no_ar or not _pes_no_lugar()):
		quer_ancora = _ancora
	_ancora = move_toward(_ancora, quer_ancora, delta / ANCORA_TEMPO)
	if morteiros != null:
		morteiros.rotation.x = MORTEIRO_SOBE * smoothstep(0.0, 1.0, _ancora)
	global_position.y = lerpf(global_position.y, y, k)
	var vao_z := absf(patas[0].casa.z) * 2.0
	var vao_x := absf(patas[0].casa.x) * 2.0
	var pitch := atan2(frente - tras, vao_z)  # a frente mais alta: o nariz sobe
	var roll := atan2(dir - esq, vao_x)
	var acel := clampf(vel.length() / vel_frente, 0.0, 1.0) * 0.03 * signf(comando.y)
	acel += clampf(potencia, 0.0, 1.0) * 0.05  # no máximo, o leve corre de nariz baixo
	var alvo := Basis.from_euler(Vector3(pitch - acel, 0.0, roll))
	casco.basis = casco.basis.slerp(alvo, k).orthonormalized()
	# ancorado, o cerco já está embaixo: agachar (para o robô entrar ou sair) não desce mais nada
	var desce := maxf(AGACHA * smoothstep(0.0, 1.0, _agacha), ANCORA_DESCE * smoothstep(0.0, 1.0, _ancora))
	# a pancada vai por cima, sem o amortecido (que comeria a batida)
	var py := _altura_pancada(delta)
	casco.position.y = lerpf(casco.position.y - _pancada_y, casco_y - 0.05 * afunda - desce, k) + py
	_pancada_y = py


## A pancada (doc §67): o casco sobe `PANCADA_ALTO`, desce batendo até `PANCADA_FUNDO` abaixo do normal em
## `PANCADA_BATE` s e volta. Quem dá o dano é a `Pilotagem`, na hora da batida.
func pancada() -> void:
	_pancada_t = 0.0


## O quanto a pancada põe no casco agora. Ancorado (a barriga já no chão), ela não desce do normal.
func _altura_pancada(delta: float) -> float:
	if _pancada_t < 0.0:
		return 0.0
	_pancada_t += delta
	var t := _pancada_t
	var y := 0.0
	if t < PANCADA_SOBE:
		y = PANCADA_ALTO * smoothstep(0.0, 1.0, t / PANCADA_SOBE)
	elif t < PANCADA_BATE:
		var f := (t - PANCADA_SOBE) / (PANCADA_BATE - PANCADA_SOBE)
		y = lerpf(PANCADA_ALTO, -PANCADA_FUNDO, f * f)  # cai acelerando
	elif t < PANCADA_FIM:
		y = lerpf(-PANCADA_FUNDO, 0.0, smoothstep(0.0, 1.0, (t - PANCADA_BATE) / (PANCADA_FIM - PANCADA_BATE)))
	else:
		_pancada_t = -1.0
	if _ancora > 0.01:
		y = maxf(y, 0.0)
	return y


## Os pés já estão onde o descanso de agora (de pé ou ancorado) manda?
func _pes_no_lugar() -> bool:
	for p in patas:
		if p.t >= 0.0 or p.pe_mundo.distance_to(_alvo(p)) > LIMIAR:
			return false
	return true


## O cerco está ancorado de vez (os pés cravados e o casco no chão)?
func ancorado() -> bool:
	return _ancora >= 0.999


## A IK de uma pata: gira o quadril para o lado do pé e dobra a coxa e a canela no plano dela até o tornozelo
## chegar em `pe_mundo`. O pé fica reto com o casco.
func _dobrar(p: Pata) -> void:
	var alvo := casco.global_transform.affine_inverse() * p.pe_mundo
	var r := alvo - p.h
	var rh := Vector2(r.x, r.z)
	var psi := wrapf(atan2(r.x, r.z) - atan2(p.d0.x, p.d0.z), -PI, PI)
	p.quadril.basis = Basis(Vector3.UP, psi)
	var jh := Vector2(p.j.x, p.j.z).length()
	var du := rh.length() - jh
	var dy := r.y - p.j.y
	var dist := clampf(Vector2(du, dy).length(), absf(p.l1 - p.l2) + 0.01, p.l1 + p.l2 - 0.01)
	var base := atan2(dy, du)
	var abre := acos(clampf((p.l1 * p.l1 + dist * dist - p.l2 * p.l2) / (2.0 * p.l1 * dist), -1.0, 1.0))
	var t1 := base + abre  # o joelho para cima
	var joelho := Vector2(cos(t1), sin(t1)) * p.l1
	var t2 := atan2(dy - joelho.y, du - joelho.x)
	p.coxa.basis = Basis(p.lado, -(t1 - p.a1))
	p.canela.basis = Basis(p.lado, -((t2 - p.a2) - (t1 - p.a1)))
	p.pe.basis = Basis(p.lado, t2 - p.a2)


## A porta: 0 fechada, 1 aberta. As duas têm a dobradiça em cima e sobem como uma asa (a capota do andador para a
## frente, a escotilha do cerco para trás); o robô entra embaixo.
func abrir(quanto: float) -> void:
	if porta != null:
		porta.rotation.x = ABRE[tipo] * clampf(quanto, 0.0, 1.0)


## A torre (gira em volta do anel) e as armas (sobem e descem), em radianos.
func mirar(rumo: float, pitch: float) -> void:
	torre.rotation.y = rumo
	var baixo := lerpf(LEVE_ARMA_BAIXO, ARMA_BAIXO, absf(sin(rumo))) if tipo == "leve" else ARMA_BAIXO
	for a in armas:
		if a == canhao:
			a.rotation.x = clampf(pitch, CANHAO_BAIXO, CANHAO_CIMA)
		else:
			a.rotation.x = clampf(pitch, baixo, ARMA_CIMA)


# ---------------------------------------------------------------- as armas e o estrago (doc §50)

## A boca da metralhadora `k` (no andador, 0 a esquerda e 1 a direita; no cerco, só a 0), no mundo: no eixo dos
## seis canos, que giram em volta dele.
func ponta(k: int) -> Vector3:
	return canos[k].to_global(Vector3(0, 0, -PONTA_CANO))


## Para onde o cano `k` aponta, no mundo.
func rumo_cano(k: int) -> Vector3:
	return -canos[k].global_basis.z.normalized()


## O cerco: a boca do canhão, no mundo (na frente do freio de boca).
func boca_canhao() -> Vector3:
	return canhao.to_global(Vector3(0, 0, -2.16))


## O cerco: para onde o canhão aponta, no mundo.
func rumo_canhao() -> Vector3:
	return -canhao.global_basis.z.normalized()


## O cerco: a boca do tubo `n` (0 a 5) dos morteiros (três colunas de dois; levantados, as bocas olham para cima).
func boca_morteiro(n: int) -> Vector3:
	return morteiros.to_global(Vector3((n % 3 - 1) * 0.3, 0.09 + (n / 3) * 0.16, -0.86))


## O cerco: para onde os tubos dos morteiros apontam, no mundo.
func rumo_morteiros() -> Vector3:
	return -morteiros.global_basis.z.normalized()


## O pé mais longe do meio agora, no chão (ancorado, as patas abrem: o robô contorna por fora disso).
func raio_pes_agora() -> float:
	var r := raio_pes
	for p in patas:
		r = maxf(r, Vector2(p.pe_mundo.x - global_position.x, p.pe_mundo.z - global_position.z).length())
	return r


## A boca do foguete `n` (0 a 5) da caixa `k`: três linhas de dois tubos na frente da caixa.
func boca_foguete(k: int, n: int) -> Vector3:
	var s := -1.0 if k == 0 else 1.0
	var i := n / 2
	var j := n % 2
	return foguetes[k].to_global(Vector3(s * 0.1 + (j - 0.5) * 0.16, 0.02 + (i - 1) * 0.16, -0.5))


## Para onde sai o foguete da caixa `k`, no mundo.
func rumo_foguete(k: int) -> Vector3:
	return -foguetes[k].global_basis.z.normalized()


## Os canos giram até `quer` rad/s (a metralhadora roda antes de atirar e para devagar).
func girar_canos(quer: float, delta: float) -> void:
	_giro_canos = move_toward(_giro_canos, quer, delta * (30.0 if quer > _giro_canos else 12.0))
	for c in canos:
		c.rotation.z = wrapf(c.rotation.z + _giro_canos * delta, -PI, PI)


## As luzes da potência do leve (doc §69): fracas com o motor normal, acesas e pulsando com ele no máximo.
func _luzes() -> void:
	if _mat_potencia == null:
		return
	var k := clampf(potencia, 0.0, 1.0)
	var pulso := 1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.018) * k
	_mat_potencia.set_shader_parameter("brilho_forca", lerpf(LUZ_PARADA, LUZ_MAXIMA, k) * pulso)


## O brilho das luzes da potência agora (os testes leem).
func brilho_potencia() -> float:
	return float(_mat_potencia.get_shader_parameter("brilho_forca")) if _mat_potencia else 0.0


## O casco queimando: 0 inteiro, 1 caído (o mesmo `estrago` e `queimado` da chapa dos prédios). Na primeira vez
## os materiais viram cópias deste andador, para o estrago não passar para outro.
func estragar(e: float, queimado := 0.0) -> void:
	if _mats_meus.is_empty():
		for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			for s in mi.get_surface_override_material_count():
				var m := mi.get_surface_override_material(s)
				if m == null:
					continue
				if not _mats_meus.has(m):
					_mats_meus[m] = m.duplicate()
				mi.set_surface_override_material(s, _mats_meus[m])
		if _mat_potencia and _mats_meus.has(_mat_potencia):
			_mat_potencia = _mats_meus[_mat_potencia]
	for m: ShaderMaterial in _mats_meus.values():
		m.set_shader_parameter("estrago", clampf(e, 0.0, 1.0))
		m.set_shader_parameter("queimado", clampf(queimado, 0.0, 1.0))


## O enxame mordeu (só quando `presa_ativa`).
func levar_mordida(dano: float) -> void:
	mordido.emit(dano)
