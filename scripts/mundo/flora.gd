class_name Flora
extends Node3D
## As plantas e as pedras de cada bioma (doc §30), feitas por código e espalhadas com MultiMesh:
## - deserto: agulhas e arcos de rocha em faixas, costelas de bichos gigantes, bulbos espinhosos, pedras e seixos;
## - floresta: árvores-tubo com a boca acesa, fungos de chapéu aceso por baixo, bulbos que brilham, folhas;
## - alagado: árvores de raiz em arco, juncos, vitórias-régias com flor acesa, pedras molhadas;
## - gelo: tufos de cristal acesos por dentro, agulhas de gelo, pedras com neve, lascas.
## As grandes têm colisão (camada 2, a das árvores do Fagulha) e fecham o chão para o enxame e para a grade da
## base; as pequenas são só desenho. Nada nasce na clareira da base nem perto das jazidas, fissuras e lugares.

const LIVRE_BASE := 58.0  # raio sem nada em volta do módulo
const LIVRE_PONTO := 9.0  # em volta de cada jazida, fissura e lugar
const LIVRE_NINHO := 17.0  # em volta de cada ninho (doc §37)
## As quantidades abaixo são as do mapa de 512 m e crescem com a área até o pé da serra, para a densidade ficar a
## mesma: 2,2 vezes no mapa de 1 km (doc §31; as miúdas, com `longe`, 3,3) e mais 4,6 vezes no de 2 km (doc §37).
const ESCALA := 2.2 * (Mundo.SERRA_R * Mundo.SERRA_R) / (400.0 * 400.0)
const ESCALA_MIUDAS := 3.3 * (Mundo.SERRA_R * Mundo.SERRA_R) / (400.0 * 400.0)
const BLOCO := 128.0  # as cópias vão em blocos deste lado (as miúdas, na metade), para a câmera cortar o que não vê

var mundo: Mundo
var instancias := 0  # testes e medidas
var so_desenho := false  # na descida: sem colisão e sem fechar o chão
## Na descida (doc §87): monta aos poucos, uns ms por quadro (`ORCAMENTO`), em vez de travar um quadro inteiro (no
## alagado, 1,25 s no PC, no meio do clarão). `pronta` avisa o fim.
var aos_poucos := false
signal pronta
var feita := false
const ORCAMENTO := 4000  # µs por quadro
var _quadro_t0 := 0
var _rng := RandomNumberGenerator.new()
var _pontos: Array[Vector2] = []
var _colisao: StaticBody3D
var _sim: Object
var _base: Object
var _mats := {}
## O sorteio da descida, guardado para o jogo (doc §87): a descida monta a mesma flora (só o desenho) com a mesma
## semente, e o jogo, logo depois, repetia o sorteio todo debaixo da cortina (0,4 s no Mac, mais no PC). Uma entrada
## por chamada de `_espalhar`, na ordem: as cópias, as colunas de colisão e o estado do sorteio no fim dela.
static var _sorteio_guardado := {}
var _chave := ""
## Onde ficou cada peça, pelo nome do `_espalhar` (relatório §310: a fauna sobe nas árvores, pousa nas pedras e se
## esconde nos cristais): o nome -> as transformadas das cópias, e o nome -> a caixa da malha (no espaço dela).
var pecas := {}
var caixas := {}
var _chamada := 0


func montar(m: Mundo, sim: Object, base: Object = null) -> void:
	mundo = m
	_sim = sim
	_base = base
	_quadro_t0 = Time.get_ticks_usec()
	_rng.seed = m.semente * 7 + 3
	_pontos = m.pontos()
	_chave = "%d/%s" % [m.semente, m.bioma]
	_chamada = 0
	if so_desenho:
		_sorteio_guardado = {_chave: []}
	_colisao = StaticBody3D.new()
	_colisao.name = "Colisao"
	_colisao.collision_layer = 2
	_colisao.collision_mask = 0
	match m.bioma:
		"deserto":
			await _deserto()
		"floresta":
			await _floresta()
		"alagado":
			await _alagado()
		"gelo":
			await _gelo()
	# o corpo entra na cena só com as colunas todas (doc §87): entrando antes, o Jolt refazia o corpo a cada coluna
	# nova, e as 3.700 da floresta levavam 0,9 s no Mac e quase 2 s no PC
	add_child(_colisao)
	if not so_desenho:
		_sorteio_guardado.erase(_chave)  # um jogo só usa
	feita = true
	pronta.emit()


## Aos poucos: passou do orçamento deste quadro, espera o próximo.
func _folego() -> void:
	if aos_poucos and Time.get_ticks_usec() - _quadro_t0 > ORCAMENTO:
		await get_tree().process_frame
		_quadro_t0 = Time.get_ticks_usec()


# ---------------------------------------------------------------- os biomas

func _deserto() -> void:
	var faixas := [mundo.cor_plano.darkened(0.15), mundo.cor_mancha, mundo.cor_encosta.lightened(0.15), mundo.cor_alto]
	for k in 3:
		await _espalhar(_agulha_rocha(faixas, k), 14, {"nome": "agulha%d" % k, "raio_min": 90.0, "esc": Vector2(0.7, 1.4), "afunda": 0.6, "colide": 1.6})
	await _espalhar(_arco(faixas), 4, {"nome": "arco", "raio_min": 110.0, "esc": Vector2(0.8, 1.2), "afunda": 1.2, "arco": true})
	var osso := Color(0.86, 0.8, 0.68)
	await _espalhar(_costelas(osso), 6, {"nome": "costelas", "raio_min": 95.0, "esc": Vector2(0.8, 1.3), "afunda": 0.8, "colide": 2.5})
	for k in 3:
		await _espalhar(_pedra(mundo.cor_encosta.lerp(mundo.cor_plano, 0.4), 1.0, 0.25 + 0.1 * k), 60, {"nome": "pedra%d" % k, "raio_min": 60.0, "esc": Vector2(0.5, 2.6), "afunda": 0.3, "colide": 1.2, "plano": 0.6})
	await _espalhar(_bulbos(Color(0.55, 0.6, 0.45), Color(1.0, 0.55, 0.25)), 160, {"nome": "bulbos", "raio_min": 52.0, "esc": Vector2(0.6, 1.4), "afunda": 0.05, "plano": 0.8})
	await _espalhar(_seixos(mundo.cor_encosta.lerp(mundo.cor_plano, 0.5)), 1400, {"nome": "seixos", "raio_min": 47.0, "esc": Vector2(0.6, 1.5), "afunda": 0.03, "longe": 120.0})
	await _pe_da_serra(mundo.cor_serra.lerp(mundo.cor_encosta, 0.3), false)
	# perto da base (doc §122, a J3): afloramentos de rocha e costelas gigantes como marcos (no fim, para o sorteio
	# do que já existia não mudar)
	for k in 2:
		await _espalhar(_afloramento(faixas, k), 9, {"nome": "afloramento%d" % k, "raio_min": 58.0, "esc": Vector2(0.8, 1.35), "afunda": 0.7, "colide": 3.0})
	await _espalhar(_costelas(osso.lightened(0.04)), 1, {"nome": "costelas_grandes", "raio_min": 80.0, "esc": Vector2(2.6, 3.4), "afunda": 0.9, "costelas": true})


