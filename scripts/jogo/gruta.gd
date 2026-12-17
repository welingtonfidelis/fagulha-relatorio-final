class_name Gruta
extends Node3D
## A gruta do cofre (relatório §348; refeita no §349 pelo estudo dele e no §350 pelo teste dele). O chão, as paredes,
## a fenda, o corredor e os túneis dos cortes são do relevo (`Mundo.gruta`); aqui fica o que o relevo não faz:
## - a pedra por cima (`Pedra`): o teto em arco do corredor coberto, da boca (`s_boca`) até entrar 1 m no salão, a
##   cúpula fechada do salão e o teto dos túneis dos cortes. Por cima delas, a pedra rente ao relevo de antes, que tampa
##   o corte visto de longe. Com corpo sólido (`Solido.exato`): a câmera, os tiros e o esbarrar da sonda batem nela;
## - o escuro de dentro: sondas de reflexo com a luz ambiente quase preta no corredor coberto, nos cortes e no salão.
##   O resto do escuro (o sol, o céu, a névoa preta e os faróis da sonda acesos) é do `DiaNoite.gruta`. Nenhuma luz
##   própria: lá dentro só a sonda ilumina ("a caverna escura, com luz da sonda apenas", ele, §350);
## - os veios acesos no chão, que levam o olho da fenda ao fundo e aos cortes, e os casulos ao pé das paredes, que
##   brilham sem iluminar nada em volta;
## - o fundo escuro dos túneis dos cortes, de onde as ondas do estudo saem andando (`ModoSonda._ondas`).
## A colônia acorda com o estudo do cofre (`agitada`, posto pelo `ModoSonda`): os veios correm e os casulos pulsam.

const PASSO := 1.0  # m entre os pontos da laje do corredor
const RUIDO := 0.55  # m de pedra irregular no teto
const VOLTAS := 120  # pontos de uma volta da cúpula
const SOBE := 0.4  # a pedra de cima fica tanto acima do relevo de antes (tampa o corte)
const AMBIENTE := Color(0.02, 0.015, 0.012)  # a luz que sobra lá dentro
const LONGE := 200.0  # m: daqui para lá, nada de dentro aparece
const CORTE_ARCO := 1.5  # o teto do túnel do corte desce tanto do meio até a ponta da laje

var mundo: Mundo
var agitada := false  # o estudo do cofre: a colônia acorda
var triangulos := 0
var ovos := 0
var _ruido: FastNoiseLite
var _c := Vector2.ZERO
var _fundo := 0.0
var _acorda := 0.0
var _mat_veio: ShaderMaterial
var _mat_ovo: ShaderMaterial


func montar(m: Mundo) -> void:
	mundo = m
	name = "Gruta"
	var t0 := Time.get_ticks_usec()
	_ruido = FastNoiseLite.new()
	_ruido.seed = m.semente
	_ruido.frequency = 0.21
	_ruido.fractal_octaves = 2
	_c = m.gruta["c"]
	_fundo = m.gruta["fundo"]
	var pedra := Node3D.new()
	pedra.name = "Pedra"
	add_child(pedra)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_corredor(st)
	_cupula(st)
	for ct in m.gruta_cortes():
		_corte(st, ct)
	var malha := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Teto"
	mi.mesh = malha
	mi.material_override = _material(m)
	pedra.add_child(mi)
	triangulos = malha.get_faces().size() / 3
	Solido.exato(pedra)
	_mat_veio = ShaderMaterial.new()
	_mat_veio.shader = load("res://scripts/jogo/gruta_veio.gdshader")
	_mat_ovo = ShaderMaterial.new()
	_mat_ovo.shader = load("res://scripts/jogo/gruta_ovo.gdshader")
	_escuro()
	_veios()
	_ovos()
	_fundos()
	_mat_veio.set_shader_parameter("acorda", 0.0)
	_mat_ovo.set_shader_parameter("acorda", 0.0)
	print("GRUTA: corredor coberto de %d m, a cúpula do salão e %d cortes: %d triângulos de pedra, %d casulos, em %d ms" % [
		roundi(float(m.gruta["s_fim"]) - float(m.gruta["s_boca"])), m.gruta_cortes().size(), triangulos, ovos,
		(Time.get_ticks_usec() - t0) / 1000])


