class_name Medidor
extends Node
## O medidor (relatório §199, o do Fagulha de antes): F3, ou L1 e R1 juntos por 2 s no controle, mostra no alto à
## esquerda o fps e o que ajuda a contar um defeito: onde a sonda está e para onde olha, como anda, se esbarrou, o
## drone, a luta, o lugar mais perto, o planeta e a hora. Ao abrir, as mesmas linhas vão para o log
## (`user://logs/godot.log`, "MEDIDOR:"), para ler depois.

const ACORDE := 2.0  # s segurando L1 e R1 juntos
const NOMES_DRONE := ["guardado", "saindo", "estudando", "voltando", "para a base", "na base", "caiu", "lendo"]

static var _acorde := false
static var _acorde_quadro := -1

var jogo: Jogo
var _segura := 0.0
var _feito := false
var _antes_us := 0
var _linhas_t := 0.0


## L1 e R1 apertados juntos: vale desde que os dois estão apertados até soltar os dois, para o morteiro e os foguetes
## não agirem no meio (nem ao soltar um antes do outro).
static func acorde() -> bool:
	var q := Engine.get_process_frames()
	if q != _acorde_quadro:
		_acorde_quadro = q
		var l := Input.is_action_pressed("roda")
		var r := Input.is_action_pressed("granada")
		if l and r:
			_acorde = true
		elif not l and not r:
			_acorde = false
	return _acorde


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	HudTeste.canto_y = 290.0  # (em cima à esquerda ficam a experiência, o relógio e os avisos)


## Liga ou desliga (o F3 e o acorde).
func alternar() -> void:
	HudTeste.canto = not HudTeste.canto
	if HudTeste.canto:
		_preencher()
		print("MEDIDOR: %d fps\nMEDIDOR: %s" % [roundi(Performance.get_monitor(Performance.TIME_FPS)), "\nMEDIDOR: ".join(HudTeste.linhas.values())])
	else:
		HudTeste.linhas.clear()


func _process(_delta: float) -> void:
	# (no tempo de verdade: a roda das armas desacelera o jogo)
	var agora := Time.get_ticks_usec()
	var real := clampf((agora - _antes_us) / 1e6, 0.0, 0.1)
	_antes_us = agora
	if Input.is_action_pressed("roda") and Input.is_action_pressed("granada"):
		_segura += real
		if _segura >= ACORDE and not _feito:
			_feito = true
			alternar()
	else:
		_segura = 0.0
		if not acorde():
			_feito = false
	if HudTeste.canto:
		_linhas_t -= real
		if _linhas_t <= 0.0:
			_linhas_t = 0.25
			_preencher()


func _preencher() -> void:
	var l := HudTeste.linhas
	l.clear()
	var so := jogo.sonda_no if jogo else null
	if so == null:
		return
	var mundo := Mundo.atual
	var c := so.corpo
	if c and not c.destruido:
		var an := c.andador
		var p := an.global_position
		var f := -an.global_basis.z
		var rumo := wrapf(rad_to_deg(atan2(f.x, -f.z)), 0.0, 360.0)  # (como a bússola: norte -Z, leste +X)
		l["pos"] = "posição %.1f, %.1f, %.1f · rumo %d° · chão %.1f m" % [p.x, p.y, p.z, roundi(rumo), TerrenoTeste.altura(p.x, p.z)]
		l["anda"] = "%.1f m/s · comando %.1f, %.1f · giro %d°/s" % [an.vel.length(), an.comando.x, an.comando.y, roundi(rad_to_deg(an.giro))]
		var livre := "—" if not c._livre.is_finite() else "%.1f m" % Vector2(c._livre.x - p.x, c._livre.z - p.z).length()
		l["esbarra"] = "esbarrões %d · encostado %s · saindo de dentro %s · ponto livre a %s" % [c.esbarroes,
			"sim" if c._bate(p) else "não", "sim" if c._comecou_preso else "não", livre]
		l["solta"] = "soltura: %d pulos · rastro de %d lugares" % [c.soltas, c._rastro.size()]
		l["vida"] = "corpo %d de %d · drone %s" % [roundi(c.vida), roundi(c.vida_max), _drone(so)]
		if so.cenarios:
			l["testes"] = Cenarios.ajuda()
	else:
		l["vida"] = "sem corpo · drone %s" % _drone(so)
	var vivos := -1
	if jogo.enxame and jogo.enxame.sim:
		vivos = int(jogo.enxame.sim.vivos())
	l["luta"] = "luta %s · calma %s · menu %s · %d insetos vivos" % ["sim" if so.luta else "não", "sim" if so.calma() else "não",
		"sim" if so.menu else "não", vivos]
	var lp := so.lugar_mais_perto()
	if not lp.is_empty():
		l["lugar"] = "lugar mais perto: %s (%s, id %d) a %d m" % [String(lp.get("nome", "?")), String(lp.get("tipo", "?")),
			int(lp.get("id", -1)), roundi(so._dist(lp["pos"]))]
	if mundo:
		var h := so.dia_noite.hora if so.dia_noite else 0.0
		l["planeta"] = "%s (%s) · semente %d · hora %.2f %s · %d min no planeta" % [mundo.nome, mundo.bioma, mundo.semente, h,
			"noite" if so.dia_noite and so.dia_noite.noite() else "dia", roundi(so._t / 60.0)]
	if so.travessia:
		l["musica"] = so.travessia.estado()
	if so.eventos:
		l["eventos"] = so.eventos.estado()
	l["xp"] = "experiência %d · instaladas: %s" % [so.xp, ", ".join(so.compradas) if not so.compradas.is_empty() else "nenhuma"]


func _drone(so: ModoSonda) -> String:
	var e := int(so.estado)
	var nome: String = NOMES_DRONE[e] if e >= 0 and e < NOMES_DRONE.size() else str(e)
	return "%s, %d de %d" % [nome, roundi(so.drone.vida), roundi(so.drone.vida_max)] if so.drone else nome