func _floresta() -> void:
	var casca := Color(0.26, 0.17, 0.24)
	var luz_a := Color(0.3, 1.0, 0.85)
	var luz_b := Color(0.95, 0.35, 0.9)
	for k in 3:
		await _espalhar(_arvore_tubo(casca.lerp(Color(0.2, 0.24, 0.2), k * 0.3), luz_a if k != 1 else luz_b, k), 45, {"nome": "arvore%d" % k, "raio_min": 85.0, "esc": Vector2(0.75, 1.35), "afunda": 0.4, "colide": 1.0, "plano": 0.7})
	for k in 2:
		await _espalhar(_fungo(Color(0.55, 0.35, 0.6) if k == 0 else Color(0.3, 0.5, 0.55), luz_b if k == 0 else luz_a), 70, {"nome": "fungo%d" % k, "raio_min": 66.0, "esc": Vector2(0.5, 1.6), "afunda": 0.1, "colide": 0.9, "plano": 0.75})
	await _espalhar(_bulbos(Color(0.25, 0.2, 0.3), luz_a), 350, {"nome": "bulbos_a", "raio_min": 50.0, "esc": Vector2(0.7, 1.6), "afunda": 0.05, "plano": 0.75})
	await _espalhar(_bulbos(Color(0.25, 0.2, 0.3), luz_b), 250, {"nome": "bulbos_b", "raio_min": 50.0, "esc": Vector2(0.7, 1.6), "afunda": 0.05, "plano": 0.75})
	await _espalhar(_folhas(Color(0.2, 0.36, 0.34), Color(0.45, 0.25, 0.5)), 1600, {"nome": "folhas", "raio_min": 47.0, "esc": Vector2(0.6, 1.5), "afunda": 0.05, "plano": 0.7, "longe": 140.0})
	await _espalhar(_pedra(Color(0.22, 0.24, 0.22), 1.0, 0.3), 90, {"nome": "pedra", "raio_min": 60.0, "esc": Vector2(0.5, 2.2), "afunda": 0.4, "colide": 1.3, "plano": 0.6})
	await _pe_da_serra(mundo.cor_serra, false)
	# as árvores-tubo sobem a encosta da serra, sem colisão (o robô não chega lá)
	await _espalhar(_arvore_tubo(casca, luz_a, 0), 160, {"nome": "arvore_serra", "serra": true, "esc": Vector2(0.8, 1.5), "afunda": 0.4, "plano": 0.55})
	# raízes baixas no chão (doc §123, a J6), sem colisão: o robô pisa por cima
	for k in 2:
		await _espalhar(_raizes(casca.lerp(Color(0.2, 0.16, 0.14), 0.4 * k), k), 140, {"nome": "raizes%d" % k, "raio_min": 50.0, "esc": Vector2(0.7, 1.5), "afunda": 0.05, "plano": 0.7, "longe": 160.0})


func _alagado() -> void:
	var casca := Color(0.2, 0.18, 0.15)
	await _espalhar(_arvore_raiz(casca, Color(0.25, 0.35, 0.22), Color(0.6, 0.95, 1.0)), 70, {"nome": "arvore", "raio_min": 85.0, "esc": Vector2(0.8, 1.3), "afunda": 0.2, "colide": 0.9, "beira": Vector2(-0.6, 3.0)})
	await _espalhar(_juncos(Color(0.3, 0.36, 0.2), Color(0.5, 0.42, 0.25)), 2200, {"nome": "juncos", "raio_min": 50.0, "esc": Vector2(0.6, 1.4), "afunda": 0.05, "beira": Vector2(-0.7, 1.8), "longe": 150.0})
	await _espalhar(_lirio(Color(0.18, 0.32, 0.2), Color(1.0, 0.6, 0.85)), 700, {"nome": "lirio", "raio_min": 50.0, "esc": Vector2(0.6, 1.6), "agua": true})
	await _espalhar(_pedra(Color(0.17, 0.18, 0.18), 1.0, 0.3), 120, {"nome": "pedra", "raio_min": 58.0, "esc": Vector2(0.5, 2.4), "afunda": 0.4, "colide": 1.3, "plano": 0.6})
	await _espalhar(_folhas(Color(0.22, 0.3, 0.18), Color(0.3, 0.32, 0.16)), 900, {"nome": "folhas", "raio_min": 47.0, "esc": Vector2(0.6, 1.3), "afunda": 0.05, "plano": 0.75, "longe": 120.0})
	await _pe_da_serra(mundo.cor_serra, false)


func _gelo() -> void:
	var luz := Color(0.45, 0.85, 1.0)
	for k in 3:
		await _espalhar(_cristais(Color(0.55, 0.75, 0.95), luz if k != 2 else Color(0.8, 0.5, 1.0), k), 45, {"nome": "cristal%d" % k, "raio_min": 80.0, "esc": Vector2(0.6, 1.5), "afunda": 0.3, "colide": 1.1})
	await _espalhar(_agulha_gelo(Color(0.75, 0.85, 0.95)), 70, {"nome": "agulha", "raio_min": 90.0, "esc": Vector2(0.7, 1.6), "afunda": 0.4, "colide": 0.9})
	for k in 2:
		await _espalhar(_pedra(Color(0.2, 0.21, 0.26), 1.0, 0.3 + 0.1 * k, true), 110, {"nome": "pedra%d" % k, "raio_min": 58.0, "esc": Vector2(0.5, 2.4), "afunda": 0.35, "colide": 1.2})
	await _espalhar(_seixos(Color(0.7, 0.82, 0.95), true), 1200, {"nome": "seixos", "raio_min": 47.0, "esc": Vector2(0.6, 1.5), "afunda": 0.03, "longe": 120.0})
	await _pe_da_serra(mundo.cor_serra, true)
	await _espalhar(_cristais(Color(0.55, 0.75, 0.95), luz, 1), 60, {"nome": "cristal_serra", "serra": true, "esc": Vector2(1.2, 2.4), "afunda": 0.5})


