class_name Fauna
extends Node3D
## A fauna do planeta (relatório §310, a lista dele, no lugar dos bichos da §273–§275; trocada na §318 pela lista nova
## dele, sem nada que lembre bicho da Terra): em cada bioma, três bichos comuns em bandos, perto dos lugares de estudo,
## e um gigante raro, um só no planeta inteiro. Cada espécie é um arquivo em scripts/mundo/fauna/<id>.gd
## (`EspecieFauna`) com o modelo em assets/fauna/<bioma>/<id>.glb.
## O jeito de fugir dos comuns avisa quem joga, sem nada na tela:
## - fogem quando a sonda chega perto (`EspecieFauna.espanta`);
## - quando uma onda nasce (`onda`, chamada pelo `ModoSonda`), os bandos perto dela ou do estudo fogem para longe de
##   onde ela nasceu, primeiro os mais perto dela: o barulho e a poeira mostram de que lado ela vem;
## - perto de ninho vivo não há bicho; com o ninho caído, um bando chega `VOLTA` s depois.
## Só os bandos a menos de `EspecieFauna.anima` m da câmera se mexem; os outros ficam parados e somem pela distância
## de desenho. A sonda não fere os bichos, e eles não fecham o chão para ninguém. Os de chão desviam do que é sólido
## (as árvores e as pedras grandes, os lugares, os ninhos e os prédios): cada destino novo só vale se um raio da física
## chega até ele sem bater (`passa`).

const ESPECIES := {
	"deserto": ["monolito_roda", "prisma_solar", "tripode_pistao", "fita_sismica"],
	"floresta": ["cupula_faro", "haste_bifurcada", "disco_esporo", "torre_pendulo"],
	"alagado": ["boia_triangular", "cacho_ciano", "sino_flutuante", "atol_vivo"],
	"gelo": ["octaedro_salto", "drusa_movel", "fita_aurora", "arado_monolito"],
}
## Os nomes de cada espécie na tela (o visor do zoom, relatório §319.1).
const NOMES := {
	"monolito_roda": "monólito-roda", "prisma_solar": "prisma solar", "tripode_pistao": "trípode-pistão",
	"fita_sismica": "fita sísmica", "cupula_faro": "cúpula-faro", "haste_bifurcada": "haste bifurcada",
	"disco_esporo": "disco-esporo", "torre_pendulo": "torre-pêndulo", "boia_triangular": "boia triangular",
	"cacho_ciano": "cacho ciano", "sino_flutuante": "sino flutuante", "atol_vivo": "atol vivo",
	"octaedro_salto": "octaedro saltador", "drusa_movel": "drusa móvel", "fita_aurora": "fita-aurora",
	"arado_monolito": "arado-monólito",
}
const DO_LUGAR := Vector2(22.0, 55.0)  # m: a casa de cada bando fica assim de longe de um lugar de estudo
const LONGE_BASE := 80.0
const LONGE_NINHO := 80.0
const ENTRE_BANDOS := 30.0
const ESPANTA_ONDA := 65.0  # m: fogem os bandos a menos disto de onde a onda nasce ou do lugar sob estudo
const ONDA_ATRASO := 12.0  # m/s: o susto anda do lado da onda para o outro
const VOLTA := 120.0  # s depois de o ninho cair, chega um bando
const SOLIDO := 1 | 2  # as camadas que eles não atravessam: o terreno e o que é sólido (1), as árvores (2)
const RAIO_ALTO := 0.7  # m acima do chão: a altura dos raios


class Bando:
	var especie: EspecieFauna
	var casa := Vector3.ZERO
	var bichos: Array = []  # EspecieFauna.Bicho
	var sossego := 99.0  # s desde o último susto
	var susto_em := -1.0  # s até o susto da onda chegar
	var susto_de := Vector3.ZERO
	var ninho := -1  # o ninho caído que o trouxe
	var dados := {}  # o que for só da espécie (a árvore do bando, a pedra, o lago)


