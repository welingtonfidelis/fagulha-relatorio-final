class_name ProvaCarga
extends Node
## A prova de carga (doc §83, item A2 do plano antes da história). Com janela, sem vsync:
##   godot --path . -- --prova-carga [--bioma=… --semente=…]
## No PC o jogo abre pela Steam, no Modo Jogo: um arquivo `user://prova_carga.pedido` faz o jogo rodar a prova ao
## abrir (o menu apaga o pedido e vem direto para cá), na tela cheia de lá. As linhas também vão para
## `user://carga.log`, e no fim o jogo fecha.
## Opções: `--vivos=N` (520 por padrão; a B6, doc §86) e `--rapida` (sem as partes). No PC, o texto do pedido.
## Monta o pior caso razoável do estágio 3 e mede o quadro:
## - 520 insetos vivos na mistura do estágio 3, vindo de um lado só (os que as torres matam são repostos);
## - 1.500 carcaças no chão em volta da base;
## - a base: 300 muros em anéis, 20 torres (14 leves e 6 antiaéreas), os painéis para elas e uma fábrica;
## - 16 soldados da tropa e as quatro máquinas nas vagas;
## - duas vistas de `FASE` s cada: o robô na beira do muro olhando a horda, e o drone sobre a base.
## Para a cena ficar a mesma do começo ao fim, os prédios, a tropa e as máquinas voltam à vida cheia a cada segundo
## (a cada 0,25 s: a horda morde e é morta, mas não passa do muro) e o robô fica de fora da caça.
## Depois, na vista do drone e na do robô, "CARGA partes <vista>": quantos nós rodam a cada quadro, por script, e quanto o quadro cai com
## cada grupo grande desligado por uns segundos (os scripts), e quanto cai com cada grupo escondido (o desenho: os
## insetos vivos, as carcaças, as sombras, os prédios por tipo, a tropa, as máquinas, a flora, a paisagem de longe e o
## chão), com as chamadas de desenho e os objetos de cada grupo (doc §85).
## O "laço" das linhas é o quadro inteiro na CPU (`TIME_PROCESS`): os scripts, o desenho e a espera da GPU.
## A cada 5 s imprime uma linha "CARGA t=…". No fim de cada vista, "CARGA <vista>: …" (o quadro médio, o pior 1%,
## a GPU, a CPU, os triângulos e as chamadas de desenho), e por último "CARGA FIM" com a meta: 60 fps com 30% de
## folga). Cada vista diz o veredito dela ("CARGA <vista> veredito"):
## - a GPU até `META_MS` (11,7 ms). No Mac o Metal não mede a GPU, e vale o quadro médio no lugar dela;
## - o quadro segura os 60 Hz: o médio até `TETO_MS`. No PC, pela Steam, o quadro fica preso no teto da tela (16,7 ms)
##   mesmo sem vsync, então "até 11,7 ms" no quadro nunca daria;
## - os picos: o pior 1% até 2 quadros da tela (33,4 ms), ou seja, sem quadro perdido em dobro.
## As fotos vão para `carga_<vista>.png`.

const VIVOS := 520  # o padrão; `--vivos=N` troca (a B6, doc §86)
const CARCACAS := 1500
const MUROS := 300
const TORRES := 14
const ANTIAEREAS := 6
const SOLDADOS := ["atirador", "atirador", "atirador", "atirador", "atirador", "atirador", "chama", "chama",
	"chama", "antiaereo", "antiaereo", "antiaereo", "pesado", "pesado", "reparador", "reparador"]
const AQUECER := 8.0  # s antes de medir: os shaders e a colisão carregam nos primeiros quadros
const FASE := 30.0
const META_MS := 1000.0 / 60.0 * 0.7  # 11,7 ms
const TETO_MS := 1000.0 / 60.0 + 0.3  # o quadro médio que ainda é "60 fps" (preso no teto da tela)
const PIOR_MS := 2000.0 / 60.0
const LADO := Vector3(0, 0, -1)  # de onde a horda vem (o robô olha para lá)
const SAIDA := 110.0  # a que distância do módulo os insetos saem
const PEDIDO := "user://prova_carga.pedido"
const LOG := "user://carga.log"