## Pedras grandes no pé da serra e subindo a encosta: o chão não termina liso na montanha.
func _pe_da_serra(cor: Color, neve: bool) -> void:
	for k in 2:
		await _espalhar(_pedra(cor.lerp(mundo.cor_plano, 0.15 * k), 1.0, 0.35 + 0.15 * k, neve), 140, {"nome": "serra%d" % k, "serra": true, "esc": Vector2(1.5, 5.0), "afunda": 0.5})


# ---------------------------------------------------------------- o espalhar

## Espalha `qtd` cópias de `malha` pelo mapa. Opções: raio_min, esc (escala min, max), afunda (m), colide (raio
## da colisão por unidade de escala; sem ela, só desenho), plano (inclinação mínima, 1 = só plano), beira
## (alturas em volta da água: [abaixo, acima]), agua (só em cima da água), longe (some depois disso), arco.
func _espalhar(malha: Mesh, qtd: int, o: Dictionary) -> void:
	malha = _alta(String(o.get("nome", "")), malha)
	var xs: Array[Transform3D] = []
	var fechos: Array = []  # [x, z, r, topo, largo, desce] de cada coluna
	var guardado: Array = _sorteio_guardado.get(_chave, [])
	var k_chamada := _chamada
	_chamada += 1
	if not so_desenho and k_chamada < guardado.size():
		var g: Array = guardado[k_chamada]
		xs = g[0]
		fechos = g[1]
		_rng.state = g[2]
	else:
		xs = await _sortear(malha, qtd, o, fechos)
		if so_desenho:
			guardado.append([xs, fechos, _rng.state])
	for f: Array in fechos:
		_fechar(f[0], f[1], f[2], f[3], f[4], f[5] if f.size() > 5 else 0.0)
	var nome := String(o.get("nome", ""))
	if nome != "":
		pecas[nome] = xs
		caixas[nome] = malha.get_aabb()
	await _desenhar(malha, xs, o)


## A flora em alta (relatório §244): o modelo do tools/flora_alta.py (assets/flora/<bioma>/<nome>.glb) no lugar da
## malha feita aqui, quando o bioma tem. A malha de antes continua sendo feita (o sorteio dela anda o `_rng`, e as
## plantas ficam nos mesmos pontos); a colisão sai da caixa do desenho novo, que tem o tamanho do antigo.
const APELIDOS := {"costelas_grandes": "costelas", "arvore_serra": "arvore0", "cristal_serra": "cristal1"}
static var _altas := {}


func _alta(nome: String, malha: Mesh) -> Mesh:
	if nome == "" or "--antes" in OS.get_cmdline_user_args():
		return malha
	var arq: String = APELIDOS.get(nome, nome)
	if arq.begins_with("serra"):
		arq = "pedra" + arq.substr(5)  # (as pedras do pé da serra são as do chão)
	var cam := "res://assets/flora/%s/%s.glb" % [mundo.bioma, arq]
	if not ResourceLoader.exists(cam) and arq.begins_with("pedra"):
		cam = "res://assets/flora/%s/pedra.glb" % mundo.bioma
	if _altas.has(cam):
		return _altas[cam]
	if not ResourceLoader.exists(cam):
		return malha
	var no := (load(cam) as PackedScene).instantiate()
	var mi := no.find_children("*", "MeshInstance3D", true, false)
	if mi.is_empty():
		no.free()
		return malha
	var m := (mi[0] as MeshInstance3D).mesh
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		var nome_m: String = mat.resource_name if mat != null else m.surface_get_name(s)
		m.surface_set_material(s, LugaresVisual._material_bioma(nome_m, mat as BaseMaterial3D))
	no.free()
	_altas[cam] = m
	return m


