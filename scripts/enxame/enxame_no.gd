class_name EnxameNo
extends Node3D
## O enxame na cena (doc §20 e §28): guarda o `Enxame` (C++), roda o passo a 20 por segundo e desenha a cada
## quadro, interpolando entre os passos. Os corpos vêm do Blender (`tools/insetos.py`): um .glb por espécie, com
## uma malha por peça (o tórax, a cabeça, as mandíbulas, o abdome, as patas, as foices, as asas, a carcaça), e o
## `esqueletos.json` com as juntas. Cada peça de cada espécie é um MultiMesh; o C++ monta os bichos (as patas
## por IK, com os pés presos no chão) e escreve os buffers.
## As presas: o robô (a presa 0) e quem mais estiver em `presas` (os coletores, na Etapa 1). A esquiva do robô
## sacode os saltadores grudados nele.

const TICK := 0.05
const PASSOS_MAX := 3  # passos por quadro, no máximo, para não afundar quando o quadro demora
const CORREDOR := 0
const SALTADOR := 1
const ZUMBIDOR := 2
const COURACADO := 3
const CUSPIDOR := 4
const RASTEJADOR := 5
const FERRAO := 6
# o estágio 3 (doc §76)
const ESCAVADOR := 7
const BOMBARDEIRO := 8
const MATRIZ := 9
const BOMBA_RAIO := 4.5  # o estouro da vespa (o mesmo do C++)
const CARCACA_VIDA := 600.0  # as carcaças ficam até o rescaldo e a calma (viram biomassa, doc §10)
const COR_ACIDO := Color(0.45, 1.0, 0.2)
## A versão do C++ que este jogo pede (`Enxame::VERSAO` em `enxame/src/enxame.h`). Sobe junto com a de lá a cada
## mudança no C++; se a biblioteca carregada for outra, o jogo avisa na tela (doc §83).
const ENXAME_VERSAO := 2026120701
const SACODE_FORCA := 9.0  # m/s com que a esquiva joga longe quem está grudado
const SACODE_DANO := 2.0  # o saltador tem 4 de vida: duas sacudidas matam
## O tamanho de cada espécie no jogo, por cima do `escala` do esqueleto (a decisão D5 do plano da defesa do posto,
## relatório §147): com o robô de 1,70 m, os comuns ficam com o lombo na altura do peito dele, para a horda ser lida
## como massa; o couraçado e a matriz continuam grandes, para assustar quando aparecem.
const TAMANHO := {"corredor": 0.8, "saltador": 0.82, "zumbidor": 0.85, "couracado": 1.0, "cuspidor": 0.82,
	"rastejador": 0.85, "ferrao": 0.8, "escavador": 0.82, "bombardeiro": 0.9, "matriz": 1.0}
const NOMES := ["corredor", "saltador", "zumbidor", "couracado", "cuspidor", "rastejador", "ferrao", "escavador", "bombardeiro", "matriz"]
const PECAS := ["torax", "abdomen", "cabeca", "mandibula_e", "mandibula_d", "braco", "foice", "asa", "carcaca",
	"coxa_0", "canela_0", "coxa_1", "canela_1", "coxa_2", "canela_2"]
## Quantos de cada espécie cabem no desenho no começo (a horda da §28 vai de dezenas a umas centenas; a B6, doc §86,
## abre espaço para uns 1.500, mais nos pequenos). Passando disso, a peça cresce no C++ (doc §88).
const CABE := [400, 300, 200, 120, 120, 800, 200, 100, 100, 16]
## O material de cada superfície, pelo nome que vem do Blender: o `tipo` do inseto_corpo.gdshader.
const MATERIAIS := {"quitina": 0, "brasa": 1, "acido": 2}

## O enxame da cena, para o tiro achar sem procurar na árvore.
static var atual: EnxameNo

## A vespa-bomba estourou em `onde` (doc §76): o jogo treme a câmera do robô perto.
signal estourou(onde: Vector3)

var max_insetos := 1200  # vivos ao mesmo tempo no C++; o resto da horda espera na fila (doc §86: o PC segura uns 1.000)
var max_carcacas := int(Preferencias.valor("carcacas"))  # 1500, ou o do ajuste do jogador (doc §91)