func _process(delta: float) -> void:
	var a := move_toward(_acorda, 1.0 if agitada else 0.0, delta * (0.5 if agitada else 0.12))
	if a != _acorda:
		_acorda = a
		_mat_veio.set_shader_parameter("acorda", a)
		_mat_ovo.set_shader_parameter("acorda", a)


# ---------------------------------------------------------------- a pedra

## O teto do corredor em (q), a `u` da meia largura da laje (0 no meio, ±1 nas pontas, dentro do paredão).
func _teto_corredor(q: Vector2, u: float) -> float:
	return _fundo + Mundo.GRUTA_TETO - Mundo.GRUTA_ARCO * u * u + RUIDO * _ruido.get_noise_2d(q.x, q.y)


## O teto da cúpula em (q), a `r` m do meio do salão.
func _teto_cupula(q: Vector2, r: float) -> float:
	return _fundo + Mundo.gruta_cupula(r) + RUIDO * _ruido.get_noise_2d(q.x, q.y) * minf(1.0, r / 3.0)


## A pedra de cima em (q): rente ao relevo de antes (um pouco acima dele em cima do corte, para tampá-lo, e afundando
## nele além do corte, `fora` m), nunca mais fina que o mínimo em cima do teto.
func _cima(q: Vector2, fora: float, teto: float) -> float:
	var sobe := lerpf(SOBE, -0.6, Mundo._suave(0.0, 1.5, fora))
	return maxf(mundo.altura_sem_gruta(q.x, q.y) + sobe, teto + Mundo.GRUTA_GROSSO * 0.6)


## A laje do corredor coberto: pelo caminho de `s_boca` a `s_fim`, de uma ponta à outra (dentro do paredão).
func _corredor(st: SurfaceTool) -> void:
	var m := mundo
	var s0: float = m.gruta["s_boca"]
	var s1: float = m.gruta["s_fim"]
	var ns := maxi(2, ceili((s1 - s0) / PASSO) + 1)
	var nv := 23
	var baixo := PackedVector3Array()
	var alto := PackedVector3Array()
	baixo.resize(ns * nv)
	alto.resize(ns * nv)
	for i in ns:
		var s := lerpf(s0, s1, float(i) / (ns - 1))
		var eixo := m.gruta_ponto(s)
		var rumo := m.gruta_rumo(s)
		var lado := Vector2(-rumo.y, rumo.x)
		var corte := m.gruta_largo(s) + m.gruta_parede(s)
		var larg := corte + 1.5
		for j in nv:
			var u := lerpf(-1.0, 1.0, float(j) / (nv - 1))
			var q := eixo + lado * larg * u
			var teto := _teto_corredor(q, u)
			var cima := _cima(q, absf(u) * larg - corte, teto)
			var dc := q.distance_to(_c)
			if dc < Mundo.GRUTA_CAMARA + 1.0:  # no salão, a laje não passa da cúpula (a verga da entrada)
				cima = clampf(_fundo + Mundo.gruta_cupula(dc), teto + 0.3, cima)
			baixo[i * nv + j] = Vector3(q.x, teto, q.y)
			alto[i * nv + j] = Vector3(q.x, cima, q.y)
	_laje(st, baixo, alto, ns, nv, PackedByteArray(), false)


## A cúpula do salão, fechada: em anéis do meio até além da parede, sem o pedaço por onde o corredor entra (a laje
## dele).
func _cupula(st: SurfaceTool) -> void:
	var m := mundo
	var r0 := 0.0
	var r1 := Mundo.GRUTA_CAMARA + Mundo.GRUTA_PAREDE + 3.0
	var ni := ceili(r1 - r0) + 1
	var nj := VOLTAS
	var corte := Mundo.GRUTA_CAMARA + Mundo.GRUTA_PAREDE + 1.0
	var s_fim: float = m.gruta["s_fim"]
	var baixo := PackedVector3Array()
	var alto := PackedVector3Array()
	baixo.resize(ni * nj)
	alto.resize(ni * nj)
	for i in ni:
		var r := lerpf(r0, r1, float(i) / (ni - 1))
		for j in nj:
			var q := _c + Vector2.from_angle(j * TAU / nj) * r
			var teto := _teto_cupula(q, r)
			var fora := r - corte
			baixo[i * nj + j] = Vector3(q.x, teto, q.y)
			alto[i * nj + j] = Vector3(q.x, _cima(q, fora, teto), q.y)
	var tira := PackedByteArray()
	tira.resize((ni - 1) * nj)
	for ci in ni - 1:
		var r := lerpf(r0, r1, (ci + 0.5) / (ni - 1))
		for cj in nj:
			var x := 0
			if r >= Mundo.GRUTA_CAMARA - 1.5:
				var q := _c + Vector2.from_angle((cj + 0.5) * TAU / nj) * r
				var p := m.gruta_perto(q)
				if p.y <= s_fim - 0.5 and p.x <= m.gruta_largo(p.y) + m.gruta_parede(p.y) + 1.5:
					x = 1
			tira[ci * nj + cj] = x
	_laje(st, baixo, alto, ni, nj, tira, true)


