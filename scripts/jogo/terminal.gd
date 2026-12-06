class_name Terminal
extends CanvasLayer
## A tela de um prédio que o robô usa (triângulo / E perto dele, doc §17): a antena (os relatórios, o marco e os
## projetos), a Forja (as armas, a munição e o que vai na roda) e o cilindro de montagem (as seis linhas). O mundo
## segue a 25%, como na visão do drone, e o robô fica parado e ainda pode ser mordido. No cilindro ele entra no
## berço (`InteriorCilindro`), a câmera vai para dentro do tubo e, instalando, os braços do teto trabalham.
## Setas (ou analógico) escolhem; ✕ / Enter faz; ○ / Esc (ou o triângulo / E de novo) sai.

const LARANJA := Color(1.0, 0.62, 0.3)
const AZUL := Color(0.5, 0.9, 1.0)
const CINZA := Color(0.6, 0.66, 0.66)
const INSTALA_REAL := 2.6  # s de verdade com as peças afastadas, instalando

var jogo: Jogo
var aberto := false
var predio: Predio
var instalando := 0.0  # testes e a tela: o que falta da instalação, em segundos de verdade
var _linha_inst := ""
var _painel: PanelContainer
var _titulo: Label
var _recursos: Label
var _lista: VBoxContainer
var _info: Label
var _dica: Label
var _cam: Camera3D
var _acoes: Array[Callable] = []
var _textos: Array[String] = []
var _foco := 0
var _solda_t := 0.0


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_painel = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.035, 0.055, 0.065, 0.93)
	estilo.border_color = Color(0.4, 0.85, 1.0, 0.6)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.set_content_margin_all(18)
	_painel.add_theme_stylebox_override("panel", estilo)
	_painel.anchor_left = 0.5
	_painel.anchor_right = 0.5
	_painel.anchor_top = 0.08
	_painel.anchor_bottom = 0.92
	_painel.offset_left = -360
	_painel.offset_right = 360
	add_child(_painel)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 8)
	_painel.add_child(caixa)
	_titulo = _rotulo(26, LARANJA)
	caixa.add_child(_titulo)
	_recursos = _rotulo(15, Color(0.85, 1.0, 0.75))
	caixa.add_child(_recursos)
	var rolar := ScrollContainer.new()
	rolar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caixa.add_child(rolar)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 4)
	rolar.add_child(_lista)
	_info = _rotulo(15, Color(1, 1, 1, 0.85))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(0, 48)
	caixa.add_child(_info)
	_dica = _rotulo(13, CINZA)
	caixa.add_child(_dica)
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.near = 0.05
	visible = false


