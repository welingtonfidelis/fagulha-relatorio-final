class_name Andador
extends Node3D
## O andador pesado (Etapa 4, doc §45, §57) e o corpo da sonda (relatório §149, `Pilotagem`): a RECON-02 do rascunho
## dele (docs/VISUAL-SONDA.md §7 e §9), que sai do mesmo modelo da prancha 2D (`tools/recon02_glb.py`), com uma peça
## por junta, cada uma com a origem no próprio pivô. Aqui ele ganha o acabamento da base (a chapa no espaço da
## máquina, que não escorrega quando as patas mexem; as cores vêm dos vértices) e as juntas com nome, para andar e
## mirar. Os pistões que cruzam uma junta são pares (o corpo de um lado, a haste do outro) que se viram um para o
## outro a cada passo. As peças compradas (as armas, os destacáveis) vêm no modelo e aparecem com `mostrar`.
##
## A origem é o chão embaixo do meio do casco, e a frente é -Z, como o robô.
##
## O andar (doc §47): quem pilota enche `comando` (x: virar, y: frente) e ele anda como um tanque, pesado (acelera
## e vira devagar). As patas andam em tripé, três de cada vez (FE, MD e TE; FD, ME e TD): cada pé fica cravado no
## chão enquanto o corpo passa e, quando fica para trás, sobe num arco e cai adiante, no lugar de descanso mais
## o caminho de meio passo. Cada pata se dobra até o pé (IK de duas juntas no plano dela, mais o giro do quadril),
## e o casco acompanha o chão (a altura e a inclinação pela média dos pés) e afunda um pouco a cada passada.

const CENA := preload("res://assets/armaduras/recon02.glb")
const PATAS: Array[String] = ["FE", "FD", "ME", "MD", "TE", "TD"]  # frente/meio/trás, esquerda/direita
const TRIPE_A: Array[String] = ["FE", "MD", "TE"]  # o grupo 0; o outro tripé é o grupo 1
const ABRE := 1.3  # rad da porta aberta: a capota da cápsula sobe para a frente (doc §59)
const MENTE := Color(0.38, 0.89, 1.0)  # a luz da mente: a faixa da torre com o drone em casa, o encaixe vazio
## As peças compradas da sonda (`ModoSonda.MELHORIAS`): o que aparece com cada uma e o que some.
const PECAS := {
	"metralhadora2": [["Arma_E", "Municao_E"], ["Tampa_E"]],
	"foguetes": [["Foguetes_E", "Foguetes_D"], []],
	"canhao": [["Canhao"], ["Vao"]],
	"morteiro": [["Morteiros"], ["Costas_Chapas"]],
	"lanca_chamas": [["Bico"], []],
	"minas": [["Tambor"], []],
	"aranha": [["Aranha"], []],
	"apoio": [["Apoio_E", "Apoio_D"], []],
}

var raio_pes := 2.9  # m do meio até o pé mais longe, parado (a pancada vai um pouco além)
var casco_y := 1.55  # a altura do pivô do casco, parado (vem do modelo)

## O andar. As melhorias da sonda (pernas e corrida, `ModoSonda._aplicar`) mexem nas variáveis embaixo.
const VEL_FRENTE := 3.4  # m/s: o robô corre bem mais; o andador é para segurar a brecha
const VEL_RE := 1.6
const GIRO := 0.95  # rad/s
const ACELERA := 2.6  # m/s²
const GIRO_ACELERA := 2.2  # rad/s²
const PASSO_ALTO := 0.32  # quanto o pé sobe no meio da passada
const LIMIAR := 0.18  # o pé sai do lugar quando está mais longe que isto de onde deveria estar
const ACERTO := 0.06  # parado, ainda acerta os pés que ficaram a mais que isto do descanso
## As coxas do meio, no ar, não dobram além disto (o corpo B, relatório §205): com o pé no alto do passo a coxa curta
## passa da vertical e tombaria por cima dos ombros blindados. Perto da dobra máxima a distância até o pé quase não
## muda com o ângulo: o pé no ar fica uns 4 cm mais baixo que o alvo, no pior caso.
const DOBRA_MEIO := deg_to_rad(40.0)
const RAIO_MIN := 1.15  # no ar, o pé não chega mais perto que isto do quadril (a pata não dobra tanto)
var vel_frente := VEL_FRENTE
var vel_re := VEL_RE
var giro_max := GIRO
var acelera := ACELERA
var giro_acelera := GIRO_ACELERA
var passo_alto := PASSO_ALTO
var passo_lento := 0.62  # s de uma passada, parado e na velocidade de frente
var passo_rapido := 0.42
## O pé não vai mais longe que isto do descanso, nem para a frente nem para trás: mais depressa (ou virando), as
## passadas ficam mais curtas e mais rápidas, e as patas vizinhas não se cruzam (pedido dele, VISUAL-SONDA §9.1).
var avanco_max := 0.55
var raio_min := RAIO_MIN
## A marcha de corrida (relatório §151): quem pilota põe `potencia` de 0 a 1 e a frente vai de `vel_frente` até
## `vel_potencia`, acelerando com `acelera_potencia`. As passadas encurtam e o casco deita o nariz. Não empurra
## sozinho: é o analógico que manda andar.
var potencia := 0.0
var vel_potencia := 0.0  # 0: sem potência máxima
var acelera_potencia := 0.0

