class_name Base
extends Node3D
## A base (doc §8): a grade de 2 m (a mesma do enxame), os prédios, as jazidas de metal, as fissuras, o drone
## construtor, os coletores e o caminho deles. Cada prédio pronto vira uma estrutura no enxame (C++), que a morde;
## o que cai some daqui.
##
## A rede de energia (doc §10, Etapa 2): o módulo cobre 44 m e cada poste 20 m, encadeados a partir do módulo.
## Fora do muro e do portão, todo prédio precisa estar na rede. O que os prédios ligados rendem sobre o que gastam
## é o `fator_rede`: abaixo de 1 tudo anda mais devagar, e abaixo de `Num.ENERGIA_PARA` para. O barulho dos
## prédios prontos vai para a `Partida` (a pressão da horda, §13).
##
## Construir (pela `VistaDrone`): o metal sai na hora, o prédio aparece em obra e o drone voa até ele e monta,
## um de cada vez, na ordem pedida. Os coletores são impressos pelo módulo.

signal noticia(titulo: String, sub: String)
signal modulo_caiu

## A grade da base e a do enxame: 1 km em volta do módulo. O Terrain3D vai além, até a serra (doc §37), mas lá o
## enxame não entra e não se constrói (`Num.TERRITORIO`).
const LADO := 1024.0
const ORIGEM := -512.0  # o canto da grade (o mesmo do enxame)
const N := 512  # células de lado

## As jazidas de metal (doc §14): perto e pobres, longe e ricas. [x, z, estoque]
const JAZIDAS := [
	[28.0, -22.0, 400], [-34.0, 10.0, 400], [12.0, 36.0, 400],
	[86.0, 40.0, 900], [-70.0, -76.0, 900], [-96.0, 60.0, 900], [40.0, -100.0, 900],
	[160.0, -60.0, 2000], [-150.0, -120.0, 2000], [20.0, 176.0, 2000],
	[260.0, 120.0, 3000], [-240.0, 60.0, 3000], [-30.0, -270.0, 3000],  # o mapa de 1 km (doc §31)
]

## As fissuras (só nelas vai o gerador geotérmico): [x, z]. Perto do módulo, mas fora do alcance dele.
const FISSURAS := [[-46.0, -30.0], [46.0, 14.0], [-18.0, 62.0], [112.0, -24.0], [-124.0, -6.0]]

const ALARME_A_CADA_MS := 3000  # o alarme de prédio caído (doc §117)
var _alarme_ms := -100000
var sim: Object
var partida: Partida
var funcao_altura := Callable()
var modulo: Predio
var predios: Array[Predio] = []
var coletores: Array[Coletor] = []
var jazidas: Array[Dictionary] = []
var obras: Array[Predio] = []
## O drone consertando (doc §51): pedido depois da horda (ou na visão do drone), ele voa de prédio ferido em
## prédio ferido e solda, pagando o conserto aos poucos. Obra nova passa na frente; acabada, ele volta aos consertos.
var consertando := false
var conserto_alvo: Predio = null
## As máquinas (o `Jogo` põe as compradas, doc §66 e §71): o drone também conserta a máquina ferida ou a sucata,
## onde ela estiver, depois dos prédios. Na vaga dela, quem conserta é o guindaste do hangar (`Pilotagem._hangar`).
var maquinas: Array[Pilotagem] = []
var conserto_maquina: Pilotagem = null
## A máquina comprada em obra na vaga (doc §71): o drone a monta depois das obras dos prédios e antes dos consertos.
var maquina_obra: Pilotagem = null
var conserto_gasto := 0  # o metal desta rodada de consertos
var conserto_feito := 0.0  # testes: a vida devolvida pelo drone
var _conserto_resto := 0.0
var _obra_interrompeu := false
var recolher_na_sirene := true  # os coletores voltam na sirene (ou só quando a horda sai)
var fila_coletores := 0
var coletores_feitos := 0
var metal_entregue := 0  # testes
var bio_entregue := 0  # testes
var caidos := 0  # testes
var fissuras: Array[Dictionary] = []
var energia_prod := 0
var energia_cons := 0
var fator_rede := 1.0
## A missão da defesa do posto (relatório §147): o posto já vem montado (`por_pronto`), sem jazidas, fissuras nem
## coletores, e a energia sobra para todos os prédios.
var missao := false
var ruido := 0.0
var tanque_bio := 0.0  # carcaças trazidas, esperando o digestor
var campos: Array[Dictionary] = []  # onde há carcaças juntas: {pos, n}

var _ocupado := {}  # Vector2i -> Predio
var _por_estr := {}  # id no enxame -> Predio
var _astar := AStarGrid2D.new()
var _chao_fechado := {}  # Vector2i -> true: o chão que o planeta fechou (pedra grande, lago)
var _drone: Node3D
var _feixe: MeshInstance3D
var _coletor_t := 0.0
var _faisca_t := 0.0
var _rede_t := 0.0
var _rede_suja := true
var _nos_vivos: Array = []  # [centro, raio] dos nós da rede prontos (o módulo e os postes ligados)
var _nos_plano: Array = []  # os mesmos, contando os postes em obra (para pôr prédio adiante)
var _campos_t := 0.0
var _cabos: MeshInstance3D  # os cabos da rede (doc §32)
var _cabos_chave := ""
var _bio_resto := 0.0
var raspa_ate := 0  # o metal até onde o módulo está raspando sucata (0: não está), doc §37
var _sucata := 0.0
var tropa: Tropa  # os robôs de combate (doc §41); a fábrica pede a ela para pôr um robô no mundo


func altura(x: float, z: float) -> float:
	return float(funcao_altura.call(x, z)) if funcao_altura.is_valid() else 0.0


## Onde um coletor pisa (doc §36): o chão, ou o piso de um portão (a laje e as rampas) por cima dele.
func altura_piso(x: float, z: float) -> float:
	var h := altura(x, z)
	var c := cel(Vector3(x, 0.0, z))
	for j in range(-1, 2):
		for i in range(-1, 2):
			var p := predio_em(c + Vector2i(i, j))
			if p and p.tipo == "portao":
				h = maxf(h, p.piso(x, z))
	return h


## A célula de um ponto do mundo.
func cel(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - ORIGEM) / Num.CELULA), floori((p.z - ORIGEM) / Num.CELULA))


## O meio, no chão, de um retângulo de células com o canto em `c0`.
func meio(c0: Vector2i, tam: Vector2i) -> Vector3:
	var x := ORIGEM + (c0.x + tam.x * 0.5) * Num.CELULA
	var z := ORIGEM + (c0.y + tam.y * 0.5) * Num.CELULA
	return Vector3(x, altura(x, z), z)


func montar(sim_: Object, partida_: Partida, altura_: Callable) -> void:
	sim = sim_
	partida = partida_
	partida.base = self
	funcao_altura = altura_
	_astar.region = Rect2i(0, 0, N, N)
	_astar.cell_size = Vector2(1, 1)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	var mundo := TerrenoTeste.mundo()
	Acabamento.poeira = mundo.cor(0.0, 30.0, altura(0.0, 30.0), 1.0).darkened(0.12)
	modulo = _novo("modulo", cel(Vector3(-4, 0, -4)), Vector2i(4, 4), true)
	var m := cel(modulo.centro())
	# a rampa da porta e a tremonha: o coletor não passa por cima (na tremonha ele entra reto, de ré)
	for c in [m + Vector2i(-1, 2), m + Vector2i(0, 2), m + Vector2i(2, 0)]:
		_astar.set_point_solid(c, true)
	var vaga := vaga_andador().origin
	fechar_chao(vaga.x - 2.4, vaga.z - 2.4, vaga.x + 2.4, vaga.z + 2.4)  # o andador de seis patas (doc §57)
	vaga = vaga_cerco().origin
	fechar_chao(vaga.x - 2.6, vaga.z - 2.6, vaga.x + 2.6, vaga.z + 2.6)  # o cerco, mais comprido (doc §61)
	vaga = vaga_leve().origin
	fechar_chao(vaga.x - 2.4, vaga.z - 2.4, vaga.x + 2.4, vaga.z + 2.4)  # o leve (doc §68)
	vaga = vaga_caca().origin
	fechar_chao(vaga.x - 3.6, vaga.z - 3.9, vaga.x + 3.6, vaga.z + 3.9)  # o caça, de duto a duto (doc §80, §82)
	sim.definir_alvos(PackedVector3Array([modulo.centro()]))
	if missao:
		_montar_drone()
		return
	for j in JAZIDAS + mundo.jazidas_longe:  # o anel de fora é sorteado pelo planeta (doc §72)
		_jazida(Vector3(j[0], 0, j[1]), int(j[2]))
	for f in FISSURAS + mundo.fissuras_longe:
		_fissura(Vector3(f[0], 0, f[1]))
	_montar_drone()
	for k in Num.COLETORES_INICIO:
		_novo_coletor()


# ---------------------------------------------------------------- consultas

func extratores() -> Array[Predio]:
	var r: Array[Predio] = []
	for p in predios:
		if p.tipo == "extrator" and p.pronto and not p.caido:
			r.append(p)
	return r


## O metal que falta para a base voltar a ganhar metal: um extrator, se nenhum ainda tira metal (pronto com estoque
## ou depósito, ou em obra), e um coletor, se não há nenhum para trazer. 0 se ela já ganha (doc §37).
func falta_para_sair() -> int:
	var falta := 0
	var tem := false
	for p in predios:
		if p.tipo == "extrator" and not p.caido and (not p.pronto or int(p.jazida.get("estoque", 0)) > 0 or p.deposito >= 1.0):
			tem = true
			break
	if not tem:
		falta += int(Num.PREDIOS["extrator"]["custo"])
	if coletores_vivos() + fila_coletores == 0:
		falta += Num.COLETOR_CUSTO
	return falta


## Se o jogador gastou o metal todo sem extrator, a base travava (só o extrator dá metal): o módulo raspa sucata,
## `Num.SUCATA_RITMO` por segundo, até dar para o que falta, e para.
func _raspar(delta: float) -> void:
	var falta := falta_para_sair()
	if falta <= 0 or partida.metal >= falta:
		raspa_ate = 0
		_sucata = 0.0
		return
	if raspa_ate == 0:
		noticia.emit("o módulo raspa sucata", "sem extrator não entra metal: %.1f por segundo até %d" % [Num.SUCATA_RITMO, falta])
	raspa_ate = falta
	_sucata += Num.SUCATA_RITMO * delta
	var m := floori(_sucata)
	if m <= 0:
		return
	_sucata -= m
	partida.metal = mini(partida.metal + m, falta)
	if partida.metal >= falta:
		noticia.emit("o módulo juntou %d de metal" % falta, "dá para um extrator" if falta == int(Num.PREDIOS["extrator"]["custo"]) else "dá para o que falta")


