class_name Mundo
extends RefCounted
## O planeta de uma partida (doc §30): sai de uma semente e dá o bioma, o nome, o relevo, as cores do chão, o céu,
## o clima e as cores vistas da órbita. O `TerrenoTeste`, o enxame e a órbita perguntam tudo aqui.
##
## `padrao` é o relevo de sempre (o da Etapa 0 em diante): as baterias usam ele, para os números não mudarem.

const BIOMAS := ["deserto", "floresta", "alagado", "gelo"]
const NOMES_BIOMA := {"deserto": "deserto", "floresta": "floresta", "alagado": "alagado", "gelo": "gelo", "padrao": "poeira"}
const BASE_RAIO := 45.0  # a clareira plana da base (igual à do TerrenoTeste)
const LADO := 2048.0  # o Terrain3D (doc §37)
# a serra em volta (doc §31): o pé dela fica a SERRA_R metros da base, mais ou menos SERRA_VAR conforme a direção.
# No mapa de 2 km (doc §37) ela foi de 400 para 860 m, e o alto dela ainda cabe no Terrain3D.
const SERRA_R := 860.0
const SERRA_VAR := 55.0
const SERRA_SUBIDA := 80.0  # do pé ao alto
const DIRECOES := 720  # o pé da serra guardado em tantas direções
# a serra irregular (doc §124, a J1): nos planetas sorteados ela abre em vales fundos, que podem ir até os cantos do
# quadrado do Terrain3D, e fecha em braços que apontam para a base. O relevo de sempre (o das baterias) segue redondo.
const SERRA_MIN := 620.0  # a ponta de um braço
const SERRA_MAX := 1150.0  # o fundo de um vale, num canto do quadrado
const SERRA_BORDA := 60.0  # o fundo de um vale fica a tanto da borda do Terrain3D (o começo da subida cabe nele)
const PONTO_FOLGA := 45.0  # um ponto do jogo (jazida, fissura, lugar, ninho) fica a tanto do pé da serra, no mínimo

## O planeta da partida que está montando ou rodando. Sem ele, o relevo de sempre.
static var atual: Mundo

## As estrelas do céu (0 a 1): na missão, à noite.
var estrelas := 0.0

var semente := 7
var bioma := "padrao"
var nome := "Poeira"
## Nível dos lagos; -INF sem água. No gelo os lagos são de gelo: chão plano, sem água.
var agua_nivel := -INF
var lagos_de_gelo := false

# os pontos do jogo (jazidas, fissuras, lugares, ninhos): em volta deles o relevo amansa, sem água, mesa nem crista
const BALDE := 64.0
const PERTO_R0 := 12.0
const PERTO_R1 := 30.0
var _baldes := {}

## Os lugares que rendem dados ao escâner (doc §37): sorteados pelo mapa todo a cada planeta, mais longe valendo mais.
## [x, z, tipo, dados, família]. A família é "pergunta", "achado" ou "marco" (docs/VISUAL-LUGARES.md §8–§10). O
## `Planeta` desenha.
var lugares: Array = []
## Os ninhos de onde a horda sai (doc §37), perto da base: {pos: Vector2, tipo, ang, bocas: Array[Vector2]}. O tipo
## é "toca" (um buraco fundo), "colmeia" (um monte com bocas no pé) ou "planta" (uma planta gigante com tocas entre
## as raízes). O `Ninhos` desenha; aqui fica a cratera das bocas no relevo.
var ninhos: Array[Dictionary] = []
const NINHOS := 5
const NINHO_R := Vector2(165.0, 225.0)  # a distância do módulo
## No alagado, a faixa de chão seco de cada ninho até a base (doc §62): o meio fica seco até `TRILHA_R0` m (mais ou
## menos 2 m, pelo ruído) e a borda desce até a água em `TRILHA_R1` m.
const CRISTA := 0.09  # o quanto o alto das cristas do gelo é redondo (no ruído, de -1 a 1)
const TRILHA_R0 := 5.0
const TRILHA_R1 := 10.0
const TIPOS_NINHO := {"deserto": ["toca", "colmeia"], "floresta": ["planta", "colmeia"], "alagado": ["planta", "toca"],
	"gelo": ["toca", "colmeia"], "padrao": ["toca", "colmeia", "planta"]}
## Os lugares de estudo em três famílias (docs/VISUAL-LUGARES.md §8–§10): as seis perguntas da colônia, que movem a
## história (com as seis respondidas, a Terra pede o último estudo); os achados, que dão experiência e os projetos da
## Terra; e os dois marcos, as lutas grandes. Cada bioma tem a sua pergunta difícil, dois achados e um marco só dele.
## Só contam os lugares até `LUGARES_ATE` m da base (a sonda tira os outros). Desde a §194 são 13 (as seis perguntas,
## os dois marcos e um achado de cada tipo), espalhados até 660 m: antes eram uns 15 até 455 m, perto demais.
const LUGARES_ATE := 660.0
const PERGUNTAS := ["agua", "ar", "solo", "energia", "abrigo", "perigo"]
const DIFICIL := {"deserto": "agua", "gelo": "energia", "floresta": "perigo", "alagado": "solo"}
const ACHADOS := {"deserto": ["cristal", "pedra", "ossada", "vidro", "carapaca"],
	"gelo": ["cristal", "pedra", "ossada", "preso", "cascata"],
	"floresta": ["cristal", "pedra", "ossada", "resina", "flor"],
	"alagado": ["cristal", "pedra", "ossada", "ambar", "ovo"]}
const MARCOS := {"deserto": ["nave", "colosso"], "gelo": ["nave", "sob_gelo"], "floresta": ["nave", "colmeia"],
	"alagado": ["nave", "monolitos"]}
const MARCO_DE := 380.0  # m: os marcos ficam nos níveis 3 e 4
## O cofre do povo antigo (relatório §325): um por planeta, no lugar de um dos achados a mais de `MARCO_DE` m e a
## `COFRE_LONGE` m dos marcos, de um sorteio só dele (os outros lugares ficam como eram).
const COFRE_LONGE := 150.0
const MARCOS_LONGE := 220.0  # m entre os dois marcos
## As três faixas dos lugares: [quantos, de, até, dados de, dados até, a distância mínima entre dois lugares].
const FAIXAS := [[4, 70.0, 230.0, 12, 20, 75.0], [5, 230.0, 460.0, 22, 40, 120.0], [4, 460.0, LUGARES_ATE, 45, 70, 150.0]]
## O anel de fora (doc §72): as jazidas mais ricas e mais fissuras, longe, de um sorteio só delas (os ninhos e os
## lugares não mudam). [x, z, estoque] e [x, z], como as `Base.JAZIDAS` e `Base.FISSURAS`, que a base junta.
var jazidas_longe: Array = []
var fissuras_longe: Array = []
var _bocas: Array = []  # [x, z, fundo, raio] de cada boca com cratera

# o relevo
var _n1: FastNoiseLite
var _n2: FastNoiseLite
var _n3: FastNoiseLite
var _vento := 0.0  # direção das dunas
var _ns: FastNoiseLite  # o contorno da serra e os vales ao longe
var _nm: FastNoiseLite  # o relevo da serra e das serras ao longe
var _raios := PackedFloat32Array()  # o pé da serra em cada direção
var vales: Array[Vector3] = []  # os vales da serra: (ângulo, meia largura, quanto o pé recua em m)
var bracos: Array[Vector3] = []  # os braços da serra: (ângulo, meia largura, quanto o pé avança em m)
var altura_serra := 80.0

# o chão (cores do mapa de cor do Terrain3D)
var cor_plano := Color(0.46, 0.33, 0.2)
var cor_baixo := Color(0.36, 0.2, 0.13)
var cor_encosta := Color(0.15, 0.12, 0.11)
var cor_alto := Color(0.46, 0.33, 0.2)
var cor_mancha := Color(0.4, 0.28, 0.18)
var cor_lago := Color(0.2, 0.25, 0.22)
var cor_serra := Color(0.3, 0.24, 0.2)  # a rocha das montanhas
var neve_no_alto := false  # os picos com neve

# o céu e a luz
var ceu_topo := Color(0.24, 0.3, 0.42)
var ceu_horizonte := Color(0.74, 0.66, 0.56)
var chao_horizonte := Color(0.74, 0.66, 0.56)
var chao_fundo := Color(0.25, 0.22, 0.2)
var nevoa := Color(0.72, 0.65, 0.57)
var nevoa_densidade := 0.0016
var sol_cor := Color(1.0, 0.92, 0.8)
var sol_energia := 1.6
var sol_rotacao := Vector3(-38.0, 35.0, 0.0)
var ambiente := 0.8
## Luas e anéis no céu: [{dir: Vector3, raio (rad), cor, faixas (0..1)}]
var luas: Array[Dictionary] = []
var aneis := 0.0  # 0 sem anel; senão a inclinação do anel do planeta vizinho

# o clima: 0..1
var chuva := 0.0
var neve := 0.0
var poeira := 0.0
var esporos := 0.0

# a órbita (o planeta visto de fora)
var orbita := {}


static func padrao() -> Mundo:
	var m := Mundo.new()
	m._montar()
	return m


static func novo(semente_: int, bioma_: String) -> Mundo:
	var m := Mundo.new()
	m.semente = semente_
	m.bioma = bioma_ if bioma_ in BIOMAS else "padrao"
	m._montar()
	return m


## Um planeta novo, com bioma diferente de `evitar` (o do jogo anterior).
static func sortear(evitar := "") -> Mundo:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var opcoes: Array = BIOMAS.filter(func(b: String) -> bool: return b != evitar)
	return novo(rng.randi() & 0x7fffffff, opcoes[rng.randi() % opcoes.size()])


func retrato() -> Dictionary:
	return {"semente": semente, "bioma": bioma}


static func de_retrato(r: Dictionary) -> Mundo:
	return novo(int(r.get("semente", 7)), String(r.get("bioma", "padrao")))


func nome_bioma() -> String:
	return NOMES_BIOMA.get(bioma, bioma)


# ---------------------------------------------------------------- o relevo

## A altura do chão em (x, z). A clareira da base é plana em 0; fora dela o chão é o do bioma; em volta, a serra, e
## atrás dela a paisagem ao longe (doc §31).
func altura(x: float, z: float) -> float:
	var h := altura_sem_gruta(x, z)
	if not gruta.is_empty() and _gr_caixa.has_point(Vector2(x, z)):
		h = _gruta_altura(x, z, h)
	return h


## O relevo sem a vala da gruta do cofre (o teto dela vai por cima dele).
func altura_sem_gruta(x: float, z: float) -> float:
	var d := sqrt(x * x + z * z)
	var sobe := _suave(BASE_RAIO, BASE_RAIO + 60.0, d)
	var h := relevo(x, z) * sobe + serra(x, z, d)
	if d > NINHO_R.x - 20.0 and d < NINHO_R.y + 20.0:
		h += cratera(x, z)
	var bf := _bits_fenda(x, z)
	if bf != 0:
		h += _fenda_vala(x, z, bf)
	return h


## A cratera das bocas dos ninhos (doc §37): fundo no meio, uma borda de terra cavada em volta. 0 longe delas.
func cratera(x: float, z: float) -> float:
	var h := 0.0
	for b: Array in _bocas:
		var dx := x - float(b[0])
		var dz := z - float(b[1])
		var r: float = b[3]
		var d2 := dx * dx + dz * dz
		if d2 > r * r * 2.6:
			continue
		var d := sqrt(d2)
		var fundo: float = b[2]
		h += -fundo * (1.0 - _suave(r * 0.06, r * 0.72, d)) + fundo * 0.3 * exp(-pow((d - r * 0.8) / (r * 0.24), 2.0))
	return h


## As bocas com cratera: [x, z, fundo, raio] de cada uma (o gelo dos lagos fura nelas, relatório §243).
func bocas_com_cratera() -> Array:
	return _bocas


## O quanto (x, z) é chão de ninho (0 longe, 1 na boca): a terra cavada e escura em volta, na cor do chão.
func chao_de_ninho(x: float, z: float) -> float:
	var t := 0.0
	for n: Dictionary in ninhos:
		var p: Vector2 = n["pos"]
		var dx := x - p.x
		var dz := z - p.y
		var r := 16.0 if n["tipo"] == "colmeia" else 14.0
		if dx * dx + dz * dz > r * r:
			continue
		t = maxf(t, 1.0 - _suave(r * 0.25, r, sqrt(dx * dx + dz * dz)) * 0.85)
	for b: Array in _bocas:
		var dx := x - float(b[0])
		var dz := z - float(b[1])
		var r: float = b[3]
		if dx * dx + dz * dz > r * r:
			continue
		t = maxf(t, 1.0 - _suave(r * 0.1, r * 0.6, sqrt(dx * dx + dz * dz)) * 0.4)
	return t


