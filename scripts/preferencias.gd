class_name Preferencias
extends RefCounted
## Os ajustes do jogador (doc §91, o D1): som, vídeo, controle e leitura. Ficam num arquivo à parte do save
## (user://ajustes.cfg, que não se perde num jogo novo), são lidos ao abrir o jogo e valem na hora em que mudam
## (as carcaças, na próxima descida). A tela é o `MenuAjustes`, na órbita e na pausa.
## Nas baterias, nas fotos e nas provas (qualquer opção na linha de comando, ou a prova pedida pelo arquivo) vale o
## padrão, e nada é lido nem gravado: o resultado não depende do que o jogador escolheu.
## (As medidas da câmera são outra coisa: ficam na `CameraSonda`.)

const ARQUIVO := "user://ajustes.cfg"
const SECAO := "ajustes"
## Os barramentos de som: cada um com a sua barra; todos mandam para o Master (a barra "geral").
const BARRAMENTOS := {"musica": &"Musica", "efeitos": &"Efeitos", "alertas": &"Alertas", "ambiente": &"Ambiente"}
## Os sons que são aviso e os que são ambiente, pelo grupo (o nome sem o "_N"); o resto é efeito. A música vai
## direto no dela (`SonsJogo`).
## O corpo da sonda (o motor e a torre), dentro dos efeitos: baixa com a música de travessia (relatório §345.2).
const SONDA := &"Sonda"
const ALERTAS := ["sinal_perdido", "estudo_perdido", "sem_municao", "obra_pronta", "escaneado", "religar", "transmissao",
		"drone_ferido", "drone_alarme", "sonda_alarme", "onda_chega"]
const AMBIENTE := ["vento_loop"]
const SOMBRA_ALTO_FAIXA := 0.3  # vista do alto: onde a primeira faixa acaba, da distância da sombra (75 m dos 250)
const SOMBRAS := {
	# atlas, faixas, distância (m)
	"baixas": [2048, 2, 150.0],
	"medias": [4096, 2, 200.0],
	"altas": [4096, 4, 250.0],  # a de sempre (doc §84)
}

