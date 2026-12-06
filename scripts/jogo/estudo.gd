class_name Estudo
extends Node3D
## Estudar um lugar de pesquisa de perto (doc §51, pedido de 2026-12-05). Chegando a `Num.ESTUDO_ALCANCE` de um
## lugar não lido do `Planeta`, a tela convida "△ / E estudar". Apertando, o robô vira para o lugar e estica o
## braço direito como no tiro, mas do cano da luva sai o raio do escâner: uma pirâmide quadriculada que varre o
## objeto, enquanto uma grade com uma faixa acesa sobe e desce por cima dele. Leva uns segundos
## (`Num.estudo_tempo`, mais nos lugares que rendem mais). Se o robô se mexer (andar, pular, voar, mirar, atirar),
## o estudo se perde e tem de começar de novo. No fim, os dados do lugar entram e o farol dele apaga.
##
## Antes, a onda do escâner (seta para a direita / T) lia os lugares no alcance. Desde a §133 não há mais onda nem
## botão: os sensores (`Escaner`) só apontam. Desde a §134 as espécies também se estudam assim, numa carcaça parada
## no chão de uma espécie ainda não catalogada ("estudar um item continua requerendo chegar proximo, apertar
## triangulo e aguardar o scanner terminar"). A carcaça entra como um lugar sem desenho próprio (`carcaca` = true):
## o raio varre ela, sem a grade; se ela some (o coletor leva, apodrece), o estudo se perde.

const COR := Color(0.35, 0.85, 1.0)
const PARAR := ["atirar", "mirar", "pular", "voar", "espada", "granada", "sentar"]

var jogo: Jogo
const FEMININAS := [8, 9]  # a vespa-bomba e a matriz ("de uma")
const CARCACA_RAIO := 0.8  # m: o meio corpo de uma carcaça, para a distância e a caixa do raio

var perto: Dictionary = {}  # o lugar (ou a carcaça) que o △ / E estudaria agora (a tela convida)
var lugar: Dictionary = {}  # o lugar sendo estudado
var t := 0.0
var total := 0.0
var feitos := 0  # testes
var perdidos := 0  # testes
var ultimo_motivo := ""  # testes: por que o último estudo se perdeu
var janela := Vector3.ZERO  # testes e fotos: onde o raio bate agora

var _de := Vector3.ZERO  # onde o robô estava ao começar
var _medidas := {}  # id do lugar -> AABB do desenho (sem o farol)
var _perto_t := 0.0
var _raio: MeshInstance3D
var _raio_mat: ShaderMaterial
var _grade_mat: ShaderMaterial
var _malhas: Array[GeometryInstance3D] = []
var _luz_mao: OmniLight3D
var _luz_alvo: OmniLight3D
var _fonte: Node3D
var _laco: AudioStreamPlayer3D


func _ready() -> void:
	_raio = MeshInstance3D.new()
	_raio.name = "Raio"
	_raio.mesh = _piramide()
	_raio_mat = ShaderMaterial.new()
	_raio_mat.shader = preload("res://scripts/jogo/estudo_raio.gdshader")
	_raio_mat.set_shader_parameter("cor", COR)
	_raio.material_override = _raio_mat
	_raio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raio.top_level = true
	_raio.visible = false
	add_child(_raio)
	_grade_mat = ShaderMaterial.new()
	_grade_mat.shader = preload("res://scripts/jogo/estudo_grade.gdshader")
	_grade_mat.set_shader_parameter("cor", COR)
	_luz_mao = _luz(1.6, 2.6)
	_luz_alvo = _luz(1.4, 5.0)
	_fonte = Node3D.new()
	_fonte.top_level = true
	add_child(_fonte)


func _luz(energia: float, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = COR
	l.light_energy = energia
	l.omni_range = alcance
	l.shadow_enabled = false
	l.top_level = true
	l.visible = false
	add_child(l)
	return l


## A pirâmide aberta do raio: a ponta na origem, a boca em z = -1 com os cantos em (±1, ±1). UV.x dá a volta (um
## lado por unidade), UV.y vai da ponta (0) à boca (1).
func _piramide() -> ArrayMesh:
	var cantos := [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1)]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var passos := 8  # o lado em faixas, para a grade não entortar
	for k in 4:
		var a: Vector3 = cantos[k]
		var b: Vector3 = cantos[(k + 1) % 4]
		for s in passos:
			var f0 := float(s) / passos
			var f1 := float(s + 1) / passos
			var a0 := a * f0
			var b0 := b * f0
			var a1 := a * f1
			var b1 := b * f1
			v.append_array([a0, a1, b1, a0, b1, b0])
			uv.append_array([Vector2(k, f0), Vector2(k, f1), Vector2(k + 1, f1), Vector2(k, f0), Vector2(k + 1, f1), Vector2(k + 1, f0)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 1))
	return m


