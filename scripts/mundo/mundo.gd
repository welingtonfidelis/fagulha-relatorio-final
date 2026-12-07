class_name Mundo
extends RefCounted
## O planeta de uma partida (doc §30): sai de uma semente e dá o bioma, o nome, o relevo, as cores do chão, o céu,
## o clima e as cores vistas da órbita. O `TerrenoTeste`, o `Mapa`, o enxame e a órbita perguntam tudo aqui.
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

## A missão da defesa do posto (docs/PLANO-DEFESA-DO-POSTO.md, relatório §147): o deserto à noite, com um relevo
## feito à mão no lugar do sorteado: o platô do posto, a ponte de terra até o portão, o vale ao norte (-Z) e a crista
## por onde a horda aparece. Sem ninhos, lugares nem jazidas.
var missao := false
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
## [x, z, tipo, dados]. O `Planeta` desenha.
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
const TIPOS_LUGAR := ["sonda", "ossada", "cristal", "ninho", "pedra", "resina"]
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


## O mundo da missão da defesa do posto (relatório §147): sempre o mesmo, para o lugar ser desenhado e afinado.
static func da_missao() -> Mundo:
	var m := Mundo.new()
	m.semente = 4747
	m.bioma = "deserto"
	m.missao = true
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
	if missao:
		return _altura_missao(x, z)
	var d := sqrt(x * x + z * z)
	var sobe := _suave(BASE_RAIO, BASE_RAIO + 60.0, d)
	var h := relevo(x, z) * sobe + serra(x, z, d)
	if d > NINHO_R.x - 20.0 and d < NINHO_R.y + 20.0:
		h += cratera(x, z)
	return h


# ---------------------------------------------------------------- a missão da defesa do posto (relatório §147)

## O platô do posto fica em 0 e vai até `MISSAO_PLATO` m (um quadrado de cantos redondos); em volta, a ravina e, mais
## longe, as montanhas. Ao norte (-Z) sai a ponte de terra até o portão, que vira o vale; o vale desce, corre plano e
## sobe até a crista a `MISSAO_CRISTA` m, por onde a horda aparece; atrás dela, o chão onde a horda nasce, escondido.
const MISSAO_PLATO := 46.0
const MISSAO_CRISTA := 215.0
const MISSAO_FUNDO := 420.0  # até onde o vale vai


## O meio do vale na distância `zz` ao norte do módulo: reto até a ponte acabar, depois numa curva suave.
static func missao_vale_x(zz: float) -> float:
	return 22.0 * sin(maxf(0.0, zz - 90.0) * 0.012) * _suave(90.0, 140.0, zz)


## A meia largura do chão do vale: 12 m na ponte, 45 m no meio, 65 m na crista e 85 m atrás dela.
static func missao_vale_largura(zz: float) -> float:
	return 12.0 + 33.0 * _suave(60.0, 140.0, zz) + 20.0 * _suave(140.0, MISSAO_CRISTA, zz) + 20.0 * _suave(MISSAO_CRISTA, 300.0, zz)


## A altura do chão do vale: desce da ponte até -6 m, corre plano, sobe até +10 m na crista e desce para -2 m atrás.
static func missao_piso(zz: float) -> float:
	return -6.0 * _suave(MISSAO_PLATO, 95.0, zz) + 16.0 * _suave(160.0, MISSAO_CRISTA, zz) - 12.0 * _suave(MISSAO_CRISTA, 255.0, zz)


func _altura_missao(x: float, z: float) -> float:
	var ax := absf(x)
	var az := absf(z)
	var dp := sqrt(sqrt(ax * ax * ax * ax + az * az * az * az))  # o quadrado de cantos redondos
	var n := _nm.get_noise_2d(x, z) * 0.5 + 0.5
	# fora do vale: a ravina em volta do platô e, mais longe, as montanhas
	var fora := lerpf(-14.0 + 3.0 * n, 34.0 + 34.0 * n, _suave(80.0, 170.0, dp))
	var h := fora
	var zz := -z
	if zz > 20.0:
		var cx := missao_vale_x(zz)
		var w := missao_vale_largura(zz)
		var piso := missao_piso(zz) + _n2.get_noise_2d(x, z) * 0.7
		# a ponte tem as beiras íngremes (a ravina dos dois lados); o vale, encostas mais longas
		var borda := lerpf(9.0, 30.0, _suave(90.0, 170.0, zz))
		h = lerpf(piso, fora, _suave(w, w + borda, absf(x - cx)))
		h = lerpf(h, fora, _suave(MISSAO_FUNDO - 40.0, MISSAO_FUNDO, zz))
	return lerpf(h, 0.0, 1.0 - _suave(MISSAO_PLATO, MISSAO_PLATO + 9.0, dp))


## Na missão, o chão aberto ao enxame: o platô e o vale; o resto fica fechado (a ravina e as montanhas), e a horda só
## chega pelo vale e pela ponte.
func aberto_na_missao(x: float, z: float) -> bool:
	var ax := absf(x)
	var az := absf(z)
	if sqrt(sqrt(ax * ax * ax * ax + az * az * az * az)) <= MISSAO_PLATO + 4.0:
		return true
	var zz := -z
	return zz > 20.0 and zz < MISSAO_FUNDO - 30.0 and absf(x - missao_vale_x(zz)) <= missao_vale_largura(zz) + 3.0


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


## O pé da serra mais longe do módulo (o fundo do vale mais fundo).
func raio_maior() -> float:
	var m := 0.0
	for r in _raios:
		m = maxf(m, r)
	return m