## O teto do túnel de um corte: do pé da parede do corredor até além do fundo, de uma ponta à outra (dentro da rocha).
## A beira de perto é a verga em cima da abertura, na parede do corredor.
func _corte(st: SurfaceTool, ct: Dictionary) -> void:
	var base: Vector2 = ct["base"]
	var d: Vector2 = ct["dir"]
	var lado := Vector2(-d.y, d.x)
	var t0 := Mundo.GRUTA_LARGO + 0.8
	var t1 := Mundo.GRUTA_LARGO + Mundo.GRUTA_CORTE_FUNDO + 4.0
	var corte := Mundo.GRUTA_CORTE_LARGO + Mundo.GRUTA_CORTE_PAREDE
	var larg := corte + 1.0
	var ni := ceili((t1 - t0) / PASSO) + 1
	var nj := 13
	var baixo := PackedVector3Array()
	var alto := PackedVector3Array()
	baixo.resize(ni * nj)
	alto.resize(ni * nj)
	for i in ni:
		var t := lerpf(t0, t1, float(i) / (ni - 1))
		for j in nj:
			var u := lerpf(-1.0, 1.0, float(j) / (nj - 1))
			var q := base + d * t + lado * larg * u
			var teto := _fundo + Mundo.GRUTA_CORTE_TETO - CORTE_ARCO * u * u + 0.35 * RUIDO * _ruido.get_noise_2d(q.x, q.y)
			baixo[i * nj + j] = Vector3(q.x, teto, q.y)
			alto[i * nj + j] = Vector3(q.x, _cima(q, absf(u) * larg - corte, teto), q.y)
	_laje(st, baixo, alto, ni, nj, PackedByteArray(), false)


## A laje de pedra de uma grade de ni × nj pontos (`baixo`: o teto, virado para baixo; `alto`: a pedra de cima). Os
## quadrados marcados em `fora` ficam sem laje; `volta`: a grade fecha em j (a cúpula). Nas bordas, a parede de pedra
## entre o teto e o alto, virada para fora (a boca do corredor, a verga dos cortes).
func _laje(st: SurfaceTool, baixo: PackedVector3Array, alto: PackedVector3Array, ni: int, nj: int, fora: PackedByteArray,
		volta: bool) -> void:
	var nc := nj if volta else nj - 1
	var tem := func(ci: int, cj: int) -> bool:
		if ci < 0 or ci >= ni - 1:
			return false
		if volta:
			cj = posmod(cj, nc)
		elif cj < 0 or cj >= nc:
			return false
		return fora.is_empty() or fora[ci * nc + cj] == 0
	for ci in ni - 1:
		for cj in nc:
			if not tem.call(ci, cj):
				continue
			var cj1 := (cj + 1) % nj
			var a := ci * nj + cj
			var b := ci * nj + cj1
			var c := (ci + 1) * nj + cj
			var d := (ci + 1) * nj + cj1
			_quad(st, baixo[a], baixo[b], baixo[d], baixo[c], Vector3.DOWN)
			_quad(st, alto[a], alto[b], alto[d], alto[c], Vector3.UP)
			var meio := (baixo[a] + baixo[d]) * 0.5
			for viz: Array in [[ci - 1, cj, a, b], [ci + 1, cj, c, d], [ci, cj - 1, a, c], [ci, cj + 1, b, d]]:
				if tem.call(viz[0], viz[1]):
					continue
				var p0: int = viz[2]
				var p1: int = viz[3]
				var para := (baixo[p0] + baixo[p1]) * 0.5 - meio
				para.y = 0.0
				_quad(st, baixo[p0], baixo[p1], alto[p1], alto[p0], para.normalized())


