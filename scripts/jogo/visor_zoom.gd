class_name VisorZoom
extends RefCounted
## O visor de estudo do zoom (relatório §319.1, o caminho 3 da folha tools/rascunhos_zoom.py, o que ele escolheu):
## com o zoom ligado, o HUD de sempre some (fica só a bússola, `HudJogo`) e a tela ganha um leve tom de sensor, as
## linhas finas, uma régua de cada lado, o aumento embaixo à direita e uma marca fina no meio. Olhando para um bicho,
## um lugar de estudo, um ninho ou um destroço, um quadro prende nele com o nome e a distância (e a velocidade, nos
## bichos). A escolha do alvo é pelo ângulo até o meio da tela (contando o tamanho dele), de `ESCOLHE` em `ESCOLHE` s;
## um bicho ganha de um lugar que está no mesmo ponto (a fauna é o que o zoom mais procura). Um raio até o meio e outro
## até perto do alto da malha dizem se algo tapa (um gigante atrás de um morro aparece pelo alto). Não mexe na mira nem nas armas
## (ele, §319.1).

const TOM := Color(0.16, 0.47, 0.59, 0.11)  # o tom de sensor, por cima de tudo
const LINHA := Color(1.0, 1.0, 1.0, 0.035)  # as linhas finas, uma a cada 3 px
const REGUA_X := 30.0  # da beira da tela até a régua
const ESCOLHE := 0.1  # s entre uma escolha de alvo e outra
const PRENDE := 1.6  # graus: o alvo entra no quadro até tanto do meio (mais o tamanho dele na tela)
const SOLTA := 3.5  # graus: e sai passando disto
const ALCANCE := 700.0  # m
const LUGAR_PESA := 0.8  # graus a mais na conta dos lugares, ninhos e destroços: o bicho no mesmo ponto ganha
const TOPO_Y := 76.0  # o nome do quadro não sobe acima disto (a bússola)

var _alvo := {}  # {tipo, nome, pos (o meio), raio, bicho (ou null), vel}
var _escolhe := 0.0
var _raios := {}  # id da espécie -> [raio, altura do meio, altura do alto]
var _linhas := PackedVector2Array()  # as linhas finas (pares de pontos), refeitas quando a tela muda de tamanho
var _linhas_de := Vector2.ZERO


## O visor inteiro, de 0 (sem zoom) a 1 (`k`, o quanto o zoom entrou).
func desenhar(h: HudJogo, j: Jogo, k: float, d: float) -> void:
	var a := clampf((k - 0.5) * 2.0, 0.0, 1.0)
	if a <= 0.0:
		_alvo = {}
		return
	var s := h.size
	h.draw_rect(Rect2(Vector2.ZERO, s), Color(TOM, TOM.a * a))
	if _linhas_de != s:
		_linhas_de = s
		_linhas.clear()
		var y := 0.5
		while y < s.y:
			_linhas.append(Vector2(0.0, y))
			_linhas.append(Vector2(s.x, y))
			y += 3.0
	h.draw_multiline(_linhas, Color(LINHA, LINHA.a * a), 1.0)
	var br := Color(HudJogo.BRANCO, 0.45 * a)
	for lado: float in [REGUA_X, s.x - REGUA_X]:
		var dentro := 1.0 if lado < s.x * 0.5 else -1.0
		for i in 12:
			var y := s.y * (0.18 + i * 0.06)
			var w := 16.0 if i % 3 == 0 else 10.0
			h.draw_line(Vector2(lado, y), Vector2(lado + w * dentro, y), br, 1.0)
	h.escrever(Vector2(s.x - REGUA_X, s.y - 24.0), "%d×" % roundi(j.camera.aumento()), 16, Color(HudJogo.BRANCO, 0.85 * a), false, true)
	var c := s * 0.5
	var cia := Color(HudJogo.CIANO, 0.85 * a)
	for v: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		h.draw_line(c + v * 5.0, c + v * 11.0, cia, 1.5)
	_escolhe -= d
	if _escolhe <= 0.0:
		_escolhe = ESCOLHE
		_escolher(j)
	if not _alvo.is_empty():
		_quadro(h, j, a)


