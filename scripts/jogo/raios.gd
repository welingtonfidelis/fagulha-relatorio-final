class_name Raios
extends Node3D
## Os raios da tempestade elétrica (relatório §357, `Eventos`). Com a força `forca` (0 a 1), cai um raio a cada
## `A_CADA` s em volta da sonda. Cada um avisa `AVISO` s antes, no chão: um círculo branco-azulado que acende e o
## chiado da corrente. Depois cai:
## - o raio do céu até o chão, com dois galhos;
## - o clarão, que acende a névoa e o céu (`DiaNoite.clarao`);
## - o trovão, que chega depois, pela distância (§357.1): gravações do Freesound em três versões, perto (até 20 m da
##   câmera), meio (até 70 m) e longe; no máximo `TROVOES` roncos (meio e longe) soando juntos, e o de perto sempre toca;
## - a marca queimada, que some em `MARCA` s;
## - o estrago em `RAIO_DANO` m: a sonda perde `DANO_SONDA` da vida inteira, e os insetos morrem.
## Quase todos caem longe (de `LONGE.x` a `LONGE.y` m). Um em cada `1 / PERTO_CHANCE` cai perto (de `PERTO.x` a
## `PERTO.y` m da sonda): dá para sair, andando logo. Na luta, um em cada `1 / ENXAME_CHANCE` dos outros cai no meio do
## enxame. Nada cai a menos de `BASE_LIVRE` m da base, perto do drone fora da sonda nem dentro da gruta, e nenhum cai
## com a sonda lá dentro.

const A_CADA := Vector2(1.2, 3.5)  # s entre um raio e o próximo, na força 1
const AVISO := 1.6  # s entre o aviso no chão e o raio
const RAIO_DANO := 4.5  # m
const CORPO := 0.8  # m: o casco conta como a sonda até essa distância do meio
const DANO_SONDA := 0.08  # da vida inteira
const DANO_INSETO := 400.0
const LONGE := Vector2(25.0, 120.0)
const PERTO := Vector2(2.5, 7.0)
const PERTO_CHANCE := 0.12  # (parada o tempo todo, ela leva uns 3 ou 4 raios numa tempestade: ~30% da vida)
const ENXAME_CHANCE := 0.35
const BASE_LIVRE := 45.0
const DRONE_LIVRE := 10.0
const ALTO := 150.0  # m: de onde o raio desce
const MARCA := 20.0
const COR := Color(0.72, 0.82, 1.0)
const SOM := 343.0  # m/s: o trovão chega depois do clarão
const FINO := 1.6  # m: a altura dos decalques (o aviso e a marca)
const TROVOES := 3  # roncos (meio e longe) soando juntos, no máximo: duram de 8 a 16 s
const TROVAO_PERTO := 20.0  # m da câmera: o estalo inteiro (os raios de perto caem a até 7 m da sonda)

var modo: ModoSonda
var forca := 0.0
var caidos := 0  # testes
var na_sonda := 0
var insetos := 0
var trovoes := {"perto": 0, "meio": 0, "longe": 0, "calados": 0, "juntos": 0}  # testes
var _soando := 0
var _espera := 1.0
var _aviso_tex: Texture2D
var _marca_tex: Texture2D


func _ready() -> void:
	_aviso_tex = load("res://assets/fx/kenney/circle_02.png")
	_marca_tex = load("res://assets/fx/kenney/scorch_01.png")


func _process(delta: float) -> void:
	if modo == null or forca <= 0.0:
		return
	var c := modo.corpo
	if c == null or c.destruido or modo.dia_noite.gruta > 0.01:
		return
	_espera -= delta * forca
	if _espera > 0.0:
		return
	_espera = randf_range(A_CADA.x, A_CADA.y)
	var p := _onde_cai()
	if p.is_finite():
		cair(p)


## Onde o próximo raio cai, ou INF se não achou lugar livre.
func _onde_cai() -> Vector3:
	var s := modo.corpo.andador.global_position
	var sim: Object = modo.jogo.enxame.sim if modo.jogo.enxame else null
	for tentativa in 8:
		var p := Vector3.INF
		var dir := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		if randf() < PERTO_CHANCE:
			p = s + dir * randf_range(PERTO.x, PERTO.y)
		elif modo.luta and sim and randf() < ENXAME_CHANCE:
			p = sim.mais_denso(s, LONGE.y * 0.75, 15.0, RAIO_DANO)
		else:
			p = s + dir * randf_range(LONGE.x, LONGE.y)
		if p.is_finite() and _livre(p):
			p.y = TerrenoTeste.altura(p.x, p.z)
			return p
	return Vector3.INF


