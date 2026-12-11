class_name Base
extends Node3D
## A base (doc §8): a grade de 2 m (a mesma do enxame), os prédios, as jazidas de metal, as fissuras, o drone
## construtor, os coletores e o caminho deles. Cada prédio pronto vira uma estrutura no enxame (C++), que a morde;
## o que cai some daqui.
##
## A rede de energia (doc §10, Etapa 2): o módulo cobre 44 m e cada poste 20 m, encadeados a partir do módulo.
## Fora do muro e do portão, todo prédio precisa estar na rede. O que os prédios ligados rendem sobre o que gastam
## é o `fator_rede`: abaixo de 1 tudo anda mais devagar, e abaixo de `Num.ENERGIA_PARA` para.
##
## Na sonda a base é só o módulo, com os coletores e o drone pousado nas costas dele: construir, o drone
## consertando, imprimir coletores e raspar sucata saíram na limpeza do relatório §162. Os tipos de prédio, a rede
## e os muros ficam por ora (`Predio`).

signal noticia(titulo: String, sub: String)
signal modulo_caiu

## A grade da base e a do enxame: 1 km em volta do módulo. O Terrain3D vai além, até a serra (doc §37), mas lá o
## enxame não entra e não se constrói (`Num.TERRITORIO`).
const LADO := 1440.0  # cobre o território (`Num.TERRITORIO`) com folga (era 1024: relatório §194)
const ORIGEM := -720.0  # o canto da grade (o mesmo do enxame)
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

var sim: Object
var partida: Partida
var funcao_altura := Callable()
var modulo: Predio
var nave: BaseNave  # a base A3 (VISUAL-BASE §9): a nave e os prédios impressos, no lugar do desenho do módulo
var predios: Array[Predio] = []
var coletores: Array[Coletor] = []
var jazidas: Array[Dictionary] = []
var coletores_feitos := 0
var metal_entregue := 0  # testes
var bio_entregue := 0  # testes
var caidos := 0  # testes
var fissuras: Array[Dictionary] = []
var energia_prod := 0
var energia_cons := 0
var fator_rede := 1.0
var tanque_bio := 0.0  # carcaças trazidas, esperando o digestor
var campos: Array[Dictionary] = []  # onde há carcaças juntas: {pos, n}

var _ocupado := {}  # Vector2i -> Predio
var _por_estr := {}  # id no enxame -> Predio
var _astar := AStarGrid2D.new()
var _chao_fechado := {}  # Vector2i -> true: o chão que o planeta fechou (pedra grande, lago)
var _drone: Node3D
var _rede_t := 0.0
var _rede_suja := true
var _nos_vivos: Array = []  # [centro, raio] dos nós da rede prontos (o módulo e os postes ligados)
var _nos_plano: Array = []  # os mesmos, contando os postes em obra (para pôr prédio adiante)
var _campos_t := 0.0
var _cabos: MeshInstance3D  # os cabos da rede (doc §32)
var _cabos_chave := ""
var _bio_resto := 0.0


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
	sim.definir_alvos(PackedVector3Array([modulo.centro()]))
	for j in JAZIDAS + mundo.jazidas_longe:  # o anel de fora é sorteado pelo planeta (doc §72)
		_jazida(Vector3(j[0], 0, j[1]), int(j[2]))
	for f in FISSURAS + mundo.fissuras_longe:
		_fissura(Vector3(f[0], 0, f[1]))
	_montar_drone()
	for k in Num.COLETORES_INICIO:
		_novo_coletor()
	# a base A3: o módulo segue (o meio, o alvo), mas quem aparece é a nave; o drone construtor saiu (os da obra são
	# da nave)
	modulo._visual.visible = false
	modulo._corpo.collision_layer = 0
	_drone.visible = false
	nave = BaseNave.new()
	add_child(nave)
	nave.montar(self)


# ---------------------------------------------------------------- consultas

func extratores() -> Array[Predio]:
	var r: Array[Predio] = []
	for p in predios:
		if p.tipo == "extrator" and p.pronto and not p.caido:
			r.append(p)
	return r