const AGACHA := 0.55  # m que o casco desce agachado (para o robô alcançar a porta)
const PONTA_CANO := 0.58  # do pivô dos canos até a boca, para a frente
## rad: o quanto os berços das metralhadoras descem (os insetos chegam perto dos pés) e sobem (os que voam), na
## torre: de -35° a +55°, como uma torre remota de blindado (relatório §200; antes, de -26° a +34°)
const ARMA_BAIXO := deg_to_rad(-35.0)
const ARMA_CIMA := deg_to_rad(55.0)
## rad: a torre inteira inclina para baixo e para cima em volta do meio da bola (relatório §202, o rascunho dele), sem
## inclinar de lado; o canhão vai com ela. Até 25° a borda dela não toca o teto.
const TORRE_BAIXO := deg_to_rad(-20.0)
const TORRE_CIMA := deg_to_rad(20.0)
## O mapa de depressão (relatório §202), em graus, por faixa de 10° do giro da torre (0: para a frente; o giro da
## Godot; cada faixa vale o pior ponto dentro dela):
## o quanto o canhão (a torre na bola) e cada metralhadora (a torre mais o berço, no casco) descem antes de o cano
## entrar numa peça. O canhão para nos joelhos das patas da frente e do meio, que ficam na altura da base da torre; as
## metralhadoras só no corpo (o teto, os morteiros, a aranha), para alcançar os insetos nos pés. Medido com tudo
## instalado pelo bot `--foto-sonda --pecas --extremos`; refazer se o corpo, as patas ou as armas mudarem.
const DEPRESSAO_CANHAO: Array[int] = [-20, -12, -7, -7, -7, -7, -20, -10, -7, -7, -20, -20, -7, -7, -7, -7, -10, -10, -10, -10, -7, -7, -7, -7, -20, -20, -7, -7, -10, -20, -7, -7, -7, -7, -12, -20]
const DEPRESSAO_E: Array[int] = [-55, -55, -54, -54, -54, -55, -55, -55, -44, -39, -34, -34, -15, -15, -15, -15, -41, -42, -42, -42, -52, -54, -54, -52, -55, -52, -43, -39, -32, -30, -32, -33, -30, -29, -30, -39]
const DEPRESSAO_D: Array[int] = [-39, -30, -29, -30, -33, -32, -30, -32, -39, -43, -52, -55, -52, -54, -54, -54, -55, -55, -54, -52, -15, -15, -15, -15, -34, -34, -39, -42, -42, -47, -52, -53, -54, -54, -55, -55]
const DEPRESSAO_FOLGA := 2.0  # graus a menos que o medido (as patas andam)

const DESCARGA_BATE := 0.12  # s: os pés cravados, a hora do raio
const DESCARGA_SOLTA := 0.45  # s: até aqui a sonda fica cravada, tremendo com a corrente (não anda); o tonto do
## enxame dura 1,2 s: sobra quase 1 s para a sonda sair dali
const DESCARGA_FIM := 0.85
const DESCARGA_CRAVA := 0.2  # m que o casco desce cravando

signal pisou(pata: String, onde: Vector3)  # um pé chegou ao chão (a poeira, o som, o pisão nos insetos)
signal mordido(dano: float)  # o enxame mordeu (quem pilota tira da vida)

