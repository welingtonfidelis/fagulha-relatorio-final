class_name BandoNoite
extends Node
## Os bandos pequenos da noite (docs/PLANO-SONDA.md, P3; relatório §161). No caminho entre os lugares, de noite, de
## vez em quando um bando de 7 a 16 insetos nasce no escuro a `LONGE` m da sonda, de preferência atrás de onde a
## câmera olha, e vem atrás dela: um grito avisa, e a notícia diz de que lado. O tamanho e as espécies seguem o nível
## da área (a distância da base).
##
## - Só vem com a sonda andando pelo mapa: o drone guardado, sem a horda de um estudo, sem os drones de manutenção
##   chegando ou trabalhando, e a mais de `BASE_LIVRE` m da base.
## - O bando caça por um campo do enxame que segue a sonda (`definir_campo` a cada `SEGUE` s); perto, os insetos
##   vão direto nela, como numa onda.
## - Acaba quando não sobra nenhum inseto perto da sonda por `SOME` s, depois de `DURA` s, quando amanhece ou quando
##   ela foge para longe: os que sobraram recuam para o escuro. Se um estudo começa no meio, o bando entra na luta.
## - Com o projeto do cheiro de ninho (P4), o bando vem com metade dos insetos.
## - O grito do vigia na crista (P5, `Vigia`) chama um bando do lado dele (`chamar`).
## - No eclipse (que é noite) e no meio de uma tempestade (relatório §356, `Eventos.esconde`), os bandos saem também;
##   quando ela passa, os que sobraram recuam como no amanhecer.
## - Com uma migração passando (relatório §358, `Migracao`), não sai bando.

const PRIMEIRO := Vector2(35.0, 60.0)  # s depois de escurecer até o primeiro
const A_CADA := Vector2(70.0, 110.0)  # s entre um bando e o próximo
const LONGE := 75.0  # m da sonda: onde o bando nasce
const BASE_LIVRE := 120.0  # m da base: mais perto, não vem bando
const SEGUE := 4.0  # s entre uma atualização do campo e a próxima
const SOME := 8.0  # s sem inseto perto da sonda: o bando acabou
const PERTO := 90.0  # m: o que conta como perto da sonda
const DURA := 150.0
const TAMANHO := [7, 10, 13, 16]  # pelo nível da área
## A mistura pelo nível da área, na ordem do `EnxameNo.NOMES` (corredor, saltador, zumbidor, couraçado, cuspidor,
## rastejador, ferrão, escavador, vespa-bomba, matriz), pelos papéis da relatório §254: perto da base, rastejadores e
## poucos corredores; longe, mais corredores, o cuspidor e, na área 4, um couraçado. O zumbidor muda com o bioma
## (`ModoSonda.mistura`).
const MISTURA := [
	[0.25, 0.0, 0.0, 0.0, 0.0, 0.75, 0.0, 0.0, 0.0, 0.0],
	[0.35, 0.0, 0.08, 0.0, 0.0, 0.6, 0.0, 0.0, 0.0, 0.0],
	[0.5, 0.0, 0.1, 0.0, 0.05, 0.4, 0.0, 0.0, 0.0, 0.0],
	[0.5, 0.0, 0.12, 0.06, 0.08, 0.35, 0.0, 0.0, 0.0, 0.0],
]

var modo: ModoSonda
var ativo := false
var bandos := 0  # quantos vieram (as contas do bot)
var insetos := 0  # quantos insetos eles trouxeram
var _espera := -1.0
var _campo := -1
var _t := 0.0
var _vazio_t := 0.0
var _segue_t := 0.0
var _de := Vector3.ZERO


func comecar(m: ModoSonda) -> void:
	modo = m


func _sim() -> Object:
	var j := modo.jogo
	return j.enxame.sim if j.enxame and j.enxame.sim else null


func _physics_process(delta: float) -> void:
	if modo == null or modo.dia_noite == null or modo.jogo.partida.fase == Partida.Fase.FIM:
		return
	var sim := _sim()
	if sim == null:
		return
	if not hora_de_bando():
		if ativo:
			terminar("amanheceu")
		_espera = -1.0
		return
	if ativo:
		_vigiar(delta, sim)
		return
	if _espera < 0.0:
		_espera = randf_range(PRIMEIRO.x, PRIMEIRO.y)
	if not pode():
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = randf_range(A_CADA.x, A_CADA.y)
		soltar()


## O escuro em que os bandos saem: a noite (e o eclipse) ou o meio de uma tempestade (relatório §356, `Eventos`).
func hora_de_bando() -> bool:
	if modo.dia_noite.noite():
		return true
	return modo.eventos != null and modo.eventos.esconde()


## A sonda está andando pelo mapa, sem nada acontecendo?
func pode() -> bool:
	var c := modo.corpo
	if c == null or c.destruido or modo.luta or modo.estado != ModoSonda.Drone.GUARDADO:
		return false
	if modo.manut == ModoSonda.Manut.INDO or modo.manut == ModoSonda.Manut.CONSERTANDO:
		return false
	if modo.eventos and modo.eventos.migracao and modo.eventos.migracao.ativa():
		return false  # (uma migração passando, relatório §358)
	var p := modo.onde()
	return Vector2(p.x, p.z).length() > BASE_LIVRE


## O nível da área onde a sonda está (o mesmo dos lugares: pela distância da base).
func nivel_aqui() -> int:
	var p := modo.onde()
	return clampi(1 + int((Vector2(p.x, p.z).length() - 60.0) / 100.0), 1, 4)