func coletores_fora() -> Array[Coletor]:
	var r: Array[Coletor] = []
	for c in coletores:
		if is_instance_valid(c) and c.fora():
			r.append(c)
	return r


## Os coletores podem sair agora? Na calma, sim; na horda e no fim, não.
func pode_sair() -> bool:
	return partida == null or partida.fase == Partida.Fase.CALMA


## A vaga do andador, o corpo da sonda (doc §50): a sudeste da porta do módulo, de frente para o leste. O chão da
## vaga fica fechado para as obras e os coletores (`montar`).
func vaga_andador() -> Transform3D:
	if nave:
		return nave.vaga()
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), _no_modulo(Vector3(7.5, 0, 8.5)))


## De onde saem (e para onde voltam) os drones da base: o hangar pronto, ou o alto da nave.
func saida_drones() -> Vector3:
	if nave:
		return nave.saida_drones()
	return modulo.centro() + Vector3(0, 7.0, 0)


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


## Os postos avançados de pé (prontos ou em obra).
func postos() -> Array[Predio]:
	var r: Array[Predio] = []
	for p in predios:
		if p.tipo == "posto" and not p.caido:
			r.append(p)
	return r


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


func predio_em(c: Vector2i) -> Predio:
	var p: Predio = _ocupado.get(c)
	return p if p and is_instance_valid(p) else null


func prontos(tipo: String) -> Array[Predio]:
	var r: Array[Predio] = []
	for p in predios:
		if p.tipo == tipo and p.pronto and not p.caido:
			r.append(p)
	return r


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


# ---------------------------------------------------------------- o prédio pronto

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
	_pousar_drone(delta)
	_modelo_drone.girar(delta, 40.0 * _giro)
	_rede_t -= delta
	if _rede_suja or _rede_t <= 0.0:
		_rede()
	_campos_t -= delta
	if _campos_t <= 0.0:
		_campos_t = 3.0
		_achar_campos()
	# os portões abrem para os coletores (o enxame não passa por eles de jeito nenhum)
	var aberto := (partida.fase == Partida.Fase.CALMA) or not coletores_fora().is_empty()
	for p in predios:
		if p.tipo == "portao":
			p.aberto = aberto


func _ao_cair(p: Predio) -> void:
	_por_estr.erase(p.estr_id)
	caidos += 1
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


## A rede: liga os nós a partir do módulo, mede o que rende e o que gasta e dá a cada prédio o fator dele.
func _rede() -> void:
	_rede_suja = false
	_rede_t = 0.25
	_nos_vivos = _ligar(true)
	_nos_plano = _ligar(false)
	var prod := 0
	var cons := 0
	for p in predios:
		if not is_instance_valid(p) or p.caido:
			continue
		var d: Dictionary = Num.PREDIOS[p.tipo]
		p.na_rede = Num.SEM_REDE.has(p.tipo) or _cobre(_nos_vivos, p.centro())
		if not p.pronto or not p.na_rede:
			continue
		var e := RegraPlaneta.energia(p.tipo, int(d.get("energia", 0)))
		if e > 0:
			prod += e
		elif e < 0:
			cons -= e
	energia_prod = prod
	energia_cons = cons
	var f := 1.0 if cons == 0 else minf(1.0, float(prod) / cons)
	if f < Num.ENERGIA_PARA:
		f = 0.0
	fator_rede = f
	_ligar_cabos()
	for p in predios:
		if not is_instance_valid(p) or p.caido:
			continue
		var e := int(Num.PREDIOS[p.tipo].get("energia", 0))
		p.fator = 0.0 if not p.na_rede else (f if e < 0 else 1.0)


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


## O drone construtor: sem obra nem conserto na sonda, pousa na plataforma nas costas do módulo e desliga as
## hélices (doc §53).
var pousado := false
var _giro := 1.0  # as hélices: 1 girando, 0 paradas