var mundo: Mundo
var ninhos: Ninhos
var flora: Flora
var lugares: Array = []
var cam: Camera3D
var onde := func() -> Vector3: return Vector3.ZERO  # a sonda
var especies: Array[EspecieFauna] = []
var bandos: Array[Bando] = []
var rng := RandomNumberGenerator.new()
var sustos := 0  # quantas vezes um bando fugiu (bot)
var desvios := 0  # destinos recusados porque havia algo sólido no caminho (bot)
var tempo_us := 0  # o custo do último quadro (bot)
## O zoom da câmera (relatório §319): com o campo de visão fechado, a fauna é desenhada e se mexe mais longe, pelo
## aumento elevado a `ALCANCE_ZOOM` (4× vira 2,8×: o bando de 140 m chega a ~400 m). `alcance` é o de agora.
const ALCANCE_ZOOM := 0.75
var alcance := 1.0
var _voltas: Array = []  # [s que faltam, k do ninho]
var _pecas_cache := {}
var _dia_noite: DiaNoite


func montar(m: Mundo, ns: Ninhos, ls: Array, camera: Camera3D, sonda: Callable, fl: Flora = null) -> void:
	mundo = m
	ninhos = ns
	lugares = ls
	cam = camera
	onde = sonda
	flora = fl
	rng.seed = m.semente * 31 + 7
	var t0 := Time.get_ticks_msec()
	for id: String in ESPECIES.get(m.bioma, []):
		var arq := "res://scripts/mundo/fauna/%s.gd" % id
		if not ResourceLoader.exists(arq):
			continue
		var e: EspecieFauna = (load(arq) as GDScript).new(id, m.bioma)
		e.fauna = self
		if not ResourceLoader.exists(e.modelo()):
			print("FAUNA: %s sem o modelo %s" % [id, e.modelo()])
			continue
		e.cena = load(e.modelo())
		especies.append(e)
	# as casas dos comuns perto dos lugares, dos mais perto da base para os mais longe, uma espécie de cada vez
	var ordem := ls.duplicate()
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _xz(a["pos"]).length() < _xz(b["pos"]).length())
	var comuns := especies.filter(func(e: EspecieFauna) -> bool: return not e.gigante)
	var k := 0
	for l in ordem:
		for i in comuns.size():
			var e: EspecieFauna = comuns[(k + i) % comuns.size()]
			if quantos(e) >= e.bandos:
				continue
			var c := _casa_perto(l["pos"], DO_LUGAR, e)
			if c != Vector3.INF:
				_novo_bando(e, c)
				break
		k += 1
	# o que faltou, em qualquer lugar do território
	for e: EspecieFauna in comuns:
		for t in 40:
			if quantos(e) >= e.bandos:
				break
			var c := _casa_perto(Vector3.ZERO, Vector2(LONGE_BASE, 330.0), e)
			if c != Vector3.INF:
				_novo_bando(e, c)
	for e in especies:
		if e.gigante:
			var c := e.casa_gigante()
			if c != Vector3.INF:
				_novo_bando(e, c)
	if ns:
		ns.caiu.connect(_ao_cair_ninho)
	var partes: Array[String] = []
	for e in especies:
		partes.append("%s %d/%d" % [e.id, quantos(e), contar(e)])
	print("FAUNA: %s: %s, em %d ms" % [m.bioma, ", ".join(partes), Time.get_ticks_msec() - t0])


## Quantos bandos a espécie tem.
func quantos(e: EspecieFauna) -> int:
	var n := 0
	for bd in bandos:
		if bd.especie == e:
			n += 1
	return n


## Quantos bichos (de uma espécie, ou de todas).
func contar(e: EspecieFauna = null) -> int:
	var n := 0
	for bd in bandos:
		if e == null or bd.especie == e:
			n += bd.bichos.size()
	return n


## A espécie pelo id (null se o planeta não tem).
func especie(id: String) -> EspecieFauna:
	for e in especies:
		if e.id == id:
			return e
	return null