## A simulação em C++. `Object` para este script compilar mesmo se a extensão faltar (aí `montar` avisa).
var sim: Object
## Quem o enxame persegue e morde. Acima de `altura_voo` do chão, ninguém do chão morde (doc §12.2).
var robo: Node3D
var robo_ativo := true  # morto, o robô sai da lista (os insetos param de vir nele)
var altura_voo := 1.5  # o robô tem 1,2 m
## As outras presas: nós com `raio_presa` (float) e `levar_mordida(dano)`. Quem tem `presa_ativa` falso fica de fora.
var presas: Array[Node3D] = []
var dano_robo := 0.0
var acido_robo := 0.0  # a parte de `dano_robo` que veio do ácido do cuspidor (come a blindagem)
var mordidas := 0  # quantas levas de mordida as presas levaram até agora (o som, `SonsJogo`)
var mordida_onde := Vector3.ZERO  # onde foi a última
var mortos_vistos := 0  # as mortes que a fila do C++ entregou (a gosma, `Visceral`)
var respingos := 0  # testes
var dano_alvo := 0.0
var saltos_muro := 0
var sacudidos := 0  # testes
var estouros := 0  # testes: as vespas que estouraram
var cavadas := 0  # testes: os escavadores que entraram na terra
var saidas := 0  # e os que saíram
var avisos_cuspe := 0  # testes: os gorgolejos do cuspidor (doc §116)
var avisos_mergulho := 0  # e os assobios do mergulho da vespa
## O que o jogador vê dos túneis do escavador (doc §76): o monte no chão, a marca do sensor.
var tuneis: Tuneis

## O aviso de biblioteca errada (vazio se a versão bate). Fica para os testes e o HUD lerem.
static var versao_errada := ""

var _acc := 0.0
var _vistas: Array[Node3D] = []  # as presas mandadas no último passo, na ordem (a 0 é o robô)
var _presas_max := 32  # o teto do C++ (`presas_max`); a .so antiga não diz e tem 32
var _cortadas_max := 0  # o maior corte já anotado no log (doc §83)
var _esquiva_antes := false
var _mm: Array[MultiMeshInstance3D] = []
## A cor dos insetos pelo estágio do planeta (doc §127, a K4): a casca vai do ocre à ferrugem, ao bronze-oliva e ao
## carvão azulado (a tinta e quanto dela, e o quanto escurece), e as frestas da brasa, do laranja ao vermelho. A elite
## segue roxa por cima. As placas e os espinhos a mais são forma nova e esperam a folha da K1.
const ESTAGIO_CASCA := [Vector4(1.0, 1.0, 1.0, 0.0), Vector4(0.85, 0.38, 0.16, 0.6), Vector4(0.6, 0.66, 0.38, 0.65), Vector4(0.46, 0.48, 0.6, 0.75)]
const ESTAGIO_ESCURO := [1.0, 0.85, 0.8, 0.66]
const ESTAGIO_BRASA := [Color(1.0, 0.36, 0.06), Color(1.0, 0.27, 0.05), Color(1.0, 0.2, 0.08), Color(1.0, 0.1, 0.12)]
var estagio := 1
var _mats_corpo: Array[ShaderMaterial] = []
var _cuspes: MultiMeshInstance3D


## Monta o enxame sobre a grade do chão. `altura` recebe (x, z) e devolve a altura do chão ali.
func montar(origem: Vector2, passo: float, nx: int, nz: int, altura: Callable) -> bool:
	if not ClassDB.class_exists("Enxame"):
		push_error("Enxame: a extensão C++ não carregou (bin/enxame.gdextension)")
		return false
	sim = ClassDB.instantiate("Enxame")
	_conferir_versao()
	sim.configurar(max_insetos, max_carcacas)
	var alturas := PackedFloat32Array()
	alturas.resize(nx * nz)
	for j in nz:
		var z := origem.y + (j + 0.5) * passo
		for i in nx:
			alturas[j * nx + i] = altura.call(origem.x + (i + 0.5) * passo, z)
	sim.definir_chao(origem.x, origem.y, passo, nx, nz, alturas)
	sim.definir_vida_carcaca(CARCACA_VIDA)
	_montar_corpos()
	tuneis = Tuneis.new()
	tuneis.name = "Tuneis"
	tuneis.enxame = self
	add_child(tuneis)
	# o ácido no ar: bolhas verdes acesas
	var bolha := SphereMesh.new()
	bolha.radius = 0.16
	bolha.height = 0.3
	bolha.radial_segments = 8
	bolha.rings = 4
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.3, 0.8, 0.15)
	mb.emission_enabled = true
	mb.emission = COR_ACIDO
	mb.emission_energy_multiplier = 2.5
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cuspes = _multimesh(bolha, 256, mb, false)
	return true