## O sorteio de `_espalhar`: as cópias que cabem e, em `fechos`, as colunas de colisão delas.
func _sortear(malha: Mesh, qtd: int, o: Dictionary, fechos: Array) -> Array[Transform3D]:
	var xs: Array[Transform3D] = []
	var raio_min: float = o.get("raio_min", 60.0)
	var esc: Vector2 = o.get("esc", Vector2.ONE)
	var plano: float = o.get("plano", 0.0)
	var na_serra: bool = o.get("serra", false)
	if not na_serra:
		qtd = int(qtd * (ESCALA_MIUDAS if o.has("longe") else ESCALA))
	else:
		qtd = int(qtd * Mundo.SERRA_R / 400.0)  # a volta da serra cresce com o raio
	var meia := Mundo.SERRA_R + Mundo.SERRA_VAR + (60.0 if na_serra else 0.0)
	if mundo.bioma != "padrao":
		meia = Mundo.LADO * 0.5  # a serra irregular (doc §124) vai até perto dos cantos
	var tentativas := qtd * 12
	while xs.size() < qtd and tentativas > 0:
		tentativas -= 1
		await _folego()
		var x := _rng.randf_range(-meia, meia)
		var z := _rng.randf_range(-meia, meia)
		var r := Vector2(x, z).length()
		var pe := mundo.raio_serra(x, z)
		if mundo.na_gruta(x, z, 4.0):  # (a gruta do cofre e o corredor até ela, relatório §348)
			continue
		if na_serra:
			if r < pe - 6.0 or r > pe + 45.0:  # do pé até o meio da encosta
				continue
		elif r < raio_min or r > pe - 3.0 or _perto_de_ponto(x, z):
			continue
		var h := mundo.altura(x, z)
		var agua := mundo.agua_nivel
		if o.get("agua", false):
			if agua == -INF or mundo.lagos_de_gelo or h > agua - 0.25:
				continue
			h = agua + 0.02
		else:
			if agua > -INF and not mundo.lagos_de_gelo and h < agua - 0.05 and not o.has("beira"):
				continue
			if o.has("beira"):
				var b: Vector2 = o["beira"]
				if agua == -INF or h < agua + b.x or h > agua + b.y:
					continue
			if plano > 0.0 and _inclinacao(x, z) < plano:
				continue
		var s := _rng.randf_range(esc.x, esc.y)
		var base := Basis(Vector3.UP, _rng.randf() * TAU)
		if not o.get("arco", false) and not o.get("agua", false):
			base = Basis(Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized(), _rng.randf_range(0.0, 0.08)) * base
		var afunda := float(o.get("afunda", 0.0))
		# assenta pela altura mais baixa embaixo do pé dela, e não pela do meio (doc §121, a J5): numa encosta, o lado
		# de baixo de uma pedra grande ficava no ar
		var desce := 0.0
		if afunda >= 0.2 and not o.get("agua", false):
			var raio_pe := _largura_no_chao(malha, afunda) * s * 0.85
			if raio_pe < 60.0:
				desce = h - _chao_mais_baixo(x, z, raio_pe, h)
		var t := Transform3D(base.scaled(Vector3(s, s, s)), Vector3(x, h - desce - afunda * s, z))
		xs.append(t)
		# a coluna de colisão vai só até o alto do desenho (antes, 11 m em tudo: voando ou pulando por cima de uma pedra
		# baixa, o robô batia no ar) e não passa da largura dele na altura do chão (2026-12-06: as pedras do alagado,
		# escuras e meio enterradas, barravam o robô sem ele ver nada)
		# o topo da coluna a 80% do alto do desenho (as pedras são redondas em cima): as baixas, até uns 60 cm, viram
		# degrau e a sonda passa por cima, como parece que passaria
		var topo := maxf(0.3, 0.8 * (malha.get_aabb().end.y - afunda) * s - desce)
		var largo := _largura_no_chao(malha, afunda) * s
		if o.has("colide"):
			# a coluna desce com a pedra (relatório §334): numa encosta forte a pedra assenta `desce` metros abaixo do
			# chão do meio, e a coluna ficava no chão do meio; a parte dela fora da pedra era uma laje sem desenho,
			# no ar do lado de baixo, e a sonda descendo o morro batia nela e não passava
			fechos.append([x, z, float(o["colide"]) * s, 0.8 * (malha.get_aabb().end.y - afunda) * s - desce, largo, desce])
		elif o.get("costelas", false):
			# os pés das costelas (as de `_costelas`, em pé dos dois lados da espinha): o robô passa por baixo delas
			for i in 5:
				for lado in [-1.0, 1.0]:
					var pe_costela := base * Vector3(lado * 1.05, 0.0, (i - 2.5) * 1.8)
					fechos.append([x + pe_costela.x * s, z + pe_costela.z * s, 0.5 * s, 3.5 * s, INF])
		elif o.get("arco", false):
			# os dois pés do arco
			var lado := base.x * 7.0 * s
			fechos.append([x + lado.x, z + lado.z, 2.2 * s, topo, INF])
			fechos.append([x - lado.x, z - lado.z, 2.2 * s, topo, INF])
	return xs


