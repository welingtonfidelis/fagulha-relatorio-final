class_name Ambiente
extends Node
## O som de cada planeta (doc §115, a I1): um laço contínuo pelo bioma (o vento seco do deserto, a chuva e a água
## do alagado, o vento fino do gelo, a floresta viva), mais forte longe da base, e sons soltos que tocam de uns
## lugares ao acaso do mapa (pedras rolando, um uivo, bolhas, gotas, o gelo rachando e rangendo, um bicho chamando,
## um galho). Na horda o ambiente se cala. Os WAV saem de tools/sons_bloco_i.py.

const PERTO_DB := -24.0  # na base (as máquinas e as torres cobrem o vento)
const LONGE_DB := -12.0  # a `LONGE` m da base ou mais
const LONGE := 160.0
const CALADO_DB := -50.0  # na horda
const CALAR := 5.0  # segundos para calar quando a horda começa
const VOLTAR := 14.0  # segundos para voltar depois da horda (e no começo da partida)
const LUGARES := 5  # de onde os sons soltos tocam
const LUGAR_DIST := Vector2(60.0, 420.0)  # m da base
const SOLTO_A_CADA := Vector2(6.0, 16.0)  # segundos entre dois soltos
const SOLTO_OUVE := 150.0  # m: um lugar mais longe que isso de quem ouve não toca
const SOLTO_DB := -4.0
const SOLTOS := {
	"deserto": ["amb_deserto_pedras", "amb_deserto_uivo"],
	"alagado": ["amb_alagado_bolhas", "amb_alagado_gota"],
	"gelo": ["amb_gelo_estalo", "amb_gelo_rangido"],
	"floresta": ["amb_floresta_canto", "amb_floresta_galho"],
}

var partida: Partida
## () -> Vector3: onde está quem ouve (a sonda, `Jogo.onde`).
var ouvinte: Callable
## () -> float: a rajada do vento agora, de 0,3 a 1 (`Paisagem.rajada`, relatório §245): o laço sobe e desce com ela.
var rajada: Callable
## A tempestade do planeta agora, de 0 a 1 (relatório §356, `Eventos`): o laço sobe `tempestade_db` e não se cala de
## todo na horda.
var tempestade := 0.0
var tempestade_db := 6.0
var centro := Vector3.ZERO  # o meio da base
var bioma := "deserto"
var lugares: Array[Vector3] = []
var soltos_tocados := 0  # testes
var calado := false  # testes: calado pela horda
var db := CALADO_DB  # o volume de agora do laço
var _laco: AudioStreamPlayer
var _solto_t := 4.0
var _rng := RandomNumberGenerator.new()


## `altura(x, z)` dá o chão; o "padrao" (a poeira dos testes) toca o deserto.
func montar(p: Partida, bioma_: String, centro_: Vector3, semente: int, altura: Callable) -> void:
	partida = p
	bioma = bioma_ if SOLTOS.has(bioma_) else "deserto"
	centro = centro_
	_rng.seed = hash([semente, "ambiente"])
	lugares.clear()
	for k in LUGARES:
		var a := TAU * (k + _rng.randf_range(0.1, 0.9)) / LUGARES  # um por fatia, para não juntarem num lado
		# o primeiro fica perto da base, para a sonda ouvir logo; os outros, por todo o mapa
		var d := _rng.randf_range(LUGAR_DIST.x, 140.0 if k == 0 else LUGAR_DIST.y)
		var q := centro + Vector3(sin(a), 0, cos(a)) * d
		q.y = float(altura.call(q.x, q.z)) + 1.0
		lugares.append(q)
	_laco = AudioStreamPlayer.new()
	_laco.name = "AmbienteLaco"
	_laco.stream = Som.laco_stream("amb_%s_loop" % bioma)
	_laco.volume_db = CALADO_DB
	_laco.bus = Preferencias.bus("ambiente")
	add_child(_laco)
	_laco.play(_rng.randf() * 9.0)


func _onde() -> Vector3:
	if ouvinte.is_valid():
		var p: Vector3 = ouvinte.call()
		if p.is_finite():
			return p
	return centro


## O volume que o laço busca: calado na horda; fora dela, mais forte longe da base.
func alvo_db() -> float:
	if partida and partida.fase == Partida.Fase.HORDA:
		return CALADO_DB
	var p := _onde()
	var k := clampf(Vector2(p.x - centro.x, p.z - centro.z).length() / LONGE, 0.0, 1.0)
	return lerpf(PERTO_DB, LONGE_DB, k)


func _process(delta: float) -> void:
	if _laco == null:
		return
	var alvo := alvo_db()
	calado = alvo <= CALADO_DB
	var vel := (LONGE_DB - CALADO_DB) / (CALAR if alvo < db else VOLTAR)
	db = move_toward(db, alvo, vel * delta)
	var r := float(rajada.call()) if rajada.is_valid() else 1.0
	_laco.volume_db = maxf(db, lerpf(CALADO_DB, PERTO_DB, tempestade)) + lerpf(-4.0, 1.5, inverse_lerp(0.3, 1.0, r)) + tempestade_db * tempestade
	_laco.pitch_scale = lerpf(0.96, 1.04, inverse_lerp(0.3, 1.0, r)) + 0.04 * tempestade
	if calado or db < PERTO_DB - 6.0:
		return
	_solto_t -= delta
	if _solto_t > 0.0:
		return
	_solto_t = _rng.randf_range(SOLTO_A_CADA.x, SOLTO_A_CADA.y)
	var p := _onde()
	var perto: Array[Vector3] = []
	for q in lugares:
		if q.distance_to(p) < SOLTO_OUVE:
			perto.append(q)
	if perto.is_empty():
		return
	var q := perto[_rng.randi() % perto.size()]
	var nomes: Array = SOLTOS[bioma]
	Som.toque3d(self, String(nomes[_rng.randi() % nomes.size()]), q, SOLTO_DB, 30.0, SOLTO_OUVE + 40.0)
	soltos_tocados += 1
