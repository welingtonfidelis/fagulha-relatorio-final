class_name Planeta
extends Node3D
## Os lugares do planeta que rendem dados (doc §10: "os dados só vêm de ir lá"). Perto rendem pouco; longe, mais.
## Em três famílias (docs/VISUAL-LUGARES.md §8–§10, `Mundo.PERGUNTAS`, `ACHADOS`, `MARCOS`): as seis perguntas da
## colônia, os achados e os dois marcos, com a cara do bioma. Onde ficam e o tipo de cada um são do planeta
## (`Mundo.lugares`, sorteados pelo mapa todo).
## Os modelos e o farol são da `LugaresVisual` (doc §51). O lugar se acha andando (relatório §194): a `ACHA` m da
## sonda ele entra na bússola e fica conhecido (`revelado`, marcado nela dali em diante); a `SOBE` m sobe nele um
## farol baixo, que diz "dá para estudar isto". O feixe alto, que se vê de longe, só vem do escâner e da caixa-preta
## (`realcar`). O farol some com a sonda bem perto e apaga quando o lugar é lido.
## O nome de cada tipo na tela (o de todo bioma; `NOMES_BIOMA` troca o que muda de cara em cada um).
const NOMES := {
	"agua": "uma fonte de água", "ar": "uma chaminé de gás", "solo": "um campo de fungos", "energia": "uma boca de magma",
	"abrigo": "uma laje de abrigo", "perigo": "um ninho ativo",
	"cristal": "um cristal de veio", "pedra": "uma pedra marcada", "ossada": "uma ossada grande",
	"vidro": "um vidro de raio", "carapaca": "uma carapaça trocada", "preso": "um bicho preso no gelo",
	"cascata": "uma cascata congelada", "resina": "uma árvore que sangra resina", "flor": "uma flor-armadilha",
	"ambar": "uma poça de âmbar", "ovo": "um ovo gigante",
	"nave": "a nave de quem veio antes", "colosso": "uma ossada colossal", "sob_gelo": "um bicho sob o lago",
	"colmeia": "uma colmeia tomada pelo mato", "monolitos": "os monólitos afundados",
	"cofre": "um cofre lacrado",
}
const NOMES_BIOMA := {
	"deserto": {"agua": "um poço num sumidouro", "abrigo": "um arco de rocha", "ossada": "a ossada de um verme"},
	"gelo": {"agua": "um lago congelado", "energia": "uma fissura quente no gelo", "ossada": "a ossada de um bicho de presas"},
	"floresta": {"agua": "uma nascente nas raízes", "perigo": "um ninho sob as raízes", "ossada": "a ossada de um bicho de galhos"},
	"alagado": {"agua": "uma fonte limpa", "solo": "uma ilha de rocha firme", "ossada": "a ossada de um nadador"},
}
## O nome de cada pergunta da colônia (a ficha).
const PERGUNTA := {"agua": "água", "ar": "ar", "solo": "solo", "energia": "energia", "abrigo": "abrigo", "perigo": "perigo"}


static func nome(tipo: String, bioma: String) -> String:
	return String((NOMES_BIOMA.get(bioma, {}) as Dictionary).get(tipo, NOMES.get(tipo, tipo)))


var gruta_no: Gruta  # a gruta do cofre (relatório §348), se o planeta tem
var lugares: Array[Dictionary] = []  # {id, pos (onde o drone lê), centro, tipo, familia, dados, nome, visual, farol, lido, medidas}
var funcao_altura := Callable()
var onde: Callable  # () -> Vector3: de onde se mede a distância dos faróis (a sonda, `Jogo.onde`)
var _farois_t := 0.0
var _t := 0.0  # s de jogo (o realce do escâner, doc §106)
var _subindo: Array[Dictionary] = []  # os lugares com o farol baixo subindo agora (o laço anima a cada quadro)
const ACHA := 200.0  # m: o lugar entra na bússola e fica conhecido
const SOBE := 80.0  # m: o farol baixo sobe no lugar
const SOBE_T := 1.6  # s que o farol leva para subir


func altura(x: float, z: float) -> float:
	return float(funcao_altura.call(x, z)) if funcao_altura.is_valid() else 0.0


var _solido_us := 0  # o tempo dos corpos sólidos dos lugares (relatório §219)
var _deitar_us := 0  # o tempo de deitar os lugares no relevo, com os níveis de LOD (relatório §220)


