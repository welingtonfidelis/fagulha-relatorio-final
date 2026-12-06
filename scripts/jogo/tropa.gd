class_name Tropa
extends Node3D
## A tropa (doc §41): os robôs de combate que a fábrica faz e a ordem que vale para todos. Sem controle miúdo: a
## tropa toda recebe uma ordem (seguir o robô, segurar um ponto, defender um prédio, voltar à base) e cada robô
## (`Soldado`) ganha um posto numa roda em volta do ponto (ou num arco atrás do robô) e se vira sozinho dali.
## Aqui também ficam o teto (8, ou 16 com o projeto Comando, contando a fila das fábricas), o pedido de um robô
## numa fábrica (paga ao pôr na fila) e o save.

signal noticia(titulo: String, sub: String)

enum Ordem { BASE, SEGUIR, SEGURAR, DEFENDER }
const NOMES_ORDEM := {Ordem.BASE: "na base", Ordem.SEGUIR: "segue o robô", Ordem.SEGURAR: "segura um ponto", Ordem.DEFENDER: "defende"}

var jogo: Node  # o Jogo (o robô, a câmera e se ele caiu)
var base: Base
var soldados: Array[Soldado] = []
var ordem: int = Ordem.BASE
var ponto := Vector3.ZERO  # segurar: o ponto; base: na frente do módulo
var predio: Predio  # defender
var feitos := 0  # testes
var caidos := 0  # testes
var ordens := 0  # testes: quantas ordens foram dadas
## O mutirão (doc §51): acabada a horda, os reparadores saem soldando os prédios feridos da base inteira (sem a
## coleira da ordem), até não sobrar estrago ou acabar o metal; depois voltam aos postos.
var mutirao := false
var _ancora := Vector3.INF  # seguindo: onde o robô estava quando os postos foram feitos
var _ancora_yaw := 0.0
var distribuicoes := 0  # testes: quantas vezes os postos foram refeitos
var guardas_dadas := 0  # testes: quantas vezes o drone marcou um posto de guarda
var _sujo := true
var _marca_antes := false
var _caiu_t := 0.0
var _caiu_n := 0


func montar(jogo_: Node, base_: Base) -> void:
	jogo = jogo_
	base = base_
	base.tropa = self
	ponto = _ponto_base()


# ---------------------------------------------------------------- contas

func teto() -> int:
	var com := base.partida != null and base.partida.pesquisa.aberto("comando")
	return int(Num.TROPA_TETO[1 if com else 0])


func reparadores() -> Array[Soldado]:
	return vivos().filter(func(s: Soldado) -> bool: return s.tipo == "reparador")


## Começa o mutirão dos reparadores. Devolve quantos saíram (0: nenhum reparador vivo, ou nada a soldar).
func comecar_mutirao() -> int:
	var r := reparadores()
	if r.is_empty() or base.custo_predios() <= 0 or base.partida.metal <= 0:
		return 0
	mutirao = true
	return r.size()


func vivos() -> Array[Soldado]:
	var r: Array[Soldado] = []
	for s in soldados:
		if is_instance_valid(s) and not s.morto:
			r.append(s)
	return r


func fabricas() -> Array[Predio]:
	return base.prontos("fabrica")


func na_fila() -> int:
	var n := 0
	for f in fabricas():
		n += f.fila.size()
	return n


## O tipo está aberto (a pesquisa dele saiu)?
func aberto(t: String) -> bool:
	var projeto := String(Num.TROPA[t].get("projeto", ""))
	return projeto == "" or (base.partida != null and base.partida.pesquisa.aberto(projeto))


## Dá para pôr mais um robô na fila? "" ou o motivo.
func cabe(t: String) -> String:
	if not aberto(t):
		return "pede a pesquisa: abra o projeto %s na antena" % String(Num.PROJETOS[String(Num.TROPA[t]["projeto"])]["titulo"])
	if vivos().size() + na_fila() >= teto():
		var mais := "" if teto() >= int(Num.TROPA_TETO[1]) else " (o projeto Comando sobe para %d)" % int(Num.TROPA_TETO[1])
		return "a tropa está cheia: %d de %d, contando a fila%s" % [vivos().size() + na_fila(), teto(), mais]
	return ""


## Põe um robô do tipo `t` na fila da `fabrica`, pagando agora. "" ou o motivo de não dar.
func pedir(fabrica: Predio, t: String) -> String:
	var motivo := cabe(t)
	if motivo != "":
		return motivo
	if fabrica.fila.size() >= Num.TROPA_FILA:
		return "a fila desta fábrica está cheia (%d)" % Num.TROPA_FILA
	var p := base.partida
	var metal := int(Num.TROPA[t]["metal"])
	var bio := int(Num.TROPA[t]["bio"])
	if not p.pagar(metal, bio):
		return "falta " + ("metal" if p.metal < metal else "biomassa")
	fabrica.pedir_tropa(t)
	return ""