func coletores_vivos() -> int:
	var n := 0
	for c in coletores:
		if is_instance_valid(c) and c.estado != Coletor.Estado.MORTO:
			n += 1
	return n


func coletores_fora() -> Array[Coletor]:
	var r: Array[Coletor] = []
	for c in coletores:
		if is_instance_valid(c) and c.fora():
			r.append(c)
	return r


## Os coletores podem sair agora? Na calma, sim; no aviso, só sem o recolher; na horda, não.
func pode_sair() -> bool:
	if partida == null:
		return true
	match partida.fase:
		Partida.Fase.CALMA:
			return true
		Partida.Fase.AVISO:
			return not recolher_na_sirene
	return false


## A porta do módulo, para o sul: de onde sai o robô.
func porta_modulo() -> Vector3:
	var p := modulo.centro() + Vector3(0, 0, 6.0)
	p.y = altura(p.x, p.z)
	return p


## A vaga do andador pesado (doc §50): a sudeste da porta do módulo, de frente para o leste. A porta dele é a
## capota da frente (doc §59): o robô que vem do módulo contorna o andador até ela. O chão da vaga fica fechado para
## as obras e os coletores (`montar`).
func vaga_andador() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), _no_modulo(Vector3(7.5, 0, 8.5)))


## A vaga do cerco (doc §61): do outro lado da porta do módulo, a sudoeste, de frente para o oeste, com a escotilha
## (atrás) virada para a porta. O chão dela também fica fechado.
func vaga_cerco() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5), _no_modulo(Vector3(-7.5, 0, 9.0)))


## A vaga do leve (doc §68): ao norte do módulo, de frente para o norte (sai correndo para fora da base). A porta
## dele é a viseira da frente: o robô que vem do módulo contorna o leve até ela. O chão dela também fica fechado.
func vaga_leve() -> Transform3D:
	return Transform3D(Basis(), _no_modulo(Vector3(0.0, 0, -9.5)))


## A vaga do caça (doc §80): a nordeste do módulo, de frente para o norte, a rampa virada para o sul. É a maior
## (6 m de duto a duto e 6,7 m com a arma, doc §82). O chão dela também fica fechado.
func vaga_caca() -> Transform3D:
	return Transform3D(Basis(), _no_modulo(Vector3(11.0, 0, -10.0)))


## Os depósitos dos coletores (doc §72): o módulo e os postos avançados prontos. Cada um tem a garagem a oeste e a
## tremonha a leste; o coletor entrega no mais perto e se abriga no mais perto.
func depositos() -> Array[Predio]:
	var r: Array[Predio] = []
	if is_instance_valid(modulo) and not modulo.caido:
		r.append(modulo)
	for p in predios:
		if p.tipo == "posto" and p.pronto and not p.caido:
			r.append(p)
	return r


## O depósito mais perto de `p` (em linha reta); sem nenhum, o módulo.
func deposito_perto(p: Vector3) -> Predio:
	var melhor: Predio = modulo
	var md := INF
	for d in depositos():
		var l := Vector2(d.centro().x - p.x, d.centro().z - p.z).length()
		if l < md:
			md = l
			melhor = d
	return melhor


## Os grupos de prédios fora da base que a horda caça (doc §73), o de mais barulho primeiro. Fora é a mais de
## `CACA_LONGE` m do módulo; um grupo são os prédios prontos a até `CACA_JUNTA` m uns dos outros (os muros não). O
## alvo são os barulhentos do grupo. Cada um: {"ruido", "predios" (os alvos), "alvos" (os centros deles), "centro",
## "raio" (até onde vão o grupo e os muros em volta), "nome" ("o posto", "o extrator"...)}.
func alvos_de_caca() -> Array:
	var c0 := modulo.centro()
	var fora: Array[Predio] = []
	for p in predios:
		if not is_instance_valid(p) or p.caido or not p.pronto or p.tipo in ["modulo", "muro", "portao"]:
			continue
		if Vector2(p.centro().x - c0.x, p.centro().z - c0.z).length() > Num.CACA_LONGE:
			fora.append(p)
	var visto := {}
	var r: Array = []
	for p in fora:
		if visto.has(p):
			continue
		var g: Array[Predio] = [p]
		visto[p] = true
		var k := 0
		while k < g.size():
			var q := g[k]
			for o in fora:
				if not visto.has(o) and Vector2(o.centro().x - q.centro().x, o.centro().z - q.centro().z).length() <= Num.CACA_JUNTA:
					visto[o] = true
					g.append(o)
			k += 1
		var ru := 0.0
		var alvo: Array[Predio] = []
		var forte: Predio = null
		for q in g:
			var x := float(Num.PREDIOS[q.tipo].get("ruido", 0))
			if x <= 0.0:
				continue
			ru += x
			alvo.append(q)
			if forte == null or q.tipo == "posto" or (forte.tipo != "posto" and x > float(Num.PREDIOS[forte.tipo].get("ruido", 0))):
				forte = q
		if alvo.is_empty():
			continue
		var centro := Vector3.ZERO
		var pts := PackedVector3Array()
		for q in alvo:
			centro += q.centro()
			pts.append(q.centro())
		centro /= float(alvo.size())
		var raio := 6.0
		for q in predios:
			if not is_instance_valid(q) or q.caido or q.tipo == "modulo":
				continue
			var d := Vector2(q.centro().x - centro.x, q.centro().z - centro.z).length()
			if d <= Num.CACA_JUNTA:
				raio = maxf(raio, d + maxf(q.tam.x, q.tam.y) * Num.CELULA * 0.5)
		r.append({"ruido": ru, "predios": alvo, "alvos": pts, "centro": centro, "raio": raio,
			"nome": String(Num.CACA_NOMES.get(forte.tipo, "a obra"))})
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ruido"]) > float(b["ruido"]))
	return r


## Os postos avançados de pé (prontos ou em obra).
## O sensor sísmico (doc §76): algum sensor pronto, com energia, ouve o ponto `p` (a saída de um túnel)? Os que
## ouvem acendem (a luz vermelha e a onda no chão).
func sensor_ouve(p: Vector3) -> bool:
	var ouve := false
	for q in predios:
		if q.tipo != "sensor" or not q.pronto or q.caido or q.fator <= 0.0:
			continue
		if Vector2(q.global_position.x - p.x, q.global_position.z - p.z).length() <= Num.SENSOR_ALCANCE:
			q.ouvindo = 0.3
			ouve = true
	return ouve


func postos() -> Array[Predio]:
	var r: Array[Predio] = []
	for p in predios:
		if p.tipo == "posto" and not p.caido:
			r.append(p)
	return r


## O ponto `p` fica a até `raio` m de um posto (pronto ou em obra)?
func perto_de_posto(p: Vector3, raio: float) -> bool:
	for q in postos():
		if Vector2(q.centro().x - p.x, q.centro().z - p.z).length() <= raio:
			return true
	return false


## A garagem e a tremonha de cada depósito, a partir do meio dele: [dentro, soleira, espera] e [doca, espera]. No
## módulo (doc §39), a garagem no lado oeste e a tremonha no leste; no posto (doc §72), o mesmo, mais perto do meio.
const GARAGEM_MODULO := [Vector3(-3.0, 0, 1.0), Vector3(-5.0, 0, 1.0), Vector3(-7.0, 0, 1.0)]
const GARAGEM_POSTO := [Vector3(-2.0, 0, 0.0), Vector3(-4.0, 0, 0.0), Vector3(-6.0, 0, 0.0)]
const TREMONHA_MODULO := [Vector3(5.6, 0, 1.0), Vector3(7.0, 0, 1.0)]
const TREMONHA_POSTO := [Vector3(4.6, 0, 0.0), Vector3(6.0, 0, 0.0)]

## A garagem dos coletores (doc §39): o fundo, onde o coletor some (atrás da porta de enrolar), a soleira lá fora e a
## célula de espera, de onde ele entra reto. `d`: o depósito (null, o módulo).
func garagem_dentro(d: Predio = null) -> Vector3:
	return _no_deposito(d, (GARAGEM_POSTO if _e_posto(d) else GARAGEM_MODULO)[0])


func garagem_porta(d: Predio = null) -> Vector3:
	return _no_deposito(d, (GARAGEM_POSTO if _e_posto(d) else GARAGEM_MODULO)[1])


func garagem_espera(d: Predio = null) -> Vector3:
	return _no_deposito(d, (GARAGEM_POSTO if _e_posto(d) else GARAGEM_MODULO)[2])


## A tremonha (doc §39), no lado leste: onde o coletor para de ré para virar a caçamba e de onde ele começa a ré.
func tremonha_doca(d: Predio = null) -> Vector3:
	return _no_deposito(d, (TREMONHA_POSTO if _e_posto(d) else TREMONHA_MODULO)[0])


func tremonha_espera(d: Predio = null) -> Vector3:
	return _no_deposito(d, (TREMONHA_POSTO if _e_posto(d) else TREMONHA_MODULO)[1])


static func _e_posto(d: Predio) -> bool:
	return d != null and d.tipo == "posto"


func _no_deposito(d: Predio, off: Vector3) -> Vector3:
	if d == null or not is_instance_valid(d):
		return _no_modulo(off)
	var p := d.centro() + off
	p.y = altura(p.x, p.z)
	return p


func _no_modulo(d: Vector3) -> Vector3:
	var p := modulo.centro() + d
	p.y = altura(p.x, p.z)
	return p


## A porta da garagem (ou a tremonha) do depósito `d` (null, o módulo) está livre para `quem`? Quem morreu ou
## sumiu solta. Cada depósito guarda quem está passando (`Predio.garagem_de` e `tremonha_de`): um de cada vez.
func livre_garagem(quem: Coletor, d: Predio = null) -> bool:
	var dep := d if d else modulo
	var o: Coletor = dep.garagem_de
	if o == null or not is_instance_valid(o) or o.estado == Coletor.Estado.MORTO:
		dep.garagem_de = null
	return dep.garagem_de == null or dep.garagem_de == quem