## O pé da serra na direção de (x, z): até ali o chão é o do bioma; dali a serra sobe.
func raio_serra(x: float, z: float) -> float:
	var f := fposmod(atan2(z, x), TAU) / TAU * DIRECOES
	var k := int(f)
	return lerpf(_raios[k % DIRECOES], _raios[(k + 1) % DIRECOES], f - k)


## Até onde o pé da serra pode ir na direção `a`: um quadrado de cantos redondos dentro do Terrain3D (|x|⁴ + |z|⁴ =
## r⁴), a SERRA_BORDA dele no meio dos lados e a uns 1.146 m do módulo nos cantos. Com um quadrado de verdade, os
## vales que batiam nele viravam retas, e o quadrado aparecia de novo.
static func teto_serra(a: float) -> float:
	var c := absf(cos(a))
	var s := absf(sin(a))
	return minf(SERRA_MAX, (LADO * 0.5 - SERRA_BORDA) / pow(c * c * c * c + s * s * s * s, 0.25))


## Até onde a sonda vai: o sinal do módulo não passa da serra.
func limite(x: float, z: float) -> float:
	return raio_serra(x, z) + 6.0


## A sonda em `p`, presa ao chão dela (relatório §348): até o pé da serra (`limite`) ou no chão da gruta do cofre (o
## corpo a `GRUTA_CORPO` m da beira do chão da fenda, do corredor ou do salão). Fora dele, o ponto mais perto dentro.
func prender(p: Vector2) -> Vector2:
	var r := p.length()
	var lim := limite(p.x, p.y)
	if r <= lim:
		return p
	var radial := p / r * lim
	if gruta.is_empty() or not _gr_caixa.grow(12.0).has_point(p):
		return radial
	var perto := _gruta_perto(p)
	var c: Vector2 = gruta["c"]
	var livre := maxf(gruta_largo(perto.y) - GRUTA_CORPO, 2.5)
	var livre_c := GRUTA_CAMARA - GRUTA_CORPO
	if perto.x <= livre or p.distance_to(c) <= livre_c:
		return p
	var melhor := radial
	var eixo := _gruta_ponto(perto.y)
	if p.distance_to(eixo) > 0.01:
		var q := eixo + (p - eixo).normalized() * (livre - 0.05)
		if q.distance_to(p) < melhor.distance_to(p):
			melhor = q
	if p.distance_to(c) > 0.01:
		var q := c + (p - c).normalized() * (livre_c - 0.05)
		if q.distance_to(p) < melhor.distance_to(p):
			melhor = q
	return melhor


## A serra e, atrás dela, as outras serras e os vales ao longe. `d` é a distância ao centro.
func serra(x: float, z: float, d: float) -> float:
	var r0 := raio_serra(x, z)
	if d < r0 - 5.0:
		return 0.0
	var sobe := _suave(r0 - 5.0, r0 + SERRA_SUBIDA, d)
	var n := clampf(_nm.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)
	var h := 0.0
	match bioma:
		"deserto":
			# platôs em degraus, com paredões entre eles
			h = altura_serra * (0.4 + 0.8 * n)
			var q := h / 16.0
			h = (floorf(q) + _suave(0.72, 0.97, q - floorf(q))) * 16.0
		"floresta":
			h = altura_serra * (0.4 + 0.75 * n)
		"alagado":
			h = altura_serra * (0.3 + 0.75 * n)
		"gelo":
			h = altura_serra * (0.22 + 0.95 * pow(n, 1.5))
		_:
			h = altura_serra * (0.4 + 0.7 * n)
	# ao longe a serra abre em vales e outras serras
	var longe := _suave(r0 + SERRA_SUBIDA + 80.0, r0 + 700.0, d)
	if longe > 0.0:
		var vale := clampf(_ns.get_noise_2d(x * 0.25, z * 0.25) * 0.5 + 0.5, 0.0, 1.0)
		h *= lerpf(1.0, 0.15 + 1.1 * vale, longe)
	return h * sobe


## O relevo do bioma, sem a clareira da base e sem os paredões da borda (a descida mostra o chão de fora do mapa
## com ele).
func relevo(x: float, z: float) -> float:
	var h := 0.0
	var perto := _perto(x, z)  # 1 em cima de uma jazida, fissura ou lugar; 0 longe
	match bioma:
		"deserto":
			# dunas compridas na direção do vento, torcidas pelo ruído, e mesas de topo chato
			var u := x * cos(_vento) + z * sin(_vento)
			var torce := _n1.get_noise_2d(x, z) * 30.0
			var crista := 1.0 - absf(sin((u + torce) * 0.05))
			var duna := crista * crista * (0.45 + 0.55 * (_n2.get_noise_2d(x, z) * 0.5 + 0.5)) * 7.0
			var mesa := _suave(0.28, 0.36, _n3.get_noise_2d(x, z)) * (13.0 + 4.0 * _n2.get_noise_2d(z, x))
			h = duna * (1.0 - 0.6 * perto) + mesa * (1.0 - perto) + 1.5
		"floresta":
			h = (_n1.get_noise_2d(x, z) * 0.5 + 0.5) * 10.0 + 2.5 * sin(x * 0.027) * cos(z * 0.022) + _n2.get_noise_2d(x, z) * 1.5
		"alagado":
			# morros baixos e bacias abaixo da água
			h = _n1.get_noise_2d(x, z) * 9.0 + _n2.get_noise_2d(x, z) * 2.5 + 0.5
			h = lerpf(h, maxf(h, agua_nivel + 1.0), perto)
			# de cada ninho sai uma faixa de chão seco até a base: o ninho não fica numa ilha (doc §62)
			h = lerpf(h, maxf(h, agua_nivel + 0.6), _trilha(x, z))
			if h < agua_nivel:
				h = agua_nivel - (agua_nivel - h) * 0.45  # fundo raso
		"gelo":
			# cristas e campos chatos de gelo; o alto da crista é arredondado (doc §121, a J5): o |n| liso no lugar do
			# vinco, que fazia um fio de faca em cada crista
			var n1 := _n1.get_noise_2d(x, z)
			var r := 1.0 - (sqrt(n1 * n1 + CRISTA * CRISTA) - CRISTA)
			h = r * r * r * 22.0 * (1.0 - perto) + (_n2.get_noise_2d(x, z) * 0.5 + 0.5) * 4.0 - 3.0
			h = lerpf(h, maxf(h, agua_nivel + 0.6), perto)
			if h < agua_nivel:
				h = agua_nivel  # lago congelado: plano
		_:
			# o relevo de sempre (Etapa 0 em diante)
			return (_n1.get_noise_2d(x, z) * 0.5 + 0.5) * 16.0 + 3.0 * sin(x * 0.021) * cos(z * 0.017)
	return h