## Uma onda nasceu em `de`, indo para o lugar `estudo`: os bandos perto de um ou do outro fogem de `de`, primeiro os
## mais perto dela.
func onda(de: Vector3, estudo: Vector3) -> void:
	for bd in bandos:
		if not bd.especie.foge_da_onda:
			continue
		var c := centro(bd)
		var d_de := _xz(c - de).length()
		if d_de > ESPANTA_ONDA and _xz(c - estudo).length() > ESPANTA_ONDA:
			continue
		if bd.susto_em < 0.0:
			bd.susto_em = maxf(0.0, (d_de - 20.0) / ONDA_ATRASO)
			bd.susto_de = de


## O ninho `k` caiu: um bando chega perto dele depois de `VOLTA` s.
func _ao_cair_ninho(k: int) -> void:
	_voltas.append([VOLTA, k])


func _process(delta: float) -> void:
	if bandos.is_empty() and _voltas.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	for v in _voltas:
		v[0] -= delta
		if v[0] <= 0.0:
			_chegar_ao_ninho(int(v[1]))
	_voltas = _voltas.filter(func(v: Array) -> bool: return v[0] > 0.0)
	var s: Vector3 = onde.call()
	var c := camera_pos()
	var alc := _alcance_agora()
	if absf(alc - alcance) > 0.25 or (alc == 1.0) != (alcance == 1.0):
		_por_alcance(alc)
	for bd in bandos:
		var e := bd.especie
		var perto := _xz(centro(bd) - c).length() < e.anima * alcance
		if bd.susto_em >= 0.0:
			bd.susto_em -= delta
			if bd.susto_em < 0.0 and perto:  # (longe de quem olha, o susto se perde)
				espantar(bd, bd.susto_de, "a onda")
		if not perto:
			continue
		bd.sossego += delta
		if e.espanta > 0.0:
			for b in bd.bichos:
				if b.estado < EspecieFauna.FOGE and _xz(b.pos - s).length() < e.espanta:
					espantar(bd, s, "a sonda")
					break
		for b in bd.bichos:
			e.mover(b, bd, delta, s)
			e.pousar(b)
	tempo_us = Time.get_ticks_usec() - t0


## O bando `bd` foge de `de` (o jeito é da espécie).
func espantar(bd: Bando, de: Vector3, porque: String) -> void:
	sustos += 1
	bd.sossego = 0.0
	bd.susto_em = -1.0
	bd.especie.espantar(bd, de)
	var c := centro(bd)
	var som := bd.especie.som_susto()
	if som != "" and ResourceLoader.exists(Som.PASTA % som):
		Som.toque3d(self, som, c + Vector3.UP * 0.5, -6.0, 10.0, 110.0)
	print("FAUNA: um bando de %s fugiu de %s (%d bichos, a %d m da base)" % [bd.especie.id, porque, bd.bichos.size(),
		roundi(_xz(c).length())])


# ---------------------------------------------------------------- os bandos

func _novo_bando(e: EspecieFauna, casa: Vector3, ninho := -1) -> Bando:
	var bd := Bando.new()
	bd.especie = e
	bd.casa = casa
	bd.ninho = ninho
	var n := 1 if e.gigante else rng.randi_range(e.por_bando.x, e.por_bando.y)
	for i in n:
		var b := EspecieFauna.Bicho.new()
		b.pos = casa if e.gigante else e.lugar_no_bando(casa)
		b.rumo = rng.randf() * TAU
		b.t = rng.randf_range(1.0, 10.0)
		b.fase = rng.randf() * 10.0
		b.no = e.cena.instantiate() as Node3D
		add_child(b.no)
		_vestir(e, b)
		bd.bichos.append(b)
	bandos.append(bd)
	for b in bd.bichos:
		e.vestir(b)
		e.pousar(b)
	return bd


