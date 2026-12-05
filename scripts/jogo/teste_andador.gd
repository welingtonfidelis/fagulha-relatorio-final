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
	await _pilotagem()
	await _pilotagem_cerco()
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
	# o canhão também atira ancorado
	var tiros := pl.tiros_canhao
	sim.soltar(12, _no_chao(an.global_position + fr * 45.0), 3.0, 0)
	pl.auto_canhao = true
	await _mirando(2.6, an.global_position + fr * 45.0, pl)
	pl.auto_canhao = false
	_ok(pl.tiros_canhao > tiros, "ancorado, o canhão não atirou")
	# ancorado, mirando para trás: a torre para no limite e o cano não entra nos morteiros de pé
	var atras_mira := an.global_position + an.global_basis.z * 40.0
	var fim_t := Time.get_ticks_msec() + int(3.0 * 1000.0 / Engine.time_scale)
	var mais := 0.0
	while Time.get_ticks_msec() < fim_t:
		pl.auto_mira = _no_chao(atras_mira)
		await get_tree().physics_frame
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
