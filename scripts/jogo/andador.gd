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
##
## Nos morros (relatório §316.2; antes, a garra da §272), o andar é sempre o do plano: o mesmo tripé, no mesmo ritmo
## pela encosta. Só a postura segue o chão: até `DEITA_DE` o casco fica quase de nível e as patas de baixo esticam; de
## `DEITA_DE` a `DEITA_ATE` ele deita com o morro e os pés descem pela normal do chão (a geometria, para as patas
## alcançarem). De `RAMPA_DE` a `RAMPA_ATE` graus as patas vão mais devagar e a passada encurta (`fator_rampa`,
## `passada_rampa`); acima, fica no mínimo e nunca para.
##
## (A §299 experimentou quatro patas, em trote; ele não gostou e a §300 voltou às seis. Ficaram dela as travas contra
## a pata no corpo: `DOBRA_AR`, `DOBRA_CHAO`, `QUADRIL_SOBE`, `QUADRIL_MAX` e a passada pela velocidade pedida.)
##
## A sonda do refino (relatório §300 a §304, tools/sonda_refino.py): a base da RECON-02 mais curta, a 70 % do tamanho,
## com a canela em duas partes e uma junta no meio (`Tarso_XX`). De pé a junta fica 15° dobrada, a pata em arco para
## fora; andando, a IK continua de duas barras (a coxa e a canela), com a canela de comprimento variável: a junta do
## meio dobra mais quando a pata encolhe (o pé no alto do passo, a pata de cima no morro) e estica quando ela alonga
## (`_dobrar`, `MEIO_GANHO`). Com a coxa parada na trava, é a junta do meio que encolhe a pata até o pé chegar.
## O que mudou no andar com ela (§304): as travas contam com a junta do meio (`curta`, `longa`); um grupo do tripé
## sobe quando o outro está todo no chão, no mesmo quadro em que ele pisa; o tempo da passada conta a encosta e o
## casco virando numa crista (`_tempo_passo`); o descanso dos pés vai com a inclinação do casco (`_apoio`); os pés
## vizinhos do mesmo lado ficam em ordem (`_separar`); e a parte de cima da canela não abre além de `CANELA_ABRE`.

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
	"lanca_chamas": [["Bico", "Tanque"], []],
	"minas": [["Tambor"], []],
	"aranha": [["Aranha"], []],
	"apoio": [["Apoio_E", "Apoio_D"], []],
}

var raio_pes := 1.7  # m do meio até o pé mais longe, parado (a pancada vai um pouco além)
var casco_y := 1.13  # a altura do pivô do casco, parado (vem do modelo)

## O andar. As melhorias da sonda (pernas e corrida, `ModoSonda._aplicar`) mexem nas variáveis embaixo.
const VEL_FRENTE := 3.4  # m/s: o robô corre bem mais; o andador é para segurar a brecha
const VEL_RE := 1.6
const GIRO := 0.95  # rad/s
const ACELERA := 2.6  # m/s²
const GIRO_ACELERA := 2.2  # rad/s²
const PASSO_ALTO := 0.22  # quanto o pé sobe no meio da passada
const LIMIAR := 0.13  # o pé sai do lugar quando está mais longe que isto de onde deveria estar
const ACERTO := 0.04  # parado, ainda acerta os pés que ficaram a mais que isto do descanso
## As coxas não dobram além disto, nem no ar nem cravadas (a sonda da folha dele, relatório §299): o quadril gira
## debaixo do canto do casco e, com a coxa dobrada para cima, o joelho entraria na chapa do canto. Daí em diante quem
## encolhe a pata é a canela, que abre para fora: o pé no ar sobe assim (`_dobrar`), e o pé cravado no morro vai
## pisar mais longe do quadril (`_ao_alcance`, `_arrastar`) ou o casco sobe (`_alcance`).
const DOBRA_AR := deg_to_rad(30.0)
const DOBRA_MEIO := deg_to_rad(20.0)  # as do meio, mais em pé (a coxa a 69°): além disso ela tomba por cima do ombro
const DOBRA_CHAO := deg_to_rad(28.0)
const DOBRA_CHAO_MEIO := deg_to_rad(20.0)
## A junta do meio da canela (relatório §304): de pé fica no arco do modelo (15°); dobra `MEIO_GANHO` rad a mais por
## metro que a pata encolhe (do quadril ao tornozelo) e estica na mesma conta quando ela alonga, entre `MEIO_MIN` e
## `MEIO_MAX`.
const MEIO_GANHO := 1.8
const MEIO_MIN := deg_to_rad(4.0)
const MEIO_MAX := deg_to_rad(75.0)
const CANELA_ABRE := deg_to_rad(58.0)
const DOBRA_FOLGA := deg_to_rad(2.0)  # cravada, a coxa ainda passa isto antes de parar (o pé não desgruda por pouco)
## O quadril não gira além disto para cada lado do descanso: o pé cravado que ficou para trás até aí sobe já, fora da
## vez (num chão muito quebrado, a toda velocidade, a pata chegava a apontar para debaixo do casco).
const QUADRIL_SOBE := deg_to_rad(46.0)
const QUADRIL_MAX := deg_to_rad(52.0)
const RAIO_MIN := 0.6  # no ar, o pé não chega mais perto que isto do quadril (a pata não dobra tanto)
## Os morros (relatório §272 e §316.2).
const DEITA_DE := 26.0  # graus: daqui a `DEITA_ATE`, o casco quase de nível passa a deitar com o morro
const DEITA_ATE := 40.0
const NIVEL_FRENTE := 0.6  # o quanto do morro o casco copia, para a frente e de lado, antes de deitar (o resto as
const NIVEL_LADO := 0.7  # patas esticam; de lado o vão das patas é menor e ele precisa copiar mais)
## Os pés acompanham a inclinação do chão (relatório §308): cada pé deita na normal do chão embaixo dele, medida num
## palmo de `PE_PALMO` m para cada lado, até `PE_DEITA` do casco; no ar, ele vai virando para a do chão onde vai pisar.
## De lado, o casco não deita com o morro (pedido dele, 2026-12-18; bot `--descida`): descendo na diagonal ou
## atravessando a encosta, deitar com o chão tombava o casco até 48° para o lado, "como quem perde o equilíbrio". O
## rolar fica em até `rola_max` graus enquanto a encosta de lado não passa de `rola_de`; daí até `rola_ate` ele volta
## a deitar de todo (nas paredes as patas de baixo não alcançam o chão com o casco de nível). Para a frente, igual.
var rola_max := 12.0
var rola_de := 30.0
var rola_ate := 55.0
const PE_PALMO := 0.25
const PE_DEITA := deg_to_rad(30.0)
const PE_VIRA := 12.0  # por segundo: o quanto o pé vira para a normal nova
const RAMPA_D := 1.5  # m para cada lado do meio onde a rampa é medida
## A encosta forte (pedido dele, relatório §316.2): de `RAMPA_DE` a `RAMPA_ATE` graus a velocidade pela encosta cai
## de toda até `RAMPA_VEL_MIN` e a passada encurta até `RAMPA_PASSADA_MIN` dela (as patas vão mais devagar: o ritmo é
## o que sobra, 0,3 / 0,6 = metade). Acima de `RAMPA_ATE`, os mínimos: a sonda nunca para num morro.
const RAMPA_DE := 50.0
const RAMPA_ATE := 80.0
const RAMPA_VEL_MIN := 0.3
const RAMPA_PASSADA_MIN := 0.6
const ALCANCE_FOLGA := Vector2(0.085, 0.07)  # m: a pata cravada fica entre a dobrada ao máximo + x e a esticada - y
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
## É o passo andando reto no plano; girando, ele encurta até `avanco_curto`, onde as patas vizinhas se chegam
## (`_avanco`, relatório §305: com 32 cm em tudo, as patas da sonda do refino corriam como um vídeo acelerado); na
## encosta forte, mais curto ainda (`passada_rampa`).
var pe_segue_chao := true  # os pés acompanham a inclinação do chão (relatório §308)
var avanco_max := 0.40  # (eram 50 cm, §305; 40 desde a §339: com 50 os pés grandes da §308 se empurravam a cada passo)
var avanco_curto := 0.32
const AVANCO_ALONGA := 0.15  # m por segundo que o passo cresce (`_avanco`)
var raio_min := RAIO_MIN
## A marcha de corrida (relatório §151): quem pilota põe `potencia` de 0 a 1 e a frente vai de `vel_frente` até
## `vel_potencia`, acelerando com `acelera_potencia`. As passadas encurtam e o casco deita o nariz. Não empurra
## sozinho: é o analógico que manda andar.
var potencia := 0.0
var vel_potencia := 0.0  # 0: sem potência máxima
var acelera_potencia := 0.0

