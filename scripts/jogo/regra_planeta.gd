class_name RegraPlaneta
extends Node
## A regra de cada planeta (doc §125, a K2): o bioma deixa de mudar só o ninho e muda um jeito de jogar.
##   deserto: de duas em duas hordas, uma tempestade de areia chega com a sirene: a névoa fecha e as torres
##     alcançam 30% menos enquanto ela dura;
##   floresta: as carcaças rendem 50% mais biomassa, mas o cheiro das que ficam no chão perto da base conta como
##     barulho (puxa a horda e a faz maior) até os coletores as recolherem;
##   alagado: os painéis rendem 40% menos e o geotérmico 40% mais;
##   gelo: longe de um prédio ligado, o robô sara a um terço.
## O relevo de sempre (o das baterias) não tem regra; os testes ligam uma com `forcar`.

const NOMES := {"deserto": "tempestades de areia", "floresta": "o cheiro das carcaças", "alagado": "sol fraco, chão quente",
	"gelo": "o frio que não sara"}
const TEXTOS := {
	"deserto": "de duas em duas hordas vem uma tempestade: as torres alcançam 30% menos enquanto ela dura",
	"floresta": "as carcaças rendem 50% mais biomassa, mas as que ficam no chão perto da base puxam a horda",
	"alagado": "os painéis rendem 40% menos e o geotérmico, 40% mais",
	"gelo": "longe de um prédio ligado, o robô sara a um terço",
}

static var forcar := ""  # testes: a regra de um planeta no relevo de sempre
static var atual: RegraPlaneta  # a da partida em curso

var jogo: Jogo
var tempestade := 0.0  # de 0 (sem) a 1 (cheia): a névoa e o alcance das torres vão juntos
var tempestades := 0  # quantas vieram (testes)
var sara_fator := 1.0  # o do robô agora (gelo)
var _tempestade_t := 0.0  # o que falta dela
var _ciclo_visto := -1
var _env: Environment
var _nevoa0 := 0.0
var _ceu0 := 0.0
var _sol0 := 1.0
var _conta := 0.0


static func qual() -> String:
	if forcar != "":
		return forcar
	return Mundo.atual.bioma if Mundo.atual != null else "padrao"


static func nome_de(bioma: String) -> String:
	return String(NOMES.get(bioma, ""))


static func texto_de(bioma: String) -> String:
	return String(TEXTOS.get(bioma, ""))


## A energia de um prédio do tipo `tipo` que rende ou gasta `e` (alagado: painel e geotérmico).
static func energia(tipo: String, e: int) -> int:
	if qual() == "alagado":
		if tipo == "painel":
			return roundi(e * Num.ALAGADO_PAINEL)
		if tipo == "geotermico":
			return roundi(e * Num.ALAGADO_GEOTERMICO)
	return e


## O alcance das torres agora, de 0,7 (tempestade cheia) a 1.
static func alcance() -> float:
	if atual == null or not is_instance_valid(atual):
		return 1.0
	return lerpf(1.0, Num.TEMPESTADE_ALCANCE, atual.tempestade)


## A biomassa de `n` carcaças recolhidas (floresta: 50% mais).
static func carga_bio(n: int) -> int:
	return roundi(n * Num.FLORESTA_CARGA) if qual() == "floresta" else n


## O barulho do cheiro das carcaças no chão perto de `centro` (floresta).
static func cheiro(sim: Object, centro: Vector3) -> float:
	if qual() != "floresta" or sim == null:
		return 0.0
	return minf(Num.CHEIRO_MAX, int(sim.carcacas_em(centro, Num.CHEIRO_RAIO)) * Num.CHEIRO_POR_CARCACA)


## O quanto o robô sara agora (gelo: a um terço longe de um prédio ligado).
static func sara() -> float:
	if atual == null or not is_instance_valid(atual):
		return 1.0
	return atual.sara_fator


## De duas em duas hordas, a partir da segunda: as pares ou as ímpares, pela semente do planeta.
static func tem_tempestade(ciclo: int, semente: int) -> bool:
	return ciclo >= 1 and (ciclo + semente) % 2 == 0


func _ready() -> void:
	atual = self
	for c in jogo.get_children():
		if c is WorldEnvironment:
			_env = (c as WorldEnvironment).environment
	if _env:
		_nevoa0 = _env.fog_density
		_ceu0 = _env.fog_sky_affect
	if jogo.sol:
		_sol0 = jogo.sol.light_energy


func _exit_tree() -> void:
	if atual == self:
		atual = null
	tempestade = 0.0
	aplicar()


func comecar_tempestade() -> void:
	_tempestade_t = Num.TEMPESTADE_DURA
	tempestades += 1
	jogo.hud_jogo.noticia("tempestade de areia chegando", "as torres vão alcançar 30% menos enquanto ela durar")


func parar_tempestade() -> void:
	_tempestade_t = 0.0


func _process(delta: float) -> void:
	var p := jogo.partida
	var r := qual()
	if r == "deserto" and p:
		if p.fase == Partida.Fase.AVISO and _ciclo_visto != p.ciclo:
			_ciclo_visto = p.ciclo
			if tem_tempestade(p.ciclo, Mundo.atual.semente if Mundo.atual else 7):
				comecar_tempestade()
		_tempestade_t = maxf(0.0, _tempestade_t - delta)
	else:
		_tempestade_t = 0.0
	var antes := tempestade
	tempestade = move_toward(tempestade, 1.0 if _tempestade_t > 0.0 else 0.0, delta / Num.TEMPESTADE_SOBE)
	if tempestade != antes:
		aplicar()
		if antes > 0.0 and tempestade == 0.0:
			jogo.hud_jogo.noticia("a tempestade passou", "as torres alcançam de novo")
	# o gelo: o robô perto de um prédio ligado? (duas vezes por segundo)
	_conta -= delta
	if _conta <= 0.0:
		_conta = 0.5
		sara_fator = 1.0 if r != "gelo" else (1.0 if _perto_de_ligado() else Num.GELO_SARA)


## A névoa, o céu, o sol e a areia pela força da tempestade agora.
func aplicar() -> void:
	if _env:
		_env.fog_density = _nevoa0 * lerpf(1.0, Num.TEMPESTADE_NEVOA, tempestade)
		_env.fog_sky_affect = lerpf(_ceu0, 0.85, tempestade)
	if jogo.sol and is_instance_valid(jogo.sol) and not ModoSonda.ligada:  # (na sonda, o `DiaNoite` cuida do sol)
		jogo.sol.light_energy = _sol0 * fator_sol()
	if jogo.paisagem and is_instance_valid(jogo.paisagem):
		jogo.paisagem.tempestade(tempestade)


## O quanto do sol passa pela tempestade agora (1 sem ela).
func fator_sol() -> float:
	return lerpf(1.0, Num.TEMPESTADE_SOL, tempestade)


func _perto_de_ligado() -> bool:
	if jogo.armadura == null or not is_instance_valid(jogo.armadura) or jogo.base == null:
		return true
	var a := jogo.armadura.global_position
	for q in jogo.base.predios:
		if not is_instance_valid(q) or q.caido or not q.pronto or q.tipo in ["muro", "portao"]:
			continue
		if q.tipo != "modulo" and (not q.na_rede or q.fator <= 0.0):
			continue
		var c := q.centro()
		var meio := maxf(q.tam.x, q.tam.y) * Num.CELULA * 0.5
		if Vector2(a.x - c.x, a.z - c.z).length() - meio <= Num.GELO_PERTO:
			return true
	return false
