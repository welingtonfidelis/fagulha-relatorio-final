class_name BaseNave
extends Node3D
## A base A3 (docs/VISUAL-BASE.md §8–§10; relatório §182–§183): a nave que se abre e os prédios impressos em volta.
## Tudo é só visual (GDD §2: a base nunca é atacada).
##
## A base chegou antes da sonda (pedido dele, §183): quando o jogo começa, a nave já está pousada e aberta, a refinaria
## e a fábrica já estão de pé (a fábrica fez a sonda, que sai do berço dela), as aranhas de obra já abriram as trilhas
## até as jazidas e despejam na tremonha, e os drones fazem a manutenção (soldam um ponto dos prédios, pousam, vão a
## outro). Com a experiência que o jogador ganha e o tempo no planeta, a base cresce: um prédio por vez
## (`EXPANSAO`), impresso pelos drones camada por camada, com as estacas acesas marcando o próximo. Fazendo o corpo
## novo, os drones soldam no berço da fábrica.
##
## O relógio é o do planeta (`relogio`, o tempo da sonda, que o save guarda); o começo de cada obra também vai no save
## (`retrato`). A chegada (a nave descendo e abrindo) fica para o vídeo do pouso: só o bot a mostra (`chegada`).

signal obra_comecou(nome: String)
signal obra_pronta(nome: String)

const NAVE := preload("res://assets/base/nave.glb")
const FABRICA := preload("res://assets/base/fabrica.glb")
const HANGAR := preload("res://assets/base/hangar.glb")
const REFINARIA := preload("res://assets/base/refinaria.glb")
const EXTRA := preload("res://assets/base/extra.glb")
const EXTRATOR := preload("res://assets/base/extrator.glb")
const IMPRESSO := preload("res://scripts/jogo/impresso.gdshader")
const VIDA := preload("res://assets/base/vida.glb")  # as coisas da base viva (tools/base_vida.py, relatório §247)

## A chegada (s, no relógio `chegada`): a nave desce, abre as pétalas, sobe o mastro e baixa a rampa.
const DESCE := Vector2(1.0, 10.0)
const ALTO_DESCIDA := 90.0  # m: de onde ela vem
const ABRE := Vector2(10.5, 16.0)
const MASTRO := Vector2(14.0, 18.0)
const RAMPA := Vector2(17.0, 20.0)
## A nave fechada, pronta para descer (a chegada e a órbita do menu, relatório §229).
const MASTRO_FUNDO := 8.4  # m: recolhido, o farol fica logo acima da tampa
const RAMPA_FECHADA := deg_to_rad(124.4)
const PETALA_FECHADA := deg_to_rad(99.5)
## Cada prédio: [onde (do meio da nave), giro (graus)]. A fábrica foi para -24 (era -18; ele, 2026-12-10, relatório
## §231): a pétala da nave virada para ela chega a 13,8 m do meio, a uns 10 m de altura, e o silo atravessava a pétala.
const ONDE := {
	"refinaria": [Vector3(13.0, 0, -17.0), 0.0],
	"hangar": [Vector3(22.0, 0, 4.0), 180.0],
	"fabrica": [Vector3(-24.0, 0, 4.0), 180.0],
	"extra": [Vector3(24.0, 0, -9.0), 0.0],
}
const ORDEM := ["refinaria", "hangar", "fabrica", "extra"]
## Os que já estavam de pé quando a sonda saiu da fábrica.
const PRONTOS := ["refinaria", "fabrica"]
## A base cresce, um prédio por vez, nesta ordem: [a experiência ganha na partida, o tempo no planeta (s), quanto a
## impressão leva (s)]. O primeiro estudo (100) já dá o hangar.
const EXPANSAO := {"hangar": [100, 90.0, 150.0], "extra": [600, 420.0, 300.0]}
const ORDEM_EXPANSAO := ["hangar", "extra"]
## Depois da impressão, os drones soldam o esqueleto por fora de cada casca (docs/VISUAL-BASE.md §14, nós `Veste_*`
## de tools/revestimento.py), de baixo para cima, na ordem das cascas: quanto leva (s). Só visual: o prédio já serve
## quando a casca fica pronta. Os prontos do começo já vêm vestidos.
const VESTE := {"hangar": 120.0, "extra": 150.0}
## O quanto o esqueleto sai da parede da casca (m): os drones soldam nele, não na casca.
const VESTE_FORA := 0.6
const NOMES := {"refinaria": "refinaria", "hangar": "hangar", "fabrica": "fábrica", "extra": "torre"}
## As cascas de cada prédio, na ordem em que sobem: [nome, de, até (a parte da obra), o quanto afina no topo (o raio
## de cima sobre o de baixo, tools/base_glb.py; -1: uma caixa)].
const CASCAS := {
	"refinaria": [["Casca_Chamine", 0.0, 1.0, 2.05 / 3.45]],
	"hangar": [["Casca_1", 0.0, 0.45, 0.92], ["Casca_2", 0.45, 0.76, 0.92], ["Casca_3", 0.76, 1.0, 0.92]],
	"fabrica": [["Casca_Salao", 0.0, 0.56, 0.88], ["Casca_Torre1", 0.56, 0.72, 0.8], ["Casca_Torre2", 0.72, 0.86, 0.8],
			["Casca_Vestibulo", 0.86, 1.0, -1.0]],
	"extra": [["Casca_Torre", 0.0, 1.0, 1.85 / 2.8]],
}
## O chão que cada prédio ocupa (meia largura em x e z, do meio dele, já girado): o enxame e a sonda contornam.
const PISO := {"refinaria": Vector2(4.0, 4.0), "hangar": Vector2(5.0, 5.5), "fabrica": Vector2(7.5, 7.5),
		"extra": Vector2(3.0, 3.0)}
const VOO := 7.0  # m/s: os drones da base
const DRONES := 3
const SOLDA_T := Vector2(4.0, 7.0)  # s soldando um ponto da manutenção
const POUSO_T := Vector2(4.0, 11.0)  # s pousado entre um ponto e outro
## As aranhas de obra (o pedido dele: a aranha de guarda da sonda voltada para a obra, do tamanho dos extratores
## antigos; tools/base_glb.py `extrator`): as medidas da `AranhaGuarda`, `ARANHA_K` vezes.
const ARANHA_K := 2.6
const ALTO_EXTRATOR := 0.55 * ARANHA_K  # m do chão ao corpo
const PASSO_EXTRATOR := 1.9  # m/s
const MINERA := 7.0  # s na jazida
const DESPEJA := 3.0  # s na tremonha
const TREMONHA_LONGE := 2.6  # m: onde a aranha para, antes da boca da tremonha

## O relógio do planeta (o `_t` da sonda) e a experiência ganha (`xp_total`); sem eles, o próprio relógio e nada.
var relogio := Callable()
var experiencia := Callable()
var escuro := Callable()  # 0 de dia, 1 de noite: os postes acendem (relatório §247)
## O bot: `forcado` (>= 0) põe o relógio num instante (e a base não cresce sozinha); `chegada` (>= 0) mostra a
## chegada nesse instante, sem o resto da base.
var forcado := -1.0
var chegada := -1.0
var inicio := {}  # prédio -> o tempo do planeta em que a obra dele começou (o save guarda)
var fazendo_corpo := false  # o drone da sonda espera o corpo novo: os drones soldam no berço
var corpo_bot := false  # (o bot mostra os drones no berço)

var base: Base
var nave: Node3D
var petalas: Array[Node3D] = []
var rampa: Node3D
var mastro: Node3D
var predios := {}  # nome -> {no, cascas: [[mi, topo, de, ate, raio, meio, afina, meia, veste, veste_topo, veste_pe]], pecas, outros, corpo, estacas, luz, f, v}
var drones: Array[Dictionary] = []
var extratores: Array[Dictionary] = []

var _resto: Node3D  # tudo menos a nave (some na chegada)
var _t_proprio := 0.0
var _mat_impresso: ShaderMaterial
var _jatos: Array[MeshInstance3D] = []
var _poeira: CPUParticles3D
var _vapor: CPUParticles3D
var _farol: OmniLight3D
var _luz_porta: OmniLight3D
var _faisca: OmniLight3D
var _mastro_y := 0.0
var _nave_t := -1.0  # o instante da chegada já posto na nave
var _ultima_chegada := -1.0
var _cresce_t := 0.0
var _corpo_obra: Node3D
var _corpo_malhas: Array[MeshInstance3D] = []
var _corpo_t := 0.0


func montar(base_: Base) -> void:
	base = base_
	name = "Nave"
	_mat_impresso = ShaderMaterial.new()
	_mat_impresso.shader = IMPRESSO
	_mat_impresso.set_shader_parameter("poeira", Acabamento.poeira)
	global_position = base.modulo.centro()
	_resto = Node3D.new()
	_resto.name = "Base"
	add_child(_resto)
	nave = NAVE.instantiate()
	nave.rotation.y = PI  # a rampa para +Z (onde ficava a porta do módulo)
	add_child(nave)
	_vestir(nave)
	for k in 4:
		petalas.append(nave.find_child("Petala_%d" % k, true, false))
	rampa = nave.find_child("Rampa", true, false)
	mastro = nave.find_child("Mastro", true, false)
	_mastro_y = mastro.position.y
	for k in 4:
		var jato := _cone_jato()
		(nave.find_child("Jato_%d" % k, true, false) as Node3D).add_child(jato)
		_jatos.append(jato)
	_poeira = _particulas_poeira()
	add_child(_poeira)
	_farol = OmniLight3D.new()
	_farol.light_color = Color(1.0, 0.25, 0.12)
	_farol.omni_range = 14.0
	(nave.find_child("Farol", true, false) as Node3D).add_child(_farol)
	_luz_porta = _luz(nave.find_child("Luz_Porta", true, false), Color(1.0, 0.72, 0.42), 14.0)
	var solido := _corpo_estatico(nave, [[CylinderShape3D, Vector3(0, 5.5, 0), Vector2(4.6, 11.0)]])
	solido.collision_layer = 1
	for nome: String in ORDEM:
		_predio(nome)
	_vapor = _particulas_vapor()
	(predios["refinaria"]["no"].find_child("Vapor", true, false) as Node3D).add_child(_vapor)
	_faisca = OmniLight3D.new()
	_faisca.light_color = Color(1.0, 0.55, 0.2)
	_faisca.omni_range = 7.0
	_faisca.light_energy = 0.0
	_resto.add_child(_faisca)
	for k in DRONES:
		_novo_drone(k)
	_extratores()
	_montar_corpo_obra()
	_chao()
	var viva := not "--sem-vida" in OS.get_cmdline_user_args()  # (o bot compara com a base de antes da §247)
	if viva:
		_pintar_chao()
	_patio_e_dutos()
	if viva:
		_coisas()
		_vai_e_vem()
	_bloquear()
	_aplicar(agora(), 0.0)


