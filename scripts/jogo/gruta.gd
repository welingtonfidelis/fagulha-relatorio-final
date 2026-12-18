class_name Gruta
extends Node3D
## A gruta do cofre (relatório §348–§351). O chão, as paredes do relevo e o caminho da sonda e do enxame são do
## `Mundo.gruta`; aqui fica o que o relevo não faz:
## - a pedra do teto (`Pedra`, com corpo sólido): o teto do corredor coberto, a cúpula do salão e o teto dos túneis dos
##   cortes. Sem abóbada lisa: as ondas largas da pedra, o alto que corre de um lado para o outro, as placas do
##   arenito em degraus e pedras penduradas ("o teto da caverna não tão perfeitamente reto", ele, §351). No meio do
##   corredor ele não desce de `MEIO_LIVRE` (a câmera atrás da sonda);
## - a casca das paredes (`Paredes`, sem corpo): a rocha com bojos e degraus por cima da parede do relevo, que na grade
##   de 1 m do Terrain3D ficava lisa (§351). A sonda e os insetos esbarram no relevo, logo atrás dela;
## - o escuro de dentro: sondas de reflexo com a luz ambiente quase preta. O resto do escuro (o sol, o céu, a névoa e os
##   faróis da sonda acesos) é do `DiaNoite.gruta`. Nenhuma luz própria: lá dentro só a sonda ilumina (§350);
## - os casulos, só dentro dos túneis dos cortes, de onde as ondas do estudo saem (§351), e o fundo escuro dos túneis;
## - na fenda de fora, os blocos de arenito, as carapaças e os arbustos secos (o kit de `tools/gruta_blender.py`).
## A colônia acorda com o estudo do cofre (`agitada`, posto pelo `ModoSonda`): os casulos pulsam.

const PASSO := 0.5  # m entre os pontos da laje (o teto irregular pede a malha fina)
const RUIDO := 0.78  # m: o quanto o miúdo e as placas tiram do teto, no máximo (o bot da gruta desconta)
const VOLTAS := 220  # pontos de uma volta da cúpula
const SOBE := -0.15  # afunda suavemente sob o Terrain3D para não saltar quinas na encosta
const AMBIENTE := Color(0.02, 0.015, 0.012)
const LONGE := 220.0
const CORTE_ARCO := 1.5
const PLACA := 0.9  # m de cada placa do arenito (o teto quebra em degraus)
const MEIO_LIVRE := 7.2  # m acima do chão: o teto no meio do corredor nunca desce daqui
const CORTE_LIVRE := 4.3  # m: idem no meio dos túneis dos cortes (os insetos grandes)
const PAREDE_PASSO := 0.6  # m entre as colunas da casca das paredes
const PAREDE_LINHAS := 16  # pontos de uma coluna, do pé até dentro do teto
const PAREDE_PERFIL := 6.0  # m: até onde a coluna procura a parede do relevo (além: uma abertura, sem casca)

const ARENITOS := [
	preload("res://assets/lugares/gruta/bloco_arenito_0.glb"),
	preload("res://assets/lugares/gruta/bloco_arenito_1.glb"),
	preload("res://assets/lugares/gruta/bloco_arenito_2.glb"),
]
const CACHO_CASULOS := preload("res://assets/lugares/gruta/cacho_casulos.glb")
const CARAPACA_MORTA := preload("res://assets/lugares/gruta/carapaca_morta.glb")
const ARBUSTO_SECO := preload("res://assets/lugares/gruta/arbusto_seco.glb")

var mundo: Mundo
var agitada := false  # o estudo do cofre: a colônia acorda
var triangulos := 0
var paredes := 0  # triângulos da casca das paredes
var ovos := 0
var _ruido: FastNoiseLite  # o miúdo (~5 m)
var _forma: FastNoiseLite  # as ondas largas (~22 m)
var _pingo_d: FastNoiseLite  # as células das pedras penduradas: a distância ao meio da célula
var _pingo_v: FastNoiseLite  # e o valor de cada uma (só algumas têm pedra)
var _c := Vector2.ZERO
var _fundo := 0.0
var _acorda := 0.0
var _mat_pedra: ShaderMaterial
var _mat_pedra_inst: ShaderMaterial
var _mat_ovo: ShaderMaterial


func montar(m: Mundo) -> void:
	mundo = m
	name = "Gruta"
	var t0 := Time.get_ticks_usec()
	_ruido = FastNoiseLite.new()
	_ruido.seed = m.semente
	_ruido.frequency = 0.21
	_ruido.fractal_octaves = 3
	_forma = FastNoiseLite.new()
	_forma.seed = m.semente + 7
	_forma.frequency = 0.045
	_forma.fractal_octaves = 2
	_pingo_d = FastNoiseLite.new()
	_pingo_d.seed = m.semente + 11
	_pingo_d.noise_type = FastNoiseLite.TYPE_CELLULAR
	_pingo_d.frequency = 0.16
	_pingo_d.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	_pingo_v = _pingo_d.duplicate()
	_pingo_v.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	_c = m.gruta["c"]
	_fundo = m.gruta["fundo"]
	_mat_pedra = _material_pedra(m, true)
	_mat_pedra_inst = _material_pedra(m, false)
	_mat_ovo = ShaderMaterial.new()
	_mat_ovo.shader = load("res://scripts/jogo/gruta_ovo.gdshader")
	_mat_ovo.set_shader_parameter("acorda", 0.0)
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
	mi.material_override = _mat_pedra
	pedra.add_child(mi)
	triangulos = malha.get_faces().size() / 3
	Solido.exato(pedra)
	var t1 := Time.get_ticks_usec()
	_paredes()
	var t2 := Time.get_ticks_usec()
	_rochedos_entrada()
	_escuro()
	_ovos()
	_enfeites_entrada()
	_fundos()
	print("GRUTA: corredor coberto de %d m, a cúpula do salão e %d cortes: %d triângulos de teto (%d ms), %d da casca das paredes (%d ms), %d cachos de casulos nos cortes, em %d ms" % [
		roundi(float(m.gruta["s_fim"]) - float(m.gruta["s_boca"])), m.gruta_cortes().size(), triangulos,
		(t1 - t0) / 1000, paredes, (t2 - t1) / 1000, ovos, (Time.get_ticks_usec() - t0) / 1000])