func _livre(p: Vector3) -> bool:
	if Vector2(p.x, p.z).length() < BASE_LIVRE:
		return false
	var d := modo.drone
	if d and is_instance_valid(d) and modo.estado != ModoSonda.Drone.GUARDADO:
		if Vector2(p.x - d.global_position.x, p.z - d.global_position.z).length() < DRONE_LIVRE:
			return false
	return not TerrenoTeste.mundo().dentro_da_gruta(p.x, p.z)


## Um raio em `p`: o aviso no chão e, `AVISO` s depois, o golpe.
func cair(p: Vector3) -> void:
	caidos += 1
	p.y = TerrenoTeste.altura(p.x, p.z)
	_aviso(p)
	await get_tree().create_timer(AVISO, false).timeout
	if is_inside_tree():
		_golpe(p)


## O círculo que acende no chão e o chiado da corrente. É um decalque fino (`FINO` m de altura), deitado na inclinação
## do chão: assenta no relevo e pinta só o chão e os pés de quem está dentro (mais alto, pintava o corpo da sonda).
func _aviso(p: Vector3) -> void:
	var dc := _decalque(p)
	dc.texture_albedo = _aviso_tex
	dc.texture_emission = _aviso_tex
	dc.emission_energy = 3.0
	dc.albedo_mix = 0.35  # (mais brilho que tinta: os pés dentro do círculo acendem sem ficar brancos)
	dc.modulate = Color(COR, 0.0)
	dc.size = Vector3(RAIO_DANO * 2.0, FINO, RAIO_DANO * 2.0)
	var tw := dc.create_tween()
	tw.tween_property(dc, "modulate:a", 0.55, AVISO * 0.35)
	tw.tween_property(dc, "modulate:a", 0.25, AVISO * 0.15)
	tw.tween_property(dc, "modulate:a", 0.9, AVISO * 0.5)
	tw.tween_property(dc, "modulate:a", 0.0, 0.25)
	tw.tween_callback(dc.queue_free)
	Som.toque3d(self, "solda", p + Vector3(0, 0.5, 0), -2.0, 6.0, 70.0)


func _golpe(p: Vector3) -> void:
	var c := modo.corpo
	var s := c.andador.global_position if c else p
	var longe := Vector2(p.x - s.x, p.z - s.z).length()
	# o raio: do céu, torto, com dois galhos
	var topo := p + Vector3(randf_range(-30.0, 30.0), ALTO, randf_range(-30.0, 30.0))
	var pts := PackedVector3Array()
	var n := 12
	for i in n + 1:
		var k := float(i) / n
		var q := topo.lerp(p, k)
		if i > 0 and i < n:
			var solto := 6.0 * (1.0 - k * 0.6)
			q += Vector3(randf_range(-solto, solto), 0.0, randf_range(-solto, solto))
		pts.append(q)
	EfeitosTiro.raio_eletrico(self, pts, COR, 0.9, 0.45, 0.6, 3)
	for g in 2:
		var de := pts[randi_range(3, 7)]
		var rumo := Vector3(randf_range(-1.0, 1.0), -randf_range(0.6, 1.2), randf_range(-1.0, 1.0)).normalized()
		var galho := PackedVector3Array([de])
		for i in 4:
			galho.append(galho[galho.size() - 1] + rumo * randf_range(5.0, 9.0) + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0)))
		EfeitosTiro.raio_eletrico(self, galho, COR, 0.4, 0.35, 0.4, 2)
	# o clarão: a luz no chão em volta e a névoa e o céu acesos
	var luz := OmniLight3D.new()
	luz.light_color = COR
	luz.omni_range = 70.0
	luz.omni_attenuation = 1.2
	luz.shadow_enabled = false
	luz.top_level = true
	add_child(luz)
	luz.global_position = p + Vector3(0, 18.0, 0)
	var tl := luz.create_tween()
	tl.tween_property(luz, "light_energy", 14.0, 0.03)
	tl.tween_property(luz, "light_energy", 3.0, 0.07)
	tl.tween_property(luz, "light_energy", 12.0, 0.04)
	tl.tween_property(luz, "light_energy", 0.0, 0.3)
	tl.tween_callback(luz.queue_free)
	var dn := modo.dia_noite
	var forte := lerpf(1.0, 0.35, clampf(longe / LONGE.y, 0.0, 1.0))
	var tc := dn.create_tween()
	tc.tween_property(dn, "clarao", forte, 0.03)
	tc.tween_property(dn, "clarao", forte * 0.3, 0.07)
	tc.tween_property(dn, "clarao", forte * 0.9, 0.04)
	tc.tween_property(dn, "clarao", 0.0, 0.35)
	# no chão: as faíscas, a poeira e a marca queimada
	EfeitosTiro.impacto_laser(self, p + Vector3(0, 0.4, 0), COR, 2.5)
	EfeitosTiro.impacto(self, p + Vector3(0, 0.3, 0), 2.5)
	_marca(p)
	# o estrago
	if c and not c.destruido and longe <= RAIO_DANO + CORPO:
		c.atingir(c.vida_max * DANO_SONDA)
		na_sonda += 1
		Vibra.tranco("descarga")
	var sim: Object = modo.jogo.enxame.sim if modo.jogo.enxame else null
	if sim:
		insetos += int(sim.area(p + Vector3(0, 0.5, 0), RAIO_DANO, DANO_INSETO))
	if modo.jogo.camera and longe < 30.0:
		modo.jogo.camera.tremer(lerpf(0.35, 0.08, longe / 30.0))
	# o trovão: o estalo perto; de longe, só o ronco, depois do clarão
	var ouvido := modo.jogo.camera.cam.global_position if modo.jogo.camera else s
	_trovao(ouvido.distance_to(p))