const AGACHA := 0.38  # m que o casco desce agachado (para o robô alcançar a porta)
const PONTA_CANO := 0.335  # do pivô dos canos até a boca, para a frente
## rad: o quanto os berços das metralhadoras descem (os insetos chegam perto dos pés) e sobem (os que voam), na
## torre: de -35° a +55°, como uma torre remota de blindado (relatório §200; antes, de -26° a +34°)
const ARMA_BAIXO := deg_to_rad(-35.0)
const ARMA_CIMA := deg_to_rad(55.0)
## rad: o canhão sobe e desce no munhão dele, na frente da torre (relatório §298: a torre da folha dele gira num
## anel chato e não inclina mais na bola da §202).
const TORRE_BAIXO := deg_to_rad(-20.0)
const TORRE_CIMA := deg_to_rad(20.0)
## O mapa de depressão (relatório §202), em graus, por faixa de 10° do giro da torre (0: para a frente; o giro da
## Godot; cada faixa vale o pior ponto dentro dela):
## o quanto o canhão (no munhão) e cada metralhadora (no berço) descem antes de o cano entrar numa peça (o casco,
## os morteiros, os joelhos). Medido com tudo
## instalado pelo bot `--foto-sonda --pecas --extremos`; refazer se o corpo, as patas ou as armas mudarem.
const DEPRESSAO_CANHAO: Array[int] = [-20, -20, -20, -18, -18, -19, -20, -17, -17, -17, -20, -20, -19, -19, -19, -20, -20, -20, -20, -20, -20, -19, -19, -19, -20, -20, -17, -17, -17, -20, -19, -18, -18, -20, -20, -20]
const DEPRESSAO_E: Array[int] = [-35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35]
const DEPRESSAO_D: Array[int] = [-35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35, -35]
const DEPRESSAO_FOLGA := 2.0  # graus a menos que o medido (as patas andam)

const DESCARGA_BATE := 0.12  # s: os pés cravados, a hora do raio
const DESCARGA_SOLTA := 0.45  # s: até aqui a sonda fica cravada, tremendo com a corrente (não anda); o tonto do
## enxame dura 1,2 s: sobra quase 1 s para a sonda sair dali
const DESCARGA_FIM := 0.85
const DESCARGA_CRAVA := 0.14  # m que o casco desce cravando

signal pisou(pata: String, onde: Vector3)  # um pé chegou ao chão (a poeira, o som, o pisão nos insetos)
signal mordido(dano: float)  # o enxame mordeu (quem pilota tira da vida)

var comando := Vector2.ZERO  # x: virar (+ para a direita), y: frente (+) ou ré (-); entre -1 e 1
var andando := true  # falso: as patas ficam como estão (as fotos paradas)
var agacha := 0.0  # 0 de pé, 1 agachado (o casco desce `AGACHA`, as patas dobram)
var vel := Vector3.ZERO  # no mundo
var giro := 0.0  # rad/s, + para a esquerda (o giro da Godot em y)
var patas: Array[Pata] = []
var _vez := 0  # o tripé que pode dar o próximo passo
var rampa := 0.0  # graus do chão em volta da sonda (suavizado)
var deita := 0.0  # 0: o casco quase de nível; 1: deitado com o morro, os pés pela normal do chão (relatório §316.2)
var _n_chao := Vector3.UP  # a normal do chão em volta, no mundo (suavizada)
var _n_corpo := Vector3.UP  # a mesma, com o lado limitado (`rola_max`): a que o casco e o desenho dos pés seguem
var _vel_quer := 0.0  # m/s e rad/s que o comando pede agora (`_tempo_passo`)
var _giro_quer := 0.0
var _avanco_agora := 0.0  # o passo de agora (`_avanco`); 0: ainda não medido
var _por_nome := {}  # "FE" -> a pata
var _casco_xz := Vector3.ZERO  # o casco no modelo, fora a altura
var _casco_vira := 0.0  # rad/s que o casco está virando (de nariz ou de lado), suavizado
static var morro_antigo := false  # testes: o andar de antes da §272 (o casco copia o chão e os pés caem na vertical)
var socorros := 0  # testes: as vezes em que um pé cravado subiu fora da vez, com o quadril girado demais
var socorros_giro := 0  # testes: dessas, as do quadril girado (as outras: o pé longe demais do descanso)
var arrastos := 0  # testes: os quadros em que um pé cravado arrastou para a pata alcançar (`_arrastar`)
var separados := 0  # testes: as vezes em que `_separar` mexeu num pé cravado (contam também em `arrastos`)
var alcance_falhou := 0  # testes: os quadros em que nenhuma altura do casco deixava todas as patas alcançarem
## O pulo de soltura (relatório §341, `saltar`): de onde, para onde, quanto dura e o tempo (< 0: nenhum).
var _salto_de := Transform3D()
var _salto_para := Transform3D()
var _salto_dura := 0.0
var _salto_t := -1.0
var _iniciado := false
var _agacha := 0.0
var _pancada_t := -1.0  # s desde o começo da pancada (< 0: nenhuma)
var _pancada_y := 0.0  # o quanto a pancada pôs no casco no quadro anterior
var _giro_canos := 0.0  # rad/s dos canos (a metralhadora gira antes de atirar)
var _mats_meus := {}  # o material de todos -> a cópia deste andador (o estrago é só dele)

## Presa do enxame (doc §50): quem pilota liga `presa_ativa`; o enxame persegue e morde no `raio_presa`, e a
## mordida sai pelo sinal `mordido`.
var raio_presa := 1.9
var presa_ativa := false
## A sucata (relatório §347): os pés no ar terminam o passo e nenhum sobe mais. Agachada, com as patas no limite, o
## afundar de cada passo tirava os pés do outro grupo do lugar, e a sucata pisava no lugar para sempre.
var pes_quietos := false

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
	var tarso: Node3D  # a junta do meio da canela
	var pe: Node3D
	var h := Vector3.ZERO  # o quadril, no casco
	var j := Vector3.ZERO  # a coxa, no quadril
	var d0 := Vector3.ZERO  # para fora, no chão
	var lado := Vector3.ZERO  # o eixo das juntas
	var l1 := 0.0  # coxa: do pivô da coxa ao joelho
	var l2 := 0.0  # canela: do joelho ao tornozelo, parada (a corda do arco)
	var a1 := 0.0  # o ângulo da coxa parada, no plano da pata (para cima de fora)
	var a2 := 0.0  # o da canela (da corda)
	var la := 0.0  # a parte de cima da canela: do joelho à junta do meio
	var lb := 0.0  # a de baixo: da junta do meio ao tornozelo
	var c0 := 0.0  # o quanto a junta do meio fica dobrada, parada (o arco)
	var vira0 := 0.0  # da corda à parte de cima, parada
	var r0 := 0.0  # do pivô da coxa ao tornozelo, parada
	var curta := 0.0  # a canela com a junta do meio toda dobrada (do joelho ao tornozelo)
	var longa := 0.0  # e com ela esticada
	var dobra_chao := 0.0  # cravada, o quanto a coxa dobra além do descanso (rad)
	var casa := Vector3.ZERO  # o tornozelo parado, no espaço do andador
	var pe_mundo := Vector3.ZERO  # o tornozelo agora (cravado ou no ar)
	var pistoes: Array = []  # [corpo, haste, luva]: o corpo e a haste olham um para o outro, a luva fica no meio
	var de := Vector3.ZERO
	var para := Vector3.ZERO
	var t := -1.0  # no ar: de 0 a 1; cravado: -1
	var dobra_max := INF  # no ar, o quanto a coxa dobra além do descanso (rad)
	var n_pe := Vector3.UP  # a normal em que o pé está deitado, no mundo (suavizada)
	var n_quer := Vector3.UP  # a do chão embaixo dele (ou de onde vai pisar)
	var n_em := Vector3.INF  # onde ela foi medida

