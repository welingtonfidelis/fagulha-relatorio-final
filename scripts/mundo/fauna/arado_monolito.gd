extends EspecieFauna
## O arado-monolito (relatório §318, o gigante raro do gelo; no lugar do leviatã-geleira da §310): uma proa em cunha
## de três lados, maciça, de quitina negra, e cinco blocos que flutuam em fila atrás dela, cada um com o núcleo
## azul-ciano à mostra entre as duas cascas (27 m ao todo, sem pata nenhuma). Um só no planeta, longe da base. Não
## foge de nada: atravessa a neve em linha reta como um quebra-gelo vivo, de um lado a outro do território; na beira
## (o pé da serra, uma parede de gelo), faz a volta larga e pega outra reta. O gelo deste jogo é quase todo de
## cristas, sem campo aberto comprido: ele escolhe as retas mais longas e com menos sobe e desce, e passa por cima
## das cristas do caminho. A proa vai enterrada meio metro e abre um sulco fundo na neve (uma fita de malha que segue
## o caminho e afunda de volta uns 150 m atrás), jogando a neve para os lados, e quebra os blocos de gelo que acha
## na frente (os cacos saltam e ficam na neve um pouco). Se a sonda fica parada bem na frente, ele espera.
##
## A proa vai no chão, deitada no relevo. Cada bloco é posto no caminho que a proa fez (`_hist`, um ponto a cada
## 0,5 m), flutuando por cima do ponto mais alto do chão debaixo dele, subindo e descendo um pouco, um depois do
## outro; os núcleos giram devagar e a luz corre da proa para o último bloco. As retas são escolhidas longe da base,
## dos lugares de estudo, dos ninhos e das jazidas, e pelas que menos passam por cima dos cristais e das pedras (ele
## não tem colisão: é só desenho e som).
##
## Sons: `fauna_arado_monolito` (o chamado grave, de tempos em tempos), `fauna_arado_monolito_rastro` (o laço da
## neve sendo aberta, preso à proa) e `fauna_arado_monolito_gelo` (um bloco de gelo quebrando).

const ATRAS: Array[float] = [5.7, 10.0, 14.1, 17.9, 21.4]  # m atrás do pivô da proa: o meio de cada bloco (o do modelo)
const MEIO_BLOCO: Array[float] = [1.7, 1.6, 1.46, 1.29, 1.09]  # m: o meio comprimento de cada bloco
const PROA_FRENTE := 3.0  # m: de onde a proa olha o chão, para a frente e para trás do pivô
const PROA_LADO := 2.4
const PASSO_H := 0.5  # m entre os pontos guardados do caminho
const HIST := 64
const VEL := 3.2  # m/s
const RAIO_VIRA := 22.0  # m: a volta mais fechada
const BORDA := 70.0  # m antes do pé da serra: onde ele vira
const DA_BASE := 150.0  # m: nunca passa mais perto da base
const DOS_PONTOS := 32.0  # m: nem dos lugares, ninhos e jazidas
const LARGO := 3.4  # m: a meia largura do corpo (para contar o que fica no caminho)
const PAREDE := 8.0  # m de desnível em 10 m (uns 39°): mais que isto ele não sobe
const SULCO_PASSO := 1.5  # m entre as seções do sulco
const SULCO_SECOES := 100  # 150 m de sulco
const SULCO_MEIO := 2.7  # m: a meia largura do fundo
const BLOCOS := 12
const CACOS := 15
const OBSTACULOS := ["cristal0", "cristal1", "cristal2", "agulha", "pedra0", "pedra1"]