func _rotulo(tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", maxi(tam, HudTeste.TEXTO_MIN))  # (doc §100, a G1)
	l.add_theme_color_override("font_color", cor)
	return l


# ---------------------------------------------------------------- abrir e fechar

func abrir(p: Predio) -> void:
	if aberto or p == null:
		return
	aberto = true
	predio = p
	visible = true
	Engine.time_scale = Num.DRONE_TEMPO
	var a := jogo.armadura
	for n in ["tiro", "roda", "camera"]:
		var no: Node = jogo.get(n)
		if no:
			no.process_mode = Node.PROCESS_MODE_DISABLED
	jogo.hud.visible = false
	jogo.hud_jogo.visible = false  # o painel tem os recursos
	# no cilindro o painel vai para a direita: o robô no berço fica à vista
	var no_berco := p.tipo == "cilindro" and p.interior != null
	_painel.anchor_left = 1.0 if no_berco else 0.5
	_painel.anchor_right = _painel.anchor_left
	var meia := 560.0 if p.tipo == "fabrica" else 360.0  # a fábrica tem as cinco cartas lado a lado
	_painel.offset_left = -620.0 if no_berco else -meia
	_painel.offset_right = -40.0 if no_berco else meia
	if no_berco:
		_entrar_cilindro(p)
	else:
		a.process_mode = Node.PROCESS_MODE_DISABLED
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_foco = 0
	refazer()


func fechar() -> void:
	if not aberto:
		return
	if instalando > 0.0:
		_terminar_instalacao()
	aberto = false
	visible = false
	Engine.time_scale = 1.0
	var a := jogo.armadura
	a.engolir_soltar()  # o ○ que fechou a tela não é esquiva
	if predio and is_instance_valid(predio) and predio.tipo == "cilindro" and predio.interior:
		_sair_cilindro(predio)
	a.process_mode = Node.PROCESS_MODE_INHERIT
	for n in ["tiro", "roda", "camera"]:
		var no: Node = jogo.get(n)
		if no:
			no.process_mode = Node.PROCESS_MODE_INHERIT
	jogo.hud.visible = true
	jogo.hud_jogo.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	predio = null


func _exit_tree() -> void:
	if is_instance_valid(_cam) and _cam.get_parent() == null:
		_cam.free()


## O robô entra no berço: preso no prato, de frente para a boca; a câmera vai para dentro do tubo.
func _entrar_cilindro(p: Predio) -> void:
	var a := jogo.armadura
	var berco := p.berco()
	a.teleportar(berco.origin, Armadura.Estado.CHAO)
	a.travado = true
	var boca := p.interior.global_basis.x.normalized()
	a.visual.yaw_forcado = atan2(-boca.x, -boca.z)
	p.interior.prender(a.visual)
	if _cam.get_parent() != p.interior:
		if _cam.get_parent():
			_cam.get_parent().remove_child(_cam)
		p.interior.add_child(_cam)
	# da boca, de lado, olhando um pouco à direita do robô: ele fica no terço esquerdo, fora do painel
	_cam.position = Vector3(2.75, -0.55, 0.95)
	_cam.look_at(p.interior.to_global(InteriorCilindro.PARADA + Vector3(0.37, 0.5, -0.73)), Vector3.UP)
	_cam.current = true
	_terreno_segue(_cam)


func _sair_cilindro(p: Predio) -> void:
	var a := jogo.armadura
	p.interior.soltar(a.visual)
	_cam.current = false
	if _cam.get_parent():
		_cam.get_parent().remove_child(_cam)  # sem dono: o cilindro pode ser desmontado (ou refeito na volta)
	a.visual.yaw_forcado = NAN
	a.travado = false
	var fora := p.frente_boca()
	var boca := p.interior.global_basis.x.normalized()
	var yaw := atan2(-boca.x, -boca.z)
	a.teleportar(fora + Vector3(0, 0.1, 0), Armadura.Estado.CHAO)
	jogo.camera.yaw = yaw
	var cam_robo := jogo.camera.cam
	cam_robo.current = true
	_terreno_segue(cam_robo)


func _terreno_segue(c: Camera3D) -> void:
	if TerrenoTeste.terreno and is_instance_valid(TerrenoTeste.terreno):
		TerrenoTeste.terreno.call("set_camera", c)


# ---------------------------------------------------------------- o laço

func _process(delta: float) -> void:
	if not aberto:
		return
	var d := delta / maxf(Engine.time_scale, 0.01)
	if predio == null or not is_instance_valid(predio) or predio.caido or jogo.morto or jogo.partida.fase == Partida.Fase.FIM:
		fechar()
		return
	if predio.tipo == "cilindro" and predio.interior:
		predio.interior.seguir()
		if instalando > 0.0:
			instalando -= d
			var f := clampf(1.0 - instalando / INSTALA_REAL, 0.0, 1.0)
			predio.interior.abrir(sin(f * PI), 1.0)
			_solda_t -= d
			if _solda_t <= 0.0:
				_solda_t = 0.5
				Som.toque3d(self, "solda", jogo.armadura.global_position, -8.0)
			if instalando <= 0.0:
				_terminar_instalacao()
	_recursos.text = _texto_recursos()


func _unhandled_input(ev: InputEvent) -> void:
	if not aberto:
		return
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("menu") or ev.is_action_pressed("agir"):
		if instalando <= 0.0:
			fechar()
		get_viewport().set_input_as_handled()


func _texto_recursos() -> String:
	var p := jogo.partida
	var t := "metal %d · biomassa %d · dados %d" % [p.metal, p.biomassa, p.dados]
	if p.pesquisa.creditos > 0:
		t += " · créditos %d" % p.pesquisa.creditos
	if predio and predio.fator < 1.0:
		t += "   ·   este prédio está a %d%% (falta energia)" % roundi(predio.fator * 100.0)
	return t


# ---------------------------------------------------------------- a lista

## Refaz a lista do prédio aberto, mantendo o foco onde estava.
func refazer() -> void:
	for f in _lista.get_children():
		f.queue_free()
	_acoes.clear()
	_textos.clear()
	match predio.tipo:
		"antena":
			_titulo.text = "ANTENA"
			_antena()
		"forja":
			_titulo.text = "FORJA"
			_forja()
		"cilindro":
			_titulo.text = "CILINDRO DE MONTAGEM"
			_cilindro()
		"fabrica":
			_titulo.text = "FÁBRICA DE COMBATE"
			_fabrica()
	_recursos.text = _texto_recursos()
	_info.visible = predio.tipo != "fabrica"  # na fábrica o motivo sai no quadro do robô escolhido
	_dica.text = ("✕ faz · ○ sai · setas escolhem" if Botoes.controle else "Enter faz · Esc sai · setas (ou o mouse) escolhem") + " · o mundo segue a 25%"
	_focar.call_deferred()


func _focar() -> void:
	var botoes := _botoes()
	if botoes.is_empty():
		return
	botoes[clampi(_foco, 0, botoes.size() - 1)].grab_focus()


## Os botões da lista, na ordem da tela (também os de dentro das cartas da fábrica), sem os que estão saindo.
func _botoes() -> Array[Button]:
	var r: Array[Button] = []
	for f in _lista.get_children():
		if f.is_queued_for_deletion():
			continue
		if f is Button:
			r.append(f)
		for b: Node in f.find_children("*", "Button", true, false):
			r.append(b as Button)
	return r


func _secao(t: String) -> void:
	var l := _rotulo(15, AZUL)
	l.text = t
	_lista.add_child(l)


## Um item: o texto, a explicação (aparece embaixo com o foco) e o que ele faz (devolve "" ou o motivo de não dar).
## Vai na lista, ou em `pai`.
func _item(texto: String, info: String, acao: Callable, apagado := false, pai: Node = null) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 17)
	if apagado:
		b.add_theme_color_override("font_color", CINZA)
		b.add_theme_color_override("font_focus_color", Color(0.8, 0.85, 0.85))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.1, 0.12, 0.9)
	normal.set_content_margin_all(8)
	var foco := normal.duplicate() as StyleBoxFlat
	foco.bg_color = Color(0.15, 0.3, 0.38, 0.95)
	foco.border_color = AZUL
	foco.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", foco)
	b.add_theme_stylebox_override("focus", foco)
	b.add_theme_stylebox_override("pressed", foco)
	_registrar(b, info, acao)
	(pai if pai else _lista).add_child(b)
	return b


