class_name HordaTeste
extends Node
## A Etapa 0 em cena (doc §22): o chão no Terrain3D, um módulo de pouso falso no meio com um anel de muro de
## quatro vãos, o enxame e hordas que chegam sozinhas. Teclas de teste:
## - H: solta uma horda grande agora (o tamanho de `--horda`, padrão 10 mil);
## - J: limpa o enxame;
## - K: liga e desliga as hordas automáticas.
## Com `--medir`, solta a horda grande de uma vez na frente do robô, sem vsync, imprime os números a cada 5 s e
## fecha depois de MEDIR_S segundos com um resumo (doc §25).

const MURO_RAIO := 40.0
const VAO := 6.0  # meia largura de cada vão do muro
const INTERVALO := 45.0  # segundos entre hordas automáticas
const SAIDA_RAIO := 220.0  # de onde os insetos saem
const MEDIR_S := 75.0

var enxame: EnxameNo
var robo: Node3D
var nucleo := Vector3.ZERO
var horda_grande := 300
var horda_auto := 60
var automatico := true
var _relogio := 10.0
var _hordas := 0
var _sorteio := RandomNumberGenerator.new()
var _cena: Node
var _medir := false
var _t := 0.0
var _janela: Array[float] = []  # os tempos de quadro dos últimos 5 s
var _gpu: Array[float] = []  # o tempo da placa de vídeo por quadro (ms)
var _cpu: Array[float] = []  # o `_process` de todos os nós por quadro, com o passo do enxame (ms)
var _pior_gpu := 0.0
var _pior_cpu := 0.0
var _picos: Array[String] = []  # quando vieram os quadros acima de 40 ms
var _proxima_linha := 5.0
var _pior_media := 0.0
var _pior_quadro := 0.0
var _resumo: Array[String] = []


func montar(cena: Node3D, robo_: Node3D, camera: Camera3D) -> void:
	robo = robo_
	_cena = cena
	_sorteio.seed = 11
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--horda="):
			horda_grande = int(a.trim_prefix("--horda="))
		elif a == "--medir":
			_medir = true
	TerrenoTeste.montar(cena, camera)
	nucleo = Vector3(0, TerrenoTeste.altura(0, 0), 0)
	_modulo(cena)
	enxame = EnxameNo.new()
	enxame.name = "Enxame"
	cena.add_child(enxame)
	var passo := 2.0
	var n := int(TerrenoTeste.LADO / passo)
	if not enxame.montar(Vector2(TerrenoTeste.ORIGEM, TerrenoTeste.ORIGEM), passo, n, n, TerrenoTeste.altura):
		return
	enxame.robo = robo
	EnxameNo.atual = enxame
	_muro(cena)
	enxame.sim.definir_alvos(PackedVector3Array([nucleo]))
	if _medir:
		automatico = false
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		# o vsync pode continuar preso pela tela (no Mac ficou em 75): o que vale é o tempo de GPU e de CPU
		RenderingServer.viewport_set_measure_render_time(cena.get_viewport().get_viewport_rid(), true)
		Espera.ligada = false  # o cochilo do robô parado (60 s) carrega coisa e dava um pico de 100 ms
		# toda a horda de um lado só, na frente do robô (ele nasce olhando para -Z): a tela enche
		enxame.sim.soltar(horda_grande, Vector3(0.0, 0.0, -SAIDA_RAIO), 35.0, 0)
		print("MEDIR: %d insetos, %s, %s" % [horda_grande, RenderingServer.get_video_adapter_name(), OS.get_processor_name()])


## O módulo de pouso falso: um cilindro com colisão no centro da base.
func _modulo(cena: Node3D) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Modulo"
	corpo.collision_layer = 1
	cena.add_child(corpo)
	corpo.global_position = nucleo
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 3.2
	cil.bottom_radius = 4.0
	cil.height = 7.0
	mi.mesh = cil
	mi.position.y = 3.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.74, 0.76)
	mat.metallic = 0.6
	mat.roughness = 0.35
	mi.material_override = mat
	corpo.add_child(mi)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.75, 0.4)
	luz.omni_range = 18.0
	luz.position.y = 8.0
	corpo.add_child(luz)
	var forma := CollisionShape3D.new()
	var cf := CylinderShape3D.new()
	cf.radius = 4.0
	cf.height = 7.0
	forma.shape = cf
	forma.position.y = 3.5
	corpo.add_child(forma)


## O anel de muro com quatro vãos (nas diagonais): caixas com colisão, e as mesmas células bloqueadas no enxame.
func _muro(cena: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.36, 0.38)
	mat.roughness = 0.8
	for k in 4:
		var a := k * PI * 0.5
		var centro := Vector2(cos(a), sin(a)) * MURO_RAIO
		var ao_longo := Vector2(-sin(a), cos(a))
		var comprimento := 2.0 * (MURO_RAIO - VAO)
		var p0 := centro - ao_longo * (MURO_RAIO - VAO)
		var p1 := centro + ao_longo * (MURO_RAIO - VAO)
		# Um lado reto do quadrado: de um vão ao outro.
		var corpo := StaticBody3D.new()
		corpo.collision_layer = 1
		cena.add_child(corpo)
		var meio := Vector3(centro.x, TerrenoTeste.altura(centro.x, centro.y), centro.y)
		corpo.global_position = meio
		corpo.rotation.y = -a
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.6, 4.0, comprimento)
		mi.mesh = bm
		mi.position.y = 2.0
		mi.material_override = mat
		corpo.add_child(mi)
		var forma := CollisionShape3D.new()
		var bf := BoxShape3D.new()
		bf.size = bm.size
		forma.shape = bf
		forma.position.y = 2.0
		corpo.add_child(forma)
		enxame.sim.bloquear(minf(p0.x, p1.x) - 1.0, minf(p0.y, p1.y) - 1.0, maxf(p0.x, p1.x) + 1.0, maxf(p0.y, p1.y) + 1.0, true)


