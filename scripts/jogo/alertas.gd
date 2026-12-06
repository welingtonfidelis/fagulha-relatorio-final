class_name Alertas
extends RefCounted
## O trilho de alertas (doc §102, a G3 do plano): os perigos da base num canto fixo da tela, cada um com o ícone, a
## seta para onde está e um som próprio na hora em que aparece. O alerta fica enquanto a causa durar; os avisos da
## esquerda (`HudJogo.noticia`) seguem para o que só acontece uma vez.

## Os tipos, do mais urgente ao menos: o título, a cor e o som.
const TIPOS := {
	"modulo": ["o módulo apanha", Color(1.0, 0.28, 0.2), "alerta_modulo"],
	"tunel": ["túnel", Color(0.9, 0.58, 0.32), "alerta_tunel"],
	"muro": ["muro caindo", Color(1.0, 0.62, 0.3), "alerta_muro"],
	"vespa": ["vespas", Color(1.0, 0.85, 0.3), "alerta_vespa"],
	"coletor": ["coletor atacado", Color(0.95, 0.68, 0.22), "alerta_coletor"],
	"energia": ["sem energia", Color(1.0, 0.45, 0.3), "alerta_energia"],
}
const ORDEM := ["modulo", "tunel", "muro", "vespa", "coletor", "energia"]
const APANHANDO := 3.0  # s depois da última perda de vida em que o prédio ainda está apanhando
const MURO_FRACO := 0.5  # o muro entra com menos da metade da vida, apanhando
const VESPA_PERTO := 160.0  # m do módulo em que a vespa entra no trilho
const SOM_DE_NOVO := 10.0  # s fora do trilho antes de o mesmo tipo tocar de novo

## tipo -> {"onde": Vector3 (INF: sem lugar), "sub": String, "t": s no trilho}
var ativos := {}
var _fora := {}  # tipo -> s desde que saiu do trilho (o som não repete se ele volta logo)
var tocados := 0  # testes


## Confere as causas. `dt` em tempo de verdade. Devolve os tipos que entraram agora e devem tocar (o mais urgente
## primeiro).
func conferir(jogo: Jogo, dt: float) -> Array[String]:
	var achados := {}
	var base := jogo.base
	var partida := jogo.partida
	if base and partida and partida.fase != Partida.Fase.FIM:
		_modulo(base, achados)
		_tunel(jogo, achados)
		_muro(base, achados)
		_vespa(jogo, achados)
		_coletor(base, achados)
		_energia(base, achados)
	var novos: Array[String] = []
	for k: String in ORDEM:
		if achados.has(k):
			var a: Dictionary = achados[k]
			if ativos.has(k):
				a["t"] = float(ativos[k]["t"]) + dt
			else:
				a["t"] = 0.0
				if float(_fora.get(k, INF)) >= SOM_DE_NOVO:
					novos.append(k)
					tocados += 1
			ativos[k] = a
			_fora.erase(k)
		elif ativos.has(k):
			ativos.erase(k)
			_fora[k] = 0.0
		elif _fora.has(k):
			_fora[k] = float(_fora[k]) + dt
	return novos


## A lista na ordem da tela: [tipo, dados].
func lista() -> Array:
	var r := []
	for k: String in ORDEM:
		if ativos.has(k):
			r.append([k, ativos[k]])
	return r


func zerar() -> void:
	ativos.clear()
	_fora.clear()


func _modulo(base: Base, achados: Dictionary) -> void:
	var m := base.modulo
	if is_instance_valid(m) and not m.caido and m.apanhou < APANHANDO:
		achados["modulo"] = {"onde": m.centro(), "sub": "vida %d%%" % roundi(100.0 * m.vida / m.vida_max)}


func _tunel(jogo: Jogo, achados: Dictionary) -> void:
	if jogo.enxame == null or jogo.enxame.tuneis == null:
		return
	var melhor: Dictionary = {}
	for d: Dictionary in jogo.enxame.tuneis.conhecidos():
		if bool(d["abriu"]) and int(d["dentro"]) <= 0:
			continue
		if melhor.is_empty() or float(d["falta"]) < float(melhor["falta"]):
			melhor = d
	if melhor.is_empty():
		return
	var falta := float(melhor["falta"])
	var sub := "abre em %d s" % ceili(falta) if falta > 0.0 else "aberto: %d ainda dentro" % int(melhor["dentro"])
	achados["tunel"] = {"onde": melhor["saida"], "sub": sub}


func _muro(base: Base, achados: Dictionary) -> void:
	var pior: Predio = null
	for p in base.predios:
		if not is_instance_valid(p) or p.caido or not p.pronto or (p.tipo != "muro" and p.tipo != "portao"):
			continue
		if p.apanhou >= APANHANDO or p.vida > p.vida_max * MURO_FRACO:
			continue
		if pior == null or p.vida / p.vida_max < pior.vida / pior.vida_max:
			pior = p
	if pior:
		achados["muro"] = {"onde": pior.centro(), "sub": "%s com %d%%" % [pior.nome().to_lower(), roundi(100.0 * pior.vida / pior.vida_max)]}


func _vespa(jogo: Jogo, achados: Dictionary) -> void:
	var sim = jogo.enxame.sim if jogo.enxame else null
	var m := jogo.base.modulo
	if sim == null or not is_instance_valid(m) or int(sim.vivos_especie(EnxameNo.BOMBARDEIRO)) <= 0:
		return
	var c := m.centro()
	var n := 0
	var perto := Vector3.INF
	for i in sim.perto(c, VESPA_PERTO, 600):
		if int(sim.especie(i)) != EnxameNo.BOMBARDEIRO:
			continue
		n += 1
		var p: Vector3 = sim.posicao(i)
		if not perto.is_finite() or p.distance_squared_to(c) < perto.distance_squared_to(c):
			perto = p
	if n > 0:
		achados["vespa"] = {"onde": perto, "sub": "%d perto dos prédios: antiaérea e mísseis" % n if n > 1 else "uma perto dos prédios"}


func _coletor(base: Base, achados: Dictionary) -> void:
	var quem: Coletor = null
	var n := 0
	for k in base.coletores:
		if is_instance_valid(k) and k.vida > 0.0 and k.perigo > 0.0:
			n += 1
			if quem == null or k.vida < quem.vida:
				quem = k
	if quem:
		achados["coletor"] = {"onde": quem.global_position, "sub": "%s apanhando" % quem.nome() if n == 1 else "%d apanhando" % n}


func _energia(base: Base, achados: Dictionary) -> void:
	if base.fator_rede >= 1.0 or base.energia_cons <= 0:
		return
	var sub := "os prédios param: mais painéis" if base.fator_rede <= 0.0 else "tudo a %d%%: mais painéis" % roundi(base.fator_rede * 100.0)
	achados["energia"] = {"onde": Vector3.INF, "sub": sub}