## Liga um botão à lista: o foco mostra `info` embaixo, e o clique (ou ✕ / Enter) faz `acao`. Os botões têm de ser
## registrados na ordem em que aparecem na tela.
func _registrar(b: Button, info: String, acao: Callable) -> void:
	var i := _acoes.size()
	_acoes.append(acao)
	_textos.append(info)
	b.focus_entered.connect(func() -> void:
		_foco = i
		_info.text = info)
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.pressed.connect(func() -> void: fazer(i))


## Faz o item `i` (os testes chamam direto). Devolve "" ou o motivo de não dar.
func fazer(i: int) -> String:
	if i < 0 or i >= _acoes.size() or instalando > 0.0:
		return "nada"
	var motivo: String = _acoes[i].call()
	if motivo != "":
		_info.text = motivo
		Som.toque3d(self, "sem_municao", jogo.armadura.global_position, -8.0)
	else:
		refazer()
	return motivo


## O índice do item cujo texto começa com `inicio` (os testes procuram assim), ou -1.
func achar(inicio: String) -> int:
	var botoes := _botoes()
	for k in botoes.size():
		if String(botoes[k].get_meta("chave", botoes[k].text)).begins_with(inicio):
			return k
	return -1


static func _custo(metal: int, bio: int) -> String:
	return "%d de metal" % metal + (" e %d de biomassa" % bio if bio > 0 else "")