var comando := Vector2.ZERO  # x: virar (+ para a direita), y: frente (+) ou ré (-); entre -1 e 1
var andando := true  # falso: as patas ficam como estão (as fotos paradas)
var agacha := 0.0  # 0 de pé, 1 agachado (o casco desce `AGACHA`, as patas dobram)
var vel := Vector3.ZERO  # no mundo
var giro := 0.0  # rad/s, + para a esquerda (o giro da Godot em y)
var patas: Array[Pata] = []
var _vez := 0  # o grupo diagonal que pode dar o próximo passo
var _iniciado := false
var _agacha := 0.0
var _pancada_t := -1.0  # s desde o começo da pancada (< 0: nenhuma)
var _pancada_y := 0.0  # o quanto a pancada pôs no casco no quadro anterior
var _giro_canos := 0.0  # rad/s dos canos (a metralhadora gira antes de atirar)
var _mats_meus := {}  # o material de todos -> a cópia deste andador (o estrago é só dele)

## Presa do enxame (doc §50): quem pilota liga `presa_ativa`; o enxame persegue e morde no `raio_presa`, e a
## mordida sai pelo sinal `mordido`.
var raio_presa := 1.7
var presa_ativa := false

## Os pés não pisam dentro do que é sólido (doc §66): o lugar de cair que cai num muro, prédio, ninho ou pedra
## encolhe para perto do quadril ou gira em volta dele (até 60°) até achar chão livre. Desligado nas fotos e
## rascunhos sem mundo.
var pes_desviam := true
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
	var pe_mundo := Vector3.ZERO  # o tornozelo agora (cravado ou no ar)
	var pistoes: Array = []  # [corpo, haste, luva]: o corpo e a haste olham um para o outro, a luva fica no meio
	var de := Vector3.ZERO
	var para := Vector3.ZERO
	var t := -1.0  # no ar: de 0 a 1; cravado: -1
	var dobra_max := INF  # no ar, o quanto a coxa dobra além do descanso (rad)

var casco: Node3D
var porta: Node3D
var torre: Node3D
var _canhao_no: Node3D  # o canhão (visível só instalado): a torre desce menos por ele
var armas: Array[Node3D] = []  # os berços E e D (e o holofote): sobem e descem (giram em x)
var metralhas: Array[Node3D] = []  # as metralhadoras E e D (a sonda começa só com a D)
var canos: Array[Node3D] = []  # os seis canos de cada metralhadora, giram em z
var foguetes: Array[Node3D] = []
var quadris := {}  # "FE" -> o quadril (gira em y)
var coxas := {}  # a junta do quadril
var canelas := {}  # o joelho
var pes := {}  # o tornozelo

static var _mats := {}


func _init() -> void:
	var modelo: Node3D = CENA.instantiate()
	add_child(modelo)
	casco = modelo.find_child("Casco", true, false)
	casco_y = casco.position.y
	porta = casco.find_child("Porta", true, false)
	torre = casco.find_child("Torre", true, false)
	_canhao_no = torre.find_child("Canhao", true, false)
	for l in ["E", "D"]:
		var f: Node3D = torre.find_child("Foguetes_" + l, true, false)
		if f:
			foguetes.append(f)
	for l in ["E", "D"]:
		var berco: Node3D = torre.find_child("Berco_" + l, true, false)
		if berco:
			armas.append(berco)  # o berço sobe e desce; a metralhadora vai fixa nele (VISUAL-SONDA §9)
		var arma: Node3D = torre.find_child("Arma_" + l, true, false)
		if arma:
			metralhas.append(arma)
			canos.append(torre.find_child("Canos_" + l, true, false))
	_vestir(modelo, Transform3D.IDENTITY)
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
		if nome.begins_with("M"):
			p.dobra_max = DOBRA_MEIO
		for i in 3:
			var pa: Node3D = casco.find_child("Pistao_%s_%d_A" % [nome, i], true, false)
			var pb: Node3D = casco.find_child("Pistao_%s_%d_B" % [nome, i], true, false)
			var pm: Node3D = casco.find_child("Pistao_%s_%d_M" % [nome, i], true, false)
			if pa and pb:
				p.pistoes.append([pa, pb, pm])
		patas.append(p)
	for id in PECAS:
		mostrar(id, false)
	raio_pes = 0.0
	for p in patas:
		raio_pes = maxf(raio_pes, Vector2(p.casa.x, p.casa.z).length())


func _vestir(no: Node, xf: Transform3D) -> void:
	vestir(no, xf)