## Dois triângulos de a, b, c, d (em volta), virados para `n` (a frente no sentido da Godot) e com a normal deles.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_tri(st, a, b, c, n)
	_tri(st, a, c, d, n)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var f := (c - a).cross(b - a)
	if f.length_squared() < 1e-10:
		return
	if f.dot(n) < 0.0:
		var t := b
		b = c
		c = t
		f = -f
	f = f.normalized()
	for p in [a, b, c]:
		st.set_normal(f)
		st.add_vertex(p)


## A rocha do paredão do bioma, projetada de lado pelo mundo (sem UV), na cor da serra.
func _material(m: Mundo) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var alto := TerrenoTeste.chao_alto(m.bioma)
	var caminho := "res://assets/chao/%s/rocha_albedo.webp" % m.bioma if alto else "res://assets/chao/rocha_albedo.png"
	var escala := 0.18
	if alto:
		for d: Array in ChaoAlto.D[m.bioma]:
			if d[0] == "rocha":
				escala = float(d[2])
	if ResourceLoader.exists(caminho):
		mat.albedo_texture = load(caminho)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * escala
	mat.uv1_triplanar_sharpness = 4.0
	mat.albedo_color = m.cor(_c.x, _c.y, m.altura_sem_gruta(_c.x, _c.y), 0.35)
	mat.roughness = 1.0
	mat.metallic_specular = 0.1  # (com o brilho padrão, de noite a laje refletia o céu e ficava azulada)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


# ---------------------------------------------------------------- o escuro

## As sondas de reflexo de dentro: a luz ambiente quase preta no salão, no corredor coberto (em pedaços pelo caminho)
## e nos túneis dos cortes. As caixas não passam do teto (a encosta da serra lá em cima fica com a luz de sempre).
func _escuro() -> void:
	var m := mundo
	var r := Mundo.GRUTA_CAMARA + 1.5
	var alto := Mundo.GRUTA_CUPULA + 1.0
	var p := _reflexo(Vector3(2.0 * r, alto, 2.0 * r))
	p.position = Vector3(_c.x, _fundo + alto * 0.5 - 0.5, _c.y)
	var s0: float = m.gruta["s_boca"]
	var s1: float = m.gruta["s_fim"]
	var n := maxi(1, ceili((s1 - s0) / 8.0))
	alto = Mundo.GRUTA_TETO + 1.0
	for k in n:
		var a := lerpf(s0, s1, float(k) / n)
		var b := lerpf(s0, s1, float(k + 1) / n)
		var meio := (a + b) * 0.5
		var q := m.gruta_ponto(meio)
		var rumo := m.gruta_rumo(meio)
		var pk := _reflexo(Vector3(2.0 * (m.gruta_largo(meio) + m.gruta_parede(meio)), alto, b - a + 3.0))
		pk.position = Vector3(q.x, _fundo + alto * 0.5 - 0.5, q.y)
		pk.rotation.y = atan2(rumo.x, rumo.y)
	alto = Mundo.GRUTA_CORTE_TETO + 1.0
	for ct in m.gruta_cortes():
		var d: Vector2 = ct["dir"]
		var meio := (ct["base"] as Vector2) + d * (Mundo.GRUTA_LARGO + Mundo.GRUTA_CORTE_FUNDO * 0.5 + 1.0)
		var pk := _reflexo(Vector3(2.0 * (Mundo.GRUTA_CORTE_LARGO + Mundo.GRUTA_CORTE_PAREDE), alto, Mundo.GRUTA_CORTE_FUNDO + 4.0))
		pk.position = Vector3(meio.x, _fundo + alto * 0.5 - 0.5, meio.y)
		pk.rotation.y = atan2(d.x, d.y)


func _reflexo(tamanho: Vector3) -> ReflectionProbe:
	var p := ReflectionProbe.new()
	p.size = tamanho
	p.interior = true
	p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	p.ambient_color = AMBIENTE
	p.ambient_color_energy = 1.0
	p.intensity = 0.3
	p.blend_distance = 2.0
	p.max_distance = 60.0
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(p)
	return p