## Os corpos das dez espécies: o esqueleto vai para o C++ e cada peça do .glb vira um MultiMesh.
func _montar_corpos() -> void:
	var esq: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/insetos/esqueletos.json"))
	if not esq is Dictionary:
		push_error("Enxame: não li assets/insetos/esqueletos.json")
		return
	var mats := {}
	for nome: String in MATERIAIS:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/enxame/inseto_corpo.gdshader")
		m.set_shader_parameter("tipo", MATERIAIS[nome])
		mats[nome] = m
		_mats_corpo.append(m)
	var m_asa := ShaderMaterial.new()
	m_asa.shader = load("res://scripts/enxame/inseto_asa.gdshader")
	mats["asa"] = m_asa
	for esp in NOMES.size():
		var nome: String = NOMES[esp]
		var dados: Dictionary = esq.get(nome, {})
		var cena := load("res://assets/insetos/%s.glb" % nome) as PackedScene
		if dados.is_empty() or cena == null:
			push_error("Enxame: falta o corpo do %s" % nome)
			continue
		dados = dados.duplicate()
		dados["escala"] = float(dados.get("escala", 1.0)) * float(TAMANHO.get(nome, 1.0))
		sim.definir_corpo(esp, dados)
		var raiz := cena.instantiate()
		var asas := (dados.get("asas", []) as Array).size()
		for peca: String in PECAS:
			var mi := raiz.find_child(peca, true, false) as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			# quantas cópias da peça por bicho; o CABE é o começo e o teto é o de uma horda toda de uma espécie só
			# (doc §88, a C5): passando do CABE, o C++ dobra a peça em vez de deixar o bicho mordendo sem aparecer
			var por := 1
			if peca in ["braco", "foice"] or peca.begins_with("coxa") or peca.begins_with("canela"):
				por = 2
			elif peca == "asa":
				por = 2 * maxi(1, asas)
			var n: int = CABE[esp] * (3 if peca == "carcaca" else por)
			var teto: int = max_carcacas if peca == "carcaca" else max_insetos * por
			# o material de cada superfície, pelo nome que veio do Blender, numa cópia da malha
			var malha := mi.mesh.duplicate() as ArrayMesh
			for k in malha.get_surface_count():
				var sm := malha.surface_get_material(k)
				var qual := sm.resource_name if sm else "quitina"
				malha.surface_set_material(k, mats.get(qual, mats["quitina"]))
			# sem sombra: a asa (fina demais) e a carcaça, deitada no chão, onde a sombra some embaixo dela (doc §84)
			var inst := _multimesh(malha, n, null, peca not in ["asa", "carcaca"])
			inst.name = "%s_%s" % [nome, peca]
			inst.set_meta("peca", peca)  # a prova de carga separa as carcaças dos vivos (doc §83)
			sim.ligar_malha(esp, peca, inst.multimesh.get_rid(), n, maxi(n, teto))
		raiz.free()


func _multimesh(malha: Mesh, n: int, mat: Material, sombra: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O MultiMesh não sabe onde os insetos estão: a caixa cobre o mapa todo para não ser cortado.
	mi.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1000, 8000))
	add_child(mi)
	_mm.append(mi)
	return mi


func definir_estagio(e: int) -> void:
	estagio = clampi(e, 1, ESTAGIO_CASCA.size())
	for m in _mats_corpo:
		m.set_shader_parameter("casca_tom", ESTAGIO_CASCA[estagio - 1])
		m.set_shader_parameter("casca_escuro", ESTAGIO_ESCURO[estagio - 1])
		m.set_shader_parameter("brasa", ESTAGIO_BRASA[estagio - 1])