func _montar_corpo_obra() -> void:
	_corpo_obra = Andador.CENA.instantiate()
	_corpo_obra.name = "CorpoEmObra"
	_resto.add_child(_corpo_obra)
	Andador.vestir(_corpo_obra, Transform3D.IDENTITY, true)
	for n: String in ["Arma_E", "Municao_E", "Foguetes_E", "Foguetes_D", "Canhao", "Morteiros", "Bico", "Tambor",
			"Aranha", "Apoio_E", "Apoio_D"]:
		var x := _corpo_obra.find_child(n, true, false) as Node3D
		if x:
			x.visible = false
	_corpo_malhas.clear()
	for mi: MeshInstance3D in _corpo_obra.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_corpo_malhas.append(mi)
	_corpo_obra.global_transform = vaga()
	_corpo_obra.visible = false


func agora() -> float:
	if forcado >= 0.0:
		return forcado
	if relogio.is_valid():
		return float(relogio.call())
	return _t_proprio


func _process(delta: float) -> void:
	_t_proprio += delta
	_aplicar(agora(), delta)


# ---------------------------------------------------------------- consultas e save

## Onde o corpo novo nasce: no berço da fábrica, virado para +Z.
func vaga() -> Transform3D:
	var marca: Node3D = predios["fabrica"]["no"].find_child("Vaga", true, false)
	var p := marca.global_position if marca else global_position + Vector3(0, 0, 18.5)
	p.y = base.altura(p.x, p.z)
	return Transform3D(Basis(Vector3.UP, PI), p)


## De onde saem (e para onde voltam) os drones da base: o pouso do hangar pronto, ou o alto da nave.
func saida_drones() -> Vector3:
	if fracao("hangar") >= 1.0:
		return (predios["hangar"]["no"].find_child("Pouso_1", true, false) as Node3D).global_position + Vector3(0, 1.5, 0)
	return global_position + Vector3(0, 14.0, 0)


## Quanto da obra de um prédio já foi (0 a 1).
func fracao(nome: String, t := -1.0) -> float:
	if nome in PRONTOS:
		return 1.0
	if not inicio.has(nome):
		return 0.0
	if t < 0.0:
		t = agora()
	return clampf((t - float(inicio[nome])) / float(EXPANSAO[nome][2]), 0.0, 1.0)


## A parte do esqueleto já soldada num prédio (0 a 1): depois da impressão, no tempo de `VESTE`.
func vestido(nome: String, t := -1.0) -> float:
	if nome in PRONTOS:
		return 1.0
	if not inicio.has(nome):
		return 0.0
	if t < 0.0:
		t = agora()
	return clampf((t - float(inicio[nome]) - float(EXPANSAO[nome][2])) / float(VESTE[nome]), 0.0, 1.0)


## O prédio impresso que os drones estão vestindo agora ("" sem nenhum).
func vestindo(t: float) -> String:
	for nome: String in ORDEM_EXPANSAO:
		if inicio.has(nome) and fracao(nome, t) >= 1.0 and vestido(nome, t) < 1.0:
			return nome
	return ""


## O prédio em obra agora ("" sem nenhum).
func em_obra(t: float) -> String:
	for nome: String in ORDEM_EXPANSAO:
		if inicio.has(nome) and fracao(nome, t) < 1.0:
			return nome
	return ""


## O próximo prédio da expansão, ainda não começado ("" sem nenhum).
func proximo() -> String:
	for nome: String in ORDEM_EXPANSAO:
		if not inicio.has(nome):
			return nome
	return ""


## Para o save: quando cada obra começou.
func retrato() -> Dictionary:
	return inicio.duplicate()


func restaurar(r: Dictionary) -> void:
	inicio.clear()
	for k in r:
		if EXPANSAO.has(String(k)):
			inicio[String(k)] = float(r[k])
	for d: Dictionary in predios.values():
		d["f"] = -1.0  # (posto de novo no próximo passo, sem o som de pronto)
		d["v"] = -1.0


## A base cresce: o próximo prédio começa quando a experiência e o tempo chegam, depois do anterior pronto.
func _crescer(t: float) -> void:
	if forcado >= 0.0:
		return
	var xp := int(experiencia.call()) if experiencia.is_valid() else 0
	for nome: String in ORDEM_EXPANSAO:
		if inicio.has(nome):
			if fracao(nome, t) < 1.0:
				return
			continue
		var e: Array = EXPANSAO[nome]
		if xp >= int(e[0]) and t >= float(e[1]):
			inicio[nome] = t
			obra_comecou.emit(nome)
			print("BASE: a obra do %s começou (%d de experiência, %d s)" % [nome, xp, roundi(t)])
		return


# ---------------------------------------------------------------- montar

## Uma cópia de `nave.glb` (`no`, como saiu do `instantiate`) fechada: as pétalas dobradas, o mastro recolhido e a
## rampa erguida, como na chegada antes de abrir. A órbita do menu usa (relatório §229).
static func fechar(no: Node3D) -> void:
	for k in 4:
		var p: Node3D = no.find_child("Petala_%d" % k, true, false)
		var fora := Vector3(p.position.x, 0, p.position.z).normalized()
		p.basis = Basis(fora.cross(Vector3.UP).normalized(), PETALA_FECHADA)
	var mastro: Node3D = no.find_child("Mastro", true, false)
	mastro.position.y -= MASTRO_FUNDO
	var rampa: Node3D = no.find_child("Rampa", true, false)
	var fora_r := Vector3(rampa.position.x, 0, rampa.position.z).normalized()
	rampa.basis = Basis(fora_r.cross(Vector3.UP).normalized(), RAMPA_FECHADA)


func _vestir(no: Node3D) -> void:
	Andador.vestir(no, Transform3D.IDENTITY)
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m != null and m.resource_name == "impresso":
				mi.set_surface_override_material(s, _mat_impresso)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _predio(nome: String) -> void:
	var o: Array = ONDE[nome]
	var cena: PackedScene = {"fabrica": FABRICA, "hangar": HANGAR, "refinaria": REFINARIA, "extra": EXTRA}[nome]
	var no: Node3D = cena.instantiate()
	no.name = nome.capitalize()
	_resto.add_child(no)
	var p: Vector3 = global_position + (o[0] as Vector3)
	p.y = base.altura(p.x, p.z)
	no.global_position = p
	no.rotation.y = deg_to_rad(float(o[1]))
	_vestir(no)
	var cascas: Array = []
	for c: Array in CASCAS[nome]:
		var mi: MeshInstance3D = no.find_child(c[0], true, false)
		var caixa := mi.get_aabb()
		# o esqueleto por fora da casca (relatório §250), com a pele da sonda
		var ve: MeshInstance3D = no.find_child("Veste_" + String(c[0]).trim_prefix("Casca_"), true, false)
		var caixa_ve := ve.get_aabb() if ve else caixa
		if ve:
			for s in ve.mesh.get_surface_count():
				ve.set_surface_override_material(s, _pele(ve.get_surface_override_material(s)))
		cascas.append([mi, caixa.end.y, float(c[1]), float(c[2]), maxf(caixa.size.x, caixa.size.z) * 0.5,
				Vector3(caixa.get_center().x, 0.0, caixa.get_center().z), float(c[3]),
				Vector2(caixa.size.x, caixa.size.z) * 0.5, ve, caixa_ve.end.y, caixa_ve.position.y,
				maxf(caixa_ve.size.x, caixa_ve.size.z) * 0.5])
	var pecas: Node3D = no.find_child("Pecas", true, false)
	var outros: Array[Node3D] = []
	for n in ["Berco", "Maquinas"]:
		var x: Node3D = no.find_child(n, true, false)
		if x:
			if n == "Berco":
				x.global_position.y = base.altura(x.global_position.x, x.global_position.z)
			outros.append(x)
	var formas: Array = []
	for c: Array in cascas:
		var meio: Vector3 = c[5]
		# (o raio alcança as colunas do esqueleto, que ficam por fora da casca)
		var raio := maxf(float(c[4]) * 0.9, float(c[11]) * 0.85 if c[8] else 0.0)
		formas.append([CylinderShape3D, meio + Vector3(0, float(c[1]) * 0.5, 0), Vector2(raio, float(c[1]))])
	var corpo := _corpo_estatico(no, formas)
	var estacas := _estacas(no, nome)
	var luz: OmniLight3D = null
	var marca: Node3D = no.find_child("Luz_Porta", true, false)
	if marca:
		luz = _luz(marca, Color(0.55, 0.85, 1.0) if nome != "refinaria" else Color(1.0, 0.7, 0.4), 10.0)
	predios[nome] = {"no": no, "cascas": cascas, "pecas": pecas, "outros": outros, "corpo": corpo, "estacas": estacas,
			"luz": luz, "f": -1.0, "v": -1.0}


var _peles := {}  # o material da chapa -> a cópia com a pele (o esqueleto dos prédios, relatório §250)


## O bot de custo (`--custo-base --veste`): mostra ou esconde o esqueleto de todos os prédios.
func mostrar_veste(sim: bool) -> void:
	for d: Dictionary in predios.values():
		for c: Array in d["cascas"]:
			if c[8]:
				(c[8] as MeshInstance3D).visible = sim


## A chapa do esqueleto com a pele da sonda (a foto da chapa pintada, relatório §248), uma cópia por material.
func _pele(m: Material) -> Material:
	if not m is ShaderMaterial:
		return m
	if not _peles.has(m):
		_peles[m] = Acabamento.pele((m as ShaderMaterial).duplicate())
	return _peles[m]


## As balizas holográficas no chão em volta do prédio por vir (projetores baixos + perímetro ciano tracejado).
func _estacas(no: Node3D, nome: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Estacas"
	no.add_child(raiz)
	var base_pod := CylinderMesh.new()
	base_pod.top_radius = 0.14
	base_pod.bottom_radius = 0.22
	base_pod.height = 0.34
	base_pod.radial_segments = 6
	var lente := CylinderMesh.new()
	lente.top_radius = 0.11
	lente.bottom_radius = 0.14
	lente.height = 0.10
	lente.radial_segments = 6
	var fita := BoxMesh.new()
	fita.size = Vector3(1.0, 0.03, 0.14)
	var escuro := Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, 0.0, 0.7)
	var laranja := Acabamento.chapa(Color(0.92, 0.45, 0.14), 0.25, 0.5, 0.0, 0.0, 0.5)
	var aceso := Acabamento.luz(Color(0.35, 0.85, 1.0), 3.0)
	var piso: Vector2 = PISO[nome]
	var n := 8
	var pts: Array[Vector3] = []
	for k in n:
		var a := k * TAU / n
		var q := Vector3(cos(a) * piso.x, 0.0, sin(a) * piso.y)
		var gw := no.to_global(q)
		var dy := base.altura(gw.x, gw.z) - no.global_position.y
		var q_chao := Vector3(q.x, dy, q.z)
		pts.append(q_chao)
		var h := MeshInstance3D.new()
		h.mesh = base_pod
		h.material_override = escuro
		h.position = q_chao + Vector3(0, 0.17, 0)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(h)
		var b := MeshInstance3D.new()
		b.mesh = lente
		b.material_override = aceso
		b.position = q_chao + Vector3(0, 0.38, 0)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(b)
		var anel := MeshInstance3D.new()
		anel.mesh = lente
		anel.material_override = laranja
		anel.scale = Vector3(1.15, 0.6, 1.15)
		anel.position = q_chao + Vector3(0, 0.31, 0)
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(anel)
	for k in n:
		var p0 := pts[k]
		var p1 := pts[(k + 1) % n]
		var d := p1 - p0
		var segs := 3
		for s in segs:
			var c := p0.lerp(p1, (s + 0.5) / segs)
			var gw := no.to_global(c)
			c.y = base.altura(gw.x, gw.z) - no.global_position.y + 0.05
			var tr := MeshInstance3D.new()
			tr.mesh = fita
			tr.material_override = aceso
			tr.position = c
			tr.rotation.y = atan2(-d.z, d.x)
			tr.scale.x = (d.length() / segs) * 0.55
			tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			raiz.add_child(tr)
	return raiz