# ---------------------------------------------------------------- a colônia

## Os veios acesos, só no chão (o teto fica no escuro): o do meio, da frente da fenda até o monte do cofre (com
## galhos de lado), os do pé das paredes do corredor coberto, os do salão do monte até a parede e um para dentro de
## cada corte, até o fundo.
func _veios() -> void:
	var m := mundo
	var rng := RandomNumberGenerator.new()
	rng.seed = m.semente + 3491
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s_boca: float = m.gruta["s_boca"]
	var s_fim: float = m.gruta["s_fim"]
	var s_total: float = m.gruta["s_total"]
	var R := Mundo.GRUTA_CAMARA
	# o do meio do chão
	var ini := Mundo.GRUTA_ANTES - 3.0
	var fim := s_total - Mundo.GRUTA_MONTE_R * 0.7
	var pts := PackedVector3Array()
	var larg := PackedFloat32Array()
	var galhos: Array[Vector3] = []
	var s := ini
	var prox_galho := ini + rng.randf_range(4.0, 8.0)
	while s <= fim:
		var eixo := m.gruta_ponto(s)
		var rumo := m.gruta_rumo(s)
		var lado := Vector2(-rumo.y, rumo.x)
		var v := 1.5 * _ruido.get_noise_1d(s * 0.55 + 40.0) + 0.3 * _ruido.get_noise_1d(s * 1.7)
		var q := eixo + lado * v
		pts.append(Vector3(q.x, m.altura(q.x, q.y) + 0.05, q.y))
		larg.append(lerpf(0.1, 0.34, 0.5 + 0.5 * _ruido.get_noise_1d(s * 1.1 + 7.0)) * minf(1.0, (s - ini) / 4.0 + 0.15))
		if s >= prox_galho:
			prox_galho = s + rng.randf_range(4.0, 8.0)
			var g := rumo.rotated(deg_to_rad(rng.randf_range(35.0, 60.0)) * (1.0 if rng.randf() < 0.5 else -1.0))
			galhos.append(Vector3(q.x, q.y, atan2(g.y, g.x)))
		s += 0.7
	_fita(st, pts, larg, Vector3.UP)
	for gl in galhos:
		var comp := rng.randf_range(2.0, 4.0)
		var gp := PackedVector3Array()
		var gw := PackedFloat32Array()
		var ang := gl.z
		var q := Vector2(gl.x, gl.y)
		var n := ceili(comp / 0.5)
		for k in n + 1:
			gp.append(Vector3(q.x, m.altura(q.x, q.y) + 0.045, q.y))
			gw.append(lerpf(0.16, 0.03, float(k) / n))
			ang += rng.randf_range(-0.12, 0.12)
			q += Vector2.from_angle(ang) * 0.5
		_fita(st, gp, gw, Vector3.UP)
	# ao pé das paredes do corredor coberto
	for sl: float in [-1.0, 1.0]:
		pts = PackedVector3Array()
		larg = PackedFloat32Array()
		s = s_boca - 2.0
		while s <= s_fim:
			var eixo := m.gruta_ponto(s)
			var rumo := m.gruta_rumo(s)
			var q := eixo + Vector2(-rumo.y, rumo.x) * sl * (m.gruta_largo(s) - 0.35 + 0.25 * _ruido.get_noise_1d(s * 0.8 + sl * 50.0))
			pts.append(Vector3(q.x, m.altura(q.x, q.y) + 0.05, q.y))
			larg.append(lerpf(0.08, 0.22, 0.5 + 0.5 * _ruido.get_noise_1d(s * 1.7 + sl * 20.0)))
			s += 0.7
		_fita(st, pts, larg, Vector3.UP)
	# no salão: do monte até a parede, longe da entrada
	var entra := (m.gruta_ponto(s_fim) - _c).normalized()
	for k in 7:
		var d := entra.rotated(deg_to_rad(40.0 + k * 280.0 / 6.0 + rng.randf_range(-12.0, 12.0)))
		pts = PackedVector3Array()
		larg = PackedFloat32Array()
		var r := Mundo.GRUTA_MONTE_R * 0.75
		var ate := R - 0.3
		var fase := rng.randf() * 100.0
		while r <= ate:
			var q := _c + d.rotated(0.12 * _ruido.get_noise_1d(r * 0.5 + fase)) * r
			pts.append(Vector3(q.x, m.altura(q.x, q.y) + 0.05, q.y))
			larg.append(lerpf(0.1, 0.3, 0.5 + 0.5 * _ruido.get_noise_1d(r * 1.3 + fase)) * minf(1.0, (ate - r) / 2.0 + 0.2))
			r += 0.7
		_fita(st, pts, larg, Vector3.UP)
	# e do meio do corredor para dentro de cada corte, até o fundo dele
	for ct in m.gruta_cortes():
		var d: Vector2 = ct["dir"]
		var base: Vector2 = ct["base"]
		pts = PackedVector3Array()
		larg = PackedFloat32Array()
		var t := 1.0
		var ate := Mundo.GRUTA_LARGO + Mundo.GRUTA_CORTE_FUNDO - 0.3
		var fase := rng.randf() * 100.0
		while t <= ate:
			var q := base + d * t + Vector2(-d.y, d.x) * 0.6 * _ruido.get_noise_1d(t * 0.6 + fase)
			pts.append(Vector3(q.x, m.altura(q.x, q.y) + 0.05, q.y))
			larg.append(lerpf(0.12, 0.32, t / ate))
			t += 0.6
		_fita(st, pts, larg, Vector3.UP)
	var mi := MeshInstance3D.new()
	mi.name = "Veios"
	mi.mesh = st.commit()
	mi.material_override = _mat_veio
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = LONGE
	add_child(mi)


