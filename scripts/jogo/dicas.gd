class_name Dicas
extends RefCounted
## As dicas da primeira vez (doc §98, a F2) e as espécies que se apresentam (a F3). Cada uma sai uma vez por save:
## a chave vai para `vistas`, que o save leva.

## [título, linha de baixo] de cada dica. A da morte leva o preço do corpo novo.
const TEXTOS := {
	"sem_energia": ["um prédio parou sem energia", "a rede sai dos painéis e chega pelos postes: mais um painel, ou um poste perto dele"],
	"morte": ["um corpo novo custa %d de metal", "guarde esse metal: sem ele, o próximo tombo acaba a partida"],
	"carcaca": ["as carcaças ficam no chão", "o digestor as recolhe e faz biomassa; a de uma espécie nova se estuda de perto, como os lugares"],
}
## [nome, o que ela faz e a resposta] de cada espécie, na ordem do `Enxame` (doc §29 e §76).
const ESPECIES := [
	["corredor", "rápido e em bando: qualquer arma o derruba"],
	["saltador", "pula o muro e gruda no robô: a esquiva o sacode"],
	["zumbidor", "voa em nuvem e pega quem está no ar, no pulo ou no caça: rajada, arco elétrico, antiaérea"],
	["couraçado", "a frente é blindada e as costas não: atire nas costas, ou use estouros"],
	["cuspidor", "para longe e cospe ácido, que corrói blindagem e prédio: mire nele primeiro"],
	["rastejador", "pequeno e chato, vem em matilha: estouros e o lança-chamas"],
	["ferrão", "pica com a cauda, de mais longe que os outros"],
	["escavador", "cava um túnel para dentro da base: o chão estufa antes da saída"],
	["vespa-bomba", "voa por cima do muro e estoura nos prédios: antiaérea e mísseis"],
	["matriz", "lenta e dura de frente, solta crias: atire no saco, por trás"],
]

var vistas: Array[String] = []


## True na primeira vez da `chave` neste save (e a marca como vista).
func primeira(chave: String) -> bool:
	if vistas.has(chave):
		return false
	vistas.append(chave)
	return true


## As espécies de uma horda (a mistura de `Num.mistura`) que ainda não se apresentaram, já marcadas.
func especies_novas(mistura: Array) -> Array[int]:
	var novas: Array[int] = []
	for e in mini(mistura.size(), ESPECIES.size()):
		if int(mistura[e]) > 0 and primeira("especie_%d" % e):
			novas.append(e)
	return novas


func retrato() -> Array:
	return vistas.duplicate()


func restaurar(r: Array) -> void:
	vistas.clear()
	for k in r:
		vistas.append(String(k))