## O menu achou o `PEDIDO` (o PC, aberto pela Steam): o jogo roda a prova como se tivesse o `--prova-carga`.
static var pedida := false
## O texto do `PEDIDO`: as mesmas opções da linha de comando (`--vivos=1000 --rapida`), para o PC.
static var opcoes := ""


## A opção `--nome=valor` da linha de comando ou do pedido (`padrao` se não veio).
static func opcao(nome: String, padrao: int) -> int:
	var todas: Array = Array(OS.get_cmdline_user_args())
	todas.append_array(opcoes.split(" ", false))
	for a: String in todas:
		if a.begins_with("--%s=" % nome):
			return int(a.get_slice("=", 1))
	return padrao


## Se a opção `--nome` veio.
static func tem(nome: String) -> bool:
	return ("--" + nome) in OS.get_cmdline_user_args() or ("--" + nome) in opcoes.split(" ", false)

var j: Jogo
var _vivos := VIVOS
var _desenho_enxame: Array[float] = []
var _alvo: Array[int] = []  # quantos de cada espécie manter vivos
var _repor := 0.0
var _manter := 0.0
var _medindo := false
var _vista := ""
var _t := 0.0
var _linha := 0.0
var _antes := 0
var _quadros: Array[float] = []
var _gpu: Array[float] = []
var _cpu: Array[float] = []
var _proc: Array[float] = []
var _fis: Array[float] = []
var _tri: Array[float] = []
var _chamadas: Array[float] = []
var _objetos: Array[float] = []
var _passo: Array[float] = []
var _resumo: Array[String] = []
var _passou := true
var _log: Array[String] = []


func _diz(t: String) -> void:
	print(t)
	_log.append(t)
	var f := FileAccess.open(LOG, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log) + "\n")


func _segundos(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _esperar(quadros: int) -> void:
	for i in quadros:
		await get_tree().process_frame


func rodar(jogo: Jogo) -> void:
	j = jogo
	_vivos = opcao("vivos", VIVOS)
	_diz("CARGA: %s · %s · %s · tela %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(),
		RenderingServer.get_current_rendering_driver_name(), get_viewport().get_visible_rect().size])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Espera.ligada = false  # o cochilo do robô parado carrega coisa no meio da medida
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	j.hud.visible = true
	j.hud_jogo.visible = true
	var pa := j.partida
	pa.metal = 100000
	pa.biomassa = 5000
	pa.tempo = 99999.0  # a calma não acaba: só a horda desta prova
	pa.estagio = 3
	var pq := pa.pesquisa
	pq.marcos = maxi(pq.marcos, 2)
	for nome in ["antiaerea", "lanca_chamas", "antiaereo", "comando"]:
		if not pq.abertos.has(nome):
			pq.abertos.append(nome)
	j.enxame.robo_ativo = false  # a horda não vem no robô: ele só olha
	await _esperar(3)
	_base()
	_segurar()
	_tropa()
	j.dar_maquinas()
	await _carcacas()
	_horda()
	_robo_olhando()
	_diz("CARGA torres ligadas: %d de %d" % [_ligadas(), _torres().size()])
	await _segundos(AQUECER)
	await _medir("robo")
	j.drone.abrir()
	await _segundos(3.0)
	await _medir("drone")
	# a vista do drone vê a base toda e, no PC, fica abaixo dos 60 Hz: é nela que as partes aparecem (doc §85)
	if not tem("rapida"):  # `--rapida`: só as duas vistas, sem as partes
		await _partes("drone")
	j.drone.fechar()
	await _segundos(2.0)
	if not tem("rapida"):
		await _partes("robo")
	_diz("CARGA FIM: %s. Meta: a GPU até %.1f ms (60 fps com 30%% de folga), o quadro nos 60 Hz e o pior 1%% até %.1f ms" % [
		"PASSOU" if _passou else "NÃO PASSOU", META_MS, PIOR_MS])
	for l in _resumo:
		_diz("  " + l)
	if OS.get_name() == "macOS":
		_diz("CARGA (no Mac o Metal não mede a GPU e o vsync pode ficar preso na tela; vale o número do PC)")
	j.fechar(0)


# ------------------------------------------------------------------ a montagem