func _corpo_estatico(no: Node3D, formas: Array) -> StaticBody3D:
	var c := StaticBody3D.new()
	c.name = "Solido"
	c.collision_layer = 0
	c.collision_mask = 0
	no.add_child(c)
	for f: Array in formas:
		var cs := CollisionShape3D.new()
		var forma := CylinderShape3D.new()
		var tam: Vector2 = f[2]
		forma.radius = tam.x
		forma.height = tam.y
		cs.shape = forma
		cs.position = f[1]
		c.add_child(cs)
	return c


## O chão dos prédios (os de pé e os por vir) fica fechado: o enxame e os coletores contornam.
func _bloquear() -> void:
	for nome: String in ORDEM:
		var c: Vector3 = global_position + (ONDE[nome][0] as Vector3)
		var piso: Vector2 = PISO[nome]
		if base.sim:
			base.sim.bloquear(c.x - piso.x, c.z - piso.y, c.x + piso.x, c.z + piso.y, true)
		base.fechar_chao(c.x - piso.x, c.z - piso.y, c.x + piso.x, c.z + piso.y)
	var m := global_position
	if base.sim:
		base.sim.bloquear(m.x - 5.0, m.z - 5.0, m.x + 5.0, m.z + 5.0, true)


func _luz(marca: Node3D, cor: Color, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = alcance
	l.light_energy = 0.0
	l.shadow_enabled = false
	marca.add_child(l)
	return l


func _cone_jato() -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.62
	cone.bottom_radius = 0.08
	cone.height = 7.2
	cone.radial_segments = 14
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
void fragment() {
	float v = clamp(1.0 - UV.y, 0.0, 1.0);
	float nucleo = pow(v, 2.2);
	ALBEDO = mix(vec3(1.0, 0.45, 0.12), vec3(1.0, 0.92, 0.72), nucleo);
	ALPHA = smoothstep(0.0, 0.85, v) * 0.82;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	mi.position.y = -3.6
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	return mi


func _textura_fumo() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	grad.colors = PackedColorArray([
		Color(1, 1, 1, 0.85),
		Color(1, 1, 1, 0.55),
		Color(1, 1, 1, 0.14),
		Color(1, 1, 1, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	return tex


func _particulas_poeira() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Poeira"
	p.emitting = false
	p.amount = 90
	p.lifetime = 3.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 6.0
	p.emission_ring_inner_radius = 3.0
	p.emission_ring_height = 0.4
	p.direction = Vector3(1, 0.25, 0)
	p.spread = 180.0
	p.flatness = 0.85
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 11.0
	p.damping_min = 2.5
	p.damping_max = 4.0
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = 2.8
	p.scale_amount_max = 5.2
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.45))
	curva.add_point(Vector2(1, 1.8))
	p.scale_amount_curve = curva
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 1.4)
	p.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_color = Acabamento.poeira.lightened(0.08)
	m.albedo_color.a = 0.42
	m.albedo_texture = _textura_fumo()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = m
	var cor := Gradient.new()
	cor.set_color(0, Color(1, 1, 1, 0.85))
	cor.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = cor
	return p


func _particulas_vapor() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Vapor"
	p.emitting = false
	p.amount = 26
	p.lifetime = 5.2
	p.direction = Vector3(0.18, 1, 0.05)
	p.spread = 14.0
	p.initial_velocity_min = 1.3
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0.28, 0.14, 0)
	p.scale_amount_min = 1.6
	p.scale_amount_max = 2.6
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.45))
	curva.add_point(Vector2(1, 2.8))
	p.scale_amount_curve = curva
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 1.5)
	p.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.85, 0.82, 0.36)
	m.albedo_texture = _textura_fumo()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = m
	var cor := Gradient.new()
	cor.set_color(0, Color(1, 1, 1, 0.75))
	cor.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = cor
	return p


func _novo_drone(k: int) -> void:
	var raiz := Node3D.new()
	raiz.name = "DroneBase%d" % k
	_resto.add_child(raiz)
	var modelo := DronePadrao.montar(raiz, DronePadrao.SOLDA, 1.0)  # (a frente do modelo é o -Z, como a do nó)
	var feixe := MeshInstance3D.new()
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.010
	tubo.bottom_radius = 0.022
	tubo.height = 1.0
	tubo.radial_segments = 8
	tubo.cap_top = false
	tubo.cap_bottom = false
	feixe.mesh = tubo
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.82, 0.55, 0.85)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	feixe.material_override = m
	feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	feixe.visible = false
	_resto.add_child(feixe)
	drones.append({"raiz": raiz, "modelo": modelo, "feixe": feixe, "mat": m, "k": k, "m": "", "mt": 0.0,
			"alvo_m": Vector3.ZERO, "bico_m": Vector3.INF, "faisca_t": 0.0, "novo": true})


## As três aranhas de obra: cada uma com a sua jazida (das três mais perto) e o caminho dela até a tremonha, já na
## lida, em pontos diferentes do caminho.
func _extratores() -> void:
	var trem: Vector3 = (predios["refinaria"]["no"].find_child("Tremonha", true, false) as Node3D).global_position
	var perto: Array = base.jazidas.duplicate()
	perto.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector3).distance_squared_to(global_position) < (b["pos"] as Vector3).distance_squared_to(global_position))
	for k in mini(3, perto.size()):
		var j: Vector3 = perto[k]["pos"]
		var no: Node3D = EXTRATOR.instantiate()
		no.name = "AranhaObra%d" % k
		_resto.add_child(no)
		Andador.vestir(no, Transform3D.IDENTITY, true)
		var coxas: Array[Node3D] = []
		var canelas: Array[Node3D] = []
		var l1: Array[float] = []
		var l2: Array[float] = []
		for i in AranhaGuarda.PATAS.size():
			var coxa := no.find_child("Ar_Coxa_%d" % i, true, false) as Node3D
			var canela := no.find_child("Ar_Canela_%d" % i, true, false) as Node3D
			var pe := canela.find_child("Ar_Pe_%d" % i, true, false) as Node3D
			coxas.append(coxa)
			canelas.append(canela)
			l1.append(coxa.position.distance_to(canela.position))
			l2.append(pe.position.length())
		var para := Vector3(j.x - trem.x, 0, j.z - trem.z).normalized()
		var e := {"no": no, "coxas": coxas, "canelas": canelas, "l1": l1, "l2": l2,
				"carga": no.find_child("Carga", true, false), "broca": no.find_child("Broca", true, false), "jazida": j,
				"ida": _caminho(trem + para * TREMONHA_LONGE, j - para * 2.4), "fase": "ida", "i": 1, "t": 0.0,
				"passo": randf() * TAU, "k": k}
		_por_na_lida(e, 0.12 + k * 0.37)
		extratores.append(e)


## Põe a aranha num ponto da lida: `s` de 0 a 0,5 indo (da tremonha à jazida), de 0,5 a 1 voltando.
func _por_na_lida(e: Dictionary, s: float) -> void:
	var ida: PackedVector3Array = e["ida"]
	var total := 0.0
	for i in range(1, ida.size()):
		total += ida[i - 1].distance_to(ida[i])
	var indo := s < 0.5
	var quer := (s * 2.0 if indo else 2.0 - s * 2.0) * total
	var p := ida[0]
	var seg := 1
	var soma := 0.0
	for i in range(1, ida.size()):
		var l := ida[i - 1].distance_to(ida[i])
		if soma + l >= quer or i == ida.size() - 1:
			p = ida[i - 1].lerp(ida[i], clampf((quer - soma) / maxf(l, 0.01), 0.0, 1.0))
			seg = i
			break
		soma += l
	e["fase"] = "ida" if indo else "volta"
	e["i"] = seg if indo else seg - 1
	var no: Node3D = e["no"]
	no.global_position = Vector3(p.x, base.altura(p.x, p.z) + ALTO_EXTRATOR, p.z)
	var vai := ida[int(e["i"])] - p
	if Vector2(vai.x, vai.z).length() > 0.1:
		no.rotation.y = atan2(-vai.x, -vai.z)


## O caminho da tremonha até a jazida, contornando a nave e os prédios por fora (um ponto no meio, empurrado para fora
## de tudo que fica a menos de 10 m da reta).
func _caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array([de])
	var obst: Array = [[global_position, 11.0]]
	for nome: String in ORDEM:
		var piso: Vector2 = PISO[nome]
		obst.append([global_position + (ONDE[nome][0] as Vector3), maxf(piso.x, piso.y) + 3.0])
	var a := de
	for _volta in 3:
		var pior := -1
		var pior_d := 0.0
		for i in obst.size():
			var c: Vector3 = obst[i][0]
			var r: float = obst[i][1]
			var q := Geometry3D.get_closest_point_to_segment(c, a, ate)
			var d := Vector2(q.x - c.x, q.z - c.z).length()
			if d < r and (r - d) > pior_d and q.distance_to(a) > 1.0 and q.distance_to(ate) > 1.0:
				pior = i
				pior_d = r - d
		if pior < 0:
			break
		var c: Vector3 = obst[pior][0]
		var r: float = obst[pior][1]
		var q := Geometry3D.get_closest_point_to_segment(c, a, ate)
		var fora := Vector3(q.x - c.x, 0, q.z - c.z)
		if fora.length() < 0.1:
			fora = Vector3((ate - a).z, 0, -(ate - a).x)
		var desvio := c + fora.normalized() * (r + 1.5)
		pts.append(desvio)
		a = desvio
	pts.append(ate)
	return pts