## Uma fita pelos pontos `pts`, das larguras `larg`, deitada na superfície de normal `n` (UV: x de lado a lado, y em
## metros pelo comprido).
func _fita(st: SurfaceTool, pts: PackedVector3Array, larg: PackedFloat32Array, n: Vector3) -> void:
	var k := pts.size()
	if k < 2:
		return
	var dist := 0.0
	var ant_l := Vector3.ZERO
	var ant_r := Vector3.ZERO
	var ant_d := 0.0
	for i in k:
		var tg := pts[mini(i + 1, k - 1)] - pts[maxi(i - 1, 0)]
		var de_lado := tg.cross(n).normalized() * larg[i] * 0.5
		if i > 0:
			dist += pts[i].distance_to(pts[i - 1])
		var l := pts[i] - de_lado
		var r := pts[i] + de_lado
		if i > 0:
			_tri_uv(st, [ant_l, ant_r, r], [Vector2(0, ant_d), Vector2(1, ant_d), Vector2(1, dist)], n)
			_tri_uv(st, [ant_l, r, l], [Vector2(0, ant_d), Vector2(1, dist), Vector2(0, dist)], n)
		ant_l = l
		ant_r = r
		ant_d = dist


func _tri_uv(st: SurfaceTool, p: Array, uv: Array, n: Vector3) -> void:
	var f := ((p[2] as Vector3) - (p[0] as Vector3)).cross((p[1] as Vector3) - (p[0] as Vector3))
	if f.length_squared() < 1e-12:
		return
	var ordem := [0, 1, 2] if f.dot(n) >= 0.0 else [0, 2, 1]
	for i: int in ordem:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])