func livre_tremonha(quem: Coletor, d: Predio = null) -> bool:
	var dep := d if d else modulo
	var o: Coletor = dep.tremonha_de
	if o == null or not is_instance_valid(o) or o.estado == Coletor.Estado.MORTO:
		dep.tremonha_de = null
	return dep.tremonha_de == null or dep.tremonha_de == quem


## As células que ficam livres em volta do módulo (o motivo, ou ""): a porta e a rampa, a frente da garagem e
## a da tremonha.
func _reservada(c: Vector2i) -> String:
	var m := cel(modulo.centro())
	var porta := celula_porta()
	if c == porta or c == porta + Vector2i(0, 1) or c == m + Vector2i(-1, 2) or c == m + Vector2i(0, 2):
		return "na frente da porta do módulo"
	if c == m + Vector2i(-4, 0) or c == m + Vector2i(-3, 0):
		return "na frente da garagem dos coletores"
	if c == m + Vector2i(2, 0) or c == m + Vector2i(3, 0):
		return "na frente da tremonha do módulo"
	for p in postos():
		var mp := p.cel + Vector2i(1, 1)
		if c == mp + Vector2i(-2, 0) or c == mp + Vector2i(-3, 0):
			return "na frente da garagem do posto"
		if c == mp + Vector2i(2, 0) or c == mp + Vector2i(3, 0):
			return "na frente da tremonha do posto"
	return ""


func celula_porta() -> Vector2i:
	return cel(porta_modulo())


## Onde o coletor para, do lado de um extrator: a célula livre da borda mais perto do módulo.
func doca(p: Predio) -> Vector3:
	var melhor := Vector2i(-1, -1)
	var md := INF
	var m := cel(deposito_perto(p.centro()).centro())
	for j in range(p.cel.y - 1, p.cel.y + p.tam.y + 1):
		for i in range(p.cel.x - 1, p.cel.x + p.tam.x + 1):
			var c := Vector2i(i, j)
			if _ocupado.has(c) or _astar.is_point_solid(c) or not _astar.is_in_boundsv(c):
				continue
			var d := Vector2(c - m).length()
			if d < md:
				md = d
				melhor = c
	if melhor.x < 0:
		return p.centro()
	return meio(melhor, Vector2i.ONE)


## O caminho pela grade de `de` até `ate` (desvia de muro e prédio, passa por portão). Vazio se não há.
## Começa em `de` e acaba em `ate`; no meio, o A* da grade puxado em retas (doc §39): de cada ponto vai direto ao
## mais longe que se vê com a largura do coletor, menos através de portão, que se passa reto, pelo meio.
func caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	var a := cel(de)
	var b := cel(ate)
	var r := PackedVector3Array()
	if not _astar.is_in_boundsv(a) or not _astar.is_in_boundsv(b):
		return r
	var ids := _astar.get_id_path(a, b, true)
	if ids.is_empty() or ids[ids.size() - 1] != b:
		return r
	var pts := PackedVector3Array([de])
	var fixo: Array[bool] = [true]
	for k in range(1, ids.size() - 1):
		pts.append(meio(ids[k], Vector2i.ONE))
		var junto := false  # o portão e as células antes e depois dele ficam no caminho
		for q in range(maxi(0, k - 1), mini(ids.size(), k + 2)):
			var p := predio_em(ids[q])
			if p and p.tipo == "portao":
				junto = true
		fixo.append(junto)
	pts.append(ate)
	fixo.append(true)
	var i := 0
	r.append(pts[0])
	while i < pts.size() - 1:
		var prox := i + 1
		var limite := mini(i + 16, pts.size() - 1)
		for k in range(i + 2, limite + 1):
			if fixo[k - 1]:
				break
			if _reta_livre(pts[i], pts[k]):
				prox = k
		r.append(pts[prox])
		i = prox
	return r


## Dá para ir em linha reta de `a` até `b` com a largura de um coletor (0,6 m para cada lado), sem pisar em
## célula fechada?
func _reta_livre(a: Vector3, b: Vector3) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var l := d.length()
	if l < 0.01:
		return true
	var n := Vector2(-d.y, d.x) / l * 0.6
	var passos := ceili(l / 0.4)
	for k in passos + 1:
		var p := Vector2(a.x, a.z) + d * (float(k) / passos)
		for o in [Vector2.ZERO, n, -n]:
			var c := cel(Vector3(p.x + o.x, 0.0, p.y + o.y))
			if not _astar.is_in_boundsv(c) or _astar.is_point_solid(c):
				return false
	return true


## O meio da célula livre mais perto de `p` (até 4 células em volta); o próprio `p` se a célula dele é livre ou se
## nada perto é. A tropa usa para não pôr o posto dentro de muro ou prédio.
func livre_perto(p: Vector3) -> Vector3:
	var c := cel(p)
	if not _astar.is_in_boundsv(c) or not _astar.is_point_solid(c):
		return p
	for r in range(1, 5):
		var melhor := Vector2i(-1, -1)
		var md := INF
		for j in range(c.y - r, c.y + r + 1):
			for i in range(c.x - r, c.x + r + 1):
				if maxi(absi(i - c.x), absi(j - c.y)) != r:
					continue
				var k := Vector2i(i, j)
				if not _astar.is_in_boundsv(k) or _astar.is_point_solid(k):
					continue
				var m := meio(k, Vector2i.ONE)
				var d := Vector2(m.x - p.x, m.z - p.z).length_squared()
				if d < md:
					md = d
					melhor = k
		if melhor.x >= 0:
			var q := meio(melhor, Vector2i.ONE)
			return Vector3(q.x, p.y, q.z)
	return p


func predio_em(c: Vector2i) -> Predio:
	var p: Predio = _ocupado.get(c)
	return p if p and is_instance_valid(p) else null


func jazida_perto(p: Vector3, raio: float) -> Dictionary:
	var melhor := {}
	var md := raio
	for j in jazidas:
		var d := Vector2(j["pos"].x - p.x, j["pos"].z - p.z).length()
		if d < md:
			md = d
			melhor = j
	return melhor


func fissura_perto(p: Vector3, raio: float) -> Dictionary:
	var melhor := {}
	var md := raio
	for f in fissuras:
		var d := Vector2(f["pos"].x - p.x, f["pos"].z - p.z).length()
		if d < md:
			md = d
			melhor = f
	return melhor


## Os prédios prontos de um tipo.
func prontos(tipo: String) -> Array[Predio]:
	var r: Array[Predio] = []
	for p in predios:
		if p.tipo == tipo and p.pronto and not p.caido:
			r.append(p)
	return r


## O prédio pronto (de um dos `tipos`) mais perto de `p`, com a borda a até `folga` m. Null se nenhum.
func predio_perto(p: Vector3, tipos: Array, folga := Num.PERTO_PREDIO) -> Predio:
	var melhor: Predio = null
	var md := folga
	for q in predios:
		if not q.pronto or q.caido or not tipos.has(q.tipo):
			continue
		var meia := Vector2(q.tam.x, q.tam.y) * Num.CELULA * 0.5
		var d := Vector2(absf(p.x - q.centro().x), absf(p.z - q.centro().z)) - meia
		var fora := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()
		if fora <= md:
			md = fora
			melhor = q
	return melhor


## Há digestor pronto e lugar no tanque? (os coletores só buscam carcaça assim)
func quer_carcaca() -> bool:
	var n := prontos("digestor").size()
	return n > 0 and tanque_bio < Num.DIGESTOR_TANQUE * n - Num.CARCACA_CARGA * 0.5


## O melhor monte de carcaças para `quem` buscar: o maior que nenhum outro coletor está indo buscar. Vazio se
## não há (ou se não vale a viagem).
func campo_livre(quem: Coletor) -> Dictionary:
	var melhor := {}
	for f in campos:
		if int(f["n"]) < 3:
			continue
		var tomado := false
		for c in coletores:
			if c != quem and is_instance_valid(c) and c.fora() and c.campo.is_finite() and c.campo.distance_to(f["pos"]) < Num.CARCACA_JUNTA * 2.0:
				tomado = true
				break
		if tomado:
			continue
		if melhor.is_empty() or int(f["n"]) > int(melhor["n"]):
			melhor = f
	return melhor


## A rede cobre o ponto? (`plano`: contando os postes em obra)
func na_rede(p: Vector3, plano := false) -> bool:
	if _rede_suja:
		_rede()
	return _cobre(_nos_plano if plano else _nos_vivos, p)


## Os nós da rede, para a visão do drone desenhar: [centro, raio, pronto].
func nos_rede() -> Array:
	if _rede_suja:
		_rede()
	var r: Array = []
	for n in _nos_plano:
		var vivo := false
		for v in _nos_vivos:
			if (v[0] as Vector3).distance_to(n[0]) < 0.1:
				vivo = true
		r.append([n[0], n[1], vivo])
	return r


# ---------------------------------------------------------------- construir