## O chão: o queimado do pouso embaixo da nave, o batido em volta dela e dos prédios e as trilhas das aranhas (as
## manchas largas e as pegadas), na mesma marca dos rastros dos insetos (`Rastros`). A base chegou há tempo: já está
## tudo pisado.
func _chao() -> void:
	var sh := Shader.new()
	sh.code = Rastros.SHADER
	var malha := PlaneMesh.new()
	malha.size = Vector2.ONE
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var q: Array = [_marca(global_position, Vector2(16.0, 16.0), 0.0, 0.7, 1.0)]
	for k in 6:
		var a := rng.randf() * TAU
		q.append(_marca(global_position + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, 8.0), Vector2.ONE * rng.randf_range(5.0, 8.0),
				a, rng.randf_range(0.35, 0.6), 1.0))
	_mm(q, malha, _mat_chao(sh, Color(0.025, 0.018, 0.014)), "Queimado")
	var p: Array = []
	for k in 26:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 24.0
		p.append(_marca(global_position + Vector3(cos(a), 0, sin(a)) * d, Vector2(rng.randf_range(6.0, 11.0), rng.randf_range(5.0, 9.0)),
				rng.randf() * TAU, rng.randf_range(0.14, 0.26), 1.0))
	for nome: String in ORDEM:
		var piso: Vector2 = PISO[nome]
		p.append(_marca(global_position + (ONDE[nome][0] as Vector3), piso * 3.0, 0.0, 0.3, 1.0))
	var berco := vaga().origin
	p.append(_marca(berco, Vector2(6.0, 9.0), 0.0, 0.3, 1.0))
	p += _trilha(PackedVector3Array([berco + Vector3(0, 0, 3.0), berco + Vector3(0, 0, 14.0)]), rng)
	_mm(p, malha, _mat_chao(sh, Rastros.COR), "Pisado")
	var t: Array = []
	for e: Dictionary in extratores:
		t += _trilha(e["ida"], rng)
	_mm(t, malha, _mat_chao(sh, Rastros.COR), "Trilhas")


## O chão batido pintado nas camadas do Terrain3D (relatório §247): o pátio em volta da nave e dos prédios e as
## trilhas das aranhas e do berço trocam a camada do bioma pela pisada ([pátio, trilha]: 0 plano, 1 mancha,
## 2 cascalho), e a cor do chão escurece um pouco na trilha. As manchas e as pegadas de `_chao` ficam por cima. Só onde
## o bioma tem o chão em alta; a rocha das encostas fica.
const PISADO := {"deserto": [1, 2], "gelo": [2, 2], "floresta": [0, 0], "alagado": [2, 1]}
const PATIO_RAIO := 30.0  # m em volta da nave: até onde o pátio vai
const TRILHA_LARGA := Vector2(1.1, 2.6)  # m do meio da trilha: inteira até o primeiro, some no segundo


func _pintar_chao() -> void:
	var m := TerrenoTeste.mundo()
	if TerrenoTeste.terreno == null or m == null or not PISADO.has(m.bioma) or not TerrenoTeste.chao_alto(m.bioma):
		return
	var dados: Object = TerrenoTeste.terreno.get("data")
	if dados == null:
		return
	var camadas: Array = PISADO[m.bioma]
	var ruido := FastNoiseLite.new()
	ruido.seed = 977
	ruido.frequency = 0.09
	var segs: Array[PackedVector3Array] = []
	for e: Dictionary in extratores:
		segs.append(e["ida"])
	var berco := vaga().origin
	segs.append(PackedVector3Array([berco + Vector3(0, 0, 2.0), berco + Vector3(0, 0, 16.0)]))
	var c0 := global_position
	var feitos := 0
	var r := int(maxf(PATIO_RAIO, 62.0))
	for iz in range(-r, r + 1):
		for ix in range(-r, r + 1):
			var p := Vector3(roundf(c0.x) + ix, 0, roundf(c0.z) + iz)
			var wp := smoothstep(PATIO_RAIO, PATIO_RAIO - 12.0, Vector2(p.x - c0.x, p.z - c0.z).length())
			for nome: String in ORDEM:
				var q := c0 + (ONDE[nome][0] as Vector3)
				var raio := maxf((PISO[nome] as Vector2).x, (PISO[nome] as Vector2).y) + 4.0
				wp = maxf(wp, smoothstep(raio + 5.0, raio, Vector2(p.x - q.x, p.z - q.z).length()))
			var rr := ruido.get_noise_2d(p.x, p.z) * 0.5 + 0.5
			wp = clampf(wp * (0.45 + 0.9 * rr) - 0.1, 0.0, 1.0)
			var wt := 0.0
			for pts in segs:
				for i in range(pts.size() - 1):
					var q := Geometry3D.get_closest_point_to_segment(p, Vector3(pts[i].x, 0, pts[i].z), Vector3(pts[i + 1].x, 0, pts[i + 1].z))
					wt = maxf(wt, smoothstep(TRILHA_LARGA.y, TRILHA_LARGA.x, q.distance_to(p)))
			wt = clampf(wt * (0.8 + 0.4 * rr), 0.0, 1.0)
			if wp < 0.04 and wt < 0.04:
				continue
			var camada: int = camadas[1] if wt >= wp else camadas[0]
			var w := maxf(wp, wt)
			p.y = base.altura(p.x, p.z)
			var velha: int = dados.call("get_control_base_id", p)
			if velha == 3:  # a rocha
				continue
			if velha == camada:
				dados.call("set_control_blend", p, minf(float(dados.call("get_control_blend", p)), 1.0 - w))
			elif w >= 0.5:
				dados.call("set_control_overlay_id", p, velha)
				dados.call("set_control_base_id", p, camada)
				dados.call("set_control_blend", p, 1.0 - w)
			else:
				dados.call("set_control_overlay_id", p, camada)
				dados.call("set_control_blend", p, w)
			# a cor: o batido mais escuro e mais apagado, a trilha mais que o pátio
			var cor: Color = dados.call("get_color", p)
			var esc := maxf(0.16 * wp, 0.36 * wt)
			var cinza := cor.get_luminance()
			var nova := Color(cor.r, cor.g, cor.b).lerp(Color(cinza, cinza, cinza), esc * 0.6).darkened(esc)
			nova.a = cor.a
			dados.call("set_color", p, nova)
			feitos += 1
	dados.call("update_maps", 1, true, false)  # o controle
	dados.call("update_maps", 2, true, false)  # a cor
	print("BASE: chão batido pintado em %d pontos (%s)" % [feitos, m.bioma])