func ativo() -> bool:
	return not lugar.is_empty()


## A caixa do desenho de um lugar no mundo (sem o farol), guardada na primeira vez.
func medida(l: Dictionary) -> AABB:
	if l.get("carcaca", false):
		var r := CARCACA_RAIO * (2.0 if int(l["esp"]) == 9 else 1.0)
		return AABB(l["pos"] as Vector3 - Vector3(r, 0.1, r), Vector3(2.0 * r, r, 2.0 * r))
	var id := int(l["id"])
	if _medidas.has(id):
		return _medidas[id]
	var caixa := AABB(l["pos"] as Vector3 - Vector3(1, 0, 1), Vector3(2, 2, 2))
	var primeira := true
	for g in _malhas_de(l):
		var a: AABB = g.global_transform * g.get_aabb()
		if a.size.length() > 80.0:
			continue  # nada de céu ou coluna perdida no desenho
		caixa = a if primeira else caixa.merge(a)
		primeira = false
	_medidas[id] = caixa
	return caixa


## As malhas do desenho do lugar (para a grade), sem as do farol.
func _malhas_de(l: Dictionary) -> Array[GeometryInstance3D]:
	var r: Array[GeometryInstance3D] = []
	var v: Node3D = l.get("visual")
	var farol: Node = l.get("farol")
	if v == null:
		return r
	for n in v.find_children("*", "GeometryInstance3D", true, false):
		if not (n is MeshInstance3D or n is MultiMeshInstance3D):
			continue
		if farol and (n == farol or farol.is_ancestor_of(n)):
			continue
		if not (n as Node3D).is_visible_in_tree():
			continue
		r.append(n as GeometryInstance3D)
	return r


## Distância do robô (no chão, no plano) até a caixa do lugar: 0 em cima dele.
func distancia(l: Dictionary, de: Vector3) -> float:
	var c := medida(l)
	var dx := maxf(maxf(c.position.x - de.x, de.x - c.end.x), 0.0)
	var dz := maxf(maxf(c.position.z - de.z, de.z - c.end.z), 0.0)
	return Vector2(dx, dz).length()


## Dá para estudar agora (robô de pé no chão, sem drone, terminal nem andador)?
func pode() -> bool:
	if jogo == null or jogo.morto or jogo.partida == null or jogo.partida.fase == Partida.Fase.FIM:
		return false
	if jogo.drone.ativa or jogo.terminal.aberto or jogo.pilotando():
		return false
	var a := jogo.armadura
	return a.estado == Armadura.Estado.CHAO and not a.em_pane and not a.travado


func _process(delta: float) -> void:
	if jogo == null or jogo.planeta == null:
		return
	if lugar.is_empty():
		_perto_t -= delta
		if _perto_t <= 0.0:
			_perto_t = 0.1
			_achar_perto()
		return
	var motivo := _motivo_para_parar()
	if motivo != "":
		perder(motivo)
		return
	t += delta
	_animar(delta)
	if t >= total:
		concluir()


func _achar_perto() -> void:
	perto = {}
	if not pode():
		return
	var de := jogo.armadura.global_position
	var melhor := Num.ESTUDO_ALCANCE
	for l in jogo.planeta.lugares:
		if bool(l["lido"]) or jogo.partida.pesquisa.lugares.has(int(l["id"])):
			continue
		var p: Vector3 = l["pos"]
		if Vector2(p.x - de.x, p.z - de.z).length() > 60.0:
			continue
		var d := distancia(l, de)
		if d <= melhor:
			melhor = d
			perto = l
	# as carcaças das espécies ainda não catalogadas (doc §134); perto de um prédio de usar, o △ fica com ele
	if jogo.perto_uso != null:
		return
	var sim: Object = jogo.enxame.sim if jogo.enxame else null
	if sim == null:
		return
	var cs: PackedFloat32Array = sim.carcacas_perto(de, Num.ESTUDO_ALCANCE + 2.0 * CARCACA_RAIO)
	var pesq := jogo.partida.pesquisa
	for k in range(0, cs.size(), 4):
		var esp := int(cs[k + 3])
		if pesq.especies.has(esp) or esp >= Escaner.NOMES_ESPECIE.size():
			continue
		var c := carcaca(esp, Vector3(cs[k], cs[k + 1], cs[k + 2]))
		var d := distancia(c, de)
		if d <= melhor:
			melhor = d
			perto = c