var casco: Node3D
var porta: Node3D
var torre: Node3D
var _canhao_no: Node3D  # o canhão (visível só instalado): sobe e desce no munhão
var canhao_alto := 0.0  # a altura do munhão dele acima do anel da torre
var armas: Array[Node3D] = []  # os berços E e D (e o holofote): sobem e descem (giram em x)
var metralhas: Array[Node3D] = []  # as metralhadoras E e D (a sonda começa só com a D)
var canos: Array[Node3D] = []  # os seis canos de cada metralhadora, giram em z
var foguetes: Array[Node3D] = []
var quadris := {}  # "FE" -> o quadril (gira em y)
var coxas := {}  # a junta do quadril
var canelas := {}  # o joelho
var tarsos := {}  # a junta do meio da canela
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
	if _canhao_no:
		canhao_alto = _canhao_no.position.y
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
		tarsos[p] = casco.find_child("Tarso_" + p, true, false)
		pes[p] = casco.find_child("Pe_" + p, true, false)
	var cy := casco.position.y
	for nome in PATAS:
		var p := Pata.new()
		p.nome = nome
		p.grupo = 0 if nome in TRIPE_A else 1
		p.quadril = quadris[nome]
		p.coxa = coxas[nome]
		p.canela = canelas[nome]
		p.tarso = tarsos[nome]
		p.pe = pes[nome]
		p.h = p.quadril.position
		p.j = p.coxa.position
		p.d0 = Vector3(p.j.x, 0, p.j.z).normalized()
		p.lado = Vector3(p.d0.z, 0, -p.d0.x)
		var k := p.canela.position
		var m := p.tarso.position
		var a := p.pe.position
		var k2 := Vector2(k.dot(p.d0), k.y)
		var m2 := Vector2(m.dot(p.d0), m.y)
		var a2 := Vector2(a.dot(p.d0), a.y)
		p.l1 = k2.length()
		p.a1 = k2.angle()
		p.la = m2.length()
		p.lb = a2.length()
		p.c0 = wrapf(m2.angle() - a2.angle(), -PI, PI)
		p.l2 = (m2 + a2).length()
		p.a2 = (m2 + a2).angle()
		p.vira0 = wrapf(m2.angle() - p.a2, -PI, PI)
		p.r0 = (k2 + m2 + a2).length()
		p.casa = p.h + p.j + k + m + a + Vector3(0, cy, 0)
		p.dobra_max = DOBRA_MEIO if nome.begins_with("M") else DOBRA_AR
		p.dobra_chao = DOBRA_CHAO_MEIO if nome.begins_with("M") else DOBRA_CHAO
		p.curta = _corda(p, MEIO_MAX)
		p.longa = _corda(p, MEIO_MIN)
		for i in 4:
			var pa: Node3D = casco.find_child("Pistao_%s_%d_A" % [nome, i], true, false)
			var pb: Node3D = casco.find_child("Pistao_%s_%d_B" % [nome, i], true, false)
			var pm: Node3D = casco.find_child("Pistao_%s_%d_M" % [nome, i], true, false)
			if pa and pb:
				p.pistoes.append([pa, pb, pm])
		patas.append(p)
		_por_nome[nome] = p
	_casco_xz = Vector3(casco.position.x, 0.0, casco.position.z)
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


