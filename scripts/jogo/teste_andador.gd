class_name TesteAndador
extends Node
## O andar do andador pesado (Etapa 4, doc §47).
##
## `--teste-andador` (sem janela): põe o andador no chão, longe do módulo, e pilota um caminho (reto, virando
## andando, virando parado, de ré e parando), conferindo a cada quadro de física:
##   a IK fecha: cada tornozelo chega onde a passada manda (erro menor que 3 cm);
##   o pé cravado não escorrega e nenhum pé afunda no chão;
##   ele anda o que devia, vira e para, com as patas se revezando em tripé (três de cada vez, doc §57);
##   parado, os seis pés voltam ao descanso.
## Depois, o cerco de seis patas (doc §57): anda, ancora (os pés abrem e cravam, a barriga desce ao chão, os
## morteiros levantam e ele não anda), mira o canhão e desancora.
## Depois, a pilotagem no jogo (doc §50): o andador na vaga ao lado do módulo, o robô entra por trás, pilota, a
## metralhadora e os foguetes matam, os pés esmagam, o enxame morde o andador (e não o robô escondido), as armas do
## robô ficam desligadas, ele sai, e sem vida ejeta; tentar de novo devolve o andador inteiro à vaga.
## Depois, o cerco pilotado (doc §61): na vaga dele, do outro lado do módulo; o robô entra pela escotilha de trás,
## anda, o canhão mata andando, os morteiros não saem sem ancorar, ancorado ele não anda e os seis morteiros caem em
## arco num bando longe (e os tubos recarregam), sai ancorado, e sem vida ejeta; tentar de novo o devolve à vaga.
## Na pilotagem, também a pancada (□, doc §67): cercado, ela mata os pequenos, joga os outros para fora e espera
## a recarga.
## Depois, o ninho (doc §66): o foguete do andador, o canhão e o morteiro do cerco ferem o ninho e soltam os guardas.
## Depois, os pés no muro (doc §66): andando rente a um muro, os pés que cairiam dentro dele desviam (encolhem ou
## giram em volta do quadril).
## Depois, o conserto (doc §66): a sucata longe da vaga, que o drone conserta (mais devagar e mais caro) até ela
## levantar; ferido na vaga, a munição enche, o guindaste não gasta o metal de um corpo novo, e com metal baixa a
## lança, solda até inteiro e recolhe; a sucata na vaga também levanta; e o retrato da calma devolve as máquinas
## como estavam (onde, a vida, sucata, ancorado) ao tentar de novo.
## No fim "ANDADOR OK" (código 0) ou a lista do que falhou (código 1).
##
## `--foto-andador` (com janela): seis quadros de uma passada, de lado, e mais três (de frente andando, virando
## parado e do alto). Salva tools/capturas/andador_<n>_<nome>.png e a folha andador_folha.png. Depois fecha.
##
## `--foto-pilotado` (com janela): o robô entrando, o andador atirando com a metralhadora e com os foguetes (pela
## câmera do jogo, com a tela, e de lado) e destruído: tools/capturas/pilotado_<n>_<nome>.png e pilotado_folha.png.
##
## `--foto-cerco` (com janela): as duas vagas ao lado do módulo, o robô entrando no cerco pela escotilha, o canhão
## (pela câmera do jogo, com a tela, e de lado), ancorado e os morteiros em arco (doc §61):
## tools/capturas/cerco_<n>_<nome>.png e cerco_folha.png.
##
## `--foto-hangar` (com janela): as vagas com os guindastes recolhidos, a sucata longe com o convite na tela e o
## drone soldando, o guindaste baixando sobre o cerco ferido e soldando, e a tela na vaga (doc §66):
## tools/capturas/hangar_<n>_<nome>.png e hangar_folha.png.
##
## `--video-andador` (com janela, junto do Movie Maker da Godot): uns 11 s com a câmera seguindo, o robô andando
## ao lado (a escala), reto, virando andando, virando parado e parando. Por exemplo:
##   godot --path . --write-movie /tmp/andar/q.png --fixed-fps 20 --resolution 960x540 -- --video-andador
##   img2webp -loop 0 -lossy -q 70 -d 50 /tmp/andar/q*.png -o andador.webp

const ACELERA := 3.0
const BARRIGA_CERCO := 0.85  # a barriga do cerco (o tanque F2, doc §57 e §60), parado: a `y` de baixo em tools/andador.py

var j: Jogo
var a: Andador
var cam: Camera3D
var _falhas: Array[String] = []
var _erro_ik := 0.0
var _escorrega := 0.0
var _afunda := 0.0
var _passos := 0
var _grupos: Array[int] = []
var _antes := {}  # pata -> onde o pé cravado estava no quadro anterior
var _n := 0
var _fotos: Array[String] = []
var _prefixo := "andador"
var _maq: Pilotagem  # a máquina das fotos de fora (o andador, se nenhuma)


func _ok(cond: bool, falha: String) -> void:
	if not cond:
		_falhas.append(falha)
		print("  FALHOU: " + falha)


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


## Um lugar plano a uns 40 m do módulo, olhando para fora da base.
func _lugar() -> Transform3D:
	var c := j.base.modulo.centro()
	var melhor := INF
	var fora := Vector3.FORWARD
	for k in 16:
		var d := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
		var hs: Array[float] = []
		for i in 8:
			var p := c + d * (40.0 + i * 4.0)
			hs.append(TerrenoTeste.altura(p.x, p.z))
		var faixa: float = hs.max() - hs.min()
		if faixa < melhor:
			melhor = faixa
			fora = d
	var p0 := c + fora * 40.0
	p0.y = TerrenoTeste.altura(p0.x, p0.z)
	return Transform3D(Basis(Vector3.UP, atan2(-fora.x, -fora.z)), p0)


func _montar() -> void:
	a = Andador.new()
	j.add_child(a)
	a.global_transform = _lugar()
	a.cravar()
	a.pisou.connect(func(_p: String, _onde: Vector3) -> void: _passos += 1)


## O que se confere a cada quadro de física.
func _medir() -> void:
	for p in a.patas:
		var real := p.pe.global_position
		_erro_ik = maxf(_erro_ik, real.distance_to(p.pe_mundo))
		var chao := TerrenoTeste.altura_rapida(real.x, real.z)
		_afunda = maxf(_afunda, chao - (real.y - p.casa.y))
		if p.t < 0.0:
			if _antes.has(p.nome):
				_escorrega = maxf(_escorrega, real.distance_to(_antes[p.nome]))
			_antes[p.nome] = real
		else:
			if _antes.has(p.nome) and _antes[p.nome] != null:
				_grupos.append(p.grupo)
			_antes.erase(p.nome)