## Troca os materiais do modelo (pelo nome) pelos do jogo e diz a cada peça onde ela fica na máquina parada. `limpo`:
## sem a poeira do chão (o drone, que voa).
static func vestir(no: Node, xf: Transform3D, limpo := false) -> void:
	for f in no.get_children():
		if not f is Node3D:
			continue
		var x: Transform3D = xf * (f as Node3D).transform
		if f is MeshInstance3D:
			var mi := f as MeshInstance3D
			# as patas são vigas tortas: as juntas de placa (alinhadas com a máquina) cortariam elas de viés
			var liso := mi.name.begins_with("Coxa") or mi.name.begins_with("Canela")
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				var nome: String = m.resource_name if m != null else mi.mesh.surface_get_name(s)
				# as peças que trazem a distância às quinas no UV (tools/recon02_glb.py, `QUINAS`) vestem a pele
				# (relatório §248): a foto da chapa pintada e a tinta gasta nas quinas
				if nome == "pecas" and mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV:
					nome = "pecas_pele"
				mi.set_surface_override_material(s, _material(nome, liso, limpo))
			mi.set_instance_shader_parameter("repouso", x.origin)
		vestir(f, x, limpo)


static func _material(nome: String, liso: bool, limpo := false) -> ShaderMaterial:
	var chave := nome + ("_liso" if liso else "") + ("_limpo" if limpo else "")
	if _mats.has(chave):
		return _mats[chave]
	var m: ShaderMaterial
	var cor_luz := nome.substr(4)
	if nome.begins_with("luz_") and cor_luz.length() == 6 and Color.html_is_valid(cor_luz):
		nome = "luz_cor"  # as luzes da RECON-02, uma por cor (o farol, as faixas laranja, a câmera)
	match nome:
		"pecas", "pecas_pele":  # a RECON-02 (tools/recon02_glb.py): a cor e a aspereza vêm dos vértices, as juntas
			# são modeladas; com a pele (relatório §248), a foto da chapa pintada e a tinta gasta nas quinas por cima
			m = Acabamento.chapa(Color.WHITE, 0.3, 0.6, 0.0, 0.0, 0.35)
			m.set_shader_parameter("cor_vertice", 1.0)
		"luz_cor":
			m = _luz(Color(0.1, 0.1, 0.1), Color.html(cor_luz), 2.2)
		"faixa_mente", "encaixe_aceso":  # o drone em casa: a faixa da torre acesa; fora, o encaixe vazio
			m = _luz(Color(0.1, 0.1, 0.1), MENTE, 2.4)
		"faixa_apagada", "encaixe":
			m = Acabamento.chapa(Color(0.13, 0.14, 0.15), 0.5, 0.5, 0.0, 0.0, 0.3)
		"casco":
			# pouca poeira: as manchas do ruído são do tamanho de um prédio e, num casco de 2 m, virariam camuflagem
			m = Acabamento.chapa(Color(0.8, 0.79, 0.75), 0.35, 0.55, 0.0 if liso else 0.5, 0.0, 0.4)
		"escuro":
			m = Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, 0.0, 0.7)
		"grafite":
			m = Acabamento.chapa(Color(0.24, 0.25, 0.28), 0.55, 0.46, 0.0, 0.0, 0.5)
		"solar":
			m = Acabamento.chapa(Color(0.08, 0.15, 0.28), 0.75, 0.22, 0.22, 0.0, 0.2)
		"ouro":
			m = Acabamento.chapa(Color(0.84, 0.63, 0.20), 0.88, 0.26, 0.35, 0.0, 0.3)
		"vidro":
			m = Acabamento.chapa(Color(0.14, 0.20, 0.26), 0.85, 0.10, 0.0, 0.0, 0.15)
		"furo":
			m = Acabamento.chapa(Color(0.04, 0.042, 0.048), 0.1, 0.92, 0.0, 0.0, 0.2)
		"cristal":
			m = _luz(Color(0.15, 0.45, 0.65), Color(0.35, 0.85, 1.0), 1.8)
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
	if limpo:
		m.set_shader_parameter("sujeira", 0.0)
	Acabamento.maquina(m)
	if nome == "pecas_pele":
		Acabamento.pele(m)
	_mats[chave] = m
	return m