func _mat_chao(sh: Shader, cor: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("some", Rastros.SOME * 1.6)
	return m


## Uma marca no chão: [Transform3D, força, macia].
func _marca(p: Vector3, tam: Vector2, ang: float, forca: float, mole: float) -> Array:
	var y := base.altura(p.x, p.z) + 0.04
	return [Transform3D(Basis(Vector3.UP, ang).scaled(Vector3(tam.x, 1.0, tam.y)), Vector3(p.x, y, p.z)), forca, mole]


## As marcas de uma trilha pela linha `pts`: a mancha larga a cada 1,8 m e as pegadas das seis patas.
func _trilha(pts: PackedVector3Array, rng: RandomNumberGenerator) -> Array:
	var r: Array = []
	var lado_pe := 0.66 * ARANHA_K
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var reta := Vector3(b.x - a.x, 0, b.z - a.z)
		var l := reta.length()
		if l < 0.5:
			continue
		var dir := reta / l
		var lado := Vector3(-dir.z, 0, dir.x)
		var ang := atan2(dir.x, dir.z)
		var n := int(l / 0.9)
		for k in n:
			var c := a + reta * ((k + 0.5) / n)
			if k % 2 == 0:
				r.append(_marca(c + lado * rng.randf_range(-0.3, 0.3), Vector2(3.6, 3.4), ang, rng.randf_range(0.22, 0.32), 1.0))
			for s in [-1.0, 1.0]:
				var pe: Vector3 = c + lado * s * lado_pe + dir * (0.3 if (k % 2 == 0) == (s > 0) else -0.3)
				r.append(_marca(pe, Vector2(0.26, 0.3), ang, rng.randf_range(0.55, 0.8), 0.0))
	return r


func _mm(xf: Array, malha: Mesh, mat: ShaderMaterial, nome: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i][0])
		mm.set_instance_custom_data(i, Color(float(xf[i][1]), float(xf[i][2]), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_resto.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY


## Placas hexagonais de piso sinterizado no pátio da nave/berço e dutos blindados ligando os prédios.
func _patio_e_dutos() -> void:
	# 1) Placas hexagonais de piso impresso (MultiMesh único)
	var disco := CylinderMesh.new()
	disco.top_radius = 1.05
	disco.bottom_radius = 1.12
	disco.height = 0.09
	disco.radial_segments = 6
	var centros: Array[Vector3] = []
	var nave_p := global_position
	var fab_p := global_position + (ONDE["fabrica"][0] as Vector3)
	var ref_p := global_position + (ONDE["refinaria"][0] as Vector3)
	var han_p := global_position + (ONDE["hangar"][0] as Vector3)
	var berco_p := vaga().origin
	# Passarela da rampa da nave (+Z) em direção ao berço da fábrica, hangar e refinaria
	for p_base in [nave_p + Vector3(0, 0, 10.5), nave_p + Vector3(-5.0, 0, 11.5),
			nave_p + Vector3(-10.0, 0, 12.2), nave_p + Vector3(-16.5, 0, 14.0), berco_p + Vector3(0, 0, 5.2),
			nave_p + Vector3(4.0, 0, -10.5), ref_p + Vector3(-5.5, 0, -2.5),
			han_p + Vector3(0, 0, 5.0)]:
		for dx in [-1.8, 0.0, 1.8]:
			for dz in [-1.5, 0.0, 1.5]:
				centros.append(p_base + Vector3(dx, 0, dz + (0.75 if absf(dx) > 0.1 else 0.0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = disco
	mm.instance_count = centros.size()
	for i in centros.size():
		var c := centros[i]
		c.y = base.altura(c.x, c.z) + 0.02
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 6.0), c))
	var patio := MultiMeshInstance3D.new()
	patio.name = "Patio"
	patio.multimesh = mm
	patio.material_override = Acabamento.chapa(Color(0.28, 0.27, 0.26), 0.2, 0.88, 0.0, 0.0, 0.9)
	patio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_resto.add_child(patio)

	# 2) Dutos blindados assentados no terreno ligando Refinaria -> Nave -> Fábrica
	var rotas := [
		[ref_p + Vector3(-3.0, 0, 3.0), nave_p + Vector3(3.0, 0, -4.0), nave_p + Vector3(-2.0, 0, -4.5),
				fab_p + Vector3(2.0, 0, -2.5)],
		[ref_p + Vector3(-1.5, 0, 3.5), nave_p + Vector3(4.2, 0, -2.8)],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rota: Array in rotas:
		for i in range(rota.size() - 1):
			_duto(st, rota[i] as Vector3, rota[i + 1] as Vector3, 0.14)
	var dutos := MeshInstance3D.new()
	dutos.name = "Dutos"
	dutos.mesh = st.commit()
	dutos.material_override = Acabamento.chapa(Color(0.20, 0.21, 0.23), 0.55, 0.50, 0.0, 0.0, 0.9)
	dutos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_resto.add_child(dutos)


## As coisas da base viva (relatório §247): [tipo, onde, giro (graus), altura a mais]. `onde` é do meio de um prédio
## ("nave", "tremonha" ou um de `ONDE`), girado com ele. Os tipos são os nós de assets/base/vida.glb.
const COISAS := [
	# a refinaria: o monte de minério atrás da tremonha, os lingotes que saem dela, os tambores
	["Monte", "tremonha", Vector3(-1.2, 0, -5.2), 0.0, 0.0],
	["Pilha", "refinaria", Vector3(5.6, 0, 2.2), 15.0, 0.0],
	["Pilha", "refinaria", Vector3(6.0, 0, 4.0), -8.0, 0.0],
	["Pilha", "refinaria", Vector3(7.7, 0, 3.0), 80.0, 0.0],
	["Tambor", "refinaria", Vector3(5.2, 0, -3.6), 0.0, 0.0],
	["Tambor", "refinaria", Vector3(5.9, 0, -4.2), 40.0, 0.0],
	["Tambor", "refinaria", Vector3(5.4, 0, -4.9), 70.0, 0.0],
	["Tambor", "refinaria", Vector3(6.4, 0, -3.3), 10.0, 0.0],
	# o hangar: as caixas que chegam, empilhadas, e o tanque
	["Caixa", "hangar", Vector3(-7.0, 0, 1.5), 90.0, 0.0],
	["Caixa", "hangar", Vector3(-7.0, 0, 3.4), 92.0, 0.0],
	["Caixa", "hangar", Vector3(-7.0, 0, 2.4), 86.0, 1.2],
	["CaixaL", "hangar", Vector3(-8.2, 0, -4.0), 0.0, 0.0],
	["Tanque", "hangar", Vector3(-9.0, 0, 6.5), 90.0, 0.0],
	["Tambor", "hangar", Vector3(6.6, 0, 3.2), 0.0, 0.0],
	["Tambor", "hangar", Vector3(7.3, 0, 3.9), 30.0, 0.0],
	# a fábrica: as estantes de peças do lado da nave; atrás dela (a trilha da aranha passa pela frente), as bobinas, as
	# chapas e as caixas
	["Estante", "fabrica", Vector3(-9.0, 0, 1.0), 90.0, 0.0],
	["Estante", "fabrica", Vector3(-9.0, 0, -2.0), 90.0, 0.0],
	["Bobina", "fabrica", Vector3(-2.5, 0, 10.8), 20.0, 0.0],
	["Bobina", "fabrica", Vector3(-4.0, 0, 10.2), -10.0, 0.0],
	["CaixaL", "fabrica", Vector3(6.0, 0, 10.0), 0.0, 0.0],
	["Caixa", "fabrica", Vector3(3.0, 0, 10.5), 0.0, 0.0],
	["Pilha", "fabrica", Vector3(0.5, 0, 10.3), 90.0, 0.0],
	# a nave: os tanques ao pé, as caixas descarregadas perto da rampa
	["Tanque", "nave", Vector3(-8.5, 0, -7.0), 35.0, 0.0],
	["Caixa", "nave", Vector3(7.2, 0, 7.8), 10.0, 0.0],
	["Caixa", "nave", Vector3(8.6, 0, 9.4), -20.0, 0.0],
	["CaixaL", "nave", Vector3(-7.4, 0, 6.2), 75.0, 0.0],
	["Tambor", "nave", Vector3(6.4, 0, 9.4), 0.0, 0.0],
	# os postes da passarela (a cabeça vira para o -Z do poste)
	["Poste", "nave", Vector3(2.6, 0, 13.2), 180.0, 0.0],
	["Poste", "nave", Vector3(-7.0, 0, 14.6), 160.0, 0.0],
	["Poste", "nave", Vector3(-14.0, 0, 16.6), 180.0, 0.0],
	["Poste", "nave", Vector3(7.0, 0, -13.0), 0.0, 0.0],
	["Poste", "hangar", Vector3(-4.0, 0, 8.4), 90.0, 0.0],
	["Poste", "refinaria", Vector3(-8.5, 0, 1.0), -90.0, 0.0],
	["Poste", "fabrica", Vector3(5.6, 0, 9.0), 90.0, 0.0],
]
## As caixas de colisão das coisas maiores (a sonda esbarra): meia largura em x, altura, meia largura em z.
const SOLIDAS := {"Caixa": Vector3(0.9, 1.2, 0.6), "CaixaL": Vector3(1.3, 1.0, 0.5), "Tanque": Vector3(1.7, 1.85, 0.8),
		"Estante": Vector3(1.2, 2.2, 0.4), "Pilha": Vector3(0.75, 0.8, 0.55), "Monte": Vector3(2.3, 1.4, 2.3)}
const BALIZA_PASSO := 6.5  # m entre as balizas de uma trilha (alternando os lados)
const BALIZA_LADO := 2.3  # m do meio da trilha
const PISCA := preload("res://scripts/jogo/baliza.gdshader")

var _postes: Array[SpotLight3D] = []
var _vida_nos: Array[Node3D] = []  # o que a base viva acrescentou (o bot de custo esconde, para comparar)
var _vida_ligada := true


## Mostra ou esconde o que a base viva acrescentou (as coisas, as balizas, os postes, a esteira, os drones de carga,
## a poeira); o chão pintado fica. Para o bot medir o custo (`--custo-base`).
func mostrar_vida(sim: bool) -> void:
	_vida_ligada = sim
	for n in _vida_nos:
		if is_instance_valid(n):
			n.visible = sim


func _coisas() -> void:
	var cena: Node3D = VIDA.instantiate()
	var malhas := {}
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var m := mi.mesh.duplicate() as Mesh
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s)
			var nome: String = mat.resource_name if mat != null else m.surface_get_name(s)
			m.surface_set_material(s, Andador._material(nome, false, true))
		malhas[String(mi.name)] = m
	cena.free()
	var trem: Node3D = predios["refinaria"]["no"].find_child("Tremonha", true, false)
	var por_tipo := {}
	var solido := StaticBody3D.new()
	solido.name = "Coisas"
	solido.collision_layer = 1
	solido.collision_mask = 0
	_resto.add_child(solido)
	for c: Array in COISAS:
		var de: String = c[1]
		var centro := global_position
		var giro := 0.0
		if de == "tremonha":
			centro = trem.global_position
			giro = (predios["refinaria"]["no"] as Node3D).global_rotation.y
		elif ONDE.has(de):
			centro = global_position + (ONDE[de][0] as Vector3)
			giro = deg_to_rad(float(ONDE[de][1]))
		var p: Vector3 = centro + (c[2] as Vector3).rotated(Vector3.UP, giro)
		var ang := giro + deg_to_rad(float(c[3]))
		var y := base.altura(p.x, p.z)
		var tipo: String = c[0]
		if float(c[4]) <= 0.0:  # no chão: o canto mais baixo, para não flutuar na encosta
			var meia: Vector3 = SOLIDAS.get(tipo, Vector3(0.4, 0, 0.4))
			for k in 4:
				var q := p + Vector3(meia.x * (1 if k & 1 else -1), 0, meia.z * (1 if k & 2 else -1)).rotated(Vector3.UP, ang)
				y = minf(y, base.altura(q.x, q.z))
		var xf := Transform3D(Basis(Vector3.UP, ang), Vector3(p.x, y + float(c[4]), p.z))
		if tipo == "Pilha" and de == "refinaria" and not _pega.is_finite():
			_pega = xf.origin + Vector3(0, 0.8, 0)
		if tipo == "Caixa" and de in ["hangar", "fabrica"]:
			var topo := xf.origin + Vector3(0, 1.2, 0)
			if not _solta.has(de) or topo.y > (_solta[de] as Vector3).y:
				_solta[de] = topo
		if not por_tipo.has(tipo):
			por_tipo[tipo] = []
		por_tipo[tipo].append(xf)
		if SOLIDAS.has(tipo):
			var meia: Vector3 = SOLIDAS[tipo]
			for e: Dictionary in extratores:  # (o bot avisa: a aranha passaria por dentro)
				var ida: PackedVector3Array = e["ida"]
				for i in range(ida.size() - 1):
					var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(ida[i].x, 0, ida[i].z), Vector3(ida[i + 1].x, 0, ida[i + 1].z))
					if q.distance_to(Vector3(p.x, 0, p.z)) < maxf(meia.x, meia.z) + 1.6:
						print("BASE: %s de %s em cima da trilha da aranha %d" % [tipo, de, int(e["k"])])
			var forma := CollisionShape3D.new()
			var caixa := BoxShape3D.new()
			caixa.size = Vector3(meia.x * 2.0, meia.y, meia.z * 2.0)
			forma.shape = caixa
			solido.add_child(forma)
			forma.global_transform = xf * Transform3D(Basis(), Vector3(0, meia.y * 0.5, 0))
		if tipo == "Poste":
			var luz := SpotLight3D.new()
			luz.light_color = Color(1.0, 0.78, 0.55)
			luz.light_energy = 0.0
			luz.spot_range = 9.0
			luz.spot_angle = 52.0
			luz.spot_attenuation = 0.8
			luz.shadow_enabled = false
			_resto.add_child(luz)
			luz.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).rotated(Vector3.UP, ang), xf * Vector3(0, 3.3, -0.8))
			_postes.append(luz)
	for tipo: String in por_tipo:
		_mm_coisa(malhas[tipo], por_tipo[tipo], [], tipo)
	# as balizas das trilhas: piscam em fila, da jazida para a tremonha (o caminho do minério)
	var bal: Array = []
	var fases: Array = []
	for e: Dictionary in extratores:
		var pts: PackedVector3Array = e["ida"]
		var total := 0.0
		for i in range(pts.size() - 1):
			total += Vector2(pts[i + 1].x - pts[i].x, pts[i + 1].z - pts[i].z).length()
		var andado := 0.0
		var proxima := 5.0
		var lado := 1.0
		for i in range(pts.size() - 1):
			var a := pts[i]
			var b := pts[i + 1]
			var reta := Vector3(b.x - a.x, 0, b.z - a.z)
			var l := reta.length()
			if l < 0.1:
				continue
			var dir := reta / l
			while proxima <= andado + l:
				if proxima > total - 6.0:
					break
				var c := a + dir * (proxima - andado) + Vector3(-dir.z, 0, dir.x) * BALIZA_LADO * lado
				c.y = base.altura(c.x, c.z)
				bal.append(Transform3D(Basis(Vector3.UP, randf() * TAU), c))
				fases.append((total - proxima) * 0.045)
				proxima += BALIZA_PASSO
				lado = -lado
			andado += l
	if not bal.is_empty():
		var m := (malhas["Baliza"] as Mesh).duplicate() as Mesh
		var pisca := ShaderMaterial.new()
		pisca.shader = PISCA
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s)
			if mat == Andador._material("luz_azul", false, true):
				m.surface_set_material(s, pisca)
		_mm_coisa(m, bal, fases, "Balizas")
	print("BASE: %d coisas, %d balizas, %d postes" % [COISAS.size(), bal.size(), _postes.size()])