## As cópias em MultiMesh, em blocos.
func _desenhar(malha: Mesh, xs: Array[Transform3D], o: Dictionary) -> void:
	if xs.is_empty():
		return
	# em blocos: a câmera corta os que não vê, e as miúdas somem longe bloco a bloco
	var lado := BLOCO * (0.5 if o.has("longe") else 1.0)
	var blocos := {}
	for t in xs:
		var k := Vector2i(floori(t.origin.x / lado), floori(t.origin.z / lado))
		if not blocos.has(k):
			blocos[k] = []
		(blocos[k] as Array).append(t)
	for k: Vector2i in blocos:
		await _folego()
		var lista: Array = blocos[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malha
		mm.instance_count = lista.size()
		for i in lista.size():
			mm.set_instance_transform(i, lista[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.name = "%s_%d_%d" % [o.get("nome", "planta"), k.x, k.y]
		mi.set_meta("tipo", o.get("nome", "planta"))  # (o bot das fotos acha cada tipo por aqui)
		if o.has("longe"):
			mi.visibility_range_end = float(o["longe"]) + lado * 0.5
			mi.visibility_range_end_margin = 20.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if not o.has("colide") and not o.get("arco", false):
			Preferencias.flora_no(mi)  # as que não seguram a sonda seguem o ajuste da densidade (doc §91)
	instancias += xs.size()


func _perto_de_ponto(x: float, z: float) -> bool:
	for p in _pontos:
		if absf(p.x - x) < LIVRE_PONTO and absf(p.y - z) < LIVRE_PONTO:
			return true
	for n: Dictionary in mundo.ninhos:
		var p: Vector2 = n["pos"]
		if absf(p.x - x) < LIVRE_NINHO and absf(p.y - z) < LIVRE_NINHO:
			return true
	return false


func _inclinacao(x: float, z: float) -> float:
	var e := 1.0
	var n := Vector3(mundo.altura(x - e, z) - mundo.altura(x + e, z), 2.0 * e, mundo.altura(x, z - e) - mundo.altura(x, z + e))
	return n.normalized().y


var _larguras := {}

## A altura mais baixa do chão num círculo de raio `r` em volta de (x, z), olhando 8 pontos da borda e 8 do meio.
func _chao_mais_baixo(x: float, z: float, r: float, h: float) -> float:
	for k in 8:
		var a := k * TAU / 8.0
		h = minf(h, mundo.altura(x + cos(a) * r, z + sin(a) * r))
		h = minf(h, mundo.altura(x + cos(a + 0.39) * r * 0.5, z + sin(a + 0.39) * r * 0.5))
	return h

## O raio da malha na altura do chão (afundada `afunda` metros): o quanto ela aparece para fora da terra. As pedras
## do alagado afundam quase metade, e a coluna da largura da pedra inteira barrava o robô longe da beira dela.
func _largura_no_chao(malha: Mesh, afunda: float) -> float:
	var chave := "%d/%.2f" % [malha.get_instance_id(), afunda]
	if _larguras.has(chave):
		return _larguras[chave]
	var r := 0.0
	for k in malha.get_surface_count():
		var vs: PackedVector3Array = malha.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
		for v in vs:
			if v.y >= afunda:
				r = maxf(r, Vector2(v.x, v.z).length())
	_larguras[chave] = r if r > 0.0 else INF
	return _larguras[chave]


## Colisão para a sonda e chão fechado para o enxame e para a grade da base. A coluna vai de 1 m embaixo do
## chão até `topo` acima dele, com o raio `r` (no máximo `largo`, a meia largura do desenho). Com `desce` (a pedra
## assentada mais abaixo, numa encosta), as duas pontas descem junto (o pé até 1 m embaixo do chão mais baixo da
## coluna), e o topo fica pelo menos 30 cm acima do pé da pedra.
func _fechar(x: float, z: float, r: float, topo := 11.0, largo := INF, desce := 0.0) -> void:
	if so_desenho:
		return
	var c := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = maxf(0.2, minf(r, largo))
	var h := mundo.altura(x, z)
	var pe := h - desce - 1.0
	pe = minf(pe, _chao_mais_baixo(x, z, cil.radius, h) - 1.0)  # (e até embaixo do chão mais baixo da coluna toda)
	cil.height = maxf(h + topo, h - desce + 0.3) - pe
	c.shape = cil
	_colisao.add_child(c)
	c.position = Vector3(x, pe + cil.height * 0.5, z)
	if x * x + z * z > (Num.TERRITORIO + 8.0) * (Num.TERRITORIO + 8.0):
		return  # fora do território o chão do enxame e o da base já estão fechados (doc §37)
	if _sim:
		_sim.call("bloquear", x - r, z - r, x + r, z + r, true)
	if _base and _base.has_method("fechar_chao"):
		_base.call("fechar_chao", x - r, z - r, x + r, z + r)


# ---------------------------------------------------------------- materiais

func _mat(nome: String, cor := Color.WHITE, aspero := 0.85, brilho := 0.0) -> StandardMaterial3D:
	var chave := "%s%s%.2f%.2f" % [nome, cor.to_html(), aspero, brilho]
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.resource_name = nome  # (o bot `--perto` acha a flora pelo nome)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true  # as cores dos vértices são escritas como na tela
	m.albedo_color = cor
	m.roughness = aspero
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = brilho
	_mats[chave] = m
	return m


# ---------------------------------------------------------------- as malhas (construtor)

## Um construtor de malha com várias superfícies (cada uma com o seu material).
class Malha:
	var _sts: Array[SurfaceTool] = []
	var _mats: Array[Material] = []
	var _n: Array[int] = []

	func sup(mat: Material) -> int:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sts.append(st)
		_mats.append(mat)
		_n.append(0)
		return _sts.size() - 1

	func vert(s: int, p: Vector3, c: Color) -> int:
		_sts[s].set_color(c)
		_sts[s].add_vertex(p)
		_n[s] += 1
		return _n[s] - 1

	func tri(s: int, a: int, b: int, c: int) -> void:
		_sts[s].add_index(a)
		_sts[s].add_index(b)
		_sts[s].add_index(c)

	## Um tubo ao longo de `pts`, com o raio de cada ponto (o último 0 vira ponta). `achata` estica o corte num
	## lado (folhas e lâminas). `cor_em` dá a cor de cada anel (pode ser vazio: usa `cor`).
	func tubo(s: int, pts: Array, raios: Array, lados: int, cor: Color, cor_em := Callable(), achata := 1.0, torce := 0.0) -> void:
		var n := pts.size()
		var nrm := Vector3.ZERO
		var aneis: Array[int] = []
		for i in n:
			var p: Vector3 = pts[i]
			var t := ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			if i == 0:
				nrm = t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.FORWARD).normalized()
			else:
				nrm = (nrm - t * nrm.dot(t)).normalized()
			var bin := t.cross(nrm)
			var c: Color = cor_em.call(float(i) / maxf(n - 1, 1)) if cor_em.is_valid() else cor
			aneis.append(_n[s])
			var r: float = raios[i]
			for k in lados:
				var a := TAU * k / lados + torce * i
				vert(s, p + (nrm * cos(a) * achata + bin * sin(a)) * r, c)
		for i in n - 1:
			for k in lados:
				var a0 := aneis[i] + k
				var a1 := aneis[i] + (k + 1) % lados
				var b0 := aneis[i + 1] + k
				var b1 := aneis[i + 1] + (k + 1) % lados
				tri(s, a0, b0, a1)
				tri(s, a1, b0, b1)
		# tampa de baixo
		var c0 := vert(s, pts[0], cor)
		for k in lados:
			tri(s, c0, aneis[0] + (k + 1) % lados, aneis[0] + k)

	## Uma superfície de revolução em volta do eixo Y: `perfil` é [(raio, altura)]. A face de fora fica à direita de
	## quem anda pelo perfil olhando o corte (raio para a direita, altura para cima): de cima para baixo, a de fora é
	## a de fora mesmo; de baixo para cima, é a de dentro (o funil da árvore-tubo, por dentro). Até 2026-12-09 era o
	## contrário e quase toda a flora feita no torno aparecia do avesso (relatório §218).
	func torno(s: int, perfil: Array, lados: int, cor: Color, centro := Vector3.ZERO, ruido := 0.0, semente := 0) -> void:
		var aneis: Array[int] = []
		for i in perfil.size():
			var q: Vector2 = perfil[i]
			aneis.append(_n[s])
			for k in lados:
				var a := TAU * k / lados
				var w := 1.0 + ruido * sin(a * 3.0 + semente) * cos(a * 5.0 + i + semente * 0.7)
				vert(s, centro + Vector3(cos(a) * q.x * w, q.y, sin(a) * q.x * w), cor)
		for i in perfil.size() - 1:
			for k in lados:
				var a0 := aneis[i] + k
				var a1 := aneis[i] + (k + 1) % lados
				var b0 := aneis[i + 1] + k
				var b1 := aneis[i + 1] + (k + 1) % lados
				tri(s, a0, b0, a1)
				tri(s, a1, b0, b1)

	## Uma pedra: esfera deformada pelo ruído, achatada em Y. `neve` pinta o alto de branco. A ordem dos triângulos
	## deixa a face da frente (no Godot, a de sentido horário) para fora; até 2026-12-09 era para dentro, e a pedra
	## meio enterrada parecia um buraco ou uma meia-lua cortada no chão (relatório §218).
	func pedra(s: int, centro: Vector3, raio: float, cor: Color, ruido: FastNoiseLite, achata := 0.7, neve := false) -> void:
		var lat := 7
		var lon := 10
		var ini := _n[s]
		for i in lat + 1:
			var th := PI * i / lat
			for k in lon:
				var ph := TAU * k / lon
				var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
				var r := raio * (1.0 + 0.35 * ruido.get_noise_3dv(d * 2.0))
				var p := centro + Vector3(d.x * r, d.y * r * achata, d.z * r)
				var c := cor.darkened(0.15 * (1.0 - d.y))
				if neve and d.y > 0.35 + 0.2 * ruido.get_noise_3dv(d * 4.0):
					c = Color(0.92, 0.95, 1.0)
				vert(s, p, c)
		for i in lat:
			for k in lon:
				var a0 := ini + i * lon + k
				var a1 := ini + i * lon + (k + 1) % lon
				var b0 := ini + (i + 1) * lon + k
				var b1 := ini + (i + 1) * lon + (k + 1) % lon
				tri(s, a0, b0, a1)
				tri(s, a1, b0, b1)

	func fazer() -> ArrayMesh:
		var m := ArrayMesh.new()
		for i in _sts.size():
			if _n[i] == 0:
				continue
			_sts[i].generate_normals()
			_sts[i].commit(m)
			m.surface_set_material(m.get_surface_count() - 1, _mats[i])
		return m


func _ruido(semente: int, freq := 1.0) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.seed = semente
	r.frequency = freq
	return r


## Uma curva com uns pontos, de `a` até `b`, envergada por `curva` no meio e torta pelo ruído.
func _curva(a: Vector3, b: Vector3, n: int, curva: Vector3, torto := 0.0) -> Array:
	var r := []
	for i in n:
		var t := float(i) / (n - 1)
		var p := a.lerp(b, t) + curva * sin(t * PI)
		if torto > 0.0:
			p += Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * torto * sin(t * PI)
		r.append(p)
	return r


# ---------------------------------------------------------------- deserto

func _agulha_rocha(faixas: Array, k: int) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("rocha", Color.WHITE, 0.92))
	var alto := 9.0 + k * 4.0
	var pts := _curva(Vector3.ZERO, Vector3(0, alto, 0), 9, Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)), 0.4)
	var raios := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		raios.append(lerpf(2.2, 0.5, pow(t, 0.8)) * (1.0 + 0.25 * sin(t * 17.0 + k)))
	raios[raios.size() - 1] = 0.2
	var cor_em := func(t: float) -> Color: return faixas[int(t * 11.0 + k) % faixas.size()]
	m.tubo(s, pts, raios, 9, faixas[0], cor_em)
	# o pedregulho na base
	m.pedra(s, Vector3(0.8, 0.2, 0.3), 1.6, faixas[2], _ruido(k + 40, 1.0))
	return m.fazer()