## Pode pôr um `tipo` com o canto em `c0` e o tamanho `tam`? Devolve "" ou o motivo.
func cabe(tipo: String, c0: Vector2i, tam: Vector2i) -> String:
	var d_tipo: Dictionary = Num.PREDIOS[tipo]
	if d_tipo.has("projeto") and partida and not partida.pesquisa.aberto(String(d_tipo["projeto"])):
		var pr: Dictionary = Num.PROJETOS[d_tipo["projeto"]]
		if pr.has("marco"):
			return "chega com o marco %d (na antena)" % int(pr["marco"])  # doc §76
		return "pede a pesquisa: " + String(pr["titulo"]).to_lower()
	var jz := {}
	if tipo == "geotermico":
		var fs := {}
		for f in fissuras:
			if f["cel"] == c0:
				fs = f
		if fs.is_empty():
			return "o gerador vai numa fissura"
		if fs["gerador"] != null and is_instance_valid(fs["gerador"]):
			return "a fissura já tem gerador"
	elif tipo == "extrator":
		for j in jazidas:
			if j["cel"] == c0:
				jz = j
		if jz.is_empty():
			return "o extrator vai numa jazida"
		if jz["extrator"] != null and is_instance_valid(jz["extrator"]):
			return "a jazida já tem extrator"
		if int(jz["estoque"]) <= 0:
			return "a jazida acabou"
	elif tipo == "muro" or tipo == "portao":
		var d := Vector2(meio(c0, tam).x - modulo.centro().x, meio(c0, tam).z - modulo.centro().z).length()
		if d > Num.BASE_RAIO and not perto_de_posto(meio(c0, tam), Num.POSTO_MURO):
			return "longe demais do módulo (ou de um posto avançado)"
	elif tipo == "posto":
		var pm := meio(c0, tam)
		if Vector2(pm.x - modulo.centro().x, pm.z - modulo.centro().z).length() < Num.POSTO_LONGE:
			return "perto demais do módulo: o posto vai a %d m ou mais" % int(Num.POSTO_LONGE)
		for q in postos():
			if Vector2(q.centro().x - pm.x, q.centro().z - pm.z).length() < Num.POSTO_ENTRE:
				return "perto demais de outro posto"
		var mc := c0 + Vector2i(1, 1)
		for dx in [-3, -2, 2, 3]:
			var c := mc + Vector2i(dx, 0)
			if not _astar.is_in_boundsv(c) or _ocupado.has(c) or _chao_fechado.has(c) or _reservada(c) != "":
				return "a frente da garagem e a da tremonha do posto precisam de chão livre"
	if not Num.SEM_REDE.has(tipo) and tipo != "posto" and not na_rede(meio(c0, tam), true):
		return "fora da rede de energia: ponha um poste perto"
	var hmin := INF
	var hmax := -INF
	for j in range(c0.y, c0.y + tam.y):
		for i in range(c0.x, c0.x + tam.x):
			var c := Vector2i(i, j)
			if not _astar.is_in_boundsv(c):
				return "fora do mapa"
			if _ocupado.has(c):
				return "já tem algo aqui"
			if _chao_fechado.has(c):
				return "o chão aqui não dá (pedra, planta ou água)"
			var reservada := _reservada(c)
			if reservada != "":
				return reservada
			if tipo != "extrator":
				for jj in jazidas:
					var jc: Vector2i = jj["cel"]
					if i >= jc.x and i < jc.x + 2 and j >= jc.y and j < jc.y + 2:
						return "em cima de uma jazida"
			if tipo != "geotermico":
				for ff in fissuras:
					var fc: Vector2i = ff["cel"]
					if i >= fc.x and i < fc.x + 2 and j >= fc.y and j < fc.y + 2:
						return "em cima de uma fissura"
			var h := altura(ORIGEM + (i + 0.5) * Num.CELULA, ORIGEM + (j + 0.5) * Num.CELULA)
			hmin = minf(hmin, h)
			hmax = maxf(hmax, h)
	if tipo != "extrator" and tipo != "geotermico" and hmax - hmin > 1.4:
		return "chão torto demais"
	return ""


## Põe um prédio em obra (pagando) e o manda para a fila do drone. Null se não deu.
func colocar(tipo: String, c0: Vector2i, tam: Vector2i) -> Predio:
	if cabe(tipo, c0, tam) != "":
		return null
	var custo := int(Num.PREDIOS[tipo]["custo"])
	if not partida.gastar(custo):
		return null
	var p := _novo(tipo, c0, tam, false)
	obras.append(p)
	_rede_suja = true
	return p