func _process(delta: float) -> void:
	if sim == null:
		return
	_sacudir()
	_acc += delta
	var passos := 0
	while _acc >= TICK and passos < PASSOS_MAX:
		_mandar_presas()
		sim.passo(TICK)
		var danos: PackedFloat32Array = sim.tirar_dano_presas()
		for k in danos.size():
			if danos[k] <= 0.0 or k >= _vistas.size():
				continue
			if is_instance_valid(_vistas[k]):
				mordidas += 1
				mordida_onde = _vistas[k].global_position + Vector3(0, 0.6, 0)
			if k == 0:
				dano_robo += danos[k]
			elif is_instance_valid(_vistas[k]):
				_vistas[k].call("levar_mordida", danos[k])
		var acido: PackedFloat32Array = sim.tirar_acido_presas()
		if acido.size() > 0:
			acido_robo += acido[0]
		dano_alvo += sim.tirar_dano_alvo()
		saltos_muro += sim.tirar_saltos_muro()
		_acc -= TICK
		passos += 1
	if _acc > TICK:
		_acc = 0.0
	# quem morreu neste quadro, de qualquer jeito: a gosma, os pedaços e a mancha (doc §49)
	if sim.has_method("tirar_mortes"):
		var mortes: PackedFloat32Array = sim.tirar_mortes()
		if mortes.size() > 0:
			mortos_vistos += mortes.size() / 4
			Visceral.mortes(self, mortes)
	if sim.has_method("tirar_eventos"):
		var ev: PackedFloat32Array = sim.tirar_eventos()
		if ev.size() > 0:
			_eventos(ev)
	# de novo, com as posições deste quadro: quem está grudado é desenhado em cima delas
	_mandar_presas()
	var cam := get_viewport().get_camera_3d()
	sim.desenhar(_acc / TICK, cam.global_position if cam else Vector3.ZERO, delta)
	_desenhar_acido()


## O estágio 3 (doc §76): o estouro da vespa (fogo, os torrões, o estrondo), a terra que voa onde o escavador entra
## e sai, e as crias caindo do saco da matriz.
func _eventos(ev: PackedFloat32Array) -> void:
	for k in range(0, ev.size(), 4):
		var p := Vector3(ev[k], ev[k + 1], ev[k + 2])
		match int(ev[k + 3]):
			0:
				estouros += 1
				if p.y - sim.altura(p.x, p.z) > 3.0:
					EfeitosTiro.explosao(self, p, BOMBA_RAIO * 0.7)  # derrubada no alto: a bola de fogo, sem chão
				else:
					EfeitosTiro.estouro(self, p, BOMBA_RAIO)
				Som.toque3d(self, Som.variacao("explosao", 2), p, 3.0, 20.0, 220.0)
				estourou.emit(p)
			1:
				cavadas += 1
				EfeitosTiro.onda_poeira(self, p, 1.4)
				Som.toque3d(self, "golpe_chao", p, -6.0, 8.0, 90.0)
			2:
				saidas += 1
				EfeitosTiro.onda_poeira(self, p, 2.2)
				Som.toque3d(self, "golpe_chao", p, -2.0, 10.0, 110.0)
			3:
				EfeitosTiro.impacto(self, p, 0.8)
			4:
				# o gorgolejo do cuspidor, 0,6 s antes do ácido sair (doc §116)
				avisos_cuspe += 1
				Som.toque3d(self, "cuspidor_gorgolejo", p, -1.0, 9.0, 75.0)
			5:
				# o assobio descendo da vespa que começou o mergulho (doc §116)
				avisos_mergulho += 1
				Som.toque3d(self, Som.variacao("vespa_mergulho", 2), p, 1.0, 16.0, 170.0)


## As bolhas de ácido no ar e o chiado verde onde caem.
func _desenhar_acido() -> void:
	if _cuspes == null:
		return
	var no_ar: PackedVector3Array = sim.cuspes()
	var mm := _cuspes.multimesh
	var n := mini(no_ar.size(), mm.instance_count)
	for k in n:
		mm.set_instance_transform(k, Transform3D(Basis(), no_ar[k]))
	mm.visible_instance_count = n
	var caiu: PackedVector3Array = sim.tirar_respingos()
	respingos += caiu.size()
	for k in mini(caiu.size(), 12):
		EfeitosTiro.impacto_laser(self, caiu[k], COR_ACIDO, 0.6)
	if caiu.size() > 0 and Engine.get_frames_drawn() % 3 == 0:
		Som.toque3d(self, "acido", caiu[0], -12.0, 6.0, 60.0)


