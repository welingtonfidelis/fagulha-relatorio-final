class_name Montagem
extends RefCounted
## As seis linhas do cilindro de montagem (doc §6.3), cada uma com três níveis, e os números do robô que elas
## mudam: vida e blindagem (chassi), as peças de voo do Fagulha (motor e dissipador, pelas `Melhorias`), as
## armas na roda (encaixes), o escâner (sensores) e o corpo novo (cópia). Cada linha pede o projeto dela aberto
## (`Pesquisa`) e metal e biomassa por nível.

const MAX := 3

static var niveis := {}  # linha -> 0 a 3


static func nivel(linha: String) -> int:
	return int(niveis.get(linha, 0))


static func vida_max() -> float:
	return float(Num.CHASSI_VIDA[nivel("chassi")])


static func blindagem_max() -> float:
	return float(Num.CHASSI_BLINDAGEM[nivel("chassi")])


static func encaixes() -> int:
	return int(Num.ENCAIXES[nivel("encaixes")])


## O preço do corpo novo (doc §128, a K5): a base mais o chassi, com o desconto da cópia.
static func corpo_custo() -> int:
	return roundi((Num.COPIA_BASE + int(Num.CORPO_CHASSI[nivel("chassi")])) * float(Num.COPIA_FATOR[nivel("copia")]))


static func corpo_tempo() -> float:
	return float(Num.COPIA_TEMPO[nivel("copia")]) + float(Num.CORPO_CHASSI_TEMPO[nivel("chassi")])


static func escaner_alcance() -> float:
	return float(Num.ESCANER_ALCANCE[nivel("sensores")])


## Os sensores 2: todos os lugares não lidos na bússola do alto, não só os de perto (doc §36).
static func bussola() -> bool:
	return nivel("sensores") >= 2


static func leitura() -> float:
	return Num.SENSORES_FINO if nivel("sensores") >= 3 else 1.0


## O custo do próximo nível da linha ({"metal", "bio"}), ou vazio se ela já está no topo.
static func custo(linha: String) -> Dictionary:
	var n := nivel(linha)
	return {} if n >= MAX else (Num.LINHA_CUSTO[n] as Dictionary)


## O que o próximo nível faz, em poucas palavras.
static func texto(linha: String) -> String:
	var n := nivel(linha)
	return "no topo" if n >= MAX else String(Num.LINHA_TEXTO[linha][n])


static func subir(linha: String) -> void:
	niveis[linha] = mini(MAX, nivel(linha) + 1)
	aplicar()


## As peças do Fagulha que o motor e o dissipador vestem (`Melhorias` lê `instaladas`); saem do nível, então um save
## antigo com as asas passa a ter os jatos de salto (doc §138).
static func aplicar() -> void:
	var pecas: Array = []
	for k in nivel("motor"):
		pecas.append(Num.MOTOR_PECAS[k])
	for k in nivel("dissipador"):
		pecas.append(Num.DISSIPADOR_PECAS[k])
	Melhorias.instaladas = pecas
	Melhorias.achadas = []


static func zerar() -> void:
	niveis = {}
	aplicar()


static func retrato() -> Dictionary:
	return niveis.duplicate()


static func restaurar(r: Dictionary) -> void:
	niveis = r.duplicate()
	aplicar()