func soltar(total: int) -> void:
	if enxame == null or enxame.sim == null:
		return
	# De dois a quatro lados, sorteados.
	var lados := _sorteio.randi_range(2, 4)
	var base := _sorteio.randf() * TAU
	for k in lados:
		var a := base + k * TAU / lados + _sorteio.randf_range(-0.3, 0.3)
		# misturada como a horda do jogo (§29): corredores, uma matilha de rastejadores e uns ferrões
		var n := total / lados
		var onde := Vector3(cos(a), 0, sin(a)) * SAIDA_RAIO
		var rast := roundi(n * 0.3)
		var ferr := roundi(n * 0.15)
		enxame.sim.soltar(n - rast - ferr, onde, 25.0, EnxameNo.CORREDOR)
		enxame.sim.soltar(rast, onde, 25.0, EnxameNo.RASTEJADOR)
		enxame.sim.soltar(ferr, onde, 25.0, EnxameNo.FERRAO)
	_hordas += 1


func _process(delta: float) -> void:
	if enxame == null or enxame.sim == null:
		return
	if automatico:
		_relogio -= delta
		if _relogio <= 0.0:
			_relogio = INTERVALO
			soltar(horda_auto)
	if _medir:
		_medicao(delta)
	var n := enxame.numeros()
	n["fps"] = Engine.get_frames_per_second()
	n["hordas"] = _hordas
	n["auto"] = ("sim, próxima em %d s" % ceili(_relogio)) if automatico else "não"
	n["dano no robô"] = snappedf(enxame.dano_robo, 1.0)
	n["dano no módulo"] = snappedf(enxame.dano_alvo, 1.0)
	n["teclas"] = "H horda de %d · J limpa · K automático" % horda_grande
	for k in n:
		HudTeste.linhas[k] = "%s: %s" % [k, n[k]]


func _unhandled_input(ev: InputEvent) -> void:
	var tecla := ev as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	match tecla.keycode:
		KEY_H:
			soltar(horda_grande)
		KEY_J:
			enxame.sim.limpar()
		KEY_K:
			automatico = not automatico


func _medicao(delta: float) -> void:
	_t += delta
	if _t < 1.0:
		return  # os primeiros quadros carregam shader e colisão
	_janela.append(delta * 1000.0)
	_pior_quadro = maxf(_pior_quadro, delta * 1000.0)
	if delta > 0.04 and _picos.size() < 12:
		_picos.append("%.1f s: %.0f ms" % [_t, delta * 1000.0])
	var vp := get_viewport().get_viewport_rid()
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	_cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if _t < _proxima_linha:
		return
	_proxima_linha += 5.0
	var media := _media(_janela)
	var gpu := _media(_gpu)
	var cpu := _media(_cpu)
	_janela.clear()
	_gpu.clear()
	_cpu.clear()
	_pior_media = maxf(_pior_media, media)
	_pior_gpu = maxf(_pior_gpu, gpu)
	_pior_cpu = maxf(_pior_cpu, cpu)
	var n := enxame.numeros()
	var linha := "MEDIR t=%2d s  quadro %.2f ms (%d fps)  GPU %.2f ms  process %.2f ms  vivos %d  desenhados %d  passo %.2f ms  desenho %.2f ms" % [
		int(_t), media, roundi(1000.0 / maxf(media, 0.01)), gpu, cpu, n["vivos"], n["desenhados"], n["ms passo"], n["ms desenho"]]
	print(linha)
	_resumo.append(linha)
	if _t >= MEDIR_S:
		print("MEDIR FIM: pior média de 5 s: quadro %.2f ms (%d fps), GPU %.2f ms, process %.2f ms; pior quadro %.1f ms; dano no robô %d, no módulo %d" % [
			_pior_media, roundi(1000.0 / maxf(_pior_media, 0.01)), _pior_gpu, _pior_cpu, _pior_quadro, int(enxame.dano_robo), int(enxame.dano_alvo)])
		print("MEDIR picos (> 40 ms): %s" % (", ".join(_picos) if not _picos.is_empty() else "nenhum"))
		print("MEDIR (no Mac o Metal não mede a GPU e prende o vsync na tela; no PC, com Vulkan, os dois valem)")
		var foto := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://capturas"))
		var caminho := "user://capturas/medir_%d.png" % horda_grande
		if OS.has_feature("editor"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/capturas"))
			caminho = "res://tools/capturas/medir_%d.png" % horda_grande
		foto.save_png(caminho)
		print("MEDIR foto: %s" % ProjectSettings.globalize_path(caminho))
		_medir = false
		if _cena and _cena.has_method("fechar"):
			_cena.call("fechar", 0)
		else:
			get_tree().quit(0)


static func _media(v: Array[float]) -> float:
	var soma := 0.0
	for x in v:
		soma += x
	return soma / maxf(v.size(), 1.0)
