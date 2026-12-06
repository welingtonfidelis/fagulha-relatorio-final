class_name Escaner
extends Node3D
## O escâner do robô (doc §10 e §17: seta para a direita / T). Um aperto e o robô para de atirar por um instante
## (`Armadura.escaneando`), uma onda sai dele até o alcance dos sensores (`Montagem.escaner_alcance`) e, no fim,
## a primeira leitura de cada espécie de inseto que ela pegou (vivo ou carcaça, pelo `Enxame.especies_perto`) vira
## dados. Os lugares do `Planeta` ela só aponta: desde a §51 eles se estudam de perto, com o △ / E (`Estudo`).

const NOMES_ESPECIE := ["corredor", "saltador", "zumbidor", "couraçado", "cuspidor", "rastejador", "ferrão", "escavador", "vespa-bomba", "matriz"]

var jogo: Jogo
var t := 0.0  # o que falta da leitura em curso
var leituras := 0  # testes
var _onda: MeshInstance3D
var _mat: StandardMaterial3D
var _de := Vector3.ZERO


func _ready() -> void:
	_onda = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.96
	tm.outer_radius = 1.0
	tm.rings = 64
	tm.ring_segments = 4
	_onda.mesh = tm
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.45, 0.95, 1.0, 0.6)
	_mat.emission_enabled = true
	_mat.emission = Color(0.4, 0.9, 1.0)
	_mat.emission_energy_multiplier = 2.0
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_onda.material_override = _mat
	_onda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_onda.top_level = true
	_onda.visible = false
	add_child(_onda)


## Começa uma leitura. Devolve se começou.
func comecar() -> bool:
	if t > 0.0 or jogo.morto or jogo.partida.fase == Partida.Fase.FIM:
		return false
	t = Num.ESCANER_TEMPO
	jogo.armadura.escaneando = true
	_de = jogo.armadura.global_position
	_onda.visible = true
	Som.toque3d(self, "escaner", _de, -6.0)
	return true


func _process(delta: float) -> void:
	if t <= 0.0:
		return
	t -= delta
	var f := 1.0 - clampf(t / Num.ESCANER_TEMPO, 0.0, 1.0)
	var r := maxf(0.5, Montagem.escaner_alcance() * ease(f, 0.6))
	_onda.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(r, 10.0, r)), _de + Vector3(0, 0.6, 0))
	_mat.albedo_color.a = 0.6 * (1.0 - f * f)
	if t <= 0.0:
		_onda.visible = false
		jogo.armadura.escaneando = false
		ler(_de)


## O que a onda pegou: dados das espécies novas, e o aviso dos lugares não lidos no alcance (eles se estudam de
## perto, doc §51). Devolve quantos dados rendeu.
func ler(de: Vector3) -> int:
	leituras += 1
	var partida := jogo.partida
	var pesq := partida.pesquisa
	var alcance := Montagem.escaner_alcance()
	var rendeu := 0
	var achou := jogo.planeta.perto(de, alcance, pesq.lugares)
	jogo.planeta.realcar(de, alcance)
	if not achou.is_empty() and jogo.hud_jogo:
		var l: Dictionary = achou[0]
		var d := roundi(Vector2((l["pos"] as Vector3).x - de.x, (l["pos"] as Vector3).z - de.z).length())
		jogo.hud_jogo.noticia("%s a %d m" % [String(l["nome"]), d], "chegue perto e estude: {agir}".format({"agir": "△" if Botoes.controle else "E"}))
	var sim: Object = jogo.enxame.sim if jogo.enxame else null
	if sim:
		var esp: PackedInt32Array = sim.especies_perto(de, alcance)
		for e in mini(esp.size(), NOMES_ESPECIE.size()):
			if esp[e] > 0 and not pesq.especies.has(e):
				pesq.especies.append(e)
				partida.ganhar_dados(Num.DADOS_ESPECIE, "%s catalogado" % NOMES_ESPECIE[e])
				rendeu += Num.DADOS_ESPECIE
	if rendeu > 0:
		Som.toque3d(self, "escaneado", de, -4.0)
	elif jogo.hud_jogo and achou.is_empty():
		jogo.hud_jogo.noticia("nada novo no alcance", "o escâner chega a %d m" % roundi(alcance))
	return rendeu