func _pilotar(cmd: Vector2, s: float) -> void:
	a.comando = cmd
	var fim := Time.get_ticks_msec() + int(s * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim:
		await get_tree().physics_frame
		_medir()


func rodar(jogo: Jogo) -> void:
	j = jogo
	j.partida.tempo = 99999.0
	Engine.time_scale = ACELERA
	await _segundos(0.5)
	print("TESTE ANDADOR")
	await _compra()
	j.dar_maquinas()  # o resto dos testes quer as três prontas nas vagas
	_montar()
	await get_tree().physics_frame
	var p0 := a.global_position
	var r0 := a.global_rotation.y
	# reto, a toda
	await _pilotar(Vector2(0, 1), 8.0)
	var andou := Vector2(a.global_position.x - p0.x, a.global_position.z - p0.z).length()
	print("  reto: %.1f m em 8 s, %d passos, vel %.2f m/s" % [andou, _passos, a.vel.length()])
	_ok(andou > 20.0 and andou < 28.0, "andou %.1f m em 8 s (esperado ~25)" % andou)
	_ok(absf(a.vel.length() - Andador.VEL_FRENTE) < 0.1, "não chegou à velocidade (%.2f)" % a.vel.length())
	_ok(_passos >= 24, "poucos passos andando reto (%d)" % _passos)
	# virando andando e virando parado
	await _pilotar(Vector2(1, 1), 3.0)
	await _pilotar(Vector2(-1, 0), 4.0)
	var virou := absf(wrapf(a.global_rotation.y - r0, -PI, PI))
	print("  virou: %.2f rad" % virou)
	_ok(virou > 0.5, "quase não virou (%.2f rad)" % virou)
	# de ré, e parando
	await _pilotar(Vector2(0, -1), 3.0)
	_ok(a.vel.length() > 1.0, "a ré não andou (%.2f m/s)" % a.vel.length())
	await _pilotar(Vector2.ZERO, 4.0)
	var no_lugar := 0.0
	for p in a.patas:
		no_lugar = maxf(no_lugar, Vector2(p.pe_mundo.x, p.pe_mundo.z).distance_to(Vector2((a.global_transform * p.casa).x, (a.global_transform * p.casa).z)))
	_ok(a.vel.length() < 0.02, "não parou (%.2f m/s)" % a.vel.length())
	_ok(a.patas.all(func(p: Andador.Pata) -> bool: return p.t < 0.0), "parado com pé no ar")
	_ok(no_lugar < Andador.ACERTO + 0.03, "parado, um pé a %.2f m do descanso" % no_lugar)
	# os tripés se revezam (o mesmo duas vezes seguidas só no acerto de parar): cada passada são três pés
	var repetidos := 0
	var por_vez := a.patas.size() / 2
	for i in range(por_vez, _grupos.size(), por_vez):
		if _grupos[i] == _grupos[i - por_vez]:
			repetidos += 1
	print("  IK: erro máx %.3f m; pé cravado escorrega até %.3f m; afunda até %.3f m; %d passos (%d repetidos)" % [_erro_ik, _escorrega, _afunda, _passos, repetidos])
	_ok(_erro_ik < 0.03, "a IK não chega ao pé (erro %.3f m)" % _erro_ik)
	_ok(_escorrega < 0.01, "pé cravado escorregando (%.3f m)" % _escorrega)
	_ok(_afunda < 0.06, "pé afundando no chão (%.3f m)" % _afunda)
	_ok(repetidos <= 3, "os tripés não se revezam (%d repetidos)" % repetidos)
	_ok(a.patas.size() == 6, "o andador tem %d patas (esperado 6)" % a.patas.size())
	a.queue_free()
	await _cerco()
	await _leve()
	await _pilotagem()
	await _pilotagem_cerco()
	await _pilotagem_leve()
	await _ninho()
	await _pes_no_muro()
	await _conserto()
	Engine.time_scale = 1.0
	if _falhas.is_empty():
		print("ANDADOR OK (%d passos, IK %.3f m)" % [_passos, _erro_ik])
		j.fechar(0)
	else:
		print("ANDADOR FALHOU (%d):" % _falhas.size())
		for f in _falhas:
			print("  - " + f)
		j.fechar(1)


# ---------------------------------------------------------------- a pilotagem no jogo (doc §50)

## O cerco de seis patas (doc §57): anda, ancora (mesmo mandando andar, fica no lugar), mira o canhão e desancora.
func _cerco() -> void:
	print("  cerco")
	var c := Andador.new("cerco")
	j.add_child(c)
	c.global_transform = _lugar()
	c.cravar()
	var p0 := c.global_position
	c.comando = Vector2(0, 1)
	await _segundos(4.0)
	var andou := Vector2(c.global_position.x - p0.x, c.global_position.z - p0.z).length()
	c.comando = Vector2.ZERO
	await _segundos(2.5)
	var antes := c.global_position
	c.ancora = 1.0
	c.comando = Vector2(0, 1)
	var erro := 0.0
	var fim := Time.get_ticks_msec() + int(4.5 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim:
		await get_tree().physics_frame
		for p in c.patas:
			erro = maxf(erro, p.pe.global_position.distance_to(p.pe_mundo))
	var mexeu := Vector2(c.global_position.x - antes.x, c.global_position.z - antes.z).length()
	var fora := 0.0  # o pé mais longe do lugar ancorado
	for p in c.patas:
		var q := c.global_transform * p.casa_ancora
		fora = maxf(fora, Vector2(p.pe_mundo.x - q.x, p.pe_mundo.z - q.z).length())
	var desceu := c.casco_y - c.casco.position.y
	var barriga := c.casco.global_position.y - (c.casco_y - BARRIGA_CERCO) - TerrenoTeste.altura_rapida(c.global_position.x, c.global_position.z)
	print("  cerco: andou %.1f m em 4 s; ancorado: mexeu %.2f m, pés a %.2f m do lugar, casco desceu %.2f m (barriga a %.2f m do chão), morteiros %.2f rad, IK %.3f m" % [andou, mexeu, fora, desceu, barriga, c.morteiros.rotation.x, erro])
	_ok(c.patas.size() == 6 and c.canhao != null and c.morteiros != null, "o cerco não tem as seis patas, o canhão e os morteiros")
	_ok(andou > 7.0, "o cerco andou só %.1f m em 4 s" % andou)
	_ok(c.ancorado(), "o cerco não terminou de ancorar")
	_ok(mexeu < 0.3, "ancorando, o cerco andou %.2f m" % mexeu)
	_ok(fora < 0.1, "ancorado, um pé ficou a %.2f m do lugar" % fora)
	_ok(desceu > Andador.ANCORA_DESCE - 0.1, "ancorado, o casco desceu só %.2f m" % desceu)
	_ok(absf(barriga) < 0.2, "ancorado, a barriga ficou a %.2f m do chão" % barriga)
	_ok(c.morteiros.rotation.x > 1.3, "ancorado, os morteiros não levantaram (%.2f rad)" % c.morteiros.rotation.x)
	_ok(erro < 0.03, "ancorando, a IK não chega ao pé (erro %.3f m)" % erro)
	c.mirar(0.8, 0.3)
	_ok(is_equal_approx(c.torre.rotation.y, 0.8) and is_equal_approx(c.canhao.rotation.x, 0.3), "o canhão não mira")
	c.mirar(0.0, 0.0)
	c.ancora = 0.0
	c.comando = Vector2.ZERO
	await _segundos(4.5)
	var subiu := c.casco_y - c.casco.position.y
	var volta := 0.0
	for p in c.patas:
		var q := c.global_transform * p.casa
		volta = maxf(volta, Vector2(p.pe_mundo.x - q.x, p.pe_mundo.z - q.z).length())
	_ok(subiu < 0.12 and c.morteiros.rotation.x < 0.05, "desancorado, o casco não subiu (%.2f m abaixo) ou os morteiros não deitaram" % subiu)
	_ok(volta < Andador.ACERTO + 0.04, "desancorado, um pé ficou a %.2f m do descanso" % volta)
	var p1 := c.global_position
	c.comando = Vector2(0, 1)
	await _segundos(2.0)
	var de_novo := Vector2(c.global_position.x - p1.x, c.global_position.z - p1.z).length()
	_ok(de_novo > 2.5, "desancorado, o cerco não voltou a andar (%.1f m)" % de_novo)
	print("  cerco: desancorado, casco a %.2f m de cima, pés a %.2f m do descanso, andou de novo %.1f m" % [subiu, volta, de_novo])
	c.queue_free()
	await get_tree().physics_frame


## A Etapa 4.1 (doc §71): a partida começa sem máquinas. O leve está aberto desde o começo (doc §82): sem metal, a
## carta Máquina não compra; com ele, paga o leve, e o drone (com o guindaste) o monta na vaga de baixo para cima em uns 60 s, sem ninguém poder entrar antes.
## Pronto, o robô entra, e o andador aparece na pesquisa (o cerco ainda não). O retrato de antes de uma compra tira
## a máquina comprada depois dele.
func _compra() -> void:
	print("  compra das máquinas")
	var pt := j.partida
	var pq := pt.pesquisa
	var metal0 := pt.metal
	var bio0 := pt.biomassa
	_ok(j.maquinas().is_empty() and j.leve == null and j.pilotagem == null and j.cerco == null, "a partida começou com máquinas")
	_ok(j.hangar.gruas.size() == Num.MAQUINAS.size(), "sem as máquinas, o hangar não tem as %d vagas (%d)" % [Num.MAQUINAS.size(), j.hangar.gruas.size()])
	_ok(j.maquina_liberada("leve") and not j.maquina_liberada("andador") and not j.maquina_liberada("cerco"), "a pesquisa mostra o andador ou o cerco antes do leve")
	_ok(j.maquina_aberta("leve") and not ("leve" in Num.PROJETOS_ORDEM), "o leve ainda pede o projeto na pesquisa")
	pt.metal = 100
	pt.biomassa = 200
	var d := j.drone
	var carta := VistaDrone.OPCOES.find("maquina")
	d.abrir()
	d._escolher(carta)
	var comeca := d.maquina_escolhida()
	var fechada := d.fechada(carta)
	d._apertar()
	_ok(comeca == "leve" and not fechada, "a carta Máquina não começou no leve aberto (%s, fechada %s)" % [comeca, fechada])
	_ok(j.leve == null and pt.metal == 100, "sem metal, a carta Máquina comprou o leve")
	# com metal, a carta paga o leve (uma vez só)
	pt.metal = 1000
	d._apertar()
	d._apertar()
	d.fechar()
	var m := j.leve
	_ok(m != null and pt.metal == 1000 - 150 and pt.biomassa == 200 - 20 and j.maquinas_compradas == 1, "a carta Máquina não pagou o leve (uma vez): metal %d, biomassa %d" % [pt.metal, pt.biomassa])
	if m == null:
		pt.metal = metal0
		pt.biomassa = bio0
		return
	_ok(not m.pronta() and j.base.maquina_obra == m, "o leve comprado não ficou em obra")
	_na_porta(m)
	await _segundos(0.3)
	_ok(j.maquina_perto() == null, "dava para entrar no leve em obra")
	# a obra: o drone voa até a vaga e monta, com o guindaste; a máquina sobe de baixo para cima
	var t := 0.0
	var guindaste := false
	var drone_soldou := false
	var antes := m.obra
	var desceu := false
	var meio_visto := false
	while t < 150.0 and not m.pronta():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		guindaste = guindaste or m.guindaste_pronto
		drone_soldou = drone_soldou or m.construindo
		desceu = desceu or m.obra < antes - 0.0001
		antes = m.obra
		if not meio_visto and m.obra > 0.5:
			meio_visto = true
			print("    na metade: a beira da obra a %.2f m do chão (o leve tem %.2f m)" % [m.altura_obra(), m.andador.topo])
	print("    o leve: 150 de metal e 20 de biomassa; montado em %.0f s, com o drone %s e o guindaste %s" % [t, "soldando" if drone_soldou else "parado", "baixado" if guindaste else "em pé"])
	_ok(m.pronta(), "o leve não ficou pronto em 150 s (obra %.0f%%)" % (m.obra * 100.0))
	_ok(t > Num.MAQUINA_OBRA and t < Num.MAQUINA_OBRA + 40.0, "o leve levou %.0f s para ficar pronto (a obra é de %.0f s)" % [t, Num.MAQUINA_OBRA])
	_ok(drone_soldou and guindaste, "o drone ou o guindaste não montaram o leve (drone %s, guindaste %s)" % [drone_soldou, guindaste])
	_ok(not desceu, "a obra do leve voltou para trás")
	_ok(j.base.maquina_obra == null and not m.construindo, "pronto, o leve seguiu em obra")
	await _segundos(1.0)
	_na_porta(m)
	await _segundos(0.3)
	_ok(j.maquina_perto() == m, "pronto, não dá para entrar no leve")
	_ok(j.maquina_liberada("andador") and not j.maquina_liberada("cerco"), "com o leve, a pesquisa não mostra o andador (ou já mostra o cerco)")
	# o retrato de antes: o andador comprado depois some, e o leve fica
	var retrato := {"leve": m.retrato()}
	pq.abertos.append("andador")
	var comprou := j.comprar_maquina("andador")
	var andador := j.pilotagem
	_ok(comprou == "" and andador != null and j.base.maquina_obra == andador, "não comprou o andador depois do leve: %s" % comprou)
	_ok(j.comprar_maquina("cerco") != "", "comprou o cerco sem o projeto")
	j.restaurar_maquinas(retrato)
	await get_tree().physics_frame
	_ok(j.pilotagem == null and j.leve == m and m.pronta() and j.base.maquina_obra == null and j.maquinas().size() == 1, "o retrato de antes não tirou o andador (ou mexeu no leve)")
	print("    o andador comprado depois do retrato sumiu ao voltar; o leve ficou")
	pt.metal = metal0
	pt.biomassa = bio0


## O leve aracnídeo (doc §69), sozinho fora da base: seis patas de aranha em tripé (os grupos se revezam, três por
## vez), bem mais rápido que o andador; com o motor no máximo, mais rápido ainda e as luzes da potência acesas, com
## a IK chegando aos pés e os pés cravados sem escorregar. Os tempos são do jogo (o Mac carregado atrasa o relógio).
func _leve() -> void:
	print("  leve")
	var c := Andador.new("leve")
	j.add_child(c)
	c.global_transform = _lugar()
	c.cravar()
	var passos := [0]
	c.pisou.connect(func(_p: String, _onde: Vector3) -> void: passos[0] += 1)
	var erro := 0.0
	var escorrega := 0.0
	var grupos: Array[int] = []
	var antes := {}
	var vmax := [0.0]  # (em array: a função de dentro não muda as variáveis de fora)
	var medir := func() -> void:
		for p in c.patas:
			var real := p.pe.global_position
			erro = maxf(erro, real.distance_to(p.pe_mundo))
			if p.t < 0.0:
				if antes.has(p.nome):
					escorrega = maxf(escorrega, real.distance_to(antes[p.nome]))
				antes[p.nome] = real
			else:
				if antes.has(p.nome):
					grupos.append(p.grupo)
				antes.erase(p.nome)
	var correr := func(s: float, cada: Callable = Callable()) -> void:
		var t := 0.0
		while t < s:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			medir.call()
			if cada.is_valid():
				cada.call()
	var p0 := c.global_position
	var luz_parada := c.brilho_potencia()
	c.comando = Vector2(0, 1)
	await correr.call(4.0)
	var andou := Vector2(c.global_position.x - p0.x, c.global_position.z - p0.z).length()
	var vel := c.vel.length()
	# o motor no máximo
	var p1 := c.global_position
	c.potencia = 1.0
	var luz_max := [0.0]
	await correr.call(2.0, func() -> void:
		vmax[0] = maxf(vmax[0], c.vel.length())
		luz_max[0] = maxf(luz_max[0], c.brilho_potencia()))
	var correu := Vector2(c.global_position.x - p1.x, c.global_position.z - p1.z).length()
	c.potencia = 0.0
	# vira e para
	var r0 := c.global_rotation.y
	c.comando = Vector2(-1, 0)
	await correr.call(1.0)
	var virou := absf(wrapf(c.global_rotation.y - r0, -PI, PI))
	c.comando = Vector2.ZERO
	await correr.call(2.5)
	var luz_volta := c.brilho_potencia()
	var repetidos := 0
	for i in range(3, grupos.size(), 3):
		if grupos[i] == grupos[i - 3]:
			repetidos += 1
	var no_lugar := 0.0
	for p in c.patas:
		var q := c.global_transform * p.casa
		no_lugar = maxf(no_lugar, Vector2(p.pe_mundo.x - q.x, p.pe_mundo.z - q.z).length())
	print("  leve: %.1f m em 4 s (%.1f m/s); no máximo %.1f m em 2 s (até %.1f m/s); virou %.2f rad em 1 s; %d passos (%d repetidos); IK %.3f m, escorrega %.3f m; parado, pés a %.2f m do descanso" % [andou, vel, correu, vmax[0], virou, passos[0], repetidos, erro, escorrega, no_lugar])
	print("  leve: as luzes da potência %.2f parado, %.2f no máximo, %.2f depois" % [luz_parada, luz_max[0], luz_volta])
	_ok(c.patas.size() == 6 and c.metralhas.size() == 1 and c.canos.size() == 1, "o leve não tem as seis patas e a arma leve")
	_ok(c.patas.all(func(p: Andador.Pata) -> bool: return p.pe.find_children("*", "MeshInstance3D", true, false).size() > 0 or p.pe is MeshInstance3D), "uma pata do leve está sem o tarso")
	_ok(andou > 22.0, "o leve andou só %.1f m em 4 s" % andou)
	_ok(absf(vel - c.vel_frente) < 0.2, "o leve não chegou à velocidade (%.2f m/s)" % vel)
	_ok(vmax[0] > c.vel_potencia - 1.0, "no máximo, o leve chegou só a %.1f m/s" % vmax[0])
	_ok(luz_parada > 0.0 and luz_parada < 1.0 and luz_max[0] > 3.0 and luz_volta < 1.0, "as luzes da potência não acenderam no máximo (%.2f, %.2f, %.2f)" % [luz_parada, luz_max[0], luz_volta])
	_ok(virou > 1.2, "o leve virou só %.2f rad em 1 s" % virou)
	_ok(repetidos <= 3, "os tripés do leve não se revezam (%d repetidos)" % repetidos)
	_ok(erro < 0.03, "a IK do leve não chega ao pé (erro %.3f m)" % erro)
	_ok(escorrega < 0.01, "pé cravado do leve escorregando (%.3f m)" % escorrega)
	_ok(c.vel.length() < 0.05 and c.patas.all(func(p: Andador.Pata) -> bool: return p.t < 0.0), "o leve não parou ou ficou com pé no ar")
	_ok(no_lugar < Andador.ACERTO + 0.04, "parado, um pé do leve ficou a %.2f m do descanso" % no_lugar)
	c.queue_free()
	await get_tree().physics_frame


func _pilotagem() -> void:
	print("  pilotagem")
	var pl := j.pilotagem
	var an := pl.andador
	var arm := j.armadura
	var sim: Object = j.enxame.sim
	var vaga := j.base.vaga_andador()
	_ok(an.global_position.distance_to(vaga.origin) < 0.5, "o andador não está na vaga (%.1f m dela)" % an.global_position.distance_to(vaga.origin))
	_ok(not an.presa_ativa and not pl.dentro(), "estacionado, ele já era presa ou estava pilotado")
	# o robô chega pela frente (a capota) e entra
	_na_porta_do_andador()
	await _segundos(0.4)
	_ok(pl.pode_entrar(), "perto dele (%.1f m), o robô não pode entrar" % arm.global_position.distance_to(an.global_position))
	var vida_robo := j.vida
	_ok(pl.agir(), "△ / E não entrou")
	await _segundos(0.9)
	_ok(pl.estado == Pilotagem.Estado.ENTRANDO and arm.visible and an._agacha > 0.5, "entrando: o robô não está indo até a porta aberta")
	await _segundos(2.6)
	_ok(pl.estado == Pilotagem.Estado.DENTRO, "não terminou de entrar (estado %d)" % pl.estado)
	_ok(arm.travado and not arm.visible, "dentro, o robô não ficou travado e escondido")
	_ok(not j.enxame.robo_ativo and an.presa_ativa, "o enxame não passou do robô para o andador")
	_ok(pl._camera_longe, "a câmera não foi para longe")
	_ok(absf(an.porta.rotation.x) < 0.05, "a capota não fechou")
	# as armas do robô ficam desligadas
	var tiros_robo := j.tiro.disparos
	Input.action_press("atirar")
	await _segundos(0.6)
	Input.action_release("atirar")
	_ok(j.tiro.disparos == tiros_robo, "o robô atirou de dentro do andador")
	# anda
	pl.auto = true
	var p0 := an.global_position
	pl.auto_comando = Vector2(0, 1)
	await _segundos(3.0)
	pl.auto_comando = Vector2.ZERO
	var andou := Vector2(an.global_position.x - p0.x, an.global_position.z - p0.z).length()
	print("    andou %.1f m em 3 s; o robô a %.2f m da âncora" % [andou, arm.global_position.distance_to(an.global_transform * Pilotagem.ANCORA)])
	_ok(andou > 4.0, "pilotado, andou só %.1f m em 3 s" % andou)
	_ok(arm.global_position.distance_to(an.global_transform * Pilotagem.ANCORA) < 0.4, "o robô não foi junto com o andador")
	await _segundos(1.0)
	# a metralhadora num bando que vem de frente
	var fr := -an.global_basis.z
	fr.y = 0.0
	fr = fr.normalized()
	var capsulas0 := _capsulas()
	sim.soltar(24, _no_chao(an.global_position + fr * 24.0), 3.0, 0)
	pl.auto_metralha = true
	await _mirando(4.0, an.global_position + fr * 24.0)
	pl.auto_metralha = false
	print("    metralhadora: %d balas, %d acertos, %d mortos; %d cápsulas" % [pl.balas, pl.acertos, pl.mortos_bala, _capsulas() - capsulas0])
	_ok(pl.balas > 30, "a metralhadora deu só %d balas em 4 s" % pl.balas)
	_ok(pl.mortos_bala > 0, "a metralhadora não matou nenhum inseto")
	_ok(_capsulas() > capsulas0, "a metralhadora não soltou cápsulas")
	_ok(absf(wrapf(pl._rumo - an.torre.rotation.y, -PI, PI)) < 0.01, "a torre não segue a mira")
	await _calor_da_metralha(pl, an.global_position + fr * 24.0)
	# os foguetes num bando mais longe
	sim.soltar(20, _no_chao(an.global_position + fr * 32.0), 3.0, 0)
	pl.auto_foguete = true
	await _mirando(3.0, an.global_position + fr * 32.0)
	pl.auto_foguete = false
	await _segundos(1.0)
	print("    foguetes: %d soltos, %d mortos; sobram %d" % [pl.foguetes_soltos, pl.mortos_foguete, pl.foguetes])
	_ok(pl.foguetes_soltos >= 5, "soltou só %d foguetes em 3 s" % pl.foguetes_soltos)
	_ok(pl.mortos_foguete > 0, "os foguetes não mataram nenhum inseto")
	# parado de atirar (doc §52): a câmera para de tremer (o tremor ficava no último valor com o robô travado) e as
	# caixas pela metade enchem aos poucos
	var arm_t: Armadura = j.armadura
	_ok(arm_t.tremor < 0.05, "parado de atirar, a câmera segue tremendo: %.2f" % arm_t.tremor)
	if pl.recarga <= 0.0 and pl.foguetes < Num.ANDADOR_FOGUETES - 2:
		var antes_f := pl.foguetes
		await _segundos(Num.ANDADOR_REPOE_APOS + Num.ANDADOR_REPOE * 3.0 + 0.3)
		_ok(pl.foguetes >= antes_f + 2, "as caixas pela metade não encheram: %d → %d" % [antes_f, pl.foguetes])
		print("    foguetes: parado de atirar, as caixas foram de %d para %d" % [antes_f, pl.foguetes])
	await _segundos(Num.ANDADOR_RECARGA + 1.0)
	_ok(pl.foguetes == Num.ANDADOR_FOGUETES, "as caixas não encheram de todo: %d" % pl.foguetes)
	# os botões (doc §67): R1 solta os foguetes; o L2 não atira nada no andador
	var f0 := pl.foguetes_soltos
	var b0 := pl.balas
	await _botao(pl, "mirar", 0.8)
	_ok(pl.balas == b0 and pl.foguetes_soltos == f0, "no andador, o L2 atirou (%d balas, %d foguetes)" % [pl.balas - b0, pl.foguetes_soltos - f0])
	await _botao(pl, "granada", 0.5)
	print("    botões: R1 soltou %d foguetes" % (pl.foguetes_soltos - f0))
	_ok(pl.foguetes_soltos > f0 and pl.balas == b0, "no andador, o R1 não soltou foguetes")
	await _segundos(Num.ANDADOR_RECARGA + 1.0)
	# cercado: os insetos mordem o andador (não o robô) e os pés esmagam quem está embaixo
	sim.soltar(36, _no_chao(an.global_position), 7.0, 0)
	await _segundos(1.5)
	pl.auto_comando = Vector2(1, 0.3)
	await _segundos(5.0)
	pl.auto_comando = Vector2.ZERO
	print("    pisões: %d (%d mortos); mordido %.0f, vida %.0f; o robô %.0f" % [pl.pisoes, pl.mortos_pisao, pl.mordido, pl.vida, j.vida])
	_ok(pl.mortos_pisao > 0, "os pés não esmagaram nenhum inseto (%d pisões)" % pl.pisoes)
	_ok(pl.mordido > 0.0 and pl.vida < Num.ANDADOR_VIDA, "o enxame não mordeu o andador")
	_ok(j.vida >= vida_robo, "o robô levou mordida escondido no andador")
	# a pancada (□, doc §67): cercado de corredores e couraçados, os pequenos morrem e os grandes voam para fora,
	# tontos; e só sai de novo depois da recarga
	# (soltos colados na máquina: no jogo, só os que têm a vez mordem ali; os outros esperam a uns 6 a 12 m)
	sim.limpar()
	await get_tree().physics_frame
	sim.soltar(12, _no_chao(an.global_position), 3.2, 0)
	sim.soltar(6, _no_chao(an.global_position), 3.2, EnxameNo.COURACADO)
	var fila_fim := Time.get_ticks_msec() + int(4.0 * 1000.0 / Engine.time_scale)
	while int(sim.na_fila()) > 0 and Time.get_ticks_msec() < fila_fim:
		await get_tree().physics_frame
	await _segundos(0.2)
	var roda := an.raio_pes + 0.5
	var perto0 := int(sim.contar(an.global_position, roda))
	var vivos0 := int(sim.vivos())
	pl.auto_pancada = true
	await _segundos(0.8)
	var perto1 := int(sim.contar(an.global_position, roda))
	print("    pancada: %d em volta antes, %d depois; %d mortos, %d jogados para fora; vivos de %d para %d" % [perto0, perto1, pl.mortos_pancada, pl.jogados_pancada, vivos0, int(sim.vivos())])
	_ok(pl.pancadas == 1 and pl.mortos_pancada > 0, "a pancada não saiu ou não matou ninguém (%d pancadas, %d mortos)" % [pl.pancadas, pl.mortos_pancada])
	_ok(perto0 > 0 and pl.jogados_pancada > 0 and perto1 < perto0, "a pancada não afastou quem estava em volta (%d antes, %d depois)" % [perto0, perto1])
	pl.auto_pancada = true
	await _segundos(1.0)
	_ok(pl.pancadas == 1, "a pancada saiu de novo antes da recarga")
	await _segundos(Num.MAQUINA_PANCADA_ESPERA)
	_ok(pl.pancadas == 2 and not pl.auto_pancada, "a pancada não saiu depois da recarga")
	# sai pela capota
	sim.limpar()
	pl.auto = false
	_ok(pl.agir(), "△ / E não saiu")
	await _segundos(2.6)
	_ok(pl.estado == Pilotagem.Estado.FORA and arm.visible and not arm.travado, "não saiu: o robô ficou preso ou escondido")
	_ok(j.enxame.robo_ativo and not an.presa_ativa, "saindo, o enxame não voltou para o robô")
	_ok(arm.global_position.distance_to(an.global_position) < 4.0, "o robô saiu longe do andador (%.1f m)" % arm.global_position.distance_to(an.global_position))
	var tiros_fora := j.tiro.disparos
	Input.action_press("atirar")
	await _segundos(0.6)
	Input.action_release("atirar")
	_ok(j.tiro.disparos > tiros_fora, "fora do andador o robô não atira")
	# de novo, mas vindo de trás: ele contorna o andador por fora dos pés até a capota (não atravessa o corpo)
	_na_porta_do_andador(true)
	await _segundos(0.4)
	pl.agir()
	var perto := INF  # o mais perto do meio do andador que o robô passou, indo até a porta
	var fim := Time.get_ticks_msec() + int(6.6 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim:
		await get_tree().physics_frame
		if pl.estado == Pilotagem.Estado.ENTRANDO and pl._t < pl._chega:
			perto = minf(perto, Vector2(arm.global_position.x - an.global_position.x, arm.global_position.z - an.global_position.z).length())
	print("    vindo de trás: contornou a %.1f m do meio (os pés a %.1f m), caminho de %.1f m em %.1f s" % [perto, an.raio_pes, pl._rota_m, pl._chega])
	_ok(perto > 2.0, "vindo de trás, o robô passou a %.1f m do meio do andador" % perto)
	_ok(pl.estado == Pilotagem.Estado.DENTRO, "não entrou de novo (vindo de trás)")
	# sem vida: ejeta, e o andador fica destruído e parado
	pl.vida = 5.0
	an.levar_mordida(10.0)
	_ok(pl.destruido and pl.estado == Pilotagem.Estado.FORA and arm.visible and not arm.travado, "sem vida, o robô não ejetou")
	await _segundos(2.5)
	_ok(arm.estado == Armadura.Estado.CHAO, "o robô ejetado não chegou ao chão (estado %d)" % arm.estado)
	_ok(not pl.pode_entrar(), "dá para entrar no andador destruído")
	var pd := an.global_position
	await _segundos(1.0)
	_ok(an.global_position.distance_to(pd) < 0.05 and not an.presa_ativa, "o andador destruído não ficou parado")
	# tentar de novo: inteiro, na vaga
	pl.restaurar()
	await _segundos(0.3)
	_ok(not pl.destruido and pl.vida == Num.ANDADOR_VIDA and an.global_position.distance_to(vaga.origin) < 0.5, "tentar de novo não devolveu o andador à vaga")
	print("    entradas %d, saídas %d, ejeções %d, esbarrões %d" % [pl.entradas, pl.saidas, pl.ejecoes, pl.esbarroes])


## O cerco pilotado (doc §61).
func _pilotagem_cerco() -> void:
	print("  cerco pilotado")
	var pl := j.cerco
	var an := pl.andador
	var arm := j.armadura
	var sim: Object = j.enxame.sim
	var vaga := j.base.vaga_cerco()
	_ok(pl.tipo == "cerco" and an.tipo == "cerco", "a segunda máquina não é o cerco")
	_ok(an.global_position.distance_to(vaga.origin) < 0.5, "o cerco não está na vaga (%.1f m dela)" % an.global_position.distance_to(vaga.origin))
	_ok(not an.presa_ativa and not pl.dentro() and an.ancora < 0.5, "estacionado, o cerco já era presa, pilotado ou ancorado")
	# o robô chega por trás (a escotilha) e entra pelo △ / E do jogo (a máquina mais perto)
	_na_porta(pl)
	await _segundos(0.4)
	_ok(j.maquina_perto() == pl, "perto da escotilha, a máquina oferecida não é o cerco")
	_ok(j._agir_maquina(), "△ / E não entrou no cerco")
	var fim := Time.get_ticks_msec() + int(7.0 * 1000.0 / Engine.time_scale)
	var abriu := 0.0
	while Time.get_ticks_msec() < fim and pl.estado != Pilotagem.Estado.DENTRO:
		await get_tree().physics_frame
		abriu = maxf(abriu, absf(an.porta.rotation.x))
	await _segundos(0.6)
	_ok(pl.estado == Pilotagem.Estado.DENTRO and j.pilotada() == pl, "não terminou de entrar no cerco (estado %d)" % pl.estado)
	_ok(abriu > 1.2, "a escotilha não abriu (%.2f rad)" % abriu)
	_ok(absf(an.porta.rotation.x) < 0.05, "a escotilha não fechou")
	_ok(arm.travado and not arm.visible and an.presa_ativa and not j.enxame.robo_ativo, "dentro do cerco, o robô não ficou escondido ou o enxame não passou para o cerco")
	_ok(j.pilotagem.estado == Pilotagem.Estado.FORA and not j.pilotagem.andador.presa_ativa, "entrar no cerco mexeu no andador")
	# anda
	pl.auto = true
	var p0 := an.global_position
	pl.auto_comando = Vector2(0, 1)
	await _segundos(3.0)
	pl.auto_comando = Vector2.ZERO
	var andou := Vector2(an.global_position.x - p0.x, an.global_position.z - p0.z).length()
	_ok(andou > 4.0, "pilotado, o cerco andou só %.1f m em 3 s" % andou)
	await _segundos(1.2)
	var fr := -an.global_basis.z
	fr.y = 0.0
	fr = fr.normalized()
	# o canhão, andando, num bando a 40 m
	sim.soltar(24, _no_chao(an.global_position + fr * 40.0), 3.0, 0)
	pl.auto_canhao = true
	await _mirando(5.5, an.global_position + fr * 40.0, pl)
	pl.auto_canhao = false
	await _segundos(0.8)
	print("    canhão andando: %d tiros, %d mortos" % [pl.tiros_canhao, pl.mortos_canhao])
	_ok(pl.tiros_canhao >= 2 and pl.tiros_canhao <= 4, "o canhão deu %d tiros em 5,5 s (espera %.1f s)" % [pl.tiros_canhao, Num.CERCO_CANHAO_ESPERA])
	_ok(pl.mortos_canhao > 0, "o canhão não matou nenhum inseto")
	# a metralhadora, uma só, à direita da torre (doc §67), num bando a 25 m
	_ok(an.metralhas.size() == 1 and an.canos.size() == 1, "o cerco tem %d metralhadoras (esperada 1)" % an.metralhas.size())
	var lado := (an.torre.global_transform.affine_inverse() * an.ponta(0)).x
	_ok(lado > 0.5, "a metralhadora do cerco não está à direita da torre (%.2f m)" % lado)
	sim.limpar()
	sim.soltar(16, _no_chao(an.global_position + fr * 25.0), 3.0, 0)
	var tiros_m := pl.tiros_canhao
	var capsulas0 := _capsulas()
	pl.auto_metralha = true
	await _mirando(3.0, an.global_position + fr * 25.0, pl)
	pl.auto_metralha = false
	print("    metralhadora: %d balas, %d acertos, %d mortos; %d cápsulas" % [pl.balas, pl.acertos, pl.mortos_bala, _capsulas() - capsulas0])
	var esperadas := (3.0 - Num.ANDADOR_GIRA) * Num.CERCO_CADENCIA
	_ok(pl.balas > esperadas * 0.75 and pl.balas < esperadas * 1.25, "a metralhadora do cerco deu %d balas em 3 s (esperadas %.0f)" % [pl.balas, esperadas])
	_ok(pl.mortos_bala > 0, "a metralhadora do cerco não matou nenhum inseto")
	_ok(_capsulas() > capsulas0, "a metralhadora do cerco não soltou cápsulas")
	_ok(pl.tiros_canhao == tiros_m, "a metralhadora disparou o canhão")
	# os botões (doc §70): R2 é a metralhadora, L2 o canhão; o R1 andando não solta morteiros
	var b0 := pl.balas
	await _botao(pl, "atirar", 1.2)
	var balas_r2 := pl.balas - b0
	var canhao_r2 := pl.tiros_canhao - tiros_m
	await _segundos(Num.CERCO_CANHAO_ESPERA)
	b0 = pl.balas
	var t0 := pl.tiros_canhao
	await _botao(pl, "mirar", 0.3)
	await _segundos(0.3)
	print("    botões: R2 deu %d balas e %d tiros de canhão; L2 deu %d tiros de canhão e %d balas" % [balas_r2, canhao_r2, pl.tiros_canhao - t0, pl.balas - b0])
	_ok(balas_r2 > 0 and canhao_r2 == 0, "no cerco, o R2 não atirou a metralhadora (ou disparou o canhão)")
	_ok(pl.tiros_canhao == t0 + 1 and pl.balas == b0, "no cerco, o L2 não disparou o canhão (ou atirou a metralhadora)")
	await _botao(pl, "granada", 0.6)
	_ok(pl.morteiros_soltos == 0, "andando, o R1 soltou morteiros")
	# os morteiros não saem sem ancorar
	pl.auto_morteiro = true
	await _mirando(1.0, an.global_position + fr * 50.0, pl)
	pl.auto_morteiro = false
	_ok(pl.morteiros_soltos == 0, "sem ancorar, saíram %d morteiros" % pl.morteiros_soltos)
	# ancora: mandando andar, fica no lugar
	pl.ancorar(true)
	var fim_a := Time.get_ticks_msec() + int(6.0 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim_a and not an.ancorado():
		await get_tree().physics_frame
	_ok(an.ancorado() and pl.ancoragens == 1, "o cerco não ancorou")
	var pa := an.global_position
	pl.auto_comando = Vector2(0, 1)
	await _segundos(1.5)
	pl.auto_comando = Vector2.ZERO
	var mexeu := Vector2(an.global_position.x - pa.x, an.global_position.z - pa.z).length()
	_ok(mexeu < 0.3, "ancorado, o cerco andou %.2f m" % mexeu)
	# os seis morteiros em arco num bando a 55 m
	sim.limpar()
	var alvo := _no_chao(an.global_position + fr * 55.0)
	sim.soltar(30, alvo, 4.0, 0)
	pl.auto_morteiro = true
	await _mirando(2.2, alvo, pl)
	pl.auto_morteiro = false
	var soltos := pl.morteiros_soltos
	var recarregando := pl.recarga_morteiros > 0.0 and pl.morteiros == 0
	var mais_alto := -INF
	var fim_v := Time.get_ticks_msec() + int(4.5 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim_v:
		await get_tree().physics_frame
		for f in pl._voando:
			mais_alto = maxf(mais_alto, Vector3(f["pos"]).y - an.global_position.y)
	print("    morteiros ancorado: %d soltos, %d mortos; o arco subiu %.0f m; recarregando %s" % [soltos, pl.mortos_morteiro, mais_alto, recarregando])
	_ok(soltos == Num.CERCO_MORTEIROS, "ancorado, saíram %d morteiros (esperado %d, um tubo por vez)" % [soltos, Num.CERCO_MORTEIROS])
	_ok(pl.mortos_morteiro > 0, "os morteiros não mataram nenhum inseto")
	_ok(recarregando, "vazios, os tubos não começaram a recarregar")
	_ok(mais_alto > 10.0 or soltos == 0, "os morteiros não subiram em arco (%.1f m)" % mais_alto)
	await _segundos(Num.CERCO_MORTEIRO_RECARGA + 0.5)
	_ok(pl.morteiros == Num.CERCO_MORTEIROS and pl.recarga_morteiros == 0.0, "os tubos não recarregaram: %d" % pl.morteiros)
	# ancorado, o R1 solta os morteiros (doc §67)
	var m0 := pl.morteiros_soltos
	await _botao(pl, "granada", 0.6)
	print("    botões: R1 ancorado soltou %d morteiros" % (pl.morteiros_soltos - m0))
	_ok(pl.morteiros_soltos > m0, "ancorado, o R1 não soltou morteiros")
	# o canhão também atira ancorado
	var tiros := pl.tiros_canhao
	sim.soltar(12, _no_chao(an.global_position + fr * 45.0), 3.0, 0)
	pl.auto_canhao = true
	await _mirando(2.6, an.global_position + fr * 45.0, pl)
	pl.auto_canhao = false
	_ok(pl.tiros_canhao > tiros, "ancorado, o canhão não atirou")
	# ancorado, mirando para trás: a torre para no limite e o cano não entra nos morteiros de pé
	var atras_mira := an.global_position + an.global_basis.z * 40.0
	var jogado := 0.0  # 3 s do jogo (não do relógio: com o Mac ocupado, a física atrasa e a torre gira menos)
	var mais := 0.0
	while jogado < 3.0:
		pl.auto_mira = _no_chao(atras_mira)
		await get_tree().physics_frame
		jogado += get_physics_process_delta_time()
		mais = maxf(mais, absf(wrapf(an.torre.rotation.y, -PI, PI)))
	print("    ancorado, mirando para trás: a torre parou a %.0f°" % rad_to_deg(mais))
	_ok(mais <= Pilotagem.CERCO_TORRE_LIMITE + 0.01 and mais > Pilotagem.CERCO_TORRE_LIMITE - 0.05, "ancorado, a torre virou %.2f rad para trás (limite %.2f)" % [mais, Pilotagem.CERCO_TORRE_LIMITE])
	# sai ancorado (pela escotilha de trás, por cima das patas abertas)
	sim.limpar()
	pl.auto = false
	_ok(j._agir_maquina(), "△ / E não saiu do cerco")
	await _segundos(2.8)
	_ok(pl.estado == Pilotagem.Estado.FORA and arm.visible and not arm.travado, "não saiu do cerco: o robô ficou preso ou escondido")
	_ok(j.enxame.robo_ativo and not an.presa_ativa, "saindo do cerco, o enxame não voltou para o robô")
	var longe := Vector2(arm.global_position.x - an.global_position.x, arm.global_position.z - an.global_position.z).length()
	var atras := (an.global_transform.affine_inverse() * arm.global_position).z
	print("    saiu ancorado a %.1f m do meio (%.1f m atrás); o cerco segue ancorado: %s" % [longe, atras, an.ancorado()])
	_ok(longe < 4.5 and atras > 1.5, "o robô saiu do cerco fora da escotilha de trás (%.1f m do meio, %.1f m atrás)" % [longe, atras])
	_ok(an.ancorado(), "o cerco desancorou sozinho com o robô saindo")
	# entra de novo, ancorado, e sem vida ejeta
	await _segundos(0.4)
	_ok(j.maquina_perto() == pl and j._agir_maquina(), "não entrou de novo no cerco ancorado")
	var fim_b := Time.get_ticks_msec() + int(7.0 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim_b and pl.estado != Pilotagem.Estado.DENTRO:
		await get_tree().physics_frame
	_ok(pl.estado == Pilotagem.Estado.DENTRO, "não terminou de entrar no cerco ancorado")
	pl.vida = 5.0
	an.levar_mordida(10.0)
	_ok(pl.destruido and pl.estado == Pilotagem.Estado.FORA and arm.visible and not arm.travado, "sem vida, o robô não ejetou do cerco")
	await _segundos(2.5)
	_ok(arm.estado == Armadura.Estado.CHAO and j.maquina_perto() != pl, "ejetado do cerco, o robô não chegou ao chão ou dá para entrar no cerco destruído")
	pl.restaurar()
	await _segundos(0.3)
	_ok(not pl.destruido and pl.vida == Num.CERCO_VIDA and an.ancora < 0.5 and an.global_position.distance_to(vaga.origin) < 0.5, "tentar de novo não devolveu o cerco inteiro e desancorado à vaga")
	print("    cerco: entradas %d, saídas %d, ejeções %d, ancoragens %d" % [pl.entradas, pl.saidas, pl.ejecoes, pl.ancoragens])


## O leve pilotado (doc §69): entra por trás (a traseira sobe), corre, vai ao máximo (o analógico até o fim, ou o
## Shift andando para a frente: mais rápido e as luzes acesas; sem andar para a frente, nada), a arma leve do queixo
## mata e não passa do limite para os lados, os pés pisam leve, sai por trás e, sem vida, ejeta.
func _pilotagem_leve() -> void:
	print("  leve pilotado")
	var pl := j.leve
	var an := pl.andador
	var arm := j.armadura
	var sim: Object = j.enxame.sim
	var vaga := j.base.vaga_leve()
	sim.limpar()
	_ok(pl.tipo == "leve" and an.tipo == "leve" and j.maquinas()[0] == pl, "a primeira máquina não é o leve")
	_ok(an.global_position.distance_to(vaga.origin) < 0.5, "o leve não está na vaga (%.1f m dela)" % an.global_position.distance_to(vaga.origin))
	_na_porta(pl)
	await _segundos(0.4)
	_ok(j.maquina_perto() == pl, "atrás do leve, a máquina oferecida não é o leve")
	_ok(j._agir_maquina(), "△ / E não entrou no leve")
	var fim := Time.get_ticks_msec() + int(7.0 * 1000.0 / Engine.time_scale)
	var abriu := 0.0
	while Time.get_ticks_msec() < fim and pl.estado != Pilotagem.Estado.DENTRO:
		await get_tree().physics_frame
		abriu = maxf(abriu, absf(an.porta.rotation.x))
	await _segundos(0.4)
	_ok(pl.estado == Pilotagem.Estado.DENTRO and j.pilotada() == pl, "não terminou de entrar no leve (estado %d)" % pl.estado)
	_ok(abriu > 1.3 and absf(an.porta.rotation.x) < 0.05, "a traseira do leve não abriu e fechou (%.2f rad)" % abriu)
	_ok(arm.travado and not arm.visible and an.presa_ativa and not j.enxame.robo_ativo, "dentro do leve, o robô não ficou escondido ou o enxame não passou para o leve")
	# corre
	pl.auto = true
	var p0 := an.global_position
	pl.auto_comando = Vector2(0, 1)
	await _segundos(3.0)
	var andou := Vector2(an.global_position.x - p0.x, an.global_position.z - p0.z).length()
	var vel := an.vel.length()
	# o motor no máximo: mais rápido, as luzes acesas; soltou, volta
	var vmax := 0.0
	var luz := 0.0
	var luz0 := an.brilho_potencia()
	pl.auto_potencia = true
	await _segundos(0.05)
	var fim_m := Time.get_ticks_msec() + int(1.5 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim_m:
		await get_tree().physics_frame
		vmax = maxf(vmax, an.vel.length())
		luz = maxf(luz, an.brilho_potencia())
	pl.auto_potencia = false
	await _segundos(1.2)
	var voltou := an.vel.length()
	var apagou := an.potencia < 0.05 and an.brilho_potencia() < 1.0
	print("    correu %.1f m em 3 s (%.1f m/s); no máximo: até %.1f m/s, luzes %.2f → %.2f; soltou: %.1f m/s; %d pisões" % [andou, vel, vmax, luz0, luz, voltou, pl.pisoes])
	_ok(andou > 15.0 and absf(vel - an.vel_frente) < 0.3, "pilotado, o leve correu só %.1f m em 3 s (%.1f m/s)" % [andou, vel])
	_ok(vmax > an.vel_potencia - 1.5 and pl.potencias == 1, "o motor no máximo não acelerou o leve (%.1f m/s, %d vezes)" % [vmax, pl.potencias])
	_ok(luz > 3.0 and luz0 < 1.0, "as luzes da potência não acenderam (%.2f → %.2f)" % [luz0, luz])
	_ok(apagou and absf(voltou - an.vel_frente) < 0.6, "soltando, o motor não voltou ao normal (potência %.2f, %.1f m/s)" % [an.potencia, voltou])
	_ok(pl.pisoes > 10, "o leve correu sem pisar (%d pisões)" % pl.pisoes)
	# vira de lado (para não voltar contra o módulo); parado, o máximo não empurra nem acende
	pl.auto_comando = Vector2(1, 0)
	await _segundos(0.7)
	pl.auto_comando = Vector2.ZERO
	pl.auto_potencia = true
	await _segundos(1.0)
	var parado := an.potencia < 0.05 and an.vel.length() < 0.3
	pl.auto_potencia = false
	_ok(parado, "sem andar para a frente, o máximo ligou (potência %.2f, %.1f m/s)" % [an.potencia, an.vel.length()])
	# pelos botões de verdade: W + Shift
	pl.auto = false
	Input.action_press("frente")
	Input.action_press("correr")
	await _segundos(0.6)
	var pelo_shift := an.potencia
	Input.action_release("correr")
	Input.action_release("frente")
	pl.auto = true
	pl.auto_comando = Vector2.ZERO
	_ok(pelo_shift > 0.6 and pl.potencias == 2, "W + Shift não levou o leve ao máximo (potência %.2f)" % pelo_shift)
	await _segundos(2.0)
	# a arma leve num bando a 22 m
	var fr := -an.global_basis.z
	fr.y = 0.0
	fr = fr.normalized()
	sim.soltar(16, _no_chao(an.global_position + fr * 22.0), 3.0, 0)
	var capsulas0 := _capsulas()
	pl.auto_metralha = true
	await _mirando(2.5, an.global_position + fr * 22.0, pl)
	pl.auto_metralha = false
	var esperadas := (2.5 - Num.LEVE_GIRA) * Num.LEVE_CADENCIA
	print("    arma leve: %d balas (esperadas %.0f), %d acertos, %d mortos; %d cápsulas" % [pl.balas, esperadas, pl.acertos, pl.mortos_bala, _capsulas() - capsulas0])
	_ok(pl.balas > esperadas * 0.75 and pl.balas < esperadas * 1.25, "a arma leve deu %d balas em 2,5 s (esperadas %.0f)" % [pl.balas, esperadas])
	_ok(pl.mortos_bala > 0, "a arma leve não matou nenhum inseto")
	_ok(_capsulas() > capsulas0, "a arma leve não soltou cápsulas")
	_ok(pl.calor == 0.0 and not pl.fervendo, "a arma leve esquentou (%.2f): só a metralhadora do andador e do cerco esquenta" % pl.calor)
	# a arma do teto gira os 360° (doc §70): mirando para trás, ela vira até as costas, sem virar o leve
	sim.limpar()
	var rumo0 := an.global_rotation.y
	var costas := an.global_position + an.global_basis.z * 30.0 + an.global_basis.x * 0.5
	var jogado := 0.0  # tempo do jogo (com o Mac ocupado, o relógio corre mais que a física)
	var mais := 0.0
	while jogado < 1.5:
		pl.auto_mira = _no_chao(costas)
		await get_tree().physics_frame
		jogado += get_physics_process_delta_time()
		mais = maxf(mais, absf(wrapf(an.torre.rotation.y, -PI, PI)))
	var virou_leve := absf(wrapf(an.global_rotation.y - rumo0, -PI, PI))
	# atirando para trás, as balas acertam
	sim.soltar(12, _no_chao(an.global_position + an.global_basis.z * 20.0), 3.0, 0)
	var mortos_atras := pl.mortos_bala
	pl.auto_metralha = true
	await _mirando(2.0, an.global_position + an.global_basis.z * 20.0, pl)
	pl.auto_metralha = false
	mortos_atras = pl.mortos_bala - mortos_atras
	print("    mirando para trás: a arma do teto virou %.0f° (o leve %.0f°); atirando para trás, %d mortos" % [rad_to_deg(mais), rad_to_deg(virou_leve), mortos_atras])
	_ok(mais > PI - 0.15, "a arma do teto não chegou às costas (%.0f°)" % rad_to_deg(mais))
	_ok(virou_leve < 0.05, "mirando para trás, o leve virou junto (%.2f rad)" % virou_leve)
	_ok(mortos_atras > 0, "a arma do teto não matou nada atrás do leve")
	sim.limpar()
	# saindo com a arma para trás, ela volta para a frente antes de a traseira subir
	pl.auto_mira = _no_chao(costas)
	await _segundos(0.8)
	# sai por trás
	pl.auto_mira = Vector3.INF
	pl.auto = false
	_ok(j._agir_maquina(), "△ / E não saiu do leve")
	await _segundos(2.6)
	_ok(absf(wrapf(an.torre.rotation.y, -PI, PI)) < 0.05, "saindo do leve, a arma do teto não voltou para a frente (%.2f rad)" % an.torre.rotation.y)
	_ok(pl.estado == Pilotagem.Estado.FORA and arm.visible and not arm.travado, "não saiu do leve: o robô ficou preso ou escondido")
	var atras := (an.global_transform.affine_inverse() * arm.global_position).z
	_ok(atras > 1.2, "o robô não saiu por trás do leve (%.1f m atrás)" % atras)
	_ok(j.enxame.robo_ativo and not an.presa_ativa, "saindo do leve, o enxame não voltou para o robô")
	# entra de novo e, sem vida, ejeta; tentar de novo devolve o leve à vaga
	await _segundos(0.4)
	_ok(j.maquina_perto() == pl and j._agir_maquina(), "não entrou de novo no leve")
	fim = Time.get_ticks_msec() + int(7.0 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim and pl.estado != Pilotagem.Estado.DENTRO:
		await get_tree().physics_frame
	pl.vida = 5.0
	an.levar_mordida(10.0)
	_ok(pl.destruido and pl.estado == Pilotagem.Estado.FORA and arm.visible and not arm.travado, "sem vida, o robô não ejetou do leve")
	await _segundos(2.5)
	pl.restaurar()
	await _segundos(0.3)
	_ok(not pl.destruido and pl.vida == Num.LEVE_VIDA and an.potencia == 0.0 and an.global_position.distance_to(vaga.origin) < 0.5, "tentar de novo não devolveu o leve inteiro à vaga")
	print("    leve: entradas %d, saídas %d, ejeções %d, no máximo %d" % [pl.entradas, pl.saidas, pl.ejecoes, pl.potencias])


## As armas das máquinas ferem os ninhos (doc §66): o foguete do andador, o canhão e o morteiro do cerco tiram a
## vida do ninho (3× por estourarem, como as do robô, e até metade dela num golpe), e o primeiro estouro solta os
## guardas.
func _ninho() -> void:
	print("  ninho")
	var nn := j.ninhos
	var k := 0
	var p := nn.pos(k) + Vector3(0, 1.0, 0)
	var vivos0 := int(j.enxame.sim.vivos())
	var guardas0 := int(nn.lista[k]["guardas"])
	var tirou: Array[float] = []
	for qual in ["foguete", "canhao", "morteiro"]:
		var antes := float(nn.lista[k]["vida"])
		(j.pilotagem if qual == "foguete" else j.cerco)._estourar(p, qual)
		tirou.append(antes - float(nn.lista[k]["vida"]))
		nn.lista[k]["vida"] = Ninhos.VIDA  # inteiro de novo, para o próximo
	# os guardas saem pelas bocas aos poucos (`Ninhos.GUARDA_RITMO`)
	await _segundos(3.0)
	var saiu := int(j.enxame.sim.vivos()) - vivos0
	print("    o ninho (%s, vida %.0f) perdeu: foguete %.0f, canhão %.0f, morteiro %.0f; %d guardas saíram" % [nn.lista[k]["tipo"], Ninhos.VIDA, tirou[0], tirou[1], tirou[2], saiu])
	_ok(absf(tirou[0] - Num.ANDADOR_FOGUETE_DANO * Ninhos.EXPLOSAO) < 0.01, "o foguete do andador tirou %.0f do ninho" % tirou[0])
	_ok(absf(tirou[1] - Ninhos.VIDA * Ninhos.GOLPE_MAX) < 0.01 and absf(tirou[2] - Ninhos.VIDA * Ninhos.GOLPE_MAX) < 0.01, "o canhão e o morteiro do cerco tiraram %.0f e %.0f do ninho (esperado metade da vida)" % [tirou[1], tirou[2]])
	_ok(int(nn.lista[k]["guardas"]) > guardas0 and saiu > 0, "o ninho ferido pelo andador não soltou os guardas")
	j.enxame.sim.limpar()


## Os pés não pisam dentro de um sólido (doc §66): o andador anda rente a um muro que pegaria os pés de um lado
## 0,3 m por dentro; esses pés encolhem ou giram em volta do quadril e nenhum fica cravado dentro do muro.
func _pes_no_muro() -> void:
	print("  pés no muro")
	_montar()
	await get_tree().physics_frame
	var lado := 0.0
	for p in a.patas:
		lado = maxf(lado, p.casa.x)
	var face := lado - 0.3  # a cara de dentro do muro, no espaço do andador
	var muro := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1.0, 2.4, 16.0)
	forma.shape = caixa
	muro.add_child(forma)
	j.add_child(muro)
	muro.global_transform = Transform3D(a.global_basis, a.global_transform * Vector3(face + 0.5, 0.0, -11.5))
	await get_tree().physics_frame
	var inv := muro.global_transform.affine_inverse()
	var desvios0 := a.desvios
	var pior := -INF  # quanto um pé cravado passou da cara de dentro do muro (negativo: ficou fora)
	var pior_pe := ""
	a.comando = Vector2(0, 1)
	var fim := Time.get_ticks_msec() + int(4.0 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim:
		await get_tree().physics_frame
		for p in a.patas:
			if p.t >= 0.0:
				continue
			var l := inv * p.pe_mundo
			if absf(l.z) < 8.0 and l.y < 1.2 and l.x + 0.5 > pior:
				pior = l.x + 0.5
				pior_pe = p.nome
	a.comando = Vector2.ZERO
	await _segundos(1.0)
	print("    rente ao muro: %d pés desviaram; o pé mais perto ficou a %.2f m da cara do muro" % [a.desvios - desvios0, -pior])
	_ok(a.desvios > desvios0, "andando rente ao muro, nenhum pé desviou")
	_ok(pior < -0.2, "o pé %s pisou dentro do muro (%.2f m além da cara)" % [pior_pe, pior])
	a.queue_free()
	muro.queue_free()


## O hangar, a sucata e o conserto das máquinas (doc §66).
func _conserto() -> void:
	print("  conserto")
	var pl := j.pilotagem
	var an := pl.andador
	var b := j.base
	j.enxame.sim.limpar()
	var vaga := pl.vaga()
	var rumo_vaga := vaga.basis.get_euler().y
	var fora := vaga.origin - b.modulo.centro()
	fora.y = 0.0
	fora = fora.normalized()
	var longe := _no_chao(vaga.origin + fora * 12.0)
	var g: Dictionary = {}
	for gg in j.hangar.gruas:
		if gg["tipo"] == pl.tipo:
			g = gg
	_ok(not g.is_empty() and float(g["ang"]) >= Hangar.SOBE - 0.01, "o guindaste do andador não está recolhido")
	# a sucata longe da vaga: só o drone conserta, mais devagar e mais caro, e ela levanta inteira
	pl.restaurar({"pos": longe, "rumo": 0.6, "vida": 0.0, "destruido": true})
	await _segundos(0.5)
	var custo := pl.custo_conserto()
	var esperado := ceili(pl.vida_max * Num.CONSERTO * Num.SUCATA_CONSERTO - 0.001)
	_ok(pl.destruido and not pl.na_vaga() and not pl.pode_entrar() and an.agacha > 0.9, "longe da vaga, a sucata não ficou sucata (ou dá para entrar)")
	_ok(custo == esperado, "a sucata custa %d (esperado %d)" % [custo, esperado])
	_ok(pl in b.maquinas_feridas() and b.custo_conserto() >= custo, "a base não conta a sucata nos consertos")
	_ok(not pl.pede_guindaste and not pl.consertando_hangar, "o guindaste consertando longe da vaga")
	j.partida.metal = 600
	var predios := b.custo_predios()
	var metal0 := j.partida.metal
	var reer0 := pl.reerguidas
	var pedido := b.pedir_conserto()
	_ok(pedido == "", "o drone não aceitou consertar: " + pedido)
	var t0 := Time.get_ticks_msec()
	var fim := t0 + int(90.0 * 1000.0 / Engine.time_scale)
	var foi := false
	while Time.get_ticks_msec() < fim and (pl.destruido or b.consertando):
		await get_tree().physics_frame
		foi = foi or b.conserto_maquina == pl
	var levou := (Time.get_ticks_msec() - t0) * 0.001 * Engine.time_scale
	var gasto := metal0 - j.partida.metal
	print("    sucata a %.0f m do módulo: o drone consertou em %.0f s, %d de metal (a sucata %d, os prédios %d)" % [Vector2(longe.x - b.modulo.centro().x, longe.z - b.modulo.centro().z).length(), levou, gasto, custo, predios])
	_ok(foi, "o drone não foi à sucata")
	_ok(not pl.destruido and pl.reerguidas == reer0 + 1 and not pl.ferida() and an.agacha < 0.05, "a sucata não levantou consertada")
	_ok(absi(gasto - custo - predios) <= 2, "o drone gastou %d de metal (esperado %d)" % [gasto, custo + predios])
	_ok(not b.consertando and b.conserto_maquina == null, "o drone não acabou o conserto")
	# ferido na vaga: a munição enche; só com o metal de um corpo novo, o guindaste não conserta
	pl.restaurar({"pos": vaga.origin, "rumo": rumo_vaga, "vida": pl.vida_max * 0.5})
	pl.foguetes = 2
	var rec0 := pl.recarregadas
	var reserva := Montagem.corpo_custo()  # (o guindaste pode gastar o que passa disso)
	j.partida.metal = reserva
	await _segundos(1.0)
	_ok(pl.na_vaga() and pl.foguetes == Num.ANDADOR_FOGUETES and pl.recarregadas > rec0, "na vaga, os foguetes não encheram (%d)" % pl.foguetes)
	_ok(pl.hangar_sem_metal and not pl.consertando_hangar and absf(pl.vida - pl.vida_max * 0.5) < 0.01 and j.partida.metal == reserva, "só com o metal de um corpo novo, o guindaste consertou")
	_ok(not pl in b.maquinas_feridas(), "a máquina na vaga conta para o drone (quem conserta é o hangar)")
	# com metal: a lança baixa, a cabeça desce, solda até inteiro e recolhe
	j.partida.metal = 600
	metal0 = j.partida.metal
	var gasto_h0 := pl.hangar_gasto
	var baixou := false
	var soldou := false
	var antes := 0  # quadros soldando com o guindaste ainda baixando
	t0 = Time.get_ticks_msec()
	fim = t0 + int(30.0 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim and pl.ferida():
		await get_tree().physics_frame
		baixou = baixou or (float(g["ang"]) <= 0.001 and float(g["desce"]) >= 0.999)
		if pl.consertando_hangar:
			soldou = true
			if not baixou:
				antes += 1
	levou = (Time.get_ticks_msec() - t0) * 0.001 * Engine.time_scale
	gasto = metal0 - j.partida.metal
	var preco := ceili(pl.vida_max * 0.5 * Num.CONSERTO)
	print("    ferido na vaga (50%%): o guindaste baixou e consertou em %.0f s, %d de metal (esperado %d)" % [levou, gasto, preco])
	_ok(baixou and soldou and antes == 0, "o guindaste não baixou antes de soldar (baixou %s, soldou %s, %d quadros antes)" % [baixou, soldou, antes])
	_ok(not pl.ferida(), "o guindaste não terminou o conserto")
	_ok(absi(gasto - preco) <= 1 and pl.hangar_gasto - gasto_h0 == gasto, "o guindaste gastou %d de metal (esperado %d)" % [gasto, preco])
	await _segundos(6.0)
	_ok(float(g["ang"]) >= Hangar.SOBE - 0.01 and float(g["desce"]) <= 0.001 and not pl.pede_guindaste, "consertado, o guindaste não recolheu")
	# a sucata na vaga: o guindaste também conserta (devagar), e ela levanta
	reer0 = pl.reerguidas
	pl.restaurar({"pos": vaga.origin, "rumo": rumo_vaga, "vida": 0.0, "destruido": true})
	t0 = Time.get_ticks_msec()
	fim = t0 + int(80.0 * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim and pl.destruido:
		await get_tree().physics_frame
	levou = (Time.get_ticks_msec() - t0) * 0.001 * Engine.time_scale
	print("    sucata na vaga: levantou em %.0f s" % levou)
	_ok(not pl.destruido and pl.reerguidas == reer0 + 1, "a sucata na vaga não levantou")
	# o retrato da calma guarda as máquinas como estavam, e tentar de novo as devolve assim
	var cerco := j.cerco
	var p_r := _no_chao(vaga.origin + fora * 7.0 + fora.cross(Vector3.UP) * 3.0)
	pl.restaurar({"pos": p_r, "rumo": 1.1, "vida": 300.0})
	cerco.restaurar({"pos": cerco.vaga().origin, "rumo": cerco.vaga().basis.get_euler().y, "vida": 0.0, "destruido": true, "ancora": 1.0})
	await _segundos(0.3)
	j._ao_mudar(Partida.Fase.CALMA)
	pl.restaurar({"pos": longe, "rumo": 0.0, "vida": 0.0, "destruido": true})  # a horda: o andador vira sucata longe
	cerco.restaurar()  # e o cerco, inteiro
	j._restaurar(j._retrato)
	await _segundos(0.5)
	var ra: Dictionary = j._retrato["maquinas"]["andador"]
	print("    tentar de novo: o andador a %.2f m de onde estava, vida %.0f; o cerco sucata %s, âncora %.2f" % [an.global_position.distance_to(p_r), pl.vida, cerco.destruido, cerco.andador.ancora])
	_ok(an.global_position.distance_to(p_r) < 0.1 and absf(wrapf(an.global_rotation.y - 1.1, -PI, PI)) < 0.01 and absf(pl.vida - 300.0) < 0.5 and not pl.destruido, "tentar de novo não devolveu o andador como estava na calma")
	_ok(cerco.destruido and cerco.andador.ancora > 0.99 and cerco.na_vaga(), "tentar de novo não devolveu o cerco como estava (sucata ancorada na vaga)")
	_ok(absf(float(ra["vida"]) - 300.0) < 0.5 and not bool(ra["destruido"]), "o retrato regravado na volta pegou as máquinas antes de elas voltarem")


## O robô no chão, de pé, 0,85 m para fora da soleira da porta da máquina (a capota da frente do andador, doc §59;
## a escotilha de trás do cerco, §61); `do_outro_lado`, a mesma distância do meio, mas do lado oposto (ele contorna
## a máquina para entrar).
func _na_porta_do_andador(do_outro_lado := false) -> void:
	_na_porta(j.pilotagem, do_outro_lado)


func _na_porta(pl: Pilotagem, do_outro_lado := false) -> void:
	var an := pl.andador
	var z := an.soleira.z + an.entrada * 0.85
	var p := an.global_transform * Vector3(0, 0, -z if do_outro_lado else z)
	p.y = TerrenoTeste.altura(p.x, p.z) + 0.1
	j.armadura.teleportar(p, Armadura.Estado.CHAO)


## Por `s` segundos, a máquina (o andador, se nenhuma) mira no inseto mais perto de `onde` (ou em `onde`).
func _mirando(s: float, onde: Vector3, maquina: Pilotagem = null) -> void:
	var pl := maquina if maquina else j.pilotagem
	var sim: Object = j.enxame.sim
	var fim := Time.get_ticks_msec() + int(s * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < fim:
		var alvo: Vector3 = sim.mais_perto(pl.andador.global_position, maxf(60.0, pl.andador.global_position.distance_to(onde) + 15.0))
		pl.auto_mira = alvo + Vector3(0, 0.3, 0) if alvo.is_finite() else _no_chao(onde)
		await get_tree().physics_frame


## Aperta um botão do controle por `s` s com a máquina fora do modo automático (como a mão do jogador).
func _botao(pl: Pilotagem, acao: String, s: float) -> void:
	var era := pl.auto
	pl.auto = false
	Input.action_press(acao)
	await _segundos(s)
	Input.action_release(acao)
	await get_tree().physics_frame
	pl.auto = era


func _capsulas() -> int:
	var c := get_tree().current_scene.get_node_or_null("Capsulas") as Capsulas
	return c.soltas if c else 0


# ---------------------------------------------------------------- as fotos

func fotografar(jogo: Jogo) -> void:
	j = jogo
	j.partida.tempo = 99999.0
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 34.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	j.armadura.visible = false
	await _esperar(5)
	_montar()
	var robo := TropaVisual.new("robo")  # a escala, andando junto
	j.add_child(robo)
	a.comando = Vector2(0, 1)
	await _segundos(3.0)
	# seis quadros de uma passada (duas diagonais), de lado; o robô anda junto, para a escala
	var tp := a._tempo_passo()
	for i in 6:
		var xf := a.global_transform
		robo.global_position = _no_chao(xf * Vector3(3.2, 0, 0.6))
		robo.rumo = a.global_rotation.y
		robo.vel = a.vel
		Engine.time_scale = 0.0005
		cam.global_position = xf * Vector3(-10.5, 2.0, 0.0)
		cam.look_at(xf * Vector3(0, 1.3, 0), Vector3.UP)
		await _foto("passo_%d" % (i + 1))
		Engine.time_scale = 1.0
		await _segundos(tp / 3.0)
	# de frente, andando
	robo.visible = false
	Engine.time_scale = 1.0
	await _segundos(0.4)
	Engine.time_scale = 0.0005
	var xf2 := a.global_transform
	cam.fov = 40.0
	cam.global_position = xf2 * Vector3(-4.5, 2.4, -9.5)
	cam.look_at(xf2 * Vector3(0, 1.4, 0), Vector3.UP)
	await _foto("de_frente")
	# virando parado
	Engine.time_scale = 1.0
	a.comando = Vector2(1, 0)
	await _segundos(2.5)
	Engine.time_scale = 0.0005
	var xf3 := a.global_transform
	cam.global_position = xf3 * Vector3(-6.5, 3.4, -6.5)
	cam.look_at(xf3 * Vector3(0, 1.2, 0), Vector3.UP)
	await _foto("virando")
	cam.global_position = xf3 * Vector3(0.0, 13.0, -3.0)
	cam.look_at(xf3 * Vector3(0, 0, 0), Vector3.UP)
	await _foto("de_cima")
	Engine.time_scale = 1.0
	_folha()
	print("FOTO ANDADOR OK (%d fotos)" % _n)
	j.fechar(0)


## Pilotado (doc §50): o robô entrando pela capota, a metralhadora e os foguetes num bando (pela câmera do jogo,
## com a tela, e de lado) e o andador destruído, com o robô ejetado.
func fotografar_pilotado(jogo: Jogo) -> void:
	j = jogo
	_prefixo = "pilotado"
	j.partida.tempo = 99999.0
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 40.0
	j.add_child(cam)
	var pl := j.pilotagem
	var an := pl.andador
	var sim: Object = j.enxame.sim
	await _esperar(5)
	# entrando: o robô abaixado na soleira, a capota aberta
	_na_porta_do_andador()
	await _segundos(0.5)
	pl.agir()
	while pl.estado == Pilotagem.Estado.ENTRANDO and pl._t < pl._chega + Pilotagem.ENTRA * 0.3:
		await get_tree().physics_frame
	await _externa(Vector3(-3.6, 2.0, -5.2), Vector3(0, 1.0, -1.4), "entrando")
	while pl.estado != Pilotagem.Estado.DENTRO:
		await get_tree().physics_frame
	# sai um pouco da base e para; um bando vem de frente
	pl.auto = true
	pl.auto_comando = Vector2(0, 1)
	await _segundos(2.5)
	pl.auto_comando = Vector2.ZERO
	await _segundos(1.5)
	var fr := -an.global_basis.z
	fr.y = 0.0
	fr = fr.normalized()
	j.camera.yaw = an.global_rotation.y + 0.12
	j.camera.pitch = -0.16
	sim.soltar(60, _no_chao(an.global_position + fr * 30.0), 6.0, 0)
	pl.auto_metralha = true
	await _mirando(1.6, an.global_position + fr * 30.0)
	await _depois_da_bala()
	await _do_jogo("metralha")
	await _mirando(0.5, an.global_position + fr * 30.0)
	await _depois_da_bala()
	await _externa(Vector3(-8.5, 2.3, -1.5), Vector3(0, 1.8, -3.5), "metralha_de_lado")
	await _mirando(0.4, an.global_position + fr * 30.0)
	await _depois_da_bala()
	await _externa(Vector3(4.2, 3.6, 4.6), Vector3(0, 2.3, -2.0), "metralha_de_tras")
	pl.auto_metralha = false
	# os foguetes: no ar e estourando
	sim.soltar(40, _no_chao(an.global_position + fr * 34.0), 6.0, 0)
	pl.auto_foguete = true
	var soltos := pl.foguetes_soltos
	while pl.foguetes_soltos < soltos + 3:
		var alvo: Vector3 = sim.mais_perto(an.global_position + fr * 34.0, 20.0)
		pl.auto_mira = alvo if alvo.is_finite() else _no_chao(an.global_position + fr * 34.0)
		await get_tree().physics_frame
	await _do_jogo("foguetes")
	var estouros := int(EfeitosTiro.contagem.get("explosao", 0))
	while int(EfeitosTiro.contagem.get("explosao", 0)) == estouros:
		await get_tree().physics_frame
	await _segundos(0.12)
	await _do_jogo("estouro")
	pl.auto_foguete = false
	await _segundos(1.5)
	# sem vida: o robô ejeta e o andador fica queimando
	pl.vida = 5.0
	an.levar_mordida(10.0)
	await _segundos(0.35)
	await _externa(Vector3(-7.0, 3.0, 6.5), Vector3(0, 1.6, 2.0), "ejetando")
	await _segundos(3.0)
	sim.limpar()
	await _segundos(0.3)
	await _externa(Vector3(-6.5, 3.2, -6.5), Vector3(0, 1.1, 0), "destruido")
	_folha()
	print("FOTO PILOTADO OK (%d fotos; %d balas, %d foguetes)" % [_n, pl.balas, pl.foguetes_soltos])
	j.fechar(0)


## O cerco pilotado (doc §61): as vagas, a entrada por trás, o canhão e os morteiros.
func fotografar_cerco(jogo: Jogo) -> void:
	j = jogo
	_prefixo = "cerco"
	j.partida.tempo = 99999.0
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 40.0
	j.add_child(cam)
	var pl := j.cerco
	_maq = pl
	var an := pl.andador
	var sim: Object = j.enxame.sim
	await _esperar(5)
	# as duas vagas, de cima: o cerco a oeste do módulo, o andador a leste
	var c := j.base.modulo.centro()
	_na_porta(pl)
	await _segundos(0.6)
	Engine.time_scale = 0.0005
	cam.global_position = c + Vector3(-2.0, 15.0, 30.0)
	cam.look_at(c + Vector3(0, 1.0, 7.0), Vector3.UP)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _foto("vagas")
	j.camera.cam.make_current()
	Engine.time_scale = 1.0
	# o convite e a entrada pela escotilha de trás
	j.camera.yaw = an.global_rotation.y
	j.camera.pitch = -0.2
	await _segundos(0.4)
	await _do_jogo("convite")
	j._agir_maquina()
	while pl.estado == Pilotagem.Estado.ENTRANDO and pl._t < pl._chega + Pilotagem.ENTRA * 0.3:
		await get_tree().physics_frame
	await _externa(Vector3(4.2, 2.2, 6.0), Vector3(0, 1.0, 1.6), "entrando")
	while pl.estado != Pilotagem.Estado.DENTRO:
		await get_tree().physics_frame
	# sai da vaga e para; um bando vem de frente
	pl.auto = true
	pl.auto_comando = Vector2(0, 1)
	await _segundos(3.0)
	pl.auto_comando = Vector2.ZERO
	await _segundos(1.5)
	var fr := -an.global_basis.z
	fr.y = 0.0
	fr = fr.normalized()
	j.camera.yaw = an.global_rotation.y + 0.08
	j.camera.pitch = -0.12
	sim.soltar(50, _no_chao(an.global_position + fr * 42.0), 6.0, 0)
	pl.auto_canhao = true
	await _mirando(2.4, an.global_position + fr * 42.0, pl)
	await _depois_do_canhao(pl)
	await _do_jogo("canhao")
	await _mirando(0.3, an.global_position + fr * 42.0, pl)
	await _depois_do_canhao(pl)
	await _externa(Vector3(-7.5, 2.0, -2.5), Vector3(0, 2.0, -4.0), "canhao_de_lado")
	pl.auto_canhao = false
	# ancorado: as patas abertas, a barriga no chão, os morteiros de pé
	pl.ancorar(true)
	while not an.ancorado():
		await get_tree().physics_frame
	await _segundos(0.5)
	await _externa(Vector3(-6.0, 3.2, 6.5), Vector3(0, 0.9, 0.3), "ancorado")
	# os morteiros: saindo, no ar (pela câmera do jogo) e caindo no bando
	# (o bando entra quando os seis já estão no ar, para a foto pegar os estouros nele: no jogo, ele anda uns 15 m
	# enquanto o morteiro voa e a mira vai na frente dele)
	sim.limpar()
	var alvo := _no_chao(an.global_position + fr * 60.0)
	pl.auto_morteiro = true
	var soltos := pl.morteiros_soltos
	while pl.morteiros_soltos < soltos + 2:
		pl.auto_mira = alvo
		await get_tree().physics_frame
	await get_tree().process_frame
	await _externa(Vector3(5.5, 2.6, 7.0), Vector3(0, 3.0, 0.5), "morteiro_saindo")
	while pl.morteiros_soltos < soltos + Num.CERCO_MORTEIROS:
		pl.auto_mira = alvo
		await get_tree().physics_frame
	pl.auto_morteiro = false
	sim.soltar(60, alvo, 7.0, 0)
	await _segundos(0.25)
	await _externa(Vector3(-7.0, 1.6, 8.5), Vector3(0, 9.0, -12.0), "morteiros_no_ar")
	var estouros := int(EfeitosTiro.contagem.get("explosao", 0))
	while int(EfeitosTiro.contagem.get("explosao", 0)) < estouros + 2:
		await get_tree().physics_frame
	await _segundos(0.1)
	var meio := (an.global_position + alvo) * 0.5
	Engine.time_scale = 0.0005
	cam.global_position = meio + Vector3(0, 26.0, 0) - fr.cross(Vector3.UP) * 34.0
	cam.look_at(meio + fr * 12.0, Vector3.UP)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _foto("morteiros_caindo")
	j.camera.cam.make_current()
	Engine.time_scale = 1.0
	await _segundos(0.5)
	j.camera.pitch = -0.12
	await _do_jogo("recarregando")
	_folha()
	print("FOTO CERCO OK (%d fotos; %d tiros do canhão, %d morteiros, %d + %d mortos)" % [_n, pl.tiros_canhao, pl.morteiros_soltos, pl.mortos_canhao, pl.mortos_morteiro])
	j.fechar(0)


## As fotos do hangar e da sucata (doc §66).
func fotografar_hangar(jogo: Jogo) -> void:
	j = jogo
	_prefixo = "hangar"
	j.partida.tempo = 99999.0
	j.partida.metal = 900
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 40.0
	j.add_child(cam)
	var pl := j.pilotagem
	var cerco := j.cerco
	var b := j.base
	_maq = pl
	await _esperar(5)
	var c := b.modulo.centro()
	j.armadura.teleportar(_no_chao(c + Vector3(0, 0, -9.0)), Armadura.Estado.CHAO)
	await _segundos(0.6)
	# as duas vagas, com os guindastes recolhidos
	await _mundo(c + Vector3(-1.5, 8.5, 25.0), c + Vector3(0, 3.2, 5.0), "vagas")
	# a sucata longe da vaga: na bússola, e o convite de perto
	var vaga := pl.vaga()
	var fora := vaga.origin - c
	fora.y = 0.0
	fora = fora.normalized()
	var longe := _no_chao(vaga.origin + fora * 13.0)
	pl.restaurar({"pos": longe, "rumo": 0.6, "vida": 0.0, "destruido": true})
	await _segundos(1.0)
	var eu := _no_chao(c + fora * 6.0 - fora.cross(Vector3.UP) * 4.0)
	j.armadura.teleportar(eu, Armadura.Estado.CHAO)
	_olhar_de(eu, longe + fora.cross(Vector3.UP) * 9.0)
	await _segundos(0.4)
	await _do_jogo("sucata_na_bussola")
	eu = _no_chao(longe - fora * 6.5 + fora.cross(Vector3.UP) * 1.5)
	j.armadura.teleportar(eu, Armadura.Estado.CHAO)
	_olhar_de(eu, longe)
	await _segundos(0.4)
	await _do_jogo("sucata_convite")
	await _externa(Vector3(-5.5, 2.4, -5.0), Vector3(0, 0.6, 0), "sucata")
	# o drone soldando a sucata
	j.armadura.teleportar(_no_chao(c + Vector3(0, 0, -9.0)), Armadura.Estado.CHAO)
	b.pedir_conserto()
	while not (b.conserto_maquina == pl and b._drone.global_position.distance_to(b._sobre_a_maquina(pl)) < 0.5):
		await get_tree().physics_frame
	await _segundos(1.2)
	await _externa(Vector3(6.0, 3.6, 6.5), Vector3(0, 2.0, 0), "drone_soldando")
	b.parar_conserto()
	pl.restaurar()
	# o cerco ferido na vaga: o guindaste baixa, desce a cabeça e solda
	var vc := cerco.vaga()
	cerco.restaurar({"pos": vc.origin, "rumo": vc.basis.get_euler().y, "vida": cerco.vida_max * 0.35})
	var g: Dictionary = {}
	for gg in j.hangar.gruas:
		if gg["tipo"] == cerco.tipo:
			g = gg
	var meio := (c + vc.origin) * 0.5
	var lado := (vc.origin - c).cross(Vector3.UP).normalized()
	while float(g["ang"]) > Hangar.SOBE * 0.45:
		await get_tree().physics_frame
	await _mundo(meio + lado * 11.0 + Vector3(0, 3.0, 0), meio + Vector3(0, 3.6, 0), "guindaste_baixando")
	while not cerco.consertando_hangar:
		await get_tree().physics_frame
	await _segundos(0.8)
	await _mundo(meio + lado * 11.0 + Vector3(0, 3.0, 0), meio + Vector3(0, 3.0, 0), "guindaste_soldando")
	_maq = cerco
	await _externa(Vector3(4.5, 2.2, 4.0), Vector3(0, 1.6, 0), "solda_de_perto")
	eu = _no_chao(vc.origin + lado * 5.5 + (vc.origin - c).normalized() * 2.0)
	j.armadura.teleportar(eu, Armadura.Estado.CHAO)
	_olhar_de(eu, vc.origin + Vector3(0, 1.0, 0))
	await _segundos(0.4)
	await _do_jogo("hangar_tela")
	_folha()
	print("FOTO HANGAR OK (%d fotos; o cerco a %.0f%%)" % [_n, cerco.vida / cerco.vida_max * 100.0])
	j.fechar(0)


## A câmera do jogo olhando de `de` para `para` (o robô em `de`).
func _olhar_de(de: Vector3, para: Vector3) -> void:
	var d := para - de
	j.camera.yaw = atan2(-d.x, -d.z)
	j.camera.pitch = -0.12


## Uma foto de fora, sem a tela: a câmera em `de` olhando para `para`, os dois no mundo.
func _mundo(de: Vector3, para: Vector3, nome: String) -> void:
	Engine.time_scale = 0.0005
	cam.global_position = de
	cam.look_at(para, Vector3.UP)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _foto(nome)
	j.camera.cam.make_current()
	Engine.time_scale = 1.0


## Congela logo depois de um tiro do canhão (o clarão e a fumaça na boca).
func _depois_do_canhao(pl: Pilotagem) -> void:
	var n := pl.tiros_canhao
	while pl.tiros_canhao == n:
		await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame


## Congela logo depois de uma bala (o clarão na boca e o risco no ar).
func _depois_da_bala() -> void:
	var b := j.pilotagem.balas
	while j.pilotagem.balas == b:
		await get_tree().physics_frame
	await get_tree().process_frame


## Uma foto pela câmera do jogo, com a tela.
func _do_jogo(nome: String) -> void:
	Engine.time_scale = 0.0005
	j.camera.cam.make_current()
	j.hud.visible = true
	j.hud_jogo.visible = true
	await _foto(nome)
	Engine.time_scale = 1.0


## Uma foto de fora, sem a tela: a câmera em `de` e olhando para `para`, os dois no espaço do andador.
func _externa(de: Vector3, para: Vector3, nome: String) -> void:
	Engine.time_scale = 0.0005
	var xf := (_maq if _maq else j.pilotagem).andador.global_transform
	cam.global_position = xf * de
	cam.look_at(xf * para, Vector3.UP)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	await _foto(nome)
	j.camera.cam.make_current()
	Engine.time_scale = 1.0


func filmar(jogo: Jogo) -> void:
	j = jogo
	j.partida.tempo = 99999.0
	cam = Camera3D.new()
	cam.far = 14000.0
	cam.fov = 42.0
	j.add_child(cam)
	cam.make_current()
	j.hud.visible = false
	j.hud_jogo.visible = false
	j.armadura.visible = false
	_montar()
	var robo := TropaVisual.new("robo")
	j.add_child(robo)
	robo.global_position = _no_chao(a.global_transform * Vector3(3.4, 0, 0.4))
	robo.rumo = a.global_rotation.y
	var olho := a.global_transform * Vector3(-7.5, 3.2, -6.0)
	# o roteiro: [segundos, comando, o robô anda junto]
	var roteiro := [[1.0, Vector2.ZERO, false], [4.5, Vector2(0, 1), true], [2.5, Vector2(0.8, 1), false],
		[2.5, Vector2(-1, 0), false], [1.5, Vector2.ZERO, false]]
	for passo in roteiro:
		a.comando = passo[1]
		var t := 0.0
		while t < float(passo[0]):
			await get_tree().process_frame
			var dt := get_process_delta_time()
			t += dt
			if passo[2]:
				robo.vel = a.vel
				robo.rumo = a.global_rotation.y
				robo.global_position = _no_chao(robo.global_position + a.vel * dt)
			else:
				robo.vel = Vector3.ZERO
			var quer := a.global_transform * Vector3(-7.5, 3.2, -6.0)
			olho = olho.lerp(quer, 1.0 - exp(-2.0 * dt))
			cam.global_position = olho
			cam.look_at(a.global_position + Vector3(0, 1.3, 0), Vector3.UP)
	print("VIDEO ANDADOR OK")
	j.fechar(0)


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, TerrenoTeste.altura(p.x, p.z), p.z)


func _foto(nome: String) -> void:
	_n += 1
	await _esperar(10)
	var caminho := await j.foto("%s_%d_%s" % [_prefixo, _n, nome])
	if caminho != "":
		_fotos.append(caminho)


## Três por linha.
func _folha() -> void:
	if _fotos.is_empty():
		return
	var larg := 640
	var imgs: Array[Image] = []
	for f in _fotos:
		var img := Image.load_from_file(f)
		if img == null:
			return
		img.resize(larg, int(img.get_height() * float(larg) / img.get_width()), Image.INTERPOLATE_LANCZOS)
		imgs.append(img)
	var alt := imgs[0].get_height()
	var linhas := (imgs.size() + 2) / 3
	var folha := Image.create(larg * 3, alt * linhas, false, imgs[0].get_format())
	folha.fill(Color(0.08, 0.08, 0.09))
	for k in imgs.size():
		folha.blit_rect(imgs[k], Rect2i(Vector2i.ZERO, imgs[k].get_size()), Vector2i((k % 3) * larg, (k / 3) * alt))
	var caminho := _fotos[0].get_base_dir().path_join(_prefixo + "_folha.png")
	folha.save_png(caminho)
	print("FOLHA %s" % caminho)


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame


## O calor da metralhadora (doc §95, a E1): os ~3,6 s de fogo do teste esquentaram uns 45%; perto do fim, ferve,
## para de atirar e o som contínuo para; solta, esfria até voltar em uns 2,4 s e atira de novo.
func _calor_da_metralha(pl: Pilotagem, alvo: Vector3) -> void:
	var esperado := pl.balas / Num.ANDADOR_CADENCIA / Num.METRALHA_CALOR  # pelo tempo de fogo de verdade
	print("    calor depois de 4 s de fogo: %.2f (esperado %.2f)" % [pl.calor, esperado])
	_ok(absf(pl.calor - esperado) < 0.06, "4 s de fogo esquentaram %.2f (esperado %.2f)" % [pl.calor, esperado])
	_ok(not pl.fervendo, "ferveu com 4 s de fogo (o limite é %.0f s)" % Num.METRALHA_CALOR)
	pl.calor = 0.95
	var fervidas := pl.fervidas
	pl.auto_metralha = true
	await _mirando(0.8, alvo)
	var balas := pl.balas
	_ok(pl.fervendo and pl.fervidas == fervidas + 1, "com o calor em 95%%, 0,8 s de fogo não ferveu (%.2f)" % pl.calor)
	_ok(pl._som_fogo != null and not pl._som_fogo.playing, "fervendo, o som contínuo seguiu tocando")
	await _mirando(1.0, alvo)
	_ok(pl.balas == balas, "fervendo, a metralhadora atirou (%d balas)" % (pl.balas - balas))
	pl.auto_metralha = false
	var quadros := 0  # (os ~0,7 s de fervendo acima já esfriaram um pouco)
	while pl.fervendo and quadros < 6 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		quadros += 1
	var esfriou := 1.0 + float(quadros) / Engine.physics_ticks_per_second * Engine.time_scale
	print("    esfriou em %.1f s de jogo (esperado %.1f)" % [esfriou, Num.METRALHA_PAUSA + (1.0 - Num.METRALHA_VOLTA) * Num.METRALHA_ESFRIA])
	_ok(not pl.fervendo and esfriou < 3.5, "solta, a metralhadora não esfriou a tempo (%.2f em %.1f s)" % [pl.calor, esfriou])
	pl.auto_metralha = true
	await _mirando(0.8, alvo)
	pl.auto_metralha = false
	_ok(pl.balas > balas and pl._som_fogo.playing, "esfriada, a metralhadora não voltou a atirar")
	await _mirando(0.2, alvo)
	_ok(not pl._som_fogo.playing, "solto o gatilho, o som contínuo seguiu tocando")
	print("    esfriada, voltou a atirar: %d balas em 0,8 s (calor %.2f)" % [pl.balas - balas, pl.calor])