## Uma junta ou marca do modelo pelo nome (null se não há). Guardada: as armas e o drone perguntam a cada passo.
func peca(nome: String) -> Node3D:
	if not _pecas.has(nome):
		_pecas[nome] = casco.find_child(nome, true, false) as Node3D
	return _pecas[nome]


## Mostra (ou esconde) as peças de uma compra da sonda; o que só existe sem ela faz o contrário.
func mostrar(id: String, tem: bool) -> void:
	var p: Array = PECAS.get(id, [[], []])
	for n: String in p[0]:
		var no := peca(n)
		if no:
			no.visible = tem
	for n: String in p[1]:
		var no := peca(n)
		if no:
			no.visible = not tem
	_berco_e()


## O berço da esquerda só aparece com o que vai nele: a segunda metralhadora ou a caixa de foguetes da esquerda (ele,
## 2026-12-09: com uma metralhadora só, o encaixe vazio não tinha sentido; relatório §200).
func _berco_e() -> void:
	var b := peca("Berco_E")
	if b == null:
		return
	var a := peca("Arma_E")
	var f := peca("Foguetes_E")
	b.visible = (a != null and a.visible) or (f != null and f.visible)


var _em_casa := -1  # o último `luz_mente` (-1: nenhum)
var _pecas := {}  # o nome -> a junta (`peca`)


## A luz da mente: com o drone em casa a faixa da torre acende; fora, o fundo do encaixe no peito.
func luz_mente(em_casa: bool) -> void:
	if int(em_casa) == _em_casa:
		return
	_em_casa = int(em_casa)
	var f := peca("Faixa_Mente") as MeshInstance3D
	if f:
		f.set_surface_override_material(0, _material("faixa_mente" if em_casa else "faixa_apagada", false))
	var e := peca("Encaixe_Luz") as MeshInstance3D
	if e:
		e.set_surface_override_material(0, _material("encaixe" if em_casa else "encaixe_aceso", false))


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


# ---------------------------------------------------------------- o andar

func _physics_process(delta: float) -> void:
	if not andando or delta <= 0.0:
		return
	if not _iniciado:
		cravar()
	# o corpo: acelera devagar até o que o comando pede, e anda como um tanque (só para a frente e para trás)
	var c := comando.limit_length(1.0)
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


## Crava os seis pés no chão onde estão agora (no descanso). Chame depois de pôr o andador no lugar.
func cravar() -> void:
	_iniciado = true
	for p in patas:
		p.pe_mundo = _no_chao(global_transform * p.casa, p.casa.y)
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


func _altura_media() -> float:
	var y := 0.0
	for p in patas:
		y += p.pe_mundo.y - p.casa.y
	return y / maxf(1.0, patas.size())


## O tempo de uma passada: mais curta quando ele anda depressa (no máximo, mais curta ainda).
func _tempo_passo() -> float:
	var v := vel.length()
	var t := lerpf(passo_lento, passo_rapido, clampf(v / vel_frente, 0.0, 1.0))
	if v > vel_frente:
		t *= sqrt(vel_frente / v)
	var pe := v + absf(giro) * raio_pes  # o pé mais longe anda isto por segundo em volta do descanso
	if pe > 0.01:
		t = minf(t, 2.0 * avanco_max / pe)
	return t


## Onde o pé de `p` deve cair agora: o descanso, levado adiante meio passo pelo andar e pelo giro.
func _alvo(p: Pata) -> Vector3:
	var meio := _tempo_passo() * 0.5
	var xf := Transform3D(global_basis, global_position)
	# o giro em volta do meio do andador, não da origem do mundo
	var casa := p.casa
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
	var n := float(patas.size())
	for p in patas:
		var chao := (p.de.y if p.t >= 0.0 else p.pe_mundo.y) - p.casa.y  # o pé no ar conta de onde saiu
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
	var k := 1.0 - exp(-8.0 * delta)
	_agacha = move_toward(_agacha, clampf(agacha, 0.0, 1.0), delta * 1.6)
	global_position.y = lerpf(global_position.y, y, k)
	var vao_z := absf(patas[0].casa.z) * 2.0
	var vao_x := absf(patas[0].casa.x) * 2.0
	var pitch := atan2(frente - tras, vao_z)  # a frente mais alta: o nariz sobe
	var roll := atan2(dir - esq, vao_x)
	var acel := clampf(vel.length() / vel_frente, 0.0, 1.0) * 0.03 * signf(comando.y)
	acel += clampf(potencia, 0.0, 1.0) * 0.05  # no máximo, ele corre de nariz baixo
	var alvo := Basis.from_euler(Vector3(pitch - acel, 0.0, roll))
	casco.basis = casco.basis.slerp(alvo, k).orthonormalized()
	var desce := AGACHA * smoothstep(0.0, 1.0, _agacha)
	# a pancada vai por cima, sem o amortecido (que comeria a batida)
	var py := _altura_pancada(delta)
	casco.position.y = lerpf(casco.position.y - _pancada_y, casco_y - 0.05 * afunda - desce, k) + py
	_pancada_y = py