func _vestir(e: EspecieFauna, b: EspecieFauna.Bicho) -> void:
	for f in b.no.find_children("*", "", true, false):
		if f is Node3D:
			b.partes[String(f.name)] = f
		if f is MeshInstance3D:
			var mi := f as MeshInstance3D
			if not mi.mesh.has_meta("vestida"):
				for s in mi.mesh.get_surface_count():
					var mat := mi.mesh.surface_get_material(s)
					var nome_m: String = mat.resource_name if mat != null else mi.mesh.surface_get_name(s)
					mi.mesh.surface_set_material(s, LugaresVisual._material_bioma(nome_m, mat as BaseMaterial3D))
				mi.mesh.set_meta("vestida", true)
			mi.visibility_range_end = e.desenho
			mi.visibility_range_end_margin = 10.0 if not e.gigante else 40.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if String(mi.name) in e.sombra \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Um ponto para passear perto da casa do bando, que dá para chegar de `de` (ou `de`, se nenhum).
func perto_da_casa(bd: Bando, de: Vector3, e: EspecieFauna) -> Vector3:
	for t in 6:
		var q := bd.casa + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * e.espalha
		if e.casa_boa(q) and passa(de, q):
			return Vector3(q.x, 0.0, q.z)
	return de


## Um bando chega perto do ninho `k` caído (de uma das espécies comuns).
func _chegar_ao_ninho(k: int) -> void:
	if ninhos == null or k < 0 or k >= ninhos.lista.size():
		return
	var comuns := especies.filter(func(e: EspecieFauna) -> bool: return not e.gigante)
	if comuns.is_empty():
		return
	# (começa de uma sorteada; a primeira que achar chão bom perto vem — a do alagado que mora na água só vem se há água)
	var e: EspecieFauna = null
	var c := Vector3.INF
	var i0 := rng.randi() % comuns.size()
	for i in comuns.size():
		var x: EspecieFauna = comuns[(i0 + i) % comuns.size()]
		c = _casa_perto(ninhos.lista[k]["pos"], Vector2(35.0, 60.0), x, true)
		if c != Vector3.INF:
			e = x
			break
	if e == null:
		print("FAUNA: o ninho %d caiu, mas não há chão bom perto para um bando" % k)
		return
	var bd := _novo_bando(e, c, k)
	print("FAUNA: um bando de %s chegou perto do ninho %d caído (%d bichos)" % [e.id, k, bd.bichos.size()])


## Uma casa para a espécie `e` a `faixa` m de `p`, ou INF.
func _casa_perto(p: Vector3, faixa: Vector2, e: EspecieFauna, perto_de_ninho := false) -> Vector3:
	for t in 28:
		var a := rng.randf() * TAU
		var r := rng.randf_range(faixa.x, faixa.y)
		var q := Vector3(p.x + cos(a) * r, 0.0, p.z + sin(a) * r)
		if _xz(q).length() < LONGE_BASE or not e.casa_boa(q):
			continue
		var livre_ := true
		for l in lugares:
			if _xz((l["pos"] as Vector3) - q).length() < 15.0:
				livre_ = false
				break
		for bd in bandos:
			if _xz(bd.casa - q).length() < ENTRE_BANDOS:
				livre_ = false
				break
		if livre_ and (perto_de_ninho or longe_dos_ninhos(q)):
			return q
	return Vector3.INF


func longe_dos_ninhos(q: Vector3) -> bool:
	if ninhos == null:
		return true
	for n in ninhos.lista:
		if not n["morto"] and _xz((n["pos"] as Vector3) - q).length() < LONGE_NINHO:
			return false
	return true


# ---------------------------------------------------------------- o que as espécies usam

## A altura do chão.
func chao(x: float, z: float) -> float:
	return TerrenoTeste.altura_rapida(x, z)


## A normal do chão (medida a 1 m para cada lado).
func normal(x: float, z: float) -> Vector3:
	var dx := chao(x + 1.0, z) - chao(x - 1.0, z)
	var dz := chao(x, z + 1.0) - chao(x, z - 1.0)
	return Vector3(-dx, 2.0, -dz).normalized()


