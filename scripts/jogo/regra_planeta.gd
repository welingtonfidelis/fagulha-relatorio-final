class_name RegraPlaneta
extends RefCounted
## A regra de cada planeta (doc §125, a K2): o bioma muda um jeito de jogar. Na sonda sobram duas:
##   floresta: as carcaças que os coletores trazem rendem 50% mais biomassa;
##   alagado: os painéis rendem 40% menos e o geotérmico 40% mais.
## A tempestade de areia do deserto (que chegava com a sirene), o cheiro das carcaças da floresta (o barulho que
## puxava a horda) e o frio do gelo (o robô sarava menos) eram do jogo antigo e saíram na limpeza do relatório §162;
## os nomes delas ainda aparecem no menu (`nome_de`).

const NOMES := {"deserto": "tempestades de areia", "floresta": "o cheiro das carcaças", "alagado": "sol fraco, chão quente",
	"gelo": "o frio que não sara"}


static func qual() -> String:
	return Mundo.atual.bioma if Mundo.atual != null else "padrao"


static func nome_de(bioma: String) -> String:
	return String(NOMES.get(bioma, ""))


## A energia de um prédio do tipo `tipo` que rende ou gasta `e` (alagado: painel e geotérmico).
static func energia(tipo: String, e: int) -> int:
	if qual() == "alagado":
		if tipo == "painel":
			return roundi(e * Num.ALAGADO_PAINEL)
		if tipo == "geotermico":
			return roundi(e * Num.ALAGADO_GEOTERMICO)
	return e


## A biomassa de `n` carcaças recolhidas (floresta: 50% mais).
static func carga_bio(n: int) -> int:
	return roundi(n * Num.FLORESTA_CARGA) if qual() == "floresta" else n