# ---------------------------------------------------------------- a antena

func _antena() -> void:
	var p := jogo.partida
	var pq := p.pesquisa
	_secao("RELATÓRIOS · %d enviado%s" % [pq.enviados, "" if pq.enviados == 1 else "s"])
	if pq.transmitindo != "":
		_item("Transmitindo… %d%%" % roundi(pq.transmissao * 100.0), "A antena está ocupada. Sem energia, a transmissão para e espera.", func() -> String: return "a antena já está transmitindo", true)
	else:
		var falta := pq.falta_relatorio(p.dados, true)
		_item("Mandar um relatório · %d dados" % pq.custo_relatorio(), "Os dados juntados viram um relatório para a nave-colônia (%d s transmitindo). A resposta é um crédito para abrir um projeto." % int(Num.RELATORIO_TEMPO),
			func() -> String: return p.transmitir("relatorio"), falta != "")
		var mc := pq.proximo_marco()
		if not mc.is_empty():
			var fm := pq.falta_marco(p.dados, true)
			_item("Mandar o MARCO %d · %d dados" % [pq.marcos + 1, int(mc["dados"])],
				"%s Pede %d espécies lidas e %d relatórios enviados. %s" % [mc["texto"], int(mc["especies"]), int(mc["relatorios"]), ("Falta: " + fm + ".") if fm != "" else "Pronto para ir."],
				func() -> String: return p.transmitir("marco"), fm != "")
	_secao("PROJETOS · %d crédito%s" % [pq.creditos, "" if pq.creditos == 1 else "s"])
	for nome: String in Num.PROJETOS_ORDEM:
		var pr: Dictionary = Num.PROJETOS[nome]
		var tipo := {"predio": "prédio", "linha": "linha do cilindro", "arma": "arma da Forja", "tropa": "tropa", "maquina": "máquina"}[pr["tipo"]] as String
		if pq.aberto(nome):
			continue
		if pr["tipo"] == "maquina" and not jogo.maquina_liberada(nome):
			continue  # o andador só aparece com o leve comprado, e o cerco com o andador (doc §71)
		_item("Abrir: %s · %s" % [pr["titulo"], tipo], String(pr["texto"]).capitalize().left(1) + String(pr["texto"]).substr(1) + ".",
			func() -> String: return "" if pq.abrir(nome) else "falta um crédito: mande um relatório", pq.creditos <= 0)
	if not pq.abertos.is_empty():
		_secao("ABERTOS")
		var nomes: Array[String] = []
		for nome in pq.abertos:
			nomes.append(String(Num.PROJETOS[nome]["titulo"]).to_lower())
		var l := _rotulo(14, CINZA)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = ", ".join(nomes)
		_lista.add_child(l)


# ---------------------------------------------------------------- a Forja