func _mm_coisa(malha: Mesh, xfs: Array, fases: Array, nome: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not fases.is_empty()
	mm.mesh = malha
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if not fases.is_empty():
			mm.set_instance_custom_data(i, Color(float(fases[i]), 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_resto.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	_vida_nos.append(mi)


func _duto(st: SurfaceTool, a: Vector3, b: Vector3, raio: float) -> void:
	var comp := Vector2(b.x - a.x, b.z - a.z).length()
	var n := maxi(4, ceili(comp / 1.5))
	var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var lado := Vector3(-dir.z, 0, dir.x)
	var ant: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		p.y = base.altura(p.x, p.z) + raio * 0.72
		var anel: Array[Vector3] = [
			p + lado * raio,
			p + lado * (raio * 0.6) + Vector3(0, raio * 0.85, 0),
			p - lado * (raio * 0.6) + Vector3(0, raio * 0.85, 0),
			p - lado * raio,
		]
		if i > 0:
			for k in 3:
				var q0 := ant[k]
				var q1 := ant[k + 1]
				var q2 := anel[k + 1]
				var q3 := anel[k]
				var nm := ((q1 - q0).cross(q2 - q0)).normalized()
				for q in [q0, q1, q2, q0, q2, q3]:
					st.set_normal(nm)
					st.add_vertex(q)
		ant = anel


# ---------------------------------------------------------------- o tempo

func _aplicar(t: float, delta: float) -> void:
	var chegando := chegada >= 0.0
	_resto.visible = not chegando
	_aplicar_nave(chegada if chegando else 1000.0)
	_farol.light_energy = 2.4 if fmod(_t_proprio, 1.6) < 0.2 and (not chegando or chegada > MASTRO.y) else 0.0
	if chegando:
		if _ultima_chegada >= 0.0 and _ultima_chegada < DESCE.y and chegada >= DESCE.y and chegada < DESCE.y + 1.0:
			Som.toque3d(self, "pouso_pesado", global_position, 4.0, 30.0, 260.0)
		_ultima_chegada = chegada
		return
	_cresce_t -= delta
	if _cresce_t <= 0.0:
		_cresce_t = 0.5
		_crescer(t)
	var noite := float(escuro.call()) if escuro.is_valid() else 0.0
	for luz in _postes:
		luz.light_energy = 2.6 * noite
		luz.visible = noite > 0.01 and _vida_ligada
	var obra := em_obra(t)
	var prox := proximo()
	for nome: String in ORDEM:
		_aplicar_predio(nome, t, prox)
	var h_obra := _aplicar_corpo_obra(delta)
	_aplicar_drones(t, obra, delta, h_obra)
	for e: Dictionary in extratores:
		_passo_extrator(e, delta)
	_passo_cargas(delta)
	_passo_esteira()


func _aplicar_corpo_obra(delta: float) -> float:
	if _corpo_obra == null:
		return 1.5
	var ativo := fazendo_corpo or corpo_bot
	_corpo_obra.visible = ativo
	if not ativo:
		_corpo_t = 0.0
		return 1.5
	_corpo_obra.global_transform = vaga()
	var h := 1.4  # (a sonda do refino vai a 2,45 m no teto da torre, relatório §304; a RECON-02, a 3,5)
	if not corpo_bot:
		_corpo_t += delta
		var frac := clampf(_corpo_t / 18.0, 0.05, 1.0)
		h = lerpf(0.12, 2.65, frac)
	for mi: MeshInstance3D in _corpo_malhas:
		mi.set_instance_shader_parameter("sobe", h)
	return h


## A nave no instante `t` da chegada (depois dela: pousada e aberta).
func _aplicar_nave(t: float) -> void:
	if t == _nave_t:
		return
	_nave_t = t
	var s := clampf((t - DESCE.x) / (DESCE.y - DESCE.x), 0.0, 1.0)
	var y := ALTO_DESCIDA * pow(1.0 - s, 2.2)
	nave.position.y = y
	nave.visible = t >= DESCE.x - 0.5
	var empuxo := 0.0
	if t >= DESCE.x and t < DESCE.y + 0.6:
		empuxo = clampf(0.45 + 0.55 * s, 0.0, 1.0) * (1.0 - smoothstep(DESCE.y, DESCE.y + 0.6, t))
	for k in _jatos.size():
		var j := _jatos[k]
		j.visible = empuxo > 0.02
		var tremor := 1.0 + 0.12 * sin(t * 37.0 + k * 1.7)
		j.scale = Vector3(1.0, maxf(0.05, empuxo * tremor), 1.0)
		j.position.y = -3.5 * j.scale.y
	_poeira.emitting = empuxo > 0.05 and y < 22.0
	_poeira.global_position = global_position
	var abre := smoothstep(ABRE.x, ABRE.y, t)
	for p in petalas:
		var fora := Vector3(p.position.x, 0, p.position.z).normalized()
		p.basis = Basis(fora.cross(Vector3.UP).normalized(), PETALA_FECHADA * (1.0 - abre))
	mastro.position.y = _mastro_y - MASTRO_FUNDO * (1.0 - smoothstep(MASTRO.x, MASTRO.y, t))
	var desce := smoothstep(RAMPA.x, RAMPA.y, t)
	var fora_r := Vector3(rampa.position.x, 0, rampa.position.z).normalized()
	rampa.basis = Basis(fora_r.cross(Vector3.UP).normalized(), RAMPA_FECHADA * (1.0 - desce))
	_luz_porta.light_energy = 1.6 if t > RAMPA.x else 0.0


func _aplicar_predio(nome: String, t: float, prox: String) -> void:
	var d: Dictionary = predios[nome]
	var f := fracao(nome, t)
	var antes := float(d["f"])
	var v := vestido(nome, t)
	(d["estacas"] as Node3D).visible = nome == prox
	if absf(f - antes) <= 1e-5 and absf(v - float(d["v"])) <= 1e-5:
		return
	d["f"] = f
	d["v"] = v
	for c: Array in d["cascas"]:
		var mi: MeshInstance3D = c[0]
		var sub := clampf((f - float(c[2])) / (float(c[3]) - float(c[2])), 0.0, 1.0)
		mi.visible = sub > 0.0
		var topo: float = c[1]
		mi.set_instance_shader_parameter("nivel", 1000.0 if sub >= 1.0 else lerpf(0.02, topo, sub))
		mi.set_instance_shader_parameter("fresco", 1.0 if (sub > 0.0 and sub < 1.0) else 0.0)
		# o esqueleto sobe depois da impressão, com a beira quente da solda (o `sobe` da chapa da máquina)
		var ve: MeshInstance3D = c[8]
		if ve:
			var sv := clampf((v - float(c[2])) / (float(c[3]) - float(c[2])), 0.0, 1.0)
			ve.visible = sv > 0.0
			ve.set_instance_shader_parameter("sobe", 100.0 if sv >= 1.0 else lerpf(float(c[10]), float(c[9]), sv))
	(d["pecas"] as Node3D).visible = f >= 1.0
	for o: Node3D in d["outros"]:
		o.visible = f >= 1.0 or o.name != "Berco"
	(d["corpo"] as StaticBody3D).collision_layer = 1 if f >= 0.25 else 0
	if d["luz"]:
		(d["luz"] as OmniLight3D).light_energy = 1.4 if f >= 1.0 else 0.0
	if nome == "refinaria":
		_vapor.emitting = f >= 1.0
	if f >= 1.0 and antes >= 0.0 and antes < 1.0:
		Som.toque3d(self, "obra_pronta", (d["no"] as Node3D).global_position, 0.0, 20.0, 160.0)
		obra_pronta.emit(nome)


## A distância do meio de uma casca até a parede dela, na altura `y` e no rumo `a` (rad, no plano do prédio): as
## cascas são hexágonos (as faces viradas para os múltiplos de 60°) que afinam para cima; o vestíbulo é uma caixa.
static func _parede(c: Array, y: float, a: float) -> float:
	var afina: float = c[6]
	if afina < 0.0:
		var m: Vector2 = c[7]
		return minf(m.x / maxf(absf(cos(a)), 0.01), m.y / maxf(absf(sin(a)), 0.01))
	var r: float = float(c[4]) * (1.0 - (1.0 - afina) * clampf(y / maxf(float(c[1]), 0.1), 0.0, 1.0))
	return r * cos(PI / 6.0) / cos(wrapf(a, -PI / 6.0, PI / 6.0))


## O esqueleto em obra agora num prédio: [a casca dele, o nível da solda (m, local)], ou [] sem nenhum.
func _veste_em_obra(nome: String, t: float) -> Array:
	var v := vestido(nome, t)
	for c: Array in predios[nome]["cascas"]:
		if c[8] and v >= float(c[2]) and v < float(c[3]):
			var sub := (v - float(c[2])) / (float(c[3]) - float(c[2]))
			return [c, lerpf(maxf(float(c[10]), 0.3), float(c[9]), sub)]
	return []


## A casca em obra agora num prédio: [a casca, o nível (m, local)], ou [] sem nenhuma.
func _casca_em_obra(nome: String, t: float) -> Array:
	var f := fracao(nome, t)
	for c: Array in predios[nome]["cascas"]:
		if f >= float(c[2]) and f < float(c[3]):
			var sub := (f - float(c[2])) / (float(c[3]) - float(c[2]))
			return [c, lerpf(0.02, float(c[1]), sub)]
	return []


# ---------------------------------------------------------------- os drones

## Os drones da base: imprimindo (rodam no topo da casca em obra), vestindo (rodam na linha do esqueleto, por fora
## dela), no berço (soldando o corpo novo) ou na manutenção (soldam um ponto de um prédio de pé, pousam e vão a outro). O bico da solda (`DronePadrao.ponta`) aponta para o
## ponto; o feixe sai dele.
func _aplicar_drones(t: float, obra: String, delta: float, h_obra := 1.5) -> void:
	var em := _casca_em_obra(obra, t) if obra != "" else []
	var fora := 0.0
	if em.is_empty():
		var ve := vestindo(t)
		if ve != "":
			em = _veste_em_obra(ve, t)
			obra = ve
			fora = VESTE_FORA
	var faisca_em := Vector3.INF
	for d: Dictionary in drones:
		var raiz: Node3D = d["raiz"]
		var k: int = d["k"]
		var alvo: Vector3
		var bico := Vector3.INF
		if not em.is_empty():
			var c: Array = em[0]
			var nivel: float = em[1]
			var no: Node3D = predios[obra]["no"]
			var a := t * 0.32 + k * TAU / DRONES
			var dir := Vector3(cos(a), 0, sin(a))
			var meio: Vector3 = c[5]
			var r := _parede(c, nivel, a) + fora
			bico = no.to_global(meio + dir * r + Vector3(0, nivel, 0))
			alvo = no.to_global(meio + dir * (r + 1.0) + Vector3(0, nivel + 1.2, 0))
			d["m"] = ""
		elif fazendo_corpo or corpo_bot:
			var v := vaga().origin
			var a := t * 0.55 + k * TAU / DRONES
			var dir := Vector3(cos(a), 0, sin(a))
			bico = v + dir * 0.85 + Vector3(0, h_obra, 0)
			alvo = v + dir * 2.35 + Vector3(0, h_obra + 1.15, 0)
			d["m"] = ""
		else:
			var m := _manutencao(d, delta)
			alvo = m[0]
			bico = m[1]
		var p := raiz.global_position
		var falta := alvo - p
		var passo := VOO * delta
		if bool(d["novo"]) or delta <= 0.0:
			raiz.global_position = alvo
			d["novo"] = false
		elif falta.length() > passo:
			raiz.global_position = p + falta.normalized() * passo
		else:
			raiz.global_position = alvo
		var perto := raiz.global_position.distance_to(alvo) < 1.0
		if bico.is_finite() and perto:
			var olha := bico - raiz.global_position
			raiz.rotation.y = lerp_angle(raiz.rotation.y, atan2(-olha.x, -olha.z), minf(1.0, delta * 6.0))
		elif Vector2(falta.x, falta.z).length() > 0.3:
			raiz.rotation.y = lerp_angle(raiz.rotation.y, atan2(-falta.x, -falta.z), minf(1.0, delta * 4.0))
		(d["modelo"] as DronePadrao).girar(delta, 40.0)
		var soldando := bico.is_finite() and perto
		_feixe(d, soldando, bico, t, delta)
		if soldando and not faisca_em.is_finite():
			faisca_em = bico
	_faisca.visible = faisca_em.is_finite()
	if faisca_em.is_finite():
		_faisca.global_position = faisca_em + Vector3(0, 0.4, 0)
		_faisca.light_energy = 1.2 + 0.8 * sin(t * 31.0) * sin(t * 17.0)


## O feixe da solda, do bico ao ponto, com as faíscas e o chiado.
func _feixe(d: Dictionary, soldando: bool, ponto: Vector3, t: float, delta: float) -> void:
	var feixe: MeshInstance3D = d["feixe"]
	feixe.visible = soldando
	if not soldando:
		return
	var modelo: DronePadrao = d["modelo"]
	var raiz: Node3D = d["raiz"]
	var de := modelo.ponta.global_position if modelo.ponta else raiz.global_position + Vector3(0, -0.3, 0)
	var v := ponto - de
	var l := maxf(0.05, v.length())
	var b := Basis.looking_at(v / l, Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.FORWARD)
	b = b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, l, 1.0))
	feixe.global_transform = Transform3D(b, de + v * 0.5)
	(d["mat"] as StandardMaterial3D).albedo_color.a = 0.35 + 0.3 * absf(sin(t * 23.0 + float(d["k"])))
	d["faisca_t"] = float(d["faisca_t"]) - delta
	if float(d["faisca_t"]) <= 0.0:
		d["faisca_t"] = randf_range(0.2, 0.35)
		var onde := ponto + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.15), randf_range(-0.2, 0.2))
		EfeitosTiro.impacto(self, onde, 0.5)
		Som.toque3d(self, "solda", onde, -16.0, 6.0, 40.0)