## Cada ajuste, na ordem da tela: a chave, a aba, o nome e a explicação, e as escolhas ([valor, texto]) ou a barra
## ([mínimo, máximo, passo]).
const ITENS := [
	{"chave": "geral", "aba": "Áudio", "nome": "Volume geral", "barra": [0.0, 1.0, 0.05]},
	{"chave": "musica", "aba": "Áudio", "nome": "Música", "barra": [0.0, 1.0, 0.05]},
	{"chave": "efeitos", "aba": "Áudio", "nome": "Efeitos", "barra": [0.0, 1.0, 0.05],
		"dica": "Tiros, explosões, máquinas, os passos e o enxame."},
	{"chave": "alertas", "aba": "Áudio", "nome": "Alertas", "barra": [0.0, 1.0, 0.05],
		"dica": "A sirene da horda, o motor quente, o sinal perdido, a obra pronta e os outros avisos."},
	{"chave": "ambiente", "aba": "Áudio", "nome": "Ambiente", "barra": [0.0, 1.0, 0.05],
		"dica": "O vento e o ronco da descida."},
	{"chave": "tela", "aba": "Vídeo", "nome": "Tela", "escolhas": [["janela", "Janela"], ["cheia", "Tela cheia"]]},
	{"chave": "resolucao", "aba": "Vídeo", "nome": "Tamanho da janela", "dica": "Na tela cheia vale o tamanho da tela.",
		"escolhas": [["1280x720", "1280 × 720"], ["1600x900", "1600 × 900"], ["1920x1080", "1920 × 1080"], ["2560x1440", "2560 × 1440"]]},
	{"chave": "escala_3d", "aba": "Vídeo", "nome": "Escala do 3D",
		"dica": "Desenha o mundo menor e amplia (o texto fica nítido): abaixo de 100%, mais quadros por segundo.",
		"escolhas": [[0.5, "50%"], [0.67, "67%"], [0.75, "75%"], [0.85, "85%"], [1.0, "100%"]]},
	{"chave": "vsync", "aba": "Vídeo", "nome": "Sincronia vertical (vsync)", "escolhas": [[true, "Ligada"], [false, "Desligada"]],
		"dica": "Ligada, a imagem não rasga; desligada, responde um pouco mais rápido."},
	{"chave": "fps", "aba": "Vídeo", "nome": "Limite de quadros por segundo",
		"escolhas": [[0, "Sem limite"], [30, "30"], [60, "60"], [90, "90"], [120, "120"], [144, "144"]]},
	{"chave": "sombras", "aba": "Vídeo", "nome": "Sombras",
		"escolhas": [["desligadas", "Desligadas"], ["baixas", "Baixas"], ["medias", "Médias"], ["altas", "Altas"]]},
	{"chave": "flora", "aba": "Vídeo", "nome": "Plantas e pedras miúdas",
		"dica": "Só as que não seguram a sonda: as que barram ficam todas, em qualquer escolha.",
		"escolhas": [[0.25, "25%"], [0.5, "50%"], [0.75, "75%"], [1.0, "100%"]]},
	{"chave": "carcacas", "aba": "Vídeo", "nome": "Carcaças no chão",
		"dica": "Quantas ficam no chão antes das mais velhas sumirem. Vale na próxima descida.",
		"escolhas": [[500, "500"], [1000, "1.000"], [1500, "1.500"]]},
	{"chave": "sensibilidade", "aba": "Controle", "nome": "Sensibilidade da câmera", "barra": [0.3, 2.0, 0.1],
		"dica": "No mouse e no analógico direito."},
	{"chave": "andar", "aba": "Controle", "nome": "Jeito de andar", "escolhas": [["tanque", "Tanque"], ["livre", "Livre"]],
		"dica": "Tanque: o analógico esquerdo anda e vira a sonda. Livre: ela vai para onde o esquerdo aponta, olhando pela câmera."},
	{"chave": "inverter_y", "aba": "Controle", "nome": "Inverter o vertical da câmera", "escolhas": [[false, "Não"], [true, "Sim"]]},
	{"chave": "zona_morta", "aba": "Controle", "nome": "Zona morta dos analógicos",
		"dica": "Quanto o analógico anda antes de contar. Suba se a sonda ou a câmera andam sozinhas.",
		"escolhas": [[0.05, "5%"], [0.08, "8%"], [0.12, "12%"], [0.16, "16%"], [0.2, "20%"], [0.25, "25%"]]},
	{"chave": "vibracao", "aba": "Controle", "nome": "Força da vibração", "barra": [0.0, 1.0, 0.1]},
	{"chave": "texto", "aba": "Leitura", "nome": "Tamanho do texto da tela", "escolhas": [[1.0, "100%"], [1.25, "125%"], [1.5, "150%"]]},
	{"chave": "tremor", "aba": "Leitura", "nome": "Tremor da câmera", "barra": [0.0, 1.0, 0.1],
		"dica": "Os tiros, as explosões, as máquinas e a descida."},
	{"chave": "botoes", "aba": "Leitura", "nome": "Botão das ações na tela",
		"escolhas": [["sempre", "Sempre"], ["nunca", "Nunca"]],
		"dica": "O botão e a ação junto da sonda quando dá para escanear ou ler."},
]
const ABAS := ["Áudio", "Vídeo", "Controle", "Leitura"]

static var valores := {}
## Onde ler e gravar ("" = nem um nem outro: o padrão das baterias e das provas).
static var arquivo := ARQUIVO
## Quantas vezes o arquivo foi gravado (testes).
static var gravacoes := 0
static var _iniciado := false


## Uma vez ao abrir o jogo (a órbita e as cenas de jogo chamam; a segunda vez não faz nada).
static func iniciar() -> void:
	if _iniciado:
		return
	_iniciado = true
	if _so_padrao():
		arquivo = ""
	carregar()
	# `--ajuste=chave:valor` (as fotos: `--ajuste=texto:1.5`, `--ajuste=sombras:baixas`), na linha de comando
	var opcoes := Array(OS.get_cmdline_user_args())
	for a: String in opcoes:
		if a.begins_with("--ajuste="):
			var par := a.trim_prefix("--ajuste=").split(":", true, 1)
			if par.size() == 2 and not item(par[0]).is_empty():
				var v: Variant = str_to_var(par[1])
				valores[par[0]] = _valido(item(par[0]), par[1] if v == null else v)
	aplicar_tudo()


## Nas fotos vale o padrão (e o que vier em `--ajuste=`).
static func _so_padrao() -> bool:
	return not OS.get_cmdline_user_args().is_empty()


## O padrão de cada ajuste (o jogo de antes do D1).
const PADROES := {
	"geral": 1.0, "musica": 1.0, "efeitos": 1.0, "alertas": 1.0, "ambiente": 1.0,
	"tela": "janela", "resolucao": "1600x900", "escala_3d": 1.0, "vsync": true, "fps": 0, "sombras": "altas", "flora": 1.0,
	"carcacas": 1500,
	"sensibilidade": 1.0, "andar": "tanque", "inverter_y": false, "zona_morta": 0.12, "vibracao": 1.0,
	"texto": 1.0, "tremor": 1.0, "botoes": "sempre",
}