func _pousar_drone(delta: float) -> void:
	var pad := modulo.pouso() + Vector3(0, 0.25, 0)
	var acima := pad + Vector3(0, Num.DRONE_SOBE, 0)
	var no_pad := Vector2(_drone.global_position.x - pad.x, _drone.global_position.z - pad.z).length() < 0.3
	var alvo := pad if no_pad else acima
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
	elif no_pad:
		_drone.rotation.y = lerp_angle(_drone.rotation.y, PI, minf(1.0, delta * 3.0))
	_giro = move_toward(_giro, 0.0 if pousado else 1.0, delta * (0.6 if pousado else 2.5))
	if not pousado and not (alvo == pad and falta.length() < 0.6):
		_drone.position.y += sin(Time.get_ticks_msec() * 0.003) * 0.004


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


## Tira o prédio só do enxame: ele segue sólido na grade, mas nenhum inseto o mira (o módulo na sonda).
func tirar_do_enxame(p: Predio) -> void:
	if p.estr_id >= 0:
		sim.remover_estrutura(p.estr_id)
		_por_estr.erase(p.estr_id)
		p.estr_id = -1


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
## (2 × 2 células, com o canto em `cel`). Com o modelo, a fenda em alta (`_fenda`); sem ele, as caixas de antes.
func _fissura(p: Vector3) -> void:
	var c0 := cel(p)
	if ResourceLoader.exists(FENDA_GLB):
		var fv := _fenda(p)
		fissuras.append({"pos": Vector3(p.x, TerrenoTeste.mundo().altura(p.x, p.z), p.z), "cel": c0, "gerador": null,
			"visual": fv})
		return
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


## A fenda em alta (relatório §251, tools/fissura_alta.py, o caminho A que ele escolheu): o modelo do Blender girado
## pelo ângulo da fissura (`Mundo.fenda_ang`) e deitado no relevo sem a vala (que o `Mundo` cava e o modelo já traz);
## em cima da boca o Terrain3D está furado (`Mundo.fenda_furo`), e o chão sólido de lá é o do modelo (a tampa e o
## degelo, na `Colisao`). A brasa lá no fundo pulsa (o `ninho_brasa.gdshader`, aceso), duas luzes acendem as paredes
## por dentro e o vapor sai pela boca toda.
const FENDA_GLB := "res://assets/fissura/fenda.glb"
const FENDA_BRILHO := 0.7  # (o `brilho` do ninho_brasa: 0,12 é a brasa do ninho dormindo, 1 a horda saindo)
const FENDA_LONGE := 320.0  # m: de onde o modelo some
var _fenda_cena: PackedScene
var _fenda_brasa: ShaderMaterial