func _arco(faixas: Array) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("rocha", Color.WHITE, 0.92))
	var pts := []
	var raios := []
	for i in 15:
		var a := PI * i / 14.0
		pts.append(Vector3(cos(a) * 7.0, sin(a) * 9.0 - 1.0, 0.4 * sin(a * 3.0)))
		raios.append(1.9 + 0.7 * absf(cos(a)) + 0.35 * sin(a * 7.0))
	var cor_em := func(t: float) -> Color: return faixas[int(t * 9.0) % faixas.size()]
	m.tubo(s, pts, raios, 10, faixas[0], cor_em, 1.25)
	return m.fazer()


func _costelas(osso: Color) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("osso", Color.WHITE, 0.7))
	var n := 5
	for i in n:
		var z := (i - n * 0.5) * 1.8
		var alto := 5.0 + 2.0 * sin(PI * (i + 0.5) / n)
		for lado in [-1.0, 1.0]:
			var pts := []
			var raios := []
			for j in 8:
				var t := j / 7.0
				var a := t * PI * 0.62
				pts.append(Vector3(lado * (1.0 + sin(a) * 3.2 - t * t * 1.5), sin(a * 1.3) * alto * 0.85 + t * 1.2, z + t * 0.4))
				raios.append(lerpf(0.42, 0.08, t))
			m.tubo(s, pts, raios, 6, osso.darkened(0.05 * i))
	# a espinha, meio enterrada
	var esp := []
	var er := []
	for i in 10:
		esp.append(Vector3(0, 0.3 + 0.2 * sin(i * 0.8), (i - 5.0) * 1.15))
		er.append(0.55 if i % 2 == 0 else 0.4)
	m.tubo(s, esp, er, 7, osso.darkened(0.1))
	return m.fazer()


## Um afloramento de rocha do deserto (doc §122): cinco a sete pedras altas e juntas, nas faixas de cor da rocha.
func _afloramento(faixas: Array, k: int) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("rocha", Color.WHITE, 0.92))
	var n := 5 + k * 2
	for i in n:
		var a := TAU * i / n + _rng.randf_range(-0.4, 0.4)
		var d := 0.0 if i == 0 else _rng.randf_range(1.6, 3.4)
		var r := _rng.randf_range(1.4, 2.8) * (1.3 if i == 0 else 1.0)
		var p := Vector3(cos(a) * d, r * _rng.randf_range(0.2, 0.55), sin(a) * d)
		m.pedra(s, p, r, faixas[(i + k) % faixas.size()], _ruido(_rng.randi(), 0.8), _rng.randf_range(0.75, 1.15))
	return m.fazer()


## Raízes baixas da floresta (doc §123): quatro ou cinco raízes que saem de um ponto, sobem um palmo e voltam para
## dentro da terra, finas na ponta.
func _raizes(casca: Color, k: int) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("raiz", Color.WHITE, 0.85))
	var n := 4 + k
	for i in n:
		var a := TAU * i / n + _rng.randf_range(-0.5, 0.5)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var compr := _rng.randf_range(2.2, 4.2)
		var pts := []
		var raios := []
		for j in 7:
			var t := j / 6.0
			var lado := dir.cross(Vector3.UP) * sin(t * 5.0 + i) * 0.25
			pts.append(dir * compr * t + lado + Vector3(0, sin(t * PI) * 0.35 - 0.05, 0))
			raios.append(lerpf(0.22, 0.04, t))
		m.tubo(s, pts, raios, 5, casca.darkened(0.08 * (i % 3)))
	return m.fazer()


func _pedra(cor: Color, raio: float, achata: float, neve := false) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("pedra", Color.WHITE, 0.9))
	m.pedra(s, Vector3.ZERO, raio, cor, _ruido(_rng.randi(), 1.0), achata + 0.4, neve)
	return m.fazer()