## Tira o último da fila da `fabrica` e devolve o que custou. "" ou o motivo.
func tirar(fabrica: Predio) -> String:
	var t := fabrica.tirar_da_fila()
	if t == "":
		return "a fila está vazia"
	base.partida.metal += int(Num.TROPA[t]["metal"])
	base.partida.biomassa += int(Num.TROPA[t]["bio"])
	return ""


## A fábrica terminou um robô: ele aparece na porta, por dentro, e anda para o posto. False se não coube.
func nascer(t: String, fabrica: Predio) -> bool:
	var s := _novo(t)
	s.colocar(fabrica.porta_fabrica(-1.0))
	s.posto = fabrica.porta_fabrica(2.5)
	feitos += 1
	_sujo = true
	var sub := "tropa %d/%d · %s" % [vivos().size(), teto(), texto_ordem()]
	if feitos == 1:
		sub += " · %s segue o robô, %s segura aqui" % (["↑", "←"] if Botoes.controle else ["Z", "B"])
	noticia.emit("%s pronto" % s.nome().to_lower(), sub)
	return true


func _novo(t: String) -> Soldado:
	var s := Soldado.new(t)
	s.base = base
	add_child(s)
	soldados.append(s)
	s.morreu.connect(_ao_cair)
	s.tree_exited.connect(func() -> void: soldados.erase(s))
	s.centro = ponto
	return s


func _ao_cair(s: Soldado) -> void:
	caidos += 1
	_sujo = true
	_caiu_n += 1
	if _caiu_t <= 0.0:
		_caiu_t = 3.0
		var resto := vivos().size()
		noticia.emit("%s caiu" % s.nome().to_lower() if _caiu_n == 1 else "%d da tropa caíram" % _caiu_n,
			"sobram %d" % resto if resto > 0 else "a tropa acabou: a fábrica faz mais")
		_caiu_n = 0


# ---------------------------------------------------------------- as ordens

## Dá uma ordem à tropa toda. `onde`: o ponto (segurar); `p`: o prédio (defender). A ordem do jogador vale para
## todos e solta os postos de guarda (doc §114); a que o jogo dá sozinho (o prédio defendido caiu, o save) não.
func mandar(o: int, onde := Vector3.ZERO, p: Predio = null, soltar_guardas := true) -> void:
	ordem = o
	ordens += 1
	if soltar_guardas:
		for s in soldados:
			if is_instance_valid(s):
				s.guarda = Vector3.INF
	predio = p if o == Ordem.DEFENDER else null
	match o:
		Ordem.BASE:
			ponto = _ponto_base()
		Ordem.SEGURAR:
			ponto = onde
		Ordem.DEFENDER:
			ponto = p.centro() if p else onde
		Ordem.SEGUIR:
			ponto = _robo().global_position
	for s in vivos():
		s.recuando = o == Ordem.BASE and not s.guarda.is_finite()
	_ancora = Vector3.INF
	_sujo = true


## Os postos de guarda (doc §114, a H5): os robôs de `lista` ficam em volta de `onde` (um só, no ponto; vários, numa
## roda pequena), cada um com o lugar mais perto dele, fora da ordem da tropa até uma ordem nova.
func guardar(lista: Array, onde: Vector3) -> int:
	var quem: Array[Soldado] = []
	for s in lista:
		if is_instance_valid(s) and not (s as Soldado).morto:
			quem.append(s)
	if quem.is_empty():
		return 0
	var n := quem.size()
	var lugares: Array[Vector3] = []
	if n == 1:
		lugares.append(base.livre_perto(onde))
	else:
		var r := 1.4 + 0.3 * n
		for k in n:
			var a := TAU * k / n
			lugares.append(base.livre_perto(onde + Vector3(sin(a), 0, cos(a)) * r))
	for s in quem:
		var melhor := 0
		var md := INF
		for i in lugares.size():
			var d := lugares[i].distance_squared_to(s.global_position)
			if d < md:
				md = d
				melhor = i
		var p := lugares[melhor]
		p.y = base.altura_piso(p.x, p.z)
		s.guarda = p
		s.recuando = false
		lugares.remove_at(melhor)
	guardas_dadas += 1
	_sujo = true
	return n


## Solta os postos de guarda de `lista`: voltam para a roda da ordem da tropa.
func soltar_guarda(lista: Array) -> int:
	var n := 0
	for s in lista:
		if is_instance_valid(s) and (s as Soldado).guarda.is_finite():
			(s as Soldado).guarda = Vector3.INF
			n += 1
	_sujo = true
	return n