## O quadro preso no alvo: os quatro cantos pelo tamanho dele na tela, o fio e o nome com a distância.
func _quadro(h: HudJogo, j: Jogo, a: float) -> void:
	var b = _alvo["bicho"]
	if b != null:
		var bi := b as EspecieFauna.Bicho
		_alvo["pos"] = bi.no.global_position + Vector3.UP * float(_alvo["meio"])
		_alvo["vel"] = bi.vel
	var cam := j.camera.cam
	var p: Vector3 = _alvo["pos"]
	if cam.is_position_behind(p):
		return
	var q := cam.unproject_position(p)
	var dist := cam.global_position.distance_to(p)
	var px := float(_alvo["raio"]) / maxf(1.0, dist) * (h.size.y * 0.5) / tan(deg_to_rad(cam.fov * 0.5))
	var r := clampf(px * 1.15, 14.0, 160.0)
	var cia := Color(HudJogo.CIANO, a)
	var l := minf(10.0, r * 0.5)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var k := q + Vector2(sx, sy) * r
			h.draw_line(k, k - Vector2(sx * l, 0.0), cia, 1.6)
			h.draw_line(k, k - Vector2(0.0, sy * l), cia, 1.6)
	# o nome em cima à direita do quadro; sem lugar em cima (um gigante perto), desce; sem lugar à direita, vai à esquerda
	var esquerda := q.x + r + 200.0 > h.size.x - REGUA_X - 20.0
	var de := q + Vector2(-r if esquerda else r, -r)
	var ate := de + Vector2(-30.0 if esquerda else 30.0, -24.0)
	if ate.y < TOPO_Y:
		ate.y = TOPO_Y
		de.y = clampf(de.y, TOPO_Y, h.size.y)
	var nome := String(_alvo["nome"])
	var nx := ate.x + 4.0
	if esquerda:
		nx = ate.x - 4.0 - maxf(HudJogo.texto_largura(h, nome, 18), 60.0)
	h.draw_line(de, ate, Color(HudJogo.CIANO, 0.8 * a), 1.0)
	h.escrever(Vector2(nx, ate.y - 2.0), nome, 18, cia)
	var de_sonda := dist
	var pil := j.pilotada()
	if pil != null:
		de_sonda = pil.andador.global_position.distance_to(p)
	var linha := "%d m" % roundi(de_sonda)
	if b != null:
		linha += " · %s m/s" % String.num(float(_alvo["vel"]), 1).replace(".", ",")
	h.escrever(Vector2(nx, ate.y + 18.0), linha, 15, Color(HudJogo.BRANCO, 0.9 * a))