func _seixos(cor: Color, gelo := false) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("seixo", Color.WHITE, 0.4 if gelo else 0.9))
	var r := _ruido(_rng.randi(), 1.5)
	for k in 5:
		var p := Vector3(_rng.randf_range(-1.2, 1.2), 0, _rng.randf_range(-1.2, 1.2))
		if gelo:
			m.tubo(s, [p, p + Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(0.2, 0.45), _rng.randf_range(-0.1, 0.1))], [0.07, 0.0], 4, cor.lightened(_rng.randf() * 0.2))
		else:
			m.pedra(s, p, _rng.randf_range(0.08, 0.2), cor.darkened(_rng.randf() * 0.3), r, 0.6)
	return m.fazer()


## Um tufo de bulbos em talos, com a ponta acesa.
func _bulbos(talo: Color, luz: Color) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("talo", Color.WHITE, 0.8))
	var b := m.sup(_mat("luz", luz, 0.4, 2.2))
	for k in _rng.randi_range(3, 6):
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(0.1, 0.5)
		var alto := _rng.randf_range(0.4, 1.3)
		var base := Vector3(cos(a) * d, 0, sin(a) * d)
		var topo := base + Vector3(cos(a) * 0.2, alto, sin(a) * 0.2)
		m.tubo(s, _curva(base, topo, 4, Vector3(cos(a), 0, sin(a)) * 0.12), [0.05, 0.04, 0.035, 0.03], 5, talo)
		var r := _rng.randf_range(0.09, 0.17)
		m.torno(b, [Vector2(0.0, r * 1.6), Vector2(r * 0.7, r * 1.2), Vector2(r, 0.0), Vector2(r * 0.6, -r * 0.6), Vector2(0.0, -r * 0.8)], 7, luz, topo + Vector3(0, r * 0.6, 0))
	return m.fazer()


# ---------------------------------------------------------------- floresta

func _arvore_tubo(casca: Color, luz: Color, k: int) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("casca", Color.WHITE, 0.85))
	var b := m.sup(_mat("luz", luz, 0.4, 2.5))
	var alto := 11.0 + k * 4.0
	var pts := _curva(Vector3.ZERO, Vector3(_rng.randf_range(-2, 2), alto, _rng.randf_range(-2, 2)), 10, Vector3(_rng.randf_range(-1.5, 1.5), 0, _rng.randf_range(-1.5, 1.5)), 0.3)
	var raios := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		raios.append(lerpf(1.05, 0.45, t) * (1.0 + 0.12 * float(i % 2)))  # anéis de gomo
	var claro := casca.lightened(0.2)
	var cor_em := func(t: float) -> Color: return claro if int(t * 9.0) % 2 == 0 else casca
	m.tubo(s, pts, raios, 9, casca, cor_em)
	# raízes em leque
	for r in 5:
		var a := TAU * r / 5.0 + _rng.randf() * 0.4
		var fora := Vector3(cos(a), 0, sin(a))
		m.tubo(s, _curva(Vector3(0, 1.6, 0) + fora * 0.5, fora * 2.4 + Vector3(0, -0.3, 0), 5, Vector3(0, 0.6, 0) + fora * 0.2), [0.5, 0.42, 0.3, 0.18, 0.05], 6, casca)
	# a boca no alto: um funil aceso por dentro
	var topo: Vector3 = pts[pts.size() - 1]
	m.torno(s, [Vector2(1.9, 1.35), Vector2(1.6, 1.2), Vector2(0.8, 0.5), Vector2(0.45, -0.2)], 10, casca.lightened(0.1), topo)
	m.torno(b, [Vector2(0.35, 0.0), Vector2(0.7, 0.45), Vector2(1.5, 1.15), Vector2(1.75, 1.3)], 10, luz, topo)  # (por dentro)
	# fios que pendem da boca
	for f in 6:
		var a := TAU * f / 6.0
		var p0 := topo + Vector3(cos(a) * 1.7, 1.2, sin(a) * 1.7)
		m.tubo(b, _curva(p0, p0 + Vector3(cos(a) * 0.6, -_rng.randf_range(2.0, 4.0), sin(a) * 0.6), 4, Vector3.ZERO), [0.05, 0.04, 0.03, 0.0], 4, luz)
	return m.fazer()


func _fungo(cor: Color, luz: Color) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("fungo", Color.WHITE, 0.75))
	var b := m.sup(_mat("luz", luz, 0.4, 1.8))
	var alto := _rng.randf_range(2.5, 4.5)
	var topo := Vector3(_rng.randf_range(-0.4, 0.4), alto, _rng.randf_range(-0.4, 0.4))
	m.tubo(s, _curva(Vector3.ZERO, topo, 6, Vector3(0.3, 0, 0)), [0.5, 0.35, 0.3, 0.28, 0.3, 0.35], 8, cor.lightened(0.35))
	var r := _rng.randf_range(1.8, 2.8)
	m.torno(s, [Vector2(0.0, 1.1), Vector2(r * 0.5, 0.95), Vector2(r * 0.85, 0.55), Vector2(r, 0.1), Vector2(r * 0.97, -0.05)], 14, cor, topo, 0.06, _rng.randi() % 10)
	m.torno(b, [Vector2(r * 0.97, -0.05), Vector2(r * 0.6, -0.15), Vector2(0.3, -0.25)], 14, luz, topo, 0.06)
	# manchas claras no chapéu: uns bulbinhos
	for k in 5:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(0.3, 0.8) * r
		var p := topo + Vector3(cos(a) * d, 1.0 - d / r * 0.85, sin(a) * d)
		m.torno(b, [Vector2(0, 0.12), Vector2(0.1, 0.05), Vector2(0.12, -0.05)], 6, luz, p)
	return m.fazer()


## Folhas compridas que saem do chão em leque, com a ponta de outra cor.
func _folhas(cor: Color, ponta: Color) -> Mesh:
	var m := Malha.new()
	var mat := _mat("folha", Color.WHITE, 0.7)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var s := m.sup(mat)
	for k in _rng.randi_range(5, 8):
		var a := _rng.randf() * TAU
		var fora := Vector3(cos(a), 0, sin(a))
		var comp := _rng.randf_range(0.6, 1.3)
		var pts := _curva(Vector3.ZERO, fora * comp * 0.9 + Vector3(0, comp * 0.35, 0), 5, Vector3(0, comp * 0.5, 0))
		var cor_em := func(t: float) -> Color: return cor.lerp(ponta, t * t)
		m.tubo(s, pts, [0.06, 0.1, 0.09, 0.05, 0.0], 4, cor, cor_em, 0.18)
	return m.fazer()


# ---------------------------------------------------------------- alagado