# o caminho: a reta de agora e a próxima
var _de := Vector3.ZERO
var _reta := Vector3.FORWARD
var _comp := 0.0
var _prox := {}  # {"de", "dir", "comp", "nota"}: a melhor reta achada para depois da volta
var _prox_k := -1  # a tentativa da vez (-1: ainda não começou a procurar)
var _pontos := PackedVector2Array()
var _obst := PackedVector2Array()
var _obst_r := PackedFloat32Array()
# o corpo
var _cabeca := Vector3.ZERO
var _dir := Vector3.FORWARD
var _vel := VEL
var _hist := PackedVector3Array()
var _sobra := 0.0
var _andou := 0.0
var _proa: Node3D
var _blocos_corpo: Array[Node3D] = []  # os cinco blocos que flutuam
var _nucleos: Array[Node3D] = []
var _luzes: Array = []  # [material, a ordem na fila (0 a proa)]
var _chamado := 20.0
var _perto := true  # a câmera a menos de 220 m: os núcleos girando, a neve e o som
# o sulco
var _sulco: MeshInstance3D
var _sulco_malha: ArrayMesh
var _sulco_mat: ShaderMaterial
var _sv := PackedVector3Array()
var _sn := PackedVector3Array()
var _su := PackedVector2Array()
var _si := PackedInt32Array()
var _sulco_em := 0.0
# os blocos de gelo e os cacos
var _blocos: Array = []  # {"no", "t" (m na reta, -1 livre), "pos", "cresce"}
var _semeado := 0.0
var _cacos: Array = []  # {"no", "vel", "eixo", "vida"}
var _neve: GPUParticles3D
var _neve_resto := 0.0
var _laco: AudioStreamPlayer3D