## As células de muro numa linha de `a` até `b`, andando só de lado (sem diagonal: o enxame passaria na quina).
static func linha(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var r: Array[Vector2i] = [a]
	var c := a
	var sx := signi(b.x - a.x)
	var sz := signi(b.y - a.y)
	var guarda := 0
	while c != b and guarda < 400:
		guarda += 1
		var ex := absi((c.x + sx - a.x) * (b.y - a.y) - (c.y - a.y) * (b.x - a.x)) if c.x != b.x else 1 << 30
		var ez := absi((c.x - a.x) * (b.y - a.y) - (c.y + sz - a.y) * (b.x - a.x)) if c.y != b.y else 1 << 30
		if ex <= ez:
			c.x += sx
		else:
			c.y += sz
		r.append(c)
	return r


## Tira um prédio (o jogador desmontou): devolve o metal (todo, se ainda nem começou; metade, se pronto).
func demolir(p: Predio) -> int:
	if p == null or p == modulo or p.caido:
		return 0
	var volta := volta_de(p)
	partida.metal += volta
	if p.tipo == "fabrica":  # a fila da fábrica reciclada volta inteira (ela foi paga ao pôr na fila)
		for t in p.fila:
			partida.metal += int(Num.TROPA[t]["metal"])
			partida.biomassa += int(Num.TROPA[t]["bio"])
		p.fila.clear()
	_tirar(p)
	p.desmontar()
	return volta


## Quanto metal volta ao reciclar `p` (doc §33): tudo se a obra nem começou, metade numa obra começada, e
## metade do que sobra de vida num prédio pronto.
func volta_de(p: Predio) -> int:
	if p == null or p == modulo or p.caido:
		return 0
	if p.obra <= 0.0:
		return p.custo
	return roundi(p.custo * Num.DEMOLIR_VOLTA * (p.vida / p.vida_max if p.pronto else 1.0))


## O metal do conserto da base inteira. Os prédios somam o valor exato e arredondam uma vez só (doc §96): o drone
## paga assim, e com muitos muros pouco mordidos (meio metal cada) a conta não sobe 1 por muro.
func custo_conserto() -> int:
	var t := custo_predios()
	for m in maquinas_feridas():
		t += m.custo_conserto()
	return t


## Só os prédios (os reparadores da tropa soldam prédios; as máquinas ficam com o drone e o hangar).
func custo_predios() -> int:
	var t := 0.0
	for p in predios:
		t += p.conserto_exato()
	return ceili(t - 0.0001)


## As máquinas que o drone conserta: feridas (ou sucata), vazias e fora da vaga (na vaga, o hangar cuida, doc §66).
func maquinas_feridas() -> Array[Pilotagem]:
	var l: Array[Pilotagem] = []
	for m in maquinas:
		if is_instance_valid(m) and m.ferida() and m.estado == Pilotagem.Estado.FORA and not m.na_vaga():
			l.append(m)
	return l


## "módulo 62% · 3 prédios feridos · andador: sucata" (a pergunta depois da horda e a carta Consertar).
func resumo_estragos() -> String:
	var partes: Array[String] = []
	if is_instance_valid(modulo) and modulo.custo_conserto() > 0:
		partes.append("módulo %d%%" % roundi(modulo.vida / modulo.vida_max * 100.0))
	var feridos := 0
	for p in predios:
		if is_instance_valid(p) and p.custo_conserto() > 0:
			feridos += 1
	if feridos > 0:
		partes.append("%d prédio%s ferido%s" % [feridos, "" if feridos == 1 else "s", "" if feridos == 1 else "s"])
	for m in maquinas_feridas():
		partes.append(m.estado_texto())
	return " · ".join(partes)


## "a 34 m, ao norte do módulo"
func direcao(p: Vector3) -> String:
	return _direcao(p)


## Conserta tudo o que der com o metal que há: o módulo primeiro (sem ele a partida acaba), depois do mais barato ao
## mais caro; o último que o metal não paga inteiro fica consertado em parte (doc §38.4). Devolve o que gastou.
func consertar_tudo() -> int:
	var lista := predios.filter(func(p: Predio) -> bool: return p.custo_conserto() > 0)
	lista.sort_custom(func(a: Predio, b: Predio) -> bool:
		if a == modulo or b == modulo:
			return a == modulo and b != modulo
		return a.custo_conserto() < b.custo_conserto())
	var gasto := 0
	for p: Predio in lista:
		var g := p.consertar_com(partida.metal)
		partida.metal -= g
		partida.gasto["metal"] += g
		gasto += g
	return gasto


## Manda o drone consertar tudo o que está ferido (doc §51). "" se ele saiu; senão, o motivo.
func pedir_conserto() -> String:
	if custo_conserto() <= 0:
		return "nada para consertar"
	if partida.metal <= 0:
		return "sem metal para consertar (%d)" % custo_conserto()
	if not consertando:
		conserto_gasto = 0
	consertando = true
	return ""


## O jogador mandou parar (a carta Consertar da visão do drone, doc §51): o drone larga o conserto e volta ao
## módulo; o metal já gasto fica no que foi consertado.
func parar_conserto() -> void:
	if not consertando:
		return
	_feixe.visible = false
	_fim_dos_consertos("o drone parou o conserto", "%d de metal gastos; faltam %d" % [conserto_gasto, custo_conserto()])


## A próxima máquina a consertar (depois dos prédios, doc §66): a que já estava, ou a mais perto do drone.
func _proxima_maquina() -> Pilotagem:
	var l := maquinas_feridas()
	if conserto_maquina in l:
		return conserto_maquina
	var melhor: Pilotagem = null
	var md := INF
	for m in l:
		var d := _drone.global_position.distance_squared_to(m.andador.global_position)
		if d < md:
			md = d
			melhor = m
	return melhor


## Onde o drone para para soldar uma máquina: por cima do casco.
func _sobre_a_maquina(m: Pilotagem) -> Vector3:
	return m.andador.casco.global_position + Vector3(0, 3.0, 0)


## O próximo prédio a consertar: o módulo primeiro; depois o ferido mais perto do drone.
func _proximo_conserto() -> Predio:
	if is_instance_valid(conserto_alvo) and _ferido(conserto_alvo):
		return conserto_alvo
	if _ferido(modulo):
		return modulo
	var melhor: Predio = null
	var md := INF
	for p in predios:
		if not _ferido(p):
			continue
		var d := _drone.global_position.distance_squared_to(p.centro())
		if d < md:
			md = d
			melhor = p
	return melhor


## Onde o drone para para soldar: por cima do prédio, a uns 2,5 m do topo dele (o módulo é alto).
func _sobre_o_conserto(p: Predio) -> Vector3:
	return p.centro() + Vector3(0, maxf(Num.DRONE_ALTURA * 0.8, p.topo() + 2.5), 0)


func _ferido(p: Predio) -> bool:
	return is_instance_valid(p) and p.pronto and not p.caido and p.estr_id >= 0 and p.vida < p.vida_max - 0.01


func pedir_coletor() -> String:
	if coletores_vivos() + fila_coletores >= Num.COLETORES_MAX:
		return "o módulo já cuida de %d coletores" % Num.COLETORES_MAX
	if not partida.gastar(Num.COLETOR_CUSTO):
		return "falta metal"
	fila_coletores += 1
	return ""


## Chamado pelo prédio quando a obra acaba.
func ao_concluir(p: Predio) -> void:
	var x0 := ORIGEM + p.cel.x * Num.CELULA
	var z0 := ORIGEM + p.cel.y * Num.CELULA
	var tipo_estr := 0 if (p.tipo == "muro" or p.tipo == "portao") else (1 if p.tipo == "modulo" else 2)
	p.estr_id = sim.estrutura(x0, z0, x0 + p.tam.x * Num.CELULA, z0 + p.tam.y * Num.CELULA, p.vida_max, tipo_estr)
	_por_estr[p.estr_id] = p
	if p.tipo != "portao":
		_solido(p, true)
	if p.tipo == "extrator":
		for j in jazidas:
			if j["cel"] == p.cel:
				j["extrator"] = p
				p.jazida = j
				(j["nucleo"] as Node3D).visible = false
	if p.tipo == "geotermico":
		for f in fissuras:
			if f["cel"] == p.cel:
				f["gerador"] = p
	_rede_suja = true


# ---------------------------------------------------------------- o laço

func _process(delta: float) -> void:
	if sim == null:
		return
	for id in sim.estruturas_caidas():
		var p: Predio = _por_estr.get(id)
		if p and is_instance_valid(p):
			_ao_cair(p)
	_obras(delta)
	for k in _helices.size():
		_helices[k].rotation.y += delta * (40.0 if k % 2 == 0 else -40.0) * _giro
	_imprimir_coletores(delta)
	if not missao:
		_raspar(delta)
	_rede_t -= delta
	if _rede_suja or _rede_t <= 0.0:
		_rede()
	_campos_t -= delta
	if _campos_t <= 0.0:
		_campos_t = 3.0
		_achar_campos()
	# os portões abrem para os coletores (o enxame não passa por eles de jeito nenhum) e para a tropa que chega perto
	var aberto := (partida.fase == Partida.Fase.CALMA and not missao) or not coletores_fora().is_empty()
	for p in predios:
		if p.tipo == "portao":
			p.aberto = aberto or (tropa != null and tropa.perto_de(p.centro(), 5.5))


func _ao_cair(p: Predio) -> void:
	_por_estr.erase(p.estr_id)
	caidos += 1
	# o alarme de prédio caído (doc §117): no máximo um a cada 3 s, para uma fileira de muro não virar uma sirene
	var agora := Time.get_ticks_msec()
	if agora - _alarme_ms >= ALARME_A_CADA_MS:
		_alarme_ms = agora
		Som.ui("alarme_predio", -9.0)
	_rede_suja = true
	if p == modulo:
		p.cair()
		modulo_caiu.emit()
		return
	_tirar(p)
	p.cair()
	match p.tipo:
		"muro", "portao":
			noticia.emit("%s caiu" % p.nome().to_lower(), _direcao(p.centro()))
		_:
			noticia.emit("%s destruído" % p.nome().to_lower(), _direcao(p.centro()))


## A rede: liga os nós a partir do módulo, mede o que rende e o que gasta, dá a cada prédio o fator dele e
## passa o barulho e a antena para a partida.
func _rede() -> void:
	_rede_suja = false
	_rede_t = 0.25
	_nos_vivos = _ligar(true)
	_nos_plano = _ligar(false)
	var prod := 0
	var cons := 0
	var r := 0.0
	var r_centro := Vector3.ZERO
	for p in predios:
		if not is_instance_valid(p) or p.caido:
			continue
		var d: Dictionary = Num.PREDIOS[p.tipo]
		p.na_rede = missao or Num.SEM_REDE.has(p.tipo) or _cobre(_nos_vivos, p.centro())
		if not p.pronto:
			continue
		var ru := float(d.get("ruido", 0))
		if ru > 0.0:
			r += ru
			r_centro += p.centro() * ru
		if not p.na_rede:
			continue
		var e := RegraPlaneta.energia(p.tipo, int(d.get("energia", 0)))
		if e > 0:
			prod += e
		elif e < 0:
			cons -= e
	energia_prod = prod
	energia_cons = cons
	var f := 1.0 if cons == 0 or missao else minf(1.0, float(prod) / cons)
	if f < Num.ENERGIA_PARA:
		f = 0.0
	fator_rede = f
	_ligar_cabos()
	var antena := 0.0
	for p in predios:
		if not is_instance_valid(p) or p.caido:
			continue
		var e := int(Num.PREDIOS[p.tipo].get("energia", 0))
		p.fator = 0.0 if not p.na_rede else (f if e < 0 else 1.0)
		if p.tipo == "antena" and p.pronto:
			antena = maxf(antena, p.fator)
	# floresta (doc §125): o cheiro das carcaças no chão perto da base conta como barulho, do módulo
	var cheiro := RegraPlaneta.cheiro(sim, modulo.centro())
	if cheiro > 0.0:
		r += cheiro
		r_centro += modulo.centro() * cheiro
	ruido = r
	if partida:
		partida.ruido = r
		partida.ruido_centro = r_centro / r if r > 0.0 else modulo.centro()
		partida.antena_fator = antena


func _ligar(so_prontos: bool) -> Array:
	var nos: Array = []
	if not is_instance_valid(modulo) or modulo.caido:
		return nos
	nos.append([modulo.centro(), float(Num.PREDIOS["modulo"]["rede"])])
	# o posto avançado é um nó por conta própria (doc §72): o relé dele fala com o módulo sem cabo
	for p in predios:
		if p.tipo == "posto" and not p.caido and (p.pronto or not so_prontos):
			nos.append([p.centro(), float(Num.PREDIOS["posto"]["rede"])])
	var soltos: Array[Predio] = []
	for p in predios:
		if p.tipo == "poste" and not p.caido and (p.pronto or not so_prontos):
			soltos.append(p)
	var mudou := true
	while mudou and not soltos.is_empty():
		mudou = false
		for p in soltos.duplicate():
			if _cobre(nos, p.centro()):
				nos.append([p.centro(), float(Num.PREDIOS["poste"]["rede"])])
				soltos.erase(p)
				mudou = true
	return nos


## Os cabos da rede (doc §32): do módulo a cada poste pronto, pelo nó já ligado mais perto que o cobre, numa
## malha só, caindo em curva entre um e outro. Só refaz quando muda quem está ligado.
func _ligar_cabos() -> void:
	var postes: Array[Predio] = []
	if is_instance_valid(modulo) and not modulo.caido:
		for p in predios:
			if p.tipo == "poste" and p.pronto and not p.caido:
				postes.append(p)
	var chave := ""
	for p in postes:
		chave += "%d,%d;" % [p.cel.x, p.cel.y]
	if chave == _cabos_chave and _cabos != null:
		return
	_cabos_chave = chave
	if _cabos == null:
		_cabos = MeshInstance3D.new()
		_cabos.name = "Cabos"
		_cabos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.06, 0.06, 0.065)
		m.roughness = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cabos.material_override = m
		add_child(_cabos)
	var ligados: Array = []  # [centro, raio, é o módulo]
	if postes.is_empty():
		_cabos.mesh = null
		return
	ligados.append([modulo.centro(), float(Num.PREDIOS["modulo"]["rede"]), true])
	var pares: Array = []
	var soltos := postes.duplicate()
	var mudou := true
	while mudou and not soltos.is_empty():
		mudou = false
		for p: Predio in soltos.duplicate():
			var melhor := -1
			var md := INF
			for k in ligados.size():
				var d := Vector2(p.centro().x - ligados[k][0].x, p.centro().z - ligados[k][0].z).length()
				if d <= float(ligados[k][1]) and d < md:
					md = d
					melhor = k
			if melhor < 0:
				continue
			var de: Vector3 = ligados[melhor][0]
			var ate := p.centro() + Vector3(0, Predio.POSTE_CABO, 0)
			if ligados[melhor][2]:
				var dir := Vector3(ate.x - de.x, 0, ate.z - de.z).normalized()
				de = de + dir * 3.05 + Vector3(0, 5.0, 0)
			else:
				de = de + Vector3(0, Predio.POSTE_CABO, 0)
			pares.append([de, ate])
			ligados.append([p.centro(), float(Num.PREDIOS["poste"]["rede"]), false])
			soltos.erase(p)
			mudou = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for par in pares:
		for lado in [-0.6, 0.6]:
			_cabo(st, par[0], par[1], lado)
	_cabos.mesh = st.commit() if not pares.is_empty() else null


## Um cabo de `a` a `b`, deslocado `lado` metros para o lado (dois por ligação), caindo em curva.
func _cabo(st: SurfaceTool, a: Vector3, b: Vector3, lado: float) -> void:
	var dir := Vector3(b.x - a.x, 0, b.z - a.z)
	var comp := dir.length()
	if comp < 0.5:
		return
	var desvio := Vector3(-dir.z, 0, dir.x).normalized() * lado
	var cai := 0.25 + comp * 0.035
	var n := 12
	var r := 0.025
	var anel_ant: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) + desvio - Vector3(0, cai * 4.0 * t * (1.0 - t), 0)
		var u := Vector3(0, r, 0)
		var w := (b - a).normalized().cross(Vector3.UP).normalized() * r
		var anel: Array[Vector3] = [p + u, p + w, p - u, p - w]
		if i > 0:
			for k in 4:
				var q0 := anel_ant[k]
				var q1 := anel_ant[(k + 1) % 4]
				var q2 := anel[(k + 1) % 4]
				var q3 := anel[k]
				var nm := ((q0 + q1 + q2 + q3) * 0.25 - p).normalized()
				for q in [q0, q1, q2, q0, q2, q3]:
					st.set_normal(nm)
					st.add_vertex(q)
		anel_ant = anel


static func _cobre(nos: Array, p: Vector3) -> bool:
	for n in nos:
		var c: Vector3 = n[0]
		if Vector2(c.x - p.x, c.z - p.z).length() <= float(n[1]) + 1.0:
			return true
	return false


## Os montes de carcaça em volta do módulo (o C++ guarda as carcaças): procura em quatro anéis e junta os
## pontos perto um do outro.
func _achar_campos() -> void:
	campos.clear()
	if not quer_carcaca() or not is_instance_valid(modulo):
		return
	var m := modulo.centro()
	for r: float in [14.0, 30.0, 46.0, 62.0]:
		for k in 8:
			var a := k * TAU / 8.0 + r * 0.05
			var q := m + Vector3(cos(a), 0.0, sin(a)) * r
			var c: Vector3 = sim.carcaca_perto(q, 16.0)
			if not c.is_finite() or Vector2(c.x - m.x, c.z - m.z).length() > Num.CARCACA_RAIO:
				continue
			var repetido := false
			for f in campos:
				if (f["pos"] as Vector3).distance_to(c) < Num.CARCACA_JUNTA * 1.5:
					repetido = true
					break
			if not repetido:
				campos.append({"pos": c, "n": int(sim.carcacas_em(c, Num.CARCACA_JUNTA))})