## Os casulos: em cachos ao pé da parede do salão (longe da entrada e das tocas), dos dois lados de cada toca e ao pé
## das paredes do corredor coberto, mais juntos perto do salão.
func _ovos() -> void:
	var m := mundo
	var rng := RandomNumberGenerator.new()
	rng.seed = m.semente + 3492
	var xs: Array[Transform3D] = []
	var fases: Array[float] = []
	var R := Mundo.GRUTA_CAMARA
	var s_boca: float = m.gruta["s_boca"]
	var s_fim: float = m.gruta["s_fim"]
	var entra := (m.gruta_ponto(s_fim) - _c).normalized()
	var cortes := m.gruta_cortes()
	for k in 16:
		var d := Vector2.from_angle(k * TAU / 16.0 + rng.randf_range(-0.12, 0.12))
		if d.dot(entra) > cos(deg_to_rad(30.0)):
			continue
		_cacho(xs, fases, _c + d * rng.randf_range(R - 1.2, R - 0.7), rng.randi_range(4, 8), 1.0, rng)
	var meio_corte := Mundo.GRUTA_CORTE_LARGO + Mundo.GRUTA_CORTE_PAREDE
	for ct in cortes:
		var d: Vector2 = ct["dir"]
		var base: Vector2 = ct["base"]
		var lado := Vector2(-d.y, d.x)
		for sl: float in [-1.0, 1.0]:  # dos dois lados da abertura, e lá dentro, ao pé das paredes do túnel
			_cacho(xs, fases, base + d * (Mundo.GRUTA_LARGO - 0.8) + lado * sl * (meio_corte + 1.2), rng.randi_range(3, 5), 0.9, rng)
			_cacho(xs, fases, base + d * (Mundo.GRUTA_LARGO + Mundo.GRUTA_CORTE_FUNDO * 0.6) + lado * sl * (Mundo.GRUTA_CORTE_LARGO - 0.7),
				rng.randi_range(2, 4), 0.8, rng)
	var s := s_boca + 2.0
	var sl := 1.0
	while s < s_fim:
		if rng.randf() < 0.35 + 0.5 * (s - s_boca) / maxf(s_fim - s_boca, 1.0):
			var eixo := m.gruta_ponto(s)
			var rumo := m.gruta_rumo(s)
			var para := Vector2(-rumo.y, rumo.x) * sl
			var livre := true
			for ct in cortes:  # (a abertura dos cortes fica livre)
				if absf(s - float(ct["s"])) < meio_corte + 2.5 and para.dot(ct["dir"]) > 0.0:
					livre = false
			if livre:
				_cacho(xs, fases, eixo + para * (m.gruta_largo(s) - 0.7), rng.randi_range(3, 6), 0.8, rng)
		sl = -sl
		s += rng.randf_range(3.0, 5.0)
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 14
	esf.rings = 9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = esf
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_custom_data(i, Color(fases[i], 0.0, 0.0, 0.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Casulos"
	mmi.multimesh = mm
	mmi.material_override = _mat_ovo
	mmi.visibility_range_end = LONGE
	add_child(mmi)
	ovos = xs.size()


## Um cacho de `n` casulos em volta de `centro`, meio enterrados no chão ao pé da parede.
func _cacho(xs: Array[Transform3D], fases: Array[float], centro: Vector2, n: int, escala: float,
		rng: RandomNumberGenerator) -> void:
	var m := mundo
	for i in n:
		var q := centro + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 0.9) * escala
		var t := rng.randf_range(0.5, 1.0) * escala
		var h := minf(m.altura(q.x, q.y), _fundo + 0.8)  # (ao pé da parede, nunca pendurado nela)
		var nrm := Vector3(m.altura(q.x - 0.5, q.y) - m.altura(q.x + 0.5, q.y), 1.0,
			m.altura(q.x, q.y - 0.5) - m.altura(q.x, q.y + 0.5)).normalized()
		var cima := nrm.lerp(Vector3.UP, 0.5).normalized()
		cima = (cima + Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.25, 0.25))).normalized()
		var b := Basis(Quaternion(Vector3.UP, cima)) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(t, t * 1.3, t))
		xs.append(Transform3D(b, Vector3(q.x, h + 0.3 * t * 1.3, q.y)))
		fases.append(rng.randf())


## O fundo dos túneis dos cortes: o escuro de um túnel que segue para dentro da serra.
func _fundos() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/jogo/gruta_toca.gdshader")
	var alto := Mundo.GRUTA_CORTE_TETO + 0.6
	for ct in mundo.gruta_cortes():
		var d: Vector2 = ct["dir"]
		var q := QuadMesh.new()
		q.size = Vector2(2.0 * (Mundo.GRUTA_CORTE_LARGO + 1.2), alto)
		var mi := MeshInstance3D.new()
		mi.name = "FundoDoCorte"
		mi.mesh = q
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = LONGE
		var p: Vector2 = (ct["fim"] as Vector2) + d * 0.8  # (o chão segue plano mais 1 m atrás dele)
		mi.position = Vector3(p.x, _fundo + alto * 0.5 - 0.3, p.y)
		mi.rotation.y = atan2(-d.x, -d.y)  # (a frente do quadrado para a boca do corte)
		add_child(mi)
