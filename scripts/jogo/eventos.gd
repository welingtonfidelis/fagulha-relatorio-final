class_name Eventos
extends Node
## Os eventos do planeta (relatório §356; a ideia 6, escolhida por ele em 2026-12-18): de vez em quando o planeta muda
## a partida por uns minutos. O aviso vem `AVISO` s antes, na notícia e no rádio.
##
## - **eclipse** (só de dia, com o sol alto e tempo até o pôr do sol): uma lua escura passa na frente do sol e, por uns
##   100 s, é noite (`DiaNoite.eclipse`): o escuro, as luzes da sonda, os bandos da noite e os lugares da noite abertos.
##   Não conta como noite para a história (sem a fala da noite nem a conta das noites).
## - **tempestade** (de dia ou de noite), uma por bioma: areia no deserto, nevasca no gelo, temporal no alagado, névoa
##   de esporos na floresta. A névoa fecha a vista (a 40 m, uns 2/3 somem), o sol baixa, o vento e o clima sobem
##   (`Paisagem.tempestade`, `Ambiente.tempestade`) e, no meio dela, os bandos saem como de noite (`BandoNoite`).
## - **tempestade elétrica** (relatório §357; de dia ou de noite, em todo bioma): o céu fecha escuro, mas a vista fica;
##   os raios caem em volta da sonda (`Raios`: o aviso no chão, o raio, o clarão, o trovão e o estrago na sonda e nos
##   insetos), e a bússola falha (`interferencia`: chuvisco e os marcadores somem aos trancos). Sem bandos.
## - **migração** (relatório §358; de dia ou de noite, em todo bioma, quando cabe um caminho longe da base): um bando
##   grande atravessa a região a uns 55 m da sonda (`Migracao`). Longe, passa; ferido ou de perto, vira e vem atrás dela.
## - O primeiro vem de 15 a 25 min depois de a sonda descer (`PRIMEIRO`); depois, um a cada 15 a 25 min (`A_CADA`),
##   contados do fim do outro (§356.1, pedido dele: "as tempestades também nao podem ser frequentes"). O relógio só
##   anda com a sonda viva, fora da gruta; um evento não é avisado com ela lá dentro.
## - O eclipse é raro (§356.1: "se acontecer com frequencia vai ser algo comum"): só depois de `ECLIPSE_PAUSA` s de
##   relógio desde a descida ou o último eclipse, e aí, quando cabe, 1 chance em 3 (`ECLIPSE_CHANCE`). Nos outros, vem
##   uma das duas tempestades ou a migração, ao acaso, de preferência um que não veio da última vez.
## - Nos cenários de teste dele (`Cenarios`), abrir o medidor traz o próximo em uns 20 s mais o aviso, sem a raridade:
##   o eclipse (se cabe), a tempestade, a elétrica e a migração vêm em roda. O medidor mostra o relógio. `--evento=eclipse` ou `--evento=tempestade` traz esse logo, para ver. Nos bots (`--foto-sonda`), só
##   vem o que o bot pede (`forcar`).

const PRIMEIRO := Vector2(900.0, 1500.0)  # s: o primeiro da descida (15 a 25 min)
const A_CADA := Vector2(900.0, 1500.0)  # s entre o fim de um e o aviso do próximo (15 a 25 min)
const ECLIPSE_PAUSA := 2700.0  # s de relógio (45 min) antes de um eclipse poder vir, desde a descida ou o último
const ECLIPSE_CHANCE := 1.0 / 3.0
const AVISO := 40.0
const TESTE := 20.0  # s até o aviso, com o medidor aberto nos cenários
const SOL_ALTO := 0.3  # a elevação mínima do sol (`DiaNoite.elevacao`) para um eclipse
const FOLGA := 120.0  # s de dia que sobram depois do eclipse (o aviso da noite, a 60 s, não cola no "o sol voltou")
## As fases de cada um: entra, cheio, sai (s).
const TEMPOS := {"eclipse": Vector3(15.0, 90.0, 15.0), "tempestade": Vector3(20.0, 120.0, 25.0),
	"eletrica": Vector3(15.0, 100.0, 20.0), "migracao": Vector3(1.0, 200.0, 1.0)}
## A tempestade elétrica, igual em todo bioma: o céu escuro, a vista quase toda, metade do vento.
const ELETRICA := {"nome": "tempestade elétrica", "passou": "a tempestade elétrica passou", "nevoa": 0.007,
	"cor": Color(0.3, 0.31, 0.38), "sol": 0.3, "db": 3.0, "vento": 0.5}
