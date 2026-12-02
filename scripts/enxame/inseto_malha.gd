class_name InsetoMalha
extends RefCounted
## As malhas dos insetos (doc §12.1), feitas por código, com a frente em +Z e uns 1,2 m de comprimento (o
## enxame escala cada espécie). Ideia do `bugMesh.ts` do Outpost 7: elipsoides no corpo e caixas nas patas.
## Provisórias até a arte da Etapa 7: o corredor, o saltador (patas de trás grandes, de gafanhoto) e o
## zumbidor (vespa pequena com quatro asas); na Etapa 2, o couraçado (besouro baixo de escudo claro na frente) e o
## cuspidor (o saco de ácido aceso nas costas).
## Atributos lidos pelo `inseto.gdshader`:
## - UV.x: tom da peça (0 casco, 1 placa clara, 2 olho aceso, 3 asa, 4 ácido aceso, negativo mais escuro);
## - UV2: (pata, peso). Pata de 0 a 5 (0–2 esquerda, 3–5 direita, de frente para trás) ou -1 no corpo; o peso
##   vai de 0 no quadril a 1 no pé e diz quanto a pata mexe. As asas são a pata 6 (esquerda) e 7 (direita), com
##   o peso de 0 na junta a 1 na ponta.

const PERTO := 0
const LONGE := 1

static var _cache := {}


## `especie`: 0 corredor, 1 saltador, 2 zumbidor, 3 couraçado, 4 cuspidor (os números do `Enxame`).
static func criar(detalhe: int, especie := 0) -> ArrayMesh:
	var chave := detalhe * 10 + especie
	if _cache.has(chave):
		return _cache[chave]
	var m := _Montador.new()
	m.detalhe = detalhe
	match especie:
		1:
			m.saltador()
		2:
			m.zumbidor()
		3:
			m.couracado()
		4:
			m.cuspidor()
		_:
			m.corredor()
	var malha := m.malha()
	_cache[chave] = malha
	return malha