## O coletor trouxe carcaças: vão para o tanque do digestor.
func receber_bio(n: int) -> void:
	tanque_bio += n
	bio_entregue += n


## O digestor digere o tanque, no ritmo da rede (cada digestor pronto chama).
func digerir(quanto: float) -> void:
	var leva := minf(tanque_bio, quanto)
	tanque_bio -= leva
	_bio_resto += leva
	var inteiro := floori(_bio_resto)
	if inteiro > 0 and partida:
		_bio_resto -= inteiro
		partida.biomassa += inteiro


## "a 34 m, ao norte do módulo"
func _direcao(p: Vector3) -> String:
	var d := p - modulo.centro()
	var graus := fposmod(rad_to_deg(atan2(d.z, d.x)) + 90.0, 360.0)
	var nomes := ["norte", "nordeste", "leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste"]
	return "a %d m, %s do módulo" % [roundi(Vector2(d.x, d.z).length()), "ao " + nomes[roundi(graus / 45.0) % 8]]


## O drone voa até a primeira obra da fila e monta; sem obra, conserta o que foi pedido (doc §51); sem nada,
## pousa na plataforma nas costas do módulo e desliga as hélices (doc §53).
var pousado := false
var _giro := 1.0  # as hélices: 1 girando, 0 paradas

func _obras(delta: float) -> void:
	while not obras.is_empty() and (not is_instance_valid(obras[0]) or obras[0].pronto or obras[0].caido):
		obras.pop_front()
	var pad := modulo.pouso() + Vector3(0, 0.25, 0)
	var acima := pad + Vector3(0, Num.DRONE_SOBE, 0)
	var no_pad := Vector2(_drone.global_position.x - pad.x, _drone.global_position.z - pad.z).length() < 0.3
	var alvo := pad if no_pad else acima
	var obra: Predio = obras[0] if not obras.is_empty() else null
	if is_instance_valid(maquina_obra) and maquina_obra.pronta():
		maquina_obra = null
	var monta_maquina := obra == null and is_instance_valid(maquina_obra)
	if obra:
		alvo = obra.centro() + Vector3(0, Num.DRONE_ALTURA, 0)
		if consertando and (is_instance_valid(conserto_alvo) or is_instance_valid(conserto_maquina)) and not _obra_interrompeu:
			_obra_interrompeu = true
			noticia.emit("o drone foi construir", "depois volta aos consertos")
		conserto_alvo = null
		conserto_maquina = null
	elif monta_maquina:
		alvo = _sobre_a_obra(maquina_obra)
		conserto_alvo = null
		conserto_maquina = null
	elif consertando:
		conserto_alvo = _proximo_conserto()
		conserto_maquina = _proxima_maquina() if conserto_alvo == null else null
		if conserto_alvo == null and conserto_maquina == null:
			_fim_dos_consertos("o drone consertou tudo", "%d de metal" % conserto_gasto)
		else:
			_obra_interrompeu = false
			alvo = _sobre_o_conserto(conserto_alvo) if conserto_alvo else _sobre_a_maquina(conserto_maquina)
	var para_o_pad := alvo == pad or alvo == acima
	# saindo do pad para trabalhar: sobe reto antes, para não atravessar o módulo
	if not para_o_pad and no_pad and _drone.global_position.y < acima.y - 0.2:
		alvo = Vector3(pad.x, acima.y, pad.z)
	var falta := alvo - _drone.global_position
	var passo := (Num.DRONE_POUSA if (alvo == pad or (no_pad and alvo.y > pad.y)) else Num.DRONE_VEL) * delta
	if falta.length() > passo:
		_drone.global_position += falta.normalized() * passo
	else:
		_drone.global_position = alvo
	pousado = alvo == pad and _drone.global_position.distance_to(pad) < 0.02
	var plano := Vector2(falta.x, falta.z)
	if plano.length() > 0.5:
		_drone.rotation.y = lerp_angle(_drone.rotation.y, atan2(falta.x, falta.z), minf(1.0, delta * 4.0))
	elif no_pad and para_o_pad:
		_drone.rotation.y = lerp_angle(_drone.rotation.y, PI, minf(1.0, delta * 3.0))
	_giro = move_toward(_giro, 0.0 if pousado else 1.0, delta * (0.6 if pousado else 2.5))
	if not pousado and not (alvo == pad and falta.length() < 0.6):
		_drone.position.y += sin(Time.get_ticks_msec() * 0.003) * 0.004
	var montando := obra != null and falta.length() < 1.0
	var soldando := obra == null and not monta_maquina and consertando and (conserto_alvo != null or conserto_maquina != null) and falta.length() < 1.0
	var montando_maquina := monta_maquina and falta.length() < 1.0
	for m in maquinas:
		m.construindo = montando_maquina and m == maquina_obra
	_feixe.visible = montando or soldando or montando_maquina
	if montando_maquina:
		_construir_maquina(maquina_obra, delta)
	if soldando:
		if conserto_alvo:
			_soldar(conserto_alvo, delta)
		else:
			_soldar_maquina(conserto_maquina, delta)
	if montando:
		obra.avancar(delta)
		var topo := obra.centro() + Vector3(0, 0.5, 0)
		var meio_feixe := (_drone.global_position + topo) * 0.5
		var comp := _drone.global_position.distance_to(topo)
		_feixe.global_transform = Transform3D(Basis(), meio_feixe)
		(_feixe.mesh as CylinderMesh).height = comp
		_faisca_t -= delta
		if _faisca_t <= 0.0:
			_faisca_t = 0.35
			EfeitosTiro.impacto_laser(self, topo + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6)), Color(0.4, 0.85, 1.0), 0.4)
		if obra.pronto:
			Som.toque3d(self, "obra_pronta", obra.centro(), -12.0, 10.0, 80.0)


## O drone em cima de um prédio ferido: devolve `DRONE_CONSERTA` de vida por segundo e paga o conserto aos poucos
## (o mesmo preço da §38.4). Sem metal, para.
func _soldar(p: Predio, delta: float) -> void:
	var q := minf(Num.DRONE_CONSERTA * delta, p.vida_max - p.vida)
	_conserto_resto += q * p.metal_por_vida()
	var paga := floori(_conserto_resto)
	if paga > 0:
		if not partida.gastar(paga):
			_fim_dos_consertos("o drone parou de consertar", "sem metal: faltam %d" % custo_conserto())
			return
		_conserto_resto -= paga
		conserto_gasto += paga
	p.vida = minf(p.vida_max, p.vida + q)
	sim.definir_vida_estrutura(p.estr_id, p.vida)
	p.atualizar_estrago()
	conserto_feito += q
	var topo := p.centro() + Vector3(0, p.topo() * 0.85, 0)
	var meio_feixe := (_drone.global_position + topo) * 0.5
	_feixe.global_transform = Transform3D(Basis(), meio_feixe)
	(_feixe.mesh as CylinderMesh).height = _drone.global_position.distance_to(topo)
	_faisca_t -= delta
	if _faisca_t <= 0.0:
		_faisca_t = 0.25
		var meia := Vector2(p.tam.x, p.tam.y) * Num.CELULA * 0.4
		EfeitosTiro.impacto(self, topo + Vector3(randf_range(-meia.x, meia.x) * 0.5, randf_range(-0.4, 0.3), randf_range(-meia.y, meia.y) * 0.5), 0.6)
		Som.toque3d(self, "solda", topo, -14.0, 6.0, 50.0)


## O drone monta a máquina comprada (doc §71): de lado da vaga, um pouco acima do topo dela, soldando a beira da
## obra (a altura que já apareceu), com o guindaste do hangar ajudando por cima.
func _sobre_a_obra(m: Pilotagem) -> Vector3:
	var a := m.andador
	return a.global_position + a.global_basis.x * 2.2 + Vector3(0, a.topo + 2.2, 0)


func _construir_maquina(m: Pilotagem, delta: float) -> void:
	var pronta := m.avancar_obra(delta)
	var a := m.andador
	var beira := a.global_position + Vector3(0, m.altura_obra(), 0)
	var ponto := beira + a.global_basis.x * 0.4
	_feixe.global_transform = Transform3D(Basis(), (_drone.global_position + ponto) * 0.5)
	(_feixe.mesh as CylinderMesh).height = _drone.global_position.distance_to(ponto)
	_faisca_t -= delta
	if _faisca_t <= 0.0:
		_faisca_t = 0.22
		EfeitosTiro.impacto(self, beira + Vector3(randf_range(-0.9, 0.9), 0.0, randf_range(-0.9, 0.9)), 0.6)
		Som.toque3d(self, "solda", beira, -13.0, 6.0, 50.0)
	if pronta:
		maquina_obra = null
		m.construindo = false
		Som.toque3d(self, "obra_pronta", a.global_position, -10.0, 10.0, 80.0)
		noticia.emit("o %s está pronto" % m.nome, "na vaga, ao lado do módulo: chegue perto e entre")


## O drone em cima de uma máquina ferida (ou da sucata, mais devagar e mais cara, doc §66).
func _soldar_maquina(m: Pilotagem, delta: float) -> void:
	var q := minf(Num.DRONE_CONSERTA * (Num.SUCATA_SOLDA if m.destruido else 1.0) * delta, m.vida_max - m.vida)
	_conserto_resto += q * m.preco_vida()
	var paga := floori(_conserto_resto)
	if paga > 0:
		if not partida.gastar(paga):
			_fim_dos_consertos("o drone parou de consertar", "sem metal: faltam %d" % custo_conserto())
			return
		_conserto_resto -= paga
		conserto_gasto += paga
	m.consertar(q)
	conserto_feito += q
	var topo := m.andador.casco.global_position + Vector3(0, 0.7, 0)
	var meio_feixe := (_drone.global_position + topo) * 0.5
	_feixe.global_transform = Transform3D(Basis(), meio_feixe)
	(_feixe.mesh as CylinderMesh).height = _drone.global_position.distance_to(topo)
	_faisca_t -= delta
	if _faisca_t <= 0.0:
		_faisca_t = 0.25
		EfeitosTiro.impacto(self, topo + Vector3(randf_range(-0.8, 0.8), randf_range(-0.4, 0.2), randf_range(-0.8, 0.8)), 0.6)
		Som.toque3d(self, "solda", topo, -14.0, 6.0, 50.0)


