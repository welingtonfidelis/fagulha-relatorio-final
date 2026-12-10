class_name Vibra
extends RefCounted
## A vibração do controle: cada pancada dá um tranco próprio. `fraco` é o motor leve (zumbido) e `forte` o motor
## pesado (pancada), de 0 a 1. Uso: `Vibra.tranco("golpe_chao")`.

const AJUSTE := {
	# tranco: [fraco, forte, segundos]
	"golpe_chao": [0.7, 1.0, 0.5],  # uma batida pesada no chão
	"descarga": [1.0, 0.45, 0.45],  # a descarga da sonda (□ / X, `Pilotagem._descarregar`): o zumbido da corrente
}

## Para os testes: o nome de cada tranco, na ordem.
static var registro: Array[String] = []
## A pausa ou as opções podem desligar.
static var ligada := true
## A força (o ajuste do jogador, doc §91): multiplica os dois motores; 0 é desligada.
static var forca := 1.0


static func tranco(nome: String) -> void:
	registro.append(nome)
	if not ligada or forca <= 0.0:
		return
	var a: Array = AJUSTE[nome]
	for c in Input.get_connected_joypads():
		Input.start_joy_vibration(c, a[0] * forca, a[1] * forca, a[2])
