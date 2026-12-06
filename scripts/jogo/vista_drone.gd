class_name VistaDrone
extends Node3D
## A visão do drone (doc §8.1 e §17), simples, da Etapa 1: a câmera sobe para cima da base, o tempo corre a
## 25%, o robô fica parado onde estava (e ainda pode ser mordido). Daqui se constrói e se dão as ordens.
##
## Teclado e mouse: WASD move, Q/E giram, roda do mouse aproxima, o mouse aponta; clique põe, botão direito
## cancela, 1 a 9, 0, - e = (ou Tab / Shift+Tab, ou clicar na carta) escolhem, R gira, X liga a reciclagem;
## F manda o drone consertar tudo (doc §51), H chama a horda agora (na calma), C troca o recolher dos coletores;
## M (ou o touchpad, ou o Create) volta.
## O menu (doc §33) é uma fileira de cartas com a miniatura de cada prédio (`Miniaturas`), em grupos, com o
## preço, a energia e o que falta; a carta sob o mouse (ou a escolhida) abre um quadro com o que o prédio faz.
## A penúltima carta é Consertar (doc §51): com ela, o clique (ou clicar de novo na carta) manda o drone sair
## consertando a base, a qualquer hora; com ele já consertando, o mesmo clique faz ele parar.
## A última carta é Reciclar: o que está sob o cursor fica laranja e mostra o metal que volta; um clique recicla
## um prédio, arrastar pega todos os do retângulo.
## Na Etapa 2 a vista mostra a rede de energia: um anel em volta do módulo e de cada poste (o que está fora não
## liga), e os prédios parados por falta de energia.
## Controle: analógico esquerdo move, direito gira e aproxima, L1/R1 escolhem, X põe (segurar e mover pega uma
## área na reciclagem), O cancela, triângulo gira, quadrado liga a reciclagem; setas: cima conserta, direita
## chama a horda, esquerda troca o recolher.
## Na Etapa 3 (doc §41) vêm a fábrica de combate e a carta Tropa (T): com ela, o clique (✕) no chão manda a tropa
## segurar ali e num prédio manda defender ele; R (△) manda seguir o robô e V (seta para baixo), voltar à base. A
## vista mostra cada robô da tropa (a vida em cor) e a bandeira da ordem.

const OPCOES := ["muro", "portao", "torre", "antiaerea", "sensor", "torre_pesada", "extrator", "coletor", "digestor", "posto", "painel", "poste", "geotermico", "antena", "cilindro", "forja", "fabrica", "tropa", "maquina", "consertar", "reciclar"]
## Os grupos da fileira de cartas: o título, a primeira e a depois da última.
const GRUPOS := [["DEFESA", 0, 6], ["METAL E BIOMASSA", 6, 10], ["ENERGIA", 10, 13], ["PESQUISA E OFICINA", 13, 17], ["TROPA E MÁQUINAS", 17, 19], ["", 19, 21]]
## A tecla de cada carta, na ordem de OPCOES. O posto (doc §72) ficou com a "]", a que sobrava, e a antiaérea e o
## sensor (doc §76) com o Y e o U, e a torre pesada (doc §78) com o I, para as outras não mudarem de tecla.
const TECLAS := ["1", "2", "3", "Y", "U", "I", "4", "5", "6", "]", "7", "8", "9", "0", "-", "=", "[", "T", "G", "F", "X"]
const DESCRICOES := {
	"muro": "Segura a horda: os insetos mordem até abrir passagem. Em linha: clique no começo e no fim.",
	"portao": "A passagem no muro. Abre na calma e quando um coletor passa; fecha para a horda.",
	"torre": "Atira sozinha nos insetos até 22 m. Precisa de energia.",
	"antiaerea": "Só contra quem voa: a rajada de estilhaço estoura no zumbidor e na vespa-bomba até 48 m, antes de ela mergulhar num prédio. Chega com o marco 2.",
	"sensor": "Ouve o escavador cavando: a saída do túnel, a até 70 m, aparece com um anel vermelho e a contagem, desde que ele entra na terra. Sem sensor, só o chão estufando avisa, uns segundos antes. Chega com o marco 2.",
	"torre_pesada": "O canhão de área: uma granada a cada 2,4 s, de 8 a 42 m, que estoura no meio do bando e não olha a couraça. Gira devagar: o que chega pelo lado dela leva tempo para ser visto. Chega com o marco 3.",
	"extrator": "Fura uma jazida (os cristais azuis) e junta metal; os coletores levam ao módulo (ou a um posto). As jazidas de longe rendem mais depressa.",
	"coletor": "O robô de carga: leva o metal dos extratores e as carcaças da horda. O módulo imprime.",
	"digestor": "Transforma as carcaças que os coletores trazem em biomassa, para a Forja.",
	"posto": "Uma base menor longe do módulo (110 m ou mais): rede própria de 32 m, garagem e tremonha para os coletores e munição para o robô. Põe muro e portão em volta.",
	"painel": "Energia do sol, sem barulho.",
	"poste": "Leva a rede de energia 20 m adiante, para os prédios longe do módulo.",
	"geotermico": "Muita energia, em cima de uma fissura (as rachaduras acesas). O barulho puxa a horda.",
	"antena": "Transmite os dados à colônia: cada relatório abre um projeto de pesquisa.",
	"cilindro": "O robô entra para montar um corpo novo e as melhorias.",
	"forja": "Faz as armas e a munição do robô, com metal e biomassa.",
	"fabrica": "Faz os robôs da tropa: atirador, chama, antiaéreo, pesado e reparador. {agir} perto dela abre a fila.",
	"tropa": "As ordens da tropa toda. Clique no chão: segura ali; num prédio: defende ele. R segue o robô; V volta à base. Clique num robô para escolher; depois, no chão, o posto de guarda dele.",
	"maquina": "O drone constrói uma máquina na vaga dela, ao lado do módulo, com o guindaste. Os mechas vão em fila: o leve sai desde o começo; o andador e o cerco pedem o projeto deles na pesquisa. O caça chega com o marco 3. {girar} troca qual.",
	"consertar": "O drone sai consertando a base: o módulo primeiro, depois o prédio ferido mais perto dele. Paga o conserto aos poucos; uma obra nova passa na frente e depois ele volta.",
	"reciclar": "Desmonta o que já foi posto. Volta metade do metal (menos o estrago); obra que nem começou volta inteira. Arraste para pegar uma área.",
}
const RECICLA_LADO := 40  # o maior lado do retângulo da reciclagem, em células
const DIST_MIN := 16.0
const DIST_MAX := 160.0

var jogo: Node  # o Jogo (CenaRobo)
var base: Base
var partida: Partida
var ativa := false
var escolha := 0
var girado := false
var maquina_vez := ""  # a linha que a carta Máquina mostra (doc §80): a da fila ou o caça
var cam: Camera3D
var foco := Vector3.ZERO  # o ponto do chão no meio da vista
var yaw := 0.0
var dist := 55.0
var cursor := Vector3.ZERO
var usando_mouse := true
var muro_de := Vector2i(-1, -1)  # o começo da linha de muro (-1: nenhum)
var motivo := ""  # por que não cabe (a tela mostra)
var custo := 0
var quantos := 0  # células de muro que cabem na linha
var em_cima: Predio = null
var confirmar_t := 0.0  # a segunda vez confirma gastar abaixo da reserva (doc §16)
var mensagem := ""
var mensagem_t := 0.0
var recicla_de := Vector2i(-1, -1)  # o começo do retângulo da reciclagem (-1: só o que está sob o cursor)
var selecao: Array[Predio] = []  # o que a reciclagem leva agora
## A carta Tropa (doc §114, a H5): os robôs escolhidos para um posto de guarda e o robô sob o cursor.
var escolhidos: Array[Soldado] = []
var soldado_cursor: Soldado = null
var volta := 0  # o metal que a seleção devolve
var flutuantes: Array[Dictionary] = []  # os "+N de metal" subindo de onde o prédio estava
var sobre_cartas := false  # o mouse está na fileira de cartas (não aponta o chão)
var _antes := 0  # a carta de antes da reciclagem (X volta a ela)
var _mat_recicla: StandardMaterial3D
var _mat_area: StandardMaterial3D  # o retângulo arrastado da reciclagem, rente ao chão
var _realcados: Array[Predio] = []

var _celulas: Array[Vector2i] = []
var _boas: Array[bool] = []
var _tam := Vector2i.ONE
var _fantasmas: Array[MeshInstance3D] = []
var _mat_ok: StandardMaterial3D
var _mat_nao: StandardMaterial3D
var _anel: MeshInstance3D
var _aneis_posto: Array[MeshInstance3D] = []  # o raio do muro em volta de cada posto avançado (doc §72)
var _aneis: Array[MeshInstance3D] = []  # a rede: um por nó
var _mat_rede: StandardMaterial3D
var _mat_rede_plano: StandardMaterial3D
var _painel: PainelDrone
var mapa: TelaMapa  # a tela do mapa do planeta, por cima da visão (doc §108)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 3000.0
	add_child(cam)
	_mat_ok = _mat_fantasma(Color(0.3, 1.0, 0.5, 0.35))
	_mat_nao = _mat_fantasma(Color(1.0, 0.25, 0.2, 0.35))
	_anel = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = Num.BASE_RAIO - 0.25
	t.outer_radius = Num.BASE_RAIO + 0.25
	t.rings = 96
	_anel.mesh = t
	_anel.material_override = _mat_fantasma(Color(0.4, 0.85, 1.0, 0.25))
	_anel.top_level = true
	add_child(_anel)
	_mat_rede = _mat_fantasma(Color(0.45, 0.9, 1.0, 0.35))
	_mat_rede_plano = _mat_fantasma(Color(0.45, 0.9, 1.0, 0.14))
	_mat_recicla = _mat_fantasma(Color(1.0, 0.5, 0.12, 0.45))
	_mat_recicla.no_depth_test = true  # a marca aparece mesmo atrás de outro prédio
	_mat_area = _mat_fantasma(Color(1.0, 0.5, 0.12, 0.07))
	visible = false


func montar_painel(camada: CanvasLayer) -> void:
	_painel = PainelDrone.new()
	_painel.vista = self
	_painel.visible = false
	camada.add_child(_painel)
	mapa = TelaMapa.new()
	mapa.name = "Mapa"
	mapa.jogo = jogo as Jogo
	camada.add_child(mapa)
	# as miniaturas das cartas, com a poeira deste planeta
	Miniaturas.texturas.clear()
	var mini := Miniaturas.new()
	mini.name = "Miniaturas"
	add_child(mini)
	# (a "tropa" é a foto de três robôs; os "tropa_<tipo>", cada robô sozinho, são da tela da fábrica)
	mini.gerar(OPCOES.filter(func(t: String) -> bool: return t != "reciclar" and t != "consertar" and t != "maquina") + TelaFabrica.retratos() + ["maq_leve", "maq_andador", "maq_cerco", "maq_caca"])