func _fim_dos_consertos(titulo: String, sub: String) -> void:
	consertando = false
	conserto_alvo = null
	conserto_maquina = null
	_conserto_resto = 0.0
	_obra_interrompeu = false
	noticia.emit(titulo, sub)


func _imprimir_coletores(delta: float) -> void:
	if fila_coletores <= 0:
		_coletor_t = 0.0
		return
	_coletor_t += delta
	if _coletor_t >= Num.COLETOR_OBRA:
		_coletor_t = 0.0
		fila_coletores -= 1
		_novo_coletor()
		noticia.emit("coletor %s pronto" % coletores[coletores.size() - 1].nome(), "")


# ---------------------------------------------------------------- peças

func _novo(tipo: String, c0: Vector2i, tam: Vector2i, pronto: bool) -> Predio:
	var p := Predio.new()
	add_child(p)
	p.global_position = meio(c0, tam)
	for j in range(c0.y, c0.y + tam.y):
		for i in range(c0.x, c0.x + tam.x):
			_ocupado[Vector2i(i, j)] = p
	predios.append(p)
	p.montar(tipo, c0, tam, self, pronto)
	_refazer_muros(c0, tam)
	if tipo == "posto":
		_astar.set_point_solid(c0 + Vector2i(3, 1), true)  # a tremonha: o coletor entra reto, de ré
	return p


## Um prédio já pronto, sem obra nem custo (a missão monta o posto assim, relatório §147). Null se o lugar está
## ocupado ou fora da grade.
func por_pronto(tipo: String, c0: Vector2i, tam: Vector2i) -> Predio:
	for j in range(c0.y, c0.y + tam.y):
		for i in range(c0.x, c0.x + tam.x):
			if not _astar.is_in_boundsv(Vector2i(i, j)) or _ocupado.has(Vector2i(i, j)):
				return null
	var p := _novo(tipo, c0, tam, true)
	_rede_suja = true
	return p


## Os muros em volta de um retângulo refazem o desenho (um vizinho chegou ou saiu: doc §32).
func _refazer_muros(c0: Vector2i, tam: Vector2i) -> void:
	for j in range(c0.y - 1, c0.y + tam.y + 1):
		for i in range(c0.x - 1, c0.x + tam.x + 1):
			var dentro := i >= c0.x and i < c0.x + tam.x and j >= c0.y and j < c0.y + tam.y
			var quina := (i < c0.x or i >= c0.x + tam.x) and (j < c0.y or j >= c0.y + tam.y)
			if dentro or quina:
				continue
			var v := predio_em(Vector2i(i, j))
			if v and v.tipo == "muro":
				v.refazer_muro()


## Tira o prédio da grade, do enxame e das listas (ele mesmo some depois).
func _tirar(p: Predio) -> void:
	for j in range(p.cel.y, p.cel.y + p.tam.y):
		for i in range(p.cel.x, p.cel.x + p.tam.x):
			if _ocupado.get(Vector2i(i, j)) == p:
				_ocupado.erase(Vector2i(i, j))
	_solido(p, false)
	_refazer_muros(p.cel, p.tam)
	if p.estr_id >= 0:
		sim.remover_estrutura(p.estr_id)
		_por_estr.erase(p.estr_id)
	predios.erase(p)
	obras.erase(p)
	if p.tipo == "extrator" and not p.jazida.is_empty():
		p.jazida["extrator"] = null
		(p.jazida["nucleo"] as Node3D).visible = true
	if p.tipo == "geotermico":
		for f in fissuras:
			if f["gerador"] == p:
				f["gerador"] = null
	if p.tipo == "posto":
		var c := p.cel + Vector2i(3, 1)
		if _astar.is_in_boundsv(c):
			_astar.set_point_solid(c, _chao_fechado.has(c) or _ocupado.has(c))
	_rede_suja = true


## Fecha para os coletores e para as obras o chão de um retângulo (as pedras e plantas grandes e os lagos do
## planeta, doc §30).
func fechar_chao(x0: float, z0: float, x1: float, z1: float) -> void:
	var a := cel(Vector3(minf(x0, x1), 0, minf(z0, z1)))
	var b := cel(Vector3(maxf(x0, x1), 0, maxf(z0, z1)))
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			var c := Vector2i(i, j)
			if _astar.is_in_boundsv(c):
				_astar.set_point_solid(c, true)
				_chao_fechado[c] = true


func _solido(p: Predio, sim_: bool) -> void:
	for j in range(p.cel.y, p.cel.y + p.tam.y):
		for i in range(p.cel.x, p.cel.x + p.tam.x):
			if _astar.is_in_boundsv(Vector2i(i, j)):
				_astar.set_point_solid(Vector2i(i, j), sim_ or _chao_fechado.has(Vector2i(i, j)))


func _novo_coletor() -> void:
	coletores_feitos += 1
	var c := Coletor.new()
	c.base = self
	c.numero = coletores_feitos
	c.name = "Coletor%d" % c.numero
	add_child(c)
	c.global_position = garagem_dentro()
	c.entregou.connect(func(m: int) -> void:
		partida.metal += m
		metal_entregue += m)
	c.entregou_bio.connect(receber_bio)
	c.morreu.connect(func(k: Coletor) -> void:
		noticia.emit("coletor %s pego" % k.nome(), "o sinal apagou " + _direcao(k.global_position)))
	coletores.append(c)


## Uma jazida (doc §32): um afloramento de rocha escura com veios de metal e cristais saindo, na célula de canto
## `cel` (2 × 2). O núcleo (o morro e os cristais do meio) some debaixo do extrator; a borda (as pedras em volta,
## com cristais menores) fica à mostra, com uma folga do lado do módulo, onde o coletor encosta. Quanto mais rica,
## maior; os cristais encolhem e os veios apagam conforme o metal sai (`ajustar_jazida`).
func _jazida(p: Vector3, estoque: int) -> void:
	var c0 := cel(p)
	var centro := meio(c0, Vector2i(2, 2))
	var v := Node3D.new()
	add_child(v)
	v.global_position = centro
	var rng := RandomNumberGenerator.new()
	rng.seed = c0.x * 1000 + c0.y
	var rica := clampf((estoque - 400.0) / 2600.0, 0.0, 1.35)  # as do anel de fora (doc §72) passam de 1
	var esc := 0.8 + 0.5 * rica
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/jogo/rocha_jazida.gdshader")
	mat.set_shader_parameter("poeira", Acabamento.poeira)
	mat.set_shader_parameter("ruido", Acabamento.ruido())
	var cor_rocha := Color(0.2, 0.19, 0.185).lerp(Acabamento.poeira.darkened(0.5), 0.35)
	var ruido := FastNoiseLite.new()
	ruido.seed = rng.randi()
	ruido.frequency = 1.0
	var cristais: Array[Node3D] = []
	# a borda: pedras em volta, menos do lado do módulo
	var para_modulo := 0.0
	if modulo:
		para_modulo = Vector2(modulo.centro().x - centro.x, modulo.centro().z - centro.z).angle()
	var borda := Node3D.new()
	v.add_child(borda)
	var sb := SurfaceTool.new()
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nb := 7 + int(rica * 4)
	var folga := deg_to_rad(55.0)
	for k in nb:
		var a := para_modulo + folga + (TAU - 2.0 * folga) * (k + rng.randf_range(0.15, 0.85)) / nb
		var r := rng.randf_range(2.0, 2.7) * (0.9 + 0.15 * rica)
		var pp := Vector3(cos(a) * r, 0.0, sin(a) * r)
		pp.y = altura(centro.x + pp.x, centro.z + pp.z) - centro.y
		var tam := rng.randf_range(0.4, 0.8) * esc
		var achata := rng.randf_range(0.6, 0.9)
		Acabamento.pedra(sb, pp, tam, achata, ruido, cor_rocha.darkened(rng.randf() * 0.2), Acabamento.poeira)
		if rng.randf() < 0.45 + 0.4 * rica:
			cristais.append(Acabamento.cristais(borda, pp + Vector3(0, tam * achata * 0.6, 0), rng, 2 + rng.randi() % 3, 0.32 * esc))
	sb.generate_normals()
	var mi_b := MeshInstance3D.new()
	mi_b.mesh = sb.commit()
	mi_b.material_override = mat
	borda.add_child(mi_b)
	# o núcleo: o morro do meio e os cristais grandes
	var nucleo := Node3D.new()
	v.add_child(nucleo)
	var sn := SurfaceTool.new()
	sn.begin(Mesh.PRIMITIVE_TRIANGLES)
	Acabamento.pedra(sn, Vector3(0, -0.1, 0), 1.4 * esc, 0.62, ruido, cor_rocha, Acabamento.poeira)
	for k in 3:
		var a := rng.randf() * TAU
		Acabamento.pedra(sn, Vector3(cos(a) * 0.95 * esc, 0.0, sin(a) * 0.95 * esc), rng.randf_range(0.5, 0.75) * esc, 0.8, ruido, cor_rocha.darkened(0.1), Acabamento.poeira)
	sn.generate_normals()
	var mi_n := MeshInstance3D.new()
	mi_n.mesh = sn.commit()
	mi_n.material_override = mat
	nucleo.add_child(mi_n)
	for k in 2 + int(rica * 3):
		var a := rng.randf() * TAU
		var pp := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.0, 0.8) * esc + Vector3(0, 0.55 * esc, 0)
		cristais.append(Acabamento.cristais(nucleo, pp, rng, 3 + rng.randi() % 4, 0.6 * esc))
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.4, 0.65, 1.0)
	luz.light_energy = 0.5 + 0.4 * rica
	luz.omni_range = 6.0 + 4.0 * rica
	luz.position.y = 1.2
	v.add_child(luz)
	jazidas.append({"pos": centro, "cel": c0, "estoque": estoque, "max": estoque, "teor": Num.teor(estoque), "extrator": null, "visual": v,
		"nucleo": nucleo, "cristais": cristais, "mat": mat, "luz": luz, "luz_max": luz.light_energy})


## A jazida mostra o que resta: os cristais encolhem, os veios e a luz apagam.
func ajustar_jazida(j: Dictionary) -> void:
	var f := clampf(float(j["estoque"]) / maxf(1.0, float(j["max"])), 0.0, 1.0)
	var e := lerpf(0.3, 1.0, sqrt(f))
	for c: Node3D in j["cristais"]:
		c.scale = Vector3.ONE * e
	(j["mat"] as ShaderMaterial).set_shader_parameter("veios", f)
	(j["luz"] as OmniLight3D).light_energy = float(j["luz_max"]) * f


