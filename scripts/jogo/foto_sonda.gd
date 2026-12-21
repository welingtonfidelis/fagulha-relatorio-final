class_name FotoSonda
extends Node
## Fotos do jogo da sonda (relatório §149): `godot --path . -- --foto-sonda [--bioma=deserto]`, em
## tools/capturas/sonda/NN_nome.png (a folha: python3 tools/folha_telas.py sonda).
##
## A sonda joga sozinha o ciclo inteiro, com as contas no caminho:
##   - o começo: o andador pilotado, o drone guardado nas costas, as pontas das patas novas;
##   - o estudo de um lugar de nível 1: o drone sai e circula; a horda vem e a sonda atira sozinha no inseto mais
##     perto do drone; no fim, a experiência; longe do lugar, a horda desiste;
##   - o conserto (relatório §150): o corpo ferido não sara sozinho; pedido, os drones de manutenção vêm da base,
##     não soldam com a sonda andando e soldam com ela parada;
##   - as melhorias (relatório §151): a lista aberta e as sete pedidas; os drones de manutenção trazem e instalam
##     uma a uma com a sonda parada; uma luta no meio manda os drones de volta e a base os manda de novo na calma;
##     a corrida e as pernas rápidas medidas;
##   - a morte do corpo: a sucata, o drone voando para a base e o corpo novo, com as melhorias;
##   - a morte do drone: a tela do fim.
##
## Com `--lugares` (relatório §186), os seis lugares de estudo de hoje e um na vista do jogo: o briefing
## docs/VISUAL-LUGARES.md.
##
## Com `--armas` (relatório §155), só as armas novas: todas instaladas de uma vez, um estudo com cada uma em uso (o
## canhão, a salva do morteiro, o lança-chamas, as minas, o pulso, a aranha cravada e os drones de apoio), a aranha
## voltando ao corpo e o conserto repondo o que se gastou.
##
## Com `--noite` (relatório §161), o dia e a noite: o céu ao meio-dia, no pôr do sol e à meia-noite, com as luzes da
## sonda; os lugares que abrem e fecham com a hora; um lugar da noite brilhando; um bando no escuro vindo atrás da
## sonda; o fps de dia e de noite; e um estudo de um lugar da noite, com a experiência a mais.
##
## Com `--arquivo` (P4, relatório §163), o arquivo da Terra, a partir do arquivo dos bots vazio: um estudo que abre o
## projeto do tipo do lugar (o menu antes e depois) e mostra as espécies desconhecidas na horda; a horda morta e uma
## carcaça lida pelo drone (a dica, a leitura e a espécie catalogada); um estudo que apresenta uma espécie lida e as
## desconhecidas e completa os estudos até a Terra pedir o último; o último estudo, com o feixe subindo, a tela da
## vitória e a da derrota.
##
## Com `--calma` (P5, relatório §165), os sinais no caminho: onde caíram os destroços; um deles de dia e de noite (a
## luz de perto e de longe); a caixa-preta lida (a dica, o drone lendo, o diário, a munição reposta e o lugar que
## aparece na bússola); os rastros de um ninho, vistos da sonda; os sons de longe, de dia e de noite, com o rumo
## deles e o do alvo; e o vigia na crista: o que foge de dia, o que grita de noite e chama um bando, e o que morre
## antes de gritar (a carcaça dele para ler). No fim, o fps com os sinais à mostra e escondidos.
##
## Com `--save` (relatório §166), o save, num arquivo de teste (`SAVE_TESTE`): a partida nova grava logo; um estudo de
## nível 1 com a horda, e o save não grava na luta; a partida mexida (compradas e uma pendente, munição gasta, a
## aranha caída, um ninho caído e outro ferido, uma caixa-preta lida, a hora, a sonda longe da base); grava na calma, e
## o jogo é montado de novo pelo save (o Continuar). Na volta, o retrato tem de ser o mesmo, campo por campo; a peça
## pendente chega pelos drones; a vitória grava a sonda ficando; a derrota apaga o save.

## Com `--camera-drone` (PLANO-SONDA §8), a câmera atrás do drone voltando à base: a tela solta a 144 quadros por
## segundo (mais que os 60 passos da física), o corpo cai longe da base e, no voo, o quanto o drone anda na tela de um
## quadro para o outro, desenhado entre os passos (o de agora) e nos passos (o de antes).

## Com `--impacto` (P6), onde os tiros batem: a metralhadora no chão aberto, numa pedra de um lugar e nos insetos de
## uma horda, e o canhão no chão; num planeta com água (`--bioma=alagado`), a metralhadora e o canhão num lago; cada
## um com a foto da câmera do jogo no meio do fogo e uma de perto.

## Com `--destacaveis` (docs/VISUAL-SONDA.md §11.3), os destacáveis de perto, sem o HUD: guardados nas baias dos dois
## flancos; a aranha andando e cravada (de frente, de lado e de cima); um drone de apoio voando (de frente e do lado da
## caixa de munição); o de carga com a caixa e o de manutenção soldando o casco. Em tools/capturas/destacaveis/jogo/.

## Com `--telas` (a fase visual dos menus e do HUD, docs/VISUAL-HUD.md), cada tela do jogo separada, em
## tools/capturas/telas/jogo_NN_nome.png: o HUD na calma (a sonda crua e com tudo), perto de um lugar, no estudo com a
## horda, com a mordida, no fim do estudo, no conserto e de noite; o menu do conserto e das melhorias; a pausa; o corpo
## destruído; e a tela do fim (a derrota e a vitória). Da foto da luta saem os recortes de cada parte do HUD
## (`RECORTES`, em tools/capturas/telas/hud_NN_nome.png). As telas da órbita, dos ajustes e do arquivo vêm dos bots do
## menu: `bash tools/fotos_telas.sh` junta tudo e monta a folha.

## Com `--vistas` (a fase visual, docs/VISUAL-SONDA.md), a sonda e o drone de hoje em vistas retas, sem perspectiva:
## frente, costas, topo, direita e esquerda, num fundo liso e com luz de estúdio (só eles aparecem na câmera). A sonda
## crua, como começa, e com tudo instalado; o drone sozinho. Em tools/capturas/vistas/, com as medidas em vistas.json
## (a folha: python3 tools/folha_vistas.py).

const SAVE_TESTE := "user://teste_sonda.save"
## O bot do save: o retrato de antes de montar o jogo de novo (a volta compara com ele).
static var volta_do_save := false
static var _save_antes := {}
static var _save_extra := {}
## O bot do próximo planeta (`--proximo`): 1 depois do ✕ na tela do fim.
static var _proximo_fase := 0
## O bot da gruta pelo save do jogador (`--gruta-save`, relatório §348): true na volta, montada do save copiado.
static var _gruta_volta := false

var j: Jogo
var so: ModoSonda
var cam: Camera3D
var _n := 0
var _sim: Object
var _atirando := false
var _sem_tiro := false
var _mira_fixa := Vector3.INF  # o bot mira aqui em vez do inseto mais perto (o morteiro e a aranha, relatório §155)


func fotografar(jogo: Jogo) -> void:
	j = jogo
	so = j.sonda_no
	_sim = j.enxame.sim
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/sonda"))
	if volta_do_save:
		await _save_volta()  # (antes de qualquer passo: o retrato logo depois de montado)
		return
	if _gruta_volta:
		await _gruta_save_volta()
		return
	if _proximo_fase == 1:
		print("SONDA PROXIMO: chegou ao planeta seguinte: %s" % TerrenoTeste.mundo().nome)
		_proximo_fase = 0
		j.fechar(0)
		return
	await _segundos(2.5)
	var c := so.corpo
	print("SONDA FOTO: pilotando %s, vida %d, metralhadoras %d, foguetes %s" % [j.pilotando(), int(c.vida),
		c.andador.metralhas.size(), "não" if c.sem_foguetes else "sim"])
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.fov = 45.0
	j.add_child(cam)
	if "--arte-steam" in OS.get_cmdline_user_args():
		await _arte_steam()
		return
	if "--fable" in OS.get_cmdline_user_args():
		await _fable()
		return
	if "--pata" in OS.get_cmdline_user_args():
		await _pata()
		return
	if "--armas" in OS.get_cmdline_user_args():
		await _armas()
		return
	if "--noite" in OS.get_cmdline_user_args():
		await _noite()
		return
	if "--arquivo" in OS.get_cmdline_user_args():
		await _arquivo()
		return
	if "--calma" in OS.get_cmdline_user_args():
		await _calma()
		return
	if "--ninhos" in OS.get_cmdline_user_args():
		await _ninhos_fotos()
		return
	if "--destrocos" in OS.get_cmdline_user_args():
		await _destrocos_fotos()
		return
	if "--pele-sonda" in OS.get_cmdline_user_args():
		await _pele_sonda()
		return
	if "--pele" in OS.get_cmdline_user_args():
		await _pele()
		return
	if "--filme-base" in OS.get_cmdline_user_args():
		await _base_filme()
		return
	if "--custo-base" in OS.get_cmdline_user_args():
		await _custo_base()
		return
	if "--sol-suave" in OS.get_cmdline_user_args():
		await _sol_suave()
		return
	if "--eventos" in OS.get_cmdline_user_args():
		await _eventos()
		return
	if "--ceu" in OS.get_cmdline_user_args():
		await _ceu_fotos()
		return
	if "--clima" in OS.get_cmdline_user_args():
		await _clima_filme()
		return
	if "--custo-paisagem" in OS.get_cmdline_user_args():
		await _custo_paisagem()
		return
	if "--custo-insetos" in OS.get_cmdline_user_args():
		await _custo_insetos()
		return
	if "--custo-sonda" in OS.get_cmdline_user_args():
		await _custo_sonda()
		return
	if "--paisagem" in OS.get_cmdline_user_args():
		await _paisagem_fotos()
		return
	if "--fissura" in OS.get_cmdline_user_args():
		await _fissura_fotos()
		return
	if "--insetos" in OS.get_cmdline_user_args():
		await _insetos_fotos()
		return
	if "--pe-chao" in OS.get_cmdline_user_args():
		await _pe_chao()
		return
	if "--pe" in OS.get_cmdline_user_args():
		await _pe()
		return
	if "--tamanhos" in OS.get_cmdline_user_args():
		await _tamanhos()
		return
	if "--gruta-save" in OS.get_cmdline_user_args():
		await _gruta_save()
		return
	if "--save" in OS.get_cmdline_user_args():
		await _save()
		return
	if "--proximo" in OS.get_cmdline_user_args():
		await _proximo()
		return
	if "--horda-depois" in OS.get_cmdline_user_args():
		await _horda_depois()
		return
	if "--camera-drone" in OS.get_cmdline_user_args():
		await _camera_drone()
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ponto="):
			await _ponto(arg.trim_prefix("--ponto="))
			return
	if "--corpo-novo" in OS.get_cmdline_user_args():
		await _corpo_novo_filme()
		return
	if "--berco" in OS.get_cmdline_user_args():
		await _berco()
		return
	if "--nave-fechada" in OS.get_cmdline_user_args():
		await _nave_fechada()
		return
	if "--sujeira" in OS.get_cmdline_user_args():
		await _sujeira()
		return
	if "--descarga" in OS.get_cmdline_user_args():
		await _descarga()
		return
	if "--impacto" in OS.get_cmdline_user_args():
		await _impacto()
		return
	if "--vistas-drone" in OS.get_cmdline_user_args():
		await _vistas_drone()
		return
	if "--vistas" in OS.get_cmdline_user_args():
		await _vistas()
		return
	if "--pecas" in OS.get_cmdline_user_args():
		await _pecas()
		return
	if "--vagas" in OS.get_cmdline_user_args():
		await _vagas()
		return
	if "--destacaveis" in OS.get_cmdline_user_args():
		await _destacaveis()
		return
	if "--sem-mira" in OS.get_cmdline_user_args():
		HudTeste.sem_mira = true  # os fundos da folha das miras (tools/rascunhos_mira.py)
	if "--telas" in OS.get_cmdline_user_args():
		await _telas()
		return
	if "--oficina" in OS.get_cmdline_user_args():
		await _oficina()
		return
	if "--menu" in OS.get_cmdline_user_args():
		await _menu_oficina()
		return
	if "--base" in OS.get_cmdline_user_args():
		await _base()
		return
	if "--lugares" in OS.get_cmdline_user_args():
		await _lugares()
		return
	if "--marcador" in OS.get_cmdline_user_args():
		await _marcador()
		return
	if "--rascunho-ondas" in OS.get_cmdline_user_args():
		await _rascunho_ondas()
		return
	if "--contemplar" in OS.get_cmdline_user_args():
		await _contemplar()
		return
	if "--folha-modelos" in OS.get_cmdline_user_args():
		await _folha_modelos()
		return
	if "--historia-final" in OS.get_cmdline_user_args():
		await _historia_final()
		return
	if "--historia" in OS.get_cmdline_user_args():
		await _historia()
		return
	if "--fauna-especie" in OS.get_cmdline_user_args():
		await _fauna_especie()
		return
	if "--fauna" in OS.get_cmdline_user_args():
		await _fauna()
		return
	if "--ida-drones" in OS.get_cmdline_user_args():
		await _ida_drones()
		return
	if "--barranco" in OS.get_cmdline_user_args():
		await _barranco()
		return
	if "--subida" in OS.get_cmdline_user_args():
		await _subida_forte()
		return
	if "--morro" in OS.get_cmdline_user_args():
		await _morro()
		return
	if "--rascunho-pintura-drones" in OS.get_cmdline_user_args():
		await _rascunho_pintura_drones()
		return
	if "--pintura-drones" in OS.get_cmdline_user_args():
		await _pintura_drones()
		return
	if "--pintura" in OS.get_cmdline_user_args():
		await _pintura()
		return
	if "--menu-pintura" in OS.get_cmdline_user_args():
		await _menu_pintura()
		return
	if "--pedidos-oficina" in OS.get_cmdline_user_args():
		await _pedidos_oficina()
		return
	if "--andar-livre" in OS.get_cmdline_user_args():
		await _andar_livre()
		return
	if "--lingua-lava" in OS.get_cmdline_user_args():
		await _lingua_lava()
		return
	if "--mapa-dados" in OS.get_cmdline_user_args():
		await _mapa_dados()
		return
	if "--mapa" in OS.get_cmdline_user_args():
		await _mapa()
		return
	if "--quadros-corrida" in OS.get_cmdline_user_args():
		await _quadros_corrida()
		return
	if "--corrida" in OS.get_cmdline_user_args():
		await _corrida()
		return
	if "--zoom" in OS.get_cmdline_user_args():
		await _zoom()
		return
	if "--roda" in OS.get_cmdline_user_args():
		await _roda()
		return
	if "--alcance" in OS.get_cmdline_user_args():
		await _alcance()
		return
	if "--passada" in OS.get_cmdline_user_args():
		await _passada()
		return
	if "--lajes" in OS.get_cmdline_user_args():
		await _lajes()
		return
	if "--presa" in OS.get_cmdline_user_args():
		await _presa()
		return
	if "--pedras" in OS.get_cmdline_user_args():
		await _pedras()
		return
	if "--soltura" in OS.get_cmdline_user_args():
		await _soltura()
		return
	if "--teste-cenarios" in OS.get_cmdline_user_args():
		await _teste_cenarios()
		return
	if "--vozes" in OS.get_cmdline_user_args():
		await _vozes()
		return
	if "--travessia" in OS.get_cmdline_user_args():
		await _travessia()
		return
	if "--gruta" in OS.get_cmdline_user_args():
		await _gruta()
		return
	if "--botao-menu" in OS.get_cmdline_user_args():
		await _botao_menu()
		return
	if "--descida" in OS.get_cmdline_user_args():
		await _descida()
		return
	if "--pegadas" in OS.get_cmdline_user_args():
		await _pegadas()
		return
	if "--vapor" in OS.get_cmdline_user_args():
		await _vapor()
		return
	if "--sucata" in OS.get_cmdline_user_args():
		await _sucata_mexe()
		return
	if "--perto" in OS.get_cmdline_user_args():
		await _perto()
		return
	if "--solidos" in OS.get_cmdline_user_args():
		await _solidos()
		return
	if "--custo-lugares" in OS.get_cmdline_user_args():
		await _custo_lugares()
		return
	if "--encosta" in OS.get_cmdline_user_args():
		await _encosta()
		return
	if "--ombros" in OS.get_cmdline_user_args():
		await _ombros()
		return
	await _tela("comeco")
	var a := c.andador.global_position
	var fr := -c.andador.global_basis.z
	await _vista("sonda_de_lado", a + c.andador.global_basis.x * 7.5 + Vector3(0, 2.6, 0) + fr * 2.0, a + Vector3(0, 1.4, 0))
	await _vista("sonda_de_tras", a - fr * 7.0 + Vector3(0, 4.0, 0), a + Vector3(0, 1.6, 0))
	await _vista("pe_de_perto", a + c.andador.global_basis.x * 3.6 + fr * 2.4 + Vector3(0, 0.7, 0), c.andador.pes["FD"].global_position + Vector3(0, -0.2, 0))
	# o lugar de nível 1 mais perto da base, com uma metralhadora só
	var l := _lugar_nivel(1)
	if l.is_empty():
		print("SONDA FOTO: nenhum lugar de nível 1")
		j.fechar(1)
		return
	if "--sem-tiro" in OS.get_cmdline_user_args():
		# a prova do drone: a sonda parada sem atirar, a 20 m do lugar; quem morde o drone?
		_sem_tiro = true
		await _estudo(l, false)
		print("SONDA FOTO OK (sem tiro)")
		j.fechar(0)
		return
	if not await _estudo(l, true):
		return
	# longe do lugar: a horda desiste
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	await _segundos(2.0)
	if so.luta:
		_por_sonda(lp - de_onde * (ModoSonda.DESISTE + 20.0), lp - de_onde * 200.0)
		await _segundos(1.0)
		print("SONDA FOTO: longe do lugar: a horda segue? %s (vivos %d)" % [so.luta, int(_sim.vivos())])
	# as melhorias (com o drone guardado e a horda longe)
	var t1 := Time.get_ticks_msec()
	while (so.estado != ModoSonda.Drone.GUARDADO or so.luta) and Time.get_ticks_msec() - t1 < 15000:
		await get_tree().process_frame
	# o conserto no campo: 60 m além do lugar, do lado de fora da base
	_por_sonda(lp + de_onde * 60.0, lp + de_onde * 200.0)
	await _segundos(1.0)
	await _conserto()
	print("SONDA FOTO: pode abrir as melhorias? %s" % ("sim" if so._pode_menu() == "" else so._pode_menu()))
	so.xp += 3400  # tudo (relatório §155: as armas novas também)
	ModoSonda.travas = false  # (sem a ficha: as travas da §270)
	so.abrir_menu()
	so.sel = 0  # (a oficina abre no mapa desde a §330; aqui, no conserto)
	await _segundos(0.4)
	await _tela("melhorias")
	for i in ModoSonda.MELHORIAS.size():
		so.sel = i + 1  # (a linha 0 é o conserto)
		so.comprar()
	ModoSonda.travas = true
	so.fechar_menu()
	await _entrega()
	var an := so.corpo.andador
	print("SONDA FOTO: melhorias %s: metralhadoras %d, foguetes %s, vida %d de %d, drone %d de %d, estudo de nível 3 em %d s" % [
		so.compradas, an.metralhas.size(), "não" if so.corpo.sem_foguetes else "sim", int(so.corpo.vida), int(so.corpo.vida_max),
		int(so.drone.vida), int(so.drone.vida_max), int(so.tempo_estudo(3))])
	await _correr()
	a = an.global_position
	fr = -an.global_basis.z
	await _segundos(0.5)
	await _vista("sonda_melhorada", a + an.global_basis.x * 6.5 + fr * 4.5 + Vector3(0, 3.2, 0), a + Vector3(0, 1.8, 0))
	# um lugar de nível 3, com as melhorias
	var l3 := _lugar_nivel(3)
	if not l3.is_empty():
		so.corpo.vida = so.corpo.vida_max
		so.drone.vida = so.drone.vida_max
		if not await _estudo(l3, false):
			return
		await _segundos(1.0)
		if so.luta:
			var p3: Vector3 = l3["pos"]
			_por_sonda(p3 - Vector3(p3.x, 0, p3.z).normalized() * (ModoSonda.DESISTE + 20.0), Vector3.ZERO)
			await _segundos(1.0)
	# a morte do corpo
	so.corpo.vida = 1.0
	so.corpo._mordido(10.0)
	await _segundos(1.5)
	print("SONDA FOTO: corpo destruído: estado do drone %d" % so.estado)
	await _tela("corpo_caiu")
	Engine.time_scale = 4.0
	var t0 := Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.PARA_BASE and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _segundos(0.5)
	await _tela("drone_na_base")
	Engine.time_scale = 4.0
	t0 = Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.NA_BASE and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _segundos(2.0)
	an = so.corpo.andador
	print("SONDA FOTO: corpo novo %d: pilotando %s, metralhadoras %d, foguetes %s, vida %d, drone estado %d" % [so.corpos,
		j.pilotando(), an.metralhas.size(), "não" if so.corpo.sem_foguetes else "sim", int(so.corpo.vida_max), so.estado])
	await _tela("corpo_novo")
	# a morte do drone
	l = _lugar_nivel(1)
	if l.is_empty():
		l = so.lugar_mais_perto()
	lp = l["pos"]
	de_onde = Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
	await _segundos(1.0)
	so._comecar_estudo(so.lugar_perto())
	await _segundos(2.0)
	so.drone.vida = 1.0
	so.drone.levar_mordida(10.0)
	await _segundos(1.5)
	print("SONDA FOTO: o drone caiu: fase %d, %s" % [j.partida.fase, j.partida.motivo])
	await _tela("fim")
	print("SONDA FOTO OK (%d fotos)" % _n)
	j.fechar(0)


## O conserto pedido (relatório §150): o corpo ferido não sara sozinho; os drones vêm da base; andando, não soldam;
## parada, soldam até o fim e voltam.
func _conserto() -> void:
	var c := so.corpo
	c.vida = c.vida_max * 0.5 + 10.0
	c._mordido(10.0)  # (as marcas do estrago)
	var v0 := c.vida
	await _segundos(3.0)
	print("SONDA FOTO: conserto: corpo ferido %d de %d; sarou sozinho em 3 s? %s" % [int(v0), int(c.vida_max), "sim" if c.vida > v0 + 0.5 else "não"])
	so.sel = 0
	so.comprar()
	print("SONDA FOTO: conserto pedido: drones %d, estado %d, a %d m" % [so._manut.size(), so.manut, roundi(so._falta_manut())])
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 3.0
	while so.manut == ModoSonda.Manut.INDO and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA FOTO: os drones chegaram em %.1f s de jogo (estado %d)" % [(Time.get_ticks_msec() - t0) / 1000.0 * 3.0, so.manut])
	# andando: não soldam
	c.auto = true
	c.auto_comando = Vector2(0, 1)
	await _segundos(0.6)
	var v1 := c.vida
	await _segundos(1.5)
	print("SONDA FOTO: andando: parada %s, soldou? %s" % [so.parada, "sim" if c.vida > v1 + 0.5 else "não"])
	await _tela("conserto_andando")
	c.auto_comando = Vector2.ZERO
	await _segundos(1.5)
	var a := c.andador.global_position
	var fr := -c.andador.global_basis.z
	await _vista("consertando", a + c.andador.global_basis.x * 6.0 + fr * 5.0 + Vector3(0, 3.5, 0), a + Vector3(0, 2.0, 0))
	await _tela("conserto_tela")
	t0 = Time.get_ticks_msec()
	while so.manut == ModoSonda.Manut.CONSERTANDO and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	c.auto = false
	print("SONDA FOTO: conserto: corpo %d de %d em %.1f s, %d devolvidos, consertos %d, estado %d" % [int(c.vida), int(c.vida_max),
		(Time.get_ticks_msec() - t0) / 1000.0, roundi(so.conserto_feito), so.consertos, so.manut])
	Engine.time_scale = 3.0
	t0 = Time.get_ticks_msec()
	while so.manut != ModoSonda.Manut.NADA and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA FOTO: os drones de manutenção voltaram: estado %d, drones %d" % [so.manut, so._manut.size()])


## As peças pedidas chegando (relatório §151): os drones vêm, instalam uma a uma com a sonda parada; uma luta no
## meio os manda de volta, e a base os manda de novo na calma.
func _entrega() -> void:
	print("SONDA FOTO: entrega: %d peças pedidas, drones %d (de carga com as peças: %d), estado %d, a %d m" % [so.pendentes.size(), so._manut.size(),
		so._entregas.size(), so.manut, roundi(so._falta_manut())])
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 3.0
	# a caixa da primeira peça desceu na traseira, as outras esperam em volta, os drones soldam pela sonda
	while so.instaladas < 1 and so._instala_t < 2.0 and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _tela("peca_chegou")
	Engine.time_scale = 3.0
	while so.instaladas < 1 and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _segundos(1.5)
	await _tela("instalando")
	# a luta no meio: os drones voltam, o pedido fica
	so.luta = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	so.luta = false
	var parou := so.manut == ModoSonda.Manut.VOLTANDO
	print("SONDA FOTO: entrega: a luta no meio: os drones voltaram? %s; faltam %d peças; retomar em %.1f s" % [parou, so.pendentes.size(), so._retomar_t])
	Engine.time_scale = 3.0
	t0 = Time.get_ticks_msec()
	while (not so.pendentes.is_empty() or so.manut != ModoSonda.Manut.NADA) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA FOTO: entrega: %d instaladas, %d retomadas, faltam %d, estado %d (%.1f s reais)" % [so.instaladas, so.retomadas,
		so.pendentes.size(), so.manut, (Time.get_ticks_msec() - t0) / 1000.0])


## A velocidade andando e correndo (as pernas rápidas e a marcha de corrida, relatório §151).
func _correr() -> void:
	var c := so.corpo
	c.auto = true
	c.auto_comando = Vector2(0, 1)
	await _segundos(2.5)
	var anda := Vector2(c.andador.vel.x, c.andador.vel.z).length()
	c.auto_potencia = true
	await _segundos(2.5)
	var corre := Vector2(c.andador.vel.x, c.andador.vel.z).length()
	c.auto_potencia = false
	c.auto_comando = Vector2.ZERO
	await _segundos(1.5)
	c.auto = false
	print("SONDA FOTO: andando %.1f m/s, correndo %.1f m/s (antes 3,4 sem corrida)" % [anda, corre])


func _physics_process(_delta: float) -> void:
	if _olha_agua and _sim and Engine.get_physics_frames() % 30 == 0:
		var m := TerrenoTeste.mundo()
		for i in int(_sim.vivos()):
			var q: Vector3 = _sim.posicao(i)
			if m.agua(q.x, q.z) > -INF:
				_na_agua += 1
				_mais_fundo = maxf(_mais_fundo, m.agua_nivel - TerrenoTeste.altura(q.x, q.z))
	if not _atirando or _sem_tiro or so == null or so.corpo == null or so.corpo.destruido:
		return
	# como um jogador: primeiro o inseto mais perto do drone (a até 15 m dele), depois o que morde a sonda, depois
	# o mais perto do drone que vem vindo. Com insetos colados, a pancada
	var corpo_p := so.corpo.andador.global_position
	var melhor := _mais_perto(so.drone.global_position, 15.0)
	if not melhor.is_finite():
		melhor = _mais_perto(corpo_p, 10.0)
	if not melhor.is_finite():
		melhor = _mais_perto(so.drone.global_position, 45.0)
	so.corpo.auto_mira = melhor + Vector3(0, 0.3, 0) if melhor.is_finite() else Vector3.INF
	so.corpo.auto_metralha = melhor.is_finite()
	if _mira_fixa.is_finite():
		so.corpo.auto_mira = _mira_fixa
	if (_sim.perto(corpo_p, 4.0, 8) as PackedInt32Array).size() >= 3 and so.corpo.pancada_espera <= 0.0:
		so.corpo.auto_pancada = true
	so.corpo.auto_foguete = not so.corpo.sem_foguetes and (_sim.perto(corpo_p, 25.0, 32) as PackedInt32Array).size() >= 10


func _mais_perto(de: Vector3, raio: float) -> Vector3:
	var ids: PackedInt32Array = _sim.perto(de, raio, 64)
	var melhor := Vector3.INF
	var d2 := INF
	for i in ids:
		var p: Vector3 = _sim.posicao(i)
		var d := p.distance_squared_to(de)
		if d < d2:
			d2 = d
			melhor = p
	return melhor


func _lugar_nivel(n: int) -> Dictionary:
	var melhor := {}
	var dm := INF
	for l in j.planeta.lugares:
		if j.partida.pesquisa.lugares.has(int(l["id"])) or so.nivel_de(l) != n or not so.aberto(l):
			continue  # (fechado agora, de dia ou de noite, o drone não sai: relatório §161)
		var d := Vector2(l["pos"].x, l["pos"].z).length()
		if d < dm:
			dm = d
			melhor = l
	return melhor


## Dá por respondidas todas as perguntas da colônia menos uma (a aberta agora, mais perto da base) e devolve essa.
func _ultima_pergunta() -> Dictionary:
	var lidos := j.partida.pesquisa.lugares
	var resta := {}
	var dm := INF
	for l in j.planeta.lugares:
		if String(l["familia"]) != "pergunta" or lidos.has(int(l["id"])) or not so.aberto(l):
			continue
		var d := Vector2(l["pos"].x, l["pos"].z).length()
		if d < dm:
			dm = d
			resta = l
	if resta.is_empty():
		return {}
	for l in j.planeta.lugares:
		if String(l["familia"]) == "pergunta" and l != resta and not lidos.has(int(l["id"])):
			lidos.append(int(l["id"]))
	j.planeta.atualizar(lidos)
	return resta


## O custo dos lugares de estudo na tela (L8, docs/VISUAL-LUGARES.md §10; relatório §220). Primeiro a conta de cada
## modelo: os triângulos, as superfícies (as chamadas de desenho) e os níveis de LOD. Depois, com a câmera do jogo (o
## mesmo campo de visão), uma vista de cada lugar, de uns 30 m, e quatro panoramas do alto da base. Em cada vista, o
## tempo da placa de vídeo (média de 40 quadros), as chamadas de desenho e os triângulos, com os lugares e os destroços
## à mostra e escondidos: a diferença é o que eles custam.
func _custo_lugares() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	cam.fov = j.camera.cam.fov
	cam.far = j.camera.cam.far
	cam.near = j.camera.cam.near
	var raizes: Array[Node3D] = []
	var total_t := 0
	for l in j.planeta.lugares:
		var v := l["visual"] as Node3D
		raizes.append(v)
		var c := _conta_malhas(v)
		total_t += c[0]
		print("CUSTO: %s (%s): %d triângulos, %d superfícies, LOD %s" % [l["tipo"], l["familia"], c[0], c[1], c[2]])
	for d: Dictionary in so.destrocos.lista:
		var r := d["raiz"] as Node3D
		raizes.append(r)
		var c := _conta_malhas(r)
		print("CUSTO: destroço %d: %d triângulos, %d superfícies, LOD %s" % [int(d["k"]), c[0], c[1], c[2]])
		if d.get("queda") != null:  # o chão da queda em alta (relatório §243)
			var q := d["queda"] as Node3D
			raizes.append(q)
			c = _conta_malhas(q)
			print("CUSTO: queda %d: %d triângulos, %d superfícies, LOD %s" % [int(d["k"]), c[0], c[1], c[2]])
	if j.ninhos:  # os ninhos em alta (relatório §243)
		for n: Dictionary in j.ninhos.lista:
			var v := n["visual"] as Node3D
			raizes.append(v)
			var c := _conta_malhas(v)
			print("CUSTO: ninho %s: %d triângulos, %d superfícies, LOD %s" % [n["tipo"], c[0], c[1], c[2]])
	print("CUSTO: %d triângulos nos lugares" % total_t)
	if "--fotos" in OS.get_cmdline_user_args():
		# as sondas mortas de perto (a dos destroços e a da nave), para comparar antes e depois de fundir
		var mortas: Array = []
		for d: Dictionary in so.destrocos.lista:
			mortas.append(["destroco%d" % int(d["k"]), ((d["raiz"] as Node3D).get_node("Corpo") as Node3D).global_position])
		for l in j.planeta.lugares:
			var morta := (l["visual"] as Node3D).find_child("SondaMorta", true, false) as Node3D
			if morta:
				mortas.append(["nave", morta.global_position])
		for mo: Array in mortas.slice(0, 2) + mortas.slice(mortas.size() - 1):
			var c: Vector3 = mo[1]
			for lado in 2:
				var a := 0.6 + lado * 2.4
				var de := c + Vector3(cos(a) * 8.0, 0, sin(a) * 8.0)
				de.y = maxf(de.y, TerrenoTeste.altura(de.x, de.z)) + 3.0
				await _vista("%s_%d" % [mo[0], lado], de, c + Vector3(0, 0.6, 0))
	var vistas: Array = []
	for l in j.planeta.lugares:
		var alvo: Vector3 = (l["visual"] as Node3D).global_position
		var dir := Vector3(-alvo.x, 0.0, -alvo.z).normalized()
		var de := alvo + dir * 30.0
		de.y = TerrenoTeste.altura(de.x, de.z) + 6.0
		vistas.append([String(l["tipo"]), de, alvo + Vector3(0, 3, 0)])
	if j.ninhos:
		for n: Dictionary in j.ninhos.lista:
			var alvo: Vector3 = n["pos"]
			var dir := Vector3(-alvo.x, 0.0, -alvo.z).normalized()
			var de := alvo + dir * 35.0
			de.y = TerrenoTeste.altura(de.x, de.z) + 8.0
			vistas.append(["ninho %s" % n["tipo"], de, alvo + Vector3(0, 5, 0)])
	for k in 4:
		var a := TAU * k / 4.0 + 0.3
		var de := Vector3(0, TerrenoTeste.altura(0, 0) + 30.0, 0)
		vistas.append(["panorama %d" % k, de, de + Vector3(cos(a), -0.12, sin(a)) * 100.0])
	var soma := {}
	for v in vistas:
		var com := await _medir_vista(vp, v[1], v[2])
		for r in raizes:
			r.visible = false
		var sem := await _medir_vista(vp, v[1], v[2])
		for r in raizes:
			r.visible = true
		for c in ["quadro", "gpu", "cpu", "chamadas"]:
			soma[c + "_com"] = float(soma.get(c + "_com", 0.0)) + float(com[c])
			soma[c + "_sem"] = float(soma.get(c + "_sem", 0.0)) + float(sem[c])
		print("CUSTO: vista %s: quadro %.1f ms (sem os lugares %.1f), GPU %.2f (%.2f), CPU de desenho %.2f (%.2f), %d chamadas (%d), %d mil triângulos (%d mil)" % [
			v[0], com["quadro"], sem["quadro"], com["gpu"], sem["gpu"], com["cpu"], sem["cpu"], com["chamadas"], sem["chamadas"],
			com["prims"] / 1000, sem["prims"] / 1000])
	var nv := float(vistas.size())
	print("CUSTO: média das %d vistas: quadro %.1f ms com os lugares (%.1f sem), GPU %.2f (%.2f), CPU de desenho %.2f (%.2f), %d chamadas (%d)" % [
		vistas.size(), soma["quadro_com"] / nv, soma["quadro_sem"] / nv, soma["gpu_com"] / nv, soma["gpu_sem"] / nv, soma["cpu_com"] / nv,
		soma["cpu_sem"] / nv, roundi(soma["chamadas_com"] / nv), roundi(soma["chamadas_sem"] / nv)])
	j.fechar(0)


## O clima em movimento (relatório §245): quadros seguidos de três vistas (na altura da câmera da sonda, de lado
## para o vento; contra o vento; do alto), em tools/capturas/clima/<bioma>/<vista>/. Rode com `--fixed-fps 30`: cada
## quadro anda 1/30 s de jogo, por mais que gravar demore.
func _clima_filme() -> void:
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	j.paisagem.cam = cam  # (o clima segue a câmera do bot)
	cam.fov = j.camera.cam.fov
	await _hora(float(_arg("--hora=", "0.35")))
	var m := TerrenoTeste.mundo()
	var p := _ponto_calmo(2, 120.0)
	var vento := Vector3(cos(m._vento), 0, sin(m._vento))
	var lado := vento.cross(Vector3.UP)
	var quadros := int(_arg("--quadros=", "75"))
	var vistas := [
		["lado", p - lado * 9.0 + Vector3(0, 3.2, 0), p + lado * 25.0 + Vector3(0, 1.0, 0)],
		["contra", p + vento * 6.0 + Vector3(0, 3.6, 0), p - vento * 30.0 + Vector3(0, 1.0, 0)],
		["alto", p - lado * 22.0 + Vector3(0, 16.0, 0), p + lado * 10.0],
	]
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/clima/%s" % m.bioma)
	for v: Array in vistas:
		var de: Vector3 = v[1]
		de.y += TerrenoTeste.altura(de.x, de.z)
		var alvo: Vector3 = v[2]
		alvo.y += TerrenoTeste.altura(alvo.x, alvo.z)
		cam.global_position = de
		cam.look_at(alvo, Vector3.UP)
		cam.make_current()
		for i in 45:
			await get_tree().process_frame
		var dir := pasta.path_join(String(v[0]))
		DirAccess.make_dir_recursive_absolute(dir)
		for f in quadros:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_png(dir.path_join("q%03d.png" % f))
			await get_tree().process_frame
		print("SONDA CLIMA: %s/%s: %d quadros" % [m.bioma, v[0], quadros])
	print("SONDA CLIMA OK")
	j.fechar(0)


## As luas do céu de noite e de dia (relatório §246: as estrelas brilhavam através delas), uma foto de cada, do alto
## de um ponto calmo, com o disco no meio do quadro.
func _ceu_fotos() -> void:
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	cam.fov = 28.0  # (o disco grande no quadro)
	var m := TerrenoTeste.mundo()
	var de := _ponto_calmo(2, 120.0)
	de.y = TerrenoTeste.altura(de.x, de.z) + 6.0
	for h: float in [0.8, 0.35]:
		await _hora(h)
		for k in m.luas.size():
			var l: Dictionary = m.luas[k]
			print("SONDA CÉU: lua %d: raio %.3f, faixas %s, rumo %s" % [k, float(l["raio"]), str(l["faixas"]), str(l["dir"])])
			await _vista("%s_lua%d" % ["noite" if h > 0.5 else "dia", k], de, de + (l["dir"] as Vector3).normalized() * 100.0)
	print("SONDA CÉU OK (%d luas)" % m.luas.size())
	j.fechar(0)


## `--sol-suave` (relatório §354): o sol anda a cada quadro (de meio em meio segundo, as sombras pulavam), o disco dele
## no céu fica onde a luz está (o céu não lê mais a luz: `Mundo.ceu_sol`) e o quadro, sem vsync, olhando o chão com
## sombras. Uma foto olhando o sol da manhã.
func _sol_suave() -> void:
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	var erros: Array[String] = []
	var dn := so.dia_noite
	await _hora(0.12)
	var antes := j.sol.global_basis.z
	var mudou := 0
	for i in 30:
		await get_tree().process_frame
		var z := j.sol.global_basis.z
		if z.distance_to(antes) > 1e-7:
			mudou += 1
		antes = z
	var ceu_dir: Variant = (dn._ceu as ShaderMaterial).get_shader_parameter("sol_dir") if dn._ceu is ShaderMaterial else null
	var desvio := rad_to_deg((ceu_dir as Vector3).angle_to(j.sol.global_basis.z)) if ceu_dir is Vector3 else -1.0
	print("SONDA SOL: em 30 quadros, o sol mudou em %d; o disco do céu a %.2f° da luz" % [mudou, desvio])
	if mudou < 28:
		erros.append("o sol não anda a cada quadro")
	if desvio < 0.0 or desvio > 0.5:
		erros.append("o disco do céu longe da luz")
	# a foto olhando o sol (o disco no meio do quadro)
	var de := _ponto_calmo(2, 120.0)
	de.y = TerrenoTeste.altura(de.x, de.z) + 6.0
	cam.fov = 40.0
	await _vista("sol_manha", de, de + j.sol.global_basis.z * 100.0)
	# o quadro sem vsync, com a câmera da sonda olhando o chão com sombras, por 4 s
	cam.fov = j.camera.cam.fov
	j.camera.cam.make_current()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _segundos(1.0)
	var t0 := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t0 < 4000000:
		await get_tree().process_frame
		n += 1
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / maxf(n, 1.0)
	print("SONDA SOL: o quadro sem vsync: %.2f ms (%d fps) em %d quadros" % [ms, roundi(1000.0 / ms), n])
	for e in erros:
		print("SONDA SOL: ERRO: %s" % e)
	print("SONDA SOL %s" % ("OK" if erros.is_empty() else "ERRADO"))
	j.fechar(0 if erros.is_empty() else 1)


## Os eventos do planeta (relatório §356), 4 vezes mais rápidos (o aviso em 10 s, o eclipse cheio por 22 s):
## - o eclipse, de dia: escurece (o sol a menos de 10%), é noite para o jogo (os lugares da noite abrem, um bando sai)
##   sem contar uma noite, e no fim tudo volta (o bando recua);
## - a tempestade do bioma: a névoa fecha na densidade dela e cobre o céu, o sol baixa, o clima e o vento sobem, um
##   bando sai no meio dela, e no fim tudo volta;
## - a tempestade elétrica (§357): os raios caem, a bússola falha, a névoa quase não fecha, um raio na sonda a fere,
##   e no fim tudo volta;
## - o quadro sem vsync antes e no meio das tempestades; as fotos do eclipse no céu, da sonda nele, da tempestade, do
##   aviso de um raio no chão e de um raio caindo.
func _eventos() -> void:
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud.visible = false
	var erros: Array[String] = []
	var ev := so.eventos
	var dn := so.dia_noite
	var de := _ponto_calmo(2, 175.0)
	_por_sonda(de, Vector3.ZERO)
	await _hora(0.2)
	print("SONDA EVENTOS: %s (%s), a sonda a %d m da base, o próximo evento em %d s, o eclipse cabe: %s" % [
		TerrenoTeste.mundo().nome, TerrenoTeste.mundo().bioma, roundi(Vector2(de.x, de.z).length()), roundi(ev.t), ev.cabe_eclipse()])
	if not ev.valem():
		print("SONDA EVENTOS: ERRO: sem eventos neste planeta")
		j.fechar(1)
		return
	# ---- a raridade (§356.1): antes da pausa, nenhum eclipse; depois dela, uns 1 em 3 (com o sol alto)
	var sorteio := func() -> int:
		var n := 0
		for i in 600:
			if ev._escolher() == "eclipse":
				n += 1
		return n
	ev._sem_eclipse = 0.0
	var sem_pausa: int = sorteio.call()
	ev._sem_eclipse = Eventos.ECLIPSE_PAUSA
	var com_pausa: int = sorteio.call()
	ev._teste_vez = true
	var teste := ev._escolher()
	print("SONDA EVENTOS: eclipses em 600 sorteios: %d antes da pausa, %d depois; pelo medidor: %s" % [sem_pausa, com_pausa, teste])
	if sem_pausa > 0 or com_pausa < 150 or com_pausa > 250 or teste != "eclipse":
		erros.append("a raridade do eclipse não bate")
	# ---- o eclipse
	var sol0 := j.sol.light_energy
	var noites0 := dn.noites
	var da_noite: Array = j.planeta.lugares.filter(func(l: Dictionary) -> bool: return String(l.get("quando", "")) == "noite")
	ev.forcar("eclipse", 0.25)
	if not await _evento_fase(Eventos.Fase.CHEIO, 30.0):
		erros.append("o eclipse não chegou ao cheio")
	await _segundos(1.0)
	var abertos := da_noite.filter(func(l: Dictionary) -> bool: return so.aberto(l)).size()
	print("SONDA EVENTOS: eclipse cheio: noite %s, sol %.2f de %.2f, noites %d (antes %d), lugares da noite abertos %d de %d, \"%s\"" % [
		dn.noite(), j.sol.light_energy, sol0, dn.noites, noites0, abertos, da_noite.size(), dn.texto()])
	if not dn.noite():
		erros.append("no eclipse não é noite")
	if j.sol.light_energy > sol0 * 0.1:
		erros.append("o sol não escureceu no eclipse")
	if dn.noites != noites0:
		erros.append("o eclipse contou uma noite")
	if abertos != da_noite.size():
		erros.append("os lugares da noite não abriram no eclipse")
	if not dn.texto().begins_with("eclipse"):
		erros.append("o texto da hora não fala do eclipse")
	so.bando._espera = 1.0
	await _segundos(3.0)
	print("SONDA EVENTOS: no eclipse, o bando %s (pode: %s)" % ["saiu" if so.bando.ativo else "não saiu", so.bando.pode()])
	if not so.bando.ativo and so.bando.pode():
		erros.append("o bando não saiu no eclipse")
	var sol_dir := j.sol.global_basis.z
	var olho := so.corpo.andador.global_position + Vector3(0, 3.0, 0)
	cam.fov = 14.0
	await _vista("eclipse_ceu", olho, olho + sol_dir * 100.0)
	cam.fov = j.camera.cam.fov
	await _tela_olhando("eclipse_sonda", so.corpo.andador.global_position - Vector3(sol_dir.x, 0, sol_dir.z) * 20.0)
	if not await _evento_fase(Eventos.Fase.ESPERA, 30.0):
		erros.append("o eclipse não acabou")
	await _segundos(2.0)
	print("SONDA EVENTOS: depois do eclipse: noite %s, sol %.2f, bando %s, feitos %s" % [dn.noite(), j.sol.light_energy,
		"ativo" if so.bando.ativo else "parado", ev.feitos])
	if dn.noite() or dn.eclipse > 0.0 or j.sol.light_energy < sol0 * 0.85:
		erros.append("o dia não voltou depois do eclipse")
	if so.bando.ativo:
		erros.append("o bando do eclipse não recuou")
	# ---- a tempestade
	so.bando._espera = 9999.0
	await _segundos(4.0)  # (o bando que recuou se afasta)
	var nevoa0 := dn._env.fog_density
	var sol1 := j.sol.light_energy
	j.camera.cam.make_current()
	var ms0 := await _quadro_sem_vsync(3.0)
	ev.forcar("tempestade", 0.25)
	if not await _evento_fase(Eventos.Fase.CHEIO, 30.0):
		erros.append("a tempestade não chegou ao cheio")
	await _segundos(1.0)
	print("SONDA EVENTOS: tempestade cheia: névoa %.4f (antes %.4f, a dela %.4f), céu coberto %.2f, sol %.2f de %.2f, clima %.2f, vento %.2f (+%.0f dB), rajada %.2f" % [
		dn._env.fog_density, nevoa0, dn.tempestade_nevoa, dn._env.fog_sky_affect, j.sol.light_energy, sol1,
		j.paisagem.tempestade, j.ambiente.tempestade, j.ambiente.tempestade_db, j.paisagem.rajada])
	if dn._env.fog_density < dn.tempestade_nevoa * 0.9:
		erros.append("a névoa não fechou na tempestade")
	if j.sol.light_energy > sol1 * (dn.tempestade_sol + 0.1):
		erros.append("o sol não baixou na tempestade")
	if j.paisagem.tempestade < 0.99 or j.ambiente.tempestade < 0.99:
		erros.append("o clima ou o vento não subiram na tempestade")
	so.bando._espera = 1.0
	await _segundos(3.0)
	print("SONDA EVENTOS: na tempestade, o bando %s (pode: %s)" % ["saiu" if so.bando.ativo else "não saiu", so.bando.pode()])
	if not so.bando.ativo and so.bando.pode():
		erros.append("o bando não saiu na tempestade")
	await _tela_olhando("tempestade_sonda", so.corpo.andador.global_position + Vector3(20, 0, 0))
	var ms1 := await _quadro_sem_vsync(3.0)
	print("SONDA EVENTOS: o quadro sem vsync: %.2f ms antes, %.2f ms na tempestade" % [ms0, ms1])
	if not await _evento_fase(Eventos.Fase.ESPERA, 40.0):
		erros.append("a tempestade não acabou")
	await _segundos(2.0)
	print("SONDA EVENTOS: depois da tempestade: névoa %.4f, céu coberto %.2f, clima %.2f, bando %s, feitos %s" % [
		dn._env.fog_density, dn._env.fog_sky_affect, j.paisagem.tempestade, "ativo" if so.bando.ativo else "parado", ev.feitos])
	if dn._env.fog_density > nevoa0 * 1.3 or j.paisagem.tempestade > 0.0:
		erros.append("a névoa não abriu depois da tempestade")
	if so.bando.ativo:
		erros.append("o bando da tempestade não recuou")
	# ---- a tempestade elétrica (§357)
	await _segundos(4.0)
	ev.forcar("eletrica", 0.25)
	if not await _evento_fase(Eventos.Fase.CHEIO, 30.0):
		erros.append("a tempestade elétrica não chegou ao cheio")
	var caidos0 := ev.raios.caidos
	await _segundos(7.0)
	print("SONDA EVENTOS: elétrica cheia: %d raios em 7 s, bússola falhando %.2f, névoa %.4f, sol %.2f de %.2f, céu coberto %.2f" % [
		ev.raios.caidos - caidos0, ev.interferencia(), dn._env.fog_density, j.sol.light_energy, sol1, dn._env.fog_sky_affect])
	if ev.raios.caidos - caidos0 < 1:
		erros.append("os raios não caem")
	if ev.interferencia() < 0.99:
		erros.append("a bússola não falha na elétrica")
	if dn._env.fog_density > 0.012:
		erros.append("a névoa fechou demais na elétrica")
	var vida1 := so.corpo.vida
	ev.raios.cair(so.corpo.andador.global_position + Vector3(1.0, 0.0, 0.0))
	j.camera.cam.make_current()
	await _segundos(Raios.AVISO * 0.8)
	_n += 1
	await j.foto("sonda/%02d_raio_na_sonda_aviso" % _n)  # (o aviso no chão em volta dela, sem pintar a sonda)
	await _segundos(Raios.AVISO * 0.2 + 0.5)
	print("SONDA EVENTOS: o raio na sonda: vida %.0f -> %.0f de %.0f (na sonda %d)" % [vida1, so.corpo.vida, so.corpo.vida_max, ev.raios.na_sonda])
	if so.corpo.vida > vida1 - so.corpo.vida_max * Raios.DANO_SONDA * 0.9:
		erros.append("o raio não feriu a sonda")
	# as fotos: o aviso no chão a 12 m e um raio a 28 m, na frente da câmera
	j.camera.cam.make_current()
	var cf := -j.camera.cam.global_basis.z
	cf.y = 0.0
	cf = cf.normalized()
	ev.raios.cair(so.corpo.andador.global_position + cf * 12.0)
	await _segundos(Raios.AVISO * 0.85)
	_n += 1
	await j.foto("sonda/%02d_raio_aviso" % _n)
	await _segundos(2.0)
	ev.raios.cair(so.corpo.andador.global_position + cf * 28.0)
	await _segundos(Raios.AVISO + 0.05)
	_n += 1
	await j.foto("sonda/%02d_raio" % _n)
	await _segundos(1.0)
	var ms2 := await _quadro_sem_vsync(3.0)
	print("SONDA EVENTOS: o quadro sem vsync na elétrica: %.2f ms (raios caindo)" % ms2)
	if not await _evento_fase(Eventos.Fase.ESPERA, 40.0):
		erros.append("a tempestade elétrica não acabou")
	await _segundos(2.0)
	print("SONDA EVENTOS: depois da elétrica: névoa %.4f, bússola %.2f, raios %.2f, %d raios ao todo, %d insetos" % [
		dn._env.fog_density, ev.interferencia(), ev.raios.forca, ev.raios.caidos, ev.raios.insetos])
	if ev.interferencia() > 0.0 or ev.raios.forca > 0.0 or dn._env.fog_density > nevoa0 * 1.3:
		erros.append("o tempo não voltou depois da elétrica")
	var tv := ev.raios.trovoes
	print("SONDA EVENTOS: os trovões: %d perto, %d meio, %d longe, %d calados, no máximo %d juntos" % [
		tv.perto, tv.meio, tv.longe, tv.calados, tv.juntos])
	if int(tv.perto) < 1 or int(tv.perto) + int(tv.meio) + int(tv.longe) < 6:  # (o raio na sonda é de perto)
		erros.append("os trovões não tocaram")
	if int(tv.juntos) > Raios.TROVOES:
		erros.append("trovões demais juntos")
	# ---- a migração (§358): de longe ela passa sem morder; ferida, vira e vem atrás da sonda
	await _segundos(3.0)
	var mg := ev.migracao
	var sim_m: Object = j.enxame.sim
	var cs := so.onde()
	var vida_m := so.corpo.vida
	ev.forcar("migracao", 0.25)
	if ev.qual != "migracao":
		erros.append("a migração não coube aqui")
	else:
		print("SONDA EVENTOS: migração avisada: %d insetos (nível %d), o caminho a %d m da sonda, de lá a %d m da base" % [
			mg.n, mg.nivel, roundi(Migracao._dist_reta(Vector2(cs.x, cs.z), Vector2(mg.de.x, mg.de.z), Vector2(mg.para.x, mg.para.z))),
			roundi(Migracao._dist_reta(Vector2.ZERO, Vector2(mg.de.x, mg.de.z), Vector2(mg.para.x, mg.para.z)))])
		if not await _evento_fase(Eventos.Fase.CHEIO, 20.0):
			erros.append("a migração não começou")
		var mais_perto := INF
		var foto_m := false
		var t0 := Time.get_ticks_msec()
		while mg.estado == Migracao.Estado.PASSANDO and Time.get_ticks_msec() - t0 < 170000:
			await _segundos(0.5)
			for i in sim_m.perto(cs, 200.0, 300):
				var q: Vector3 = sim_m.posicao(i)
				mais_perto = minf(mais_perto, Vector2(q.x - cs.x, q.z - cs.z).length())
			if not foto_m and Vector2(mg.meio.x - cs.x, mg.meio.z - cs.z).length() < 62.0:
				foto_m = true
				_olhar_para(mg.meio)
				await _segundos(0.6)
				await _foto_ja("migracao_passa")
		print("SONDA EVENTOS: a migração %s em %d s; o inseto mais perto da sonda a %.1f m; vida %.0f -> %.0f" % [
			mg.como_acabou, roundi((Time.get_ticks_msec() - t0) / 1000.0), mais_perto, vida_m, so.corpo.vida])
		if mg.como_acabou != "passou":
			erros.append("a migração não passou quieta (%s)" % mg.como_acabou)
		if mais_perto < 20.0:
			erros.append("a migração chegou perto demais da sonda")
		if so.corpo.vida < vida_m - 1.0:
			erros.append("a migração mordeu a sonda parada")
		if not foto_m:
			erros.append("a migração não passou à vista")
		await _segundos(45.0)
		var ficaram := int(sim_m.contar(cs, 220.0))
		print("SONDA EVENTOS: 45 s depois da migração: %d insetos a menos de 220 m da sonda" % ficaram)
		if ficaram > 2:
			erros.append("a migração não foi embora")
		# a virada: uns mortos no meio dela
		await _evento_fase(Eventos.Fase.ESPERA, 10.0)
		await _segundos(2.0)
		cs = so.onde()
		ev.forcar("migracao", 0.25)
		await _evento_fase(Eventos.Fase.CHEIO, 20.0)
		await _segundos(8.0)
		sim_m.area(mg.meio, 4.0, 9999.0)  # (uns morrem, como num tiro de longe)
		await _segundos(1.0)
		var virou := mg.estado == Migracao.Estado.VIROU
		var vieram := 0
		t0 = Time.get_ticks_msec()
		while virou and Time.get_ticks_msec() - t0 < 45000:
			await _segundos(0.5)
			vieram = int(sim_m.contar(cs, 25.0))
			if vieram >= 3:
				break
		print("SONDA EVENTOS: a migração no tiro: %s; %d insetos a menos de 25 m da sonda em %d s" % [
			"virou" if virou else "não virou", vieram, roundi((Time.get_ticks_msec() - t0) / 1000.0)])
		if not virou:
			erros.append("a migração no tiro não virou")
		elif vieram < 3:
			erros.append("a migração virada não veio atrás da sonda")
		else:
			_olhar_para(mg.meio)
			await _segundos(0.4)
			await _foto_ja("migracao_virou")
		mg.terminar("bot")
		await _evento_fase(Eventos.Fase.ESPERA, 10.0)
		await _segundos(10.0)
		print("SONDA EVENTOS: depois da virada: %s, %d insetos a menos de 120 m" % [mg.como_acabou, int(sim_m.contar(cs, 120.0))])
	if ev.feitos != ["eclipse", "tempestade", "eletrica", "migracao", "migracao"]:
		erros.append("os eventos feitos não batem")
	for e in erros:
		print("SONDA EVENTOS: ERRO: %s" % e)
	print("SONDA EVENTOS %s" % ("OK" if erros.is_empty() else "ERRADO"))
	j.fechar(0 if erros.is_empty() else 1)


## Espera o evento chegar à fase `f`, por até `limite` s. Devolve se chegou.
func _evento_fase(f: int, limite: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while so.eventos.fase != f:
		if Time.get_ticks_msec() - t0 > limite * 1000.0:
			return false
		await get_tree().process_frame
	return true


## O quadro médio sem vsync por `s` s, em ms.
func _quadro_sem_vsync(s: float) -> float:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _segundos(0.5)
	var t0 := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t0 < int(s * 1e6):
		await get_tree().process_frame
		n += 1
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	return (Time.get_ticks_usec() - t0) / 1000.0 / maxf(n, 1.0)


## O valor de `--chave=valor` da linha de comando, ou `padrao`.
static func _arg(prefixo: String, padrao: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefixo):
			return a.substr(prefixo.length())
	return padrao


## O custo do chão e da flora (relatório §244): o quadro em vistas do chão (a altura da câmera da sonda, para oito
## lados a 60 m da base e a 250 m) e do alto, com e sem a flora. Com `--antes`, o chão e a flora antigos, para comparar.
func _custo_paisagem() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	cam.fov = j.camera.cam.fov
	cam.far = j.camera.cam.far
	cam.near = j.camera.cam.near
	await _hora(0.35)
	var flora: Node3D = j.paisagem.flora
	var vistas: Array = []
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		for raio: float in [60.0, 250.0]:
			var de := d * raio
			de.y = TerrenoTeste.altura(de.x, de.z) + 4.5
			var alvo := de + d * 40.0
			alvo.y = TerrenoTeste.altura(alvo.x, alvo.z) + 2.0
			vistas.append(["chão %d a %d m" % [k, raio], de, alvo])
	for k in 4:
		var a := TAU * k / 4.0 + 0.3
		var de := Vector3(0, TerrenoTeste.altura(0, 0) + 30.0, 0)
		vistas.append(["alto %d" % k, de, de + Vector3(cos(a), -0.12, sin(a)) * 100.0])
	var soma := {}
	for v in vistas:
		var com := await _medir_vista(vp, v[1], v[2])
		flora.visible = false
		var sem := await _medir_vista(vp, v[1], v[2])
		flora.visible = true
		for c in ["quadro", "gpu", "chamadas", "prims"]:
			soma[c + "_com"] = float(soma.get(c + "_com", 0.0)) + float(com[c])
			soma[c + "_sem"] = float(soma.get(c + "_sem", 0.0)) + float(sem[c])
		print("CUSTO PAISAGEM: vista %s: quadro %.1f ms (sem a flora %.1f), GPU %.2f (%.2f), %d chamadas (%d), %d mil triângulos (%d mil)" % [
			v[0], com["quadro"], sem["quadro"], com["gpu"], sem["gpu"], com["chamadas"], sem["chamadas"], com["prims"] / 1000, sem["prims"] / 1000])
	var nv := float(vistas.size())
	print("CUSTO PAISAGEM: %s%s, média das %d vistas: quadro %.1f ms com a flora (%.1f sem), GPU %.2f (%.2f), %d chamadas (%d), %d mil triângulos (%d mil)" % [
		TerrenoTeste.mundo().bioma, " (antes)" if "--antes" in OS.get_cmdline_user_args() else "", vistas.size(), soma["quadro_com"] / nv, soma["quadro_sem"] / nv,
		soma["gpu_com"] / nv, soma["gpu_sem"] / nv, roundi(soma["chamadas_com"] / nv), roundi(soma["chamadas_sem"] / nv),
		roundi(soma["prims_com"] / nv / 1000.0), roundi(soma["prims_sem"] / nv / 1000.0)])
	j.fechar(0)


## O custo da couraça (relatório §257): uma horda de 300 das seis espécies parada na frente da sonda, medida de três
## vistas com a pele por bioma (o tipo 3 do inseto_corpo.gdshader) e com a casca simples de antes (o tipo 0, a cor dos
## vértices), para separar o que a pele custa do que as malhas custam.
func _custo_insetos() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	so.corpo.auto = false
	so.corpo.auto_metralha = false
	j.hud_jogo.visible = false
	j.hud.visible = false
	cam.fov = j.camera.cam.fov
	cam.far = j.camera.cam.far
	cam.near = j.camera.cam.near
	await _hora(0.38)
	var a := _ponto_calmo(2, 140.0)
	var fr := Vector3(a.x, 0, a.z).normalized()
	_por_sonda(a, a + fr * 10.0)
	await _segundos(1.0)
	var lado := fr.cross(Vector3.UP)
	var leva := [[EnxameNo.RASTEJADOR, 110], [EnxameNo.CORREDOR, 90], [EnxameNo.CUSPIDOR, 30], [EnxameNo.ZUMBIDOR, 40],
		[EnxameNo.COURACADO, 28], [EnxameNo.MATRIZ, 2]]
	var k := 0
	for q: Array in leva:
		for i in int(q[1]):
			var p: Vector3 = a + fr * (25.0 + 30.0 * fmod(k * 0.6180339, 1.0)) + lado * (36.0 * fmod(k * 0.7548776, 1.0) - 18.0)
			p.y = TerrenoTeste.altura(p.x, p.z)
			_sim.soltar(1, p, 0.3, int(q[0]))
			k += 1
	var t0 := Time.get_ticks_msec()
	while int(_sim.vivos()) < k and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	await _segundos(0.5)
	j.enxame.process_mode = Node.PROCESS_MODE_DISABLED
	var peles: Array[ShaderMaterial] = []
	for mi: MultiMeshInstance3D in j.enxame.find_children("*", "MultiMeshInstance3D", true, false):
		var malha := mi.multimesh.mesh
		for s_ in malha.get_surface_count():
			var m := malha.surface_get_material(s_) as ShaderMaterial
			var tp: Variant = m.get_shader_parameter("tipo") if m else null
			if tp != null and int(tp) == 3 and m not in peles:
				peles.append(m)
	var cima := Vector3(0, 1, 0)
	var vistas := [["da sonda", a - fr * 6.0 + cima * (TerrenoTeste.altura(a.x, a.z) - a.y + 5.0), a + fr * 35.0 + cima * 1.0],
		["do alto", a + fr * 5.0 + cima * 40.0, a + fr * 40.0], ["de perto", a + fr * 18.0 + cima * 3.0, a + fr * 35.0 + cima * 1.5]]
	var soma := {}
	for v: Array in vistas:
		var com := await _medir_vista(vp, v[1], v[2])
		for m in peles:
			m.set_shader_parameter("tipo", 0)
		var sem := await _medir_vista(vp, v[1], v[2])
		for m in peles:
			m.set_shader_parameter("tipo", 3)
		for c in ["quadro", "gpu", "prims"]:
			soma[c + "_com"] = float(soma.get(c + "_com", 0.0)) + float(com[c])
			soma[c + "_sem"] = float(soma.get(c + "_sem", 0.0)) + float(sem[c])
		print("CUSTO INSETOS: vista %s: quadro %.1f ms com a pele (%.1f com a casca simples), GPU %.2f (%.2f), %d mil triângulos, %d chamadas" % [
			v[0], com["quadro"], sem["quadro"], com["gpu"], sem["gpu"], com["prims"] / 1000, com["chamadas"]])
	var nv := float(vistas.size())
	print("CUSTO INSETOS: %s, %d vivos, %d peles, média: quadro %.1f ms com a pele (%.1f sem), GPU %.2f (%.2f), %d mil triângulos" % [
		EnxameNo.pele_bioma(), int(_sim.vivos()), peles.size(), soma["quadro_com"] / nv, soma["quadro_sem"] / nv, soma["gpu_com"] / nv,
		soma["gpu_sem"] / nv, roundi(soma["prims_com"] / nv / 1000.0)])
	j.enxame.process_mode = Node.PROCESS_MODE_INHERIT
	j.fechar(0)


## O custo da sonda (relatório §298): com tudo instalado, num campo plano do deserto, de três vistas (a da câmera do
## jogo, de lado e de frente, de perto), o quadro com a sonda à mostra e escondida (ela, o drone, a aranha e os drones
## de apoio). A diferença é o que ela custa. Imprime também os triângulos e as superfícies das malhas à mostra.
func _custo_sonda() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	so.corpo.auto = false
	so.corpo.auto_metralha = false
	j.hud_jogo.visible = false
	j.hud.visible = false
	cam.fov = j.camera.cam.fov
	cam.far = j.camera.cam.far
	cam.near = j.camera.cam.near
	await _hora(0.38)
	var a := _ponto_calmo(2, 140.0)
	var fr := Vector3(a.x, 0, a.z).normalized()
	_por_sonda(a, a + fr * 10.0)
	for m in ModoSonda.MELHORIAS:
		var id := String(m["id"])
		if not so.compradas.has(id):
			so.compradas.append(id)
			so._aplicar(id)
	await _segundos(2.0)
	j.enxame.process_mode = Node.PROCESS_MODE_DISABLED
	var an := so.corpo.andador
	var atores: Array[Node3D] = [an, so.drone]
	if so.armas.aranha:
		atores.append(so.armas.aranha)
	for d in so.armas.apoios:
		atores.append(d)
	var conta := [0, 0]
	for r in atores:
		var c := _conta_malhas(r)
		conta[0] += int(c[0])
		conta[1] += int(c[1])
	var caixa := AABB()
	var primeira := true
	for mi in _malhas(an):
		if not mi.is_visible_in_tree():
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		caixa = bb if primeira else caixa.merge(bb)
		primeira = false
	var tam := maxf(caixa.size.y, maxf(caixa.size.x, caixa.size.z))
	var meio := caixa.get_center()
	var lado := fr.cross(Vector3.UP)
	var cima := Vector3.UP
	var vistas := [["do jogo", meio - fr * tam * 2.0 + cima * tam * 0.9, meio + fr * tam * 2.0],
		["de lado", meio + lado * tam * 1.5 + cima * tam * 0.25, meio], ["de frente", meio + fr * tam * 1.5 + cima * tam * 0.3, meio]]
	var soma := {}
	for v: Array in vistas:
		var com := await _medir_mediana(vp, v[1], v[2])
		for r in atores:
			r.visible = false
		var sem := await _medir_mediana(vp, v[1], v[2])
		for r in atores:
			r.visible = true
		for c in ["quadro", "chamadas", "prims"]:
			soma[c + "_com"] = float(soma.get(c + "_com", 0.0)) + float(com[c])
			soma[c + "_sem"] = float(soma.get(c + "_sem", 0.0)) + float(sem[c])
		print("CUSTO SONDA: vista %s: quadro %.2f ms com a sonda (%.2f sem), %d chamadas (%d), %d mil triângulos (%d mil)" % [
			v[0], com["quadro"], sem["quadro"], com["chamadas"], sem["chamadas"], com["prims"] / 1000, sem["prims"] / 1000])
	var nv := float(vistas.size())
	print("CUSTO SONDA: %s, caixa %.2f x %.2f x %.2f m, %d triângulos e %d superfícies nas malhas à mostra; média: quadro %.2f ms com a sonda (%.2f sem, +%.2f), %d chamadas a mais, %d mil triângulos a mais" % [
		TerrenoTeste.mundo().bioma, caixa.size.x, caixa.size.y, caixa.size.z, conta[0], conta[1], soma["quadro_com"] / nv,
		soma["quadro_sem"] / nv, (soma["quadro_com"] - soma["quadro_sem"]) / nv,
		roundi((soma["chamadas_com"] - soma["chamadas_sem"]) / nv), roundi((soma["prims_com"] - soma["prims_sem"]) / nv / 1000.0)])
	j.enxame.process_mode = Node.PROCESS_MODE_INHERIT
	j.fechar(0)


## `--fable` (relatório §298): as fotos das folhas da sonda da folha de conceito dele (tools/folha_sonda_fable.py), em
## tools/capturas/sonda_fable/. No mundo: a sonda como começa, de frente, de costas e de lado; andando no plano, no
## morro e na garra; mirando para baixo e para cima com tudo instalado; o drone saindo da doca e voltando a ela. No
## estúdio: cada equipamento de perto, no lugar novo. Confere também o que dá para medir: a garra na encosta, o canhão
## e as metralhadoras descendo e subindo, o drone de volta na doca.
func _fable() -> void:
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/sonda_fable")
	DirAccess.make_dir_recursive_absolute(pasta)
	j.hud_jogo.visible = false
	j.hud.visible = false
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	_sim.limpar()
	await _hora(0.38)
	var c := so.corpo
	var an := c.andador
	var certo := true
	c.auto = true
	c.auto_comando = Vector2.ZERO
	c.auto_mira = Vector3.INF
	# 1) no mundo, como começa: de frente, de costas e de lado (a lente longa, para a folha)
	var p := _ponto_calmo(2, 140.0)
	_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
	await _segundos(1.5)
	var fr := -an.global_basis.z.normalized()
	var lado := an.global_basis.x.normalized()
	var meio := an.global_position + Vector3(0.0, 1.5, 0.0)
	cam.fov = 30.0
	await _foto_fable("jogo_frente", meio + fr * 7.4 + Vector3(0.0, 0.5, 0.0), meio)
	await _foto_fable("jogo_costas", meio - fr * 7.4 + Vector3(0.0, 0.5, 0.0), meio)
	await _foto_fable("jogo_lado", meio - lado * 7.4 + Vector3(0.0, 0.5, 0.0), meio)
	cam.fov = 38.0
	# 2) andando no plano: de lado, no meio da passada
	c.auto_comando = Vector2(0.0, 1.0)
	await _segundos(1.7)
	var ar := 0
	for pa in an.patas:
		if pa.t >= 0.0:
			ar += 1
	meio = an.casco.global_position
	await _foto_fable("passo_plano", meio - lado * 5.4 + fr * 2.6 + Vector3(0.0, 0.5, 0.0), meio + fr * 0.6 - Vector3(0.0, 0.1, 0.0))
	print("SONDA FABLE: no plano a %.2f m/s, %d patas no ar na foto, passada de %.2f s" % [
		Vector2(an.vel.x, an.vel.z).length(), ar, an._tempo_passo()])
	c.auto_comando = Vector2.ZERO
	await _segundos(0.6)
	# 3) no morro, de frente (o casco quase de nível), e de lado na encosta forte (o casco deitado, §316.2)
	for caso in [["passo_morro", 20.0, false], ["passo_garra", 45.0, true]]:
		var lugar := _encosta_firme(float(caso[1]))
		if lugar.is_empty():
			print("SONDA FABLE: ERRADO: sem encosta de %d° neste planeta" % int(caso[1]))
			certo = false
			continue
		var lp: Vector3 = lugar["p"]
		var sobe: Vector3 = lugar["sobe"]
		var rumo := Vector3(-sobe.z, 0.0, sobe.x) if caso[2] else sobe
		_por_sonda(lp, lp + rumo * 10.0)
		_sim.limpar()
		await _segundos(1.2)
		c.auto_comando = Vector2(0.0, 1.0)
		await _segundos(1.5 if caso[2] else 0.9)  # (de frente, a 3,4 m/s, a encosta acaba logo)
		fr = -an.global_basis.z.normalized()
		lado = an.global_basis.x.normalized()
		meio = an.casco.global_position
		var de := meio + lado * 6.4 + fr * 1.8 if not caso[2] else meio - sobe * 7.0 + fr * 1.8
		await _foto_fable(String(caso[0]), _acima_do_chao(de + Vector3(0.0, 0.6, 0.0), 0.6), meio)
		var erro := 0.0
		for pa in an.patas:
			if pa.t < 0.0:
				erro = maxf(erro, pa.pe.global_position.distance_to(pa.pe_mundo))
		print("SONDA FABLE: %s: rampa %.0f°, deitado %.2f, %.2f m/s, o pé cravado mais longe da pata %.2f m" % [
			caso[0], an.rampa, an.deita, Vector2(an.vel.x, an.vel.z).length(), erro])
		if caso[2] and an.deita < 0.6:
			print("SONDA FABLE: ERRADO: na encosta forte o casco devia estar deitado")
			certo = false
		c.auto_comando = Vector2.ZERO
		await _segundos(0.5)
	# 4) com tudo: mirando para baixo e para cima
	for m in ModoSonda.MELHORIAS:
		var id := String(m["id"])
		if not so.compradas.has(id):
			so.compradas.append(id)
			so._aplicar(id)
	_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
	await _segundos(1.5)
	fr = -an.global_basis.z.normalized()
	lado = an.global_basis.x.normalized()
	var pe := an.global_position
	meio = pe + Vector3(0.0, 1.7, 0.0)
	c.auto_mira = pe + fr * 3.0 - lado * 0.8
	c.auto_mira.y = TerrenoTeste.altura(c.auto_mira.x, c.auto_mira.z)
	await _segundos(2.5)
	await _foto_fable("passo_mira_baixo", meio + fr * 4.9 - lado * 4.7 + Vector3(0.0, 0.7, 0.0), meio)
	var canhao := an.peca("Canhao")
	var baixo := [rad_to_deg(an.armas[0].rotation.x), rad_to_deg(canhao.rotation.x)]
	c.auto_mira = pe + fr * 7.0 - lado * 1.5 + Vector3(0.0, 14.0, 0.0)
	await _segundos(2.5)
	await _foto_fable("passo_mira_cima", meio + fr * 4.9 - lado * 4.7 + Vector3(0.0, 0.7, 0.0), meio + Vector3(0.0, 0.3, 0.0))
	var cima := [rad_to_deg(an.armas[0].rotation.x), rad_to_deg(canhao.rotation.x)]
	print("SONDA FABLE: mirando para baixo: berços %.0f°, canhão %.0f°; para cima: berços %.0f°, canhão %.0f°" % [
		baixo[0], baixo[1], cima[0], cima[1]])
	if baixo[0] > -25.0 or baixo[1] > -15.0 or cima[0] < 45.0 or cima[1] < 15.0:
		print("SONDA FABLE: ERRADO: as armas deviam descer e subir até a mira")
		certo = false
	c.auto_mira = pe + fr * 30.0 + Vector3(0.0, 1.5, 0.0)
	await _segundos(1.5)
	c.auto_mira = Vector3.INF
	# 5) o drone saindo da doca (um estudo) e voltando a ela
	var l := _lugar_nivel(1)
	if l.is_empty():
		l = _lugar_nivel(2)
	var lg: Vector3 = l["pos"]
	var de_onde := Vector3(lg.x, 0.0, lg.z).normalized()
	_por_sonda(lg - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lg)
	_sim.limpar()
	await _segundos(1.2)
	fr = -an.global_basis.z.normalized()
	lado = an.global_basis.x.normalized()
	so._comecar_estudo(so.lugar_perto())
	var doca := so._doca()
	var t0 := Time.get_ticks_msec()
	while so.drone.global_position.distance_to(doca) < 1.1 and Time.get_ticks_msec() - t0 < 4000:
		await get_tree().physics_frame
	meio = an.global_position + Vector3(0.0, 1.2, 0.0) + fr * 0.8
	await _foto_fable("passo_drone", meio + fr * 3.6 - lado * 4.4 + Vector3(0.0, 0.5, 0.0), meio)
	var saiu := so.drone.global_position.distance_to(so._doca())
	await _segundos(1.0)
	so._chamar_de_volta()
	t0 = Time.get_ticks_msec()
	while so.estado != ModoSonda.Drone.GUARDADO and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().physics_frame
	var volta := so.drone.global_position.distance_to(so._doca())
	print("SONDA FABLE: o drone saiu (a %.1f m da doca na foto) e voltou em %.1f s: estado %d, a %.2f m da doca" % [
		saiu, (Time.get_ticks_msec() - t0) / 1000.0, so.estado, volta])
	if so.estado != ModoSonda.Drone.GUARDADO or volta > 0.05:
		print("SONDA FABLE: ERRADO: o drone devia estar de volta na doca")
		certo = false
	# 6) no estúdio: cada equipamento de perto
	_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
	await _segundos(1.0)
	an.mirar(0.0, 0.0, 0.0)
	var est := _estudio()
	var sv: SubViewport = est[0]
	var cv: Camera3D = est[1]
	_isolar([an, so.drone], sv)
	# [o nome, as peças, de onde se olha (no andador: x a direita, y para cima, z para trás), o quanto do quadro]
	var fotos := [
		["geral", [an], Vector3(-0.85, 0.55, -1.0), 0.88],
		["bercos", ["Berco_D"], Vector3(1.0, 0.3, -0.9), 0.5],
		["canhao", ["Canhao"], Vector3(-0.9, 0.35, -0.8), 0.6],
		["aranha", ["Aranha"], Vector3(0.55, 0.45, 1.0), 0.5],  # (de pé na nuca da torre, relatório §304: por trás)
		["apoio", ["Apoio_E", "Apoio_D"], Vector3(0.45, 0.4, 1.0), 0.62],
		["morteiros", ["Morteiros"], Vector3(-0.7, 0.6, 1.0), 0.45],
		["minas", ["Tambor"], Vector3(0.0, -0.7, 0.75), 0.4],  # (a camada da barriga: de baixo, a escotilha)
		["chamas", ["Bico", "Tanque"], Vector3(0.25, -0.55, -1.0), 0.4],  # (por entre os pés da frente)
		["doca", [so.drone], Vector3(-0.75, 0.2, -1.0), 0.4],
	]
	for f in fotos:
		var nos: Array[Node3D] = []
		for n in f[1]:
			var no: Node3D = n if n is Node3D else an.peca(String(n))
			if no == null or not no.is_visible_in_tree():
				print("SONDA FABLE: ERRADO: a peça %s não está na sonda" % n)
				certo = false
				continue
			nos.append(no)
		if not nos.is_empty():
			await _foto_perto(nos, an, f[2], float(f[3]), cv, sv, pasta.path_join("encaixe_%s.png" % f[0]))
	# a pata de perto e a ligação dela com o corpo (relatório §299)
	await _foto_perto([an.quadris["FD"]], an, Vector3(1.0, 0.18, -0.55), 0.84, cv, sv, pasta.path_join("passo_pata.png"))
	# (a ligação das três patas da direita com o corpo: de lado, um pouco de baixo)
	var hm: Vector3 = (an.quadris["MD"] as Node3D).global_position
	var lig: Array[Vector3] = []
	for e in 8:
		lig.append(hm + an.global_basis.orthonormalized() * Vector3(0.25 if e & 1 else -0.2, 0.42 if e & 2 else -0.2, 0.78 if e & 4 else -0.78))
	var nada: Array[Node3D] = []
	await _foto_perto(nada, an, Vector3(1.0, -0.1, 0.0), 0.95, cv, sv, pasta.path_join("passo_ligacao.png"), false, lig)
	c.auto = false
	print("SONDA FABLE %s" % ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## `--pata` (relatório §300): a pata do meio da direita sozinha, de pé, no estúdio de fundo escuro, para a folha
## tools/capturas/folhas/folha_sonda_fable_pata.png: de lado, de frente e em três quartos, e de perto o quadril, o
## joelho e o pé com os dedos. Fotos em tools/capturas/sonda_fable/pata_*.png.
func _pata() -> void:
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/sonda_fable")
	DirAccess.make_dir_recursive_absolute(pasta)
	j.hud_jogo.visible = false
	j.hud.visible = false
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	_sim.limpar()
	await _hora(0.38)
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	var p := _ponto_calmo(2, 140.0)
	_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
	await _segundos(1.5)
	var est := _estudio()
	var sv: SubViewport = est[0]
	var cv: Camera3D = est[1]
	var q: Node3D = an.quadris["MD"]
	_isolar([q], sv)
	var inteira: Array[Node3D] = [q]
	var nada: Array[Node3D] = []
	# (no andador: x a direita, para onde a pata do meio aponta; y para cima; z para trás)
	await _foto_perto(inteira, an, Vector3(0.0, 0.04, -1.0), 0.9, cv, sv, pasta.path_join("pata_lado.png"))
	await _foto_perto(inteira, an, Vector3(1.0, 0.04, 0.0), 0.9, cv, sv, pasta.path_join("pata_frente.png"))
	await _foto_perto(inteira, an, Vector3(0.8, 0.3, -1.0), 0.9, cv, sv, pasta.path_join("pata_quartos.png"))
	await _foto_perto(inteira, an, Vector3(-0.75, 0.25, -1.0), 0.9, cv, sv, pasta.path_join("pata_dentro.png"))
	var b := an.global_basis.orthonormalized()
	var h: Vector3 = (an.coxas["MD"] as Node3D).global_position
	var k: Vector3 = (an.canelas["MD"] as Node3D).global_position
	var a: Vector3 = (an._por_nome["MD"].pe as Node3D).global_position
	var perto := [
		["quadril", h - b.x * 0.06, 0.24, Vector3(0.45, 0.3, -1.0)],
		["coxa", h.lerp(k, 0.5) - b.y * 0.03, 0.27, Vector3(0.25, -0.4, -1.0)],
		["coxa_cima", h.lerp(k, 0.55), 0.26, Vector3(0.55, 0.75, -1.0)],
		["joelho", k - b.y * 0.04, 0.23, Vector3(0.75, 0.3, -1.0)],
		["canela_dentro", k.lerp(a, 0.55), 0.36, Vector3(-0.8, 0.12, -1.0)],
		["pe", a - b.y * 0.13 + b.x * 0.04, 0.27, Vector3(0.9, 0.55, -1.0)],
		["pe_lado", a - b.y * 0.1 + b.x * 0.03, 0.27, Vector3(0.15, 0.12, -1.0)],
	]
	for f in perto:
		var cx: Array[Vector3] = []
		var r: float = f[2]
		for e in 8:
			cx.append((f[1] as Vector3) + Vector3(r if e & 1 else -r, r if e & 2 else -r, r if e & 4 else -r))
		await _foto_perto(nada, an, f[3], 0.9, cv, sv, pasta.path_join("pata_%s.png" % f[0]), false, cx)
	c.auto = false
	print("SONDA PATA OK")
	j.fechar(0)


## Uma foto do jogo com a câmera do bot em `de`, olhando para `alvo`, em tools/capturas/sonda_fable/.
func _foto_fable(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 3:
		await get_tree().process_frame
	await j.foto("sonda_fable/%s" % nome)
	j.camera.cam.make_current()


## Uma foto de estúdio de perto: as peças `nos` ocupam `ocupa` do quadro, vistas da direção `d` (no espaço de `base`),
## com a lente longa; o resto do que está isolado (`_isolar`) aparece em volta.
func _foto_perto(nos: Array[Node3D], base: Node3D, d: Vector3, ocupa: float, cv: Camera3D, sv: SubViewport, caminho: String, rasa := false, caixa: Array[Vector3] = []) -> void:
	var cantos: Array[Vector3] = []
	cantos.append_array(caixa)  # (`caixa`: pontos do mundo para enquadrar, no lugar das peças ou além delas)
	for r in nos:
		# (`rasa`: só a malha do próprio nó, sem as dos filhos)
		var malhas: Array[MeshInstance3D] = _malhas(r)
		if rasa:
			malhas.assign([r] if r is MeshInstance3D else [])
		for mi in malhas:
			var ab := mi.get_aabb()
			for e in 8:
				cantos.append(mi.global_transform * ab.get_endpoint(e))
	if cantos.is_empty():
		return
	var meio := Vector3.ZERO
	for q in cantos:
		meio += q / cantos.size()
	var cp := Camera3D.new()
	cp.cull_mask = CAMADA_VISTA
	cp.fov = 26.0
	cp.environment = cv.environment
	sv.add_child(cp)
	d = (base.global_basis.orthonormalized() * d).normalized()
	var dir := Basis.looking_at(-d, Vector3.UP)
	var alvo := tan(deg_to_rad(cp.fov * 0.5)) * ocupa
	var dist := 6.0
	for k in 6:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q in cantos:
			var v := q - meio
			var z := dist - v.dot(d)
			var t := Vector2(v.dot(dir.x), v.dot(dir.y)) / z
			lo = lo.min(t)
			hi = hi.max(t)
		var c := (lo + hi) * 0.5
		meio += (dir.x * c.x + dir.y * c.y) * dist
		dist *= maxf(hi.x - lo.x, hi.y - lo.y) * 0.5 / alvo
	cp.near = 0.05
	cp.far = dist + 30.0
	cp.global_transform = Transform3D(dir, meio + d * dist)
	cv.global_transform = cp.global_transform  # (as luzes vão presas na câmera reta)
	cp.current = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(caminho)
	print("SONDA FABLE: %s" % caminho)
	cv.current = true
	cp.queue_free()


## A pele do drone (relatório §248): o drone escaneador de perto, encaixado na sonda e voando ao lado dela, em três
## estados: antes (a chapa só), A (a foto da chapa pintada por cima) e B (a A com a tinta gasta nas quinas). As fotos
## em tools/capturas/pele/<vista>_<estado>.png.
func _pele() -> void:
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	await _hora(float(_arg("--hora=", "0.3")))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/pele"))
	var an := so.corpo.andador
	var p := _ponto_calmo(2, 120.0)
	_por_sonda(p, p + Vector3(0, 0, -10))
	await _segundos(1.5)
	cam.fov = 38.0
	var x := an.global_basis.x.normalized()
	var fr := (-an.global_basis.z).normalized()
	var up := Vector3.UP
	var d := so.drone.global_position
	# um segundo drone parado no ar ao lado da sonda, com os jatos acesos, olhando para a câmera
	var solto := DroneEstudo.new()
	j.add_child(solto)
	var ps := an.global_position + x * 7.0 + fr * 4.0
	ps.y = TerrenoTeste.altura(ps.x, ps.z) + 2.4
	solto.global_position = ps
	solto.voando = true
	var olha := ps + fr * 3.0 + x * 1.2
	solto.look_at(Vector3(olha.x, ps.y, olha.z), up)
	await _segundos(0.5)
	var mat := Andador._material("pecas_pele", false, true)
	var c := an.global_position
	var aabb := _caixa(solto)
	print("SONDA PELE: o drone mede %s m" % str(aabb.size))
	var vistas := [
		["encaixado_frente", d + fr * 1.6 + x * 0.5 + up * 0.15, d],
		["encaixado_3_4", d + fr * 1.2 + x * 1.0 + up * 0.5, d],
		["voando_frente", ps + fr * 1.3 + x * 0.5 + up * 0.25, ps],
		["voando_lado", ps + x * 1.4 - fr * 0.3 + up * 0.15, ps],
		["voando_de_cima", ps + fr * 0.6 - x * 0.5 + up * 1.2, ps],
		["voando_de_tras", ps - fr * 1.3 - x * 0.6 + up * 0.3, ps],
		["sonda_inteira", c + fr * 10.0 + x * 7.0 + up * 3.6, c + up * 1.4],
	]
	for v: Array in vistas:
		for e: Array in [["0_antes", 0.0, 0.0], ["1_a", 1.0, 0.0], ["2_b", 1.0, 1.0]]:
			mat.set_shader_parameter("pele", e[1])
			mat.set_shader_parameter("gasto", e[2])
			cam.global_position = v[1]
			cam.look_at(v[2], up)
			cam.make_current()
			for i in 4:
				await get_tree().process_frame
			await j.foto("pele/%s_%s" % [v[0], e[0]])
	print("SONDA PELE OK (%d fotos)" % (vistas.size() * 3))
	j.fechar(0)


## A pele da sonda (relatório §248): a sonda com a aranha e os drones de apoio nas baias, antes e com a pele B, de
## vários lados, e o custo (a mediana do quadro com a sonda enchendo a tela, com o shader de antes e com o da pele, na
## mesma malha). As fotos em tools/capturas/pele_sonda/<vista>_<estado>.png.
func _pele_sonda() -> void:
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	await _hora(float(_arg("--hora=", "0.3")))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/pele_sonda"))
	for id in ["aranha", "apoio"]:
		so.compradas.append(id)
		so._aplicar(id)
	var an := so.corpo.andador
	var p := _ponto_calmo(2, 120.0)
	_por_sonda(p, p + Vector3(0, 0, -10))
	await _segundos(2.0)
	cam.fov = 40.0
	var x := an.global_basis.x.normalized()
	var fr := (-an.global_basis.z).normalized()
	var up := Vector3.UP
	var c := an.global_position
	var torre := an.peca("Torre").global_position
	var ar := an.peca("Aranha").global_position
	var pata := c + x * 1.6 + fr * 1.4
	pata.y = TerrenoTeste.altura(pata.x, pata.z) + 0.7
	var vistas := [
		["jogo", c - fr * 8.5 + up * 4.2, c + fr * 3.0 + up * 0.8],
		["tres_quartos", c + fr * 6.5 + x * 5.0 + up * 2.6, c + up * 1.3],
		["lado", c + x * 7.5 + up * 1.6, c + up * 1.2],
		["costas", c - fr * 6.0 - x * 3.5 + up * 2.8, c + up * 1.2],
		["torre_perto", torre + fr * 2.4 + x * 1.6 + up * 0.9, torre],
		["pata_perto", pata + x * 1.8 + fr * 1.0 + up * 0.3, pata],
		["aranha_perto", ar + x * 1.6 - fr * 0.8 + up * 0.5, ar],
	]
	var mats := _mats_pele()
	print("SONDA PELE: %d materiais com a pele na cena" % mats.size())
	for v: Array in vistas:
		for e: Array in [["0_antes", 0.0], ["1_depois", 1.0]]:
			for m: ShaderMaterial in mats:
				m.set_shader_parameter("pele", e[1])
				m.set_shader_parameter("gasto", e[1])
			cam.global_position = v[1]
			cam.look_at(v[2], up)
			cam.make_current()
			for i in 4:
				await get_tree().process_frame
			await j.foto("pele_sonda/%s_%s" % [v[0], e[0]])
	# o custo: a mesma malha com o shader de antes e com o da pele, a sonda enchendo a tela
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var pele_sh: Shader = mats[0].shader
	var antes_sh: Shader = load("res://scripts/jogo/chapa_maquina.gdshader")
	for v: Array in [vistas[0], vistas[1], vistas[4]]:
		var med := {}
		for qual in ["antes", "pele", "antes2", "pele2"]:
			for m: ShaderMaterial in mats:
				m.shader = pele_sh if qual.begins_with("pele") else antes_sh
			var r := await _medir_mediana(vp, v[1], v[2])
			med[qual] = r["quadro"]
		print("SONDA PELE CUSTO: %s: quadro %.2f ms com a pele, %.2f ms sem (duas vezes cada: %.2f/%.2f e %.2f/%.2f)" % [
			v[0], (med["pele"] + med["pele2"]) * 0.5, (med["antes"] + med["antes2"]) * 0.5, med["pele"], med["pele2"],
			med["antes"], med["antes2"]])
	for m: ShaderMaterial in mats:
		m.shader = pele_sh
	print("SONDA PELE OK (%d fotos)" % (vistas.size() * 2))
	j.fechar(0)


## Os materiais com a pele (relatório §248) em tudo o que está na cena (as cópias da sonda e as de todos).
func _mats_pele() -> Array[ShaderMaterial]:
	var r: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		for s in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(s) as ShaderMaterial
			if m and m.shader and m.shader.resource_path.ends_with("chapa_pele.gdshader") and not m in r:
				r.append(m)
	return r


## A caixa de tudo o que se vê abaixo de `no`, no mundo.
static func _caixa(no: Node3D) -> AABB:
	var cx := AABB()
	var primeira := true
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.get_aabb()
		cx = b if primeira else cx.merge(b)
		primeira = false
	return cx


## O filme da base viva (relatório §247; rodar com `--fixed-fps 30`): um drone de carga subindo com a caixa sobre a
## passarela, uma aranha voltando e despejando na tremonha com a esteira andando, a broca minerando e, de noite, as
## balizas acendendo em fila. Os quadros em tools/capturas/base_filme/<vista>/qNNN.png.
func _base_filme() -> void:
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	cam.fov = j.camera.cam.fov
	var nv := j.base.nave
	var m := nv.global_position
	_por_sonda(m + Vector3(-5, 0, 27), m)
	var trem: Vector3 = (nv.predios["refinaria"]["no"].find_child("Tremonha", true, false) as Node3D).global_position
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/base_filme")
	var e: Dictionary = nv.extratores[0]
	var e1: Dictionary = nv.extratores[1] if nv.extratores.size() > 1 else e
	for v: Array in [["1_passarela", 0.3], ["2_tremonha", 0.3], ["3_broca", 0.3], ["4_noite", 0.8]]:
		await _hora(float(v[1]))
		var nome: String = v[0]
		var de := Vector3.ZERO
		var alvo := Vector3.ZERO
		match nome:
			"1_passarela":
				if not nv.cargas.is_empty():
					nv.cargas[0]["i"] = 0
					nv.cargas[0]["f"] = 1.6
				var pega := nv._pega
				de = pega + Vector3(8, 3.5, -12)
				alvo = pega + Vector3(0, 7.0, 0)
			"2_tremonha":
				nv._por_na_lida(e1, 0.93)
				de = trem + Vector3(-9, 4.0, 7)
				alvo = trem + Vector3(1.0, 2.2, -1.0)
			"3_broca":
				nv._por_na_lida(e, 0.499)
				e["fase"] = "minera"
				e["t"] = nv.MINERA + 0.5
				e["i"] = (e["ida"] as PackedVector3Array).size() - 1
				await _segundos(0.2)
				var no: Node3D = e["no"]
				var fr := -no.global_basis.z
				de = no.global_position + no.global_basis.x * 5.5 + fr * 4.0 + Vector3(0, 1.2, 0)
				alvo = no.global_position + fr * 2.2
			_:  # do fim de uma trilha, olhando a fila de balizas até a tremonha
				var ida: PackedVector3Array = (nv.extratores[nv.extratores.size() - 1] as Dictionary)["ida"]
				var fim := ida[ida.size() - 1]
				var para := (trem - fim).normalized()
				de = fim - para * 3.0 + para.cross(Vector3.UP) * 3.5 + Vector3(0, 5.0, 0)
				alvo = trem + Vector3(0, 1.0, 0)
		cam.global_position = de
		cam.look_at(alvo, Vector3.UP)
		cam.make_current()
		for i in 20:
			await get_tree().process_frame
		var dir := pasta.path_join(nome)
		DirAccess.make_dir_recursive_absolute(dir)
		for f in 150:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_png(dir.path_join("q%03d.png" % f))
			await get_tree().process_frame
		print("SONDA BASE FILME: %s" % nome)
	print("SONDA BASE FILME OK")
	j.fechar(0)


## O custo da base viva (relatório §247): o quadro em seis vistas da base (de dia e de noite), com e sem o que ela
## acrescentou (as coisas, as balizas, os postes, a esteira, os drones de carga, a poeira).
func _custo_base() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	cam.fov = j.camera.cam.fov
	cam.far = j.camera.cam.far
	cam.near = j.camera.cam.near
	var nv := j.base.nave
	var m := nv.global_position
	# `--veste` (relatório §250): a base crescida, com e sem o esqueleto dos prédios; sem ele, com e sem a vida
	var veste := "--veste" in OS.get_cmdline_user_args()
	var o_que := "o esqueleto" if veste else "a vida"
	var mostrar := func(sim: bool) -> void:
		if veste:
			nv.mostrar_veste(sim)
		else:
			nv.mostrar_vida(sim)
	if veste:
		nv.forcado = 2000.0
		nv.restaurar({"hangar": 100.0, "extra": 750.0})
		await _segundos(1.0)
	var vistas := [
		["chegando", m + Vector3(12, 4.5, 50), m + Vector3(0, 3, 0)],
		["passarela", m + Vector3(6, 4.5, 26), m + Vector3(-10, 1, 8)],
		["refinaria", m + Vector3(-2, 4.5, -32), m + Vector3(10, 2, -18)],
		["hangar", m + Vector3(40, 4.5, 14), m + Vector3(22, 2, 2)],
	]
	var soma := {}
	var n := 0
	for hora: float in [0.35, 0.8]:
		await _hora(hora)
		for v: Array in vistas:
			mostrar.call(true)
			var com := await _medir_mediana(vp, v[1], v[2])
			mostrar.call(false)
			var sem := await _medir_mediana(vp, v[1], v[2])
			mostrar.call(true)
			n += 1
			for c in ["quadro", "chamadas", "prims"]:
				soma[c + "_com"] = float(soma.get(c + "_com", 0.0)) + float(com[c])
				soma[c + "_sem"] = float(soma.get(c + "_sem", 0.0)) + float(sem[c])
			print("CUSTO BASE: %s de %s: quadro %.1f ms (sem %s %.1f), %d chamadas (%d), %d mil triângulos (%d mil)" % [
				v[0], "noite" if hora > 0.5 else "dia", com["quadro"], o_que, sem["quadro"], com["chamadas"], sem["chamadas"],
				com["prims"] / 1000, sem["prims"] / 1000])
	print("CUSTO BASE: %s, média das %d vistas: quadro %.1f ms com %s (%.1f sem), %d chamadas (%d), %d mil triângulos (%d mil)" % [
		TerrenoTeste.mundo().bioma, n, soma["quadro_com"] / n, o_que, soma["quadro_sem"] / n, roundi(soma["chamadas_com"] / n),
		roundi(soma["chamadas_sem"] / n), roundi(soma["prims_com"] / n / 1000.0), roundi(soma["prims_sem"] / n / 1000.0)])
	j.fechar(0)


## Como `_medir_vista`, mas o quadro é a mediana de 90 (os engasgos de carga não puxam a média).
func _medir_mediana(vp: RID, de: Vector3, alvo: Vector3) -> Dictionary:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 60:
		await get_tree().process_frame
	var tempos: Array[float] = []
	var t := Time.get_ticks_usec()
	for i in 90:
		await get_tree().process_frame
		var agora := Time.get_ticks_usec()
		tempos.append((agora - t) / 1000.0)
		t = agora
	tempos.sort()
	return {"quadro": tempos[tempos.size() / 2],
		"chamadas": RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"prims": RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)}


func _medir_vista(vp: RID, de: Vector3, alvo: Vector3) -> Dictionary:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 25:
		await get_tree().process_frame
	var gpu := 0.0
	var cpu := 0.0
	var n := 40
	var t0 := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)  # (o Metal não mede: 0 no Mac)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	return {"gpu": gpu / n, "cpu": cpu / n, "quadro": (Time.get_ticks_usec() - t0) / 1000.0 / n,
		"chamadas": RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"prims": RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)}


## [triângulos, superfícies, níveis de LOD da maior malha] das malhas à mostra embaixo de `raiz`.
func _conta_malhas(raiz: Node3D) -> Array:
	var t := 0
	var sup := 0
	var lods := 0
	var maior := 0
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var n := mi.mesh.get_faces().size() / 3
		t += n
		sup += mi.mesh.get_surface_count()
		if n > maior and mi.mesh.get_surface_count() > 0:
			maior = n
			lods = (RenderingServer.mesh_get_surface(mi.mesh.get_rid(), 0).get("lods", []) as Array).size()
	return [t, sup, lods]


## Os lugares e os destroços sólidos (ele, 2026-12-09: "entrei na estrutura de um modulo de pouso quebrado"; relatório
## §219): para cada um, a sonda vem de 22 m, do lado da base, andando reto para o meio dele por 9 s. Conta o quanto
## chegou perto do meio e os esbarrões. Sem corpo sólido, ela passa pelo meio (a menos de 1 m).
func _solidos() -> void:
	var c := so.corpo
	var an := c.andador
	c.pedras_antigas = "--pedras-antigas" in OS.get_cmdline_user_args()  # (a colisão das pedras de antes da §340)
	var alvos: Array = []
	for l in j.planeta.lugares:
		var v := l["visual"] as Node3D
		alvos.append(["%s (%s, %s)" % [l["nome"], l["tipo"], l["familia"]], v.global_position, v.find_child("Solido", true, false) != null,
			_meia_largura(v.get_node_or_null("Modelo") as Node3D, v.global_position)])
	for d: Dictionary in so.destrocos.lista:
		alvos.append(["destroço %d" % int(d["k"]), d["pos"], (d["raiz"] as Node).find_child("Solido", true, false) != null,
			_meia_largura(d["raiz"] as Node3D, d["pos"])])
	# as formas sólidas caem onde está o desenho? (a caixa das formas e a das malhas, no mundo) e quanto custam
	for l in j.planeta.lugares:
		var v := l["visual"] as Node3D
		var modelo := v.get_node_or_null("Modelo") as Node3D
		var sol := v.find_child("Solido", true, false) as StaticBody3D
		var t0 := Time.get_ticks_usec()
		var extra := Solido.exato(modelo, [] as Array[Node], null) if modelo else null
		var t_ex := (Time.get_ticks_usec() - t0) / 1000.0
		if extra:
			extra.free()
		var morta := v.find_child("SondaMorta", true, false) as Node3D
		var t_cv := 0.0
		if morta:
			t0 = Time.get_ticks_usec()
			var e2 := Solido.caixas(morta)
			t_cv = (Time.get_ticks_usec() - t0) / 1000.0
			if e2:
				e2.free()
		print("SOLIDO: %s: formas %s, desenho %s; exato %.1f ms%s" % [l["tipo"], _caixa_formas(sol), _caixa_malhas(modelo),
			t_ex, (", sonda morta em caixas %.1f ms" % t_cv) if morta else ""])
	for d: Dictionary in so.destrocos.lista:
		var raiz := d["raiz"] as Node3D
		print("SOLIDO: destroço %d: formas %s, desenho %s" % [int(d["k"]), _caixa_formas(raiz.find_child("Solido", true, false) as StaticBody3D),
			_caixa_malhas(raiz.get_node_or_null("Corpo") as Node3D)])
	var perto := 0
	for a in alvos:
		var alvo: Vector3 = a[1]
		var dir := Vector3(-alvo.x, 0.0, -alvo.z).normalized()
		var de := alvo + dir * maxf(22.0, float(a[3]) + 6.0)  # (de fora do modelo: os marcos grandes passam de 22 m)
		de.y = TerrenoTeste.altura(de.x, de.z)
		var ida := alvo - de
		var rumo := atan2(-ida.x, -ida.z)
		an.global_transform = Transform3D(Basis(Vector3.UP, rumo), de)
		an.vel = Vector3.ZERO
		an.cravar()
		c._livre = Vector3.INF  # (como no Continuar: sem isto, o primeiro esbarrão a devolvia ao alvo de antes)
		await get_tree().physics_frame
		c._livre = an.global_position  # (o estado de quem chega andando: o ponto livre é ali, e não começou preso)
		c._livre_base = an.global_basis
		c._comecou_preso = false
		await _segundos(0.4)
		var e0: int = c.esbarroes
		var soltou := 0
		var dmin := INF
		c.auto = true
		c.auto_comando = Vector2(0, 1)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 9000:
			var antes_livre: Vector3 = c._livre
			var antes_base: Basis = c._livre_base
			var antes_pos := an.global_position
			await get_tree().physics_frame
			dmin = minf(dmin, Vector2(an.global_position.x - alvo.x, an.global_position.z - alvo.z).length())
			if c._comecou_preso:
				if soltou == 0:
					var b0 := an.global_basis
					an.global_basis = antes_base
					var toca_livre: bool = c._bate(antes_livre)
					var toca_livre_y: bool = c._bate(Vector3(antes_livre.x, an.global_position.y, antes_livre.z))
					an.global_basis = b0
					print("SOLIDO:   antes do quadro: livre %s, posição %s; agora %s; o livre de antes bate %s, com o y de agora %s; base igual %s" % [
						antes_livre, antes_pos, an.global_position, toca_livre, toca_livre_y, antes_base.is_equal_approx(an.global_basis)])
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = c._esfera
					q.collision_mask = 1 | 2
					var xf := Transform3D(an.global_basis, an.global_position)
					var toca := []
					for ponto in c._pontos_colisao:
						q.transform = Transform3D(Basis(), xf * ponto)
						for h in c.get_world_3d().direct_space_state.intersect_shape(q, 8):
							var o: Object = h.get("collider")
							if o and not o.is_class("Terrain3D"):
								toca.append("%s (a %s)" % [(o as Node).get_path() if o is Node else str(o), xf * ponto])
					print("SOLIDO:   soltou em %s (livre %s, y agora %.2f, y do livre %.2f); toca %s" % [an.global_position, c._livre,
						an.global_position.y, c._livre.y, toca])
				soltou += 1
		c.auto_comando = Vector2.ZERO
		c.auto = false
		if dmin > 60.0:
			print("SOLIDO:   longe: posta em %s, ficou em %s; destruída %s, vida %.0f" % [de, an.global_position, c.destruido, c.vida])
		if dmin < 1.0:
			perto += 1
		print("SOLIDO: %s: corpo sólido %s, chegou a %.1f m do meio, %d esbarrões, %d quadros soltos (começou preso); a %.0f m do meio do mapa, o limite ali %.0f m" % [
			a[0], a[2], dmin, c.esbarroes - e0, soltou, Vector2(alvo.x, alvo.z).length(), TerrenoTeste.mundo().limite(alvo.x, alvo.z)])
	print("SOLIDO: %d de %d deixaram a sonda chegar a menos de 1 m do meio" % [perto, alvos.size()])
	j.fechar(0)


## O quanto as malhas de `raiz` vão longe de `meio`, no chão (m).
func _meia_largura(raiz: Node3D, meio: Vector3) -> float:
	var r := 0.0
	if raiz == null:
		return r
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null or LugaresVisual._no_chao(mi):
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		for k in 8:
			var q := b.get_endpoint(k)
			r = maxf(r, Vector2(q.x - meio.x, q.z - meio.z).length())
	return r


## A caixa (no mundo) das formas de um corpo sólido: "x0..x1 y0..y1 z0..z1".
func _caixa_formas(corpo: StaticBody3D) -> String:
	if corpo == null:
		return "nenhuma"
	var cx := AABB()
	var primeiro := true
	for cs in corpo.get_children():
		var f := (cs as CollisionShape3D).shape
		var pts: PackedVector3Array = (f as ConvexPolygonShape3D).points if f is ConvexPolygonShape3D else (f as ConcavePolygonShape3D).get_faces()
		pts = (cs as CollisionShape3D).global_transform * pts
		for q in pts:
			if primeiro:
				cx = AABB(q, Vector3.ZERO)
				primeiro = false
			else:
				cx = cx.expand(q)
	return _txt_caixa(cx)


func _caixa_malhas(raiz: Node3D) -> String:
	if raiz == null:
		return "-"
	var cx := AABB()
	var primeiro := true
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		if primeiro:
			cx = b
			primeiro = false
		else:
			cx = cx.merge(b)
	return _txt_caixa(cx)


func _txt_caixa(b: AABB) -> String:
	return "x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f" % [b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z]


## O que está desenhado perto de um ponto (ele, 2026-12-09: modelos "cortados ou transparentes" no deserto): a sonda
## no ponto de `--pos=x,z` (e `--rumo=`), e cada malha (MeshInstance3D) e cada MultiMesh com instâncias a menos de
## `--raio=` m (30), com a malha, o material e a instância mais perto.
func _perto() -> void:
	var p := Vector3(-117.9, 0.0, -110.7)
	var rumo := 1.379
	var raio := 30.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pos="):
			var v := a.get_slice("=", 1).split(",")
			p = Vector3(float(v[0]), 0.0, float(v[1]))
		elif a.begins_with("--rumo="):
			rumo = float(a.get_slice("=", 1))
		elif a.begins_with("--raio="):
			raio = float(a.get_slice("=", 1))
	var an := so.corpo.andador
	p.y = TerrenoTeste.altura(p.x, p.z)
	an.global_transform = Transform3D(Basis(Vector3.UP, rumo), p)
	an.vel = Vector3.ZERO
	an.cravar()
	so.corpo._livre = Vector3.INF
	await _segundos(1.0)
	var p2 := Vector2(p.x, p.z)
	var pilha: Array[Node] = [j]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			var mm := mmi.multimesh
			if mm == null or not mmi.is_visible_in_tree():
				continue
			var cont := 0
			var dm := INF
			var perto := Vector3.ZERO
			var vis := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			for i in vis:
				var o := mmi.global_transform * mm.get_instance_transform(i).origin
				var d := Vector2(o.x, o.z).distance_to(p2)
				if d < raio:
					cont += 1
					if d < dm:
						dm = d
						perto = o
			if cont > 0:
				print("PERTO: multimesh %s: %d instâncias, a mais perto a %.1f m em %s (chão %.2f); malha %s, material %s" % [
					mmi.get_path(), cont, dm, perto, TerrenoTeste.altura(perto.x, perto.z), _nome_res(mm.mesh),
					_nome_res(mmi.material_override if mmi.material_override else (mm.mesh.surface_get_material(0) if mm.mesh and mm.mesh.get_surface_count() > 0 else null))])
		elif n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var o := mi.global_position
			var d := Vector2(o.x, o.z).distance_to(p2)
			if d < raio and not an.is_ancestor_of(mi):
				print("PERTO: malha %s a %.1f m em %s (chão %.2f); malha %s, material %s" % [mi.get_path(), d, o,
					TerrenoTeste.altura(o.x, o.z), _nome_res(mi.mesh), _nome_res(mi.material_override if mi.material_override else mi.get_active_material(0))])
	await _tela("perto")
	# de perto, a cópia mais perto de cada flora de `--flora=a,b` (pelo nome do material dela), de 3 lados
	var nomes: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--flora="):
			nomes = a.get_slice("=", 1).split(",")
	for nome in nomes:
		var achou := Transform3D()
		var dm := INF
		var tam := 1.0
		var pilha2: Array[Node] = [j]
		while not pilha2.is_empty():
			var n: Node = pilha2.pop_back()
			for f in n.get_children():
				pilha2.append(f)
			var mmi := n as MultiMeshInstance3D
			if mmi == null or mmi.multimesh == null or mmi.multimesh.mesh == null or not mmi.is_visible_in_tree():
				continue
			var malha := mmi.multimesh.mesh
			var tem := false
			for k in malha.get_surface_count():
				var mt := malha.surface_get_material(k)
				if mt and mt.resource_name == nome:
					tem = true
			if not tem:
				continue
			for i in mmi.multimesh.instance_count:
				var xf := mmi.global_transform * mmi.multimesh.get_instance_transform(i)
				var d := Vector2(xf.origin.x, xf.origin.z).distance_to(p2)
				if d < dm:
					dm = d
					achou = xf
					tam = (xf.basis * malha.get_aabb().size).length()
		if dm == INF:
			print("PERTO: nenhuma flora %s" % nome)
			continue
		var alvo := achou.origin + Vector3(0, 0.25 * tam, 0)
		print("PERTO: %s mais perto a %.1f m, em %s (chão %.2f), %.1f m de tamanho" % [nome, dm, achou.origin,
			TerrenoTeste.altura(achou.origin.x, achou.origin.z), tam])
		for lado in 3:
			var a := TAU * lado / 3.0 + 0.4
			var de := alvo + Vector3(cos(a), 0.0, sin(a)) * maxf(1.6 * tam, 1.2)
			de.y = maxf(de.y, TerrenoTeste.altura(de.x, de.z) + 0.6) + 0.5 * tam
			await _vista("perto_%s_%d" % [nome, lado], de, alvo)
	j.fechar(0)


func _nome_res(r: Resource) -> String:
	if r == null:
		return "-"
	var s := r.resource_path if r.resource_path != "" else r.resource_name
	if r is ShaderMaterial and (r as ShaderMaterial).shader:
		s += " (shader %s)" % (r as ShaderMaterial).shader.resource_path
	return "%s %s" % [r.get_class(), s]


## A sonda presa (ele, 2026-12-09, no gelo): no ponto de `--pos=x,z` (e `--rumo=`), o que há de sólido em volta e se
## ela anda para cada lado (o comando direto, como as setas).
func _presa() -> void:
	var p := Vector3(-129.1486, 0.0, -79.88179)
	var rumo := 1.51686343318803
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pos="):
			var v := a.get_slice("=", 1).split(",")
			p = Vector3(float(v[0]), 0.0, float(v[1]))
		elif a.begins_with("--rumo="):
			rumo = float(a.get_slice("=", 1))
	var c := so.corpo
	var an := c.andador
	p.y = TerrenoTeste.altura(p.x, p.z)
	an.global_transform = Transform3D(Basis(Vector3.UP, rumo), p)
	an.vel = Vector3.ZERO
	an.cravar()
	c._livre = Vector3.INF
	await _segundos(0.5)
	print("SONDA PRESA: em %s, rumo %.2f, chão %.2f; bate %s, começou preso %s" % [an.global_position, rumo, p.y, c._bate(an.global_position), c._comecou_preso])
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c._esfera
	q.collision_mask = 1 | 2
	var xf := Transform3D(an.global_basis, an.global_position)
	for ponto in c._pontos_colisao:
		q.transform = Transform3D(Basis(), xf * ponto)
		for h in c.get_world_3d().direct_space_state.intersect_shape(q, 8):
			var o: Object = h.get("collider")
			var n := o as Node
			print("SONDA PRESA: o casco em %s toca %s (%s, forma %d, camada %d)" % [xf * ponto, n.get_path() if n else str(o),
				o.get_class() if o else "?", int(h.get("shape")), int(o.get("collision_layer")) if o else -1])
			var sb := o as StaticBody3D
			if sb and String(sb.name) == "Colisao" and sb.get_parent() is Flora:
				_coluna_flora(sb, int(h.get("shape")), xf * ponto)
	await _tela("presa")
	# o estado do jogo dele: o último ponto livre é ali mesmo, e não começou preso (andou até lá)
	c._livre = an.global_position
	c._comecou_preso = false
	for teste in [["frente", Vector2(0, 1)], ["ré", Vector2(0, -1)], ["giro esq", Vector2(-1, 0)], ["frente", Vector2(0, 1)], ["giro dir", Vector2(1, 0)], ["giro dir", Vector2(1, 0)], ["frente", Vector2(0, 1)]]:
		c.auto = true
		c.auto_comando = teste[1]
		var de := an.global_position
		var e0: int = c.esbarroes
		var r0 := an.rotation.y
		await _segundos(2.5)
		c.auto_comando = Vector2.ZERO
		await _segundos(0.5)
		print("SONDA PRESA: %s: andou %.1f m, girou %d°, esbarrões %d, bate agora %s" % [teste[0], de.distance_to(an.global_position),
			roundi(rad_to_deg(wrapf(an.rotation.y - r0, -PI, PI))), c.esbarroes - e0, c._bate(an.global_position)])
	# como o jogador: de 6 m, de frente para o cristal, empurrando contra ele e girando; depois, a ré tem de sair
	var fr := -Basis(Vector3.UP, rumo).z
	var longe := p - fr * 6.0
	longe.y = TerrenoTeste.altura(longe.x, longe.z)
	an.global_transform = Transform3D(Basis(Vector3.UP, rumo), longe)
	an.vel = Vector3.ZERO
	an.cravar()
	c._livre = Vector3.INF
	await _segundos(0.5)
	var e0: int = c.esbarroes
	var presa_vez := 0
	for passo in [Vector2(0, 1), Vector2(-0.6, 1), Vector2(0.6, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 0.5), Vector2(1, 0.5)]:
		c.auto_comando = passo
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 1800:
			await get_tree().physics_frame
			if c._livre.is_finite() and not c._comecou_preso:
				var xf0 := an.global_transform
				an.global_transform = Transform3D(c._livre_base, Vector3(c._livre.x, an.global_position.y, c._livre.z))
				if c._bate(an.global_position):
					presa_vez += 1
				an.global_transform = xf0
	c.auto_comando = Vector2.ZERO
	await _segundos(0.3)
	print("SONDA PRESA: empurrando o cristal: esbarrões %d, o ponto livre tocou %d vezes, a %.1f m de onde ficou presa" % [
		c.esbarroes - e0, presa_vez, Vector2(an.global_position.x - p.x, an.global_position.z - p.z).length()])
	var de := an.global_position
	c.auto_comando = Vector2(0, -1)
	await _segundos(2.0)
	c.auto_comando = Vector2.ZERO
	await _segundos(0.3)
	print("SONDA PRESA: depois, de ré: andou %.1f m" % de.distance_to(an.global_position))
	c.auto = false
	# o medidor (§199): L1 e R1 juntos por 2 s ligam, sem soltar foguete nem morteiro
	var fog0: int = c.foguetes
	var sal0: int = so.armas.salvas
	Input.action_press("roda")
	Input.action_press("granada")
	await _segundos(2.4)
	Input.action_release("roda")
	Input.action_release("granada")
	await _segundos(0.5)
	print("SONDA PRESA: medidor ligado pelo L1+R1? %s; foguetes %d -> %d, salvas de morteiro %d -> %d" % [HudTeste.canto, fog0, c.foguetes,
		sal0, so.armas.salvas])
	await _tela("presa_medidor")
	j.fechar(0)


## `--roda` (relatório §336): o cerco dos insetos em volta da sonda parada, que não atira e não morre (a vida volta
## a cada quadro). Em cada prova, solta os insetos a 14 m, espera 5 s e mede por 30 s: o dano por segundo que chega
## ao corpo, quantos atacam ao mesmo tempo (a média e o máximo), e, dos que esperam (a mais de 3,5 m), a distância
## média e o giro em volta dela (graus por segundo, a média do módulo). Fotografa o cerco com janela.
func _roda() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_metralha = false
	c.auto_foguete = false
	c.auto_comando = Vector2.ZERO
	so.bando._espera = 9999.0
	var en := j.enxame
	for prova: Array in [["6 corredores", 6, 0], ["20 corredores", 20, 0],
			["20 rastejadores", 20, 5]]:
		_sim.limpar()
		await _segundos(0.5)
		var fr := -an.global_basis.z.normalized()
		var de := an.global_position + fr * 14.0
		de.y = TerrenoTeste.altura(de.x, de.z)
		_sim.soltar(int(prova[1]), de, 3.0, int(prova[2]))
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 5000:
			await get_tree().physics_frame
			c.vida = c.vida_max
		var m0: float = c.mordido
		var atac_soma := 0.0
		var atac_max := 0
		var n_amostras := 0
		var dist_soma := 0.0
		var giro_soma := 0.0
		var n_giro := 0
		var ang_antes := {}
		var foto := false
		t0 = Time.get_ticks_msec()
		var prox := 0
		while Time.get_ticks_msec() - t0 < 30000:
			await get_tree().physics_frame
			c.vida = c.vida_max
			if Time.get_ticks_msec() - t0 < prox:
				continue
			prox += 250
			var k := en._vistas.find(an)
			var at := int(_sim.atacantes(k)) if k >= 0 else 0
			atac_soma += at
			atac_max = maxi(atac_max, at)
			n_amostras += 1
			var cp := an.global_position
			var ang_agora := {}
			for i: int in _sim.perto(cp, 16.0, 64):
				var q: Vector3 = _sim.posicao(i)
				var d := Vector2(q.x - cp.x, q.z - cp.z)
				if d.length() < 3.5:
					continue
				dist_soma += d.length()
				var a := atan2(d.x, d.y)
				ang_agora[i] = a
				if ang_antes.has(i):
					giro_soma += absf(rad_to_deg(wrapf(a - float(ang_antes[i]), -PI, PI))) / 0.25
					n_giro += 1
			ang_antes = ang_agora
			if not foto and Time.get_ticks_msec() - t0 > 8000 and DisplayServer.get_name() != "headless":
				foto = true
				await _tela("roda_%d_%d" % [int(prova[1]), int(prova[2])])
		var dps := (c.mordido - m0) / 30.0
		print("SONDA RODA: %s: %.1f de dano por segundo no corpo; atacando juntos %.1f em média, até %d; os que esperam a %.1f m, girando %.0f°/s" % [
			prova[0], dps, atac_soma / maxf(n_amostras, 1), atac_max, dist_soma / maxf(n_giro + ang_antes.size(), 1),
			giro_soma / maxf(n_giro, 1)])
	_sim.limpar()
	print("SONDA RODA OK")
	j.fechar(0)


## `--passada` (relatório §339): as patas andando, medidas (ele achou as de trás muito para trás e o pé da frente
## trocando de apoio rápido, "como se tivesse bugado"). Primeiro o desenho parado: o quadril e o descanso de cada pé.
## Depois, em cada caso (reto, virando, devagar, girando parado), 10 s saindo do mesmo lugar, a cada quadro de física
## e por pata: onde o pé cravado fica em relação ao descanso (para a frente +), onde ele sobe e onde pisa; os pés
## cravados que andaram (e quem mexeu: `_separar` ou `_arrastar`); o alvo do pé no ar que pulou mais de 10 cm de um
## quadro para o outro (e se foi desvio de sólido); os que subiram fora da vez; e o tempo cravado. Com janela, fotos
## de lado e de cima andando reto.
func _passada() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_metralha = false
	c.auto_foguete = false
	c.auto_comando = Vector2.ZERO
	so.bando._espera = 9999.0
	_sim.limpar()
	await _segundos(1.0)
	var txt := ""
	for p in an.patas:
		var hq: Vector3 = an.casco.transform * p.h
		txt += "%s quadril (%.2f, %+.2f) pé (%.2f, %+.2f)  " % [p.nome, hq.x, -hq.z, p.casa.x, -p.casa.z]
	print("SONDA PASSADA: parada, no andador (x para a direita, z para a frente): " + txt)
	print("SONDA PASSADA: vel_frente %.2f, passada %.2f a %.2f s, avanço %.2f (girando %.2f), limiar %.2f" % [
		an.vel_frente, an.passo_lento, an.passo_rapido, an.avanco_max, an.avanco_curto, Andador.LIMIAR])
	var de := an.global_position
	var olha := de - an.global_basis.z * 10.0
	var rumo_pe := {}  # (como no `--ombros`: para onde aponta o dedo do meio de cada pé, no espaço do pé)
	for nome in Andador.PATAS:
		var pe: Node3D = an.pes[nome]
		var fora := pe.global_position - (an.quadris[nome] as Node3D).global_position
		fora -= an.global_basis.y.normalized() * fora.dot(an.global_basis.y.normalized())
		rumo_pe[nome] = pe.global_basis.orthonormalized().inverse() * fora.normalized()
	var nomes: Array[String] = []
	for p in an.patas:
		nomes.append(p.nome)
	if not so.compradas.has("corrida"):  # (para o caso correndo; nos outros a corrida fica solta)
		so.compradas.append("corrida")
		so._aplicar("corrida")
	for caso: Array in [["reto", Vector2(0.0, 1.0)], ["virando", Vector2(0.5, 1.0)], ["devagar", Vector2(0.0, 0.4)],
			["girando parado", Vector2(1.0, 0.0)], ["correndo", Vector2(0.0, 1.0)]]:
		_sim.limpar()
		_por_sonda(de, olha)
		await _segundos(1.0)
		c.auto_potencia = caso[0] == "correndo"
		var m := {}
		for nome in nomes:
			m[nome] = {"cr_min": INF, "cr_max": -INF, "cr_soma": 0.0, "cr_n": 0, "sobe_soma": 0.0, "sobe_n": 0, "sobe_min": INF,
				"pisa_soma": 0.0, "pisa_n": 0, "pisa_max": -INF, "escorrega": 0, "esc_max": 0.0, "esc_sep": 0, "esc_arr": 0,
				"alvo_pula": 0, "alvo_max": 0.0, "alvo_desvio": 0, "fora_vez": 0, "cravado_t": 0.0, "cravado_min": INF,
				"cravado_curto": 0, "cravado_n": 0, "salto_soma": 0.0, "salto_max": 0.0, "salto_n": 0, "tranco": 0, "tranco_max": 0.0, "segura_max": 0.0, "segura_soma": 0.0, "segura_n": 0, "no_andador": Vector3.INF, "pe_ant": Vector3.INF, "para_ant": Vector3.INF, "t_ant": -1.0}
		c.auto_comando = caso[1]
		var t0 := Time.get_ticks_msec()
		var fotos := 0
		var encostam := 0  # quadros com patas vizinhas uma dentro da outra (`_folga_vizinhas` < 0)
		var folga_min := INF
		var folga_onde := ""
		var quadros := 0
		var dura := 4500 if caso[0] == "correndo" else 10000  # (a corrida dura 5 s)
		var vmax := 0.0
		var tp_min := INF
		while Time.get_ticks_msec() - t0 < dura:
			var sep0: int = an.separados
			var arr0: int = an.arrastos
			var des0: int = an.desvios
			var soc0: int = an.socorros
			await get_tree().physics_frame
			var dt := 1.0 / Engine.physics_ticks_per_second
			var inv := an.global_transform.affine_inverse()
			if Time.get_ticks_msec() - t0 > 1500:
				quadros += 1
				var fv := _folga_vizinhas(an, rumo_pe)
				if float(fv[0]) < 0.0:
					encostam += 1
				if float(fv[0]) < folga_min:
					folga_min = float(fv[0])
					folga_onde = String(fv[1])
			var tp: float = an._tempo_passo()
			vmax = maxf(vmax, Vector2(an.vel.x, an.vel.z).length())
			tp_min = minf(tp_min, tp)
			for p in an.patas:
				var e: Dictionary = m[p.nome]
				var fr := -(inv * p.pe_mundo - p.casa).z  # para a frente do descanso (+)
				var no_ar := p.t >= 0.0
				var estava_no_ar: bool = float(e["t_ant"]) >= 0.0
				if not no_ar:
					e["cr_min"] = minf(e["cr_min"], fr)
					e["cr_max"] = maxf(e["cr_max"], fr)
					e["cr_soma"] += fr
					e["cr_n"] += 1
					e["cravado_t"] += dt
					if not estava_no_ar and Vector3(e["pe_ant"]).is_finite():
						var anda := p.pe_mundo.distance_to(e["pe_ant"])
						if anda > 0.02:
							e["escorrega"] += 1
							e["esc_max"] = maxf(e["esc_max"], anda)
							if an.separados > sep0:
								e["esc_sep"] += 1
							elif an.arrastos > arr0:
								e["esc_arr"] += 1
					if estava_no_ar:
						e["pisa_soma"] += fr
						e["pisa_n"] += 1
						e["pisa_max"] = maxf(e["pisa_max"], fr)
				else:
					if not estava_no_ar:
						e["sobe_soma"] += fr
						e["sobe_n"] += 1
						e["sobe_min"] = minf(e["sobe_min"], fr)
						if Time.get_ticks_msec() - t0 > 1500:
							e["cravado_n"] += 1
							e["cravado_min"] = minf(e["cravado_min"], e["cravado_t"])
							if e["cravado_t"] < 0.5 * tp:
								e["cravado_curto"] += 1
						e["cravado_t"] = 0.0
						if an.socorros > soc0:
							e["fora_vez"] += 1
						if Vector3(e["pe_ant"]).is_finite():  # o quanto o pé andou no quadro em que subiu (o arco quase não sobe)
							var salto := Vector2(p.pe_mundo.x - e["pe_ant"].x, p.pe_mundo.z - e["pe_ant"].z).length()
							e["salto_soma"] += salto
							e["salto_max"] = maxf(e["salto_max"], salto)
							e["salto_n"] += 1
					elif Vector3(e["para_ant"]).is_finite():
						var pula := p.para.distance_to(e["para_ant"])
						if pula > 0.10:
							e["alvo_pula"] += 1
							e["alvo_max"] = maxf(e["alvo_max"], pula)
							if an.desvios > des0:
								e["alvo_desvio"] += 1
				# no andador (sem o andar do corpo): o quanto o pé andou neste quadro; e no ar, o quanto o `_separar` o tirou do
				# caminho dele (de `de` a `para`), para trás (+) ou para a frente (-)
				var q_and := inv * p.pe_mundo
				if Vector3(e["no_andador"]).is_finite():
					var mexe := Vector2(q_and.x - e["no_andador"].x, q_and.z - e["no_andador"].z).length()
					e["tranco_max"] = maxf(e["tranco_max"], mexe)
					if mexe > 0.15:
						e["tranco"] += 1
				e["no_andador"] = q_and
				if no_ar:
					var caminho := p.de.lerp(p.para, smoothstep(0.0, 1.0, p.t))
					var segura := (caminho - p.pe_mundo).dot(-an.global_basis.z.normalized())
					e["segura_max"] = maxf(e["segura_max"], segura)
					e["segura_soma"] += maxf(0.0, segura)
					e["segura_n"] += 1
				e["pe_ant"] = p.pe_mundo
				e["para_ant"] = p.para if no_ar else Vector3.INF
				e["t_ant"] = p.t
			if caso[0] == "reto" and DisplayServer.get_name() != "headless" and fotos < 4 and Time.get_ticks_msec() - t0 > 3000 + fotos * 110:
				var frente := -an.global_basis.z.normalized()
				var lado := an.global_basis.x.normalized()
				var meio := an.casco.global_position
				if fotos < 3:
					cam.global_position = _acima_do_chao(meio + lado * 6.0 + frente * 0.5 + Vector3.UP * 0.6, 0.6)
				else:
					cam.global_position = meio + Vector3.UP * 7.0 + frente * 0.01
				cam.look_at(meio, Vector3.UP)
				cam.make_current()
				_n += 1
				await j.foto("sonda/%02d_passada_%s" % [_n, "lado_%d" % fotos if fotos < 3 else "cima"])
				j.camera.cam.make_current()
				fotos += 1
				for p in an.patas:  # (a foto parou o relógio: não conta o pulo de agora)
					m[p.nome]["pe_ant"] = Vector3.INF
					m[p.nome]["para_ant"] = Vector3.INF
					m[p.nome]["no_andador"] = Vector3.INF
		c.auto_comando = Vector2.ZERO
		c.auto_potencia = false
		print("SONDA PASSADA %s: %.2f m/s (até %.2f), girando %.0f°/s, passada %.2f s (a mais curta %.2f); patas vizinhas a %.1f cm no mínimo (%s), uma dentro da outra em %d de %d quadros" % [
			caso[0], Vector2(an.vel.x, an.vel.z).length(), vmax, rad_to_deg(an.giro), an._tempo_passo(), tp_min, folga_min * 100.0, folga_onde,
			encostam, quadros])
		for nome in nomes:
			var e: Dictionary = m[nome]
			print("  %s: cravado de %+.2f a %+.2f m do descanso (média %+.2f); sobe a %+.2f (até %+.2f), pisa a %+.2f (até %+.2f); cravado %.2f s no mínimo, %d curtos de %d; escorregou %d (até %.2f m; separar %d, arrastar %d); alvo no ar pulou %d (até %.2f m; desvio %d); fora da vez %d; ao subir saltou %.2f m (até %.2f); trancos de mais de 15 cm num quadro %d (o maior %.2f m); no ar, segurado para trás até %.2f m (média %.2f)" % [
				nome, e["cr_min"], e["cr_max"], e["cr_soma"] / maxf(1, e["cr_n"]), e["sobe_soma"] / maxf(1, e["sobe_n"]), e["sobe_min"],
				e["pisa_soma"] / maxf(1, e["pisa_n"]), e["pisa_max"], e["cravado_min"] if e["cravado_n"] > 0 else 0.0, e["cravado_curto"],
				e["cravado_n"], e["escorrega"], e["esc_max"], e["esc_sep"], e["esc_arr"], e["alvo_pula"], e["alvo_max"], e["alvo_desvio"],
				e["fora_vez"], e["salto_soma"] / maxf(1, e["salto_n"]), e["salto_max"], e["tranco"], e["tranco_max"], e["segura_max"],
				e["segura_soma"] / maxf(1, e["segura_n"])])
	print("SONDA PASSADA OK")
	j.fechar(0)


## `--alcance` (relatório §338): a metralhadora chega a `Num.ANDADOR_ALCANCE` (R). A sonda parada mira no inseto
## mais perto e atira; 5 corredores soltos a R - 10 m e depois a R + 40 m. Mede a que distância vem o primeiro
## acerto: soltos dentro, tem que acertar antes de eles chegarem a 3/4 de R; soltos fora, nada antes de entrarem em R.
func _alcance() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_foguete = false
	c.auto_comando = Vector2.ZERO
	so.bando._espera = 9999.0
	var certo := true
	var r := Num.ANDADOR_ALCANCE
	for longe: float in [r - 10.0, r + 40.0]:
		_sim.limpar()
		c.auto_metralha = false
		await _segundos(0.5)
		var fr := -an.global_basis.z.normalized()
		var de := an.global_position + fr * longe
		de.y = TerrenoTeste.altura(de.x, de.z)
		_sim.soltar(5, de, 3.0, 0)
		var a0: int = c.acertos
		var m0: int = c.mortos_bala
		var primeiro := -1.0
		var mais_longe := 0.0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 20000:
			await get_tree().physics_frame
			c.vida = c.vida_max
			c.balas_estoque = 999
			var cp := an.global_position
			var alvo := _mais_perto(cp, 300.0)
			c.auto_mira = alvo + Vector3(0, 0.3, 0) if alvo.is_finite() else Vector3.INF
			c.auto_metralha = alvo.is_finite()
			if alvo.is_finite():
				mais_longe = maxf(mais_longe, Vector2(alvo.x - cp.x, alvo.z - cp.z).length())
			if primeiro < 0.0 and c.acertos > a0 and alvo.is_finite():
				primeiro = Vector2(alvo.x - cp.x, alvo.z - cp.z).length()
				if DisplayServer.get_name() != "headless":
					await _tela("alcance_%d" % int(longe))
			if primeiro >= 0.0 and Time.get_ticks_msec() - t0 > 12000:
				break
		c.auto_metralha = false
		var ok := primeiro > r * 0.75 if longe < r else (primeiro < 0.0 or primeiro <= r + 2.0)
		certo = certo and ok
		print("SONDA ALCANCE: soltos a %.0f m (o mais longe visto a %.0f m): primeiro acerto %s; %d acertos, %d mortos %s" % [
			longe, mais_longe, ("a %.0f m" % primeiro) if primeiro >= 0.0 else "nenhum", c.acertos - a0,
			c.mortos_bala - m0, "OK" if ok else "ERRO"])
	_sim.limpar()
	print("SONDA ALCANCE %s (a bala vai a %.0f m)" % ["OK" if certo else "ERRO", Num.ANDADOR_ALCANCE])
	j.fechar(0 if certo else 1)


## `--lajes` (relatório §334): as colunas de colisão das pedras não ficam no ar. Em cada coluna da flora, o chão em 24
## pontos (16 na beira, 8 no meio do raio): é laje quando, num deles, o pé da coluna fica mais de 30 cm acima do chão
## e o casco da sonda ali (de 0,8 a 2 m do chão) bate nela. Conta as de agora e as do jeito de antes (o pé no chão do
## meio menos 1 m, o topo pelo menos 30 cm acima dele). Certo se não sobra nenhuma.
func _lajes() -> void:
	var fl := j.get_node_or_null("Paisagem/Flora") as Flora
	var cols := fl.get_node("Colisao").get_children() if fl else []
	var agora := 0
	var antes := 0
	var pior := ""
	var pior_v := 0.0
	for cs: CollisionShape3D in cols:
		var cil := cs.shape as CylinderShape3D
		if cil == null:
			continue
		var c := cs.global_position
		var b := c.y - cil.height * 0.5
		var t := c.y + cil.height * 0.5
		var h := TerrenoTeste.altura(c.x, c.z)
		var b0 := h - 1.0
		var t0 := h + maxf(0.3, t - h)
		var laje := 0.0
		var laje0 := 0.0
		for k in 24:
			var a := k * TAU / 16.0 if k < 16 else (k - 16) * TAU / 8.0 + 0.39
			var rr := cil.radius * (1.0 if k < 16 else 0.5)
			var g := TerrenoTeste.altura(c.x + cos(a) * rr, c.z + sin(a) * rr)
			if g < b - 0.3 and g + 0.8 < t and g + 2.0 > b:
				laje = maxf(laje, b - g)
			if g < b0 - 0.3 and g + 0.8 < t0 and g + 2.0 > b0:
				laje0 = maxf(laje0, b0 - g)
		if laje > 0.0:
			agora += 1
			if laje > pior_v:
				pior_v = laje
				pior = "(%.0f, %.0f), raio %.1f, %.1f m no ar" % [c.x, c.z, cil.radius, laje]
		if laje0 > 0.0:
			antes += 1
	print("SONDA LAJES: %d colunas da flora; no ar do jeito de antes: %d; agora: %d%s" % [cols.size(), antes, agora,
		(" (a pior em %s)" % pior) if agora > 0 else ""])
	print("SONDA LAJES %s" % ("OK" if agora == 0 else "ERRO"))
	j.fechar(0 if agora == 0 else 1)


## `--vozes` (relatório §343): as vozes dos insetos numa luta de verdade. Um bando de 28 (corredores, rastejadores,
## couraçados, cuspidores e zumbidores) sai a 90 m atrás da sonda e vem pelo campo; a sonda fica parada e não morre.
## Conta os gritos de longe enquanto ele vem, as ameaças de perto com ele em volta (15 s sem atirar) e os ganidos com a
## metralhadora no mais perto (10 s). Passa se cada um soou, se as espécies falaram e se nunca soaram mais de
## `SonsJogo.VOZES_MAX` juntas. Com janela, fotografa o bando chegando.
func _vozes() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_metralha = false
	c.auto_foguete = false
	c.auto_comando = Vector2.ZERO
	so.bando._espera = 9999.0
	var sj: SonsJogo = j.sons_jogo
	_sim.limpar()
	await _segundos(0.5)
	SonsJogo.vozes_max_juntas = 0
	var l0 := sj.vozes_longe
	var cp := an.global_position
	var atras := an.global_basis.z
	atras.y = 0.0
	atras = atras.normalized()
	var de := cp + atras * 90.0
	de.y = TerrenoTeste.altura(de.x, de.z)
	var campo: int = _sim.novo_campo(PackedVector3Array([cp]), cp, 6.0)
	var onda: int = _sim.nova_onda(de, campo)
	for par: Array in [[14, EnxameNo.CORREDOR], [6, EnxameNo.RASTEJADOR], [2, EnxameNo.COURACADO], [2, EnxameNo.CUSPIDOR],
			[4, EnxameNo.ZUMBIDOR]]:
		_sim.soltar_frente(int(par[0]), de, Vector3(-atras.z, 0, atras.x), 14.0, 8.0, int(par[1]))
	_sim.investir(onda)
	await _segundos(1.0)
	var vivos0 := int(_sim.vivos())
	var t0 := Time.get_ticks_msec()
	var primeiro := -1.0
	var foto := false
	while Time.get_ticks_msec() - t0 < 30000:
		await get_tree().physics_frame
		c.vida = c.vida_max
		if primeiro < 0.0 and sj.vozes_longe > l0:
			primeiro = (Time.get_ticks_msec() - t0) / 1000.0
		if not foto and sj.vozes_longe > l0 and DisplayServer.get_name() != "headless":
			foto = true
			var m := _mais_perto(an.global_position, 140.0)
			if m.is_finite():
				await _tela_olhando("vozes_vindo", m)
		if vivos0 > 0 and (_sim.perto(an.global_position, 14.0, 400) as PackedInt32Array).size() >= int(vivos0 * 0.7):
			break
	var longe := sj.vozes_longe - l0
	var longe_s := (Time.get_ticks_msec() - t0) / 1000.0
	print("SONDA VOZES: um bando de %d vindo de 90 m: %d gritos de longe em %.1f s (o primeiro com %.1f s)" % [
		vivos0, longe, longe_s, primeiro])
	var p0 := sj.vozes_perto
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000:
		await get_tree().physics_frame
		c.vida = c.vida_max
	var perto := sj.vozes_perto - p0
	print("SONDA VOZES: em volta por 15 s: %d ameaças de perto" % perto)
	var ga0 := _contagem_fim("voz_", "_ganido")
	var mo0 := _contagem_fim("inseto_morre", "")
	var ac0: int = c.acertos
	c.auto_metralha = true
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000:
		await get_tree().physics_frame
		c.vida = c.vida_max
		var alvo := _mais_perto(an.global_position, 20.0)
		if alvo.is_finite():
			c.auto_mira = alvo + Vector3(0, 0.3, 0)
	c.auto_metralha = false
	var ganidos := _contagem_fim("voz_", "_ganido") - ga0
	print("SONDA VOZES: atirando 10 s: %d balas entraram, %d ganidos, %d mortes" % [c.acertos - ac0, ganidos,
		_contagem_fim("inseto_morre", "") - mo0])
	var falaram: Array[String] = []
	for k: String in Som.contagem:
		if k.begins_with("voz_"):
			var e := k.trim_prefix("voz_").split("_")[0]
			if not e in falaram:
				falaram.append(e)
	falaram.sort()
	var faltam: Array[String] = []
	for e: String in SonsJogo.VOZ.values():
		for papel in ["longe", "perto", "ganido"]:
			for n in 3 if e == "corredor" and papel == "longe" else 2:
				var nome := "voz_%s_%s_%d" % [e, papel, n + 1]
				if not ResourceLoader.exists(Som.PASTA % nome):
					faltam.append(nome)
	print("SONDA VOZES: falaram %s; no máximo %d vozes juntas (limite %d); sem importar: %s" % [", ".join(falaram),
		SonsJogo.vozes_max_juntas, SonsJogo.VOZES_MAX, ", ".join(faltam) if faltam else "nenhum"])
	_sim.limpar()
	c.auto = false
	var ok := vivos0 > 0 and longe > 0 and perto > 0 and ganidos > 0 and faltam.is_empty() \
		and SonsJogo.vozes_max_juntas <= SonsJogo.VOZES_MAX and falaram.size() >= 3
	print("SONDA VOZES %s" % ("OK" if ok else "ERRADO"))
	j.fechar(0 if ok else 1)


## `--sucata` (ele, 2026-12-16: "uma sonda que quebrou enquanto lutava continua se mexendo mesmo destruída"): a
## sonda cai com o analógico empurrado (frente e girando), o R2 e o círculo apertados, no plano e numa encosta de uns
## 30°. Mede o quanto a sucata anda, gira, a torre vira e os pés dão passos até o corpo novo e 6 s depois dele.
func _sucata_mexe() -> void:
	so.bando._espera = 9999.0
	_sim.limpar()
	so.armas.instalar("lanca_chamas")
	var eixo := func(a: JoyAxis, v: float) -> void:
		var ev := InputEventJoypadMotion.new()
		ev.device = 0
		ev.axis = a
		ev.axis_value = v
		Input.parse_input_event(ev)
	var botao := func(b: JoyButton, aperta: bool) -> void:
		var ev := InputEventJoypadButton.new()
		ev.device = 0
		ev.button_index = b
		ev.pressed = aperta
		Input.parse_input_event(ev)
	var lugares: Array = [["no plano", so.corpo.andador.global_position + Vector3(0, 0, -25)]]
	# uma encosta de uns 30°
	var r := 40.0
	var achou := Vector3.INF
	while r < 500.0 and not achou.is_finite():
		for k in 48:
			var a := TAU * k / 48.0
			var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
			var gx := (TerrenoTeste.altura_rapida(q.x + 1.5, q.z) - TerrenoTeste.altura_rapida(q.x - 1.5, q.z)) / 3.0
			var gz := (TerrenoTeste.altura_rapida(q.x, q.z + 1.5) - TerrenoTeste.altura_rapida(q.x, q.z - 1.5)) / 3.0
			if absf(rad_to_deg(atan(Vector2(gx, gz).length())) - 30.0) < 3.0:
				achou = q
				break
		r += 6.0
	if achou.is_finite():
		lugares.append(["na encosta de 30°", achou])
	for l in lugares:
		var c := so.corpo
		var an := c.andador
		var p: Vector3 = l[1]
		p.y = TerrenoTeste.altura(p.x, p.z)
		an.global_transform = Transform3D(Basis.IDENTITY, p)
		an.vel = Vector3.ZERO
		an.cravar()
		c._livre = Vector3.INF
		await _segundos(1.0)
		# lutando: o analógico para a frente e girando, o R2 e o círculo
		eixo.call(JOY_AXIS_LEFT_Y, -1.0)
		eixo.call(JOY_AXIS_LEFT_X, 0.6)
		eixo.call(JOY_AXIS_RIGHT_X, 0.8)
		eixo.call(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		botao.call(JOY_BUTTON_B, true)
		await _segundos(1.5)
		c.vida = 1.0
		an.presa_ativa = true
		c._mordido(1000.0)
		var caiu := c.destruido
		var ini := an.global_position
		var casco0 := an.casco.global_basis.get_rotation_quaternion()
		var torre0 := an.torre.global_basis.get_rotation_quaternion()
		var pes0: Array[Vector3] = []
		for pt in an.patas:
			pes0.append(pt.pe_mundo)
		var passos := 0
		var no_ar: Array[bool] = []
		for pt in an.patas:
			no_ar.append(pt.t >= 0.0)
		var anda_max := 0.0
		var gira_max := 0.0
		var torre_max := 0.0
		var queimou := false
		var atirou := false
		var t0 := Time.get_ticks_msec()
		var novo_em := -1.0
		var depois_do_novo := 0.0
		var ini_novo := Vector3.INF
		while Time.get_ticks_msec() - t0 < 40000:
			await get_tree().physics_frame
			var t := (Time.get_ticks_msec() - t0) / 1000.0
			if t > 4.0:
				# as mãos soltas depois de 4 s (ele larga o controle quando vê que caiu)
				eixo.call(JOY_AXIS_LEFT_Y, 0.0)
				eixo.call(JOY_AXIS_LEFT_X, 0.0)
				eixo.call(JOY_AXIS_RIGHT_X, 0.0)
				eixo.call(JOY_AXIS_TRIGGER_RIGHT, 0.0)
				botao.call(JOY_BUTTON_B, false)
			anda_max = maxf(anda_max, Vector2(an.global_position.x - ini.x, an.global_position.z - ini.z).length())
			gira_max = maxf(gira_max, rad_to_deg(casco0.angle_to(an.casco.global_basis.get_rotation_quaternion())))
			torre_max = maxf(torre_max, rad_to_deg(torre0.angle_to(an.torre.global_basis.get_rotation_quaternion())))
			queimou = queimou or (so.armas.queimando and so.corpo == c and t > 0.3)
			atirou = atirou or (c._gira > 0.05)
			for i in an.patas.size():
				var ar := an.patas[i].t >= 0.0
				if ar and not no_ar[i]:
					passos += 1
				no_ar[i] = ar
			if "--sucata-detalhe" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 15 == 0 and t < 6.0:
				var ds := []
				for pt in an.patas:
					ds.append("%s %.2f%s" % [pt.nome, pt.pe_mundo.distance_to(an._alvo(pt)), "^" if pt.t >= 0.0 else ""])
				print("SONDA SUCATA DETALHE: t %.2f · vel %.3f giro %.3f · y %.3f casco %.3f · %s" % [t, an.vel.length(), an.giro,
					an.global_position.y, an.casco.position.y, ", ".join(ds)])
			if "--sucata-foto" in OS.get_cmdline_user_args() and t > 5.0 and not l.has("foto"):
				l.append("foto")
				var fr := -an.global_basis.z
				var ld := an.global_basis.x
				var m := an.casco.global_position
				_vista("sucata_" + ("plano" if l[0] == "no plano" else "encosta"), m + fr * 3.2 + ld * 2.4 + Vector3(0, 1.4, 0), m)
			if so.corpo != c and novo_em < 0.0:
				novo_em = t
				print("SONDA SUCATA: %s: até o corpo novo (%.0f s): a sucata andou %.2f m, o casco girou %.0f°, a torre virou %.0f°, %d passos; queimou %s, metralhou %s" % [
					l[0], t, anda_max, gira_max, torre_max, passos, queimou, atirou])
				ini_novo = an.global_position
				passos = 0
				anda_max = 0.0
			if novo_em >= 0.0 and t - novo_em > 6.0:
				print("SONDA SUCATA: %s: 6 s depois do corpo novo, a sucata (ainda no mundo? %s) andou %.2f m e deu %d passos" % [
					l[0], is_instance_valid(c) and c.is_inside_tree(), anda_max, passos])
				break
		print("SONDA SUCATA: %s: caiu? %s" % [l[0], caiu])
		# o drone já deve estar guardado no corpo novo: espera
		var t1 := Time.get_ticks_msec()
		while so.estado != ModoSonda.Drone.GUARDADO and Time.get_ticks_msec() - t1 < 30000:
			await get_tree().physics_frame
	print("SONDA SUCATA OK")
	j.fechar(0)


## `--gruta` (relatório §348, refeito no §349 e no §350): a gruta do cofre. Fotos de fora (a fenda no paredão), a
## sonda andando sozinha do começo da vala até o salão pela linha do meio (o tempo, o quanto ela sai do meio, a folga
## do teto, o escuro e o fps), as telas do jogo na fenda, no corredor, olhando cada corte e no salão, e o estudo do
## cofre lá embaixo: os insetos saem andando dos cortes (no chão, sem cair), nenhum voa? Com `--gruta-sem-luta`, para
## depois do salão.
func _gruta() -> void:
	var m := TerrenoTeste.mundo()
	if m.gruta.is_empty():
		print("SONDA GRUTA: este planeta não tem gruta")
		j.fechar(1)
		return
	_hora(12)
	so.bando._espera = 9999.0
	_sim.limpar()
	var g: Dictionary = m.gruta
	var c2: Vector2 = g["c"]
	var fundo: float = g["fundo"]
	var c := Vector3(c2.x, m.altura(c2.x, c2.y), c2.y)
	var p0 := m.gruta_ponto(0.0)
	var r0 := m.gruta_rumo(0.0)
	var s_boca: float = g["s_boca"]
	var s_fim: float = g["s_fim"]
	var R := Mundo.GRUTA_CAMARA
	var cortes := m.gruta_cortes()
	print("SONDA GRUTA: salão em %s, a %d m da base; corredor coberto de %.0f a %.0f m de %.0f; fundo %.1f; cortes em %s" % [c,
		roundi(c2.length()), s_boca, s_fim, float(g["s_total"]), fundo, cortes.map(func(ct: Dictionary) -> int: return roundi(float(ct["s"])))])
	# (o relevo perto da sonda é o de alta resolução: ela vai antes para a frente da fenda)
	var c_ := so.corpo
	var an := c_.andador
	_por_sonda(Vector3(p0.x, 0, p0.y) - Vector3(r0.x, 0, r0.y) * 4.0, Vector3(p0.x, 0, p0.y) + Vector3(r0.x, 0, r0.y) * 10.0)
	await _segundos(2.0)
	j.hud_jogo.visible = false
	var de_longe := p0 - r0 * 40.0
	var fenda := m.gruta_ponto(Mundo.GRUTA_ANTES)
	await _vista("gruta_fenda_longe", Vector3(de_longe.x, m.altura(de_longe.x, de_longe.y) + 7.0, de_longe.y), Vector3(fenda.x, fundo + 6.0, fenda.y))
	var de_perto := p0 + r0 * 1.0
	var dentro := m.gruta_ponto(s_boca + 2.0)
	await _vista("gruta_fenda_perto", Vector3(de_perto.x, m.altura(de_perto.x, de_perto.y) + 2.2, de_perto.y),
		Vector3(dentro.x, fundo + 2.5, dentro.y))
	j.hud_jogo.visible = true
	# a sonda anda pela linha do meio
	c_.auto = true
	c_.auto_metralha = false
	c_.auto_foguete = false
	var t0 := Time.get_ticks_msec()
	var fora_max := 0.0
	var folga_min := INF
	var fotos := {"fenda": false, "corredor": false}
	var corte_foto := 0
	var quadros := 0
	var t_fps := Time.get_ticks_usec()
	var pior := 999.0
	var s_agora := 0.0
	var escuro_min := 1.0
	var gn: Gruta = j.planeta.gruta_no
	while Time.get_ticks_msec() - t0 < 180000:
		await get_tree().physics_frame
		var p := an.global_position
		var q := Vector2(p.x, p.z)
		var perto := m.gruta_perto(q)
		s_agora = perto.y
		fora_max = maxf(fora_max, perto.x if q.distance_to(c2) > R else 0.0)
		if s_agora > s_boca and s_agora < s_fim:
			var teto := gn.teto_no_corredor(q)
			folga_min = minf(folga_min, teto - (an.casco.global_position.y + 1.9))
			if s_agora > s_boca + 8.0:
				escuro_min = minf(escuro_min, so.dia_noite.gruta)
		var alvo := m.gruta_ponto(s_agora + 7.0) if q.distance_to(c2) > 14.0 else c2
		var fr := -an.global_basis.z
		var quer := Vector3(alvo.x - p.x, 0, alvo.y - p.z).normalized()
		var ang := Vector3(fr.x, 0, fr.z).normalized().signed_angle_to(quer, Vector3.UP)
		c_.auto_comando = Vector2(clampf(-ang * 2.5, -1.0, 1.0), 1.0 if absf(ang) < 0.9 else 0.3)
		j.camera.yaw = lerp_angle(j.camera.yaw, atan2(-quer.x, -quer.z), 0.08)
		j.camera.pitch = -0.12
		quadros += 1
		if quadros >= 30:
			var dt := (Time.get_ticks_usec() - t_fps) / 1e6
			pior = minf(pior, quadros / dt)
			t_fps = Time.get_ticks_usec()
			quadros = 0
		var foto := ""
		if not fotos["fenda"] and s_agora > Mundo.GRUTA_ANTES - 4.0:
			fotos["fenda"] = true
			foto = "gruta_entrando_fenda"
		elif not fotos["corredor"] and s_agora > s_boca + 12.0:
			fotos["corredor"] = true
			foto = "gruta_no_corredor"
		elif corte_foto < cortes.size() and s_agora > float(cortes[corte_foto]["s"]) - 1.0:
			# parada, olhando para dentro do corte
			c_.auto_comando = Vector2.ZERO
			var ct: Dictionary = cortes[corte_foto]
			var ninho := m.gruta_corte_ninho(corte_foto)
			corte_foto += 1
			await _segundos(1.0)
			await _tela_olhando("gruta_corte_%d" % corte_foto, Vector3(ninho.x, fundo + 1.0, ninho.y))
			if corte_foto == 1 and "--gruta-quinas" in OS.get_cmdline_user_args():
				# de lado, a boca do corte (as quinas de pedra e o funil do teto), e de dentro do túnel para fora
				var bd: Vector2 = ct["base"]
				var dd: Vector2 = ct["dir"]
				var rm := m.gruta_rumo(float(ct["s"]))
				var de := bd - dd * 1.5 + rm * 7.0
				await _vista("gruta_corte_de_lado", Vector3(de.x, fundo + 2.6, de.y), Vector3(bd.x + dd.x * 7.5, fundo + 2.5, bd.y + dd.y * 7.5))
				var casca := gn.get_node_or_null("Paredes") as Node3D
				if casca:
					casca.visible = false
					await _vista("gruta_corte_de_lado_sem_casca", Vector3(de.x, fundo + 2.6, de.y), Vector3(bd.x + dd.x * 7.5, fundo + 2.5, bd.y + dd.y * 7.5))
					casca.visible = true
				var no_tunel := bd + dd * (Mundo.GRUTA_LARGO + 6.0)
				await _vista("gruta_corte_de_dentro", Vector3(no_tunel.x, fundo + 2.2, no_tunel.y), Vector3(bd.x, fundo + 3.0, bd.y))
			t_fps = Time.get_ticks_usec()
			quadros = 0
		if foto != "":
			await _tela(foto)
			t_fps = Time.get_ticks_usec()
			quadros = 0
		if q.distance_to(c2) < 9.0:
			break
	c_.auto_comando = Vector2.ZERO
	var chegou := Vector2(an.global_position.x, an.global_position.z).distance_to(c2) < 9.5
	print("SONDA GRUTA: andando: chegou ao salão? %s em %.0f s (s %.0f de %.0f); saiu do meio até %.1f m; folga do teto %.1f m; o escuro no corredor %.2f; pior fps %.0f" % [
		chegou, (Time.get_ticks_msec() - t0) / 1000.0, s_agora, float(g["s_total"]), fora_max, folga_min, escuro_min, pior])
	await _segundos(1.0)
	print("SONDA GRUTA: no salão: escuro %.2f, sol %.2f, ambiente %.3f, holofote aceso? %s" % [so.dia_noite.gruta, j.sol.light_energy,
		so.dia_noite._env.ambient_light_energy, is_instance_valid(so.dia_noite._holofote) and so.dia_noite._holofote.visible])
	await _tela_olhando("gruta_salao_cofre", c)
	var saida := m.gruta_ponto(s_fim)
	await _tela_olhando("gruta_salao_olhando_o_corredor", Vector3(saida.x, fundo + 2.0, saida.y))
	# o chão que o enxame vê nos túneis dos cortes (grade de 2 m) contra o do relevo
	for k in cortes.size():
		var ct: Dictionary = cortes[k]
		var d: Vector2 = ct["dir"]
		var lat := Vector2(-d.y, d.x)
		var linha := ""
		for t in [6.0, 8.0, 10.0, 11.5, 13.0, 14.0, 15.0]:
			var pior_d := 0.0
			for v in [-4.0, -2.0, 0.0, 2.0, 4.0]:
				var q: Vector2 = (ct["base"] as Vector2) + d * t + lat * v
				var dif := float(_sim.altura(q.x, q.y)) - fundo
				if absf(dif) > absf(pior_d):
					pior_d = dif
			linha += "%.1f:%+.1f " % [t, pior_d]
		var ni := m.gruta_corte_ninho(k)
		print("SONDA GRUTA: corte %d, o chão do enxame acima do chão da gruta (m do eixo: o pior de lado a lado): %s; ninho em %s" % [k + 1, linha, ni])
	if "--gruta-sem-luta" in OS.get_cmdline_user_args():
		c_.auto = false
		print("SONDA GRUTA OK")
		j.fechar(0)
		return
	# o estudo do cofre lá no fundo: os insetos saem andando dos cortes e acham o caminho? algum voa ou cai?
	var l := so.lugar_perto()
	print("SONDA GRUTA: perto do cofre? %s" % (not l.is_empty() and String(l.get("familia", "")) == "cofre"))
	if l.is_empty():
		c_.auto = false
		j.fechar(1)
		return
	so._comecar_estudo(l)
	_atirando = true
	c_.auto_metralha = true
	c_.auto_foguete = true
	Engine.time_scale = 2.0
	var t1 := Time.get_ticks_msec()
	var mais_perto := 0
	var voando_max := 0
	var no_ar_max := 0.0
	var nos_cortes := 0
	var foto_luta := false
	while so.estado == ModoSonda.Drone.SAINDO or so.estado == ModoSonda.Drone.ESTUDANDO:
		await get_tree().process_frame
		var perto_c := _perto_do_lugar(c, 25.0)
		mais_perto = maxi(mais_perto, perto_c)
		voando_max = maxi(voando_max, int(_sim.vivos_especie(EnxameNo.ZUMBIDOR)))
		for k in cortes.size():  # quem está no túnel do corte: no chão de verdade?
			var ninho := m.gruta_corte_ninho(k)
			var ids: PackedInt32Array = _sim.perto(Vector3(ninho.x, fundo, ninho.y), 7.0, 60)
			nos_cortes = maxi(nos_cortes, ids.size())
			for i in ids:  # (o chão do túnel é o da gruta: acima dele, subiu na parede ou flutua)
				var pi: Vector3 = _sim.posicao(i)
				no_ar_max = maxf(no_ar_max, pi.y - fundo)
		if not foto_luta and perto_c > 8:
			foto_luta = true
			Engine.time_scale = 1.0
			await _tela_olhando("gruta_luta", Vector3(saida.x, fundo + 1.5, saida.y))
			Engine.time_scale = 2.0
		if Engine.get_physics_frames() % 600 == 0:
			print("SONDA GRUTA: estudo %d de %d s, vivos %d, no salão %d, nos cortes até %d, voando %d, drone %d%%, corpo %d, acorda %.2f, fps %d" % [
				int(so.progresso), int(so.total), int(_sim.vivos()), perto_c, nos_cortes, voando_max, roundi(so.drone.vida), int(c_.vida),
				gn._acorda if gn else -1.0, int(Engine.get_frames_per_second())])
		if Time.get_ticks_msec() - t1 > 150000:
			break
	Engine.time_scale = 1.0
	_atirando = false
	c_.auto = false
	print("SONDA GRUTA: fim do estudo do cofre: estado %d, %d ondas, %d insetos, %d mortos, até %d no salão ao mesmo tempo, até %d nos túneis dos cortes, até %d voando, no túnel até %.2f m fora do chão, corpo %d" % [
		so.estado, so.ondas, so.insetos, so.mortos(), mais_perto, nos_cortes, voando_max, no_ar_max, int(c_.vida)])
	print("SONDA GRUTA OK")
	j.fechar(0)


## `--gruta-save --save` (relatório §348): o save do jogador copiado para o de teste (o dele só é lido) e o jogo montado
## de novo por ele, como o Continuar do menu; na volta, onde a sonda ficou e uns passos para a gruta.
func _gruta_save() -> void:
	var de := ProjectSettings.globalize_path("user://relatorio.save")
	if not FileAccess.file_exists(de):
		print("SONDA GRUTA SAVE: não há save do jogador")
		j.fechar(1)
		return
	DirAccess.copy_absolute(de, ProjectSettings.globalize_path(SAVE_TESTE))
	_gruta_volta = true
	Salvo.continuar = true
	Engine.time_scale = 1.0
	for tipo in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for pl in get_tree().root.find_children("*", tipo, true, false):
			pl.call("stop")
	get_tree().reload_current_scene()


func _gruta_save_volta() -> void:
	_gruta_volta = false
	await _segundos(2.0)
	var m := TerrenoTeste.mundo()
	var an := so.corpo.andador
	var q := Vector2(an.global_position.x, an.global_position.z)
	var l := so.lugar_mais_perto()
	print("SONDA GRUTA SAVE: planeta %s (%s, semente %d), de volta %s; sonda em %s, a %.1f m do começo da vala; gruta %s; lugar mais perto %s (%s) a %d m" % [
		m.nome, m.bioma, m.semente, so.de_volta, an.global_position, q.distance_to(m.gruta_ponto(0.0)) if not m.gruta.is_empty() else -1.0,
		"sim" if not m.gruta.is_empty() else "NÃO", l.get("nome", "?"), l.get("familia", "?"), roundi(so._dist(l["pos"])) if not l.is_empty() else -1])
	await _tela("gruta_save_chegada")
	var c_ := so.corpo
	c_.auto = true
	c_.auto_metralha = false
	c_.auto_foguete = false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		await get_tree().physics_frame
		var p := an.global_position
		var s_ := m.gruta_perto(Vector2(p.x, p.z)).y
		var alvo := m.gruta_ponto(s_ + 7.0)
		var fr := -an.global_basis.z
		var ang := Vector3(fr.x, 0, fr.z).normalized().signed_angle_to(Vector3(alvo.x - p.x, 0, alvo.y - p.z).normalized(), Vector3.UP)
		c_.auto_comando = Vector2(clampf(-ang * 2.5, -1.0, 1.0), 1.0)
	c_.auto_comando = Vector2.ZERO
	c_.auto = false
	var p2 := an.global_position
	print("SONDA GRUTA SAVE: em 8 s andou %.1f m; agora a %.1f m do meio da vala, s %.0f" % [Vector2(p2.x, p2.z).distance_to(q),
		m.gruta_perto(Vector2(p2.x, p2.z)).x, m.gruta_perto(Vector2(p2.x, p2.z)).y])
	await _tela("gruta_save_andou")
	print("SONDA GRUTA SAVE OK")
	j.fechar(0)


## `--descida` (ele, 2026-12-16: "às vezes a sonda desce um morro inclinando o corpo pro lado"): em encostas de uns
## 20°, 33° e 45°, a sonda desce 5 s reto, na diagonal (45°) e de lado (90°) da linha de queda. Mede o quanto o casco
## tomba para o lado (o rolar) e para a frente, o deitar e a rampa.
func _descida() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_metralha = false
	c.auto_foguete = false
	so.bando._espera = 9999.0
	_sim.limpar()
	# (`--descida-antes`: o casco deitando de lado como antes de 2026-12-18; `--rola=12,30,55`: o limite a experimentar)
	if "--descida-antes" in OS.get_cmdline_user_args():
		an.rola_max = 180.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rola="):
			var v := arg.trim_prefix("--rola=").split(",")
			an.rola_max = float(v[0])
			an.rola_de = float(v[1])
			an.rola_ate = float(v[2])
	print("SONDA DESCIDA: o casco tomba de lado até %.0f° (encosta de lado até %.0f°, deita de todo a %.0f°)" % [an.rola_max, an.rola_de, an.rola_ate])
	var grad := func(x: float, z: float) -> Vector2:
		var d := 1.5
		return Vector2((TerrenoTeste.altura_rapida(x + d, z) - TerrenoTeste.altura_rapida(x - d, z)) / (2.0 * d),
			(TerrenoTeste.altura_rapida(x, z + d) - TerrenoTeste.altura_rapida(x, z - d)) / (2.0 * d))
	for alvo_graus: float in [20.0, 33.0, 45.0, 55.0]:
		# um ponto com a encosta perto de `alvo_graus` e que segue assim 6 m morro abaixo
		var achou := Vector3.INF
		var r := 30.0
		while r < 600.0 and not achou.is_finite():
			for k in 48:
				var a := TAU * k / 48.0
				var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
				var g: Vector2 = grad.call(q.x, q.z)
				var ang := rad_to_deg(atan(g.length()))
				if absf(ang - alvo_graus) > 3.0:
					continue
				var baixo := -g.normalized()
				var ok := true
				for m in [2.0, 4.0, 6.0]:
					var g2: Vector2 = grad.call(q.x + baixo.x * m, q.z + baixo.y * m)
					if absf(rad_to_deg(atan(g2.length())) - alvo_graus) > 8.0:
						ok = false
				if ok:
					achou = q
					break
			r += 6.0
		if not achou.is_finite():
			print("SONDA DESCIDA: sem encosta de %d°" % roundi(alvo_graus))
			continue
		var g0: Vector2 = grad.call(achou.x, achou.z)
		var queda := -g0.normalized()
		for desvio: float in [0.0, 45.0, 90.0]:
			var d := queda.rotated(deg_to_rad(desvio))
			var rumo := atan2(-d.x, -d.y)
			var p := achou
			p.y = TerrenoTeste.altura(p.x, p.z)
			an.global_transform = Transform3D(Basis(Vector3.UP, rumo), p)
			an.vel = Vector3.ZERO
			an.cravar()
			c._livre = Vector3.INF
			c.auto_comando = Vector2.ZERO
			j.camera.yaw = rumo  # (a câmera atrás dela, olhando morro abaixo: o tombo de lado fica de frente)
			j.camera.pitch = -0.3
			await _segundos(1.0)
			c.auto_comando = Vector2(0, 1)
			var rolar_max := 0.0
			var rolar_soma := 0.0
			var frente_max := 0.0
			var deita_max := 0.0
			var rampa_max := 0.0
			var muda_max := 0.0
			var antes := 0.0
			var nq := 0
			var erro_max := 0.0  # o pé cravado mais longe da ponta da pata (a pata não alcança)
			var soltos := 0  # quadros com algum pé cravado a mais de 15 cm dela
			var falhou0 := an.alcance_falhou
			var socorros0 := an.socorros
			var p0 := an.global_position
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 5000:
				await get_tree().physics_frame
				var solto := false
				for pa in an.patas:
					if pa.t < 0.0:
						var er := pa.pe.global_position.distance_to(pa.pe_mundo)
						erro_max = maxf(erro_max, er)
						solto = solto or er > 0.15
				soltos += 1 if solto else 0
				var e := an.casco.basis.get_euler()
				var rolar := rad_to_deg(e.z)
				if nq > 0:
					muda_max = maxf(muda_max, absf(rolar - antes) * Engine.physics_ticks_per_second)
				antes = rolar
				rolar_max = maxf(rolar_max, absf(rolar))
				rolar_soma += absf(rolar)
				frente_max = maxf(frente_max, absf(rad_to_deg(e.x)))
				deita_max = maxf(deita_max, an.deita)
				rampa_max = maxf(rampa_max, an.rampa)
				nq += 1
				if nq == 150 and "--descida-foto" in OS.get_cmdline_user_args() and desvio == 45.0 and alvo_graus >= 33.0:
					await _foto_ja("descida_%d_diagonal_%s" % [roundi(alvo_graus), "antes" if an.rola_max > 90.0 else "agora"])
			c.auto_comando = Vector2.ZERO
			print("SONDA DESCIDA: encosta %d°, %s: tomba de lado até %.0f° (média %.0f°, gira até %.0f°/s), de frente até %.0f°; deita até %.2f, rampa até %.0f°; pé longe da pata até %.0f cm (%d%% dos quadros a mais de 15 cm), alcance falhou %d, socorros %d, andou %.1f m" % [
				roundi(alvo_graus), "reto" if desvio == 0.0 else ("na diagonal" if desvio == 45.0 else "de lado"), rolar_max,
				rolar_soma / maxf(nq, 1), muda_max, frente_max, deita_max, rampa_max, erro_max * 100.0, roundi(100.0 * soltos / maxf(nq, 1)),
				an.alcance_falhou - falhou0, an.socorros - socorros0, Vector2(an.global_position.x - p0.x, an.global_position.z - p0.z).length()])
	c.auto = false
	print("SONDA DESCIDA OK")
	j.fechar(0)


## `--pegadas --em=x,z`: o chão em volta de um ponto (o da sonda de um save) e a sonda andando 8 s dali.
func _pegadas_em(em: Vector2) -> void:
	var c := so.corpo
	var an := c.andador
	var peg := c.pegadas
	var m := TerrenoTeste.mundo()
	print("SONDA PEGADAS EM: %s, água %.2f, lagos de gelo %s" % [em, m.agua_nivel, m.lagos_de_gelo])
	for raio in [10.0, 40.0, 150.0, 600.0]:
		var n := 0
		var marca := 0
		var lago := 0
		var soma := 0.0
		for i in 41:
			for k in 41:
				var x: float = em.x + (i - 20) * raio / 20.0
				var z: float = em.y + (k - 20) * raio / 20.0
				var h := TerrenoTeste.altura(x, z)
				var g := m.pegada(x, z)
				n += 1
				soma += g
				if g >= Pegadas.MIN_FUNDO:
					marca += 1
				if m.agua_nivel != -INF and h < m.agua_nivel + 0.1:
					lago += 1
		print("SONDA PEGADAS EM: até %3.0f m: marca em %3.0f%%, fundo médio %.2f, abaixo da água/lago %3.0f%%" % [raio, 100.0 * marca / n, soma / n, 100.0 * lago / n])
	var q := Vector3(em.x, TerrenoTeste.altura(em.x, em.y), em.y)
	an.global_transform = Transform3D(Basis(Vector3.UP, 0.0), q)
	an.vel = Vector3.ZERO
	an.cravar()
	c._livre = Vector3.INF
	print("SONDA PEGADAS EM: chão %.2f m, camadas %s, fundo %.2f" % [q.y, m.camadas(q.x, q.z, q.y, 1.0), m.pegada(q.x, q.z)])
	await _segundos(1.0)
	var t0 := peg.total
	var p0 := c.pisoes
	c.auto_comando = Vector2(0.25, 1)
	await _segundos(8.0)
	c.auto_comando = Vector2.ZERO
	print("SONDA PEGADAS EM: %d pisões, %d marcas" % [c.pisoes - p0, peg.total - t0])
	j.camera.yaw = an.global_rotation.y + PI
	j.camera.pitch = -0.45
	var horas := "0.3"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--horas="):
			horas = arg.split("=")[1]
	for h in horas.split(","):
		await _hora(float(h))
		await _segundos(0.5)
		print("SONDA PEGADAS EM: hora %s, a luz para %s, força %.2f" % [h, peg.sol.global_basis.z, peg.sol.light_energy])
		await _foto_ja("pegadas_em_" + h)
	j.fechar(0)


## `--vapor` (relatório §360): o esforço no morro. A sonda sobe 6 s uma encosta de uns 38° e anda 4 s no plano:
## no morro, cada pé que crava solta o vapor do joelho (e o chão espirra onde marca); no plano, nada. Fotos de trás e
## de lado, logo depois de um pé cravar.
func _vapor() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_metralha = false
	c.auto_foguete = false
	so.bando._espera = 9999.0
	_sim.limpar()
	await _hora(0.3)
	so.dia_noite.velocidade = 0.001
	var erros: Array[String] = []
	var pist := an.pistao_joelho("FE")
	print("SONDA VAPOR: o vapor sai de %s" % (pist.name if pist else "nada"))
	if pist == null or not String(pist.name).begins_with("Pistao_"):
		erros.append("sem o pistão do joelho no modelo")
	var grad := func(x: float, z: float) -> Vector2:
		var d := 1.5
		return Vector2((TerrenoTeste.altura_rapida(x + d, z) - TerrenoTeste.altura_rapida(x - d, z)) / (2.0 * d),
			(TerrenoTeste.altura_rapida(x, z + d) - TerrenoTeste.altura_rapida(x, z - d)) / (2.0 * d))
	# uma encosta de uns 38° que segue assim 8 m morro acima
	var achou := Vector3.INF
	var r := 30.0
	while r < 600.0 and not achou.is_finite():
		for k in 48:
			var a := TAU * k / 48.0
			var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
			var g: Vector2 = grad.call(q.x, q.z)
			if absf(rad_to_deg(atan(g.length())) - 38.0) > 4.0:
				continue
			var cima := g.normalized()
			var ok := true
			for m in [3.0, 6.0, 9.0]:
				var g2: Vector2 = grad.call(q.x + cima.x * m, q.z + cima.y * m)
				ok = ok and absf(rad_to_deg(atan(g2.length())) - 38.0) < 9.0
			if ok:
				achou = q
				break
		r += 6.0
	if not achou.is_finite():
		print("SONDA VAPOR: sem encosta de 38°")
		j.fechar(1)
		return
	var cima0: Vector2 = (grad.call(achou.x, achou.z) as Vector2).normalized()
	var rumo := atan2(-cima0.x, -cima0.y)
	achou.y = TerrenoTeste.altura(achou.x, achou.z)
	an.global_transform = Transform3D(Basis(Vector3.UP, rumo), achou)
	an.vel = Vector3.ZERO
	an.cravar()
	c._livre = Vector3.INF
	j.camera.yaw = rumo
	j.camera.pitch = -0.2
	await _segundos(1.0)
	var v0 := c.vapores
	var e0 := int(EfeitosTiro.contagem.get("espirro", 0))
	c.auto_comando = Vector2(0, 1)
	var fotos := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		var antes := c.vapores
		await get_tree().physics_frame
		if c.vapores > antes and Time.get_ticks_msec() - t0 > 2000 and fotos < 2:
			await _segundos(0.15)
			if fotos == 0:
				await _foto_ja("vapor_de_tras")
			else:
				var lado := an.global_basis.x * 4.2 + Vector3.UP * 1.4 - an.global_basis.z * 1.0
				await _vista_ja("vapor_de_lado", an.global_position + lado, an.global_position + Vector3.UP * 0.9)
			fotos += 1
			await _segundos(0.6)
	c.auto_comando = Vector2.ZERO
	var no_morro := c.vapores - v0
	var espirros := int(EfeitosTiro.contagem.get("espirro", 0)) - e0
	print("SONDA VAPOR: no morro (rampa %.0f°): %d sopros de vapor e %d espirros em 6 s" % [an.rampa, no_morro, espirros])
	if no_morro < 6:
		erros.append("poucos sopros no morro (%d)" % no_morro)
	# no plano: nada
	var plano := Vector3.INF
	for tenta in 2000:
		var q := Vector3(randf_range(-300.0, 300.0), 0.0, randf_range(-300.0, 300.0))
		var ok := true
		for k in [0.0, 5.0, 10.0, 15.0]:
			var g: Vector2 = grad.call(q.x, q.z + k)
			ok = ok and rad_to_deg(atan(g.length())) < 8.0
		if ok and q.length() > 40.0:
			plano = q
			break
	if plano.is_finite():
		plano.y = TerrenoTeste.altura(plano.x, plano.z)
		an.global_transform = Transform3D(Basis(Vector3.UP, PI), plano)
		an.vel = Vector3.ZERO
		an.cravar()
		c._livre = Vector3.INF
		await _segundos(1.0)
		var v1 := c.vapores
		c.auto_comando = Vector2(0, 1)
		await _segundos(4.0)
		c.auto_comando = Vector2.ZERO
		print("SONDA VAPOR: no plano: %d sopros em 4 s" % (c.vapores - v1))
		if c.vapores - v1 > 0:
			erros.append("vapor no plano")
	for e in erros:
		print("SONDA VAPOR: ERRO: " + e)
	print("SONDA VAPOR " + ("OK" if erros.is_empty() else "ERRADO"))
	j.fechar(0 if erros.is_empty() else 1)


## `--pegadas` (relatório §359): as marcas dos pés. Num chão plano de cada tipo (fundo: areia, neve, lama; raso:
## cascalho, terra rachada, folhas; rocha), a sonda anda 7 s e vira para olhar o caminho, com uma foto. Confere que o
## fundo marca, o raso marca mais fraco, a rocha não marca, e o quadro sem vsync com as marcas na tela.
func _pegadas() -> void:
	var c := so.corpo
	var an := c.andador
	var peg := c.pegadas
	c.auto = true
	c.auto_metralha = false
	c.auto_foguete = false
	so.bando._espera = 9999.0
	_sim.limpar()
	var m := TerrenoTeste.mundo()
	var erros: Array[String] = []
	await _hora(0.3)  # (de manhã: o sol de lado, a sombra dentro da marca)
	so.dia_noite.velocidade = 0.001
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--em="):
			await _pegadas_em(Vector2(float(arg.split("=")[1].split(",")[0]), float(arg.split("=")[1].split(",")[1])))
			return
	var plano := func(q: Vector3) -> bool:
		var d := 2.0
		var gx := (TerrenoTeste.altura_rapida(q.x + d, q.z) - TerrenoTeste.altura_rapida(q.x - d, q.z)) / (2.0 * d)
		var gz := (TerrenoTeste.altura_rapida(q.x, q.z + d) - TerrenoTeste.altura_rapida(q.x, q.z - d)) / (2.0 * d)
		return rad_to_deg(atan(Vector2(gx, gz).length())) < 9.0
	# (na floresta o chão mais fundo é a terra de 0,65; as folhas, 0,5)
	var fundo_de := 0.55 if m.bioma == "floresta" else 0.75
	for tipo: Array in [["fundo", fundo_de, 1.01], ["raso", 0.14, 0.45], ["rocha", -1.0, 0.05]]:
		# um ponto plano com o chão do tipo e mais 10 m dele para a frente, de 40 a 500 m da base
		var achou := Vector3.INF
		var rumo := 0.0
		for tenta in 4000:
			var r := 40.0 + 460.0 * sqrt(randf())
			var a := randf() * TAU
			var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
			var f := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			var ok := m.agua(q.x, q.z) == -INF
			for k in [0.0, 4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 28.0]:
				var p: Vector3 = q + f * float(k)
				var g := m.pegada(p.x, p.z)
				if not ok or g < float(tipo[1]) or g >= float(tipo[2]) or (tipo[0] != "rocha" and not plano.call(p)):
					ok = false
					break
			if ok and m.gruta_perto(Vector2(q.x, q.z)).x >= 30.0:
				achou = q
				rumo = atan2(-f.x, -f.z)
				break
		if not achou.is_finite():
			print("SONDA PEGADAS: sem chão %s plano neste planeta" % tipo[0])
			continue
		achou.y = TerrenoTeste.altura(achou.x, achou.z)
		an.global_transform = Transform3D(Basis(Vector3.UP, rumo), achou)
		an.vel = Vector3.ZERO
		an.cravar()
		c._livre = Vector3.INF
		c.auto_comando = Vector2.ZERO
		await _segundos(1.0)
		var n0 := peg.total
		var f0 := peg.fundo_soma
		var pisoes0 := c.pisoes
		c.auto_comando = Vector2(0, 1)
		await _segundos(7.0)
		c.auto_comando = Vector2.ZERO
		await _segundos(1.0)
		var n := peg.total - n0
		var pisoes_aqui := c.pisoes - pisoes0
		var medio := (peg.fundo_soma - f0) / maxf(1.0, n)
		print("SONDA PEGADAS: chão %s (%.0f, %.0f): %d marcas de %d pisões em 7 s andando, o fundo médio %.2f" % [
			tipo[0], achou.x, achou.z, n, pisoes_aqui, medio])
		if tipo[0] == "rocha":
			# (a rocha achada é encosta: a sonda escorrega um pouco do rumo e uns pés caem no chão de fora)
			if n > pisoes_aqui * 0.15:
				erros.append("a rocha marcou %d de %d pisões" % [n, pisoes_aqui])
		elif n < 20:
			erros.append("o chão %s marcou só %d vezes" % [tipo[0], n])
		elif tipo[0] == "fundo" and medio < fundo_de - 0.05:
			erros.append("o chão fundo marcou raso (%.2f)" % medio)
		# o caminho: atrás da sonda, olhando para onde ela veio; e de perto, de cima, no meio dele
		var fim := an.global_position
		_olhar_para(achou)
		j.camera.pitch = -0.42
		await _segundos(1.2)
		await _foto_ja("pegadas_" + str(tipo[0]))
		var meio := peg.ultima if peg.ultima.is_finite() and tipo[0] != "rocha" else achou.lerp(fim, 0.55)
		var lado := (fim - achou).normalized().cross(Vector3.UP) * 2.2
		meio.y = TerrenoTeste.altura(meio.x, meio.z)
		await _vista_ja("pegadas_%s_perto" % tipo[0], meio + lado + Vector3.UP * 2.6 - (fim - achou).normalized() * 2.5, meio)
	var ms := await _quadro_sem_vsync(3.0)
	print("SONDA PEGADAS: o quadro sem vsync com %d marcas: %.2f ms" % [mini(peg.total, Pegadas.MAX), ms])
	for e in erros:
		print("SONDA PEGADAS: ERRO: " + e)
	print("SONDA PEGADAS " + ("OK" if erros.is_empty() else "ERRADO"))
	j.fechar(0 if erros.is_empty() else 1)


## `--botao-menu` (relatório §346): o círculo que fecha um menu não acende o lança-chamas. Com o círculo do controle de
## verdade (eventos do joystick): fora do menu, ele queima; fechando a oficina com ele e seguindo segurado, não queima
## até soltar e apertar de novo; o mesmo saindo da pausa. Na pausa, o R2 segurado também não atira ao voltar, e o ✕
## segurado não corre ao empurrar o analógico depois da pausa; segurado antes de empurrar, fora de menu, corre.
func _botao_menu() -> void:
	var c := so.corpo
	var ar := so.armas
	ar.instalar("lanca_chamas")
	_sim.limpar()
	so.bando._espera = 9999.0
	await _segundos(1.0)
	var erros: Array[String] = []
	var botao := func(b: JoyButton, aperta: bool) -> void:
		var ev := InputEventJoypadButton.new()
		ev.device = 0
		ev.button_index = b
		ev.pressed = aperta
		Input.parse_input_event(ev)
	var quadros := func(n: int) -> void:
		for k in n:
			await get_tree().physics_frame
	var queima := func() -> bool:  # 10 quadros com o botão como está: queimou em algum?
		var q := false
		for k in 10:
			await get_tree().physics_frame
			q = q or ar.queimando
		return q
	# fora do menu, o círculo queima
	botao.call(JOY_BUTTON_B, true)
	var fora: bool = await queima.call()
	botao.call(JOY_BUTTON_B, false)
	await quadros.call(5)
	# a oficina fechada com o círculo, que segue segurado
	so.abrir_menu()
	await _segundos(0.5)
	botao.call(JOY_BUTTON_B, true)
	await quadros.call(2)
	var fechou := not so.menu
	var oficina: bool = await queima.call()
	botao.call(JOY_BUTTON_B, false)
	await quadros.call(3)
	botao.call(JOY_BUTTON_B, true)
	var de_novo: bool = await queima.call()
	botao.call(JOY_BUTTON_B, false)
	await quadros.call(5)
	print("SONDA BOTAO: o círculo fora do menu queima? %s; fechou a oficina? %s; queimou ao fechar? %s; solto e apertado de novo queima? %s" % [
		fora, fechou, oficina, de_novo])
	if not fora or not fechou or oficina or not de_novo:
		erros.append("o círculo da oficina")
	# a pausa: o círculo, o R2 e o ✕ apertados lá dentro
	if not so.compradas.has("corrida"):
		so.compradas.append("corrida")
		so._aplicar("corrida")
	var analogico := func(y: float) -> void:
		var ev := InputEventJoypadMotion.new()
		ev.device = 0
		ev.axis = JOY_AXIS_LEFT_Y
		ev.axis_value = y
		Input.parse_input_event(ev)
	var gatilho := func(v: float) -> void:
		var ev := InputEventJoypadMotion.new()
		ev.device = 0
		ev.axis = JOY_AXIS_TRIGGER_RIGHT
		ev.axis_value = v
		Input.parse_input_event(ev)
	get_tree().paused = true
	await _segundos(0.4)
	botao.call(JOY_BUTTON_B, true)
	botao.call(JOY_BUTTON_A, true)
	gatilho.call(1.0)
	await _segundos(0.4)
	get_tree().paused = false
	var pausa := false
	var gira := 0.0
	for k in 15:
		await get_tree().physics_frame
		pausa = pausa or ar.queimando
		gira = maxf(gira, c._gira)
	analogico.call(-1.0)
	var pot_pausa := 0.0
	for k in 60:
		await get_tree().physics_frame
		pot_pausa = maxf(pot_pausa, c.andador.potencia)
	analogico.call(0.0)
	botao.call(JOY_BUTTON_B, false)
	botao.call(JOY_BUTTON_A, false)
	gatilho.call(0.0)
	await _segundos(1.5)
	print("SONDA BOTAO: depois da pausa, segurados: queimou? %s; os canos giraram até %.2f; correu até %.2f" % [pausa, gira, pot_pausa])
	if pausa or gira > 0.0 or pot_pausa > 0.05:
		erros.append("a pausa")
	# fora de menu: o ✕ segurado antes de empurrar o analógico corre; o R2 atira
	botao.call(JOY_BUTTON_A, true)
	await quadros.call(5)
	analogico.call(-1.0)
	var mx := 0.0
	for k in 60:
		await get_tree().physics_frame
		mx = maxf(mx, c.andador.potencia)
	analogico.call(0.0)
	botao.call(JOY_BUTTON_A, false)
	gatilho.call(1.0)
	await quadros.call(10)
	var gira_fora := c._gira
	gatilho.call(0.0)
	await quadros.call(5)
	print("SONDA BOTAO: fora de menu: o ✕ segurado antes de andar correu até %.2f; o R2 girou os canos até %.2f" % [mx, gira_fora])
	if mx < 0.05 or gira_fora <= 0.0:
		erros.append("fora de menu, o ✕ ou o R2 não valeram")
	for e in erros:
		print("SONDA BOTAO: ERRO: %s" % e)
	print("SONDA BOTAO %s" % ("OK" if erros.is_empty() else "ERRADO"))
	j.fechar(0 if erros.is_empty() else 1)


## `--travessia` (relatório §345 e §345.2): a música de travessia. As seis carregam. O motor e a torre tocam no
## barramento do corpo, que manda para os efeitos. A conta da calma corre andando e parada; com 1 min, a música entra
## devagar e o corpo baixa até 4 dB; com a barra da música a zero, o corpo não baixa; a horda a tira em `SAI` s, zera a
## conta e o corpo volta; ela não volta na horda; na calma de novo, a cortada entra outra vez; perto do fim, acaba
## sozinha, e a próxima espera mais 1 min de calma.
func _travessia() -> void:
	var c := so.corpo
	var an := c.andador
	var mt := so.travessia
	c.auto = true
	c.auto_metralha = false
	c.auto_foguete = false
	c.auto_comando = Vector2.ZERO
	so.bando._espera = 9999.0
	_sim.limpar()
	var erros: Array[String] = []
	var barra0: float = Preferencias.valor("musica")
	Preferencias.mudar("musica", 1.0)  # (sem gravar: os ajustes dele ficam como estão)
	var bus_sonda := func() -> float:
		return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Preferencias.SONDA))
	# as seis
	var faltam: Array[String] = []
	for nome: String in MusicaTravessia.MUSICAS:
		var laco := MusicaTravessia.LACOS.has(nome)
		var st: AudioStream = Som.laco_stream(nome) if laco else load(MusicaTravessia.PASTA % nome) as AudioStream
		if st == null or st.get_length() * (int(MusicaTravessia.LACOS[nome]) if laco else 1) < 100.0:
			faltam.append(nome)
	if not faltam.is_empty():
		erros.append("sem carregar: %s" % ", ".join(faltam))
	await _segundos(0.5)
	var envio := AudioServer.get_bus_send(AudioServer.get_bus_index(Preferencias.SONDA))
	print("SONDA TRAVESSIA: o motor em %s, a torre em %s; o barramento %s manda para %s" % [c._motor.bus, c._servo.bus,
		Preferencias.SONDA, envio])
	if c._motor.bus != Preferencias.SONDA or c._servo.bus != Preferencias.SONDA or envio != &"Efeitos":
		erros.append("o motor e a torre fora do barramento do corpo")
	# andando, a conta corre; parada também
	mt.calma_t = 0.0
	c.auto_comando = Vector2(0, 1)
	await _segundos(6.0)
	c.auto_comando = Vector2.ZERO
	var andou := mt.calma_t
	await _segundos(4.0)
	print("SONDA TRAVESSIA: 6 s andando: %.1f s contados; mais 4 s parada: %.1f s" % [andou, mt.calma_t])
	if andou < 5.0 or mt.calma_t - andou < 3.5 or mt.tocando != "":
		erros.append("a conta da calma não correu (%.1f s andando, %.1f s ao todo)" % [andou, mt.calma_t])
	# com 1 min, entra devagar e o corpo baixa (uma das seis: a calma de antes, um laço, tem a prova dela no fim)
	mt._saco.assign(MusicaTravessia.MUSICAS.keys().filter(func(n: String) -> bool: return not MusicaTravessia.LACOS.has(n)))
	mt._saco.shuffle()
	mt.calma_t = MusicaTravessia.SOSSEGO - 0.5
	await _segundos(1.5)
	var db1 := mt._p.volume_db
	var abafo1: float = bus_sonda.call()
	print("SONDA TRAVESSIA: com 1 min de calma: %s; %.1f dB com 1 s, o corpo a %.1f dB" % [mt.tocando, db1, abafo1])
	if mt.tocando == "" or not mt._p.playing:
		erros.append("não entrou com 1 min de calma")
	await _segundos(MusicaTravessia.ENTRA)
	var alvo := MusicaTravessia.DB + float(MusicaTravessia.MUSICAS.get(mt.tocando, 0.0))
	var abafo2: float = bus_sonda.call()
	print("SONDA TRAVESSIA: inteira: %.1f dB (alvo %.1f), o corpo a %.1f dB; barra da música %s" % [mt._p.volume_db, alvo,
		abafo2, mt._p.bus])
	if db1 > alvo - 6.0 or absf(mt._p.volume_db - alvo) > 0.5:
		erros.append("não entrou devagar até o alvo")
	if abafo1 > -0.1 or abafo1 < -2.5 or absf(abafo2 + MusicaTravessia.ABAFO_DB) > 0.1:
		erros.append("o corpo não baixou junto (%.1f e %.1f dB)" % [abafo1, abafo2])
	# a barra da música a zero: o corpo não baixa; pela metade, baixa a metade
	Preferencias.mudar("musica", 0.0)
	await _segundos(0.3)
	var zero: float = bus_sonda.call()
	Preferencias.mudar("musica", 0.5)
	await _segundos(0.3)
	var meia: float = bus_sonda.call()
	Preferencias.mudar("musica", 1.0)
	await _segundos(0.3)
	print("SONDA TRAVESSIA: a barra da música a 0: o corpo a %.1f dB; a 0,5: %.1f dB" % [zero, meia])
	if absf(zero) > 0.01 or absf(meia + MusicaTravessia.ABAFO_DB * 0.5) > 0.1:
		erros.append("o corpo não seguiu a barra da música")
	# a horda tira, zera a conta e o corpo volta; não volta na horda
	var primeira := mt.tocando
	j.partida.fase = Partida.Fase.HORDA
	await _segundos(MusicaTravessia.SAI + 0.6)
	print("SONDA TRAVESSIA: a horda: tocando '%s', cortadas %d, conta %.1f s, o corpo a %.1f dB" % [mt.tocando, mt.cortadas,
		mt.calma_t, bus_sonda.call()])
	if mt.tocando != "" or mt.cortadas != 1 or mt.calma_t > 0.0 or absf(bus_sonda.call()) > 0.01:
		erros.append("a horda não tirou a música")
	mt.calma_t = MusicaTravessia.SOSSEGO + 1.0
	await _segundos(1.0)
	if mt.tocando != "":
		erros.append("entrou na horda")
	j.partida.fase = Partida.Fase.CALMA
	# na calma de novo, a cortada volta primeiro
	mt.calma_t = MusicaTravessia.SOSSEGO - 0.5
	await _segundos(1.5)
	print("SONDA TRAVESSIA: na calma de novo: %s (a cortada era %s)" % [mt.tocando, primeira])
	if mt.tocando != primeira:
		erros.append("a cortada não voltou primeiro")
	# perto do fim, acaba sozinha; a próxima espera 1 min de calma
	mt._p.seek(mt._p.stream.get_length() - 1.5)
	await _segundos(3.0)
	await _segundos(1.0)
	print("SONDA TRAVESSIA: acabou: tocando '%s', conta %.1f s, o corpo a %.1f dB; tocadas: %s" % [mt.tocando, mt.calma_t,
		bus_sonda.call(), ", ".join(mt.tocadas)])
	if mt.tocando != "" or mt.cortadas != 1 or mt.calma_t > 3.0 or absf(bus_sonda.call()) > 0.01:
		erros.append("não acabou sozinha ou a próxima não esperou")
	# a calma de antes (§354): o laço dá as voltas dele e sai devagar, sem contar como cortada
	mt._saco.assign(["musica_calma"])
	mt.calma_t = MusicaTravessia.SOSSEGO - 0.5
	await _segundos(1.5 + MusicaTravessia.ENTRA)
	var laco_db := mt._p.volume_db
	var voltas := int(MusicaTravessia.LACOS["musica_calma"])
	for v in voltas - 1:
		mt._p.seek(mt._p.stream.get_length() - 1.0)
		await _segundos(2.0)
	var deu := mt._voltas
	var ainda := mt.tocando
	mt._p.seek(mt._p.stream.get_length() - MusicaTravessia.FIM - 1.0)
	await _segundos(2.5)
	var acabando := mt._acabando
	var no_meio := mt._nivel
	await _segundos(MusicaTravessia.FIM)
	print("SONDA TRAVESSIA: a calma de antes: %.1f dB inteira, %d voltas (%s); no fim, saindo? %s, a %.2f; depois: '%s', cortadas %d"
		% [laco_db, deu, ainda, acabando, no_meio, mt.tocando, mt.cortadas])
	if ainda != "musica_calma" or deu != voltas - 1 or not acabando or no_meio >= 1.0 or no_meio <= 0.0 \
			or mt.tocando != "" or mt.cortadas != 1:
		erros.append("a calma de antes não deu as voltas e saiu devagar")
	Preferencias.mudar("musica", barra0)
	c.auto = false
	for e in erros:
		print("SONDA TRAVESSIA: ERRO: %s" % e)
	print("SONDA TRAVESSIA %s" % ("OK" if erros.is_empty() else "ERRADO"))
	j.fechar(0 if erros.is_empty() else 1)


## Quantas vezes os sons que começam com `ini` e têm `meio` no nome foram pedidos (`Som.contagem`).
func _contagem_fim(ini: String, meio: String) -> int:
	var n := 0
	for k: String in Som.contagem:
		if k.begins_with(ini) and (meio == "" or meio in k):
			n += int(Som.contagem[k])
	return n


## `--teste-cenarios` (relatório §342): os cenários de teste dele pelo direcional, como ele aperta (precisa do
## `--cenarios`). Com o medidor aberto: a esquerda leva ao morro mais íngreme; ela desce 3 s, a jaula fecha em cima, e
## frente e ré a fazem pular; a jaula sai. A direita leva ao alto de uma pedra de encosta: ela desce por cima sem
## prender. Embaixo, o muro: 4 s empurrando, sem pulo, e a ré anda; o muro sai. Com o medidor fechado, o direcional
## volta a dar as ordens (a jaula não aparece). Com janela, fotografa a jaula e o muro.
func _teste_cenarios() -> void:
	var c := so.corpo
	var an := c.andador
	if so.cenarios == null:
		print("SONDA CENARIOS ERRO: os cenários não ligaram (falta o --cenarios)")
		j.fechar(1)
		return
	_sim.limpar()
	so.bando._espera = 9999.0
	HudTeste.canto = true
	var certo := true
	await _aperta("sonda_pulso")
	var morro: Vector3 = so.cenarios._morro[0]
	var perto := Vector2(an.global_position.x - morro.x, an.global_position.z - morro.z).length()
	print("SONDA CENARIOS: esquerda: no morro de %.0f°, a %.1f m do ponto mais íngreme" % [float(so.cenarios._morro[2]), perto])
	certo = certo and perto < 3.0
	c.auto = true
	c.auto_comando = Vector2(0, 1)
	await _segundos(3.0)
	c.auto_comando = Vector2.ZERO
	await _segundos(0.6)
	await _aperta("sonda_apoio")
	var tem_jaula: bool = so.cenarios.jaula != null
	await _segundos(0.3)
	var s0: int = c.soltas
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < 8000 and c.soltas == s0:
		c.auto_comando = Vector2(0, 1) if k % 2 == 0 else Vector2(0, -1)
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 1500 and c.soltas == s0:
			await get_tree().physics_frame
		k += 1
	c.auto_comando = Vector2.ZERO
	while an.saltando():
		await get_tree().physics_frame
	await _segundos(0.8)
	print("SONDA CENARIOS: cima: jaula %s; frente e ré: %d pulo(s) em %.1f s" % [tem_jaula, c.soltas - s0, (Time.get_ticks_msec() - t0) / 1000.0])
	certo = certo and tem_jaula and c.soltas == s0 + 1
	await _tela("cenarios_jaula")
	await _aperta("sonda_apoio")
	await get_tree().process_frame
	print("SONDA CENARIOS: cima de novo: a jaula saiu %s" % (so.cenarios.jaula == null))
	certo = certo and so.cenarios.jaula == null
	await _aperta("sonda_aranha")
	await _segundos(0.6)
	var p0 := an.global_position
	var e0: int = c.esbarroes
	c.auto_comando = Vector2(0, 1)
	await _segundos(7.0)
	c.auto_comando = Vector2.ZERO
	var andou := Vector2(an.global_position.x - p0.x, an.global_position.z - p0.z).length()
	print("SONDA CENARIOS: direita: desceu por cima da pedra %.1f m em 7 s, %d esbarrões" % [andou, c.esbarroes - e0])
	certo = certo and andou > 3.0
	await _aperta("sonda_mina")
	var tem_muro: bool = so.cenarios.muro != null
	s0 = c.soltas
	c.auto_comando = Vector2(0, 1)
	await _segundos(4.0)
	c.auto_comando = Vector2.ZERO
	await _tela("cenarios_muro")
	var p1 := an.global_position
	c.auto_comando = Vector2(0, -1)
	await _segundos(1.5)
	c.auto_comando = Vector2.ZERO
	var re := p1.distance_to(an.global_position)
	print("SONDA CENARIOS: baixo: muro %s; empurrando 4 s, %d pulos; a ré andou %.1f m" % [tem_muro, c.soltas - s0, re])
	certo = certo and tem_muro and c.soltas == s0 and re > 0.8
	await _aperta("sonda_mina")
	await get_tree().process_frame
	certo = certo and so.cenarios.muro == null
	HudTeste.canto = false
	await _aperta("sonda_apoio")
	print("SONDA CENARIOS: medidor fechado, cima: sem jaula %s" % (so.cenarios.jaula == null))
	certo = certo and so.cenarios.jaula == null
	c.auto = false
	print("SONDA CENARIOS %s" % ("OK" if certo else "ERRO"))
	j.fechar(0 if certo else 1)


## Aperta e solta a ação `acao`, como o controle.
func _aperta(acao: String) -> void:
	var ev := InputEventAction.new()
	ev.action = acao
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().physics_frame
	var solta := InputEventAction.new()
	solta.action = acao
	solta.pressed = false
	Input.parse_input_event(solta)
	await get_tree().process_frame
	await get_tree().process_frame


## `--soltura` (relatório §341): o pulo que solta a sonda presa. Três casos, sem insetos:
## - no plano: anda 5 s (o rastro), uma jaula invisível fecha em volta dela, e ela tenta a frente e a ré. Tem de pular
##   de volta uma vez, para fora da jaula, cravada e sem encostar em nada;
## - no morro mais íngreme do planeta (de 75° para cima): desce 3 s, a jaula fecha, frente e ré. Tem de pular de
##   volta morro acima, cravada; sem a jaula, tem de andar de novo;
## - de frente para um muro: empurra 5 s, depois em diagonal para os dois lados e gira para os dois lados. Não pode
##   pular; e a ré tem de andar.
## Com janela, fotografa o pouso no morro.
func _soltura() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	so.bando._espera = 9999.0
	var certo := true
	# o plano: o primeiro lugar quase reto numa volta a 40 m da base
	var plano := Vector3.INF
	for k in 48:
		var a := k * TAU / 48.0
		var q := Vector3(cos(a), 0.0, sin(a)) * (Mundo.BASE_RAIO + 40.0)
		var h := TerrenoTeste.altura(q.x, q.z)
		var reto := true
		for dx in [-8.0, 0.0, 8.0]:
			for dz in [-8.0, 0.0, 8.0]:
				if absf(TerrenoTeste.altura(q.x + dx, q.z + dz) - h) > 0.4:
					reto = false
		if reto:
			plano = q
			break
	if not plano.is_finite():
		print("SONDA SOLTURA: nenhum lugar reto a 40 m da base")
		j.fechar(1)
		return
	# 1) no plano
	var fora := Vector3(plano.x, 0.0, plano.z).normalized()
	var de := plano - fora * 7.0
	_por_sonda(de, plano)
	await _segundos(0.6)
	c.auto_comando = Vector2(0, 1)
	await _segundos(2.2)
	c.auto_comando = Vector2.ZERO
	await _segundos(0.8)
	var r := await _soltura_jaula("plano")
	certo = certo and bool(r["ok"])
	# 2) no morro mais íngreme
	var ingreme: Array = []
	var x := -1100.0
	while x <= 1100.0:
		var z := -1100.0
		while z <= 1100.0:
			var rr := Vector2(x, z).length()
			if rr > Mundo.BASE_RAIO + 10.0 and rr < TerrenoTeste.mundo().limite(x, z) - 40.0:
				var hx := (TerrenoTeste.altura(x + 1.5, z) - TerrenoTeste.altura(x - 1.5, z)) / 3.0
				var hz := (TerrenoTeste.altura(x, z + 1.5) - TerrenoTeste.altura(x, z - 1.5)) / 3.0
				var g := Vector2(hx, hz).length()
				if ingreme.is_empty() or g > float(ingreme[0]):
					ingreme = [g, x, z, Vector3(hx, 0.0, hz) / maxf(g, 0.001)]
			z += 3.0
		x += 3.0
	var graus := rad_to_deg(atan(float(ingreme[0])))
	var meio := Vector3(float(ingreme[1]), 0.0, float(ingreme[2]))
	var sobe: Vector3 = ingreme[3]
	print("SONDA SOLTURA: o morro mais íngreme: %.0f° em (%.0f, %.0f)" % [graus, meio.x, meio.z])
	_por_sonda(meio + sobe * 1.5, meio - sobe * 10.0)
	_sim.limpar()
	await _segundos(1.0)
	var y0 := an.global_position.y
	c.auto_comando = Vector2(0, 1)
	await _segundos(3.0)
	c.auto_comando = Vector2.ZERO
	await _segundos(0.8)
	print("SONDA SOLTURA: no morro, desceu %.1f m em 3 s" % (y0 - an.global_position.y))
	r = await _soltura_jaula("morro", true)
	# a comparação: cravada ali de novo, sem pulo, os quadros com um pé no ar em 2 s
	an.cravar()
	var quadros := 0
	var com_pe := 0
	var t_cr := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_cr < 2000:
		await get_tree().physics_frame
		quadros += 1
		for pt in an.patas:
			if pt.t >= 0.0:
				com_pe += 1
				break
	print("SONDA SOLTURA: no morro, cravada ali sem pulo: um pé no ar em %d de %d quadros" % [com_pe, quadros])
	var subiu: float = r.get("subiu", 0.0)
	if bool(r["ok"]) and subiu < 0.3:
		print("SONDA SOLTURA ERRO: no morro, o pulo não foi de volta para cima (%.2f m)" % subiu)
		r["ok"] = false
	if bool(r["ok"]):
		# sem a jaula, ela anda de novo: gira um pouco e desce de lado
		var p0 := an.global_position
		c.auto_comando = Vector2(-1, 0)
		await _segundos(1.0)
		c.auto_comando = Vector2(0, 1)
		await _segundos(3.0)
		c.auto_comando = Vector2.ZERO
		var andou := p0.distance_to(an.global_position)
		print("SONDA SOLTURA: no morro, depois do pulo, andou %.1f m" % andou)
		if andou < 1.0:
			print("SONDA SOLTURA ERRO: depois do pulo no morro ela não anda")
			r["ok"] = false
	certo = certo and bool(r["ok"])
	# 3) de frente para um muro: nunca pula
	_por_sonda(de, plano)
	await _segundos(0.6)
	var muro := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(6.0, 4.0, 0.3)
	forma.shape = caixa
	muro.add_child(forma)
	j.add_child(muro)
	var frente := -an.global_basis.z
	muro.global_transform = Transform3D(an.global_basis, an.global_position + frente * 2.4 + Vector3(0, 1.5, 0))
	await get_tree().physics_frame
	var s0: int = c.soltas
	var e0: int = c.esbarroes
	for t in [[Vector2(0, 1), 5.0], [Vector2(-0.5, 1), 2.0], [Vector2(0.5, 1), 2.0], [Vector2(-1, 0), 1.5], [Vector2(1, 0), 1.5], [Vector2(0, 1), 2.0]]:
		c.auto_comando = t[0]
		await _segundos(t[1])
	c.auto_comando = Vector2.ZERO
	var p1 := an.global_position
	c.auto_comando = Vector2(0, -1)
	await _segundos(2.0)
	c.auto_comando = Vector2.ZERO
	var re := p1.distance_to(an.global_position)
	muro.queue_free()
	print("SONDA SOLTURA: muro: %d esbarrões empurrando 14 s, %d pulos; a ré andou %.1f m" % [c.esbarroes - e0, c.soltas - s0, re])
	if c.soltas != s0 or re < 1.0 or c.esbarroes == e0:
		print("SONDA SOLTURA ERRO: de frente para o muro, ela pulou ou não esbarrou ou a ré não andou")
		certo = false
	c.auto = false
	print("SONDA SOLTURA %s" % ("OK" if certo else "ERRO"))
	j.fechar(0 if certo else 1)


## Fecha uma jaula invisível em volta da sonda (quatro paredes no giro dela, o chão e a tampa), tenta a frente e
## a ré (1,5 s cada, até 6 s) e vê se ela pulou: uma vez, para fora da jaula, sem encostar em nada e com os seis pés
## cravados perto do chão. Tira a jaula no fim. Devolve {ok, subiu, t}.
func _soltura_jaula(nome: String, foto := false) -> Dictionary:
	var c := so.corpo
	var an := c.andador
	var xf := an.global_transform
	var jaula := StaticBody3D.new()
	for parede in [[Vector3(0, 1.2, -1.15), Vector3(2.0, 3.4, 0.2)], [Vector3(0, 1.2, 1.15), Vector3(2.0, 3.4, 0.2)],
			[Vector3(-0.85, 1.2, 0), Vector3(0.2, 3.4, 2.5)], [Vector3(0.85, 1.2, 0), Vector3(0.2, 3.4, 2.5)],
			[Vector3(0, 0.6, 0), Vector3(1.5, 0.2, 2.1)], [Vector3(0, 2.3, 0), Vector3(1.5, 0.2, 2.1)]]:  # (o chão e a tampa: no morro ela anda quase na vertical)
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = parede[1]
		forma.shape = caixa
		forma.position = parede[0]
		jaula.add_child(forma)
	j.add_child(jaula)
	jaula.global_transform = xf
	await get_tree().physics_frame
	var s0: int = c.soltas
	var e0: int = c.esbarroes
	var rastro: int = c._rastro.size()
	var t0 := Time.get_ticks_msec()
	var t_pulo := -1.0
	var k := 0
	while Time.get_ticks_msec() - t0 < 6000 and c.soltas == s0:
		c.auto_comando = Vector2(0, 1) if k % 2 == 0 else Vector2(0, -1)
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 1500 and c.soltas == s0:
			await get_tree().physics_frame
		k += 1
	if c.soltas > s0:
		t_pulo = (Time.get_ticks_msec() - t0) / 1000.0
	c.auto_comando = Vector2.ZERO
	while an.saltando():
		await get_tree().physics_frame
	var bate: bool = c._bate(an.global_position)
	# (a jaula sai: perto dela, os pés que desviam de sólidos ficavam se acertando, o que não é do pulo)
	jaula.queue_free()
	var pe_longe := 0.0  # (no pouso: os pés cravados, pela normal do chão)
	for pt in an.patas:
		var g := TerrenoTeste.altura(pt.pe_mundo.x, pt.pe_mundo.z)
		var hx := (TerrenoTeste.altura(pt.pe_mundo.x + 0.3, pt.pe_mundo.z) - TerrenoTeste.altura(pt.pe_mundo.x - 0.3, pt.pe_mundo.z)) / 0.6
		var hz := (TerrenoTeste.altura(pt.pe_mundo.x, pt.pe_mundo.z + 0.3) - TerrenoTeste.altura(pt.pe_mundo.x, pt.pe_mundo.z - 0.3)) / 0.6
		var n := Vector3(-hx, 1.0, -hz).normalized()
		pe_longe = maxf(pe_longe, absf((pt.pe_mundo.y - g) * n.y))
	# (cravada, ela ainda acerta os pés uma ou duas vezes, como depois de qualquer `cravar`: espera assentar)
	var t_pouso := Time.get_ticks_msec()
	var no_ar := 6
	while Time.get_ticks_msec() - t_pouso < 3000:
		await _segundos(0.1)
		no_ar = 0
		for pt in an.patas:
			if pt.t >= 0.0:
				no_ar += 1
		if no_ar == 0:
			break
	var assentou := (Time.get_ticks_msec() - t_pouso) / 1000.0
	var p := an.global_position
	var longe := p.distance_to(xf.origin)
	if foto:
		await _tela("soltura_" + nome)
	var ok := c.soltas == s0 + 1 and longe > 1.3 and not bate and pe_longe < 0.35 and no_ar == 0
	print("SONDA SOLTURA: %s: %d esbarrões, %d pulo(s) em %.1f s (rastro de %d lugares); pousou a %.1f m de onde prendeu, %.2f m %s; bate %s; no pouso, o pé mais longe do chão %.2f m; assentou em %.1f s (%d no ar)" % [
		nome, c.esbarroes - e0, c.soltas - s0, t_pulo, rastro, longe, absf(p.y - xf.origin.y), "acima" if p.y >= xf.origin.y else "abaixo",
		bate, pe_longe, assentou, no_ar])
	if not ok:
		print("SONDA SOLTURA ERRO: %s: não pulou uma vez para fora da jaula, cravada e livre" % nome)
	return {"ok": ok, "subiu": p.y - xf.origin.y, "t": t_pulo}


## `--pedras` (relatório §340): a sonda presa em cima de uma pedra de encosta (ele, 2026-12-16, no PC). Das colunas
## da flora no território, pega as de encosta em que o topo fica entre a barriga de quem vem de cima e a de quem está
## embaixo (as que prendiam; as 12 de laje mais alta), e 8 altas no plano. Nas de encosta, a sonda desce o morro por
## cima delas (pelo meio e a 80 cm de cada lado), 7 s com o comando todo para a frente; se parou, tenta a ré e depois
## girar e ir em frente: sem sair 50 cm de lugar nenhum, ficou presa. Nas altas, ela vai de frente contra a pedra por
## 5 s e mede o quanto uma esfera do casco entrou na coluna (abaixo do topo): não pode entrar. Com `--pedras-antigas`,
## a colisão de antes da §340.
func _pedras() -> void:
	var c := so.corpo
	var an := c.andador
	c.pedras_antigas = "--pedras-antigas" in OS.get_cmdline_user_args()
	var barriga := Pilotagem.CASCO_ALTO - Pilotagem.COLISAO
	var fl := j.get_node_or_null("Paisagem/Flora") as Flora
	var encosta: Array = []
	var altas: Array = []
	for cs: CollisionShape3D in fl.get_node("Colisao").get_children():
		var cil := cs.shape as CylinderShape3D
		if cil == null or cil.radius < 0.5:
			continue
		var e := cs.global_position
		var longe := Vector2(e.x, e.z).length()
		if longe < 60.0 or longe > Num.TERRITORIO - 30.0:
			continue
		var topo := e.y + cil.height * 0.5
		var alto := -INF
		var baixo := INF
		var a_alto := 0.0
		for k in 16:
			var a := k * TAU / 16.0
			var g := TerrenoTeste.altura(e.x + cos(a) * (cil.radius + 1.0), e.z + sin(a) * (cil.radius + 1.0))
			if g > alto:
				alto = g
				a_alto = a
			baixo = minf(baixo, g)
		if alto + barriga > topo + 0.1 and baixo + barriga < topo - 0.1:
			encosta.append([e, cil.radius, topo, a_alto, topo - baixo - barriga])
		elif alto - baixo < 0.5 and topo > alto + barriga + 0.5:
			altas.append([e, cil.radius, topo])
	encosta.sort_custom(func(x: Array, y: Array) -> bool: return x[4] > y[4])
	print("SONDA PEDRAS: %s; %d colunas de encosta que prendiam, %d altas no plano" % [
		"a colisão de antes" if c.pedras_antigas else "a colisão de agora", encosta.size(), altas.size()])
	c.auto = true
	var presas := 0
	var casos := 0
	var esb := 0
	for i in mini(12, encosta.size()):
		var col: Array = encosta[i]
		var e: Vector3 = col[0]
		var fora := Vector3(cos(col[3]), 0.0, sin(col[3]))
		var lado := Vector3(-fora.z, 0.0, fora.x)
		for desvio in [0.0, -0.8, 0.8]:
			var de: Vector3 = e + fora * (float(col[1]) + 5.0) + lado * desvio
			de.y = TerrenoTeste.altura(de.x, de.z)
			if not await _pedra_comeca(de, atan2(fora.x, fora.z)):
				continue
			casos += 1
			var e0: int = c.esbarroes
			c.auto_comando = Vector2(0, 1)
			await _segundos(7.0)
			var parou := an.global_position
			var saiu := 0.0
			var tentou := ""
			if await _pedra_andou(Vector2(0, 1), 1.0) < 0.3:
				for t in [[Vector2(0, -1), 2.0, "ré"], [Vector2(-1, 0), 1.2, "giro"], [Vector2(0, 1), 2.0, "frente"], [Vector2(1, 0), 2.4, "giro"], [Vector2(0, 1), 2.0, "frente"]]:
					tentou += " %s" % t[2]
					var e1: int = c.esbarroes
					var ditos := 0
					c.auto_comando = t[0]
					var t1 := Time.get_ticks_msec()
					while Time.get_ticks_msec() - t1 < int(float(t[1]) * 1000.0):
						await get_tree().physics_frame
						if c.esbarroes > e1 and ditos < 3 and c.toque.size() == 3:
							e1 = c.esbarroes
							ditos += 1
							print("SONDA PEDRAS:   %s: esbarrou: %s" % [t[2], _toque_diz(c.toque)])
					saiu = Vector2(an.global_position.x - parou.x, an.global_position.z - parou.z).length()
					if saiu > 0.5:
						break
				if saiu <= 0.5:
					presas += 1
					_pedra_diz()
			esb += c.esbarroes - e0
			print("SONDA PEDRAS: encosta (%.0f, %.0f), raio %.1f, laje %.2f m, de lado %.1f: andou %.1f m, esbarrões %d%s" % [
				e.x, e.z, col[1], col[4], desvio, Vector2(an.global_position.x - de.x, an.global_position.z - de.z).length(),
				c.esbarroes - e0, (" · parou; tentou%s: %s" % [tentou, "saiu" if saiu > 0.5 else "PRESA"]) if tentou != "" else ""])
			c.auto_comando = Vector2.ZERO
	var entrou := 0.0
	var n_altas := 0
	for i in mini(8, altas.size()):
		var col: Array = altas[i * altas.size() / mini(8, altas.size())]
		var e: Vector3 = col[0]
		var r := float(col[1])
		var fora := Vector3(-e.x, 0.0, -e.z).normalized()
		var de: Vector3 = e + fora * (r + 4.0)
		de.y = TerrenoTeste.altura(de.x, de.z)
		if not await _pedra_comeca(de, atan2(fora.x, fora.z)):
			continue
		n_altas += 1
		var pior := -INF
		c.auto_comando = Vector2(0, 1)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 5000:
			await get_tree().physics_frame
			var xf := an.global_transform
			for ponto in c._pontos_colisao:
				var m: Vector3 = xf * ponto
				if m.y - Pilotagem.COLISAO < float(col[2]):
					pior = maxf(pior, r + Pilotagem.COLISAO - Vector2(m.x - e.x, m.z - e.z).length())
		c.auto_comando = Vector2.ZERO
		entrou = maxf(entrou, pior)
		print("SONDA PEDRAS: alta (%.0f, %.0f), raio %.1f, %.1f m acima do chão: o casco entrou %.2f m" % [e.x, e.z, r,
			float(col[2]) - TerrenoTeste.altura(e.x, e.z), pior])
	c.auto = false
	print("SONDA PEDRAS: %d descidas por cima das pedras de encosta: %d presas, %d esbarrões; %d de frente contra as altas: o casco entrou até %.2f m" % [
		casos, presas, esb, n_altas, entrou])
	var ok := casos > 0 and n_altas > 0 and (c.pedras_antigas or presas == 0) and entrou < 0.1
	print("SONDA PEDRAS %s" % ("OK" if ok else "ERRO"))
	j.fechar(0 if ok else 1)


## O que o casco tocou (`Pilotagem.toque`): numa coluna, onde está o meio da esfera.
func _toque_diz(t: Array) -> String:
	var sb := t[0] as StaticBody3D
	var m: Vector3 = t[2]
	var cs := sb.shape_owner_get_owner(sb.shape_find_owner(int(t[1]))) as CollisionShape3D if sb else null
	var cil := cs.shape as CylinderShape3D if cs else null
	if cil == null:
		return str((t[0] as Node).get_path()) if t[0] is Node else str(t[0])
	var e := cs.global_position
	return "coluna em (%.1f, %.1f) raio %.2f, topo %.2f; o meio a %.2f m do eixo, %.2f acima do topo (o andador %.2f, o chão %.2f)" % [
		e.x, e.z, cil.radius, e.y + cil.height * 0.5, Vector2(m.x - e.x, m.z - e.z).length(), m.y - e.y - cil.height * 0.5,
		so.corpo.andador.global_position.y, TerrenoTeste.altura(m.x, m.z)]


## Onde a sonda presa encosta: cada esfera do casco, aqui e no ponto livre, e o que ela toca.
func _pedra_diz() -> void:
	var c := so.corpo
	var an := c.andador
	var p := an.global_position
	print("SONDA PEDRAS:   presa em %s (chão %.2f), o ponto livre a %.2f m (y %.2f), começou preso %s, bate %s, bate com folga %s" % [p,
		TerrenoTeste.altura(p.x, p.z), Vector2(c._livre.x - p.x, c._livre.z - p.z).length(), c._livre.y, c._comecou_preso,
		c._bate(p, false, c._livre), c._bate(p, true)])
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c._esfera
	q.collision_mask = 1 | 2
	for onde in [["aqui", Transform3D(an.global_basis, p)], ["no livre", Transform3D(c._livre_base, c._livre)]]:
		for ponto in c._pontos_colisao:
			var m: Vector3 = onde[1] * ponto
			q.transform = Transform3D(Basis(), m)
			for h in c.get_world_3d().direct_space_state.intersect_shape(q, 8):
				var o: Object = h.get("collider")
				if o == null or o.is_class("Terrain3D"):
					continue
				var sb := o as StaticBody3D
				var cs := sb.shape_owner_get_owner(sb.shape_find_owner(int(h.get("shape")))) as CollisionShape3D if sb else null
				var cil := cs.shape as CylinderShape3D if cs else null
				if cil:
					var e := cs.global_position
					print("SONDA PEDRAS:   %s, esfera %s: coluna em (%.1f, %.1f) raio %.2f, topo %.2f; o meio a %.2f m do eixo, %.2f acima do topo" % [
						onde[0], ponto, e.x, e.z, cil.radius, e.y + cil.height * 0.5, Vector2(m.x - e.x, m.z - e.z).length(),
						m.y - e.y - cil.height * 0.5])
				else:
					print("SONDA PEDRAS:   %s, esfera %s: toca %s" % [onde[0], ponto, (o as Node).get_path() if o is Node else str(o)])


## Põe a sonda parada em `de`, com o giro `rumo`, no estado de quem chegou andando. Devolve false se ali ela já encosta em algo (o caso não vale).
func _pedra_comeca(de: Vector3, rumo: float) -> bool:
	var c := so.corpo
	var an := c.andador
	c.auto_comando = Vector2.ZERO
	an.global_transform = Transform3D(Basis(Vector3.UP, rumo), de)
	an.vel = Vector3.ZERO
	an.cravar()
	c._livre = Vector3.INF
	await get_tree().physics_frame
	if c._bate(an.global_position, true):
		return false
	c._livre = an.global_position
	c._livre_base = an.global_basis
	c._comecou_preso = false
	await _segundos(0.4)
	return true


## O comando `cmd` por `s` segundos; devolve o quanto a sonda andou (no chão).
func _pedra_andou(cmd: Vector2, s: float) -> float:
	var an := so.corpo.andador
	var de := an.global_position
	so.corpo.auto_comando = cmd
	await _segundos(s)
	return Vector2(an.global_position.x - de.x, an.global_position.z - de.z).length()


## A coluna de colisão da flora que a sonda tocou (o bot `--presa`): onde está, o tamanho, o chão em volta e a peça
## da flora mais perto dela.
func _coluna_flora(sb: StaticBody3D, forma: int, ponto: Vector3) -> void:
	var cs := sb.shape_owner_get_owner(sb.shape_find_owner(forma)) as CollisionShape3D
	var cil := cs.shape as CylinderShape3D
	var c := cs.global_position
	var fl := sb.get_parent() as Flora
	var perto := ""
	var dm := INF
	for nome: String in fl.pecas:
		for x: Transform3D in fl.pecas[nome]:
			var d := Vector2(x.origin.x - c.x, x.origin.z - c.z).length()
			if d < dm:
				dm = d
				perto = "%s (escala %.2f, a %.2f m do meio)" % [nome, x.basis.get_scale().y, d]
	var chao := []
	for k in 8:
		var a := k * TAU / 8.0
		var q := Vector2(c.x, c.z) + Vector2(cos(a), sin(a)) * cil.radius
		chao.append("%.1f" % (TerrenoTeste.altura(q.x, q.y) - (c.y - cil.height * 0.5)))
	print("SONDA PRESA: a coluna da flora em (%.1f, %.1f), raio %.2f, de %.2f a %.2f de altura (o chão no meio %.2f); o casco a %.2f m do eixo, na altura %.2f; a peça: %s; o chão na beira acima do pé da coluna: %s" % [
		c.x, c.z, cil.radius, c.y - cil.height * 0.5, c.y + cil.height * 0.5, TerrenoTeste.altura(c.x, c.z),
		Vector2(ponto.x - c.x, ponto.z - c.z).length(), ponto.y, perto, ", ".join(chao)])


## O choque das patas com o corpo (relatório §299; era o teste dos ombros do corpo B, §205). Com tudo instalado, a
## sonda anda, dá ré e gira no plano, sobe encostas de 20°, 33° e 45° de frente e anda de lado na de 45° (a garra); a
## cada dois quadros de física, uma nuvem de pontos das malhas de cada pata (da coxa para baixo, um ponto a cada 3 cm)
## é medida, no espaço do casco, contra o casco e a saia (os sólidos convexos dos anéis de `tools/sonda_refino.py`,
## relatório §304), os ombros do meio, a mochila dos morteiros, a camada da barriga (o paiol das minas e o tanque do
## lança-chamas), o bico e os discos por onde a torre, as armas e o canhão giram. A folga impressa é a menor
## distância (por baixo: até as faces, que nunca dá mais que a de verdade); negativa, o quanto a pata entrou. Depois,
## parada, a mira para baixo em volta toda (um alvo no chão a 1,5 m, de 5° em 5°): as malhas da torre e das armas
## contra o alto das patas. Sai com erro se alguma pata entra no corpo.
const CHOQUE_CASCO := [[1.134, 0.371, -0.658, 0.658, 0.126], [1.589, 0.385, -0.679, 0.679, 0.14],
	[1.799, 0.266, -0.574, 0.504, 0.112]]  # `CASCA` de tools/sonda_refino.py vezes 0,7: [y, meia largura, z atrás, z na frente, chanfro]
const CHOQUE_QUILHA := [[0.945, 0.252, -0.448, 0.448, 0.098], [1.148, 0.329, -0.644, 0.644, 0.14]]  # `SAIA`
const CHOQUE_OMBRO := AABB(Vector3(0.44, 1.315, -0.168), Vector3(0.135, 0.348, 0.336))  # o ombro do meio, o direito
const CHOQUE_TORRE := [[1.95, 1.06], [2.04, 1.53]]  # [de que altura para cima, até que raio do eixo]: a torre com os berços, os drones e a aranha; o canhão
const CHOQUE_PASSO := 0.03
const CHOQUE_VIZINHAS := [["FE", "ME"], ["ME", "TE"], ["FD", "MD"], ["MD", "TD"]]


## A folga entre as patas vizinhas (relatório §300; as medidas da sonda do refino, §304), por cápsulas: a coxa
## (12 cm de raio), as duas partes da canela (15,5 cm) e o pé. O pé é o estabilizador (relatório §308, 51 cm de
## comprido, 43 cm de largo): o cubo (10,5 cm de raio, 7 cm para fora do tornozelo), o dedo grande (de 8 a 40 cm para
## fora, 11 cm de raio) e os dois dedos de trás (abertos 130°, até 25 cm do cubo, 5,5 cm de raio). Devolve [a folga em
## metros, onde].
func _folga_vizinhas(an: Andador, rumo_pe: Dictionary) -> Array:
	var caps := {}
	for nome in Andador.PATAS:
		var h: Vector3 = (an.coxas[nome] as Node3D).global_position
		var k: Vector3 = (an.canelas[nome] as Node3D).global_position
		var m: Vector3 = (an.tarsos[nome] as Node3D).global_position
		var pe: Node3D = an.pes[nome]
		var a := pe.global_position
		var b := pe.global_basis.orthonormalized()
		var d: Vector3 = b * (rumo_pe[nome] as Vector3)
		var sola := a - b.y * 0.21
		var cubo := sola + d * 0.07
		var de_lado := b.y.cross(d).normalized()
		caps[nome] = [["a coxa", h, k, 0.12], ["a canela de cima", k, m, 0.155], ["a canela de baixo", m, a, 0.155],
			["o pé", cubo, cubo, 0.105], ["o pé", sola + d * 0.19, sola + d * 0.29, 0.11]]
		for lado_pe: float in [-1.0, 1.0]:
			var t := d * cos(deg_to_rad(130.0)) + de_lado * lado_pe * sin(deg_to_rad(130.0))
			(caps[nome] as Array).append(["o pé", cubo + t * 0.12, cubo + t * 0.195, 0.055])
	var pior := INF
	var onde := ""
	for par in CHOQUE_VIZINHAS:
		for ca in caps[par[0]]:
			for cb in caps[par[1]]:
				var pp := Geometry3D.get_closest_points_between_segments(ca[1], ca[2], cb[1], cb[2])
				var e := pp[0].distance_to(pp[1]) - float(ca[3]) - float(cb[3])
				if e < pior:
					pior = e
					onde = "%s %s com %s %s" % [ca[0], par[0], cb[0], par[1]]
	return [pior, onde]


func _ombros() -> void:
	var c := so.corpo
	var an := c.andador
	j.hud_jogo.visible = false
	j.hud.visible = false
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	_sim.limpar()
	for m in ModoSonda.MELHORIAS:
		var id := String(m["id"])
		if not so.compradas.has(id):
			so.compradas.append(id)
			so._aplicar(id)
	var p := _ponto_calmo(2, 140.0)
	_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
	await _segundos(1.5)
	# os sólidos do corpo, no espaço do modelo (y do chão, z para a frente)
	var solidos := [["o casco", _convexo(CHOQUE_CASCO)], ["a saia", _convexo(CHOQUE_QUILHA)]]
	var caixas := [["o ombro direito", CHOQUE_OMBRO],
		["o ombro esquerdo", AABB(Vector3(-CHOQUE_OMBRO.end.x, CHOQUE_OMBRO.position.y, CHOQUE_OMBRO.position.z), CHOQUE_OMBRO.size)]]
	for nome in ["Morteiros", "Tambor", "Tanque", "Bico"]:
		var no := an.peca(nome)
		if no == null or not no.is_visible_in_tree():
			continue
		var cx := AABB()
		var primeira := true
		for mi in _malhas(no):
			var a: AABB = (_modelo(an) * mi.global_transform) * mi.get_aabb()
			cx = a if primeira else cx.merge(a)
			primeira = false
		caixas.append([{"Morteiros": "os morteiros", "Tambor": "o paiol das minas", "Tanque": "o tanque do lança-chamas",
			"Bico": "o bico"}[nome], cx])
	# a nuvem de cada malha das patas (no espaço da malha), só o que fica acima de 0,70 m com a sonda parada
	var nuvens := {}
	var total := 0
	for nome in Andador.PATAS:
		for mi in _malhas(an.coxas[nome]):
			var xf := _modelo(an) * mi.global_transform
			var pts := PackedVector3Array()
			for q in _nuvem(mi.mesh, CHOQUE_PASSO):
				if (xf * q).y > 0.70:
					pts.append(q)
			if not pts.is_empty():
				nuvens[mi] = pts
				total += pts.size()
	print("SONDA CHOQUE: %d pontos em %d malhas das patas; %d sólidos e %d caixas do corpo" % [total, nuvens.size(),
		solidos.size(), caixas.size()])
	var rumo_pe := {}  # para onde aponta o dedo do meio de cada pé, no espaço do pé
	for nome in Andador.PATAS:
		var pe: Node3D = an.pes[nome]
		var fora := pe.global_position - (an.quadris[nome] as Node3D).global_position
		fora -= an.global_basis.y.normalized() * fora.dot(an.global_basis.y.normalized())
		rumo_pe[nome] = pe.global_basis.orthonormalized().inverse() * fora.normalized()
	c.auto = true
	c.auto_mira = Vector3.INF
	var certo := true
	var feitos := []
	var testes := [["andando para a frente", Vector2(0, 1), -1.0, false], ["de ré", Vector2(0, -1), -1.0, false],
		["girando para a esquerda", Vector2(-1, 0), -1.0, false], ["girando para a direita", Vector2(1, 0), -1.0, false],
		["em curva para a esquerda", Vector2(-1, 1), -1.0, false], ["em curva para a direita", Vector2(1, 1), -1.0, false],
		["subindo 20°", Vector2(0, 1), 20.0, false], ["subindo 33°", Vector2(0, 1), 33.0, false],
		["subindo 45° (a garra)", Vector2(0, 1), 45.0, false], ["de lado em 45° (a garra)", Vector2(0, 1), 45.0, true],
		["de lado em 45°, girando", Vector2(1, 0.4), 45.0, true]]
	for teste in testes:
		if float(teste[2]) > 0.0:
			var lugar := _encosta_firme(float(teste[2]))
			if lugar.is_empty():
				print("SONDA CHOQUE: %s: sem encosta assim neste planeta" % teste[0])
				continue
			var lp: Vector3 = lugar["p"]
			var sobe: Vector3 = lugar["sobe"]
			_por_sonda(lp, lp + (Vector3(-sobe.z, 0.0, sobe.x) if teste[3] else sobe) * 10.0)
		else:
			_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
		_sim.limpar()
		await _segundos(1.0)
		c.auto_comando = teste[1]
		var pior := INF
		var onde := ""
		var viz := INF
		var viz_onde := ""
		var psi := 0.0
		var dobra := 0.0
		var garra := 0.0
		var t := 0.0
		var quadro := 0
		while t < 3.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			quadro += 1
			garra = maxf(garra, an.deita)
			if "--choque-estado" in OS.get_cmdline_user_args() and float(teste[2]) > 30.0 and quadro % 30 == 1:
				print("  [%s] t=%.2f rampa %.0f° deitado %.2f vel %.2f casco em %s inclinado %s; socorros %d arrastos %d alcance_falhou %d" % [
					teste[0], t, an.rampa, an.deita, an.vel.length(), an.casco.position, an.casco.rotation_degrees,
					an.socorros, an.arrastos, an.alcance_falhou])
				for pa in an.patas:
					var rl: Vector3 = an.casco.global_transform.affine_inverse() * pa.pe_mundo - pa.h - pa.j
					var du := Vector2(rl.x, rl.z).length()
					var ra: Vector3 = an.casco.global_transform.affine_inverse() * an._alvo(pa) - pa.h - pa.j
					print("     %s quadril %4.0f° ar %5.2f  pé (fora %.2f, alto %.2f) dist %.2f [%.2f a %.2f]  alvo (%.2f, %.2f, %.2f)  junta %.0f°" % [pa.nome,
						rad_to_deg(pa.quadril.rotation.y), pa.t, du, rl.y, Vector2(du, rl.y).length(), absf(pa.l1 - pa.curta), pa.l1 + pa.longa,
						ra.x, ra.y, ra.z, rad_to_deg(pa.c0) + pa.tarso.rotation_degrees.length()])
			for pa in an.patas:
				if "--choque-detalhe" in OS.get_cmdline_user_args() and absf(rad_to_deg(pa.quadril.rotation.y)) > psi + 3.0:
					var rl: Vector3 = an.casco.global_transform.affine_inverse() * pa.pe_mundo - pa.h
					print("  t=%.2f %s: quadril %.0f°, o pé a (%.2f, %.2f, %.2f) do quadril, no ar %s, vel %.2f, passo %.2f s" % [t,
						pa.nome, rad_to_deg(pa.quadril.rotation.y), rl.x, rl.y, rl.z, pa.t >= 0.0,
						Vector2(an.vel.x, an.vel.z).length(), an._tempo_passo()])
				psi = maxf(psi, absf(rad_to_deg(pa.quadril.rotation.y)))
				var qd := pa.coxa.basis.get_rotation_quaternion()
				dobra = maxf(dobra, wrapf(-rad_to_deg(qd.get_angle()) * signf(qd.get_axis().dot(pa.lado)), -180.0, 180.0))  # (para cima)
			if quadro % 2 == 1:
				continue
			var r := _choque(an, nuvens, solidos, caixas)
			if float(r[0]) < pior:
				pior = float(r[0])
				onde = String(r[1])
				if "--choque-detalhe" in OS.get_cmdline_user_args():
					for pa in an.patas:
						if pa.nome in onde:
							var rl: Vector3 = an.casco.global_transform.affine_inverse() * pa.pe_mundo - pa.h
							print("  t=%.2f %.1f cm %s: quadril %.0f°, coxa %s, canela %s, tarso %s, pé a (%.2f, %.2f, %.2f) do quadril, no ar %.2f" % [
								t, pior * 100.0, pa.nome, rad_to_deg(pa.quadril.rotation.y), pa.coxa.rotation_degrees,
								pa.canela.rotation_degrees, pa.tarso.rotation_degrees, rl.x, rl.y, rl.z, pa.t])
			var rv := _folga_vizinhas(an, rumo_pe)
			if float(rv[0]) < viz:
				viz = float(rv[0])
				viz_onde = String(rv[1])
				if "--choque-estado" in OS.get_cmdline_user_args() and viz < 0.05:
					print("  [%s] t=%.2f vizinhas %.1f cm (%s) rampa %.0f° deitado %.2f vel %.2f casco inclinado %s; socorros %d arrastos %d falhou %d" % [
						teste[0], t, viz * 100.0, viz_onde, an.rampa, an.deita, an.vel.length(), an.casco.rotation_degrees,
						an.socorros, an.arrastos, an.alcance_falhou])
					for pa in an.patas:
						var rl: Vector3 = an.casco.global_transform.affine_inverse() * pa.pe_mundo - pa.h - pa.j
						var du := Vector2(rl.x, rl.z).length()
						var ra: Vector3 = an.casco.global_transform.affine_inverse() * an._alvo(pa) - pa.h - pa.j
						print("     %s quadril %4.0f° ar %5.2f  pé (%.2f, %.2f, %.2f) fora %.2f  alvo (%.2f, %.2f, %.2f)  junta %.0f°" % [pa.nome,
							rad_to_deg(pa.quadril.rotation.y), pa.t, rl.x, rl.y, rl.z, du,
							ra.x, ra.y, ra.z, rad_to_deg(pa.c0) + pa.tarso.rotation_degrees.length()])
		c.auto_comando = Vector2.ZERO
		print("SONDA CHOQUE: %s: folga mínima %.1f cm (%s); entre patas vizinhas %.1f cm (%s); o quadril girou até %.0f°, a coxa dobrou para cima até %.0f°, deitado %.2f" % [
			teste[0], pior * 100.0, onde, viz * 100.0, viz_onde, psi, dobra, garra])
		feitos.append({"nome": teste[0], "folga_cm": pior * 100.0, "onde": onde, "quadril": psi, "coxa": dobra,
			"vizinhas_cm": viz * 100.0, "vizinhas_onde": viz_onde})
		if pior < 0.0 or viz < 0.0:
			certo = false
		await _segundos(0.4)
	# a mira para baixo em volta toda, parada: a torre e as armas contra o alto das patas
	_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
	_sim.limpar()
	await _segundos(1.5)
	var altas := {}  # as malhas das patas com pontos acima de 1,45 m -> esses pontos, no mundo
	for mi in nuvens:
		var pts := PackedVector3Array()
		for q in nuvens[mi]:
			var w: Vector3 = (mi as MeshInstance3D).global_transform * q
			if (_modelo(an) * w).y > 1.45:
				pts.append(w)
		if not pts.is_empty():
			altas[mi] = pts
	var pior_m := INF
	var onde_m := ""
	for g in range(0, 360, 5):
		var d := Vector3(sin(deg_to_rad(g)), 0.0, cos(deg_to_rad(g)))
		var alvo := an.global_position + d * 2.2
		alvo.y = TerrenoTeste.altura(alvo.x, alvo.z)
		c.auto_mira = alvo
		await _segundos(0.35)
		# o cano do canhão (9 cm de raio) pela reta dele; o resto da torre pelas caixas das malhas
		var cano_de := an.peca("Canhao").global_position
		var cano_d := an.peca("Canhao_Boca").global_position - cano_de
		for pm in altas:
			for w: Vector3 in altas[pm]:
				var tt := clampf((w - cano_de).dot(cano_d) / cano_d.length_squared(), 0.0, 1.0)
				var e := w.distance_to(cano_de + cano_d * tt) - 0.09
				if e < pior_m:
					pior_m = e
					onde_m = "o cano do canhão contra %s, a mira a %d°" % [_dono(pm, an.casco), g]
		for mi in _malhas(an.torre):
			if not mi.is_visible_in_tree() or mi == an.peca("Canhao") or an.peca("Canhao").is_ancestor_of(mi):
				continue
			var inv := mi.global_transform.affine_inverse()
			var cx := mi.get_aabb()
			if (_modelo(an) * mi.global_transform * cx).position.y > 2.3:
				continue
			for pm in altas:
				for w in altas[pm]:
					var e := _fora_da_caixa(cx, inv * w)
					if e < pior_m:
						pior_m = e
						onde_m = "%s contra %s, a mira a %d°" % [_dono(mi, an.torre), _dono(pm, an.casco), g]
	c.auto_mira = Vector3.INF
	print("SONDA CHOQUE: mirando para baixo em volta: as armas passam a %.1f cm das patas (%s)" % [pior_m * 100.0, onde_m])
	c.auto = false
	# (os números para a folha: tools/folha_sonda_fable.py)
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/sonda_fable")
	DirAccess.make_dir_recursive_absolute(pasta)
	var arq := FileAccess.open(pasta.path_join("choque.json"), FileAccess.WRITE)
	arq.store_string(JSON.stringify({"testes": feitos, "mira_cm": pior_m * 100.0, "mira_onde": onde_m}, "  "))
	arq.close()
	print("SONDA CHOQUE %s" % ("OK" if certo else "ERRADO: uma pata entra no corpo"))
	j.fechar(0 if certo else 1)


## Do mundo para o espaço do modelo (tools/sonda_fable.py): o chão em y = 0, z para a frente.
func _modelo(an: Andador) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.FORWARD), Vector3(0.0, an.casco_y, 0.0)) \
			* an.casco.global_transform.affine_inverse()


## O nome da peça de `mi`: o filho de `raiz` de onde ela desce (ou a mais perto com nome de peça).
func _dono(mi: Node, raiz: Node) -> String:
	var no := mi
	var nome := str(mi.name)
	while no != null and no != raiz:
		var n := str(no.name)
		if n.begins_with("Coxa_") or n.begins_with("Canela_") or n.begins_with("Tarso_") or n.begins_with("Pe_") or n.begins_with("Arma_") \
				or n.begins_with("Berco_") or n.begins_with("Foguetes_") or n in ["Canhao", "Aranha", "Apoio_E", "Apoio_D"]:
			return n
		nome = n
		no = no.get_parent()
	return nome


## Os planos (as normais para fora) do sólido convexo de uma pilha de anéis octogonais.
func _convexo(aneis: Array) -> Array[Plane]:
	var planos: Array[Plane] = []
	var octs := []
	var meio := Vector3.ZERO
	for a in aneis:
		var y: float = a[0]
		var w: float = a[1]
		var zb: float = a[2]
		var zf: float = a[3]
		var ch: float = a[4]
		octs.append([Vector3(w - ch, y, zf), Vector3(w, y, zf - ch), Vector3(w, y, zb + ch), Vector3(w - ch, y, zb),
			Vector3(-(w - ch), y, zb), Vector3(-w, y, zb + ch), Vector3(-w, y, zf - ch), Vector3(-(w - ch), y, zf)])
		meio += Vector3(0.0, y, (zb + zf) * 0.5) / aneis.size()
	for i in aneis.size() - 1:
		for k in 8:
			var pl := Plane(octs[i][k], octs[i][(k + 1) % 8], octs[i + 1][k])
			if pl.distance_to(meio) > 0.0:
				pl = -pl
			planos.append(pl)
	planos.append(Plane(Vector3.DOWN, -float(aneis[0][0])))
	planos.append(Plane(Vector3.UP, float(aneis[aneis.size() - 1][0])))
	return planos


## Os pontos de uma malha, um a cada `passo` m nas faces dela (sem repetir).
func _nuvem(malha: Mesh, passo: float) -> PackedVector3Array:
	var vistos := {}
	var pts := PackedVector3Array()
	for sfc in malha.get_surface_count():
		var arr := malha.surface_get_arrays(sfc)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		var n: int = idx.size() if idx != null and idx.size() > 0 else vs.size()
		for t in range(0, n - 2, 3):
			var a: Vector3 = vs[idx[t]] if idx != null and idx.size() > 0 else vs[t]
			var b: Vector3 = vs[idx[t + 1]] if idx != null and idx.size() > 0 else vs[t + 1]
			var c: Vector3 = vs[idx[t + 2]] if idx != null and idx.size() > 0 else vs[t + 2]
			var k := int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / passo))
			k = clampi(k, 1, 40)
			for i in k + 1:
				for jj in k + 1 - i:
					var q := a + (b - a) * (float(i) / k) + (c - a) * (float(jj) / k)
					var chave := Vector3i((q / passo).round())
					if not vistos.has(chave):
						vistos[chave] = true
						pts.append(q)
	return pts


## A menor folga das patas agora: [m (negativa: o quanto entrou), "a peça da pata contra a do corpo"].
func _choque(an: Andador, nuvens: Dictionary, solidos: Array, caixas: Array) -> Array:
	var pior := INF
	var onde := ""
	var m := _modelo(an)
	for mi in nuvens:
		var xf: Transform3D = m * (mi as MeshInstance3D).global_transform
		for q0 in nuvens[mi]:
			var q: Vector3 = xf * q0
			if q.y < 0.70:
				continue
			for sd in solidos:
				var e := -INF
				for pl in sd[1]:
					e = maxf(e, (pl as Plane).distance_to(q))
					if e >= pior:
						break
				if e < pior:
					pior = e
					onde = "%s contra %s" % [_dono(mi, an.casco), sd[0]]
					if "--choque-detalhe" in OS.get_cmdline_user_args():
						onde += " em (%.2f, %.2f, %.2f), malha %s de %s" % [q.x, q.y, q.z, mi.name, mi.get_parent().name]
			for cx in caixas:
				var e2 := _fora_da_caixa(cx[1], q)
				if e2 < pior:
					pior = e2
					onde = "%s contra %s" % [_dono(mi, an.casco), cx[0]]
			# os discos onde a torre, os berços, os drones de apoio e a aranha giram, e o do canhão
			var raio := Vector2(q.x, q.z + 0.035).length()
			for disco in CHOQUE_TORRE:
				var e3 := maxf(float(disco[0]) - q.y, raio - float(disco[1]))
				if e3 < pior:
					pior = e3
					onde = "%s contra o giro %s" % [_dono(mi, an.casco), "da torre" if disco == CHOQUE_TORRE[0] else "do canhão"]
	return [pior, onde]


## A distância de `q` até a caixa (negativa dentro: o quanto falta para sair).
func _fora_da_caixa(cx: AABB, q: Vector3) -> float:
	var d := (q - cx.get_center()).abs() - cx.size * 0.5
	var fora := Vector3(maxf(d.x, 0.0), maxf(d.y, 0.0), maxf(d.z, 0.0)).length()
	return fora if fora > 0.0 else maxf(d.x, maxf(d.y, d.z))


## A mira na encosta (relatório §200): a sonda num chão de uns 30°, olhando morro acima, de lado e morro abaixo; em
## cada uma, oito alvos em volta na altura dela, a 25 m, e dois colados nas patas. Para cada um, o erro entre o cano da
## metralhadora e a linha até o alvo, depois de a torre e o berço chegarem.
func _encosta() -> void:
	var c := so.corpo
	var an := c.andador
	# a encosta mais perto de 30° a até 300 m da base
	var melhor := Vector3.INF
	var melhor_d := INF
	for ix in range(-30, 31):
		for iz in range(-30, 31):
			var x := ix * 10.0
			var z := iz * 10.0
			var gx := (TerrenoTeste.altura(x + 2.0, z) - TerrenoTeste.altura(x - 2.0, z)) / 4.0
			var gz := (TerrenoTeste.altura(x, z + 2.0) - TerrenoTeste.altura(x, z - 2.0)) / 4.0
			var ang := rad_to_deg(atan(Vector2(gx, gz).length()))
			if Vector2(x, z).length() > 60.0 and absf(ang - 30.0) < melhor_d:
				melhor_d = absf(ang - 30.0)
				melhor = Vector3(x, 0.0, z)
	var gx0 := TerrenoTeste.altura(melhor.x + 2.0, melhor.z) - TerrenoTeste.altura(melhor.x - 2.0, melhor.z)
	var gz0 := TerrenoTeste.altura(melhor.x, melhor.z + 2.0) - TerrenoTeste.altura(melhor.x, melhor.z - 2.0)
	var sobe := atan2(-gx0, -gz0)  # o rumo (giro da Godot) morro acima
	c.auto = true
	so.armas.instalar("canhao")  # o canhão aponta com a torre na bola (relatório §202)
	var canhao := an.peca("Canhao")
	var boca := an.peca("Canhao_Boca")
	var erros: Array[float] = []
	var erros_c: Array[float] = []
	for vira in [["acima", 0.0], ["de lado", PI * 0.5], ["abaixo", PI]]:
		var p := melhor
		p.y = TerrenoTeste.altura(p.x, p.z)
		an.global_transform = Transform3D(Basis(Vector3.UP, sobe + float(vira[1])), p)
		an.vel = Vector3.ZERO
		an.cravar()
		c.auto_comando = Vector2.ZERO
		await _segundos(1.5)
		var incl := rad_to_deg(an.casco.global_basis.y.normalized().angle_to(Vector3.UP))
		var linha: Array[String] = []
		var linha_c: Array[String] = []
		var alvos: Array[Vector3] = []
		for k in 8:
			var o := Vector3.FORWARD.rotated(Vector3.UP, an.global_rotation.y + k * PI / 4.0) * 25.0
			alvos.append(an.global_position + o + Vector3.UP * 1.5)
		for k in [0, 4]:
			var o := Vector3.FORWARD.rotated(Vector3.UP, an.global_rotation.y + k * PI / 4.0) * 4.5
			var q := an.global_position + o
			alvos.append(Vector3(q.x, TerrenoTeste.altura(q.x, q.z) + 0.3, q.z))
		for alvo in alvos:
			c.auto_mira = alvo
			await _segundos(2.2)
			var de := an.ponta(0)
			var err := rad_to_deg(an.rumo_cano(0).angle_to((alvo - de).normalized()))
			erros.append(err)
			linha.append("%d°%s" % [roundi(err), "*" if absf(c._pitch - Andador.ARMA_BAIXO) < 0.01 or absf(c._pitch - Andador.ARMA_CIMA) < 0.01 else ""])
		# o canhão: os mesmos rumos, mas no chão (onde os insetos andam; a 25 m numa encosta de 30°, a altura da sonda
		# fica dentro do morro ou no ar): o quanto o cano erra a mira e a torre inclinada na bola
		for alvo in alvos:
			alvo.y = TerrenoTeste.altura(alvo.x, alvo.z) + 0.5
			c.auto_mira = alvo
			await _segundos(2.2)
			var ec := rad_to_deg((-canhao.global_basis.z).angle_to((alvo - boca.global_position).normalized()))
			erros_c.append(ec)
			linha_c.append("%d°(%+d)" % [roundi(ec), roundi(rad_to_deg(c._inclina))])
		print("SONDA ENCOSTA: %s (casco a %d°): erros %s" % [vira[0], roundi(incl), ", ".join(linha)])
		print("SONDA ENCOSTA: %s, o canhão nos alvos no chão (torre na bola): %s" % [vira[0], ", ".join(linha_c)])
	var soma := 0.0
	var acima := 0
	for e in erros:
		soma += e
		if e > 16.0:
			acima += 1
	erros.sort()
	print("SONDA ENCOSTA: em (%d, %d), %d alvos: erro médio %.1f°, o maior %.1f°, %d além dos 16° (a bala sai pelo cano)" % [
		melhor.x, melhor.z, erros.size(), soma / erros.size(), erros[-1], acima])
	var soma_c := 0.0
	var fora_c := 0
	for e in erros_c:
		soma_c += e
		if e > 14.0:
			fora_c += 1
	erros_c.sort()
	print("SONDA ENCOSTA: o canhão: erro médio %.1f°, o maior %.1f°, %d além dos 14° (a granada sai pelo cano)" % [
		soma_c / erros_c.size(), erros_c[-1], fora_c])
	c.auto = false
	j.fechar(0)


## Põe a sonda em `p` olhando para `olha`.
func _por_sonda(p: Vector3, olha: Vector3) -> void:
	var an := so.corpo.andador
	p.y = TerrenoTeste.altura(p.x, p.z)
	var d := olha - p
	an.global_transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), p)
	an.vel = Vector3.ZERO
	an.cravar()
	so.corpo._livre = Vector3.INF  # (como no Continuar: sem isto, encostada num sólido, ela voltava aonde estava antes)
	j.camera.yaw = atan2(-d.x, -d.z)
	j.camera.pitch = -0.2


func _perto_do_lugar(lp: Vector3, r: float) -> int:
	return (_sim.perto(lp, r, 200) as PackedInt32Array).size()


func _medir(s: float) -> float:
	var t0 := Time.get_ticks_usec()
	var q := 0
	while Time.get_ticks_usec() - t0 < int(s * 1e6):
		await get_tree().process_frame
		q += 1
	return q / ((Time.get_ticks_usec() - t0) / 1e6)


func _tela(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # (sem janela a foto não sai: o bot seguiria parado)
	if not so.menu:  # (o menu tem a câmera dele, a da oficina)
		j.camera.cam.make_current()
	await _segundos(0.6)
	_n += 1
	await j.foto("sonda/%02d_%s" % [_n, nome])


func _tela_olhando(nome: String, alvo: Vector3) -> void:
	var d := alvo - so.corpo.andador.global_position
	j.camera.yaw = atan2(-d.x, -d.z)
	j.camera.pitch = -0.25
	await _tela(nome)


func _vista(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	_n += 1
	await j.foto("sonda/%02d_%s" % [_n, nome])


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


## Um estudo inteiro em `l`, com a sonda atirando sozinha: as fotos de perto, do drone, da horda e da tela da luta
## (só no primeiro). Devolve false se a partida acabou (o drone caiu): aí a foto do fim já saiu.
func _estudo(l: Dictionary, fotos: bool) -> bool:
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()  # do lado da base
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
	await _segundos(1.2)
	print("SONDA FOTO: perto de %s (nível %d, a %d m da base): pode soltar o drone? %s" % [l["nome"], so.nivel_de(l),
		roundi(Vector2(lp.x, lp.z).length()), not so.lugar_perto().is_empty()])
	if fotos:
		await _tela("perto_do_lugar")
	so._comecar_estudo(so.lugar_perto())
	await _segundos(2.5)
	if fotos:
		var meio := lp + Vector3(0, 2.0, 0)
		await _vista("drone_estudando", meio + (so.corpo.andador.global_position - lp).normalized() * -9.0 + Vector3(0, 4.0, 0), meio)
		# o raio do escâner de perto: de lado, entre o drone e o lugar, em dois instantes da varredura
		for k in 2:
			await _segundos(0.7)
			var dp := so.drone.global_position
			var para := (lp - dp)
			para.y = 0.0
			para = para.normalized()
			await _vista("escaner_%d" % k, dp + para.cross(Vector3.UP) * 5.5 - para * 1.5 + Vector3(0, 1.2, 0), (dp + so.drone.alvo) * 0.5)
	_atirando = true
	so.corpo.auto = true
	Engine.time_scale = 2.0
	var fotos_luta := 0 if fotos else 1
	var t0 := Time.get_ticks_msec()
	var pior_fps := 999.0
	while so.estado == ModoSonda.Drone.SAINDO or so.estado == ModoSonda.Drone.ESTUDANDO:
		await get_tree().process_frame
		var vivos := int(_sim.vivos())
		if fotos_luta == 0 and vivos > 20 and _perto_do_lugar(lp, 30.0) > 6:
			fotos_luta += 1
			Engine.time_scale = 1.0
			print("SONDA FOTO: a horda chegou: %d vivos, drone %d%%, corpo %d; fps %.1f" % [vivos, roundi(so.drone.vida), int(so.corpo.vida), await _medir(2.0)])
			await _vista("horda_de_cima", lp + Vector3(24.0, 26.0, 24.0), lp)
			await _tela_olhando("tela_luta", lp)
			Engine.time_scale = 2.0
		if Engine.get_physics_frames() % 600 == 0:
			pior_fps = minf(pior_fps, Engine.get_frames_per_second())
			print("SONDA FOTO: estado %d, %d de %d s, longe %s, drone %d%%, corpo %d, vivos %d, fps %d" % [so.estado, int(so.progresso), int(so.total),
				so.longe, roundi(so.drone.vida), int(so.corpo.vida), int(_sim.vivos()), int(Engine.get_frames_per_second())])
		if Time.get_ticks_msec() - t0 > 150000:
			print("SONDA FOTO: o estudo não acabou em 150 s")
			break
	Engine.time_scale = 1.0
	_atirando = false
	so.corpo.auto = false
	print("SONDA FOTO: fim do estudo de nível %d: estado %d, estudados %d, experiência %d, drone %d%%, corpo %d de %d, %d ondas, %d insetos, %d mortos, pior fps %d, mordidas no drone %d" % [
		so.nivel, so.estado, so.estudados, so.xp, roundi(so.drone.vida / so.drone.vida_max * 100.0), int(so.corpo.vida), int(so.corpo.vida_max), so.ondas, so.insetos, so.mortos(), int(pior_fps),
		so.drone.mordidas])
	await _tela("estudo_acabou_nivel_%d" % so.nivel)
	if j.partida.fase == Partida.Fase.FIM:
		await _segundos(1.0)
		await _tela("fim")
		print("SONDA FOTO OK (%d fotos; o drone caiu no estudo)" % _n)
		j.fechar(0)
		return false
	return true


# ---------------------------------------------------------------- as armas (relatório §155)

func _armas() -> void:
	var sa := so.armas
	for m in ModoSonda.MELHORIAS:
		var id := String(m["id"])
		so.compradas.append(id)
		so._aplicar(id)
	var c := so.corpo
	var an := c.andador
	print("SONDA ARMAS: instaladas %s; minas %d, aranha %s, drones de apoio %d, vida %d" % [sa.tem.keys(), sa.minas,
		sa.aranha != null, sa.apoios.size(), int(c.vida_max)])
	await _segundos(1.0)
	var a := an.global_position
	var fr := -an.global_basis.z
	await _vista("armas_de_lado", a + an.global_basis.x * 8.5 + fr * 1.0 + Vector3(0, 3.0, 0), a + Vector3(0, 1.3, 0))
	await _vista("armas_de_tras", a - fr * 8.0 + an.global_basis.x * 3.5 + Vector3(0, 4.5, 0), a + Vector3(0, 1.0, 0))
	so.xp = 500
	so.abrir_menu()
	so.sel = 0  # (a oficina abre no mapa desde a §330; aqui, no conserto)
	await _segundos(0.4)
	await _tela("armas_menu")
	so.fechar_menu()
	# um estudo de nível 2, com tudo
	var l := _lugar_nivel(2)
	if l.is_empty():
		l = _lugar_nivel(1)
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
	await _segundos(1.2)
	so._comecar_estudo(so.lugar_perto())
	await _segundos(1.0)
	c.auto = true
	sa.auto = true
	# a aranha vai para um lado do lugar; os drones de apoio saem; três minas em volta
	var lado := an.global_basis.x.normalized()
	_mira_fixa = lp + lado * 16.0
	_atirando = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	sa.ordem("sonda_aranha")
	sa.ordem("sonda_apoio")
	var casa := an.global_position
	for k in 3:
		an.global_position = casa + lado * (k - 1) * 5.0 - fr * 2.0
		await get_tree().physics_frame
		sa.ordem("sonda_mina")
	an.global_position = casa
	_mira_fixa = Vector3.INF
	await _segundos(4.0)
	print("SONDA ARMAS: aranha %d a %d m do alvo; apoio %s; minas no chão %d" % [sa.aranha.estado,
		roundi(sa.aranha.global_position.distance_to(sa.aranha.alvo_chao)), [sa.apoios[0].estado, sa.apoios[1].estado], sa._minas.size()])
	await _vista("aranha_indo", sa.aranha.global_position + lado * 4.0 + Vector3(0, 2.5, 0) - fr * 3.0, sa.aranha.global_position)
	Engine.time_scale = 2.0
	var t0 := Time.get_ticks_msec()
	var foto_aranha := false
	var foto_apoio := false
	var foto_tela := false
	var foto_mira := false
	var mirando_t := -1.0
	var aranha_minima := 1.0
	while so.estado == ModoSonda.Drone.SAINDO or so.estado == ModoSonda.Drone.ESTUDANDO:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		var p := an.global_position
		var vivos := int(_sim.vivos())
		sa.auto_canhao = c.auto_mira.is_finite() and c.auto_mira.distance_to(p) > 12.0
		sa.auto_chama = int(_sim.contar(p - an.global_basis.z * 4.0, 5.0)) >= 2
		if int(_sim.contar(so.drone.global_position, 6.0)) >= 4 and sa.pulso_espera <= 0.0:
			sa.ordem("sonda_pulso")
		if sa.apoios[0].pode_sair() and sa.apoios[1].pode_sair() and vivos > 8:
			sa.ordem("sonda_apoio")
		# o morteiro: segura mirando no grupo mais denso, longe, e solta depois de meio segundo
		if mirando_t < 0.0 and sa.morteiros == SondaArmas.MORTEIROS and sa.morteiro_recarga <= 0.0 and sa._salva == 0 and vivos > 10:
			var denso: Vector3 = _sim.mais_denso(p, 90.0, 20.0, 6.0)
			if denso.is_finite():
				# na frente do grupo: ele vem para o lugar enquanto a salva voa
				_mira_fixa = denso + (lp - denso).normalized() * minf(denso.distance_to(lp) * 0.3, 12.0)
				sa.auto_morteiro = true
				mirando_t = 0.0
		elif mirando_t >= 0.0:
			mirando_t += dt
			if mirando_t >= 0.5 and not foto_mira:
				foto_mira = true
				Engine.time_scale = 1.0
				await _tela_olhando("armas_morteiro_mirando", _mira_fixa)
				Engine.time_scale = 2.0
			if mirando_t >= 0.6:
				sa.auto_morteiro = false
				_mira_fixa = Vector3.INF
				mirando_t = -1.0
		if sa.aranha.estado == AranhaGuarda.E.CRAVADA:
			aranha_minima = minf(aranha_minima, sa.aranha.vida / AranhaGuarda.VIDA)
		if not foto_aranha and sa.aranha.estado == AranhaGuarda.E.CRAVADA and sa.aranha.tiros > 20:
			foto_aranha = true
			Engine.time_scale = 1.0
			var ap := sa.aranha.global_position
			await _vista("aranha_cravada", ap + lado * 5.0 + Vector3(0, 3.0, 0) + (ap - lp).normalized() * 3.0, ap + Vector3(0, 0.4, 0))
			Engine.time_scale = 2.0
		if not foto_apoio and sa.apoios[0].estado == DroneApoio.E.LUTANDO and sa.apoios[0].tiros > 10:
			foto_apoio = true
			Engine.time_scale = 1.0
			var dp := sa.apoios[0].global_position
			await _vista("apoio_lutando", dp + Vector3(5.0, 2.0, 5.0), dp)
			Engine.time_scale = 2.0
		if not foto_tela and vivos > 20 and _perto_do_lugar(lp, 30.0) > 6:
			foto_tela = true
			Engine.time_scale = 1.0
			print("SONDA ARMAS: a horda chegou: %d vivos; fps %.1f" % [vivos, await _medir(2.0)])
			await _vista("armas_luta_de_cima", lp + Vector3(26.0, 28.0, 26.0), lp)
			await _tela_olhando("armas_tela_luta", lp)
			Engine.time_scale = 2.0
		if Time.get_ticks_msec() - t0 > 150000:
			print("SONDA ARMAS: o estudo não acabou em 150 s")
			break
	Engine.time_scale = 1.0
	_atirando = false
	sa.auto_canhao = false
	sa.auto_chama = false
	sa.auto_morteiro = false
	print("SONDA ARMAS: fim do estudo: estado %d, drone %d%%, corpo %d de %d, %d mortos no total" % [so.estado,
		roundi(so.drone.vida / so.drone.vida_max * 100.0), int(c.vida), int(c.vida_max), so.mortos()])
	print("SONDA ARMAS: munição que sobrou: balas %d, foguetes %d + %d, obuses %d, morteiros %d + %d, chama %.0f%% + %.1f s, aranha %d, apoio %s (a menor %d%%)" % [
		so.corpo.balas_estoque, so.corpo.foguetes, so.corpo.reserva_foguetes, sa.obuses, sa.morteiros, sa.reserva_morteiros,
		sa.tanque * 100.0, sa.reserva_chama, sa.aranha.balas, [sa.apoios[0].balas, sa.apoios[1].balas], roundi(sa.falta_municao() * 100.0)])
	print("SONDA ARMAS: canhão %d tiros, %d mortos; morteiro %d salvas, %d tubos, %d mortos; lança-chamas %d mortos" % [
		sa.tiros_canhao, c.mortos_canhao, sa.salvas, sa.morteiros_soltos, c.mortos_morteiro, sa.mortos_chama])
	print("SONDA ARMAS: minas %d soltas, %d estouradas, %d mortos; pulso %d vezes, %d mortos, %d jogados longe" % [
		sa.minas_soltas, sa.minas_estouradas, sa.mortos_mina, sa.pulsos, sa.mortos_pulso, sa.jogados_pulso])
	print("SONDA ARMAS: aranha estado %d, cravou %d vez(es), %d tiros, %d mortos, vida %d%% (a menor cravada %d%%)" % [
		sa.aranha.estado, sa.aranha.cravadas, sa.aranha.tiros, sa.aranha.mortos, roundi(sa.aranha.vida / AranhaGuarda.VIDA * 100.0), roundi(aranha_minima * 100.0)])
	for d in sa.apoios:
		print("SONDA ARMAS: drone de apoio %s: estado %d, %d tiros, %d mortos, energia %d%%, vida %d" % [
			"E" if d.lado < 0.0 else "D", d.estado, d.tiros, d.mortos, roundi(d.energia * 100.0), int(d.vida)])
	await _tela("armas_fim_estudo")
	if j.partida.fase == Partida.Fase.FIM:
		print("SONDA ARMAS: o drone caiu")
		j.fechar(1)
		return
	await _provas_de_perto()
	# a aranha volta e sobe; os drones de apoio voltam
	if sa.aranha.ativa():
		sa.ordem("sonda_aranha")
	for d in sa.apoios:
		d.voltar()
	t0 = Time.get_ticks_msec()
	while (sa.aranha.ativa() or sa.apoios[0].fora() or sa.apoios[1].fora()) and Time.get_ticks_msec() - t0 < 25000:
		await get_tree().process_frame
	print("SONDA ARMAS: voltaram? aranha %d (guardada %s), apoio %s, em %.1f s" % [sa.aranha.estado, sa.aranha.guardada(),
		[sa.apoios[0].estado, sa.apoios[1].estado], (Time.get_ticks_msec() - t0) / 1000.0])
	# a reposição no conserto: a aranha e um drone de apoio caídos, minas gastas
	if so.luta:
		_por_sonda(lp - de_onde * (ModoSonda.DESISTE + 20.0), lp - de_onde * 200.0)
		await _segundos(1.0)
	t0 = Time.get_ticks_msec()
	while so.luta and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	sa.aranha.cair()
	sa.apoios[0].cair()
	c.auto = false
	await _segundos(0.5)
	print("SONDA ARMAS: falta repor? %s (%s); minas %d" % [sa.falta_repor(), sa.resumo_repor(), sa.minas])
	c.vida = c.vida_max
	var por := so.pedir_conserto()
	print("SONDA ARMAS: conserto com o corpo inteiro: %s" % ("pedido" if por == "" else por))
	Engine.time_scale = 3.0
	t0 = Time.get_ticks_msec()
	var viu_carga := false
	while (so.manut != ModoSonda.Manut.NADA or sa.falta_repor()) and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
		if not viu_carga and so._carga_pronta():
			# o drone de carga com a caixa em cima da traseira (relatório §159)
			viu_carga = true
			Engine.time_scale = 1.0
			await _segundos(0.4)
			await _tela("armas_carga")
			Engine.time_scale = 3.0
	Engine.time_scale = 1.0
	print("SONDA ARMAS: drone de carga: desceu a caixa? %s; caixas entregues %d; voltando? %s" % [viu_carga, so.cargas, so._carga != null])
	print("SONDA ARMAS: depois do conserto: falta repor? %s; minas %d, aranha %d, apoio %s, reposições %d" % [sa.falta_repor(),
		sa.minas, sa.aranha.estado, [sa.apoios[0].estado, sa.apoios[1].estado], so.reposicoes])
	print("SONDA ARMAS: munição depois do conserto: balas %d, foguetes %d + %d, obuses %d, morteiros %d + %d, chama + %.0f s, aranha %d, apoio %s" % [
		so.corpo.balas_estoque, so.corpo.foguetes, so.corpo.reserva_foguetes, sa.obuses, sa.morteiros, sa.reserva_morteiros,
		sa.reserva_chama, sa.aranha.balas, [sa.apoios[0].balas, sa.apoios[1].balas]])
	await _segundos(0.5)
	await _tela("armas_reposto")
	print("SONDA ARMAS OK (%d fotos)" % _n)
	j.fechar(0)




## O que a luta não mostrou (a sonda mata longe): insetos soltos de perto para o lança-chamas, uma mina e o pulso.
func _provas_de_perto() -> void:
	var sa := so.armas
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_metralha = false
	c.auto_foguete = false
	c.auto_comando = Vector2.ZERO
	var fr := -an.global_basis.z.normalized()
	# o lança-chamas: doze na frente, a 6 m
	var p := an.global_position + fr * 6.0
	p.y = TerrenoTeste.altura(p.x, p.z)
	c.auto_mira = p + Vector3(0, 0.5, 0)
	var m0 := sa.mortos_chama
	_sim.soltar(12, p, 1.5, 0)
	await _segundos(0.3)
	sa.auto_chama = true
	# como um jogador: a mira no inseto mais perto (o bico do queixo vira atrás dela)
	var t1 := Time.get_ticks_msec()
	var foto := false
	while Time.get_ticks_msec() - t1 < 2600:
		await get_tree().physics_frame
		var alvo := _mais_perto(an.global_position, 10.0)
		if alvo.is_finite():
			c.auto_mira = alvo + Vector3(0, 0.3, 0)
		if not foto and Time.get_ticks_msec() - t1 > 700:
			foto = true
			await _tela("armas_chamas")
	sa.auto_chama = false
	print("SONDA ARMAS: lança-chamas de perto: %d mortos, tanque %d%%, vivos %d" % [sa.mortos_chama - m0, roundi(sa.tanque * 100.0), int(_sim.vivos())])
	await _segundos(1.0)
	# uma mina: solta, a sonda sai de cima, ela arma e seis chegam nela
	var e0 := sa.minas_estouradas
	sa.ordem("sonda_mina")
	var mina := (sa._minas.back()["no"] as Node3D).global_position
	an.global_position += fr * 14.0
	an.cravar()
	await _segundos(1.6)
	var lado := an.global_basis.x.normalized()
	_sim.soltar(6, mina + lado * 5.0, 1.0, 0)
	var t0 := Time.get_ticks_msec()
	while sa.minas_estouradas == e0 and Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
	print("SONDA ARMAS: mina: estourou? %s (%d estouradas, %d mortos por minas)" % [sa.minas_estouradas > e0, sa.minas_estouradas, sa.mortos_mina])
	await _segundos(1.5)
	# o pulso: dez em volta do drone guardado nas costas
	var d := so.drone.global_position
	var chao := Vector3(d.x, TerrenoTeste.altura(d.x, d.z), d.z)
	_sim.soltar(10, chao + lado * 3.5, 1.5, 0)
	await _segundos(0.4)
	var perto := int(_sim.contar(d, SondaArmas.PULSO_RAIO))
	sa.ordem("sonda_pulso")
	await get_tree().physics_frame
	await _tela("armas_pulso")
	print("SONDA ARMAS: pulso com %d perto: %d mortos, %d jogados longe; espera %d s" % [perto, sa.mortos_pulso, sa.jogados_pulso, ceili(sa.pulso_espera)])
	# a pancada e a metralhadora limpam o resto
	c.auto_pancada = true
	c.auto_metralha = true
	await _segundos(3.0)
	c.auto_metralha = false


# ---------------------------------------------------------------- o corpo novo pela câmera do jogo (relatório §232)

## Com `--corpo-novo`: a sonda quebra 40 m na frente do berço e o drone volta à base; fotos pela câmera do jogo (o
## mouse travado), no tempo de verdade: o corpo caído, o drone na base (1, 7, 13 e 18 s da obra, cada momento com a
## câmera reta, como fica no jogo, e olhando para baixo), o corpo novo e o drone entrando nele. Em
## tools/capturas/corpo_novo/.
func _corpo_novo_filme() -> void:
	_sim.limpar()
	await _hora(0.3)
	so.corpo.auto = true
	so.corpo.auto_comando = Vector2.ZERO
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/corpo_novo"))
	for f in DirAccess.get_files_at(ProjectSettings.globalize_path("res://tools/capturas/corpo_novo")):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("res://tools/capturas/corpo_novo/" + f))
	CameraSonda.fator_sens = 0.0  # o mouse em cima da janela do teste não gira a câmera
	var vaga: Vector3 = j.base.nave.vaga().origin
	_por_sonda(vaga + Vector3(0, 0, 40), vaga + Vector3(0, 0, 80))
	await _segundos(1.5)
	so.corpo.vida = 1.0
	so.corpo._mordido(10.0)
	await _segundos(1.0)
	await j.foto("corpo_novo/1_caiu")
	var t0 := Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.PARA_BASE and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	print("CORPO NOVO: o drone chegou à base em %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var n := 2
	var feito := 0.0
	for quando: float in [1.0, 7.0, 13.0, 18.0]:
		await _segundos(quando - feito)
		feito = quando
		for olhar: Array in [["reto", -0.12], ["baixo", -0.85]]:
			j.camera.yaw = PI
			j.camera.pitch = olhar[1]
			for f in 3:
				await get_tree().process_frame
			await j.foto("corpo_novo/%d_obra_%02ds_%s" % [n, int(quando), olhar[0]])
		n += 1
	j.camera.pitch = -0.12
	t0 = Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.NA_BASE and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	await _segundos(0.4)
	await j.foto("corpo_novo/%d_corpo_novo" % n)
	await _segundos(2.0)
	await j.foto("corpo_novo/%d_drone_entrando" % (n + 1))
	print("CORPO NOVO: pronto, drone estado %d, pilotando %s" % [so.estado, j.pilotando()])
	_proximo_fase = 0
	j.fechar(0)


# ---------------------------------------------------------------- o berço da sonda (relatório §230)

## Com `--berco`: o berço e a fábrica (relatório §230–§231). A vista do começo pela câmera do jogo, o berço de fora,
## a pétala da nave e a fábrica pela frente e por trás e a planta de cima; com `--maquetes`, também as da folha.
## (Antes:) O berço onde a sonda é montada: a visão do começo de hoje (a câmera do jogo, 8 m atrás e 4,3 m acima da sonda) e a
## de cada caminho da folha (`tools/rascunhos_berco.py`), com uma plataforma de mentira, cinza, onde a sonda ficaria;
## e a planta da base vista de cima. Em tools/capturas/berco/.
func _berco() -> void:
	_sim.limpar()
	await _hora(0.3)
	so.corpo.auto = true
	so.corpo.auto_comando = Vector2.ZERO
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/berco"))
	var nave: BaseNave = j.base.nave
	var fab: Node3D = nave.predios["fabrica"]["no"]
	var vaga := nave.vaga().origin
	var fora := Vector3(vaga.x - fab.global_position.x, 0, vaga.z - fab.global_position.z).normalized()
	var lado := fora.cross(Vector3.UP)
	print("BERCO: fábrica em %s, berço a %.1f m do meio dela, para fora %s" % [fab.global_position,
		Vector2(vaga.x - fab.global_position.x, vaga.z - fab.global_position.z).length(), fora])
	var cinza := StandardMaterial3D.new()
	cinza.albedo_color = Color(0.32, 0.33, 0.35)
	cinza.roughness = 0.8
	var laranja := StandardMaterial3D.new()
	laranja.albedo_color = Color(0.92, 0.45, 0.14)
	# hoje, e de fora
	await _berco_vista("hoje", vaga, fora)
	await _berco_fora("hoje_de_fora", vaga, fora, lado)
	# a pétala da nave virada para a fábrica e os silos, pela frente e por trás
	var np := nave.global_position
	await _berco_ver("fabrica_e_nave", np + Vector3(-6, 10, 42), np + Vector3(-17, 6, 2))
	await _berco_ver("fabrica_e_nave_atras", np + Vector3(-8, 12, -40), np + Vector3(-17, 7, 0))
	# as maquetes da folha (tools/rascunhos_berco.py), só com --maquetes
	if "--maquetes" in OS.get_cmdline_user_args():
		var escuro := StandardMaterial3D.new()
		escuro.albedo_color = Color(0.12, 0.13, 0.15)
		var giro := Basis(Vector3.UP, atan2(-fora.x, -fora.z))
		# A. o pátio aberto: a plataforma redonda, solta, 14 m para fora; os braços deitados dos lados
		var mock := Node3D.new()
		add_child(mock)
		var pa := vaga + fora * 14.0
		_berco_disco(mock, pa, 5.2, cinza, laranja)
		for s in [-1.0, 1.0]:
			var q: Vector3 = pa + lado * s * 6.4
			_berco_caixa(mock, Vector3(1.0, 0.5, 4.0), Transform3D(giro, Vector3(q.x, TerrenoTeste.altura(q.x, q.z) + 0.25, q.z)), escuro)
		await _berco_vista("a_patio", pa, fora)
		await _berco_fora("a_patio_de_fora", pa, fora, lado)
		mock.queue_free()
		# B. o casulo que abre: a plataforma com quatro pétalas, 14 m para fora; abertas no começo, meio fechadas de fora
		for ang in [0.0, 62.0]:
			mock = Node3D.new()
			add_child(mock)
			_berco_disco(mock, pa, 4.4, cinza, laranja)
			var y0 := TerrenoTeste.altura(pa.x, pa.z) + 0.2
			for k2 in 4:
				var o := fora.rotated(Vector3.UP, k2 * PI * 0.5)
				var t := o.cross(Vector3.UP)
				var zd := (o * cos(deg_to_rad(ang)) + Vector3.UP * sin(deg_to_rad(ang))).normalized()
				var b := Basis(t, zd.cross(t), zd)
				var dobra := Vector3(pa.x, y0, pa.z) + o * 4.7
				_berco_caixa(mock, Vector3(5.6, 0.22, 5.0), Transform3D(b, dobra + zd * 2.5), cinza if k2 > 0 else laranja)
			if ang == 0.0:
				await _berco_vista("b_casulo", pa, fora)
			else:
				await _berco_fora("b_casulo_de_fora", pa, fora, lado)
			mock.queue_free()
		# C. o berço que gira: 10 m para fora, montada virada para a base; o disco gira e ela sai
		mock = Node3D.new()
		add_child(mock)
		var pc := vaga + fora * 10.0
		_berco_disco(mock, pc, 4.6, cinza, laranja)
		for s in [-1.0, 1.0]:
			var q: Vector3 = pc + lado * s * 5.6
			_berco_caixa(mock, Vector3(0.7, 4.2, 0.7), Transform3D(giro, Vector3(q.x, TerrenoTeste.altura(q.x, q.z) + 2.1, q.z)), laranja)
		await _berco_vista("c_gira_comeco", pc, -fora)
		await _berco_vista("c_gira_depois", pc, fora)
		await _berco_fora("c_gira_de_fora", pc, fora, lado)
		mock.queue_free()
	# a planta: de cima, a fábrica embaixo e a saída do berço para cima
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 90.0
	var centro := nave.global_position.lerp(vaga, 0.5)
	cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, fora), centro + Vector3.UP * 120.0)
	cam.far = 400.0
	cam.make_current()
	for i in 6:
		await get_tree().process_frame
	await j.foto("berco/planta")
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	print("BERCO: planta com %.0f m de lado, no meio entre a nave e o berço; a saída do berço para cima" % cam.size)
	_proximo_fase = 0
	j.fechar(0)


func _berco_ver(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	await j.foto("berco/%s" % nome)


## A sonda em `p`, olhando para `fora`, e a foto pela câmera do jogo, já assentada atrás dela.
func _berco_vista(nome: String, p: Vector3, fora: Vector3, no_alto := false) -> void:
	var an := so.corpo.andador
	if not no_alto:
		p.y = TerrenoTeste.altura(p.x, p.z)
	an.global_transform = Transform3D(Basis(Vector3.UP, atan2(-fora.x, -fora.z)), p)
	an.vel = Vector3.ZERO
	an.cravar()
	j.camera.yaw = atan2(-fora.x, -fora.z)
	j.camera.pitch = -0.12
	j.camera.cam.make_current()
	await _segundos(2.5)
	await j.foto("berco/%s" % nome)


## A mesma plataforma vista de fora, de três quartos, com a fábrica atrás.
func _berco_fora(nome: String, p: Vector3, fora: Vector3, lado: Vector3) -> void:
	var de := p + fora * 22.0 + lado * 16.0
	de.y = TerrenoTeste.altura(de.x, de.z) + 12.0
	cam.global_position = de
	cam.look_at(p + Vector3.UP * 3.0 - fora * 6.0, Vector3.UP)
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	await j.foto("berco/%s" % nome)


func _berco_disco(pai: Node3D, p: Vector3, r: float, cor: Material, aro: Material) -> void:
	var y := TerrenoTeste.altura(p.x, p.z)
	for d: Array in [[r + 0.3, 0.1, aro], [r, 0.16, cor]]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[0]
		c.height = d[1]
		c.radial_segments = 48
		mi.mesh = c
		mi.material_override = d[2]
		pai.add_child(mi)
		mi.global_position = Vector3(p.x, y + float(d[1]) * 0.5, p.z)


func _berco_caixa(pai: Node3D, tam: Vector3, xf: Transform3D, cor: Material) -> void:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var forma := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = tam
	forma.shape = bs
	corpo.add_child(forma)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = cor
	corpo.add_child(mi)
	pai.add_child(corpo)
	corpo.global_transform = xf


# ---------------------------------------------------------------- a nave fechada (relatório §229)

## A nave da base fechada, sozinha, num mundo à parte com o fundo transparente: as vistas para a folha da órbita do
## menu (`tools/rascunhos_orbita.py`), em tools/capturas/nave_fechada/.
func _nave_fechada() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1200, 1200)
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.75)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-30.0, -35.0, 0.0)
	sol.light_energy = 1.5
	sol.shadow_enabled = true
	sv.add_child(sol)
	var nave: Node3D = BaseNave.NAVE.instantiate()
	sv.add_child(nave)
	Andador.vestir(nave, Transform3D.IDENTITY)
	BaseNave.fechar(nave)
	var caixa := AABB()
	var primeira := true
	for mi: MeshInstance3D in nave.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var c := mi.global_transform * mi.get_aabb()
		caixa = c if primeira else caixa.merge(c)
		primeira = false
	print("NAVE FECHADA: %.1f x %.1f x %.1f m, de %.1f a %.1f m de altura" % [caixa.size.x, caixa.size.z, caixa.size.y, caixa.position.y, caixa.end.y])
	var meio := caixa.get_center()
	var r := caixa.size.length() * 0.5
	var cam := Camera3D.new()
	cam.fov = 30.0
	sv.add_child(cam)
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/nave_fechada")
	DirAccess.make_dir_recursive_absolute(pasta)
	var d := r / tan(deg_to_rad(15.0)) * 1.05
	for v: Array in [["lado", Vector3(0, 0.05, 1)], ["tres_quartos", Vector3(0.75, 0.35, 0.8)], ["de_baixo", Vector3(0.6, -0.55, 0.7)],
			["de_cima", Vector3(0.15, 1.0, 0.25)], ["costas", Vector3(-0.2, 0.15, -1)]]:
		cam.look_at_from_position(meio + (v[1] as Vector3).normalized() * d, meio, Vector3.UP if absf((v[1] as Vector3).normalized().y) < 0.9 else Vector3.FORWARD)
		for i in 3:
			await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		var caminho := pasta.path_join("%s.png" % v[0])
		print("FOTO %s %s" % [caminho, "ok" if img.save_png(caminho) == OK else "erro"])
	_proximo_fase = 0
	j.fechar(0)


# ---------------------------------------------------------------- a sonda se suja (relatório §227)

## A sujeira: as fotos da sonda limpa, com barro, com gosma e com os dois (as mesmas duas vistas); depois, 12 s
## andando (quanto barro pegou), um bando esmagado (quanta gosma) e, se o planeta tem água, 5 s num lago.
func _sujeira() -> void:
	var c := so.corpo
	var an := c.andador
	_sim.limpar()
	await _hora(0.3)
	c.auto = true
	c.auto_comando = Vector2.ZERO
	var m := TerrenoTeste.mundo()
	var fr := -an.global_basis.z.normalized()
	var p0 := an.global_position + fr * 40.0
	_por_sonda(p0, p0 + fr * 10.0)
	await _segundos(1.0)
	var a := an.global_position
	fr = -an.global_basis.z.normalized()
	var lado := an.global_basis.x.normalized()
	for estado in [["limpa", 0.0, 0.0], ["barro_meio", 0.45, 0.0], ["barro_todo", 1.0, 0.0], ["gosma", 0.0, 0.7], ["as_duas", 0.8, 0.6]]:
		c.barro = estado[1]
		c.gosma = estado[2]
		await get_tree().physics_frame
		await get_tree().physics_frame
		await _vista("sujeira_%s_lado" % estado[0], a + lado * 6.5 + fr * 2.5 + Vector3.UP * 2.4, a + Vector3.UP * 1.2)
		await _vista("sujeira_%s_perto" % estado[0], a + lado * 3.2 + fr * 3.4 + Vector3.UP * 1.1, a + Vector3.UP * 0.7 + fr * 1.2)
	# andando: 12 s em frente
	c.barro = 0.0
	c.gosma = 0.0
	c._sujo_de = Vector3.INF
	await get_tree().physics_frame
	var de := an.global_position
	c.auto_comando = Vector2(0, 1)
	await _segundos(12.0)
	c.auto_comando = Vector2.ZERO
	var andou := Vector2(an.global_position.x - de.x, an.global_position.z - de.z).length()
	print("SONDA SUJEIRA: %s (%s): andou %.0f m em 12 s e pegou %.3f de barro (900 m num bioma comum até 1)" % [m.nome, m.bioma, andou, c.barro])
	# esmagando: dez rastejadores embaixo, andando por cima
	var g0 := c.gosma
	var p0m := c.mortos_pisao
	fr = -an.global_basis.z.normalized()
	_sim.soltar(12, an.global_position + fr * 4.0, 2.0, 5)
	c.auto_comando = Vector2(0, 1)
	await _segundos(5.0)
	c.auto_comando = Vector2.ZERO
	print("SONDA SUJEIRA: %d esmagados e %d de vida perdida: a gosma foi de %.3f a %.3f" % [c.mortos_pisao - p0m, int(c.vida_max - c.vida), g0, c.gosma])
	_sim.limpar()
	# a água: um lago perto, se houver
	var agua := Vector3.INF
	for raio in [25.0, 45.0, 80.0, 140.0, 220.0, 320.0, 450.0]:
		for k in 36:
			var ang := k * TAU / 36.0
			var p: Vector3 = an.global_position + Vector3(sin(ang), 0, cos(ang)) * float(raio)
			if m.agua(p.x, p.z) > -INF and m.agua_nivel - m.altura(p.x, p.z) > 0.3:
				agua = Vector3(p.x, m.agua_nivel, p.z)
				break
		if agua.is_finite():
			break
	if not agua.is_finite():
		print("SONDA SUJEIRA: este planeta não tem água aberta")
	else:
		c.barro = 0.8
		c.gosma = 0.6
		_por_sonda(agua, agua + fr * 10.0)
		c._sujo_de = Vector3.INF
		await _segundos(5.0)
		print("SONDA SUJEIRA: 5 s com os pés na água: barro 0,80 -> %.2f, gosma 0,60 -> %.2f" % [c.barro, c.gosma])
		var b := an.global_position
		await _vista("sujeira_lavando", b + an.global_basis.x.normalized() * 7.0 + Vector3.UP * 2.6, b + Vector3.UP * 1.0)
	_proximo_fase = 0
	j.fechar(0)


# ---------------------------------------------------------------- um ponto do medidor (relatório §226)

## A sonda no ponto que o medidor anotou (`x,z,rumo`, o rumo como a bússola): as fotos dali e de cima, o que há de
## sólido perto (a altura das formas acima do chão) e oito saídas de 3 s, cada uma com quanto andou e os esbarrões.
func _ponto(texto: String) -> void:
	var v := texto.split(",")
	var c := so.corpo
	var an := c.andador
	var p := Vector3(float(v[0]), 0.0, float(v[1]))
	p.y = TerrenoTeste.altura(p.x, p.z)
	var rumo := deg_to_rad(float(v[2]) if v.size() > 2 else 0.0)
	_sim.limpar()
	c.auto = true
	c.auto_comando = Vector2.ZERO
	var colocar := func() -> void:
		an.global_transform = Transform3D(Basis(Vector3.UP, -rumo), p)
		an.vel = Vector3.ZERO
		an.cravar()
		c._livre = Vector3.INF
	colocar.call()
	await _segundos(1.0)
	# o lugar mais perto e as formas sólidas a até 8 m: a altura delas acima do chão
	for l in j.planeta.lugares:
		var lp: Vector3 = l["pos"]
		if Vector2(lp.x - p.x, lp.z - p.z).length() < 60.0:
			print("SONDA PONTO: %s (%s) a %.1f m" % [l["nome"], l["tipo"], Vector2(lp.x - p.x, lp.z - p.z).length()])
	var q := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 8.0
	q.shape = bola
	q.collision_mask = 1 | 2
	q.transform = Transform3D(Basis(), p + Vector3.UP * 2.0)
	for h in an.get_world_3d().direct_space_state.intersect_shape(q, 16):
		var col := h.get("collider") as Node
		if col == null or col.is_class("Terrain3D"):
			continue
		var baixo := INF
		var alto := -INF
		var n := 0
		for cs in col.find_children("*", "CollisionShape3D", true, false):
			var forma := (cs as CollisionShape3D).shape
			if forma is ConcavePolygonShape3D:
				var xf := (cs as CollisionShape3D).global_transform
				var f := (forma as ConcavePolygonShape3D).get_faces()
				for i in f.size():
					var w := xf * f[i]
					if Vector2(w.x - p.x, w.z - p.z).length() < 6.0:
						var acima := w.y - TerrenoTeste.altura_rapida(w.x, w.z)
						baixo = minf(baixo, acima)
						alto = maxf(alto, acima)
						n += 1
		print("SONDA PONTO: sólido %s (%s): %d vértices a até 6 m, de %.2f a %.2f m acima do chão" % [col.name, col.get_parent().name if col.get_parent() else "", n, baixo, alto])
	# no que o casco esbarra ali (as esferas do `Pilotagem._bate`)
	var qb := PhysicsShapeQueryParameters3D.new()
	var esf := SphereShape3D.new()
	esf.radius = Pilotagem.COLISAO
	qb.shape = esf
	qb.collision_mask = 1 | 2
	for ponto in c._pontos_colisao:
		var centro := an.global_transform * ponto
		qb.transform = Transform3D(Basis(), centro)
		for h in an.get_world_3d().direct_space_state.intersect_shape(qb, 8):
			var col: Object = h.get("collider")
			var nome := "sem nó (rid %s)" % h.get("rid") if col == null else "%s %s" % [col.get_class(), (col as Node).get_path() if col is Node else ""]
			var fundo := centro.y - Pilotagem.COLISAO - TerrenoTeste.altura(centro.x, centro.z)
			print("SONDA PONTO: a esfera em %s (fundo a %.2f m do chão) encosta em %s, forma %d" % [centro.snapped(Vector3.ONE * 0.1), fundo, nome, int(h.get("shape"))])
	# a barriga de verdade (as malhas do casco, sem as patas) e o topo do que há embaixo dela
	var barriga := INF
	var pernas: Array[Node] = []
	for pt in an.patas:
		pernas.append(pt.quadril)
	var baixas := []
	for mi: MeshInstance3D in an.casco.find_children("*", "MeshInstance3D", true, false):
		var da_perna := false
		for q0 in pernas:
			if q0.is_ancestor_of(mi):
				da_perna = true
		if da_perna or not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.get_aabb()
		baixas.append([b.position.y - p.y, mi.name])
		barriga = minf(barriga, b.position.y)
	baixas.sort()
	print("SONDA PONTO: a barriga do casco a %.2f m do chão (as mais baixas: %s); as esferas descem até %.2f m" % [barriga - p.y, baixas.slice(0, 6), Pilotagem.CASCO_ALTO - Pilotagem.COLISAO])
	var topo := -INF
	var onde_topo := Vector3.ZERO
	for ix in range(-6, 7):
		for iz in range(-6, 7):
			var x := p + Vector3(ix * 0.5, 0, iz * 0.5)
			var rq := PhysicsRayQueryParameters3D.create(x + Vector3.UP * 6.0, x - Vector3.UP * 2.0, 1 | 2)
			var hit := an.get_world_3d().direct_space_state.intersect_ray(rq)
			if hit.is_empty() or (hit["collider"] as Object).is_class("Terrain3D"):
				continue
			var acima := (hit["position"] as Vector3).y - TerrenoTeste.altura(x.x, x.z)
			if acima > topo:
				topo = acima
				onde_topo = hit["position"]
	print("SONDA PONTO: o mais alto sólido a até 3 m: %.2f m acima do chão em %s" % [topo, onde_topo.snapped(Vector3.ONE * 0.1)])
	var fr := -an.global_basis.z.normalized()
	var lado := an.global_basis.x.normalized()
	await _vista("ponto_de_lado", p + lado * 9.0 - fr * 4.0 + Vector3.UP * 4.0, p + Vector3.UP * 1.0)
	await _vista("ponto_de_frente", p + fr * 9.0 + lado * 2.0 + Vector3.UP * 3.5, p + Vector3.UP * 1.0)
	await _vista("ponto_de_cima", p + Vector3.UP * 22.0 + fr * 0.1, p)
	# oito saídas de 3 s
	for k in 8:
		colocar.call()
		await get_tree().physics_frame
		await get_tree().physics_frame
		var e0 := c.esbarroes
		var ang := k * TAU / 8.0
		c.auto_comando = Vector2(sin(ang), cos(ang))
		await _segundos(3.0)
		c.auto_comando = Vector2.ZERO
		var d := an.global_position - p
		print("SONDA PONTO: saída %d (%d°): andou %.1f m, %d esbarrões, casco a %.2f m do chão" % [k, roundi(rad_to_deg(ang)),
			Vector2(d.x, d.z).length(), c.esbarroes - e0, an.global_position.y - TerrenoTeste.altura(an.global_position.x, an.global_position.z)])
	_proximo_fase = 0
	j.fechar(0)


# ---------------------------------------------------------------- a descarga e o pisão (relatório §225)

## O bando colado na sonda: quantos estão a até `r` m de `a`, por espécie.
func _colados(a: Vector3, r: float) -> Dictionary:
	var conta := {}
	for i in (_sim.perto(a, r, 200) as PackedInt32Array):
		var e := int(_sim.especie(i))
		conta[e] = int(conta.get(e, 0)) + 1
	return conta


func _vivos3() -> String:
	return "corredores %d, rastejadores %d, couraçados %d" % [_sim.vivos_especie(0), _sim.vivos_especie(5), _sim.vivos_especie(3)]


## A descarga (□) com o bando colado, vista de lado e pela câmera do jogo; depois, a sonda anda por cima de uma
## fila de corredores e rastejadores (o pisão). As armas ficam caladas: só a descarga e os pés.
func _descarga() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	var fr := -an.global_basis.z.normalized()
	var p0 := an.global_position + fr * 45.0
	_por_sonda(p0, p0 + fr * 10.0)
	await _segundos(1.0)
	for vez in (0 if "--so-pisao" in OS.get_cmdline_user_args() else 2):
		var a := an.global_position
		fr = -an.global_basis.z.normalized()
		var lado := an.global_basis.x.normalized()
		_sim.limpar()
		c.vida = c.vida_max
		c.pancada_espera = 0.0
		for e in [[10, 0], [10, 5], [2, 3]]:
			_sim.soltar(e[0], a, 3.5, e[1])
		await _segundos(2.0)
		var vida0 := c.vida
		var col0 := _colados(a, 3.6)
		var perto0 := int(_sim.contar(a, Num.DESCARGA_RAIO))
		print("SONDA DESCARGA %d: antes: %s; colados (≤3,6 m) %s; no raio %d; vida %d" % [vez + 1, _vivos3(), col0, perto0, int(vida0)])
		if vez == 0:
			cam.global_position = a + lado * 9.0 - fr * 5.0 + Vector3.UP * 6.5
			cam.look_at(a + Vector3.UP * 0.9, Vector3.UP)
			cam.make_current()
		else:
			j.camera.cam.make_current()
			await _segundos(0.6)
			_n += 1
			await j.foto("sonda/%02d_descarga_pronta" % _n)  # (o raio no ícone da sonda, embaixo à esquerda: relatório §226)
		await get_tree().process_frame
		var m0 := c.mortos_pancada
		var j0 := c.jogados_pancada
		c.auto_pancada = true
		var t0 := Time.get_ticks_msec()
		while c.jogados_pancada == j0 and c.mortos_pancada == m0 and Time.get_ticks_msec() - t0 < 1500:
			await get_tree().process_frame
		_n += 1
		await j.foto("sonda/%02d_descarga_%s" % [_n, "de_lado" if vez == 0 else "jogo"])
		print("SONDA DESCARGA %d: %d mortos, %d no choque; cravada %.2f s" % [vez + 1, c.mortos_pancada - m0, c.jogados_pancada - j0, c._cravada])
		await _segundos(0.35)
		_n += 1
		await j.foto("sonda/%02d_descarga_%s_depois" % [_n, "de_lado" if vez == 0 else "jogo"])
		var ja := 0.35
		for t in [0.6, 1.5, 3.0]:
			await _segundos(t - ja)
			ja = t
			print("SONDA DESCARGA %d: +%.1f s: colados %s, no raio %d" % [vez + 1, t, _colados(a, 3.6), int(_sim.contar(a, Num.DESCARGA_RAIO))])
		print("SONDA DESCARGA %d: depois: %s; a sonda perdeu %d de vida em 3 s; espera %d s" % [vez + 1, _vivos3(), int(vida0 - c.vida), ceili(c.pancada_espera)])
		var p1 := an.global_position + lado * 25.0
		_por_sonda(p1, p1 + fr * 10.0)
		await _segundos(0.8)
	# o pisão contra a metralhadora: o mesmo bando denso de 30 corredores e 10 rastejadores a 9 m na frente, três
	# vezes: a sonda passa por cima com o pé de antes (40 em 1,1 m), com o de agora, e parada atirando; e uma quarta
	# com o bando a 35 m, atirando enquanto ele vem
	for jeito in ["pisão de antes", "pisão de agora", "parada atirando", "atirando de longe"]:
		_sim.limpar()
		var p2 := an.global_position + an.global_basis.x.normalized() * 30.0
		_por_sonda(p2, p2 + fr * 10.0)
		await _segundos(0.6)
		c.vida = c.vida_max
		c.pisao = Vector2(1.1, 40.0) if jeito == "pisão de antes" else Vector2(Num.ANDADOR_PISAO_RAIO, Num.ANDADOR_PISAO_DANO)
		var a := an.global_position
		fr = -an.global_basis.z.normalized()
		var longe := 35.0 if jeito == "atirando de longe" else 9.0
		_sim.soltar(30, a + fr * longe, 2.5, 0)
		_sim.soltar(10, a + fr * longe, 2.5, 5)
		await _segundos(0.3)
		var v0 := int(_sim.vivos())
		var p0m := c.mortos_pisao
		if "atirando" in jeito:
			c.auto_metralha = true
		else:
			c.auto_comando = Vector2(0, 1)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 6000:
			if "atirando" in jeito:
				var alvo := _mais_perto(an.global_position, 45.0)
				if alvo.is_finite():
					c.auto_mira = alvo + Vector3(0, 0.3, 0)
			await get_tree().process_frame
		c.auto_comando = Vector2.ZERO
		c.auto_metralha = false
		print("SONDA PISÃO: %s: %d de 40 mortos em 6 s (%d pelos pés); a sonda perdeu %d de vida" % [jeito,
			v0 - int(_sim.vivos()), c.mortos_pisao - p0m, int(c.vida_max - c.vida)])
	c.pisao = Vector2(Num.ANDADOR_PISAO_RAIO, Num.ANDADOR_PISAO_DANO)
	_sim.limpar()
	_proximo_fase = 0
	j.fechar(0)


# ---------------------------------------------------------------- o dia e a noite (relatório §161)

## Muda a hora e espera o céu se refazer (ele se refaz aos poucos, em vários quadros).
func _hora(h: float) -> void:
	so.dia_noite.hora = h
	so.dia_noite.aplicar()
	await _segundos(1.5)


func _noite() -> void:
	var dn := so.dia_noite
	var conta := {"sempre": 0, "dia": 0, "noite": 0}
	for l in j.planeta.lugares:
		conta[String(l.get("quando", "sempre"))] += 1
	print("SONDA NOITE: %d lugares: %s; a noite começa em %d s; %s" % [j.planeta.lugares.size(), conta, roundi(dn.falta_virar()), dn.texto()])
	# o lugar da noite mais perto da base, e onde a sonda fica para vê-lo
	var ln := {}
	var dm := INF
	for l in j.planeta.lugares:
		var d := Vector2(l["pos"].x, l["pos"].z).length()
		if String(l.get("quando", "")) == "noite" and d < dm:
			dm = d
			ln = l
	if ln.is_empty():
		print("SONDA NOITE: nenhum lugar da noite")
		j.fechar(1)
		return
	var lp: Vector3 = ln["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * 30.0, lp)
	# o céu em quatro horas, da mesma vista
	var fps_dia := 0.0
	var fps_noite := 0.0
	for h in [[0.3, "meio_dia"], [0.585, "por_do_sol"], [0.63, "anoitecendo"], [0.8, "meia_noite"]]:
		await _hora(float(h[0]))
		if String(h[1]) == "meio_dia":
			fps_dia = await _medir(3.0)
		elif String(h[1]) == "meia_noite":
			fps_noite = await _medir(3.0)
		print("SONDA NOITE: hora %.3f (%s): luz %.2f, sol %.2f, holofote %s, o lugar da noite aberto? %s, o mais perto: %s" % [
			dn.hora, dn.texto(), dn.luz, j.sol.light_energy, dn._holofote.visible if is_instance_valid(dn._holofote) else "?",
			so.aberto(ln), String(so.lugar_mais_perto().get("nome", "nenhum"))])
		await _tela("ceu_%s" % h[1])
	print("SONDA NOITE: fps ao meio-dia %.1f, à meia-noite %.1f (com as luzes)" % [fps_dia, fps_noite])
	# o lugar da noite, de perto, brilhando
	await _vista("lugar_da_noite", lp - de_onde * 14.0 + Vector3(0, 5.0, 0), lp + Vector3(0, 1.5, 0))
	# um bando: a sonda num lugar aberto do mapa, longe da base, atirando sozinha
	var pb := lp - de_onde * 40.0
	if Vector2(pb.x, pb.z).length() < BandoNoite.BASE_LIVRE + 10.0:
		pb = de_onde * (BandoNoite.BASE_LIVRE + 30.0)
	_por_sonda(pb, pb + de_onde.rotated(Vector3.UP, 1.2) * 50.0)
	await _segundos(1.0)
	print("SONDA NOITE: pode vir bando? %s (a %d m da base, nível %d)" % [so.bando.pode(), roundi(Vector2(pb.x, pb.z).length()), so.bando.nivel_aqui()])
	var mortos0 := so.mortos()
	var vida0 := so.corpo.vida
	so.bando.soltar()
	_atirando = true
	so.corpo.auto = true
	var t0 := Time.get_ticks_msec()
	var foto_bando := false
	var conta_t := 0.0
	while so.bando.ativo and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		if (Time.get_ticks_msec() - t0) / 1000.0 >= conta_t:
			conta_t += 1.0
			var cp := so.corpo.andador.global_position
			print("SONDA NOITE: %.0f s: vivos %d, na fila %d, a 90 m %d, a 30 m do ninho %d, o mais perto a %.0f m" % [conta_t - 1.0, _sim.vivos(), _sim.na_fila(),
				_sim.contar(cp, 90.0), _sim.contar(so.bando._de, 30.0), cp.distance_to(_sim.mais_perto(cp, 300.0))])
		if not foto_bando and int(_sim.contar(so.corpo.andador.global_position, 28.0)) >= 3:
			foto_bando = true
			print("SONDA NOITE: o bando chegou em %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
			await _tela("bando_no_escuro")
	_atirando = false
	so.corpo.auto = false
	so.corpo.auto_metralha = false
	print("SONDA NOITE: o bando: %d insetos, %d mortos, corpo %d -> %d, ativo %s, em %.1f s; bandos %d" % [so.bando.insetos, so.mortos() - mortos0,
		int(vida0), int(so.corpo.vida), so.bando.ativo, (Time.get_ticks_msec() - t0) / 1000.0, so.bando.bandos])
	if so.bando.ativo:
		so.bando.terminar("o bot")
	await _segundos(2.0)
	if "--bando" in OS.get_cmdline_user_args():
		j.fechar(0)
		return
	# de dia, o lugar da noite fecha; de noite, abre e rende mais
	await _hora(0.3)
	_por_sonda(lp - de_onde * 20.0, lp)
	await _segundos(0.8)
	print("SONDA NOITE: de dia, perto do lugar da noite: pode soltar o drone? %s; dica: %s" % [not so.lugar_perto().is_empty(),
		String(so.lugar_fechado_perto(ModoSonda.PERTO + 30.0).get("nome", "nenhuma"))])
	await _tela("lugar_da_noite_de_dia")
	await _hora(0.66)
	so.corpo.vida = so.corpo.vida_max
	so.drone.vida_max = 99999.0  # (o bot só quer ver a experiência; sem melhorias, o drone cai no nível 3)
	so.drone.vida = so.drone.vida_max
	var xp0 := so.xp_total
	if not await _estudo(ln, false):
		return
	print("SONDA NOITE: estudo do lugar da noite (nível %d): +%d de experiência (o nível × 100 = %d)" % [so.nivel, so.xp_total - xp0, so.nivel * ModoSonda.XP_NIVEL])
	print("SONDA NOITE OK (%d fotos)" % _n)
	j.fechar(0)


# ---------------------------------------------------------------- o arquivo da Terra (P4, relatório §163)

func _arquivo() -> void:
	print("SONDA ARQUIVO: %s; começa com %d espécies, projetos %s, %d sonda(s), %d planeta(s)" % [ArquivoTerra.caminho,
		ArquivoTerra.especies_lidas(), ArquivoTerra.dados["projetos"], int(ArquivoTerra.dados["sondas"]), ArquivoTerra.planetas().size()])
	so.drone.vida_max = 99999.0  # (o bot quer ver o arquivo, não perder o drone)
	so.drone.vida = so.drone.vida_max
	so.abrir_menu()
	so.sel = 0  # (a oficina abre no mapa desde a §330; aqui, no conserto)
	await _segundos(0.4)
	await _tela("arquivo_menu_fechado")
	so.fechar_menu()
	# 1. um estudo de nível 1: a horda traz espécies desconhecidas; o primeiro estudo do tipo abre o projeto dele (o
	# mais perto com projeto; desde a §194 o de nível 1 pode ser uma pergunta sem projeto)
	var l := _lugar_nivel(1)
	var perto_pj := INF
	for x in j.planeta.lugares:
		var dx := Vector2(x["pos"].x, x["pos"].z).length()
		if not ArquivoTerra.projeto_do_tipo(String(x["tipo"])).is_empty() and so.aberto(x) and dx < perto_pj:
			perto_pj = dx
			l = x
	if l.is_empty():
		print("SONDA ARQUIVO: nenhum lugar de nível 1")
		j.fechar(1)
		return
	var tipo := String(l["tipo"])
	var pj := ArquivoTerra.projeto_do_tipo(tipo)
	await _estudo_arquivo(l, "arquivo_horda_desconhecida")
	print("SONDA ARQUIVO: estudo de %s (%s): lugares %s; o projeto %s abriu? %s; desta partida %s" % [l["nome"], tipo, ArquivoTerra.dados["lugares"],
		pj["id"], ArquivoTerra.projeto_aberto(String(pj["id"])), so.projetos_abertos])
	# 2. a horda morta, o projeto no menu e uma carcaça desconhecida lida pelo drone
	var lp: Vector3 = l["pos"]
	_atirando = true
	so.corpo.auto = true
	var t0 := Time.get_ticks_msec()
	while int(_sim.contar(lp, 90.0)) + int(_sim.na_fila()) > 0 and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	_atirando = false
	so.corpo.auto_metralha = false
	so.corpo.auto = false
	var q: PackedFloat32Array = _sim.carcacas_perto(lp, 60.0)
	var carc := Vector3.INF
	var esp := -1
	for i in range(0, q.size() - 3, 4):
		var e := int(q[i + 3])
		if ArquivoTerra.tem_especie(e) or (esp == EnxameNo.CORREDOR and e != EnxameNo.CORREDOR):
			continue  # (o corredor primeiro: é ele que volta no estudo seguinte)
		carc = Vector3(q[i], q[i + 1], q[i + 2])
		esp = e
	print("SONDA ARQUIVO: a horda acabou em %.1f s (vivos %d); %d carcaças perto do lugar; a escolhida: %s" % [(Time.get_ticks_msec() - t0) / 1000.0,
		int(_sim.vivos()), q.size() / 4, EnxameNo.NOMES[esp] if esp >= 0 else "nenhuma"])
	if esp < 0:
		j.fechar(1)
		return
	await _segundos(1.0)  # (a horda acabou: a luta também, e o menu abre)
	var k_pj := 0
	for k in ArquivoTerra.PROJETOS.size():
		if ArquivoTerra.PROJETOS[k]["id"] == pj["id"]:
			k_pj = k
	so.xp += 300  # (um estudo de nível 1 não paga um projeto)
	so.abrir_menu()
	so.sel = ModoSonda.MELHORIAS.size() + 1 + k_pj
	await _segundos(0.4)
	await _tela("arquivo_menu_projeto")
	var xp0 := so.xp
	so.comprar()
	var comprou := so.pendentes.has(String(pj["id"]))
	print("SONDA ARQUIVO: comprou o projeto %s? %s (experiência %d -> %d)" % [pj["id"], comprou, xp0, so.xp])
	so.sel = ModoSonda.MELHORIAS.size() + 1 + (k_pj + 1) % ArquivoTerra.PROJETOS.size()
	var xp1 := so.xp
	so.comprar()
	print("SONDA ARQUIVO: um projeto fechado se compra? %s" % ("sim" if so.xp != xp1 else "não"))
	so.fechar_menu()
	so.pendentes.erase(String(pj["id"]))  # (desfaz a compra: o bot confere cada projeto direto, abaixo)
	so.xp = xp0 - 300
	# o efeito de cada projeto, instalado direto (como as armas do `--armas`)
	var c := so.corpo
	var antes := [c.vida_max, so.drone.vida_max, c.dano_bala, c.mordida_parte, so._solda()]
	for p: Dictionary in ArquivoTerra.PROJETOS:
		so.compradas.append(String(p["id"]))
		so._aplicar(String(p["id"]))
	print("SONDA ARQUIVO: os seis projetos: corpo %d -> %d, drone +%d, bala %.2f -> %.2f, mordida %.2f -> %.2f, conserto %.1fx -> %.1fx" % [
		antes[0], c.vida_max, roundi(so.drone.vida_max - float(antes[1])), antes[2], c.dano_bala, antes[3], c.mordida_parte, antes[4], so._solda()])
	var de := carc + (Vector3(lp.x - carc.x, 0, lp.z - carc.z).normalized() * -8.5)
	_por_sonda(de, carc)
	j.camera.pitch = -0.35
	await _segundos(0.8)
	print("SONDA ARQUIVO: perto da carcaça: lugar perto? %s; a dica: %s" % [not so.lugar_perto().is_empty(), so._carcaca])
	await _tela("arquivo_carcaca_dica")
	var ev := InputEventAction.new()
	ev.action = "agir"
	ev.pressed = true
	so.entrada(ev)
	carc = so.leitura.get("pos", carc)  # (a sonda lê a desconhecida mais perto dela, que pode ser outra)
	esp = int(so.leitura.get("esp", esp))
	print("SONDA ARQUIVO: △ na carcaça: estado do drone %d (lendo %d), lê um %s" % [so.estado, ModoSonda.Drone.LENDO,
		EnxameNo.NOMES[int(so.leitura.get("esp", 0))]])
	await _segundos(3.5)
	print("SONDA ARQUIVO: lendo: o drone a %.1f m em cima da carcaça, raio %s, %.1f de %d s" % [so.drone.global_position.distance_to(carc),
		so.drone.raio_ligado, so.lidas, int(ModoSonda.LER)])
	await _vista("arquivo_lendo_carcaca", carc + (de - carc).normalized().rotated(Vector3.UP, 1.4) * 7.0 + Vector3(0, 1.6, 0), carc + Vector3(0, 1.0, 0))
	j.camera.pitch = -0.35
	await _tela("arquivo_lendo_tela")
	t0 = Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.LENDO and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	await _segundos(0.6)
	await _tela("arquivo_especie_catalogada")
	var disco: Variant = JSON.parse_string(FileAccess.get_file_as_string(ArquivoTerra.caminho))
	print("SONDA ARQUIVO: leitura acabou (estado %d): %s no arquivo? %s; no disco: %s; experiência %d; lidas nesta partida %s" % [so.estado,
		EnxameNo.NOMES[esp], ArquivoTerra.tem_especie(esp), (disco as Dictionary).get("especies", {}).keys() if disco is Dictionary else "?", so.xp, so.especies_lidas])
	while so.estado != ModoSonda.Drone.GUARDADO and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	# 3. outro estudo: a espécie lida apresentada com a vida e o ponto fraco, as outras desconhecidas; ele é a última
	# pergunta da colônia (o bot dá as outras por respondidas) e a Terra pede o último estudo
	so.especies_vistas.clear()  # (o bot esquece quem já veio nesta partida, para a lida voltar a ser apresentada)
	var l2 := _ultima_pergunta()
	print("SONDA ARQUIVO: a última pergunta: %s (%s, nível %d); a ficha antes: %s" % [l2.get("nome", "?"), l2.get("tipo", "?"),
		so.nivel_de(l2) if not l2.is_empty() else 0, so.ficha()])
	if l2.is_empty():
		j.fechar(1)
		return
	await _estudo_arquivo(l2, "arquivo_horda_lida_e_desconhecida")
	print("SONDA ARQUIVO: estudados %d; a ficha: %d de %d; o último estudo: id %d" % [so.estudados, so.ficha().size(),
		so.perguntas().size(), so.final_id])
	if so.final_id < 0:
		j.fechar(1)
		return
	var lf := so._lugar_id(so.final_id)
	var pf: Vector3 = lf["pos"]
	await _segundos(0.5)
	await _tela_olhando("arquivo_final_pedido", pf)
	# 4. o último estudo, com a sonda e o drone fortes (o bot quer ver o feixe e o fim)
	so.corpo.vida_max = 99999.0
	so.corpo.vida = so.corpo.vida_max
	print("SONDA ARQUIVO: o último estudo: %s, nível %d (pela distância %d), aberto agora? %s, %d s" % [lf["nome"], so.nivel_de(lf),
		int(so._nivel_de.get(so.final_id, 0)), so.aberto(lf), int(so.tempo_estudo(so.nivel_de(lf)))])
	await _estudo_arquivo(lf, "", "arquivo_feixe")
	await _segundos(1.5)
	print("SONDA ARQUIVO: fim: fase %d, venceu %s, %s; %s" % [j.partida.fase, j.partida.venceu, j.partida.motivo, so.fim_resumo()])
	await _tela("arquivo_fim_vitoria")
	# 5. ficar no planeta (relatório §164): a partida volta a correr, o feixe fica de pé, a pausa leva ao próximo
	j.ficar_no_planeta()
	await _segundos(4.0)
	print("SONDA ARQUIVO: ficou: fase %d, estudado %s, venceu %s, drone %d, feixe %s, mortos %d" % [j.partida.fase, j.partida.estudado,
		j.partida.venceu, so.estado, is_instance_valid(so._feixe), so.mortos()])
	await _tela_olhando("arquivo_ficou_feixe", pf)
	for k in 3:  # a horda do último estudo recua: quantos ainda estão em volta da sonda
		var cp := so.corpo.andador.global_position
		print("SONDA ARQUIVO: ficou, %d s depois: %d vivos, %d a menos de 30 m da sonda, vida do corpo %d" % [4 + k * 10, int(_sim.vivos()),
			int(_sim.contar(cp, 30.0)), int(so.corpo.vida)])
		await _segundos(10.0)
	j.pausa.abrir()
	print("SONDA ARQUIVO: a pausa: partir à mostra? %s" % j.pausa._partir.visible)
	await _tela("arquivo_pausa_partir")
	j.pausa._partir_agora()
	await _segundos(1.0)
	print("SONDA ARQUIVO: partiu: fase %d, venceu %s, %s; no disco venceu %s" % [j.partida.fase, j.partida.venceu, j.partida.motivo,
		ArquivoTerra.planetas()[-1].get("venceu")])
	await _tela("arquivo_fim_partiu")
	# a derrota depois de ficar: o sinal perdido, com o planeta que já estava estudado
	j.partida.venceu = false
	j.partida.motivo = "O drone escaneador caiu: a sonda acabou."
	await _tela("arquivo_fim_derrota")
	j.partida.venceu = true
	disco = JSON.parse_string(FileAccess.get_file_as_string(ArquivoTerra.caminho))
	print("SONDA ARQUIVO: no disco: sondas %s, espécies %s, lugares %s, projetos %s, planetas %s" % [disco["sondas"], (disco["especies"] as Dictionary).keys(),
		disco["lugares"], disco["projetos"], disco["planetas"]])
	print("SONDA ARQUIVO OK (%d fotos)" % _n)
	j.fechar(0)


## Um estudo em `l` com a sonda atirando sozinha, até o fim (o bot do arquivo). `foto_cartao`: a foto da tela quando o
## primeiro cartão aparece (as espécies na horda); `foto_feixe`: as fotos do feixe do último estudo com 40% dele, e
## depois o estudo pula para o fim (a horda do nível 5 cresce muito).
func _estudo_arquivo(l: Dictionary, foto_cartao: String, foto_feixe := "") -> void:
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
	await _segundos(1.0)
	so._comecar_estudo(l)
	_atirando = true
	so.corpo.auto = true
	Engine.time_scale = 2.0
	var cartao := foto_cartao == ""
	var feixe := foto_feixe == ""
	var t0 := Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.SAINDO or so.estado == ModoSonda.Drone.ESTUDANDO:
		await get_tree().process_frame
		if not cartao and j.hud_jogo.avisos.any(func(a: Dictionary) -> bool: return a["forte"] and a["i"] == "inseto" and a["cor"] == HudJogo.CIANO):  # (a espécie lida na horda)
			cartao = true
			Engine.time_scale = 1.0
			print("SONDA ARQUIVO: avisos: %s" % [j.hud_jogo.avisos.map(func(a: Dictionary) -> String: return "%s / %s" % [a["titulo"], a["sub"]])])
			await _segundos(0.3)
			await _tela_olhando(foto_cartao, lp)
			Engine.time_scale = 2.0
		if not feixe and so.progresso > so.total * 0.4:
			feixe = true
			Engine.time_scale = 1.0
			print("SONDA ARQUIVO: o feixe com %d%% do estudo: %d m de alto; %d ondas, %d vivos; fps %.1f" % [roundi(so.progresso / so.total * 100.0),
				roundi(so._feixe.global_transform.basis.y.length()) if so._feixe else -1, so.ondas, int(_sim.vivos()), await _medir(1.5)])
			var longe := lp - de_onde * 140.0
			longe.y = TerrenoTeste.altura(longe.x, longe.z) + 12.0
			await _vista(foto_feixe + "_de_longe", longe, lp + Vector3(0, 45.0, 0))
			j.camera.yaw = atan2(-(lp.x - so.corpo.andador.global_position.x), -(lp.z - so.corpo.andador.global_position.z))
			j.camera.pitch = 0.3
			await _tela(foto_feixe + "_tela")
			so.progresso = so.total - 3.0  # (pula para o fim)
			Engine.time_scale = 2.0
		if Time.get_ticks_msec() - t0 > 200000:
			print("SONDA ARQUIVO: o estudo não acabou em 200 s")
			break
	Engine.time_scale = 1.0
	_atirando = false
	so.corpo.auto = false
	print("SONDA ARQUIVO: fim do estudo de %s (nível %d): estado %d, estudados %d, experiência %d, %d ondas, %d insetos" % [l["nome"], so.nivel,
		so.estado, so.estudados, so.xp, so.ondas, so.insetos])
	print("SONDA ARQUIVO: o módulo fora do enxame? %s; caído? %s; a sonda tomou %d de vida das mordidas e das bombas" % [
		j.base.modulo.estr_id < 0, j.base.modulo.caido, roundi(so.corpo.vida_max - so.corpo.vida)])


# ---------------------------------------------------------------- a calma (P5, relatório §165)

func _calma() -> void:
	so.drone.vida_max = 99999.0  # (o bot quer ver os sinais, não perder o drone)
	so.drone.vida = so.drone.vida_max
	so.destrocos.fixa = 0.3  # (a luz acesa nas fotos)
	so.sons_longe._espera = INF  # (os sons e os vigias só quando o bot pede)
	so.vigia._espera = INF
	await _calma_destrocos()
	await _calma_rastros()
	await _calma_sons()
	await _calma_vigia()
	await _calma_fps()
	print("SONDA CALMA OK (%d fotos)" % _n)
	j.fechar(0)


## Os ninhos em alta (relatório §243): o primeiro de cada tipo de dia (de frente e de lado, com a sonda para a escala),
## de noite acordado e, por fim, caído.
func _ninhos_fotos() -> void:
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	j.hud_jogo.visible = false
	j.hud.visible = false
	var ns := j.ninhos
	print("SONDA NINHOS: %d ninhos no %s" % [ns.lista.size(), ns.mundo.bioma])
	var um := {}  # o primeiro de cada tipo
	for n in ns.lista:
		if not um.has(n["tipo"]):
			um[n["tipo"]] = n
	var olhar := func(n: Dictionary, quando: String) -> void:
		var t: String = n["tipo"]
		var p: Vector3 = n["pos"]
		var fora := Vector3(p.x, 0, p.z).normalized()
		var lado := fora.cross(Vector3.UP)
		var alto: float = Ninhos.ALTO[t]
		var dist := 11.0 + alto * (0.55 if t != "planta" else 0.85)  # (a planta inteira, com a copa)
		_por_sonda(p - fora * (dist * 0.35) + lado * (dist * 0.45), p)
		await _segundos(0.4)
		await _vista("ninho_%s_%s" % [t, quando], p - fora * dist - lado * dist * 0.25 + Vector3(0, 2.5 + alto * 0.45, 0), p + Vector3(0, alto * (0.3 if t != "planta" else 0.42), 0))
		if quando == "dia":
			await _vista("ninho_%s_perto" % t, p - fora * dist * 0.45 - lado * dist * 0.35 + Vector3(0, 1.8 + alto * 0.12, 0), p + Vector3(0, alto * 0.18, 0))
	await _hora(0.3)
	for t: String in um:
		await olhar.call(um[t], "dia")
	await _hora(0.8)
	so.bando._espera = 9999.0
	for k in ns.lista.size():
		ns.acordar(k, 1.0, 60.0)
	await _segundos(3.0)
	for t: String in um:
		await olhar.call(um[t], "noite")
	await _hora(0.3)
	for t: String in um:
		ns._cair(int(um[t]["k"]))
	await _segundos(14.0)  # (a poeira da explosão assenta)
	for t: String in um:
		await olhar.call(um[t], "caido")
	print("SONDA NINHOS OK (%d fotos)" % _n)
	j.fechar(0)


## Os destroços em alta (relatório §243): cada um de dia, de perto, com a sonda ao lado; o primeiro também de noite.
func _destrocos_fotos() -> void:
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.destrocos.fixa = 0.3
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	j.hud_jogo.visible = false
	j.hud.visible = false
	var dc := so.destrocos
	await _hora(0.3)
	for i in dc.lista.size():
		var d: Dictionary = dc.lista[i]
		var p: Vector3 = d["pos"]
		var fora := Vector3(p.x, 0, p.z).normalized()
		var lado := fora.cross(Vector3.UP)
		_por_sonda(p - fora * 11.0 - lado * 5.0, p)
		await _segundos(0.4)
		await _vista("destroco_%d_dia" % i, p + lado * 9.0 - fora * 7.0 + Vector3(0, 4.5, 0), p + Vector3(0, 0.4, 0))
		await _vista("destroco_%d_alto" % i, p - lado * 4.0 + fora * 12.0 + Vector3(0, 9.0, 0), p)
	await _hora(0.8)
	so.bando._espera = 9999.0
	var p0: Vector3 = dc.lista[0]["pos"]
	var f0 := Vector3(p0.x, 0, p0.z).normalized()
	await _vista("destroco_0_noite", p0 + f0.cross(Vector3.UP) * 9.0 - f0 * 7.0 + Vector3(0, 4.5, 0), p0 + Vector3(0, 0.4, 0))
	print("SONDA DESTROCOS OK (%d fotos)" % _n)
	j.fechar(0)


## O chão e a flora (relatório §244): o chão de perto e de meia distância, a encosta mais forte, a vista larga, cada
## tipo de planta e de pedra (a cópia mais perto da base) e a vista de noite.
## A fenda das fissuras (relatório §251): a mais perto de (-124, -6), a que ele marcou no gelo, de dia e de noite,
## com a sonda do lado para a escala; e o que custa (os triângulos do modelo, os pontos furados no terreno).
func _fissura_fotos() -> void:
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	var m := TerrenoTeste.mundo()
	var f: Array = m.fendas[0]
	for g: Array in m.fendas:
		if Vector2(g[0], g[1]).distance_to(Vector2(-124, -6)) < Vector2(f[0], f[1]).distance_to(Vector2(-124, -6)):
			f = g
	var ang := float(f[2])
	var c := Vector3(f[0], m.altura(f[0], f[1]) - m.fenda(f[0], f[1]), f[1])
	var ao_longo := Vector3(cos(ang), 0, -sin(ang))  # (o x do modelo girado `ang`)
	var lado := Vector3(sin(ang), 0, cos(ang))
	var tri := 0
	for fv: Dictionary in j.base.fissuras:
		var v := fv["visual"] as Node3D
		if v and v.global_position.distance_to(Vector3(c.x, v.global_position.y, c.z)) < 1.0:
			for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
				for s_ in mi.mesh.get_surface_count():
					tri += (mi.mesh.surface_get_array_index_len(s_) if mi.mesh.surface_get_array_index_len(s_) > 0 else mi.mesh.surface_get_array_len(s_)) / 3
	print("SONDA FISSURA: %d fendas; a de (%d, %d) gira %d°; %d triângulos; %d pontos furados no terreno" % [
		m.fendas.size(), roundi(f[0]), roundi(f[1]), roundi(rad_to_deg(ang)), tri, TerrenoTeste.fendas_furos])
	_por_sonda(c + lado * 6.5 + ao_longo * 9.0, c)
	await _hora(0.35)
	await _vista("fenda_geral", c - ao_longo * 11.0 + lado * 13.0 + Vector3(0, 10.0, 0), c + Vector3(0, -0.6, 0))
	await _vista("fenda_lado", c + lado * 15.0 + ao_longo * 1.5 + Vector3(0, 2.4, 0), c)
	await _vista("fenda_perto", c + lado * 3.9 + ao_longo * 1.2 + Vector3(0, 3.0, 0), c - lado * 0.3 + Vector3(0, -1.8, 0))
	await _vista("fenda_ponta", c + ao_longo * 11.0 + lado * 2.5 + Vector3(0, 3.2, 0), c - ao_longo * 2.0)
	await _hora(0.8)
	await _segundos(1.0)
	await _vista("fenda_noite", c - ao_longo * 8.0 + lado * 10.0 + Vector3(0, 7.5, 0), c + Vector3(0, -0.4, 0))
	await _vista("fenda_noite_perto", c + lado * 3.9 + ao_longo * 1.2 + Vector3(0, 3.0, 0), c - lado * 0.3 + Vector3(0, -1.8, 0))
	if "--de-cima" in OS.get_cmdline_user_args():  # (de cima, com e sem o modelo: o chão pintado em volta)
		await _hora(0.5)
		await _vista("fenda_cima", c + Vector3(0, 30.0, 0.01), c)
		for fv: Dictionary in j.base.fissuras:
			(fv["visual"] as Node3D).visible = false
		await _vista("fenda_cima_sem_modelo", c + Vector3(0, 30.0, 0.01), c)
		for fv: Dictionary in j.base.fissuras:
			(fv["visual"] as Node3D).visible = true
	if "--sem-chao" in OS.get_cmdline_user_args():  # (o modelo sem o terreno em volta: o que ele desenha)
		await _hora(0.35)
		TerrenoTeste.terreno.visible = false
		await _vista("fenda_sem_chao", c + lado * 6.0 + ao_longo * 1.2 + Vector3(0, 1.0, 0), c + Vector3(0, -1.8, 0))
		await _vista("fenda_sem_chao_baixo", c + lado * 5.0 + Vector3(0, -3.0, 0), c + Vector3(0, -1.5, 0))
		TerrenoTeste.terreno.visible = true
	j.fechar(0)  # (sem isto a janela ficava parada na última vista)


## `--pe` (relatório §308): as fotos do jogo para a folha do pé estabilizador (tools/folha_sonda_pe.py), em
## tools/capturas/sonda_pe/: a sonda parada, andando no plano e o pé da frente de perto, no chão.
func _pe() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/sonda_pe"))
	j.hud_jogo.visible = false
	j.hud.visible = false
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	_sim.limpar()
	await _hora(0.38)
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	c.auto_mira = Vector3.INF
	var p := _ponto_calmo(2, 140.0)
	_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
	await _segundos(1.5)
	var fr := -an.global_basis.z.normalized()
	var lado := an.global_basis.x.normalized()
	var meio := an.global_position + Vector3(0.0, 1.3, 0.0)
	cam.fov = 30.0
	await _foto_pe("jogo_parada", meio + fr * 6.6 + lado * 3.6 + Vector3(0.0, 0.6, 0.0), meio)
	# o pé da frente direita de perto, por fora
	var pe: Node3D = an.pes["FD"]
	var q := pe.global_position - Vector3(0.0, 0.1, 0.0)
	var fora := (pe.global_position - an.global_position)
	fora.y = 0.0
	fora = fora.normalized()
	cam.fov = 24.0
	await _foto_pe("jogo_pe", q + fora.rotated(Vector3.UP, 0.75) * 3.0 + Vector3(0.0, 0.75, 0.0), q)
	cam.fov = 34.0
	c.auto_comando = Vector2(0.0, 1.0)
	await _segundos(1.7)
	var ar := 0
	for pa in an.patas:
		if pa.t >= 0.0:
			ar += 1
	meio = an.casco.global_position
	await _foto_pe("jogo_andando", meio - lado * 5.6 + fr * 2.8 + Vector3(0.0, 0.3, 0.0), meio + fr * 0.6 - Vector3(0.0, 0.3, 0.0))
	print("SONDA PE: no plano a %.2f m/s, %d patas no ar na foto, passada de %.2f s" % [
		Vector2(an.vel.x, an.vel.z).length(), ar, an._tempo_passo()])
	c.auto_comando = Vector2.ZERO
	c.auto = false
	print("SONDA PE OK")
	j.fechar(0)


func _foto_pe(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 3:
		await get_tree().process_frame
	await j.foto("sonda_pe/%s" % nome)
	j.camera.cam.make_current()


## Com `--pe-chao` (relatório §308): os pés acompanhando a inclinação do chão. Em encostas de 0°, 15°, 25° e 33°, de
## frente para o alto e de lado, com a sonda parada: para cada pé cravado, a altura sobre o chão de cinco pontos da
## sola (o cubo, a base e a ponta do dedo grande e as pontas dos dois de trás) e o ângulo entre o pé e o chão, com os pés
## retos com o casco (como antes) e deitando no chão. Fotos do pé da frente de perto, de lado na de 25°, nos dois
## jeitos, em tools/capturas/sonda_pe/chao_*.png.
func _pe_chao() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/sonda_pe"))
	j.hud_jogo.visible = false
	j.hud.visible = false
	so.bando._espera = 9999.0
	_sim.limpar()
	await _hora(0.4)
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	c.auto_mira = Vector3.INF
	# para onde aponta o dedo grande, no espaço do pé (medido no plano, com o pé reto)
	an.pe_segue_chao = false
	var plano := _encosta_firme(0.0)
	var p0: Vector3 = plano.get("p", _ponto_calmo(2, 140.0))
	_por_sonda(p0, p0 + Vector3(1.0, 0.0, 0.0))
	await _segundos(1.0)
	var rumo_pe := {}
	for nome in Andador.PATAS:
		var pe: Node3D = an.pes[nome]
		var fora := pe.global_position - (an.quadris[nome] as Node3D).global_position
		fora.y = 0.0
		rumo_pe[nome] = pe.global_basis.orthonormalized().inverse() * fora.normalized()
	var certo := true
	for caso in [[0.0, false], [15.0, false], [25.0, false], [25.0, true], [33.0, false], [33.0, true]]:
		var graus: float = caso[0]
		var de_lado: bool = caso[1]
		var lugar := {"p": p0, "sobe": Vector3(1.0, 0.0, 0.0)} if graus == 0.0 else _encosta_firme(graus)
		if lugar.is_empty():
			print("SONDA PE CHAO: sem encosta de %d°" % int(graus))
			continue
		var p: Vector3 = lugar["p"]
		var sobe: Vector3 = lugar["sobe"]
		var rumo := sobe if not de_lado else Vector3(-sobe.z, 0.0, sobe.x)
		var txt := "SONDA PE CHAO %2d° %s:" % [int(graus), "de lado " if de_lado else "de frente"]
		for segue in [false, true]:
			an.pe_segue_chao = segue
			_por_sonda(p, p + rumo * 10.0)
			_sim.limpar()
			await _segundos(1.4)
			var baixo := INF
			var alto := -INF
			var ang := 0.0
			var n := 0
			for pa in an.patas:
				if pa.t >= 0.0:
					continue
				var pe: Node3D = pa.pe
				var b := pe.global_basis.orthonormalized()
				var d: Vector3 = b * (rumo_pe[pa.nome] as Vector3)
				d = (d - b.y * d.dot(b.y)).normalized()  # (no plano da sola)
				var de_lado_pe := b.y.cross(d).normalized()
				var sola := pe.global_position - b.y * pa.casa.y
				var cubo := sola + d * 0.07
				var pts: Array[Vector3] = [cubo, sola + d * 0.15, sola + d * 0.39]
				for lp: float in [-1.0, 1.0]:
					pts.append(cubo + (d * cos(deg_to_rad(130.0)) + de_lado_pe * lp * sin(deg_to_rad(130.0))) * 0.25)
				for q in pts:
					var hq := q.y - TerrenoTeste.altura(q.x, q.z)
					baixo = minf(baixo, hq)
					alto = maxf(alto, hq)
				var r := 0.25
				var hx := (TerrenoTeste.altura(cubo.x + r, cubo.z) - TerrenoTeste.altura(cubo.x - r, cubo.z)) / (2.0 * r)
				var hz := (TerrenoTeste.altura(cubo.x, cubo.z + r) - TerrenoTeste.altura(cubo.x, cubo.z - r)) / (2.0 * r)
				ang += rad_to_deg(b.y.angle_to(Vector3(-hx, 1.0, -hz).normalized()))
				n += 1
			txt += "  %s: sola de %+.0f a %+.0f cm, pé a %.0f° do chão (rampa %.0f°, deitado %.2f)" % [
				"deitando" if segue else "reto", baixo * 100.0, alto * 100.0, ang / maxi(1, n), an.rampa, an.deita]
			if segue and graus > 0.0 and graus < 30.0 and (baixo < -0.06 or ang / maxi(1, n) > 8.0):
				certo = false
			if graus == 25.0 and de_lado:
				var pe: Node3D = an.pes["FD" if true else "FE"]
				var fora := pe.global_position - an.global_position
				fora.y = 0.0
				var q := pe.global_position - Vector3(0.0, 0.15, 0.0)
				cam.fov = 26.0
				await _foto_pe("chao_%s" % ("deitando" if segue else "reto"), q + fora.normalized().rotated(Vector3.UP, 0.9) * 2.6
						+ Vector3(0.0, 0.5, 0.0), q)
				var q2 := an.global_position
				cam.fov = 34.0
				await _foto_pe("chao_%s_sonda" % ("deitando" if segue else "reto"), q2 + rumo.rotated(Vector3.UP, -1.9) * 7.0
						+ Vector3(0.0, 1.0, 0.0), q2 + Vector3(0.0, 0.4, 0.0))
		print(txt)
	an.pe_segue_chao = true
	c.auto = false
	print("SONDA PE CHAO %s" % ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## A sonda e os seis insetos lado a lado, no tamanho do jogo (relatório §305): numa fila de lado, num chão plano, com
## uma régua de 5 m em pé (listras de 1 m) no começo da fila; a foto de longe, pela frente da sonda, com a lente
## fechada (quase sem perspectiva).
func _tamanhos() -> void:
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	so.corpo.auto = false
	so.corpo.auto_metralha = false
	j.hud_jogo.visible = false
	j.hud.visible = false
	var m := TerrenoTeste.mundo()
	var a := Vector3.ZERO
	var melhor := INF
	for k in 48:
		var ang := TAU * k / 48.0
		var p := Vector3(cos(ang), 0, sin(ang)) * (140.0 + 40.0 * (k % 3))
		var lado := Vector3(p.z, 0, -p.x).normalized()
		var desnivel := 0.0
		for d in [-6.0, 0.0, 6.0, 12.0, 18.0, 24.0, 30.0]:
			for f in [-3.0, 0.0, 3.0, 40.0]:
				var q: Vector3 = p + lado * d + p.normalized() * f
				desnivel += absf(m.altura(q.x, q.z) - m.altura(p.x, p.z))
		if m.altura(p.x, p.z) > m.agua_nivel + 1.0 and desnivel < melhor:
			melhor = desnivel
			a = p
	_por_sonda(a, a + a.normalized() * 10.0)
	await _hora(0.4)
	await _segundos(1.0)
	var an := so.corpo.andador
	a = an.global_position
	var fr := -an.global_basis.z
	var lado := an.global_basis.x
	# a régua: cinco blocos de 1 m, laranja e branco
	var regua := Node3D.new()
	j.add_child(regua)
	for k in 5:
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.12, 1.0, 0.12)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(1.0, 0.45, 0.1) if k % 2 == 0 else Color(0.95, 0.95, 0.95)
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bx.material = mt
		mi.mesh = bx
		mi.position = Vector3(0, 0.5 + k, 0)
		regua.add_child(mi)
	var rp := a - lado * 3.5
	rp.y = TerrenoTeste.altura(rp.x, rp.z)
	regua.global_position = rp
	var fila := [[EnxameNo.RASTEJADOR, 4.0], [EnxameNo.CORREDOR, 7.5], [EnxameNo.CUSPIDOR, 11.0],
		[EnxameNo.COURACADO, 15.0], [EnxameNo.MATRIZ, 20.5], [EnxameNo.ZUMBIDOR, 26.0]]
	for q: Array in fila:
		var p: Vector3 = a + lado * float(q[1])
		p.y = TerrenoTeste.altura(p.x, p.z)
		_sim.soltar(1, p, 0.1, int(q[0]))
	var t0 := Time.get_ticks_msec()
	while int(_sim.vivos()) < fila.size() and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	await _segundos(0.3)
	j.enxame.process_mode = Node.PROCESS_MODE_DISABLED  # (congelados: os pés no chão, como estavam)
	print("SONDA TAMANHOS: %d vivos em fila ao lado da sonda em (%d, %d), desnível %.1f; tamanhos %s" % [int(_sim.vivos()),
		roundi(a.x), roundi(a.z), melhor, EnxameNo.TAMANHO])
	var meio := a + lado * 11.0
	cam.fov = 14.0
	await _vista("tamanhos_frente", meio + fr * 95.0 + Vector3(0, 2.2, 0), meio + Vector3(0, 1.8, 0))
	cam.fov = 45.0
	j.fechar(0)


## Os insetos de hoje de dia na frente da sonda, no tamanho do jogo (relatório §254): solta as seis espécies num campo
## aberto, deixa os pés assentarem e congela o enxame para as fotos (a câmera do jogo, de lado e de perto).
func _insetos_fotos() -> void:
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	so.corpo.auto = false
	so.corpo.auto_metralha = false
	j.hud_jogo.visible = false
	j.hud.visible = false
	# um campo aberto a uns 140 m da base, olhando para fora
	var m := TerrenoTeste.mundo()
	var a := Vector3.ZERO
	var melhor := INF
	for k in 24:
		var ang := TAU * k / 24.0
		var p := Vector3(cos(ang), 0, sin(ang)) * 140.0
		var desnivel := 0.0
		for d: Vector2 in [Vector2(0, 0), Vector2(15, 0), Vector2(-15, 0), Vector2(0, 30), Vector2(8, 20), Vector2(-8, 20)]:
			var q: Vector3 = p + Vector3(p.z, 0, -p.x).normalized() * d.x + p.normalized() * d.y
			desnivel += absf(m.altura(q.x, q.z) - m.altura(p.x, p.z))
		if m.altura(p.x, p.z) > m.agua_nivel + 1.0 and desnivel < melhor:
			melhor = desnivel
			a = p
	var fr := a.normalized()
	_por_sonda(a, a + fr * 10.0)
	await _hora(0.38)
	await _segundos(1.0)
	var an := so.corpo.andador
	a = an.global_position
	fr = -an.global_basis.z
	var lado := an.global_basis.x
	var poe := [[EnxameNo.RASTEJADOR, -4.0, 8.0], [EnxameNo.RASTEJADOR, -6.5, 10.0], [EnxameNo.RASTEJADOR, -2.5, 10.5],
		[EnxameNo.RASTEJADOR, -5.0, 12.5], [EnxameNo.CORREDOR, 0.5, 12.0], [EnxameNo.CORREDOR, -3.0, 16.0],
		[EnxameNo.CORREDOR, 3.5, 17.5], [EnxameNo.ZUMBIDOR, 2.0, 9.5], [EnxameNo.CUSPIDOR, 8.0, 18.0],
		[EnxameNo.COURACADO, 6.5, 11.5], [EnxameNo.MATRIZ, -2.0, 28.0]]
	for q: Array in poe:
		var p: Vector3 = a + lado * float(q[1]) + fr * float(q[2])
		p.y = TerrenoTeste.altura(p.x, p.z)
		_sim.soltar(1, p, 0.3, int(q[0]))
	var t0 := Time.get_ticks_msec()
	while int(_sim.vivos()) < poe.size() and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	await _segundos(0.35)
	j.enxame.process_mode = Node.PROCESS_MODE_DISABLED  # (congelados: os pés no chão, como estavam)
	print("SONDA INSETOS: %d vivos na frente da sonda em (%d, %d), tamanhos %s" % [int(_sim.vivos()), roundi(a.x), roundi(a.z),
		EnxameNo.TAMANHO])
	j.camera.yaw = atan2(-fr.x, -fr.z)
	j.camera.pitch = -0.12  # (a de quem começa a jogar)
	await _tela("insetos_camera")
	await _vista("insetos_lado", a - lado * 24.0 + fr * 15.0 + Vector3(0, 3.0, 0), a + fr * 15.0 + Vector3(0, 2.0, 0))
	await _vista("insetos_frente", a + fr * 40.0 + lado * 6.0 + Vector3(0, 4.0, 0), a + fr * 10.0 + Vector3(0, 2.0, 0))
	await _vista("insetos_perto", a + lado * 2.0 + fr * 3.0 + Vector3(0, 1.6, 0), a + lado * 3.0 + fr * 12.0 + Vector3(0, 1.8, 0))
	# os rastejadores de perto, de três quartos
	await _vista("insetos_rastejador", a - lado * 0.5 + fr * 4.5 + Vector3(0, 1.7, 0), a - lado * 5.0 + fr * 10.0 + Vector3(0, 0.7, 0))
	# os corredores de perto (as pernas mais longas, relatório §265)
	await _vista("insetos_corredor", a + lado * 6.0 + fr * 6.5 + Vector3(0, 2.6, 0), a + lado * 0.5 + fr * 14.5 + Vector3(0, 1.4, 0))
	# soltos: só rastejadores, vindo de lado até a sonda (a cauda balança), atacando e mortos sem voar (a carcaça
	# no lugar; relatório §263)
	_sim.area(a + fr * 12.0, 30.0, 99999.0)
	j.enxame.process_mode = Node.PROCESS_MODE_INHERIT
	await _segundos(0.4)
	for k in 6:
		var p: Vector3 = a - lado * (9.0 + 1.2 * (k % 2) + (3.0 if k >= 4 else 0.0)) + fr * (1.7 * k - 1.5 - (5.0 if k >= 4 else 0.0))
		p.y = TerrenoTeste.altura(p.x, p.z)
		_sim.soltar(1, p, 0.3, EnxameNo.CORREDOR if k >= 4 else EnxameNo.RASTEJADOR)
	t0 = Time.get_ticks_msec()
	while int(_sim.vivos()) < 6 and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	await _segundos(0.6)
	j.enxame.process_mode = Node.PROCESS_MODE_DISABLED
	await _vista("insetos_andando", a - lado * 6.0 + fr * 8.5 + Vector3(0, 1.4, 0), a - lado * 6.0 + fr * 1.0 + Vector3(0, 0.7, 0))
	await _vista("insetos_corredor_andando", a - lado * 10.5 + fr * 11.0 + Vector3(0, 2.6, 0), a - lado * 10.5 + fr * 1.0 + Vector3(0, 1.4, 0))
	j.enxame.process_mode = Node.PROCESS_MODE_INHERIT
	await _segundos(2.2)
	j.enxame.process_mode = Node.PROCESS_MODE_DISABLED
	await _vista("insetos_ataque", a - lado * 7.5 + fr * 5.0 + Vector3(0, 2.0, 0), a - lado * 1.5 + Vector3(0, 0.8, 0))
	j.enxame.process_mode = Node.PROCESS_MODE_INHERIT
	_sim.cone(a + Vector3(0, 0.6, 0), -lado, 1.4, 16.0, 99999.0, false)
	await _segundos(2.5)
	await _vista("insetos_mortos", a - lado * 6.5 + fr * 3.5 + Vector3(0, 2.4, 0), a - lado * 2.0 + Vector3(0, 0.2, 0))
	await _vista("insetos_mortos_cima", a - lado * 3.0 + fr * 0.5 + Vector3(0, 6.0, 0), a - lado * 3.0 - fr * 0.3)
	# uma carcaça de perto (a mais longe da sonda, para a perna dela não tapar)
	var cs: PackedFloat32Array = _sim.carcacas_perto(a, 14.0)
	var alvo := Vector3.INF
	for k in range(0, cs.size(), 4):
		var c := Vector3(cs[k], cs[k + 1], cs[k + 2])
		if int(cs[k + 3]) == EnxameNo.RASTEJADOR and (alvo == Vector3.INF or c.distance_to(a) > alvo.distance_to(a)):
			alvo = c
	if alvo != Vector3.INF:
		await _vista("insetos_morto_perto", alvo - lado * 3.2 + fr * 2.0 + Vector3(0, 1.7, 0), alvo + Vector3(0, 0.25, 0))
	alvo = Vector3.INF
	for k in range(0, cs.size(), 4):
		if int(cs[k + 3]) == EnxameNo.CORREDOR:
			alvo = Vector3(cs[k], cs[k + 1], cs[k + 2])
	if alvo != Vector3.INF:
		await _vista("insetos_corredor_morto", alvo - lado * 5.5 + fr * 3.5 + Vector3(0, 3.0, 0), alvo + Vector3(0, 0.4, 0))
	j.fechar(0)


## O tamanho de cada espécie para a folha (relatório §291), da caixa do bicho posado no Blender
## (`tools/folha_insetos.py`, em tools/capturas/aliens_alta/folha_medidas.json): (o lado maior de largura e
## comprimento, e o meio da altura acima do pé; o zumbidor já está no ar, e a posição dele é a do corpo), em metros.
const FOLHA_TAM := {"rastejador": [2.74, 0.6], "corredor": [2.7, 1.33], "cuspidor": [2.7, 1.33],
	"zumbidor": [2.7, 0.1], "couracado": [2.47, 1.06], "matriz": [2.7, 1.34]}


## As folhas de foto (relatório §289): a sonda e um rastejador no chão, de dia, de frente, de costas e de lado. A sonda
## como começa (o drone na doca); o rastejador sozinho, solto na frente dela e congelado com os pés no chão, com a
## sonda e o drone escondidos. Com `--especie=<nome>` (relatório §291), só o bicho daquela espécie, sem a sonda.
func _folha_modelos() -> void:
	var esp_nome := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--especie="):
			esp_nome = a.substr(10)
	var com_sonda := esp_nome == ""
	if esp_nome == "":
		esp_nome = "rastejador"
	if not FOLHA_TAM.has(esp_nome) or esp_nome not in EnxameNo.NOMES:
		print("FOLHA ERRADO: não sei a espécie %s" % esp_nome)
		j.fechar(1)
		return
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	so.corpo.auto = false
	so.corpo.auto_metralha = false
	j.hud_jogo.visible = false
	j.hud.visible = false
	# o campo mais plano a uns 140 m da base
	var m := TerrenoTeste.mundo()
	var a := Vector3.ZERO
	var melhor := INF
	for k in 24:
		var ang := TAU * k / 24.0
		var p := Vector3(cos(ang), 0, sin(ang)) * 140.0
		var desnivel := 0.0
		for d: Vector2 in [Vector2(0, 0), Vector2(15, 0), Vector2(-15, 0), Vector2(0, 30), Vector2(8, 20), Vector2(-8, 20)]:
			var q: Vector3 = p + Vector3(p.z, 0, -p.x).normalized() * d.x + p.normalized() * d.y
			desnivel += absf(m.altura(q.x, q.z) - m.altura(p.x, p.z))
		if m.altura(p.x, p.z) > m.agua_nivel + 1.0 and desnivel < melhor:
			melhor = desnivel
			a = p
	_por_sonda(a, a + a.normalized() * 10.0)
	await _hora(0.42)
	await _segundos(2.0)
	var an := so.corpo.andador
	var fr := -an.global_basis.z
	fr = Vector3(fr.x, 0, fr.z).normalized()
	j.camera.yaw = atan2(-fr.x, -fr.z)  # (a torre olha para a frente da sonda)
	j.camera.pitch = -0.12
	await _segundos(1.0)
	# a sonda: a caixa das malhas dela e do drone, no espaço do mundo
	var caixa := AABB()
	var primeira := true
	for r: Node in [an, so.drone]:
		for mi in _malhas(r):
			var bb: AABB = mi.global_transform * mi.get_aabb()
			caixa = bb if primeira else caixa.merge(bb)
			primeira = false
	print("FOLHA: a sonda em (%d, %d), caixa %s" % [roundi(an.global_position.x), roundi(an.global_position.z), caixa.size])
	if com_sonda:
		await _tres_vistas("folha_sonda", caixa.get_center(), fr, maxf(caixa.size.y, maxf(caixa.size.x, caixa.size.z)))
	# o bicho: solto a 14 m da sonda, anda um pouco para ela e congela. O lugar é o primeiro em volta dela (da
	# frente para os lados) onde as três câmeras veem o bicho sem pedra no meio (relatório §290: a de frente pegou uma).
	var tam := float(FOLHA_TAM[esp_nome][0])
	var meio := float(FOLHA_TAM[esp_nome][1])
	var solta := an.global_position + fr * (14.0 + tam)
	for k in 16:
		var ang := (k + 1) / 2 * (TAU / 16.0) * (1.0 if k % 2 == 0 else -1.0)
		var q := an.global_position + fr.rotated(Vector3.UP, ang) * 14.0
		q.y = TerrenoTeste.altura(q.x, q.z)
		var vai := Vector3(an.global_position.x - q.x, 0.0, an.global_position.z - q.z).normalized()
		if _vistas_livres(q + vai * 2.0 + Vector3(0, meio, 0), vai, tam):
			solta = q
			break
	solta.y = TerrenoTeste.altura(solta.x, solta.z)
	_sim.soltar(1, solta, 0.3, EnxameNo.NOMES.find(esp_nome))
	var t0 := Time.get_ticks_msec()
	while int(_sim.vivos()) < 1 and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	await _segundos(1.2)
	j.enxame.process_mode = Node.PROCESS_MODE_DISABLED
	an.visible = false
	so.drone.visible = false
	var ids: PackedInt32Array = _sim.perto(solta, 20.0, 4)
	if ids.is_empty():
		print("FOLHA ERRADO: o %s não apareceu" % esp_nome)
		j.fechar(1)
		return
	var i := ids[0]
	var pos: Vector3 = _sim.posicao(i)
	var h := float(_sim.rumo(i))
	var f := Vector3(sin(h), 0.0, cos(h))
	print("FOLHA: o %s em (%.1f, %.1f, %.1f), rumo %.2f, tamanho %.2f" % [esp_nome, pos.x, pos.y, pos.z, h, tam])
	await _tres_vistas("folha_" + esp_nome, pos + Vector3(0, meio, 0), f, tam)
	an.visible = true
	so.drone.visible = true
	print("FOLHA MODELOS OK")
	j.fechar(0)


## Frente, costas e lado de uma coisa de `tam` m em volta de `centro`, de frente para `f` (a câmera do bot, 45°).
func _tres_vistas(nome: String, centro: Vector3, f: Vector3, tam: float) -> void:
	var c := _tres_cameras(centro, f, tam)
	await _vista(nome + "_frente", c[0], centro)
	await _vista(nome + "_costas", c[1], centro)
	await _vista(nome + "_lado", c[2], centro)


func _tres_cameras(centro: Vector3, f: Vector3, tam: float) -> Array[Vector3]:
	var dist := tam * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) * 1.45
	var dir := f.cross(Vector3.UP).normalized()
	return [centro + f * dist + Vector3(0, dist * 0.2, 0), centro - f * dist + Vector3(0, dist * 0.2, 0),
		centro + dir * dist + Vector3(0, dist * 0.14, 0)]


## Se as três câmeras da `_tres_vistas` veem o `centro` sem nada sólido no meio (o raio da física, até 0,6 m antes,
## valendo também a câmera que começa dentro de uma pedra) e acima do chão.
func _vistas_livres(centro: Vector3, f: Vector3, tam: float) -> bool:
	var espaco := get_viewport().world_3d.direct_space_state
	for de: Vector3 in _tres_cameras(centro, f, tam):
		if de.y < TerrenoTeste.altura(de.x, de.z) + 0.5:
			return false
		var ate := de + (centro - de) * maxf(0.0, 1.0 - 0.6 / maxf(0.01, de.distance_to(centro)))
		var q := PhysicsRayQueryParameters3D.create(de, ate)
		q.hit_from_inside = true
		if not espaco.intersect_ray(q).is_empty():
			return false
	return true


func _paisagem_fotos() -> void:
	so.drone.vida_max = 99999.0
	so.drone.vida = so.drone.vida_max
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	var m := TerrenoTeste.mundo()
	await _hora(0.35)
	var p := _ponto_calmo(2, 120.0)
	var fora := Vector3(p.x, 0, p.z).normalized()
	var lado := fora.cross(Vector3.UP)
	await _vista("chao_perto", p + Vector3(0, 2.2, 0), p + fora * 4.0)
	await _vista("chao_medio", p - fora * 6.0 + Vector3(0, 7.0, 0), p + fora * 24.0)
	# a encosta mais forte do território
	var melhor := Vector3.ZERO
	var inc := 0.0
	for i in 240:
		var a := TAU * i / 60.0
		var r := 140.0 + 110.0 * floorf(i / 60.0)
		var q := Vector3(cos(a), 0, sin(a)) * r
		if r > m.raio_serra(q.x, q.z) - 30.0 or m.agua(q.x, q.z) > -INF:
			continue
		var d := absf(m.altura(q.x + 2, q.z) - m.altura(q.x - 2, q.z)) + absf(m.altura(q.x, q.z + 2) - m.altura(q.x, q.z - 2))
		if d > inc:
			inc = d
			melhor = q
	melhor.y = m.altura(melhor.x, melhor.z)
	var fm := Vector3(melhor.x, 0, melhor.z).normalized()
	await _vista("encosta", melhor - fm * 26.0 + fm.cross(Vector3.UP) * 6.0 + Vector3(0, 7.0, 0), melhor)
	# a vista larga, da beira da clareira até a serra
	var pv := fora * 70.0
	pv.y = m.altura(pv.x, pv.z)
	await _vista("vista", pv + Vector3(0, 9.0, 0), pv + fora * 200.0 + Vector3(0, 10.0, 0))
	await _vista("vista_lado", pv + lado * 20.0 + Vector3(0, 4.0, 0), pv + lado * 20.0 + fora * 60.0 - lado * 30.0)
	# cada tipo: a cópia mais perto da base, a mais de 55 m
	var tipos := {}
	var conta := {}
	for mi: Node in j.paisagem.flora.get_children():
		if not mi is MultiMeshInstance3D:
			continue
		var t := String(mi.get_meta("tipo", ""))
		var mm0 := (mi as MultiMeshInstance3D).multimesh
		if not conta.has(t):
			conta[t] = [0, _tri_malha(mm0.mesh), mm0.mesh.get_aabb()]
		conta[t][0] += mm0.instance_count
		if t == "" or t.begins_with("serra") or t.ends_with("_serra"):
			continue
		var mm := (mi as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var x := mm.get_instance_transform(i)
			var r := Vector2(x.origin.x, x.origin.z).length()
			if r < 55.0 or m.agua(x.origin.x, x.origin.z) > -INF and t != "lirio":
				continue
			if not tipos.has(t) or r < tipos[t][1]:
				tipos[t] = [x, r, mm.mesh.get_aabb()]
	var total := 0
	for t: String in conta:
		var cc: Array = conta[t]
		total += int(cc[0]) * int(cc[1])
		print("SONDA PAISAGEM: %s: %d cópias, %d triângulos cada (%d mil no todo), caixa %s" % [t, cc[0], cc[1], int(cc[0]) * int(cc[1]) / 1000, (cc[2] as AABB).size])
	print("SONDA PAISAGEM: a flora toda: %d mil triângulos" % (total / 1000))
	var nomes := tipos.keys()
	nomes.sort()
	for t: String in nomes:
		var x: Transform3D = tipos[t][0]
		var bb: AABB = tipos[t][2]
		var esc := x.basis.get_scale().x
		var alto := maxf(bb.size.y * esc, 0.4)
		var larg := maxf(bb.size.x, bb.size.z) * esc
		var tam := maxf(alto, larg)
		var c := x.origin + Vector3(0, alto * 0.4, 0)
		var f := Vector3(x.origin.x, 0, x.origin.z).normalized()
		var dist := 1.6 + tam * 1.5
		await _vista("tipo_" + t, c - f * dist + f.cross(Vector3.UP) * dist * 0.45 + Vector3(0, 0.6 + tam * 0.45, 0), c)
	await _hora(0.8)
	so.bando._espera = 9999.0
	await _vista("noite_vista", pv + Vector3(0, 9.0, 0), pv + fora * 200.0 + Vector3(0, 10.0, 0))
	await _vista("noite_perto", p - fora * 6.0 + Vector3(0, 7.0, 0), p + fora * 24.0)
	print("SONDA PAISAGEM OK (%d fotos, %d tipos)" % [_n, nomes.size()])
	j.fechar(0)


static func _tri_malha(m: Mesh) -> int:
	var n := 0
	for k in m.get_surface_count():
		var a := m.surface_get_arrays(k)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		n += ix.size() / 3 if ix.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


## De noite, sem o bando de sempre (o bot chama o dele).
func _noite_quieta() -> void:
	await _hora(0.8)
	so.bando._espera = 9999.0


## Um ponto do mapa a `r` m da base, no rumo `k` de 12, longe dos lugares, dos ninhos e dos destroços.
func _ponto_calmo(k: int, r := 175.0) -> Vector3:
	var m := TerrenoTeste.mundo()
	for i in 12:
		var a := TAU * (k + i) / 12.0
		var p := Vector3(cos(a), 0, sin(a)) * r
		if r > minf(m.raio_serra(p.x, p.z) - 40.0, Num.TERRITORIO - 25.0) or m.agua(p.x, p.z) > -INF:
			continue
		var v := _vizinhos(p)
		var dd := INF
		for d in so.destrocos.lista:
			dd = minf(dd, Vector2(d["pos"].x - p.x, d["pos"].z - p.z).length())
		if v.x > 40.0 and v.y > 60.0 and dd > 30.0:
			p.y = TerrenoTeste.altura(p.x, p.z)
			return p
	return Vector3(r, TerrenoTeste.altura(r, 0.0), 0.0)


## A diferença entre dois rumos, em graus (0 a 180).
static func _entre(a: float, b: float) -> float:
	return absf(fposmod(a - b + 180.0, 360.0) - 180.0)


## Os sons de longe: dois de dia e um de noite, com o rumo do som e o do alvo; o relógio na calma e com um bando.
func _calma_sons() -> void:
	var sl := so.sons_longe
	var p := _ponto_calmo(1)
	await _hora(0.3)
	_por_sonda(p, p * 1.3)
	await _segundos(0.8)
	print("SONDA CALMA: os sons de longe, a sonda a %d m da base; calma? %s" % [roundi(Vector2(p.x, p.z).length()), so.calma()])
	for i in 2:
		_som(sl.tocar(), "dia")
		await _segundos(3.2)
		var p2 := _ponto_calmo(5, 240.0)  # (outro alvo, mais longe)
		_por_sonda(p2, p2 * 1.3)
		await _segundos(0.5)
	await _noite_quieta()
	_som(sl.tocar(), "noite")
	await _segundos(1.5)
	var n0 := sl.tocados
	sl._espera = 0.2
	await _segundos(0.8)
	var na_calma := sl.tocados - n0
	so.bando.ativo = true  # (um bando de mentira: a calma acaba)
	n0 = sl.tocados
	sl._espera = 0.2
	await _segundos(0.8)
	so.bando.ativo = false
	print("SONDA CALMA: o relógio dos sons: na calma, %d som(s) em 0,8 s; com um bando ativo, %d" % [na_calma, sl.tocados - n0])
	sl._espera = INF


func _som(u: Dictionary, quando: String) -> void:
	if u.is_empty():
		print("SONDA CALMA: som de longe (%s): nenhum alvo" % quando)
		return
	print("SONDA CALMA: som de longe (%s, %s): do rumo %d°; o alvo, %s a %d m, no rumo %d° (diferença %d°)" % [quando, u["som"],
		roundi(u["rumo_som"]), u["nome"], roundi(u["dist"]), roundi(u["rumo_alvo"]), roundi(_entre(u["rumo_som"], u["rumo_alvo"]))])


## O vigia na crista: de dia, visto e fugindo da sonda; de noite, um tiro perto, o grito e o bando do lado dele; e
## um morto antes de gritar, com a carcaça para ler.
func _calma_vigia() -> void:
	var v := so.vigia
	var c := so.corpo
	# de dia: ele aparece, a sonda chega perto e ele foge
	await _hora(0.3)
	var p := _ponto_calmo(3)
	_por_sonda(p, p * 1.4)
	await _segundos(1.0)
	print("SONDA CALMA: pode vir vigia? %s (a %d m da base, nível %d)" % [v.pode(), roundi(Vector2(p.x, p.z).length()), so.bando.nivel_aqui()])
	if not v.aparecer():
		print("SONDA CALMA: o vigia não achou crista")
		return
	var casa := v.pos
	var dir := Vector3(casa.x - p.x, 0, casa.z - p.z).normalized()
	await _segundos(1.5)
	# da sonda, a 66 m (fora do alcance do grito) e de perto, de lado
	_por_sonda(casa - dir * 66.0, casa)
	await _segundos(0.6)
	var d := v.pos - c.andador.global_position
	j.camera.yaw = atan2(-d.x, -d.z)
	j.camera.pitch = clampf(atan2(d.y - 3.0, Vector2(d.x, d.z).length()), -0.3, 0.2)
	await _tela("calma_vigia_tela")
	var vp := v.pos
	var olho := vp - dir * 11.0 + dir.cross(Vector3.UP) * 4.0
	olho.y = TerrenoTeste.altura(olho.x, olho.z) + 1.2
	for i in 8:
		if Vigia._a_vista(olho - Vector3(0, 2.5, 0), vp):
			break
		olho.y += 1.2
	await _vista("calma_vigia_crista", olho, vp + Vector3(0, 0.6, 0))
	print("SONDA CALMA: o vigia ainda olhando? %s, a %d m da sonda" % [v.fase == Vigia.Fase.OLHANDO,
		roundi(Vector2(v.pos.x - c.andador.global_position.x, v.pos.z - c.andador.global_position.z).length())])
	_por_sonda(casa - dir * 50.0, casa)
	await _segundos(0.5)
	print("SONDA CALMA: de dia, a sonda a 50 m dele: o vigia %s (%s); fugidos %d, chamados %d" % [v.ultimo.get("como", "?"),
		v.ultimo.get("por", ""), v.fugidos, v.chamados])
	await _segundos(3.0)
	var q: Vector3 = _sim.mais_perto(v.ultimo.get("pos", casa), 120.0)
	print("SONDA CALMA: 3 s depois, ele a %s m da sonda (correndo para longe)" % (str(roundi(q.distance_to(c.andador.global_position))) if q.is_finite() else "—"))
	# de noite: um tiro perto dele, o grito e o bando do lado dele
	await _noite_quieta()
	var veio := false
	for k in [7, 0, 9, 4, 2]:
		p = _ponto_calmo(k)
		_por_sonda(p, p * 1.4)
		await _segundos(1.0)
		veio = v.aparecer()
		if veio:
			break
	if not veio:
		print("SONDA CALMA: o vigia da noite não achou crista")
		return
	casa = v.pos
	var lado := Vector3(casa.x - p.x, 0, casa.z - p.z).normalized().cross(Vector3.UP)
	c.auto = true
	c.auto_mira = casa + lado * 9.0 + Vector3(0, 0.5, 0)
	await _segundos(1.2)
	c.auto_metralha = true
	await _segundos(0.7)
	c.auto_metralha = false
	print("SONDA CALMA: de noite, %d balas a 9 m do vigia: fase %s" % [c.balas, Vigia.Fase.keys()[v.fase]])
	var t0 := Time.get_ticks_msec()
	while v.fase != Vigia.Fase.NADA and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	c.auto = false
	var rumo_v := SonsLonge._rumo(casa - c.andador.global_position)
	print("SONDA CALMA: o vigia %s (%s); chamados %d" % [v.ultimo.get("como", "?"), v.ultimo.get("por", ""), v.chamados])
	t0 = Time.get_ticks_msec()
	while not so.bando.ativo and Time.get_ticks_msec() - t0 < 14000:
		await get_tree().process_frame
	var depois := (Time.get_ticks_msec() - t0) / 1000.0
	if so.bando.ativo:
		var rumo_b := SonsLonge._rumo(so.bando._de - c.andador.global_position)
		print("SONDA CALMA: o bando veio %.1f s depois do grito: %d insetos do rumo %d°; o vigia estava no rumo %d° (diferença %d°)" % [
			depois, so.bando.insetos, roundi(rumo_b), roundi(rumo_v), roundi(_entre(rumo_b, rumo_v))])
		await _segundos(2.0)
		so.bando.terminar("o bot")
	else:
		print("SONDA CALMA: nenhum bando veio depois do grito")
	await _segundos(2.0)
	# de dia: morto antes de gritar (a sonda a 64 m da casa dele, dentro do alcance da metralhadora e fora do FOGE)
	await _hora(0.3)
	for tentativa in 5:
		p = _ponto_calmo(10 - tentativa * 3)
		v.ultimo = {}
		_por_sonda(p, p * 1.4)
		await _segundos(1.0)
		if not v.aparecer(Vector3.INF, 0):
			print("SONDA CALMA: tentativa %d: nenhuma crista à vista" % (tentativa + 1))
			continue
		casa = v.pos
		dir = Vector3(casa.x - p.x, 0, casa.z - p.z).normalized()
		_por_sonda(casa - dir * 64.0, casa)
		await _segundos(0.4)
		var d0 := Vector2(casa.x - c.andador.global_position.x, casa.z - c.andador.global_position.z).length()
		if absf(d0 - 64.0) > 3.0:
			print("SONDA CALMA: tentativa %d: a sonda não coube a 64 m dele (ficou a %d m)" % [tentativa + 1, roundi(d0)])
			v._sumir(c.andador.global_position)
			v._acabar("tirado pelo bot", "")
			await _segundos(1.0)
			continue
		c.auto = true
		var balas0 := c.balas
		var acertos0 := c.acertos
		var t1 := Time.get_ticks_msec()
		while v.fase != Vigia.Fase.NADA and Time.get_ticks_msec() - t1 < 6000:
			var alvo: Vector3 = _sim.mais_perto(v.pos, 8.0)
			c.auto_mira = alvo + Vector3(0, 0.9, 0) if alvo.is_finite() else Vector3.INF
			c.auto_metralha = Time.get_ticks_msec() - t1 > 1200  # (a torre vira primeiro)
			await get_tree().physics_frame
		c.auto_metralha = false
		c.auto = false
		print("SONDA CALMA: tentativa %d de matar o vigia antes do grito: %s (%s), a %d m; %d balas, %d acertos; calados %d" % [tentativa + 1,
			v.ultimo.get("como", "?"), v.ultimo.get("por", ""), roundi(float(v.ultimo.get("dist", 0.0))), c.balas - balas0,
			c.acertos - acertos0, v.calados])
		if v.calados > 0:
			break
		await _segundos(2.0)
	if v.calados == 0:
		return
	var morto: Vector3 = v.ultimo["pos"]
	var cs: PackedFloat32Array = _sim.carcacas_perto(morto, 10.0)
	if cs.size() >= 4:
		var cp := Vector3(cs[0], cs[1], cs[2])
		var dd := Vector3(cp.x - c.andador.global_position.x, 0, cp.z - c.andador.global_position.z).normalized()
		_por_sonda(cp - dd * 6.0, cp)
		await _segundos(0.8)
		print("SONDA CALMA: a carcaça do vigia (%s): no arquivo? %s; a dica de ler? %s; bandos à noite até aqui %d" % [
			EnxameNo.NOMES[int(cs[3])], ArquivoTerra.tem_especie(int(cs[3])), not so._carcaca.is_empty(), so.bando.bandos])
		await _tela("calma_vigia_carcaca")


## O fps de uma vista com rastros e um destroço, com os sinais à mostra e escondidos.
func _calma_fps() -> void:
	var tr: Dictionary = so.rastros.trilhas[0] if not so.rastros.trilhas.is_empty() else {}
	if tr.is_empty():
		return
	await _hora(0.3)
	var a: Vector3 = tr["de"]
	var b: Vector3 = tr["ate"]
	_por_sonda(a + (b - a).normalized() * 6.0, b)
	await _segundos(1.0)
	var com := await _medir(4.0)
	so.rastros.visible = false
	so.destrocos.visible = false
	await _segundos(0.5)
	var sem := await _medir(4.0)
	so.rastros.visible = true
	so.destrocos.visible = true
	print("SONDA CALMA: fps olhando um rastro: %.1f com os rastros e os destroços, %.1f sem eles (%d marcas, %d destroços)" % [
		com, sem, so.rastros.marcas, so.destrocos.lista.size()])


## O lugar e o ninho mais perto de `p` (m).
func _vizinhos(p: Vector3) -> Vector2:
	var dl := INF
	for l in j.planeta.lugares:
		dl = minf(dl, Vector2(l["pos"].x - p.x, l["pos"].z - p.z).length())
	var dn := INF
	for n in j.ninhos.lista:
		dn = minf(dn, Vector2(n["pos"].x - p.x, n["pos"].z - p.z).length())
	return Vector2(dl, dn)


## Os destroços: onde caíram, um deles de dia e de noite, e a caixa-preta lida.
func _calma_destrocos() -> void:
	var dc := so.destrocos
	for d in dc.lista:
		var p: Vector3 = d["pos"]
		var v := _vizinhos(p)
		print("SONDA CALMA: destroço %d (sonda %d) em (%d, %d): a %d m da base, %d m do lugar mais perto, %d m do ninho mais perto" % [
			int(d["k"]), int(d["sonda"]), roundi(p.x), roundi(p.z), roundi(Vector2(p.x, p.z).length()), roundi(v.x), roundi(v.y)])
	if dc.lista.is_empty():
		print("SONDA CALMA: nenhum destroço")
		j.fechar(1)
		return
	var d0: Dictionary = dc.lista[0]
	var p0: Vector3 = d0["pos"]
	var fora := Vector3(p0.x, 0, p0.z).normalized()
	var lado := fora.cross(Vector3.UP)
	# de dia: de perto, e da sonda (a bússola: visto, apagado)
	await _hora(0.3)
	_por_sonda(p0 - fora * 22.0, p0)
	await _segundos(1.0)
	print("SONDA CALMA: a sonda a 22 m do destroço 0: visto? %s; na bússola? %s" % [d0["visto"], bool(d0["visto"]) and not bool(d0["lido"])])
	var olho := p0 + lado * 6.5 - fora * 4.0 + Vector3(0, 3.2, 0)
	await _vista("calma_destroco_dia", olho, p0 + Vector3(0, 0.6, 0))
	await _tela_olhando("calma_destroco_tela_dia", p0)
	# de noite: de perto e de longe (a luz que pisca)
	await _hora(0.8)
	await _vista("calma_destroco_noite", olho, p0 + Vector3(0, 0.6, 0))
	var longe := _mirante(p0, 150.0)
	_por_sonda(longe, p0)
	await _segundos(1.0)
	print("SONDA CALMA: de noite, a %d m do destroço 0" % roundi(Vector2(longe.x - p0.x, longe.z - p0.z).length()))
	var dl := p0 - so.corpo.andador.global_position
	j.camera.yaw = atan2(-dl.x, -dl.z)
	j.camera.pitch = clampf(atan2(dl.y - 3.0, Vector2(dl.x, dl.z).length()), -0.3, 0.1) - 0.05
	await _tela("calma_destroco_noite_longe")
	# a caixa-preta, de dia: com a munição gasta
	await _hora(0.3)
	so.corpo.balas_estoque = 300
	var balas0 := so.corpo.balas_estoque
	_por_sonda(p0 - fora * 7.0, p0)
	await _segundos(0.8)
	print("SONDA CALMA: perto do destroço: lugar perto? %s; a dica da caixa-preta? %s" % [not so.lugar_perto().is_empty(), not so._caixa.is_empty()])
	await _tela("calma_caixa_dica")
	var ev := InputEventAction.new()
	ev.action = "agir"
	ev.pressed = true
	so.entrada(ev)
	print("SONDA CALMA: △ no destroço: estado do drone %d (lendo %d), destroço %s, %d s" % [so.estado, ModoSonda.Drone.LENDO,
		so.leitura.get("destroco", "?"), int(so.leitura.get("t", 0.0))])
	await _segundos(3.0)
	var topo: Vector3 = d0["topo"]
	await _vista("calma_caixa_lendo", topo + lado * 6.0 - fora * 3.0 + Vector3(0, 1.5, 0), topo + Vector3(0, 0.8, 0))
	var t0 := Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.LENDO and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	await _segundos(0.6)
	var rev := {}
	for l in j.planeta.lugares:
		if bool(l.get("revelado", false)):
			rev = l
	var dr := Vector2(rev["pos"].x - p0.x, rev["pos"].z - p0.z).length() if not rev.is_empty() else -1.0
	print("SONDA CALMA: caixa-preta lida: balas %d -> %d; o lugar revelado: %s a %d m (além dos %d m da bússola? %s); lidas %d, no arquivo %d caixas, diários %s" % [
		balas0, so.corpo.balas_estoque, rev.get("nome", "nenhum"), roundi(dr), int(HudJogo.LUGARES_PERTO), dr > HudJogo.LUGARES_PERTO,
		so.caixas_lidas, int(ArquivoTerra.dados.get("caixas", 0)), ArquivoTerra.diarios()])
	j.camera.yaw = atan2(-(rev["pos"].x - so.corpo.andador.global_position.x), -(rev["pos"].z - so.corpo.andador.global_position.z)) if not rev.is_empty() else j.camera.yaw
	await _tela("calma_caixa_cartao")
	print("SONDA CALMA: de novo no mesmo destroço: a dica? %s" % (not so.destrocos.perto().is_empty()))
	t0 = Time.get_ticks_msec()
	while so.estado != ModoSonda.Drone.GUARDADO and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame


## Os rastros: quantos, e um deles visto da sonda, saindo do ninho para o lugar.
func _calma_rastros() -> void:
	var r := so.rastros
	for t in r.trilhas:
		var de: Vector3 = t["de"]
		var ate: Vector3 = t["ate"]
		print("SONDA CALMA: rastro do ninho %d ao lugar %d (%s): %d m, %d marcas" % [int(t["ninho"]), int(t["lugar"]),
			so._lugar_id(int(t["lugar"])).get("nome", "?"), roundi(Vector2(ate.x - de.x, ate.z - de.z).length()), int(t["marcas"])])
	print("SONDA CALMA: %d rastros, %d marcas no mapa" % [r.trilhas.size(), r.marcas])
	if r.trilhas.is_empty():
		return
	# o mais comprido: a sonda no começo dele, olhando para o lugar
	var tr: Dictionary = r.trilhas[0]
	for t in r.trilhas:
		if (t["ate"] as Vector3).distance_to(t["de"]) > (tr["ate"] as Vector3).distance_to(tr["de"]):
			tr = t
	var a: Vector3 = tr["de"]
	var b: Vector3 = tr["ate"]
	var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var lado := dir.cross(Vector3.UP)
	await _hora(0.3)
	_por_sonda(a + dir * 4.0 + lado * 3.0, a + dir * 40.0)
	await _segundos(0.8)
	j.camera.pitch = -0.32
	await _tela("calma_rastros_tela")
	var c := a + dir * 12.0
	c.y = TerrenoTeste.altura(c.x, c.z)
	await _vista("calma_rastros_de_cima", c - dir * 5.0 + lado * 4.0 + Vector3(0, 4.5, 0), c + dir * 5.0)


## Um ponto a `dist` m de `p`, dentro do mapa, longe da base e dos lugares, de onde se vê `p`: o mais alto em volta.
func _mirante(p: Vector3, dist: float) -> Vector3:
	var m := TerrenoTeste.mundo()
	var melhor := Vector3.INF
	var alto := -INF
	for k in 24:
		var a := TAU * k / 24.0
		var q := p + Vector3(cos(a), 0, sin(a)) * dist
		var r := Vector2(q.x, q.z).length()
		if r < 70.0 or r > minf(m.raio_serra(q.x, q.z) - 30.0, Num.TERRITORIO - 20.0):
			continue
		var perto := false
		for l in j.planeta.lugares:
			if Vector2(l["pos"].x - q.x, l["pos"].z - q.z).length() < 40.0:
				perto = true
		q.y = TerrenoTeste.altura(q.x, q.z)
		if perto or not Vigia._a_vista(q, p):
			continue
		var h := TerrenoTeste.altura(q.x, q.z)
		if h > alto:
			alto = h
			melhor = q
	return melhor if melhor.is_finite() else p + Vector3(dist, 0, 0)


# ---------------------------------------------------------------- o save (relatório §166)

func _save() -> void:
	print("SONDA SAVE: arquivo %s, ligado %s; a partida nova gravou? %s (%d vezes, existe %s)" % [Salvo.arquivo, Salvo.ligado,
		so.gravados > 0, so.gravados, Salvo.existe()])
	# um estudo de nível 1: na luta, o save não grava
	var l := _lugar_nivel(1)
	if l.is_empty():
		print("SONDA SAVE: nenhum lugar de nível 1")
		j.fechar(1)
		return
	var g0 := so.gravados
	if not await _estudo(l, false):
		return
	var g1 := so.gravados
	print("SONDA SAVE: depois do estudo (luta %s, estado %d): gravou na luta? %s" % [so.luta, so.estado, g1 > g0])
	# longe do lugar, a horda desiste; a calma grava
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * (ModoSonda.DESISTE + 20.0), lp - de_onde * 200.0)
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 3.0
	while so.gravados == g1 and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA SAVE: na calma gravou? %s (luta %s, %.1f s de jogo)" % [so.gravados > g1, so.luta, (Time.get_ticks_msec() - t0) * 3.0 / 1000.0])
	# a partida mexida
	var sa := so.armas
	for id in ["foguetes", "minas", "aranha", "apoio", "drone_forte", "corrida"]:
		so.compradas.append(id)
		so._aplicar(id)
	so.pendentes.append("blindagem")
	so.pintura_pedida = {"torre": "noite", "patas": "alerta"}  # (a pintura pedida aos drones, relatório §307)
	so.xp = 777
	so.corpo.vida = so.corpo.vida_max * 0.6
	so.drone.vida = so.drone.vida_max * 0.7
	so.corpo.balas_estoque = 123
	so.corpo.foguetes = 4
	so.corpo.reserva_foguetes = 5
	sa.minas = 2
	sa.aranha.ja_caida()
	sa.apoios[0].balas = 17
	j.ninhos._cair(0)
	j.ninhos.lista[1]["vida"] = Ninhos.VIDA * 0.4
	j.ninhos.lista[1]["guardas"] = 1
	so.destrocos.ler(0)
	var rev := so.destrocos.revelar(0)
	so.caixas_lidas += 1
	so.dia_noite.hora = 0.42
	_por_sonda(_ponto_calmo(5, 260.0), Vector3.ZERO)
	await _segundos(1.5)
	var ok := j.gravar_agora()  # (como a pausa, ao sair)
	# uma cópia para a foto da órbita (`--foto-orbita`), que confere o Continuar pelo menu
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_TESTE), ProjectSettings.globalize_path("user://teste_inicio.save"))
	_save_antes = so.retrato()
	var an := so.corpo.andador
	_save_extra = {"metralhas": an.metralhas.size(), "foguetes": an.foguetes[0].visible, "vida_max": so.corpo.vida_max,
		"drone_max": so.drone.vida_max, "vel_frente": an.vel_frente, "sondas": int(ArquivoTerra.dados["sondas"]),
		"revelado": int(rev.get("id", -1)), "planeta": TerrenoTeste.mundo().nome}
	print("SONDA SAVE: gravou ao sair? %s (calma %s); %s; extra %s" % [ok, so.calma(), so.resumo(), _save_extra])
	await _tela("save_antes")
	# o Continuar: o jogo montado de novo, pelo save
	volta_do_save = true
	Salvo.continuar = true
	Engine.time_scale = 1.0
	for tipo in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for pl in get_tree().root.find_children("*", tipo, true, false):
			pl.call("stop")
	get_tree().reload_current_scene()


## A volta pelo save: o retrato tem de ser o mesmo, campo por campo, e o que se vê também.
func _save_volta() -> void:
	volta_do_save = false
	var r := so.retrato()
	var erros: Array[String] = []
	for k: String in _save_antes:
		if not r.has(k):
			erros.append("%s faltou" % k)
		elif not _save_igual(k, _save_antes[k], r[k]):
			erros.append("%s: %s -> %s" % [k, str(_save_antes[k]), str(r[k])])
	print("SONDA SAVE: de volta (%s): %d campos, %d diferentes%s" % ["sim" if so.de_volta else "NÃO", _save_antes.size(), erros.size(),
		(": " + "; ".join(erros)) if not erros.is_empty() else ""])
	var an := so.corpo.andador
	var sa := so.armas
	var agora := {"metralhas": an.metralhas.size(), "foguetes": an.foguetes[0].visible, "vida_max": so.corpo.vida_max,
		"drone_max": so.drone.vida_max, "vel_frente": an.vel_frente, "sondas": int(ArquivoTerra.dados["sondas"]),
		"revelado": int(_save_extra["revelado"]), "planeta": TerrenoTeste.mundo().nome}
	var lr := so._lugar_id(int(_save_extra["revelado"]))
	print("SONDA SAVE: o que se vê igual? %s (antes %s, agora %s); ninho 0 caído %s, ninho 1 vida %d; caixa 0 lida %s; o lugar revelado marcado %s; aranha caída %s, apoio 0 com %d balas; hora %.2f; registro %d" % [
		str(agora) == str(_save_extra), _save_extra, agora, j.ninhos.morto(0), int(j.ninhos.lista[1]["vida"]),
		so.destrocos.lista[0]["lido"], bool(lr.get("revelado", false)), sa.aranha.estado == AranhaGuarda.E.CAIU, sa.apoios[0].balas,
		so.dia_noite.hora, ArquivoTerra.partida_atual()])
	await _segundos(2.0)
	cam = Camera3D.new()
	j.add_child(cam)
	await _tela("save_volta")
	# a peça pendente: a base manda os drones quando a calma se firma
	var vm := so.corpo.vida_max
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 3.0
	while not so.pendentes.is_empty() and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA SAVE: a blindagem pendente chegou? %s (instaladas %d, vida máxima %d -> %d)" % [so.pendentes.is_empty() and so.compradas.has("blindagem"),
		so.instaladas, int(vm), int(so.corpo.vida_max)])
	# a vitória grava a sonda ficando no planeta; ficando, a partida segue; a derrota apaga o save
	j.partida.vencer("o bot do save")
	await _segundos(0.5)
	var s := Salvo.ler()
	print("SONDA SAVE: vencida: o save tem a sonda ficando? %s" % bool(s.get("retrato", {}).get("estudado", false)))
	j.ficar_no_planeta()
	await _segundos(1.0)
	so.drone.presa_ativa = true  # (guardado no corpo, o drone não leva mordida)
	so.drone.vida = 1.0
	so.drone.levar_mordida(10.0)
	await _segundos(0.5)
	print("SONDA SAVE: perdida: o save sumiu? %s (fase %d)" % [not Salvo.existe(), j.partida.fase])
	Salvo.apagar()
	print("SONDA SAVE OK (%d fotos)" % _n)
	j.fechar(0)


func _save_igual(k: String, a: Variant, b: Variant) -> bool:
	match k:
		"pos":
			var pa: Vector3 = a
			var pb: Vector3 = b
			return Vector2(pa.x - pb.x, pa.z - pb.z).length() < 0.05 and absf(pa.y - pb.y) < 1.0
		"rumo":
			return absf(angle_difference(float(a), float(b))) < 0.05
	return var_to_str(a) == var_to_str(b)


# ---------------------------------------------------------------- o próximo planeta pela tela do fim

## A derrota e o ✕ (o botão A do controle) na tela do fim, apertado e solto como um dedo: tem de chegar ao planeta
## seguinte, pelo menu e pela descida.
func _proximo() -> void:
	so.drone.presa_ativa = true
	so.drone.vida = 1.0
	so.drone.levar_mordida(10.0)
	await _segundos(1.5)
	print("SONDA PROXIMO: a partida acabou? %s; o ✕ na tela do fim" % (j.partida.fase == Partida.Fase.FIM))
	_proximo_fase = 1
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_A
	ev.pressed = true
	Input.parse_input_event(ev)
	get_tree().create_timer(0.15, true, false, true).timeout.connect(FotoSonda._soltar_a)


static func _soltar_a() -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_A
	ev.pressed = false
	Input.parse_input_event(ev)
	print("SONDA PROXIMO: ✕ solto")


# ---------------------------------------------------------------- a horda depois do estudo (relatório §167)

## Um estudo de nível 1; depois, a sonda para de atirar e anda 40 m para fora do lugar (menos que `DESISTE`): os
## que sobraram têm de vir atrás dela, não ficar girando em volta do lugar, e desistir em `DESISTE_T` s.
var _na_agua := 0
var _mais_fundo := 0.0
var _olha_agua := false


func _horda_depois() -> void:
	_olha_agua = TerrenoTeste.mundo().agua_nivel > -INF
	var l := _lugar_nivel(1)
	if l.is_empty() or not await _estudo(l, false):
		return
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	var p := lp - de_onde * 40.0
	_por_sonda(p, lp)
	var t0 := Time.get_ticks_msec()
	for k in 5:
		await _segundos(2.0)
		var o := so.onde()
		print("SONDA HORDA: %d s: luta %s, vivos %d; a até 12 m da sonda %d, a até 12 m do lugar %d" % [(Time.get_ticks_msec() - t0) / 1000,
			so.luta, int(_sim.vivos()), int(_sim.contar(o, 12.0)), int(_sim.contar(lp, 12.0))])
	print("SONDA HORDA: insetos que pisaram na água no estudo: %d (o mais fundo %.2f m)" % [_na_agua, _mais_fundo])
	await _tela_olhando("horda_atras_da_sonda", lp)
	while so.luta and Time.get_ticks_msec() - t0 < 70000:
		await get_tree().process_frame
	print("SONDA HORDA: acabou %d s depois de a sonda sair do lugar (luta %s)" % [(Time.get_ticks_msec() - t0) / 1000, so.luta])
	print("SONDA HORDA OK")
	j.fechar(0)


## A câmera atrás do drone voltando à base (`--camera-drone`, PLANO-SONDA §8).
func _camera_drone() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 144
	var base := so._sobre_a_base()
	var fora := Vector3(base.x, 0, base.z) + Vector3(1, 0, 0.4).normalized() * 260.0
	_por_sonda(fora, Vector3(base.x, 0, base.z))
	await _segundos(1.5)
	so.corpo.vida = 1.0
	so.corpo._mordido(10.0)
	var t0 := Time.get_ticks_msec()
	while so.estado != ModoSonda.Drone.PARA_BASE and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	await _segundos(1.5)  # a câmera chega no drone
	var c3: Camera3D = j.camera.cam
	var antes := Vector2.INF
	var agora := Vector2.INF
	var pulos_agora: Array[float] = []
	var pulos_antes: Array[float] = []
	var quadros := 0
	t0 = Time.get_ticks_msec()
	while so.estado == ModoSonda.Drone.PARA_BASE and Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
		quadros += 1
		var a := c3.unproject_position(so.drone.pos_suave())
		var b := c3.unproject_position(so.drone.global_position)
		if agora != Vector2.INF:
			pulos_agora.append(a.distance_to(agora))
			pulos_antes.append(b.distance_to(antes))
		agora = a
		antes = b
	var segs := (Time.get_ticks_msec() - t0) / 1000.0
	print("SONDA CAMERA: %d quadros em %.1f s (%.0f fps); o drone anda na tela, por quadro: desenhado entre os passos média %.2f px, máximo %.2f px; nos passos média %.2f px, máximo %.2f px" % [
		quadros, segs, quadros / maxf(0.01, segs), _media(pulos_agora), _maximo(pulos_agora), _media(pulos_antes), _maximo(pulos_antes)])
	await _tela("camera_drone")
	j.fechar(0)


static func _media(v: Array[float]) -> float:
	var s := 0.0
	for x in v:
		s += x
	return s / maxf(1.0, v.size())


static func _maximo(v: Array[float]) -> float:
	var m := 0.0
	for x in v:
		m = maxf(m, x)
	return m


## Onde os tiros batem (`--impacto`, P6).
func _impacto() -> void:
	var c := so.corpo
	var an := c.andador
	var sa: SondaArmas = so.armas
	c.auto = true
	sa.auto = true
	Visceral.contagem.clear()
	# 1. a metralhadora no chão aberto, a 25 m
	var a := an.global_position
	var fr := -an.global_basis.z.normalized()
	var alvo := a + fr * 25.0
	alvo.y = TerrenoTeste.altura(alvo.x, alvo.z)
	await _impacto_fogo("chao", alvo, fr)
	# o fps com a rajada no chão e sem ela (o Mac é a referência de máquina fraca)
	var parado := await _medir(2.0)
	c.auto_metralha = true
	await _segundos(1.5)
	var atirando := await _medir(3.0)
	c.auto_metralha = false
	print("SONDA IMPACTO: fps parado %.0f, com a rajada no chão %.0f" % [parado, atirando])
	await _segundos(1.0)
	# 2. o canhão no mesmo chão, um pouco adiante
	sa.instalar("canhao")
	await _segundos(0.5)
	var alvo2 := a + fr * 40.0
	alvo2.y = TerrenoTeste.altura(alvo2.x, alvo2.z)
	_olhar_para(alvo2)
	c.auto_mira = alvo2
	await _segundos(1.2)
	var obuses0 := sa.obuses
	sa.auto_canhao = true
	var t1 := Time.get_ticks_msec()
	while sa.obuses == obuses0 and Time.get_ticks_msec() - t1 < 3000:
		await get_tree().physics_frame
	sa.auto_canhao = false
	print("SONDA IMPACTO: o canhão atirou? %s" % (sa.obuses < obuses0))
	await _segundos(a.distance_to(alvo2) / Num.CERCO_CANHAO_VEL + 0.05)
	await _foto_ja("impacto_canhao_jogo")
	await _vista_ja("impacto_canhao_perto", alvo2 - fr * 9.0 + an.global_basis.x * 5.0 + Vector3(0, 3.5, 0), alvo2)
	await _segundos(1.5)
	await _vista_ja("impacto_canhao_depois", alvo2 - fr * 7.0 + an.global_basis.x * 3.0 + Vector3(0, 3.0, 0), alvo2)
	# 2b. na água (pedido dele): um lago a 18 a 45 m da sonda, se o planeta tiver
	await _impacto_agua()
	# 3. numa pedra do chão (a flora sólida, camada 2): a primeira que um raio acha em volta da sonda, de 12 a 45 m
	var na_pedra := Vector3.INF
	var de_onde := fr
	var w := an.get_world_3d().direct_space_state
	for volta in 24:
		var ang := volta * TAU / 24.0
		var rumo := Vector3(sin(ang), 0, cos(ang))
		var de := an.global_position + Vector3(0, 1.2, 0) + rumo * 12.0
		var q := PhysicsRayQueryParameters3D.create(de, de + rumo * 33.0, 2)
		var hit := w.intersect_ray(q)
		if not hit.is_empty():
			na_pedra = hit["position"]
			de_onde = rumo
			break
	print("SONDA IMPACTO: pedra %s" % ("a %d m" % roundi(an.global_position.distance_to(na_pedra)) if na_pedra.is_finite() else "não achada"))
	if not na_pedra.is_finite():
		na_pedra = a + fr * 30.0 + Vector3(0, 1.0, 0)
	await _impacto_fogo("pedra", na_pedra, de_onde)
	# 4. nos insetos: um estudo de nível 1, e a metralhadora no inseto mais perto
	var l1 := _lugar_nivel(1)
	var lp: Vector3 = l1["pos"]
	de_onde = Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l1["id"]), 2.0))), lp)
	await _segundos(1.2)
	so._comecar_estudo(so.lugar_perto())
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 25000 and _sim.vivos() < 6:
		await get_tree().process_frame
	_atirando = true
	var fotos := 0
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000 and fotos < 3:
		await get_tree().process_frame
		var u: Vector3 = Visceral.da_cena(self).ultimo_acerto if Visceral.da_cena(self) else Vector3.INF
		var m := _mais_perto(an.global_position, 30.0)
		if m.is_finite() and m.distance_to(an.global_position) < 26.0 and int(Visceral.contagem.get("acerto", 0)) > fotos * 6 + 2:
			_olhar_para(m)
			await _foto_ja("impacto_inseto_jogo_%d" % fotos)
			var lado := an.global_basis.x.normalized()
			await _vista_ja("impacto_inseto_perto_%d" % fotos, m + lado * 4.0 - (m - an.global_position).normalized() * 3.0 + Vector3(0, 2.2, 0), m)
			fotos += 1
			await _segundos(0.6)
	_atirando = false
	c.auto_metralha = false
	await _segundos(1.0)
	var mm := Visceral.da_cena(self).ultima_morte if Visceral.da_cena(self) else Vector3.INF
	if mm.is_finite():
		await _vista_ja("impacto_mortes_depois", mm + Vector3(4.0, 3.0, 4.0), mm)
	print("SONDA IMPACTO: contas %s; efeitos %s; no chão %s" % [Visceral.contagem, EfeitosTiro.contagem,
		Visceral.da_cena(self).numeros() if Visceral.da_cena(self) else {}])
	print("SONDA IMPACTO OK")
	j.fechar(0)


## A metralhadora e o canhão num lago perto (P6): o respingo, e não a terra no fundo.
func _impacto_agua() -> void:
	var m := TerrenoTeste.mundo()
	if m.agua_nivel == -INF or m.lagos_de_gelo:
		print("SONDA IMPACTO: este planeta não tem água aberta")
		return
	var an := so.corpo.andador
	var c := so.corpo
	var sa: SondaArmas = so.armas
	# um lago: procura em volta da sonda; sem nenhum perto, vai para a beira do mais perto que achar
	var agua := Vector3.INF
	for raio in [25.0, 35.0, 45.0, 80.0, 140.0, 220.0, 320.0]:
		for k in 36:
			var ang := k * TAU / 36.0
			var p: Vector3 = an.global_position + Vector3(sin(ang), 0, cos(ang)) * float(raio)
			if m.agua(p.x, p.z) > -INF and m.agua_nivel - m.altura(p.x, p.z) > 0.6:
				agua = Vector3(p.x, m.agua_nivel, p.z)
				break
		if agua.is_finite():
			break
	if not agua.is_finite():
		print("SONDA IMPACTO: nenhum lago achado")
		return
	var de_onde := Vector3(agua.x - an.global_position.x, 0, agua.z - an.global_position.z).normalized()
	if an.global_position.distance_to(agua) > 50.0:
		# a sonda a 28 m do lago, num ponto seco do caminho
		var p := agua - de_onde * 28.0
		for k in 20:
			if m.agua(p.x, p.z) == -INF:
				break
			p -= de_onde * 4.0
		_por_sonda(p, agua)
		await _segundos(1.0)
	var antes := int(Visceral.contagem.get("agua", 0))
	await _impacto_fogo("agua", agua, de_onde)
	print("SONDA IMPACTO: na água, %d balas respingaram (a %d m)" % [int(Visceral.contagem.get("agua", 0)) - antes,
		roundi(an.global_position.distance_to(agua))])
	var alvo := agua + de_onde * 6.0
	if m.agua(alvo.x, alvo.z) == -INF:
		alvo = agua
	_olhar_para(alvo)
	c.auto_mira = Vector3(alvo.x, m.altura(alvo.x, alvo.z), alvo.z)  # (a mira pega o fundo, como a do jogador)
	await _segundos(1.2)
	var obuses0 := sa.obuses
	var grandes := int(Visceral.contagem.get("agua_grande", 0))
	sa.auto_canhao = true
	var t1 := Time.get_ticks_msec()
	while sa.obuses == obuses0 and Time.get_ticks_msec() - t1 < 3000:
		await get_tree().physics_frame
	sa.auto_canhao = false
	await _segundos(an.global_position.distance_to(alvo) / Num.CERCO_CANHAO_VEL + 0.5)  # (a coluna sobe)
	await _foto_ja("impacto_agua_canhao_jogo")
	await _vista_ja("impacto_agua_canhao_perto", alvo - de_onde * 14.0 + Vector3(0, 4.0, 0), alvo + Vector3(0, 3.0, 0))
	print("SONDA IMPACTO: o canhão na água: %d coluna(s) d'água" % (int(Visceral.contagem.get("agua_grande", 0)) - grandes))
	await _segundos(1.5)


## A metralhadora em `alvo` por 1,2 s, com as fotos no meio do fogo e logo depois.
func _impacto_fogo(nome: String, alvo: Vector3, fr: Vector3) -> void:
	var c := so.corpo
	_olhar_para(alvo)
	c.auto_mira = alvo
	await _segundos(1.0)  # a torre vira
	c.auto_metralha = true
	await _segundos(1.8)  # (os canos pegam velocidade e a rajada assenta)
	await _foto_ja("impacto_%s_jogo" % nome)
	var lado := Vector3(-fr.z, 0, fr.x)
	await _vista_ja("impacto_%s_perto" % nome, alvo - fr * 6.0 + lado * 3.5 + Vector3(0, 2.5, 0), alvo)
	await _segundos(0.4)
	c.auto_metralha = false
	await _segundos(0.5)
	await _vista_ja("impacto_%s_depois" % nome, alvo - fr * 5.0 + lado * 2.5 + Vector3(0, 2.2, 0), alvo)


func _olhar_para(alvo: Vector3) -> void:
	var d := alvo - so.corpo.andador.global_position
	j.camera.yaw = atan2(-d.x, -d.z)
	j.camera.pitch = -0.18


## A foto da câmera do jogo agora, sem esperar (o efeito some depressa).
func _foto_ja(nome: String) -> void:
	j.camera.cam.make_current()
	await get_tree().process_frame
	_n += 1
	await j.foto("sonda/%02d_%s" % [_n, nome])


func _vista_ja(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	await get_tree().process_frame
	_n += 1
	await j.foto("sonda/%02d_%s" % [_n, nome])
	j.camera.cam.make_current()



# ---------------------------------------------------------------- as vistas retas (--vistas)

const CAMADA_VISTA := 1 << 19  # a camada 20: só o que vai na foto
const VISTAS := ["frente", "costas", "topo", "direita", "esquerda"]
const VISTA_PX := 1200


## O estúdio das vistas: a tela à parte, a câmera reta, o céu cinza e as três luzes presas nela. Devolve [tela, câmera].
func _estudio() -> Array:
	var sv := SubViewport.new()
	sv.size = Vector2i(VISTA_PX, VISTA_PX)
	sv.world_3d = get_viewport().world_3d
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var cv := Camera3D.new()
	cv.projection = Camera3D.PROJECTION_ORTHOGONAL
	cv.cull_mask = CAMADA_VISTA
	cv.near = 0.05
	cv.far = 200.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("262a31")
	# um céu cinza de estúdio só para o metal ter o que refletir (o fundo segue liso)
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color("a9b2bf")
	ceu.sky_horizon_color = Color("d2d7de")
	ceu.ground_horizon_color = Color("8a9098")
	ceu.ground_bottom_color = Color("444950")
	ceu.sun_angle_max = 0.5
	env.sky = Sky.new()
	env.sky.sky_material = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	cv.environment = env
	sv.add_child(cv)
	cv.current = true
	# a luz de estúdio presa na câmera: a mesma em toda vista (a principal do alto à esquerda, a de enchimento da
	# direita e a de contorno por trás)
	for l in [[Vector3(0.45, -0.6, -1.0), 1.5, true], [Vector3(-0.7, 0.25, -1.0), 0.35, false], [Vector3(-0.2, -0.35, 1.0), 0.7, false]]:
		var luz := DirectionalLight3D.new()
		luz.light_cull_mask = CAMADA_VISTA
		luz.light_energy = l[1]
		luz.shadow_enabled = l[2]
		luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		luz.directional_shadow_max_distance = 80.0
		luz.transform = Transform3D(Basis.looking_at((l[0] as Vector3).normalized(), Vector3.UP), Vector3.ZERO)
		cv.add_child(luz)
	return [sv, cv]


func _vistas() -> void:
	await _hora(12.0)
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/vistas")
	DirAccess.make_dir_recursive_absolute(pasta)
	var medidas := {}
	var est := _estudio()
	var sv: SubViewport = est[0]
	var cv: Camera3D = est[1]
	var c := so.corpo
	var an := c.andador
	var sa := so.armas
	# a torre e as armas olham para onde a câmera do jogo olha: para a frente da sonda
	j.camera.yaw = an.global_rotation.y
	j.camera.pitch = -0.12
	# a sonda crua, como começa (com o drone na doca)
	await _segundos(2.5)
	medidas["sonda_crua"] = await _vistas_de([an, so.drone], an, cv, sv, pasta, "sonda_crua", sv)
	# com tudo
	for m in ModoSonda.MELHORIAS:
		var id := String(m["id"])
		if not so.compradas.has(id):
			so.compradas.append(id)
			so._aplicar(id)
	await _segundos(1.5)
	var raizes: Array[Node3D] = [an, so.drone]
	if sa.aranha:
		raizes.append(sa.aranha)
	for d in sa.apoios:
		raizes.append(d)
	print("SONDA VISTAS: instaladas %s" % [sa.tem.keys()])
	medidas["sonda_completa"] = await _vistas_de(raizes, an, cv, sv, pasta, "sonda_completa", sv)
	# o drone sozinho, no alto, longe de tudo
	var dr := DroneEstudo.new()
	dr.name = "DroneVista"
	j.add_child(dr)
	dr.global_transform = Transform3D(an.global_basis, an.global_position + Vector3(0, 300, 0))
	await _segundos(0.3)
	medidas["drone"] = await _vistas_de([dr], dr, cv, sv, pasta, "drone", sv)
	var arq := FileAccess.open(pasta.path_join("vistas.json"), FileAccess.WRITE)
	arq.store_string(JSON.stringify(medidas, "  "))
	arq.close()
	print("SONDA VISTAS OK")
	j.fechar(0)


## Com `--vistas-drone` (ele, 2026-12-16: "fotos do drone que fica na sonda e as medidas"): o drone encaixado na sonda,
## no mundo (de frente, onde fica a escotilha: de perto, de lado e de longe); depois, no estúdio, o drone sozinho nas cinco vistas retas e de três
## quartos, e a sonda crua com ele na doca. Em tools/capturas/vistas_drone/ (as do mundo em tools/capturas/sonda/), com
## as medidas em medidas.json: a caixa do drone, a de cada peça, onde ele fica na sonda e a caixa da sonda.
func _vistas_drone() -> void:
	await _hora(12.0)
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/vistas_drone")
	DirAccess.make_dir_recursive_absolute(pasta)
	var an := so.corpo.andador
	j.camera.yaw = an.global_rotation.y
	j.camera.pitch = -0.12
	j.hud_jogo.visible = false
	j.hud.visible = false
	so.bando._espera = 9999.0
	await _segundos(2.5)
	var b := an.global_basis.orthonormalized()
	var atras := b.z
	var lado := b.x
	var dp := so.drone.global_position
	# no mundo, encaixado (a doca é a escotilha da frente do casco)
	await _vista("drone_doca_perto", dp - atras * 1.5 + lado * 0.6 + Vector3(0, 0.2, 0), dp)
	await _vista("drone_doca_lado", dp - atras * 1.3 - lado * 1.4 + Vector3(0, 0.7, 0), dp)
	await _vista("drone_doca_longe", an.global_position - atras * 7.0 + lado * 3.5 + Vector3(0, 2.4, 0), an.global_position + Vector3(0, 1.3, 0))
	# as medidas na doca: onde o drone fica na sonda
	var inv_an := an.global_transform.affine_inverse()
	var caixa_d := AABB()
	var primeira := true
	for mi in _malhas(so.drone):
		var a: AABB = (inv_an * mi.global_transform) * mi.get_aabb()
		caixa_d = a if primeira else caixa_d.merge(a)
		primeira = false
	var chao := TerrenoTeste.altura(an.global_position.x, an.global_position.z) - an.global_position.y  # (no quadro da sonda)
	var caixa_s := AABB()
	primeira = true
	for mi in _malhas(an):
		var a: AABB = (inv_an * mi.global_transform) * mi.get_aabb()
		caixa_s = a if primeira else caixa_s.merge(a)
		primeira = false
	var med := {}
	med["doca"] = {
		"meio_do_drone_na_sonda": [caixa_d.get_center().x, caixa_d.get_center().y, caixa_d.get_center().z],
		"baixo_do_drone_acima_do_chao": caixa_d.position.y - chao,
		"alto_do_drone_acima_do_chao": caixa_d.end.y - chao,
		"alto_da_sonda_acima_do_chao": caixa_s.end.y - chao,
		"trás_da_sonda": caixa_s.end.z,
		"trás_do_drone": caixa_d.end.z,
	}
	# no estúdio
	var est := _estudio()
	var sv: SubViewport = est[0]
	var cv: Camera3D = est[1]
	med["sonda_com_drone"] = await _vistas_de([an, so.drone], an, cv, sv, pasta, "sonda", sv)
	var dr := DroneEstudo.new()
	dr.name = "DroneVista"
	j.add_child(dr)
	dr.global_transform = Transform3D(an.global_basis, an.global_position + Vector3(0, 300, 0))
	await _segundos(0.3)
	med["drone"] = await _vistas_de([dr], dr, cv, sv, pasta, "drone", sv)
	await _tres_quartos([dr], dr, cv, sv, pasta, "drone")
	var inv := dr.global_transform.affine_inverse()
	var pecas := []
	for mi in _malhas(dr):
		var a: AABB = (inv * mi.global_transform) * mi.get_aabb()
		pecas.append({"nome": String(mi.name), "caixa": [a.size.x, a.size.y, a.size.z], "meio": [a.get_center().x, a.get_center().y, a.get_center().z]})
	pecas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return float(x["caixa"][0]) * float(x["caixa"][1]) * float(x["caixa"][2]) > float(y["caixa"][0]) * float(y["caixa"][1]) * float(y["caixa"][2]))
	med["pecas_do_drone"] = pecas
	med["raio_de_mordida"] = dr.raio_presa
	var arq := FileAccess.open(pasta.path_join("medidas.json"), FileAccess.WRITE)
	arq.store_string(JSON.stringify(med, "  "))
	arq.close()
	print("SONDA VISTAS DRONE: drone %s; doca %s" % [med["drone"], med["doca"]])
	print("SONDA VISTAS DRONE OK")
	j.fechar(0)


## O corpo sem as patas e a torre sozinha (ele, 2026-12-09, para rascunhar por cima): com tudo instalado, cada um nas
## cinco vistas retas e numa foto de três quartos, em tools/capturas/pecas/ (a folha: tools/folha_pecas.py).
func _pecas() -> void:
	await _hora(12.0)
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/pecas")
	DirAccess.make_dir_recursive_absolute(pasta)
	var est := _estudio()
	var sv: SubViewport = est[0]
	var cv: Camera3D = est[1]
	var an := so.corpo.andador
	j.camera.yaw = an.global_rotation.y  # (a torre e as armas olham para a frente da sonda)
	j.camera.pitch = 0.0
	# com `--cru`, como começa: sem melhoria nenhuma (ele, 2026-12-09)
	var cru := "--cru" in OS.get_cmdline_user_args()
	var fim := "_cru" if cru else ""
	if not cru:
		for m in ModoSonda.MELHORIAS:
			var id := String(m["id"])
			if not so.compradas.has(id):
				so.compradas.append(id)
				so._aplicar(id)
	await _segundos(2.5)
	if "--extremos" in OS.get_cmdline_user_args():
		await _extremos(cv, sv, pasta)
		return
	var medidas := {}
	if FileAccess.file_exists(pasta.path_join("pecas.json")):
		medidas = JSON.parse_string(FileAccess.get_file_as_string(pasta.path_join("pecas.json")))
	medidas["torre" + fim] = await _vistas_de([an.torre], an, cv, sv, pasta, "torre" + fim, sv)
	await _tres_quartos([an.torre], an, cv, sv, pasta, "torre" + fim)
	# o corpo com a torre na bola, sem as patas (dos quadris para baixo); e depois sem a torre
	for q in an.casco.get_children():
		if String(q.name).begins_with("Quadril_"):
			(q as Node3D).visible = false
	await _segundos(0.3)
	medidas["conjunto" + fim] = await _vistas_de([an], an, cv, sv, pasta, "conjunto" + fim, sv)
	await _tres_quartos([an], an, cv, sv, pasta, "conjunto" + fim)
	an.torre.visible = false
	await _segundos(0.3)
	medidas["corpo" + fim] = await _vistas_de([an], an, cv, sv, pasta, "corpo" + fim, sv)
	await _tres_quartos([an], an, cv, sv, pasta, "corpo" + fim)
	var arq := FileAccess.open(pasta.path_join("pecas.json"), FileAccess.WRITE)
	arq.store_string(JSON.stringify(medidas, "  "))
	arq.close()
	print("SONDA PEÇAS OK %s" % medidas)
	j.fechar(0)


## As metralhadoras nos extremos dos berços (relatório §200), a torre para a frente e para o lado: a sonda inteira
## de lado e de três quartos, para ver se o cano entra no casco.
func _extremos(cv: Camera3D, sv: SubViewport, pasta: String) -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_mira = Vector3.INF  # (a pilotagem para de mirar; quem mira é o bot)
	for rumo in [["frente", 0.0], ["lado", -PI * 0.5]]:
		# os berços e a torre na bola no mesmo limite (relatório §202)
		for alto in [["baixo", Andador.ARMA_BAIXO, Andador.TORRE_BAIXO], ["cima", Andador.ARMA_CIMA, Andador.TORRE_CIMA]]:
			an.mirar(float(rumo[1]), float(alto[1]), float(alto[2]))
			await _segundos(0.3)
			var nome := "extremo_%s_%s" % [rumo[0], alto[0]]
			await _vistas_de([an], an, cv, sv, pasta, nome, sv)
			await _tres_quartos([an], an, cv, sv, pasta, nome)
	await _varredura()
	c.auto = false
	print("SONDA PEÇAS: extremos OK")
	j.fechar(0)


## O mapa de depressão (relatório §202): em cada rumo da torre (de 10° em 10°), o quanto o canhão (no munhão) e cada
## metralhadora (no berço) descem até um ponto do cano entrar numa peça fora da torre (a caixa da malha, no espaço
## dela, com 5 cm de folga; o casco pelas caixas de `CASCO_CAIXAS`). O canhão conta as
## patas paradas; as metralhadoras, só o corpo (as patas andam, e elas precisam alcançar os insetos nos pés). Imprime
## as tabelas para `Andador.DEPRESSAO_*`.
func _varredura() -> void:
	var an := so.corpo.andador
	so.armas.instalar("canhao")
	so.armas.instalar("metralhadora2")
	var canhao := an.peca("Canhao")
	var boca := an.peca("Canhao_Boca")
	var malhas: Array[MeshInstance3D] = []
	var corpo: Array[MeshInstance3D] = []  # sem as patas
	for mi in _malhas(an):
		if not an.torre.is_ancestor_of(mi) and mi != an.casco and mi != an.torre:
			malhas.append(mi)
			var no: Node = mi
			var perna := false
			while no != null and no != an.casco:
				perna = perna or str(no.name).begins_with("Coxa_")
				no = no.get_parent()
			if not perna:
				corpo.append(mi)
	# as patas, pelos pontos das malhas delas acima de 1,5 m (as caixas das canelas, deitadas, cobriam o vão entre os
	# joelhos e o canhão perdia 6° em volta toda, relatório §304)
	var joelhos := PackedVector3Array()
	for mi in malhas:
		if mi in corpo:
			continue
		for q in _nuvem(mi.mesh, 0.04):
			var w: Vector3 = mi.global_transform * q
			if (_modelo(an) * w).y > 1.5:
				joelhos.append(w)
	print("SONDA DEPRESSÃO: %d pontos das patas acima de 1,5 m" % joelhos.size())
	var tab := {"canhao": [], "E": [], "D": []}
	if "--so-prova" in OS.get_cmdline_user_args():
		tab.clear()
	for g in (36 if not tab.is_empty() else 0):
		# cada faixa de 10° vale o pior dos rumos de 2,5° em 2,5° dentro dela (as pontas incluídas)
		var pior := {"canhao": -99, "E": -99, "D": -99}
		for sub in 5:
			var rumo := deg_to_rad(g * 10.0 + sub * 2.5)
			# o canhão: desce no munhão de grau em grau até o cano bater (a torre só gira, relatório §298)
			var lim_c := 0
			an.torre.rotation = Vector3(0.0, rumo, 0.0)
			for d in range(0, roundi(rad_to_deg(-Andador.TORRE_BAIXO)) + 1):
				canhao.rotation.x = deg_to_rad(-d)
				if _bate(an, corpo, canhao.global_position, boca.global_position, CANHAO_FOLGA) \
						or _bate_pontos(joelhos, canhao.global_position, boca.global_position, CANHAO_FOLGA):
					break
				lim_c = -d
			canhao.rotation.x = 0.0
			pior["canhao"] = maxi(pior["canhao"], lim_c)
			# as metralhadoras: o berço desce até o cano bater
			for k in an.metralhas.size():
				var lado := "E" if str(an.metralhas[k].name).ends_with("E") else "D"
				var lim := 0
				for d in range(0, roundi(rad_to_deg(-Andador.ARMA_BAIXO)) + 1):
					for a in an.armas:
						a.rotation.x = deg_to_rad(-d)
					if _bate(an, corpo, an.metralhas[k].global_position, an.ponta(k)):
						break
					lim = -d
				pior[lado] = maxi(pior[lado], lim)
		for chave in pior:
			tab[chave].append(pior[chave])
	for chave in tab:
		print("SONDA DEPRESSÃO: const DEPRESSAO_%s: Array[int] = %s" % [str(chave).to_upper(), str(tab[chave])])
	# a prova do mapa que está no jogo: tudo o mais baixo que `Andador.mirar` deixa, de 5° em 5°
	var batidas: Array[String] = []
	for g in 360:
		an.mirar(deg_to_rad(g), -PI, -PI)
		if _bate(an, corpo, canhao.global_position, boca.global_position, CANHAO_FOLGA - 0.03) \
				or _bate_pontos(joelhos, canhao.global_position, boca.global_position, CANHAO_FOLGA - 0.03):
			batidas.append("%d° canhão em %s" % [g, _bateu])
		for k in an.metralhas.size():
			if _bate(an, corpo, an.metralhas[k].global_position, an.ponta(k)):
				batidas.append("%d° %s em %s" % [g, an.metralhas[k].name, _bateu])
	print("SONDA DEPRESSÃO: com o mapa do jogo, tudo para baixo: %s" % ("nada bate" if batidas.is_empty() else ", ".join(batidas)))
	an.mirar(0.0, 0.0, 0.0)


var _bateu := ""  # a peça da última batida (para o relatório da varredura)
## O cano do canhão tem 9 cm de raio e passa por cima dos joelhos, que sobem até 9 cm andando (relatório §304): a
## linha do meio dele fica a isto das caixas das peças (eram 5 cm, e o cano passava a uns 6 cm do joelho do meio parado).
const CANHAO_FOLGA := 0.15


## O casco no espaço dele (o pivô na altura dos quadris, 1,134 m): [meia largura, topo, meio comprimento] de cada
## caixa. A sonda do refino (tools/sonda_refino.py, relatório §304): os ombros do meio, a casca em quatro degraus e o
## anel onde a torre gira.
const CASCO_CAIXAS := [[0.575, 1.663 - 1.134, 0.18], [0.40, 1.60 - 1.134, 0.745], [0.39, 1.70 - 1.134, 0.70],
	[0.34, 1.80 - 1.134, 0.65], [0.30, 1.86 - 1.134, 0.68], [0.28, 1.96 - 1.134, 0.31]]


## Algum dos pontos fica a menos de `raio` da reta de `de` a `ate`?
func _bate_pontos(pts: PackedVector3Array, de: Vector3, ate: Vector3, raio: float) -> bool:
	var d := ate - de
	var l2 := d.length_squared()
	for q in pts:
		var t := clampf((q - de).dot(d) / l2, 0.0, 1.0)
		if q.distance_squared_to(de + d * t) < raio * raio:
			_bateu = "uma pata"
			return true
	return false


func _bate(an: Andador, malhas: Array[MeshInstance3D], de: Vector3, ate: Vector3, folga := 0.05) -> bool:
	var inv := an.casco.global_transform.affine_inverse()
	for t in 13:
		var q := de.lerp(ate, t / 12.0)
		var nq := inv * q
		for cx in CASCO_CAIXAS:  # o casco (que leva a bola) por caixas: o teto e os ombros do corpo B
			if nq.y < cx[1] and absf(nq.x) < cx[0] and absf(nq.z) < cx[2]:
				_bateu = "casco"
				return true
		for mi in malhas:
			if mi.get_aabb().grow(folga).has_point(mi.global_transform.affine_inverse() * q):
				_bateu = str(mi.get_parent().name) + "/" + str(mi.name)
				return true
	return false


## Uma foto de três quartos de `raizes` (da frente, pela esquerda e de cima), com a perspectiva de uma lente longa e as
## luzes do estúdio viradas com ela.
func _tres_quartos(raizes: Array, base: Node3D, cv: Camera3D, sv: SubViewport, pasta: String, nome: String) -> void:
	_isolar(raizes, sv)
	var inv := base.global_transform.affine_inverse()
	var caixa := AABB()
	var primeira := true
	for r in raizes:
		for mi in _malhas(r):
			var a: AABB = (inv * mi.global_transform) * mi.get_aabb()
			caixa = a if primeira else caixa.merge(a)
			primeira = false
	var b := base.global_basis.orthonormalized()
	var meio := base.global_transform * caixa.get_center()
	var cp := Camera3D.new()
	cp.cull_mask = CAMADA_VISTA
	cp.fov = 26.0
	cp.environment = cv.environment
	sv.add_child(cp)
	var raio := caixa.size.length() * 0.5
	var d := (b * Vector3(-0.85, 0.6, -1.0)).normalized()
	var dist := raio / sin(deg_to_rad(cp.fov * 0.5))
	# a distância e o meio em que os cantos das malhas ocupam 88% do quadro, centrados (os da caixa toda sobram nos
	# cantos vazios: a antena e o canhão só espetam no meio)
	var cantos: Array[Vector3] = []
	for r in raizes:
		for mi in _malhas(r):
			var ab := mi.get_aabb()
			for e in 8:
				cantos.append(mi.global_transform * ab.get_endpoint(e))
	var dir := Basis.looking_at(-d, Vector3.UP)
	var alvo := tan(deg_to_rad(cp.fov * 0.5)) * 0.88
	for k in 6:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q in cantos:
			var v := q - meio
			var z := dist - v.dot(d)
			var t := Vector2(v.dot(dir.x), v.dot(dir.y)) / z
			lo = lo.min(t)
			hi = hi.max(t)
		var c := (lo + hi) * 0.5
		meio += (dir.x * c.x + dir.y * c.y) * dist
		dist *= maxf(hi.x - lo.x, hi.y - lo.y) * 0.5 / alvo
	cp.near = 0.05
	cp.far = dist + raio * 4.0
	cp.global_transform = Transform3D(Basis.looking_at(-d, Vector3.UP), meio + d * dist)
	cv.global_transform = cp.global_transform  # (as luzes vão presas na câmera reta)
	cp.current = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var caminho := pasta.path_join("%s_tres_quartos.png" % nome)
	sv.get_texture().get_image().save_png(caminho)
	print("SONDA VISTAS: %s" % caminho)
	cv.current = true
	cp.queue_free()


## As cinco vistas de `raizes` no quadro de `base` (a frente é o -Z dele), todas na mesma escala. Devolve as medidas
## (m): o lado do quadro e a caixa do que foi fotografado.
func _vistas_de(raizes: Array, base: Node3D, cv: Camera3D, sv: SubViewport, pasta: String, nome: String, rig: Node) -> Dictionary:
	_isolar(raizes, rig)
	var inv := base.global_transform.affine_inverse()
	var caixa := AABB()
	var primeira := true
	for r in raizes:
		for mi in _malhas(r):
			var a: AABB = (inv * mi.global_transform) * mi.get_aabb()
			caixa = a if primeira else caixa.merge(a)
			primeira = false
	var lado := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z)) * 1.12
	var meio := base.global_transform * caixa.get_center()
	var b := base.global_basis.orthonormalized()
	cv.size = lado
	var dirs := {"frente": [-b.z, b.y], "costas": [b.z, b.y], "topo": [b.y, -b.z], "direita": [b.x, b.y], "esquerda": [-b.x, b.y]}
	for v in VISTAS:
		var d: Vector3 = dirs[v][0]
		cv.global_transform = Transform3D(Basis.looking_at(-d, dirs[v][1]), meio + d * 40.0)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		var caminho := pasta.path_join("%s_%s.png" % [nome, v])
		img.save_png(caminho)
		print("SONDA VISTAS: %s (%.2f m no quadro)" % [caminho, lado])
	return {"lado": lado, "caixa": [caixa.size.x, caixa.size.y, caixa.size.z]}


func _malhas(r: Node) -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	if r is MeshInstance3D and (r as MeshInstance3D).is_visible_in_tree() and (r as MeshInstance3D).mesh != null:
		lista.append(r)
	for f in r.get_children():
		lista.append_array(_malhas(f))
	return lista


## Só `raizes` na camada da foto; as luzes do mundo deixam de acender nela (as delas mesmas seguem).
func _isolar(raizes: Array, rig: Node) -> void:
	var pilha: Array[Node] = [get_tree().root]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		pilha.append_array(n.get_children())
		if rig.is_ancestor_of(n):
			continue
		var dentro := false
		for r in raizes:
			if r == n or (r as Node).is_ancestor_of(n):
				dentro = true
				break
		if n is Light3D:
			if not dentro:
				(n as Light3D).light_cull_mask &= ~CAMADA_VISTA
		elif n is VisualInstance3D:
			var vi := n as VisualInstance3D
			vi.layers = CAMADA_VISTA if dentro else vi.layers & ~CAMADA_VISTA


# ---------------------------------------------------------------- os destacáveis de perto (--destacaveis)

func _destacaveis() -> void:
	await _hora(0.3)  # (era 12.0, que no relógio de frações é o nascer do sol)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/destacaveis/jogo"))
	j.hud_jogo.visible = false
	var sa := so.armas
	for id in ["aranha", "apoio"]:
		so.compradas.append(id)
		so._aplicar(id)
	await _segundos(1.0)
	var an := so.corpo.andador
	var x := an.global_basis.x.normalized()
	var fr := (-an.global_basis.z).normalized()
	var up := Vector3.UP
	# guardados nas baias
	var ap_d := an.peca("Apoio_D").global_position
	var ap_e := an.peca("Apoio_E").global_position
	var ar := an.peca("Aranha").global_position
	var meio := (ap_d + ar) * 0.5
	await _foto_dest("baias_direita", meio + x * 3.4 + up * 0.5, meio)
	await _foto_dest("baia_aranha", ar + x * 1.7 - fr * 0.9 + up * 0.5, ar)
	await _foto_dest("baia_drone_direita", ap_d + x * 1.5 + fr * 0.8 + up * 0.6, ap_d)
	await _foto_dest("baia_drone_esquerda", ap_e - x * 1.5 + fr * 0.8 + up * 0.6, ap_e)
	# a aranha desce, anda e crava
	var a := an.global_position
	var alvo := a + x * 7.0 + fr * 4.0
	alvo.y = TerrenoTeste.altura(alvo.x, alvo.z)
	sa.aranha.ir(alvo)
	var t0 := Time.get_ticks_msec()
	while sa.aranha.estado != AranhaGuarda.E.ANDANDO and Time.get_ticks_msec() - t0 < 4000:
		await get_tree().physics_frame
	await _segundos(0.45)
	await _foto_aranha("aranha_andando", 2.2, 1.3, 0.9)
	while sa.aranha.estado != AranhaGuarda.E.CRAVADA and Time.get_ticks_msec() - t0 < 12000:
		await get_tree().physics_frame
	await _segundos(1.0)
	print("SONDA DESTACAVEIS: aranha estado %d a %.1f m do alvo" % [sa.aranha.estado, sa.aranha.global_position.distance_to(alvo)])
	await _foto_aranha("aranha_cravada_frente", 2.4, 0.0, 0.8)
	await _foto_aranha("aranha_cravada_lado", 0.3, 2.5, 0.6)
	await _foto_aranha("aranha_cravada_3_4", 1.8, -1.8, 1.2)
	await _foto_aranha("aranha_cravada_cima", 0.4, 0.0, 3.0)
	# os drones de apoio saem e rondam
	sa.ordem("sonda_apoio")
	await _segundos(3.5)
	var d: DroneApoio = sa.apoios[1]
	var dp := d.global_position
	var dfr := (-d.global_basis.z).normalized()
	var dx := d.global_basis.x.normalized()
	Engine.time_scale = 0.0
	await _foto_dest("apoio_frente", dp + dfr * 1.6 + dx * 0.6 + up * 0.35, dp)
	await _foto_dest("apoio_caixa", dp - dx * 1.5 + dfr * 0.5 + up * 0.15, dp - up * 0.1)
	await _foto_dest("apoio_de_baixo", dp + dfr * 1.0 + dx * 0.8 - up * 1.0, dp)
	Engine.time_scale = 1.0
	# o de carga com a caixa e o de manutenção soldando, parados no ar perto da sonda
	var c := an.casco.global_position
	var dc := DroneCarga.new()
	j.add_child(dc)
	var pc := a + fr * 5.0 - x * 3.0
	pc.y = TerrenoTeste.altura(pc.x, pc.z) + 3.0
	dc.global_position = pc
	dc.rotation.y = atan2(x.x, x.z)
	var dm := DroneManutencao.new()
	j.add_child(dm)
	dm.global_position = c + x * 1.7 + up * 0.7
	dm.rotation.y = atan2(x.x, x.z)  # (a frente, -Z, para o casco)
	dm.ponto_solda = c + x * 0.65 + up * 0.25
	dm.soldando = true
	await _segundos(0.6)
	await _foto_dest("carga", pc + fr * 2.6 + x * 1.2 + up * 0.2, pc - up * 0.45)
	await _foto_dest("carga_de_lado", pc + x * 2.8 - up * 0.2, pc - up * 0.45)
	await _foto_dest("manutencao_soldando", dm.global_position + fr * 2.0 + x * 0.8 + up * 0.4, dm.global_position - x * 0.4)
	dc.queue_free()
	dm.queue_free()
	j.hud_jogo.visible = true
	print("SONDA DESTACAVEIS OK (%d fotos)" % _n)
	j.fechar(0)


## `--vagas` (relatório §304): com tudo instalado, a aranha desce da nuca da torre, crava, volta e sobe; os drones de
## apoio saem dos cantos de trás da torre e voltam; a mina cai pela escotilha da camada da barriga. Confere que cada
## um volta ao lugar dele no modelo. Fotos em tools/capturas/sonda_fable/vaga_*.png.
func _vagas() -> void:
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/sonda_fable")
	DirAccess.make_dir_recursive_absolute(pasta)
	j.hud_jogo.visible = false
	j.hud.visible = false
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	_sim.limpar()
	await _hora(0.38)
	var c := so.corpo
	var an := c.andador
	var sa := so.armas
	var certo := true
	c.auto = true
	c.auto_comando = Vector2.ZERO
	c.auto_mira = Vector3.INF
	for m in ModoSonda.MELHORIAS:
		var id := String(m["id"])
		if not so.compradas.has(id):
			so.compradas.append(id)
			so._aplicar(id)
	var p := _ponto_calmo(2, 140.0)
	_por_sonda(p, p + Vector3(p.x, 0.0, p.z).normalized() * 10.0)
	await _segundos(1.5)
	var fr := -an.global_basis.z.normalized()
	var lado := an.global_basis.x.normalized()
	var up := Vector3.UP
	var nuca := an.peca("Aranha").global_position
	cam.fov = 38.0
	await _foto_fable("vaga_guardados", nuca - fr * 4.2 + lado * 2.6 + up * 1.2, nuca - up * 0.3)
	# 1) a aranha: desce, anda, crava, volta e sobe
	var alvo := an.global_position - fr * 6.0 + lado * 3.0
	alvo.y = TerrenoTeste.altura(alvo.x, alvo.z)
	sa.aranha.ir(alvo)
	await _segundos(AranhaGuarda.PULO * 0.45)
	await _foto_fable("vaga_aranha_desce", nuca - fr * 4.6 + lado * 3.2 + up * 0.4, nuca - fr * 0.9 - up * 0.7)
	var baixo := sa.aranha.global_position.y - TerrenoTeste.altura(sa.aranha.global_position.x, sa.aranha.global_position.z)
	var t0 := Time.get_ticks_msec()
	while sa.aranha.estado != AranhaGuarda.E.CRAVADA and Time.get_ticks_msec() - t0 < 14000:
		await get_tree().physics_frame
	var cravou := sa.aranha.estado == AranhaGuarda.E.CRAVADA
	var de_pe := sa.aranha.global_basis.y.normalized().dot(Vector3.UP)
	sa.aranha.voltar()
	t0 = Time.get_ticks_msec()
	while sa.aranha.estado != AranhaGuarda.E.SUBINDO and Time.get_ticks_msec() - t0 < 14000:
		await get_tree().physics_frame
	await _segundos(AranhaGuarda.PULO * 0.55)
	await _foto_fable("vaga_aranha_sobe", nuca - fr * 4.6 + lado * 3.2 + up * 0.4, nuca - fr * 0.9 - up * 0.7)
	t0 = Time.get_ticks_msec()
	while sa.aranha.estado != AranhaGuarda.E.GUARDADA and Time.get_ticks_msec() - t0 < 6000:
		await get_tree().physics_frame
	await _segundos(0.3)
	var no_ar := an.peca("Aranha")
	var longe := sa.aranha.global_position.distance_to(no_ar.global_position)
	# (guardada, de pé: as costas dela, o y, apontam para trás da torre)
	var costas := sa.aranha.global_basis.y.normalized().dot(an.torre.global_basis.z.normalized())
	print("SONDA VAGAS: a aranha desceu (a %.2f m do chão no meio do pulo), cravou %s (em pé %.2f), voltou: estado %d, a %.2f m da nuca, as costas para trás %.2f, o modelo da vaga à vista %s" % [
		baixo, cravou, de_pe, sa.aranha.estado, longe, costas, no_ar.visible])
	if not cravou or sa.aranha.estado != AranhaGuarda.E.GUARDADA or longe > 0.05 or costas < 0.95 or de_pe < 0.9 or not no_ar.visible:
		print("SONDA VAGAS: ERRADO: a aranha devia descer, cravar de pé e voltar para a nuca da torre")
		certo = false
	# 2) os drones de apoio: saem dos cantos de trás da torre, rondam e voltam
	sa.ordem("sonda_apoio")
	await _segundos(0.5)
	await _foto_fable("vaga_apoio_sai", nuca - fr * 4.6 + lado * 3.2 + up * 1.4, nuca + up * 0.5)
	await _segundos(2.5)
	var fora := 0
	for d in sa.apoios:
		if d.fora():
			fora += 1
	sa.ordem("sonda_apoio")
	t0 = Time.get_ticks_msec()
	var todos := false
	while not todos and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().physics_frame
		todos = true
		for d in sa.apoios:
			if d.estado != DroneApoio.E.GUARDADO:
				todos = false
	await _segundos(0.3)
	var pior := 0.0
	var vistos := true
	for d in sa.apoios:
		var vaga := an.peca("Apoio_D" if d.lado > 0.0 else "Apoio_E")
		pior = maxf(pior, d.global_position.distance_to(vaga.global_position))
		vistos = vistos and vaga.visible and not d.visible
	print("SONDA VAGAS: %d drones de apoio saíram e voltaram em %.1f s: todos guardados %s, o mais longe a %.2f m da vaga, os modelos das vagas à vista %s" % [
		fora, (Time.get_ticks_msec() - t0) / 1000.0, todos, pior, vistos])
	if fora != sa.apoios.size() or not todos or pior > 0.05 or not vistos:
		print("SONDA VAGAS: ERRADO: os drones de apoio deviam sair e voltar aos cantos de trás da torre")
		certo = false
	# 3) a mina: cai pela escotilha da camada da barriga
	var saida := an.peca("Minas_Saida").global_position
	var tambor := an.peca("Tambor")
	var antes := sa.minas_soltas
	sa.ordem("sonda_mina")
	await _segundos(0.4)
	var mina: Node3D = sa._minas[sa._minas.size() - 1]["no"] if sa._minas.size() > 0 else null
	var chao := an.global_position
	await _foto_fable("vaga_mina", chao + lado * 3.4 - fr * 1.6 + up * 0.35, chao - fr * 0.2 + up * 0.5)
	if mina == null or sa.minas_soltas != antes + 1:
		print("SONDA VAGAS: ERRADO: a mina não saiu")
		certo = false
	else:
		var no_casco := an.casco.global_transform.affine_inverse() * mina.global_position
		var escotilha := an.casco.global_transform.affine_inverse() * saida
		print("SONDA VAGAS: a mina caiu a %.2f m debaixo da escotilha (a %.2f m do meio dela para o lado), a escotilha a %.2f m do chão; o paiol à vista %s" % [
			saida.y - mina.global_position.y, Vector2(no_casco.x - escotilha.x, no_casco.z - escotilha.z).length(),
			saida.y - TerrenoTeste.altura(saida.x, saida.z), tambor != null and tambor.visible])
		if Vector2(no_casco.x - escotilha.x, no_casco.z - escotilha.z).length() > 0.05:
			print("SONDA VAGAS: ERRADO: a mina devia cair debaixo da escotilha")
			certo = false
	c.auto = false
	print("SONDA VAGAS %s" % ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## Uma foto da aranha de onde ela está agora: `frente` m para a frente dela, `lado` m para a direita e `alto` m acima.
func _foto_aranha(nome: String, frente: float, lado: float, alto: float) -> void:
	var ar := so.armas.aranha
	var p := ar.global_position
	var b := ar.global_basis.orthonormalized()
	var de := p - b.z * frente + b.x * lado + Vector3.UP * alto
	var t := Engine.time_scale
	Engine.time_scale = 0.0
	await _foto_dest(nome, de, p - Vector3.UP * 0.15)
	Engine.time_scale = t


func _foto_dest(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.fov = 40.0
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	_n += 1
	await j.foto("destacaveis/jogo/%02d_%s" % [_n, nome])
	cam.fov = 45.0


# ---------------------------------------------------------------- as telas, uma a uma (--telas)

## As partes do HUD na foto da luta (1600 × 900): o nome e o retângulo.
const RECORTES := [
	["canto_direito", Rect2i(1240, 0, 360, 150)],  # o dia e o conserto (os cantos trocados, relatório §209–§210)
	["bussola", Rect2i(520, 0, 620, 70)],
	["vidas", Rect2i(0, 800, 340, 100)],
	["avisos", Rect2i(0, 20, 520, 420)],
	["mira", Rect2i(720, 370, 160, 160)],
	["destacaveis", Rect2i(1150, 740, 450, 70)],
	["armas", Rect2i(1150, 806, 450, 94)],
]
var _t_n := 0


func _telas() -> void:
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/telas")
	DirAccess.make_dir_recursive_absolute(pasta)
	await _hora(10.0)
	var c := so.corpo
	var sa := so.armas
	await _foto_tela("hud_calma_crua")
	for m in ModoSonda.MELHORIAS:
		so.compradas.append(String(m["id"]))
		so._aplicar(String(m["id"]))
	await _segundos(1.0)
	await _foto_tela("hud_calma_com_tudo")
	await _fundo("calma")
	# perto de um lugar de nível 1
	var l := _lugar_nivel(1)
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
	await _segundos(1.2)
	await _foto_tela("hud_perto_do_lugar")
	# o menu do conserto e das melhorias
	so.xp = 800
	so.abrir_menu()
	so.sel = 0  # (a oficina abre no mapa desde a §330; aqui, no conserto)
	await _segundos(0.5)
	await _foto_tela("menu_conserto_melhorias")
	so.fechar_menu()
	await _segundos(0.3)
	# o estudo com a horda, num lugar de nível 2 (horda maior): a aranha para o lado, os drones de apoio no alto
	var l2 := _lugar_nivel(2)
	if not l2.is_empty():
		l = l2
		lp = l["pos"]
		de_onde = Vector3(lp.x, 0, lp.z).normalized()
		_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
		await _segundos(1.2)
	so._comecar_estudo(so.lugar_perto())
	await _segundos(1.0)
	c.auto = true
	sa.auto = true
	var lado := c.andador.global_basis.x.normalized()
	_mira_fixa = lp + lado * 14.0
	_atirando = true
	await get_tree().physics_frame
	sa.ordem("sonda_aranha")
	await get_tree().physics_frame
	_mira_fixa = Vector3.INF
	Engine.time_scale = 2.0
	var t0 := Time.get_ticks_msec()
	var luta := false
	while so.estado == ModoSonda.Drone.SAINDO or so.estado == ModoSonda.Drone.ESTUDANDO:
		await get_tree().physics_frame
		if sa.apoios.size() > 1 and sa.apoios[0].pode_sair() and int(_sim.vivos()) > 6:
			sa.ordem("sonda_apoio")
		# a foto quando a onda chega ao lugar (ou, se ela demora, com o estudo em três quartos)
		var quase := so.estado == ModoSonda.Drone.ESTUDANDO and Time.get_ticks_msec() - t0 > 60000
		if not luta and ((int(_sim.vivos()) > 10 and _perto_do_lugar(lp, 40.0) > 4) or quase):
			luta = true
			Engine.time_scale = 1.0
			await _segundos(0.4)
			# o mesmo quadro sem o HUD: o fundo dos rascunhos do HUD (VISUAL-HUD §5)
			Engine.time_scale = 0.0
			await _fundo("luta")
			var caminho := await _foto_tela("hud_luta", 0.1)
			Engine.time_scale = 1.0
			_recortar(caminho, ["avisos"], true)
			# a cruz sobre o inseto e no acerto (§195): o recorte da mira em cada estado
			for estado in ["alvo", "acerto"]:
				HudTeste.mira_teste = estado
				var cm := await _foto_tela("hud_mira_" + estado, 0.3)
				var img := Image.load_from_file(cm)
				if img != null:
					var e := img.get_width() / 1600.0
					var r: Rect2i = RECORTES[4][1]
					img.get_region(Rect2i(Vector2i(Vector2(r.position) * e), Vector2i(Vector2(r.size) * e))).save_png(
						cm.get_base_dir().path_join("hud_05_mira_%s.png" % estado))
			HudTeste.mira_teste = ""
			j.hud_jogo.mordida(40.0)
			await _foto_tela("hud_mordida", 0.05)
			Engine.time_scale = 2.0
		if Time.get_ticks_msec() - t0 > 150000:
			break
	Engine.time_scale = 1.0
	_atirando = false
	await _segundos(0.8)
	_recortar(await _foto_tela("hud_estudo_acabou"), ["avisos"])  # (os avisos aparecem no fim do estudo)
	# o conserto, com a sonda parada
	c.auto = false
	sa.auto = false
	c.vida = c.vida_max * 0.5
	so.pedir_conserto()
	Engine.time_scale = 3.0
	t0 = Time.get_ticks_msec()
	while so.manut != ModoSonda.Manut.CONSERTANDO and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _segundos(1.5)
	await _foto_tela("hud_conserto")
	# os avisos empilhados em cima à esquerda (VISUAL-HUD §9): os de verdade, como o jogo os escreve
	var hj := j.hud_jogo
	hj.avisos.clear()
	var esp := 0
	var de: Dictionary = ArquivoTerra.ESPECIES[esp]
	hj.alerta("inseto", "espécie catalogada", "%s · +%d de experiência" % [de["nome"], ModoSonda.LER_XP], HudJogo.VERDE,
		["ponto fraco: %s" % de["fraco"], ArquivoTerra.vida_texto(esp)])
	await _segundos(0.4)
	hj.noticia("a horda desistiu", "%d insetos mortos até aqui" % 64, "inseto")
	await _segundos(0.4)
	hj.alerta("sonda", "caixa-preta da sonda 3", "“o vento leva a areia para dentro das juntas; ando devagar”", HudJogo.FERRUGEM,
		["o que sobrou nela: 300 balas", "ela ia a uma ossada grande, a 240 m daqui: na bússola"])
	await _segundos(0.4)
	hj.noticia("os drones de manutenção chegaram", "com a sonda parada, eles trabalham", "conserto", HudJogo.CIANO)
	await _segundos(1.0)
	_recortar(await _foto_tela("hud_avisos"), ["avisos"])
	# de noite
	await _hora(23.0)
	await _foto_tela("hud_noite")
	await _hora(10.0)
	# a pausa, com duas perguntas da ficha respondidas (relatório §215)
	var lidas_antes: Array[int] = j.partida.pesquisa.lugares.duplicate()
	var marcadas := 0
	for lf in j.planeta.lugares:
		if String(lf.get("familia", "")) == "pergunta" and marcadas < 2 and String(lf["tipo"]) != String(Mundo.DIFICIL.get(TerrenoTeste.mundo().bioma_lugares(), "")):
			j.partida.pesquisa.lugares.append(int(lf["id"]))
			marcadas += 1
	j.pausa.abrir()
	print("SONDA TELAS: a ficha da pausa: %s de %s" % [so.ficha(), so.perguntas()])
	await _foto_tela("pausa", 0.5)
	j.partida.pesquisa.lugares.assign(lidas_antes)
	j.pausa._abrir_controles()  # (relatório §211)
	await _foto_tela("pausa_controles", 0.5)
	j.pausa._fechar_controles()
	j.pausa._arquivo()  # o arquivo da Terra aberto da pausa (relatório §217)
	j.pausa.arquivo.trocar_aba(1)
	await _foto_tela("pausa_arquivo", 0.5)
	j.pausa.arquivo.fechar()
	await _segundos(0.2)
	print("SONDA TELAS: o arquivo da pausa fechou; a pausa à mostra? %s" % j.pausa._painel.visible)
	j.pausa.fechar()
	await _segundos(0.5)
	# o corpo destruído; o corpo novo; o drone cai: a tela do fim
	c.vida = 1.0
	c._mordido(10.0)
	await _segundos(1.5)
	await _foto_tela("corpo_destruido")
	Engine.time_scale = 4.0
	t0 = Time.get_ticks_msec()
	while (so.estado == ModoSonda.Drone.PARA_BASE or so.estado == ModoSonda.Drone.NA_BASE) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _segundos(1.0)
	l = _lugar_nivel(1)
	if l.is_empty():
		l = so.lugar_mais_perto()
	lp = l["pos"]
	de_onde = Vector3(lp.x, 0, lp.z).normalized()
	# (o corpo novo pode estar saindo do berço: põe de novo até a sonda ficar no lugar)
	var lpz := {}
	for tentativa in 4:
		_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
		await _segundos(1.0)
		lpz = so.lugar_perto()
		if not lpz.is_empty():
			break
	if lpz.is_empty():
		print("SONDA TELAS: a sonda não ficou no lugar %d; o estudo do fim sai dele assim mesmo" % int(l["id"]))
		lpz = l
	so._comecar_estudo(lpz)
	await _segundos(2.0)
	so.drone.vida = 1.0
	so.drone.levar_mordida(10.0)
	await _segundos(1.5)
	so.especies_lidas.assign([0, 1])
	so.projetos_abertos.assign(["cheiro"])
	await _foto_tela("fim_derrota")
	j.partida.venceu = true
	j.partida.motivo = "A Terra recebeu o último estudo: o planeta está estudado."
	await _foto_tela("fim_vitoria", 0.3)
	j.fim_sel = 1
	await _foto_tela("fim_vitoria_ficar", 0.2)
	print("SONDA TELAS OK (%d telas, %d recortes)" % [_t_n, RECORTES.size()])
	j.fechar(0)


## A sonda inteira, de três quartos pela frente, com todas as peças e sem o HUD (`--oficina`): o fundo do menu das
## melhorias nos rascunhos 2D (docs/VISUAL-HUD.md §6), em telas/fundo_oficina.png, e onde cada peça cai na tela, em
## telas/oficina.json (o nome da peça -> [x, y] em pixels da foto).
func _oficina() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/telas"))
	await _hora(10.0)
	for m in ModoSonda.MELHORIAS:
		so.compradas.append(String(m["id"]))
		so._aplicar(String(m["id"]))
	# longe da base, de frente para ela: a câmera na frente da sonda vê o campo aberto
	_por_sonda(Vector3(48.0, 0.0, 10.0), Vector3.ZERO)
	await _segundos(1.5)
	j.hud_jogo.visible = false
	j.hud.visible = false
	var an := so.corpo.andador
	var x := an.global_basis.x.normalized()
	var fr := (-an.global_basis.z).normalized()
	var meio := an.global_position + Vector3.UP * 1.5
	cam.global_position = meio + fr * 6.6 + x * 5.2 + Vector3.UP * 2.6
	cam.look_at(meio - x * 0.6 - Vector3.UP * 0.3, Vector3.UP)
	cam.fov = 40.0
	cam.make_current()
	Engine.time_scale = 0.0
	for i in 4:
		await get_tree().process_frame
	await j.foto("telas/fundo_oficina")
	var pecas := {"Arma_D": "metralhadora", "Arma_E": "metralhadora2", "Foguetes_D": "foguetes", "Canhao": "canhao",
		"Morteiros": "morteiro", "Bico": "lanca_chamas", "Tambor": "minas", "Aranha": "aranha", "Apoio_D": "apoio",
		"Apoio_E": "apoio_e", "Doca_Mente": "drone", "Torre": "torre", "Coxa_FE": "pata_fe", "Coxa_FD": "pata_fd",
		"Coxa_MD": "pata_md", "Holofote": "holofote"}
	var tela := get_viewport().get_visible_rect().size
	var escala := 1600.0 / tela.x
	var r := {}
	for n: String in pecas:
		var no := an.peca(n)
		if no == null:
			print("SONDA OFICINA: sem a peça %s" % n)
			continue
		var q := cam.unproject_position(no.global_position) * escala
		r[pecas[n]] = [roundi(q.x), roundi(q.y)]
	var f := FileAccess.open("res://tools/capturas/telas/oficina.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(r, "  "))
	f.close()
	# a peça de perto, para o card do menu (VISUAL-HUD §7): a câmera do lado de fora, olhando para ela
	var centro := an.global_position + Vector3.UP * 1.4
	for n: String in pecas:
		var no := an.peca(n)
		if no == null or n.begins_with("Coxa") or n in ["Torre", "Holofote", "Apoio_E"]:
			continue
		var pp := no.global_position
		var fora := pp - centro
		fora.y = 0.0
		fora = (fora.normalized() if fora.length() > 0.2 else fr) * 0.7 + fr * 0.5
		cam.global_position = pp + fora.normalized() * 2.4 + Vector3.UP * 0.7
		cam.look_at(pp, Vector3.UP)
		cam.fov = 34.0
		for i in 3:
			await get_tree().process_frame
		await j.foto("telas/peca_%s" % pecas[n])
	Engine.time_scale = 1.0
	print("SONDA OFICINA OK %s" % JSON.stringify(r))
	j.fechar(0)


## O menu do conserto e das melhorias (docs/VISUAL-HUD.md §7) na partida inventada dos rascunhos: algumas peças
## instaladas, uma a caminho, 280 de experiência e o corpo ferido; uma foto por escolhida (a mesma dos rascunhos e mais)
## e as setas andando pelos pontos. Em telas/oficina_*.png.
func _menu_oficina() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/telas"))
	await _hora(10.0)
	for id in ["metralhadora2", "foguetes", "minas", "aranha", "apoio", "blindagem", "pulso", "cheiro"]:
		so.compradas.append(id)
		so._aplicar(id)
	so.pendentes.append("corrida")
	_por_sonda(Vector3(48.0, 0.0, 10.0), Vector3.ZERO)
	await _segundos(1.5)
	so.corpo.vida = so.corpo.vida_max * 0.7
	so.armas.minas = 2
	so.xp = 280
	so.abrir_menu()
	await _segundos(0.8)
	var itens := so._itens()
	var angulos: Array[String] = []
	for id: String in MenuOficina.ANCORA:
		var ang := so.oficina._angulo(id)
		angulos.append("%s %s" % [id, "meio" if is_nan(ang) else "%d°" % roundi(rad_to_deg(ang))])
	print("SONDA MENU: as peças em volta da sonda: %s" % ", ".join(angulos))
	# (a ordem passa pelas costas e volta: a câmera gira até o morteiro e a segunda metralhadora)
	for id in ["conserto", "lanca_chamas", "escaner_rapido", "morteiro", "metralhadora2", "canhao", "aranha", "tripe", "solda", "corrida"]:
		so.sel = 0
		for i in itens.size():
			if String(itens[i]["id"]) == id:
				so.sel = i + 1
		so.oficina._provar()
		await _segundos(1.4)
		print("SONDA MENU: %s com a câmera a %d°" % [id, roundi(rad_to_deg(so.oficina._az))])
		await j.foto("telas/oficina_%s" % id)
	# a trava da ficha (relatório §270): o canhão abre com quatro perguntas; sem nenhuma, não se pede nem com
	# experiência sobrando
	so.xp = 2000
	for i in itens.size():
		if String(itens[i]["id"]) == "canhao":
			so.sel = i + 1
	so.oficina._provar()
	so.comprar()
	await _segundos(1.0)
	await j.foto("telas/oficina_trava_canhao")
	print("SONDA MENU: o canhão sem a ficha: %s" % ("travado, certo" if not so.pendentes.has("canhao") and so.oficina._estado(itens[so.sel - 1]) == "fechado" else "ERRADO, pediu"))
	so.xp = 280
	# as setas (§198): cima e baixo trocam a parte, voltando à escolhida dela; esquerda e direita andam pela fila e
	# param nas pontas. Do conserto: ↓ armas (a 1ª), → →, ↓ corpo, →, ↑ armas (a de antes), ← ← ←, ↑ conserto
	so.sel = 0
	so.oficina.abrir()
	await _segundos(0.6)
	var andou: Array[String] = []
	for dir in [Vector2.DOWN, Vector2.RIGHT, Vector2.RIGHT, Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT,
			Vector2.LEFT, Vector2.LEFT, Vector2.UP]:
		so.oficina.mover(dir)
		await _segundos(0.35)
		andou.append(so.oficina._id(so.sel))
	var espera := ["metralhadora2", "minas", "foguetes", "blindagem", "corrida", "foguetes", "minas", "metralhadora2",
		"metralhadora2", "conserto"]  # (na ordem da ficha, relatório §270)
	print("SONDA MENU: as setas andaram por %s: %s" % [", ".join(andou), "certo" if andou == espera else "ERRADO (esperava %s)" % ", ".join(espera)])
	# as fotos de cada parte, com a fila embaixo
	for k in [1, 2, 3, 4]:
		so.oficina.mover(Vector2.DOWN)
		await _segundos(0.8)
		await j.foto("telas/oficina_parte_%d_%s" % [k, MenuOficina.PARTES[k + 1][0]])  # (a 0 é o mapa, §330)
	so.fechar_menu()
	await _segundos(0.8)
	print("SONDA MENU OK (câmera do jogo de volta: %s)" % (get_viewport().get_camera_3d() == j.camera.cam))
	j.fechar(0)


## A tela sem o HUD (o fundo dos rascunhos em 2D, docs/VISUAL-HUD.md §5), em telas/fundo_nome.png.
func _fundo(nome: String) -> void:
	j.camera.cam.make_current()
	j.hud_jogo.visible = false
	j.hud.visible = false
	for i in 3:
		await get_tree().process_frame
	await j.foto("telas/fundo_%s" % nome)
	j.hud_jogo.visible = true
	j.hud.visible = true


## Uma tela inteira na câmera do jogo, em telas/jogo_NN_nome.png. Devolve o caminho.
func _foto_tela(nome: String, espera := 0.6) -> String:
	if not so.menu:  # (o menu tem a câmera dele, a da oficina)
		j.camera.cam.make_current()
	await _segundos(espera)
	_t_n += 1
	return await j.foto("telas/jogo_%02d_%s" % [_t_n, nome])


## Os recortes das partes do HUD (`RECORTES`) da foto em `caminho`, em telas/hud_NN_nome.png: só as de `nomes`, ou,
## com `menos`, todas menos elas.
func _recortar(caminho: String, nomes: Array, menos := false) -> void:
	var img := Image.load_from_file(caminho)
	if img == null:
		return
	var escala := img.get_width() / 1600.0
	for k in RECORTES.size():
		if (RECORTES[k][0] in nomes) == menos:
			continue
		var r: Rect2i = RECORTES[k][1]
		var rr := Rect2i(Vector2i(Vector2(r.position) * escala), Vector2i(Vector2(r.size) * escala))
		var parte := img.get_region(rr.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
		var arq := caminho.get_base_dir().path_join("hud_%02d_%s.png" % [k + 1, RECORTES[k][0]])
		parte.save_png(arq)
		print("RECORTE %s" % arq)


# ---------------------------------------------------------------- a base (--base, docs/VISUAL-BASE.md)

## A base como está, para o briefing da fase visual (docs/VISUAL-BASE.md): de cima, de três quartos, chegando pelo
## chão, de perto, os dois lados, um coletor fora, a sonda ao lado (a escala) e de noite, sem o HUD, em
## tools/capturas/base/NN_nome.png. Escreve onde estão as coisas em volta do módulo.
func _base() -> void:
	var pasta := ProjectSettings.globalize_path("res://tools/capturas/base")
	DirAccess.make_dir_recursive_absolute(pasta)
	j.hud_jogo.visible = false
	j.hud.visible = false
	await _hora(0.3)  # (era 10.0, que dá 0: o sol nascendo)
	var b := j.base
	var nv := b.nave
	var m := b.modulo.centro()
	print("SONDA BASE: módulo em (%d, %d, %d); %d jazidas, a mais perto a %d m; %d fissuras; %d extratores" % [
		roundi(m.x), roundi(m.y), roundi(m.z), b.jazidas.size(),
		roundi(b.jazidas.map(func(z: Dictionary) -> float: return (z["pos"] as Vector3).distance_to(m)).min()), b.fissuras.size(),
		nv.extratores.size()])
	var lugar := so.lugar_mais_perto()
	if not lugar.is_empty():
		print("SONDA BASE: o lugar mais perto (%s) a %d m" % [lugar["nome"], roundi((lugar["pos"] as Vector3).distance_to(m))])
	# a sonda na frente, fora do caminho
	_por_sonda(m + Vector3(-5, 0, 27), m)
	var tres: Array = [m + Vector3(48, 32, 46), m + Vector3(0, 6, 0)]
	if "--vida" in OS.get_cmdline_user_args():  # só as fotos da base viva (relatório §247)
		await _vida_base(nv, false)
		await _hora(0.8)
		await _vida_base(nv, true)
		print("SONDA BASE OK (%d fotos)" % _n)
		j.fechar(0)
		return
	if "--veste" in OS.get_cmdline_user_args():  # só o esqueleto dos prédios (relatório §250)
		await _veste_base(nv, tres)
		print("SONDA BASE OK (%d fotos)" % _n)
		j.fechar(0)
		return
	# a chegada (o vídeo do pouso, para depois): o relógio da chegada parado em cada instante
	for passo: Array in [["chegada_descendo", 5.0], ["chegada_pousando", 9.6], ["chegada_abrindo", 13.5]]:
		nv.chegada = float(passo[1])
		await _segundos(0.6)
		await _vista_base(String(passo[0]), tres[0], tres[1])
	nv.chegada = -1.0
	# o começo do jogo: a base de pé (a refinaria e a fábrica), as estacas do hangar; depois a base crescendo
	for passo: Array in [["comeco", 30.0, {}], ["hangar_em_obra", 200.0, {"hangar": 125.0}],
			["torre_em_obra", 900.0, {"hangar": 100.0, "extra": 750.0}], ["crescida", 2000.0, {"hangar": 100.0, "extra": 750.0}]]:
		nv.forcado = float(passo[1])
		nv.restaurar(passo[2])
		Engine.time_scale = 4.0
		await _segundos(1.5)
		Engine.time_scale = 1.0
		await _vista_base("base_" + String(passo[0]), tres[0], tres[1])
		print("SONDA BASE: %s (%.0f s): %s" % [passo[0], passo[1], ", ".join(nv.ORDEM.map(func(n: String) -> String:
			return "%s %d%%" % [n, roundi(nv.fracao(n) * 100.0)]))])
	# a manutenção: espera um drone soldar
	Engine.time_scale = 4.0
	var espera := 0.0
	var soldando: Dictionary = {}
	while espera < 30.0 and soldando.is_empty():
		await _segundos(0.5)
		espera += 0.5
		for d: Dictionary in nv.drones:
			if String(d["m"]) == "soldando":
				soldando = d
	Engine.time_scale = 1.0
	if not soldando.is_empty():
		var r: Node3D = soldando["raiz"]
		var bico: Vector3 = soldando["bico_m"]
		var fora := (r.global_position - bico)
		fora.y = 0.0
		fora = fora.normalized()
		await _vista_base("drone_manutencao", r.global_position + fora * 3.0 + fora.cross(Vector3.UP) * 3.0 + Vector3(0, 0.8, 0), (r.global_position + bico) * 0.5)
	# o corpo novo: os drones soldam no berço da fábrica
	nv.corpo_bot = true
	Engine.time_scale = 4.0
	await _segundos(3.0)
	Engine.time_scale = 1.0
	var berco := nv.vaga().origin
	await _vista_base("corpo_no_berco", berco + Vector3(9, 5, 12), berco + Vector3(0, 1.5, 0))
	nv.corpo_bot = false
	var fab: Vector3 = (nv.predios["fabrica"]["no"] as Node3D).global_position
	var han: Vector3 = (nv.predios["hangar"]["no"] as Node3D).global_position
	var ref: Vector3 = (nv.predios["refinaria"]["no"] as Node3D).global_position
	var fotos := [
		["de_cima", m + Vector3(0, 110, 36), m],
		["chegando", m + Vector3(12, 3.2, 62), m + Vector3(0, 7, 0)],
		["nave_de_perto", m + Vector3(9, 5, 24), m + Vector3(0, 6, 0)],
		["fabrica", fab + Vector3(12, 6, 24), fab + Vector3(0, 3, 6)],
		["hangar", han + Vector3(-4, 7, 24), han + Vector3(0, 5, 0)],
		["refinaria", ref + Vector3(-14, 6, -16), ref + Vector3(-3, 4, -2)],
		["costas", m + Vector3(-10, 12, -46), m + Vector3(0, 6, 0)],
	]
	for f: Array in fotos:
		await _vista_base(String(f[0]), f[1], f[2])
	var ex: Node3D = nv.extratores[0]["no"] if not nv.extratores.is_empty() else null
	if ex:
		var diante := ex.global_basis.x * 4.5 - ex.global_basis.z * 6.5 + Vector3(0, 0.6, 0)
		await _vista_base("aranha_de_obra", ex.global_position + diante, ex.global_position + Vector3(0, -0.3, 0))
	await _vida_base(nv, false)
	# a vista do jogo: a sonda chegando, a câmera atrás dela
	var dir := Vector3(0.3, 0, 1.0).normalized()
	_por_sonda(m + dir * 40.0, m)
	await _segundos(1.5)
	j.camera.cam.make_current()
	await _segundos(0.8)
	_n += 1
	await j.foto("base/%02d_vista_do_jogo" % _n)
	await _hora(0.8)  # (era 23.0, que dá 0: o sol nascendo)
	await _segundos(0.5)
	_n += 1
	await j.foto("base/%02d_vista_do_jogo_noite" % _n)
	await _vista_base("tres_quartos_noite", tres[0], tres[1])
	await _vida_base(nv, true)
	print("SONDA BASE OK (%d fotos)" % _n)
	j.fechar(0)


## O esqueleto por fora dos prédios (relatório §250): o hangar recém-impresso, vestindo (os drones soldando na
## linha) e vestido, a torre vestindo, e a fábrica e a refinaria, vestidas desde o começo; a base inteira vestida.
func _veste_base(nv: BaseNave, tres: Array) -> void:
	var han: Node3D = nv.predios["hangar"]["no"]
	var tor: Node3D = nv.predios["extra"]["no"]
	var fab: Node3D = nv.predios["fabrica"]["no"]
	var ref: Node3D = nv.predios["refinaria"]["no"]
	var vh: Array = [han.global_position + Vector3(13, 8, 13), han.global_position + Vector3(-1.5, 3.0, 0)]
	var vt: Array = [tor.global_position + Vector3(13, 7, -11), tor.global_position + Vector3(0, 4.2, 0)]
	var vf: Array = [fab.global_position + Vector3(12, 6, 24), fab.global_position + Vector3(0, 3, 6)]
	var vr: Array = [ref.global_position + Vector3(-14, 6, -16), ref.global_position + Vector3(-3, 4, -2)]
	var juntos := {"hangar": 100.0, "extra": 750.0}
	# [o nome, o relógio, as obras, as vistas]: impressa em 250 s, vestida em 370 s; a torre em 1050 s e 1200 s
	for passo: Array in [["hangar_impresso", 252.0, {"hangar": 100.0}, [vh]],
			["hangar_vestindo", 310.0, {"hangar": 100.0}, [vh]],
			["torre_vestindo", 1125.0, juntos, [vt]],
			["vestida", 2000.0, juntos, [vh, vt, vf, vr, tres]]]:
		nv.forcado = float(passo[1])
		nv.restaurar(passo[2])
		Engine.time_scale = 4.0
		await _segundos(2.0)
		Engine.time_scale = 1.0
		print("SONDA BASE: %s (%.0f s): %s" % [passo[0], passo[1], ", ".join(nv.ORDEM.map(func(n: String) -> String:
			return "%s %d%%/%d%%" % [n, roundi(nv.fracao(n) * 100.0), roundi(nv.vestido(n) * 100.0)]))])
		var k := 0
		for v: Array in passo[3]:
			k += 1
			await _vista_base("veste_%s_%d" % [passo[0], k], v[0], v[1])
		if String(passo[0]) == "hangar_vestindo":
			# de perto: um drone soldando na linha do esqueleto
			var d: Dictionary = nv.drones[0]
			var r: Node3D = d["raiz"]
			var fora := r.global_position - han.global_position
			fora.y = 0.0
			fora = fora.normalized()
			await _vista_base("veste_drone_soldando", r.global_position + fora * 4.5 + fora.cross(Vector3.UP) * 3.0
					+ Vector3(0, 1.0, 0), r.global_position + Vector3(0, -0.8, 0) - fora * 0.6)


## A base viva (relatório §247): o monte de minério e a esteira, um drone de carga voando e entregando, a broca
## minerando; de noite, os postes acesos e as balizas das trilhas.
func _vida_base(nv: BaseNave, noite: bool) -> void:
	var trem: Vector3 = (nv.predios["refinaria"]["no"].find_child("Tremonha", true, false) as Node3D).global_position
	var m := nv.global_position
	if noite:
		await _vista_base("vida_noite_passarela", m + Vector3(6, 5.0, 27), m + Vector3(-10, 1, 12))
		await _vista_base("vida_noite_trilha", trem + Vector3(-16, 7, 14), trem + Vector3(-4, 0, 0))
		return
	await _vista_base("vida_tremonha", trem + Vector3(-6, 4.0, -9), trem + Vector3(1.0, 2.5, 1.5))
	if not nv.cargas.is_empty():
		var c: Dictionary = nv.cargas[0]
		var r: Node3D = c["raiz"]
		c["i"] = 2
		c["f"] = 2.5
		await _segundos(0.2)
		var p := r.global_position
		print("SONDA BASE: drone de carga em %s, para %s, com a caixa %s" % [str(p.round()), c["vai"], str((c["carga"] as Node3D).visible)])
		await _vista_base("vida_drone_carga", p + Vector3(7, -1.0, 7), p + Vector3(0, -0.8, 0))
		c["i"] = 4
		c["f"] = 0.4
		await _segundos(0.2)
		p = r.global_position
		var fora := Vector3(p.x - m.x, 0, p.z - m.z).normalized()
		await _vista_base("vida_entrega", p + fora * 8.0 + fora.cross(Vector3.UP) * 4.0 + Vector3(0, 0.5, 0), p + Vector3(0, -1.8, 0))
	if not nv.extratores.is_empty():
		var e: Dictionary = nv.extratores[0]
		var ida: PackedVector3Array = e["ida"]
		nv._por_na_lida(e, 0.499)
		e["fase"] = "minera"
		e["t"] = nv.MINERA - 0.2
		e["i"] = ida.size() - 1
		await _segundos(1.4)
		var no: Node3D = e["no"]
		var fr := -no.global_basis.z
		var la := no.global_basis.x
		await _vista_base("vida_broca", no.global_position + la * 5.5 + fr * 4.0 + Vector3(0, 1.2, 0), no.global_position + fr * 2.2)


func _vista_base(nome: String, de: Vector3, alvo: Vector3) -> void:
	de.y = maxf(de.y, TerrenoTeste.altura(de.x, de.z) + 1.5)
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 6:
		await get_tree().process_frame
	_n += 1
	await j.foto("base/%02d_%s" % [_n, nome])


# ---------------------------------------------------------------- os lugares de estudo (fase visual 4, VISUAL-LUGARES)

## Com `--lugares`: os seis tipos, um de cada vez num chão plano perto da base, com a sonda ao lado para a escala (de
## três quartos, de perto e de noite; as medidas e os triângulos no log); os seis lado a lado; e um lugar de verdade
## na vista do jogo: de longe com o farol, chegando, o convite e o estudo; e os faróis do alto, de noite.
## Em tools/capturas/lugares/. Com `--tipo=<tipo>` (ou vários, `--tipo=ar,solo`), só esses (de dia e de noite), e
## fecha.
## A nave de quem veio antes sai nas três quedas (relatório §235); `--queda=a` só nessa.
func _lugares() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/lugares"))
	j.hud_jogo.visible = false
	j.hud.visible = false
	await _hora(0.3)
	var m := j.base.modulo.centro()
	# o chão mais plano (até 38 m em volta, para a fila dos seis) a 70–200 m da base, longe dos lugares do planeta e
	# fora das baixadas (a altura do meio contra a da volta)
	var melhor := Vector3.ZERO
	var nota := INF
	for k in 24:
		for dist: float in [70.0, 100.0, 130.0, 160.0, 200.0]:
			var a := TAU * k / 24.0
			var c: Vector3 = m + Vector3(cos(a), 0, sin(a)) * dist
			var hs: Array[float] = []
			for q in 16:
				var b := TAU * q / 16.0
				for rr: float in [0.0, 10.0, 22.0, 38.0]:
					hs.append(TerrenoTeste.altura(c.x + cos(b) * rr, c.z + sin(b) * rr))
			var perto := false
			for l in j.planeta.lugares:
				if (l["pos"] as Vector3).distance_to(c) < 40.0:
					perto = true
			var volta := TerrenoTeste.altura(c.x + 70.0, c.z) + TerrenoTeste.altura(c.x - 70.0, c.z) + TerrenoTeste.altura(c.x, c.z + 70.0) + TerrenoTeste.altura(c.x, c.z - 70.0)
			var baixada := maxf(0.0, volta * 0.25 - hs[0])
			var n: float = hs.max() - hs.min() + baixada * 0.5 + (100.0 if perto else 0.0)
			if n < nota:
				nota = n
				melhor = c
	var v0 := melhor
	v0.y = TerrenoTeste.altura(v0.x, v0.z)
	print("SONDA LUGARES: a vitrine em (%d, %d), desnível %.1f m" % [roundi(v0.x), roundi(v0.z), nota])
	# os lugares do bioma (docs/VISUAL-LUGARES.md §10), um por vez na vitrine, de dia e de noite
	var bioma := TerrenoTeste.mundo().bioma_lugares()
	var pior := 0
	var so_tipos := PackedStringArray()  # --tipo=nave (ou --tipo=ar,solo,agua): só esses, e para por aí
	var quedas := "abc"  # --queda=a: a nave caída só nessa queda (relatório §235; senão, as três)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tipo="):
			so_tipos = a.substr(7).split(",")
		elif a.begins_with("--queda="):
			quedas = a.substr(8)
	var fila: Array[String] = []
	for tipo: String in (LugaresMedidas.D[bioma] as Dictionary):
		if not so_tipos.is_empty() and not so_tipos.has(tipo):
			continue
		if tipo == "nave":
			for q in quedas:
				fila.append("nave/" + q)
		else:
			fila.append(tipo)
	for item: String in fila:
		var tipo := item.get_slice("/", 0)
		var nome_foto := item.replace("/", "_")
		if tipo == "nave":
			LugaresVisual.queda = item.get_slice("/", 1)
		var v := Node3D.new()
		v.name = "Vitrine_" + tipo
		j.planeta.add_child(v)
		v.global_position = v0
		v.rotation.y = 0.6
		var modelo := LugaresVisual.montar(tipo, v, bioma)
		LugaresVisual.deitar(modelo, TerrenoTeste.altura)
		if tipo == "cofre":
			LugaresVisual.abrir_cofre(v, false, false)  # (calado, como se acha; aberto depois da foto do dia)
		await get_tree().process_frame
		var med := LugaresVisual.medidas(bioma, tipo)
		var tam := maxf(float(med["marco"]), float(med["rn"]) * 1.6)
		var alto := float(med["alto"])
		var tris := _triangulos(v)
		pior = maxi(pior, tris)
		print("SONDA LUGARES: %s/%s (%s): leitura %.1f m, área %.1f m, alto %.1f m, %d triângulos" % [bioma, nome_foto,
			Planeta.nome(tipo, bioma), float(med["rn"]), float(med["ra"]), alto, tris])
		var ra := float(med["ra"])
		var meio := v0 + Vector3(0, minf(alto, 6.0) * 0.4, 0)
		var d := maxf(tam * 1.7, ra * 1.15) + 6.0
		# de mais alto que a folha (28°) onde a vitrine é acidentada (o gelo: os morros tapavam o lugar) e nos lugares grandes
		# (os marcos, as naves), para caberem inteiros (relatório §212)
		var alt_g := 28.0 if nota < 8.0 else 40.0  # (o desnível da vitrine)
		if ra >= 18.0:
			alt_g += 8.0
			d = ra * 1.6 + 6.0
		# do lado de onde a folha olha (giro de 34°, 28° de altura; tools/rascunhos_biomas.py): o lado desenhado
		var olha := v.global_basis * Vector3(sin(deg_to_rad(34.0)), 0.0, -cos(deg_to_rad(34.0)))
		var de := meio + olha * d * cos(deg_to_rad(alt_g)) + Vector3(0, d * sin(deg_to_rad(alt_g)), 0)
		_por_sonda(v0 + v.global_basis * Vector3(-(tam + 6.0), 0.0, -1.5), v0)
		await _hora(0.3)
		await _vista_lugar("%s_%s_dia" % [bioma, nome_foto], de, meio)
		if tipo == "cofre":  # lido: as pétalas abrem e a luz de dentro acende (relatório §328)
			LugaresVisual.abrir_cofre(v, true, true)
			await _segundos(LugaresVisual.COFRE_ABRE_T * 0.5)
			await _vista_lugar("%s_%s_abrindo" % [bioma, nome_foto], de, meio)
			await _segundos(LugaresVisual.COFRE_ABRE_T * 0.5 + 0.3)
			await _vista_lugar("%s_%s_aberto" % [bioma, nome_foto], de, meio)
			var pc := v0 + Vector3(0, 4.0, 0)
			await _vista_lugar("%s_%s_aberto_perto" % [bioma, nome_foto], pc + olha.rotated(Vector3.UP, 0.4) * 11.0 + Vector3(0, 1.0, 0), pc)
		if tipo == "nave":  # de cima, para ver o rastro, a cratera e as peças no chão (relatório §235)
			await _vista_lugar("%s_%s_cima" % [bioma, nome_foto], v0 + Vector3(0.5, 80.0, 0.0), v0)
		var leitura := modelo.find_child("Leitura", true, false) as Node3D
		if float(med["marco"]) > 0.0 and leitura:  # de perto, no ponto de leitura do marco (relatório §236)
			var lp := leitura.global_position
			var fora := Vector3(lp.x - v0.x, 0.0, lp.z - v0.z)
			fora = fora.normalized() if fora.length() > 1.0 else olha
			# (o alvo um pouco para dentro, entre a leitura e o meio: o marco no quadro, não só o chão do lado)
			var alvo := lp.lerp(Vector3(v0.x, lp.y, v0.z), 0.3) + Vector3(0, 3.0, 0)
			await _vista_lugar("%s_%s_perto" % [bioma, nome_foto], lp + fora.rotated(Vector3.UP, 0.3) * 12.0
					+ Vector3(0, 5.0, 0), alvo)
		await _hora(0.8)
		await _vista_lugar("%s_%s_noite" % [bioma, nome_foto], de, meio)
		v.queue_free()
		await get_tree().process_frame
	print("SONDA LUGARES: o lugar com mais triângulos: %d" % pior)
	if not so_tipos.is_empty():
		_proximo_fase = 0
		j.fechar(0)
		return
	await _hora(0.3)
	# um lugar de verdade, na vista do jogo
	j.hud_jogo.visible = true
	j.hud.visible = true
	var l := _lugar_nivel(1)
	if l.is_empty():
		l = so.lugar_mais_perto()
	var lp: Vector3 = l["pos"]
	var rl := float(so._raio_de.get(int(l["id"]), 2.0))
	var de_base := Vector3(m.x - lp.x, 0, m.z - lp.z).normalized()
	print("SONDA LUGARES: o lugar do jogo: %s, nível %d, raio %.1f m, a %d m da base" % [l["nome"], so.nivel_de(l), rl, roundi(lp.distance_to(m))])
	# de longe só a bússola; a 70 m o farol baixo já subiu (relatório §194); bem perto, o convite com o botão
	for passo: Array in [["jogo_de_longe", 150.0], ["jogo_chegando", 70.0], ["jogo_convite", rl + 4.0]]:
		_por_sonda(lp + de_base * float(passo[1]), lp)
		await _segundos(2.4)
		await _tela_lugar(String(passo[0]))
	print("SONDA LUGARES: achado %s, farol subido %s" % [bool(l.get("revelado", false)), l.has("sobe_de")])
	so._comecar_estudo(l)
	await _segundos(4.0)
	await _tela_lugar("jogo_estudando")
	j.hud_jogo.visible = false
	j.hud.visible = false
	await _vista_lugar("estudando_de_lado", so.drone.global_position + Vector3(0, 3.0, 0) - de_base * 9.0 + de_base.cross(Vector3.UP) * 6.0, lp + Vector3(0, 1.0, 0))
	# o estudo acaba: o drone crava a baliza (relatório §215)
	so.progresso = so.total
	await _segundos(2.0)
	var bz: Node3D = l.get("baliza")
	print("SONDA LUGARES: a baliza no lugar lido: %s (%s)" % [bz != null, l["familia"]])
	if bz:
		await _vista_lugar("baliza_lido", bz.global_position + Vector3(0, 4.0, 0) - de_base * 10.0 + de_base.cross(Vector3.UP) * 5.0,
			bz.global_position + Vector3(0, 1.8, 0))
	# os faróis do alto, de dia e de noite
	await _vista_lugar("farois_de_dia", m + Vector3(0, 70, 0) - de_base * 30.0, m - de_base * 400.0)
	await _hora(0.8)
	j.planeta.realcar(m, 2000.0)  # o escâner: o feixe alto de todos (relatório §194)
	await _vista_lugar("farois_de_noite", m + Vector3(0, 70, 0) - de_base * 30.0, m - de_base * 400.0)
	print("SONDA LUGARES OK (%d fotos)" % _n)
	j.fechar(0)


## Com `--pintura` (relatório §268): as fotos da folha da pintura das partes. A sonda com tudo instalado no ângulo da
## oficina, em cada esquema inteiro e em misturas por parte, e as partes de perto; os pontos das partes na tela em
## tools/capturas/pintura/pontos.json.
## As fotos de fundo da folha da pintura pelos drones (tools/rascunhos_pintura_drones.py, relatório §306): a sonda com
## tudo instalado, pintada pela metade (o corpo e a torre já na tinta da noite, o resto de fábrica), com os dois drones
## de manutenção trabalhando, no campo e no berço da base; e os pontos das partes, dos drones e de onde eles pintam na
## tela (pontos.json). Em tools/capturas/pintura_drones/.
## Com `--pintura-drones` (relatório §307): a pintura pelos drones de manutenção. Com tudo instalado, no plano, pede a
## sonda inteira na tinta da noite (como a oficina pede); os drones vêm da base e, com a sonda parada, pintam parte por
## parte. No meio da torre a sonda anda um pouco (a pintura para) e para de novo. Fotos no meio das patas (a câmera do
## jogo, com a notícia, e de perto); confere cada parte na tinta nova, o arquivo e o tempo do pedido ao fim.
func _pintura_drones() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/pintura_drones"))
	_sim.limpar()
	await _hora(0.42)
	for m in ModoSonda.MELHORIAS:
		so.compradas.append(String(m["id"]))
		so._aplicar(String(m["id"]))
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_por_sonda(Vector3(48.0, 0.0, 10.0), Vector3.ZERO)
	await _segundos(1.5)
	var erros: Array[String] = []
	var quer := {}
	for p: String in Pintura.PARTES:
		quer[p] = "noite"
	var t0 := Time.get_ticks_msec()
	so.pedir_pintura(quer)
	if so.pintura_pedida.size() != Pintura.PARTES.size():
		erros.append("o pedido: %s" % JSON.stringify(so.pintura_pedida))
	var longe := so._falta_manut()
	var chegou := -1.0
	var andou := false
	var fotos := false
	var ordem: Array[String] = []
	var quadros := {}  # a parte -> [os quadros, com um drone pintando, com os dois]
	while not so.pintura_pedida.is_empty() and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().physics_frame
		if so._pinta_parte != "":
			var qq: Array = quadros.get(so._pinta_parte, [0, 0, 0])
			var np := 0
			for d in so._manut:
				np += 1 if d.pintando else 0
			qq[0] += 1
			qq[1] += 1 if np >= 1 else 0
			qq[2] += 1 if np >= 2 else 0
			quadros[so._pinta_parte] = qq
		if chegou < 0.0 and so.manut == ModoSonda.Manut.CONSERTANDO:
			chegou = (Time.get_ticks_msec() - t0) / 1000.0
		if so._pinta_parte != "" and (ordem.is_empty() or ordem[-1] != so._pinta_parte):
			ordem.append(so._pinta_parte)
		if so._pinta_parte == "torre" and so._pinta_t > 0.4 and not andou:
			andou = true
			var tt := so._pinta_t
			c.auto_comando = Vector2(0.0, 1.0)
			await _segundos(1.2)
			if so._pinta_t - tt > 0.08:
				erros.append("pintou andando (%.2f -> %.2f)" % [tt, so._pinta_t])
			c.auto_comando = Vector2.ZERO
		if so._pinta_parte == "patas" and so._pinta_t > 0.45 and not fotos:
			fotos = true
			await j.foto("pintura_drones/jogo_patas")
			var x := an.global_basis.x.normalized()
			var fr := (-an.global_basis.z).normalized()
			var meio := an.global_position + Vector3.UP * 1.3
			cam.global_position = meio + fr * 5.4 + x * 4.6 + Vector3.UP * 1.6
			cam.look_at(meio - x * 0.4, Vector3.UP)
			cam.fov = 42.0
			cam.make_current()
			await get_tree().process_frame
			await j.foto("pintura_drones/perto_patas")
			cam.global_position = meio + fr * 5.4 - x * 4.6 + Vector3.UP * 1.6
			cam.look_at(meio + x * 0.4, Vector3.UP)
			await get_tree().process_frame
			await j.foto("pintura_drones/perto_patas_esquerda")
			j.camera.cam.make_current()
	var total := (Time.get_ticks_msec() - t0) / 1000.0
	for p: String in Pintura.PARTES:
		if Pintura.de(p) != "noite":
			erros.append("%s ficou %s" % [p, Pintura.de(p)])
	if ordem != Pintura.PARTES:
		erros.append("a ordem: %s" % [ordem])
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(Pintura.ARQUIVO_BOT))
	if not lido is Dictionary or String(lido.get("tintas", {}).get("drone", "")) != "noite":
		erros.append("o arquivo: %s" % str(lido))
	await _segundos(1.0)
	await j.foto("pintura_drones/jogo_pronta")
	for p: String in quadros:
		var qq: Array = quadros[p]
		print("SONDA PINTURA %s: %.1f s, um pintando %.0f%%, os dois %.0f%%" % [p, qq[0] / 60.0, 100.0 * qq[1] / maxf(1, qq[0]), 100.0 * qq[2] / maxf(1, qq[0])])
	print("SONDA PINTURA DRONES %s: os drones a %.0f m chegaram em %.1f s; a sonda inteira pintada em %.1f s do pedido (%d partes, %s)%s" % [
		"OK" if erros.is_empty() else "ERRADO", longe, chegou, total, so.pinturas, ", ".join(ordem),
		(": " + "; ".join(erros)) if not erros.is_empty() else ""])
	j.fechar(0 if erros.is_empty() else 1)


func _rascunho_pintura_drones() -> void:
	var pasta := "res://tools/capturas/pintura_drones"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta))
	_sim.limpar()
	await _hora(0.42)
	for m in ModoSonda.MELHORIAS:
		so.compradas.append(String(m["id"]))
		so._aplicar(String(m["id"]))
	so.corpo.auto = true
	so.corpo.auto_comando = Vector2.ZERO
	j.hud_jogo.visible = false
	j.hud.visible = false
	var an := so.corpo.andador
	var drones: Array[DroneManutencao] = []
	for k in 2:
		var d := DroneManutencao.new()
		j.add_child(d)
		drones.append(d)
	var nave: BaseNave = j.base.nave
	var fab: Node3D = nave.predios["fabrica"]["no"]
	var vaga := nave.vaga().origin
	var fora := Vector3(vaga.x - fab.global_position.x, 0, vaga.z - fab.global_position.z).normalized()
	var pontos := {}
	for lugar in ["campo", "berco"]:
		if lugar == "campo":
			_por_sonda(Vector3(48.0, 0.0, 10.0), Vector3.ZERO)
		else:
			var q := vaga
			q.y = TerrenoTeste.altura(q.x, q.z)
			an.global_transform = Transform3D(Basis(Vector3.UP, atan2(-fora.x, -fora.z)), q)
			an.vel = Vector3.ZERO
			an.cravar()
		await _segundos(1.5)
		Pintura.pintar_sonda(so, {"corpo": "noite", "torre": "noite"})
		var x := an.global_basis.x.normalized()
		var fr := (-an.global_basis.z).normalized()
		var o := an.global_position
		# um drone pinta a pata da frente direita, de fora; o outro a arma direita, de cima
		var alvos := [an.peca("Coxa_FD").global_position + Vector3.DOWN * 0.3, an.peca("Arma_D").global_position]
		var vagas := [alvos[0] + x * 1.5 + fr * 0.4 + Vector3.UP * 0.3, alvos[1] + x * 1.2 + fr * 0.3 + Vector3.UP * 1.0]
		for k in 2:
			drones[k].global_position = vagas[k]
			var d: Vector3 = alvos[k] - vagas[k]
			drones[k].rotation = Vector3(0.0, atan2(-d.x, -d.z), 0.0)
		var meio := o + Vector3.UP * 1.5
		cam.global_position = meio + fr * 6.6 + x * 5.2 + Vector3.UP * 2.6
		cam.look_at(meio - x * 0.6 - Vector3.UP * 0.3, Vector3.UP)
		cam.fov = 40.0
		cam.make_current()
		for i in 6:
			await get_tree().process_frame
		var escala := 1600.0 / get_viewport().get_visible_rect().size.x
		var tela := func(w: Vector3) -> Array:
			var q := cam.unproject_position(w) * escala
			return [roundi(q.x), roundi(q.y)]
		var pt := {}
		for par: Array in [["corpo", "Casco"], ["torre", "Torre"], ["armas", "Arma_D"], ["patas", "Coxa_FD"]]:
			var no := an.casco if par[1] == "Casco" else an.peca(String(par[1]))
			if no:
				pt[par[0]] = tela.call(no.global_position)
		for k in 2:
			pt["drone%d" % k] = tela.call(drones[k].global_position + Vector3.DOWN * 0.3)
			pt["alvo%d" % k] = tela.call(alvos[k])
		pontos[lugar] = pt
		await j.foto("pintura_drones/%s_meio" % lugar)
	# e no berço, já pronta: a sonda inteira na tinta nova, sem os drones (o caminho C)
	for d in drones:
		d.visible = false
	var e := "noite"
	Pintura.pintar_sonda(so, {"corpo": e, "torre": e, "armas": e, "patas": e, "drone": e})
	for i in 6:
		await get_tree().process_frame
	await j.foto("pintura_drones/berco_inteira")
	var f := FileAccess.open(pasta + "/pontos.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(pontos, "  "))
	f.close()
	print("SONDA PINTURA DRONES: %s" % pontos)
	j.fechar(0)


func _pintura() -> void:
	var pasta := "res://tools/capturas/pintura"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta))
	await _hora(0.42)  # (de dia, o sol alto: as cores sem o tom do fim da tarde)
	for m in ModoSonda.MELHORIAS:
		so.compradas.append(String(m["id"]))
		so._aplicar(String(m["id"]))
	_por_sonda(Vector3(48.0, 0.0, 10.0), Vector3.ZERO)
	await _segundos(1.5)
	j.hud_jogo.visible = false
	j.hud.visible = false
	var an := so.corpo.andador
	var x := an.global_basis.x.normalized()
	var fr := (-an.global_basis.z).normalized()
	var meio := an.global_position + Vector3.UP * 1.5
	var oficina := func() -> void:
		cam.global_position = meio + fr * 6.6 + x * 5.2 + Vector3.UP * 2.6
		cam.look_at(meio - x * 0.6 - Vector3.UP * 0.3, Vector3.UP)
		cam.fov = 40.0
		cam.make_current()
	oficina.call()
	Engine.time_scale = 0.0
	var tela := get_viewport().get_visible_rect().size
	var escala := 1600.0 / tela.x
	var pontos := {}
	for par: Array in [["corpo", "Casco"], ["torre", "Torre"], ["armas", "Arma_D"], ["patas", "Coxa_FD"]]:
		var no := an.casco if par[1] == "Casco" else an.peca(String(par[1]))
		if no:
			var q := cam.unproject_position(no.global_position) * escala
			pontos[par[0]] = [roundi(q.x), roundi(q.y)]
	if so.drone:
		var q := cam.unproject_position(so.drone.global_position) * escala
		pontos["drone"] = [roundi(q.x), roundi(q.y)]
	var f := FileAccess.open(pasta + "/pontos.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(pontos, "  "))
	f.close()
	# os esquemas inteiros
	for es: Array in Pintura.ESQUEMAS:
		var e := String(es[0])
		Pintura.pintar_sonda(so, {"corpo": e, "torre": e, "armas": e, "patas": e, "drone": e})
		for i in 4:
			await get_tree().process_frame
		await j.foto("pintura/inteira_%s" % e)
	# as misturas: uma parte de cada vez noutra tinta, o resto de fábrica; e uma sonda de duas tintas
	for par: Array in [["patas", "noite"], ["torre", "alerta"], ["corpo", "deserto"], ["drone", "gelo"]]:
		Pintura.pintar_sonda(so, {par[0]: par[1]})
		for i in 4:
			await get_tree().process_frame
		await j.foto("pintura/so_%s_%s" % [par[0], par[1]])
	var mista := {"corpo": "marinha", "torre": "marinha", "armas": "noite", "patas": "noite", "drone": "marinha"}
	Pintura.pintar_sonda(so, mista)
	for i in 4:
		await get_tree().process_frame
	await j.foto("pintura/mista")
	# as partes de perto, para o card (na mistura de duas tintas)
	var centro := an.global_position + Vector3.UP * 1.4
	for par: Array in [["patas", "Coxa_FD"], ["torre", "Torre"], ["corpo", "Casco"], ["armas", "Arma_D"]]:
		var no := an.casco if par[1] == "Casco" else an.peca(String(par[1]))
		if no == null:
			continue
		var pp := no.global_position
		var fora := pp - centro
		fora.y = 0.0
		fora = (fora.normalized() if fora.length() > 0.2 else fr) * 0.7 + fr * 0.5
		cam.global_position = pp + fora.normalized() * (3.6 if par[0] == "corpo" else 2.4) + Vector3.UP * 0.7
		cam.look_at(pp, Vector3.UP)
		cam.fov = 34.0
		for i in 3:
			await get_tree().process_frame
		await j.foto("pintura/perto_%s" % par[0])
	Engine.time_scale = 1.0
	print("SONDA PINTURA OK %s" % JSON.stringify(pontos))
	j.fechar(0)


## Com `--menu-pintura` (relatório §269): a pintura na oficina. As patas de perto; a grade aberta andando até a noite (o
## deserto no caminho está fechado: a sonda não muda); a noite nas patas e nas armas; a sonda inteira mista; a grade da
## sonda inteira numa tinta fechada e o cancelar (as tintas voltam); as fotos em telas/pintura_*.png e o arquivo
## user://pintura_bot.json conferido.
func _menu_pintura() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/telas"))
	await _hora(0.42)
	for id in ["metralhadora2", "foguetes", "minas", "aranha", "apoio"]:
		so.compradas.append(id)
		so._aplicar(id)
	_por_sonda(Vector3(48.0, 0.0, 10.0), Vector3.ZERO)
	await _segundos(1.5)
	so.xp = 280
	so.abrir_menu()
	so.sel = 0  # (a oficina abre no mapa desde a §330; aqui, no conserto)
	await _segundos(0.6)
	var of := so.oficina
	var erros: Array[String] = []
	# as tintas abrem com o arquivo (relatório §270): de começo, só a de fábrica; com cinco estudos, a noite, com a
	# notícia e o ponto no pincel
	for e in ["noite", "alerta", "marinha", "deserto"]:
		if Pintura.aberta(e):
			erros.append("a tinta %s aberta no começo" % e)
	ArquivoTerra.dados["lugares"]["agua"] = Pintura.NOITE_ESTUDOS
	var abriu := Pintura.conferir(j.hud_jogo)
	if abriu != ["noite"] or Pintura.novas != ["noite"]:
		erros.append("com cinco estudos abriu %s" % [abriu])
	if not Pintura.conferir(j.hud_jogo).is_empty():
		erros.append("a notícia da noite veio duas vezes")
	# a coluna: do conserto, baixo cinco vezes chega à pintura, na sonda inteira (em cima do conserto, o mapa: §330)
	for i in 5:
		of.mover(Vector2.DOWN)
	if of._id(so.sel) != "pintura_tudo":
		erros.append("a coluna chegou em %s" % of._id(so.sel))
	of.mover(Vector2.DOWN)
	if of._id(so.sel) != "pintura_tudo":
		erros.append("baixo saiu da pintura")
	for i in 4:
		of.mover(Vector2.RIGHT)
	await _segundos(1.2)
	await j.foto("telas/pintura_1_patas")
	# a grade: o pedido abre (a noite foi vista: o ponto apaga); direita até a noite (o deserto, fechado, não pinta)
	so.comprar()
	if not Pintura.novas.is_empty():
		erros.append("a grade aberta não apagou as novas")
	of.mover(Vector2.RIGHT)
	await _segundos(0.3)
	if Pintura.de("patas") != "fabrica":
		erros.append("a tinta fechada pintou (%s)" % Pintura.de("patas"))
	await j.foto("telas/pintura_2_grade_fechada")
	for i in 4:
		of.mover(Vector2.RIGHT)
	await _segundos(0.4)
	await j.foto("telas/pintura_3_grade_noite")
	so.comprar()
	# as armas na noite também
	of.mover(Vector2.LEFT)
	so.comprar()
	for i in 5:
		of.mover(Vector2.RIGHT)
	so.comprar()
	await _segundos(1.0)
	await j.foto("telas/pintura_4_armas_noite")
	# a sonda inteira: mista
	for i in 3:
		of.mover(Vector2.LEFT)
	await _segundos(1.0)
	await j.foto("telas/pintura_5_tudo_mista")
	# a grade da sonda inteira, numa fechada (o alagado), e o cancelar: as tintas voltam. Desde a §316, com tintas
	# esperando os drones, o pedido da sonda inteira não abre a grade; o bot tira o pedido de lado para ver a grade
	var antes := Pintura.tintas.duplicate()
	so.comprar()
	if of._grade:
		erros.append("com as patas e as armas esperando os drones, a grade da sonda inteira abriu")
	var pedida := so.pintura_pedida.duplicate()
	so.pintura_pedida = {}
	so.comprar()
	of.mover(Vector2.DOWN)
	await _segundos(0.4)
	await j.foto("telas/pintura_6_tudo_fechada")
	so.comprar()  # (fechada: não fica)
	if not of._grade:
		erros.append("a fechada foi aceita")
	of.mover(Vector2.RIGHT)  # a noite
	await _segundos(0.5)
	await j.foto("telas/pintura_7_tudo_noite")
	of.voltar()
	so.pintura_pedida = pedida
	if Pintura.tintas != antes:
		erros.append("o cancelar não voltou as tintas (%s)" % JSON.stringify(Pintura.tintas))
	# o arquivo
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(Pintura.ARQUIVO_BOT))
	# (desde a §307 a tinta não vale na hora: as patas e as armas ficam pedidas aos drones, e a sonda e o arquivo de fábrica)
	if String(so.pintura_pedida.get("patas", "")) != "noite" or String(so.pintura_pedida.get("armas", "")) != "noite":
		erros.append("o pedido aos drones: %s" % JSON.stringify(so.pintura_pedida))
	if Pintura.de("patas") != "fabrica" or Pintura.de("armas") != "fabrica":
		erros.append("pintou na hora (%s)" % JSON.stringify(Pintura.tintas))
	if not lido is Dictionary or String(lido.get("tintas", {}).get("patas", "fabrica")) != "fabrica":
		erros.append("o arquivo: %s" % str(lido))
	so.fechar_menu()
	await _segundos(0.6)
	print("SONDA MENU PINTURA %s %s" % ["OK" if erros.is_empty() else "ERRADO:", "; ".join(erros)])
	j.fechar(0)


## Com `--zoom` (relatório §319): o zoom pelo evento de verdade (a ação `zoom`, como o R3): a sonda olha para o
## gigante do planeta, de 200 m; sem e com o zoom, fotos em tools/capturas/telas/zoom_N.png. Confere o campo de visão,
## a câmera perto do pivô, a fauna desenhada mais longe, o visor de estudo (a mira some, o quadro prende no gigante e
## num bando, §319.1), o desligar, e que a oficina desliga o zoom. Termina em `j.fechar`.
func _zoom() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/telas"))
	await _hora(0.42)
	_sim.limpar()
	so.bando._espera = 9999.0
	var c := so.corpo
	var cs := j.camera
	var erros: Array[String] = []
	var alvo := Vector3(0.0, 0.0, 200.0)
	for bd: Fauna.Bando in j.fauna.bandos:
		if bd.especie.gigante:
			alvo = j.fauna.centro(bd)
	var u := Fauna._xz(alvo).normalized()
	if u.length() < 0.5:
		u = Vector3(0.0, 0.0, 1.0)
	var de := alvo - u * 200.0
	_por_sonda(de, alvo)
	var d := alvo + Vector3.UP * 8.0 - (de + Vector3.UP * 5.0)
	cs.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await _segundos(1.5)
	print("SONDA ZOOM: a sonda a %.0f m do alvo (%s); campo de visão %.1f°" % [Fauna._xz(alvo - c.andador.global_position).length(),
		TerrenoTeste.mundo().bioma, cs.cam.fov])
	await j.foto("telas/zoom_1_sem")
	var sem_dist := cs.global_position.distance_to(c.andador.global_position)
	var ev := InputEventAction.new()
	ev.action = "zoom"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _segundos(0.8)
	var com_dist := cs.global_position.distance_to(c.andador.global_position)
	var alvo_v: Dictionary = j.hud_jogo._visor._alvo
	print("SONDA ZOOM: ligado %s, entrou %.2f, campo de visão %.1f° (aumento %.1f×); a câmera a %.1f m da sonda (era %.1f); a fauna desenhada %.1f× mais longe; a mira some %s; o visor preso em %s" % [
		cs.zoom, cs.zoom_k, cs.cam.fov, cs.aumento(), com_dist, sem_dist, j.fauna.alcance, HudTeste.mira_some,
		alvo_v.get("nome", "nada")])
	if not HudTeste.mira_some:
		erros.append("a mira de sempre ficou no zoom")
	var olhar := pow(cs.aumento(), -CameraSonda.ZOOM_SENS)  # (o olhar no zoom, §319.2)
	print("SONDA ZOOM: o olhar a %d%% da velocidade" % roundi(olhar * 100.0))
	if olhar < 0.28 or olhar > 0.34:
		erros.append("o olhar no zoom não ficou mais lento")
	if not cs.zoom or cs.zoom_k < 0.99 or absf(cs.cam.fov - 19.9) > 1.0:
		erros.append("o zoom não entrou")
	if j.fauna.alcance < 2.5:
		erros.append("a fauna não foi desenhada mais longe")
	await j.foto("telas/zoom_2_com")
	# um bando comum de longe, com o zoom: desenhado e se mexendo
	# (um bando comum que dá para ver de 120–160 m, com a sonda entre a base e ele: sem e com o zoom)
	var bd: Fauna.Bando = null
	var cb := Vector3.ZERO
	var de2 := Vector3.ZERO
	var espaco := j.get_world_3d().direct_space_state
	for b: Fauna.Bando in j.fauna.bandos:
		if b.especie.gigante or bd != null:
			continue
		var cc := j.fauna.centro(b)
		for dist: float in [130.0, 160.0, 120.0]:
			if Fauna._xz(cc).length() < dist + 40.0:
				continue
			var p := cc - Fauna._xz(cc).normalized() * dist
			p.y = TerrenoTeste.altura(p.x, p.z) + 4.5
			var q := PhysicsRayQueryParameters3D.create(p, cc + Vector3.UP * 1.0, 1 | 2)
			var hit := espaco.intersect_ray(q)
			if hit.is_empty() or (hit["position"] as Vector3).distance_to(cc) < 12.0:
				bd = b
				cb = cc
				de2 = p
				break
	if bd != null:
		_por_sonda(de2, cb)
		var d2 := cb + Vector3.UP * 1.0 - de2
		cs.pitch = atan2(d2.y, Vector2(d2.x, d2.z).length())
		await _segundos(1.5)
		if cs.zoom:  # (o salto desliga o zoom, como o corpo novo)
			erros.append("o salto da sonda não desligou o zoom")
		await j.foto("telas/zoom_3_bando_sem")
		Input.parse_input_event(ev)
		await _segundos(1.0)
		var p0 := (bd.bichos[0] as EspecieFauna.Bicho).pos
		var vis := (bd.bichos[0] as EspecieFauna.Bicho).no.find_children("*", "MeshInstance3D", true, false)
		var longe0 := 0.0
		for m: MeshInstance3D in vis:
			longe0 = maxf(longe0, m.visibility_range_end)
		await _segundos(2.0)
		var andou := (bd.bichos[0] as EspecieFauna.Bicho).pos.distance_to(p0)
		var alvo_b: Dictionary = j.hud_jogo._visor._alvo
		print("SONDA ZOOM: o bando de %s a %.0f m: desenhado até %.0f m; o primeiro bicho andou %.1f m em 2 s; o visor preso em %s" % [
			bd.especie.id, Fauna._xz(cb - c.andador.global_position).length(), longe0, andou, alvo_b.get("nome", "nada")])
		if alvo_b.get("tipo", "") != "bicho":
			erros.append("o visor não prendeu num bicho do bando")
		if longe0 < Fauna._xz(cb - c.andador.global_position).length() + 20.0:
			erros.append("o bando de longe não aparece no zoom")
		await j.foto("telas/zoom_4_bando_com")
	# desliga pelo mesmo botão
	Input.parse_input_event(ev)
	await _segundos(0.8)
	print("SONDA ZOOM: desligado %s, campo de visão %.1f°; a fauna de volta a %.1f×" % [not cs.zoom, cs.cam.fov, j.fauna.alcance])
	if cs.zoom or absf(cs.cam.fov - CameraSonda.FOV) > 1.0:
		erros.append("o zoom não saiu")
	if j.fauna.alcance != 1.0:
		erros.append("a fauna ficou desenhada longe sem o zoom")
	# a oficina desliga o zoom
	Input.parse_input_event(ev)
	await _segundos(0.4)
	so.abrir_menu()
	await _segundos(0.4)
	var na_oficina := cs.zoom
	so.fechar_menu()
	await _segundos(0.8)
	print("SONDA ZOOM: com a oficina aberta o zoom ficou %s; depois dela, campo de visão %.1f°" % [na_oficina, cs.cam.fov])
	if na_oficina:
		erros.append("a oficina não desligou o zoom")
	for e in erros:
		print("SONDA ZOOM: ERRADO: " + e)
	print("SONDA ZOOM " + ("OK" if erros.is_empty() else "ERRADO"))
	j.fechar(0 if erros.is_empty() else 1)


## Com `--pedidos-oficina` (relatório §316): os três pedidos da oficina (o conserto, uma peça, uma tinta) não fecham a
## tela; o pedido do card fica apagado e o aviso dos drones no lugar do custo, "a caminho" e, com eles na sonda,
## "trabalhando". Pedir de novo não faz nada. Os drones acabam com a tela aberta e o pedido volta.
## A marcha de corrida segurada (relatório §317), pelas ações de verdade (`Input.action_press`, como o ✕ do
## controle), sem o piloto automático: sem a melhoria, segurar ✕ não corre; com ela, andar com a frente toda não corre
## (era o analógico até o fim), segurar ✕ corre e gasta a carga, soltar volta à passada e recarrega, a carga vazia
## trava a corrida até encher. Fotos em tools/capturas/telas/corrida_N.png. Termina em `j.fechar`.
## Com `--andar-livre` (relatório §321): os dois jeitos de andar pelas ações de verdade do analógico esquerdo, com a
## câmera atrás da sonda. No livre:
## - para a direita, ela vira 90° e anda para a direita da câmera;
## - para trás, dá meia-volta (180°, sem ficar trocando de lado) e anda para a câmera;
## - com a frente segurada e a câmera girada 90° para a esquerda, ela segue a câmera.
## No tanque de sempre, para a direita ela só gira, sem sair do lugar. Roda sem janela. Termina em `j.fechar`.
func _andar_livre() -> void:
	await _hora(0.42)
	_sim.limpar()
	so.bando._espera = 9999.0
	var c := so.corpo
	c.auto = false
	var erros: Array[String] = []
	var de := Vector3(-38.0, 0.0, -25.0)  # (a corda da clareira da base, olhando para +x)
	var para := Vector3(38.0, 0.0, -25.0)
	var antes := Pilotagem.andar_livre
	Pilotagem.andar_livre = true
	await _livre_caso("livre, para a direita", ["direita"], 0.0, Vector3(0.0, 0.0, 1.0), 4.5, 1.0, de, para, erros)
	await _livre_caso("livre, para trás", ["tras"], 0.0, Vector3(-1.0, 0.0, 0.0), 6.0, 1.0, de, para, erros)
	await _livre_caso("livre, frente com a câmera girada", ["frente"], PI * 0.5, Vector3(0.0, 0.0, -1.0), 4.5, 1.0, de, para, erros)
	await _livre_caso("livre, na diagonal", ["frente", "direita"], 0.0, Vector3(1.0, 0.0, 1.0).normalized(), 4.0, 2.0, de, para, erros)
	Pilotagem.andar_livre = false
	await _livre_caso("tanque, para a direita", ["direita"], 0.0, Vector3.INF, 2.0, 0.0, de, para, erros)
	Pilotagem.andar_livre = antes
	if erros.is_empty():
		print("SONDA ANDAR LIVRE OK")
		j.fechar(0)
	else:
		for e in erros:
			print("SONDA ANDAR LIVRE ERRO: ", e)
		j.fechar(1)


## `--mapa` (relatório §325–§326): o mapa do planeta e o cofre.
## - a sonda posta em três pontos revela o mapa em volta (a parte vista do território cresce), e o alto de um morro
##   revela mais que o plano;
## - um lugar longe, ainda não conhecido, visto pelo zoom, entra no mapa; marcado, fica na bússola; estudado, sai dela;
## - o save da exploração volta igual (pelo `var_to_bytes`, como o `Salvo`);
## - o cofre do planeta: um só, no nível 4, com a horda do nível 4 e 800 de experiência;
## - o mapa na oficina (relatório §330): a pausa sem ele; a oficina abre no mapa, com a carta por baixo da coluna; o
##   pedido tira e põe a marca; o lado do direcional pula de ponto; o analógico não troca a parte; o direcional para
##   baixo vai ao conserto e a carta some; para cima, volta; fechada a oficina, a carta some;
## - com janela, as fotos: a oficina no mapa com o escolhido (telas/jogo_NN_mapa.png), o cofre, o conserto embaixo
##   e a bússola com a marca.
## Termina em `j.fechar`.
func _mapa() -> void:
	await _hora(0.42)
	_sim.limpar()
	so.bando._espera = 9999.0
	var ex := so.exploracao
	var erros: Array[String] = []
	await _segundos(1.0)
	var f0 := ex.fracao()
	for p: Vector3 in [Vector3(120.0, 0.0, -40.0), Vector3(240.0, 0.0, 10.0), Vector3(300.0, 0.0, 140.0)]:
		_por_sonda(p, p + Vector3(50.0, 0.0, 0.0))
		await _segundos(0.8)
	var f1 := ex.fracao()
	print("SONDA MAPA: o território visto: %.1f%% na chegada, %.1f%% depois do passeio" % [f0 * 100.0, f1 * 100.0])
	if f1 <= f0 + 0.02:
		erros.append("o passeio não revelou o mapa (%.3f -> %.3f)" % [f0, f1])
	# o alto: o ponto mais alto acima do chão em volta, numa grade de 40 m
	var alto := Vector3.ZERO
	var r_alto := 0.0
	for gz in range(-12, 13):
		for gx in range(-12, 13):
			var q := Vector3(gx * 40.0, 0.0, gz * 40.0)
			var rq := ex.raio_em(q)
			if rq > r_alto:
				r_alto = rq
				alto = q
	print("SONDA MAPA: o raio visto: %d m no plano da base, %d m do alto em (%d, %d)" % [roundi(ex.raio_em(Vector3.ZERO)),
		roundi(r_alto), roundi(alto.x), roundi(alto.z)])
	if r_alto <= Exploracao.RAIO + 1.0:
		erros.append("nenhum alto vê mais longe que o plano")
	# um lugar longe, não conhecido: o zoom o põe no mapa, a marca na bússola
	var longe := {}
	var dl := 0.0
	for l in j.planeta.lugares:
		var dd := Vector2(Vector3(l["pos"]).x - so.onde().x, Vector3(l["pos"]).z - so.onde().z).length()
		if not ex.conhece(l) and dd > dl:
			dl = dd
			longe = l
	if longe.is_empty():
		erros.append("nenhum lugar fora do mapa para o zoom")
	else:
		var id := int(longe["id"])
		ex.ver(id)
		ex.marcar(id)
		print("SONDA MAPA: %s (a %d m) visto pelo zoom e marcado: no mapa? %s, marcado? %s" % [longe["nome"], roundi(dl),
			ex.conhece(longe), ex.marcado == id])
		if not ex.conhece(longe) or ex.marcado != id:
			erros.append("o lugar visto de longe não entrou no mapa ou não ficou marcado")
	# o save
	var r: Dictionary = bytes_to_var(var_to_bytes(ex.retrato()))
	var ex2 := Exploracao.new()
	ex2.comecar(so, r)
	var igual := ex2.grade == ex.grade and ex2.vistos == ex.vistos and ex2.marcado == ex.marcado
	print("SONDA MAPA: o save volta igual? %s (%d bytes de grade no save)" % [igual, String(r["grade"]).length()])
	if not igual:
		erros.append("o save da exploração não voltou igual")
	ex2.free()
	# o cofre
	var cofres := j.planeta.lugares.filter(func(l: Dictionary) -> bool: return String(l.get("familia", "")) == "cofre")
	if cofres.size() != 1:
		erros.append("%d cofres no planeta (era para ser 1)" % cofres.size())
	else:
		var cf: Dictionary = cofres[0]
		var pc: Vector3 = cf["pos"]
		print("SONDA MAPA: o cofre: %s a %d m da base, nível %d, horda %d, %d de experiência, %d s, %s" % [cf["nome"],
			roundi(Vector2(pc.x, pc.z).length()), so.nivel_de(cf), so.nivel_horda(cf), so._xp_familia(cf),
			int(so.tempo_de(cf)), cf.get("quando", "sempre")])
		if so.nivel_de(cf) != 4 or so.nivel_horda(cf) != 4 or so._xp_familia(cf) != 800 or String(cf.get("quando", "sempre")) != "sempre":
			erros.append("o cofre não está no nível 4 com 800 de experiência a qualquer hora")
		# a fala do cofre: a do capítulo (ou a próxima não vista); com todas vistas, nenhuma
		var hs := j.historia
		var antes := hs._fila.size()
		hs.cofre()
		var fala: Dictionary = hs._fila.back() if hs._fila.size() > antes else {}
		var faltava := false
		for f: Dictionary in Historia.FALAS:
			if String(f["g"]) == "cofre" and int(f["p"]) <= hs.capitulo and not Historia.vista(String(f["id"])):
				faltava = true
		print("SONDA MAPA: a fala do cofre no capítulo %d: %s" % [hs.capitulo, fala.get("id", "nenhuma (todas vistas)")])
		if faltava and String(fala.get("g", "")) != "cofre":
			erros.append("o estudo do cofre não pôs a fala dele na fila")
		hs._fila.resize(antes)
	# o mapa na oficina (relatório §330)
	for b: Button in j.pausa._botoes:
		if b.text == "Mapa":
			erros.append("a pausa ainda tem o botão do mapa")
	var por := so._pode_menu()
	if por != "":
		erros.append("a oficina não abre: %s" % por)
	elif not longe.is_empty():
		so.abrir_menu()
		await _segundos(0.3)
		var of := so.oficina
		var tm := of.mapa
		print("SONDA MAPA: a oficina abriu no mapa? %s; a carta por baixo da coluna? %s" % [of.no_mapa(),
			tm != null and tm.layer < j.tela.layer])
		if not of.no_mapa() or tm == null or tm.layer >= j.tela.layer:
			erros.append("a oficina não abriu no mapa com a carta por baixo da coluna")
		else:
			tm.mira = tm.na_tela(Vector3(longe["pos"]))
			tm._escolher()
			so.comprar()
			var tirou := ex.marcado == -1
			so.comprar()
			print("SONDA MAPA: o pedido no mapa tira a marca? %s; põe de novo? %s" % [tirou, ex.marcado == int(longe["id"])])
			if not tirou or ex.marcado != int(longe["id"]):
				erros.append("o pedido no mapa não tira e põe a marca")
			# o lado do direcional pula para o ponto vizinho; o analógico não troca a parte
			tm.mira = Vector2(tm.vista.position.x + 2.0, tm.vista.get_center().y)  # (da beira: os pontos à direita)
			var x0 := tm.mira.x
			so.entrada(_dpad(JOY_BUTTON_DPAD_RIGHT))
			var pulou := tm.mira.x > x0 + 6.0 and tm.sel >= 0
			var ev := InputEventJoypadMotion.new()
			ev.axis = JOY_AXIS_LEFT_Y
			ev.axis_value = 1.0
			so.entrada(ev)
			print("SONDA MAPA: o direcional pulou de ponto? %s; o analógico ficou no mapa? %s" % [pulou, of.no_mapa()])
			if not pulou or not of.no_mapa():
				erros.append("o direcional não pulou de ponto ou o analógico trocou a parte")
			var janela := DisplayServer.get_name() != "headless"
			# qualquer ponto se marca (relatório §335): o chão longe de tudo, e a base
			var chao := Vector2.INF
			var alvos: Array[Vector2] = []
			for lc: Dictionary in tm.conhecidos():
				alvos.append(tm.na_tela(Vector3(lc["pos"])))
			for pt: Dictionary in tm.pontos():
				alvos.append(tm.na_tela(Vector3(pt["pos"])))
			for gy in range(1, 12):
				for gx in range(1, 12):
					var q := tm.vista.position + tm.vista.size * Vector2(gx, gy) / 12.0
					var w := tm.no_mundo(q)
					if Vector2(w.x, w.z).length() > ModoSonda.LONGE_MAX or so._dist(w) < 80.0:
						continue
					var longe_de_tudo := true
					for al: Vector2 in alvos:
						if al.distance_to(q) < TelaMapa.PEGA * 2.0:
							longe_de_tudo = false
					if longe_de_tudo and chao == Vector2.INF:
						chao = q
			if chao == Vector2.INF:
				erros.append("não achou chão livre para marcar")
			else:
				tm.mira = chao
				tm._mira_viva = true
				tm._escolher()
				var nada := tm.sel < 0 and tm.ponto.is_empty() and not tm.marcado_aqui()
				so.comprar()
				var w := tm.no_mundo(chao)
				var no_chao := ex.marca_livre.is_finite() and ex.marcado == -1 and ex.marcado_em(w) and ex.marca_icone == "" \
					and String(tm.ponto.get("tipo", "")) == "marca" and tm.marcado_aqui()
				var pm := ex.pos_marca()
				var guardado := ex.retrato()
				ex.marca_livre = Vector3.INF
				ex.restaurar(guardado)
				var volta := ex.marcado_em(w)
				if janela:
					await _foto_tela("mapa_chao", 0.4)
				so.comprar()
				var tirou_chao := not ex.marca_livre.is_finite() and not tm.marcado_aqui()
				tm.mira = tm.na_tela(Vector3.ZERO)
				tm._escolher()
				var na_base := String(tm.ponto.get("tipo", "")) == "base"
				so.comprar()
				var base_marcada := ex.marca_icone == "base" and ex.pos_marca().is_finite()
				print("SONDA MAPA: o chão sem nada escolhido? %s; marcou o chão (%d, %d)? %s; o save guarda? %s; tirou? %s; a base escolhida e marcada? %s" % [
					nada, roundi(pm.x), roundi(pm.z), no_chao, volta, tirou_chao, na_base and base_marcada])
				if not (nada and no_chao and volta and tirou_chao and na_base and base_marcada):
					erros.append("a marca em qualquer ponto não vai e vem como devia")
				# de volta ao lugar marcado (as contas de depois contam com ele)
				tm.mira = tm.na_tela(Vector3(longe["pos"]))
				tm._escolher()
				so.comprar()
				if ex.marcado != int(longe["id"]) or ex.marca_livre.is_finite():
					erros.append("marcar um lugar não tirou a marca livre")
			tm.mira = tm.na_tela(Vector3(longe["pos"]))
			tm._escolher()
			if janela:
				await _foto_tela("mapa", 0.6)
			if janela and not cofres.is_empty():
				tm.mira = tm.na_tela(Vector3(cofres[0]["pos"]))
				tm._escolher()
				await _foto_tela("mapa_cofre", 0.4)
			if janela:  # (o mais à direita: o card vira para a esquerda, §332)
				var dir := {}
				for lc: Dictionary in tm.conhecidos():
					if dir.is_empty() or Vector3(lc["pos"]).x > Vector3(dir["pos"]).x:
						dir = lc
				tm.mira = tm.na_tela(Vector3(dir["pos"]))
				tm._escolher()
				await _foto_tela("mapa_beira", 0.4)
			# para baixo, o conserto (a carta some); para cima, o mapa de novo
			so.entrada(_dpad(JOY_BUTTON_DPAD_DOWN))
			await _segundos(0.3)
			var no_conserto := of._id(so.sel) == "conserto" and of.mapa == null
			if janela:
				await _foto_tela("mapa_conserto", 0.6)
			so.entrada(_dpad(JOY_BUTTON_DPAD_UP))
			await _segundos(0.2)
			print("SONDA MAPA: para baixo, o conserto sem a carta? %s; para cima, o mapa? %s" % [no_conserto,
				of.no_mapa() and of.mapa != null])
			if not no_conserto or not of.no_mapa() or of.mapa == null:
				erros.append("o direcional não troca entre o mapa e o conserto")
		so.fechar_menu()
		await _segundos(0.2)
		if so.oficina.mapa != null:
			erros.append("a carta ficou com a oficina fechada")
	if DisplayServer.get_name() != "headless" and not longe.is_empty():
		var d := Vector3(longe["pos"]) - so.onde()
		j.camera.yaw = atan2(-d.x, -d.z)
		await _foto_tela("mapa_bussola", 1.0)
	if not longe.is_empty():
		ex.estudou(int(longe["id"]))
		if ex.marcado != -1:
			erros.append("o lugar estudado continua marcado")
		# um lugar estudado também se marca, e a marca sai quando a sonda chega nele (relatório §333)
		var lid := int(longe["id"])
		j.partida.pesquisa.lugares.append(lid)
		if so._pode_menu() == "":
			so.abrir_menu()
			await _segundos(0.3)
			var tm2 := so.oficina.mapa
			if tm2 != null:
				tm2.mira = tm2.na_tela(Vector3(longe["pos"]))
				tm2._escolher()
				so.comprar()
				if DisplayServer.get_name() != "headless":
					await _foto_tela("mapa_estudado", 0.4)
			so.fechar_menu()
			await _segundos(0.2)
		var marcou := ex.marcado == lid
		ex._chegou(Vector3(longe["pos"]) + Vector3(200.0, 0.0, 0.0))
		var longe_fica := ex.marcado == lid
		ex._chegou(Vector3(longe["pos"]) + Vector3(10.0, 0.0, 0.0))
		print("SONDA MAPA: o estudado marca? %s; longe fica? %s; chegando sai? %s" % [marcou, longe_fica,
			ex.marcado == -1])
		if not marcou or not longe_fica or ex.marcado != -1:
			erros.append("a marca num lugar estudado não vai e vem como devia")
	# a cruz da mira no chão já visto, perto da sonda (relatório §355: a cruz branca sumia no gelo)
	if DisplayServer.get_name() != "headless":
		so.abrir_menu()
		await _segundos(0.3)
		var tm3 := so.oficina.mapa
		if tm3 != null:
			var perto := tm3.na_tela(so.onde())
			for desvio: Vector2 in [Vector2(-60, 40), Vector2(60, 40), Vector2(-60, -40), Vector2(60, -40), Vector2(0, 60)]:
				tm3.mira = perto + desvio
				tm3._mira_viva = true
				tm3._escolher()
				if tm3.sel < 0 and tm3.ponto.is_empty():
					break
			tm3._tela.queue_redraw()
			await _foto_tela("mapa_cruz", 0.4)
		so.fechar_menu()
		await _segundos(0.2)
	if erros.is_empty():
		print("SONDA MAPA OK")
		j.fechar(0)
	else:
		for e in erros:
			print("SONDA MAPA ERRO: ", e)
		j.fechar(1)


## Um toque no direcional (o bot do mapa na oficina).
static func _dpad(botao: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = botao
	ev.pressed = true
	return ev


## `--mapa-dados` (relatório §326): o planeta visto de cima, para a folha do mapa. Grava em `--saida=<pasta>` (sem ela,
## `user://mapa`) o chão de cima, `mapa.png` (a cor do relevo com a sombra de um sol de noroeste e a água por cima), e
## os pontos, `mapa.json`: a base, os lugares (o nome, o tipo, a família, o nível e a hora), os ninhos e os destroços.
## O norte fica em cima (-z). Roda sem janela. Termina em `j.fechar`.
func _mapa_dados() -> void:
	var m := TerrenoTeste.mundo()
	var pasta := "user://mapa"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta = a.trim_prefix("--saida=")
	DirAccess.make_dir_recursive_absolute(pasta)
	var lado := 720.0  # m do meio até a beira
	var n := 512
	var passo := 2.0 * lado / n
	var t0 := Time.get_ticks_msec()
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	for iz in n + 1:
		for ix in n + 1:
			hs[iz * (n + 1) + ix] = TerrenoTeste.altura(-lado + ix * passo, -lado + iz * passo)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var sol := Vector3(-0.55, 0.75, -0.45).normalized()
	for iz in n:
		for ix in n:
			var h := hs[iz * (n + 1) + ix]
			var nrm := Vector3(h - hs[iz * (n + 1) + ix + 1], passo, h - hs[(iz + 1) * (n + 1) + ix]).normalized()
			var x := -lado + (ix + 0.5) * passo
			var z := -lado + (iz + 0.5) * passo
			var c := m.cor(x, z, h, nrm.y)
			c = c * (0.5 + 0.7 * clampf(nrm.dot(sol), 0.0, 1.0))
			if m.agua(x, z) > -INF:
				c = c.lerp(Color(0.1, 0.27, 0.34), 0.72)
			c.a = 1.0
			img.set_pixel(ix, iz, c)
	img.save_png(pasta.path_join("mapa.png"))
	# as curvas de nível, a cada `degrau` m (cada quinta mais forte), num PNG transparente
	var degrau := 3.0
	var curvas := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for iz in n:
		for ix in n:
			var a := floori(hs[iz * (n + 1) + ix] / degrau)
			var b := mini(floori(hs[iz * (n + 1) + ix + 1] / degrau), floori(hs[(iz + 1) * (n + 1) + ix] / degrau))
			var c2 := maxi(floori(hs[iz * (n + 1) + ix + 1] / degrau), floori(hs[(iz + 1) * (n + 1) + ix] / degrau))
			if b < a or c2 > a:
				var forte := posmod(a if c2 > a else b + 1, 5) == 0 if c2 <= a else posmod(c2, 5) == 0
				curvas.set_pixel(ix, iz, Color(1, 1, 1, 1.0 if forte else 0.45))
	curvas.save_png(pasta.path_join("curvas.png"))
	var lugares := []
	for l in j.planeta.lugares:
		var p: Vector3 = l["pos"]
		lugares.append({"id": int(l["id"]), "x": p.x, "z": p.z, "tipo": String(l["tipo"]), "familia": String(l.get("familia", "")),
			"nome": String(l["nome"]), "nivel": so.nivel_de(l), "horda": so.nivel_horda(l), "quando": String(l.get("quando", "sempre"))})
	var ninhos := []
	if j.ninhos:
		for k in j.ninhos.vivos():
			var pn := j.ninhos.pos(k)
			ninhos.append([pn.x, pn.z])
	var destrocos := []
	for d: Dictionary in so.destrocos.lista:
		var pd: Vector3 = d["pos"]
		destrocos.append([pd.x, pd.z])
	var pb := j.base.modulo.global_position
	var dados := {"bioma": m.bioma_lugares(), "semente": m.semente, "lado": lado, "n": n, "longe_max": ModoSonda.LONGE_MAX,
		"base": [pb.x, pb.z], "lugares": lugares, "ninhos": ninhos, "destrocos": destrocos}
	var f := FileAccess.open(pasta.path_join("mapa.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(dados, "\t"))
	f.close()
	print("SONDA MAPA DADOS OK: %s, semente %d, %d lugares, %d ninhos, %d destroços, %.1f s" % [m.bioma_lugares(), m.semente,
		lugares.size(), ninhos.size(), destrocos.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	j.fechar(0)


## Um caso do `--andar-livre`: a sonda na corda, a câmera atrás dela girada `yaw_extra`, as `acoes` seguradas por
## `segundos`. Com `quer` (o rumo esperado), ela tem que acabar virada para lá (até 12°), quieta no giro e com pelo
## menos `anda_min` m andados para lá. Sem `quer` (o tanque), tem que ter girado para a direita sem sair do lugar.
## Com `--lingua-lava` (relatório §323): a sonda atravessa a língua de lava da boca de magma (sólida, de 0,3 a 0,55 m
## de alto) em três pontos (perto das colunas, no meio e na frente), de lado, andando para a frente 7 s. Dá errado se ela
## não passa para o outro lado ou se tomba. Roda sem janela. Termina em `j.fechar`.
func _lingua_lava() -> void:
	await _hora(0.42)
	_sim.limpar()
	so.bando._espera = 9999.0
	var base := j.base.modulo.centro()
	var l := {}
	var melhor := INF
	for x: Dictionary in j.planeta.lugares:
		if String(x["tipo"]) != "energia" or x.get("visual") == null:
			continue
		var d := Vector2(float(x["pos"].x) - base.x, float(x["pos"].z) - base.z).length()
		if d < melhor:
			melhor = d
			l = x
	if l.is_empty():
		print("SONDA LINGUA: sem boca de magma no planeta")
		j.fechar(1)
		return
	var vis := l["visual"] as Node3D
	var an := so.corpo.andador
	var erros: Array[String] = []
	# (os pontos da língua viva, nas coordenadas do modelo: tools/lingua_lava.VIVA)
	for caso: Array in [["perto das colunas", Vector3(4.4, 0, -2.0), Vector3(6.6, 0, -2.6)],
			["no meio", Vector3(6.6, 0, -2.6), Vector3(8.8, 0, -3.9)], ["na frente", Vector3(8.8, 0, -3.9), Vector3(10.6, 0, -5.6)]]:
		var a: Vector3 = vis.global_transform * (caso[1] as Vector3)
		var b: Vector3 = vis.global_transform * (caso[2] as Vector3)
		var meio := (a + b) * 0.5
		var tg := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var nr := Vector3(-tg.z, 0, tg.x)
		_por_sonda(meio + nr * 4.5, meio - nr * 4.5)
		await _segundos(1.0)
		var lado0 := (an.global_position - meio).dot(nr)
		var y0 := an.global_position.y
		var pior := 1.0
		var sobe := -INF  # (o casco acima do chão do planeta, em cima da língua)
		var sobe_fora := INF
		Input.action_press("frente", 1.0)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 7000:
			await get_tree().physics_frame
			pior = minf(pior, an.global_basis.y.dot(Vector3.UP))
			var q := an.global_position
			var h := q.y - TerrenoTeste.altura(q.x, q.z)
			if absf((q - meio).dot(nr)) < 0.6:
				sobe = maxf(sobe, h)
			elif absf((q - meio).dot(nr)) > 4.0:
				sobe_fora = minf(sobe_fora, h)
		Input.action_release("frente")
		await _segundos(0.5)
		var lado1 := (an.global_position - meio).dot(nr)
		print("SONDA LINGUA: %s: de %.1f m a %.1f m do meio da língua (passou? %s), inclinou até %.0f°; o casco %.2f m acima do chão fora da língua e %.2f m no meio dela" % [
			caso[0], lado0, lado1, lado1 < -1.0, rad_to_deg(acos(clampf(pior, -1.0, 1.0))), sobe_fora, sobe])
		if lado1 > -1.0:
			erros.append("%s: não atravessou (parou a %.1f m do meio)" % [caso[0], lado1])
		if pior < 0.5:
			erros.append("%s: tombou (%.0f°)" % [caso[0], rad_to_deg(acos(pior))])
	if erros.is_empty():
		print("SONDA LINGUA OK")
		j.fechar(0)
	else:
		print("SONDA LINGUA ERRADO: " + "; ".join(erros))
		j.fechar(1)


func _livre_caso(nome: String, acoes: Array, yaw_extra: float, quer: Vector3, segundos: float, anda_min: float,
		de: Vector3, para: Vector3, erros: Array[String]) -> void:
	var an := so.corpo.andador
	_por_sonda(de, para)
	j.camera.yaw += yaw_extra
	await _segundos(1.0)
	var p0 := an.global_position
	var f0 := -an.global_basis.z
	var lados := 0
	var giro_ant := 0.0
	for a: String in acoes:
		Input.action_press(a, 1.0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(segundos * 1000.0):
		await get_tree().physics_frame
		if absf(an.giro) > 0.05:
			if giro_ant != 0.0 and signf(an.giro) != giro_ant:
				lados += 1  # (trocou o lado do giro)
			giro_ant = signf(an.giro)
	var f := -an.global_basis.z
	f.y = 0.0
	f = f.normalized()
	var andou := an.global_position - p0
	andou.y = 0.0
	for a: String in acoes:
		Input.action_release(a)
	if quer.is_finite():
		var erro_ang := rad_to_deg(f.angle_to(quer))
		var foi := andou.dot(quer)
		print("SONDA ANDAR LIVRE: %s: virada a %.0f° do rumo, andou %.1f m para lá (%.1f m ao todo), giro %.2f rad/s, trocou de lado %d vez(es)" % [
			nome, erro_ang, foi, andou.length(), an.giro, lados])
		if erro_ang > 12.0:
			erros.append("%s: não virou para o rumo (%.0f°)" % [nome, erro_ang])
		if foi < anda_min:
			erros.append("%s: não andou para lá (%.1f m)" % [nome, foi])
		if lados > 1:
			erros.append("%s: o giro ficou trocando de lado (%d)" % [nome, lados])
	else:
		f0.y = 0.0
		var girou := rad_to_deg(f0.normalized().signed_angle_to(f, Vector3.UP))  # (- : para a direita)
		print("SONDA ANDAR LIVRE: %s: girou %.0f° (- é para a direita), andou %.1f m" % [nome, girou, andou.length()])
		if girou > -30.0 or andou.length() > 0.6:
			erros.append("%s: não girou no lugar para a direita (%.0f°, %.1f m)" % [nome, girou, andou.length()])
	await _segundos(1.0)


## Com `--quadros-corrida` (relatório §320): mede os quadros andando e correndo em linha reta, com a janela de verdade.
## Por quadro: o tempo, quantos passos de física entraram, quanto a sonda desenhada pula na tela (a segunda diferença
## da posição dela na tela, em px) e o quanto ela vai e vem em volta do foco alisado da câmera. Em duas retas: a corda
## da clareira da base e uma no campo. Com `--sem-suave`, sem a suavização da sonda (como antes). Termina em
## `j.fechar`.
func _quadros_corrida() -> void:
	await _hora(0.42)
	_sim.limpar()
	so.bando._espera = 9999.0
	var c := so.corpo
	var an := c.andador
	c.auto = false
	so.compradas.append("corrida")
	so._aplicar("corrida")
	if "--sem-suave" in OS.get_cmdline_user_args():  # (para comparar: a sonda sem a suavização, como antes da §320)
		get_tree().physics_interpolation = false
	print("QUADROS: tela a %.0f Hz, vsync %d, física a %d/s, max_fps %d, interpolação da física %s" % [
		DisplayServer.screen_get_refresh_rate(), DisplayServer.window_get_vsync_mode(), Engine.physics_ticks_per_second,
		Engine.max_fps, get_tree().physics_interpolation])
	for reta: Array in [["a clareira", Vector3(-38.0, 0.0, -25.0), Vector3(38.0, 0.0, -25.0)],
			["o campo", Vector3(90.0, 0.0, -25.0), Vector3(260.0, 0.0, -25.0)]]:
		_por_sonda(reta[1], reta[2])
		await _segundos(1.5)
		Input.action_press("frente")
		await _segundos(1.2)
		var anda := await _medir_quadros(3.0, an)
		Input.action_press("pular")
		await _segundos(0.8)
		var corre := await _medir_quadros(3.5, an)
		Input.action_release("pular")
		Input.action_release("frente")
		for m: Array in [["andando", anda], ["correndo", corre]]:
			var r: Dictionary = m[1]
			print("QUADROS: %s, %s a %.1f m/s: %d quadros (%.0f fps); quadro %.1f ms no meio, %.1f no 99%%, %.1f no pior; %d acima de 20 ms, %d acima de 33; passos de física: %d quadros sem, %d com dois ou mais; a sonda pula na tela %.2f px no meio, %.1f no 95%%, %.1f no pior; longe do foco da câmera %.1f cm (o vai e vem); o drone no encaixe sai do lugar %.1f cm de um quadro ao outro (o pior)" % [
				reta[0], m[0], r["vel"], r["n"], r["fps"], r["dt50"], r["dt99"], r["dtmax"], r["acima20"], r["acima33"], r["sem"], r["dois"],
				r["pula50"], r["pula95"], r["pulamax"], r["vaivem"], r["drone"]])
	j.fechar(0)


## Mede `seg` s de quadros (depois de tudo andar, antes de desenhar).
func _medir_quadros(seg: float, an: Andador) -> Dictionary:
	var cs := j.camera
	var dts: Array[float] = []
	var pulos: Array[float] = []
	var difs: Array[float] = []
	var sem := 0
	var dois := 0
	var t0 := Time.get_ticks_usec()
	var antes := t0
	var fis := Engine.get_physics_frames()
	var tela: Array[Vector2] = []
	var vel := 0.0
	var drone_loc: Array[Vector3] = []
	await RenderingServer.frame_pre_draw
	antes = Time.get_ticks_usec()
	fis = Engine.get_physics_frames()
	while Time.get_ticks_usec() - t0 < int(seg * 1e6):
		await RenderingServer.frame_pre_draw
		var agora := Time.get_ticks_usec()
		dts.append((agora - antes) / 1000.0)
		antes = agora
		var f := Engine.get_physics_frames()
		if f - fis == 0:
			sem += 1
		elif f - fis >= 2:
			dois += 1
		fis = f
		var onde := an.get_global_transform_interpolated().origin  # (onde ela é desenhada neste quadro)
		tela.append(cs.cam.unproject_position(onde + Vector3.UP * 0.8))
		var v := Vector3(an.vel.x, 0.0, an.vel.z)
		vel += v.length()
		if v.length() > 0.5:
			difs.append((onde - cs.foco_suave()).dot(v.normalized()))
		if so.estado == ModoSonda.Drone.GUARDADO:  # o drone no encaixe, no corpo da sonda desenhada
			drone_loc.append(an.get_global_transform_interpolated().affine_inverse() * so.drone._vis.global_position)
		var k := tela.size()
		if k >= 3:
			pulos.append((tela[k - 1] - 2.0 * tela[k - 2] + tela[k - 3]).length())
	dts.sort()
	pulos.sort()
	var n := dts.size()
	var media := 0.0
	for d in dts:
		media += d
	media /= maxf(1.0, n)
	var acima20 := 0
	var acima33 := 0
	for d in dts:
		if d > 20.0:
			acima20 += 1
		if d > 33.0:
			acima33 += 1
	var dm := 0.0
	for d in difs:
		dm += d
	dm /= maxf(1.0, difs.size())
	var dv := 0.0
	for d in difs:
		dv += (d - dm) * (d - dm)
	dv = sqrt(dv / maxf(1.0, difs.size()))
	var dl := 0.0  # o quanto o drone sai do lugar no corpo, de um quadro ao outro (o pior)
	for i in range(1, drone_loc.size()):
		dl = maxf(dl, drone_loc[i].distance_to(drone_loc[i - 1]))
	var pq := func(a: Array[float], q: float) -> float: return a[clampi(int(q * (a.size() - 1)), 0, a.size() - 1)] if not a.is_empty() else 0.0
	return {"n": n, "fps": 1000.0 / maxf(0.001, media), "dt50": pq.call(dts, 0.5), "dt99": pq.call(dts, 0.99),
		"dtmax": dts[-1] if n > 0 else 0.0, "acima20": acima20, "acima33": acima33, "sem": sem, "dois": dois,
		"pula50": pq.call(pulos, 0.5), "pula95": pq.call(pulos, 0.95), "pulamax": pulos[-1] if not pulos.is_empty() else 0.0,
		"vaivem": dv * 100.0, "vel": vel / maxf(1.0, n), "drone": dl * 100.0}


func _corrida() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/telas"))
	await _hora(0.42)
	_sim.limpar()
	so.bando._espera = 9999.0
	var c := so.corpo
	var an := c.andador
	c.auto = false
	var erros: Array[String] = []
	var de := Vector3(-38.0, 0.0, -25.0)  # (a corda da clareira da base, longe da nave)
	var para := Vector3(38.0, 0.0, -25.0)
	var esb0 := c.esbarroes
	# sem a melhoria
	_por_sonda(de, para)
	await _segundos(1.0)
	Input.action_press("frente")
	Input.action_press("pular")
	await _segundos(2.0)
	var v := Vector2(an.vel.x, an.vel.z).length()
	print("SONDA CORRIDA: sem a melhoria, segurando ✕: %.2f m/s" % v)
	if v > Andador.VEL_FRENTE + 0.2:
		erros.append("correu sem a melhoria")
	Input.action_release("pular")
	Input.action_release("frente")
	# com a melhoria: andar com a frente toda não corre
	so.compradas.append("corrida")
	so._aplicar("corrida")
	_por_sonda(de, para)
	await _segundos(1.0)
	Input.action_press("frente")
	await _segundos(2.0)
	v = Vector2(an.vel.x, an.vel.z).length()
	print("SONDA CORRIDA: com a melhoria, a frente toda sem ✕: %.2f m/s, potência %.2f, carga %.2f" % [v, an.potencia, c.corrida_carga])
	if v > Andador.VEL_FRENTE + 0.2 or an.potencia > 0.05:
		erros.append("correu sem o ✕")
	# segurando ✕: corre e gasta
	Input.action_press("pular")
	await _segundos(1.5)
	v = Vector2(an.vel.x, an.vel.z).length()
	print("SONDA CORRIDA: segurando ✕ 1,5 s: %.2f m/s, potência %.2f, carga %.2f" % [v, an.potencia, c.corrida_carga])
	if v < ModoSonda.CORRIDA - 1.0 or c.corrida_carga > 0.8:
		erros.append("segurar ✕ não correu (ou não gastou)")
	await j.foto("telas/corrida_1_correndo")
	# as juntas acesas, de lado
	if an._juntas_k < 0.9:
		erros.append("as juntas não acenderam correndo (%.2f)" % an._juntas_k)
	var lado := an.global_basis.x
	cam.global_position = an.global_position + lado * 4.2 + an.global_basis.z * -1.5 + Vector3.UP * 1.4
	cam.look_at(an.global_position + Vector3.UP * 0.7, Vector3.UP)
	cam.make_current()
	await j.foto("sonda/corrida_juntas_acesas")
	j.camera.cam.make_current()
	# soltou: volta à passada e recarrega
	Input.action_release("pular")
	var carga_solta := c.corrida_carga
	await _segundos(1.5)
	v = Vector2(an.vel.x, an.vel.z).length()
	print("SONDA CORRIDA: soltou o ✕ 1,5 s: %.2f m/s, potência %.2f, carga %.2f (era %.2f), juntas %.2f" % [v, an.potencia, c.corrida_carga, carga_solta, an._juntas_k])
	if v > Andador.VEL_FRENTE + 0.3 or c.corrida_carga <= carga_solta:
		erros.append("soltar o ✕ não parou a corrida (ou não recarregou)")
	if an._juntas_k > 0.0:
		erros.append("as juntas não apagaram")
	lado = an.global_basis.x
	cam.global_position = an.global_position + lado * 4.2 + an.global_basis.z * -1.5 + Vector3.UP * 1.4
	cam.look_at(an.global_position + Vector3.UP * 0.7, Vector3.UP)
	cam.make_current()
	await j.foto("sonda/corrida_juntas_apagadas")
	j.camera.cam.make_current()
	# segurando até esvaziar (de novo do começo da corda)
	_por_sonda(de, para)
	await _segundos(0.5)
	Input.action_press("pular")
	var t0 := Time.get_ticks_msec()
	while not c.corrida_travada and Time.get_ticks_msec() - t0 < 9000:
		await get_tree().physics_frame
	var durou := (Time.get_ticks_msec() - t0) / 1000.0
	var vazia := Time.get_ticks_msec()  # (a recarga começa aqui, mesmo com o ✕ ainda segurado)
	await _segundos(1.5)
	v = Vector2(an.vel.x, an.vel.z).length()
	print("SONDA CORRIDA: segurando até esvaziar: %.1f s; vazia e ainda segurando ✕: %.2f m/s, travada %s" % [durou, v, c.corrida_travada])
	if not c.corrida_travada or v > Andador.VEL_FRENTE + 0.3:
		erros.append("a carga vazia não travou a corrida")
	await j.foto("telas/corrida_2_vazia")
	Input.action_release("pular")
	Input.action_release("frente")
	# a recarga: trava até encher
	while c.corrida_travada and Time.get_ticks_msec() - vazia < 15000:
		await get_tree().physics_frame
	var encheu := (Time.get_ticks_msec() - vazia) / 1000.0
	print("SONDA CORRIDA: destravou %.1f s depois de esvaziar (carga %.2f)" % [encheu, c.corrida_carga])
	# e corre de novo
	_por_sonda(de, para)
	await _segundos(0.5)
	Input.action_press("frente")
	Input.action_press("pular")
	await _segundos(1.5)
	v = Vector2(an.vel.x, an.vel.z).length()
	print("SONDA CORRIDA: cheia de novo, segurando ✕: %.2f m/s" % v)
	if v < ModoSonda.CORRIDA - 1.0:
		erros.append("não correu de novo depois da recarga")
	Input.action_release("pular")
	Input.action_release("frente")
	if c.corrida_travada or absf(encheu - Pilotagem.CORRIDA_RECARGA) > 1.5:
		erros.append("a recarga não levou o tempo dela")
	print("SONDA CORRIDA: %d esbarrões no caminho" % (c.esbarroes - esb0))
	if erros.is_empty():
		print("SONDA CORRIDA OK")
	else:
		print("SONDA CORRIDA ERRADO: %s" % "; ".join(erros))
	j.fechar(0 if erros.is_empty() else 1)


func _pedidos_oficina() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/telas"))
	await _hora(0.42)
	_sim.limpar()
	so.bando._espera = 9999.0
	_por_sonda(Vector3(48.0, 0.0, 10.0), Vector3.ZERO)
	await _segundos(1.5)
	var c := so.corpo
	c.vida = c.vida_max * 0.6
	so.xp = 2000
	ModoSonda.travas = false  # (sem a ficha: as travas da §270)
	so.abrir_menu()
	await _segundos(0.6)
	var of := so.oficina
	var erros: Array[String] = []
	# o conserto
	so.sel = 0
	so.comprar()
	if not so.menu:
		erros.append("o conserto fechou a tela")
	if not so.quer_conserto:
		erros.append("o conserto não foi pedido")
	await _segundos(0.5)
	await j.foto("telas/pedido_1_conserto")
	# uma peça: a primeira das armas; pedida de novo, nada
	of.mover(Vector2.DOWN)
	var id := of._id(so.sel)
	so.comprar()
	var xp1 := so.xp
	so.comprar()
	if not so.menu:
		erros.append("a peça fechou a tela")
	if not so.pendentes.has(id):
		erros.append("a peça %s não foi pedida" % id)
	if so.xp != xp1 or so.pendentes.count(id) != 1:
		erros.append("a peça foi pedida duas vezes")
	await _segundos(0.8)
	await j.foto("telas/pedido_2_peca")
	# a pintura: a torre na noite (aberta com cinco estudos); pedida, o pedido de novo não abre a grade
	ArquivoTerra.dados["lugares"]["agua"] = Pintura.NOITE_ESTUDOS
	Pintura.conferir(j.hud_jogo)
	for i in 4:
		of.mover(Vector2.DOWN)
	for i in 2:
		of.mover(Vector2.RIGHT)
	if of._id(so.sel) != "pintura_torre":
		erros.append("a fila chegou em %s, não na torre" % of._id(so.sel))
	so.comprar()  # (abre a grade)
	var n := 0
	while String(Pintura.ESQUEMAS[of._tinta][0]) != "noite" and n < Pintura.ESQUEMAS.size():
		of.mover(Vector2.RIGHT)
		n += 1
	so.comprar()  # (pede a noite)
	if not so.menu or of._grade:
		erros.append("a pintura fechou a tela ou deixou a grade aberta")
	if String(so.pintura_pedida.get("torre", "")) != "noite":
		erros.append("a tinta não foi pedida (%s)" % JSON.stringify(so.pintura_pedida))
	so.comprar()
	if of._grade:
		erros.append("com a tinta pedida, o pedido abriu a grade de novo")
	await _segundos(0.8)
	await j.foto("telas/pedido_3_pintura")
	# os drones chegam: "trabalhando"
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 3.0
	while so.manut != ModoSonda.Manut.CONSERTANDO and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	if so.manut != ModoSonda.Manut.CONSERTANDO:
		erros.append("os drones não chegaram com a tela aberta (estado %d)" % so.manut)
	await _segundos(1.0)
	await j.foto("telas/pedido_4_trabalhando")
	# acabam com a tela aberta: a peça instalada, o corpo inteiro, a torre na noite, e o "pintar" de volta
	t0 = Time.get_ticks_msec()
	Engine.time_scale = 4.0
	while so.manut == ModoSonda.Manut.CONSERTANDO and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA PEDIDOS: os drones acabaram em %.1f s de jogo; peça %s, corpo %d de %d, torre %s, conserto pedido %s" % [
		(Time.get_ticks_msec() - t0) / 1000.0 * 4.0, "instalada" if so.compradas.has(id) else "não", int(c.vida), int(c.vida_max),
		Pintura.de("torre"), so.quer_conserto])
	if not so.compradas.has(id) or c.ferida() or Pintura.de("torre") != "noite" or so.quer_conserto or of._esperando(2):
		erros.append("os drones não acabaram tudo")
	await _segundos(0.8)
	await j.foto("telas/pedido_5_pronto")
	ModoSonda.travas = true
	so.fechar_menu()
	await _segundos(0.4)
	print("SONDA PEDIDOS %s %s" % ["OK" if erros.is_empty() else "ERRADO:", "; ".join(erros)])
	j.fechar(0 if erros.is_empty() else 1)


## Com `--marcador` (relatório §266): a sonda chegando na chaminé do ar, na boca de magma, num marco e na nave, na
## vista do jogo com a tela: a marca do farol em cima do modelo (não no alto do vapor) e o botão do estudo.
## Com `--rascunho-ondas` (relatório §322): os fundos da folha das bolinhas do estudo (tools/rascunhos_ondas.py). Um
## lugar de nível 2 perto da base, de perto: antes do estudo e no meio dele (com duas ondas já vindas), cada um com o
## HUD (como está hoje) e sem ele (o fundo da folha); e onde o marcador fica na tela. Termina em `j.fechar`.
func _rascunho_ondas() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/rascunhos_ondas"))
	await _hora(0.42)
	_sim.limpar()
	so.bando._espera = 9999.0
	var base := j.base.modulo.centro()
	var l := {}
	var melhor := INF
	for x: Dictionary in j.planeta.lugares:
		if int(x["id"]) == so.final_id or not so.aberto(x) or so.nivel_de(x) != 2:
			continue
		var d := Vector2(float(x["pos"].x) - base.x, float(x["pos"].z) - base.z).length()
		if d < melhor:
			melhor = d
			l = x
	if l.is_empty():
		print("SONDA RASCUNHO ONDAS: sem lugar de nível 2 aberto")
		j.fechar(1)
		return
	var lp: Vector3 = l["pos"]
	var de_onde := Vector3(lp.x, 0, lp.z).normalized()
	_por_sonda(lp - de_onde * (ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))), lp)
	await _segundos(2.0)
	var media := (ModoSonda.ONDA_A_CADA.x + ModoSonda.ONDA_A_CADA.y) * 0.5
	var previstas := 1 + floori(maxf(0.0, so.tempo_de(l) - ModoSonda.ONDA_PRIMEIRA) / media)
	var c := TelaSonda.na_tela(j.hud_jogo, TelaSonda._topo(so, l))
	print("SONDA RASCUNHO ONDAS: antes: %s, nível %d, %d s de estudo, %d ondas previstas; o marcador em (%d, %d)" % [
		l["nome"], so.nivel_de(l), roundi(so.tempo_de(l)), previstas, roundi(c.x), roundi(c.y)])
	await j.foto("rascunhos_ondas/hoje_antes")
	j.hud_jogo.visible = false
	j.hud.visible = false
	await j.foto("rascunhos_ondas/fundo_antes")
	j.hud_jogo.visible = true
	j.hud.visible = true
	_atirando = true  # (a sonda se defende sozinha enquanto as ondas vêm)
	so._comecar_estudo(so.lugar_perto())
	var t0 := Time.get_ticks_msec()
	while so.ondas < 2 and Time.get_ticks_msec() - t0 < 70000:
		await _segundos(0.5)
	await _segundos(3.0)
	_atirando = false
	j.camera.yaw = atan2(-(lp - so.corpo.andador.global_position).x, -(lp - so.corpo.andador.global_position).z)
	j.camera.pitch = -0.2
	await _segundos(0.6)
	c = TelaSonda.na_tela(j.hud_jogo, TelaSonda._topo(so, l))
	print("SONDA RASCUNHO ONDAS: no meio: %d%% do estudo, %d de %d ondas; o marcador em (%d, %d)" % [
		roundi(100.0 * so.progresso / so.total), so.ondas, previstas, roundi(c.x), roundi(c.y)])
	await j.foto("rascunhos_ondas/hoje_durante")
	j.hud_jogo.visible = false
	j.hud.visible = false
	await j.foto("rascunhos_ondas/fundo_durante")
	print("SONDA RASCUNHO ONDAS OK")
	j.fechar(0)


func _marcador() -> void:
	await _hora(0.3)
	var m := j.base.modulo.centro()
	var feitos := {}
	for l: Dictionary in j.planeta.lugares:
		var tipo := String(l["tipo"])
		var med: Dictionary = l.get("medidas", {})
		var qual := tipo if tipo in ["ar", "energia", "nave"] else ("marco" if float(med.get("marco", 0.0)) > 0.0 else "")
		if qual == "" or feitos.has(qual):
			continue
		feitos[qual] = true
		var lp: Vector3 = l["pos"]
		var rl := float(so._raio_de.get(int(l["id"]), 2.0))
		var de_base := Vector3(m.x - lp.x, 0, m.z - lp.z).normalized()
		var mk := (l["visual"] as Node3D).get_node_or_null("Farol/Marca") as Node3D
		print("SONDA MARCADOR: %s (%s): a marca a %.1f m do chão" % [l["nome"], tipo, mk.global_position.y - lp.y if mk else -1.0])
		_por_sonda(lp + de_base * (rl + 4.0), lp)
		await _segundos(2.4)
		await _tela("marcador_" + qual)
		# a câmera virada para o lado: o lugar fora da tela, e o botão do estudo fica
		if qual == "ar":
			j.camera.yaw += 1.6
			await _tela("marcador_ar_de_lado")
	print("SONDA MARCADOR OK (%d fotos)" % _n)
	j.fechar(0)


func _triangulos(no: Node) -> int:
	var n := 0
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:  # (as peças da sonda morta, fundidas na Junta: relatório §220)
			continue
		if mi.layers == 0:  # (o corpo sólido dos marcos em alta, que não se desenha: relatório §238)
			continue
		for k in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(k)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			n += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


func _vista_lugar(nome: String, de: Vector3, alvo: Vector3) -> void:
	de.y = maxf(de.y, TerrenoTeste.altura(de.x, de.z) + 1.2)
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 6:
		await get_tree().process_frame
	_n += 1
	await j.foto("lugares/%02d_%s" % [_n, nome])


func _tela_lugar(nome: String) -> void:
	j.camera.cam.make_current()
	await _segundos(0.6)
	_n += 1
	await j.foto("lugares/%02d_%s" % [_n, nome])



# ---------------------------------------------------------------- a história (relatório §279)

## A história da Arca (`Historia`, docs/HISTORIA.md), com o arquivo dos bots zerado e as esperas curtas: passa pelos
## quatro capítulos e confere cada gatilho (as falas da calma, a noite, o primeiro estudo, as caixas-pretas que dizem
## quem as sondas eram, o pedido do último estudo), a queda que vira destroço e a sonda lendo a própria queda, e as
## linhas da tela do fim. Fotos em tools/capturas/sonda/*_historia_*.
func _historia() -> void:
	var h := j.historia
	var c := so.corpo
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	h.rapido = true
	var certo := true
	print("SONDA HISTORIA: capítulo %d, sonda %d; a descida: \"%s\"" % [h.capitulo, Historia.numero(),
		Historia.linha_descida(true)])
	# 0) a calma, a noite e o primeiro estudo
	h.capitulo = 0
	certo = await _ate_ver(["v0a", "v0b"], 40.0) and certo
	await _tela("historia_vigia")
	h._virou(true)
	h.estudo()
	certo = await _ate_ver(["v0n", "recebido"], 20.0) and certo
	# 1) a segunda caixa-preta: a assinatura, e a vigia diz que eram ela; o nome
	h.capitulo = 1
	h.caixas = 0
	await _ler_caixa_bot(0)
	await _ler_caixa_bot(1)
	h.estudo()  # (o enxame, relatório §311: a sonda vê o mesmo enxame do primeiro planeta)
	certo = await _ate_ver(["c_4", "c_8", "assinatura", "eram_voce", "mesmas"], 30.0) and certo
	await _tela("historia_eram_voce")
	certo = await _ate_ver(["v1a", "v1b", "nome"], 40.0) and certo
	var eram := Historia._formatar(String(_fala("eram_voce")["t"]), Historia.numero())
	if Historia.numero() == 9 and not eram.ends_with("a nona."):
		print("SONDA HISTORIA: ERRADO: \"%s\"" % eram)
		certo = false
	# 2) o hangar, e a sonda que lembra
	h.capitulo = 2
	h.caixas = 0
	await _ler_caixa_bot(2)
	await _ler_caixa_bot(1)
	await _ler_caixa_bot(0)
	certo = await _ate_ver(["c2_mao", "mao_eu", "c_1", "v2a", "v2b", "v2c", "guarda"], 60.0) and certo
	# 3) a sonda 5 ainda ligada, e a vigia antes do último estudo
	h.capitulo = 3
	h.caixas = 0
	await _ler_caixa_bot(3)
	h.estudo()  # (os sinais dos marcos: o enxame é a guarda de quem os fez, e a vigia reconhece)
	certo = await _ate_ver(["c3_ainda", "postos", "guardas"], 25.0) and certo
	h.pediu_final()
	certo = await _ate_ver(["v3f", "v3a", "v3b"], 50.0) and certo
	await _tela("historia_dalva")
	# 4) a queda: vai para o arquivo, vira destroço numa partida seguinte, e a sonda lê a própria queda
	h._anotar_queda()
	var q := Historia.queda_no(TerrenoTeste.mundo().bioma, Historia.numero() + 1)
	print("SONDA HISTORIA: a queda no arquivo: %s" % q)
	if q.is_empty() or not Historia.linha_queda(q).begins_with("Caí "):
		print("SONDA HISTORIA: ERRADO: a queda não foi para o arquivo")
		certo = false
	else:
		so.destrocos.lista[0]["minha_queda"] = q
		await _ler_caixa_bot(0)
		await _segundos(0.3)
		await _tela("historia_queda")
		var t0 := Time.get_ticks_msec()
		while int(Historia._dados().get("eu_cai", 0)) < 1 and Time.get_ticks_msec() - t0 < 15000:
			await get_tree().process_frame
		if int(Historia._dados().get("eu_cai", 0)) < 1 or not bool(q.get("lida", false)):
			print("SONDA HISTORIA: ERRADO: a sonda não leu a própria queda")
			certo = false
	print("SONDA HISTORIA: a cópia, na partida seguinte: \"%s\"" % Historia._formatar(Historia.COPIA[0], Historia.numero() + 1))
	print("SONDA HISTORIA: custo %.3f ms no último quadro" % (h.tempo_us / 1000.0))
	# 5) a tela do fim do primeiro planeta
	h.capitulo = 0
	j.partida.vencer("A transmissão final chegou à Terra.")
	await _segundos(1.5)
	await _tela("historia_fim")
	if h.linhas_fim().size() != 2:
		print("SONDA HISTORIA: ERRADO: a tela do fim tem %d linhas da história" % h.linhas_fim().size())
		certo = false
	# 6) ficar no planeta estudado (relatório §282): o capítulo não anda, e a vigia fala de quem ficou
	j.ficar_no_planeta()
	var cap := Historia.capitulo_de(ArquivoTerra.partida_atual())
	print("SONDA HISTORIA: ficou; o capítulo deste planeta pelo arquivo: %d (o da partida: %d)" % [cap, h.capitulo])
	if cap != 0:
		print("SONDA HISTORIA: ERRADO: ficando, o capítulo andou")
		certo = false
	certo = await _ate_ver(["ficar_1", "ficar_2"], 30.0) and certo
	await _tela("historia_ficou")
	# 7) partir, pela pausa: a vigia se despede na tela do fim
	j.partir()
	await _segundos(1.0)
	var lf := h.linhas_fim()
	print("SONDA HISTORIA: partiu: %s" % [lf.map(func(l: Array) -> String: return "%s: %s" % [l[0], l[1]])])
	if lf.size() != 1 or not Historia.PARTIR.has(String(lf[0][1])):
		print("SONDA HISTORIA: ERRADO: a tela do fim depois de ficar")
		certo = false
	print("SONDA HISTORIA " + ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## Os pensamentos da sonda (relatório §283): andar e parar dá um pensamento; ficar parada muito mais tempo (o jogo
## largado ligado) não dá outro; andar e parar girando a câmera dá um de quem olha; com muitas paradas no arquivo, o
## tom vivo. Fotos em *_pensamento_*.
func _contemplar() -> void:
	var h := j.historia
	var pe := h.pensamentos
	var c := so.corpo
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	pe.rapido = true
	h.rapido = true
	var certo := true
	await _segundos(3.0)
	# 1) andar e parar
	var n0 := pe.pensados
	await _andar_parar(2.5)
	certo = await _ate_pensar(n0 + 1, 12.0) and certo
	print("SONDA CONTEMPLAR: 1ª parada: %s (%s)" % [pe.ultimo.get("id", "-"), pe.ultimo.get("modo_parada", "-")])
	if String(pe.ultimo.get("modo_parada", "")) != "ouvir":
		certo = false
	await _tela("pensamento_1_ouvir")
	# 2) largado: muito tempo parada, nenhum outro
	await _segundos(14.0)
	print("SONDA CONTEMPLAR: largado 14 s: %d pensamentos (devia ficar 1)" % pe.pensados)
	if pe.pensados != n0 + 1:
		certo = false
	# 3) andar, parar e girar a câmera: quem olha
	await _andar_parar(2.5)
	var t0 := Time.get_ticks_msec()
	while not so.parada and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	for i in 60:
		j.camera.yaw += 0.02
		await get_tree().process_frame
	certo = await _ate_pensar(n0 + 2, 12.0) and certo
	print("SONDA CONTEMPLAR: 2ª parada, girando: %s (%s)" % [pe.ultimo.get("id", "-"), pe.ultimo.get("modo_parada", "-")])
	if String(pe.ultimo.get("modo_parada", "")) != "ver":
		certo = false
	await _tela("pensamento_2_ver")
	# 4) muitas paradas no arquivo: o tom vivo
	Historia._dados()["contemplou"] = 25
	await _andar_parar(2.5)
	certo = await _ate_pensar(n0 + 3, 12.0) and certo
	print("SONDA CONTEMPLAR: com 25 paradas: %s, tom %d" % [pe.ultimo.get("id", "-"), int(pe.ultimo.get("tom", -1))])
	if int(pe.ultimo.get("tom", -1)) != 4:
		certo = false
	await _tela("pensamento_3_viva")
	# 5) andando sem parar: nada
	var n1 := pe.pensados
	c.auto_comando = Vector2(0, 1)
	await _segundos(8.0)
	c.auto_comando = Vector2.ZERO
	print("SONDA CONTEMPLAR: andando 8 s: %d novos (devia 0)" % (pe.pensados - n1))
	if pe.pensados != n1:
		certo = false
	# o arquivo: os pensamentos na conversa
	var arq := TelaArquivo.abrir(j, false)
	arq.trocar_aba(3)
	arq.escolher("pensamentos")
	await _segundos(0.4)
	await _tela("pensamento_4_arquivo")
	arq.fechar()
	print("SONDA CONTEMPLAR " + ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


func _andar_parar(s: float) -> void:
	so.corpo.auto_comando = Vector2(0, 1)
	await _segundos(s)
	so.corpo.auto_comando = Vector2.ZERO


func _ate_pensar(n: int, limite: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while j.historia.pensamentos.pensados < n and Time.get_ticks_msec() - t0 < limite * 1000.0:
		await get_tree().process_frame
	if j.historia.pensamentos.pensados < n:
		print("SONDA CONTEMPLAR: ERRADO: nenhum pensamento em %.0f s (parada %s, calma %s)" % [limite, so.parada, so.calma()])
		return false
	await _segundos(0.6)
	return true


## O relatório final e o depois do fim (relatório §282): três planetas vencidos antes deste no arquivo dos bots, o
## último estudo, a página do relatório (o destino aqui, poupar as sondas), a resposta, ficar, a rede (o chamado, o
## resgate simulado, a voz), a pausa com a fileira da rede e a conversa no arquivo. Fotos em *_final_* e *_rede_*.
func _historia_final() -> void:
	var h := j.historia
	var c := so.corpo
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	h.rapido = true
	var certo := true
	var ps := ArquivoTerra.planetas()
	for par: Array in [["Poeira", "deserto", ["agua", "ar", "solo", "energia", "abrigo", "perigo"]],
			["Vidro", "gelo", ["agua", "solo", "energia", "abrigo", "perigo"]],
			["Musgo", "floresta", ["ar", "solo", "energia", "perigo"]]]:
		ps.append({"nome": par[0], "bioma": par[1], "estudos": 8, "xp": 2000, "venceu": true, "acabou": true, "ficha": par[2],
			"perguntas": 6})
	for id in ["prologo", "v0a", "recebido", "v0b", "f0a", "f0b", "c_4", "v1a", "assinatura", "eram_voce", "nome", "c2_mao",
			"mao_eu", "v2a", "c3_ainda", "v3b", "v3f"]:
		Historia.marcar(id)
	h.capitulo = Historia.capitulo_de(ArquivoTerra.partida_atual())
	print("SONDA HISTORIA FINAL: capítulo %d; pendente %s" % [h.capitulo, h.final_pendente()])
	if not h.final_pendente():
		certo = false
	j.partida.vencer("A transmissão final chegou à Terra.")
	await _segundos(1.6)
	var rf := h.relatorio
	if rf == null:
		print("SONDA HISTORIA FINAL: ERRADO: a página do relatório final não abriu")
		j.fechar(1)
		return
	await _tela("historia_final_pagina")
	rf.destino = 0
	rf.poupar = true
	rf.sel = rf._n() + 1
	await _segundos(0.4)
	await _tela("historia_final_escolha")
	rf._transmitir()
	await _segundos(2.2)
	await _tela("historia_final_resposta")
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(rf) and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	await _segundos(1.0)
	await _tela("historia_final_fim")
	var e := Historia.escolha()
	print("SONDA HISTORIA FINAL: a escolha: %s; a tela do fim: %s" % [e, h.linhas_fim().map(func(l: Array) -> String: return String(l[0]))])
	if String(e.get("protocolo", "")) != "poupar" or h.linhas_fim().size() != 3:
		print("SONDA HISTORIA FINAL: ERRADO: a escolha ou a resposta")
		certo = false
	# o depois: ficar, e as sondas ligadas deste planeta chamam
	j.ficar_no_planeta()
	print("SONDA HISTORIA FINAL: ligadas aqui: %d (quer %d)" % [h.vivas.size(), Historia.ligadas(TerrenoTeste.mundo().nome)])
	if h.vivas.is_empty():
		print("SONDA HISTORIA FINAL: ERRADO: nenhuma sonda ligada no planeta")
		j.fechar(1)
		return
	t0 = Time.get_ticks_msec()
	while not h._chamou and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	certo = await _ate_ver(["depois_0"], 20.0) and certo
	var viva: Dictionary = h.vivas[0]
	await _tela_olhando("historia_rede_chamado", viva["pos"])
	# o resgate (simulado: o estudo no destroço acabou)
	so.lugar = viva
	so._concluir()
	await _segundos(1.0)
	var n := int(viva["sonda"])
	var k := int(viva["destroco"])
	print("SONDA HISTORIA FINAL: resgate da sonda %d: na rede %s, o destroço ainda pisca de ligada %s" % [n, Historia.na_rede(n),
		bool(so.destrocos.lista[k].get("viva", false))])
	if not Historia.na_rede(n) or bool(so.destrocos.lista[k].get("viva", false)):
		certo = false
	await _tela("historia_rede_resgate")
	certo = await _ate_ver(["rede_%d_0" % n], 30.0) and certo
	await _tela("historia_rede_voz")
	# a pausa, com a fileira da rede
	j.pausa.abrir()
	await _segundos(0.5)
	await _tela("historia_rede_pausa")
	j.pausa.fechar()
	await _segundos(0.3)
	# a conversa no arquivo: um capítulo e a rede
	var arq := TelaArquivo.abrir(j, false)
	arq.trocar_aba(3)
	arq.escolher(1)
	await _segundos(0.4)
	await _tela("historia_arquivo_capitulo")
	arq.escolher("depois")
	await _segundos(0.4)
	await _tela("historia_arquivo_rede")
	arq.fechar()
	print("SONDA HISTORIA FINAL " + ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## Espera as falas `ids` saírem (até `limite` s); diz as que faltaram.
func _ate_ver(ids: Array, limite: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < limite * 1000.0:
		if ids.all(func(i: String) -> bool: return Historia.vista(i)):
			return true
		await get_tree().process_frame
	var faltam := ids.filter(func(i: String) -> bool: return not Historia.vista(i))
	print("SONDA HISTORIA: ERRADO: não saíram %s em %d s" % [faltam, int(limite)])
	return false


## Lê a caixa-preta do destroço `k` como o drone leria (o aviso, a linha e o que vem depois).
func _ler_caixa_bot(k: int) -> void:
	so.destrocos.lista[k]["lido"] = false
	so._leu_caixa(k)
	await _segundos(0.4)


func _fala(id: String) -> Dictionary:
	for f: Dictionary in Historia.FALAS:
		if String(f["id"]) == id:
			return f
	return {}

# ---------------------------------------------------------------- a fauna (relatório §310)

## `--fauna`: os bandos das espécies do bioma (`Fauna`). Para cada espécie comum, o bando mais perto da base: a sonda
## anda até ele e ele tem de fugir (algum bicho muda de estado); uma onda de mentira (`Fauna.onda`) nasce do outro
## lado de um bando e ele foge; o gigante existe e se mexe; um ninho de mentira cai e chega um bando; ninguém de chão
## fica dentro de algo sólido. Mede o custo por quadro. As fotos de cada espécie são do `--fauna-especie`.
func _fauna() -> void:
	var fa := j.fauna
	var c := so.corpo
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	var certo := true
	await _hora(0.3)
	var nomes: Array[String] = []
	for e in fa.especies:
		nomes.append("%s %d bandos/%d bichos" % [e.id, fa.quantos(e), fa.contar(e)])
	print("SONDA FAUNA: %s: %s" % [TerrenoTeste.mundo().bioma, ", ".join(nomes)])
	if fa.especies.size() < 4:
		print("SONDA FAUNA: ERRADO: o bioma devia ter quatro espécies")
		certo = false
	var custo := 0
	var quadros := 0
	for e in fa.especies:
		var bds := fa.bandos.filter(func(b: Fauna.Bando) -> bool: return b.especie == e)
		if bds.is_empty():
			print("SONDA FAUNA: ERRADO: %s sem bando" % e.id)
			certo = false
			continue
		bds.sort_custom(func(a: Fauna.Bando, b: Fauna.Bando) -> bool:
			return Fauna._xz(a.casa).length() < Fauna._xz(b.casa).length())
		var bd: Fauna.Bando = bds[0]
		var cc := fa.centro(bd)
		var u := Fauna._xz(cc).normalized()
		if e.gigante:
			_por_sonda(cc + u * 70.0, cc)
			await _segundos(1.0)
			var p0 := cc
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 8000:
				await get_tree().process_frame
				custo += fa.tempo_us
				quadros += 1
			var andou := Fauna._xz(fa.centro(bd) - p0).length()
			print("SONDA FAUNA: o gigante %s a %d m da base andou %.1f m em 8 s" % [e.id, roundi(Fauna._xz(cc).length()), andou])
			continue
		# chega de um lado; se a mata travar a sonda no caminho, tenta de outro (§318)
		var sustos0 := fa.sustos
		for lado in 4:
			var ul := u.rotated(Vector3.UP, lado * PI * 0.5)
			_por_sonda(cc + ul * (e.espanta + 22.0), cc)
			await _segundos(1.5)
			sustos0 = fa.sustos
			c.auto_comando = Vector2(0.0, 1.0)
			var t1 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t1 < 9000 and fa.sustos == sustos0:
				await get_tree().process_frame
				custo += fa.tempo_us
				quadros += 1
			c.auto_comando = Vector2.ZERO
			if fa.sustos > sustos0 or e.espanta <= 0.0:
				break
			print("SONDA FAUNA: %s: a sonda travou no caminho; tenta de outro lado" % e.id)
			await _segundos(bd.especie.sossego + 1.0)
		await _segundos(1.0)
		var reagiram := 0
		for b in bd.bichos:
			reagiram += 1 if b.estado >= EspecieFauna.FOGE else 0
		var fugiu := fa.sustos > sustos0
		print("SONDA FAUNA: %s: a sonda chegou, fugiu %s, %d de %d reagiram" % [e.id, fugiu, reagiram, bd.bichos.size()])
		if e.espanta > 0.0 and (not fugiu or reagiram == 0):
			print("SONDA FAUNA: ERRADO: o bando de %s devia fugir da sonda" % e.id)
			certo = false
	# uma onda nasce do outro lado de um bando comum: ele foge
	var comuns := fa.bandos.filter(func(b: Fauna.Bando) -> bool: return b.especie.foge_da_onda)
	if not comuns.is_empty():
		var bd2: Fauna.Bando = comuns[comuns.size() / 2]
		await _segundos(bd2.especie.sossego + 2.0)
		var casa2 := fa.centro(bd2)
		var u2 := Fauna._xz(casa2).normalized()
		var de := casa2 + u2 * 40.0
		var estudo := de - u2 * 85.0
		_por_sonda(estudo, de)
		await _segundos(1.0)
		var sustos1 := fa.sustos
		fa.onda(de, estudo)
		await _segundos(maxf(0.0, bd2.susto_em) + 1.5)
		print("SONDA FAUNA: uma onda nasce a %.0f m de um bando de %s: fugiu %s" % [Fauna._xz(casa2 - de).length(),
			bd2.especie.id, fa.sustos > sustos1])
		if fa.sustos == sustos1:
			print("SONDA FAUNA: ERRADO: o bando devia fugir da onda")
			certo = false
	# um ninho cai: um bando chega perto dele
	var n0 := fa.bandos.size()
	for n in j.ninhos.lista:
		if not n["morto"]:
			fa._chegar_ao_ninho(int(n["k"]))
			print("SONDA FAUNA: o ninho %d caiu: chegou um bando? %s" % [int(n["k"]), fa.bandos.size() > n0])
			break
	var presos: int = fa.presos()
	print("SONDA FAUNA: %d de %d bichos de chão dentro de algo sólido; %d caminhos recusados; custo %.3f ms por quadro" % [
		presos, fa.contar(), fa.desvios, custo / 1000.0 / maxf(1.0, quadros)])
	if presos > 0:
		print("SONDA FAUNA: ERRADO: um bicho dentro de um sólido")
		certo = false
	print("SONDA FAUNA " + ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## `--fauna-especie --especie=<id>` (relatório §310): as fotos de uma espécie, em tools/capturas/fauna/<id>_*.png.
## Comum: o bando calmo de longe e um bicho de perto (a câmera pelo tamanho dele), a sonda chegando e o susto, o
## bando depois do susto e de noite. Gigante: de longe e de perto, e quanto ele anda em 10 s. Imprime o estado de cada
## bicho e o custo por quadro.
func _fauna_especie() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/fauna"))
	var id := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--especie="):
			id = a.trim_prefix("--especie=")
	var fa := j.fauna
	var e := fa.especie(id)
	if e == null:
		print("SONDA FAUNA ESPECIE: ERRADO: %s não está neste planeta (%s)" % [id, TerrenoTeste.mundo().bioma])
		j.fechar(1)
		return
	j.hud_jogo.visible = false
	j.hud.visible = false
	var c := so.corpo
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	await _hora(0.3)
	var bds := fa.bandos.filter(func(b: Fauna.Bando) -> bool: return b.especie == e)
	if bds.is_empty():
		print("SONDA FAUNA ESPECIE: ERRADO: %s sem bando" % id)
		j.fechar(1)
		return
	bds.sort_custom(func(a: Fauna.Bando, b: Fauna.Bando) -> bool:
		return Fauna._xz(a.casa).length() < Fauna._xz(b.casa).length())
	var bd: Fauna.Bando = bds[0]
	var cc := fa.centro(bd)
	var u := Fauna._xz(cc).normalized()
	var lado := Vector3(-u.z, 0.0, u.x)
	_por_sonda(cc + u * (90.0 if e.gigante else e.espanta + 25.0), cc)
	await _segundos(2.5)
	var b0: EspecieFauna.Bicho = bd.bichos[0]
	var tam := _tamanho_no(b0.no)
	var meio := _meio_no(b0.no)
	var custo := 0
	var quadros := 0
	print("SONDA FAUNA ESPECIE: %s (%s): %d bandos, %d bichos; o bicho mede %.2f × %.2f × %.2f m; %d triângulos" % [
		id, TerrenoTeste.mundo().bioma, fa.quantos(e), fa.contar(e), tam.x, tam.y, tam.z, _triangulos_no(b0.no)])
	var dist := maxf(tam.x, maxf(tam.y, tam.z))
	await _foto_fauna(id + "_perto", meio + (lado * 1.6 + u * 1.2 + Vector3.UP * 0.7).normalized() * dist * 2.6, meio)
	var m_bando := _meio_bando(bd)
	await _foto_fauna(id + "_bando", m_bando + (lado * 1.4 + u + Vector3.UP * 0.6).normalized() * (dist * 4.0 + e.espalha * 2.2), m_bando)
	if e.gigante:
		var p0 := fa.centro(bd)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 10000:
			await get_tree().process_frame
			custo += fa.tempo_us
			quadros += 1
		meio = _meio_no(b0.no)
		await _foto_fauna(id + "_longe", meio + (lado + u * 0.5).normalized() * dist * 5.0 + Vector3.UP * dist * 0.8, meio)
		print("SONDA FAUNA ESPECIE: %s andou %.1f m em 10 s; estado %d; custo %.3f ms por quadro" % [id,
			Fauna._xz(fa.centro(bd) - p0).length(), b0.estado, custo / 1000.0 / maxf(1.0, quadros)])
	else:
		# a sonda chega: o susto (se a mata travar a sonda no caminho, chega de outro lado; §318)
		var sustos0 := fa.sustos
		for k in 4:
			if k > 0:
				print("SONDA FAUNA ESPECIE: %s: a sonda travou no caminho; tenta de outro lado" % id)
				_por_sonda(cc + u.rotated(Vector3.UP, k * PI * 0.5) * (e.espanta + 25.0), cc)
				await _segundos(e.sossego + 1.5)
			sustos0 = fa.sustos
			c.auto_comando = Vector2(0.0, 1.0)
			var t1 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t1 < 10000 and fa.sustos == sustos0:
				await get_tree().process_frame
				custo += fa.tempo_us
				quadros += 1
			c.auto_comando = Vector2.ZERO
			if fa.sustos > sustos0 or e.espanta <= 0.0:
				break
		await _segundos(0.5)
		m_bando = _meio_bando(bd)
		await _foto_fauna(id + "_susto", m_bando + (lado * 1.4 + u + Vector3.UP * 0.7).normalized() * (dist * 4.0 + e.espalha * 2.5), m_bando)
		var estados := {}
		for b in bd.bichos:
			estados[b.estado] = int(estados.get(b.estado, 0)) + 1
		print("SONDA FAUNA ESPECIE: %s: o susto veio? %s; os estados depois dele %s" % [id, fa.sustos > sustos0, estados])
		var t2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t2 < 4000:
			await get_tree().process_frame
			custo += fa.tempo_us
			quadros += 1
		m_bando = _meio_bando(bd)
		await _foto_fauna(id + "_depois", m_bando + (lado * 1.4 + u + Vector3.UP * 0.7).normalized() * (dist * 4.0 + e.espalha * 2.5), m_bando)
		# de noite, longe da sonda
		_por_sonda(cc + u * 60.0, cc)
		await _segundos(1.0)
		await _hora(0.82)
		await _segundos(e.sossego + 3.0)
		meio = _meio_no(b0.no)
		await _foto_fauna(id + "_noite", meio + (lado * 1.6 + u * 1.2 + Vector3.UP * 0.7).normalized() * dist * 3.2, meio)
		print("SONDA FAUNA ESPECIE: %s: custo %.3f ms por quadro; presos %d" % [id, custo / 1000.0 / maxf(1.0, quadros), fa.presos()])
	print("SONDA FAUNA ESPECIE OK")
	j.fechar(0)


func _foto_fauna(nome: String, de: Vector3, alvo: Vector3) -> void:
	de.y = maxf(de.y, TerrenoTeste.altura(de.x, de.z) + 0.4)
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.fov = 40.0
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	await j.foto("fauna/%s" % nome)
	j.camera.cam.make_current()


## A caixa das malhas de `no` no mundo: o tamanho e o meio.
func _caixa_no(no: Node3D) -> AABB:
	var caixa := AABB()
	var primeira := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var c := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		caixa = c if primeira else caixa.merge(c)
		primeira = false
	return caixa


func _tamanho_no(no: Node3D) -> Vector3:
	return _caixa_no(no).size


func _meio_no(no: Node3D) -> Vector3:
	return _caixa_no(no).get_center()


func _meio_bando(bd: Fauna.Bando) -> Vector3:
	var m := Vector3.ZERO
	for b in bd.bichos:
		m += _meio_no(b.no)
	return m / maxf(1.0, bd.bichos.size())


func _triangulos_no(no: Node3D) -> int:
	var n := 0
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var me := (mi as MeshInstance3D).mesh
		for k in me.get_surface_count():
			var arr := me.surface_get_arrays(k)
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			n += (idx.size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n


## `--morro` (relatório §272, §316.2): a sonda nos morros. Procura no planeta (melhor no gelo, `--bioma=gelo`) encostas
## firmes de 0°, 20°, 33°, 45°, 58° e 70° e, em cada uma, põe a sonda virada para cima (e, nas de 33° e 45°, de lado) e
## anda 3 s. Mede a rampa, o casco deitado, a velocidade no mapa e pelo chão (a do plano até 50°, depois caindo até
## 30 % a 80°), quantas patas ficam no ar juntas (sempre o tripé) e o quanto um pé cravado fica
## longe de onde a pata alcança (a IK que não chega) e o tempo da física; fotografa de lado. Fotos em
## tools/capturas/sonda/morro_*. Com `--morro-antigo`, o andar de antes da §272 (para comparar); com
## `--morro-detalhe`, os pés quadro a quadro (^ no ar, : cravado; < dobrada além do que dá, > esticada).
func _morro() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	Andador.morro_antigo = "--morro-antigo" in OS.get_cmdline_user_args()
	var certo := true
	# [os graus, de lado?, o comando de frente] (o 0,45, devagar: manobrando de lado; o -1, de ré, de frente para o
	# alto: descendo de costas, relatório §306)
	for caso in [[0.0, false, 1.0], [20.0, false, 1.0], [33.0, false, 1.0], [45.0, false, 1.0], [58.0, false, 1.0],
			[70.0, false, 1.0], [33.0, true, 1.0], [45.0, true, 1.0], [45.0, true, 0.45], [20.0, false, -1.0],
			[33.0, false, -1.0], [45.0, false, -1.0]]:
		var graus: float = caso[0]
		var de_lado: bool = caso[1]
		var devagar: bool = caso[2] > 0.0 and caso[2] < 1.0
		var de_re: bool = caso[2] < 0.0
		if _arg("--graus=", "") != "" and not str(int(graus)) in _arg("--graus=", "").split(","):
			continue
		var lugar := _encosta_firme(graus)
		if lugar.is_empty():
			print("SONDA MORRO: sem encosta de %d° neste planeta" % int(graus))
			continue
		var p: Vector3 = lugar["p"]
		var sobe: Vector3 = lugar["sobe"]  # para cima do morro, na horizontal
		var rumo := sobe if not de_lado else Vector3(-sobe.z, 0.0, sobe.x)
		_por_sonda(p, p + rumo * 10.0)
		_sim.limpar()
		await _segundos(1.2)
		var x0 := an.global_position
		var falhou0 := an.alcance_falhou
		c.auto_comando = Vector2(0.0, caso[2])
		var ar_max := 0
		var chao_v := 0.0  # a velocidade pelo chão (a do mapa sobre o cosseno da subida), média depois de 1,5 s
		var chao_n := 0
		var socorros0 := an.socorros
		var giro0 := an.socorros_giro
		var fisica := 0.0
		var erro_max := 0.0
		var rampa_med := 0.0
		var rampa_max := 0.0
		var quadros := 0
		var passada := 0.0  # a média de `_tempo_passo` andando (relatório §306)
		var fundo_max := -INF  # o quanto o meio do casco entrou no chão (relatório §312: num barranco de 62°, 2,8 m)
		var t0 := Time.get_ticks_msec()
		var foto_feita := false
		while Time.get_ticks_msec() - t0 < 3000:
			await get_tree().physics_frame
			var ar := 0
			for pa in an.patas:
				if pa.t >= 0.0:
					ar += 1
				else:
					erro_max = maxf(erro_max, pa.pe.global_position.distance_to(pa.pe_mundo))
			ar_max = maxi(ar_max, ar)
			if Time.get_ticks_msec() - t0 > 1500:  # (já embalada)
				chao_v += Vector2(an.vel.x, an.vel.z).length() / maxf(0.05, an._cos_subida())
				chao_n += 1
			fisica += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			rampa_med += an.rampa
			rampa_max = maxf(rampa_max, an.rampa)
			passada += an._tempo_passo()
			var cg := an.casco.global_position
			# (o chão desenhado e a colisão são a malha de 1 m: numa beira de 80° o relevo exato tem quinas que a malha
			# não tem, e o casco 1 m acima da malha aparecia 13 cm "dentro" do relevo, relatório §316.2)
			fundo_max = maxf(fundo_max, TerrenoTeste.altura_rapida(cg.x, cg.z) - cg.y)
			quadros += 1
			if "--morro-detalhe" in OS.get_cmdline_user_args() and quadros % 15 == 0:
				var txt := ""
				for pa in an.patas:
					var rr: Vector3 = an.casco.global_transform.affine_inverse() * pa.pe_mundo - pa.h
					var du := Vector2(rr.x, rr.z).length() - Vector2(pa.j.x, pa.j.z).length()
					var dist := Vector2(du, rr.y - pa.j.y).length()
					var tipo := "<" if dist < absf(pa.l1 - pa.l2) else (">" if dist > pa.l1 + pa.l2 else "")
					var giro_q := rad_to_deg(wrapf(atan2(rr.x, rr.z) - atan2(pa.d0.x, pa.d0.z), -PI, PI))
					txt += "%s%s%.2f%s(%+.0f°) " % [pa.nome, "^" if pa.t >= 0.0 else ":", pa.pe.global_position.distance_to(pa.pe_mundo), tipo, giro_q]
				print("  t=%.1f rampa %.0f deitado %.2f v %.2f casco %.2f | %s" % [(Time.get_ticks_msec() - t0) / 1000.0,
					an.rampa, an.deita, Vector2(an.vel.x, an.vel.z).length(), an.casco.position.y, txt])
				if "--morro-descanso" in OS.get_cmdline_user_args():
					var inv: Transform3D = an.casco.global_transform.affine_inverse()
					var d := ""
					for pa in an.patas:
						var de_casa: Vector3 = inv * an._apoio(pa) - pa.h
						var alvo_q: Vector3 = inv * an._alvo(pa) - pa.h
						var agora: Vector3 = inv * pa.pe_mundo - pa.h
						d += "%s casa(%.2f,%.2f,%.2f) alvo(%.2f,%.2f,%.2f) pé(%.2f,%.2f,%.2f)  " % [pa.nome, de_casa.x, de_casa.y, de_casa.z,
							alvo_q.x, alvo_q.y, alvo_q.z, agora.x, agora.y, agora.z]
					print("     " + d)
			if not foto_feita and Time.get_ticks_msec() - t0 > 1800:
				foto_feita = true
				var fr := -an.global_basis.z.normalized()
				var lado := an.global_basis.x.normalized()
				var meio := an.casco.global_position
				cam.global_position = _acima_do_chao(meio + (lado * 8.5 - fr * 3.5 if not de_lado else -fr * 10.0) + Vector3.UP * 2.0, 2.0)
				cam.look_at(meio, Vector3.UP)
				cam.make_current()
				_n += 1
				await j.foto("sonda/morro_%02d_%d%s" % [_n, int(graus), "_de_lado" if de_lado else ""])
				if graus == 45.0 and not de_lado:  # de perto, um pé da frente cravado
					var pe: Vector3 = an.patas[0].pe_mundo
					cam.global_position = _acima_do_chao(pe - lado * 4.2 - fr * 2.2 + Vector3.UP * 1.2, 1.6)
					cam.look_at(pe, Vector3.UP)
					_n += 1
					await j.foto("sonda/morro_%02d_pe_cravado" % _n)
				j.camera.cam.make_current()
		var anda := Vector2(an.global_position.x - x0.x, an.global_position.z - x0.z).length()
		c.auto_comando = Vector2.ZERO
		rampa_med /= maxf(1.0, quadros)
		var v := Vector2(an.vel.x, an.vel.z).length()
		print("SONDA MORRO %d°%s: medida %.0f° (até %.0f°), deitado %.2f, %.2f m/s no mapa (%.0f%%), %.2f m/s pelo chão (%.0f%% do plano; fator %.2f), passada %.2f s, andou %.1f m, no ar juntas %d, pé longe da pata até %.2f m, sem altura boa em %d quadros, casco até %.2f m no chão, física %.2f ms" % [
			int(graus), (" de lado" if de_lado else "") + (", devagar" if devagar else "") + (", de ré" if de_re else ""), rampa_med, rampa_max, an.deita, v, 100.0 * v / an.vel_frente,
			chao_v / maxf(1.0, chao_n), 100.0 * chao_v / maxf(1.0, chao_n) / an.vel_frente, an.fator_rampa(), passada / maxf(1.0, quadros), anda, ar_max,
			erro_max, an.alcance_falhou - falhou0, fundo_max, 1000.0 * fisica / maxf(1.0, quadros)])
		# (desde a §316.2 o andar é sempre o tripé: três patas no ar, mais o pé que sobe fora da vez, com o quadril girado
		# demais: `Andador.QUADRIL_SOBE`)
		if an.socorros > socorros0:
			print("SONDA MORRO: %d pés subiram fora da vez (%d com o quadril girado demais, o resto longe do descanso)" % [
				an.socorros - socorros0, an.socorros_giro - giro0])
		if ar_max > 3 + (1 if an.socorros > socorros0 else 0):
			certo = false
			print("SONDA MORRO: ERRADO: %d patas no ar juntas" % ar_max)
		# (até 50° pelo chão como no plano: a de frente, a toda, fica perto da do plano)
		if not de_lado and not devagar and not de_re and rampa_max < 48.0 and anda > 3.0 and chao_v / maxf(1.0, chao_n) < 0.8 * an.vel_frente:
			certo = false
			print("SONDA MORRO: ERRADO: abaixo de 50° a sonda devia andar pelo chão como no plano")
		# (a sonda do refino tem 70 % do tamanho da RECON-02, relatório §304: eram 0,6 m e 2 m nela, 0,3 e 0,9 na da §298.
		# Vale a encosta que ela achou, não a que o bot pediu: a de 45° deste planeta acaba num barranco de 76°)
		if fundo_max > 0.3 and not Andador.morro_antigo:
			certo = false
			print("SONDA MORRO: ERRADO: o casco entrou %.2f m no chão" % fundo_max)
		if erro_max > (0.45 if rampa_max < 50.0 else 1.4) and not Andador.morro_antigo:
			certo = false
			print("SONDA MORRO: ERRADO: um pé cravado ficou %.2f m longe de onde a pata alcança" % erro_max)
		await _segundos(0.6)
	print("SONDA MORRO %s" % ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## `--ida-drones` (relatório §313): a ida dos drones da base até a sonda leva pelo menos `ModoSonda.IDA_MIN` (2 s), de
## perto e de longe da base: o conserto, a reposição (o drone de carga), uma peça (o drone dela) e a pintura. Mede a
## ida no tempo do jogo (o relógio de cada um) e o quanto ela durou antes (a distância a `MANUT_VEL`).
func _ida_drones() -> void:
	var c := so.corpo
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	so.bando._espera = 9999.0
	var b: Vector3 = so._sobre_a_base()
	var certo := true
	for dist in [5.0, 15.0, 60.0]:
		# a sonda a `dist` m da saída dos drones, na horizontal, para o lado mais livre da base
		var p: Vector3 = Vector3(b.x, 0.0, b.z) + Vector3(0.0, 0.0, 1.0) * dist
		if dist < 10.0:
			p = Vector3(b.x, 0.0, b.z) + Vector3(0.0, 0.0, 1.0) * 0.5  # (embaixo da saída: o mais perto que dá)
		_por_sonda(p, p + Vector3(1.0, 0.0, 0.0))
		await _segundos(1.0)
		for caso in ["conserto", "reposição", "peça", "pintura"]:
			while so.manut != ModoSonda.Manut.NADA or so._carga != null or not so._entregas.is_empty():
				Engine.time_scale = 4.0
				await get_tree().process_frame
			Engine.time_scale = 1.0
			var longe: float = b.distance_to(so._vaga_manut(0))  # (a saída dos drones até a vaga de um deles)
			var tempo := -1.0
			var t0 := Time.get_ticks_msec()
			match caso:
				"conserto":
					c.vida = c.vida_max * 0.9
					so.pedir_conserto()
				"reposição":
					c.vida = c.vida_max
					c.balas_estoque = 0
					var por := so.pedir_conserto()
					if por != "":
						print("SONDA IDA: a reposição não foi pedida: %s" % por)
				"peça":
					so.pendentes.append(String(ModoSonda.MELHORIAS[0]["id"]))
					so._chamar_manut()
				"pintura":
					so.pedir_pintura({"torre": "noite" if Pintura.de("torre") != "noite" else "alerta"})
			while Time.get_ticks_msec() - t0 < 20000:
				await get_tree().process_frame
				match caso:
					"reposição":
						# (a ida acaba em cima da traseira; a descida da caixa espera os drones de manutenção)
						if so._carga != null:
							var dc: Vector3 = so._carga.global_position
							if minf(dc.distance_to(so._vaga_carga(false)), dc.distance_to(so._vaga_carga(true))) < 0.35:
								tempo = so._carga_ida_t
					"peça":
						# (a ida dela acaba na roda de espera em volta da sonda, ou já na traseira, se for a vez)
						if not so._entregas.is_empty():
							var e: Dictionary = so._entregas[0]
							var dp: Vector3 = (e["drone"] as Node3D).global_position
							if minf(dp.distance_to(so._vaga_espera(0)), dp.distance_to(so._vaga_carga(true))) < 0.35:
								tempo = float(e["t"])
					_:
						if so.manut == ModoSonda.Manut.CONSERTANDO:
							tempo = so._manut_ida_t
				if tempo >= 0.0:
					break
			var antes := longe / ModoSonda.MANUT_VEL
			var ok := tempo >= ModoSonda.IDA_MIN - 0.02 and (tempo < ModoSonda.IDA_MIN + 1.2 or tempo < antes + 2.5)
			certo = certo and ok
			print("SONDA IDA %s a %d m (drones a %.1f m): %s em %.2f s (a 16 m/s seriam %.2f s)" % [caso, int(dist), longe,
				"chegou" if tempo >= 0.0 else "NÃO CHEGOU", tempo, antes] + ("" if ok else "  ERRADO"))
			# deixa o trabalho acabar (no tempo acelerado), para a próxima ida sair da base
			so.pendentes.clear()
			for e: Dictionary in so._entregas:
				e["volta"] = true
	while so.manut != ModoSonda.Manut.NADA or so._carga != null or not so._entregas.is_empty():
		Engine.time_scale = 4.0
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SONDA IDA %s" % ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## `--barranco` (relatório §312): a sonda sobe um barranco de frente, como ele no PC (deserto, semente 914154241, de
## (-120.9, -99.4) para o norte: a sonda ficou 5 m dentro do morro). `--em=x,z` é o ponto do barranco, `--rumo=` a
## direção (como a bússola: 0 o norte, -Z), `--recuo=` quantos metros antes ela começa e `--por=` quantos segundos
## anda. Mede, a cada quarto de segundo, o casco contra o chão embaixo dele e os pés contra o chão embaixo de cada um;
## errado se o casco entra no chão.
func _barranco() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	var em := _arg("--em=", "-120.9,-99.4").split(",")
	var alvo := Vector3(float(em[0]), 0.0, float(em[1]))
	var r := deg_to_rad(float(_arg("--rumo=", "3")))
	var fr := Vector3(sin(r), 0.0, -cos(r))
	var p0 := alvo - fr * float(_arg("--recuo=", "8"))
	_por_sonda(p0, p0 + fr * 10.0)
	await _segundos(1.0)
	c.auto_comando = Vector2(0.0, float(_arg("--comando=", "1")))
	var t0 := Time.get_ticks_msec()
	var por := float(_arg("--por=", "8")) * 1000.0
	var pior := -INF  # o quanto o casco ficou mais fundo no chão (m; positivo é dentro)
	var proximo := 0
	var foto_feita := false
	while Time.get_ticks_msec() - t0 < por:
		await get_tree().physics_frame
		var cg := an.casco.global_position
		var fundo := TerrenoTeste.altura(cg.x, cg.z) - cg.y  # positivo: o meio do casco embaixo do chão
		pior = maxf(pior, fundo)
		if Time.get_ticks_msec() - t0 >= proximo:
			proximo += 250
			var pes := ""
			for pa in an.patas:
				var q := pa.pe_mundo
				var rel := q - an.global_position
				pes += "%s%s%+.1f/%+.1f " % [pa.nome, "^" if pa.t >= 0.0 else ":", q.y - TerrenoTeste.altura(q.x, q.z), rel.dot(fr)]
			var ra := an.global_position
			print("  t=%.2f xz %.1f,%.1f raiz %.2f (chão %.2f) casco %.2f (à frente %+.2f) chão %.2f (fundo %+.2f) rampa %.0f deitado %.2f v %.2f passo %.2f | %s" % [
				(Time.get_ticks_msec() - t0) / 1000.0, cg.x, cg.z, ra.y, TerrenoTeste.altura(ra.x, ra.z), cg.y, (cg - ra).dot(fr),
				TerrenoTeste.altura(cg.x, cg.z), fundo, an.rampa, an.deita, Vector2(an.vel.x, an.vel.z).length(), an._tempo_passo(), pes])
		if not foto_feita and fundo > 0.3:
			foto_feita = true
			var lado := an.global_basis.x.normalized()
			cam.global_position = _acima_do_chao(cg + lado * 7.0 + Vector3.UP * 2.0, 2.0)
			cam.look_at(cg, Vector3.UP)
			cam.make_current()
			await j.foto("sonda/barranco_dentro")
			j.camera.cam.make_current()
	c.auto_comando = Vector2.ZERO
	var certo := pior < 0.3
	print("SONDA BARRANCO %s: o casco no pior momento %.2f m %s do chão" % ["OK" if certo else "ERRADO", absf(pior),
		"dentro" if pior > 0.0 else "acima"])
	j.fechar(0 if certo else 1)


## `--subida` (relatório §316.2): a sonda não trava em morro nenhum. Procura no planeta (`--bioma=`, `--semente=`) as
## `--quantas=` (3) encostas mais íngremes onde ela pode andar (a rampa como a sonda mede, a 1,5 m para cada lado, numa
## grade de 3 m, uma a cada 80 m, longe da borda), põe a sonda 10 m morro abaixo de cada uma, de frente para o alto, e
## anda a toda por até 45 s. Certo se ela passa 5 m além do ponto mais íngreme sem o casco entrar no chão. Fotografa a
## sonda de lado em cima do ponto (tools/capturas/sonda/subida_*).
func _subida_forte() -> void:
	var c := so.corpo
	var an := c.andador
	c.auto = true
	c.auto_comando = Vector2.ZERO
	_sim.limpar()
	so.bando._espera = 9999.0
	var m := TerrenoTeste.mundo()
	var achadas: Array = []  # [graus, x, z, para cima (na horizontal)]
	var t_busca := Time.get_ticks_msec()
	var x := -1150.0
	while x <= 1150.0:
		var z := -1150.0
		while z <= 1150.0:
			var r := Vector2(x, z).length()
			if r > Mundo.BASE_RAIO + 10.0 and r < 1150.0 and r < m.limite(x, z) - 40.0:
				var hx := (TerrenoTeste.altura(x + 1.5, z) - TerrenoTeste.altura(x - 1.5, z)) / 3.0
				var hz := (TerrenoTeste.altura(x, z + 1.5) - TerrenoTeste.altura(x, z - 1.5)) / 3.0
				var g := Vector2(hx, hz).length()
				if g > 1.0:  # (mais de 45°)
					achadas.append([rad_to_deg(atan(g)), x, z, Vector3(hx, 0.0, hz) / g])
			z += 3.0
		x += 3.0
	achadas.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var acima := [0, 0, 0]  # pontos acima de 60°, 70° e 80°
	for a: Array in achadas:
		for k in 3:
			if float(a[0]) >= 60.0 + 10.0 * k:
				acima[k] += 1
	print("SONDA SUBIDA: %s, semente %d: %d pontos da grade de 3 m acima de 45°, %d acima de 60°, %d acima de 70°, %d acima de 80°; o mais íngreme %.0f° (busca em %.1f s)" % [
		m.bioma, m.semente, achadas.size(), acima[0], acima[1], acima[2], float(achadas[0][0]) if not achadas.is_empty() else 0.0,
		(Time.get_ticks_msec() - t_busca) / 1000.0])
	var escolhidas: Array = []
	for a: Array in achadas:
		var longe := true
		for e: Array in escolhidas:
			if Vector2(float(a[1]) - float(e[1]), float(a[2]) - float(e[2])).length() < 80.0:
				longe = false
				break
		if longe:
			escolhidas.append(a)
		if escolhidas.size() >= int(_arg("--quantas=", "4")):
			break
	# (`--encosta=x,z`: só a encosta escolhida mais perto dele, para olhar uma de perto)
	var ponto := _arg("--encosta=", "")
	if ponto != "" and not escolhidas.is_empty():
		var pz := Vector2(float(ponto.get_slice(",", 0)), float(ponto.get_slice(",", 1)))
		var perto: Array = escolhidas[0]
		for e: Array in escolhidas:
			if Vector2(float(e[1]), float(e[2])).distance_to(pz) < Vector2(float(perto[1]), float(perto[2])).distance_to(pz):
				perto = e
		escolhidas = [perto]
	var certo := true
	var k_foto := 0
	for e: Array in escolhidas:
		var alvo := Vector3(float(e[1]), 0.0, float(e[2]))
		var sobe: Vector3 = e[3]
		var p0 := alvo - sobe * 10.0
		_por_sonda(p0, p0 + sobe * 10.0)
		_sim.limpar()
		await _segundos(1.0)
		var h0 := an.global_position.y
		c.auto_comando = Vector2(0.0, 1.0)
		var t0 := Time.get_ticks_msec()
		var passou := false
		var rampa_max := 0.0
		var fundo_max := -INF
		var erro_max := 0.0
		var ar_max := 0
		var v_chao_min := INF  # a mais lenta pelo chão, já andando (depois de 1,5 s)
		var giro0 := an.socorros_giro
		var socorros0 := an.socorros
		var esbarroes0 := c.esbarroes
		var foto_feita := false
		var soltos := 0  # quadros com um pé cravado a mais de 25 cm da ponta da pata
		while Time.get_ticks_msec() - t0 < 45000:
			await get_tree().physics_frame
			rampa_max = maxf(rampa_max, an.rampa)
			var cg := an.casco.global_position
			fundo_max = maxf(fundo_max, TerrenoTeste.altura_rapida(cg.x, cg.z) - cg.y)  # (a malha, como no `_morro`)
			var ar := 0
			var solto := false
			for pa in an.patas:
				if pa.t >= 0.0:
					ar += 1
				else:
					var er := pa.pe.global_position.distance_to(pa.pe_mundo)
					erro_max = maxf(erro_max, er)
					solto = solto or er > 0.25
			soltos += 1 if solto else 0
			ar_max = maxi(ar_max, ar)
			if Time.get_ticks_msec() - t0 > 1500:
				v_chao_min = minf(v_chao_min, Vector2(an.vel.x, an.vel.z).length() / maxf(0.05, an._cos_subida()))
			var adiante := (an.global_position - alvo).dot(sobe)
			if "--subida-detalhe" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 15 == 0:
				var txt := ""
				for pa in an.patas:
					var rr: Vector3 = an.casco.global_transform.affine_inverse() * pa.pe_mundo - pa.h
					var du := Vector2(rr.x, rr.z).length() - Vector2(pa.j.x, pa.j.z).length()
					var dist := Vector2(du, rr.y - pa.j.y).length()
					var tipo := "<" if dist < absf(pa.l1 - pa.l2) else (">" if dist > pa.l1 + pa.l2 else "")
					var giro_q := rad_to_deg(wrapf(atan2(rr.x, rr.z) - atan2(pa.d0.x, pa.d0.z), -PI, PI))
					txt += "%s%s%.2f/%.2f%s(%+.0f°,%.2f,%.2f,%.2f) " % [pa.nome, "^" if pa.t >= 0.0 else ":", pa.pe.global_position.distance_to(pa.pe_mundo),
						an._erro_pe(pa, pa.pe_mundo), tipo, giro_q, rr.x, rr.y, rr.z]
				print("  t=%.1f adiante %.1f rampa %.0f v %.2f casco %s fundo %.2f socorros %d | %s" % [(Time.get_ticks_msec() - t0) / 1000.0, adiante,
					an.rampa, Vector2(an.vel.x, an.vel.z).length(), an.casco.position, TerrenoTeste.altura_rapida(cg.x, cg.z) - cg.y, an.socorros - socorros0, txt])
			if not foto_feita and adiante > -0.5:
				foto_feita = true
				k_foto += 1
				var lado := an.global_basis.x.normalized()
				cam.global_position = _acima_do_chao(cg + lado * 8.0 + Vector3.UP * 1.0, 1.5)
				cam.look_at(cg, Vector3.UP)
				cam.make_current()
				await j.foto("sonda/subida_%s_%d_%.0fgraus" % [m.bioma, k_foto, float(e[0])])
				j.camera.cam.make_current()
				print("SONDA SUBIDA: no ponto, rampa %.0f°, deitado %.2f, %.2f m/s no mapa, fator %.2f, passada %.2f s, avanço %.2f m" % [
					an.rampa, an.deita, Vector2(an.vel.x, an.vel.z).length(), an.fator_rampa(), an._tempo_passo(), an._avanco()])
			if adiante > 5.0:
				passou = true
				break
		c.auto_comando = Vector2.ZERO
		var tempo := (Time.get_ticks_msec() - t0) / 1000.0
		if not passou and c.esbarroes > esbarroes0 and an.global_position.y - h0 < 1.0:
			print("SONDA SUBIDA %.0f° em (%.0f, %.0f): parada por um sólido no caminho (%d esbarrões), não pelo morro; fica de fora" % [
				float(e[0]), alvo.x, alvo.z, c.esbarroes - esbarroes0])
			continue
		var ok := passou and fundo_max < 0.3
		certo = certo and ok
		print("SONDA SUBIDA %.0f° em (%.0f, %.0f): %s em %.1f s, subiu %.1f m; a rampa que ela mediu até %.0f°, o mais lento pelo chão %.2f m/s, no ar juntas %d (%d fora da vez, %d pelo giro do quadril), pé longe da pata até %.2f m (%d quadros acima de 25 cm), casco até %.2f m no chão%s" % [
			float(e[0]), alvo.x, alvo.z, "passou" if passou else "NÃO PASSOU", tempo, an.global_position.y - h0, rampa_max, v_chao_min,
			ar_max, an.socorros - socorros0, an.socorros_giro - giro0, erro_max, soltos, fundo_max, "" if ok else "  ERRADO"])
		await _segundos(0.5)
	print("SONDA SUBIDA %s" % ("OK" if certo else "ERRADO"))
	j.fechar(0 if certo else 1)


## Uma encosta firme de `graus` (±3°) perto da base: a rampa medida a 2,2 m e a 5 m morro acima quase iguais. Devolve
## o ponto e a direção de subir (na horizontal), ou {} se não achou.
func _encosta_firme(graus: float) -> Dictionary:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 7 + int(graus)
	var melhor := {}
	var erro := 1e9
	for i in 6000:
		var a := rnd.randf() * TAU
		var r := rnd.randf_range(Mundo.BASE_RAIO + 15.0, 420.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var g := _rampa_em(p)
		var sobe := Vector3(g.x, 0.0, g.y)
		if sobe.length() < 1e-4:
			if graus <= 0.5:
				p.y = TerrenoTeste.altura(p.x, p.z)
				return {"p": p, "sobe": Vector3.FORWARD}
			continue
		var ang := rad_to_deg(atan(sobe.length()))
		sobe = sobe.normalized()
		var g2 := _rampa_em(p + sobe * 5.0)
		var g3 := _rampa_em(p - sobe * 4.0)
		var ang2 := rad_to_deg(atan(g2.length()))
		var ang3 := rad_to_deg(atan(g3.length()))
		var e := absf(ang - graus) + absf(ang2 - graus) * 0.6 + absf(ang3 - graus) * 0.6
		if e < erro:
			erro = e
			p.y = TerrenoTeste.altura(p.x, p.z)
			melhor = {"p": p, "sobe": sobe}
	return melhor if erro < 9.0 else {}


## `p` erguido até ficar `folga` m acima do chão (a câmera não entra no morro).
func _acima_do_chao(p: Vector3, folga: float) -> Vector3:
	return Vector3(p.x, maxf(p.y, TerrenoTeste.altura(p.x, p.z) + folga), p.z)


## O gradiente do chão (dh/dx, dh/dz) a 2,2 m para cada lado.
func _rampa_em(p: Vector3) -> Vector2:
	var d := 2.2
	return Vector2((TerrenoTeste.altura(p.x + d, p.z) - TerrenoTeste.altura(p.x - d, p.z)) / (2.0 * d),
		(TerrenoTeste.altura(p.x, p.z + d) - TerrenoTeste.altura(p.x, p.z - d)) / (2.0 * d))


## A arte da Steam, caminho A (relatório §314): a sonda guardando, o drone estudando um lugar, à tarde, sem HUD. As
## fotos (a janela inteira) vão para `arte_steam/`; a folha recorta delas a capa em pé, a deitada e o fundo.
## O lugar é o mais aberto (sem morro em volta, para o céu ficar atrás) a 45–300 m da base. A sonda fica do lado da
## maior lua (girada `--giro=` graus, padrão 30), e as câmeras olham para a lua: o drone na frente, a sonda atrás e a
## lua no céu. `--hora-foto=` (padrão 0.56; 0 o sol nascendo, 0.6 se pondo), `--tipo=` (só lugares desse tipo),
## `--espera=` (os segundos de estudo antes das fotos; padrão 5).
func _arte_steam() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas/arte_steam"))
	so.sons_longe._espera = INF
	so.vigia._espera = INF
	so.bando._espera = 9999.0
	j.hud_jogo.visible = false
	j.hud.visible = false
	j.tela.visible = false  # (a camada inteira da tela: os losangos do mundo também)
	await _hora(float(_arg("--hora-foto=", "0.56")))
	var tipo := _arg("--tipo=", "")
	var l := {}
	var melhor := INF
	for q in j.planeta.lugares:
		var qp: Vector3 = q["pos"]
		var d := Vector2(qp.x, qp.z).length()
		if d < 45.0 or d > 300.0 or not so.aberto(q) or (tipo != "" and String(q["tipo"]) != tipo):
			continue
		# (o morro mais alto em volta, até 70 m: quanto menos, mais céu atrás)
		var sobe := 0.0
		for k in 16:
			var a := TAU * k / 16.0
			for r: float in [20.0, 40.0, 70.0]:
				sobe = maxf(sobe, TerrenoTeste.altura(qp.x + cos(a) * r, qp.z + sin(a) * r) - qp.y)
		if sobe < melhor:
			l = q
			melhor = sobe
	if l.is_empty():
		print("SONDA ARTE: nenhum lugar%s" % (" do tipo " + tipo if tipo != "" else ""))
		j.fechar(1)
		return
	for q in j.planeta.lugares:
		var mk := (q["visual"] as Node3D).get_node_or_null("Farol/Marca") as Node3D
		if mk:
			mk.visible = false  # (o losango do farol, em cima do lugar: no quadro, parece coisa da tela)
	# a maior lua
	var ld := Vector3(0.3, 0.4, -1.0).normalized()
	var lr := 0.0
	for lua in TerrenoTeste.mundo().luas:
		if float(lua["raio"]) > lr:
			lr = float(lua["raio"])
			ld = (lua["dir"] as Vector3).normalized()
	var ldh := Vector3(ld.x, 0, ld.z).normalized()
	var lp: Vector3 = l["pos"]
	var u := ldh.rotated(Vector3.UP, deg_to_rad(float(_arg("--giro=", "30"))))
	var dist := ModoSonda.PERTO * 0.5 + float(so._raio_de.get(int(l["id"]), 2.0))
	if "--final" in OS.get_cmdline_user_args():
		# (as finais: o lugar entre a sonda e a lua, de lado; a sonda de frente para a câmera, meio virada para o drone)
		u = -ldh.rotated(Vector3.UP, deg_to_rad(float(_arg("--angulo=", "0"))))
		var ps := lp + u * dist
		_por_sonda(ps, ps - ldh * 5.0 - u * 2.5)
	else:
		_por_sonda(lp + u * dist, lp)
	await _segundos(1.2)
	so._comecar_estudo(so.lugar_perto())
	await _segundos(float(_arg("--espera=", "5")))
	var s := so.corpo.andador.global_position
	var dp := so.drone.global_position
	var lado := ldh.cross(Vector3.UP)
	print("SONDA ARTE: %s (%s) a %d m da base, o morro em volta sobe %.1f m; o drone a %.1f m do chão; a lua (raio %.2f) a %d graus; hora %.2f" % [
		l["nome"], l["tipo"], roundi(Vector2(lp.x, lp.z).length()), melhor, dp.y - TerrenoTeste.altura(dp.x, dp.z), lr,
		roundi(rad_to_deg(asin(ld.y))), so.dia_noite.hora])
	if "--final" in OS.get_cmdline_user_args():
		await _arte_final(s, dp, lp, ld, ldh)
		print("SONDA ARTE OK")
		j.fechar(0)
		return
	var meio := (s + dp) * 0.5 + Vector3(0, 1.5, 0)
	# 1) a chave: de trás do drone, olhando para a lua: o drone na frente, a sonda atrás e a lua em cima
	for v in [["1_chave", 16.0, 1.0, 1.5, 55.0], ["2_chave_perto", 10.0, 0.8, -2.0, 55.0], ["3_chave_baixo", 13.0, 0.35, 4.0, 62.0],
			["6_longe", 32.0, 1.5, 6.0, 50.0]]:
		cam.fov = float(v[4])
		var de := _acima(meio - ldh * float(v[1]) + lado * float(v[3]), float(v[2]))
		var olha := (meio - de).normalized().slerp(ld, 0.5)
		await _vista_arte(String(v[0]), de, de + olha)
	# 2) de frente para a sonda, a lua atrás dela
	cam.fov = 55.0
	var de_f := _acima(s - u * 7.0 + u.cross(Vector3.UP) * 2.0, 0.5)
	await _vista_arte("4_frente", de_f, de_f + (s + Vector3(0, 2.0, 0) - de_f).normalized().slerp(ld, 0.4))
	# (a capa em pé: do lado oposto ao da lua, a sonda e a lua na mesma vertical; a folha corta o meio do quadro)
	var de_r := _acima(s - ldh * 7.5, 0.45)
	await _vista_arte("7_retrato", de_r, de_r + (s + Vector3(0, 2.2, 0) - de_r).normalized().slerp(ld, 0.45))
	# 3) de lado, do lado do sol
	var fr := (lp - s).normalized()
	fr.y = 0.0
	var lado_sol := fr.normalized().cross(Vector3.UP)
	if lado_sol.dot(j.sol.global_basis.z) < 0.0:
		lado_sol = -lado_sol
	cam.fov = 45.0
	await _vista_arte("5_de_lado", _acima(meio + lado_sol * 18.0, 0.9), meio + Vector3(0, 1.5, 0))
	print("SONDA ARTE OK")
	j.fechar(0)

## As fotos grandes das peças da Steam (relatório §315), para o tools/arte_steam.gd montar: a capa em pé, a deitada
## (no dobro do tamanho, a montagem reduz) e o fundo em 3840×1240. A sonda fica de frente, o drone escaneia o lugar ao
## lado dela e o planeta grande sobe no fundo. Cada uma: [nome, tamanho, quantos m atrás da sonda (negativo: procura em
## volta), quantos m para o lado do lugar, fov vertical, onde a sonda fica na largura (0 a 1), onde o pé dela fica na
## altura (de baixo, 0 a 1), onde o drone tem de estar no quadro (0 a 1, da esquerda e de cima)].
## `--so=capa,fundo` tira só essas.
func _arte_final(s: Vector3, dp: Vector3, lp: Vector3, ld: Vector3, ldh: Vector3) -> void:
	var lado := ldh.cross(Vector3.UP)
	if lado.dot(lp - s) < 0.0:
		lado = -lado
	print("SONDA ARTE: o drone a %.1f m para a lua e %.1f m para o lado da sonda" % [(dp - s).dot(ldh), (dp - s).dot(lado)])
	var so_estas := _arg("--so=", "")
	var pl := lp + Vector3(0, 2.0, 0)  # (o drone voa por aqui)
	for v in [
			["capa", Vector2i(1200, 1800), -1.0, 0.0, 55.0, 0.60, 0.05, Rect2(0.06, 0.45, 0.36, 0.4)],
			["fundo", Vector2i(3840, 1240), 7.0, 0.0, 34.0, 0.60, 0.12, Rect2(0.12, 0.25, 0.32, 0.5)],
			["larga", Vector2i(1840, 860), 7.0, 0.0, 40.0, 0.66, 0.06, Rect2(0.08, 0.3, 0.36, 0.45)]]:
		if so_estas != "" and not String(v[0]) in so_estas.split(","):
			continue
		var tam: Vector2i = v[1]
		var fov := float(v[4])
		var de := _acima(s - ldh * float(v[2]) + lado * float(v[3]), 0.5)
		if float(v[2]) < 0.0:
			# (procura em volta da sonda o lugar da câmera com o lugar do estudo à esquerda, embaixo do letreiro, e o
			# planeta em cima)
			var melhor := INF
			var xs_m := float(v[5])
			for dist: float in [8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 16.0, 18.0]:
				for az in range(0, 360, 6):
					var c := _acima(s - ldh.rotated(Vector3.UP, deg_to_rad(az)) * dist, 0.5)
					for xs: float in [0.55, 0.6]:  # (mais para a direita, as pernas da sonda saem do quadro)
						var o := _olhar_arte(s, c, tam, fov, xs, float(v[6]))
						var dq := _no_quadro(c, o, pl, tam, fov)
						var lq := _no_quadro(c, o, c + ld * 1000.0, tam, fov)
						var custo := dist * 0.03 + c.distance_to(pl) * 0.05
						custo += 10.0 * (maxf(0.0, 0.12 - dq.x) + maxf(0.0, dq.x - 0.4) + maxf(0.0, 0.5 - dq.y) + maxf(0.0, dq.y - 0.8))
						custo += 5.0 * (maxf(0.0, 0.2 - lq.x) + maxf(0.0, lq.x - 0.8) + maxf(0.0, -0.05 - lq.y) + maxf(0.0, lq.y - 0.4))
						if custo < melhor:
							melhor = custo
							de = c
							xs_m = xs
			v[5] = xs_m
			print("SONDA ARTE: a câmera da %s a %.1f m da sonda, a sonda em %.2f da largura (custo %.2f)" % [v[0],
				Vector2(de.x - s.x, de.z - s.z).length(), xs_m, melhor])
		var olha := _olhar_arte(s, de, tam, fov, float(v[5]), float(v[6]))
		# (o drone passeia pelo lugar: espera ele passar pela parte do quadro dele, com o raio aceso)
		var regiao: Rect2 = v[7]
		var t0 := Time.get_ticks_msec()
		var q := Vector2.ZERO
		while Time.get_ticks_msec() - t0 < 30000:
			q = _no_quadro(de, olha, so.drone.global_position, tam, fov)
			if regiao.has_point(q) and so.drone.raio_ligado:
				break
			await get_tree().process_frame
		print("SONDA ARTE: o drone em (%.2f, %.2f) depois de %.1f s%s" % [q.x, q.y, (Time.get_ticks_msec() - t0) / 1000.0,
			"" if regiao.has_point(q) else ": NÃO entrou na parte dele"])
		_limpa_vista(de, [s + Vector3(0, 1.5, 0), so.drone.global_position])
		await _foto_grande("final_" + String(v[0]), tam, de, de + olha, fov)
		_volta_plantas()


## O olhar da câmera em `de` com a sonda `s` a `xs` da largura e o chão embaixo dela a `pe` da altura (de baixo).
func _olhar_arte(s: Vector3, de: Vector3, tam: Vector2i, fov: float, xs: float, pe: float) -> Vector3:
	var meio_v := tan(deg_to_rad(fov) * 0.5)
	var d := Vector3(s.x - de.x, 0, s.z - de.z)
	var frente := d.normalized().rotated(Vector3.UP, atan((2.0 * xs - 1.0) * meio_v * float(tam.x) / float(tam.y)))
	var e_pe := atan2(TerrenoTeste.altura(s.x, s.z) - de.y, d.length())
	var p := e_pe - atan((2.0 * pe - 1.0) * meio_v)
	return Vector3(frente.x * cos(p), sin(p), frente.z * cos(p))


## Onde `x` cai no quadro da câmera em `de` olhando `olha` (0 a 1 da esquerda e de cima; fora do quadro passa disso).
func _no_quadro(de: Vector3, olha: Vector3, x: Vector3, tam: Vector2i, fov: float) -> Vector2:
	var w := Basis.looking_at(olha, Vector3.UP).inverse() * (x - de)
	if w.z > -0.01:
		return Vector2(-9, -9)
	var meio_v := tan(deg_to_rad(fov) * 0.5)
	var meio_h := meio_v * float(tam.x) / float(tam.y)
	return Vector2((w.x / -w.z / meio_h + 1.0) * 0.5, (1.0 - w.y / -w.z / meio_v) * 0.5)


var _tiradas: Array = []


## Só para a foto: some com as plantas (MultiMesh da Flora) entre a câmera e os alvos, e com as coladas na câmera.
## O raio de cada uma é o da caixa dela, até 3 m (o chapéu de um cogumelo alto passa por cima da linha).
func _limpa_vista(de: Vector3, alvos: Array) -> void:
	var de2 := Vector2(de.x, de.z)
	var n := 0
	for mi: MultiMeshInstance3D in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
		if not mi.has_meta("tipo") or mi.multimesh == null or mi.multimesh.mesh == null:
			continue
		var mm := mi.multimesh
		var cx := mm.mesh.get_aabb()
		var r0 := maxf(cx.size.x, cx.size.z) * 0.5
		for i in mm.instance_count:
			var tl := mm.get_instance_transform(i)
			var tg := mi.global_transform * tl
			var p := Vector2(tg.origin.x, tg.origin.z)
			var r := minf(r0 * tg.basis.get_scale().x, 3.0) + 0.5
			var tira := p.distance_to(de2) < r + 2.0
			for a: Vector3 in alvos:
				var seg := Vector2(a.x, a.z) - de2
				var k := (p - de2).dot(seg) / seg.length_squared()
				if k > 0.0 and k < 1.0 and p.distance_to(de2 + seg * k) < r + 1.8 * k:
					tira = true
			if tira:
				_tiradas.append([mm, i, tl])
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), tl.origin))
				n += 1
	print("SONDA ARTE: %d plantas tiradas da frente" % n)


func _volta_plantas() -> void:
	for x in _tiradas:
		(x[0] as MultiMesh).set_instance_transform(int(x[1]), x[2])
	_tiradas.clear()


## Uma foto maior que a janela: um SubViewport vê o mesmo mundo por uma câmera própria. A câmera do bot vai para o
## mesmo lugar, para o que segue a câmera da janela (capim, nuvens) ficar igual.
func _foto_grande(nome: String, tam: Vector2i, de: Vector3, alvo: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	var v := SubViewport.new()
	v.size = tam
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Camera3D.new()
	c.near = cam.near
	c.far = cam.far
	c.fov = fov
	v.add_child(c)
	j.add_child(v)
	c.global_transform = cam.global_transform
	c.current = true
	for i in 8:
		await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var no_quadro := c.unproject_position(so.drone.global_position) / Vector2(tam)
	var atras := c.is_position_behind(so.drone.global_position)
	var arq := "res://tools/capturas/arte_steam/%s_%s.png" % [TerrenoTeste.mundo().bioma, nome]
	img.save_png(ProjectSettings.globalize_path(arq))
	v.queue_free()
	print("SONDA ARTE FOTO: %s %dx%d; o drone em (%.2f, %.2f)%s" % [arq, tam.x, tam.y, no_quadro.x, no_quadro.y,
		" atrás da câmera" if atras else ""])


## `v` a pelo menos `alto` m do chão embaixo dele.
func _acima(v: Vector3, alto: float) -> Vector3:
	v.y = maxf(v.y, TerrenoTeste.altura(v.x, v.z) + alto)
	return v


func _vista_arte(nome: String, de: Vector3, alvo: Vector3) -> void:
	cam.global_position = de
	cam.look_at(alvo, Vector3.UP)
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	await j.foto("arte_steam/%s_%s" % [TerrenoTeste.mundo().bioma, nome])