func _trovao(d: float) -> void:
	if d > 15.0:
		await get_tree().create_timer(d / SOM, false).timeout
	if not is_inside_tree():
		return
	var qual := "perto" if d < TROVAO_PERTO else ("meio" if d < 70.0 else "longe")
	if qual != "perto" and _soando >= TROVOES:
		trovoes["calados"] += 1
		return
	var db := 0.0
	if qual == "meio":
		db = lerpf(-2.0, -6.0, (d - TROVAO_PERTO) / (70.0 - TROVAO_PERTO))
	elif qual == "longe":
		db = lerpf(-6.0, -14.0, clampf((d - 70.0) / 90.0, 0.0, 1.0))
	var p := Som.ui(Som.variacao("trovao_" + qual, 3), db)
	if p == null:
		return
	p.pitch_scale = randf_range(0.95, 1.05)
	p.process_mode = Node.PROCESS_MODE_PAUSABLE  # (na pausa o trovão para junto)
	trovoes[qual] += 1
	if qual == "perto":
		return
	p.finished.connect(_trovao_fim)
	_soando += 1
	trovoes["juntos"] = maxi(trovoes["juntos"], _soando)


func _trovao_fim() -> void:
	_soando -= 1


func _marca(p: Vector3) -> void:
	var dc := _decalque(p)
	dc.texture_albedo = _marca_tex
	dc.modulate = Color(0.05, 0.05, 0.06, 0.85)
	dc.size = Vector3(RAIO_DANO * 1.3, FINO, RAIO_DANO * 1.3)
	var tw := dc.create_tween()
	tw.tween_interval(MARCA * 0.6)
	tw.tween_property(dc, "modulate:a", 0.0, MARCA * 0.4)
	tw.tween_callback(dc.queue_free)


## Um decalque em `p`, deitado na inclinação do chão ali (girado ao acaso em volta dela).
func _decalque(p: Vector3) -> Decal:
	var n := Vector3(TerrenoTeste.altura(p.x - 2.0, p.z) - TerrenoTeste.altura(p.x + 2.0, p.z), 4.0,
		TerrenoTeste.altura(p.x, p.z - 2.0) - TerrenoTeste.altura(p.x, p.z + 2.0)).normalized()
	var x := n.cross(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)).normalized()
	var dc := Decal.new()
	dc.upper_fade = 0.3
	dc.lower_fade = 0.3
	dc.top_level = true
	add_child(dc)
	dc.global_transform = Transform3D(Basis(x, n, x.cross(n)), p)
	return dc