func _fenda(p: Vector3) -> Node3D:
	if _fenda_cena == null:
		_fenda_cena = load(FENDA_GLB)
		_fenda_brasa = ShaderMaterial.new()
		_fenda_brasa.shader = load("res://scripts/jogo/ninho_brasa.gdshader")
		_fenda_brasa.set_shader_parameter("brilho", FENDA_BRILHO)
		_fenda_brasa.set_shader_parameter("brilho_cor", Color(1.0, 0.4, 0.12))
	var mundo := TerrenoTeste.mundo()
	var ang := mundo.fenda_ang(p.x, p.z)
	var raiz := Node3D.new()
	raiz.name = "Fenda"
	add_child(raiz)
	raiz.global_position = Vector3(p.x, 0.0, p.z)
	var cena := _fenda_cena.instantiate() as Node3D
	cena.name = "Modelo"
	cena.rotation.y = ang
	raiz.add_child(cena)
	LugaresVisual._vestir_bioma(cena)
	var col: MeshInstance3D = null
	var saias := {}  # (o pé das peles da fenda no cascalho do chão: um material de cada, por fenda)
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var nome := String(mi.name)
		if nome.begins_with("Colisao"):
			col = mi
			continue
		mi.visibility_range_end = FENDA_LONGE
		if not (nome.begins_with("Paredes") or nome.begins_with("Lajes")):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # (o chão, as poças, os riscos, a brasa)
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m != null and m.resource_name.begins_with("luz_"):
				mi.set_surface_override_material(s, _fenda_brasa)
			elif m != null and m.resource_name in ["alto_degelo", "alto_fenda"]:
				var antes := mi.get_surface_override_material(s)
				if not saias.has(antes):
					saias[antes] = _fenda_saia(antes, p, m.resource_name == "alto_degelo")
				mi.set_surface_override_material(s, saias[antes])
	var chao := func(x: float, z: float) -> float: return mundo.altura(x, z) - mundo.fenda(x, z)
	LugaresVisual.deitar(raiz, chao, true)
	if col:
		var xf := Solido._relativo(col, raiz)
		var faces := col.mesh.get_faces()
		for i in faces.size():  # (o `deitar` já deitou a `Colisao` com o resto)
			faces[i] = xf * faces[i]
		var forma := ConcavePolygonShape3D.new()
		forma.set_faces(faces)
		var corpo := StaticBody3D.new()
		corpo.name = "Corpo"
		corpo.collision_layer = 1
		corpo.collision_mask = 0
		raiz.add_child(corpo)
		var cs := CollisionShape3D.new()
		cs.shape = forma
		corpo.add_child(cs)
		col.get_parent().remove_child(col)
		col.queue_free()
	# o vapor e as luzes, no espaço da fenda (x ao longo da boca), na altura do chão do meio
	var dentro := Node3D.new()
	dentro.name = "Boca"
	raiz.add_child(dentro)
	dentro.position.y = float(chao.call(p.x, p.z))
	dentro.rotation.y = ang
	var vp := Base.vapor(40, Vector3(6.0, 0.1, 0.35), 0.13)
	vp.position = Vector3(0.25, -0.5, 0.0)
	vp.visibility_range_end = 220.0
	dentro.add_child(vp)
	for x: float in [-2.6, 3.0]:
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.48, 0.18)
		luz.light_energy = 1.6
		luz.omni_range = 5.5
		luz.omni_attenuation = 1.4
		luz.position = Vector3(x, -1.4, 0.0)
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 90.0
		luz.distance_fade_length = 30.0
		dentro.add_child(luz)
	return raiz