func _process(delta: float) -> void:
	var a := move_toward(_acorda, 1.0 if agitada else 0.0, delta * (0.5 if agitada else 0.12))
	if a != _acorda:
		_acorda = a
		_mat_ovo.set_shader_parameter("acorda", a)


## A altura do teto do corredor coberto sobre (q) (o bot da gruta mede por ela a folga da sonda).
func teto_no_corredor(q: Vector2) -> float:
	var m := mundo
	var s := m.gruta_perto(q).y
	var rumo := m.gruta_rumo(s)
	var larg := m.gruta_largo(s) + m.gruta_parede(s) + 1.6
	var u := (q - m.gruta_ponto(s)).dot(Vector2(-rumo.y, rumo.x)) / larg
	return minf(_teto_corredor(q, u), m.altura_sem_gruta(q.x, q.y) - 1.3)


# ---------------------------------------------------------------- a forma do teto

## O relevo do teto em (q), em m (negativo: desce): as ondas largas da pedra, uma pedra pendurada em algumas células
## de ~6 m (`pingos`, de 0 a 1: o quanto delas) e o miúdo, com as quinas das fraturas.
func _relevo(q: Vector2, pingos: float) -> float:
	var h := 0.95 * _forma.get_noise_2d(q.x, q.y) - 0.45
	if pingos > 0.0:
		var cel := _pingo_v.get_noise_2d(q.x, q.y)
		if cel > 0.2:
			var dist := _pingo_d.get_noise_2d(q.x, q.y) + 1.0  # (0 no meio da célula)
			h -= pingos * 1.8 * (cel - 0.2) / 0.7 * (1.0 - smoothstep(0.05, 0.4, dist))
	return h + 0.42 * _ruido.get_noise_2d(q.x, q.y) - 0.3 * absf(_ruido.get_noise_2d(q.x * 1.8 + 11.0, q.y * 1.8 - 7.0))


## As placas do arenito: a altura `y` puxada para degraus de `PLACA` m, com as camadas levemente onduladas.
func _placas(y: float, q: Vector2) -> float:
	var off := 0.35 * _forma.get_noise_2d(q.x * 2.3 + 40.0, q.y * 2.3 - 15.0)
	var t := (y - _fundo) / PLACA + off
	var f := t - floorf(t)
	return lerpf(y, _fundo + (floorf(t) + smoothstep(0.6, 1.0, f) - off) * PLACA, 0.65)