func _arvore_raiz(casca: Color, folha: Color, luz: Color) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("casca", Color.WHITE, 0.85))
	var f := m.sup(_mat("folha", folha, 0.7))
	var b := m.sup(_mat("luz", luz, 0.4, 2.0))
	var alto := _rng.randf_range(6.0, 9.0)
	var topo := Vector3(_rng.randf_range(-1, 1), alto, _rng.randf_range(-1, 1))
	var tronco := _curva(Vector3(0, 2.0, 0), topo, 7, Vector3(0.6, 0, -0.4), 0.3)
	m.tubo(s, tronco, [0.55, 0.5, 0.45, 0.42, 0.38, 0.33, 0.25], 8, casca, Callable(), 1.0, 0.15)
	# as raízes em arco, que seguram o tronco acima da lama
	for r in 6:
		var a := TAU * r / 6.0 + _rng.randf() * 0.3
		var fora := Vector3(cos(a), 0, sin(a))
		m.tubo(s, _curva(Vector3(0, 2.2, 0), fora * _rng.randf_range(2.2, 3.4) + Vector3(0, -0.4, 0), 6, Vector3(0, 1.0, 0) + fora * 0.6), [0.32, 0.28, 0.24, 0.2, 0.16, 0.12], 6, casca.darkened(0.1))
	# a copa: discos chatos e fios que pendem com gotas acesas
	for c in 5:
		var a := TAU * c / 5.0
		var p := topo + Vector3(cos(a) * 1.6, _rng.randf_range(-0.5, 0.6), sin(a) * 1.6)
		m.torno(f, [Vector2(0, 0.35), Vector2(1.6, 0.1), Vector2(1.8, -0.1), Vector2(0.2, -0.25)], 9, folha, p, 0.12, c)
		for g in 3:
			var q := p + Vector3(_rng.randf_range(-1.2, 1.2), -0.1, _rng.randf_range(-1.2, 1.2))
			var fim := q + Vector3(0, -_rng.randf_range(1.5, 3.0), 0)
			m.tubo(f, [q, q.lerp(fim, 0.5), fim], [0.03, 0.025, 0.02], 3, folha.darkened(0.2))
			m.torno(b, [Vector2(0, 0.09), Vector2(0.07, 0.0), Vector2(0, -0.09)], 5, luz, fim)
	return m.fazer()


func _juncos(cor: Color, seco: Color) -> Mesh:
	var m := Malha.new()
	var mat := _mat("junco", Color.WHITE, 0.75)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var s := m.sup(mat)
	for k in _rng.randi_range(8, 14):
		var base := Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4))
		var alto := _rng.randf_range(1.0, 2.4)
		var topo := base + Vector3(_rng.randf_range(-0.4, 0.4), alto, _rng.randf_range(-0.4, 0.4))
		var cor_em := func(t: float) -> Color: return cor.lerp(seco, t)
		m.tubo(s, _curva(base, topo, 4, Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2))), [0.03, 0.025, 0.018, 0.0], 3, cor, cor_em, 2.5)
		if k % 3 == 0:  # a espiga
			m.tubo(s, [topo - Vector3(0, 0.25, 0), topo], [0.05, 0.03], 5, seco.darkened(0.4))
	return m.fazer()


func _lirio(cor: Color, flor: Color) -> Mesh:
	var m := Malha.new()
	var s := m.sup(_mat("lirio", Color.WHITE, 0.45))
	var b := m.sup(_mat("luz", flor, 0.4, 1.6))
	for k in _rng.randi_range(2, 4):
		var p := Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.9, 0.9))
		var r := _rng.randf_range(0.35, 0.7)
		m.torno(s, [Vector2(0, 0.03), Vector2(r * 0.9, 0.03), Vector2(r, 0.0), Vector2(r * 0.8, -0.02), Vector2(0, -0.02)], 10, cor.lightened(_rng.randf() * 0.15), p, 0.04)
		if k == 0:
			m.torno(b, [Vector2(0, 0.28), Vector2(0.12, 0.2), Vector2(0.16, 0.08), Vector2(0.05, 0.03)], 6, flor, p)
	return m.fazer()


# ---------------------------------------------------------------- gelo

func _cristais(cor: Color, luz: Color, k: int) -> Mesh:
	var m := Malha.new()
	var mat := _mat("cristal", cor, 0.15, 0.0)
	mat.metallic = 0.3
	mat.rim_enabled = true
	mat.rim = 0.6
	var s := m.sup(mat)
	var b := m.sup(_mat("luz", luz, 0.2, 2.6))
	for c in _rng.randi_range(4, 7):
		var dir := Vector3(_rng.randf_range(-0.6, 0.6), 1.0, _rng.randf_range(-0.6, 0.6)).normalized()
		if c == 0:
			dir = Vector3.UP
		var alto := _rng.randf_range(2.0, 5.5) * (1.6 if c == 0 else 1.0) * (1.0 + 0.3 * k)
		var r := alto * 0.13
		var p0 := Vector3(_rng.randf_range(-0.5, 0.5), -0.3, _rng.randf_range(-0.5, 0.5))
		var p1 := p0 + dir * alto
		m.tubo(s, [p0, p0.lerp(p1, 0.8), p1], [r, r, 0.0], 6, cor)
		# o miolo aceso, mais fino, que aparece nas pontas
		m.tubo(b, [p0 + dir * 0.3, p0.lerp(p1, 0.85)], [r * 0.55, 0.0], 6, luz)
	return m.fazer()


func _agulha_gelo(cor: Color) -> Mesh:
	var m := Malha.new()
	var mat := _mat("gelo", cor, 0.2)
	mat.rim_enabled = true
	mat.rim = 0.5
	var s := m.sup(mat)
	var alto := _rng.randf_range(6.0, 11.0)
	var pts := _curva(Vector3.ZERO, Vector3(_rng.randf_range(-1, 1), alto, _rng.randf_range(-1, 1)), 6, Vector3.ZERO, 0.2)
	m.tubo(s, pts, [1.1, 0.85, 0.6, 0.4, 0.2, 0.0], 5, cor, Callable(), 1.0, 0.3)
	for k in 3:
		var a := TAU * k / 3.0
		var p0 := Vector3(cos(a) * 0.8, 0, sin(a) * 0.8)
		m.tubo(s, [p0, p0 + Vector3(cos(a) * 0.8, alto * 0.35, sin(a) * 0.8)], [0.45, 0.0], 5, cor.darkened(0.08))
	return m.fazer()