## A manutenção de um drone: pousado um tempo, voa a um ponto da parede de um prédio de pé (ou da nave), solda um
## tempo e volta a pousar. Devolve [onde ele fica, o ponto da solda (INF sem soldar)].
func _manutencao(d: Dictionary, delta: float) -> Array:
	var k: int = d["k"]
	d["mt"] = float(d["mt"]) - delta
	match String(d["m"]):
		"indo":
			if (d["raiz"] as Node3D).global_position.distance_to(d["alvo_m"]) < 0.8:
				d["m"] = "soldando"
				d["mt"] = randf_range(SOLDA_T.x, SOLDA_T.y)
			return [d["alvo_m"], Vector3.INF]
		"soldando":
			if float(d["mt"]) <= 0.0:
				d["m"] = "pousado"
				d["mt"] = randf_range(POUSO_T.x, POUSO_T.y)
			return [d["alvo_m"], d["bico_m"]]
		"pousado":
			if float(d["mt"]) <= 0.0:
				var q := _ponto_manutencao()
				d["alvo_m"] = q[0]
				d["bico_m"] = q[1]
				d["m"] = "indo"
			return [_descanso(k), Vector3.INF]
	# (o começo: cada um num ponto do ciclo)
	d["m"] = "pousado"
	d["mt"] = randf_range(0.5, POUSO_T.y) * (0.3 + 0.35 * k)
	return [_descanso(k), Vector3.INF]


## Um ponto da manutenção: [onde o drone fica, o ponto da parede], num prédio de pé ou no corpo da nave.
func _ponto_manutencao() -> Array:
	var opcoes: Array = []
	for nome: String in ORDEM:
		if fracao(nome) >= 1.0:
			for c: Array in predios[nome]["cascas"]:
				opcoes.append([predios[nome]["no"], c, VESTE_FORA if c[8] and vestido(nome) >= 1.0 else 0.0])
	opcoes.append([nave, null])
	var o: Array = opcoes[randi() % opcoes.size()]
	var no: Node3D = o[0]
	var a := randf() * TAU
	var dir := Vector3(cos(a), 0, sin(a))
	if o[1] == null:
		# o corpo da nave: o octógono de 4,6 m (as faces nos múltiplos de 45°), de 3,4 a 11 m
		var y := randf_range(4.0, 8.5)
		var r := 4.6 * cos(PI / 8.0) / cos(wrapf(a, -PI / 8.0, PI / 8.0))
		return [no.to_global(dir * (r + 1.0) + Vector3(0, y + 0.6, 0)), no.to_global(dir * r + Vector3(0, y, 0))]
	var c: Array = o[1]
	var topo: float = c[1]
	var y := randf_range(minf(1.5, topo * 0.3), topo * 0.78)
	var meio: Vector3 = c[5]
	var r := _parede(c, y, a) + float(o[2])
	return [no.to_global(meio + dir * (r + 1.0) + Vector3(0, y + 0.6, 0)), no.to_global(meio + dir * r + Vector3(0, y, 0))]


## Onde um drone pousa: nos pousos do hangar pronto, ou em volta do alto da nave.
func _descanso(k: int) -> Vector3:
	if fracao("hangar") >= 1.0:
		var m: Node3D = predios["hangar"]["no"].find_child("Pouso_%d" % (k % 3 + 1), true, false)
		return m.global_position + Vector3(0, 0.35, 0)
	var a := k * TAU / DRONES + 0.6
	return global_position + Vector3(cos(a) * 2.2, 12.6, sin(a) * 2.2)


# ---------------------------------------------------------------- o vai e vem (relatório §247)

## Os drones de carga da base: levam uma caixa de lingotes da pilha da refinaria para as caixas do hangar (sem ele, as
## da fábrica) e da fábrica, uma por vez, e voltam vazios. São o drone padrão maior, com a caixa pendurada nos cabos
## como o `DroneCarga`. Só visual: cada um no relógio próprio, num ciclo de oito trechos.
const CARGA_K := 2.2
const CARGA_ALTO := 12.0  # m acima do mais alto dos dois pontos: passa por cima das pétalas da nave
const CARGA_VOO := 6.0  # m/s
const CARGA_SOBE := 2.6  # s subindo ou descendo
const CARGA_PARA := 2.8  # s pegando ou soltando
const ESTEIRA := [Vector3(-6.0, 2.62, -4.6), Vector3(-1.55, 8.02, -1.2)]  # (no prédio da refinaria) tools/base_blender.py
const ESTEIRA_PEDRAS := 7
const ESTEIRA_PASSO := 0.07  # voltas por segundo

var cargas: Array[Dictionary] = []
var _pega := Vector3.INF  # o topo da pilha de lingotes da refinaria
var _solta := {}  # "hangar"/"fabrica" -> o topo das caixas de lá
var _esteira: MultiMesh
var _despejo: CPUParticles3D


func _vai_e_vem() -> void:
	var cor_poeira := Acabamento.poeira
	var m := TerrenoTeste.mundo()
	if m:
		cor_poeira = m.cor_plano.lightened(0.5)
	for e: Dictionary in extratores:
		e["poeira"] = _nuvem(cor_poeira, 40, 2.2, 1.4, Vector2(0.8, 2.2))
		e["faiscas"] = _faiscas()
	var trem: Node3D = predios["refinaria"]["no"].find_child("Tremonha", true, false)
	_despejo = _nuvem(cor_poeira, 30, 2.4, 1.2, Vector2(1.0, 2.6))
	_despejo.one_shot = true
	_despejo.explosiveness = 0.75
	_despejo.global_position = trem.global_position + Vector3(0, 3.7, 0)
	Som.laco3d(predios["refinaria"]["no"], "maquina_motor_loop", -17.0, 3.0, 32.0)
	# as pedras que sobem pela esteira da tremonha à refinaria
	var pedra := Acabamento.cilindro(0.06, 0.17, 0.3, 5)
	pedra.material = Andador._material("cristal", false, true)
	_esteira = MultiMesh.new()
	_esteira.transform_format = MultiMesh.TRANSFORM_3D
	_esteira.mesh = pedra
	_esteira.instance_count = ESTEIRA_PEDRAS
	var mi := MultiMeshInstance3D.new()
	mi.name = "Esteira"
	mi.multimesh = _esteira
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_resto.add_child(mi)
	_vida_nos.append(mi)
	mi.global_transform = Transform3D.IDENTITY
	_passo_esteira()
	if not _pega.is_finite():
		return
	var cabo_mat := Acabamento.chapa(Color(0.1, 0.1, 0.1), 0.7, 0.4, 0.0, 0.0, 0.0)
	var em_cima := DronePadrao.ENGATE * CARGA_K
	var cabo := 0.22 * CARGA_K
	var caixa := Vector3(0.5, 0.26, 0.34) * CARGA_K
	for k in 2:
		var raiz := Node3D.new()
		raiz.name = "DroneCarga%d" % k
		_resto.add_child(raiz)
		var modelo := DronePadrao.montar(raiz, null, CARGA_K)
		var carga := Node3D.new()
		carga.name = "Carga"
		raiz.add_child(carga)
		var cx: Node3D = DronePadrao.CAIXA.instantiate()
		cx.scale = Vector3.ONE * CARGA_K
		cx.position = Vector3(0, -(em_cima + cabo + caixa.y * 0.5), 0)
		carga.add_child(cx)
		Andador.vestir(cx, Transform3D.IDENTITY, true)
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var a := Vector3(s.x * 0.05, 0.005, s.y * 0.04) * CARGA_K - Vector3(0, em_cima, 0)
			var b := Vector3(s.x * (caixa.x * 0.5 - 0.06 * CARGA_K), -(em_cima + cabo) + 0.03 * CARGA_K, s.y * (caixa.z * 0.5 - 0.06 * CARGA_K))
			var d := b - a
			var l := d.length()
			var fio := MeshInstance3D.new()
			fio.mesh = Acabamento.cilindro(0.012, 0.012, 1.0, 5)
			fio.material_override = cabo_mat
			var bb := Basis.looking_at(d / l, Vector3.FORWARD if absf(d.normalized().y) > 0.98 else Vector3.UP)
			fio.transform = Transform3D(bb * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, l, 1.0)), (a + b) * 0.5)
			carga.add_child(fio)
		var c := {"raiz": raiz, "modelo": modelo, "carga": carga, "quer": "hangar" if k == 0 else "fabrica",
				"vai": "", "i": 2 + 4 * k, "f": 2.0 + k * 1.5, "rumo": 0.0, "alto": em_cima + cabo + caixa.y}
		c["vai"] = _destino(c)
		cargas.append(c)
	_passo_cargas(0.0)