## Um prédio pronto na célula `c` (o canto). null se não coube.
func _por_em(tipo: String, c: Vector2i) -> Predio:
	var tam: Vector2i = Num.PREDIOS[tipo]["tam"]
	if j.base.cabe(tipo, c, tam) != "":
		return null
	var p := j.base.colocar(tipo, c, tam)
	if p:
		p.avancar(100000.0)
	return p


## Um prédio pronto o mais perto possível de `perto`.
func _por(tipo: String, perto: Vector3) -> Predio:
	var tam: Vector2i = Num.PREDIOS[tipo]["tam"]
	var c := j.base.cel(perto) - Vector2i(tam.x / 2, tam.y / 2)
	for r in 10:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var p := _por_em(tipo, c + Vector2i(dx, dz))
				if p:
					return p
	return null


## A base: painéis e uma fábrica no meio, as torres num anel e os muros em anéis por fora.
func _base() -> void:
	var m := j.base.modulo.centro()
	var feitos := {}
	for k in 14:  # sobra energia mesmo à noite, quando o painel rende menos: as 20 torres atiram
		var a := TAU * k / 14.0 + 0.2
		if _por("painel", m + Vector3(sin(a), 0, cos(a)) * (11.0 if k % 2 == 0 else 14.5)):
			feitos["painel"] = int(feitos.get("painel", 0)) + 1
	if _por("fabrica", m + Vector3(14, 0, 6)):
		feitos["fabrica"] = 1
	var torres := 0
	var aa := 0
	var n := TORRES + ANTIAEREAS
	for k in n:
		var a := TAU * k / n
		var tipo := "antiaerea" if k % 4 == 1 and aa < ANTIAEREAS else "torre"
		if tipo == "torre" and torres >= TORRES:
			tipo = "antiaerea"
		if _por(tipo, m + Vector3(sin(a), 0, cos(a)) * 19.0):
			if tipo == "torre":
				torres += 1
			else:
				aa += 1
	feitos["torre"] = torres
	feitos["antiaerea"] = aa
	var muros := 0
	var r := 24.0
	while muros < MUROS and r < 60.0:
		var volta := int(TAU * r / Num.CELULA)
		for k in volta:
			if muros >= MUROS:
				break
			var a := TAU * k / volta
			if _por_em("muro", j.base.cel(m + Vector3(sin(a), 0, cos(a)) * r)):
				muros += 1
		r += 4.0
	feitos["muro"] = muros
	_diz("CARGA base: %s · energia %d gerada, %d gasta" % [feitos, j.base.energia_prod, j.base.energia_cons])


func _tropa() -> void:
	var fab: Predio = null
	for p in j.base.predios:
		if p.tipo == "fabrica":
			fab = p
	if fab == null:
		_diz("CARGA: sem lugar para a fábrica; a tropa fica de fora")
		return
	for t: String in SOLDADOS:
		j.tropa.nascer(t, fab)
	_diz("CARGA tropa: %d soldados" % j.tropa.vivos().size())


## As 1.500 carcaças: levas de insetos soltos longe dos muros e mortos na hora (o C++ só cabe 600 vivos).
func _carcacas() -> void:
	var sim: Object = j.enxame.sim
	var m := j.base.modulo.centro()
	var comuns := [0, 0, 0, 1, 3, 5, 5, 6]  # corredores, saltador, couraçado, rastejadores e ferrão
	var leva := 0
	while sim.carcacas() < CARCACAS and leva < 12:
		var a := TAU * leva / 6.0 + 0.5
		var c := m + Vector3(sin(a), 0, cos(a)) * (48.0 + 12.0 * (leva % 2))
		var falta := mini(CARCACAS - sim.carcacas(), 300)
		for k in comuns.size():
			sim.soltar(floori(float(falta) / comuns.size()) + (1 if k < falta % comuns.size() else 0), c, 14.0, comuns[k])
		# espera a fila do C++ soltar todos (a 60 fps, 4 quadros não davam um passo, e sobravam vivos da leva)
		var t := 0.0
		while (int(sim.na_fila()) > 0 or t < 0.2) and t < 3.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		sim.area(c, 30.0, 1.0e6)
		await _segundos(0.3)
		leva += 1
	for k in 4:  # quem escapou de uma leva
		if int(sim.vivos()) == 0:
			break
		sim.area(m, 120.0, 1.0e6)
		await _segundos(0.3)
	_diz("CARGA carcaças: %d (em %d levas), sobraram %d vivos" % [sim.carcacas(), leva, sim.vivos()])