func montar(altura_: Callable, m: Mundo) -> void:
	funcao_altura = altura_
	_solido_us = 0
	_deitar_us = 0
	LugaresVisual.preparar()
	LugaresVisual.queda = LugaresVisual.queda_de(m.semente)  # a nave caída deste planeta (relatório §235)
	var b := m.bioma_lugares()
	for k in m.lugares.size():
		var l: Array = m.lugares[k]
		var p := Vector3(l[0], 0.0, l[1])
		p.y = altura(p.x, p.z)
		var v := Node3D.new()
		v.name = "Lugar%d" % k
		add_child(v)
		v.global_position = p
		var rng := RandomNumberGenerator.new()
		rng.seed = k * 131 + 7
		v.rotation.y = rng.randf() * TAU
		var modelo := LugaresVisual.montar(String(l[2]), v, b)
		var t_dei := Time.get_ticks_usec()
		# na grade do Terrain3D, a mesma do chão desenhado, e bem mais rápida que o relevo exato (relatório §220)
		LugaresVisual.deitar(modelo, TerrenoTeste.altura_rapida)
		_deitar_us += Time.get_ticks_usec() - t_dei
		var t_sol := Time.get_ticks_usec()
		LugaresVisual.solido(modelo)
		_solido_us += Time.get_ticks_usec() - t_sol
		var familia: String = l[4] if l.size() > 4 else "achado"
		if familia == "cofre":
			LugaresVisual.abrir_cofre(v, false, false)  # (calado: a luz de dentro apagada)
		# os modelos dos biomas: o drone lê em volta da marca `Leitura` (no pé de um marco, não no meio dele), com
		# as medidas da folha; o resto do jogo mede o lugar dali
		var med := LugaresVisual.medidas(b, String(l[2]))
		var pos := p
		if not med.is_empty():
			var c: Vector2 = med["c"]
			pos = v.global_transform * Vector3(c.x, 0.0, c.y)
			pos.y = altura(pos.x, pos.z)
		var farol := LugaresVisual.farol(int(l[3]), _alto(modelo), k)
		v.add_child(farol)
		if float(med.get("marco", 0.0)) > 0.0:
			# o marco: o farol no pé dele, onde o drone lê, e a marca na altura da leitura (relatório §266). No meio,
			# a faixa ficava dentro do modelo e a marca no alto dele (a 30 m na colmeia), fora da vista da sonda
			farol.global_position = pos
			(farol.get_node("Marca") as Node3D).position.y = float(med["alto"]) + 1.8
		lugares.append({"id": k, "pos": pos, "centro": p, "tipo": String(l[2]), "familia": familia, "dados": int(l[3]),
			"nome": nome(String(l[2]), b), "visual": v, "farol": farol, "lido": false, "medidas": med})
	print("PLANETA: %d lugares deitados no relevo em %.1f ms, corpos sólidos em %.1f ms" % [lugares.size(), _deitar_us / 1000.0,
		_solido_us / 1000.0])
	if not m.gruta.is_empty():  # o teto de pedra da gruta do cofre (relatório §348)
		gruta_no = Gruta.new()
		add_child(gruta_no)
		gruta_no.montar(m)


## Os lugares não lidos a até `raio` de `p`, do mais perto ao mais longe.
func perto(p: Vector3, raio: float, lidos: Array[int]) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for l in lugares:
		if lidos.has(int(l["id"])):
			continue
		if Vector2(l["pos"].x - p.x, l["pos"].z - p.z).length() <= raio:
			r.append(l)
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector3).distance_to(p) < (b["pos"] as Vector3).distance_to(p))
	return r


## O lugar não lido mais perto (a bússola dos sensores), ou vazio.
func mais_perto(p: Vector3, lidos: Array[int]) -> Dictionary:
	var l := perto(p, INF, lidos)
	return l[0] if not l.is_empty() else {}


## Acende ou apaga os faróis pelo que já foi lido (a volta da derrota também chama) e põe ou tira a baliza de cada
## lugar lido (relatório §215): `cravar` a faz subir do chão (o estudo que acabou agora); sem ele, já está lá (o save).
func atualizar(lidos: Array[int], cravar := false) -> void:
	for l in lugares:
		l["lido"] = lidos.has(int(l["id"]))
		_baliza(l, cravar)
		if String(l.get("familia", "")) == "cofre":
			LugaresVisual.abrir_cofre(l["visual"], bool(l["lido"]), cravar)
	_acender()


const BALIZA_ANG := 40.0  # graus em volta do ponto da leitura, como na folha (`rascunhos_biomas.cena_b`)
const BALIZA_FORA := 0.8  # m além da volta do drone
const BALIZA_SOBE := 0.7  # s que ela leva para subir do chão
const BALIZA_COR := {"agua": Color("#3dbfcc"), "ar": Color("#d8d873"), "solo": Color("#8fd16a"),
	"energia": Color("#ff8a3a"), "abrigo": Color("#e3d3ad"), "perigo": Color("#ff5a48")}  # (`rascunhos_lugares.B_COR`)