## A carcaça de uma espécie no formato de um lugar, para o estudo e a tela.
static func carcaca(esp: int, pos: Vector3) -> Dictionary:
	var nome := String(Escaner.NOMES_ESPECIE[esp])
	return {"carcaca": true, "esp": esp, "id": -1 - esp, "pos": pos, "dados": Num.DADOS_ESPECIE,
		"nome": "a carcaça de %s %s" % ["uma" if esp in FEMININAS else "um", nome]}


## A carcaça estudada ainda está no chão (o coletor não levou, não apodreceu)?
func _carcaca_existe(l: Dictionary) -> bool:
	var sim: Object = jogo.enxame.sim if jogo.enxame else null
	if sim == null:
		return false
	var cs: PackedFloat32Array = sim.carcacas_perto(l["pos"] as Vector3, 0.6)
	for k in range(0, cs.size(), 4):
		if int(cs[k + 3]) == int(l["esp"]):
			return true
	return false


## Começa a estudar o lugar de perto. Devolve se começou.
func comecar() -> bool:
	if ativo():
		return false
	_achar_perto()
	if perto.is_empty():
		return false
	lugar = perto
	perto = {}
	t = 0.0
	total = Num.estudo_tempo(int(lugar["dados"]))
	_de = jogo.armadura.global_position
	var c := medida(lugar)
	jogo.armadura.estudo_alvo = _centro(c)
	_malhas = _malhas_de(lugar)
	for g in _malhas:
		g.material_overlay = _grade_mat
	_grade_mat.set_shader_parameter("progresso", 0.0)
	_raio.visible = true
	_luz_mao.visible = true
	_luz_alvo.visible = true
	_fonte.global_position = jogo.armadura.global_position
	if _laco == null or not is_instance_valid(_laco):
		_laco = Som.laco3d(_fonte, "estudo_loop", -9.0, 4.0, 40.0)
	Som.toque3d(self, "escaner", jogo.armadura.global_position, -10.0)
	_animar(0.0)
	return true


## O meio da caixa, sem passar do alto de um robô (o raio não aponta para o céu num lugar alto).
func _centro(c: AABB) -> Vector3:
	var p := c.get_center()
	p.y = clampf(p.y, c.position.y + 0.3, c.position.y + 3.2)
	return p


## Por que o estudo tem de parar agora ("" se segue).
func _motivo_para_parar() -> String:
	var a := jogo.armadura
	if not is_instance_valid(a) or jogo.morto:
		return "o robô caiu"
	if jogo.partida.fase == Partida.Fase.FIM:
		return "a base caiu"
	if jogo.drone.ativa or jogo.terminal.aberto or jogo.pilotando():
		return "o robô saiu do estudo"
	if a.estado != Armadura.Estado.CHAO or a.em_pane:
		return "o robô saiu do chão"
	if lugar.get("carcaca", false) and not _carcaca_existe(lugar):
		return "a carcaça sumiu"
	if Vector2(a.global_position.x - _de.x, a.global_position.z - _de.z).length() > Num.ESTUDO_FOLGA:
		return "o robô se mexeu"
	if Input.get_vector("esquerda", "direita", "frente", "tras").length() > 0.3:
		return "o robô se mexeu"
	for acao: String in PARAR:
		if InputMap.has_action(acao) and Input.is_action_pressed(acao):
			return "o robô saiu do estudo"
	return ""