## A encosta em graus.
func rampa(x: float, z: float) -> float:
	return rad_to_deg(acos(clampf(normal(x, z).y, -1.0, 1.0)))


## A altura da água em (x, z), ou -INF onde é seco (e nos lagos de gelo, que são chão).
func agua(x: float, z: float) -> float:
	return mundo.agua(x, z)


## A fundura da água em (x, z) (0 onde é seco).
func fundura(x: float, z: float) -> float:
	var a := agua(x, z)
	return maxf(0.0, a - chao(x, z)) if a > -INF else 0.0


## Dentro do território (longe da base e do pé da serra)?
func no_territorio(x: float, z: float) -> bool:
	var r := Vector2(x, z).length()
	return r >= LONGE_BASE * 0.75 and r <= mundo.raio_serra(x, z) - 20.0


## Chão seco do território com encosta abaixo de `rampa_max` graus.
func chao_bom(x: float, z: float, rampa_max := 22.0) -> bool:
	return no_territorio(x, z) and agua(x, z) == -INF and rampa(x, z) < rampa_max


## Nada sólido em pé em `q` (o raio desce de 3 m até perto do chão).
func livre(q: Vector3) -> bool:
	var y := chao(q.x, q.z)
	return raio(Vector3(q.x, y + 3.0, q.z), Vector3(q.x, y + 0.3, q.z))


## Um bicho de chão em `a` chega a `b` andando reto sem bater em nada sólido.
func passa(a: Vector3, b: Vector3) -> bool:
	if raio(Vector3(a.x, chao(a.x, a.z) + RAIO_ALTO, a.z), Vector3(b.x, chao(b.x, b.z) + RAIO_ALTO, b.z)) and livre(b):
		return true
	desvios += 1
	return false


## O raio da física de `de` a `ate` não bate em nada sólido (o próprio chão numa lombada não conta).
func raio(de: Vector3, ate: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(de, ate, SOLIDO)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return true
	var h: Vector3 = r["position"]
	return h.y < chao(h.x, h.z) + 0.35


## Para onde fugir de `de`, estando em `p`: para longe, num rumo um pouco torto.
func fugir_de(p: Vector3, de: Vector3) -> Vector3:
	var dir := _xz(p - de)
	if dir.length() < 0.1:
		dir = Vector3(cos(rng.randf() * TAU), 0.0, sin(rng.randf() * TAU))
	return dir.normalized().rotated(Vector3.UP, rng.randf_range(-0.35, 0.35))


## Onde o bicho em `p` para, correndo `longe` m em `dir`: o rumo mais perto dele que dá em casa boa da espécie `e`
## (e que um raio alcança, para os de chão). `p` se nenhum.
func destino(p: Vector3, dir: Vector3, longe: float, e: EspecieFauna, raio_chao := true) -> Vector3:
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2]:
		for k: float in [1.0, 0.6]:
			var q := p + dir.rotated(Vector3.UP, a) * longe * k
			if e.casa_boa(q) and (not raio_chao or passa(p, q)):
				return Vector3(q.x, 0.0, q.z)
	return p


## A base `yaw` deitada pelo chão em `p` (`quanto`: 0 reto, 1 colado no chão).
func assentar(yaw: Basis, p: Vector3, quanto: float) -> Basis:
	if quanto < 0.01:
		return yaw
	var n := normal(p.x, p.z)
	return Basis(Quaternion(Vector3.UP, Vector3.UP.slerp(n, quanto).normalized())) * yaw


## As peças grandes da flora pelo nome do `Flora._espalhar` ("arvore0", "pedra1", "cristal2", "agulha0"...): uma lista
## de {"pos": o pé no chão, "topo": a altura do topo no mundo, "raio": a metade da largura, "xf": a transformada}.
## Guardada por nome.
func pecas(nomes: Array) -> Array:
	var chave := ",".join(nomes)
	if _pecas_cache.has(chave):
		return _pecas_cache[chave]
	var lista: Array = []
	if flora:
		for nome: String in nomes:
			if not flora.pecas.has(nome):
				continue
			var cx: AABB = flora.caixas[nome]
			for xf: Transform3D in flora.pecas[nome]:
				var c := xf * cx
				lista.append({"pos": xf.origin, "topo": c.end.y, "raio": 0.5 * maxf(c.size.x, c.size.z), "xf": xf})
	_pecas_cache[chave] = lista
	return lista