## A mistura do estágio 3 (a do ciclo 8, três depois de o estágio começar), escalada para `VIVOS`.
func _horda() -> void:
	var mix := Num.mistura(8, 3, 5)
	var soma := 0
	for x in mix:
		soma += x
	_alvo.clear()
	var dado := 0
	for e in mix.size():
		var n := 0 if soma == 0 else roundi(float(mix[e]) * _vivos / soma)
		if e == EnxameNo.MATRIZ:
			n = mini(mix[e], 2)
		_alvo.append(n)
		dado += n
	_alvo[0] += _vivos - dado
	_diz("CARGA horda: %s (%s)" % [_alvo, ", ".join(EnxameNo.NOMES)])
	_repor_horda()


## Repõe o que falta de cada espécie, numa onda que sai do lado da horda. Conta a fila do C++ (quem passou do teto
## espera lá) e as crias da matriz, para não encher além de `VIVOS`.
func _repor_horda() -> void:
	var sim: Object = j.enxame.sim
	var cabe := _vivos - int(sim.vivos()) - int(sim.na_fila())
	if cabe <= 0:
		return
	var m := j.base.modulo.centro()
	var onde := m + LADO * SAIDA
	onde.y = TerrenoTeste.altura(onde.x, onde.z)
	var lateral := Vector3(LADO.z, 0, -LADO.x)
	var soltou := false
	for e in _alvo.size():
		var falta: int = mini(_alvo[e] - int(sim.vivos_especie(e)), cabe)
		if falta <= 0:
			continue
		if not soltou:
			sim.nova_onda(onde)
			soltou = true
		sim.soltar_frente(falta, onde, lateral, 40.0, 10.0, e)
		cabe -= falta
		if cabe <= 0:
			return


## Os prédios, a tropa e as máquinas de volta à vida cheia (a cena não muda no meio da medida).
func _segurar() -> void:
	var sim: Object = j.enxame.sim
	for p in j.base.predios:
		if is_instance_valid(p) and p.pronto and not p.caido and p.estr_id >= 0:
			sim.definir_vida_estrutura(p.estr_id, p.vida_max * 20.0)  # várias vespas de uma vez não derrubam
	for s in j.tropa.vivos():
		s.vida = s.vida_max
	for mq in j.maquinas():
		if not mq.destruido:
			mq.vida = mq.vida_max


func _torres() -> Array[Predio]:
	var r: Array[Predio] = []
	for p in j.base.predios:
		if p.tipo in ["torre", "antiaerea"] and p.pronto and not p.caido:
			r.append(p)
	return r


func _ligadas() -> int:
	var n := 0
	for p in _torres():
		if p.na_rede and p.fator > 0.0:
			n += 1
	return n


## O robô dentro do muro, do lado da horda, olhando para ela.
func _robo_olhando() -> void:
	var m := j.base.modulo.centro()
	var p := m + LADO * 17.0 + Vector3(3, 0, 0)
	p.y = TerrenoTeste.altura(p.x, p.z) + 0.2
	j.armadura.teleportar(p, Armadura.Estado.CHAO)
	j.camera.yaw = atan2(-LADO.x, -LADO.z)
	j.camera.pitch = -0.12


# ------------------------------------------------------------------ a medida


## O quadro médio e a GPU média (ms) de `s` segundos, sem mexer em nada: [quadro, GPU]. No PC, pela Steam, o
## quadro fica preso nos 60 Hz da tela (16,7 ms) e quem mostra a diferença é a GPU.
## O quadro médio em `s` segundos: x o quadro (ms), y a GPU (ms), z as chamadas de desenho, w os objetos.
func _quadro_medio(s: float) -> Vector4:
	var t0 := Time.get_ticks_usec()
	var n := 0
	var gpu := 0.0
	var chamadas := 0.0
	var objetos := 0.0
	var vp := get_viewport().get_viewport_rid()
	while Time.get_ticks_usec() - t0 < int(s * 1.0e6):
		await get_tree().process_frame
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		chamadas += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		objetos += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var k := maxf(n, 1.0)
	return Vector4((Time.get_ticks_usec() - t0) / 1000.0 / k, gpu / k, chamadas / k, objetos / k)


