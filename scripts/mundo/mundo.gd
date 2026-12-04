class_name Mundo
extends RefCounted
## O planeta de uma partida (doc §30): sai de uma semente e dá o bioma, o nome, o relevo, as cores do chão, o céu,
## o clima e as cores vistas da órbita. O `TerrenoTeste`, o `Mapa`, o enxame e a órbita perguntam tudo aqui.
##
## `padrao` é o relevo de sempre (o da Etapa 0 em diante): as baterias usam ele, para os números não mudarem.

const BIOMAS := ["deserto", "floresta", "alagado", "gelo"]
const NOMES_BIOMA := {"deserto": "deserto", "floresta": "floresta", "alagado": "alagado", "gelo": "gelo", "padrao": "poeira"}
const BASE_RAIO := 45.0  # a clareira plana da base (igual à do TerrenoTeste)
const LADO := 1024.0  # o Terrain3D (doc §31)
# a serra em volta (doc §31): o pé dela fica a SERRA_R metros da base, mais ou menos SERRA_VAR conforme a direção
const SERRA_R := 400.0
const SERRA_VAR := 42.0
const SERRA_SUBIDA := 80.0  # do pé ao alto
const DIRECOES := 720  # o pé da serra guardado em tantas direções

## O planeta da partida que está montando ou rodando. Sem ele, o relevo de sempre.
static var atual: Mundo

var semente := 7
var bioma := "padrao"
var nome := "Poeira"
## Nível dos lagos; -INF sem água. No gelo os lagos são de gelo: chão plano, sem água.
var agua_nivel := -INF
var lagos_de_gelo := false

# os pontos do jogo (jazidas, fissuras, lugares): em volta deles o relevo amansa, sem água, mesa nem crista
const BALDE := 64.0
const PERTO_R0 := 12.0
const PERTO_R1 := 30.0
var _baldes := {}

# o relevo
var _n1: FastNoiseLite
var _n2: FastNoiseLite
var _n3: FastNoiseLite
var _vento := 0.0  # direção das dunas
var _ns: FastNoiseLite  # o contorno da serra e os vales ao longe
var _nm: FastNoiseLite  # o relevo da serra e das serras ao longe
var _raios := PackedFloat32Array()  # o pé da serra em cada direção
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
	var d := sqrt(x * x + z * z)
	var sobe := _suave(BASE_RAIO, BASE_RAIO + 60.0, d)
	return relevo(x, z) * sobe + serra(x, z, d)


## O pé da serra na direção de (x, z): até ali o chão é o do bioma; dali a serra sobe.
func raio_serra(x: float, z: float) -> float:
	var f := fposmod(atan2(z, x), TAU) / TAU * DIRECOES
	var k := int(f)
	return lerpf(_raios[k % DIRECOES], _raios[(k + 1) % DIRECOES], f - k)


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
			if h < agua_nivel:
				h = agua_nivel - (agua_nivel - h) * 0.45  # fundo raso
		"gelo":
			# cristas afiadas e campos chatos de gelo
			var r := 1.0 - absf(_n1.get_noise_2d(x, z))
			h = r * r * r * 22.0 * (1.0 - perto) + (_n2.get_noise_2d(x, z) * 0.5 + 0.5) * 4.0 - 3.0
			h = lerpf(h, maxf(h, agua_nivel + 0.6), perto)
			if h < agua_nivel:
				h = agua_nivel  # lago congelado: plano
		_:
			# o relevo de sempre (Etapa 0 em diante)
			return (_n1.get_noise_2d(x, z) * 0.5 + 0.5) * 16.0 + 3.0 * sin(x * 0.021) * cos(z * 0.017)
	return h


## 1 em cima de um ponto do jogo, 0 a `PERTO_R1` metros dele.
func _perto(x: float, z: float) -> float:
	var lista: Variant = _baldes.get(Vector2i(floori(x / BALDE), floori(z / BALDE)))
	if lista == null:
		return 0.0
	var dmin := INF
	for p: Vector2 in lista:
		dmin = minf(dmin, (p.x - x) * (p.x - x) + (p.y - z) * (p.y - z))
	return 1.0 - _suave(PERTO_R0, PERTO_R1, sqrt(dmin))


## Os pontos que o relevo precisa respeitar: as jazidas e as fissuras da `Base` e os lugares do `Planeta`.
static func pontos_do_jogo() -> Array[Vector2]:
	var r: Array[Vector2] = []
	for j in Base.JAZIDAS:
		r.append(Vector2(j[0], j[1]))
	for f in Base.FISSURAS:
		r.append(Vector2(f[0], f[1]))
	for l in Planeta.LUGARES:
		r.append(Vector2(l[0], l[1]))
	return r


func _preparar_pontos() -> void:
	_baldes.clear()
	for p in pontos_do_jogo():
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
			c = c.lerp(cor_alto, _suave(9.0, 14.0, h))  # o topo das mesas
			return c.lerp(cor_encosta, _suave(0.85, 0.6, ny))
		"floresta":
			var c := cor_plano.lerp(cor_mancha, _suave(0.3, 0.8, mancha) * 0.7)
			c = c.lerp(cor_baixo, 1.0 - _suave(1.0, 5.0, h))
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
		_preparar_serra()
		orbita = _orbita_padrao()
		return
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
			nevoa = ceu_horizonte
			nevoa_densidade = 0.0042
			altura_serra = 65.0
			cor_serra = Color(0.22, 0.25, 0.24)
			_nm.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			sol_cor = Color(0.85, 0.92, 1.0)
			sol_energia = 0.8
			sol_rotacao = Vector3(-rng.randf_range(45.0, 65.0), rng.randf_range(0.0, 360.0), 0.0)
			ambiente = 1.0
			chuva = 1.0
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
	orbita = _orbita(rng)


func _preparar_serra() -> void:
	_raios.resize(DIRECOES)
	for k in DIRECOES:
		var a := k * TAU / DIRECOES
		_raios[k] = SERRA_R + SERRA_VAR * _ns.get_noise_2d(cos(a) * 40.0, sin(a) * 40.0)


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