## Até onde o pé da serra pode ir na direção `a`: um quadrado de cantos redondos dentro do Terrain3D (|x|⁴ + |z|⁴ =
## r⁴), a SERRA_BORDA dele no meio dos lados e a uns 1.146 m do módulo nos cantos. Com um quadrado de verdade, os
## vales que batiam nele viravam retas, e o quadrado aparecia de novo.
static func teto_serra(a: float) -> float:
	var c := absf(cos(a))
	var s := absf(sin(a))
	return minf(SERRA_MAX, (LADO * 0.5 - SERRA_BORDA) / pow(c * c * c * c + s * s * s * s, 0.25))


## Até onde o robô vai: o sinal do módulo não passa da serra.
func limite(x: float, z: float) -> float:
	return raio_serra(x, z) + 6.0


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
func cor(x: float, z: float, h: float, ny: float) -> Color:
	var c := _cor_chao(x, z, h, ny)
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
	return c


func _cor_chao(x: float, z: float, h: float, ny: float) -> Color:
	var mancha := _n3.get_noise_2d(x * 3.1, z * 3.1) * 0.5 + 0.5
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
			c = c.lerp(Color(0.36, 0.24, 0.22), _suave(0.32, 0.44, _n2.get_noise_2d(x * 0.6 + 50.0, z * 0.6)) * 0.45)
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
	if missao:
		ninhos.clear()
		_bocas.clear()
		lugares.clear()
		jazidas_longe.clear()
		fissuras_longe.clear()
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
	if missao:
		_noite()
	_preparar_serra()
	orbita = _orbita(rng)


## A noite da missão (relatório §147): o céu quase preto com estrelas e uma lua grande, a luz dela fria e baixa, a
## névoa escura. A luz de verdade vem dos holofotes, dos sinalizadores e do fogo (a `Missao` põe).
func _noite() -> void:
	nome = "Posto Avançado 7"
	ceu_topo = Color(0.012, 0.016, 0.035)
	ceu_horizonte = Color(0.16, 0.13, 0.17)  # mais claro que a crista: o bando aparece recortado contra ele
	chao_horizonte = Color(0.05, 0.035, 0.04)
	chao_fundo = Color(0.015, 0.012, 0.012)
	nevoa = Color(0.06, 0.055, 0.075)
	nevoa_densidade = 0.0024
	sol_cor = Color(0.58, 0.68, 1.0)
	sol_energia = 0.6
	sol_rotacao = Vector3(-32.0, -30.0, 0.0)  # a lua atrás e à esquerda de quem olha o vale (-Z): o vale de frente para ela
	ambiente = 0.3
	estrelas = 1.0
	poeira = 0.0
	# a lua no céu, do lado de onde a luz vem (o +Z da luz)
	var dir := Basis.from_euler(sol_rotacao * PI / 180.0).z
	luas.clear()
	luas.append({"dir": dir.normalized(), "raio": 0.11, "cor": Color(0.88, 0.9, 1.0), "faixas": 0.0})
	# o chão: rocha cinza-avermelhada, mais clara no platô
	cor_plano = Color(0.46, 0.36, 0.31)
	cor_mancha = Color(0.38, 0.28, 0.24)
	cor_alto = Color(0.42, 0.34, 0.3)
	cor_encosta = Color(0.24, 0.17, 0.15)
	cor_serra = Color(0.3, 0.22, 0.19)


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
	var faixas := [[6, 60.0, 170.0, 12, 20, 45.0], [8, 170.0, 420.0, 22, 40, 80.0],
		[10, 420.0, SERRA_R - SERRA_VAR - 60.0, 45, 70, 110.0]]
	var ultimo := ""
	for f: Array in faixas:
		var feitos := 0
		var tentativas := 400
		# a faixa de longe vai até o fundo dos vales (doc §124): o que cair na serra ou num braço fica de fora
		var ate := float(f[2]) if vales.is_empty() or f != faixas.back() else SERRA_MAX - 60.0
		var fixos: Array[Vector2] = []  # e, no fim de cada vale fundo, um lugar primeiro
		if f == faixas.back():
			for v in vales:
				var dv := _pe_sem_ruido(v.x) - 70.0
				if dv > SERRA_R:
					fixos.append(Vector2.from_angle(v.x) * dv)
		while feitos < int(f[0]) and tentativas > 0:
			tentativas -= 1
			var p: Vector2
			var d: float
			if not fixos.is_empty():
				p = fixos.pop_back()
				d = p.length()
			else:
				var a := r.randf() * TAU
				d = sqrt(r.randf_range(float(f[1]) * float(f[1]), ate * ate))  # por área
				p = Vector2(cos(a), sin(a)) * d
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
			var tipo: String = TIPOS_LUGAR[r.randi() % TIPOS_LUGAR.size()]
			if tipo == ultimo:
				tipo = TIPOS_LUGAR[(TIPOS_LUGAR.find(tipo) + 1 + r.randi() % 5) % TIPOS_LUGAR.size()]
			ultimo = tipo
			# no fundo de um vale, além da faixa, vale até 40% mais
			var dados := int(lerpf(float(f[3]), float(f[4]), minf((d - float(f[1])) / (float(f[2]) - float(f[1])), 1.4)))
			lugares.append([p.x, p.y, tipo, dados])
			feitos += 1
	for l: Array in lugares:
		ocupado.append(Vector2(l[0], l[1]))
	_sortear_anel_de_fora(ocupado)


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
			if _livre(p, ocupado, 45.0):
				fissuras_longe.append([p.x, p.y])
				ocupado.append(p)
				break


func _livre(p: Vector2, ocupado: Array[Vector2], dist: float) -> bool:
	for o in ocupado:
		if o.distance_to(p) < dist:
			return false
	return true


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