## Um bando chamado (o grito do vigia na crista, P5): vem do lado de `de`, se a noite e a calma deixam. O próximo
## bando de sempre espera de novo.
func chamar(de: Vector3) -> bool:
	if ativo or modo.dia_noite == null or not hora_de_bando() or not pode():
		return false
	var c := modo.onde()
	var rumo := Vector3(de.x - c.x, 0, de.z - c.z)
	if rumo.length() < 1.0:
		return false
	soltar(rumo.normalized())
	_espera = randf_range(A_CADA.x, A_CADA.y)
	return ativo


## Um bando nasce no escuro, atrás de onde a câmera olha (ou de um lado), e vem atrás da sonda. Com `rumo`, nasce
## desse lado.
func soltar(rumo := Vector3.ZERO) -> void:
	var sim := _sim()
	if sim == null:
		return
	var c := modo.onde()
	var cam := modo.jogo.camera.cam if modo.jogo.camera else null
	var frente := -cam.global_basis.z if cam else -modo.corpo.andador.global_basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var de := Vector3.INF
	var dir := Vector3.ZERO
	var m := TerrenoTeste.mundo()
	for tentativa in 10:
		var giro := PI + randf_range(-1.1, 1.1) * (1.0 + tentativa * 0.15)  # atrás, abrindo a cada tentativa
		dir = frente.rotated(Vector3.UP, giro)
		if rumo != Vector3.ZERO:
			dir = rumo.rotated(Vector3.UP, randf_range(-0.25, 0.25) * (1.0 + tentativa * 0.5))  # do lado de quem chamou
		var p := c + dir * LONGE
		var r := Vector2(p.x, p.z).length()
		if r < minf(m.raio_serra(p.x, p.z) - 15.0, Num.TERRITORIO - 20.0) and r > 90.0:
			de = p
			break
	if not de.is_finite():
		return
	de.y = TerrenoTeste.altura(de.x, de.z)
	var nv := nivel_aqui()
	var n: int = TAMANHO[nv - 1]
	if modo.compradas.has("cheiro"):
		n = maxi(2, roundi(n * ModoSonda.CHEIRO))  # o cheiro de ninho (P4): o bando vem menor
	_campo = sim.novo_campo(PackedVector3Array([c]), c, 6.0)
	var onda: int = sim.nova_onda(de, _campo)
	var mist: Array = ModoSonda.mistura(MISTURA[nv - 1])
	var soltos := 0
	var vindas: Array[int] = []
	for esp in mist.size():
		var k := roundi(n * float(mist[esp]))
		if k > 0:
			sim.soltar_frente(k, de, Vector3(-dir.z, 0, dir.x), 14.0, 8.0, esp)
			soltos += k
			vindas.append(esp)
	sim.investir(onda)
	modo.apresentar(vindas)
	ativo = true
	bandos += 1
	insetos += soltos
	_t = 0.0
	_vazio_t = 0.0
	_segue_t = SEGUE
	_de = de
	Som.toque3d(modo, Som.variacao("inseto_grito", 2), de, 4.0, 30.0, 260.0)
	var na_tempestade := not modo.dia_noite.noite()  # (no meio de uma tempestade de dia, relatório §356)
	modo.jogo.hud_jogo.noticia(modo.eventos.titulo_bando() if na_tempestade and modo.eventos else "um bando no escuro",
		"vem %s · %d insetos" % [_lado(dir, frente), soltos], "ar" if na_tempestade else "lua", HudJogo.VER)
	print("SONDA: bando à noite: %d insetos (nível %d) a %d m, %s" % [soltos, nv, roundi(LONGE), _lado(dir, frente)])


## "de trás", "pela esquerda", "pela direita" ou "pela frente", em relação à câmera.
static func _lado(dir: Vector3, frente: Vector3) -> String:
	var f := dir.dot(frente)
	if f < -0.5:
		return "de trás"
	if f > 0.5:
		return "pela frente"
	return "pela direita" if frente.cross(dir).y < 0.0 else "pela esquerda"


func _vigiar(delta: float, sim: Object) -> void:
	if modo.luta:
		# um estudo começou com o bando em volta: ele entra na luta (o campo do estudo cuida dele)
		ativo = false
		_campo = -1
		return
	_t += delta
	var c := modo.onde()
	_segue_t -= delta
	if _segue_t <= 0.0 and _campo >= 0:
		_segue_t = SEGUE
		sim.definir_campo(_campo, PackedVector3Array([c]))
	if int(sim.contar(c, PERTO)) == 0:
		_vazio_t += delta
	else:
		_vazio_t = 0.0
	if _vazio_t >= SOME:
		terminar("sumiu")
	elif _t >= DURA:
		terminar("tempo")
	elif modo.corpo == null or modo.corpo.destruido:
		terminar("o corpo caiu")


## O bando acaba: os que sobraram recuam para o escuro, para longe da sonda e da base.
func terminar(por: String) -> void:
	ativo = false
	var sim := _sim()
	if sim and not modo.luta:
		var c := modo.onde()
		var fora := Vector3(c.x, 0.0, c.z)
		fora = fora.normalized() if fora.length() > 1.0 else Vector3.FORWARD
		sim.recuar(c + fora * 160.0)
		if _campo >= 0:
			sim.definir_campo(_campo, PackedVector3Array())
	_campo = -1
	print("SONDA: o bando acabou (%s)" % por)
