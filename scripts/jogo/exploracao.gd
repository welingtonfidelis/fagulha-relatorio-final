class_name Exploracao
extends Node
## O que a sonda já viu do planeta, para o mapa da pausa (relatório §326, o caminho A de tools/rascunhos_mapa.py):
##   - a área vista, numa grade de `CELULA` m: a sonda revela `RAIO` m em volta por onde anda, e mais do alto de um
##     morro (até `RAIO_MORRO`, pela altura dela acima do chão em volta);
##   - os lugares vistos de longe: o que o visor do zoom prende (`ver`, "olho") e o que uma caixa-preta aponta
##     ("caixa"). Os que entraram na bússola (`revelado`, a `Planeta.ACHA` m) e os da área vista também contam;
##   - o lugar marcado, que a bússola mostra a qualquer distância até ser estudado, ou, se já foi estudado, até a sonda
##     chegar nele (relatório §333; `marcado`, -1 sem nenhum);
##   - ou, no lugar dele, um ponto qualquer do mapa (§335): o chão, uma sonda caída, um ninho, a base (`marca_livre`,
##     com o desenho do que há lá em `marca_icone`), que sai quando a sonda chega. Só uma marca por vez.
## Vai no save (`retrato`, `restaurar`).

const LADO := 720.0  # m do meio do mapa até a beira (o mapa vai de -LADO a LADO nos dois eixos)
const CELULA := 8.0
const N := 180  # células por lado (2 × LADO / CELULA)
const RAIO := 120.0
const RAIO_MORRO := 210.0
const MORRO_VOLTA := 150.0  # m: o chão em volta, para saber o quanto a sonda está acima dele
const MORRO_GANHO := 5.0  # m de raio a mais por metro acima do chão em volta
const A_CADA := 0.5  # s entre uma revelada e a próxima
const CHEGOU := 25.0  # m: a sonda chegou no lugar marcado já estudado (a marca sai)

var modo: ModoSonda
var grade := PackedByteArray()  # 1 vista, 0 não, `N` × `N`, a linha é o z
var vistos := {}  # id do lugar -> "olho" (o zoom) ou "caixa" (a caixa-preta)
var marcado := -1
var marca_livre := Vector3.INF
var marca_icone := ""  # "" (o chão), "sonda", "ninho" ou "base"
var versao := 0  # sobe a cada célula nova (a névoa do mapa se refaz)
var _t := 0.0


func comecar(m: ModoSonda, r := {}) -> void:
	modo = m
	grade.resize(N * N)
	grade.fill(0)
	if not r.is_empty():
		restaurar(r)


func _process(delta: float) -> void:
	if modo == null or modo.jogo == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = A_CADA
	var p := modo.onde()
	revelar(p, raio_em(p))
	_chegou(p)


## A marca num lugar já estudado, ou num ponto qualquer, sai quando a sonda chega nele (a de um lugar não estudado sai
## no estudo, `estudou`).
func _chegou(p: Vector3) -> void:
	if marca_livre.is_finite():
		if Vector2(marca_livre.x - p.x, marca_livre.z - p.z).length() < CHEGOU:
			marca_livre = Vector3.INF
			marca_icone = ""
			print("SONDA: mapa: chegou no ponto marcado, a marca saiu")
		return
	if marcado < 0 or not modo.jogo.partida.pesquisa.lugares.has(marcado):
		return
	for l in modo.jogo.planeta.lugares:
		if int(l["id"]) == marcado:
			var q: Vector3 = l["pos"]
			if Vector2(q.x - p.x, q.z - p.z).length() < CHEGOU:
				marcado = -1
				print("SONDA: mapa: chegou no lugar marcado, a marca saiu")
			return


## O raio que a sonda vê de `p`: `RAIO`, e mais do alto de um morro.
func raio_em(p: Vector3) -> float:
	var h := TerrenoTeste.altura_rapida(p.x, p.z)
	var soma := 0.0
	for k in 8:
		var a := k * TAU / 8.0
		soma += TerrenoTeste.altura_rapida(p.x + cos(a) * MORRO_VOLTA, p.z + sin(a) * MORRO_VOLTA)
	return clampf(RAIO + (h - soma / 8.0) * MORRO_GANHO, RAIO, RAIO_MORRO)


## Marca como vistas as células a até `r` m de `c`.
func revelar(c: Vector3, r: float) -> void:
	var i0 := maxi(0, floori((c.x - r + LADO) / CELULA))
	var i1 := mini(N - 1, floori((c.x + r + LADO) / CELULA))
	var j0 := maxi(0, floori((c.z - r + LADO) / CELULA))
	var j1 := mini(N - 1, floori((c.z + r + LADO) / CELULA))
	var r2 := r * r
	var novas := 0
	for j in range(j0, j1 + 1):
		var z := -LADO + (j + 0.5) * CELULA - c.z
		for i in range(i0, i1 + 1):
			var x := -LADO + (i + 0.5) * CELULA - c.x
			if x * x + z * z <= r2 and grade[j * N + i] == 0:
				grade[j * N + i] = 1
				novas += 1
	if novas > 0:
		versao += 1


