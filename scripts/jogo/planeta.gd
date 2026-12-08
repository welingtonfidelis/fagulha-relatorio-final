class_name Planeta
extends Node3D
## Os lugares do planeta que rendem dados (doc §10: "os dados só vêm de ir lá"). Perto rendem pouco; longe, mais.
## Os tipos: a sonda antiga, a ossada, o cristal de veio, o ninho abandonado, a pedra marcada e a poça de resina (a
## história de cada um é da §24, em aberto). Onde ficam é do planeta (`Mundo.lugares`, sorteados pelo mapa todo).
## Os modelos e o farol são da `LugaresVisual` (doc §51): o farol de um lugar não lido se vê de qualquer canto do
## mapa, some com a sonda perto e apaga quando o lugar é lido.
const NOMES := {
	"sonda": "uma sonda antiga", "ossada": "uma ossada grande", "cristal": "um cristal de veio",
	"ninho": "um ninho abandonado", "pedra": "uma pedra marcada", "resina": "uma poça de resina",
}

var lugares: Array[Dictionary] = []  # {id, pos, tipo, dados, nome, visual, farol, lido}
var funcao_altura := Callable()
var onde: Callable  # () -> Vector3: de onde se mede a distância dos faróis (a sonda, `Jogo.onde`)
var _farois_t := 0.0
var _t := 0.0  # s de jogo (o realce do escâner, doc §106)


func altura(x: float, z: float) -> float:
	return float(funcao_altura.call(x, z)) if funcao_altura.is_valid() else 0.0


func montar(altura_: Callable, m: Mundo) -> void:
	funcao_altura = altura_
	LugaresVisual.preparar()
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
		var modelo := LugaresVisual.montar(String(l[2]), v)
		var farol := LugaresVisual.farol(int(l[3]), _alto(modelo), k)
		v.add_child(farol)
		lugares.append({"id": k, "pos": p, "tipo": String(l[2]), "dados": int(l[3]), "nome": NOMES[String(l[2])], "visual": v,
			"farol": farol, "lido": false})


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


## Acende ou apaga os faróis pelo que já foi lido (a volta da derrota também chama).
func atualizar(lidos: Array[int]) -> void:
	for l in lugares:
		l["lido"] = lidos.has(int(l["id"]))
	_acender()


func _process(delta: float) -> void:
	_t += delta
	_farois_t -= delta
	if _farois_t <= 0.0:
		_farois_t = 0.2
		_acender()


## O farol de cada lugar (doc §51): aceso enquanto não lido; perto da sonda a faixa some e, desde a §106, de longe
## também, a não ser nos 20 s depois de o escâner chegar nele.
func _acender() -> void:
	var de: Vector3 = onde.call() if onde.is_valid() else Vector3.ZERO
	for l in lugares:
		var p: Vector3 = l["pos"]
		# (na sonda, o lugar fechado agora, de dia ou de noite, também apaga: relatório §161)
		LugaresVisual.acender(l["farol"], bool(l["lido"]) or bool(l.get("dorme", false)), Vector2(p.x - de.x, p.z - de.z).length(), realcado(l))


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
		var bb := g.get_aabb()
		var xf := modelo.global_transform.affine_inverse() * g.global_transform
		for i in 8:
			y = maxf(y, (xf * bb.get_endpoint(i)).y)
	return y
