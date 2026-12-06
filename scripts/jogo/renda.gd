class_name Renda
extends RefCounted
## O que entrou de cada recurso no último minuto de jogo (doc §101, a G2), para a tela mostrar "+45/min" do lado do
## saldo. Conta só a entrada: o que a `Partida` gastou (`Partida.gasto`) volta para a conta, assim uma obra paga no
## mesmo segundo em que um coletor entrega não esconde a entrega.

const RECURSOS := ["metal", "biomassa", "dados"]
const PASSO := 2.0  # s de jogo de cada amostra
const JANELA := 60.0  # s de jogo da conta
const MINIMO := 10.0  # s de jogo antes de mostrar a conta (com menos, ela salta demais)

var _antes := {}  # recurso -> [saldo, gasto] da última amostra
var _baldes := {}  # recurso -> as entradas de cada passo, do mais velho ao mais novo
var _t := 0.0
var _vivo := 0.0  # s de jogo já na conta (até a JANELA)


## Chamado a cada quadro com o tempo de jogo.
func amostrar(partida: Partida, dt: float) -> void:
	_t += dt
	if _t < PASSO:
		return
	_t -= PASSO
	_vivo = minf(JANELA, _vivo + PASSO)
	for k: String in RECURSOS:
		var v := int(partida.get(k))
		var g := int(partida.gasto.get(k, 0))
		var a: Array = _antes.get(k, [v, g])
		_antes[k] = [v, g]
		var b: Array = _baldes.get_or_add(k, [])
		b.append(maxi(0, (v - int(a[0])) + (g - int(a[1]))))
		while b.size() > int(JANELA / PASSO):
			b.pop_front()


## O que entrou por minuto (de jogo), ou -1 se ainda não há conta.
func por_minuto(k: String) -> int:
	if _vivo < MINIMO:
		return -1
	var soma := 0
	for n: int in _baldes.get(k, []):
		soma += n
	return roundi(float(soma) * 60.0 / _vivo)


## Recomeça a conta (a volta de um save, o jogo novo).
func zerar() -> void:
	_antes.clear()
	_baldes.clear()
	_t = 0.0
	_vivo = 0.0