func _mat_fantasma(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = Color(cor.r, cor.g, cor.b)
	m.emission_energy_multiplier = 0.6
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	return m


func abrir() -> void:
	if ativa:
		return
	ativa = true
	var ordens: OrdensNave = jogo.get("ordens")
	if ordens:
		ordens.abriu_drone = true  # a primeira ordem da nave (doc §97)
	var robo: Node3D = jogo.get("armadura")
	foco = robo.global_position
	foco.y = base.altura(foco.x, foco.z)
	yaw = float(jogo.get("camera").get("yaw"))
	dist = 55.0
	muro_de = Vector2i(-1, -1)
	cam.current = true
	_terreno_segue(cam)
	Engine.time_scale = tempo()
	if not partida.mudou.is_connected(_ao_mudar_fase):
		partida.mudou.connect(_ao_mudar_fase)
	_congelar(true)
	_sombra_do_alto(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_painel.visible = true
	_anel.global_position = base.modulo.centro() + Vector3(0, 0.3, 0)


## O tempo com o drone aberto (doc §96, a E6): na sirene e na horda corre a `Num.DRONE_TEMPO`; na calma, normal.
## Antes era 25% sempre, e na calma as obras e o relógio andavam 4 vezes mais devagar enquanto se construía.
func tempo() -> float:
	return 1.0 if partida.fase == Partida.Fase.CALMA else Num.DRONE_TEMPO


## A sirene toca (ou a horda acaba) com o drone aberto: o tempo muda junto.
func _ao_mudar_fase(_fase: int) -> void:
	if ativa:
		Engine.time_scale = tempo()


func fechar() -> void:
	if not ativa:
		return
	ativa = false
	muro_de = Vector2i(-1, -1)
	recicla_de = Vector2i(-1, -1)
	_realcar([])
	Engine.time_scale = 1.0
	_sombra_do_alto(false)
	var cam_robo := jogo.get("camera").get("cam") as Camera3D
	cam_robo.current = true
	_terreno_segue(cam_robo)
	_congelar(false)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	visible = false
	_painel.visible = false
	mapa.fechar()
	for f in _fantasmas:
		f.visible = false
	for a in _aneis:
		a.visible = false


## A sombra do sol vista do alto (doc §86): duas faixas em vez de quatro. O drone fica a dezenas de metros do chão,
## então a faixa de perto (os primeiros 25 m) quase não pega nada, e cada faixa desenha a base inteira de novo: no
## PC, a sombra era 3,5 ms do quadro da vista do drone. Fechando, volta a de sempre (`CenaRobo`).
const SOMBRA_ALTO_FAIXA := 0.3  # onde a primeira faixa acaba, da distância da sombra (75 m dos 250)

func _sombra_do_alto(alto: bool) -> void:
	var sol := jogo.get("sol") as DirectionalLight3D if jogo else null
	if sol == null:
		return
	Preferencias.sombra_do_sol(sol, alto)  # e com o ajuste das sombras (doc §91)


## O Terrain3D detalha o chão em volta da câmera que segue: a do drone fica longe do robô.
func _terreno_segue(c: Camera3D) -> void:
	if TerrenoTeste.terreno and is_instance_valid(TerrenoTeste.terreno):
		TerrenoTeste.terreno.call("set_camera", c)


## Enquanto a vista está aberta, o robô, a câmera dele, o tiro e a roda param (o enxame continua).
func _congelar(sim: bool) -> void:
	var modo := Node.PROCESS_MODE_DISABLED if sim else Node.PROCESS_MODE_INHERIT
	for n in ["armadura", "tiro", "roda", "camera"]:
		var no: Node = jogo.get(n)
		if no:
			no.process_mode = modo
	var hud: Control = jogo.get("hud")
	if hud:
		hud.visible = not sim


func _process(delta: float) -> void:
	if not ativa:
		return
	var d := delta / maxf(Engine.time_scale, 0.01)  # a vista anda no tempo de verdade
	confirmar_t = maxf(0.0, confirmar_t - d)
	mensagem_t = maxf(0.0, mensagem_t - d)
	for f in flutuantes:
		f["t"] = float(f["t"]) + d
	flutuantes = flutuantes.filter(func(f: Dictionary) -> bool: return float(f["t"]) < 1.8)
	_painel.visible = not mapa.aberto
	if mapa.aberto:
		return  # com o mapa aberto, a visão fica parada embaixo dele (doc §108)
	_mover(d)
	sobre_cartas = usando_mouse and DisplayServer.get_name() != "headless" and _painel.carta_em(get_viewport().get_mouse_position()) >= 0
	if not sobre_cartas:
		_cursor()
	_previa()
	_rede()


## Os anéis da rede: o módulo e cada poste ligado (os em obra, mais fracos). O anel do muro só com muro ou portão.
func _rede() -> void:
	var nos := base.nos_rede()
	while _aneis.size() < nos.size():
		var mi := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.rings = 72
		t.ring_segments = 4
		mi.mesh = t
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_aneis.append(mi)
	for k in _aneis.size():
		var mi := _aneis[k]
		mi.visible = k < nos.size()
		if not mi.visible:
			continue
		var n: Array = nos[k]
		var r := float(n[1])
		var t := mi.mesh as TorusMesh
		if not is_equal_approx(t.outer_radius, r + 0.2):
			t.inner_radius = r - 0.2
			t.outer_radius = r + 0.2
		mi.global_position = (n[0] as Vector3) + Vector3(0, 0.4, 0)
		mi.material_override = _mat_rede if bool(n[2]) else _mat_rede_plano
	_anel.visible = tipo() == "muro" or tipo() == "portao"
	var postos: Array[Predio] = []
	if _anel.visible:
		postos = base.postos()
	while _aneis_posto.size() < postos.size():
		var mi := MeshInstance3D.new()
		var tp := TorusMesh.new()
		tp.inner_radius = Num.POSTO_MURO - 0.25
		tp.outer_radius = Num.POSTO_MURO + 0.25
		tp.rings = 64
		mi.mesh = tp
		mi.material_override = _anel.material_override
		mi.top_level = true
		add_child(mi)
		_aneis_posto.append(mi)
	for k in _aneis_posto.size():
		_aneis_posto[k].visible = k < postos.size()
		if k < postos.size():
			_aneis_posto[k].global_position = postos[k].centro() + Vector3(0, 0.3, 0)


func _mover(d: float) -> void:
	var mov := Input.get_vector("esquerda", "direita", "frente", "tras")
	var olhar := Input.get_vector("olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo")
	if mov.length() > 0.2 and Input.get_connected_joypads().size() > 0 and Botoes.controle:
		usando_mouse = false
	if Input.is_physical_key_pressed(KEY_Q):
		olhar.x -= 1.0
	if Input.is_physical_key_pressed(KEY_E):
		olhar.x += 1.0
	yaw -= olhar.x * 1.8 * CameraVoo.fator_sens * d
	dist = clampf(dist * (1.0 + olhar.y * 1.2 * d), DIST_MIN, DIST_MAX)
	var frente := Vector3(-sin(yaw), 0, -cos(yaw))
	var lado := Vector3(cos(yaw), 0, -sin(yaw))
	foco += (lado * mov.x - frente * mov.y) * dist * 1.1 * d
	# a visão do drone fica no território da base (doc §37): além dele não se constrói
	var r := Vector2(foco.x, foco.z).length()
	var lim := Num.TERRITORIO - 10.0
	if r > lim:
		foco.x *= lim / r
		foco.z *= lim / r
	foco.y = lerpf(foco.y, base.altura(foco.x, foco.z), minf(1.0, d * 4.0))
	var atras := Vector3(sin(yaw), 0, cos(yaw))
	cam.global_position = foco + atras * dist * 0.55 + Vector3.UP * dist * 0.85
	cam.look_at(foco, Vector3.UP)


## Onde o cursor bate no chão: o mouse (num raio da câmera) ou o meio da tela.
func _cursor() -> void:
	if not usando_mouse or DisplayServer.get_name() == "headless":
		cursor = foco
		return
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var n := cam.project_ray_normal(mp)
	var t := 0.0
	var antes := 0.0
	var achou := false
	while t < 800.0:
		var p := o + n * t
		if p.y <= base.altura(p.x, p.z):
			achou = true
			break
		antes = t
		t += 2.0
	if not achou:
		cursor = foco
		return
	var a := antes
	var b := t
	for k in 10:
		var m := (a + b) * 0.5
		var p := o + n * m
		if p.y <= base.altura(p.x, p.z):
			b = m
		else:
			a = m
	cursor = o + n * b


func tipo() -> String:
	return OPCOES[escolha]


## O nome de uma carta.
static func titulo(t: String) -> String:
	match t:
		"reciclar":
			return "Reciclar"
		"consertar":
			return "Consertar"
		"coletor":
			return "Coletor"
		"tropa":
			return "Tropa"
		"maquina":
			return "Máquina"
	return String(Num.PREDIOS[t]["nome"])


## A máquina que a carta Máquina mostra agora (doc §80): a que o jogador escolheu com R / △, se ainda está à venda;
## senão a primeira com o projeto aberto (no começo, o leve). "" com todas compradas.
func maquina_escolhida() -> String:
	var l: Array[String] = jogo.linhas_maquina()
	if l.is_empty():
		return ""
	if maquina_vez in l:
		return maquina_vez
	for t in l:
		if jogo.maquina_aberta(t):
			return t
	return l[0]


## R / △ na carta Máquina: a próxima linha (a da fila, o caça).
func trocar_maquina() -> void:
	var l: Array[String] = jogo.linhas_maquina()
	if l.size() < 2:
		return
	maquina_vez = l[(l.find(maquina_escolhida()) + 1) % l.size()]
	avisar("máquina: %s" % nome_maquina(maquina_vez))


## O nome da máquina `t` na tela ("mecha leve", "caça").
static func nome_maquina(t: String) -> String:
	return String(Num.PROJETOS[t]["titulo"]).to_lower()


## Uma carta do menu está fechada (o prédio pede um projeto que ainda não saiu).
func fechada(i: int) -> bool:
	var t: String = OPCOES[i]
	if t == "maquina":
		var esc := maquina_escolhida()
		return esc != "" and not jogo.maquina_aberta(esc)
	if t == "coletor" or t == "reciclar" or t == "tropa" or t == "consertar":
		return false
	return Num.PREDIOS[t].has("projeto") and not partida.pesquisa.aberto(String(Num.PREDIOS[t]["projeto"]))


## O preço de uma carta (a reciclagem não custa; o conserto depende do estrago).
static func preco(t: String) -> int:
	if t == "reciclar" or t == "tropa" or t == "consertar" or t == "maquina":
		return 0
	return Num.COLETOR_CUSTO if t == "coletor" else int(Num.PREDIOS[t]["custo"])


## Calcula o que o clique poria agora (células, se cabem, custo, motivo) e desenha os fantasmas.
func _previa() -> void:
	var c := base.cel(cursor)
	em_cima = base.predio_em(c)
	_celulas.clear()
	_boas.clear()
	motivo = ""
	custo = 0
	quantos = 0
	var t := tipo()
	if t == "reciclar":
		_previa_reciclar(c)
		return
	_realcar([])
	if t == "tropa":
		if em_cima and (em_cima.caido or not em_cima.pronto):
			em_cima = null
		soldado_cursor = _soldado_perto(cursor)
		if soldado_cursor:
			em_cima = null
		for k in range(escolhidos.size() - 1, -1, -1):
			if not is_instance_valid(escolhidos[k]) or escolhidos[k].morto:
				escolhidos.remove_at(k)
		_fantasmas_desenhar()
		return
	soldado_cursor = null
	if t == "maquina":
		var prox: String = maquina_escolhida()
		custo = int(Num.MAQUINA_CUSTO[prox]["metal"]) if prox != "" else 0
		motivo = "o drone está montando o %s" % base.maquina_obra.nome if is_instance_valid(base.maquina_obra) else jogo.falta_maquina(prox)
		_fantasmas_desenhar()
		return
	if t == "consertar":
		custo = base.custo_conserto()
		if not base.consertando:
			if custo <= 0:
				motivo = "a base não tem estragos"
			elif partida.metal <= 0:
				motivo = "sem metal para consertar"
		_fantasmas_desenhar()
		return
	match t:
		"muro":
			_tam = Vector2i.ONE
			var de := muro_de if muro_de.x >= 0 else c
			var linha := Base.linha(de, c)
			if linha.size() > Num.MURO_MAX:
				linha = linha.slice(0, Num.MURO_MAX)
			for k in linha:
				_celulas.append(k)
				var boa := base.cabe("muro", k, Vector2i.ONE) == ""
				_boas.append(boa)
				if boa:
					quantos += 1
			custo = quantos * int(Num.PREDIOS["muro"]["custo"])
			if quantos == 0:
				motivo = base.cabe("muro", c, Vector2i.ONE)
		"geotermico":
			_tam = Vector2i(2, 2)
			var fs := base.fissura_perto(cursor, 8.0)
			if fs.is_empty():
				motivo = base.cabe("geotermico", Vector2i(-99, -99), _tam) if not partida.pesquisa.aberto("geotermico") else "aponte uma fissura (as rachaduras acesas)"
			else:
				var c0: Vector2i = fs["cel"]
				_celulas.append(c0)
				motivo = base.cabe("geotermico", c0, _tam)
				_boas.append(motivo == "")
			custo = int(Num.PREDIOS["geotermico"]["custo"])
		"coletor":
			custo = Num.COLETOR_CUSTO
		"extrator":
			_tam = Vector2i(2, 2)
			var jz := base.jazida_perto(cursor, 8.0)
			if jz.is_empty():
				motivo = "aponte uma jazida (os cristais azuis)"
			else:
				var c0: Vector2i = jz["cel"]
				_celulas.append(c0)
				motivo = base.cabe("extrator", c0, _tam)
				_boas.append(motivo == "")
			custo = int(Num.PREDIOS["extrator"]["custo"])
		_:
			_tam = Vector2i(int(Num.PREDIOS[t]["tam"].x), int(Num.PREDIOS[t]["tam"].y))
			if girado:
				_tam = Vector2i(_tam.y, _tam.x)
			var c0 := c - Vector2i(_tam.x / 2, _tam.y / 2)
			_celulas.append(c0)
			motivo = base.cabe(t, c0, _tam)
			_boas.append(motivo == "")
			custo = int(Num.PREDIOS[t]["custo"])
	if motivo == "" and custo > partida.metal:
		motivo = "falta metal (%d)" % custo
	_fantasmas_desenhar()


## Um texto que sobe de um ponto do mundo e some (o metal que voltou).
func flutuar(onde: Vector3, texto: String) -> void:
	flutuantes.append({"pos": onde, "texto": texto, "t": 0.0})


## A reciclagem: o prédio sob o cursor, ou todos os do retângulo que se arrasta, ficam laranja; `volta` é o metal
## que eles devolvem.
func _previa_reciclar(c: Vector2i) -> void:
	_tam = Vector2i.ONE
	var a := recicla_de if recicla_de.x >= 0 else c
	var b := c
	b.x = clampi(b.x, a.x - RECICLA_LADO + 1, a.x + RECICLA_LADO - 1)
	b.y = clampi(b.y, a.y - RECICLA_LADO + 1, a.y + RECICLA_LADO - 1)
	var lista: Array[Predio] = []
	var tocou_modulo := false
	var no_menu := sobre_cartas and recicla_de.x < 0  # o mouse está nas cartas: nada marcado
	for j in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		if no_menu:
			break
		for i in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			var p := base.predio_em(Vector2i(i, j))
			if p == null or p.caido:
				continue
			if p == base.modulo:
				tocou_modulo = true
			elif not lista.has(p):
				lista.append(p)
	selecao = lista
	volta = 0
	for p in lista:
		volta += base.volta_de(p)
	if lista.is_empty():
		motivo = "o módulo não se recicla" if tocou_modulo else "aponte um prédio (ou arraste uma área)"
	_realcar(lista)
	# o retângulo arrastado, rente ao chão
	if recicla_de.x >= 0 and a != b:
		_celulas.append(Vector2i(mini(a.x, b.x), mini(a.y, b.y)))
		_boas.append(true)
		_tam = Vector2i(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1)
	_fantasmas_desenhar()


## Marca os prédios de `lista` com o laranja da reciclagem e tira a marca dos outros.
func _realcar(lista: Array[Predio]) -> void:
	for p in _realcados:
		if is_instance_valid(p) and not lista.has(p):
			p.realcar(null)
	for p in lista:
		p.realcar(_mat_recicla)  # todo quadro: o muro vizinho que se refaz perde a marca
	_realcados = lista.duplicate()


func _fantasmas_desenhar() -> void:
	while _fantasmas.size() < maxi(_celulas.size(), 1):
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.top_level = true
		add_child(mi)
		_fantasmas.append(mi)
	for k in _fantasmas.size():
		var f := _fantasmas[k]
		if k >= _celulas.size():
			f.visible = false
			continue
		f.visible = not sobre_cartas
		var alto := 3.0 if tipo() == "muro" else (3.6 if tipo() != "extrator" and tipo() != "geotermico" else 2.0)
		if tipo() == "reciclar":
			alto = 0.12
		(f.mesh as BoxMesh).size = Vector3(_tam.x * Num.CELULA - 0.1, alto, _tam.y * Num.CELULA - 0.1)
		f.global_position = base.meio(_celulas[k], _tam) + Vector3(0, alto * 0.5 + (0.25 if tipo() == "reciclar" else 0.0), 0)
		if tipo() == "reciclar":
			f.material_override = _mat_area
		else:
			f.material_override = _mat_ok if (_boas[k] and motivo == "") else _mat_nao


func avisar(texto: String) -> void:
	mensagem = texto
	mensagem_t = 2.5


# ---------------------------------------------------------------- entrada

func _unhandled_input(ev: InputEvent) -> void:
	if not ativa:
		return
	if mapa.aberto:
		_entrada_mapa(ev)
		get_viewport().set_input_as_handled()
		return
	if ev.is_action_pressed("drone") or ev.is_action_pressed("menu"):
		fechar()
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventMouseMotion:
		usando_mouse = true
		return
	var mb := ev as InputEventMouseButton
	if mb:
		if mb.pressed:
			match mb.button_index:
				MOUSE_BUTTON_LEFT:
					usando_mouse = true
					var carta := _painel.carta_em(mb.position)
					if carta >= 0 and carta == escolha and (tipo() == "consertar" or tipo() == "maquina"):
						_apertar()  # as cartas Consertar e Máquina, já escolhidas, funcionam como botão
					elif carta >= 0:
						_escolher(carta)
					else:
						_apertar()
				MOUSE_BUTTON_RIGHT:
					_cancelar()
				MOUSE_BUTTON_WHEEL_UP:
					dist = clampf(dist * 0.88, DIST_MIN, DIST_MAX)
				MOUSE_BUTTON_WHEEL_DOWN:
					dist = clampf(dist * 1.14, DIST_MIN, DIST_MAX)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_soltar()
		get_viewport().set_input_as_handled()
		return
	var jb := ev as InputEventJoypadButton
	if jb:
		usando_mouse = false
		if not jb.pressed:
			if jb.button_index == JOY_BUTTON_A:
				_soltar()
			get_viewport().set_input_as_handled()
			return
		match jb.button_index:
			JOY_BUTTON_A:
				_apertar()
			JOY_BUTTON_B:
				_cancelar()
			JOY_BUTTON_Y:
				if tipo() == "tropa":
					_ordem(Tropa.Ordem.SEGUIR)
				elif tipo() == "maquina":
					trocar_maquina()
				else:
					girado = not girado
			JOY_BUTTON_X:
				_alternar_reciclar()
			JOY_BUTTON_RIGHT_STICK:
				abrir_mapa()
			JOY_BUTTON_LEFT_SHOULDER:
				_escolher(escolha - 1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_escolher(escolha + 1)
			JOY_BUTTON_DPAD_UP:
				_consertar()
			JOY_BUTTON_DPAD_RIGHT:
				_antecipar()
			JOY_BUTTON_DPAD_LEFT:
				_recolher()
			JOY_BUTTON_DPAD_DOWN:
				if tipo() == "tropa":
					_ordem(Tropa.Ordem.BASE)
				else:
					_escolher(OPCOES.find("tropa"))
		get_viewport().set_input_as_handled()
		return
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo:
		match k.physical_keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
				_escolher(TECLAS.find(str(k.physical_keycode - KEY_0)))
			KEY_MINUS:
				_escolher(TECLAS.find("-"))
			KEY_EQUAL:
				_escolher(TECLAS.find("="))
			KEY_BRACKETLEFT:
				_escolher(TECLAS.find("["))
			KEY_BRACKETRIGHT:
				_escolher(TECLAS.find("]"))
			KEY_T:
				_escolher(OPCOES.find("tropa"))
			KEY_Y:
				_escolher(OPCOES.find("antiaerea"))
			KEY_U:
				_escolher(OPCOES.find("sensor"))
			KEY_I:
				_escolher(OPCOES.find("torre_pesada"))
			KEY_G:
				_escolher(OPCOES.find("maquina"))
			KEY_V:
				if tipo() == "tropa":
					_ordem(Tropa.Ordem.BASE)
			KEY_TAB:
				_escolher(escolha + (-1 if k.shift_pressed else 1))
			KEY_R:
				if tipo() == "tropa":
					_ordem(Tropa.Ordem.SEGUIR)
				elif tipo() == "maquina":
					trocar_maquina()
				else:
					girado = not girado
			KEY_X, KEY_DELETE, KEY_BACKSPACE:
				_alternar_reciclar()
			KEY_F:
				_consertar()
			KEY_K:
				abrir_mapa()
			KEY_H:
				_antecipar()
			KEY_C:
				_recolher()
			KEY_ENTER, KEY_SPACE:
				_apertar()
				_soltar()
			_:
				return
		get_viewport().set_input_as_handled()


## O botão de pôr apertado: põe o prédio, ou, na reciclagem, começa o retângulo; na carta Tropa, dá a ordem; na
## carta Consertar, manda o drone consertar (ou, se ele já está consertando, faz ele parar).
func _apertar() -> void:
	if tipo() == "tropa":
		_ordem_aqui()
		return
	if tipo() == "maquina":
		_comprar_maquina()
		return
	if tipo() == "consertar":
		if base.consertando:
			var gasto := base.conserto_gasto
			base.parar_conserto()
			avisar("o drone parou o conserto (gastou %d de metal; faltam %d)" % [gasto, base.custo_conserto()])
		else:
			_consertar()
		return
	if tipo() == "reciclar":
		recicla_de = base.cel(cursor)
		return
	_por()


## O botão de pôr solto: na reciclagem, recicla o que está marcado.
func _soltar() -> void:
	if tipo() != "reciclar" or recicla_de.x < 0:
		return
	_previa()
	_reciclar()
	recicla_de = Vector2i(-1, -1)


func _escolher(i: int) -> void:
	if ativa and posmod(i, OPCOES.size()) != escolha:
		Som.ui("ui_clique", -14.0)  # doc §117
	escolha = posmod(i, OPCOES.size())
	escolhidos.clear()
	muro_de = Vector2i(-1, -1)
	recicla_de = Vector2i(-1, -1)
	if tipo() != "reciclar":
		_antes = escolha


## X (ou quadrado) entra na reciclagem e, de novo, volta ao prédio de antes. Na carta Tropa com robôs escolhidos,
## solta a guarda deles (doc §114).
func _alternar_reciclar() -> void:
	if tipo() == "tropa" and not escolhidos.is_empty():
		var n := base.tropa.soltar_guarda(escolhidos) if base.tropa else 0
		avisar("%s para a ordem da tropa" % ("voltam" if n != 1 else "volta") if n > 0 else "nenhum dos escolhidos estava de guarda")
		escolhidos.clear()
		return
	if tipo() == "reciclar":
		_escolher(_antes)
	else:
		_escolher(OPCOES.find("reciclar"))


func _cancelar() -> void:
	if tipo() == "tropa" and not escolhidos.is_empty():
		escolhidos.clear()
		avisar("escolha desfeita")
		return
	if muro_de.x >= 0:
		muro_de = Vector2i(-1, -1)
	elif recicla_de.x >= 0:
		recicla_de = Vector2i(-1, -1)
	elif tipo() == "reciclar":
		_escolher(_antes)


## Gastar a ponto de não sobrar metal para um corpo novo pede um segundo aperto (doc §16).
func _reserva_ok(gasto: int) -> bool:
	var corpo := Montagem.corpo_custo()
	if partida.metal >= corpo and partida.metal - gasto < corpo and confirmar_t <= 0.0:
		confirmar_t = 3.0
		avisar("isso deixa menos de %d de metal, o preço de um corpo novo: aperte de novo para confirmar" % corpo)
		return false
	confirmar_t = 0.0
	return true


func _por() -> void:
	var t := tipo()
	if t == "muro" and muro_de.x < 0:
		muro_de = base.cel(cursor)
		return
	if motivo != "":
		Som.ui("ui_negado", -10.0)  # a carta negada (doc §117)
		avisar(motivo)
		return
	if not _reserva_ok(custo):
		return
	match t:
		"muro":
			var ultimo := muro_de
			for k in _celulas.size():
				if _boas[k] and base.colocar("muro", _celulas[k], Vector2i.ONE):
					ultimo = _celulas[k]
			muro_de = _celulas[_celulas.size() - 1] if not _celulas.is_empty() else ultimo  # a linha continua daqui
		"coletor":
			var erro := base.pedir_coletor()
			avisar(erro if erro != "" else "o módulo vai imprimir um coletor (%d s)" % int(Num.COLETOR_OBRA))
		_:
			base.colocar(t, _celulas[0], _tam)


## Recicla a seleção: cada prédio sai da base, desmonta na hora e o metal volta (doc §33).
func _reciclar() -> void:
	if selecao.is_empty():
		if motivo != "":
			avisar(motivo)
		return
	var total := 0
	var n := 0
	var nome := ""
	for p in selecao:
		if not is_instance_valid(p) or p.caido:
			continue
		var v := base.demolir(p)
		total += v
		n += 1
		nome = p.nome().to_lower()
		flutuar(p.centro() + Vector3(0, 3.0 + p.tam.x * 0.5, 0), "+%d" % v)
	selecao.clear()
	_realcados.clear()
	em_cima = null
	if n == 1:
		avisar("%s reciclado: +%d de metal" % [nome, total])
	elif n > 1:
		avisar("%d prédios reciclados: +%d de metal" % [n, total])


## A carta Tropa: o clique num robô escolhe ele (doc §114); com robôs escolhidos, o clique marca o posto de guarda
## deles; sem, o clique num prédio pronto manda defender ele, e no chão, segurar ali.
func _ordem_aqui() -> void:
	var tropa: Tropa = base.tropa
	if tropa == null or tropa.vivos().is_empty():
		avisar("sem tropa: a fábrica de combate faz os robôs")
		return
	if soldado_cursor and is_instance_valid(soldado_cursor):
		if escolhidos.has(soldado_cursor):
			escolhidos.erase(soldado_cursor)
		else:
			escolhidos.append(soldado_cursor)
		avisar("%d %s: clique no chão marca o posto de guarda" % [escolhidos.size(), "escolhido" if escolhidos.size() == 1 else "escolhidos"]
				if not escolhidos.is_empty() else "escolha desfeita")
		Som.toque3d(self, "marcar", cursor, -10.0, 20.0, 400.0)
		return
	if not escolhidos.is_empty():
		var onde := cursor
		onde.y = base.altura(onde.x, onde.z)
		var n := tropa.guardar(escolhidos, onde)
		avisar("%s de guarda ali" % ("1 robô fica" if n == 1 else "%d robôs ficam" % n))
		escolhidos.clear()
		Som.toque3d(self, "marcar", cursor, -8.0, 20.0, 400.0)
		return
	if em_cima and is_instance_valid(em_cima) and em_cima.pronto and not em_cima.caido:
		tropa.mandar(Tropa.Ordem.DEFENDER, em_cima.centro(), em_cima)
		avisar("a tropa vai defender %s" % em_cima.nome().to_lower())
	else:
		var onde := cursor
		onde.y = base.altura(onde.x, onde.z)
		tropa.mandar(Tropa.Ordem.SEGURAR, onde)
		avisar("a tropa vai segurar ali")
	Som.toque3d(self, "marcar", cursor, -8.0, 20.0, 400.0)


## O robô da tropa (vivo) mais perto de `p` no chão, se estiver perto o bastante para o clique (mais folga com o
## drone mais alto).
func _soldado_perto(p: Vector3) -> Soldado:
	var tropa: Tropa = base.tropa
	if tropa == null:
		return null
	var raio := 1.6 + dist * 0.025
	var melhor: Soldado = null
	var md := raio * raio
	for s in tropa.vivos():
		var d := Vector2(s.global_position.x - p.x, s.global_position.z - p.z).length_squared()
		if d < md:
			md = d
			melhor = s
	return melhor


func _ordem(o: int) -> void:
	escolhidos.clear()
	var tropa: Tropa = base.tropa
	if tropa == null or tropa.vivos().is_empty():
		avisar("sem tropa: a fábrica de combate faz os robôs")
		return
	var robo: Node3D = jogo.get("armadura")
	tropa.mandar(o, robo.global_position if robo else Vector3.ZERO)
	avisar("a tropa vai seguir o robô" if o == Tropa.Ordem.SEGUIR else "a tropa volta para a base (sem parar para lutar)")


## O drone sai consertando tudo (doc §51): voa de prédio em prédio e paga o conserto aos poucos. Obra nova passa
## na frente; depois ele volta aos consertos.
## A carta Máquina (doc §71): paga a máquina escolhida (a próxima da fila ou o caça; doc §80), e o drone
## vai construir na vaga.
func _comprar_maquina() -> void:
	var prox: String = maquina_escolhida()
	if is_instance_valid(base.maquina_obra):
		avisar("o drone já está montando o %s (%d%%)" % [base.maquina_obra.nome, roundi(base.maquina_obra.obra * 100.0)])
		return
	var motivo_m: String = jogo.comprar_maquina(prox)
	if motivo_m != "":
		avisar(motivo_m)
	else:
		avisar("o drone vai construir o %s na vaga (uns %d s)" % [nome_maquina(prox), int(Num.MAQUINA_OBRA)])


func _consertar() -> void:
	if base.consertando:
		avisar("o drone já está consertando (faltam %d de metal) · a carta Consertar faz ele parar" % base.custo_conserto())
		return
	var falta := base.custo_conserto()
	var motivo := base.pedir_conserto()
	if motivo != "":
		avisar(motivo)
	else:
		avisar("o drone saiu consertando (uns %d de metal)" % falta)


## Abre a tela do mapa do planeta por cima da visão (doc §108, a G8): K, ou R3 no controle.
func abrir_mapa() -> void:
	muro_de = Vector2i(-1, -1)
	recicla_de = Vector2i(-1, -1)
	mapa.abrir()


## Com o mapa aberto, ele fica com a entrada toda: o clique (ou ✕) marca, o botão direito (ou □) tira a marca, K,
## Esc, ○ ou R3 voltam à visão do drone e M (ou Create) volta direto ao robô.
func _entrada_mapa(ev: InputEvent) -> void:
	if ev.is_action_pressed("drone"):
		fechar()
		return
	if ev.is_action_pressed("menu"):
		mapa.fechar()
		return
	var mb := ev as InputEventMouseButton
	if mb:
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			mapa.usando_mouse = true
			mapa.marcar()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			mapa.tirar_marca()
		return
	var jb := ev as InputEventJoypadButton
	if jb:
		if jb.pressed:
			match jb.button_index:
				JOY_BUTTON_A:
					mapa.marcar()
				JOY_BUTTON_X:
					mapa.tirar_marca()
				JOY_BUTTON_B, JOY_BUTTON_RIGHT_STICK:
					mapa.fechar()
		return
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_K:
		mapa.fechar()


func _antecipar() -> void:
	if partida.fase == Partida.Fase.CALMA:
		partida.antecipar()
		avisar("a sirene vai tocar")


func _recolher() -> void:
	base.recolher_na_sirene = not base.recolher_na_sirene
	avisar("coletores voltam na sirene" if base.recolher_na_sirene else "coletores trabalham até a horda sair (a aposta)")


## O painel da visão do drone: a fileira de cartas embaixo (doc §33), o quadro da carta apontada, as dicas, o
## custo junto do cursor, o metal que volta da reciclagem e as barras de vida dos prédios feridos e das obras.
class PainelDrone:
	extends Control

	const AZUL := Color(0.4, 0.85, 1.0)
	const LARANJA := Color(1.0, 0.55, 0.18)
	const VERDE := Color(0.55, 1.0, 0.6)
	const AMARELO := Color(1.0, 0.86, 0.3)  # a guarda da tropa (doc §114)
	const ERGUE := 7.0  # quanto a carta escolhida sobe
	const DICAS_MARGEM := 270.0  # as dicas não entram nas colunas da tela do jogo (o metal, o módulo)

	var vista: VistaDrone
	var _fonte: Font
	var _cartas: Array[Rect2] = []  # onde cada carta foi desenhada no último quadro
	var _z := 1.0  # o tamanho da letra e das cartas: cresce em tela pequena (doc §35)
	var _estreita := false  # a fileira de cartas encolhida para caber (o texto da tela maior, doc §91)

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fonte = ThemeDB.fallback_font

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	## A carta no ponto `p` da tela (-1: nenhuma).
	func carta_em(p: Vector2) -> int:
		for k in _cartas.size():
			if _cartas[k].grow(3.0).has_point(p):
				return k
		return -1

	func _texto(p: Vector2, t: String, tam: int, cor: Color, meio := false) -> void:
		if meio:
			p.x -= _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5
		draw_string_outline(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.7 * cor.a))
		draw_string(_fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

	func _largura(t: String, tam: int) -> float:
		return _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x

	## O maior tamanho de letra (até `tam` vezes o fator) em que `t` cabe em `w`, sem descer de `tam` - 2.
	func _cabe_em(t: String, w: float, tam: int) -> int:
		var n := _px(tam)
		while n > tam - 2 and _largura(t, n) > w:
			n -= 1
		return n

	## `t` em linhas de até `w` de largura, quebrando nos " · ".
	func _quebrar(t: String, w: float, tam: int) -> PackedStringArray:
		var linhas := PackedStringArray()
		var atual := ""
		for parte in t.split(" · "):
			var junta := parte if atual == "" else atual + " · " + parte
			if atual != "" and _largura(junta, tam) > w:
				linhas.append(atual)
				atual = parte
			else:
				atual = junta
		if atual != "":
			linhas.append(atual)
		return linhas

	## Na largura da tela, com margem.
	func _cabe(t: String, tam: int) -> int:
		return _cabe_em(t, size.x - 40.0, tam)

	func _caixa(r: Rect2, fundo: Color, borda := Color(0, 0, 0, 0), grossa := 0, raio := 6) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = fundo
		sb.set_corner_radius_all(raio)
		if grossa > 0:
			sb.border_color = borda
			sb.set_border_width_all(grossa)
		draw_style_box(sb, r)

	## Em tela pequena (menos de 900 linhas, contadas em pontos, não em pixels de tela retina) o jogo encolhe o
	## desenho todo; a letra e as cartas crescem de volta uma parte, para não ficarem miúdas (doc §35).
	func _letra() -> float:
		var linhas := float(get_window().size.y) / maxf(DisplayServer.screen_get_scale(), 1.0)
		if linhas <= 0.0 or size.y <= 0.0:
			return 1.0
		return clampf(lerpf(1.0, size.y / linhas, 0.75), 1.0, 1.3)

	func _px(n: float) -> int:
		return roundi(n * _z)

	func _draw() -> void:
		if vista == null or not vista.ativa:
			return
		_z = _letra()
		var b := vista.base
		var cam := vista.cam
		# as barras dos prédios feridos e das obras
		for p in b.predios:
			if not is_instance_valid(p) or p.caido:
				continue
			var mostra := not p.pronto or p.vida < p.vida_max - 0.5
			if not mostra:
				continue
			var onde := p.centro() + Vector3(0, 4.2, 0)
			if cam.is_position_behind(onde):
				continue
			var s := cam.unproject_position(onde)
			var w := 26.0 + p.tam.x * 6.0
			var f := p.obra if not p.pronto else p.vida / p.vida_max
			var cor := AZUL if not p.pronto else Color(1, 0.25, 0.2).lerp(Color(0.4, 1.0, 0.5), f)
			draw_rect(Rect2(s - Vector2(w * 0.5, 3), Vector2(w, 6)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(s - Vector2(w * 0.5, 3), Vector2(w * f, 6)), cor)
		# os prédios parados (fora da rede ou sem energia)
		for p in b.predios:
			if not is_instance_valid(p) or p.caido or not p.pronto or p.fator > 0.0 or Num.SEM_REDE.has(p.tipo):
				continue
			if int(Num.PREDIOS[p.tipo].get("energia", 0)) >= 0:
				continue
			var onde := p.centro() + Vector3(0, 5.0, 0)
			if cam.is_position_behind(onde):
				continue
			_texto(cam.unproject_position(onde), "sem energia" if p.na_rede else "fora da rede", HudTeste.TEXTO_MIN, Color(1.0, 0.35, 0.25, 0.95), true)
		# as jazidas: quanto metal resta
		for j in b.jazidas:
			var onde: Vector3 = j["pos"] + Vector3(0, 2.5, 0)
			if cam.is_position_behind(onde):
				continue
			var s := cam.unproject_position(onde)
			if Rect2(Vector2.ZERO, size).has_point(s):
				# o teor (doc §72): as de longe rendem mais depressa
				var teor := float(j.get("teor", 1.0))
				var rotulo := "%d" % int(j["estoque"]) if teor < 1.01 else "%d · ×%s" % [int(j["estoque"]), String.num(teor, 2).trim_suffix("0")]
				_texto(s, rotulo, HudTeste.TEXTO_MIN, Color(0.6, 0.85, 1.0, 0.9), true)
		# o metal que voltou da reciclagem, subindo
		for f in vista.flutuantes:
			var t := float(f["t"])
			var onde: Vector3 = f["pos"] + Vector3(0, t * 1.8, 0)
			if cam.is_position_behind(onde):
				continue
			var a := 1.0 - smoothstep(1.0, 1.8, t)
			_texto(cam.unproject_position(onde), String(f["texto"]), 20, Color(1.0, 0.78, 0.35, a), true)
		_tropa()
		_cursor_texto()
		_menu()
		# as dicas em cima
		var partida := vista.partida
		var cole := "voltam na sirene" if b.recolher_na_sirene else "trabalham até a horda sair"
		var dicas := ""
		if vista.tipo() == "tropa" and not vista.escolhidos.is_empty():
			if Botoes.controle:
				dicas = "✕ no chão: posto de guarda · ✕ num robô: escolhe ou tira · □ soltam a guarda · ○ desfaz a escolha"
			else:
				dicas = "clique no chão: posto de guarda · clique num robô: escolhe ou tira · X soltam a guarda · botão direito desfaz a escolha"
		elif vista.tipo() == "tropa":
			if Botoes.controle:
				dicas = "✕ no chão: segura ali · ✕ num prédio: defende · ✕ num robô: escolhe para a guarda · △ segue o robô · ↓ volta à base · L1/R1 escolhem"
			else:
				dicas = "clique no chão: segura ali · clique num prédio: defende · clique num robô: escolhe para a guarda · R segue o robô · V volta à base · T, Tab ou a carta escolhem"
		elif Botoes.controle:
			dicas = "✕ põe · ○ cancela · △ gira · □ recicla · L1/R1 escolhem · ↑ drone conserta (%d) · ← coletores: %s" % [b.custo_conserto(), cole]
			if partida.fase == Partida.Fase.CALMA:
				dicas += " · → chama a horda agora"
		else:
			dicas = "clique põe · botão direito cancela · 1-0, Tab ou a carta escolhem · R gira · X recicla · F drone conserta (%d) · C coletores: %s" % [b.custo_conserto(), cole]
			if partida.fase == Partida.Fase.CALMA:
				dicas += " · H chama a horda agora"
		var volta := "Create" if Botoes.controle else "M"
		# na calma o tempo corre normal; na sirene e na horda, devagar (doc §96, a E6)
		var ritmo := "o tempo corre normal" if vista.tempo() >= 1.0 else "o tempo corre a %d%%" % roundi(vista.tempo() * 100.0)
		# entre as colunas da tela do jogo (o metal à esquerda, o módulo à direita): com o texto maior (doc §91), em duas
		var tam_d := _px(16)  # (doc §100, a G1: nada da tela abaixo de 16 px; a fileira das cartas fica para a G6)
		var linhas_d := _quebrar(dicas, size.x - 2.0 * DICAS_MARGEM, tam_d)
		# a faixa escura atrás do título e das dicas (doc §107, a G10): antes as barras de vida dos prédios cruzavam o texto
		# (só da largura do texto: mais larga, ela cobria a coluna da esquerda da tela do jogo)
		var titulo_d := "VISÃO DO DRONE · %s · %s volta para o robô · %s abre o mapa" % [ritmo, volta, "R3" if Botoes.controle else "K"]
		var larg_d := _fonte.get_string_size(titulo_d, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(17)).x
		for linha in linhas_d:
			larg_d = maxf(larg_d, _fonte.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, mini(tam_d, _cabe(linha, 14))).x)
		larg_d = minf(larg_d + 28.0, size.x - 2.0 * DICAS_MARGEM + 28.0)
		var faixa := Rect2(Vector2(size.x * 0.5 - larg_d * 0.5, 98.0 - 21.0 * _z), Vector2(larg_d, (30.0 + 20.0 * linhas_d.size()) * _z + 4.0))
		draw_rect(faixa, Color(0.02, 0.03, 0.04, 0.6))
		draw_rect(Rect2(faixa.position + Vector2(0, faixa.size.y - 1.0), Vector2(faixa.size.x, 1.0)), Color(0.5, 0.9, 1.0, 0.25))
		_texto(Vector2(size.x * 0.5, 98.0), titulo_d, _px(17), Color(0.5, 0.9, 1.0, 0.95), true)
		var y_d := 98.0 + 22.0 * _z
		for linha in linhas_d:
			_texto(Vector2(size.x * 0.5, y_d), linha, mini(tam_d, _cabe(linha, 14)), Color(1, 1, 1, 0.75), true)
			y_d += 20.0 * _z
		if vista.mensagem_t > 0.0:
			_texto(Vector2(size.x * 0.5, size.y * 0.3), vista.mensagem, 20, Color(1.0, 0.8, 0.5, minf(1.0, vista.mensagem_t)), true)

	## Junto do cursor: o que vai sair e quanto custa (ou o que volta, na reciclagem), ou por que não dá.
	func _cursor_texto() -> void:
		var cam := vista.cam
		if vista.sobre_cartas or cam.is_position_behind(vista.cursor):
			return  # o mouse no menu, ou o primeiro quadro, antes de a câmera ir para o lugar
		var sc := cam.unproject_position(vista.cursor)
		var t := vista.tipo()
		var linha := ""
		var cor := Color(1, 1, 1, 0.95)
		if t == "reciclar":
			cor = Color(1.0, 0.75, 0.45)
			if vista.selecao.size() == 1:
				linha = "reciclar %s · volta %d de metal" % [vista.selecao[0].nome().to_lower(), vista.volta]
			elif vista.selecao.size() > 1:
				linha = "reciclar %d prédios · volta %d de metal" % [vista.selecao.size(), vista.volta]
			else:
				linha = "reciclar: aponte um prédio ou arraste uma área"
		elif t == "muro":
			if vista.muro_de.x < 0:
				linha = "muro: clique no começo da linha"
			else:
				linha = "muro × %d · %d de metal" % [vista.quantos, vista.custo]
		elif t == "coletor":
			linha = "coletor · %d de metal (o módulo imprime)" % vista.custo
		elif t == "consertar":
			cor = VERDE
			if vista.base.consertando:
				linha = "clique para o conserto · faltam %d de metal" % vista.custo if vista.usando_mouse else "✕ para o conserto · faltam %d de metal" % vista.custo
			elif vista.custo > 0:
				linha = "clique manda o drone consertar · uns %d de metal" % vista.custo if vista.usando_mouse else "✕ manda o drone consertar · uns %d de metal" % vista.custo
			else:
				linha = "consertar"
		elif t == "maquina":
			cor = AZUL
			var prox: String = vista.maquina_escolhida()
			if is_instance_valid(vista.base.maquina_obra):
				linha = "o drone monta o %s" % vista.base.maquina_obra.nome
			elif prox == "":
				linha = "todas as máquinas já foram construídas"
			else:
				var c: Dictionary = Num.MAQUINA_CUSTO[prox]
				linha = "%s manda o drone construir o %s · %d de metal e %d de biomassa" % ["clique" if vista.usando_mouse else "✕", VistaDrone.nome_maquina(prox), int(c["metal"]), int(c["bio"])]
		elif t == "tropa":
			cor = Color(0.6, 1.0, 0.65)
			var p0 := vista.em_cima
			if vista.soldado_cursor:
				linha = "tirar da escolha" if vista.escolhidos.has(vista.soldado_cursor) else "escolher este robô"
				if vista.soldado_cursor.guarda.is_finite():
					linha += " (de guarda)"
			elif not vista.escolhidos.is_empty():
				cor = AMARELO
				linha = "posto de guarda %s" % ("dele" if vista.escolhidos.size() == 1 else "dos %d" % vista.escolhidos.size())
			elif p0 and is_instance_valid(p0) and not p0.caido and p0.pronto:
				linha = "tropa: defender %s" % p0.nome().to_lower()
			else:
				linha = "tropa: segurar aqui"
		else:
			linha = "%s · %d de metal" % [String(Num.PREDIOS[t]["nome"]).to_lower(), vista.custo]
		if vista.usando_mouse or t != "coletor":
			_texto(sc + Vector2(18, -10), linha, _px(17), cor)
			if vista.motivo != "" and not (t == "reciclar" and vista.selecao.is_empty() and vista.motivo.begins_with("aponte")):
				_texto(sc + Vector2(18, 11 * _z), vista.motivo, _px(16), Color(1.0, 0.45, 0.35))
		if not vista.usando_mouse:
			draw_circle(size * 0.5, 4.0, Color(1, 1, 1, 0.9))
		# o que está sob o cursor
		var p := vista.em_cima
		if p and is_instance_valid(p) and not p.caido:
			var info := "%s · vida %d/%d" % [p.nome(), roundi(p.vida), roundi(p.vida_max)]
			if p.tipo == "extrator":
				info += " · depósito %d/%d · jazida %d" % [floori(p.deposito), Num.EXTRATOR_DEPOSITO, int(p.jazida.get("estoque", 0))]
			var e := RegraPlaneta.energia(p.tipo, int(Num.PREDIOS[p.tipo].get("energia", 0)))
			if e > 0:
				info += " · rende %d de energia" % e
			elif e < 0:
				info += " · gasta %d de energia" % -e + ("" if p.na_rede else " · FORA DA REDE")
			if not p.pronto:
				info = "%s em obra (%d%%)" % [p.nome(), roundi(p.obra * 100.0)]
			_texto(sc + Vector2(18, 32 * _z), info, _px(16), Color(0.8, 0.95, 1.0, 0.9))

	## A fileira de cartas, com os grupos em cima, e o quadro da carta apontada (ou da escolhida).
	func _menu() -> void:
		var n := VistaDrone.OPCOES.size()
		var grupos := VistaDrone.GRUPOS.size()
		var sep := 6.0
		var vao := 16.0
		var larg := clampf((size.x - 48.0 - (n - 1) * sep - (grupos - 1) * (vao - sep)) / n, 56.0, 124.0 * _z)
		var foto := Vector2(larg - 8.0, (larg - 8.0) * 0.75)
		var alt := foto.y + 46.0 * _z
		var total := n * larg + (n - 1) * sep + (grupos - 1) * (vao - sep)
		var x := size.x * 0.5 - total * 0.5
		var y0 := size.y - alt - 14.0
		# com o texto da tela em 125% ou 150% (doc §91) a fileira não cabe na largura: desenha toda menor, presa embaixo e
		# no meio (as cartas ficam do tamanho que teriam em 100%)
		var encolhe := minf(1.0, (size.x - 24.0) / total)
		_estreita = encolhe < 1.0
		var piv := Vector2(size.x * 0.5, size.y - 14.0)
		if encolhe < 1.0:
			draw_set_transform(piv * (1.0 - encolhe), 0.0, Vector2(encolhe, encolhe))
		var apontada := carta_em(get_local_mouse_position()) if vista.usando_mouse else -1
		_cartas.resize(n)
		for g: Array in VistaDrone.GRUPOS:
			var x_ini := x
			for k in range(int(g[1]), int(g[2])):
				var r := Rect2(Vector2(x, y0), Vector2(larg, alt))
				if k == vista.escolha:
					r.position.y -= ERGUE
				_cartas[k] = Rect2(piv * (1.0 - encolhe) + r.position * encolhe, r.size * encolhe)  # onde ficou na tela
				_carta(k, r, foto, k == apontada)
				x += larg + sep
			var titulo := String(g[0])
			if titulo != "":
				var fim := x - sep
				_texto(Vector2(x_ini + 2.0, y0 - ERGUE - 8.0), titulo, _px(11), Color(0.6, 0.85, 1.0, 0.75))
				var yl := y0 - ERGUE - 8.0 - _px(11) * 0.36
				draw_line(Vector2(x_ini + 2.0 + _largura(titulo, _px(11)) + 6.0, yl), Vector2(fim, yl), Color(0.6, 0.85, 1.0, 0.25), 1.0)
			x += vao - sep
		draw_set_transform(Vector2.ZERO)
		var qual := apontada if apontada >= 0 else vista.escolha
		_quadro(qual, _cartas[qual])

	func _carta(k: int, r: Rect2, foto: Vector2, apontada: bool) -> void:
		var t: String = VistaDrone.OPCOES[k]
		var sel := k == vista.escolha
		var recicla := t == "reciclar"
		var e_tropa := t == "tropa"
		var conserta := t == "consertar"
		var fechada := vista.fechada(k)
		var preco := VistaDrone.preco(t)
		var falta := not recicla and not e_tropa and not conserta and preco > vista.partida.metal
		var fundo := Color(0.07, 0.09, 0.11, 0.88)
		var borda := Color(0, 0, 0, 0)
		var grossa := 0
		if sel:
			fundo = Color(0.3, 0.14, 0.05, 0.95) if recicla else (Color(0.07, 0.24, 0.12, 0.95) if conserta else Color(0.1, 0.26, 0.34, 0.95))
			borda = LARANJA if recicla else (VERDE if conserta else AZUL)
			grossa = 2
		elif apontada:
			fundo = Color(0.12, 0.15, 0.18, 0.92)
			borda = Color(1, 1, 1, 0.55)
			grossa = 1
		_caixa(r, fundo, borda, grossa)
		var fr := Rect2(r.position + Vector2(4, 4), foto)
		var fundo_foto := Color(0.2, 0.1, 0.04, 0.9) if recicla else (Color(0.06, 0.15, 0.09, 0.95) if conserta else Color(0.16, 0.19, 0.22, 0.9))
		_caixa(fr, fundo_foto, Color(0, 0, 0, 0), 0, 4)
		if recicla:
			_icone_reciclar(fr.get_center(), foto.y * 0.3, LARANJA if sel or apontada else Color(LARANJA, 0.8))
		elif conserta:
			var ferida := vista.base.custo_conserto() > 0
			var cor_c := VERDE if ferida else Color(0.55, 0.62, 0.58, 0.7)
			_icone_chave(fr.get_center(), foto.y * 0.34, cor_c if sel or apontada or not ferida else Color(cor_c, 0.8), fundo_foto)
			if vista.base.consertando and fmod(Time.get_ticks_msec() * 0.001, 0.8) < 0.5:
				draw_circle(fr.position + Vector2(fr.size.x - 9.0 * _z, 9.0 * _z), 4.0 * _z, VERDE)  # pisca: o drone está consertando
		elif e_tropa and not Miniaturas.texturas.has("tropa"):
			_icone_bandeira(fr.get_center(), foto.y * 0.3, VERDE)
		else:
			var chave := t
			if t == "maquina":
				var prox_m: String = vista.maquina_escolhida()
				chave = "maq_" + (prox_m if prox_m != "" else "cerco")
			var tex: Texture2D = Miniaturas.texturas.get(chave)
			if tex:
				var mod := Color(1, 1, 1)
				if fechada:
					mod = Color(0.3, 0.3, 0.32)
				elif falta:
					mod = Color(0.7, 0.62, 0.6)
				draw_texture_rect(tex, fr, false, mod)
		if fechada:
			_cadeado(fr.get_center() + Vector2(0, -4), foto.y * 0.16)
			_texto(fr.get_center() + Vector2(0, foto.y * 0.32), "pesquisa", _px(11), Color(1.0, 0.6, 0.45, 0.9), true)
		# a tecla, no canto da foto
		var tecla: String = VistaDrone.TECLAS[k] if not Botoes.controle else ""
		if tecla != "":
			var tr := Rect2(fr.position + Vector2(3, 3), Vector2(maxf(16.0 * _z, _largura(tecla, _px(11)) + 8.0), 16.0 * _z))
			_caixa(tr, Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 0, 3)
			draw_string(_fonte, tr.position + Vector2(4, 12.0 * _z), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(11), Color(1, 1, 1, 0.85))
		# o nome e, embaixo, o preço e a energia
		var nome := VistaDrone.titulo(t)
		nome = nome.replace("Gerador geotérmico", "Geotérmico").replace("Cilindro de montagem", "Cilindro").replace("Painel solar", "Painel").replace("Fábrica de combate", "Fábrica").replace("Posto avançado", "Posto")
		var tam_nome := mini(_px(13 if larg_ok(r.size.x) else 11), _cabe_em(nome, r.size.x - 10.0, 13))
		draw_string(_fonte, Vector2(r.position.x + 6, fr.end.y + 4.0 + 13.0 * _z), nome, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10, tam_nome,
			Color(1, 1, 1, 0.5 if fechada else 0.95))
		var yb := r.end.y - 9.0
		if recicla:
			draw_string(_fonte, Vector2(r.position.x + 6, yb), "volta ½", HORIZONTAL_ALIGNMENT_LEFT, -1, _px(12), Color(1.0, 0.75, 0.45, 0.85))
			return
		if e_tropa:
			var tr := vista.base.tropa
			var conta := "%d/%d" % [tr.vivos().size(), tr.teto()] if tr else "0"
			draw_string(_fonte, Vector2(r.position.x + 6, yb), conta, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(12), Color(0.6, 1.0, 0.65, 0.9))
			return
		if conserta:
			var falta_c := vista.base.custo_conserto()
			if vista.base.consertando:
				draw_string(_fonte, Vector2(r.position.x + 6, yb), "consertando", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10, mini(_px(12), _cabe_em("consertando", r.size.x - 10.0, 12)), VERDE)
			elif falta_c > 0:
				_metal(Vector2(r.position.x + 6.0 + 5.0 * _z, yb - 4.0 * _z), 4.5 * _z)
				draw_string(_fonte, Vector2(r.position.x + 8.0 + 11.0 * _z, yb), str(falta_c), HORIZONTAL_ALIGNMENT_LEFT, -1, _px(12),
					Color(1.0, 0.45, 0.35) if vista.partida.metal <= 0 else Color(0.78, 0.9, 1.0, 0.9))
			else:
				draw_string(_fonte, Vector2(r.position.x + 6, yb), "sem estrago", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10, mini(_px(12), _cabe_em("sem estrago", r.size.x - 10.0, 12)), Color(0.7, 0.75, 0.72, 0.7))
			return
		if t == "maquina":
			var ob: Pilotagem = vista.base.maquina_obra
			var prox: String = vista.maquina_escolhida()
			if is_instance_valid(ob):
				var tm := "montando %d%%" % roundi(ob.obra * 100.0)
				draw_string(_fonte, Vector2(r.position.x + 6, yb), tm, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10, mini(_px(12), _cabe_em(tm, r.size.x - 10.0, 12)), AZUL)
			elif prox == "":
				draw_string(_fonte, Vector2(r.position.x + 6, yb), "todas", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10, _px(12), Color(0.7, 0.75, 0.72, 0.7))
			else:
				var c: Dictionary = Num.MAQUINA_CUSTO[prox]
				var sem := vista.partida.metal < int(c["metal"]) or vista.partida.biomassa < int(c["bio"])
				_metal(Vector2(r.position.x + 6.0 + 5.0 * _z, yb - 4.0 * _z), 4.5 * _z)
				var tc := "%d · %d bio" % [int(c["metal"]), int(c["bio"])]
				draw_string(_fonte, Vector2(r.position.x + 8.0 + 11.0 * _z, yb), tc, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14.0 - 11.0 * _z,
					mini(_px(12), _cabe_em(tc, r.size.x - 14.0 - 11.0 * _z, 12)), Color(1.0, 0.45, 0.35) if sem else Color(0.78, 0.9, 1.0, 0.9))
			return
		var e := 0 if t == "coletor" else RegraPlaneta.energia(t, int(Num.PREDIOS[t].get("energia", 0)))
		var te := "%s%d" % ["+" if e > 0 else "", e] if e != 0 else ""
		# o preço à esquerda e a energia à direita. Na fileira encolhida pelo texto maior (doc §91) a carta é estreita: a
		# letra desce até os dois caberem sem encostar e, se nem assim, a energia fica sem o raio (o número na cor dela)
		var tam := _px(12)
		var raio := true
		if _estreita:
			while tam > 10 and _largura(str(preco), tam) + _largura(te, tam) + 17.0 + 23.5 * _z > r.size.x:
				tam -= 1
			if e != 0 and _largura(str(preco), tam) + _largura(te, tam) + 17.0 + 23.5 * _z > r.size.x:
				raio = false
				tam = _px(12)
				while tam > 9 and _largura(str(preco), tam) + _largura(te, tam) + 17.0 + 11.0 * _z > r.size.x:
					tam -= 1
		_metal(Vector2(r.position.x + 6.0 + 5.0 * _z, yb - 4.0 * _z), 4.5 * _z)
		draw_string(_fonte, Vector2(r.position.x + 8.0 + 11.0 * _z, yb), str(preco), HORIZONTAL_ALIGNMENT_LEFT, -1, tam,
			Color(1.0, 0.45, 0.35) if falta else Color(0.78, 0.9, 1.0, 0.9))
		if e != 0:
			var w := _largura(te, tam)
			var xe := r.end.x - 6.0 - w
			if raio:
				_raio(Vector2(xe - 7.0 * _z, yb - 5.0 * _z), 5.5 * _z, VERDE if e > 0 else Color(1.0, 0.7, 0.3))
			draw_string(_fonte, Vector2(xe, yb), te, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, VERDE if e > 0 else Color(1.0, 0.7, 0.3))

	static func larg_ok(w: float) -> bool:
		return w >= 96.0

	## O quadro da carta: o nome, o que o prédio faz e os números.
	func _quadro(k: int, carta: Rect2) -> void:
		var t: String = VistaDrone.OPCOES[k]
		var recicla := t == "reciclar"
		var conserta := t == "consertar"
		var titulo := VistaDrone.titulo(t)
		var texto: String = VistaDrone.DESCRICOES.get(t, "")
		# os botões só do aparelho em uso (doc §99): o de usar e o de girar (que na carta Máquina troca qual)
		texto = Botoes.texto(texto.replace("{girar}", "△" if Botoes.controle else "R"))
		var numeros := ""
		var aviso := ""
		var acao := ""  # o que o clique (✕) faz, em verde
		if conserta:
			var b := vista.base
			var falta_c := b.custo_conserto()
			var clique := "clique (ou F)" if vista.usando_mouse and not Botoes.controle else "✕ (ou ↑)"
			if b.consertando:
				var onde := b.conserto_alvo.nome().to_lower() if is_instance_valid(b.conserto_alvo) else (b.conserto_maquina.nome if is_instance_valid(b.conserto_maquina) else "indo ao próximo")
				numeros = "consertando: %s · gastou %d · faltam %d de metal" % [onde, b.conserto_gasto, falta_c]
				acao = "%s: o drone para o conserto" % clique.replace(" (ou F)", "").replace(" (ou ↑)", "")
			elif falta_c > 0:
				numeros = "%s · uns %d de metal (há %d)" % [b.resumo_estragos(), falta_c, vista.partida.metal]
				if vista.partida.metal <= 0:
					aviso = "sem metal"
				else:
					acao = "%s: o drone sai consertando" % clique
					if vista.partida.metal < falta_c:
						aviso = "o metal dá para parte: ele conserta até acabar"
			else:
				aviso = "a base não tem estragos"
		elif recicla:
			if not vista.selecao.is_empty():
				numeros = "marcado: %d prédio%s · volta %d de metal" % [vista.selecao.size(), "" if vista.selecao.size() == 1 else "s", vista.volta]
		elif t == "maquina":
			var prox: String = vista.maquina_escolhida()
			var ob: Pilotagem = vista.base.maquina_obra
			var clique_m := "clique (ou G)" if vista.usando_mouse and not Botoes.controle else "✕"
			var linhas: Array[String] = vista.jogo.linhas_maquina()
			if is_instance_valid(ob):
				numeros = "o drone monta o %s: %d%% · a vaga fica ao lado do módulo" % [ob.nome, roundi(ob.obra * 100.0)]
			elif prox == "":
				aviso = "todas as máquinas já foram construídas"
			else:
				var c: Dictionary = Num.MAQUINA_CUSTO[prox]
				titulo = "Máquina · %s" % Num.PROJETOS[prox]["titulo"]
				if linhas.size() > 1:
					titulo += "  (%d de %d · %s troca)" % [linhas.find(prox) + 1, linhas.size(), "△" if Botoes.controle else "R"]
				numeros = "%d de metal · %d de biomassa · obra %d s · há %d e %d" % [int(c["metal"]), int(c["bio"]), int(Num.MAQUINA_OBRA), vista.partida.metal, vista.partida.biomassa]
				var falta_m: String = vista.jogo.falta_maquina(prox)
				if falta_m != "":
					aviso = falta_m
				else:
					acao = "%s: o drone constrói o %s" % [clique_m, VistaDrone.nome_maquina(prox)]
		elif t == "coletor":
			numeros = "%d de metal · o módulo imprime em %d s · até %d coletores" % [Num.COLETOR_CUSTO, int(Num.COLETOR_OBRA), Num.COLETORES_MAX]
		elif t == "tropa":
			var tr := vista.base.tropa
			if tr:
				numeros = "%d de %d robôs · agora: %s" % [tr.vivos().size(), tr.teto(), tr.texto_ordem()]
				var g := tr.de_guarda()
				if g > 0:
					numeros += " · %d de guarda" % g
				if tr.vivos().is_empty():
					aviso = "sem tropa: faça robôs na fábrica de combate"
		else:
			var d: Dictionary = Num.PREDIOS[t]
			numeros = "%d de metal" % int(d["custo"])
			var e := int(d.get("energia", 0))
			if e != 0:
				numeros += " · energia %s%d" % ["+" if e > 0 else "", e]
			numeros += " · vida %d · %d×%d · obra %d s" % [int(d["vida"]), d["tam"].x, d["tam"].y, int(d["obra"])]
			if int(d.get("ruido", 0)) >= 2:
				numeros += " · barulho"
			if vista.fechada(k):
				aviso = "pede o projeto %s na pesquisa" % String(Num.PROJETOS[String(d["projeto"])]["titulo"])
			elif int(d["custo"]) > vista.partida.metal:
				aviso = "falta metal"
		var w := 420.0 * _z
		var alto_texto := _fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, _px(16)).y
		var linhas_num := _quebrar(numeros, w - 24.0, _px(16)) if numeros != "" else PackedStringArray()
		var h := (36.0 + 22.0 * linhas_num.size() + (22.0 if aviso != "" else 0.0) + (22.0 if acao != "" else 0.0)) * _z + alto_texto + 8.0
		var x := clampf(carta.get_center().x - w * 0.5, 16.0, size.x - w - 16.0)
		var r := Rect2(Vector2(x, carta.position.y - 30.0 - h), Vector2(w, h))
		_caixa(r, Color(0.05, 0.07, 0.09, 0.9), LARANJA if recicla else (Color(VERDE, 0.6) if conserta else Color(AZUL, 0.6)), 1)
		var y := r.position.y + 24.0 * _z
		draw_string(_fonte, Vector2(r.position.x + 12, y), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(18), Color(1, 1, 1, 0.97))
		y += 8.0 * _z
		draw_multiline_string(_fonte, Vector2(r.position.x + 12, y + 15.0 * _z), texto, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, _px(16), -1, Color(0.85, 0.92, 1.0, 0.9))
		y += alto_texto
		for ln in linhas_num:
			y += 22.0 * _z
			draw_string(_fonte, Vector2(r.position.x + 12, y), ln, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, _px(16),
				Color(1.0, 0.78, 0.45) if recicla else Color(0.7, 0.88, 1.0, 0.9))
		if aviso != "":
			y += 22.0 * _z
			draw_string(_fonte, Vector2(r.position.x + 12, y), aviso, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, _px(16), Color(1.0, 0.5, 0.38))
		if acao != "":
			y += 22.0 * _z
			draw_string(_fonte, Vector2(r.position.x + 12, y), acao, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, _px(16), VERDE)

	## Os ícones, desenhados: o hexágono do metal, o raio da energia, o cadeado e as setas da reciclagem.
	func _metal(c: Vector2, r: float) -> void:
		var pts := PackedVector2Array()
		for i in 6:
			var a := TAU * i / 6.0 + PI / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		Desenho2D.poligono(self, pts, Color(0.55, 0.75, 0.95, 0.95))

	func _raio(c: Vector2, r: float, cor: Color) -> void:
		var pts := PackedVector2Array([c + Vector2(0.25, -1.0) * r, c + Vector2(-0.55, 0.15) * r, c + Vector2(-0.05, 0.15) * r,
			c + Vector2(-0.3, 1.0) * r, c + Vector2(0.55, -0.2) * r, c + Vector2(0.05, -0.2) * r])
		Desenho2D.poligono(self, pts, cor)

	func _cadeado(c: Vector2, r: float) -> void:
		var cor := Color(1.0, 0.75, 0.6, 0.9)
		draw_arc(c + Vector2(0, -r * 0.35), r * 0.6, PI, TAU, 12, cor, maxf(2.0, r * 0.22))
		draw_rect(Rect2(c + Vector2(-r, -r * 0.35), Vector2(r * 2.0, r * 1.5)), cor)

	## O escudo do posto de guarda (doc §114): o contorno de cima reto e a ponta para baixo.
	func _icone_escudo(c: Vector2, r: float, cor: Color) -> void:
		var pts := PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, 0.1 * r), c + Vector2(0, r * 1.2),
			c + Vector2(-r, 0.1 * r)])
		Desenho2D.poligono(self, pts, Color(0, 0, 0, 0.55 * cor.a))
		pts.append(pts[0])
		draw_polyline(pts, cor, maxf(1.5, r * 0.25))

	## A bandeira da ordem: o mastro e o pano.
	func _icone_bandeira(c: Vector2, r: float, cor: Color) -> void:
		var pe := c + Vector2(-r * 0.45, r)
		var topo := c + Vector2(-r * 0.45, -r)
		draw_line(pe, topo, cor, maxf(2.0, r * 0.12))
		Desenho2D.poligono(self, PackedVector2Array([topo, topo + Vector2(r * 1.2, r * 0.35), topo + Vector2(0, r * 0.75)]), cor)
		draw_circle(pe, r * 0.12, cor)

	## A tropa na vista: um ponto por robô (a cor da vida; caído, um x cinza), a bandeira da ordem (ou o anel em volta
	## do prédio defendido) e uma linha fina de cada robô até o posto dele.
	func _tropa() -> void:
		var tr := vista.base.tropa
		if tr == null:
			return
		var cam := vista.cam
		var cor_o := VERDE
		match tr.ordem:
			Tropa.Ordem.DEFENDER:
				if tr.predio and is_instance_valid(tr.predio):
					var c := tr.predio.centro()
					var meia := maxf(tr.predio.tam.x, tr.predio.tam.y) * Num.CELULA * 0.5 + 1.6
					var pts := PackedVector2Array()
					for i in 25:
						var a := TAU * i / 24.0
						var w := c + Vector3(sin(a), 0.2, cos(a)) * meia
						if cam.is_position_behind(w):
							pts.clear()
							break
						pts.append(cam.unproject_position(w))
					if pts.size() > 2:
						draw_polyline(pts, Color(cor_o, 0.8), 2.0)
			Tropa.Ordem.SEGUIR:
				pass
			_:
				var onde := tr.ponto
				if not cam.is_position_behind(onde):
					var sc := cam.unproject_position(onde)
					_icone_bandeira(sc + Vector2(6, -14), 12.0 * _z, Color(cor_o, 0.95) if tr.ordem == Tropa.Ordem.SEGURAR else Color(AZUL, 0.95))
		for s in tr.soldados:
			if not is_instance_valid(s):
				continue
			var w := s.global_position + Vector3(0, 2.2, 0)
			if cam.is_position_behind(w):
				continue
			var sc := cam.unproject_position(w)
			if s.morto:
				var k := 4.0 * _z
				draw_line(sc - Vector2(k, k), sc + Vector2(k, k), Color(0.6, 0.6, 0.6, 0.7), 2.0)
				draw_line(sc + Vector2(-k, k), sc + Vector2(k, -k), Color(0.6, 0.6, 0.6, 0.7), 2.0)
				continue
			var f := s.vida / s.vida_max
			var cor := Color(1, 0.25, 0.2).lerp(Color(0.4, 1.0, 0.5), f)
			var de_guarda := s.guarda.is_finite()
			if not cam.is_position_behind(s.posto) and s.global_position.distance_to(s.posto) > 2.0:
				draw_line(sc, cam.unproject_position(s.posto + Vector3(0, 0.3, 0)), Color(AMARELO if de_guarda else cor_o, 0.35 if de_guarda else 0.25), 1.0)
			if de_guarda and not cam.is_position_behind(s.guarda):
				_icone_escudo(cam.unproject_position(s.guarda + Vector3(0, 0.3, 0)), 7.0 * _z, Color(AMARELO, 0.9))
			draw_circle(sc, 5.5 * _z, Color(0, 0, 0, 0.6))
			draw_circle(sc, 4.0 * _z, cor)
			# escolhido para a guarda: um anel amarelo; sob o cursor: um anel branco fino (doc §114)
			if vista.escolhidos.has(s):
				draw_arc(sc, 9.0 * _z, 0.0, TAU, 20, Color(AMARELO, 0.95), 2.5 * _z)
			elif s == vista.soldado_cursor:
				draw_arc(sc, 8.5 * _z, 0.0, TAU, 20, Color(1, 1, 1, 0.8), 1.5 * _z)

	## A chave de boca do conserto: o cabo na diagonal e a cabeça aberta (o furo na cor do fundo).
	func _icone_chave(c: Vector2, r: float, cor: Color, fundo: Color) -> void:
		var dir := Vector2(1, -1).normalized()
		var cabeca := c + dir * r * 0.55
		var pe := c - dir * r * 0.95
		draw_line(pe, cabeca, cor, maxf(3.0, r * 0.3), true)
		draw_circle(pe, r * 0.17, cor)
		draw_circle(cabeca, r * 0.48, cor)
		var boca := cabeca + dir * r * 0.3
		draw_circle(boca, r * 0.24, fundo)
		var lado := Vector2(-dir.y, dir.x)
		Desenho2D.poligono(self, PackedVector2Array([boca - lado * r * 0.2, boca + lado * r * 0.2, boca + lado * r * 0.2 + dir * r * 0.5,
			boca - lado * r * 0.2 + dir * r * 0.5]), fundo)

	func _icone_reciclar(c: Vector2, r: float, cor: Color) -> void:
		for lado in [0.0, PI]:
			var a0: float = lado + 0.35
			var a1: float = lado + PI - 0.35
			draw_arc(c, r, a0, a1, 18, cor, maxf(3.0, r * 0.16), true)
			var ponta := c + Vector2(cos(a1), sin(a1)) * r
			var tangente := Vector2(-sin(a1), cos(a1))
			var fora := Vector2(cos(a1), sin(a1))
			Desenho2D.poligono(self, PackedVector2Array([ponta + tangente * r * 0.32, ponta - fora * r * 0.26, ponta + fora * r * 0.26]), cor)