## A descarga (□ / X, relatório §225; no lugar da pancada do doc §67): o casco desce `DESCARGA_CRAVA` em
## `DESCARGA_BATE` s (os pés cravam), fica tremendo com a corrente até `DESCARGA_SOLTA` e volta. Quem dá o choque é
## a `Pilotagem`, na hora em que crava.
func pancada() -> void:
	_pancada_t = 0.0


## Os pontos de cada pata por onde o raio da descarga desce: o quadril da coxa, o joelho e o pé.
func pontos_patas() -> Array:
	var r := []
	for p in patas:
		r.append(PackedVector3Array([p.coxa.global_position, p.canela.global_position, p.pe_mundo]))
	return r


## O quanto a pancada põe no casco agora.
func _altura_pancada(delta: float) -> float:
	if _pancada_t < 0.0:
		return 0.0
	_pancada_t += delta
	var t := _pancada_t
	var y := 0.0
	if t < DESCARGA_BATE:
		y = -DESCARGA_CRAVA * smoothstep(0.0, 1.0, t / DESCARGA_BATE)
	elif t < DESCARGA_SOLTA:
		y = -DESCARGA_CRAVA + 0.012 * sin(t * 95.0)  # o tremor da corrente
	elif t < DESCARGA_FIM:
		y = lerpf(-DESCARGA_CRAVA, 0.0, smoothstep(0.0, 1.0, (t - DESCARGA_SOLTA) / (DESCARGA_FIM - DESCARGA_SOLTA)))
	else:
		_pancada_t = -1.0
	return y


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
	if p.t >= 0.0:
		t1 = minf(t1, p.a1 + p.dobra_max)
	var joelho := Vector2(cos(t1), sin(t1)) * p.l1
	var t2 := atan2(dy - joelho.y, du - joelho.x)
	p.coxa.basis = Basis(p.lado, -(t1 - p.a1))
	p.canela.basis = Basis(p.lado, -((t2 - p.a2) - (t1 - p.a1)))
	p.pe.basis = Basis(p.lado, t2 - p.a2)
	_pistoes(p)


## Os pistões da pata: o corpo e a haste de cada um viram um para o outro e a luva fica no meio deles (no espaço do
## casco, sem precisar da árvore). O cima deles é o eixo das juntas, que gira com o quadril.
func _pistoes(p: Pata) -> void:
	var cima := p.quadril.basis * p.lado
	for par: Array in p.pistoes:
		var a: Node3D = par[0]
		var b: Node3D = par[1]
		var ta := _no_casco(a)
		var tb := _no_casco(b)
		var d := tb.origin - ta.origin
		if d.length_squared() < 1e-6:
			continue
		var olha := Basis.looking_at(d, cima)
		a.basis = _no_casco(a.get_parent() as Node3D).basis.inverse() * olha
		b.basis = _no_casco(b.get_parent() as Node3D).basis.inverse() * Basis.looking_at(-d, cima)
		var m: Node3D = par[2]
		if m:
			var tp := _no_casco(m.get_parent() as Node3D)
			m.transform = Transform3D(tp.basis.inverse() * olha, tp.affine_inverse() * (ta.origin + d * 0.5))


## Depois de dobrar as patas na mão (os destroços), acerta os pistões.
func ajustar_pistoes() -> void:
	for p in patas:
		_pistoes(p)


func _no_casco(n: Node3D) -> Transform3D:
	var t := n.transform
	var q := n.get_parent() as Node3D
	while q != null and q != casco:
		t = q.transform * t
		q = q.get_parent() as Node3D
	return t


## A porta (a capota da frente): 0 fechada, 1 aberta. A dobradiça fica em cima e ela sobe como uma asa.
func abrir(quanto: float) -> void:
	if porta != null:
		porta.rotation.x = ABRE * clampf(quanto, 0.0, 1.0)


