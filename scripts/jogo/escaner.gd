class_name Escaner
extends Node
## Os sensores do robô (doc §10), sem botão desde a §133. O escâner antigo (seta para a direita / T: o robô parava,
## uma onda saía dele e, no fim, lia o que ela pegou) saiu a pedido dele: "remove o scanner antigo que é ativado com
## botao seta direita". O que ele fazia ficou com os sensores, sozinhos, a cada `INTERVALO` s, em volta de quem o
## jogador controla (o robô ou a máquina que ele pilota), até `Montagem.escaner_alcance` (o nível dos sensores).
## Eles só apontam; ler é com o estudo de perto (△ / E, `Estudo`), nos lugares e nas carcaças (doc §134):
## - os lugares do `Planeta` no alcance acendem o feixe por uns segundos (doc §106), e o primeiro encontro com um
##   lugar não lido dá o aviso "chegue perto e estude";
## - a primeira carcaça de uma espécie ainda não catalogada no alcance dá o mesmo aviso, uma vez por espécie.

const NOMES_ESPECIE := ["corredor", "saltador", "zumbidor", "couraçado", "cuspidor", "rastejador", "ferrão", "escavador", "vespa-bomba", "matriz"]
const INTERVALO := 1.0  # s entre duas leituras

var jogo: Jogo
var leituras := 0  # testes
var _t := 0.0
var _avisados := {}  # id do lugar (ou da carcaça: -1 - espécie) -> true: o aviso de cada um sai uma vez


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


## Uma leitura em volta de `de`: o feixe dos lugares no alcance e o aviso do primeiro lugar não lido (ou da
## primeira carcaça de espécie nova) que aparece. Devolve quantos avisos deu.
func ler(de: Vector3) -> int:
	leituras += 1
	if jogo.missao:  # na missão não há estudo nem lugares (relatório §147)
		return 0
	var pesq := jogo.partida.pesquisa
	var alcance := Montagem.escaner_alcance()
	var achados: Array[Dictionary] = []
	if jogo.planeta:
		achados.append_array(jogo.planeta.perto(de, alcance, pesq.lugares))
		jogo.planeta.realcar(de, alcance)
	var sim: Object = jogo.enxame.sim if jogo.enxame else null
	if sim and not jogo.sonda:  # (na sonda, carcaça não se estuda ainda: o arquivo das espécies é da P4, relatório §150)
		var cs: PackedFloat32Array = sim.carcacas_perto(de, alcance)
		for k in range(0, cs.size(), 4):
			var esp := int(cs[k + 3])
			if esp < NOMES_ESPECIE.size() and not pesq.especies.has(esp):
				achados.append(Estudo.carcaca(esp, Vector3(cs[k], cs[k + 1], cs[k + 2])))
	for l: Dictionary in achados:
		var id := int(l.get("id", -1))
		if _avisados.has(id):
			continue
		_avisados[id] = true
		if jogo.hud_jogo:
			var d := roundi(Vector2((l["pos"] as Vector3).x - de.x, (l["pos"] as Vector3).z - de.z).length())
			var convite := "chegue perto e solte o drone: {agir}" if jogo.sonda else "chegue perto e estude: {agir}"
			jogo.hud_jogo.noticia("%s a %d m" % [String(l["nome"]), d], convite.format({"agir": "△" if Botoes.controle else "E"}))
		return 1
	return 0