## A biblioteca carregada é a deste jogo? Se não, um aviso grande na tela e no log (doc §83). Antes, o GDScript se
## defendia com `has_method` e rodava a regra velha sem dizer nada.
func _conferir_versao() -> void:
	var v: int = int(sim.call("versao")) if sim.has_method("versao") else 0
	_presas_max = int(sim.call("presas_max")) if sim.has_method("presas_max") else 32
	if v == ENXAME_VERSAO:
		versao_errada = ""
		print("ENXAME: biblioteca versão %d, até %d presas" % [v, _presas_max])
		return
	versao_errada = "A BIBLIOTECA DO ENXAME NÃO É A DESTE JOGO\nela é a %s; o jogo pede a %d\nrefaça a .so (ou a do Mac): os insetos rodam a regra velha" % [
		str(v) if v > 0 else "anterior à conferência", ENXAME_VERSAO]
	push_error("ENXAME: " + versao_errada.replace("\n", " "))
	var camada := CanvasLayer.new()
	camada.name = "AvisoVersao"
	camada.layer = 120
	add_child(camada)
	var fundo := PanelContainer.new()
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.55, 0.05, 0.05, 0.92)
	caixa.set_content_margin_all(18)
	fundo.add_theme_stylebox_override("panel", caixa)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	fundo.position.y = 90
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(fundo)
	var texto := Label.new()
	texto.text = versao_errada
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.add_theme_font_size_override("font_size", 26)
	texto.add_theme_color_override("font_color", Color(1, 0.95, 0.9))
	fundo.add_child(texto)
	fundo.grow_horizontal = Control.GROW_DIRECTION_BOTH


## As presas para o C++: o robô primeiro (longe de tudo se estiver morto) e depois as outras ativas. Passando do teto
## do C++, as do fim da lista ficam de fora: o log anota cada vez que o corte cresce (doc §83).
func _mandar_presas() -> void:
	var pos := PackedVector3Array()
	var raios := PackedFloat32Array()
	var ar := PackedByteArray()
	_vistas.clear()
	if is_instance_valid(robo):
		var p: Vector3 = robo.call("pos_suave") if robo.has_method("pos_suave") else robo.global_position
		if not robo_ativo:
			p = Vector3(1e5, -1000.0, 1e5)
		pos.append(p)
		raios.append(0.45)
		ar.append(1 if (not robo_ativo or p.y - sim.altura(p.x, p.z) > altura_voo) else 0)
		_vistas.append(robo)
	var cortadas := 0
	for n in presas:
		if not is_instance_valid(n) or not bool(n.get("presa_ativa")):
			continue
		if pos.size() >= _presas_max:
			cortadas += 1
			continue
		pos.append(n.global_position)
		raios.append(float(n.get("raio_presa")))
		# o jeito da presa (bits): 1 no ar, o caça voando (doc §80), só quem voa o alcança; 2 ninguém gruda nela,
		# o drone da sonda (doc §150)
		ar.append((1 if n.get("no_ar") == true else 0) | (2 if n.get("sem_grudar") == true else 0))
		_vistas.append(n)
	if cortadas > _cortadas_max:
		_cortadas_max = cortadas
		push_warning("ENXAME: %d presas ficaram de fora da caça (o teto do C++ é %d)" % [cortadas, _presas_max])
	sim.definir_presas(pos, raios, ar)


## A esquiva (no chão) e a manobra (no voo) sacodem quem está grudado no robô (doc §12.1).
func _sacudir() -> void:
	if not is_instance_valid(robo) or not "esquivando" in robo:
		return
	var agora := float(robo.get("esquivando")) > 0.0 or float(robo.get("manobra")) > 0.0
	if agora and not _esquiva_antes:
		var n: int = sim.sacudir(0, SACODE_FORCA, SACODE_DANO)
		sacudidos += n
	_esquiva_antes = agora


## O índice de `n` entre as presas mandadas ao C++ neste quadro (-1 se ele não é presa agora): o que o
## `sacudir` e o `presos` do enxame pedem.
func indice_presa(n: Node) -> int:
	return _vistas.find(n)


## Larga todos os grudados no robô (ele morreu ou foi teleportado).
func soltar_grudados() -> void:
	if sim:
		sim.sacudir(0, 3.0, 0.0)


## Os números para a tela de teste (doc §22, Etapa 0).
func numeros() -> Dictionary:
	if sim == null:
		return {}
	return {
		"vivos": sim.vivos(),
		"fila": sim.na_fila(),
		"mortos": sim.mortos(),
		"desenhados": sim.desenhados(),
		"esperando": sim.esperando(),
		"atacando": sim.atacantes(0),
		"carcaças": sim.carcacas(),
		"grudados": sim.presos(0),
		"ms passo": snappedf(sim.ms_passo(), 0.01),
		"ms desenho": snappedf(sim.ms_desenho(), 0.01),
		"ms campo": snappedf(sim.ms_campo(), 0.01),
		"presos que cavaram": sim.fugas() if sim.has_method("fugas") else 0,
	}