## O maior de `a` e `b`, arredondado em `k` m (o teto encosta no limite sem quina).
static func _smax(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


## O teto do corredor em (q), a `u` da meia largura da laje (0 no meio, ±1 nas pontas, dentro do paredão): o arco
## mais aberto ou mais fechado pelo caminho e com o alto de um lado ou do outro, mais o relevo e as placas.
func _teto_corredor(q: Vector2, u: float) -> float:
	var arco := Mundo.GRUTA_ARCO * (1.0 + 0.4 * _forma.get_noise_2d(q.x + 311.0, q.y - 173.0))
	var uc := u - 0.22 * _forma.get_noise_2d(q.x - 97.0, q.y + 53.0)
	var au := absf(u)
	var y := _fundo + Mundo.GRUTA_TETO - arco * uc * uc + _relevo(q, smoothstep(0.18, 0.45, au))
	y = _placas(y, q)
	return lerpf(y, _smax(y, _fundo + MEIO_LIVRE, 0.8), 1.0 - smoothstep(0.3, 0.5, au))


## O teto da cúpula em (q), a `r` m do meio do salão: perto do cofre (no meio, alto), a cúpula de sempre; para as
## beiras, o relevo mais forte e as pedras penduradas maiores.
func _teto_cupula(q: Vector2, r: float) -> float:
	var w := smoothstep(4.0, 12.0, r)
	return _placas(_fundo + Mundo.gruta_cupula(r) + _relevo(q, w) * lerpf(0.35, 1.7, w), q)


## O teto do túnel de um corte em (q), a `u` da meia largura da laje.
func _teto_do_corte(q: Vector2, u: float) -> float:
	var au := absf(u)
	var y := _fundo + Mundo.GRUTA_CORTE_TETO - CORTE_ARCO * u * u + 0.5 * _relevo(q, 0.6 * smoothstep(0.3, 0.6, au))
	y = _placas(y, q)
	return lerpf(y, _smax(y, _fundo + CORTE_LIVRE, 0.5), 1.0 - smoothstep(0.35, 0.6, au))


## A pedra de cima (`nat`: o relevo de antes ali): afunda suavemente sob o relevo de antes para não criar quinas saltadas na encosta.
func _cima(nat: float, fora: float, teto: float, borda_frente := 0.0) -> float:
	var sobe := lerpf(SOBE, -1.2, Mundo._suave(0.0, 1.8, maxf(0.0, fora)))
	sobe = lerpf(sobe, -0.9, borda_frente)
	return maxf(nat + sobe, teto + Mundo.GRUTA_GROSSO * 0.45)


# ---------------------------------------------------------------- a pedra do teto

## A laje do corredor coberto: boca em arco natural recuada nos lados (sem corte reto no paredão).
func _corredor(st: SurfaceTool) -> void:
	var m := mundo
	var s0: float = m.gruta["s_boca"]
	var s1: float = m.gruta["s_fim"]
	var ns := maxi(2, ceili((s1 - s0) / PASSO) + 1)
	var nv := 43
	var baixo := PackedVector3Array()
	var alto := PackedVector3Array()
	baixo.resize(ns * nv)
	alto.resize(ns * nv)
	for i in ns:
		var frac := float(i) / (ns - 1)
		var s_base := lerpf(s0, s1, frac)
		var ent := 1.0 - smoothstep(0.0, 6.0, s_base - s0)  # suaviza apenas os primeiros 6 m da boca
		for j in nv:
			var u := lerpf(-1.0, 1.0, float(j) / (nv - 1))
			# Na boca: topo central projeta um beiral natural (-1.5 m), lados recuam (+2.2 m) + irregularidade
			var s := s_base
			if ent > 0.0:
				var q0 := m.gruta_ponto(s0)
				var r_boca := _ruido.get_noise_2d(q0.x * 0.5 + u * 4.0, q0.y * 0.5 - u * 4.0)
				s = maxf(s0 - 1.2, s_base + ent * (-0.8 + 3.6 * u * u + 0.9 * r_boca))
			var eixo := m.gruta_ponto(s)
			var rumo := m.gruta_rumo(s)
			var lado := Vector2(-rumo.y, rumo.x)
			var corte := m.gruta_largo(s) + m.gruta_parede(s)
			var larg := corte + 1.6
			var q := eixo + lado * larg * u
			var nat := m.altura_sem_gruta(q.x, q.y)
			var teto := minf(_teto_corredor(q, u), nat - 1.3)  # (a pedra por cima sempre cobre o teto)
			var dc := q.distance_to(_c)
			if dc < Mundo.GRUTA_CAMARA + 3.0:  # (chegando no salão, o teto sobe até a cúpula)
				teto = lerpf(teto, maxf(teto, minf(_teto_cupula(q, dc), nat - 1.3)), 1.0 - smoothstep(Mundo.GRUTA_CAMARA - 1.0,
					Mundo.GRUTA_CAMARA + 3.0, dc))
			var cima := _cima(nat, absf(u) * larg - corte, teto, ent if i == 0 else 0.0)
			if dc < Mundo.GRUTA_CAMARA + 1.0:  # no salão, a laje não passa da cúpula (a verga da entrada)
				cima = clampf(_fundo + Mundo.gruta_cupula(dc), teto + 0.3, cima)
			baixo[i * nv + j] = Vector3(q.x, teto, q.y)
			alto[i * nv + j] = Vector3(q.x, cima, q.y)
	_laje(st, baixo, alto, ns, nv, PackedByteArray(), false)


## A cúpula do salão, fechada: em anéis do meio até além da parede, sem o pedaço por onde o corredor entra (a laje
## dele).
func _cupula(st: SurfaceTool) -> void:
	var m := mundo
	var r1 := Mundo.GRUTA_CAMARA + Mundo.GRUTA_PAREDE + 3.0
	var ni := 37
	var nj := VOLTAS
	var corte := Mundo.GRUTA_CAMARA + Mundo.GRUTA_PAREDE + 1.0
	var s_fim: float = m.gruta["s_fim"]
	var baixo := PackedVector3Array()
	var alto := PackedVector3Array()
	baixo.resize(ni * nj)
	alto.resize(ni * nj)
	var junta := m.gruta_largo(s_fim) + m.gruta_parede(s_fim) + 1.5
	for i in ni:
		var r := _raio_cupula(i, ni, r1)
		for j in nj:
			var q := _c + Vector2.from_angle(j * TAU / nj) * r
			var nat := m.altura_sem_gruta(q.x, q.y)
			var teto := _teto_cupula(q, r)
			if r > Mundo.GRUTA_CAMARA - 6.0:  # (em volta da entrada do corredor, a cúpula sobe até o teto dele)
				var p := m.gruta_perto(q)
				if p.y <= s_fim + 3.0 and p.x < junta + 3.0:
					teto = lerpf(teto, maxf(teto, teto_no_corredor(q) + 0.25), 1.0 - smoothstep(junta, junta + 3.0, p.x))
			teto = minf(teto, nat - 1.3)
			baixo[i * nj + j] = Vector3(q.x, teto, q.y)
			alto[i * nj + j] = Vector3(q.x, _cima(nat, r - corte, teto), q.y)
	var tira := PackedByteArray()
	tira.resize((ni - 1) * nj)
	for ci in ni - 1:
		var r := _raio_cupula(ci + 0.5, ni, r1)
		for cj in nj:
			var x := 0
			if r >= Mundo.GRUTA_CAMARA - 1.5:
				var q := _c + Vector2.from_angle((cj + 0.5) * TAU / nj) * r
				var p := m.gruta_perto(q)
				if p.y <= s_fim - 0.5 and p.x <= m.gruta_largo(p.y) + m.gruta_parede(p.y) + 1.5:
					x = 1
			tira[ci * nj + cj] = x
	_laje(st, baixo, alto, ni, nj, tira, true)


## O raio do anel `i` de `ni` da cúpula, até `r1`: mais juntos para a beira (~0,6 m), onde ficam as pedras penduradas.
static func _raio_cupula(i: float, ni: int, r1: float) -> float:
	return r1 * pow(i / (ni - 1), 0.7)


## O teto do túnel de um corte: de dentro do corredor até além do fundo, de uma ponta à outra (dentro da rocha). Na
## entrada ele sobe até o teto do corredor (a boca em funil, sem a verga lisa).
func _corte(st: SurfaceTool, ct: Dictionary) -> void:
	var base: Vector2 = ct["base"]
	var d: Vector2 = ct["dir"]
	var lado := Vector2(-d.y, d.x)
	var t0 := Mundo.GRUTA_LARGO - 0.5
	var t1 := Mundo.GRUTA_LARGO + Mundo.GRUTA_CORTE_FUNDO + 4.0
	var corte := Mundo.GRUTA_CORTE_LARGO + Mundo.GRUTA_CORTE_PAREDE
	var larg := corte + 1.0
	var ni := ceili((t1 - t0) / PASSO) + 1
	var nj := 25
	var baixo := PackedVector3Array()
	var alto := PackedVector3Array()
	baixo.resize(ni * nj)
	alto.resize(ni * nj)
	for i in ni:
		var t := lerpf(t0, t1, float(i) / (ni - 1))
		for j in nj:
			var u := lerpf(-1.0, 1.0, float(j) / (nj - 1))
			var q := base + d * t + lado * larg * u
			var nat := mundo.altura_sem_gruta(q.x, q.y)
			var teto := minf(_teto_do_corte(q, u), nat - 1.3)
			if t < Mundo.GRUTA_LARGO + 6.0:  # (a boca em funil: na entrada, o teto do túnel sobe até o do corredor, sem verga lisa)
				teto = lerpf(maxf(teto, teto_no_corredor(q) + 0.3), teto, smoothstep(Mundo.GRUTA_LARGO + 2.5,
					Mundo.GRUTA_LARGO + 6.0, t))
			baixo[i * nj + j] = Vector3(q.x, teto, q.y)
			alto[i * nj + j] = Vector3(q.x, _cima(nat, absf(u) * larg - corte, teto), q.y)
	_laje(st, baixo, alto, ni, nj, PackedByteArray(), false)


## A laje de pedra de uma grade de ni × nj pontos (`baixo`: o teto, virado para baixo; `alto`: a pedra de cima). Os
## quadrados marcados em `fora` ficam sem laje; `volta`: a grade fecha em j (a cúpula). O teto e o alto lisos de
## vértice a vértice (as normais da grade), na cor do paredão; nas bordas, a parede de pedra entre o teto e o alto,
## virada para fora (a boca do corredor, a verga dos cortes).
func _laje(st: SurfaceTool, baixo: PackedVector3Array, alto: PackedVector3Array, ni: int, nj: int, fora: PackedByteArray,
		volta: bool) -> void:
	var nb := _normais(baixo, ni, nj, volta, -1.0)
	var na := _normais(alto, ni, nj, volta, 1.0)
	var cb := _cores(baixo, nb, 0.55)
	var ca := _cores(alto, na, 1.0)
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
			_tri_grade(st, baixo, nb, cb, a, b, d, Vector3.DOWN)
			_tri_grade(st, baixo, nb, cb, a, d, c, Vector3.DOWN)
			_tri_grade(st, alto, na, ca, a, b, d, Vector3.UP)
			_tri_grade(st, alto, na, ca, a, d, c, Vector3.UP)
			var meio := (baixo[a] + baixo[d]) * 0.5
			for viz: Array in [[ci - 1, cj, a, b], [ci + 1, cj, c, d], [ci, cj - 1, a, c], [ci, cj + 1, b, d]]:
				if tem.call(viz[0], viz[1]):
					continue
				var p0: int = viz[2]
				var p1: int = viz[3]
				var para := (baixo[p0] + baixo[p1]) * 0.5 - meio
				para.y = 0.0
				_quad(st, baixo[p0], baixo[p1], alto[p1], alto[p0], para.normalized(), 0.85)


## As normais lisas de uma grade de ni × nj pontos (das vizinhas), viradas para cima (`sinal` 1) ou para baixo (-1).
static func _normais(p: PackedVector3Array, ni: int, nj: int, volta: bool, sinal: float) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(ni * nj)
	for i in ni:
		var i0 := maxi(i - 1, 0)
		var i1 := mini(i + 1, ni - 1)
		for j in nj:
			var j0 := posmod(j - 1, nj) if volta else maxi(j - 1, 0)
			var j1 := posmod(j + 1, nj) if volta else mini(j + 1, nj - 1)
			var v := (p[i1 * nj + j] - p[i0 * nj + j]).cross(p[i * nj + j1] - p[i * nj + j0])
			if v.y * sinal < 0.0:
				v = -v
			n[i * nj + j] = v.normalized() if v.length_squared() > 1e-12 else Vector3.UP * sinal
	return n


## A cor do paredão em cada ponto (pela normal), com a cavidade `cav` (o teto de dentro mais escuro) no alfa.
func _cores(p: PackedVector3Array, n: PackedVector3Array, cav: float) -> PackedColorArray:
	var c := PackedColorArray()
	c.resize(p.size())
	for k in p.size():
		var cm := mundo.cor(p[k].x, p[k].z, p[k].y, clampf(n[k].y, 0.0, 1.0))
		c[k] = Color(cm.r, cm.g, cm.b, cav)
	return c


## Um triângulo dos pontos `a`, `b` e `d` de uma grade, virado para `frente`, com as normais e as cores dela.
static func _tri_grade(st: SurfaceTool, p: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, a: int, b: int,
		d: int, frente: Vector3) -> void:
	var f := (p[d] - p[a]).cross(p[b] - p[a])
	if f.length_squared() < 1e-10:
		return
	for k: int in ([a, b, d] if f.dot(frente) >= 0.0 else [a, d, b]):
		st.set_color(c[k])
		st.set_normal(n[k])
		st.add_vertex(p[k])


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, cav := 1.0) -> void:
	_tri(st, a, b, c, n, cav)
	_tri(st, a, c, d, n, cav)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, cav := 1.0) -> void:
	var f := (c - a).cross(b - a)
	if f.length_squared() < 1e-10:
		return
	if f.dot(n) < 0.0:
		var t := b
		b = c
		c = t
		f = -f
	f = f.normalized()
	var ny := clampf(f.y, 0.0, 1.0)
	for p: Vector3 in [a, b, c]:
		var cor_m := mundo.cor(p.x, p.z, p.y, ny)
		# Vértices externos/topo recebem o tom exato do paredão; teto interno recebe escurecimento de cavidade
		st.set_color(Color(cor_m.r, cor_m.g, cor_m.b, cav))
		st.set_normal(f)
		st.add_vertex(p)


