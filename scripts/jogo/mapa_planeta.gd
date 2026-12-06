class_name MapaPlaneta
extends RefCounted
## O mapa do planeta (doc §108, a G8 do plano): o que o robô já viu, numa grade de 32 m, as últimas hordas e a marca
## que o jogador põe (ela aparece na bússola). A tela é a `TelaMapa`, aberta de dentro da visão do drone.

const CELULA := 32.0
const LADO := 64  # células por lado (os 2048 m do `Mundo`)
const VE := 150.0  # m em volta do robô que entram no mapa
const HORDAS := 3  # as últimas hordas guardadas
const MARCA_CHEGOU := 10.0  # m: o robô chegando tão perto da marca, ela sai

var visto := PackedByteArray()
var marca := Vector3.INF
var hordas: Array[float] = []  # o ângulo (a partir do módulo) de cada horda, da mais velha à mais nova
var vistas := 0  # testes: células vistas


func _init() -> void:
	visto.resize(LADO * LADO)
	visto.fill(0)


static func celula(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x + LADO * CELULA * 0.5) / CELULA), floori((p.z + LADO * CELULA * 0.5) / CELULA))


## O meio de uma célula, no mundo (y 0).
static func meio(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELULA - LADO * CELULA * 0.5, 0.0, (c.y + 0.5) * CELULA - LADO * CELULA * 0.5)


## O robô em `p` vê as células a até `VE` m.
func ver(p: Vector3) -> void:
	var c := celula(p)
	var r := ceili(VE / CELULA)
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := c + Vector2i(dx, dz)
			if q.x < 0 or q.y < 0 or q.x >= LADO or q.y >= LADO:
				continue
			var k := q.y * LADO + q.x
			if visto[k] != 0:
				continue
			var m := meio(q)
			if Vector2(m.x - p.x, m.z - p.z).length() <= VE:
				visto[k] = 1
				vistas += 1


func viu(p: Vector3) -> bool:
	var c := celula(p)
	if c.x < 0 or c.y < 0 or c.x >= LADO or c.y >= LADO:
		return false
	return visto[c.y * LADO + c.x] != 0


func horda(angulo: float) -> void:
	hordas.append(angulo)
	while hordas.size() > HORDAS:
		hordas.pop_front()


func retrato() -> Dictionary:
	var marca_r: Array = [marca.x, marca.z] if marca.is_finite() else []
	return {"visto": Marshalls.raw_to_base64(visto.compress(FileAccess.COMPRESSION_DEFLATE)), "marca": marca_r, "hordas": hordas.duplicate()}


func restaurar(r: Dictionary) -> void:
	visto.fill(0)
	var texto := String(r.get("visto", ""))
	if texto != "":
		var cru := Marshalls.base64_to_raw(texto).decompress(LADO * LADO, FileAccess.COMPRESSION_DEFLATE)
		if cru.size() == LADO * LADO:
			visto = cru
	vistas = visto.count(1)
	var m: Array = r.get("marca", [])
	marca = Vector3(float(m[0]), 0.0, float(m[1])) if m.size() == 2 else Vector3.INF
	hordas.clear()
	for a in r.get("hordas", []):
		hordas.append(float(a))