const SULCO_SHADER := "
shader_type spatial;
render_mode cull_disabled;
// O sulco do arado: a seção velha afunda de volta na neve (UV.y: os metros andados quando ela nasceu). A neve
// revirada é manchada por um ruído no chão (torrões), para não ficar uma fita lisa.
uniform float cabeca = 0.0;
uniform float comprimento = 150.0;
varying vec3 pw;
void vertex() {
	float idade = clamp((cabeca - UV.y) / comprimento, 0.0, 1.0);
	VERTEX.y -= smoothstep(0.5, 1.0, idade) * 0.9;
	pw = VERTEX;
}
float h2(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float n = ruido(pw.xz * 0.7) * 0.55 + ruido(pw.xz * 2.9) * 0.45;
	// (UV.x: de um lado ao outro; o fundo pisado, escuro e azulado, entre as duas beiras de neve)
	float fundo = smoothstep(0.2, 0.36, UV.x) * (1.0 - smoothstep(0.64, 0.8, UV.x));
	ALBEDO = mix(vec3(0.5, 0.56, 0.66), vec3(0.07, 0.11, 0.2), fundo) * (0.55 + 0.8 * n);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
"


func _init(nome: String, b: String) -> void:
	super(nome, b)
	gigante = true
	bandos = 1
	por_bando = Vector2i(1, 1)
	espanta = 0.0
	foge_da_onda = false
	anima = 400.0
	desenho = 600.0
	sombra = ["Proa", "Bloco_1", "Bloco_2", "Bloco_3", "Bloco_4", "Bloco_5"]
	confere_solido = false  # (atravessa o campo: as retas desviam do que é sólido, mas ele não tem colisão)


# ---------------------------------------------------------------- as retas

## Onde ele começa: um ponto de campo aberto, longe da base, com uma boa reta pela frente (mais de 250 m). Se o
## planeta não der uma em 60 pontos, segue procurando até 200 e fica com a reta mais comprida que achou.
func casa_gigante() -> Vector3:
	_juntar_obstaculos()
	var reserva := {}
	for t in 200:
		var a := fauna.rng.randf() * TAU
		var beira := fauna.mundo.raio_serra(cos(a) * 200.0, sin(a) * 200.0) - BORDA - 15.0
		if beira < DA_BASE + 40.0:
			continue
		var r := fauna.rng.randf_range(DA_BASE + 30.0, beira)
		var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if not _campo(q) or fauna.rampa(q.x, q.z) > 14.0 or _perto_de_ponto(q, q, DOS_PONTOS + 10.0):
			continue
		var melhor := {}
		for k in 16:
			var c := _avaliar(q, Vector3(cos(k * TAU / 16.0 + a), 0.0, sin(k * TAU / 16.0 + a)))
			if not c.is_empty() and (melhor.is_empty() or c["nota"] > melhor["nota"]):
				melhor = c
		if melhor.is_empty():
			continue
		if melhor["comp"] > 250.0 or (t >= 60 and melhor["comp"] > 180.0):
			reserva = melhor
			break
		if reserva.is_empty() or melhor["comp"] > reserva["comp"]:
			reserva = melhor
	if reserva.is_empty():
		return Vector3.INF
	_de = reserva["de"]
	_reta = reserva["dir"]
	_comp = reserva["comp"]
	return _de


func _juntar_obstaculos() -> void:
	_pontos = PackedVector2Array(fauna.mundo.pontos())
	for l: Dictionary in fauna.lugares:
		_pontos.append(Vector2((l["pos"] as Vector3).x, (l["pos"] as Vector3).z))
	_obst.clear()
	_obst_r.clear()
	for d: Dictionary in fauna.pecas(OBSTACULOS):
		var p: Vector3 = d["pos"]
		if p.length() > DA_BASE - 20.0:
			_obst.append(Vector2(p.x, p.z))
			_obst_r.append(minf(float(d["raio"]), 3.0))


## Campo aberto: longe da base e do pé da serra.
func _campo(q: Vector3) -> bool:
	var r := Vector2(q.x, q.z).length()
	return r > 100.0 and r < fauna.mundo.raio_serra(q.x, q.z) - BORDA


## Algum ponto do jogo (lugar, ninho, jazida) a menos de `folga` da reta de `a` a `b`?
func _perto_de_ponto(a: Vector3, b: Vector3, folga: float) -> bool:
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	for p in _pontos:
		if Geometry2D.get_closest_point_to_segment(p, a2, b2).distance_squared_to(p) < folga * folga:
			return true
	return false


## A reta que sai de `de` no rumo `dir`: vai até a beira do campo ou até uma parede. Vazio se passa perto da base ou
## de um ponto do jogo, ou se é curta. A nota: o comprimento, menos o que ela atropela e o sobe e desce das cristas
## (o gelo não tem campo aberto de um lado a outro: ele prefere as retas pelos vales, mas passa por cima das cristas).
func _avaliar(de: Vector3, dir: Vector3) -> Dictionary:
	var comp := 0.0
	var sobe := 0.0  # m de sobe e desce: as cristas no caminho
	var h0 := fauna.chao(de.x, de.z)
	var t := 10.0
	while t < 1400.0:
		var q := de + dir * t
		if not _campo(q):
			break
		var h := fauna.chao(q.x, q.z)
		if absf(h - h0) > PAREDE:  # (uma parede: vira antes dela)
			break
		sobe += absf(h - h0)
		h0 = h
		comp = t
		t += 10.0
	if comp < 120.0:
		return {}
	var fim := de + dir * comp
	var a2 := Vector2(de.x, de.z)
	var b2 := Vector2(fim.x, fim.z)
	if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a2, b2).length() < DA_BASE:
		return {}
	# (os primeiros 40 m são a volta: ali a folga dos pontos é da reta de antes)
	if _perto_de_ponto(de + dir * 40.0, fim, DOS_PONTOS):
		return {}
	var bate := 0
	for i in _obst.size():
		var p := _obst[i]
		var folga := LARGO + _obst_r[i]
		if Geometry2D.get_closest_point_to_segment(p, a2, b2).distance_squared_to(p) < folga * folga:
			bate += 1
	return {"de": de, "dir": dir, "comp": comp, "nota": comp - 80.0 * bate - 1.2 * sobe}


## Procura a reta de depois da volta, uma tentativa por quadro: de volta para dentro do campo, num rumo torto.
func _procurar() -> void:
	var fim := _de + _reta * _comp
	if _prox_k < 24:
		var lado := 1.0 if _prox_k % 2 == 0 else -1.0
		var c := _avaliar(fim, (-_reta).rotated(Vector3.UP, lado * fauna.rng.randf_range(0.25, 1.25)))
		if not c.is_empty() and (_prox.is_empty() or c["nota"] > _prox["nota"]):
			_prox = c
		_prox_k += 1
	if _prox_k >= 24 and _prox.is_empty():  # (sem saída: volta pela mesma reta)
		_prox = {"de": fim, "dir": -_reta, "comp": _comp, "nota": 0.0}


# ---------------------------------------------------------------- nascer