## No alagado: 1 no meio da faixa de chão seco que vai de cada ninho até a base, 0 a `TRILHA_R1` m dela (doc §62).
## Sem ela, um ninho podia ficar numa ilha cercada de água funda: a água funda é fechada ao enxame, e a horda ficava
## parada em volta do ninho, sem caminho até a base.
func _trilha(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var dmin := INF
	for n: Dictionary in ninhos:
		var a: Vector2 = n["pos"]
		var t := clampf(q.dot(a) / maxf(a.length_squared(), 1.0), 0.0, 1.0)  # o trecho do módulo (0, 0) ao ninho
		dmin = minf(dmin, q.distance_squared_to(a * t))
	if dmin > TRILHA_R1 * TRILHA_R1:
		return 0.0
	var meio := TRILHA_R0 + 2.0 * _n3.get_noise_2d(x * 0.8, z * 0.8)
	return 1.0 - _suave(meio, TRILHA_R1, sqrt(dmin))


## 1 em cima de um ponto do jogo, 0 a `PERTO_R1` metros dele.
func _perto(x: float, z: float) -> float:
	var lista: Variant = _baldes.get(Vector2i(floori(x / BALDE), floori(z / BALDE)))
	if lista == null:
		return 0.0
	var dmin := INF
	for p: Vector2 in lista:
		dmin = minf(dmin, (p.x - x) * (p.x - x) + (p.y - z) * (p.y - z))
	return 1.0 - _suave(PERTO_R0, PERTO_R1, sqrt(dmin))


## Os pontos que o relevo precisa respeitar: as jazidas e as fissuras da `Base`, os lugares e os ninhos.
func pontos() -> Array[Vector2]:
	var r: Array[Vector2] = []
	for j in Base.JAZIDAS:
		r.append(Vector2(j[0], j[1]))
	for f in Base.FISSURAS:
		r.append(Vector2(f[0], f[1]))
	for j in jazidas_longe + fissuras_longe:
		r.append(Vector2(j[0], j[1]))
	for l in lugares:
		r.append(Vector2(l[0], l[1]))
	for n in ninhos:
		r.append(n["pos"])
	return r


func _preparar_pontos() -> void:
	_baldes.clear()
	for p in pontos():
		for bj in range(floori((p.y - PERTO_R1) / BALDE), floori((p.y + PERTO_R1) / BALDE) + 1):
			for bi in range(floori((p.x - PERTO_R1) / BALDE), floori((p.x + PERTO_R1) / BALDE) + 1):
				var k := Vector2i(bi, bj)
				if not _baldes.has(k):
					_baldes[k] = []
				(_baldes[k] as Array).append(p)


## O nível da água em (x, z), ou -INF onde não há água.
func agua(x: float, z: float) -> float:
	if agua_nivel == -INF or lagos_de_gelo:
		return -INF
	return agua_nivel if altura(x, z) < agua_nivel - 0.05 else -INF


## A cor do chão em (x, z), com a altura `h` e a inclinação `ny` (1 plano, 0 parede). Nas montanhas, a rocha da
## serra; no gelo e no relevo de sempre, neve nos picos.
func cor(x: float, z: float, h: float, ny: float, mv := Vector2(-1.0, 0.0)) -> Color:
	var c := _cor_chao(x, z, h, ny, mv)
	var dd := x * x + z * z
	if dd > (NINHO_R.x - 25.0) * (NINHO_R.x - 25.0) and dd < (NINHO_R.y + 25.0) * (NINHO_R.y + 25.0):
		var t := chao_de_ninho(x, z)
		if t > 0.0:
			# a terra revirada: mais escura e mais quente, quase preta na boca
			c = c.lerp(c.darkened(0.45).lerp(Color(0.16, 0.09, 0.06), 0.35), _suave(0.0, 0.5, t))
			c = c.lerp(Color(0.03, 0.02, 0.02), _suave(0.7, 1.0, t))
	var s := _suave(18.0, 42.0, h)
	if s > 0.0:
		var rocha := cor_serra.lerp(cor_encosta, _suave(0.8, 0.45, ny) * 0.7)
		rocha = rocha.lerp(rocha.lightened(0.18), _suave(0.3, 0.8, _n3.get_noise_2d(x * 0.7, h * 2.0) * 0.5 + 0.5) * 0.6)
		c = c.lerp(rocha, s)
		if neve_no_alto:
			c = c.lerp(Color(0.92, 0.94, 0.98), _suave(68.0, 92.0, h) * _suave(0.5, 0.78, ny))
	var fd := fenda_degelo(x, z)
	if fd > 0.0:  # o chão molhado em volta da fenda (relatório §251)
		c = c.lerp(c * FENDA_ESCURO, fd)
	if not gruta.is_empty() and _gr_caixa.has_point(Vector2(x, z)):
		# as paredes da gruta numa rocha só: o mapa de cor vem de cima, e numa parede em pé cada coluna dele (pela
		# altura e pelo ruído) virava uma lista do chão ao alto (relatório §348)
		var k := _gruta_k(x, z)
		if k > 0.0:
			c = c.lerp(cor_serra.lerp(cor_encosta, 0.45), _suave(0.97, 0.75, k) * _suave(0.0, 0.08, k))
	return c


## As texturas do chão em (x, z) (relatório §244), para o mapa de controle do Terrain3D: as camadas de `ChaoAlto` (0
## plano, 1 mancha, 2 cascalho, 3 rocha) pesadas pelas mesmas manchas do mapa de cor, e as duas mais fortes vão no
## ponto (a de baixo, a de cima e quanto da de cima). Devolve o inteiro do controle (sem o bit do autoshader).
## `mv`: as `manchas` do ponto, quando quem chama já tirou (o relevo do Terrain3D passa as mesmas ao `cor` e aqui, e
## poupa um ruído por ponto na carga).
func textura(x: float, z: float, h: float, ny: float, mv := Vector2(-1.0, 0.0)) -> int:
	var rmc := camadas(x, z, h, ny, mv)
	if rmc.x < 0.0:
		return 1  # o autoshader
	var r := rmc.x
	var m := rmc.y
	var c := rmc.z
	# as duas mais fortes entre o chão (plano, mancha ou cascalho) e a rocha
	var resto := 1.0 - r
	var chao := 1 if m >= c else 2
	var wc := resto * maxf(m, c)  # a mancha ou o cascalho
	var wp := resto - wc  # o plano
	var a := 0
	var wa := wp
	var b := chao
	var wb := wc
	if wc > wp:
		a = chao
		wa = wc
		b = 0
		wb = wp
	if r > wb:  # a rocha entra no lugar da mais fraca
		if r > wa:
			b = a
			wb = wa
			a = 3
			wa = r
		else:
			b = 3
			wb = r
	return (a << 27) | (b << 22) | (clampi(roundi(wb / maxf(wa + wb, 0.0001) * 255.0), 0, 255) << 14)


## O quanto um pé pesado afunda em cada camada do chão (0 plano, 1 mancha, 2 cascalho, 3 rocha; relatório §359): a
## areia, a neve e a lama marcam fundo; a terra seca rachada, as folhas e o musgo, menos; o cascalho, de leve; a
## rocha, nada.
const PEGADA := {
	"deserto": [1.0, 0.4, 0.25, 0.0],
	"gelo": [1.0, 0.85, 0.2, 0.0],
	"floresta": [0.65, 0.5, 0.25, 0.05],
	"alagado": [0.9, 1.0, 0.25, 0.0],
}


## O quanto um pé afunda no chão em (x, z): 0 (rocha, gelo liso, água) a 1 (areia, neve, lama), pelas mesmas camadas
## que o Terrain3D pinta ali (`camadas`).
func pegada(x: float, z: float) -> float:
	var t: Array = PEGADA.get(bioma, [])
	if t.is_empty():
		return 0.0
	var h := altura(x, z)
	if agua_nivel != -INF and h < agua_nivel + (0.1 if lagos_de_gelo else -0.05):
		return 0.0  # embaixo d'água, ou no gelo liso dos lagos
	var d := 0.6
	var nx := altura(x + d, z) - altura(x - d, z)
	var nz := altura(x, z + d) - altura(x, z - d)
	var ny := 2.0 * d / Vector3(nx, 2.0 * d, nz).length()
	var rmc := camadas(x, z, h, ny)
	if rmc.x < 0.0:
		return 0.0
	var resto := 1.0 - rmc.x
	var wc := resto * maxf(rmc.y, rmc.z)
	return (resto - wc) * float(t[0]) + wc * float(t[1] if rmc.y >= rmc.z else t[2]) + rmc.x * float(t[3])


## O peso das camadas do chão em (x, z): x a rocha, y a mancha, z o cascalho (o resto é o plano); x < 0 num bioma sem
## elas (o autoshader).
func camadas(x: float, z: float, h: float, ny: float, mv := Vector2(-1.0, 0.0)) -> Vector3:
	if mv.x < 0.0:
		mv = manchas(x, z)
	var mancha := mv.x
	var miuda := _n2.get_noise_2d(x * 2.3 + 40.0, z * 2.3) * 0.5 + 0.5
	var r := 0.0  # a rocha
	var m := 0.0  # a mancha
	var c := 0.0  # o cascalho
	match bioma:
		"deserto":
			r = smoothstep(0.86, 0.62, ny)
			m = smoothstep(0.35, 0.75, mancha) * 0.85
			# o cascalho no pé das encostas e em manchas miúdas
			c = maxf(smoothstep(0.985, 0.9, ny) * 0.75, smoothstep(0.6, 0.8, miuda) * 0.7)
			r = maxf(r, smoothstep(9.5, 13.0, h) * 0.55)  # o topo das mesas, de pedra
		"floresta":
			r = smoothstep(0.88, 0.66, ny)
			m = smoothstep(0.32, 0.6, mv.y * 0.5 + 0.5) * 0.9
			c = maxf(smoothstep(0.55, 0.75, miuda) * 0.8, smoothstep(0.98, 0.92, ny) * 0.5)
		"alagado":
			r = smoothstep(0.85, 0.62, ny)
			m = maxf(smoothstep(0.3, 0.8, mancha) * 0.7, 1.0 - smoothstep(agua_nivel - 0.1, agua_nivel + 0.6, h))  # lama molhada na beira
			c = maxf(smoothstep(0.62, 0.8, miuda) * 0.7, smoothstep(agua_nivel + 1.6, agua_nivel + 0.5, h) * smoothstep(agua_nivel - 0.4, agua_nivel + 0.2, h) * 0.8)
		"gelo":
			r = smoothstep(0.82, 0.58, ny)
			m = smoothstep(0.4, 0.8, mancha) * 0.8
			c = maxf(smoothstep(0.65, 0.82, miuda) * 0.6, smoothstep(0.95, 0.85, ny) * 0.7)
		_:
			return Vector3(-1.0, 0.0, 0.0)
	var fd := fenda_degelo(x, z)
	if fd > 0.0:  # o cascalho em volta da fenda (relatório §251); na floresta, a rocha de musgo (o cascalho são raízes)
		if bioma == "floresta":
			r = maxf(r, fd)
		else:
			c = maxf(c, fd)
			m *= 1.0 - fd
	r = maxf(r, smoothstep(18.0, 34.0, h))  # a serra
	return Vector3(r, m, c)


## As manchas de um ponto, o ruído que o `cor` e o `textura` usam: x a mancha grande, y as folhas caídas da floresta.
func manchas(x: float, z: float) -> Vector2:
	return Vector2(_n3.get_noise_2d(x * 3.1, z * 3.1) * 0.5 + 0.5,
		_n2.get_noise_2d(x * 0.6 + 50.0, z * 0.6) if bioma == "floresta" else 0.0)


func _cor_chao(x: float, z: float, h: float, ny: float, mv := Vector2(-1.0, 0.0)) -> Color:
	if mv.x < 0.0:
		mv = manchas(x, z)
	var mancha := mv.x
	match bioma:
		"padrao":
			var c := cor_plano
			c = c.lerp(cor_baixo, 1.0 - _suave(0.5, 6.0, h))
			return c.lerp(cor_encosta, _suave(0.9, 0.7, ny))
		"deserto":
			var c := cor_plano.lerp(cor_mancha, _suave(0.35, 0.75, mancha) * 0.6)
			# manchas grandes, de uns 120 m (doc §122, a J3): areia mais clara e quente numas, mais escura noutras
			var grande := _ns.get_noise_2d(x * 0.4, z * 0.4)
			c = c.lerp(cor_plano.lightened(0.22).lerp(Color(0.9, 0.64, 0.46), 0.3), _suave(0.08, 0.4, grande) * 0.8)
			c = c.lerp(cor_mancha.darkened(0.2), _suave(-0.1, -0.4, grande) * 0.65)
			# faixas de vento: de uns 200 m na direção dele e uns 10 m de lado, areia mais clara
			var u := x * cos(_vento) + z * sin(_vento)
			var v := -x * sin(_vento) + z * cos(_vento)
			c = c.lerp(c.lightened(0.16), _suave(0.15, 0.5, _n2.get_noise_2d(u * 0.3, v * 6.0)) * 0.6)
			c = c.lerp(cor_alto, _suave(9.0, 14.0, h))  # o topo das mesas
			return c.lerp(cor_encosta, _suave(0.85, 0.6, ny))
		"floresta":
			var c := cor_plano.lerp(cor_mancha, _suave(0.3, 0.8, mancha) * 0.7)
			c = c.lerp(cor_baixo, 1.0 - _suave(1.0, 5.0, h))
			# a segunda camada (doc §123, a J6), por cima da terra baixa (a base fica nela): placas de musgo de borda
			# nítida, de uns 50 m, e folhas caídas em manchas
			c = c.lerp(Color(0.15, 0.3, 0.27), _suave(0.1, 0.2, _ns.get_noise_2d(x * 0.9, z * 0.9)) * 0.7)
			c = c.lerp(Color(0.36, 0.24, 0.22), _suave(0.32, 0.44, mv.y) * 0.45)
			# e musgo miúdo, de uns 10 m, em todo canto (perto da base também)
			c = c.lerp(Color(0.17, 0.32, 0.28), _suave(0.25, 0.4, _n2.get_noise_2d(x * 1.8, z * 1.8 + 90.0)) * 0.55)
			c = c.lerp(cor_alto, _suave(9.0, 13.0, h) * 0.5)
			return c.lerp(cor_encosta, _suave(0.88, 0.65, ny))
		"alagado":
			var c := cor_plano.lerp(cor_mancha, _suave(0.3, 0.8, mancha) * 0.6)
			c = c.lerp(cor_baixo, 1.0 - _suave(agua_nivel + 0.2, agua_nivel + 1.6, h))  # lama na beira
			c = c.lerp(cor_lago, 1.0 - _suave(agua_nivel - 0.3, agua_nivel + 0.05, h))
			c = c.lerp(cor_alto, _suave(5.0, 8.0, h) * 0.6)
			return c.lerp(cor_encosta, _suave(0.85, 0.6, ny))
		"gelo":
			var c := cor_plano.lerp(cor_mancha, _suave(0.4, 0.85, mancha) * 0.5)
			c = c.lerp(cor_lago, 1.0 - _suave(agua_nivel + 0.02, agua_nivel + 0.4, h))  # gelo liso dos lagos
			c = c.lerp(cor_alto, _suave(10.0, 16.0, h))
			return c.lerp(cor_encosta, _suave(0.8, 0.55, ny))
	return cor_plano


## O sol no céu (`ceu.gdshader`, relatório §354): a direção, a cor e a força da luz `luz`, que o céu não lê sozinho.
## Chamar quando a luz muda (a `DiaNoite` chama a cada `PASSO` s): cada chamada refaz o reflexo do céu.
static func ceu_sol(mat: Material, luz: DirectionalLight3D) -> void:
	if not (mat is ShaderMaterial) or luz == null:
		return
	var sm := mat as ShaderMaterial
	sm.set_shader_parameter("sol_dir", luz.global_basis.z.normalized())
	sm.set_shader_parameter("sol_cor", luz.light_color)
	sm.set_shader_parameter("sol_energia", luz.light_energy if luz.is_visible_in_tree() else 0.0)


## O material do céu (`ceu.gdshader`) com as cores, as luas e o anel deste planeta. `espaco` tira o ar (a órbita
## e o alto da descida).
func material_ceu(espaco := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/mundo/ceu.gdshader")
	mat.set_shader_parameter("topo", ceu_topo)
	mat.set_shader_parameter("horizonte", ceu_horizonte)
	mat.set_shader_parameter("chao_horizonte", chao_horizonte)
	mat.set_shader_parameter("chao_fundo", chao_fundo)
	mat.set_shader_parameter("espaco", espaco)
	mat.set_shader_parameter("estrelas", estrelas)
	var dirs := PackedVector3Array()
	var cores := PackedVector4Array()
	var raios := PackedFloat32Array()
	for k in 3:
		if k < luas.size():
			var l: Dictionary = luas[k]
			var c: Color = l["cor"]
			dirs.append(l["dir"])
			cores.append(Vector4(c.r, c.g, c.b, float(l["faixas"])))
			raios.append(float(l["raio"]))
		else:
			dirs.append(Vector3.UP)
			cores.append(Vector4.ZERO)
			raios.append(0.0)
	mat.set_shader_parameter("luas", luas.size())
	mat.set_shader_parameter("lua_dir", dirs)
	mat.set_shader_parameter("lua_cor", cores)
	mat.set_shader_parameter("lua_raio", raios)
	mat.set_shader_parameter("anel", aneis)
	mat.set_shader_parameter("nebulosa", orbita.get("atmosfera", Color(0.25, 0.12, 0.3)).darkened(0.6))
	return mat


# ---------------------------------------------------------------- a montagem

func _montar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_n1 = FastNoiseLite.new()
	_n2 = FastNoiseLite.new()
	_n3 = FastNoiseLite.new()
	_ns = FastNoiseLite.new()
	_ns.frequency = 0.02
	_ns.fractal_octaves = 2
	_nm = FastNoiseLite.new()
	_nm.frequency = 0.0055
	_nm.fractal_octaves = 5
	if bioma == "padrao":
		_n1.seed = 7
		_n1.frequency = 0.012
		_n1.fractal_octaves = 4
		_n3.seed = 11
		_n3.frequency = 0.02
		_ns.seed = 13
		_nm.seed = 17
		cor_serra = Color(0.34, 0.27, 0.22)
		neve_no_alto = true
		_sortear_ninhos_e_lugares()
		_preparar_serra()
		orbita = _orbita_padrao()
		return
	_sortear_ninhos_e_lugares()
	_preparar_pontos()
	_n1.seed = rng.randi()
	_n2.seed = rng.randi()
	_n3.seed = rng.randi()
	_ns.seed = rng.randi()
	_nm.seed = rng.randi()
	_vento = rng.randf() * TAU
	nome = _nome(rng)
	luas.clear()
	match bioma:
		"deserto":
			_n1.frequency = 0.008
			_n1.fractal_octaves = 3
			_n2.frequency = 0.015
			_n3.frequency = 0.006
			_n3.fractal_octaves = 2
			cor_plano = _variar(rng, Color(0.66, 0.38, 0.22), 0.04)
			cor_mancha = _variar(rng, Color(0.55, 0.27, 0.16), 0.04)
			cor_alto = Color(0.5, 0.3, 0.22)
			cor_encosta = Color(0.32, 0.17, 0.12)
			ceu_topo = _variar(rng, Color(0.36, 0.3, 0.38), 0.03)
			ceu_horizonte = _variar(rng, Color(0.92, 0.62, 0.45), 0.03)
			chao_horizonte = ceu_horizonte.darkened(0.1)
			chao_fundo = Color(0.3, 0.18, 0.12)
			nevoa = ceu_horizonte.lerp(Color(0.8, 0.55, 0.4), 0.4)
			nevoa_densidade = 0.0018
			altura_serra = 95.0
			cor_serra = _variar(rng, Color(0.5, 0.26, 0.16), 0.03)
			sol_cor = Color(1.0, 0.9, 0.75)
			sol_energia = 1.9
			sol_rotacao = Vector3(-rng.randf_range(35.0, 55.0), rng.randf_range(0.0, 360.0), 0.0)
			ambiente = 0.75
			poeira = 1.0
			luas.append({"dir": _dir_ceu(rng, 20.0, 45.0), "raio": 0.16, "cor": Color(0.9, 0.82, 0.75), "faixas": 0.0})
			if rng.randf() < 0.6:
				luas.append({"dir": _dir_ceu(rng, 10.0, 30.0), "raio": 0.05, "cor": Color(0.75, 0.68, 0.7), "faixas": 0.0})
		"floresta":
			_n1.frequency = 0.01
			_n1.fractal_octaves = 4
			_n2.frequency = 0.05
			_n3.frequency = 0.012
			cor_plano = _variar(rng, Color(0.24, 0.16, 0.3), 0.03)  # musgo roxo
			cor_mancha = _variar(rng, Color(0.12, 0.26, 0.24), 0.03)  # musgo verde-azulado
			cor_baixo = Color(0.16, 0.1, 0.16)
			cor_alto = Color(0.3, 0.3, 0.22)
			cor_encosta = Color(0.16, 0.14, 0.15)
			ceu_topo = _variar(rng, Color(0.12, 0.28, 0.32), 0.03)
			ceu_horizonte = _variar(rng, Color(0.55, 0.75, 0.62), 0.03)
			chao_horizonte = ceu_horizonte.darkened(0.2)
			chao_fundo = Color(0.12, 0.14, 0.12)
			nevoa = ceu_horizonte.lerp(Color(0.4, 0.6, 0.55), 0.5)
			nevoa_densidade = 0.0024
			altura_serra = 85.0
			cor_serra = Color(0.2, 0.18, 0.22)
			_nm.fractal_octaves = 3  # morros redondos
			sol_cor = Color(0.95, 1.0, 0.85)
			sol_energia = 1.5
			sol_rotacao = Vector3(-rng.randf_range(40.0, 60.0), rng.randf_range(0.0, 360.0), 0.0)
			ambiente = 0.7
			esporos = 1.0
			# um gigante gasoso com anel no céu
			luas.append({"dir": _dir_ceu(rng, 25.0, 50.0), "raio": 0.3, "cor": _variar(rng, Color(0.85, 0.72, 0.5), 0.05), "faixas": 1.0})
			aneis = rng.randf_range(0.25, 0.6)
		"alagado":
			_n1.frequency = 0.009
			_n1.fractal_octaves = 4
			_n2.frequency = 0.035
			_n3.frequency = 0.015
			agua_nivel = -0.8
			cor_plano = _variar(rng, Color(0.2, 0.27, 0.2), 0.03)
			cor_mancha = _variar(rng, Color(0.28, 0.3, 0.16), 0.03)
			cor_baixo = Color(0.17, 0.15, 0.12)  # lama
			cor_lago = Color(0.12, 0.14, 0.12)
			cor_alto = Color(0.3, 0.32, 0.3)
			cor_encosta = Color(0.16, 0.17, 0.17)
			ceu_topo = _variar(rng, Color(0.2, 0.22, 0.28), 0.02)
			ceu_horizonte = _variar(rng, Color(0.45, 0.5, 0.52), 0.02)
			chao_horizonte = ceu_horizonte.darkened(0.15)
			chao_fundo = Color(0.12, 0.13, 0.13)
			# a névoa mais clara e um pouco mais rala (doc §120, a J4): as silhuetas escuras saem dela, em vez de
			# afundarem num cinza do mesmo tom
			nevoa = ceu_horizonte.lerp(Color(0.74, 0.78, 0.8), 0.45)
			nevoa_densidade = 0.0033
			altura_serra = 65.0
			cor_serra = Color(0.22, 0.25, 0.24)
			_nm.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			sol_cor = Color(0.85, 0.92, 1.0)
			sol_energia = 1.0
			sol_rotacao = Vector3(-rng.randf_range(45.0, 65.0), rng.randf_range(0.0, 360.0), 0.0)
			ambiente = 1.8  # era 1,0: o chão verde-escuro sumia na sombra (doc §120)
			chuva = 1.0
			# o chão mais claro (doc §120): a lama e o capim, que no céu cinza viravam quase preto
			cor_plano = cor_plano.lightened(0.2)
			cor_mancha = cor_mancha.lightened(0.14)
		"gelo":
			_n1.frequency = 0.007
			_n1.fractal_octaves = 4
			_n2.frequency = 0.02
			_n3.frequency = 0.01
			agua_nivel = -0.6
			lagos_de_gelo = true
			cor_plano = _variar(rng, Color(0.78, 0.82, 0.88), 0.02)
			cor_mancha = _variar(rng, Color(0.62, 0.7, 0.82), 0.03)
			cor_lago = Color(0.45, 0.62, 0.78)
			cor_alto = Color(0.92, 0.94, 0.97)
			cor_encosta = Color(0.3, 0.32, 0.4)
			ceu_topo = _variar(rng, Color(0.14, 0.18, 0.42), 0.03)
			ceu_horizonte = _variar(rng, Color(0.72, 0.78, 0.92), 0.02)
			chao_horizonte = ceu_horizonte.darkened(0.1)
			chao_fundo = Color(0.4, 0.45, 0.55)
			nevoa = ceu_horizonte
			nevoa_densidade = 0.0016
			altura_serra = 130.0
			cor_serra = Color(0.36, 0.4, 0.5)
			neve_no_alto = true
			_nm.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			sol_cor = Color(0.85, 0.9, 1.0)
			sol_energia = 1.4
			sol_rotacao = Vector3(-rng.randf_range(18.0, 30.0), rng.randf_range(0.0, 360.0), 0.0)
			ambiente = 0.9
			neve = 1.0
			luas.append({"dir": _dir_ceu(rng, 15.0, 40.0), "raio": 0.12, "cor": Color(0.8, 0.85, 0.95), "faixas": 0.0})
			luas.append({"dir": _dir_ceu(rng, 25.0, 55.0), "raio": 0.07, "cor": Color(0.95, 0.75, 0.65), "faixas": 0.0})
	_preparar_serra()
	_preparar_gruta()
	orbita = _orbita(rng)


## Os ninhos e os lugares deste planeta (doc §37), de um sorteio só deles (o resto do planeta não muda).
## Os ninhos: cinco em volta da base, a 165 a 225 m, um em cada quinto do círculo. Os lugares: seis perto, oito no
## meio e dez longe, até perto do pé da serra, valendo mais quanto mais longe.
func _sortear_ninhos_e_lugares() -> void:
	_sortear_vales_e_bracos()
	var r := RandomNumberGenerator.new()
	r.seed = semente * 977 + 41
	var ocupado: Array[Vector2] = []
	for j in Base.JAZIDAS:
		ocupado.append(Vector2(j[0], j[1]))
	for f in Base.FISSURAS:
		ocupado.append(Vector2(f[0], f[1]))
	ninhos.clear()
	_bocas.clear()
	var tipos: Array = TIPOS_NINHO.get(bioma, TIPOS_NINHO["padrao"])
	var a0 := r.randf() * TAU
	var t0 := r.randi() % tipos.size()
	for k in NINHOS:
		var p := Vector2.ZERO
		for tenta in 30:
			var a := a0 + k * TAU / NINHOS + r.randf_range(-0.3, 0.3)
			p = Vector2(cos(a), sin(a)) * r.randf_range(NINHO_R.x, NINHO_R.y)
			if _livre(p, ocupado, 40.0):
				break
		var tipo: String = tipos[(t0 + k) % tipos.size()]
		var ang := r.randf() * TAU
		var bocas: Array[Vector2] = []
		match tipo:
			"toca":
				bocas.append(p)
				_bocas.append([p.x, p.y, 4.6, 9.5])
			"colmeia":
				for b in 3:
					var ab := ang + b * TAU / 3.0
					bocas.append(p + Vector2(cos(ab), sin(ab)) * 5.4)
			"planta":
				for b in 2:
					var ab := ang + 0.6 + b * PI
					var q := p + Vector2(cos(ab), sin(ab)) * 4.4
					bocas.append(q)
					_bocas.append([q.x, q.y, 2.4, 4.6])
		ninhos.append({"pos": p, "tipo": tipo, "ang": ang, "bocas": bocas})
		ocupado.append(p)
	lugares.clear()
	# (até a §194 havia uma faixa além do território, com um lugar no fim de cada vale fundo da serra, doc §124; a
	# sonda tirava todos)
	for f: Array in FAIXAS:
		var feitos := 0
		var tentativas := 600
		var ate := float(f[2])
		while feitos < int(f[0]) and tentativas > 0:
			tentativas -= 1
			var a := r.randf() * TAU
			var d := sqrt(r.randf_range(float(f[1]) * float(f[1]), ate * ate))  # por área
			var p := Vector2(cos(a), sin(a)) * d
			if d > _pe_sem_ruido(a) - 60.0:
				continue
			if not _livre(p, ocupado, 35.0):
				continue
			var longe_dos_lugares := true
			for l: Array in lugares:
				if Vector2(l[0], l[1]).distance_to(p) < float(f[5]):
					longe_dos_lugares = false
					break
			if not longe_dos_lugares:
				continue
			var dados := int(lerpf(float(f[3]), float(f[4]), clampf((d - float(f[1])) / (float(f[2]) - float(f[1])), 0.0, 1.0)))
			lugares.append([p.x, p.y, "pedra", dados, "achado"])
			feitos += 1
	_familias(r)
	for l: Array in lugares:
		ocupado.append(Vector2(l[0], l[1]))
	_sortear_anel_de_fora(ocupado)


## O bioma dos lugares (o "padrao" dos testes usa os do deserto).
func bioma_lugares() -> String:
	return bioma if DIFICIL.has(bioma) else "deserto"


## A família e o tipo de cada lugar (docs/VISUAL-LUGARES.md §10, L1), do mesmo sorteio das posições:
##   - as seis perguntas: a difícil do bioma no lugar mais longe; das outras cinco, pelo menos duas perto (a menos de
##     `MARCO_DE` m, os níveis 1 e 2), para a ficha começar cedo;
##   - os dois marcos (a nave de quem veio antes e o do bioma): a mais de `MARCO_DE` m e a `MARCOS_LONGE` m um do outro;
##   - os achados: o resto, passando pelos cinco tipos do bioma.
func _familias(r: RandomNumberGenerator) -> void:
	var b := bioma_lugares()
	var livres: Array = []
	for k in lugares.size():
		if _dist_lugar(k) <= LUGARES_ATE:
			livres.append(k)
	livres.sort_custom(func(a: int, c: int) -> bool: return _dist_lugar(a) < _dist_lugar(c))
	var por := {}  # índice -> [família, tipo]
	if not livres.is_empty():
		por[livres.pop_back()] = ["pergunta", DIFICIL[b]]
	var marcos: Array = MARCOS[b]
	for tipo: String in [marcos[1], marcos[0]]:
		var cand := livres.filter(func(k: int) -> bool: return _dist_lugar(k) >= MARCO_DE and _longe_dos_marcos(k, por))
		if cand.is_empty():
			cand = livres.filter(func(k: int) -> bool: return _dist_lugar(k) >= MARCO_DE)
		if cand.is_empty() or livres.size() < 6:
			break
		var km: int = cand[r.randi() % cand.size()]
		por[km] = ["marco", tipo]
		livres.erase(km)
	var outras: Array = PERGUNTAS.filter(func(t: String) -> bool: return t != DIFICIL[b])
	_embaralhar(outras, r)
	var perto := livres.filter(func(k: int) -> bool: return _dist_lugar(k) < MARCO_DE)
	for i in outras.size():
		var cand: Array = perto if i < 2 and not perto.is_empty() else livres
		if cand.is_empty():
			break
		var kp: int = cand[r.randi() % cand.size()]
		por[kp] = ["pergunta", outras[i]]
		livres.erase(kp)
		perto.erase(kp)
	var achados: Array = (ACHADOS[b] as Array).duplicate()
	_embaralhar(achados, r)
	for i in livres.size():
		por[livres[i]] = ["achado", achados[i % achados.size()]]
	for k: int in por:
		lugares[k][2] = por[k][1]
		lugares[k][4] = por[k][0]
	_cofre(por)


## Troca um dos achados longe da base pelo cofre (relatório §325); sem achado longe, o mais longe deles.
func _cofre(por: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semente * 613 + 211
	var achados: Array = por.keys().filter(func(k: int) -> bool: return por[k][0] == "achado")
	if achados.is_empty():
		return
	var cand := achados.filter(func(k: int) -> bool: return _dist_lugar(k) >= MARCO_DE and _longe_dos_marcos_de(k, por, COFRE_LONGE))
	if cand.is_empty():
		cand = achados.filter(func(k: int) -> bool: return _dist_lugar(k) >= MARCO_DE)
	if cand.is_empty():
		achados.sort_custom(func(a: int, c: int) -> bool: return _dist_lugar(a) > _dist_lugar(c))
		cand = [achados[0]]
	var k: int = cand[r.randi() % cand.size()]
	lugares[k][2] = "cofre"
	lugares[k][4] = "cofre"


func _dist_lugar(k: int) -> float:
	return Vector2(lugares[k][0], lugares[k][1]).length()


func _longe_dos_marcos(k: int, por: Dictionary) -> bool:
	return _longe_dos_marcos_de(k, por, MARCOS_LONGE)


func _longe_dos_marcos_de(k: int, por: Dictionary, d: float) -> bool:
	var p := Vector2(lugares[k][0], lugares[k][1])
	for j: int in por:
		if por[j][0] == "marco" and p.distance_to(Vector2(lugares[j][0], lugares[j][1])) < d:
			return false
	return true


func _embaralhar(a: Array, r: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## As jazidas e as fissuras do anel de fora (doc §72): uma jazida em cada quarto da volta, de `Num.ANEL_FORA.x` a
## `.y` m, e as fissuras soltas, a 45 m de tudo o que já está no mapa.
func _sortear_anel_de_fora(ocupado: Array[Vector2]) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semente * 613 + 97
	jazidas_longe.clear()
	fissuras_longe.clear()
	var a0 := r.randf() * TAU
	for k in Num.JAZIDAS_LONGE:
		for tenta in 80:
			var a := a0 + k * TAU / Num.JAZIDAS_LONGE + r.randf_range(-0.6, 0.6)
			var d := sqrt(r.randf_range(Num.ANEL_FORA.x * Num.ANEL_FORA.x, Num.ANEL_FORA.y * Num.ANEL_FORA.y))
			var p := Vector2(cos(a), sin(a)) * d
			if _livre(p, ocupado, 45.0):
				jazidas_longe.append([p.x, p.y, Num.JAZIDA_LONGE])
				ocupado.append(p)
				break
	for k in Num.FISSURAS_LONGE:
		for tenta in 80:
			var a := r.randf() * TAU
			var d := sqrt(r.randf_range(Num.FISSURA_FORA.x * Num.FISSURA_FORA.x, Num.FISSURA_FORA.y * Num.FISSURA_FORA.y))
			var p := Vector2(cos(a), sin(a)) * d
			if _livre(p, ocupado, 45.0) and _seco(p, 12.0):  # (a fenda dentro de um lago: relatório §251)
				fissuras_longe.append([p.x, p.y])
				ocupado.append(p)
				break
	_preparar_fendas()


# ---------------------------------------------------------------- a fenda das fissuras (relatório §251)

## A fissura é uma fenda de 16 m (tools/fissura_alta.py, o caminho A): a vala rasa no relevo, aqui, e a boca funda no
## modelo (assets/fissura/fenda.glb), com o Terrain3D furado em cima dela (`fenda_furo`). A linha é a da folha: a
## mesma Catmull-Rom de 90 pontos pelos `FENDA_PONTOS`, no espaço do modelo (x ao longo, z de lado), girada `ang`.
const FENDA_PONTOS: Array[Vector2] = [Vector2(-7.8, 0.3), Vector2(-5.9, -0.25), Vector2(-3.9, 0.35), Vector2(-1.8, -0.3),
	Vector2(0.3, 0.25), Vector2(2.4, -0.4), Vector2(4.5, 0.25), Vector2(6.5, -0.2), Vector2(8.3, 0.15)]
const FENDA_N := 90
const FENDA_R := 20.0  # (a vala, o furo e o chão molhado ficam a menos disso do meio)
const FENDA_ESCURO := 0.6  # a cor do chão molhado em volta (o mapa de cor do Terrain3D vezes isto)
## [x, z, ang] de cada fissura: as da `Base` e as do anel de fora.
var fendas: Array = []
var _fenda_linha := PackedVector2Array()
var _fenda_xs := PackedFloat32Array()
var _fenda_u := PackedFloat32Array()
## Uma grade de 8 m do mapa todo: as fendas (um bit cada) a menos de `FENDA_R` da célula. O relevo, a cor e as
## camadas do chão perguntam por cada ponto (1,4 milhão), e só os das caixas das fendas fazem a conta.
const GRADE_FENDA := 8.0
const GRADE_FENDA_N := 280
const GRADE_FENDA_0 := -1120.0
var _grade_fenda := PackedInt32Array()


func _preparar_fendas() -> void:
	if _fenda_linha.is_empty():
		var p: Array[Vector2] = [FENDA_PONTOS[0] * 2.0 - FENDA_PONTOS[1]]
		p.append_array(FENDA_PONTOS)
		p.append(FENDA_PONTOS[-1] * 2.0 - FENDA_PONTOS[-2])
		var seg := p.size() - 3
		for i in FENDA_N:
			var uu := float(i) / (FENDA_N - 1) * seg
			var k := mini(int(uu), seg - 1)
			var t := uu - k
			var p0 := p[k]
			var p1 := p[k + 1]
			var p2 := p[k + 2]
			var p3 := p[k + 3]
			_fenda_linha.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
		var soma := 0.0
		for i in FENDA_N:
			if i > 0:
				soma += _fenda_linha[i].distance_to(_fenda_linha[i - 1])
			_fenda_u.append(soma)
			_fenda_xs.append(_fenda_linha[i].x)
		for i in FENDA_N:
			_fenda_u[i] /= soma
	fendas.clear()
	_grade_fenda = PackedInt32Array()
	_grade_fenda.resize(GRADE_FENDA_N * GRADE_FENDA_N)
	var todas: Array = Base.FISSURAS + fissuras_longe
	for k in todas.size():
		var f: Array = todas[k]
		var r := RandomNumberGenerator.new()
		r.seed = hash(Vector2i(roundi(float(f[0]) * 10.0), roundi(float(f[1]) * 10.0)))
		fendas.append([float(f[0]), float(f[1]), r.randf() * PI])
		var i0 := clampi(int((float(f[0]) - FENDA_R - GRADE_FENDA_0) / GRADE_FENDA), 0, GRADE_FENDA_N - 1)
		var i1 := clampi(int((float(f[0]) + FENDA_R - GRADE_FENDA_0) / GRADE_FENDA), 0, GRADE_FENDA_N - 1)
		var j0 := clampi(int((float(f[1]) - FENDA_R - GRADE_FENDA_0) / GRADE_FENDA), 0, GRADE_FENDA_N - 1)
		var j1 := clampi(int((float(f[1]) + FENDA_R - GRADE_FENDA_0) / GRADE_FENDA), 0, GRADE_FENDA_N - 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				_grade_fenda[j * GRADE_FENDA_N + i] |= 1 << k


func _bits_fenda(x: float, z: float) -> int:
	var i := int((x - GRADE_FENDA_0) * (1.0 / GRADE_FENDA))
	var j := int((z - GRADE_FENDA_0) * (1.0 / GRADE_FENDA))
	if i < 0 or j < 0 or i >= GRADE_FENDA_N or j >= GRADE_FENDA_N or _grade_fenda.is_empty():
		return 0
	return _grade_fenda[j * GRADE_FENDA_N + i]


## O furo das fendas num material com o `fendas.gdshaderinc` (o gelo e a água dos lagos).
func furar_fendas(mat: ShaderMaterial) -> void:
	var fs: Array[Vector4] = []
	for f: Array in fendas:
		if fs.size() < 8:
			fs.append(Vector4(float(f[0]), float(f[1]), cos(float(f[2])), sin(float(f[2]))))
	mat.set_shader_parameter("fendas", fs)
	mat.set_shader_parameter("n_fendas", fs.size())


## O ângulo da fissura em (x, z) (a `Base` gira o modelo por ele); 0 se não tem.
func fenda_ang(x: float, z: float) -> float:
	for f: Array in fendas:
		if absf(float(f[0]) - x) < 0.5 and absf(float(f[1]) - z) < 0.5:
			return f[2]
	return 0.0


## A vala da fenda em (x, z): o quanto o chão desce (negativo). `Base` deita o modelo em `altura - fenda`.
func fenda(x: float, z: float) -> float:
	var bf := _bits_fenda(x, z)
	return _fenda_vala(x, z, bf) if bf != 0 else 0.0


## Se o ponto (x, z) do terreno sai (o furo do Terrain3D em cima da boca): os triângulos de cada ponto furado somem, e
## a boca fica limpa se todo ponto a até 0,71 m dela (meia diagonal do metro) sai.
func fenda_furo(x: float, z: float) -> bool:
	var q := _fenda_local(x, z, -1)
	if q.x < 0.0:
		return false
	var a := _fenda_afina(q.y)
	return a > 0.12 and q.x < 0.08 + 0.55 * a + 0.3 * a + 0.72


## O chão molhado em volta da fenda, de 0 a 1: o Terrain3D pinta o cascalho do bioma e escurece a cor (`textura` e
## `cor`). Inteiro até passar a saia do modelo (o degelo, `raio_degelo` da folha: até uns 5,4 m da linha), e some
## em 2,8 m, com a borda torta.
func fenda_degelo(x: float, z: float) -> float:
	var bf := _bits_fenda(x, z)
	if bf == 0:
		return 0.0
	var q := _fenda_local(x, z, bf)
	if q.x < 0.0:
		return 0.0
	var r := 5.4 + 0.9 * _fenda_afina(q.y) + 0.8 * _n2.get_noise_2d(x * 1.9 + 300.0, z * 1.9)
	return 1.0 - smoothstep(r, r + 2.8, q.x)


## A vala: a conta do `vala_a` da folha (sem o relevo miúdo).
func _fenda_vala(x: float, z: float, bits: int) -> float:
	var q := _fenda_local(x, z, bits)
	if q.x < 0.0:
		return 0.0
	var a := _fenda_afina(q.y)
	var b := 0.08 + 0.55 * a
	return -0.45 * a * (1.0 - smoothstep(b * 0.9, 0.9 + 1.5 * a, q.x))


func _fenda_afina(u: float) -> float:
	return pow(sin(PI * clampf(u, 0.0, 1.0)), 0.7)


## (distância à linha, u de 0 a 1) do ponto (x, z) na fenda mais perto das `bits` (-1: todas); x < 0 longe de todas.
func _fenda_local(x: float, z: float, bits: int) -> Vector2:
	for k in fendas.size():
		if bits != -1 and (bits & (1 << k)) == 0:
			continue
		var f: Array = fendas[k]
		var dx := x - float(f[0])
		var dz := z - float(f[1])
		if absf(dx) > FENDA_R or absf(dz) > FENDA_R:
			continue
		# no espaço do modelo (o nó girado `ang` em y): a inversa da rotação
		var c := cos(float(f[2]))
		var s := sin(float(f[2]))
		var lx := dx * c - dz * s
		var lz := dx * s + dz * c
		if absf(lz) > 10.5 or lx < -18.5 or lx > 19.0:
			continue
		var i0 := _fenda_xs.bsearch(lx)
		var melhor := INF
		var um := 0.0
		for i in range(maxi(0, i0 - 16), mini(FENDA_N - 1, i0 + 16)):
			var pa := _fenda_linha[i]
			var ab := _fenda_linha[i + 1] - pa
			var ap := Vector2(lx, lz) - pa
			var t := clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)
			var d2 := (ap - ab * t).length_squared()
			if d2 < melhor:
				melhor = d2
				um = _fenda_u[i] + (_fenda_u[i + 1] - _fenda_u[i]) * t
		return Vector2(sqrt(melhor), um)
	return Vector2(-1.0, 0.0)


## Se o chão em volta de `p` (até `raio`) fica 0,6 m acima dos lagos (a água ou o gelo).
func _seco(p: Vector2, raio: float) -> bool:
	if agua_nivel == -INF:
		return true
	for k in 9:
		var q := p + (Vector2.from_angle(k * TAU / 8.0) * raio if k < 8 else Vector2.ZERO)
		if altura(q.x, q.y) < agua_nivel + 0.6:
			return false
	return true


func _livre(p: Vector2, ocupado: Array[Vector2], dist: float) -> bool:
	for o in ocupado:
		if o.distance_to(p) < dist:
			return false
	return true


# ---------------------------------------------------------------- a gruta do cofre (relatório §348, §349)

## A gruta do cofre (relatório §348, refeita no §349 pelo estudo dele e no §350 pelo teste dele): uma fenda estreita
## e alta no pé do paredão da serra, um corredor longo em S coberto de pedra, que corre por dentro da serra, e um
## salão redondo com cúpula fechada, onde a colônia vive e o cofre do povo antigo fica num monte, no escuro. Tudo num
## nível só, o da planície: o chão é o relevo, e a sonda, os insetos e o drone andam nele como em qualquer lugar. O
## teto do corredor e a cúpula são modelos (`Gruta`), com colisão para a câmera. Dois cortes na parede do corredor
## coberto levam a túneis curtos de onde as ondas do estudo saem andando. A gruta fica onde cabe na grade do enxame
## (`Base.LADO`), o mais perto da direção em que o cofre foi sorteado, e o corredor do território até a fenda fica
## aberto aos insetos (`Jogo._fechar_serra`). No relevo de sempre (o das baterias) não há.
const GRUTA_FENDA := 5.0  # meia largura do chão da fenda, até o teto começar
const GRUTA_LARGO := 6.0  # meia largura do chão do corredor coberto
const GRUTA_PAREDE_FENDA := 2.0  # da beira do chão ao alto da parede, na fenda (quase em pé)
const GRUTA_PAREDE := 3.0  # no corredor e no salão
const GRUTA_CAMARA := 22.0  # o raio do chão do salão
const GRUTA_ANTES := 10.0  # a vala começa tanto antes do pé da serra
const GRUTA_TETO := 9.5  # o teto do corredor acima do chão, no meio (nas paredes, mais baixo: `Gruta`)
const GRUTA_GROSSO := 2.5  # a pedra em cima do teto, no mínimo
const GRUTA_ARCO := 3.8  # o teto do corredor desce tanto do meio até a ponta da laje
const GRUTA_CUPULA := 17.0  # o alto da cúpula do salão, no meio
const GRUTA_CUPULA_BEIRA := 10.5  # a cúpula em cima da beira do chão do salão
const GRUTA_MONTE := 1.2  # o monte do cofre: a altura no meio
const GRUTA_MONTE_R := 7.0  # e o raio
const GRUTA_CORTES: Array[float] = [0.36, 0.7]  # onde ficam os cortes, na fração do corredor coberto
const GRUTA_CORTE_LARGO := 3.0  # meia largura do chão do túnel do corte (6 m: a grade de 2 m do enxame o vê)
const GRUTA_CORTE_PAREDE := 2.0
const GRUTA_CORTE_BOCA := 2.5  # a boca do corte abre em funil: tanto a mais de meia largura na parede do corredor (§351)
const GRUTA_CORTE_BOCA_FUNDO := 4.5  # m da beira do chão do corredor até onde o funil fecha no túnel
const GRUTA_UNIAO := 1.2  # o arredondamento (em rampas) na união do corredor com os cortes
const GRUTA_CORTE_FUNDO := 8.0  # m do túnel, da beira do chão do corredor até o fundo
const GRUTA_CORTE_TETO := 5.5  # o teto do túnel, no meio
const GRUTA_CORPO := 1.9  # a sonda anda até tanto antes da beira do chão
const GRUTA_COBERTO_MIN := 55.0  # m de corredor coberto, no mínimo
const GRUTA_VALA_MAX := 45.0  # m de vala aberta, no máximo, até o corredor coberto
const GRUTA_TOTAL_MAX := 175.0  # m do começo da vala ao meio do salão, no máximo (onde a serra recua, o caminho estica)
const GRUTA_N := 120  # pontos da linha do meio
const GRUTA_FOLGA_GRADE := 6.0  # m da borda da grade do enxame
## O caminho da linha do meio em (metros pelo pé da serra para o lado da curva, metros para dentro do pé): entra
## reto pela fenda, dobra para um lado e corre por dentro da serra num S largo, uns 70 m, e acaba no meio do salão
## (no §349 o corredor coberto tinha 22 m; ele pediu o triplo).
const GRUTA_CAMINHO: Array[Vector2] = [Vector2(0.0, -GRUTA_ANTES), Vector2(0.0, 0.0), Vector2(0.0, 9.0),
	Vector2(3.0, 17.0), Vector2(11.0, 22.0), Vector2(23.0, 25.0), Vector2(36.0, 23.0), Vector2(49.0, 26.0),
	Vector2(61.0, 30.0), Vector2(70.0, 36.0), Vector2(75.0, 44.0), Vector2(77.0, 66.0)]
## O caminho de quando o de cima não cabe em lugar nenhum (relatório §352): para a serra que sobe devagar (a do
## alagado), com o pé quase na água. A vala começa 4 m serra acima, entra reta até 31 m e corre uns 14 m mais funda;
## o salão fica a 80 m do pé. Só cabe perto das diagonais do mapa, onde a grade do enxame tem folga.
const GRUTA_CAMINHO_FUNDO: Array[Vector2] = [Vector2(0.0, 4.0), Vector2(0.0, 13.0), Vector2(0.0, 22.0),
	Vector2(3.0, 31.0), Vector2(11.0, 37.0), Vector2(23.0, 40.0), Vector2(36.0, 39.0), Vector2(49.0, 41.0),
	Vector2(61.0, 45.0), Vector2(70.0, 51.0), Vector2(75.0, 59.0), Vector2(77.0, 80.0)]
## {c: o meio do salão (Vector2), fundo (a altura do chão), s_boca e s_fim (o corredor coberto, em metros pelo
## caminho), s_total, cofre: o índice do lugar, a e lado}. Vazio sem gruta.
var gruta := {}
var _gr_linha := PackedVector2Array()
var _gr_s := PackedFloat32Array()
var _gr_caixa := Rect2()
var _gr_corredor := PackedVector2Array()  # do território até o começo da vala: só aberto aos insetos
var _gr_cortes: Array[Dictionary] = []  # {s, base (na linha do meio), dir (para dentro do túnel), fim (o fundo)}


func _preparar_gruta() -> void:
	gruta = {}
	_gr_linha.clear()
	_gr_s.clear()
	_gr_corredor.clear()
	_gr_cortes.clear()
	if bioma == "padrao":
		return
	var kc := -1
	for k in lugares.size():
		if String(lugares[k][4]) == "cofre":
			kc = k
	if kc < 0:
		return
	var ac := atan2(float(lugares[kc][1]), float(lugares[kc][0]))
	for caminho: Array[Vector2] in [GRUTA_CAMINHO, GRUTA_CAMINHO_FUNDO]:
		for passo in 721:
			var a := ac + deg_to_rad(0.5 * ceilf(passo * 0.5)) * (1.0 if passo % 2 == 0 else -1.0)
			for lado: float in [1.0, -1.0]:
				if _gruta_tentar(a, lado, kc, caminho):
					var c: Vector2 = gruta["c"]
					lugares[kc][0] = c.x
					lugares[kc][1] = c.y
					_preparar_pontos()
					return
	print("MUNDO: sem lugar para a gruta do cofre")


## A altura da cúpula acima do chão, a `r` m do meio do salão.
static func gruta_cupula(r: float) -> float:
	var t := r / GRUTA_CAMARA
	return GRUTA_CUPULA - (GRUTA_CUPULA - GRUTA_CUPULA_BEIRA) * t * t


## Monta a gruta na direção `a`, virando para o lado `lado` (1: o ângulo cresce) pelo `caminho`, se ela couber ali.
func _gruta_tentar(a: float, lado: float, kc: int, caminho: Array[Vector2]) -> bool:
	var pts: Array[Vector2] = []
	for cp in caminho:
		var r0 := raio_serra(cos(a), sin(a)) + cp.y
		var ang := a + lado * cp.x / maxf(r0, 100.0)
		var r := raio_serra(cos(ang), sin(ang)) + cp.y
		pts.append(Vector2(cos(ang), sin(ang)) * r)
	# a linha do meio: a Catmull-Rom pelos pontos do caminho
	var p: Array[Vector2] = [pts[0] * 2.0 - pts[1]]
	p.append_array(pts)
	p.append(pts[-1] * 2.0 - pts[-2])
	var seg := p.size() - 3
	var linha := PackedVector2Array()
	var ss := PackedFloat32Array()
	var soma := 0.0
	for i in GRUTA_N:
		var uu := float(i) / (GRUTA_N - 1) * seg
		var k := mini(int(uu), seg - 1)
		var t := uu - k
		var q := 0.5 * ((2.0 * p[k + 1]) + (-p[k] + p[k + 2]) * t + (2.0 * p[k] - 5.0 * p[k + 1] + 4.0 * p[k + 2] - p[k + 3]) * t * t
			+ (-p[k] + 3.0 * p[k + 1] - 3.0 * p[k + 2] + p[k + 3]) * t * t * t)
		if i > 0:
			soma += q.distance_to(linha[i - 1])
		linha.append(q)
		ss.append(soma)
	var c := linha[GRUTA_N - 1]
	# cabe na grade do enxame (e no Terrain3D, que é maior)
	var borda := Base.LADO * 0.5 - GRUTA_FOLGA_GRADE
	if maxf(absf(c.x), absf(c.y)) + GRUTA_CAMARA + GRUTA_PAREDE + 1.0 > borda:

		return false
	for q in linha:
		if maxf(absf(q.x), absf(q.y)) + GRUTA_LARGO + GRUTA_PAREDE > borda:

			return false
	# a vala no plano longe dos outros pontos do jogo, e o começo dela em chão seco
	var cofre := Vector2(float(lugares[kc][0]), float(lugares[kc][1]))
	for pt in pontos():
		if pt.distance_to(cofre) < 0.5:
			continue
		for i in range(0, GRUTA_N, 4):
			if ss[i] > GRUTA_ANTES + 12.0:
				break
			if pt.distance_to(linha[i]) < 38.0:

				return false
	var fundo := altura_sem_gruta(linha[0].x, linha[0].y)
	if agua_nivel > -INF and fundo < agua_nivel + 1.2:

		return false
	# a cúpula coberta: o paredão em cima dela, no meio e numa roda
	if altura_sem_gruta(c.x, c.y) < fundo + GRUTA_CUPULA + GRUTA_GROSSO:

		return false
	for k in 12:
		var q := c + Vector2.from_angle(k * TAU / 12.0) * GRUTA_CAMARA * 0.85
		if altura_sem_gruta(q.x, q.y) < fundo + gruta_cupula(GRUTA_CAMARA * 0.85) + 1.0:

			return false
	# o corredor coberto: da boca (onde o paredão já cobre a laje de uma ponta à outra) até a beira do salão (o teto
	# dele entra 1 m no salão)
	var s_total := soma
	var s_fim := s_total
	for i in GRUTA_N:
		if linha[i].distance_to(c) <= GRUTA_CAMARA - 1.0:
			s_fim = ss[i]
			break
	var s_boca := -1.0
	var largura := GRUTA_LARGO + GRUTA_PAREDE + 1.5  # (a meia largura da laje do teto)
	for i in range(1, GRUTA_N - 1):
		if ss[i] < GRUTA_ANTES or ss[i] > s_fim:
			continue
		var rumo := (linha[i + 1] - linha[i - 1]).normalized()
		var lado_v := Vector2(-rumo.y, rumo.x)
		var cobre := true
		for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:  # (o teto em arco: nas pontas da laje ele já desce, `Gruta.ARCO`)
			var q := linha[i] + lado_v * largura * u
			if altura_sem_gruta(q.x, q.y) < fundo + GRUTA_TETO - GRUTA_ARCO * u * u + GRUTA_GROSSO:
				cobre = false
				break
		if cobre:
			s_boca = ss[i]
			break
	if s_boca < 0.0 or s_fim - s_boca < GRUTA_COBERTO_MIN or s_boca > GRUTA_VALA_MAX or s_total > GRUTA_TOTAL_MAX:
		return false
	# o paredão por cima do corredor coberto todo (a laje não sai da serra no meio do caminho)
	for i in range(1, GRUTA_N - 1):
		if ss[i] < s_boca or ss[i] > s_fim:
			continue
		var rumo := (linha[i + 1] - linha[i - 1]).normalized()
		var lado_v := Vector2(-rumo.y, rumo.x)
		for u: float in [-1.0, 0.0, 1.0]:
			var q := linha[i] + lado_v * largura * u
			if altura_sem_gruta(q.x, q.y) < fundo + GRUTA_TETO - GRUTA_ARCO * u * u + 0.8:
				return false
	# os cortes na parede do corredor coberto, para o lado de dentro da serra se ele couber ali
	var cortes: Array[Dictionary] = []
	for f in GRUTA_CORTES:
		var sc := lerpf(s_boca, s_fim, f)
		var i := 1
		while i < GRUTA_N - 2 and ss[i] < sc:
			i += 1
		var base := linha[i]
		var rumo := (linha[i + 1] - linha[i - 1]).normalized()
		var lado_v := Vector2(-rumo.y, rumo.x)
		if lado_v.dot(base.normalized()) < 0.0:
			lado_v = -lado_v
		var achou := false
		for d: Vector2 in [lado_v, -lado_v]:
			if _gruta_corte_cabe(linha, c, base, d, fundo, borda):
				cortes.append({"s": ss[i], "base": base, "dir": d, "fim": base + d * (GRUTA_LARGO + GRUTA_CORTE_FUNDO)})
				achou = true
				break
		if not achou:
			return false
	_gr_linha = linha
	_gr_s = ss
	_gr_cortes = cortes
	var x0 := INF
	var z0 := INF
	var x1 := -INF
	var z1 := -INF
	for q in linha:
		x0 = minf(x0, q.x)
		z0 = minf(z0, q.y)
		x1 = maxf(x1, q.x)
		z1 = maxf(z1, q.y)
	var m := GRUTA_CAMARA + GRUTA_PAREDE + 4.0  # (cobre o salão e os túneis dos cortes, que vão a uns 18 m da linha)
	_gr_caixa = Rect2(x0 - m, z0 - m, x1 - x0 + 2.0 * m, z1 - z0 + 2.0 * m)
	# o corredor dos insetos: do território até o começo da vala, na direção da fenda
	var r_ini := linha[0].length()
	if r_ini > Num.TERRITORIO - 12.0:
		_gr_corredor.append(linha[0].normalized() * (Num.TERRITORIO - 14.0))
		_gr_corredor.append(linha[0])
	gruta = {"c": c, "fundo": fundo, "s_boca": s_boca, "s_fim": s_fim, "s_total": s_total, "cofre": kc, "a": a, "lado": lado}
	print("MUNDO: a gruta do cofre a %d° (pé a %d m), salão a %d m da base, corredor coberto de %d m (de %d a %d m de %d)" % [
		roundi(rad_to_deg(fposmod(a, TAU))), roundi(raio_serra(cos(a), sin(a))), roundi(c.length()), roundi(s_fim - s_boca),
		roundi(s_boca), roundi(s_fim), roundi(s_total)])
	return true


## O chão da gruta (num nível só, o do começo da vala; `_s` ficou de quando ele descia).
func gruta_chao(_s := 0.0) -> float:
	return gruta["fundo"]


## A meia largura do chão a `s` m do começo: estreita na fenda, mais larga no corredor coberto.
func gruta_largo(s: float) -> float:
	var b: float = gruta["s_boca"]
	return lerpf(GRUTA_FENDA, GRUTA_LARGO, _suave(b - 3.0, b + 5.0, s))


## Da beira do chão ao alto da parede, a `s` m do começo: quase em pé na fenda.
func gruta_parede(s: float) -> float:
	var b: float = gruta["s_boca"]
	return lerpf(GRUTA_PAREDE_FENDA, GRUTA_PAREDE, _suave(b - 3.0, b + 5.0, s))


## O túnel de um corte cabe em `base` (na linha do meio), indo para `d`? Na grade, coberto pelo paredão e longe do
## salão e das outras voltas do corredor.
func _gruta_corte_cabe(linha: PackedVector2Array, c: Vector2, base: Vector2, d: Vector2, fundo: float, borda: float) -> bool:
	var lat := Vector2(-d.y, d.x)
	var fim := GRUTA_LARGO + GRUTA_CORTE_FUNDO
	var ponta := base + d * (fim + 3.0)
	for v: float in [-1.0, 1.0]:
		var q := ponta + lat * v * (GRUTA_CORTE_LARGO + GRUTA_CORTE_PAREDE)
		if maxf(absf(q.x), absf(q.y)) > borda:
			return false
	var t := GRUTA_LARGO + GRUTA_PAREDE
	while t <= fim + 3.0:
		var meio := base + d * t
		if meio.distance_to(c) < GRUTA_CAMARA + GRUTA_PAREDE + 4.0:
			return false
		for q in linha:  # (longe das outras voltas: só a base é perto)
			if q.distance_to(meio) < t - 1.0 and q.distance_to(base) > 4.0:
				return false
		for v: float in [-1.0, 0.0, 1.0]:
			var q := meio + lat * v * (GRUTA_CORTE_LARGO + 1.0)
			if altura_sem_gruta(q.x, q.y) < fundo + GRUTA_CORTE_TETO - 1.5 * v * v + GRUTA_GROSSO:
				return false
		t += 2.0
	return true


## Os cortes na parede do corredor coberto: {s, base (na linha do meio), dir (para dentro do túnel), fim (o fundo
## do chão dele, no meio)}.
func gruta_cortes() -> Array[Dictionary]:
	return _gr_cortes


## Onde as ondas do corte `k` nascem: no chão do túnel, 3,5 m antes do fundo.
func gruta_corte_ninho(k: int) -> Vector2:
	var ct: Dictionary = _gr_cortes[k]
	return (ct["fim"] as Vector2) - (ct["dir"] as Vector2) * 3.5


## O ponto da linha do meio a `s` m do começo.
func _gruta_ponto(s: float) -> Vector2:
	var n := _gr_s.size()
	if s <= 0.0:
		return _gr_linha[0]
	for i in range(1, n):
		if _gr_s[i] >= s:
			var t := (s - _gr_s[i - 1]) / maxf(_gr_s[i] - _gr_s[i - 1], 0.0001)
			return _gr_linha[i - 1].lerp(_gr_linha[i], t)
	return _gr_linha[n - 1]


func gruta_ponto(s: float) -> Vector2:
	return _gruta_ponto(s)


## A direção da linha do meio a `s` m do começo (para a frente, normalizada).
func gruta_rumo(s: float) -> Vector2:
	var a := _gruta_ponto(maxf(0.0, s - 0.5))
	var b := _gruta_ponto(s + 0.5)
	return (b - a).normalized()


## (a distância de `q` à linha do meio, os metros pelo caminho no ponto mais perto)
func _gruta_perto(q: Vector2) -> Vector2:
	var melhor := INF
	var s_melhor := 0.0
	for i in range(1, _gr_linha.size()):
		var a := _gr_linha[i - 1]
		var ab := _gr_linha[i] - a
		var l2 := ab.length_squared()
		var t := clampf((q - a).dot(ab) / maxf(l2, 0.0001), 0.0, 1.0)
		var d2 := q.distance_squared_to(a + ab * t)
		if d2 < melhor:
			melhor = d2
			s_melhor = lerpf(_gr_s[i - 1], _gr_s[i], t)
	return Vector2(sqrt(melhor), s_melhor)


func gruta_perto(q: Vector2) -> Vector2:
	return _gruta_perto(q)


## O quanto `q` é o chão dos túneis dos cortes (1 no chão de um, 0 fora).
func _gruta_corte_k(q: Vector2) -> float:
	var k := 0.0
	var fim := GRUTA_LARGO + GRUTA_CORTE_FUNDO
	for ct in _gr_cortes:
		var d: Vector2 = ct["dir"]
		var rel := q - (ct["base"] as Vector2)
		var ao_longo := rel.dot(d)
		if ao_longo < GRUTA_LARGO - 1.0 or ao_longo > fim + 3.0:
			continue
		var de_lado := absf(rel.cross(d))
		# (o chão segue plano 1 m além do fundo que se vê, o escuro de `Gruta`: a grade de 2 m do enxame não pega a
		# rampa do fim, que fazia os insetos nascerem no alto e escorregarem, relatório §350)
		var meia := gruta_corte_meia(ao_longo)
		k = maxf(k, (1.0 - _suave(meia, meia + gruta_corte_rampa(ao_longo), de_lado))
			* (1.0 - _suave(fim + 1.0, fim + 2.5, ao_longo)))
	return k


## A meia largura do chão do túnel de um corte a `ao_longo` m do meio do corredor: na boca, em funil (relatório §351;
## em 90°, as quinas entre o corredor e o túnel só pegavam o farol de raspão e ficavam pretas).
static func gruta_corte_meia(ao_longo: float) -> float:
	return GRUTA_CORTE_LARGO + GRUTA_CORTE_BOCA * (1.0 - _suave(GRUTA_LARGO - 0.5, GRUTA_LARGO + GRUTA_CORTE_BOCA_FUNDO, ao_longo))


## Da beira do chão do túnel ao alto da parede dele, a `ao_longo` m do meio do corredor (na boca, mais deitada).
static func gruta_corte_rampa(ao_longo: float) -> float:
	return GRUTA_CORTE_PAREDE + 1.0 - _suave(GRUTA_LARGO - 0.5, GRUTA_LARGO + GRUTA_CORTE_BOCA_FUNDO, ao_longo)


## (x, z) é o chão de um túnel de corte por onde os insetos andam (longe da rampa do fundo e das paredes)?
func _gruta_no_corte(q: Vector2) -> bool:
	var fim := GRUTA_LARGO + GRUTA_CORTE_FUNDO
	for ct in _gr_cortes:
		var d: Vector2 = ct["dir"]
		var rel := q - (ct["base"] as Vector2)
		var ao_longo := rel.dot(d)
		if ao_longo >= GRUTA_LARGO - 1.0 and ao_longo <= fim - 0.5 and absf(rel.cross(d)) <= GRUTA_CORTE_LARGO - 0.5:
			return true
	return false


## O quanto (x, z) é chão da gruta: 1 no chão, 0 fora do corte (nas paredes, no meio).
func _gruta_k(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var perto := _gruta_perto(q)
	var lg := gruta_largo(perto.y)
	# o corredor, os cortes e o salão em "rampas" (0 na beira do chão, 1 no alto da parede), unidos com
	# arredondamento: na boca de um corte onde o corredor faz curva e na entrada do salão, o maior dos dois deixava
	# uma lâmina fina de pedra entre eles (relatório §351)
	var xt := (perto.x - lg) / gruta_parede(perto.y)
	var xc := (q.distance_to(gruta["c"]) - GRUTA_CAMARA) / (GRUTA_PAREDE + 1.0)  # (o salão)
	var xr := _smin(_smin(xt, _gruta_corte_x(q), GRUTA_UNIAO), xc, GRUTA_UNIAO)
	return 1.0 - _suave(0.0, 1.0, xr)


## O menor de `a` e `b`, arredondado em `r` (a união suave de dois relevos).
static func _smin(a: float, b: float, r: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / r, 0.0, 1.0)
	return lerpf(b, a, h) - r * h * (1.0 - h)


## Em (x, z), a distância à beira do chão do túnel de corte mais perto, em rampas (0 na beira, 1 no alto da parede;
## muito, longe de todos): o `_gruta_corte_k` como distância, para a união suave com o corredor.
func _gruta_corte_x(q: Vector2) -> float:
	var x := 99.0
	var fim := GRUTA_LARGO + GRUTA_CORTE_FUNDO
	for ct in _gr_cortes:
		var d: Vector2 = ct["dir"]
		var rel := q - (ct["base"] as Vector2)
		var ao_longo := rel.dot(d)
		if ao_longo < GRUTA_LARGO - 1.0 or ao_longo > fim + 3.0:
			continue
		var de_lado := absf(rel.cross(d))
		var xl := (de_lado - gruta_corte_meia(ao_longo)) / gruta_corte_rampa(ao_longo)
		x = minf(x, maxf(xl, (ao_longo - fim - 1.0) / 1.5))
	return x


func _gruta_altura(x: float, z: float, h: float) -> float:
	var k := _gruta_k(x, z)
	if k <= 0.0:
		return h
	var chao: float = gruta["fundo"]
	var dc := Vector2(x, z).distance_to(gruta["c"])
	if dc < GRUTA_MONTE_R:  # o monte do cofre
		chao += GRUTA_MONTE * (1.0 - _suave(0.0, GRUTA_MONTE_R, dc))
	return lerpf(h, minf(h, chao), k)


## (x, z) é chão da gruta (ou do corredor até ela) por onde os insetos andam? (`Jogo._fechar_serra` deixa aberto)
func gruta_aberta(x: float, z: float) -> bool:
	if gruta.is_empty():
		return false
	var q := Vector2(x, z)
	if _gr_corredor.size() == 2:
		var a := _gr_corredor[0]
		var ab := _gr_corredor[1] - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if q.distance_to(a + ab * t) <= GRUTA_FENDA:
			return true
	if not _gr_caixa.has_point(q):
		return false
	var perto := _gruta_perto(q)
	return perto.x <= gruta_largo(perto.y) + 0.5 or q.distance_to(gruta["c"]) <= GRUTA_CAMARA + 0.5 or _gruta_no_corte(q)


## Perto da gruta ou do corredor (a flora não nasce ali)?
func na_gruta(x: float, z: float, folga := 0.0) -> bool:
	if gruta.is_empty():
		return false
	var q := Vector2(x, z)
	if _gr_corredor.size() == 2:
		var a := _gr_corredor[0]
		var ab := _gr_corredor[1] - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if q.distance_to(a + ab * t) <= GRUTA_FENDA + folga:
			return true
	if not _gr_caixa.grow(folga).has_point(q):
		return false
	var perto := _gruta_perto(q)
	return perto.x <= gruta_largo(perto.y) + gruta_parede(perto.y) + folga \
		or q.distance_to(gruta["c"]) <= GRUTA_CAMARA + GRUTA_PAREDE + 1.0 + folga or _gruta_corte_k(q) > 0.0


## Dentro da gruta de verdade: no corredor coberto (e um pouco antes da boca) ou no salão. A música de travessia não
## toca aqui (relatório §349: o silêncio do ninho).
func dentro_da_gruta(x: float, z: float) -> bool:
	if gruta.is_empty():
		return false
	var q := Vector2(x, z)
	if not _gr_caixa.has_point(q):
		return false
	if q.distance_to(gruta["c"]) <= GRUTA_CAMARA + GRUTA_PAREDE or _gruta_corte_k(q) > 0.0:
		return true
	var perto := _gruta_perto(q)
	return perto.y >= float(gruta["s_boca"]) - 4.0 and perto.x <= gruta_largo(perto.y) + gruta_parede(perto.y)


## O chão que o enxame vê em (x, z) (`Jogo._montar_enxame`; `h`: o do relevo). Nas paredes da gruta (que são fechadas
## para ele), o do chão dela: a grade dele é de 2 m e liga as alturas de célula em célula, e um inseto encostado no pé
## da parede subia por ela e caía de volta (relatório §350).
func gruta_chao_enxame(x: float, z: float, h: float) -> float:
	if gruta.is_empty():
		return h
	var q := Vector2(x, z)
	if not _gr_caixa.has_point(q):
		return h
	var c: Vector2 = gruta["c"]
	var chao: float = gruta["fundo"]
	var dc := q.distance_to(c)
	if dc < GRUTA_MONTE_R:
		chao += GRUTA_MONTE * (1.0 - _suave(0.0, GRUTA_MONTE_R, dc))
	if h <= chao:
		return h
	if dc <= GRUTA_CAMARA + GRUTA_PAREDE + 3.0:
		return chao
	var fim := GRUTA_LARGO + GRUTA_CORTE_FUNDO
	for ct in _gr_cortes:
		var d: Vector2 = ct["dir"]
		var rel := q - (ct["base"] as Vector2)
		var ao_longo := rel.dot(d)
		if ao_longo >= GRUTA_LARGO - 1.0 and ao_longo <= fim + 3.0 and absf(rel.cross(d)) <= gruta_corte_meia(ao_longo) + gruta_corte_rampa(ao_longo) + 2.0:
			return chao
	var perto := _gruta_perto(q)
	if perto.y >= GRUTA_ANTES and perto.x <= gruta_largo(perto.y) + gruta_parede(perto.y) + 2.0:
		return chao  # (do pé da serra para dentro: antes dele, a beira da vala é chão aberto)
	return h


## A caixa da gruta no mapa (x, z), para quem recalcula o relevo dela de metro em metro.
func gruta_caixa() -> Rect2:
	return _gr_caixa


func _preparar_serra() -> void:
	_raios.resize(DIRECOES)
	for k in DIRECOES:
		var a := k * TAU / DIRECOES
		var r := SERRA_R + SERRA_VAR * _ns.get_noise_2d(cos(a) * 40.0, sin(a) * 40.0)
		if bioma != "padrao":
			r = clampf(r + _vales_e_bracos(a), SERRA_MIN, teto_serra(a))
		_raios[k] = r
	if bioma == "padrao":
		return
	# nenhum ponto do jogo fica dentro da serra: onde um braço chega perto de um, a ponta dele recua
	for p in pontos():
		var d := p.length()
		if d < 1.0:
			continue
		var meio := fposmod(atan2(p.y, p.x), TAU)
		var cheio := atan(60.0 / d)  # recua inteiro até 60 m de cada lado do ponto
		var borda := atan(120.0 / d)  # e volta ao que era em mais 120 m
		var k0 := floori((meio - cheio - borda) / TAU * DIRECOES)
		var k1 := ceili((meio + cheio + borda) / TAU * DIRECOES)
		for kk in range(k0, k1 + 1):
			var k := posmod(kk, DIRECOES)
			var a := k * TAU / DIRECOES
			var da := absf(angle_difference(meio, a))
			if da > cheio + borda:
				continue
			var f := 1.0 if da <= cheio else 0.5 + 0.5 * cos((da - cheio) / borda * PI)
			var alvo := minf(lerpf(_raios[k], d + PONTO_FOLGA, f), teto_serra(a))
			if alvo > _raios[k]:
				_raios[k] = alvo


## Os vales e os braços da serra deste planeta (doc §124, a J1), de um sorteio só deles (o resto do planeta não muda):
## de 3 a 5 vales, espalhados pela volta, e de 2 a 4 braços entre eles. No relevo de sempre não há.
func _sortear_vales_e_bracos() -> void:
	vales.clear()
	bracos.clear()
	if bioma == "padrao":
		return
	var r := RandomNumberGenerator.new()
	r.seed = semente * 7919 + 13
	var n := r.randi_range(3, 5)
	var a0 := r.randf() * TAU
	for k in n:
		var a := fposmod(a0 + (k + r.randf_range(-0.3, 0.3)) * TAU / n, TAU)
		var fundo := r.randf_range(140.0, 320.0)
		# o fundo do vale termina em ponta perto do teto, e não cortado por ele numa reta (no meio dos lados do
		# quadrado, os vales são rasos; nos cantos, fundos)
		fundo = minf(fundo, teto_serra(a) - SERRA_R)
		vales.append(Vector3(a, deg_to_rad(r.randf_range(5.0, 9.0)), fundo))
	var m := r.randi_range(2, 4)
	var b0 := r.randf() * TAU
	for k in m:
		var a := fposmod(b0 + k * TAU / m, TAU)
		for tenta in 20:  # um braço não cai em cima de um vale
			if _longe_dos_vales(a):
				break
			a = r.randf() * TAU
		bracos.append(Vector3(a, deg_to_rad(r.randf_range(2.5, 5.0)), r.randf_range(130.0, 230.0)))


func _longe_dos_vales(a: float) -> bool:
	for v in vales:
		if absf(angle_difference(v.x, a)) < v.y + deg_to_rad(8.0):
			return false
	return true


## Quanto os vales e os braços mexem no pé da serra na direção `a` (para mais, recua; para menos, avança).
func _vales_e_bracos(a: float) -> float:
	var s := 0.0
	for v in vales:
		var t := absf(angle_difference(v.x, a)) / v.y
		if t < 1.0:
			s += v.z * (0.5 + 0.5 * cos(t * PI))
	for b in bracos:
		var t := absf(angle_difference(b.x, a)) / b.y
		if t < 1.0:
			s -= b.z * (0.5 + 0.5 * cos(t * PI))
	return s


## O pé da serra sem o ruído (que ainda não tem semente quando os lugares são sorteados): nunca passa do pé de verdade.
func _pe_sem_ruido(a: float) -> float:
	return clampf(SERRA_R - SERRA_VAR + _vales_e_bracos(a), SERRA_MIN, teto_serra(a))


## As cores do planeta visto da órbita (o shader `planeta_orbita`).
func _orbita(rng: RandomNumberGenerator) -> Dictionary:
	var o := {"semente": float(rng.randi() % 1000), "mar": 0.0, "gelo_polar": 0.15, "nuvens": 0.5,
		"atmosfera": ceu_horizonte.lerp(ceu_topo, 0.3)}
	match bioma:
		"deserto":
			o.merge({"terra_a": cor_plano, "terra_b": cor_alto.darkened(0.25), "terra_c": cor_mancha.lightened(0.15),
				"mar_cor": Color(0.3, 0.18, 0.12), "mar": 0.0, "nuvens": 0.18, "gelo_polar": 0.08,
				"atmosfera": Color(0.95, 0.6, 0.4)}, true)
		"floresta":
			o.merge({"terra_a": cor_plano.lightened(0.1), "terra_b": cor_mancha.lightened(0.1), "terra_c": Color(0.35, 0.32, 0.22),
				"mar_cor": Color(0.05, 0.12, 0.18), "mar": 0.42, "nuvens": 0.45, "atmosfera": Color(0.45, 0.85, 0.75)}, true)
		"alagado":
			o.merge({"terra_a": cor_plano.lightened(0.15), "terra_b": cor_mancha, "terra_c": Color(0.3, 0.3, 0.26),
				"mar_cor": Color(0.07, 0.16, 0.17), "mar": 0.6, "nuvens": 0.8, "atmosfera": Color(0.55, 0.7, 0.85)}, true)
		"gelo":
			o.merge({"terra_a": cor_plano, "terra_b": cor_mancha, "terra_c": cor_encosta.lightened(0.3),
				"mar_cor": Color(0.2, 0.35, 0.5), "mar": 0.25, "nuvens": 0.35, "gelo_polar": 0.45,
				"atmosfera": Color(0.6, 0.75, 1.0)}, true)
	return o


func _orbita_padrao() -> Dictionary:
	return {"semente": 7.0, "mar": 0.0, "gelo_polar": 0.12, "nuvens": 0.25, "atmosfera": Color(0.8, 0.7, 0.6),
		"terra_a": cor_plano, "terra_b": cor_encosta.lightened(0.2), "terra_c": cor_baixo, "mar_cor": Color(0.2, 0.15, 0.1)}


## Um nome de catálogo: duas ou três sílabas e um numeral.
func _nome(rng: RandomNumberGenerator) -> String:
	var ini := ["K", "V", "T", "Ss", "M", "Ar", "Or", "Ny", "Z", "Q", "Br", "Th", "Ul", "Er"]
	var vog := ["a", "e", "i", "o", "u", "ae", "y", "ou"]
	var meio := ["r", "l", "th", "x", "n", "sh", "dr", "k", "v", "m", "rr"]
	var fim := ["", "s", "n", "th", "x", "r", "ra", "e", "is"]
	var s: String = ini[rng.randi() % ini.size()] + vog[rng.randi() % vog.size()] + meio[rng.randi() % meio.size()]
	s += vog[rng.randi() % vog.size()]
	if rng.randf() < 0.35:
		s += meio[rng.randi() % meio.size()] + vog[rng.randi() % vog.size()]
	s += fim[rng.randi() % fim.size()]
	var num := ["II", "III", "IV", "V", "VI", "VII", "b", "c", "d"]
	return s.capitalize() + " " + num[rng.randi() % num.size()]


func _variar(rng: RandomNumberGenerator, c: Color, quanto: float) -> Color:
	return Color(clampf(c.r + rng.randf_range(-quanto, quanto), 0, 1), clampf(c.g + rng.randf_range(-quanto, quanto), 0, 1),
		clampf(c.b + rng.randf_range(-quanto, quanto), 0, 1))


## Uma direção no céu, entre duas alturas (graus acima do horizonte).
func _dir_ceu(rng: RandomNumberGenerator, alt_min: float, alt_max: float) -> Vector3:
	var alt := deg_to_rad(rng.randf_range(alt_min, alt_max))
	var az := rng.randf() * TAU
	return Vector3(cos(alt) * sin(az), sin(alt), cos(alt) * cos(az)).normalized()


static func _suave(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)