func _forja() -> void:
	var p := jogo.partida
	_secao("NA RODA · %d de %d encaixes" % [Arsenal.roda.size(), Montagem.encaixes()])
	for nome: String in Arsenal.ORDEM:
		if not (nome == "pistola" or Arsenal.fabricados.has(nome)):
			continue
		var titulo: String = Arsenal.MODOS[nome]["titulo"]
		var na_roda := Arsenal.roda.has(nome)
		var sai := Arsenal.sairia(nome)
		var enter := "Enter tira da roda." if na_roda else ("Enter põe na roda." if sai == "" else "Enter põe na roda (sai dela: %s)." % String(Arsenal.MODOS[sai]["titulo"]).to_lower())
		_item(("● " if na_roda else "○ ") + titulo + (" · na roda" if na_roda else " · guardada"),
			"%s. %s" % [Botoes.texto(Arsenal.MODOS[nome]["resumo"]).left(1).to_upper() + Botoes.texto(Arsenal.MODOS[nome]["resumo"]).substr(1), enter],
			func() -> String: return _trocar_roda(nome))
	_secao("FABRICAR")
	for nome: String in Num.FORJA_ORDEM:
		if Arsenal.fabricados.has(nome):
			continue
		var c: Dictionary = Num.FORJA_ARMAS[nome]
		var projeto := String(c.get("projeto", ""))
		var pede := projeto != "" and not p.pesquisa.aberto(projeto)
		var titulo: String = Arsenal.MODOS[nome]["titulo"]
		var info: String = Botoes.texto(Arsenal.MODOS[nome]["resumo"])
		if pede:
			info = "Pede a pesquisa (abra o projeto na antena). " + info
		_item("%s · %s" % [titulo, _custo(int(c["metal"]), int(c["bio"]))], info,
			func() -> String: return _fabricar(nome), pede or p.metal < int(c["metal"]) or p.biomassa < int(c["bio"]))
	_secao("MUNIÇÃO")
	for qual: String in ["granadas", "misseis", "morteiros"]:
		var m: Dictionary = Num.FORJA_MUNICAO[qual]
		var arma := {"granadas": "granadas", "misseis": "misseis", "morteiros": "morteiro"}[qual] as String
		if not Arsenal.fabricados.has(arma):
			continue
		var agora := Arsenal.municao(qual)
		_item("%s +%d · %s · agora %d/%d" % [m["titulo"], int(m["leva"]), _custo(int(m["metal"]), int(m["bio"])), agora, int(m["max"])],
			"A munição pesada sai da Forja, com metal e biomassa.", func() -> String: return _municao(qual),
			agora >= int(m["max"]) or p.metal < int(m["metal"]) or p.biomassa < int(m["bio"]))


func _trocar_roda(nome: String) -> String:
	if Arsenal.roda.has(nome):
		if Arsenal.roda.size() <= 1:
			return "a roda precisa de pelo menos uma arma"
		Arsenal.roda.erase(nome)
		if Arsenal.modo == nome:
			Arsenal.modo = Arsenal.roda[0]
	else:
		Arsenal.encaixar(nome)  # cheia, troca com a última (doc §92)
	jogo.armadura.visual.vestir_melhorias()
	return ""


func _fabricar(nome: String) -> String:
	var p := jogo.partida
	var c: Dictionary = Num.FORJA_ARMAS[nome]
	var projeto := String(c.get("projeto", ""))
	if projeto != "" and not p.pesquisa.aberto(projeto):
		return "pede a pesquisa: abra o projeto na antena"
	if predio.fator <= 0.0:
		return "a Forja está sem energia"
	if not p.pagar(int(c["metal"]), int(c["bio"])):
		return "falta " + ("metal" if p.metal < int(c["metal"]) else "biomassa")
	Arsenal.fabricados.append(nome)
	Arsenal._cache.clear()
	if nome == "misseis":
		Arsenal.misseis = int(Num.FORJA_MUNICAO["misseis"]["leva"])
	elif nome == "morteiro":
		Arsenal.morteiros = int(Num.FORJA_MUNICAO["morteiros"]["leva"])
	# a arma nova vai para a roda; cheia, no lugar da última, que fica guardada (doc §92: antes ficava guardada a nova)
	var saiu := Arsenal.encaixar(nome)
	jogo.armadura.visual.vestir_melhorias()
	Som.toque3d(self, "forja", predio.centro(), -4.0)
	jogo.hud_jogo.noticia("%s pronto" % String(Arsenal.MODOS[nome]["titulo"]).to_lower(),
		"na roda" if saiu == "" else "na roda · saiu dela: %s (fica na Forja)" % String(Arsenal.MODOS[saiu]["titulo"]).to_lower())
	return ""