## A torre (gira os 360° em volta da bola e inclina para cima e para baixo, `inclina`) e as armas (sobem e descem
## nos berços, em cima disso), em radianos.
## Para baixo, cada uma para no mapa de depressão do rumo; e as metralhadoras, somadas à torre, nunca passam dos -35°
## no casco (mais que isso, entram no drone do flanco).
func mirar(rumo: float, pitch: float, inclina := 0.0) -> void:
	var baixo := TORRE_BAIXO
	if _canhao_no and _canhao_no.visible:
		baixo = maxf(baixo, _depressao(DEPRESSAO_CANHAO, rumo))
	inclina = clampf(inclina, baixo, TORRE_CIMA)
	torre.rotation = Vector3(inclina, rumo, 0.0)
	var total := ARMA_BAIXO
	for m in metralhas:
		total = maxf(total, _depressao(DEPRESSAO_E if str(m.name).ends_with("E") else DEPRESSAO_D, rumo))
	for a in armas:
		a.rotation.x = clampf(pitch, maxf(ARMA_BAIXO, total - inclina), ARMA_CIMA)


## O limite de baixo do mapa no rumo `rumo` (rad), com a folga.
func _depressao(tabela: Array[int], rumo: float) -> float:
	return deg_to_rad(tabela[int(fposmod(rumo, TAU) / TAU * 36.0) % 36] + DEPRESSAO_FOLGA)


# ---------------------------------------------------------------- as armas e o estrago (doc §50)

## A boca da metralhadora `k` (0 a esquerda e 1 a direita; com uma só, a 0), no mundo: no eixo dos seis canos, que
## giram em volta dele.
func ponta(k: int) -> Vector3:
	return canos[k].to_global(Vector3(0, 0, -PONTA_CANO))


## Para onde o cano `k` aponta, no mundo.
func rumo_cano(k: int) -> Vector3:
	return -canos[k].global_basis.z.normalized()


## A boca do foguete `n` (0 a 5) da caixa `k`: duas linhas de três tubos na frente da caixa.
func boca_foguete(k: int, n: int) -> Vector3:
	return foguetes[k].to_global(Vector3((n % 3 - 1) * 0.09, (n / 3 - 0.5) * 0.11, -0.31))


## Para onde sai o foguete da caixa `k`, no mundo.
func rumo_foguete(k: int) -> Vector3:
	return -foguetes[k].global_basis.z.normalized()


## Os canos giram até `quer` rad/s (a metralhadora roda antes de atirar e para devagar).
func girar_canos(quer: float, delta: float) -> void:
	_giro_canos = move_toward(_giro_canos, quer, delta * (30.0 if quer > _giro_canos else 12.0))
	for c in canos:
		c.rotation.z = wrapf(c.rotation.z + _giro_canos * delta, -PI, PI)


## O casco queimando: 0 inteiro, 1 caído (o mesmo `estrago` e `queimado` da chapa dos prédios). Na primeira vez
## os materiais viram cópias deste andador, para o estrago não passar para outro.
func estragar(e: float, queimado := 0.0) -> void:
	for m: ShaderMaterial in _meus().values():
		m.set_shader_parameter("estrago", clampf(e, 0.0, 1.0))
		m.set_shader_parameter("queimado", clampf(queimado, 0.0, 1.0))


## A sujeira (relatório §227): `barro` e `gosma` de 0 a 1 nas chapas desta máquina (as cópias dela).
func sujar(barro: float, gosma: float) -> void:
	for m: ShaderMaterial in _meus().values():
		m.set_shader_parameter("barro", clampf(barro, 0.0, 1.0))
		m.set_shader_parameter("gosma", clampf(gosma, 0.0, 1.0))


## As cópias dos materiais desta máquina (os guardados em `_mats` são de todas). Confere as peças a cada chamada:
## as armas instaladas depois (a 2ª metralhadora, o canhão) chegam com os materiais de todas.
func _meus() -> Dictionary:
	var copias := _mats_meus.values()
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for s in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(s)
			if m == null or m in copias:
				continue
			if not _mats_meus.has(m):
				_mats_meus[m] = m.duplicate()
				copias.append(_mats_meus[m])
			mi.set_surface_override_material(s, _mats_meus[m])
	return _mats_meus


## O enxame mordeu (só quando `presa_ativa`).
func levar_mordida(dano: float) -> void:
	mordido.emit(dano)
