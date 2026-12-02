class_name InsetoMalha
extends RefCounted
## A malha do corredor (doc §12.1), feita por código, com a frente em +Z e 1,2 m de comprimento.
## Ideia do `bugMesh.ts` do Outpost 7: elipsoides no corpo e caixas nas patas.
## Atributos lidos pelo `inseto.gdshader`:
## - UV.x: tom da peça (0 casco, 1 placa clara, 2 olho aceso, negativo mais escuro);
## - UV2: (pata, peso). Pata de 0 a 5 (0–2 esquerda, 3–5 direita, de frente para trás) ou -1 no corpo; o peso
##   vai de 0 no quadril a 1 no pé e diz quanto a pata mexe.

const PERTO := 0
const LONGE := 1

static var _cache := {}


static func criar(detalhe: int) -> ArrayMesh:
	if _cache.has(detalhe):
		return _cache[detalhe]
	var m := _Montador.new()
	m.detalhe = detalhe
	m.corredor()
	var malha := m.malha()
	_cache[detalhe] = malha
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
