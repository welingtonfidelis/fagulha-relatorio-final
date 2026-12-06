class_name Escaner
extends Node
## Os sensores do robô (doc §10), sem botão desde a §133. O escâner antigo (seta para a direita / T: o robô parava,
## uma onda saía dele e, no fim, lia o que ela pegou) saiu a pedido dele: "remove o scanner antigo que é ativado com
## botao seta direita". O que ele fazia ficou com os sensores, sozinhos, a cada `INTERVALO` s, em volta de quem o
## jogador controla (o robô ou a máquina que ele pilota), até `Montagem.escaner_alcance` (o nível dos sensores):
## - a primeira vez que uma espécie de inseto (viva ou carcaça) entra no alcance, ela é catalogada e vira dados;
## - os lugares do `Planeta` no alcance acendem o feixe por uns segundos (doc §106), e o primeiro encontro com um
##   lugar não lido dá o aviso "chegue perto e estude" (eles se estudam de perto, com o △ / E, `Estudo`).

const NOMES_ESPECIE := ["corredor", "saltador", "zumbidor", "couraçado", "cuspidor", "rastejador", "ferrão", "escavador", "vespa-bomba", "matriz"]
const INTERVALO := 1.0  # s entre duas leituras

var jogo: Jogo
var leituras := 0  # testes
var _t := 0.0
var _avisados := {}  # id do lugar -> true: o aviso de cada lugar sai uma vez


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = INTERVALO
	if jogo == null or jogo.morto or jogo.partida == null or jogo.partida.fase == Partida.Fase.FIM:
		return
	ler(origem())


## De onde os sensores leem: a máquina que o robô pilota, ou o próprio robô.
func origem() -> Vector3:
	var m := jogo.pilotada()
	if m and m.andador:
		return m.andador.global_position
	return jogo.armadura.global_position


## Uma leitura em volta de `de`: dados das espécies novas, o feixe dos lugares no alcance e o aviso do primeiro
## lugar não lido que aparece. Devolve quantos dados rendeu.
func ler(de: Vector3) -> int:
	leituras += 1
	var partida := jogo.partida
	var pesq := partida.pesquisa
	var alcance := Montagem.escaner_alcance()
	var rendeu := 0
	if jogo.planeta:
		var achou := jogo.planeta.perto(de, alcance, pesq.lugares)
		jogo.planeta.realcar(de, alcance)
		for l: Dictionary in achou:
			var id := int(l.get("id", -1))
			if _avisados.has(id):
				continue
			_avisados[id] = true
			if jogo.hud_jogo:
				var d := roundi(Vector2((l["pos"] as Vector3).x - de.x, (l["pos"] as Vector3).z - de.z).length())
				jogo.hud_jogo.noticia("%s a %d m" % [String(l["nome"]), d], "chegue perto e estude: {agir}".format({"agir": "△" if Botoes.controle else "E"}))
			break
	var sim: Object = jogo.enxame.sim if jogo.enxame else null
	if sim:
		var esp: PackedInt32Array = sim.especies_perto(de, alcance)
		for e in mini(esp.size(), NOMES_ESPECIE.size()):
			if esp[e] > 0 and not pesq.especies.has(e):
				pesq.especies.append(e)
				partida.ganhar_dados(Num.DADOS_ESPECIE, "%s catalogado" % NOMES_ESPECIE[e])
				rendeu += Num.DADOS_ESPECIE
	if rendeu > 0:
		Som.toque3d(self, "escaneado", de, -4.0)
	return rendeu