func _baliza(l: Dictionary, cravar: bool) -> void:
	var b: Node3D = l.get("baliza")
	if not bool(l["lido"]):
		if b:
			b.queue_free()
			l.erase("baliza")
		return
	if b:
		return
	var cor: Color = BALIZA_COR.get(String(l["tipo"]), HudJogo.LAR) if String(l.get("familia", "")) == "pergunta" else HudJogo.LAR
	b = LugaresVisual.baliza(cor)
	var v: Node3D = l["visual"]
	v.add_child(b)
	var med: Dictionary = l.get("medidas", {})
	var c: Vector2 = med.get("c", Vector2.ZERO)
	var d := float(med.get("rn", 4.0)) + BALIZA_FORA
	var a := deg_to_rad(BALIZA_ANG)
	b.position = Vector3(c.x + sin(a) * d, 0.0, c.y - cos(a) * d)
	var w := b.global_position
	b.global_position.y = altura(w.x, w.z) - 0.05
	l["baliza"] = b
	if cravar:
		b.scale = Vector3(1.0, 0.02, 1.0)
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector3.ONE, BALIZA_SOBE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	_farois_t -= delta
	if _farois_t <= 0.0:
		_farois_t = 0.2
		_acender()
	elif not _subindo.is_empty():
		var de: Vector3 = onde.call() if onde.is_valid() else Vector3.ZERO
		for l in _subindo:
			_acender_um(l, de)
	for i in range(_subindo.size() - 1, -1, -1):
		if _subida(_subindo[i]) >= 1.0:
			_subindo.remove_at(i)


## O farol de cada lugar (doc §51): aceso enquanto não lido; perto da sonda a faixa some e, desde a §106, de longe
## também, a não ser nos 20 s depois de o escâner chegar nele.
func _acender() -> void:
	var de: Vector3 = onde.call() if onde.is_valid() else Vector3.ZERO
	for l in lugares:
		_acender_um(l, de)


## Um lugar: achado (`ACHA`), o farol baixo subindo (`SOBE`) e o farol aceso pela distância de `de`.
func _acender_um(l: Dictionary, de: Vector3) -> void:
	var p: Vector3 = l["pos"]
	var d := Vector2(p.x - de.x, p.z - de.z).length()
	# (na sonda, o lugar fechado agora, de dia ou de noite, também apaga: relatório §161)
	var apagado := bool(l["lido"]) or bool(l.get("dorme", false))
	if not apagado and onde.is_valid():
		if d <= ACHA:
			l["revelado"] = true
		if d <= SOBE and not l.has("sobe_de"):
			l["sobe_de"] = _t
			_subindo.append(l)
			if _t > 3.0:  # (não na chegada ao planeta)
				Som.ui("escaneado", -20.0)
	LugaresVisual.acender(l["farol"], apagado, d, realcado(l), _subida(l))


## O quanto o farol baixo do lugar já subiu (0 ainda não, 1 inteiro).
func _subida(l: Dictionary) -> float:
	if not l.has("sobe_de"):
		return 0.0
	return clampf((_t - float(l["sobe_de"])) / SOBE_T, 0.0, 1.0)


## Os sensores chegaram nos lugares a até `raio` de `de` (doc §106): os feixes deles se acendem de qualquer distância
## por `LugaresVisual.REALCE` s.
func realcar(de: Vector3, raio: float) -> void:
	for l in lugares:
		if Vector2(l["pos"].x - de.x, l["pos"].z - de.z).length() <= raio:
			l["realce_ate"] = _t + LugaresVisual.REALCE
	_acender()


## O feixe de um lugar só se acende de qualquer distância por `LugaresVisual.REALCE` s (a caixa-preta de um
## destroço mostrou para onde a sonda dela ia, P5).
func realcar_lugar(l: Dictionary) -> void:
	l["realce_ate"] = _t + LugaresVisual.REALCE
	_acender()


func realcado(l: Dictionary) -> bool:
	return float(l.get("realce_ate", -1.0)) > _t


## A altura do modelo acima do chão (a marca do farol flutua em cima dele).
func _alto(modelo: Node3D) -> float:
	var y := 2.0
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if g.layers == 0:
			continue  # (o corpo sólido, `Colisao`, não se desenha)
		# só o que se vê: as bolas do vapor não se desenham e subiam a marca bem acima do modelo (na chaminé do ar,
		# 20,6 m num modelo de 8,5 m; relatório §266)
		var bb := LugaresVisual.caixa_visivel(g)
		var xf := modelo.global_transform.affine_inverse() * g.global_transform
		for i in 8:
			y = maxf(y, (xf * bb.get_endpoint(i)).y)
	return y