class _Montador:
	var detalhe := 0
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	func malha() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pos
		arr[Mesh.ARRAY_NORMAL] = nor
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am

	func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, la: Vector2, lb: Vector2, lc: Vector2, tom: float) -> void:
		# A Godot desenha a frente no sentido horário visto de fora: a ordem a, c, b com normais para fora.
		pos.append_array([a, c, b])
		nor.append_array([na, nc, nb])
		uv2.append_array([la, lc, lb])
		uv.append_array([Vector2(tom, 0), Vector2(tom, 0), Vector2(tom, 0)])

	func elipsoide(cen: Vector3, r: Vector3, lat: int, lon: int, tom := 0.0) -> void:
		var corpo := Vector2(-1, 0)
		var pts := []
		for i in lat + 1:
			var linha := []
			var th := PI * i / lat
			for j in lon + 1:
				var ph := TAU * j / lon
				var n := Vector3(sin(th) * sin(ph), cos(th), sin(th) * cos(ph))
				var nn := Vector3(n.x / r.x, n.y / r.y, n.z / r.z).normalized()
				linha.append([cen + Vector3(n.x * r.x, n.y * r.y, n.z * r.z), nn])
			pts.append(linha)
		for i in lat:
			for j in lon:
				var a: Array = pts[i][j]
				var b: Array = pts[i + 1][j]
				var c: Array = pts[i + 1][j + 1]
				var d: Array = pts[i][j + 1]
				if i > 0:
					_tri(a[0], b[0], d[0], a[1], b[1], d[1], corpo, corpo, corpo, tom)
				if i < lat - 1:
					_tri(b[0], c[0], d[0], b[1], c[1], d[1], corpo, corpo, corpo, tom)

	## Uma placa de quatro cantos, vista dos dois lados (as asas). O peso vai de 0 na junta (a e d) a 1 na ponta.
	func placa(a: Vector3, b: Vector3, c: Vector3, d: Vector3, pata: int, tom: float) -> void:
		var n := (b - a).cross(d - a).normalized()
		var la := Vector2(pata, 0)
		var lb := Vector2(pata, 1)
		_tri(a, b, c, n, n, n, la, lb, lb, tom)
		_tri(a, c, d, n, n, n, la, lb, la, tom)
		_tri(a, c, b, -n, -n, -n, la, lb, lb, tom)
		_tri(a, d, c, -n, -n, -n, la, la, lb, tom)

	## Uma caixa fina de p0 a p1 (pata, mandíbula, antena). `pata` e os pesos vão para o UV2.
	func caixa(p0: Vector3, p1: Vector3, r: float, pata: int, w0: float, w1: float, tom := 0.0) -> void:
		var d := p1 - p0
		var s := Vector3(d.z, 0, -d.x)
		if s.length() < 1e-4:
			s = Vector3(1, 0, 0)
		s = s.normalized() * r
		var u := d.cross(s).normalized() * r
		var anel := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
		var l0 := Vector2(pata, w0)
		var l1 := Vector2(pata, w1)
		for k in 4:
			var e1: Vector2 = anel[k]
			var e2: Vector2 = anel[(k + 1) % 4]
			var q0 := p0 + s * e1.x + u * e1.y
			var q1 := p0 + s * e2.x + u * e2.y
			var q2 := p1 + s * e2.x + u * e2.y
			var q3 := p1 + s * e1.x + u * e1.y
			var n := (s * (e1.x + e2.x) + u * (e1.y + e2.y)).normalized()
			_tri(q0, q1, q2, n, n, n, l0, l0, l1, tom)
			_tri(q0, q2, q3, n, n, n, l0, l1, l1, tom)

	func corredor() -> void:
		var lat := 6 if detalhe == PERTO else 3
		var lon := 9 if detalhe == PERTO else 5
		# Abdome, tórax e cabeça ao longo de Z (frente em +Z), com a barriga a uns 25 cm do chão.
		elipsoide(Vector3(0, 0.5, -0.36), Vector3(0.27, 0.22, 0.36), lat, lon)
		elipsoide(Vector3(0, 0.46, 0.06), Vector3(0.16, 0.14, 0.2), lat, lon)
		elipsoide(Vector3(0, 0.5, 0.36), Vector3(0.15, 0.13, 0.14), lat, lon, -0.2)
		if detalhe == PERTO:
			# Placas claras nas costas do abdome e o ferrão.
			elipsoide(Vector3(0, 0.6, -0.36), Vector3(0.2, 0.13, 0.3), 3, 7, 1.0)
			caixa(Vector3(0, 0.42, -0.7), Vector3(0, 0.3, -0.86), 0.035, -1, 0, 0, -0.4)
			# Olhos acesos.
			for lado in [1.0, -1.0]:
				elipsoide(Vector3(0.1 * lado, 0.56, 0.44), Vector3(0.045, 0.04, 0.04), 2, 4, 2.0)
			# Mandíbulas e antenas.
			for lado in [1.0, -1.0]:
				caixa(Vector3(0.06 * lado, 0.44, 0.46), Vector3(0.13 * lado, 0.4, 0.62), 0.025, -1, 0, 0, -0.5)
				caixa(Vector3(0.13 * lado, 0.4, 0.62), Vector3(0.04 * lado, 0.38, 0.7), 0.02, -1, 0, 0, -0.5)
				caixa(Vector3(0.06 * lado, 0.6, 0.44), Vector3(0.22 * lado, 0.82, 0.68), 0.012, -1, 0, 0, -0.3)
		# Seis patas: quadril no tórax, joelho no alto, pé no chão.
		for linha in 3:
			for lado in [1.0, -1.0]:
				var pata := (0 if lado > 0 else 3) + linha
				var hz := 0.16 - linha * 0.13
				var quadril := Vector3(0.12 * lado, 0.44, hz)
				var joelho := Vector3(0.42 * lado, 0.66, hz + (1 - linha) * 0.06)
				var tornozelo := Vector3(0.62 * lado, 0.28, hz + (1 - linha) * 0.16)
				var pe := Vector3(0.7 * lado, 0.0, hz + (1 - linha) * 0.22)
				if detalhe == PERTO:
					caixa(quadril, joelho, 0.035, pata, 0.0, 0.45)
					caixa(joelho, tornozelo, 0.028, pata, 0.45, 0.85, -0.3)
					caixa(tornozelo, pe, 0.02, pata, 0.85, 1.0, -0.3)
				else:
					caixa(quadril, joelho, 0.04, pata, 0.0, 0.5)
					caixa(joelho, pe, 0.032, pata, 0.5, 1.0, -0.3)

	## O saltador: corpo curto e alto, cabeça baixa e as patas de trás compridas, dobradas como as de um
	## gafanhoto (o joelho bem acima das costas). Mede uns 1,2 m na malha; o enxame o põe com 0,7 m.
	func saltador() -> void:
		var lat := 6 if detalhe == PERTO else 3
		var lon := 9 if detalhe == PERTO else 5
		elipsoide(Vector3(0, 0.62, -0.3), Vector3(0.22, 0.24, 0.34), lat, lon)  # abdome erguido
		elipsoide(Vector3(0, 0.56, 0.08), Vector3(0.18, 0.18, 0.2), lat, lon)  # tórax
		elipsoide(Vector3(0, 0.48, 0.34), Vector3(0.14, 0.15, 0.13), lat, lon, -0.2)  # cabeça baixa
		if detalhe == PERTO:
			# Uma crista clara nas costas, olhos grandes e as mandíbulas.
			elipsoide(Vector3(0, 0.74, -0.16), Vector3(0.1, 0.12, 0.38), 3, 6, 1.0)
			for lado in [1.0, -1.0]:
				elipsoide(Vector3(0.11 * lado, 0.55, 0.4), Vector3(0.06, 0.06, 0.05), 2, 4, 2.0)
				caixa(Vector3(0.05 * lado, 0.4, 0.44), Vector3(0.1 * lado, 0.32, 0.56), 0.025, -1, 0, 0, -0.5)
				caixa(Vector3(0.06 * lado, 0.6, 0.42), Vector3(0.18 * lado, 0.9, 0.62), 0.012, -1, 0, 0, -0.3)
		# Duas patas da frente curtas e as de trás grandes.
		for linha in 3:
			for lado in [1.0, -1.0]:
				var pata := (0 if lado > 0 else 3) + linha
				var hz := 0.18 - linha * 0.14
				var quadril := Vector3(0.13 * lado, 0.5, hz)
				var joelho: Vector3
				var pe: Vector3
				if linha < 2:
					joelho = Vector3(0.36 * lado, 0.6, hz + 0.12)
					pe = Vector3(0.5 * lado, 0.0, hz + 0.22 - linha * 0.12)
				else:
					joelho = Vector3(0.3 * lado, 1.0, hz - 0.36)  # o joelho alto, para trás
					pe = Vector3(0.42 * lado, 0.0, hz - 0.7)
				var grosso := 0.06 if linha == 2 else 0.03
				if detalhe == PERTO:
					caixa(quadril, joelho, grosso, pata, 0.0, 0.45)
					caixa(joelho, pe, grosso * 0.6, pata, 0.45, 1.0, -0.3)
				else:
					caixa(quadril, joelho, grosso * 1.1, pata, 0.0, 0.5)
					caixa(joelho, pe, grosso * 0.7, pata, 0.5, 1.0, -0.3)

	## O zumbidor: uma vespa de corpo fino, cintura estreita, ferrão e quatro asas. Voa: as patas ficam
	## penduradas (peso pequeno) e as asas batem no shader. Mede uns 1,2 m de asa a asa na malha.
	func zumbidor() -> void:
		var lat := 5 if detalhe == PERTO else 3
		var lon := 8 if detalhe == PERTO else 5
		elipsoide(Vector3(0, 0.55, -0.36), Vector3(0.14, 0.13, 0.3), lat, lon, 1.0)  # abdome com faixas claras
		if detalhe == PERTO:
			for k in 3:
				elipsoide(Vector3(0, 0.56, -0.26 - k * 0.13), Vector3(0.145, 0.135, 0.03), 2, lon, -0.4)
		elipsoide(Vector3(0, 0.56, 0.02), Vector3(0.11, 0.11, 0.15), lat, lon)  # tórax
		elipsoide(Vector3(0, 0.56, 0.24), Vector3(0.1, 0.1, 0.09), lat, lon, -0.2)  # cabeça
		caixa(Vector3(0, 0.52, -0.64), Vector3(0, 0.44, -0.78), 0.02, -1, 0, 0, -0.4)  # ferrão
		if detalhe == PERTO:
			for lado in [1.0, -1.0]:
				elipsoide(Vector3(0.07 * lado, 0.6, 0.28), Vector3(0.045, 0.05, 0.04), 2, 4, 2.0)
		# Quatro asas: placas finas que saem do tórax para os lados, um pouco para trás.
		for lado in [1.0, -1.0]:
			var asa := 6 if lado > 0 else 7
			for k in 2:
				var j0 := Vector3(0.07 * lado, 0.66, 0.1 - k * 0.12)
				var j1 := Vector3(0.07 * lado, 0.66, 0.0 - k * 0.12)
				var p0 := Vector3((0.6 - k * 0.14) * lado, 0.7, -0.02 - k * 0.16)
				var p1 := Vector3((0.52 - k * 0.14) * lado, 0.7, -0.2 - k * 0.16)
				placa(j0, p0, p1, j1, asa, 3.0)
		# Seis patas finas, penduradas.
		if detalhe == PERTO:
			for linha in 3:
				for lado in [1.0, -1.0]:
					var pata := (0 if lado > 0 else 3) + linha
					var hz := 0.08 - linha * 0.08
					caixa(Vector3(0.05 * lado, 0.48, hz), Vector3(0.16 * lado, 0.36, hz - 0.04), 0.012, pata, 0.0, 0.1, -0.3)
					caixa(Vector3(0.16 * lado, 0.36, hz - 0.04), Vector3(0.2 * lado, 0.2, hz - 0.12), 0.01, pata, 0.1, 0.15, -0.3)

	## O couraçado: um besouro baixo e largo, de carapaça em domo, com um escudo claro e grosso na frente (é por
	## onde o tiro não entra) e um chifre curto. Seis patas grossas. 1,2 m na malha; o enxame o põe com 1,6 m.
	func couracado() -> void:
		var lat := 6 if detalhe == PERTO else 3
		var lon := 10 if detalhe == PERTO else 5
		elipsoide(Vector3(0, 0.5, -0.14), Vector3(0.42, 0.3, 0.48), lat, lon)  # os élitros
		elipsoide(Vector3(0, 0.48, 0.36), Vector3(0.38, 0.27, 0.13), lat, lon, 1.0)  # o escudo
		elipsoide(Vector3(0, 0.3, 0.46), Vector3(0.15, 0.11, 0.12), lat, lon, -0.2)  # a cabeça, embaixo
		if detalhe == PERTO:
			caixa(Vector3(0, 0.81, 0.24), Vector3(0, 0.8, -0.56), 0.018, -1, 0, 0, -0.6)  # a fenda dos élitros
			caixa(Vector3(0, 0.62, 0.46), Vector3(0, 0.84, 0.64), 0.05, -1, 0, 0, 1.0)  # o chifre
			for lado in [1.0, -1.0]:
				elipsoide(Vector3(0.1 * lado, 0.33, 0.55), Vector3(0.035, 0.03, 0.03), 2, 4, 2.0)
				caixa(Vector3(0.07 * lado, 0.24, 0.55), Vector3(0.14 * lado, 0.2, 0.66), 0.035, -1, 0, 0, -0.5)
		for linha in 3:
			for lado in [1.0, -1.0]:
				var pata := (0 if lado > 0 else 3) + linha
				var hz := 0.2 - linha * 0.2
				var quadril := Vector3(0.28 * lado, 0.36, hz)
				var joelho := Vector3(0.58 * lado, 0.5, hz + (1 - linha) * 0.06)
				var pe := Vector3(0.72 * lado, 0.0, hz + (1 - linha) * 0.16)
				if detalhe == PERTO:
					caixa(quadril, joelho, 0.06, pata, 0.0, 0.45)
					caixa(joelho, pe, 0.045, pata, 0.45, 1.0, -0.3)
				else:
					caixa(quadril, joelho, 0.065, pata, 0.0, 0.5)
					caixa(joelho, pe, 0.05, pata, 0.5, 1.0, -0.3)

	## O cuspidor: um saco de ácido grande e erguido atrás, que brilha por dentro, o tórax pequeno e a cabeça
	## alta num pescoço, com a boca acesa. Patas compridas e finas. 1,2 m na malha (o enxame mantém).
	func cuspidor() -> void:
		var lat := 6 if detalhe == PERTO else 3
		var lon := 10 if detalhe == PERTO else 5
		elipsoide(Vector3(0, 0.74, -0.32), Vector3(0.3, 0.3, 0.34), lat, lon, 4.0)  # o saco de ácido
		if detalhe == PERTO:
			for k in 3:
				elipsoide(Vector3(0, 0.75, -0.18 - k * 0.13), Vector3(0.31, 0.31, 0.025), 2, lon, -0.3)  # as costelas
		elipsoide(Vector3(0, 0.6, 0.06), Vector3(0.15, 0.15, 0.18), lat, lon)  # o tórax
		caixa(Vector3(0, 0.66, 0.18), Vector3(0, 0.86, 0.34), 0.06, -1, 0, 0, -0.2)  # o pescoço
		elipsoide(Vector3(0, 0.9, 0.4), Vector3(0.12, 0.1, 0.13), lat, lon, -0.2)  # a cabeça
		caixa(Vector3(0, 0.86, 0.5), Vector3(0, 0.82, 0.6), 0.04, -1, 0, 0, 4.0)  # a boca acesa
		if detalhe == PERTO:
			for lado in [1.0, -1.0]:
				elipsoide(Vector3(0.08 * lado, 0.94, 0.47), Vector3(0.035, 0.035, 0.03), 2, 4, 2.0)
		for linha in 3:
			for lado in [1.0, -1.0]:
				var pata := (0 if lado > 0 else 3) + linha
				var hz := 0.14 - linha * 0.14
				var quadril := Vector3(0.12 * lado, 0.54, hz)
				var joelho := Vector3(0.46 * lado, 0.86, hz + (1 - linha) * 0.08)
				var pe := Vector3(0.64 * lado, 0.0, hz + (1 - linha) * 0.22)
				if detalhe == PERTO:
					caixa(quadril, joelho, 0.03, pata, 0.0, 0.45)
					caixa(joelho, pe, 0.022, pata, 0.45, 1.0, -0.3)
				else:
					caixa(quadril, joelho, 0.035, pata, 0.0, 0.5)
					caixa(joelho, pe, 0.028, pata, 0.5, 1.0, -0.3)