## A tempestade de cada bioma: o nome, a frase do fim, a notícia do bando que sai nela, a névoa no meio dela (a
## densidade), a cor, quanto do sol passa e quantos dB o som do planeta sobe.
const TEMPESTADES := {
	"deserto": {"nome": "tempestade de areia", "passou": "a tempestade de areia passou", "bando": "um bando na areia",
		"nevoa": 0.026, "cor": Color(0.62, 0.46, 0.32), "sol": 0.4, "db": 6.0},
	"gelo": {"nome": "nevasca", "passou": "a nevasca passou", "bando": "um bando na nevasca", "nevoa": 0.03,
		"cor": Color(0.82, 0.86, 0.92), "sol": 0.5, "db": 6.0},
	"alagado": {"nome": "temporal", "passou": "o temporal passou", "bando": "um bando no temporal", "nevoa": 0.02,
		"cor": Color(0.34, 0.38, 0.41), "sol": 0.3, "db": 5.0},
	"floresta": {"nome": "névoa de esporos", "passou": "a névoa de esporos passou", "bando": "um bando na névoa",
		"nevoa": 0.022, "cor": Color(0.36, 0.6, 0.52), "sol": 0.45, "db": 2.0},
}
const COR_ECLIPSE := Color(0.95, 0.7, 0.45)
const COR_TEMPESTADE := Color(0.85, 0.8, 0.7)
const COR_ELETRICA := Color(0.72, 0.82, 1.0)
const COR_MIGRACAO := Color(0.95, 0.52, 0.42)

enum Fase { ESPERA, AVISO, ENTRA, CHEIO, SAI }

var modo: ModoSonda
var fase := Fase.ESPERA
var qual := ""  # "eclipse" ou "tempestade", do aviso ao fim
var ultimo := ""
var t := 0.0  # s até a próxima fase (na espera, até o aviso)
var forca := 0.0  # 0 a 1: quanto dele vale agora
var feitos: Array[String] = []  # testes
var _bioma := ""
var _rapido := 1.0  # testes: as fases mais curtas
var _medidor_antes := false
var _sem_eclipse := 0.0  # s de relógio desde a descida ou o último eclipse
var _teste_vez := false  # o próximo veio pelo medidor dos cenários: sem a raridade
var raios: Raios
var migracao: Migracao
var _escuro_antes := false


func comecar(m: ModoSonda) -> void:
	modo = m
	_bioma = TerrenoTeste.mundo().bioma
	t = randf_range(PRIMEIRO.x, PRIMEIRO.y)
	if "--foto-sonda" in OS.get_cmdline_user_args():
		t = INF  # (os bots não sorteiam eventos: só o que pedem)
	raios = Raios.new()
	raios.name = "Raios"
	raios.modo = m
	add_child(raios)
	migracao = Migracao.new()
	migracao.name = "Migracao"
	add_child(migracao)
	migracao.comecar(m)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--evento="):
			forcar(a.trim_prefix("--evento="))


## Os eventos valem neste planeta? (o de teste não tem.)
func valem() -> bool:
	return TEMPESTADES.has(_bioma)


## Avisa `tipo` agora; com `rapido`, o aviso e as fases duram `rapido` vezes o normal (testes).
func forcar(tipo: String, rapido := 1.0) -> void:
	_rapido = rapido
	_avisar(tipo)


func _process(delta: float) -> void:
	if modo == null or modo.dia_noite == null or not valem():
		return
	if modo.jogo.partida.fase == Partida.Fase.FIM:
		_aplicar(0.0)
		return
	_teste()
	if _pode():
		_sem_eclipse += delta
	if fase == Fase.ESPERA:
		if not _pode():
			return
		t -= delta
		if t <= 0.0:
			_avisar(_escolher())
		return
	t -= delta
	var tempos: Vector3 = TEMPOS[qual] * _rapido
	match fase:
		Fase.AVISO:
			if t <= 0.0:
				fase = Fase.ENTRA
				t = tempos.x
				print("EVENTOS: começou: %s" % qual)
				if qual == "migracao" and not migracao.soltar():
					print("EVENTOS: a migração não nasceu (luta ou sonda caída)")
		Fase.ENTRA:
			forca = clampf(1.0 - t / tempos.x, 0.0, 1.0)
			if t <= 0.0:
				fase = Fase.CHEIO
				t = tempos.y if qual != "migracao" else float(TEMPOS[qual].y)  # (a migração acaba quando ela passa)
				forca = 1.0
		Fase.CHEIO:
			if qual == "migracao":
				if not migracao.ativa():
					t = 0.0  # (ela passou, se dispersou ou ficou com uma luta)
				elif t <= 0.0:
					migracao.terminar("tempo")
			if t <= 0.0:
				fase = Fase.SAI
				t = tempos.z
				_fim()
		Fase.SAI:
			forca = clampf(t / tempos.z, 0.0, 1.0)
			if t <= 0.0:
				forca = 0.0
				fase = Fase.ESPERA
				feitos.append(qual)
				ultimo = qual
				qual = ""
				_rapido = 1.0
				t = randf_range(A_CADA.x, A_CADA.y)
	_aplicar(forca)
	if qual == "eclipse":
		var escuro := modo.dia_noite.noite()
		if escuro and not _escuro_antes:
			modo.jogo.hud_jogo.noticia("eclipse", "os lugares da noite acordam até o sol voltar", "lua", COR_ECLIPSE)
		_escuro_antes = escuro


