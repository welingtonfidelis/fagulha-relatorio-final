class_name Num
extends RefCounted
## Os números de partida da Etapa 1 (doc §26) num lugar só, como o `config.ts` do Outpost 7: o balanceador e os
## testes mexem aqui. Tempos em segundos, distâncias em metros, custos em metal.

const CELULA := 2.0  # a grade da base é a mesma do enxame

# ---- a partida (doc §5.2, §13, §16)
const METAL_INICIAL := 300
const CALMA_PRIMEIRA := 600.0
const CALMA := 420.0
const AVISO := 60.0
const RESCALDO := 25.0  # o começo da calma que a tela chama de rescaldo
const HORDA_MAX := 240.0  # depois disso, quem sobrou recua
const SAIDA_RAIO := 210.0  # de onde a horda sai, a partir do módulo
const HORDA_INICIAL := 80
const HORDA_CRESCE := 1.15  # por ciclo (§13)
const HORDA_TETO := 600  # o teto do estágio 1
const BANDOS := 3  # a horda sai em bandos, uns segundos um do outro
const BANDO_INTERVALO := 5.0

# ---- o robô
const ROBO_VIDA := 120.0
const ROBO_SARA := 6.0  # vida por segundo, depois de SARA_ESPERA s sem levar mordida
const SARA_ESPERA := 5.0
const CORPO_CUSTO := 50  # o módulo imprime um corpo novo (§16)
const CORPO_TEMPO := 15.0

# ---- os prédios. `tam` em células (x, z); a vida é a do C++ (o enxame morde).
const PREDIOS := {
	"modulo": {"nome": "Módulo de pouso", "custo": 0, "vida": 2500.0, "tam": Vector2i(4, 4), "obra": 0.0},
	"muro": {"nome": "Muro", "custo": 3, "vida": 400.0, "tam": Vector2i(1, 1), "obra": 1.2},
	"portao": {"nome": "Portão", "custo": 15, "vida": 300.0, "tam": Vector2i(3, 1), "obra": 5.0},
	"torre": {"nome": "Torre leve", "custo": 45, "vida": 250.0, "tam": Vector2i(1, 1), "obra": 8.0},
	"extrator": {"nome": "Extrator", "custo": 60, "vida": 300.0, "tam": Vector2i(2, 2), "obra": 10.0},
}
const BASE_RAIO := 80.0  # até onde se constrói em volta do módulo (o extrator vai em qualquer jazida)
const MURO_MAX := 40  # células de muro numa linha só
const DEMOLIR_VOLTA := 0.5  # quanto do custo volta ao desmontar um prédio pronto
const CONSERTO := 0.02  # metal por ponto de vida consertado

# ---- o drone construtor
const DRONE_VEL := 16.0
const DRONE_ALTURA := 6.0

# ---- a torre leve
const TORRE_ALCANCE := 22.0
const TORRE_CADENCIA := 3.0  # tiros por segundo (com 6, quatro torres limpavam a horda antes do muro)
const TORRE_DANO := 0.55  # o corredor tem 1 de vida: dois tiros

# ---- o extrator e as jazidas
const EXTRATOR_RITMO := 0.5  # metal por segundo
const EXTRATOR_DEPOSITO := 60

# ---- os coletores (doc §9.1)
const COLETOR_CUSTO := 40
const COLETOR_OBRA := 8.0  # o módulo imprime um
const COLETOR_VIDA := 12.0
const COLETOR_VEL := 4.5
const COLETOR_VEL_CHEIO := 3.8
const COLETOR_CARGA := 15
const COLETOR_CARREGA := 3.0  # tempo parado no extrator
const COLETORES_MAX := 12
const COLETORES_INICIO := 2

# ---- a visão do drone (doc §8.1)
const DRONE_TEMPO := 0.25  # o tempo corre a 25%


## O tamanho da horda no ciclo `c` (0 é a primeira), no estágio 1.
static func horda(c: int) -> int:
	return mini(HORDA_TETO, roundi(HORDA_INICIAL * pow(HORDA_CRESCE, c)))


## A mistura de espécies no ciclo `c`: [corredores, saltadores, zumbidores]. O saltador entra no segundo ciclo
## e o zumbidor no quarto ("no fim do estágio 1", §13).
static func mistura(c: int) -> Array[int]:
	var total := horda(c)
	var salt := 0.0 if c < 1 else minf(0.25, 0.08 + 0.03 * (c - 1))
	var zumb := 0.0 if c < 3 else minf(0.15, 0.06 + 0.02 * (c - 3))
	var s := roundi(total * salt)
	var z := roundi(total * zumb)
	return [total - s - z, s, z]