func vestir(b: Bicho) -> void:
	if _comp <= 0.0:  # (nasceu sem a `casa_gigante`)
		_juntar_obstaculos()
		_de = b.pos
		_reta = Basis(Vector3.UP, b.rumo) * Vector3.FORWARD
		_comp = 200.0
	_cabeca = Vector3(_de.x, 0.0, _de.z)
	_dir = _reta
	b.pos = _cabeca
	b.rumo = atan2(-_dir.x, -_dir.z)
	b.estado = ANDA
	_hist.resize(HIST)
	for i in HIST:
		_hist[i] = _cabeca - _dir * (i * PASSO_H)
	_proa = b.partes.get("Proa")
	_acender(_proa, 0)
	for i in ATRAS.size():
		var bl: Node3D = b.partes.get("Bloco_%d" % (i + 1))
		var nu: Node3D = b.partes.get("Nucleo_%d" % (i + 1))
		_blocos_corpo.append(bl)
		_nucleos.append(nu)
		_acender(bl, i + 1)
		_acender(nu, i + 1)
	# os blocos de gelo e os cacos saem do modelo e viram os do caminho
	var malhas_b: Array[Mesh] = []
	var malhas_c: Array[Mesh] = []
	for k in 3:
		for nome: String in ["Gelo_%d" % k, "Caco_%d" % k]:
			var no := b.partes.get(nome) as MeshInstance3D
			if no:
				if nome.begins_with("Gelo"):
					malhas_b.append(no.mesh)
				else:
					malhas_c.append(no.mesh)
				b.partes.erase(nome)
				no.get_parent().remove_child(no)
				no.queue_free()
	if not malhas_b.is_empty():
		for k in BLOCOS:
			_blocos.append({"no": _solto(malhas_b[k % malhas_b.size()], true), "t": -1.0, "pos": Vector3.ZERO, "cresce": 0.0,
				"esc": 1.0})
	if not malhas_c.is_empty():
		for k in CACOS:
			_cacos.append({"no": _solto(malhas_c[k % malhas_c.size()], false), "vel": Vector3.ZERO, "eixo": Vector3.UP, "vida": 0.0})
	_semear(6.0)  # (ninguém o vê nascer: os primeiros blocos já estão perto, e o sulco já vem de trás)
	_montar_sulco()
	_andou = 75.0
	for k in range(50, 0, -1):
		_secao_sulco(_cabeca - _dir * (k * SULCO_PASSO), _andou - k * SULCO_PASSO)
	_sulco_em = _andou
	_montar_neve()
	if ResourceLoader.exists(Som.PASTA % "fauna_arado_monolito_rastro"):
		_laco = AudioStreamPlayer3D.new()
		_laco.stream = Som.laco_stream("fauna_arado_monolito_rastro")
		_laco.bus = Preferencias.bus_de("fauna_arado_monolito_rastro")
		_laco.volume_db = -7.0
		_laco.unit_size = 16.0
		_laco.max_distance = 190.0
		fauna.add_child(_laco)
		_laco.play()
	_chamado = fauna.rng.randf_range(8.0, 20.0)


## As partes acesas de `no` ganham um material só delas (um por parte da fila), para a luz correr da proa ao último
## bloco.
func _acender(no: Node3D, ordem: int) -> void:
	var mi := no as MeshInstance3D
	if mi == null:
		return
	for k in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(k) as ShaderMaterial
		var forca: Variant = m.get_shader_parameter("brilho_forca") if m else null
		if forca != null and float(forca) > 1.0:
			var copia := m.duplicate() as ShaderMaterial
			mi.set_surface_override_material(k, copia)
			_luzes.append([copia, ordem])


