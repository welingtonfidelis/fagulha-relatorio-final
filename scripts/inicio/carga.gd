class_name Carga
extends Node
## A carga do jogo (relatório §228), no lugar da descida (doc §30.1, saiu com a escolha dele da tela de carga C): a
## página do relatório (`PaginaCarga`) cobre a órbita, e por baixo dela o jogo carrega e monta. A carga é a da
## descida: os scripts (um por quadro, na linha principal: a Godot não os compila fora dela), os modelos dos insetos
## (numa thread), o relevo do Terrain3D (`TerrenoTeste.preparar`, numa thread) e o sorteio das plantas e das pedras
## do lugar, aos poucos, que o jogo reaproveita no que ficar pronto (`Flora`, doc §87). A montagem só começa com o
## relevo pronto: na descida ele tinha os 12 s do filme; sem ela, a montagem ficava 5 s parada esperando a thread
## (Mac), e assim a página anda enquanto isso. Depois o jogo monta em etapas, parado, e a página mostra o andamento.

const JOGO := "res://scenes/jogo.tscn"
const ENTRA := 0.35  # s: a página cobre a órbita

var inicio: Inicio
var t := 0.0
var pagina: PaginaCarga
var _scripts: Array[String] = []
var _total := 1
var _pedidos: Array[String] = []
var _cena: PackedScene
var _carregado := false
var _trocou := false
var _flora: Flora
## Os modelos carregados na thread ficam presos aqui até o jogo pegar do cache (sem dono, a Godot os solta).
static var guardados: Array[Resource] = []


func comecar(continuar: bool, fotografar := false) -> void:
	var m := Mundo.atual
	pagina = PaginaCarga.new()
	pagina.mundo = m
	pagina.continuar = continuar
	pagina.fotografar = fotografar
	get_tree().root.add_child(pagina)
	pagina.entrar(ENTRA)
	TerrenoTeste.preparar()
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var arq := String(c["path"])
		if arq.begins_with("res://scripts/"):
			_scripts.append(arq)
	_total = maxi(_scripts.size(), 1)
	for nome in EnxameNo.NOMES:
		var p := "res://assets/insetos/%s.glb" % nome
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			_pedidos.append(p)
	_flora = Flora.new()
	_flora.name = "FloraCarga"
	_flora.so_desenho = true
	_flora.aos_poucos = true
	_flora.visible = false
	inicio.add_child(_flora)
	_flora.montar(m, null)


func _process(delta: float) -> void:
	t += delta
	_carga()
	if not _carregado:
		var scripts := 1.0 - float(_scripts.size()) / _total
		pagina.andamento(PaginaCarga.CARGA * (0.25 * scripts + 0.75 * TerrenoTeste.feito))
	elif not _trocou and t >= ENTRA:
		_trocar()


## Um passo da carga por quadro: um script compilado, ou a conferência dos modelos; no fim, a cena do jogo.
func _carga() -> void:
	if _carregado:
		return
	if not _scripts.is_empty():
		load(_scripts.pop_back())
		return
	for p in _pedidos:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	if not TerrenoTeste.preparado():
		return
	guardados.clear()
	for p in _pedidos:
		guardados.append(ResourceLoader.load_threaded_get(p))  # fica no cache para o jogo
	_pedidos.clear()
	_cena = load(JOGO)
	_carregado = true
	pagina.andamento(PaginaCarga.CARGA)
	print("CARGA: carregado aos %.1f s (o relevo: %.2f)" % [t, TerrenoTeste.feito])


## Troca a órbita pelo jogo debaixo da página. O jogo monta em etapas, parado, um quadro entre as partes pesadas
## (doc §87), com a página mostrando o andamento; ela esmaece quando ele avisa que terminou.
func _trocar() -> void:
	_trocou = true
	var jogo := _cena.instantiate() as Jogo
	jogo.em_etapas = true
	jogo.process_mode = Node.PROCESS_MODE_DISABLED  # o jogo volta a andar no fim da montagem
	jogo.etapa.connect(pagina.etapa)
	inicio.visible = false
	get_tree().root.add_child(jogo)  # monta até a primeira etapa; o resto vem nos quadros seguintes
	get_tree().current_scene = jogo
	pagina.terminar_quando(jogo)
	inicio.queue_free()
