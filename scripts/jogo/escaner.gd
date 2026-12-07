class_name Escaner
extends Node
## Os sensores da sonda (doc §10), sem botão desde a §133: sozinhos, a cada `INTERVALO` s, em volta da sonda, até
## `Montagem.escaner_alcance`. Eles só apontam; ler é com o drone escaneador (△ / E, `ModoSonda`): os lugares do
## `Planeta` no alcance acendem o feixe por uns segundos (doc §106), e o primeiro encontro com um lugar não lido dá o
## aviso "chegue perto e solte o drone".

const INTERVALO := 1.0  # s entre duas leituras

var jogo: Jogo
var leituras := 0  # testes
var _t := 0.0
var _avisados := {}  # id do lugar -> true: o aviso de cada um sai uma vez


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = INTERVALO
	if jogo == null or jogo.partida == null or jogo.partida.fase == Partida.Fase.FIM:
		return
	ler(origem())


## De onde os sensores leem: a sonda (a máquina pilotada), ou o robô escondido nela.
func origem() -> Vector3:
	var m := jogo.pilotada()
	if m and m.andador:
		return m.andador.global_position
	return jogo.armadura.global_position


## Uma leitura em volta de `de`: o feixe dos lugares no alcance e o aviso do primeiro lugar não lido que aparece.
## Devolve quantos avisos deu.
func ler(de: Vector3) -> int:
	leituras += 1
	var pesq := jogo.partida.pesquisa
	var alcance := Montagem.escaner_alcance()
	var achados: Array[Dictionary] = []
	if jogo.planeta:
		achados.append_array(jogo.planeta.perto(de, alcance, pesq.lugares))
		jogo.planeta.realcar(de, alcance)
	for l: Dictionary in achados:
		var id := int(l.get("id", -1))
		if _avisados.has(id):
			continue
		_avisados[id] = true
		if jogo.hud_jogo:
			var d := roundi(Vector2((l["pos"] as Vector3).x - de.x, (l["pos"] as Vector3).z - de.z).length())
			jogo.hud_jogo.noticia("%s a %d m" % [String(l["nome"]), d], "chegue perto e solte o drone: %s" % ("△" if Botoes.controle else "E"))
		return 1
	return 0
