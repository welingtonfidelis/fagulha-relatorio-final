class_name ProvaPouso
extends Node
## A prova do pouso (doc §87, a C7 do plano): mede quanto tempo a tela fica parada entre a descida e o jogo.
## `godot --path . -- --prova-pouso [--pouso-bioma=gelo | --pouso-salvo]` no Mac; no PC (aberto pela Steam), o texto
## do arquivo `user://prova_pouso.pedido` faz o mesmo. Usa um save só dela (`user://prova_pouso.save`, apagado no
## começo e no fim), desce num planeta novo de semente fixa (ou, com `--pouso-salvo`, numa cópia do save de verdade,
## pelo Continuar) e anota cada quadro, do começo da descida até 8 s depois de a cortina abrir. Escreve tudo em
## `user://pouso.log`, termina com "POUSO FIM" e fecha o jogo.

const PEDIDO := "user://prova_pouso.pedido"
const LOG := "user://pouso.log"
const SEMENTE := 424242
const SALVO_DE_VERDADE := "user://relatorio.save"
const DEPOIS := 8.0  # segundos de jogo medidos depois de a cortina sumir

static var ativa := false
static var opcoes := ""
static var _notas: Array[String] = []

var _inicio: Inicio
var _log: Array[String] = []
var _t0 := 0
var _antes := 0
var _fase := ""
var _desde := 0  # quando a fase começou (µs)
var _fases: Array = []  # [nome, ms, quadros, pior]
var _quadros_fase := 0
var _pior_fase := 0.0
var _cortina: Cortina
var _viu_cortina := false
var _aberta_em := -1
var _depois: Array[float] = []


## O menu chama no começo: liga a prova se ela foi pedida (pelo arquivo ou pela linha de comando).
static func ligar(args: PackedStringArray) -> bool:
	if FileAccess.file_exists(PEDIDO):
		opcoes = FileAccess.get_file_as_string(PEDIDO).strip_edges()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PEDIDO))
		ativa = true
	elif "--prova-pouso" in args:
		opcoes = " ".join(args)
		ativa = true
	if ativa:
		Salvo.arquivo = "user://prova_pouso.save"
		Salvo.apagar()
		if "--pouso-salvo" in opcoes and FileAccess.file_exists(SALVO_DE_VERDADE):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(SALVO_DE_VERDADE), ProjectSettings.globalize_path(Salvo.arquivo))
	return ativa


## Uma linha que a descida e o jogo querem no relatório (sempre vai para a saída; no log só com a prova).
static func nota(texto: String) -> void:
	print(texto)
	if ativa:
		_notas.append(texto)


func rodar(inicio: Inicio) -> void:
	_inicio = inicio
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000  # roda antes da descida: o quadro que trava na troca conta para a cortina fechada
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	for i in 40:
		await get_tree().process_frame
	var bioma := Mundo.BIOMAS[0]
	for o in opcoes.split(" ", false):
		if o.begins_with("--pouso-bioma="):
			bioma = o.trim_prefix("--pouso-bioma=")
	var continuar := not inicio.salvo.is_empty()
	var m := inicio.mundo if continuar else Mundo.novo(SEMENTE, bioma)
	_diz("POUSO: %s (%s, semente %d)%s · %s · %s" % [m.nome, m.bioma, m.semente,
		" pelo Continuar, horda %d" % (int(inicio.salvo.get("ciclo", 0)) + 1) if continuar else "", OS.get_name(),
		RenderingServer.get_video_adapter_name()])
	_t0 = Time.get_ticks_usec()
	_antes = _t0
	_mudar("descida")
	if continuar:
		inicio._continuar()
	else:
		inicio.aplicar_planeta(m)
		inicio._descer(m, false)


