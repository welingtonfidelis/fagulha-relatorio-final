class_name Mapa
extends Node3D
## O chão do jogo, no lugar da `Ilha` do Fagulha. A `Armadura` e a `CameraVoo` só perguntam a altura do chão e
## umas coisas da ilha (água, cachoeira, clima, fontes, árvores). Aqui a água é a dos lagos do planeta; não há cachoeira, fontes nem
## árvores, e o ar é neutro.
## A altura vem de `funcao_altura` (recebe x e z, devolve y), que a cena define. Sem ela, o chão é plano em 0.
## A colisão do chão é da cena (camada 1, "terreno"): o mapa só responde às perguntas.

var funcao_altura := Callable()
## O nível da água em (x, z), ou -INF (os lagos do planeta, doc §30). Sem ela, não há água.
var funcao_agua := Callable()
var spawn := Vector3.ZERO
var spawn_yaw := 0.0
## A câmera deixa estes corpos fora do raio dela (no Fagulha, as copas das árvores). Aqui ficam vazios.
var rids_copas: Array[RID] = []
var rids_fixos: Array[RID] = []


## A altura do chão em (x, z).
func altura(x: float, z: float) -> float:
	if funcao_altura.is_valid():
		return float(funcao_altura.call(x, z))
	return 0.0


## O nível da água em (x, z); -INF quando não há água.
func agua(x: float, z: float) -> float:
	if funcao_agua.is_valid():
		return float(funcao_agua.call(x, z))
	return -INF


## Rente à água (o rasante que esfria o motor), como na ilha do Fagulha.
func agua_perto(p: Vector3) -> bool:
	var nivel := agua(p.x, p.z)
	var acima := p.y - nivel
	return nivel > -INF and acima < Ajustes.RASANTE_ALTURA and acima > -60.0


## Dentro de uma queda d'água? Nunca.
func na_cachoeira(_p: Vector3) -> bool:
	return false


## O ar do lugar: (frio, quente, vapor), de 0 a 1. Neutro por enquanto.
func clima(_p: Vector3) -> Vector3:
	return Vector3.ZERO


## A força da fonte quente em (x, z); 0 fora delas (sempre).
func fonte_em(_x: float, _z: float) -> float:
	return 0.0


## No Fagulha liga e desliga a colisão das árvores perto do robô. Aqui não há árvores.
func atualizar_colisao_arvores(_centro: Vector3, _forcar := false) -> void:
	pass


## Um rumo (yaw) livre a partir de `de`, para os testes andarem sem bater. No chão de teste, o -Z.
func rumo_livre(_de: Vector3, _metros: float) -> float:
	return 0.0