## A sonda está fora, viva, longe da gruta?
func _pode() -> bool:
	var c := modo.corpo
	if c == null or c.destruido or modo.dia_noite.gruta > 0.01:
		return false
	var p := modo.onde()
	return not TerrenoTeste.mundo().dentro_da_gruta(p.x, p.z)


## O eclipse cabe agora: de dia, com o sol alto, e o dia dura até ele acabar com folga.
func cabe_eclipse() -> bool:
	var dn := modo.dia_noite
	if dn.noite() or DiaNoite.elevacao(dn.hora) < SOL_ALTO:
		return false
	var tempos: Vector3 = TEMPOS["eclipse"]
	return dn.falta_virar() > AVISO + tempos.x + tempos.y + tempos.z + FOLGA


func _escolher() -> String:
	var cabe := cabe_eclipse()
	var outros: Array[String] = ["tempestade", "eletrica"]
	if migracao.planejar():
		outros.append("migracao")
	if _teste_vez:
		_teste_vez = false
		var roda := outros.duplicate()
		if cabe:
			roda.push_front("eclipse")
		return roda[(roda.find(ultimo) + 1) % roda.size()]
	if cabe and _sem_eclipse >= ECLIPSE_PAUSA and randf() < ECLIPSE_CHANCE:
		return "eclipse"
	var t1: String = outros.pick_random()
	if t1 == ultimo:
		t1 = outros.pick_random()
	return t1


func _avisar(tipo: String) -> void:
	if not TEMPOS.has(tipo) or not valem():
		return
	if tipo == "migracao" and not migracao.planejar():
		tipo = "tempestade"  # (sem caminho longe da base)
	if qual != "":
		_aplicar(0.0)
	qual = tipo
	if tipo == "eclipse":
		_sem_eclipse = 0.0
	var tp := _tempestade()
	if not tp.is_empty():
		var dn := modo.dia_noite
		dn.tempestade_cor = tp["cor"]
		dn.tempestade_nevoa = tp["nevoa"]
		dn.tempestade_sol = tp["sol"]
	fase = Fase.AVISO
	t = AVISO * _rapido
	forca = 0.0
	_escuro_antes = false
	var segundos := roundi(t)
	if tipo == "eclipse":
		modo.jogo.hud_jogo.noticia("eclipse em %d s" % segundos, "a lua vai cobrir o sol · no escuro, os bandos saem",
			"lua", COR_ECLIPSE)
	elif tipo == "eletrica":
		modo.jogo.hud_jogo.noticia("tempestade elétrica em %d s" % segundos, "raios caem · a bússola falha", "faisca",
			COR_ELETRICA)
	elif tipo == "migracao":
		modo.jogo.hud_jogo.noticia("migração em %d s" % segundos, "%d insetos atravessam, vindo %s · longe, eles passam" % [
			migracao.n, migracao.lado()], "inseto", COR_MIGRACAO)
	else:
		modo.jogo.hud_jogo.noticia("%s em %d s" % [TEMPESTADES[_bioma]["nome"], segundos],
			"a vista fecha · no meio dela, os bandos saem", "ar", COR_TEMPESTADE)
	Som.ui("historia_radio", -12.0)
	print("EVENTOS: aviso de %s (em %d s)" % [tipo, segundos])