func _process(_delta: float) -> void:
	if _t0 == 0:
		return
	var agora := Time.get_ticks_usec()
	var ms := (agora - _antes) / 1000.0
	_antes = agora
	_quadros_fase += 1
	_pior_fase = maxf(_pior_fase, ms)
	if _aberta_em >= 0:
		_depois.append(ms)
		if (agora - _aberta_em) / 1e6 >= DEPOIS:
			_fim()
		return
	# as fases, olhando a descida e a cortina de fora
	if _cortina == null:
		for n in get_tree().root.get_children():
			if n is Cortina:
				_cortina = n
				_viu_cortina = true
	var d: Descida = _inicio.descida if is_instance_valid(_inicio) else null
	var a := -1.0
	if is_instance_valid(_cortina) and _cortina._rect:
		a = _cortina._rect.modulate.a
	match _fase:
		"descida":
			if _viu_cortina:
				_mudar("cortina fechando")
		"cortina fechando":
			if is_instance_valid(_cortina) and _cortina.fechada():
				_mudar("cortina fechada, esperando a carga" if d and not d._carregado else "cortina fechada")
		"cortina fechada, esperando a carga":
			if d == null or d._carregado:
				_mudar("cortina fechada")
		"cortina fechada":
			if _quadros_fase == 3:
				_fotografar("pouso_cortina")
			var j := get_tree().current_scene as Jogo
			if j and j.pronto:
				_mudar("jogo montado, cortina parada")
		"jogo montado, cortina parada":
			if a >= 0.0 and a < 0.999:
				_mudar("cortina abrindo")
		"cortina abrindo":
			if not is_instance_valid(_cortina):
				_mudar("jogo")
				_aberta_em = agora


func _mudar(fase: String) -> void:
	var agora := Time.get_ticks_usec()
	if _fase != "":
		_fases.append([_fase, (agora - _desde) / 1000.0, _quadros_fase, _pior_fase])
		_diz("POUSO: %-34s %7.0f ms em %4d quadros (o pior %5.0f ms)" % [_fase, (agora - _desde) / 1000.0, _quadros_fase, _pior_fase])
	_fase = fase
	_desde = agora
	_quadros_fase = 0
	_pior_fase = 0.0


func _fim() -> void:
	_mudar("")
	for n in _notas:
		_diz("  " + n)
	var parada := 0.0  # a tela branca: da cortina fechada até ela começar a abrir
	for f in _fases:
		if String(f[0]).begins_with("cortina fechada") or String(f[0]) == "jogo montado, cortina parada":
			parada += float(f[1])
	var lentos := 0
	var muito := 0
	var pior := 0.0
	var soma := 0.0
	for ms in _depois:
		soma += ms
		pior = maxf(pior, ms)
		if ms > 33.4:
			lentos += 1
		if ms > 100.0:
			muito += 1
	_diz("POUSO: tela parada (cortina fechada) %.1f s" % (parada / 1000.0))
	_diz("POUSO: %.0f s de jogo depois de abrir: %d quadros, média %.1f ms, %d acima de 33 ms, %d acima de 100 ms, o pior %.0f ms" % [
		DEPOIS, _depois.size(), soma / maxf(_depois.size(), 1), lentos, muito, pior])
	var lista: Array[String] = []
	for k in mini(_depois.size(), 30):
		lista.append("%.0f" % _depois[k])
	_diz("POUSO: os primeiros quadros do jogo (ms): " + " ".join(lista))
	_diz("POUSO FIM")
	Salvo.apagar()
	set_process(false)
	await get_tree().create_timer(0.5, true, false, true).timeout
	get_tree().quit()


## A cortina no meio da montagem, para ver a cor e o andamento (no Mac, em tools/capturas).
func _fotografar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var pasta := "res://tools/capturas" if OS.has_feature("editor") else "user://capturas"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta))
	img.save_png(ProjectSettings.globalize_path(pasta.path_join(nome + ".png")))


func _diz(t: String) -> void:
	print(t)
	_log.append(t)
	var f := FileAccess.open(LOG, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log) + "\n")