## Quantos estão de guarda (vivos).
func de_guarda() -> int:
	var n := 0
	for s in vivos():
		if s.guarda.is_finite():
			n += 1
	return n


## O texto da ordem de agora, para a tela.
func texto_ordem() -> String:
	if ordem == Ordem.DEFENDER:
		return "defende " + _nome_predio()
	return String(NOMES_ORDEM[ordem])


func _nome_predio() -> String:
	return predio.nome().to_lower() if predio and is_instance_valid(predio) else "o prédio"


## Há um robô da tropa (vivo) a até `r` de `p` (no plano)?
func perto_de(p: Vector3, r: float) -> bool:
	for s in soldados:
		if is_instance_valid(s) and not s.morto and Vector2(s.global_position.x - p.x, s.global_position.z - p.z).length() < r:
			return true
	return false


func _robo() -> Node3D:
	return jogo.get("armadura") as Node3D


## O ponto da ordem "voltar à base": 9 m na frente da porta do módulo.
func _ponto_base() -> Vector3:
	var porta := base.porta_modulo()
	var fora := porta - base.modulo.centro()
	fora.y = 0.0
	var p := porta + fora.normalized() * 9.0
	p.y = base.altura(p.x, p.z)
	return p


func _process(delta: float) -> void:
	if base == null or jogo == null:
		return
	_caiu_t -= delta
	var robo := _robo()
	var robo_vivo := robo != null and not bool(jogo.get("morto"))
	# marcar com a tropa perto: "ataquem aqui" (doc §17)
	var marca := robo_vivo and bool(robo.get("tem_marcador"))
	if marca and not _marca_antes and not vivos().is_empty():
		var perto := false
		for s in vivos():
			if s.global_position.distance_to(robo.global_position) < Num.TROPA_MARCA:
				perto = true
				break
		if perto:
			mandar(Ordem.SEGURAR, robo.get("marcador"))
			noticia.emit("a tropa vai para a marca", "segura lá e luta com o que chegar")
	_marca_antes = marca
	# o prédio defendido caiu: a tropa segura o lugar
	if ordem == Ordem.DEFENDER and (predio == null or not is_instance_valid(predio) or predio.caido):
		var onde := ponto
		mandar(Ordem.SEGURAR, onde, null, false)
		noticia.emit("o prédio defendido caiu", "a tropa segura o lugar")
	if ordem == Ordem.SEGUIR and robo_vivo:
		# os postos só se refazem quando o robô se afasta; girar a câmera parado não mexe neles (doc §53: antes o
		# arco ia atrás da câmera, e a tropa dava a volta no robô a cada giro)
		ponto = robo.global_position
		if not _ancora.is_finite() or Vector2(ponto.x - _ancora.x, ponto.z - _ancora.z).length() > Num.TROPA_SEGUE_REFAZ:
			_sujo = true
	if _sujo:
		_sujo = false
		_distribuir()
	# os vizinhos de cada um (para se afastarem um pouco) e o centro da ordem
	var lista := vivos()
	var posicoes: Array = []
	for s in lista:
		posicoes.append(s.global_position)
	if robo_vivo:
		posicoes.append(robo.global_position)
	for k in lista.size():
		var s := lista[k]
		s.centro = s.guarda if s.guarda.is_finite() else ponto  # de guarda, a coleira conta do posto dele
		var v: Array = []
		for q in posicoes.size():
			if q != k and (posicoes[q] as Vector3).distance_squared_to(s.global_position) < 4.0:
				v.append(posicoes[q])
		s._vizinhos = v


func _yaw_robo() -> float:
	var cam: Variant = jogo.get("camera")
	return float(cam.get("yaw")) if cam else 0.0