## Onde está o tempo da CPU: os nós que rodam a cada quadro, por script, e o quadro com cada grupo grande parado.
func _partes(vista: String) -> void:
	var grupos := {}  # script → os nós que rodam
	for n in get_tree().root.find_children("*", "", true, false):
		if n == self or not (n.is_processing() or n.is_physics_processing()):
			continue
		var sc: Script = n.get_script()
		var nome: String = sc.resource_path.get_file() if sc else n.get_class()
		if not grupos.has(nome):
			grupos[nome] = []
		grupos[nome].append(n)
	var nomes := grupos.keys()
	nomes.sort_custom(func(a: String, b: String) -> bool: return grupos[a].size() > grupos[b].size())
	var censo: Array[String] = []
	for nome: String in nomes.slice(0, 14):
		censo.append("%s %d" % [nome, grupos[nome].size()])
	_diz("CARGA partes %s, os que rodam a cada quadro: %s" % [vista, ", ".join(censo)])
	# os grupos para desligar: os mais numerosos e os grandes de um nó só
	var testar: Array[String] = []
	for nome: String in nomes.slice(0, 8):
		testar.append(nome)
	for nome in ["enxame_no.gd", "hud_jogo.gd", "base.gd", "tropa.gd", "partida.gd", "paisagem.gd", "flora.gd", "jogo.gd", "vista_drone.gd", "sons_jogo.gd"]:
		if grupos.has(nome) and not testar.has(nome):
			testar.append(nome)
	var cheio := await _quadro_medio(3.0)
	var linhas: Array[String] = []
	for nome in testar:
		var nos: Array = (grupos[nome] as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n))
		var antes := []
		for n: Variant in nos:
			antes.append([(n as Node).is_processing(), (n as Node).is_physics_processing()])
			(n as Node).set_process(false)
			(n as Node).set_physics_process(false)
		await _esperar(10)
		var sem := await _quadro_medio(2.5)
		for k in nos.size():
			var n: Node = nos[k]
			if is_instance_valid(n):
				n.set_process(antes[k][0])
				n.set_physics_process(antes[k][1])
		await _esperar(20)
		linhas.append("%s (%d) %+.1f ms" % [nome, nos.size(), sem.x - cheio.x])
	var linha := "CARGA partes %s, o quadro (%.1f ms) sem cada grupo de scripts: %s" % [vista, cheio.x, ", ".join(linhas)]
	_diz(linha)
	_resumo.append(linha)
	await _desenho(vista)


## As malhas visíveis debaixo de `n` (ele incluído).
func _malhas(n: Node) -> int:
	var c := 1 if n is GeometryInstance3D else 0
	for f in n.get_children():
		if f is Node3D and (f as Node3D).visible:
			c += _malhas(f)
	return c