static func valor(chave: String) -> Variant:
	if valores.is_empty():
		valores = PADROES.duplicate()
	return valores.get(chave, PADROES.get(chave))


static func carregar() -> void:
	valores = PADROES.duplicate()
	if arquivo == "" or not FileAccess.file_exists(arquivo):
		return
	var cf := ConfigFile.new()
	if cf.load(arquivo) != OK:
		push_warning("Os ajustes em %s não abriram: valem os de fábrica." % arquivo)
		return
	for it: Dictionary in ITENS:
		var k: String = it["chave"]
		if cf.has_section_key(SECAO, k):
			valores[k] = _valido(it, cf.get_value(SECAO, k))


## O valor lido, se serve (do tipo e numa escolha que existe; a barra, dentro dela); se não, o padrão.
static func _valido(it: Dictionary, v: Variant) -> Variant:
	var k: String = it["chave"]
	if it.has("barra"):
		if not (v is float or v is int):
			return PADROES[k]
		var b: Array = it["barra"]
		return clampf(float(v), b[0], b[1])
	var i := indice(k, v)
	return (it["escolhas"] as Array)[i][0] if i >= 0 else PADROES[k]


static func gravar() -> bool:
	if arquivo == "":
		return false
	var cf := ConfigFile.new()
	for it: Dictionary in ITENS:
		cf.set_value(SECAO, it["chave"], valor(it["chave"]))
	var ok := cf.save(arquivo) == OK
	if ok:
		gravacoes += 1
	return ok


## O botão e a ação ("△ escanear") vão junto da sonda? Pelo ajuste "botoes" (relatório §196: o "Até aprender" da
## §194 saiu, o botão sumia quando o jogador voltava a um lugar; um "aprender" gravado vale "sempre").
static func mostrar_botao() -> bool:
	return String(valor("botoes")) != "nunca"


static func item(chave: String) -> Dictionary:
	for it: Dictionary in ITENS:
		if it["chave"] == chave:
			return it
	return {}


## A posição de `v` nas escolhas de `chave` (-1 se não está lá). Números comparam com folga (0,67 lido do arquivo).
static func indice(chave: String, v: Variant) -> int:
	var es: Array = item(chave).get("escolhas", [])
	for i in es.size():
		var e: Variant = es[i][0]
		if (e is float or e is int) and (v is float or v is int) and not (e is bool) and not (v is bool):
			if absf(float(e) - float(v)) < 0.001:
				return i
		elif typeof(e) == typeof(v) and e == v:
			return i
	return -1


## Muda um ajuste e já aplica (não grava: o menu grava ao fechar).
static func mudar(chave: String, v: Variant) -> void:
	if valores.is_empty():
		valores = PADROES.duplicate()
	valores[chave] = _valido(item(chave), v)
	aplicar(chave)


static func aplicar_tudo() -> void:
	for it: Dictionary in ITENS:
		var k: String = it["chave"]
		# a janela de sempre não é mexida ao abrir (quem abre pela Steam no modo de jogo ganha a tela que ela dá)
		if (k == "tela" or k == "resolucao") and valor("tela") == "janela" and valor("resolucao") == PADROES["resolucao"]:
			continue
		aplicar(k)


static func aplicar(chave: String) -> void:
	var v: Variant = valor(chave)
	var raiz := (Engine.get_main_loop() as SceneTree).root if Engine.get_main_loop() is SceneTree else null
	match chave:
		"geral":
			_volume(0, float(v))
		"musica", "efeitos", "alertas", "ambiente":
			_volume(_barramento(BARRAMENTOS[chave]), float(v))
		"tela", "resolucao":
			_janela()
		"escala_3d":
			if raiz:
				raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if float(v) < 0.999 else Viewport.SCALING_3D_MODE_BILINEAR
				raiz.scaling_3d_scale = float(v)
		"vsync":
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v else DisplayServer.VSYNC_DISABLED)
		"fps":
			Engine.max_fps = int(v)
		"sombras":
			var s: Array = SOMBRAS.get(String(v), SOMBRAS["altas"])
			RenderingServer.directional_shadow_atlas_set_size(int(s[0]), true)
			if raiz:
				for sol in raiz.get_tree().get_nodes_in_group(&"sol_do_jogo"):
					sombra_do_sol(sol as DirectionalLight3D)
		"flora":
			if raiz:
				for mi in raiz.get_tree().get_nodes_in_group(&"flora_miuda"):
					flora_no(mi as MultiMeshInstance3D)
		"carcacas":
			pass  # o `EnxameNo` lê ao configurar a simulação: vale na próxima descida
		"sensibilidade":
			CameraSonda.fator_sens = float(v)
		"andar":
			Pilotagem.andar_livre = String(v) == "livre"  # (relatório §321)
		"inverter_y":
			CameraSonda.inverter_y = bool(v)
		"zona_morta":
			Controles.configurar()
			for a in ["olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo", "frente", "tras", "esquerda", "direita"]:
				if InputMap.has_action(a):
					InputMap.action_set_deadzone(a, float(v))
		"vibracao":
			Vibra.forca = float(v)
		"texto":
			if raiz:
				raiz.content_scale_factor = float(v)
		"tremor":
			CameraSonda.tremor_fator = float(v)


