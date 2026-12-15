class_name Som
extends RefCounted
## Atalhos de som para o mundo: um toque num ponto e um laço preso a um nó. Os WAV ficam em
## assets/sons/ (montados por tools/montar_sons.py a partir de gravações; créditos em CREDITOS.md).

const PASTA := "res://assets/sons/%s.wav"

static var _cache := {}


## Um limitador no Master (doc §52): com os tiros mais altos, a soma de muitos sons juntos não estoura. Uma vez só.
static func limitador() -> void:
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			return
	var l := AudioEffectHardLimiter.new()
	l.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, l)

## Para os testes: quantas vezes cada toque saiu.
static var contagem := {}
## Quantos de um grupo (o nome sem o "_N" da variação) podem soar juntos: numa horda, dezenas de torres e de
## mortes por segundo; acima disso o toque novo não sai (a mistura não fica um chiado só).
const LIMITE := {"metralha": 7, "capsula": 6, "carne": 6, "inseto_morre": 7, "inseto_grito": 2, "mordida": 6,
		"chama": 4, "missil_sai": 4,
		"ricochete": 3, "cuspidor_gorgolejo": 4, "vespa_mergulho": 3, "matriz_passo": 4,
		"inseto_chamado": 4, "inseto_ameaca": 3, "inseto_dor": 3}
static var _soando := {}


static func stream(nome: String) -> AudioStream:
	if not _cache.has(nome):
		_cache[nome] = load(PASTA % nome)
	return _cache[nome]


## Um toque da interface (doc §117, a I3): sem lugar no mundo, solto no fim. Também toca com o jogo em pausa.
static func ui(nome: String, db := -8.0) -> AudioStreamPlayer:
	contagem[nome] = int(contagem.get(nome, 0)) + 1
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null or arvore.root == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream(nome)
	p.volume_db = db
	p.bus = Preferencias.bus_de(nome)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	arvore.root.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


## Uma das variações numeradas: "mordida" com 3 dá mordida_1 a mordida_3.
static func variacao(prefixo: String, quantas: int) -> String:
	return "%s_%d" % [prefixo, randi_range(1, quantas)]


## Cópia do WAV com o laço ligado, do início ao fim.
static func laco_stream(nome: String) -> AudioStreamWAV:
	var base := stream(nome) as AudioStreamWAV
	var s := base.duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(base.get_length() * base.mix_rate)
	return s


## Toque único num ponto do mundo, que se solta no fim. `cheio` é a distância em que ainda soa inteiro.
static func toque3d(pai: Node, nome: String, onde: Vector3, db := 0.0, cheio := 8.0, alcance := 90.0) -> AudioStreamPlayer3D:
	contagem[nome] = int(contagem.get(nome, 0)) + 1
	if pai == null or not pai.is_inside_tree() or not onde.is_finite():
		return null
	var g := grupo(nome)
	var n := int(_soando.get(g, 0))
	if LIMITE.has(g):
		if n >= int(LIMITE[g]):
			return null
		_soando[g] = n + 1
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(nome)
	p.volume_db = db
	p.bus = Preferencias.bus_de(nome)
	p.unit_size = cheio
	p.max_distance = alcance
	p.pitch_scale = randf_range(0.94, 1.06)
	p.top_level = true
	pai.add_child(p)
	p.global_position = onde
	p.play()
	p.finished.connect(p.queue_free)
	if LIMITE.has(g):
		p.tree_exiting.connect(func() -> void: _soando[g] = maxi(0, int(_soando.get(g, 1)) - 1))
	return p


## O grupo de um som: "metralha_2" é "metralha".
static func grupo(nome: String) -> String:
	var k := nome.rfind("_")
	return nome.substr(0, k) if k > 0 and nome.substr(k + 1).is_valid_int() else nome


## Laço preso a um nó (anda com ele). Começa num ponto sorteado, para duas máquinas iguais não soarem coladas.
static func laco3d(pai: Node3D, nome: String, db := 0.0, cheio := 5.0, alcance := 45.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = laco_stream(nome)
	p.volume_db = db
	p.bus = Preferencias.bus_de(nome)
	p.unit_size = cheio
	p.max_distance = alcance
	pai.add_child(p)
	p.play(randf() * p.stream.get_length())
	return p