## Onde está o tempo do desenho, na `vista` de agora: o quadro, as chamadas de desenho e os objetos com cada grupo
## escondido (e sem as sombras). Os prédios vão por tipo.
func _desenho(vista: String) -> void:
	var vivos: Array = []
	var carcacas: Array = []
	for n in j.enxame.find_children("*", "MultiMeshInstance3D", true, false):
		if str(n.get_meta("peca", "")) == "carcaca":
			carcacas.append(n)
		else:
			vivos.append(n)
	var por_script := func(arquivos: Array) -> Array:
		var r := []
		for n in get_tree().root.find_children("*", "Node3D", true, false):
			var sc: Script = n.get_script()
			if sc and sc.resource_path.get_file() in arquivos:
				r.append(n)
		return r
	var por_tipo := {}
	for p: Node in por_script.call(["predio.gd"]):
		var t: String = p.get("tipo")
		var g := "muros" if t in ["muro", "portao"] else ("torres" if t in ["torre", "antiaerea", "torre_pesada"] else ("painéis" if t == "painel" else "outros prédios"))
		if not por_tipo.has(g):
			por_tipo[g] = []
		por_tipo[g].append(p)
	var grupos := {
		"insetos vivos": vivos,
		"carcaças": carcacas,
		"muros": por_tipo.get("muros", []),
		"torres": por_tipo.get("torres", []),
		"painéis": por_tipo.get("painéis", []),
		"outros prédios": por_tipo.get("outros prédios", []),
		"tropa": por_script.call(["soldado.gd"]),
		"máquinas": por_script.call(["pilotagem.gd"]),
		"flora": por_script.call(["flora.gd"]),
		"paisagem de longe": por_script.call(["longe.gd", "paisagem.gd"]),
		"chão": get_tree().root.find_children("*", "Terrain3D", true, false),
	}
	var luzes := get_tree().root.find_children("*", "DirectionalLight3D", true, false)
	var cheio := await _quadro_medio(3.0)
	var linhas: Array[String] = []
	for nome: String in grupos:
		var nos: Array = (grupos[nome] as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n))
		if nos.is_empty():
			linhas.append("%s (nenhum)" % nome)
			continue
		var antes := []
		for n: Variant in nos:
			antes.append((n as Node3D).visible)
			(n as Node3D).visible = false
		await _esperar(10)
		var sem := await _quadro_medio(2.5)
		for k in nos.size():
			if is_instance_valid(nos[k]):
				(nos[k] as Node3D).visible = antes[k]
		await _esperar(20)
		var malhas := 0
		for n: Variant in nos:
			if is_instance_valid(n):
				malhas += _malhas(n)
		linhas.append("%s (%d, %d malhas) quadro %+.1f, GPU %+.1f, chamadas %+d, objetos %+d" % [nome, nos.size(), malhas,
			sem.x - cheio.x, sem.y - cheio.y, roundi(sem.z - cheio.z), roundi(sem.w - cheio.w)])
	# a sombra por grupo: as carcaças e os vivos sem fazer sombra (o resto igual)
	for par in [["sombra das carcaças", carcacas], ["sombra dos vivos", vivos]]:
		var mmis: Array = (par[1] as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n))
		var antes_s := []
		for n: Variant in mmis:
			antes_s.append((n as GeometryInstance3D).cast_shadow)
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await _esperar(10)
		var sem_s := await _quadro_medio(2.5)
		for k in mmis.size():
			if is_instance_valid(mmis[k]):
				(mmis[k] as GeometryInstance3D).cast_shadow = antes_s[k]
		await _esperar(20)
		linhas.append("%s quadro %+.1f, GPU %+.1f, chamadas %+d" % [par[0], sem_s.x - cheio.x, sem_s.y - cheio.y, roundi(sem_s.z - cheio.z)])
	var sombras := []
	for l: DirectionalLight3D in luzes:
		sombras.append(l.shadow_enabled)
		l.shadow_enabled = false
	await _esperar(10)
	var sem_sombra := await _quadro_medio(2.5)
	for k in luzes.size():
		(luzes[k] as DirectionalLight3D).shadow_enabled = sombras[k]
	linhas.append("sombras do sol (%d luz) quadro %+.1f, GPU %+.1f, chamadas %+d" % [luzes.size(), sem_sombra.x - cheio.x,
		sem_sombra.y - cheio.y, roundi(sem_sombra.z - cheio.z)])
	# a sombra do sol em duas faixas em vez de quatro (o drone vê de cima: as faixas de longe pesam menos)
	var modos := []
	for l: DirectionalLight3D in luzes:
		modos.append(l.directional_shadow_mode)
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	await _esperar(10)
	var duas := await _quadro_medio(2.5)
	for k in luzes.size():
		(luzes[k] as DirectionalLight3D).directional_shadow_mode = modos[k]
	await _esperar(20)
	linhas.append("sombra em 2 faixas quadro %+.1f, GPU %+.1f, chamadas %+d" % [duas.x - cheio.x, duas.y - cheio.y, roundi(duas.z - cheio.z)])
	var linha := "CARGA partes %s, sem cada grupo de desenho (ms; o quadro cheio %.1f, a GPU %.1f, %d chamadas, %d objetos): %s" % [
		vista, cheio.x, cheio.y, roundi(cheio.z), roundi(cheio.w), ", ".join(linhas)]
	_diz(linha)
	_resumo.append(linha)