## As peças de `lista` (de `pecas`) a menos de `r` m de `p`, das mais perto para as mais longe.
func perto(lista: Array, p: Vector3, r: float) -> Array:
	var achadas := lista.filter(func(d: Dictionary) -> bool: return _xz((d["pos"] as Vector3) - p).length() < r)
	achadas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _xz((a["pos"] as Vector3) - p).length() < _xz((b["pos"] as Vector3) - p).length())
	return achadas


## Onde está a câmera.
## O alcance que o zoom pede agora: 1 sem ele (a abertura da corrida não conta).
func _alcance_agora() -> float:
	if not is_instance_valid(cam):
		return 1.0
	var k := tan(deg_to_rad(CameraSonda.FOV * 0.5)) / tan(deg_to_rad(cam.fov * 0.5))
	return 1.0 if k < 1.5 else pow(k, ALCANCE_ZOOM)


## Desenha a fauna até `alc` vezes a distância de sempre (guardada na primeira vez em cada malha).
func _por_alcance(alc: float) -> void:
	alcance = alc
	for g in find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.has_meta("longe0"):
			if gi.visibility_range_end <= 0.0:
				continue
			gi.set_meta("longe0", gi.visibility_range_end)
		gi.visibility_range_end = float(gi.get_meta("longe0")) * alc


func camera_pos() -> Vector3:
	return cam.global_position if is_instance_valid(cam) else onde.call()


## A câmera olha para `p` (dentro do cone de `graus` em volta do centro da vista)?
func visto(p: Vector3, graus := 35.0) -> bool:
	if not is_instance_valid(cam):
		return false
	var para := (p - cam.global_position).normalized()
	return para.dot(-cam.global_basis.z) > cos(deg_to_rad(graus))


## A sonda (onde ela está).
func sonda() -> Vector3:
	return onde.call()


## O dia e a noite do jogo (achado uma vez; null no começo e nos testes sem ele).
func dia_noite() -> DiaNoite:
	if not is_instance_valid(_dia_noite) and is_inside_tree():
		_dia_noite = get_tree().root.find_child("DiaNoite", true, false) as DiaNoite
	return _dia_noite


## É noite?
func noite() -> bool:
	var dn := dia_noite()
	return dn != null and dn.noite()


## O holofote da sonda (aceso, de noite) bate em `p`?
func iluminado(p: Vector3) -> bool:
	var dn := dia_noite()
	if dn == null or not is_instance_valid(dn._holofote) or not dn._holofote.visible:
		return false
	var l := dn._holofote
	var d := p - l.global_position
	if d.length() > l.spot_range:
		return false
	return d.normalized().dot(-l.global_basis.z) > cos(deg_to_rad(l.spot_angle))


## Um som no mundo (`nome` de assets/sons; nada se não existe).
func som(nome: String, em: Vector3, db := -6.0, alcance := 110.0) -> void:
	if ResourceLoader.exists(Som.PASTA % nome):
		Som.toque3d(self, nome, em, db, 10.0, alcance)


## O meio do bando.
func centro(bd: Bando) -> Vector3:
	var c := Vector3.ZERO
	for b in bd.bichos:
		c += b.pos
	return c / maxf(1.0, bd.bichos.size())


## Quantos bichos de chão estão dentro de algo sólido agora (bot).
func presos() -> int:
	var n := 0
	for bd in bandos:
		if not bd.especie.confere_solido:
			continue
		for b in bd.bichos:
			if not livre(b.pos):
				n += 1
				print("FAUNA: um %s dentro de algo sólido em %s, estado %d" % [bd.especie.id, b.pos.round(), b.estado])
	return n


static func _xz(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