static func _volume(bus: int, v: float) -> void:
	if bus < 0:
		return
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(bus, v <= 0.001)


## O índice do barramento, criado na primeira vez (mandando para o Master).
static func _barramento(nome: StringName) -> int:
	var i := AudioServer.get_bus_index(nome)
	if i >= 0:
		return i
	AudioServer.add_bus()
	i = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, nome)
	AudioServer.set_bus_send(i, &"Master")
	return i


## O barramento de um som pelo nome dele (o tocador recebe `bus = Preferencias.bus_de(nome)`).
static func bus_de(nome: String) -> StringName:
	var g := Som.grupo(nome)
	# o som de cada planeta (doc §115): os "amb_" vão todos para o ambiente
	# e as vinhetas dos marcos tocam com a música (doc §117)
	if g.begins_with("vinheta_"):
		return bus("musica")
	return bus("alertas" if g in ALERTAS else ("ambiente" if g in AMBIENTE or g.begins_with("amb_") else "efeitos"))


## O barramento de uma barra ("musica", "efeitos", "alertas", "ambiente"), criado se ainda não existe.
static func bus(chave: String) -> StringName:
	_barramento(BARRAMENTOS[chave])
	return BARRAMENTOS[chave]


## O barramento do corpo da sonda, criado na primeira vez mandando para o dos efeitos (a barra deles vale para ele).
static func bus_sonda() -> StringName:
	if AudioServer.get_bus_index(SONDA) < 0:
		bus("efeitos")
		AudioServer.set_bus_send(_barramento(SONDA), BARRAMENTOS["efeitos"])
	return SONDA


## Janela ou tela cheia, e o tamanho da janela (cabendo na tela, no meio dela).
static func _janela() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if valor("tela") == "cheia":
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var p := String(valor("resolucao")).split("x")
	var quer := Vector2i(int(p[0]), int(p[1]))
	var tela := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var tam := Vector2i(mini(quer.x, tela.size.x), mini(quer.y, tela.size.y))
	DisplayServer.window_set_size(tam)
	DisplayServer.window_set_position(tela.position + (tela.size - tam) / 2)


## A sombra do sol do jogo pelo ajuste. `alto` (a vista do alto, doc §84; saiu com a visão do drone) junta as faixas
## de perto, que de lá não pegam nada; vale também para o sol de quem chamou antes (guardado no nó).
static func sombra_do_sol(sol: DirectionalLight3D, alto: Variant = null) -> void:
	if sol == null:
		return
	if alto == null:
		alto = sol.get_meta(&"alto", false)
	sol.set_meta(&"alto", alto)
	if not sol.is_in_group(&"sol_do_jogo"):
		sol.add_to_group(&"sol_do_jogo")
	var q := String(valor("sombras"))
	sol.shadow_enabled = q != "desligadas"
	if not sol.shadow_enabled:
		return
	var s: Array = SOMBRAS.get(q, SOMBRAS["altas"])
	sol.directional_shadow_max_distance = float(s[2])
	sol.directional_shadow_blend_splits = true
	if int(s[1]) == 4 and not alto:
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sol.directional_shadow_split_1 = 0.1
	else:
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sol.directional_shadow_split_1 = SOMBRA_ALTO_FAIXA if alto else 0.2


## Quantas das miúdas de um bloco aparecem (as primeiras do sorteio: o que some é espalhado, não um canto).
static func flora_no(mi: MultiMeshInstance3D) -> void:
	if mi == null or mi.multimesh == null:
		return
	if not mi.is_in_group(&"flora_miuda"):
		mi.add_to_group(&"flora_miuda")
	var d := float(valor("flora"))
	var n := mi.multimesh.instance_count
	mi.multimesh.visible_instance_count = -1 if d >= 0.999 else int(ceil(n * d))