func _medir(vista: String) -> void:
	_vista = vista
	for v in [_quadros, _gpu, _cpu, _proc, _fis, _tri, _chamadas, _objetos, _passo, _desenho_enxame]:
		v.clear()
	_t = 0.0
	_linha = 5.0
	_antes = Time.get_ticks_usec()
	_medindo = true
	while _medindo:
		await get_tree().process_frame
	await j.foto("carga_" + vista)


func _process(delta: float) -> void:
	if j == null or _alvo.is_empty():
		return
	_repor -= delta
	if _repor <= 0.0:
		_repor = 2.0
		_repor_horda()
	_manter -= delta
	if _manter <= 0.0:
		_manter = 0.25  # a vespa-bomba tira 150 de um prédio de uma vez: com 1 s, umas torres caíam
		_segurar()
	if not _medindo:
		return
	var agora := Time.get_ticks_usec()
	var ms := (agora - _antes) / 1000.0
	_antes = agora
	_t += ms / 1000.0
	var vp := get_viewport().get_viewport_rid()
	_quadros.append(ms)
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
	_proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_fis.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_tri.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	_chamadas.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_objetos.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
	_passo.append(j.enxame.sim.ms_passo())
	_desenho_enxame.append(j.enxame.sim.ms_desenho())
	if _t >= _linha:
		_linha += 5.0
		var ultimos := _quadros.slice(maxi(0, _quadros.size() - 300))
		_diz("CARGA t=%2d s %s: quadro %.2f ms · vivos %d · carcaças %d · triângulos %.2f mi · chamadas %d" % [
			roundi(_t), _vista, _media(ultimos), j.enxame.sim.vivos(), j.enxame.sim.carcacas(),
			_tri[-1] / 1.0e6, int(_chamadas[-1])])
	if _t >= FASE:
		_medindo = false
		_fechar_vista()


func _fechar_vista() -> void:
	var media := _media(_quadros)
	var ordem := _quadros.duplicate()
	ordem.sort()
	var n1 := maxi(1, ordem.size() / 100)
	var pior1 := _media(ordem.slice(ordem.size() - n1))
	var p99: float = ordem[clampi(int(ordem.size() * 0.99), 0, ordem.size() - 1)]
	var linha := "CARGA %s: %d quadros · quadro médio %.2f ms (%d fps) · pior 1%% %.2f ms (p99 %.2f) · GPU %.2f ms · CPU de desenho %.2f ms · laço %.2f ms · física %.2f ms · enxame %.2f ms (desenho %.2f) · triângulos %.2f mi · chamadas %d · objetos %d · vivos %d · carcaças %d · torres ligadas %d de 20 · memória de vídeo %d MB" % [
		_vista, _quadros.size(), media, roundi(1000.0 / maxf(media, 0.01)), pior1, p99, _media(_gpu), _media(_cpu),
		_media(_proc), _media(_fis), _media(_passo), _media(_desenho_enxame), _media(_tri) / 1.0e6, roundi(_media(_chamadas)),
		roundi(_media(_objetos)), j.enxame.sim.vivos(), j.enxame.sim.carcacas(), _ligadas(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]
	_diz(linha)
	_resumo.append(linha)
	var gpu := _media(_gpu)
	var mede_gpu := gpu > 0.01
	var ok_gpu := (gpu if mede_gpu else media) <= META_MS
	var ok_teto := media <= TETO_MS
	var ok_pior := pior1 <= PIOR_MS
	var v := "CARGA %s veredito: %s %.1f ms de %.1f (%s) · quadro médio %.1f ms (%s) · pior 1%% %.1f ms (%s)" % [
		_vista, "GPU" if mede_gpu else "quadro (sem GPU medida)", gpu if mede_gpu else media, META_MS,
		"dentro" if ok_gpu else "acima", media, "segura os 60 Hz" if ok_teto else "abaixo dos 60 Hz", pior1,
		"dentro" if ok_pior else "com picos"]
	_diz(v)
	_resumo.append(v)
	if not (ok_gpu and ok_teto and ok_pior):
		_passou = false


static func _media(v: Array) -> float:
	var soma := 0.0
	for x: float in v:
		soma += x
	return soma / maxf(v.size(), 1.0)