## As juntas acesas com a marcha de corrida (relatório §317, o pedido dele): o laranja das patas brilha `k` (0 a 1),
## pelo parâmetro de instância `corrida` da chapa (os materiais são repartidos; só as malhas das patas mudam).
func acender_juntas(k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if absf(k - _juntas_k) < 0.01 and (k > 0.0 or _juntas_k == 0.0):
		return
	_juntas_k = k
	if _juntas.is_empty():
		for nome: String in PATAS:
			_malhas_de(quadris[nome] as Node, _juntas)
	for mi: MeshInstance3D in _juntas:
		mi.set_instance_shader_parameter("corrida", k)


static func _malhas_de(no: Node, lista: Array[MeshInstance3D]) -> void:
	if no == null:
		return
	if no is MeshInstance3D:
		lista.append(no as MeshInstance3D)
	for f in no.get_children():
		_malhas_de(f, lista)


var _juntas: Array[MeshInstance3D] = []
var _juntas_k := 0.0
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
	if _salto_t >= 0.0:
		_saltando(delta)
		return
	# o corpo: acelera devagar até o que o comando pede, e anda como um tanque (só para a frente e para trás)
	var c := comando.limit_length(1.0)
	var frente := -global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	_medir_rampa(delta)
	var pot := clampf(potencia, 0.0, 1.0) if vel_potencia > 0.0 else 0.0
	var v_plano := lerpf(vel_frente, vel_potencia, pot) if c.y > 0.0 else vel_re
	# (pela encosta a sonda anda como no plano, as patas no mesmo ritmo; no mapa, a subida come uma parte: a 45° de
	# frente o casco vai 71 % do plano na horizontal e o mesmo tanto pelo chão. Na encosta forte, mais devagar)
	var v := c.y * v_plano * fator_rampa() * _cos_subida()
	var a := lerpf(acelera, acelera_potencia, pot) if pot > 0.0 else acelera
	var quer := frente * v
	_vel_quer = absf(v)
	_giro_quer = absf(c.x) * giro_max
	vel = vel.move_toward(quer, a * delta)
	giro = move_toward(giro, -c.x * giro_max, giro_acelera * delta)
	global_position += vel * delta
	rotate_y(giro * delta)
	_medir_avanco(delta)
	_passadas(delta)
	_corpo(delta)
	_arrastar()
	_separar()
	for p in patas:
		_normal_pe(p, delta)
		_dobrar(p)


## O pulo de soltura (relatório §341): a sonda presa pula para `para` (um lugar do rastro dela) em `dura` segundos,
## num arco que sai para cima do casco (no morro, para fora da parede), com as patas encolhidas, e crava os pés lá.
## Enquanto isso, o comando não anda com ela.
func saltar(para: Transform3D, dura := 0.5) -> void:
	_salto_de = global_transform
	_salto_para = para
	_salto_dura = maxf(0.1, dura)
	_salto_t = 0.0
	vel = Vector3.ZERO
	giro = 0.0


func saltando() -> bool:
	return _salto_t >= 0.0


func _saltando(delta: float) -> void:
	_salto_t = minf(_salto_t + delta / _salto_dura, 1.0)
	var t := _salto_t
	var s := smoothstep(0.0, 1.0, t)
	var cima := (_salto_de.basis.y + _salto_para.basis.y).normalized()
	var alto := clampf(0.5 + 0.2 * _salto_de.origin.distance_to(_salto_para.origin), 0.6, 1.4)
	var q := _salto_de.basis.get_rotation_quaternion().slerp(_salto_para.basis.get_rotation_quaternion(), s)
	global_transform = Transform3D(Basis(q), _salto_de.origin.lerp(_salto_para.origin, s) + cima * alto * sin(PI * t))
	var encolhe := sin(PI * minf(1.0, t * 1.6))
	for p in patas:
		var casa := p.casa.lerp(Vector3(p.casa.x * 0.75, p.casa.y + 0.45, p.casa.z * 0.75), encolhe)
		p.pe_mundo = global_transform * casa
		p.t = -1.0
		_dobrar(p)
	if t >= 1.0:
		_salto_t = -1.0
		global_transform = _salto_para
		# (o casco assenta de uma vez no lugar novo, e os pés de novo embaixo dele: só com o `cravar`, o casco vinha
		# devagar do jeito de onde ela saiu, os quadris andavam com ele e as patas ficavam se acertando por uns
		# segundos; no morro de 80°, mais de 3 s)
		cravar()
		_corpo(1.0)
		cravar()


## Crava os seis pés no chão onde estão agora (no descanso). Chame depois de pôr o andador no lugar.
func cravar() -> void:
	_iniciado = true
	_medir_rampa(100.0)
	for p in patas:
		p.pe_mundo = _apoio(p)
		p.t = -1.0
		p.n_em = Vector3.INF
		_normal_pe(p, INF)
	global_position.y = _altura_media()
	for p in patas:
		_dobrar(p)
	reset_physics_interpolation()  # (cravada num lugar novo: sem deslizar de onde estava, relatório §320)


## A ponta do pistão da coxa no joelho de `pata` (o `Pistao_XX_0_B` do tools/sonda_refino.py), por onde sai o vapor
## (relatório §360); sem ele no modelo, o joelho.
func pistao_joelho(pata: String) -> Node3D:
	if not _pistao_joelho.has(pata):
		var n := casco.find_child("Pistao_%s_0_B" % pata, true, false) as Node3D
		_pistao_joelho[pata] = n if n else canelas.get(pata)
	return _pistao_joelho[pata]


var _pistao_joelho := {}


## A altura do chão no mundo (o relevo do planeta; 0 fora dele).
func _chao(x: float, z: float) -> float:
	return TerrenoTeste.altura_rapida(x, z)


func _no_chao(q: Vector3, acima := -1.0) -> Vector3:
	if acima < 0.0:
		acima = patas[0].casa.y if not patas.is_empty() else 0.42
	return Vector3(q.x, _chao(q.x, q.z) + acima, q.z)


## A rampa em volta (a normal do chão pelas diferenças a `RAMPA_D` m, suavizada) e o quanto o casco deita.
func _medir_rampa(delta: float) -> void:
	var o := global_position
	var hx := (_chao(o.x + RAMPA_D, o.z) - _chao(o.x - RAMPA_D, o.z)) / (2.0 * RAMPA_D)
	var hz := (_chao(o.x, o.z + RAMPA_D) - _chao(o.x, o.z - RAMPA_D)) / (2.0 * RAMPA_D)
	var n := Vector3(-hx, 1.0, -hz).normalized()
	# (a sonda do refino tem 70 % do tamanho da RECON-02 e a mesma velocidade: o chão muda debaixo dela mais depressa,
	# e a normal, o deitar e o casco respondem na mesma conta: eram 7, 2 e 8 na RECON-02 e 14, 4 e 14 na da §298)
	_n_chao = _n_chao.lerp(n, 1.0 - exp(-8.0 * delta)).normalized()  # (lerp: o slerp reclama com as duas quase iguais)
	rampa = rad_to_deg(_n_chao.angle_to(Vector3.UP))
	deita = 0.0 if morro_antigo else move_toward(deita, smoothstep(DEITA_DE, DEITA_ATE, rampa), 3.0 * delta)
	_n_corpo = _n_chao if morro_antigo else global_basis * _de_lado(global_basis.inverse() * _n_chao)


## O quanto o casco pode tombar de lado (graus) numa encosta que cai `lado` graus para o lado.
func _rola_max(lado: float) -> float:
	return minf(lado, lerpf(rola_max, lado, smoothstep(rola_de, rola_ate, lado)))


## A normal `nl` (no andador) com o tombo de lado limitado por `_rola_max`; o nariz fica como está.
func _de_lado(nl: Vector3) -> Vector3:
	var lado := rad_to_deg(atan2(-nl.x, nl.y))
	var lim := _rola_max(absf(lado))
	if absf(lado) <= lim + 0.01 or nl.y < 0.05:
		return nl
	return Vector3(-tan(deg_to_rad(signf(lado) * lim)) * nl.y, nl.y, nl.z).normalized()


## O quanto a encosta forte pesa: 0 até `RAMPA_DE`, 1 de `RAMPA_ATE` para cima.
func _forte() -> float:
	return 0.0 if morro_antigo else clampf((rampa - RAMPA_DE) / (RAMPA_ATE - RAMPA_DE), 0.0, 1.0)


## A fração da velocidade pela encosta (a velocidade pelo chão, a do plano até `RAMPA_DE`).
func fator_rampa() -> float:
	return lerpf(1.0, RAMPA_VEL_MIN, _forte())


## A fração da passada pela encosta.
func passada_rampa() -> float:
	return lerpf(1.0, RAMPA_PASSADA_MIN, _forte())


## O quanto o chão sobe (ou desce) para a frente: metros por metro, na direção em que o casco aponta.
func _subida() -> float:
	var fr := -global_basis.z
	var g := Vector2(-_n_chao.x, -_n_chao.z) / maxf(0.05, _n_chao.y)
	return g.dot(Vector2(fr.x, fr.z).normalized())


## Metros no mapa por metro pelo chão, andando para a frente (1 no plano e de lado na encosta; 0,71 subindo 45°).
func _cos_subida() -> float:
	var s := _subida()
	return 1.0 / sqrt(1.0 + s * s)


## A normal por onde os pés descem e o casco sobe: a vertical no plano, a do chão com o casco deitado.
func _normal_pes() -> Vector3:
	return Vector3.UP.slerp(_n_corpo, deita).normalized() if deita > 0.001 else Vector3.UP


## Onde o pé de `p` pisa: o descanso levado `anda` m (no mundo) e girado `gira` rad em volta do meio. No plano, o pé
## cai na vertical; com o casco deitado, o desenho dos pés deita no morro (gira com a normal do chão) e o pé desce
## por ela.
func _apoio(p: Pata, anda := Vector3.ZERO, gira := 0.0) -> Vector3:
	var o := global_position
	var off := Basis(Vector3.UP, gira) * (global_basis * p.casa)
	var n := _normal_pes()
	# o casco inclinado leva o descanso dos pés com ele (relatório §304): o quadril fica a 85 cm do tornozelo, e com o
	# casco 18° de nariz para cima num morro de 30° o pé na vertical do descanso ficava 26 cm para trás no casco, e o
	# quadril das patas do meio girava 20° só por isso (e 40° passando uma crista)
	var pende := (global_basis * (casco.basis * Vector3.DOWN) + n) * (casco_y - p.casa.y)
	if deita < 0.001:
		return _no_chao(o + off + anda + Vector3(pende.x, 0.0, pende.z), p.casa.y)
	off.y = 0.0
	# o passo vai no plano do chão o mesmo que o casco anda no mapa (relatório §316.2): deitado junto com o desenho dos
	# pés, o passo de L m no mapa ficava L m pela encosta, só L·cos no mapa; a 45° o pé caía 29 % curto, ficava para
	# trás e subia fora da vez
	var a := Vector3(anda.x, 0.0, anda.z)
	a.y = -(n.x * a.x + n.z * a.z) / maxf(0.2, n.y)
	# (o desenho dos pés deita em volta do chão embaixo do meio, não da altura do andador: ela é a média dos pés
	# cravados e fica para trás subindo; descendo pela normal de lá, o pé caía mais embaixo no morro, e num barranco de
	# 62° (o do PC, relatório §312) o andador afundava até 2,7 m no chão com o casco dentro do morro)
	o.y = _chao(o.x, o.z)
	return _no_chao_n(o + Quaternion(Vector3.UP, n) * off + a + pende - n * pende.dot(n), n) + n * p.casa.y


## O chão pela reta que passa em `q` na direção `n` (por bisseção, 3 m para cada lado); fora disso, na vertical.
func _no_chao_n(q: Vector3, n: Vector3) -> Vector3:
	var a := -3.0
	var b := 3.0
	if _acima(q - n * a) < 0.0 or _acima(q - n * b) > 0.0:
		return _no_chao(q, 0.0)
	for i in 10:
		var m := (a + b) * 0.5
		if _acima(q - n * m) > 0.0:
			a = m
		else:
			b = m
	return q - n * ((a + b) * 0.5)


## O tornozelo `q` levado `d` pelo chão e posto de volta nele: na vertical com o casco de nível; deitado, pelo plano
## do chão (a normal dos pés): numa parede de 79°, 6 cm na horizontal eram 31 cm na altura (relatório §316.2).
func _no_chao_por(q: Vector3, d: Vector3, acima: float) -> Vector3:
	if deita < 0.001:
		return _no_chao(q + d, acima)
	var n := _normal_pes()
	return _no_chao_n(q - n * acima + d - n * d.dot(n), n) + n * acima


## A direção de `de` para `para` no plano do chão (a horizontal com o casco de nível), sem tamanho.
func _pelo_chao(de: Vector3, para: Vector3) -> Vector3:
	var v := para - de
	var n := _normal_pes() if deita > 0.001 else Vector3.UP
	v -= n * v.dot(n)
	return v


func _acima(q: Vector3) -> float:
	return q.y - _chao(q.x, q.z)


func _altura_media() -> float:
	var y := 0.0
	var ny := _normal_pes().y
	for p in patas:
		y += p.pe_mundo.y - p.casa.y * ny
	return y / maxf(1.0, patas.size())


## O quanto o pé vai do descanso agora: `avanco_max` andando reto no plano; girando no lugar (os pés andam de lado e
## o da frente encosta no do meio), até `avanco_curto` (relatório §305); na encosta forte, vezes `passada_rampa`.
## Encurta na hora e alonga devagar, `AVANCO_ALONGA` m por segundo: passando uma crista de 33° a toda velocidade,
## o passo que crescia de uma vez deixava as patas cravadas no chão mais tempo e um pé de trás a 12 cm de onde a pata
## alcança (o bot `--morro`).
func _avanco() -> float:
	return _avanco_agora if _avanco_agora > 0.0 else _avanco_quer()


func _avanco_quer() -> float:
	var reto := maxf(vel.length(), _vel_quer)
	var gira := maxf(absf(giro), _giro_quer) * raio_pes
	var m := gira / maxf(0.01, reto + gira)
	return lerpf(avanco_max, avanco_curto, m) * passada_rampa()


func _medir_avanco(delta: float) -> void:
	var quer := _avanco_quer()
	_avanco_agora = quer if quer < _avanco_agora or _avanco_agora <= 0.0 else minf(quer, _avanco_agora + AVANCO_ALONGA * delta)


## O tempo de uma passada: mais curta quando ele anda depressa (no máximo, mais curta ainda). Conta a velocidade
## pelo chão, não no mapa: na encosta as patas vão no ritmo do plano (relatório §316.2).
func _tempo_passo() -> float:
	var cs := maxf(0.15, _cos_subida())
	var v := vel.length() / cs
	var t := lerpf(passo_lento, passo_rapido, clampf(v / vel_frente, 0.0, 1.0))
	if v > vel_frente:
		t *= sqrt(vel_frente / v)
	# o pé mais longe anda isto por segundo em volta do descanso; arrancando, já conta a velocidade pedida (a primeira
	# passada lenta deixava o outro grupo para trás, com o quadril todo girado, relatório §299). Subindo, o pé anda pela
	# encosta, mais que o casco anda no mapa (num morro de 40° a pata ficava 30 % mais para trás, relatório §304)
	var pe := maxf(vel.length(), _vel_quer) / cs + maxf(absf(giro), _giro_quer) * raio_pes
	# (e o casco que vira numa crista leva os pés com ele: o quadril fica a mais de 1 m do chão, e 40° de nariz para
	# baixo em meio segundo são mais 1,5 m/s de pé para trás)
	pe += _casco_vira * casco_y
	if pe > 0.01:
		t = minf(t, 2.0 * _avanco() / pe)
	return t


## Onde o pé de `p` deve cair agora: o descanso, levado adiante meio passo pelo andar e pelo giro.
func _alvo(p: Pata) -> Vector3:
	var meio := _tempo_passo() * 0.5
	var casa := p.casa
	# o giro em volta do meio do andador, não da origem do mundo
	var q := _ao_alcance(p, _apoio(p, vel * meio, giro * meio))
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


## O pé fora do alcance da pata (passando por cima de uma crista, o chão do outro lado cai longe; ou o pé de cima,
## colado no quadril) anda pelo chão para perto do quadril, ou para longe dele, até a pata chegar sem ficar esticada
## nem dobrada além do que dá (relatório §272).
func _ao_alcance(p: Pata, q: Vector3) -> Vector3:
	if (rampa < 8.0 and deita < 0.001) or morro_antigo:
		return q
	var junta := casco.global_transform * (p.h + p.j)
	var dmin := absf(p.l1 - p.curta) + ALCANCE_FOLGA.x
	var dmax := p.l1 + p.longa - ALCANCE_FOLGA.y
	var d := junta.distance_to(q)
	if d >= dmin and d <= dmax and not _dobrada_demais(p, q, p.dobra_chao):
		return q
	var fora := _pelo_chao(junta, q)
	if fora.length() < 0.05:
		return q
	fora = fora.normalized() * (-0.06 if d > dmax else 0.06)  # longe demais: para perto; perto demais: para longe
	var melhor := q
	for i in range(1, 7):
		var q2 := _no_chao_por(q, fora * i, p.casa.y)
		var d2 := junta.distance_to(q2)
		melhor = q2
		if d2 >= dmin and d2 <= dmax and not _dobrada_demais(p, q2, p.dobra_chao):
			break
	return melhor


## O joelho de `p` com a coxa dobrada `dobra` além do descanso, no plano da pata (para fora, para cima), a partir do
## quadril.
func _joelho_dobrado(p: Pata, dobra: float) -> Vector2:
	return Vector2(cos(p.a1 + dobra), sin(p.a1 + dobra)) * p.l1


## Com o tornozelo em `q` (no mundo), a coxa de `p` teria de dobrar mais que `dobra` além do descanso?
func _dobrada_demais(p: Pata, q: Vector3, dobra: float) -> bool:
	var r := casco.global_transform.affine_inverse() * q - p.h
	var du := Vector2(r.x, r.z).length() - Vector2(p.j.x, p.j.z).length()
	var dy := r.y - p.j.y
	var jd := _joelho_dobrado(p, dobra)
	# (dentro do círculo da canela, com a junta do meio toda dobrada, em volta do joelho todo dobrado, do lado de fora
	# e de baixo da coxa)
	return Vector2(du, dy).distance_to(jd) < p.curta - 0.005 and Vector2(du, dy).cross(jd) > 0.0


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
		esfera.radius = 0.22
		_consulta.shape = esfera
		_consulta.collision_mask = 1 | 2
	_consulta.transform = Transform3D(Basis(), q + Vector3.UP * 0.10)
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
	var ar_grupo: Array[bool] = [false, false]
	for p in patas:
		if p.t < 0.0:
			continue
		# (a pata que pisa neste quadro já não conta: o outro grupo sobe no mesmo quadro, e não um depois. A toda
		# velocidade um quadro são 7 cm de pé para trás, relatório §304)
		if p.t + delta / tp < 1.0:
			ar_grupo[p.grupo] = true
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
	# o grupo da vez sobe se algum pé cravado dele ficou para trás; se não, tenta o outro. Um grupo só sobe com o outro
	# todo no chão (antes eram todos os pés no chão: com um pé subindo fora da vez, as patas subiam uma a uma e as de
	# trás ficavam esperando, até 1,2 m para trás, relatório §304)
	if pes_quietos:
		return
	var parado := vel.length() < 0.05 and absf(giro) < 0.02
	var limiar := ACERTO if parado else LIMIAR
	# (o grupo com o pé que ficou mais para trás passa na frente da vez: com um pé que subiu fora da vez, a toda
	# velocidade, um pé de trás esperava duas passadas e a pata pequena da sonda da folha não chegava mais nele,
	# relatório §298; no andar de sempre dá na mesma, o grupo que acabou de pisar está no lugar)
	var longe: Array[float] = [0.0, 0.0]
	for p in patas:
		if p.t < 0.0:
			longe[p.grupo] = maxf(longe[p.grupo], p.pe_mundo.distance_to(_alvo(p)))
	var primeiro := _vez
	if longe[1 - _vez] > longe[_vez] + limiar and not morro_antigo:
		primeiro = 1 - _vez
	for tentativa in 2:
		var g := (primeiro + tentativa) % 2
		if ar_grupo[1 - g]:
			continue
		if longe[g] > limiar:
			for p in patas:
				if p.grupo == g and p.t < 0.0:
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
	# (subindo a toda, relatório §316.2, o casco ficava 45 cm baixo e 40 cm para trás dos pés: as patas do meio dobravam
	# demais e subiam fora da vez. Eram três atrasos: o pé no ar contava de onde saiu, morro abaixo; o tornozelo fica
	# `casa.y` acima do chão pela normal, não na vertical; e a altura seguia o chão que sobe com o amortecido atrás)
	var ny := _normal_pes().y
	for p in patas:
		# o pé no ar conta do caminho dele, sem o arco (com o arco o casco balançaria a cada passo)
		var pe_y := lerpf(p.de.y, p.para.y, smoothstep(0.0, 1.0, p.t)) if p.t >= 0.0 else p.pe_mundo.y
		var chao := pe_y - p.casa.y * ny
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
	var k := 1.0 - exp(-9.0 * delta)
	_agacha = move_toward(_agacha, clampf(agacha, 0.0, 1.0), delta * 1.6)
	# (o chão que sobe debaixo dela vai antes do amortecido: a 3,4 m/s num morro de 45° são 2,4 m/s para cima)
	global_position.y += Vector2(vel.x, vel.z).dot(Vector2(-_n_chao.x, -_n_chao.z) / maxf(0.2, _n_chao.y)) * delta
	global_position.y = lerpf(global_position.y, y, k)
	var vao_z := absf(patas[0].casa.z) * 2.0
	var vao_x := absf(patas[0].casa.x) * 2.0
	# a frente mais alta: o nariz sobe. Até `DEITA_DE` o casco copia só uma parte do morro (quase de nível, o
	# caminho C da §271); deitado, a normal do chão inteira
	var nl := global_basis.inverse() * _n_corpo
	var nivel := Vector2(1.0, 1.0) if morro_antigo else Vector2(NIVEL_FRENTE, NIVEL_LADO)
	var pitch := lerpf(atan2(frente - tras, vao_z) * nivel.x, atan2(nl.z, nl.y), deita)
	var roll := lerpf(atan2(dir - esq, vao_x) * nivel.y, atan2(-nl.x, nl.y), deita)
	if not morro_antigo:  # (de lado, nem os pés mandam tombar além do limite)
		var lim := deg_to_rad(_rola_max(absf(rad_to_deg(atan2(-(global_basis.inverse() * _n_chao).x, (global_basis.inverse() * _n_chao).y)))))
		roll = clampf(roll, -lim, lim)
	var acel := clampf(vel.length() / vel_frente, 0.0, 1.0) * 0.03 * signf(comando.y)
	acel += clampf(potencia, 0.0, 1.0) * 0.05  # no máximo, ele corre de nariz baixo
	var alvo := Basis.from_euler(Vector3(pitch - acel, 0.0, roll))
	var antes := casco.basis
	casco.basis = casco.basis.slerp(alvo, k).orthonormalized()
	_casco_vira = lerpf(_casco_vira, antes.get_rotation_quaternion().angle_to(casco.basis.get_rotation_quaternion()) / delta,
		1.0 - exp(-12.0 * delta))
	var desce := AGACHA * smoothstep(0.0, 1.0, _agacha)
	# o casco sobe pela normal (a vertical, no plano); e sobe ou desce o que as patas cravadas precisam para alcançar
	# os pés (as de baixo esticadas, as de cima dobradas)
	var nor := global_basis.inverse() * _normal_pes()
	var alto := casco_y - 0.035 * afunda - desce
	alto += _alcance(alvo, nor, _casco_xz + Vector3(0.0, y - global_position.y, 0.0) + nor * alto)
	var quer := _casco_xz + nor * alto
	# a pancada vai por cima, sem o amortecido (que comeria a batida)
	var py := _altura_pancada(delta)
	casco.position = (casco.position - Vector3(0.0, _pancada_y, 0.0)).lerp(quer, k) + Vector3(0.0, py, 0.0)
	_pancada_y = py


## Passando de frente por cima de uma crista a toda velocidade, um pé de trás fica cravado lá embaixo e a pata,
## esticada, não chega mais nele (a sonda da folha dele é pequena para a velocidade que tem, relatório §298: o pé
## ficava até 1 m no ar). A pata cravada esticada além do que alcança arrasta o pé pelo chão para perto do quadril,
## de 5 em 5 cm, até chegar nele; a que teria de dobrar a coxa além do que o canto do casco deixa (§299) arrasta o pé
## para longe.
func _arrastar() -> void:
	if morro_antigo:
		return
	var inv := casco.global_transform.affine_inverse()
	for p in patas:
		if p.t >= 0.0:
			continue
		var dmax := p.l1 + p.longa - 0.02
		var jh := Vector2(p.j.x, p.j.z).length()
		var q := p.pe_mundo
		var quadril := casco.global_transform * p.h
		for i in 20:
			var r := inv * q - p.h
			var du := Vector2(r.x, r.z).length() - jh
			var dy := r.y - p.j.y
			var longe := du * du + dy * dy > dmax * dmax
			# (a coxa dobrada além da folga: o pé vai para longe do quadril, e a canela abre)
			if not longe and not _dobrada_demais(p, q, p.dobra_chao + DOBRA_FOLGA):
				break
			var para := _pelo_chao(q, quadril)
			if para.length() < 0.06:
				break
			q = _no_chao_por(q, para.normalized() * (0.05 if longe else -0.05), p.casa.y)
		if q != p.pe_mundo:
			p.pe_mundo = q
			arrastos += 1
		var rq := inv * p.pe_mundo - p.h
		# (ou ficou longe demais do descanso: a pata de trás que fica para trás aponta para trás e o quadril quase não
		# gira, relatório §304)
		var do_descanso := rq - (p.casa - Vector3(0.0, casco_y, 0.0) - p.h)
		var no_ar := 0
		for outra in patas:
			if outra.t >= 0.0:
				no_ar += 1
		# (com quatro no ar, espera: a sonda não fica em cima de uma pata só)
		var girou := absf(wrapf(atan2(rq.x, rq.z) - atan2(p.d0.x, p.d0.z), -PI, PI)) > QUADRIL_SOBE
		if no_ar < 4 and (girou or Vector2(do_descanso.x, do_descanso.z).length() > 2.6 * _avanco()):
			socorros_giro += 1 if girou else 0
			p.t = 0.0
			p.de = p.pe_mundo
			p.para = _alvo(p)
			socorros += 1


## As patas vizinhas do mesmo lado não se cruzam (relatório §304): no casco, o pé da frente fica sempre `VAO_PES` m
## à frente do pé do meio, e o do meio à frente do de trás. Passando uma crista a toda velocidade o casco vira de
## nariz e os pés ficam até 1 m para trás, cada um a seu tempo: a pata da frente atravessava a do meio. Quem cede é
## o pé no ar (ele pisa onde cabe); com os dois cravados, cada um arrasta metade.
const VAO_PES := 0.46
## No plano, `VAO_PES_PLANO` (relatório §339). Com a passada de 50 cm da §305 e os 46 cm de sempre, andando reto a
## toda, o pé que pisava ficava a 19 cm do vizinho da frente, que subia no mesmo quadro: o empurrão segurava o pé de
## trás no ar até 27 cm e jogava o da frente 27 cm adiante num quadro só, a cada passo. Com 40 cm de passada e 38 cm
## aqui, no plano quase não empurra. Nos morros a passada já é curta (`avanco_curto`), e quem empurra é a crista:
## fica a de sempre, que deixa os pés grandes da §308 mais longe um do outro.
const VAO_PES_PLANO := 0.38
## No plano, o pé que acabou de subir recebe o empurrão aos poucos, até `SEPARA_ENTRA` da passada: inteiro de uma
## vez, ele pulava para a frente no quadro em que saía do chão (relatório §339).
const SEPARA_ENTRA := 0.3


func _separar() -> void:
	var xf := casco.global_transform
	var inv := xf.affine_inverse()
	var frente := -xf.basis.z.normalized()
	var plano := (1.0 - smoothstep(4.0, 8.0, rampa)) * (1.0 - smoothstep(0.0, 0.05, deita))  # 1 no plano, 0 de 8° para cima
	var vao := lerpf(VAO_PES, VAO_PES_PLANO, plano)
	for lado in ["E", "D"]:
		for par in [["F", "M"], ["M", "T"]]:
			var a: Pata = _por_nome[par[0] + lado]  # o da frente
			var b: Pata = _por_nome[par[1] + lado]
			var falta := vao - ((inv * b.pe_mundo).z - (inv * a.pe_mundo).z)
			if falta <= 0.0:
				continue
			var ka := 0.5
			if a.t >= 0.0 and b.t < 0.0:
				ka = 1.0
			elif b.t >= 0.0 and a.t < 0.0:
				ka = 0.0
			if ka > 0.0:
				if a.t < 0.0:
					a.pe_mundo = _no_chao_por(a.pe_mundo, frente * falta * ka, a.casa.y)
					arrastos += 1
					separados += 1
				else:
					a.pe_mundo += frente * falta * ka * lerpf(1.0, smoothstep(0.0, SEPARA_ENTRA, a.t), plano)
			if ka < 1.0:
				if b.t < 0.0:
					b.pe_mundo = _no_chao_por(b.pe_mundo, -frente * falta * (1.0 - ka), b.casa.y)
					arrastos += 1
					separados += 1
				else:
					b.pe_mundo -= frente * falta * (1.0 - ka) * lerpf(1.0, smoothstep(0.0, SEPARA_ENTRA, b.t), plano)


## O quanto o casco sobe (+) ou desce pela normal `n` (no andador) para as patas alcançarem os pés, com ele em
## `origem` (no andador) e virado em `alvo`: nem dobradas além da dobra que a pata tem, nem esticadas além do
## comprimento dela (relatório §272: quase de nível num morro de 30°, as patas de cima não dobram o bastante sem o
## casco subir). Conta os pés no descanso e nas duas pontas da passada (meio passo adiante e atrás), não onde estão
## agora: o casco não pula a cada passo. Sem um jeito de todas alcançarem, fica perto do que as de baixo pedem. No
## plano, nada.
func _alcance(alvo: Basis, n: Vector3, origem: Vector3) -> float:
	if (rampa < 8.0 and deita < 0.001) or morro_antigo:
		return 0.0
	var inv := alvo.inverse()
	var ny := (inv * n).y
	if ny < 0.2:
		return 0.0
	var de := -INF
	var ate := INF
	var xf := global_transform.affine_inverse()
	# (as pontas da passada pelo chão: no mapa, o passo vezes o cosseno da subida; o `_apoio` leva o passo do mapa para
	# o plano do chão, e num barranco de 79° o passo inteiro no mapa eram 1,6 m pela encosta, fora do alcance das patas)
	var fr := -global_basis.z * _avanco() * _cos_subida()
	for p in patas:
		var dmin := absf(p.l1 - p.curta) + ALCANCE_FOLGA.x
		var dmax := p.l1 + p.longa - ALCANCE_FOLGA.y
		var jh := Vector2(p.j.x, p.j.z).length()
		for k in [-1.0, 1.0]:
			var r := inv * (xf * _apoio(p, fr * k) - origem) - p.h
			var du := Vector2(r.x, r.z).length() - jh
			var dy := r.y - p.j.y
			de = maxf(de, (dy + sqrt(maxf(0.0, dmin * dmin - du * du))) / ny)
			# (e a coxa não passa da dobra: o tornozelo fica fora do círculo da canela em volta do joelho todo dobrado)
			var jd := _joelho_dobrado(p, p.dobra_chao)
			if absf(du - jd.x) < p.curta:
				de = maxf(de, (dy - jd.y + sqrt(p.curta * p.curta - (du - jd.x) * (du - jd.x))) / ny)
			ate = minf(ate, (dy + sqrt(maxf(0.0, dmax * dmax - du * du))) / ny)
	if de > ate:
		alcance_falhou += 1
	# sem um jeito: mais perto do que as patas de baixo pedem (a pata esticada fica com o pé no ar, à vista; a
	# dobrada demais só afunda o pé no chão)
	return clampf(lerpf(de, ate, 0.8) if de > ate else clampf(0.0, de, ate), -0.45, 0.35)


## A descarga (□ / X, relatório §225; no lugar da pancada do doc §67): o casco desce `DESCARGA_CRAVA` em
## `DESCARGA_BATE` s (os pés cravam), fica tremendo com a corrente até `DESCARGA_SOLTA` e volta. Quem dá o choque é
## a `Pilotagem`, na hora em que crava.
func pancada() -> void:
	_pancada_t = 0.0


## Os pontos de cada pata por onde o raio da descarga desce: o quadril da coxa, o joelho e o pé.
func pontos_patas() -> Array:
	var r := []
	for p in patas:
		r.append(PackedVector3Array([p.coxa.global_position, p.canela.global_position, p.tarso.global_position,
			p.pe_mundo]))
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


## A normal do chão para o pé de `p`: embaixo dele, cravado; no ar, onde ele vai pisar. Medida de novo só quando
## esse ponto anda mais de 5 cm; o pé vira para ela aos poucos (`PE_VIRA`).
func _normal_pe(p: Pata, delta: float) -> void:
	var q := p.pe_mundo if p.t < 0.0 else p.para
	if not p.n_em.is_finite() or Vector2(q.x - p.n_em.x, q.z - p.n_em.z).length_squared() > 0.0025:
		p.n_em = q
		var hx := (_chao(q.x + PE_PALMO, q.z) - _chao(q.x - PE_PALMO, q.z)) / (2.0 * PE_PALMO)
		var hz := (_chao(q.x, q.z + PE_PALMO) - _chao(q.x, q.z - PE_PALMO)) / (2.0 * PE_PALMO)
		p.n_quer = Vector3(-hx, 1.0, -hz).normalized()
	# (lerp e normaliza: o slerp do Godot, com as duas quase iguais, gira num eixo quase nulo e reclama "must be normalized")
	p.n_pe = p.n_quer if delta > 1.0 else p.n_pe.lerp(p.n_quer, 1.0 - exp(-PE_VIRA * delta)).normalized()


## A corda da canela (do joelho ao tornozelo) com a junta do meio dobrada `c`.
func _corda(p: Pata, c: float) -> float:
	return sqrt(p.la * p.la + p.lb * p.lb + 2.0 * p.la * p.lb * cos(c))


## A IK de uma pata: gira o quadril para o lado do pé e dobra a coxa e a canela no plano dela até o tornozelo
## chegar em `pe_mundo`. A canela é uma barra de comprimento variável: a junta do meio dobra mais com a pata
## encolhida e estica com ela alongada (`MEIO_GANHO`). O pé deita na normal do chão dele (`n_pe`), até `PE_DEITA`
## do casco; sem o chão (`pe_segue_chao` desligado), fica reto com o casco.
func _dobrar(p: Pata) -> void:
	var alvo := casco.global_transform.affine_inverse() * p.pe_mundo
	var r := alvo - p.h
	var rh := Vector2(r.x, r.z)
	var psi := clampf(wrapf(atan2(r.x, r.z) - atan2(p.d0.x, p.d0.z), -PI, PI), -QUADRIL_MAX, QUADRIL_MAX)
	p.quadril.basis = Basis(Vector3.UP, psi)
	var jh := Vector2(p.j.x, p.j.z).length()
	var k := _plano(p, rh.length() - jh, r.y - p.j.y, p.t < 0.0)
	var t1 := k[0]
	var c := k[1]
	var gira_a := k[2]
	var gira_b := gira_a - (c - p.c0)
	p.coxa.basis = Basis(p.lado, -(t1 - p.a1))
	p.canela.basis = Basis(p.lado, -(gira_a - (t1 - p.a1)))
	p.tarso.basis = Basis(p.lado, c - p.c0)
	var reto := Basis(p.lado, gira_b)  # o pé reto com o casco
	if not pe_segue_chao:
		p.pe.basis = reto
	else:
		# a normal no casco, até `PE_DEITA` da vertical dele; o pé gira da vertical do casco até ela
		var nc := (casco.global_basis.inverse() * p.n_pe).normalized()
		var ang := nc.angle_to(Vector3.UP)
		if ang > PE_DEITA:
			nc = Vector3.UP.slerp(nc, PE_DEITA / ang)
		var pai := _no_casco(p.pe.get_parent() as Node3D).basis
		p.pe.basis = pai.inverse() * Basis(Quaternion(Vector3.UP, nc)) * pai * reto
	_pistoes(p)


## A pata `p` no plano dela, da junta até o alvo (`du` para fora, `dy` para cima), cravada ou no ar: os ângulos da
## `_dobrar` [a coxa, a junta do meio, o quanto a parte de cima da canela abre] e onde o tornozelo fica de fato
## [para fora, para cima]: com a coxa e a canela nas travas, ele fica aquém do alvo (relatório §316.2).
func _plano(p: Pata, du: float, dy: float, cravada: bool) -> PackedFloat32Array:
	var longe := Vector2(du, dy).length()
	var c := clampf(p.c0 + MEIO_GANHO * (p.r0 - longe), MEIO_MIN, MEIO_MAX)
	# (e o que a pata precisa para chegar: mais dobrada com o pé perto demais, mais esticada com ele longe demais)
	var l2 := clampf(_corda(p, c), maxf(p.curta, longe - p.l1 + 0.02), maxf(p.curta, minf(p.longa, longe + p.l1 - 0.02)))
	c = acos(clampf((l2 * l2 - p.la * p.la - p.lb * p.lb) / (2.0 * p.la * p.lb), -1.0, 1.0))
	var dist := clampf(longe, absf(p.l1 - l2) + 0.01, p.l1 + l2 - 0.01)
	var base := atan2(dy, du)
	var abre := acos(clampf((p.l1 * p.l1 + dist * dist - l2 * l2) / (2.0 * p.l1 * dist), -1.0, 1.0))
	var t1 := base + abre  # o joelho para cima
	var limite := p.dobra_chao + DOBRA_FOLGA if cravada else p.dobra_max
	var para := t1 > p.a1 + limite
	if para:
		t1 = p.a1 + limite
	var joelho := Vector2(cos(t1), sin(t1)) * p.l1
	var t2 := atan2(dy - joelho.y, du - joelho.x)
	if para:
		# a coxa parou na trava: a junta do meio dobra o que falta para o pé chegar; além do que ela dá, a canela abre
		# para fora até o pé chegar na altura do alvo
		var falta := Vector2(du, dy).distance_to(joelho)
		if falta >= p.curta:
			l2 = minf(falta, p.la + p.lb)
			c = acos(clampf((l2 * l2 - p.la * p.la - p.lb * p.lb) / (2.0 * p.la * p.lb), -1.0, 1.0))
		else:
			c = MEIO_MAX
			l2 = p.curta
			t2 = asin(clampf((dy - joelho.y) / l2, -1.0, 1.0))
	# a parte de cima da canela abre `vira` da corda; a de baixo fecha `c` em relação à de cima
	var vira := atan2(p.lb * sin(c), p.la + p.lb * cos(c))
	# (a parte de cima não abre mais que `CANELA_ABRE` do descanso: com o pé mais alto que o quadril, numa crista, ela
	# deitava e a ponta do joelho subia até o giro da torre, relatório §304; daí em diante o pé fica mais baixo que o
	# alvo dele)
	var gira_a := minf((t2 + vira) - (p.a2 + p.vira0), CANELA_ABRE)
	# (a corda sai do joelho no ângulo que a parte de cima deixou: sem a trava, o próprio `t2`)
	var corda := p.a2 + p.vira0 + gira_a - vira
	var pe := joelho + Vector2(cos(corda), sin(corda)) * l2
	return PackedFloat32Array([t1, c, gira_a, pe.x, pe.y])


## O quanto o tornozelo de `p` fica longe de `q` (no mundo) com a pata cravada lá (m, no plano da pata; para os bots).
func _erro_pe(p: Pata, q: Vector3) -> float:
	var r := casco.global_transform.affine_inverse() * q - p.h
	var du := Vector2(r.x, r.z).length() - Vector2(p.j.x, p.j.z).length()
	var dy := r.y - p.j.y
	var k := _plano(p, du, dy, true)
	return Vector2(k[3], k[4]).distance_to(Vector2(du, dy))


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


## A torre (gira os 360° no anel), o canhão (sobe e desce no munhão, `inclina`) e as armas (sobem e descem nos
## berços), em radianos. Para baixo, cada um para no mapa de depressão do rumo.
func mirar(rumo: float, pitch: float, inclina := 0.0) -> void:
	var baixo := TORRE_BAIXO
	if _canhao_no and _canhao_no.visible:
		baixo = maxf(baixo, _depressao(DEPRESSAO_CANHAO, rumo))
	inclina = clampf(inclina, baixo, TORRE_CIMA)
	torre.rotation = Vector3(0.0, rumo, 0.0)
	if _canhao_no:
		_canhao_no.rotation.x = inclina
	var total := ARMA_BAIXO
	for m in metralhas:
		total = maxf(total, _depressao(DEPRESSAO_E if str(m.name).ends_with("E") else DEPRESSAO_D, rumo))
	for a in armas:
		a.rotation.x = clampf(pitch, maxf(ARMA_BAIXO, total), ARMA_CIMA)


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
	return foguetes[k].to_global(Vector3((n % 3 - 1) * 0.062, (n / 3 - 0.5) * 0.068, -0.19))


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