## Os postos: em arco atrás do robô (seguir) ou em roda em volta do ponto (os outros). Cada robô fica com o posto
## livre mais perto dele. "Atrás" (doc §53) é de onde o robô veio; na ordem nova, o lado onde a tropa já está.
func _distribuir() -> void:
	# quem está de guarda fica no posto dele (doc §114); a roda é dos outros
	var lista: Array[Soldado] = []
	for s in vivos():
		if s.guarda.is_finite():
			s.posto = s.guarda
		else:
			lista.append(s)
	if lista.is_empty():
		return
	distribuicoes += 1
	var postos: Array[Vector3] = []
	var n := lista.size()
	match ordem:
		Ordem.SEGUIR:
			var robo := _robo()
			var agora := robo.global_position
			var tras := Vector3.ZERO
			if _ancora.is_finite():
				tras = _ancora - agora  # de onde ele veio
			if Vector2(tras.x, tras.z).length() < 1.0:
				var meio := Vector3.ZERO
				for s in lista:
					meio += s.global_position
				tras = meio / n - agora  # a ordem nova: o lado da tropa, para ninguém cruzar em volta do robô
			tras.y = 0.0
			if tras.length() < 0.5:
				var yaw := _yaw_robo()
				tras = Vector3(sin(yaw), 0, cos(yaw))  # a câmera olha para -Z: atrás é +Z girado
			tras = tras.normalized()
			_ancora = agora
			_ancora_yaw = atan2(tras.x, tras.z)
			var lado := Vector3(tras.z, 0, -tras.x)
			for k in n:
				var fileira := k / 5
				var na := mini(5, n - fileira * 5)
				var i := k % 5
				var abre := (i - (na - 1) * 0.5) * 1.9
				var p := _ancora + tras * (4.5 + fileira * 2.2) + lado * abre
				postos.append(base.livre_perto(p))
		_:
			var r0 := 2.6
			if ordem == Ordem.DEFENDER and predio and is_instance_valid(predio):
				r0 = maxf(predio.tam.x, predio.tam.y) * Num.CELULA * 0.5 + 2.0
			var na_roda := maxi(5, int(TAU * r0 / 2.0))
			var k := 0
			var anel := 0
			while k < n:
				var r := r0 + anel * 2.2
				var cabe_aqui := maxi(na_roda, int(TAU * r / 2.0)) if anel > 0 else na_roda
				var neste := mini(cabe_aqui, n - k)
				for i in neste:
					var a := TAU * (i + 0.5 * anel) / neste
					postos.append(base.livre_perto(ponto + Vector3(sin(a), 0, cos(a)) * r))
				k += neste
				anel += 1
	# cada um com o posto livre mais perto (guloso: n é pequeno)
	var livres := postos.duplicate()
	var ordem_lista := lista.duplicate()
	ordem_lista.sort_custom(func(a: Soldado, b: Soldado) -> bool: return a.global_position.distance_squared_to(ponto) > b.global_position.distance_squared_to(ponto))
	for s: Soldado in ordem_lista:
		var melhor := 0
		var md := INF
		for i in livres.size():
			var d := (livres[i] as Vector3).distance_squared_to(s.global_position)
			if d < md:
				md = d
				melhor = i
		var p: Vector3 = livres[melhor]
		p.y = base.altura_piso(p.x, p.z)
		s.posto = p
		livres.remove_at(melhor)


# ---------------------------------------------------------------- o save

func retrato() -> Dictionary:
	var lista := []
	for s in vivos():
		var d := [s.tipo, s.global_position.x, s.global_position.z, s.vida]
		if s.guarda.is_finite():
			d.append_array([s.guarda.x, s.guarda.z])  # o posto de guarda (doc §114)
		lista.append(d)
	var pr := []
	if predio and is_instance_valid(predio):
		pr = [predio.cel.x, predio.cel.y]
	return {"ordem": int(ordem), "ponto": [ponto.x, ponto.y, ponto.z], "predio": pr, "soldados": lista, "feitos": feitos}


func limpar() -> void:
	for s in soldados.duplicate():
		if is_instance_valid(s):
			s.queue_free()
	soldados.clear()
	mutirao = false
	ordem = Ordem.BASE
	predio = null
	ponto = _ponto_base()
	_sujo = true


func restaurar(r: Dictionary) -> void:
	limpar()
	if r.is_empty():
		return
	feitos = int(r.get("feitos", 0))
	var guardas := {}
	for d: Array in r.get("soldados", []):
		var t := String(d[0])
		if not Num.TROPA.has(t):
			continue
		var s := _novo(t)
		s.vida = float(d[3])
		var p := Vector3(float(d[1]), 0.0, float(d[2]))
		s.colocar(base.livre_perto(p))
		if d.size() >= 6:
			var g := Vector3(float(d[4]), 0.0, float(d[5]))
			g.y = base.altura_piso(g.x, g.z)
			guardas[s] = g
	var o := int(r.get("ordem", 0))
	var pt: Array = r.get("ponto", [])
	var onde := Vector3(float(pt[0]), float(pt[1]), float(pt[2])) if pt.size() == 3 else _ponto_base()
	var pr: Array = r.get("predio", [])
	var alvo: Predio = base.predio_em(Vector2i(int(pr[0]), int(pr[1]))) if pr.size() == 2 else null
	if o == Ordem.DEFENDER and alvo == null:
		o = Ordem.SEGURAR
	mandar(o, onde, alvo, false)
	for s: Soldado in guardas:
		s.guarda = guardas[s]
	_sujo = true
	ordens = 0
	for s in vivos():
		s.recuando = false