func _municao(qual: String) -> String:
	var p := jogo.partida
	var m: Dictionary = Num.FORJA_MUNICAO[qual]
	if Arsenal.municao(qual) >= int(m["max"]):
		return "cheio"
	if predio.fator <= 0.0:
		return "a Forja está sem energia"
	if not p.pagar(int(m["metal"]), int(m["bio"])):
		return "falta " + ("metal" if p.metal < int(m["metal"]) else "biomassa")
	Arsenal.por_municao(qual, mini(int(m["max"]), Arsenal.municao(qual) + int(m["leva"])))
	Som.toque3d(self, "forja", predio.centro(), -8.0)
	return ""


# ---------------------------------------------------------------- a fábrica de combate (doc §41)

func _fabrica() -> void:
	var tela := TelaFabrica.new()
	_lista.add_child(tela)
	tela.montar(self, predio, jogo.tropa, jogo.partida)


# ---------------------------------------------------------------- o cilindro

func _cilindro() -> void:
	var p := jogo.partida
	_secao("LINHAS · o robô no berço")
	for linha: String in Num.LINHAS:
		var n := Montagem.nivel(linha)
		var titulo := String(Num.PROJETOS[linha]["titulo"])
		var nivel := "%s  %s" % [titulo, "■".repeat(n) + "□".repeat(Montagem.MAX - n)]
		if n >= Montagem.MAX:
			_item(nivel + " · no topo", String(Num.PROJETOS[linha]["texto"]).capitalize().left(1) + String(Num.PROJETOS[linha]["texto"]).substr(1) + ": tudo instalado.", func() -> String: return "no topo", true)
			continue
		var c := Montagem.custo(linha)
		var pede := not p.pesquisa.aberto(linha)
		var info := "Próximo nível: %s." % Montagem.texto(linha)
		if pede:
			info = "Pede a pesquisa: abra a linha na antena. " + info
		_item("%s · %s" % [nivel, _custo(int(c["metal"]), int(c["bio"]))], info, func() -> String: return _instalar(linha),
			pede or p.metal < int(c["metal"]) or p.biomassa < int(c["bio"]))


func _instalar(linha: String) -> String:
	var p := jogo.partida
	if not p.pesquisa.aberto(linha):
		return "pede a pesquisa: abra a linha na antena"
	if predio.fator <= 0.0:
		return "o cilindro está sem energia"
	var c := Montagem.custo(linha)
	if c.is_empty():
		return "no topo"
	if not p.pagar(int(c["metal"]), int(c["bio"])):
		return "falta " + ("metal" if p.metal < int(c["metal"]) else "biomassa")
	_linha_inst = linha
	instalando = INSTALA_REAL
	_info.text = "instalando: %s…" % Montagem.texto(linha)
	return ""


func _terminar_instalacao() -> void:
	instalando = 0.0
	if _linha_inst == "":
		return
	var feito := Montagem.texto(_linha_inst)
	Montagem.subir(_linha_inst)
	_linha_inst = ""
	jogo.aplicar_montagem()
	if predio and is_instance_valid(predio) and predio.interior:
		predio.interior.abrir(0.0, 0.6)
	Som.toque3d(self, "obra_pronta", jogo.armadura.global_position, -6.0)
	jogo.hud_jogo.noticia("instalado no cilindro", feito)
	if aberto:
		refazer()