## Uma malha solta no mundo (um bloco de gelo, um caco), escondida.
func _solto(malha: Mesh, sombra_: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.visible = false
	mi.visibility_range_end = desenho if sombra_ else 250.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra_ else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fauna.add_child(mi)
	return mi


# ---------------------------------------------------------------- andar

func mover(b: Bicho, _bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	_perto = Fauna._xz(fauna.camera_pos() - _cabeca).length() < 220.0
	# a sonda parada bem na frente: espera
	var ate_sonda := Fauna._xz(s - _cabeca)
	var na_frente := ate_sonda.length() < 16.0 and ate_sonda.normalized().dot(_dir) > 0.6
	_vel = move_toward(_vel, 0.0 if na_frente else VEL, (2.5 if na_frente else 0.8) * dt)
	b.estado = CALMO if _vel < 0.05 else ANDA
	b.vel = _vel
	# o rumo: segue a reta, olhando um ponto dela mais à frente; no fim, pega a próxima
	var t := Fauna._xz(_cabeca - _de).dot(_reta)
	if t > _comp - 110.0 and _prox_k < 24:
		_prox_k = maxi(_prox_k, 0)
		_procurar()
	if t >= _comp - 3.0:
		if _prox.is_empty():
			_prox_k = 24
			_procurar()
		_de = _prox["de"]
		_reta = _prox["dir"]
		_comp = _prox["comp"]
		_prox = {}
		_prox_k = -1
		_semeado = 110.0
		t = Fauna._xz(_cabeca - _de).dot(_reta)
		for bl: Dictionary in _blocos:  # (os que sobraram da reta de antes somem na neve)
			if float(bl["t"]) >= 0.0:
				bl["t"] = -2.0
		_semear()
	var fora := (Fauna._xz(_cabeca - _de) - _reta * t).length()
	var olha := _de + _reta * (maxf(t, 0.0) + clampf(18.0 + 2.0 * fora, 18.0, 46.0))
	var quer := Fauna._xz(olha - _cabeca).normalized()
	var vira := _dir.signed_angle_to(quer, Vector3.UP)
	_dir = _dir.rotated(Vector3.UP, signf(vira) * minf(absf(vira), _vel / RAIO_VIRA * dt)).normalized()
	var passo_ := _vel * dt
	_cabeca += _dir * passo_
	_andou += passo_
	_sobra += passo_
	while _sobra >= PASSO_H:
		_sobra -= PASSO_H
		_hist.insert(0, _cabeca - _dir * _sobra)
		_hist.resize(HIST)
	b.pos = _cabeca
	b.rumo = atan2(-_dir.x, -_dir.z)
	if _andou - _sulco_em >= SULCO_PASSO:
		_sulco_em = _andou
		_secao_sulco(_cabeca, _andou)
	_sulco_mat.set_shader_parameter("cabeca", _andou)
	_ver_blocos(dt)
	if not _cacos.is_empty():
		_mover_cacos(dt)
	_chamado -= dt
	if _chamado <= 0.0:
		_chamado = fauna.rng.randf_range(28.0, 55.0)
		fauna.som("fauna_arado_monolito", _no_chao(_cabeca) + Vector3.UP * 2.5, -2.0, 340.0)
	if _laco:
		if _laco.stream_paused == _perto:
			_laco.stream_paused = not _perto
		_laco.volume_db = lerpf(-30.0, -7.0, clampf(_vel / VEL, 0.0, 1.0))
	if _perto and _neve and _vel > 0.3:  # a neve que a proa joga para os lados
		_neve_resto += 40.0 * dt * _vel / VEL
		while _neve_resto >= 1.0:
			_neve_resto -= 1.0
			var lado := 1.0 if fauna.rng.randf() < 0.5 else -1.0
			var de_lado := Vector3(-_dir.z, 0.0, _dir.x) * lado
			_floco(_no_chao(_cabeca + _dir * fauna.rng.randf_range(-3.5, 2.5) + de_lado * fauna.rng.randf_range(1.0, 2.8)) + Vector3.UP * 0.3,
				de_lado * fauna.rng.randf_range(2.0, 5.0) + Vector3.UP * fauna.rng.randf_range(1.5, 5.0) + _dir * 1.5)


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, fauna.chao(p.x, p.z), p.z)


## O ponto do caminho `d` m atrás do pivô da proa.
func _atras(d: float) -> Vector3:
	if d <= _sobra:
		return _cabeca.lerp(_hist[0], d / maxf(_sobra, 0.001))
	var u := (d - _sobra) / PASSO_H
	var k := int(u)
	if k >= HIST - 1:
		return _hist[HIST - 1]
	return _hist[k].lerp(_hist[k + 1], u - k)


## A proa no chão, deitada no relevo; os blocos no caminho que ela fez, flutuando por cima do chão, cada um olhando
## para o da frente; os núcleos giram e a luz corre.
func pousar(b: Bicho) -> void:
	if _proa == null:
		return
	var chao0 := _no_chao(_cabeca)
	b.no.global_transform = Transform3D(Basis(Vector3.UP, b.rumo), chao0)
	var frente := _no_chao(_cabeca + _dir * PROA_FRENTE) - _no_chao(_atras(PROA_FRENTE))
	var lado := Vector3(-_dir.z, 0.0, _dir.x) * PROA_LADO
	lado.y = 0.5 * (fauna.chao(chao0.x + lado.x, chao0.z + lado.z) - fauna.chao(chao0.x - lado.x, chao0.z - lado.z))
	# (a proa treme um pouco ao rasgar a neve)
	var treme := 0.035 * sin(b.fase * 9.0) * _vel / VEL
	_proa.global_transform = Transform3D(Basis.looking_at(frente, lado.cross(frente)), chao0 + Vector3.UP * treme)
	for i in _blocos_corpo.size():
		var bl := _blocos_corpo[i]
		if bl == null:
			continue
		var m := MEIO_BLOCO[i]
		var na_frente := _atras(ATRAS[i] - m)
		var atras := _atras(ATRAS[i] + m)
		var este := _atras(ATRAS[i])
		var hf := fauna.chao(na_frente.x, na_frente.z)
		var ha := fauna.chao(atras.x, atras.z)
		# flutua por cima do ponto mais alto do chão debaixo dele (não corta as cristas), subindo e descendo
		var alto := maxf(fauna.chao(este.x, este.z), maxf(hf, ha)) + 0.3 + 0.28 * sin(b.fase * 1.3 - i * 0.9)
		var olha := Vector3(na_frente.x - atras.x, (hf - ha) * 0.55, na_frente.z - atras.z)
		var base := Basis.looking_at(olha, Vector3.UP) * Basis(Vector3.BACK, 0.05 * sin(b.fase * 0.9 - i * 1.4))
		bl.global_transform = Transform3D(base, Vector3(este.x, alto, este.z))
	for l: Array in _luzes:
		(l[0] as ShaderMaterial).set_shader_parameter("brilho_forca", 2.3 + 1.3 * sin(b.fase * 2.0 - float(l[1]) * 1.0))
	if _perto:
		for i in _nucleos.size():
			if _nucleos[i]:
				_nucleos[i].rotation.x = b.fase * 0.7 + i * 0.6
		if _neve:
			_neve.global_position = chao0
		if _laco:
			_laco.global_position = chao0 + Vector3.UP * 1.5


# ---------------------------------------------------------------- o sulco

func _montar_sulco() -> void:
	var sh := Shader.new()
	sh.code = SULCO_SHADER
	_sulco_mat = ShaderMaterial.new()
	_sulco_mat.shader = sh
	_sulco_mat.set_shader_parameter("comprimento", SULCO_SECOES * SULCO_PASSO)
	_sulco_malha = ArrayMesh.new()
	_sulco = MeshInstance3D.new()
	_sulco.name = "SulcoArado"
	_sulco.mesh = _sulco_malha
	_sulco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sulco.visibility_range_end = desenho
	fauna.add_child(_sulco)
	_sulco.global_transform = Transform3D.IDENTITY
	for s in SULCO_SECOES - 1:
		for k in 5:
			var a := s * 6 + k
			_si.append_array(PackedInt32Array([a, a + 6, a + 1, a + 1, a + 6, a + 7]))


## Uma seção nova do sulco em `meio` (debaixo da proa, com `andou` m andados): as duas beiras altas de neve
## empurrada e o fundo escuro, rasgado até o gelo.
func _secao_sulco(meio: Vector3, andou: float) -> void:
	var lado := Vector3(-_dir.z, 0.0, _dir.x)
	# (de um lado ao outro: por fora da beira, o alto dela, o fundo, o fundo, o alto da outra beira, por fora)
	const DX: Array[float] = [-SULCO_MEIO - 2.3, -SULCO_MEIO - 0.8, -SULCO_MEIO + 0.5, SULCO_MEIO - 0.5, SULCO_MEIO + 0.8, SULCO_MEIO + 2.3]
	const DY: Array[float] = [-0.2, 0.85, 0.06, 0.06, 0.85, -0.2]
	const NX: Array[float] = [-0.55, -0.1, 0.5, -0.5, 0.1, 0.55]
	for k in 6:
		# (as beiras tortas e de altura desigual: neve empurrada, não um meio-fio)
		var torto := fauna.rng.randf_range(-0.3, 0.3) if k == 1 or k == 4 else 0.0
		var alto := fauna.rng.randf_range(0.55, 1.3) if k == 1 or k == 4 else 1.0
		var p := meio + lado * (DX[k] + torto)
		_sv.append(Vector3(p.x, fauna.chao(p.x, p.z) + DY[k] * alto, p.z))
		_sn.append((lado * NX[k] + Vector3.UP).normalized())
		_su.append(Vector2(k / 5.0, andou))
	if _sv.size() > SULCO_SECOES * 6:
		_sv = _sv.slice(6)
		_sn = _sn.slice(6)
		_su = _su.slice(6)
	var secoes := _sv.size() / 6
	if secoes < 2:
		return
	var arrs := []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = _sv
	arrs[Mesh.ARRAY_NORMAL] = _sn
	arrs[Mesh.ARRAY_TEX_UV] = _su
	arrs[Mesh.ARRAY_INDEX] = _si if secoes == SULCO_SECOES else _si.slice(0, (secoes - 1) * 30)
	_sulco_malha.clear_surfaces()
	_sulco_malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	_sulco_malha.surface_set_material(0, _sulco_mat)


# ---------------------------------------------------------------- os blocos de gelo

## Espalha os blocos livres pela reta, a mais de `longe` m à frente (o bastante para ninguém os ver nascer de perto).
func _semear(longe := 90.0) -> void:
	var t0 := Fauna._xz(_cabeca - _de).dot(_reta)
	_semeado = maxf(_semeado, t0 + longe)
	var lado := Vector3(-_reta.z, 0.0, _reta.x)
	for bl: Dictionary in _blocos:
		if float(bl["t"]) != -1.0:
			continue
		var t := _semeado + fauna.rng.randf_range(22.0, 44.0)
		if t > _comp - 12.0:
			return
		_semeado = t
		var p := _no_chao(_de + _reta * t + lado * fauna.rng.randf_range(-1.4, 1.4))
		var no: MeshInstance3D = bl["no"]
		bl["t"] = t
		bl["pos"] = p
		bl["cresce"] = 0.0
		bl["esc"] = fauna.rng.randf_range(0.8, 1.35)
		no.global_transform = Transform3D(Basis(Vector3.UP, fauna.rng.randf() * TAU).scaled(Vector3.ONE * 0.01), p)
		no.visible = true


## Os blocos de gelo nascem crescendo da neve; o que a proa alcança quebra; os da reta de antes afundam.
func _ver_blocos(dt: float) -> void:
	var t0 := Fauna._xz(_cabeca - _de).dot(_reta)
	var livre_ := false
	for bl: Dictionary in _blocos:
		var t: float = bl["t"]
		if t == -1.0:
			livre_ = true
			continue
		var no: MeshInstance3D = bl["no"]
		if t == -2.0:  # afundando
			bl["cresce"] = float(bl["cresce"]) - dt * 0.5
			no.global_position = (bl["pos"] as Vector3) + Vector3.DOWN * (1.0 - float(bl["cresce"])) * 2.2
			if float(bl["cresce"]) <= 0.0:
				no.visible = false
				bl["t"] = -1.0
			continue
		if float(bl["cresce"]) < 1.0:
			bl["cresce"] = minf(1.0, float(bl["cresce"]) + dt * 0.4)
			var e: float = float(bl["esc"]) * ease(float(bl["cresce"]), 0.4)
			no.global_transform = Transform3D(no.global_basis.orthonormalized().scaled(Vector3.ONE * maxf(0.01, e)), bl["pos"])
		if t - t0 < 5.2:
			var p: Vector3 = bl["pos"]
			if Fauna._xz(p - (_cabeca + _dir * 3.4)).length() < 4.0:
				_quebrar(p, float(bl["esc"]))
				no.visible = false
				bl["t"] = -1.0
			elif t - t0 < -4.0:  # (passou ao lado)
				bl["t"] = -2.0
	if livre_ and _semeado < _comp - 40.0:
		_semear()


## Um bloco quebra em `p`: os cacos saltam para os lados e para a frente, a neve sobe, o gelo estala.
func _quebrar(p: Vector3, esc: float) -> void:
	fauna.som("fauna_arado_monolito_gelo", p + Vector3.UP, -3.0, 220.0)
	var lado := Vector3(-_dir.z, 0.0, _dir.x)
	var soltos := 0
	for c: Dictionary in _cacos:
		if float(c["vida"]) > 0.0:
			continue
		var no: MeshInstance3D = c["no"]
		var s := 1.0 if soltos % 2 == 0 else -1.0
		c["vel"] = lado * s * fauna.rng.randf_range(2.5, 6.5) + _dir * fauna.rng.randf_range(1.0, 5.0) \
			+ Vector3.UP * fauna.rng.randf_range(5.0, 9.5)
		c["eixo"] = Vector3(fauna.rng.randf_range(-1, 1), fauna.rng.randf_range(-1, 1), fauna.rng.randf_range(-1, 1)).normalized()
		c["vida"] = 9.0
		no.global_transform = Transform3D(Basis(c["eixo"], fauna.rng.randf() * TAU).scaled(Vector3.ONE * esc * fauna.rng.randf_range(0.7, 1.2)),
			p + Vector3(fauna.rng.randf_range(-0.6, 0.6), fauna.rng.randf_range(0.4, 1.2), fauna.rng.randf_range(-0.6, 0.6)))
		no.visible = true
		soltos += 1
		if soltos >= 6:
			break
	if _perto and _neve:
		for i in 22:
			var a := fauna.rng.randf() * TAU
			_floco(p + Vector3(fauna.rng.randf_range(-0.8, 0.8), fauna.rng.randf_range(0.2, 1.2), fauna.rng.randf_range(-0.8, 0.8)),
				Vector3(cos(a), 0.0, sin(a)) * fauna.rng.randf_range(1.0, 5.0) + Vector3.UP * fauna.rng.randf_range(2.0, 7.0) + _dir * 2.0)


## Os cacos no ar: caem, batem na neve e param; depois de uns segundos, afundam.
func _mover_cacos(dt: float) -> void:
	for c: Dictionary in _cacos:
		var vida: float = c["vida"]
		if vida <= 0.0:
			continue
		vida -= dt
		c["vida"] = vida
		var no: MeshInstance3D = c["no"]
		var vel: Vector3 = c["vel"]
		if vel != Vector3.ZERO:
			var p: Vector3 = no.global_position + vel * dt
			vel.y -= 16.0 * dt
			var chao := fauna.chao(p.x, p.z) + 0.12
			if p.y <= chao and vel.y < 0.0:
				p.y = chao
				vel = Vector3.ZERO
			else:
				no.global_basis = Basis(c["eixo"], 5.0 * dt) * no.global_basis
			c["vel"] = vel
			no.global_position = p
		elif vida < 2.0:
			no.global_position += Vector3.DOWN * 0.35 * dt
		if vida <= 0.0:
			no.visible = false


# ---------------------------------------------------------------- a neve

func _montar_neve() -> void:
	var q := SphereMesh.new()
	q.radius = 0.16
	q.height = 0.32
	q.radial_segments = 5
	q.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.93, 0.96, 1.0)
	mat.roughness = 0.9
	q.material = mat
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3(0.0, -9.0, 0.0)
	pm.scale_min = 0.5
	pm.scale_max = 1.6
	var c := Curve.new()
	c.add_point(Vector2(0.0, 1.0))
	c.add_point(Vector2(0.6, 0.9))
	c.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	_neve = GPUParticles3D.new()
	_neve.amount = 110
	_neve.lifetime = 1.3
	_neve.emitting = false
	_neve.local_coords = false
	_neve.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 30, 80))
	_neve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_neve.process_material = pm
	_neve.draw_pass_1 = q
	_neve.visibility_range_end = 260.0
	fauna.add_child(_neve)


func _floco(p: Vector3, v: Vector3) -> void:
	_neve.emit_particle(Transform3D(Basis(), p), v, Color.WHITE, Color.WHITE,
		GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)