func _destino(c: Dictionary) -> String:
	var quer: String = c["quer"]
	if quer == "hangar" and fracao("hangar") < 1.0:
		quer = "fabrica"
	return quer if _solta.has(quer) else ""


## Os oito trechos do ciclo de um drone de carga: [s de cada um], e os pontos [pega, solta, pega no alto, solta no alto].
func _trechos(c: Dictionary) -> Array:
	var p0 := _pega + Vector3(0, float(c["alto"]), 0)
	var p1: Vector3 = (_solta[c["vai"]] as Vector3) + Vector3(0, float(c["alto"]), 0)
	var y := maxf(p0.y, p1.y) + CARGA_ALTO
	var a0 := Vector3(p0.x, y, p0.z)
	var a1 := Vector3(p1.x, y, p1.z)
	var voo := a0.distance_to(a1) / CARGA_VOO
	return [[CARGA_PARA, CARGA_SOBE, voo, CARGA_SOBE, CARGA_PARA, CARGA_SOBE, voo, CARGA_SOBE], [p0, p1, a0, a1]]


func _passo_cargas(delta: float) -> void:
	for c: Dictionary in cargas:
		var raiz: Node3D = c["raiz"]
		if not _vida_ligada:
			raiz.visible = false
			continue
		if String(c["vai"]) == "":
			c["vai"] = _destino(c)
			raiz.visible = false
			continue
		raiz.visible = true
		var tr := _trechos(c)
		var durs: Array = tr[0]
		c["f"] = float(c["f"]) + delta
		while float(c["f"]) >= float(durs[int(c["i"])]):
			c["f"] = float(c["f"]) - float(durs[int(c["i"])])
			c["i"] = (int(c["i"]) + 1) % 8
			if int(c["i"]) == 0:  # na pilha da refinaria: a próxima viagem vai aonde houver caixas
				c["vai"] = _destino(c)
				if String(c["vai"]) == "":
					return
				tr = _trechos(c)
				durs = tr[0]
		var pts: Array = tr[1]
		var p0: Vector3 = pts[0]
		var p1: Vector3 = pts[1]
		var a0: Vector3 = pts[2]
		var a1: Vector3 = pts[3]
		var i := int(c["i"])
		var u := clampf(float(c["f"]) / maxf(float(durs[i]), 0.01), 0.0, 1.0)
		var s := smoothstep(0.0, 1.0, u)
		var p := p0
		var leva := true
		var voando := 0.0
		match i:
			0:
				leva = u > 0.35  # engata a caixa de cima da pilha
			1:
				p = p0.lerp(a0, s)
			2:
				p = a0.lerp(a1, s)
				voando = sin(PI * u)
			3:
				p = a1.lerp(p1, s)
			4:
				p = p1
				leva = u < 0.6  # solta em cima das caixas
			5:
				p = p1.lerp(a1, s)
				leva = false
			6:
				p = a1.lerp(a0, s)
				leva = false
				voando = sin(PI * u)
			_:
				p = a0.lerp(p0, s)
				leva = false
		var rumo_quer := float(c["rumo"])
		if i == 2:
			rumo_quer = atan2(-(a1.x - a0.x), -(a1.z - a0.z))
		elif i == 6:
			rumo_quer = atan2(-(a0.x - a1.x), -(a0.z - a1.z))
		c["rumo"] = lerp_angle(float(c["rumo"]), rumo_quer, minf(1.0, delta * 2.0)) if delta > 0.0 else rumo_quer
		var balanco := sin(Time.get_ticks_msec() * 0.0013 + float(c["alto"])) * 0.03
		raiz.global_position = p + Vector3(0, sin(Time.get_ticks_msec() * 0.002) * 0.05 * (1.0 - voando), 0)
		raiz.rotation = Vector3(-0.2 * voando, float(c["rumo"]), balanco)
		(c["carga"] as Node3D).visible = leva
		(c["carga"] as Node3D).rotation.x = 0.15 * voando
		(c["modelo"] as DronePadrao).girar(delta, 40.0)


## As pedras andando na esteira da tremonha até o alto da refinaria.
func _passo_esteira() -> void:
	if _esteira == null:
		return
	var ref: Node3D = predios["refinaria"]["no"]
	var xf := ref.global_transform
	var a: Vector3 = ESTEIRA[0]
	var b: Vector3 = ESTEIRA[1]
	var giro := Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z))
	for k in ESTEIRA_PEDRAS:
		var u := fposmod(_t_proprio * ESTEIRA_PASSO + float(k) / ESTEIRA_PEDRAS, 1.0)
		var p := a.lerp(b, u)
		var x := Transform3D(giro * Basis(Vector3.UP, k * 1.7), p)
		_esteira.set_instance_transform(k, xf * x)


## A aranha despejou a carga na tremonha: a poeira sobe da boca dela e a pancada soa.
func _despejar() -> void:
	if _despejo == null:
		return
	_despejo.restart()
	Som.toque3d(self, "golpe_chao", _despejo.global_position, -14.0, 4.0, 40.0)


## Uma nuvem de poeira (a broca minerando, o despejo na tremonha), da cor do chão.
func _nuvem(cor: Color, quantas: int, vida: float, tam: float, vel: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = quantas
	p.lifetime = vida
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.damping_min = 1.2
	p.damping_max = 2.2
	p.gravity = Vector3(0, -0.35, 0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.5))
	curva.add_point(Vector2(1, 1.8))
	p.scale_amount_curve = curva
	var quad := QuadMesh.new()
	quad.size = Vector2(tam, tam)
	p.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, 0.75)
	m.albedo_texture = _textura_fumo()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = m
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.8))
	g.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = g
	_resto.add_child(p)
	_vida_nos.append(p)
	return p


## As faíscas da broca na pedra: riscos curtos e quentes que caem.
func _faiscas() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 16
	p.lifetime = 0.5
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 80.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -12.0, 0)
	p.particle_flag_align_y = true
	var risco := BoxMesh.new()
	risco.size = Vector3(0.025, 0.16, 0.025)
	p.mesh = risco
	p.material_override = Acabamento.luz(Color(1.0, 0.62, 0.25), 5.0)
	_resto.add_child(p)
	_vida_nos.append(p)
	return p


# ---------------------------------------------------------------- as aranhas de obra

func _passo_extrator(e: Dictionary, delta: float) -> void:
	var andando := true
	var broca := 0.0
	match e["fase"]:
		"ida":
			var ida: PackedVector3Array = e["ida"]
			if _andar(e, ida[int(e["i"])], delta):
				e["i"] = int(e["i"]) + 1
				if int(e["i"]) >= ida.size():
					e["fase"] = "minera"
					e["t"] = MINERA
		"volta":
			var ida: PackedVector3Array = e["ida"]
			if _andar(e, ida[int(e["i"])], delta):
				e["i"] = int(e["i"]) - 1
				if int(e["i"]) < 0:
					e["fase"] = "despeja"
					e["t"] = DESPEJA
					_despejar()
		"minera":
			andando = false
			broca = 22.0
			e["t"] = float(e["t"]) - delta
			_virar(e, e["jazida"], delta)
			if float(e["t"]) <= 0.0:
				e["fase"] = "volta"
				e["i"] = (e["ida"] as PackedVector3Array).size() - 2
		"despeja":
			andando = false
			e["t"] = float(e["t"]) - delta
			if float(e["t"]) <= 0.0:
				e["fase"] = "ida"
				e["i"] = 1
	var carga: Node3D = e["carga"]
	carga.visible = e["fase"] == "volta" or e["fase"] == "despeja" and float(e["t"]) > DESPEJA * 0.4 \
			or e["fase"] == "minera" and float(e["t"]) < MINERA * 0.4
	if e["broca"] and broca > 0.0:
		(e["broca"] as Node3D).rotate_object_local(Vector3.FORWARD, broca * delta)
	if e.has("poeira"):
		var minerando := broca > 0.0 and float(e["t"]) < MINERA - 0.6
		var po: CPUParticles3D = e["poeira"]
		var fa: CPUParticles3D = e["faiscas"]
		if minerando:
			var bp: Vector3 = (e["broca"] as Node3D).global_position if e["broca"] else (e["no"] as Node3D).global_position
			po.global_position = Vector3(bp.x, base.altura(bp.x, bp.z) + 0.25, bp.z)
			fa.global_position = bp
		po.emitting = minerando
		fa.emitting = minerando
	_patas(e, andando)


func _virar(e: Dictionary, para: Vector3, delta: float) -> void:
	var no: Node3D = e["no"]
	var d := para - no.global_position
	if Vector2(d.x, d.z).length() > 0.3:
		no.rotation.y = lerp_angle(no.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 3.0))


## Um passo da aranha até `alvo` pelo chão; devolve se chegou.
func _andar(e: Dictionary, alvo: Vector3, delta: float) -> bool:
	var no: Node3D = e["no"]
	var p := no.global_position
	var falta := Vector3(alvo.x - p.x, 0, alvo.z - p.z)
	var l := falta.length()
	var passo := PASSO_EXTRATOR * delta
	var chegou := l <= passo
	var novo := Vector3(alvo.x, 0, alvo.z) if chegou else p + falta / maxf(l, 0.001) * passo
	novo.y = base.altura(novo.x, novo.z) + ALTO_EXTRATOR + absf(sin(float(e["passo"]))) * 0.04 * ARANHA_K
	no.global_position = novo
	if l > 0.05:
		no.rotation.y = lerp_angle(no.rotation.y, atan2(-falta.x, -falta.z), minf(1.0, delta * 4.0))
	e["passo"] = float(e["passo"]) + minf(l, passo) * 9.0 / ARANHA_K
	return chegou


## As patas da aranha de obra: as da `AranhaGuarda` (dois tripés que se revezam andando, os pés no chão), na escala
## dela.
func _patas(e: Dictionary, anda: bool) -> void:
	var no: Node3D = e["no"]
	var xf := no.global_transform
	var b := xf.basis.orthonormalized()
	var frente := -b.z
	var fase0 := float(e["passo"])
	var coxas: Array[Node3D] = e["coxas"]
	var canelas: Array[Node3D] = e["canelas"]
	for k in AranhaGuarda.PATAS.size():
		var r: Vector3 = AranhaGuarda.PATAS[k]
		var fase := fase0 + (0.0 if k in [0, 3, 4] else PI)
		var local := Vector3(r.x * 0.66, -0.55, r.z * 0.80) * ARANHA_K
		if anda:
			local.z += -sin(fase) * AranhaGuarda.PASSADA * ARANHA_K
		var pe := xf * local
		pe.y = base.altura(pe.x, pe.z) + (maxf(0.0, cos(fase)) * 0.12 * ARANHA_K if anda else 0.0)
		var quadril := coxas[k].global_position
		var polo := quadril + b.y * 0.4 * ARANHA_K + b.x * signf(r.x) * 0.25 * ARANHA_K
		var joelho := AranhaGuarda._joelho(quadril, pe, float(e["l1"][k]), float(e["l2"][k]), polo)
		coxas[k].look_at(joelho, frente)
		canelas[k].global_position = joelho
		canelas[k].look_at(pe, frente)