## A saia do degelo (e a beira de pedra da boca) vai sumindo no chão do Terrain3D, que em volta da fenda é o cascalho
## do bioma escurecido (`Mundo.fenda_degelo`): o pé da pele vira a mesma textura, na mesma escala e na cor média dela
## vezes o mapa de cor.
func _fenda_saia(base_mat: Material, p: Vector3, saia: bool) -> Material:
	var mundo := TerrenoTeste.mundo()
	if not (base_mat is ShaderMaterial and ChaoAlto.D.has(mundo.bioma)):
		return base_mat
	var camada: Array = ChaoAlto.D[mundo.bioma][3 if mundo.bioma == "floresta" else 2]
	var alb := "res://assets/chao/%s/%s_albedo.webp" % [mundo.bioma, camada[0]]
	var nor := "res://assets/chao/%s/%s_normal.webp" % [mundo.bioma, camada[0]]
	if not (ResourceLoader.exists(alb) and ResourceLoader.exists(nor)):
		return base_mat
	var media := _media_textura(alb)  # (linear: o shader lê a textura como cor)
	var lum := maxf(0.02, media.r * 0.2126 + media.g * 0.7152 + media.b * 0.0722)
	# a cor do mapa onde a saia acaba (a uns 3 m da linha, de lado): o `Mundo.cor` já escurecido
	var q := p + Vector3(0.0, 0.0, 3.2).rotated(Vector3.UP, mundo.fenda_ang(p.x, p.z))
	var cm := mundo.cor(q.x, q.z, mundo.altura(q.x, q.z), 1.0)
	var m := (base_mat as ShaderMaterial).duplicate() as ShaderMaterial
	if saia:
		# (trocar o shader de um material zera os valores: copiados de volta, um por um)
		m = ShaderMaterial.new()
		m.shader = load("res://scripts/jogo/fenda_saia.gdshader")
		var antes := base_mat as ShaderMaterial
		for u: Dictionary in antes.shader.get_shader_uniform_list():
			m.set_shader_parameter(u["name"], antes.get_shader_parameter(u["name"]))
	m.set_shader_parameter("tex_pe", load(alb))
	m.set_shader_parameter("tex_pe_n", load(nor))
	m.set_shader_parameter("escala_pe", float(camada[2]))
	m.set_shader_parameter("media_pe", lum)
	m.set_shader_parameter("contraste_pe", 1.0)
	m.set_shader_parameter("aspero_pe", 0.95)
	# fosca como o chão: lisa (a pele do degelo é molhada), ela espelhava o céu claro de lado e saía branca
	m.set_shader_parameter("aspero_escala", 1.6 if saia else 1.25)
	# (o mapa de cor do Terrain3D vezes a textura, em linear; 0,96: as manchas do Terrain3D. Assim a saia sai um
	# pouco mais escura que o chão em volta: a auréola da fenda quente, o chão molhado ou queimado. Como número, sem
	# passar de sRGB, ou a meio caminho, ela virava um tapete cinza claro no deserto e no alagado)
	var cl := cm.srgb_to_linear()
	var chao := Color(media.r * cl.r, media.g * cl.g, media.b * cl.b) * 0.96
	m.set_shader_parameter("cor_pe", chao.linear_to_srgb())
	if not saia:
		# a pedra da beira e das paredes puxada para o tom do chão do planeta (no escuro da floresta e do alagado ela
		# saía clara como gesso); o enxofre fica
		for k: String in ["cor_a", "cor_b"]:
			var c0 := (base_mat as ShaderMaterial).get_shader_parameter(k) as Color
			m.set_shader_parameter(k, c0.srgb_to_linear().lerp(chao * (1.6 if k == "cor_a" else 1.15), 0.55).linear_to_srgb())
	if saia:
		# a saia toda no tom do chão (o cascalho molhado, a lama, as pedrinhas: só o desenho das fotos muda), e a
		# borda que some em manchas
		m.set_shader_parameter("cor_a", (chao * 0.85).linear_to_srgb())
		m.set_shader_parameter("cor_b", (chao * 0.62).linear_to_srgb())
		m.set_shader_parameter("cor_c", (chao * 1.05).linear_to_srgb())
		print("FENDA: a saia no chão de %s: a textura %s (média %s), o mapa de cor %s, o pé %s" % [mundo.bioma,
			camada[0], media, cm, chao.linear_to_srgb()])
	return m


static var _medias := {}

## A cor média de uma textura, em linear (guardada): a imagem reduzida a 16 × 16.
static func _media_textura(caminho: String) -> Color:
	if _medias.has(caminho):
		return _medias[caminho]
	var img := (load(caminho) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(16, 16, Image.INTERPOLATE_BILINEAR)
	var c := Color(0, 0, 0)
	for j in 16:
		for i in 16:
			var px := img.get_pixel(i, j).srgb_to_linear()
			c += Color(px.r, px.g, px.b) / 256.0
	_medias[caminho] = c
	return c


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


## O drone construtor (doc §32): o drone padrão com a solda (docs/VISUAL-SONDA.md §11.3), o mesmo do conserto da
## sonda; o modelo olha para -Z e este drone anda para +Z, por isso vai virado, e mais alto, para o bico encostar na
## plataforma.
var _modelo_drone: DronePadrao

func _montar_drone() -> void:
	_drone = Node3D.new()
	_drone.name = "DroneConstrutor"
	add_child(_drone)
	_drone.global_position = modulo.pouso() + Vector3(0, 0.25, 0)
	_drone.rotation.y = PI
	pousado = true
	_giro = 0.0
	var virado := Node3D.new()
	virado.rotation.y = PI
	virado.position.y = 0.12
	_drone.add_child(virado)
	_modelo_drone = DronePadrao.montar(virado, DronePadrao.SOLDA, 1.0)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.4, 0.85, 1.0)
	luz.omni_range = 5.0
	luz.position.y = -0.3
	_drone.add_child(luz)