## A rocha do paredão do bioma (`gruta_pedra.gdshader`): triplanar, com o normal map, na cor de `Mundo.cor` (na malha,
## `usar_vertice`) ou na da serra (as peças do kit).
func _material_pedra(m: Mundo, usar_vertice: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/jogo/gruta_pedra.gdshader")
	var alto := TerrenoTeste.chao_alto(m.bioma)
	var alb := "res://assets/chao/%s/rocha_albedo.webp" % m.bioma if alto else "res://assets/chao/rocha_albedo.png"
	var nor := "res://assets/chao/%s/rocha_normal.webp" % m.bioma if alto else "res://assets/chao/rocha_normal.png"
	var escala := 0.18
	if alto:
		for d: Array in ChaoAlto.D[m.bioma]:
			if d[0] == "rocha":
				escala = float(d[2])
	if ResourceLoader.exists(alb):
		mat.set_shader_parameter("tex_albedo", load(alb))
	if ResourceLoader.exists(nor):
		mat.set_shader_parameter("tex_normal", load(nor))
	mat.set_shader_parameter("escala", escala)
	var cor_boca := m.cor_serra.lerp(m.cor_encosta, 0.45)
	mat.set_shader_parameter("cor_padrao", cor_boca)
	if m.bioma != "deserto":  # (o brilho fraco no escuro no tom da rocha do bioma, com a força do do deserto)
		var lin := Vector3(pow(cor_boca.r, 2.2), pow(cor_boca.g, 2.2), pow(cor_boca.b, 2.2))
		var lum := 0.2126 * lin.x + 0.7152 * lin.y + 0.0722 * lin.z
		mat.set_shader_parameter("brilho", lin * (0.017 / maxf(lum, 0.0001)))
	mat.set_shader_parameter("usar_cor_vertice", 1.0 if usar_vertice else 0.0)
	return mat


# ---------------------------------------------------------------- a casca das paredes

## A casca de pedra por cima das paredes do relevo, do pé até entrar no teto: dos dois lados do corredor coberto, em
## volta do salão e dos dois lados dos túneis dos cortes. Cada coluna acha a parede do relevo de verdade (a grade de
## 1 m, `TerrenoTeste.altura_rapida`) e fica na frente dela, com bojos de pedra e degraus nas placas do arenito. Onde
## a coluna não acha parede (a entrada do salão, a boca de um corte), a casca some.
func _paredes() -> void:
	var m := mundo
	var filas: Array[Array] = []  # colunas seguidas: [pé (Vector2, antes da parede), para fora (Vector2), alto]
	var s0: float = float(m.gruta["s_boca"]) + 0.6
	var s1: float = m.gruta["s_fim"]
	for sl: float in [-1.0, 1.0]:
		var fila: Array = []
		var s := s0
		while s <= s1:
			var eixo := m.gruta_ponto(s)
			var rumo := m.gruta_rumo(s)
			var lado := Vector2(-rumo.y, rumo.x) * sl
			var lg := m.gruta_largo(s)
			var larg := lg + m.gruta_parede(s) + 1.6
			var q := eixo + lado * (lg + 0.8)
			var topo := minf(_teto_corredor(q, sl * (lg + 0.8) / larg), m.altura_sem_gruta(q.x, q.y) - 1.3)
			fila.append([eixo + lado * (lg - 1.5), lado, topo + 0.8, 1.0, 0])
			s += PAREDE_PASSO
		filas.append(fila)
	var R := Mundo.GRUTA_CAMARA
	var nc := ceili(TAU * R / PAREDE_PASSO)
	var volta: Array = []
	for k in nc + 1:  # (a última repete a primeira: fecha a volta)
		var d := Vector2.from_angle(k * TAU / nc)
		var q := _c + d * (R + 0.8)
		volta.append([_c + d * (R - 1.5), d, minf(_teto_cupula(q, R + 0.8), m.altura_sem_gruta(q.x, q.y) - 1.3) + 0.8, 1.0, 1])
	filas.append(volta)
	var larg_c := Mundo.GRUTA_CORTE_LARGO + Mundo.GRUTA_CORTE_PAREDE + 1.0
	for ct in m.gruta_cortes():  # (pela beira do chão do túnel, do funil da boca até o fundo)
		var dct: Vector2 = ct["dir"]
		var base: Vector2 = ct["base"]
		for sl: float in [-1.0, 1.0]:
			var lado := Vector2(-dct.y, dct.x) * sl
			var fila: Array = []
			var t := Mundo.GRUTA_LARGO - 1.0
			while t <= Mundo.GRUTA_LARGO + Mundo.GRUTA_CORTE_FUNDO + 1.0:
				var w := Mundo.gruta_corte_meia(t)
				var dw := (Mundo.gruta_corte_meia(t + 0.1) - Mundo.gruta_corte_meia(t - 0.1)) / 0.2
				var fora := (lado - dct * dw).normalized()
				var beira := base + dct * t + lado * w
				var q := beira + fora * 0.6
				var topo := _teto_do_corte(q, sl * minf((w + 0.6) / larg_c, 1.0))
				if t < Mundo.GRUTA_LARGO + 6.0:
					topo = maxf(topo, teto_no_corredor(q) + 0.3)
				fila.append([beira - fora * 1.2, fora, minf(topo, m.altura_sem_gruta(q.x, q.y) - 1.3) + 0.6, 1.0, 2,
					1.5 + Mundo.gruta_corte_rampa(t)])
				t += PAREDE_PASSO
			filas.append(fila)
			# a quina de pedra entre a parede do corredor e a do funil (em ângulo para fora, como o batente de uma porta)
			var tq := Mundo.GRUTA_LARGO + 1.0
			var quina := base + dct * tq + lado * (Mundo.gruta_corte_meia(tq) + 0.5 * Mundo.gruta_corte_rampa(tq))
			filas.append(_quina(quina, dct, lado, lado, dct, func(q: Vector2) -> float:
				return minf(teto_no_corredor(q) + 0.3, m.altura_sem_gruta(q.x, q.y) - 1.3) + 0.6))
	# as duas quinas da entrada do salão, entre a parede do corredor e a do salão
	for sl: float in [-1.0, 1.0]:
		var s := s1 - 14.0
		while s < s1 + 2.0:
			var lado := Vector2(-m.gruta_rumo(s).y, m.gruta_rumo(s).x) * sl
			var quina := m.gruta_ponto(s) + lado * (m.gruta_largo(s) + 0.5 * m.gruta_parede(s))
			if quina.distance_to(_c) <= R + 0.5 * (Mundo.GRUTA_PAREDE + 1.0):
				var radial := (quina - _c).normalized()
				var tang := Vector2(-radial.y, radial.x)
				if tang.dot(lado) < 0.0:
					tang = -tang
				filas.append(_quina(quina, lado, radial, -m.gruta_rumo(s), tang, func(q: Vector2) -> float:
					var nat := m.altura_sem_gruta(q.x, q.y) - 1.3
					return maxf(teto_no_corredor(q) + 0.3, minf(_teto_cupula(q, q.distance_to(_c)), nat)) + 0.6))
				break
			s += 0.25
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fila in filas:
		var trecho: Array = []
		var antes := -1.0
		for col: Array in fila:
			var pts := PackedVector3Array() if _na_abertura(col[0], col[1], col[4]) else _coluna(col[0], col[1], col[2], col[3],
				col[5] if col.size() > 5 else 2.8)
			var meio := pts[2 * PAREDE_LINHAS].x if not pts.is_empty() else -1.0
			if pts.is_empty() or (antes >= 0.0 and absf(meio - antes) > 0.7):  # (um salto: a parede de outra coisa)
				_casca(st, trecho)
				trecho = []
			if not pts.is_empty():
				trecho.append([pts, col[1]])
			antes = meio
		_casca(st, trecho)
	var malha := st.commit()
	if malha == null or malha.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Paredes"
	mi.mesh = malha
	mi.material_override = _mat_pedra
	# (sem sombra: o relevo à mostra nas quinas das aberturas, recuado atrás dela, ficava preto na sombra dos faróis)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = LONGE
	add_child(mi)
	paredes = malha.get_faces().size() / 3


## As colunas em volta de uma quina de pedra em ângulo para fora (`quina`, a meia altura), do rumo `de` da primeira
## parede (para dentro da pedra) ao `para` da segunda; e um trecho reto de cada lado (os pés andando por `ao_longo_de`
## e `ao_longo_para`, para longe da quina), por cima das pontas das cascas das duas paredes: as pontas de cada uma,
## que voltam para a parede, ficam atrás da outra. `topo`: o alto da coluna olhando para um ponto (x, z).
func _quina(quina: Vector2, de: Vector2, para: Vector2, ao_longo_de: Vector2, ao_longo_para: Vector2, topo: Callable) -> Array:
	var cols: Array = []
	for i in range(-5, 15):
		var fora := de.slerp(para, clampf(i / 8.0, 0.0, 1.0))
		var pe := quina - fora * 2.2
		if i < 0:
			pe += ao_longo_de * (-i * PAREDE_PASSO)
		elif i > 8:
			pe += ao_longo_para * ((i - 8) * PAREDE_PASSO)
		cols.append([pe, fora, topo.call(pe + fora * 2.8), 0.35, 3, 3.6])
	return cols


## A coluna de pé em `pe` olhando para `fora` dá numa abertura (`tipo`: 0 do corredor, 1 do salão, 2 de um corte: esta
## não, ela segue o funil da boca)? Onde a parede dela devia estar, o relevo é de outra parte da gruta: a boca de um corte, a entrada
## do salão. Sem isto, a casca dobrava para dentro da abertura e virava uma lâmina escura vista de lado.
func _na_abertura(pe: Vector2, fora: Vector2, tipo: int) -> bool:
	var m := mundo
	for a: float in [1.6, 2.4, 3.2]:
		var q := pe + fora * a
		match tipo:
			0:  # (do corte, só onde ele já rebaixou a parede pela metade: o resto é o funil, que a casca cobre)
				if (a > 2.0 and m._gruta_corte_k(q) > 0.5) or q.distance_to(_c) < Mundo.GRUTA_CAMARA + Mundo.GRUTA_PAREDE + 0.5:
					return true
			1:
				var p := m.gruta_perto(q)
				if p.y <= float(m.gruta["s_fim"]) + 1.0 and p.x < m.gruta_largo(p.y) + m.gruta_parede(p.y) + 0.3:
					return true
	return false


## Os `PAREDE_LINHAS` pontos de uma coluna da casca, de baixo (um pouco abaixo do chão) até `topo`, saindo de `pe` na
## direção `fora`: em cada altura, onde a parede do relevo chega nela, menos o recuo (o bojo da pedra); depois deles,
## os mesmos pontos sem o recuo (na parede), e no fim a distância do pé à parede a meia altura (em x). `forca`: o
## quanto do bojo. Vazia se a parede não aparece até `PAREDE_PERFIL` m ou fica longe demais (uma abertura).
func _coluna(pe: Vector2, fora: Vector2, topo: float, forca := 1.0, alcance := 2.8) -> PackedVector3Array:
	var n := int(PAREDE_PERFIL / 0.1) + 1
	var hs := PackedFloat32Array()
	hs.resize(n)
	for k in n:
		var q := pe + fora * (k * 0.1)
		hs[k] = TerrenoTeste.altura_rapida(q.x, q.y)
	var pts := PackedVector3Array()
	pts.resize(2 * PAREDE_LINHAS + 1)
	var k := 0
	for r in PAREDE_LINHAS:
		var y := lerpf(_fundo - 0.25, topo, float(r) / (PAREDE_LINHAS - 1))
		var alvo := maxf(y, _fundo + 0.05)
		while k < n - 1 and hs[k + 1] < alvo:
			k += 1
		if k >= n - 1:
			if r <= PAREDE_LINHAS / 2:
				return PackedVector3Array()
			# (a parede acaba antes do teto: na boca de um corte, o relevo é a parede baixa do corredor; a casca para no
			# alto dela, com as linhas de cima juntas ali)
			for r2 in range(r, PAREDE_LINHAS):
				pts[r2] = pts[r - 1]
				pts[PAREDE_LINHAS + r2] = pts[PAREDE_LINHAS + r - 1]
			break
		var d := k * 0.1 + 0.1 * clampf((alvo - hs[k]) / maxf(hs[k + 1] - hs[k], 0.001), 0.0, 1.0)
		if r == PAREDE_LINHAS / 2:
			if d > alcance:  # (a meia altura, longe do pé: a parede é de outra coisa, uma abertura)
				return PackedVector3Array()
			pts[2 * PAREDE_LINHAS] = Vector3(d, 0.0, 0.0)
		var w := pe + fora * d
		var alt := y - _fundo
		var bojo := maxf(0.0, _ruido.get_noise_3d(w.x, y * 0.8, w.y))
		var t := alt / PLACA + 0.3 * _forma.get_noise_2d(w.x * 2.0, w.y * 2.0)
		var recuo := 0.4 + (1.1 * bojo + 0.22 * smoothstep(0.55, 1.0, t - floorf(t))) * forca
		recuo *= lerpf(0.35, 1.0, smoothstep(0.0, 1.2, alt))
		var p := w - fora * recuo
		pts[r] = Vector3(p.x, y, p.y)
		pts[PAREDE_LINHAS + r] = Vector3(w.x, y, w.y)
	return pts


## A casca de um trecho de colunas seguidas (`trecho`: [os pontos de `_coluna`, para fora]); nas pontas, o recuo cai
## até quase nada (a casca volta para a parede, sem borda saltada nem lâmina na boca de uma abertura).
func _casca(st: SurfaceTool, trecho: Array) -> void:
	var nc := trecho.size()
	if nc < 2:
		return
	var nr := PAREDE_LINHAS
	var p := PackedVector3Array()
	p.resize(nc * nr)
	for i in nc:
		var borda := lerpf(0.08, 1.0, smoothstep(0.0, 1.0, minf(i, nc - 1 - i) / 5.0))
		var col: PackedVector3Array = trecho[i][0]
		for r in nr:
			p[i * nr + r] = col[nr + r].lerp(col[r], borda)
	var n := PackedVector3Array()
	n.resize(nc * nr)
	for i in nc:
		var i0 := maxi(i - 1, 0)
		var i1 := mini(i + 1, nc - 1)
		for r in nr:
			var r0 := maxi(r - 1, 0)
			var r1 := mini(r + 1, nr - 1)
			n[i * nr + r] = (p[i1 * nr + r] - p[i0 * nr + r]).cross(p[i * nr + r1] - p[i * nr + r0]).normalized()
	var c := PackedColorArray()
	c.resize(nc * nr)
	for i in nc:
		var fora: Vector2 = trecho[i][1]
		var dentro := Vector3(-fora.x, 0.0, -fora.y)  # (viradas para dentro da gruta)
		for r in nr:
			var k := i * nr + r
			if n[k].dot(dentro) < 0.0:
				n[k] = -n[k]
			var cm := mundo.cor(p[k].x, p[k].z, p[k].y, clampf(n[k].y, 0.0, 1.0))
			c[k] = Color(cm.r, cm.g, cm.b, 0.7)
	for i in nc - 1:
		for r in nr - 1:
			var a := i * nr + r
			var b := a + 1
			var d := a + nr
			var e := d + 1
			var frente := n[a] + n[b] + n[d] + n[e]
			_tri_grade(st, p, n, c, a, b, e, frente)
			_tri_grade(st, p, n, c, a, e, d, frente)


# ---------------------------------------------------------------- a fenda de fora

## Extrai a primeira ArrayMesh de um GLB do kit de gruta.
static func _malha_glb(cena: PackedScene) -> ArrayMesh:
	var no := cena.instantiate()
	var mi := no.find_child("*", true, false) as MeshInstance3D
	if mi == null and no is MeshInstance3D:
		mi = no as MeshInstance3D
	var mesh := mi.mesh.duplicate() as ArrayMesh if mi and mi.mesh else null
	no.queue_free()
	return mesh


## Enquadra a boca da caverna e a fenda de entrada com blocos esculpidos de arenito (mesmo material triplanar do
## paredão, nunca invadindo a pista caminhável). Dentro, a casca das paredes (`_paredes`) faz a pedra.
func _rochedos_entrada() -> void:
	var m := mundo
	var rng := RandomNumberGenerator.new()
	rng.seed = m.semente + 3501
	var s_boca: float = m.gruta["s_boca"]
	var xfs: Array[Array] = [[], [], []]  # um array de Transform3D por variação de bloco

	# 1) A fenda de fora (s = 1 .. s_boca + 3): grandes degraus/contrafortes de arenito dos dois lados
	var s := 1.0
	while s <= s_boca + 3.5:
		var eixo := m.gruta_ponto(s)
		var rumo := m.gruta_rumo(s)
		var lado := Vector2(-rumo.y, rumo.x)
		var lg := m.gruta_largo(s)
		var perto_boca := smoothstep(s_boca - 7.0, s_boca + 1.0, s)
		for sl: float in [-1.0, 1.0]:
			# Empilha 1 bloco baixo no pé da encosta e 1 mais alto por trás
			var dist_base := lg + m.gruta_parede(s) + rng.randf_range(0.8, 2.2)
			var q1 := eixo + lado * sl * dist_base
			var h1 := maxf(_fundo, m.altura(q1.x, q1.y))
			var sc1 := Vector3(rng.randf_range(0.85, 1.25), rng.randf_range(0.95, 1.45), rng.randf_range(0.85, 1.25))
			var b1 := Basis(Vector3.UP, atan2(rumo.x, rumo.y) + rng.randf_range(-0.35, 0.35)).scaled(sc1)
			xfs[rng.randi() % 3].append(Transform3D(b1, Vector3(q1.x, h1 - 0.6, q1.y)))
			if perto_boca > 0.2:
				var q2 := eixo + lado * sl * (dist_base + 2.6)
				var h2 := maxf(h1 + 2.4, m.altura_sem_gruta(q2.x, q2.y) - 1.5)
				var sc2 := Vector3(rng.randf_range(1.1, 1.55), rng.randf_range(1.15, 1.65), rng.randf_range(1.1, 1.5))
				var b2 := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(sc2)
				xfs[rng.randi() % 3].append(Transform3D(b2, Vector3(q2.x, h2 - 0.8, q2.y)))
		s += rng.randf_range(3.2, 4.4)

	# 2) O arco / beiral de pedra sobre a boca da caverna (esconde a borda da laje no paredão!)
	var boca_eixo := m.gruta_ponto(s_boca)
	var boca_rumo := m.gruta_rumo(s_boca)
	var boca_lado := Vector2(-boca_rumo.y, boca_rumo.x)
	for k in 7:
		var u := lerpf(-1.0, 1.0, float(k) / 6.0)
		var q := boca_eixo + boca_lado * u * 7.8 + boca_rumo * (1.2 - 1.8 * (1.0 - u * u))
		var y_brow := _fundo + Mundo.GRUTA_TETO - 2.4 * u * u + rng.randf_range(0.6, 1.6)
		var sc := Vector3(rng.randf_range(0.95, 1.35), rng.randf_range(0.65, 1.05), rng.randf_range(0.85, 1.25))
		var bs := Basis(Vector3.UP, atan2(boca_rumo.x, boca_rumo.y) + rng.randf_range(-0.3, 0.3)).scaled(sc)
		xfs[rng.randi() % 3].append(Transform3D(bs, Vector3(q.x, y_brow, q.y)))

	for idx in 3:
		if xfs[idx].is_empty():
			continue
		var malha := _malha_glb(ARENITOS[idx])
		if malha == null:
			continue
		malha.surface_set_material(0, _mat_pedra_inst)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malha
		mm.instance_count = xfs[idx].size()
		for i in xfs[idx].size():
			mm.set_instance_transform(i, xfs[idx][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Rochedos%d" % idx
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mmi.visibility_range_end = LONGE + 160.0
		add_child(mmi)


func _enfeites_entrada() -> void:
	var m := mundo
	var rng := RandomNumberGenerator.new()
	rng.seed = m.semente + 3503
	var s_boca: float = m.gruta["s_boca"]

	# Carapaças abandonadas nas margens da trilha antes da boca (nunca no caminho central!)
	var malha_car := _malha_glb(CARAPACA_MORTA)
	if malha_car:
		var mat_car := StandardMaterial3D.new()
		mat_car.albedo_color = Color(0.24, 0.16, 0.11)
		mat_car.roughness = 0.72
		mat_car.metallic = 0.05
		malha_car.surface_set_material(0, mat_car)
		var x_car: Array[Transform3D] = []
		for k in 5:
			var s := lerpf(4.0, s_boca - 2.0, float(k) / 4.0) + rng.randf_range(-1.5, 1.5)
			var eixo := m.gruta_ponto(s)
			var rumo := m.gruta_rumo(s)
			var lado := Vector2(-rumo.y, rumo.x)
			var sl := 1.0 if k % 2 == 0 else -1.0
			var q := eixo + lado * sl * rng.randf_range(3.6, 4.9)
			var h := m.altura(q.x, q.y)
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.FORWARD, rng.randf_range(-0.35, 0.35)).scaled(Vector3.ONE * rng.randf_range(0.85, 1.3))
			x_car.append(Transform3D(b, Vector3(q.x, h - 0.12, q.y)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malha_car
		mm.instance_count = x_car.size()
		for i in x_car.size():
			mm.set_instance_transform(i, x_car[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "CarapacasEntrada"
		mmi.multimesh = mm
		mmi.visibility_range_end = LONGE + 80.0
		add_child(mmi)

	# Arbustos secos nos degraus de arenito ao longo da fenda (só no deserto: nos outros, a flora de cada um fica em
	# volta, e um arbusto seco ali destoava; relatório §352)
	var malha_arb := _malha_glb(ARBUSTO_SECO) if m.bioma == "deserto" else null
	if malha_arb:
		var mat_arb := StandardMaterial3D.new()
		mat_arb.albedo_color = Color(0.26, 0.19, 0.13)
		mat_arb.roughness = 0.92
		malha_arb.surface_set_material(0, mat_arb)
		var x_arb: Array[Transform3D] = []
		for k in 9:
			var s := lerpf(1.0, s_boca - 3.0, float(k) / 8.0)
			var eixo := m.gruta_ponto(s)
			var rumo := m.gruta_rumo(s)
			var lado := Vector2(-rumo.y, rumo.x)
			var sl := -1.0 if k % 2 == 0 else 1.0
			var q := eixo + lado * sl * rng.randf_range(4.8, 7.2)
			var h := m.altura(q.x, q.y)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.75, 1.25))
			x_arb.append(Transform3D(b, Vector3(q.x, h - 0.05, q.y)))
		var mm_a := MultiMesh.new()
		mm_a.transform_format = MultiMesh.TRANSFORM_3D
		mm_a.mesh = malha_arb
		mm_a.instance_count = x_arb.size()
		for i in x_arb.size():
			mm_a.set_instance_transform(i, x_arb[i])
		var mmi_a := MultiMeshInstance3D.new()
		mmi_a.name = "ArbustosEntrada"
		mmi_a.multimesh = mm_a
		mmi_a.visibility_range_end = LONGE + 100.0
		add_child(mmi_a)


# ---------------------------------------------------------------- o escuro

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


# ---------------------------------------------------------------- os casulos

## Os casulos, só dentro dos túneis dos cortes (de onde as ondas do estudo saem): cachos ao pé das duas paredes do
## túnel, mais juntos para o fundo, e um nos cantos do fundo.
func _ovos() -> void:
	var m := mundo
	var rng := RandomNumberGenerator.new()
	rng.seed = m.semente + 349
	var xs: Array[Transform3D] = []
	var fases: Array[float] = []
	var cl := Mundo.GRUTA_CORTE_LARGO
	for ct in m.gruta_cortes():
		var d: Vector2 = ct["dir"]
		var base: Vector2 = ct["base"]
		var lado := Vector2(-d.y, d.x)
		for sl: float in [-1.0, 1.0]:
			for t: float in [Mundo.GRUTA_LARGO + 3.0, Mundo.GRUTA_LARGO + 5.5, Mundo.GRUTA_LARGO + Mundo.GRUTA_CORTE_FUNDO - 0.6]:
				var q := base + d * (t + rng.randf_range(-0.6, 0.6)) + lado * sl * (cl - rng.randf_range(0.5, 0.9))
				var b := Basis(Vector3.UP, atan2(-lado.x * sl, -lado.y * sl) + rng.randf_range(-0.5, 0.5))
				b = b.scaled(Vector3.ONE * rng.randf_range(0.7, 1.0))
				xs.append(Transform3D(b, Vector3(q.x, _fundo - 0.08, q.y)))
				fases.append(rng.randf())
	if xs.is_empty():
		return
	var malha := _malha_glb(CACHO_CASULOS)
	if malha == null:
		return
	var ninho := StandardMaterial3D.new()  # (a base dos cachos: resina escura e úmida, sem brilho próprio)
	ninho.albedo_color = Color(0.11, 0.06, 0.04)
	ninho.roughness = 0.38
	malha.surface_set_material(0, ninho)
	if malha.get_surface_count() > 1:
		malha.surface_set_material(1, _mat_ovo)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_custom_data(i, Color(fases[i], 0.0, 0.0, 0.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Casulos"
	mmi.multimesh = mm
	mmi.visibility_range_end = LONGE
	add_child(mmi)
	ovos = xs.size()


# ---------------------------------------------------------------- o fundo escuro dos cortes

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
		var p: Vector2 = (ct["fim"] as Vector2) + d * 0.8
		mi.position = Vector3(p.x, _fundo + alto * 0.5 - 0.3, p.y)
		mi.rotation.y = atan2(-d.x, -d.y)
		add_child(mi)