## Uma fissura: uma rachadura escura no chão, acesa por dentro, soltando vapor. O gerador geotérmico vai em cima
## (2 × 2 células, com o canto em `cel`).
func _fissura(p: Vector3) -> void:
	var c0 := cel(p)
	var centro := meio(c0, Vector2i(2, 2))
	var v := Node3D.new()
	add_child(v)
	v.global_position = centro
	var brasa := StandardMaterial3D.new()
	brasa.albedo_color = Color(0.1, 0.04, 0.02)
	brasa.emission_enabled = true
	brasa.emission = Color(1.0, 0.42, 0.1)
	brasa.emission_energy_multiplier = 2.2
	var borda := StandardMaterial3D.new()
	borda.albedo_color = Color(0.09, 0.08, 0.075)
	borda.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = c0.x * 7919 + c0.y
	var ang := rng.randf() * PI
	for k in 5:
		var t := (k - 2) * 1.3
		var seg := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.25 + rng.randf() * 0.2, 0.08, 1.6 + rng.randf())
		seg.mesh = b
		seg.material_override = brasa
		seg.position = Vector3(sin(ang) * t + rng.randf_range(-0.2, 0.2), 0.03, cos(ang) * t)
		seg.rotation.y = ang + rng.randf_range(-0.35, 0.35)
		v.add_child(seg)
		var lab := MeshInstance3D.new()
		var bl := BoxMesh.new()
		bl.size = Vector3(0.9, 0.18, b.size.z * 1.05)
		lab.mesh = bl
		lab.material_override = borda
		lab.position = seg.position + Vector3(0, -0.04, 0)
		lab.rotation.y = seg.rotation.y
		v.add_child(lab)
	v.add_child(Base.vapor(24, Vector3(1.5, 0.1, 1.5), 0.13))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.5, 0.2)
	luz.light_energy = 0.8
	luz.omni_range = 6.0
	luz.position.y = 0.6
	v.add_child(luz)
	fissuras.append({"pos": centro, "cel": c0, "gerador": null, "visual": v})


## Uma coluna de vapor (a fissura, o geotérmico, a Forja).
static func vapor(quantos: int, caixa: Vector3, alfa: float, cor := Color(0.85, 0.82, 0.78)) -> CPUParticles3D:
	var vp := CPUParticles3D.new()
	vp.amount = quantos
	vp.lifetime = 3.0
	vp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	vp.emission_box_extents = caixa
	vp.direction = Vector3.UP
	vp.spread = 12.0
	vp.initial_velocity_min = 1.2
	vp.initial_velocity_max = 2.2
	vp.gravity = Vector3(0.3, 0.2, 0)
	vp.scale_amount_min = 0.8
	vp.scale_amount_max = 1.8
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.4))
	curva.add_point(Vector2(1, 1.6))
	vp.scale_amount_curve = curva
	# cartões de fumaça girados ao acaso (doc §111, a H7): antes eram esferas, que de perto viravam cachos de bolas
	vp.angle_min = 0.0
	vp.angle_max = 360.0
	vp.angular_velocity_min = -25.0
	vp.angular_velocity_max = 25.0
	vp.mesh = cartao_fumaca(cor, alfa, 1.4)
	var sumir := Gradient.new()
	sumir.set_color(0, Color(1, 1, 1, 1))
	sumir.set_color(1, Color(1, 1, 1, 0))
	vp.color_ramp = sumir
	return vp


## Um cartão de fumaça (doc §111, a H7): a imagem macia da Kenney num quadro que encara a câmera, com a luz da cena
## (doc §34: sem ela o vapor brilhava sozinho e, visto de cima contra o chão escuro do planeta de chuva, virava um
## foco de luz). A borda da imagem é transparente: o alfa sobe um pouco para o cartão cobrir como a esfera cobria.
static func cartao_fumaca(cor: Color, alfa: float, tam: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	var mv := StandardMaterial3D.new()
	mv.albedo_texture = load("res://assets/fx/kenney/smoke_07.png")
	mv.albedo_color = Color(cor.r, cor.g, cor.b, minf(1.0, alfa * 1.7))
	mv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mv.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mv.roughness = 1.0
	mv.vertex_color_use_as_albedo = true
	mv.cull_mode = BaseMaterial3D.CULL_DISABLED
	mv.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mv.billboard_keep_scale = true
	q.material = mv
	return q


## O drone construtor (doc §32): o corpo branco chanfrado com a faixa laranja, quatro braços com os motores e as
## hélices girando, o olho embaixo com a luz azul, e o feixe com que ele monta.
var _helices: Array[Node3D] = []

func _montar_drone() -> void:
	_drone = Node3D.new()
	_drone.name = "DroneConstrutor"
	add_child(_drone)
	_drone.global_position = modulo.pouso() + Vector3(0, 0.25, 0)
	_drone.rotation.y = PI
	pousado = true
	_giro = 0.0
	var corpo := Acabamento.chapa(Color(0.85, 0.86, 0.88), 0.5, 0.35, 0.0, 0.0, 0.0)
	var escuro := Acabamento.chapa(Color(0.16, 0.16, 0.17), 0.6, 0.45, 0.0, 0.0, 0.0)
	var pa := StandardMaterial3D.new()
	pa.albedo_color = Color(0.1, 0.1, 0.11, 0.55)
	pa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pa.cull_mode = BaseMaterial3D.CULL_DISABLED
	var peca := func(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = malha
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		pai.add_child(mi)
		return mi
	peca.call(Acabamento.caixa(Vector3(0.62, 0.22, 0.75), 0.07), corpo, Vector3.ZERO, _drone)
	peca.call(Acabamento.caixa(Vector3(0.64, 0.05, 0.77), 0.01), Acabamento.luz(Acabamento.LARANJA, 0.4, Acabamento.LARANJA), Vector3(0, 0.02, 0), _drone)
	peca.call(Acabamento.caixa(Vector3(0.3, 0.12, 0.3), 0.04), escuro, Vector3(0, -0.15, 0.05), _drone)
	peca.call(Acabamento.cilindro(0.06, 0.06, 0.04, 10), Acabamento.luz(Color(0.4, 0.85, 1.0), 2.5), Vector3(0, -0.22, 0.1), _drone)
	_helices.clear()
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var ponta := Vector3(s.x * 0.62, 0.06, s.y * 0.62)
		var braco := peca.call(Acabamento.caixa(Vector3(0.07, 0.05, 0.6), 0.01), escuro, ponta * 0.55, _drone) as MeshInstance3D
		braco.rotation.y = atan2(s.x, s.y)
		peca.call(Acabamento.cilindro(0.06, 0.07, 0.12, 10), escuro, ponta, _drone)
		var helice := Node3D.new()
		helice.position = ponta + Vector3(0, 0.08, 0)
		_drone.add_child(helice)
		peca.call(Acabamento.caixa(Vector3(0.56, 0.01, 0.06), 0.004), pa, Vector3.ZERO, helice)
		peca.call(Acabamento.caixa(Vector3(0.06, 0.01, 0.56), 0.004), pa, Vector3.ZERO, helice)
		_helices.append(helice)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.4, 0.85, 1.0)
	luz.omni_range = 5.0
	luz.position.y = -0.3
	_drone.add_child(luz)
	_feixe = MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.06
	fm.bottom_radius = 0.18
	fm.height = 6.0
	fm.radial_segments = 8
	_feixe.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.4, 0.85, 1.0, 0.4)
	fmat.emission_enabled = true
	fmat.emission = Color(0.4, 0.85, 1.0)
	fmat.emission_energy_multiplier = 2.0
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_feixe.material_override = fmat
	_feixe.top_level = true
	_feixe.visible = false
	add_child(_feixe)


# ---------------------------------------------------------------- a volta depois da derrota

## O que está de pé agora (o começo de cada calma guarda isto).
func retrato() -> Dictionary:
	var lista := []
	for p in predios:
		if p == modulo or p.caido or not p.pronto:
			continue
		lista.append([p.tipo, p.cel.x, p.cel.y, p.tam.x, p.tam.y, p.vida, p.deposito, p.fila.duplicate(), p.fila_t])
	var jz := []
	for j in jazidas:
		jz.append(int(j["estoque"]))
	return {"predios": lista, "modulo": modulo.vida, "coletores": coletores_vivos(), "jazidas": jz, "feitos": coletores_feitos,
		"tanque": tanque_bio}


## O metal das obras pela metade (pago ao pôr): o save do meio da calma o devolve, porque o retrato só leva os
## prédios prontos (doc §89).
func custo_obras() -> int:
	var n := 0
	for p in predios:
		if p != modulo and not p.caido and not p.pronto:
			n += int(Num.PREDIOS[p.tipo]["custo"])
	return n


## Desfaz tudo e remonta a base como no retrato, já pronta.
func restaurar(r: Dictionary) -> void:
	for p in predios.duplicate():
		if p != modulo:
			_tirar(p)
			p.desmontar()
	obras.clear()
	consertando = false
	conserto_alvo = null
	conserto_maquina = null
	_conserto_resto = 0.0
	if not is_instance_valid(modulo) or modulo.caido:
		if is_instance_valid(modulo):
			_tirar(modulo)
			modulo.queue_free()
		modulo = _novo("modulo", cel(Vector3(-4, 0, -4)), Vector2i(4, 4), true)
	for c in coletores:
		if is_instance_valid(c):
			c.queue_free()
	coletores.clear()
	fila_coletores = 0
	var jz: Array = r["jazidas"]
	for k in mini(jazidas.size(), jz.size()):
		jazidas[k]["estoque"] = int(jz[k])
		ajustar_jazida(jazidas[k])
	for d: Array in r["predios"]:
		var p := _novo(String(d[0]), Vector2i(int(d[1]), int(d[2])), Vector2i(int(d[3]), int(d[4])), true)
		p.deposito = float(d[6])
		if d.size() > 8:
			p.fila.assign(d[7])
			p.fila_t = float(d[8])
		sim.definir_vida_estrutura(p.estr_id, float(d[5]))
	sim.definir_vida_estrutura(modulo.estr_id, float(r["modulo"]))
	modulo.vida = float(r["modulo"])
	modulo.apanhou = INF
	modulo.atualizar_estrago()
	coletores_feitos = int(r["feitos"]) - int(r["coletores"])
	for k in int(r["coletores"]):
		_novo_coletor()
	tanque_bio = float(r.get("tanque", 0.0))
	_rede_suja = true
