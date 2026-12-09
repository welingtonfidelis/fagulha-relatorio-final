class_name Planeta
extends Node3D
## Os lugares do planeta que rendem dados (doc §10: "os dados só vêm de ir lá"). Perto rendem pouco; longe, mais.
## Em três famílias (docs/VISUAL-LUGARES.md §8–§10, `Mundo.PERGUNTAS`, `ACHADOS`, `MARCOS`): as seis perguntas da
## colônia, os achados e os dois marcos, com a cara do bioma. Onde ficam e o tipo de cada um são do planeta
## (`Mundo.lugares`, sorteados pelo mapa todo).
## Os modelos e o farol são da `LugaresVisual` (doc §51): o farol de um lugar não lido se vê de qualquer canto do
## mapa, some com a sonda perto e apaga quando o lugar é lido.
## O nome de cada tipo na tela (o de todo bioma; `NOMES_BIOMA` troca o que muda de cara em cada um).
const NOMES := {
	"agua": "uma fonte de água", "ar": "uma chaminé de gás", "solo": "um campo de fungos", "energia": "uma fissura quente",
	"abrigo": "um arco de rocha", "perigo": "um ninho ativo",
	"cristal": "um cristal de veio", "pedra": "uma pedra marcada", "ossada": "uma ossada grande",
	"vidro": "um vidro de raio", "carapaca": "uma carapaça trocada", "preso": "um bicho preso no gelo",
	"cascata": "uma cascata congelada", "resina": "uma árvore que sangra resina", "flor": "uma flor-armadilha",
	"ambar": "uma poça de âmbar", "ovo": "um ovo gigante",
	"nave": "a nave de quem veio antes", "colosso": "uma ossada colossal", "sob_gelo": "um bicho sob o lago",
	"colmeia": "uma colmeia tomada pelo mato", "monolitos": "os monólitos afundados",
}
const NOMES_BIOMA := {
	"deserto": {"agua": "um poço numa fenda", "abrigo": "uma caverna na mesa", "ossada": "a ossada de um verme"},
	"gelo": {"agua": "um lago congelado", "energia": "uma fissura quente no gelo", "ossada": "a ossada de um bicho de presas"},
	"floresta": {"agua": "uma nascente nas raízes", "perigo": "um ninho sob as raízes", "ossada": "a ossada de um bicho de galhos"},
	"alagado": {"agua": "uma fonte limpa", "solo": "uma ilha de rocha firme", "ossada": "a ossada de um nadador"},
}
## O nome de cada pergunta da colônia (a ficha).
const PERGUNTA := {"agua": "água", "ar": "ar", "solo": "solo", "energia": "energia", "abrigo": "abrigo", "perigo": "perigo"}


static func nome(tipo: String, bioma: String) -> String:
	return String((NOMES_BIOMA.get(bioma, {}) as Dictionary).get(tipo, NOMES.get(tipo, tipo)))


var lugares: Array[Dictionary] = []  # {id, pos (onde o drone lê), centro, tipo, familia, dados, nome, visual, farol, lido, medidas}
var funcao_altura := Callable()
var onde: Callable  # () -> Vector3: de onde se mede a distância dos faróis (a sonda, `Jogo.onde`)
var _farois_t := 0.0
var _t := 0.0  # s de jogo (o realce do escâner, doc §106)


func altura(x: float, z: float) -> float:
	return float(funcao_altura.call(x, z)) if funcao_altura.is_valid() else 0.0


func montar(altura_: Callable, m: Mundo) -> void:
	funcao_altura = altura_
	LugaresVisual.preparar()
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
		LugaresVisual.deitar(modelo, altura)
		var farol := LugaresVisual.farol(int(l[3]), _alto(modelo), k)
		v.add_child(farol)
		var familia: String = l[4] if l.size() > 4 else "achado"
		# os modelos dos biomas: o drone lê em volta da marca `Leitura` (no pé de um marco, não no meio dele), com
		# as medidas da folha; o resto do jogo mede o lugar dali
		var med := LugaresVisual.medidas(b, String(l[2]))
		var pos := p
		if not med.is_empty():
			var c: Vector2 = med["c"]
			pos = v.global_transform * Vector3(c.x, 0.0, c.y)
			pos.y = altura(pos.x, pos.z)
		lugares.append({"id": k, "pos": pos, "centro": p, "tipo": String(l[2]), "familia": familia, "dados": int(l[3]),
			"nome": nome(String(l[2]), b), "visual": v, "farol": farol, "lido": false, "medidas": med})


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