func _fim() -> void:
	if qual == "eclipse":
		modo.jogo.hud_jogo.noticia("o sol voltou", "", "sol", Color(1.0, 0.85, 0.55))
	elif qual == "eletrica":
		modo.jogo.hud_jogo.noticia(ELETRICA["passou"], "", "faisca", COR_ELETRICA)
	elif qual == "migracao":
		var fim := {"passou": "a migração passou", "dispersou": "a migração se dispersou", "": "a migração mudou de rumo"}
		if fim.has(migracao.como_acabou):
			modo.jogo.hud_jogo.noticia(String(fim[migracao.como_acabou]), "", "inseto", COR_MIGRACAO)
	else:
		modo.jogo.hud_jogo.noticia(TEMPESTADES[_bioma]["passou"], "", "ar", COR_TEMPESTADE)
	print("EVENTOS: acabando: %s" % qual)


## Leva a força de agora para quem mostra: o céu e a luz, o clima e o som do planeta.
func _aplicar(f: float) -> void:
	var dn := modo.dia_noite
	var tp := _tempestade()
	dn.eclipse = f if qual == "eclipse" else 0.0
	dn.tempestade = f if not tp.is_empty() else 0.0
	var j := modo.jogo
	if j.paisagem:
		j.paisagem.tempestade = dn.tempestade * float(tp.get("vento", 1.0))
	if j.ambiente:
		j.ambiente.tempestade = dn.tempestade
		j.ambiente.tempestade_db = float(tp.get("db", 0.0))
	if raios:
		raios.forca = f if qual == "eletrica" else 0.0


## Como é a tempestade de agora (a do bioma ou a elétrica), ou vazio fora delas.
func _tempestade() -> Dictionary:
	if qual == "tempestade":
		return TEMPESTADES.get(_bioma, {})
	if qual == "eletrica":
		return ELETRICA
	return {}


## Quanto a bússola falha agora (a tempestade elétrica), de 0 a 1.
func interferencia() -> float:
	return forca if qual == "eletrica" else 0.0


## A tempestade está forte o bastante para esconder um bando (`BandoNoite`)?
func esconde() -> bool:
	return qual == "tempestade" and forca >= 0.6


## A notícia de um bando que sai no meio da tempestade (`BandoNoite`): "um bando na areia".
func titulo_bando() -> String:
	return String(TEMPESTADES.get(_bioma, {}).get("bando", "um bando na tempestade"))


## Os s até o fim do escuro do eclipse (a força abaixo de metade), para o relógio do canto (`DiaNoite.falta_virar`).
func falta_sol() -> float:
	var tempos: Vector3 = TEMPOS.get(qual, Vector3.ZERO) * _rapido
	match fase:
		Fase.AVISO:
			return t + tempos.x * 0.5 + tempos.y + tempos.z * 0.5
		Fase.ENTRA:
			return t + tempos.y + tempos.z * 0.5
		Fase.CHEIO:
			return t + tempos.z * 0.5
		Fase.SAI:
			return maxf(t - tempos.z * 0.5, 0.0)
	return 0.0


## "eclipse · o sol volta em 50 s".
func texto() -> String:
	return "eclipse · o sol volta em %d s" % maxi(ceili(falta_sol()), 0)


## O que o medidor mostra.
func estado() -> String:
	if not valem():
		return "eventos: nenhum neste planeta"
	match fase:
		Fase.ESPERA:
			if t == INF:
				return "eventos: desligados (bot)"
			var pausa := maxf(ECLIPSE_PAUSA - _sem_eclipse, 0.0)
			return "eventos: o próximo aviso em %d:%02d%s · eclipse %s" % [int(t) / 60, int(t) % 60, "" if _pode() else " (parado)",
				"pode vir" if pausa <= 0.0 else "só em %d min" % ceili(pausa / 60.0)]
		Fase.AVISO:
			return "eventos: %s em %d s" % [qual, ceili(t)]
	var mais := " · raios %d (na sonda %d, insetos %d)" % [raios.caidos, raios.na_sonda, raios.insetos] if qual == "eletrica" else ""
	if qual == "migracao":
		mais = migracao.texto()
	return "eventos: %s %s · força %.2f · %d s%s" % [qual, ["", "", "entrando", "cheio", "saindo"][fase], forca, ceili(t), mais]


## Nos cenários de teste, abrir o medidor traz o próximo logo.
func _teste() -> void:
	var aberto := modo.cenarios != null and HudTeste.canto
	if aberto and not _medidor_antes and fase == Fase.ESPERA and t > TESTE:
		t = TESTE
		_teste_vez = true
		print("EVENTOS: o medidor abriu nos cenários: o próximo aviso em %d s" % roundi(TESTE))
	_medidor_antes = aberto