## O alvo mais perto do meio da tela (pelo ângulo, contando o tamanho dele), que nada tapa.
func _escolher(j: Jogo) -> void:
	var cam := j.camera.cam
	var de := cam.global_position
	var frente := -cam.global_basis.z
	var achados: Array = []  # [graus a mais que o tamanho, alvo]
	var guarda := func(alvo: Dictionary) -> void:
		var v: Vector3 = Vector3(alvo["pos"]) - de
		var dist := v.length()
		if dist < 4.0 or dist > float(alvo.get("longe", ALCANCE)):
			return
		var graus := rad_to_deg(frente.angle_to(v))
		var tam := rad_to_deg(atan2(float(alvo["raio"]), dist))
		var sobra := graus - tam
		var mesmo := _mesmo(alvo)  # (o que já está no quadro sai mais tarde e ganha dos outros por pouco)
		if sobra < (SOLTA if mesmo else PRENDE):
			var conta := maxf(sobra, 0.0) - (1.0 if mesmo else 0.0) + (LUGAR_PESA if alvo["bicho"] == null else 0.0)
			achados.append([conta + dist * 0.0005, alvo])  # (empatados, o mais perto)
	if j.fauna:
		for bd: Fauna.Bando in j.fauna.bandos:
			var rm := _raio_especie(bd)
			var longe := minf(ALCANCE, bd.especie.desenho * j.fauna.alcance)  # (mais longe, ele nem está desenhado)
			for b: EspecieFauna.Bicho in bd.bichos:
				if not b.no.is_visible_in_tree():
					continue
				guarda.call({"tipo": "bicho", "nome": String(Fauna.NOMES.get(bd.especie.id, bd.especie.id)), "raio": rm[0], "meio": rm[1],
					"pos": b.no.global_position + Vector3.UP * float(rm[1]), "alto": float(rm[2]) - float(rm[1]), "bicho": b,
					"vel": b.vel, "longe": longe})
	if j.planeta:
		for l: Dictionary in j.planeta.lugares:
			guarda.call({"tipo": "lugar", "nome": String(l["nome"]).to_lower(), "raio": 6.0, "meio": 0.0,
				"pos": Vector3(l["centro"]) + Vector3.UP * 2.0, "bicho": null, "vel": 0.0, "id": l["id"]})
	if j.ninhos:
		for n: Dictionary in j.ninhos.lista:
			if not n["morto"]:
				guarda.call({"tipo": "ninho", "nome": "ninho", "raio": 6.0, "meio": 0.0,
					"pos": Vector3(n["pos"]) + Vector3.UP * 3.0, "bicho": null, "vel": 0.0, "id": n["k"]})
	var so := j.sonda_no
	if so and so.destrocos:
		for dc: Dictionary in so.destrocos.lista:
			guarda.call({"tipo": "destroco", "nome": "destroço", "raio": 3.0, "meio": 0.0,
				"pos": Vector3(dc["pos"]) + Vector3.UP * 1.2, "bicho": null, "vel": 0.0, "id": dc["k"]})
	achados.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var espaco := j.get_world_3d().direct_space_state
	for k in mini(3, achados.size()):
		var alvo: Dictionary = achados[k][1]
		var p: Vector3 = alvo["pos"]
		for ponto: Vector3 in [p, p + Vector3.UP * float(alvo.get("alto", 1.5))]:
			var hit := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, ponto, 1))
			if hit.is_empty() or (hit["position"] as Vector3).distance_to(ponto) < float(alvo["raio"]) + 2.0:
				_alvo = alvo
				if alvo["tipo"] == "lugar" and so and so.exploracao:
					so.exploracao.ver(int(alvo["id"]))  # (o que o zoom prende fica no mapa, relatório §326)
				return
	_alvo = {}


func _mesmo(alvo: Dictionary) -> bool:
	if _alvo.is_empty() or _alvo["tipo"] != alvo["tipo"]:
		return false
	if alvo["bicho"] != null:
		return _alvo["bicho"] == alvo["bicho"]
	return _alvo.get("id") == alvo.get("id")


## O raio e a altura do meio de um bicho da espécie do bando (pelas malhas do primeiro, uma vez por espécie).
func _raio_especie(bd: Fauna.Bando) -> Array:
	var id := bd.especie.id
	if _raios.has(id):
		return _raios[id]
	var caixa := AABB()
	var tem := false
	if not bd.bichos.is_empty():
		var no := (bd.bichos[0] as EspecieFauna.Bicho).no
		var inv := no.global_transform.affine_inverse()
		for m in no.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			var cx := (inv * mi.global_transform) * mi.mesh.get_aabb()
			caixa = cx if not tem else caixa.merge(cx)
			tem = true
	var rm := [1.0, 0.5, 1.0]
	if tem:
		rm = [clampf(caixa.size.length() * 0.5, 0.4, 30.0), caixa.get_center().y, caixa.end.y - caixa.size.y * 0.1]
	_raios[id] = rm
	return rm