## O raio e a grade: a janela do raio passa pelo objeto em zigue-zague (de lado rápido, de cima a baixo devagar), e
## a faixa da grade segue a altura dela.
func _animar(_delta: float) -> void:
	var c := medida(lugar)
	var mao := _mao()
	var meio := _centro(c)
	var dir := meio - mao
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	var lado := dir.normalized().cross(Vector3.UP).normalized()
	var larg := maxf(1.0, minf(c.size.x, c.size.z))
	var alto := clampf(c.size.y, 0.6, 3.2)
	var base_y := c.position.y + 0.2
	var f := clampf(t / maxf(total, 0.01), 0.0, 1.0)
	var vai := 0.5 - 0.5 * cos(t * 1.6)  # de baixo para cima e de volta
	var y := base_y + alto * lerpf(0.15, 0.85, vai)
	var x := sin(t * 2.6) * minf(larg * 0.25, 1.6)
	janela = Vector3(meio.x, y, meio.z) + lado * x
	var abre := clampf(minf(larg, alto) * 0.2, 0.3, 0.7)
	var eixo := janela - mao
	var comp := eixo.length()
	if comp < 0.05:
		return
	var frente := eixo / comp
	var cima := lado.cross(frente).normalized()
	var de_lado := frente.cross(cima).normalized()
	_raio.global_transform = Transform3D(Basis(de_lado * abre, cima * abre * 0.75, -eixo), mao)
	var liga := smoothstep(0.0, 0.25, t)
	_raio_mat.set_shader_parameter("forca", liga)
	_grade_mat.set_shader_parameter("forca", liga)
	_grade_mat.set_shader_parameter("faixa_y", y)
	_grade_mat.set_shader_parameter("faixa_larg", clampf(alto * 0.12, 0.2, 0.5))
	_grade_mat.set_shader_parameter("progresso", f)
	_luz_mao.global_position = mao
	_luz_mao.light_energy = 1.6 * liga * (0.85 + 0.15 * sin(t * 31.0))
	_luz_alvo.global_position = janela - frente * 0.6
	_luz_alvo.light_energy = 1.4 * liga
	_fonte.global_position = mao


## De onde o raio sai: o cano da luva direita (a junta `bocaD`); sem ela, a frente do peito.
func _mao() -> Vector3:
	var a := jogo.armadura
	var v = a.visual
	if v != null and v.modelo != null:
		var boca := v.modelo.find_child("bocaD", true, false) as Node3D
		if boca:
			return boca.global_position
	return a.global_position + Vector3(0, 0.9 * Armadura.porte, 0) - a.global_basis.z * 0.5


## Terminou: os dados do lugar entram e o farol dele apaga; numa carcaça, a espécie entra no catálogo.
func concluir() -> void:
	var l := lugar
	_desligar()
	var pesq := jogo.partida.pesquisa
	if l.get("carcaca", false):
		var esp := int(l["esp"])
		if not pesq.especies.has(esp):
			pesq.especies.append(esp)
			jogo.partida.ganhar_dados(roundi(Num.DADOS_ESPECIE * Montagem.leitura()), "%s catalogado" % Escaner.NOMES_ESPECIE[esp])
		feitos += 1
		Som.toque3d(self, "escaneado", l["pos"] as Vector3, -4.0)
		return
	if not pesq.lugares.has(int(l["id"])):
		pesq.lugares.append(int(l["id"]))
		jogo.partida.ganhar_dados(roundi(int(l["dados"]) * Montagem.leitura()), "estudo: " + String(l["nome"]))
	jogo.planeta.atualizar(pesq.lugares)
	feitos += 1
	Som.toque3d(self, "escaneado", l["pos"] as Vector3, -4.0)


## O robô se mexeu (ou caiu, ou abriu o drone): o estudo se perde.
func perder(motivo: String) -> void:
	if lugar.is_empty():
		return
	var nome := String(lugar["nome"])
	ultimo_motivo = motivo
	perdidos += 1
	_desligar()
	Som.toque3d(self, "estudo_perdido", jogo.armadura.global_position, -6.0)
	if jogo.hud_jogo:
		jogo.hud_jogo.noticia("estudo perdido: %s" % motivo, "%s: fique parado até o fim" % nome)


func _desligar() -> void:
	for g in _malhas:
		if is_instance_valid(g) and g.material_overlay == _grade_mat:
			g.material_overlay = null
	_malhas.clear()
	lugar = {}
	t = 0.0
	if is_instance_valid(jogo.armadura):
		jogo.armadura.estudo_alvo = Vector3.INF
	_raio.visible = false
	_luz_mao.visible = false
	_luz_alvo.visible = false
	if _laco and is_instance_valid(_laco):
		_laco.queue_free()
	_laco = null


## A derrota e o tentar de novo: nada de estudo pela metade.
func cancelar() -> void:
	if ativo():
		_desligar()
	perto = {}