## A célula de (x, z) já foi vista?
func visto_em(x: float, z: float) -> bool:
	var i := floori((x + LADO) / CELULA)
	var j := floori((z + LADO) / CELULA)
	if i < 0 or j < 0 or i >= N or j >= N:
		return false
	return grade[j * N + i] == 1


## O lugar foi visto de longe pelo zoom ("olho") ou apontado por uma caixa-preta ("caixa"). O zoom não troca a
## caixa.
func ver(id: int, como := "olho") -> void:
	if not vistos.has(id) or como == "caixa":
		if not vistos.has(id):
			print("SONDA: o mapa marcou o lugar %d (%s)" % [id, como])
		vistos[id] = como


## O mapa mostra o lugar `l`?
func conhece(l: Dictionary) -> bool:
	if vistos.has(int(l["id"])) or bool(l.get("revelado", false)):
		return true
	var p: Vector3 = l["pos"]
	return visto_em(p.x, p.z)


## Marca (ou desmarca, se já é ele) o lugar `id` na bússola.
func marcar(id: int) -> void:
	marcado = -1 if marcado == id else id
	marca_livre = Vector3.INF
	marca_icone = ""
	print("SONDA: mapa: %s" % ("lugar %d marcado na bússola" % id if marcado == id else "marca tirada"))


## Marca (ou desmarca, se já é ele) um ponto qualquer na bússola (relatório §335).
func marcar_ponto(p: Vector3, icone := "") -> void:
	marcado = -1
	if marcado_em(p):
		marca_livre = Vector3.INF
		marca_icone = ""
		print("SONDA: mapa: marca tirada")
	else:
		marca_livre = p
		marca_icone = icone
		print("SONDA: mapa: %s em (%d, %d) marcado na bússola" % [icone if icone != "" else "o chão", roundi(p.x), roundi(p.z)])


## O ponto marcado é `p` (a menos de 1 m)?
func marcado_em(p: Vector3) -> bool:
	return marca_livre.is_finite() and Vector2(p.x - marca_livre.x, p.z - marca_livre.z).length() < 1.0


## Onde está a marca (a do lugar ou a livre); `Vector3.INF` sem nenhuma.
func pos_marca() -> Vector3:
	if marca_livre.is_finite():
		return marca_livre
	if marcado >= 0 and modo and modo.jogo and modo.jogo.planeta:
		for l in modo.jogo.planeta.lugares:
			if int(l["id"]) == marcado:
				return l["pos"]
	return Vector3.INF


## O lugar foi estudado: sai da bússola.
func estudou(id: int) -> void:
	if marcado == id:
		marcado = -1


## Quanto do território (o círculo de `ModoSonda.LONGE_MAX` m) já foi visto, de 0 a 1 (as contas dos bots).
func fracao() -> float:
	var dentro := 0
	var vistas := 0
	var r2 := ModoSonda.LONGE_MAX * ModoSonda.LONGE_MAX
	for j in N:
		var z := -LADO + (j + 0.5) * CELULA
		for i in N:
			var x := -LADO + (i + 0.5) * CELULA
			if x * x + z * z <= r2:
				dentro += 1
				vistas += grade[j * N + i]
	return float(vistas) / maxf(dentro, 1)


func retrato() -> Dictionary:
	var v := {}
	for id: int in vistos:
		v[str(id)] = vistos[id]
	var r := {"grade": Marshalls.raw_to_base64(grade.compress(FileAccess.COMPRESSION_DEFLATE)), "vistos": v, "marcado": marcado}
	if marca_livre.is_finite():
		r["livre"] = [marca_livre.x, marca_livre.y, marca_livre.z]
		r["icone"] = marca_icone
	return r


func restaurar(r: Dictionary) -> void:
	var b := Marshalls.base64_to_raw(String(r.get("grade", "")))
	if not b.is_empty():
		var g := b.decompress(N * N, FileAccess.COMPRESSION_DEFLATE)
		if g.size() == N * N:
			grade = g
	vistos.clear()
	var v: Dictionary = r.get("vistos", {})
	for k: String in v:
		vistos[int(k)] = String(v[k])
	marcado = int(r.get("marcado", -1))
	var li: Array = r.get("livre", [])
	marca_livre = Vector3(float(li[0]), float(li[1]), float(li[2])) if li.size() == 3 else Vector3.INF
	marca_icone = String(r.get("icone", ""))
	versao += 1
