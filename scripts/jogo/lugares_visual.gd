class_name LugaresVisual
## Como os lugares de pesquisa aparecem (doc §51): os modelos e o farol de cada um. O farol é a faixa de luz que sobe
## do lugar e a marca que flutua em cima, as duas vistas de qualquer canto do mapa (a névoa não as apaga), que somem
## com a sonda perto e apagam quando o lugar é lido (o `Planeta` acende: `acender`).
##
## Os modelos:
##   - os dos biomas (docs/VISUAL-LUGARES.md §10, passo L2): das peças das folhas, por `tools/lugares_glb.py`, em
##     assets/lugares/<bioma>/<tipo>.glb, com as medidas em `LugaresMedidas`. A cor vem dos vértices (`pecas`); o que
##     brilha (`luz_*`), o que acende de noite (`noite_*`, pela `noite`), o gelo que se vê através (`transl_*`) e o
##     vapor (`nuvem_*`) têm material próprio; o que só existe de noite (`noturno_*`, o vapor do poço do deserto)
##     aparece com o escuro. As bolas do vapor, da fumaça e do gás (`nuvem_*`) não se desenham: cada coluna delas vira
##     um emissor de partículas que sobe da bola de baixo até a de cima, crescendo e sumindo (relatório §196, `_vapor`).
## O chão (`Chao`, em camadas `chao<k>`) se deita no relevo (`deitar`) e
##     tinge o chão do planeta (`lugar_chao.gdshader`); o modelo também acompanha o relevo. A nave de quem veio antes
##     tem a sonda dela, morta, no pé (`Destrocos.corpo_morto`), e é a nave da base caída (relatório §235): o modelo
##     do Blender de uma das três quedas (`assets/lugares/nave_caida_<q>.glb`, sorteada pela semente do planeta,
##     `queda`), com o enfeite do bioma para aquela queda (`<bioma>/nave_<q>.glb`);
##   - os antigos, do Blender (`tools/lugares.py`, um .glb por tipo em assets/lugares/), com os materiais do jogo
##     trocados pelo nome: os tipos que ainda não têm o do bioma.

const CENAS := {
	"sonda": preload("res://assets/lugares/sonda.glb"),
	"ossada": preload("res://assets/lugares/ossada.glb"),
	"cristal": preload("res://assets/lugares/cristal.glb"),
	"ninho": preload("res://assets/lugares/ninho.glb"),
	"pedra": preload("res://assets/lugares/pedra.glb"),
	"resina": preload("res://assets/lugares/resina.glb"),
}
const AZUL := Color(0.42, 0.88, 1.0)
const FAROL_BAIXO := 14.0  # m: o farol que sobe com a sonda perto (relatório §194); o alto é o do escâner
const SOME_PERTO := Vector2(18.0, 32.0)  # a faixa some com a sonda a menos de 18 m (inteira a mais de 32 m)
const MARCA_PERTO := Vector2(6.0, 16.0)  # a marca só fica fraca bem em cima
## O feixe de longe (doc §106, a G9): inteiro até 120 m, enfraquecendo até 300 m e apagado depois (a não ser nos
## 20 s depois de um escâner que chegou nele). Antes ele se via do mapa todo e os feixes enchiam o céu.
const FEIXE_LONGE := Vector3(120.0, 300.0, 330.0)  # começa a enfraquecer, o mais fraco, apagado
const FEIXE_FRACO := 0.35  # a força em 300 m
const REALCE := 20.0  # s de feixe depois do escâner

static var _mats := {}
static var _sh_lugar: Shader
static var _sh_resina: Shader
static var _sh_farol: Shader
static var _sh_marca: Shader
static var _mat_farol: ShaderMaterial
static var _mat_marca: ShaderMaterial
static var _malha_faixa: ArrayMesh
static var _cenas_bioma := {}  # o caminho do .glb -> a cena carregada
static var _mats_bioma := {}  # o nome do material -> o material do jogo
static var _sh_chao: Shader
static var _noturnos := {}  # o nome do material que só aparece de noite -> o alfa dele, aceso
static var _colunas := {}  # a malha de um modelo e a superfície do vapor -> as colunas dela (`_colunas_de`)
static var _mat_sumido: StandardMaterial3D
static var _caixas := {}  # a malha -> a caixa do que se desenha dela (`caixa_visivel`)
static var _tex_vapor: ImageTexture
const VAPOR_VEL := 1.2  # m/s: a fumaça subindo
const VAPOR_DENSO := 4.5  # partículas por raio de bola ao longo da coluna
const VAPOR_TAM := 1.7  # o lado de cada partícula, em raios da bola de baixo
const VAPOR_ALFA := 0.6  # o alfa de cada uma (umas por cima das outras somam)
const VAPOR_NOITE := Color(0.24, 0.42, 0.45)  # a cor do vapor de noite (a da folha, VAPOR_N)
## A força das luzes da noite nos lugares dos biomas (0 de dia, 1 de noite; a `DiaNoite` põe).
static var noite := 0.0
## A queda da nave de quem veio antes neste planeta ("a" de lado, "b" sentada e torta, "c" de cabeça para baixo;
## tools/nave_caida.py): o `Planeta` sorteia pela semente (`queda_de`).
static var queda := "b"
static var _mats_nave := {}  # o material da máquina + o bioma -> o material gasto da nave caída
const PUXA_CHAO := 0.16  # m: o chão dos lugares puxado para a câmera, acima do relevo fino do Terrain3D
const NOITE_FORCA := 2.4  # o brilho das luzes da noite, acesas


## Até os modelos dos biomas (docs/VISUAL-LUGARES.md §10, L2 a L6), os tipos novos usam o modelo de hoje mais perto.
const PROVISORIO := {
	"agua": "resina", "ar": "pedra", "solo": "pedra", "energia": "cristal", "abrigo": "pedra", "perigo": "ninho",
	"vidro": "cristal", "carapaca": "ossada", "preso": "cristal", "cascata": "cristal", "flor": "resina",
	"ambar": "resina", "ovo": "ninho", "nave": "sonda", "colosso": "ossada", "sob_gelo": "cristal", "colmeia": "ninho",
	"monolitos": "pedra",
}


## A queda da nave caída no planeta da `semente` (o mesmo sorteio de `tools/nave_caida.sorteio`).
static func queda_de(semente: int) -> String:
	return "abc"[posmod(semente * 613 + 17, 3)]


## O lugar do tipo tem o modelo do bioma?
static func do_bioma(bioma: String, tipo: String) -> bool:
	return LugaresMedidas.D.has(bioma) and (LugaresMedidas.D[bioma] as Dictionary).has(tipo)


## As medidas do lugar do bioma (`LugaresMedidas`), ou vazio.
static func medidas(bioma: String, tipo: String) -> Dictionary:
	return (LugaresMedidas.D[bioma] as Dictionary)[tipo] if do_bioma(bioma, tipo) else {}


## Põe o modelo do tipo em `v` (a origem no chão, no meio do lugar). Devolve a raiz do modelo.
static func montar(tipo: String, v: Node3D, bioma := "") -> Node3D:
	if do_bioma(bioma, tipo):
		return _montar_bioma(bioma, tipo, v)
	tipo = String(PROVISORIO.get(tipo, tipo))
	var cena: PackedScene = CENAS.get(tipo, CENAS["pedra"])
	var raiz := cena.instantiate() as Node3D
	raiz.name = "Modelo"
	v.add_child(raiz)
	_vestir(raiz)
	if tipo == "cristal":
		var luz := OmniLight3D.new()
		luz.light_color = Color(0.7, 0.4, 1.0)
		luz.light_energy = 1.2
		luz.omni_range = 10.0
		luz.position.y = 2.2
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 140.0
		luz.distance_fade_length = 40.0
		v.add_child(luz)
	return raiz


static func _montar_bioma(bioma: String, tipo: String, v: Node3D) -> Node3D:
	var caminho := "res://assets/lugares/%s/%s.glb" % [bioma, tipo if tipo != "nave" else "nave_" + queda]
	if not _cenas_bioma.has(caminho):
		_cenas_bioma[caminho] = load(caminho)
	var raiz := (_cenas_bioma[caminho] as PackedScene).instantiate() as Node3D
	raiz.name = "Modelo"
	v.add_child(raiz)
	_vestir_bioma(raiz)
	var m := medidas(bioma, tipo)
	if float(m.get("marco", 0.0)) > 0.0 and tipo != "nave":  # (a nave também é marco, mas o modelo dela é outro)
		_alto_3d(raiz, "res://assets/lugares/%s/marco.glb" % bioma)
	elif m.get("alta", false):  # os lugares de estudo em alta (relatório §241, tools/achados_alta.py)
		_alto_3d(raiz, "res://assets/lugares/%s/%s_alto.glb" % [bioma, tipo if tipo != "nave" else "nave_" + queda])
	if tipo == "nave":
		_nave_caida(raiz, bioma, float(m.get("afunda", 0.0)))
	if m.has("morta"):
		var q: Vector3 = m["morta"]
		var morta := Node3D.new()
		morta.name = "SondaMorta"
		raiz.add_child(morta)
		# tombada para um lado e meio enterrada, como os destroços; o rumo é o da folha
		morta.position = Vector3(q.x, -1.05, q.y)
		morta.basis = Basis(Vector3.UP, deg_to_rad(q.z)) * Basis(Vector3.FORWARD, 0.6) * Basis(Vector3.RIGHT, -0.12)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(bioma) % 1000
		Destrocos.corpo_morto(morta, rng)
	return raiz


## O modelo em alta junto do lugar, que traz o chão e o enfeite: o marco do bioma (`marco.glb`; relatório
## §238–§240: a ossada por tools/ossada_alta.py, os outros por tools/marcos_alta.py) ou o lugar de estudo
## (`<tipo>_alto.glb`, §241, tools/achados_alta.py). A malha densa (`*_alto`, nas peles de textura `alto_*` e nos
## `noite_*`/`pecas` da cor dos vértices) e o corpo sólido leve à parte (`Colisao`), que não se desenha (`solido`
## usa ele e pula a densa).
static func _alto_3d(raiz: Node3D, caminho: String) -> void:
	if not ResourceLoader.exists(caminho):
		return
	if not _cenas_bioma.has(caminho):
		_cenas_bioma[caminho] = load(caminho)
	var cena := (_cenas_bioma[caminho] as PackedScene).instantiate() as Node3D
	if caminho.ends_with("/cofre_alto.glb"):  # sem as placas de pedra grudadas no casco (relatório §350, ele pediu)
		for n in cena.find_children("Crosta*", "", true, false):
			n.get_parent().remove_child(n)
			n.free()
	raiz.add_child(cena)
	_vestir_bioma(cena)
	var col := cena.find_child("Colisao", true, false) as MeshInstance3D
	if col:
		col.layers = 0  # (nenhuma câmera desenha)
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## O cofre do povo antigo (relatório §325, a flor fechada): lido, as cinco pétalas (`Petala0`…`Petala4`, a origem
## na dobradiça, na beira do piso) se afastam `COFRE_ABRE` graus para fora, a luz de dentro acende (os nós `Luz*`,
## apagados no calado) e uma luz ciano sai pelas frestas. Com `animar`, devagar (`COFRE_ABRE_T` s); sem, de uma vez
## (o save, a chegada ao planeta).
const COFRE_ABRE := 3.5
const COFRE_ABRE_T := 3.0
const COFRE_LUZ := Color(0.37, 0.94, 0.85)


## As pétalas do cofre: os nós `Petala<k>` (as dobradiças), sem as malhas de dentro delas.
static func petalas(raiz: Node) -> Array[Node3D]:
	var r: Array[Node3D] = []
	for n in raiz.find_children("Petala*", "Node3D", true, false):
		if not String(n.name).contains("_"):
			r.append(n as Node3D)
	return r


static func abrir_cofre(v: Node3D, aberto: bool, animar: bool) -> void:
	if v == null or not is_instance_valid(v) or (v.has_meta("cofre_aberto") and bool(v.get_meta("cofre_aberto")) == aberto):
		return
	v.set_meta("cofre_aberto", aberto)
	var tw: Tween = v.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT) if animar else null
	var t := COFRE_ABRE_T if animar else 0.0
	for p in petalas(v):
		if not p.has_meta("xf0"):
			p.set_meta("xf0", p.transform)
		var x0: Transform3D = p.get_meta("xf0")
		var fora := Vector3(x0.origin.x, 0.0, x0.origin.z)
		if fora.length() < 0.01:
			continue
		var eixo := Vector3.UP.cross(fora.normalized()).normalized()
		var alvo := Transform3D(Basis(eixo, deg_to_rad(COFRE_ABRE if aberto else 0.0)) * x0.basis, x0.origin)
		if tw:
			tw.tween_property(p, "transform", alvo, t)
		else:
			p.transform = alvo
	for n in v.find_children("Luz*", "Node3D", true, false):
		(n as Node3D).visible = aberto
	var luz := v.get_node_or_null("LuzCofre") as OmniLight3D
	if luz == null:
		luz = OmniLight3D.new()
		luz.name = "LuzCofre"
		luz.light_color = COFRE_LUZ
		luz.omni_range = 14.0
		luz.position.y = 3.5
		luz.shadow_enabled = false
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 140.0
		luz.distance_fade_length = 40.0
		luz.light_energy = 0.0
		v.add_child(luz)
	if tw:
		tw.tween_property(luz, "light_energy", 2.2 if aberto else 0.0, t)
	else:
		luz.light_energy = 2.2 if aberto else 0.0


## A nave da base caída (relatório §235), na queda do planeta: o modelo do Blender, já no chão do lugar, com os
## materiais das máquinas gastos (ferrugem, queimado, a sujeira do bioma) e o casco afundado mais no bioma (`afunda`:
## a areia, a água). As peças soltas ficam no chão.
static func _nave_caida(raiz: Node3D, bioma: String, afunda: float) -> void:
	var caminho := "res://assets/lugares/nave_caida_%s.glb" % queda
	if not _cenas_bioma.has(caminho):
		_cenas_bioma[caminho] = load(caminho)
	var cena := (_cenas_bioma[caminho] as PackedScene).instantiate() as Node3D
	raiz.add_child(cena)
	Andador.vestir(cena, Transform3D.IDENTITY)
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, _gasto(mi.get_surface_override_material(s), bioma))
	var casco := cena.find_child("Casco", true, false) as Node3D
	if casco:
		casco.position.y -= afunda


static func _gasto(m: Material, bioma: String) -> Material:
	if not m is ShaderMaterial:
		return m
	var chave := "%d/%s" % [m.get_instance_id(), bioma]
	if not _mats_nave.has(chave):
		var c := (m as ShaderMaterial).duplicate() as ShaderMaterial
		c.set_shader_parameter("ferrugem", 0.45)
		c.set_shader_parameter("estrago", 0.5)  # (acima de 0,55 a borda das manchas vira brasa)
		c.set_shader_parameter("sujeira", 2.0)
		c.set_shader_parameter("barro", {"floresta": 0.35, "alagado": 0.7}.get(bioma, 0.0))
		_mats_nave[chave] = c
	return _mats_nave[chave]


static func _vestir_bioma(no: Node) -> void:
	for f in no.get_children():
		if f is MeshInstance3D:
			var mi := f as MeshInstance3D
			if _no_chao(mi):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				var nome: String = m.resource_name if m != null else mi.mesh.surface_get_name(s)
				if nome.begins_with("nuvem_") or nome.begins_with("noturno_nuvem_"):
					mi.set_surface_override_material(s, _sumido())
					_vapor(mi, s, _material_bioma(nome, m as BaseMaterial3D))
				else:
					mi.set_surface_override_material(s, _material_bioma(nome, m as BaseMaterial3D))
		_vestir_bioma(f)


## A caixa do que se desenha da malha de `mi`: sem as superfícies sumidas (as bolas do vapor, `_sumido`), que
## ficam na caixa da malha (relatório §266). Guardada por malha (os lugares do mesmo tipo dividem a malha).
static func caixa_visivel(mi: MeshInstance3D) -> AABB:
	if mi.mesh == null:  # (as peças da sonda morta, fundidas na Junta: relatório §220)
		return mi.get_aabb()
	var sumidas: Array[int] = []
	for s in mi.mesh.get_surface_count():
		if _mat_sumido != null and mi.get_surface_override_material(s) == _mat_sumido:
			sumidas.append(s)
	if sumidas.is_empty():
		return mi.get_aabb()
	var chave := mi.mesh.get_instance_id()
	if not _caixas.has(chave):
		var cx := AABB()
		var tem := false
		for s in mi.mesh.get_surface_count():
			if s in sumidas:
				continue
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if tem:
					cx = cx.expand(v)
				else:
					cx = AABB(v, Vector3.ZERO)
					tem = true
		_caixas[chave] = cx
	return _caixas[chave]


## O material que não desenha nada (as bolas do vapor, trocadas pelas partículas).
static func _sumido() -> StandardMaterial3D:
	if _mat_sumido == null:
		_mat_sumido = StandardMaterial3D.new()
		_mat_sumido.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mat_sumido.albedo_color = Color(1, 1, 1, 0)
		_mat_sumido.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _mat_sumido


## As colunas de bolas da superfície `s` de `malha`: cada bola é um pedaço solto da malha (os índices não se tocam
## de uma para outra); as que se encostam formam uma coluna, da mais baixa à mais alta. Cada coluna:
## {"de", "ate": Vector3, "r0", "r1": float, "n": int}.
static func _colunas_de(malha: Mesh, s: int) -> Array:
	var chave := "%d:%d" % [malha.get_instance_id(), s]
	if _colunas.has(chave):
		return _colunas[chave]
	var a := malha.surface_get_arrays(s)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var pai := PackedInt32Array()
	pai.resize(vs.size())
	for i in vs.size():
		pai[i] = i
	for t in range(0, ids.size() - 2, 3):
		_unir(pai, ids[t], ids[t + 1])
		_unir(pai, ids[t], ids[t + 2])
	var caixas := {}
	for i in vs.size():
		var r := _raiz(pai, i)
		if caixas.has(r):
			caixas[r] = (caixas[r] as AABB).expand(vs[i])
		else:
			caixas[r] = AABB(vs[i], Vector3.ZERO)
	var bolas: Array = []  # [centro, raio]
	for r in caixas:
		var c: AABB = caixas[r]
		bolas.append([c.get_center(), (c.size.x + c.size.z) * 0.25])
	var grupo := PackedInt32Array()
	grupo.resize(bolas.size())
	for i in bolas.size():
		grupo[i] = i
	for i in bolas.size():
		for k in range(i + 1, bolas.size()):
			if (bolas[i][0] as Vector3).distance_to(bolas[k][0]) < (float(bolas[i][1]) + float(bolas[k][1])) * 1.15:
				_unir(grupo, i, k)
	var por := {}
	for i in bolas.size():
		var g := _raiz(grupo, i)
		if not por.has(g):
			por[g] = []
		(por[g] as Array).append(bolas[i])
	var out: Array = []
	for g in por:
		var bs: Array = por[g]
		bs.sort_custom(func(x, y): return (x[0] as Vector3).y < (y[0] as Vector3).y)
		var de: Vector3 = bs[0][0]
		var ate: Vector3 = bs[-1][0]
		var rm := 0.0
		for b in bs:
			rm += float(b[1]) / bs.size()
		# a fumaça passa da bola de cima e some no ar (as colunas curtas, das bocas pequenas, ganham um fio mais longo)
		var r_top := float(bs[-1][1])
		var rumo := (ate - de).normalized() if de.distance_to(ate) > 0.3 else Vector3.UP
		ate += rumo * maxf(r_top * 1.5, float(bs[0][1]) * 5.0 - de.distance_to(ate))
		out.append({"de": de, "ate": ate, "r0": float(bs[0][1]), "r1": maxf(r_top * 1.2, float(bs[0][1]) * 1.6),
			"n": clampi(int(de.distance_to(ate) / maxf(0.3, rm) * VAPOR_DENSO) + 6, 10, 48)})
	_colunas[chave] = out
	return out


static func _raiz(pai: PackedInt32Array, i: int) -> int:
	while pai[i] != i:
		pai[i] = pai[pai[i]]
		i = pai[i]
	return i


static func _unir(pai: PackedInt32Array, x: int, y: int) -> void:
	var a := _raiz(pai, x)
	var b := _raiz(pai, y)
	if a != b:
		pai[maxi(a, b)] = mini(a, b)


## As partículas do vapor no lugar das bolas da superfície `s` de `mi` (relatório §196): de cada coluna, a fumaça
## sai da bola de baixo, sobe até a de cima a `VAPOR_VEL`, cresce do raio de baixo ao de cima e some no fim. A cor e o
## alfa são os do material da folha (`mat`; o de noite acende com o escuro, `acender_noite`).
static func _vapor(mi: MeshInstance3D, s: int, mat: Material) -> void:
	var sm := mat as StandardMaterial3D
	if sm == null:
		return
	_material_vapor(sm)
	for col: Dictionary in _colunas_de(mi.mesh, s):
		var de: Vector3 = col["de"]
		var ate: Vector3 = col["ate"]
		var r0: float = col["r0"]
		var r1: float = col["r1"]
		var dist := de.distance_to(ate)
		var vida := clampf(dist / VAPOR_VEL, 2.5, 10.0)
		var p := GPUParticles3D.new()
		p.name = "Vapor"
		p.position = de
		p.amount = int(col["n"])
		p.lifetime = vida
		p.preprocess = vida  # (já cheia quando aparece)
		p.randomness = 0.3
		p.fixed_fps = 30
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var meio := (ate - de) * 0.5
		var lado := r1 * 1.6
		p.visibility_aabb = AABB(Vector3(minf(0.0, meio.x * 2.0) - lado, -r0, minf(0.0, meio.z * 2.0) - lado),
			Vector3(absf(meio.x * 2.0) + lado * 2.0, dist + r0 + lado, absf(meio.z * 2.0) + lado * 2.0))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = r0 * 0.45
		pm.direction = (ate - de).normalized() if dist > 0.01 else Vector3.UP
		pm.spread = 10.0
		pm.initial_velocity_min = dist / vida * 0.8
		pm.initial_velocity_max = dist / vida * 1.2
		pm.gravity = Vector3.ZERO
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -18.0
		pm.angular_velocity_max = 18.0
		pm.scale_min = 0.7
		pm.scale_max = 1.3
		var cresce := Curve.new()
		cresce.max_value = maxf(1.0, r1 / r0 * 1.1)
		cresce.add_point(Vector2(0.0, 0.7))
		cresce.add_point(Vector2(1.0, r1 / r0 * 1.1))
		var ct := CurveTexture.new()
		ct.curve = cresce
		pm.scale_curve = ct
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.12, Color(1, 1, 1, VAPOR_ALFA))
		g.add_point(0.6, Color(1, 1, 1, VAPOR_ALFA * 0.75))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2.ONE * r0 * VAPOR_TAM
		q.material = sm
		p.draw_pass_1 = q
		mi.add_child(p)


## A mancha de cada partícula: redonda e macia na borda, falhada por dentro por um ruído (um tufo, não uma bola).
static func _textura_vapor() -> ImageTexture:
	const N := 64
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.frequency = 0.09
	ruido.fractal_octaves = 3
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var d := Vector2(x + 0.5 - N * 0.5, y + 0.5 - N * 0.5).length() / (N * 0.5)
			var borda := 1.0 - smoothstep(0.35, 1.0, d)
			var falha := clampf(0.55 + 0.75 * ruido.get_noise_2d(x, y), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, borda * borda * falha))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## O material da folha virado o das partículas: a mancha redonda e macia, de frente para a câmera, com o alfa da
## rampa (e o de noite, `acender_noite`, no alfa da cor).
static func _material_vapor(sm: StandardMaterial3D) -> void:
	if sm.billboard_mode == BaseMaterial3D.BILLBOARD_PARTICLES:
		return
	if _tex_vapor == null:
		_tex_vapor = _textura_vapor()
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = _tex_vapor
	sm.proximity_fade_enabled = true
	sm.proximity_fade_distance = 1.2
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED


static func _no_chao(n: Node) -> bool:
	while n != null:
		if n.name == &"Chao":
			return true
		if n.name == &"Modelo":
			return false
		n = n.get_parent()
	return false


## O material do jogo para um material dos modelos dos biomas; `importado` traz a cor (o alfa, o brilho da noite).
static func _material_bioma(nome: String, importado: BaseMaterial3D) -> Material:
	var chave := nome
	if _mats_bioma.has(chave):
		return _mats_bioma[chave]
	var cor := importado.albedo_color if importado else Color.WHITE
	if nome.begins_with("noturno_nuvem_"):
		# o vapor que só se vê de noite: o alfa vem com o escuro, na cor da noite da folha (um azul fundo, aceso de
		# leve pela água de baixo)
		var nn := StandardMaterial3D.new()
		nn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		nn.albedo_color = Color(VAPOR_NOITE, cor.a * noite)
		nn.emission_enabled = true
		nn.emission = VAPOR_NOITE
		nn.emission_energy_multiplier = 0.5
		nn.roughness = 1.0
		nn.metallic_specular = 0.0
		_noturnos[chave] = cor.a
		_mats_bioma[chave] = nn
		return nn
	if nome.begins_with("chao"):
		_mats_bioma[chave] = _material_chao(nome, importado)
		return _mats_bioma[chave]
	if PelesAlto.D.has(nome):
		_mats_bioma[chave] = _material_alto(nome)
		return _mats_bioma[chave]
	if nome.begins_with("nuvem_"):
		var nv := StandardMaterial3D.new()
		nv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		nv.albedo_color = cor
		nv.roughness = 1.0
		nv.metallic_specular = 0.0
		nv.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		nv.shadow_to_opacity = false
		_mats_bioma[chave] = nv
		return nv
	var m: ShaderMaterial = _lugar(Color.WHITE, 0.8, 0.0, 0.3, 0.6)
	m.set_shader_parameter("cor_vertice", 1.0)
	if nome.begins_with("luz_"):
		m.set_shader_parameter("brilho", importado.emission if importado and importado.emission_enabled else cor)
		m.set_shader_parameter("brilho_forca", 2.2)
		m.set_shader_parameter("sujeira", 0.0)
	elif nome.begins_with("noite_"):
		m.set_shader_parameter("brilho", importado.emission if importado and importado.emission_enabled else cor)
		m.set_shader_parameter("brilho_forca", NOITE_FORCA * noite)
	elif nome.begins_with("transl_"):
		var t := StandardMaterial3D.new()
		t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.albedo_color = Color(cor.r, cor.g, cor.b, cor.a)
		t.roughness = 0.15
		t.metallic_specular = 0.7
		t.cull_mode = BaseMaterial3D.CULL_BACK
		_mats_bioma[chave] = t
		return t
	_mats_bioma[chave] = m
	return m


## O material de uma pele dos marcos em alta (relatório §238–§239, `marco_alto.gdshader`): as texturas e os números
## de `PelesAlto` (gerado pelo tools/kit_alta.py); o pé `chao` vai na cor do chão do planeta.
static var _sh_alto: Shader


static func _material_alto(nome: String) -> ShaderMaterial:
	if _sh_alto == null:
		_sh_alto = load("res://scripts/jogo/marco_alto.gdshader")
	var d: Dictionary = PelesAlto.D[nome]
	var m := ShaderMaterial.new()
	m.shader = _sh_alto
	var tex := func(t: String) -> Texture2D: return load("res://assets/lugares/texturas/%s_1k.jpg" % t)
	m.set_shader_parameter("tex_a", tex.call(d["a"] + "_diff"))
	m.set_shader_parameter("tex_a_n", tex.call(d["a"] + "_nor_gl"))
	m.set_shader_parameter("tex_a_r", tex.call(d["a"] + "_rough"))
	m.set_shader_parameter("tex_b", tex.call(d["b"] + "_diff"))
	m.set_shader_parameter("tex_c", tex.call(d["c"] + "_diff"))
	m.set_shader_parameter("tex_pe", tex.call(d["pe"] + "_diff"))
	m.set_shader_parameter("tex_pe_n", tex.call(d["pe"] + "_nor_gl"))
	for k: String in d:
		if k in ["a", "b", "c", "pe", "chao_luz"]:
			continue
		if d[k] is String and d[k] == "chao":
			# o pé na cor do chão do planeta (a `poeira` é a dele escurecida em 12%, `Base`): some no chão; a queda
			# (relatório §243) clareia mais (`chao_luz`)
			var luz := float(d.get("chao_luz", 1.0))
			var c := Acabamento.poeira.lightened(0.1)
			m.set_shader_parameter(k, Color(c.r * luz, c.g * luz, c.b * luz, c.a))
		else:
			m.set_shader_parameter(k, d[k])
	return m


## O chão de uma camada (`chao<k>`, com `_luz_*` ou `_noite_*` quando brilha): a camada de cima desenhada depois.
static func _material_chao(nome: String, importado: BaseMaterial3D) -> ShaderMaterial:
	if _sh_chao == null:
		_sh_chao = load("res://scripts/jogo/lugar_chao.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _sh_chao
	m.set_shader_parameter("base", _cor_chao())
	m.set_shader_parameter("puxa", PUXA_CHAO)
	m.set_shader_parameter("ruido", Acabamento.ruido())
	var resto := nome.substr(4)
	var k := resto.get_slice("_", 0).to_int()
	m.render_priority = clampi(k - 20, -100, 100)  # (antes dos outros transparentes: o vapor, o gelo)
	if resto.contains("_luz_") or resto.contains("_noite_"):
		m.set_shader_parameter("brilho", importado.emission if importado and importado.emission_enabled else Color.WHITE)
		m.set_shader_parameter("brilho_forca", 2.2 if resto.contains("_luz_") else NOITE_FORCA * noite)
	if resto.contains("_agua"):
		# a água pintada (as poças, os regos): as marolas e as gotas da água dos lagos (relatório §214)
		m.set_shader_parameter("agua", 1.0)
		m.set_shader_parameter("chuva", Mundo.atual.chuva if Mundo.atual else 0.0)
	return m


## A cor do chão do planeta, que as manchas tingem.
static func _cor_chao() -> Color:
	return Acabamento.poeira * 0.92


## Deita o lugar no relevo: cada vértice do chão (`Chao`, as manchas e os regos) e do modelo desce ou sobe com o chão
## debaixo dele (o modelo é desenhado no plano; uma coluna fica de pé, que os vértices dela têm o mesmo chão, e o que é
## largo acompanha o relevo calmo do lugar). A sonda morta da nave desce inteira. As malhas viram de cada lugar (dois
## lugares iguais caem em relevos diferentes).
static func deitar(raiz: Node3D, altura: Callable, forcar := false) -> void:
	if not forcar and raiz.find_child("Chao", true, false) == null:
		return  # (os modelos antigos, do Blender, ficam como estão; `forcar`: os ninhos em alta, relatório §243)
	var y0 := raiz.global_position.y
	var morta := raiz.find_child("SondaMorta", true, false) as Node3D
	if morta:
		var w := morta.global_position
		morta.global_position.y += float(altura.call(w.x, w.z)) - y0
	# a nave caída (relatório §235): cada peça dela inteira (o casco, as pétalas, o mastro, as chapas), assentada no
	# relevo pelo pivô dela, sem entortar
	var nave := raiz.find_child("NaveCaida", true, false) as Node3D
	if nave:
		for f in nave.get_children():
			if f is Node3D:
				var w := (f as Node3D).global_position
				(f as Node3D).global_position.y += float(altura.call(w.x, w.z)) - y0
	# as pétalas do cofre (relatório §328): a dobradiça sobe com o chão dela, e a pétala, que entorta pelo relevo
	# como o resto, gira em volta do pé dela quando abre
	var sobe := {}
	for p in petalas(raiz):
		var w := p.global_position
		sobe[p] = float(altura.call(w.x, w.z)) - y0
		p.global_position.y += float(sobe[p])
	var lista: Array = raiz.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in lista:
		if (morta and morta.is_ancestor_of(mi)) or (nave and nave.is_ancestor_of(mi)):
			continue
		var ja := 0.0  # (o que a pétala dela já subiu)
		for p: Node3D in sobe:
			if p.is_ancestor_of(mi):
				ja = float(sobe[p])
		var xf := mi.global_transform
		var inv := xf.affine_inverse()
		var nova := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)  # (no mundo, de uma vez)
			for i in vs.size():
				var w := vs[i]
				vs[i] = Vector3(w.x, w.y + float(altura.call(w.x, w.z)) - y0 - ja, w.z)
			a[Mesh.ARRAY_VERTEX] = inv * vs
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], _lods(mi.mesh, s))
			nova.surface_set_material(s, mi.get_surface_override_material(s))
		mi.mesh = nova


## Os níveis de LOD da superfície `s` de `m`, os que a importação fez (L8, relatório §220). A malha deitada é
## refeita, e sem eles os modelos ficavam inteiros a qualquer distância. Os índices valem para ela também: só a
## altura dos vértices muda. Ficam guardados por malha: os de 16 bits saem um por um.
static func _lods(m: Mesh, s: int) -> Dictionary:
	var chave := "%d/%d" % [m.get_instance_id(), s]
	if _lods_de.has(chave):
		return _lods_de[chave]
	var d := {}
	var sup := RenderingServer.mesh_get_surface(m.get_rid(), s)
	var n_idx := int(sup.get("index_count", 0))
	var bytes_idx: PackedByteArray = sup.get("index_data", PackedByteArray())
	var largura := bytes_idx.size() / n_idx if n_idx > 0 else 2
	for lod: Dictionary in sup.get("lods", []):
		var bytes: PackedByteArray = lod["index_data"]
		var idx: PackedInt32Array
		if largura == 4:
			idx = bytes.to_int32_array()
		else:
			idx.resize(bytes.size() / 2)
			for i in idx.size():
				idx[i] = bytes.decode_u16(i * 2)
		d[float(lod["edge_length"])] = idx
	_lods_de[chave] = d
	return d


static var _lods_de := {}


## O corpo sólido do lugar (relatório §219): a malha exata do modelo, já deitado no relevo, menos o chão pintado
## (`Chao`), o vapor e a sonda morta da nave, que ganha a caixa de cada peça. Antes, a sonda atravessava os
## modelos dos lugares.
static func solido(raiz: Node3D) -> void:
	var pular: Array[Node] = []
	pular.append_array(raiz.find_children("Chao", "", true, false))
	pular.append_array(raiz.find_children("*_alto", "MeshInstance3D", true, false))  # (a densa; a `Colisao` vale)
	var morta := raiz.find_child("SondaMorta", true, false) as Node3D
	if morta:
		pular.append(morta)
	Solido.exato(raiz, pular, _mat_sumido)  # (a sonda morta já tem as caixas: Destrocos.corpo_morto)


## A baliza da sonda, cravada pelo drone no lugar lido (docs/VISUAL-LUGARES.md §10, L7; relatório §215; a
## `rascunhos_lugares.baliza` da folha): a base sextavada, o mastro de 3,6 m, a bandeira na `cor` (a da pergunta; nos
## achados e marcos, o laranja da sonda), a caixa laranja no meio e a luz da mente no alto. A origem no chão.
static func baliza(cor: Color) -> Node3D:
	var b := Node3D.new()
	b.name = "Baliza"
	var base := CylinderMesh.new()
	base.top_radius = 0.3
	base.bottom_radius = 0.35
	base.height = 0.3
	base.radial_segments = 6
	_peca(b, base, Vector3(0, 0.15, 0), material("metal"))
	var mastro := CylinderMesh.new()
	mastro.top_radius = 0.06
	mastro.bottom_radius = 0.07
	mastro.height = 3.6
	mastro.radial_segments = 8
	_peca(b, mastro, Vector3(0, 1.8, 0), material("casco"))
	var bandeira := BoxMesh.new()
	bandeira.size = Vector3(1.0, 0.7, 0.05)
	var mb := StandardMaterial3D.new()
	mb.albedo_color = cor
	mb.emission_enabled = true
	mb.emission = cor
	mb.emission_energy_multiplier = 0.35  # (de noite ainda se vê a cor)
	mb.roughness = 0.8
	_peca(b, bandeira, Vector3(0.55, 3.15, 0), mb)
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.22, 0.5, 0.22)
	_peca(b, caixa, Vector3(0, 1.6, 0), material("laranja"))
	var luz := SphereMesh.new()
	luz.radius = 0.16
	luz.height = 0.32
	luz.radial_segments = 10
	luz.rings = 5
	var ml := StandardMaterial3D.new()
	ml.albedo_color = HudJogo.CIANO
	ml.emission_enabled = true
	ml.emission = HudJogo.CIANO
	ml.emission_energy_multiplier = 3.0
	_peca(b, luz, Vector3(0, 3.75, 0), ml)
	return b


static func _peca(pai: Node3D, malha: Mesh, onde: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = onde
	pai.add_child(mi)


## As luzes da noite dos lugares dos biomas: `f` de 0 (dia) a 1 (noite).
static func acender_noite(f: float) -> void:
	if absf(f - noite) < 0.01:
		return
	noite = f
	for chave: String in _mats_bioma:
		if chave.begins_with("noite_") or (chave.begins_with("chao") and chave.contains("_noite_")):
			(_mats_bioma[chave] as ShaderMaterial).set_shader_parameter("brilho_forca", NOITE_FORCA * f)
		elif _noturnos.has(chave):
			(_mats_bioma[chave] as StandardMaterial3D).albedo_color.a = float(_noturnos[chave]) * f


## A poeira do planeta muda de um para outro: os materiais guardados pegam a deste (a `Base` acerta antes).
static func preparar() -> void:
	for chave: String in _mats_bioma:
		if PelesAlto.D.has(chave):  # (o pé `chao` das peles em alta: no segundo planeta da sessão ficava o do primeiro)
			var d: Dictionary = PelesAlto.D[chave]
			var c := Acabamento.poeira.lightened(0.1)
			var luz := float(d.get("chao_luz", 1.0))
			for k: String in d:
				if not k in ["a", "b", "c", "pe", "chao_luz"] and d[k] is String and d[k] == "chao":
					(_mats_bioma[chave] as ShaderMaterial).set_shader_parameter(k, Color(c.r * luz, c.g * luz, c.b * luz, c.a))
		elif chave.begins_with("chao"):
			(_mats_bioma[chave] as ShaderMaterial).set_shader_parameter("base", _cor_chao())
			if chave.contains("_agua"):
				(_mats_bioma[chave] as ShaderMaterial).set_shader_parameter("chuva", Mundo.atual.chuva if Mundo.atual else 0.0)
	for nome: String in _mats:
		var m := _mats[nome] as ShaderMaterial  # o "furo" é um StandardMaterial3D (no segundo jogo da sessão, parava aqui)
		if m and m.shader == _sh_lugar:
			m.set_shader_parameter("poeira", Acabamento.poeira)
			if nome == "terra":
				m.set_shader_parameter("cor", _cor_terra())
			elif nome == "chao":
				m.set_shader_parameter("cor", Acabamento.poeira * 0.92)


static func _cor_terra() -> Color:
	return Acabamento.poeira.lerp(Color(0.46, 0.34, 0.23), 0.35)


static func _vestir(no: Node) -> void:
	for f in no.get_children():
		if f is MeshInstance3D:
			var mi := f as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				var nome: String = m.resource_name if m != null else mi.mesh.surface_get_name(s)
				mi.set_surface_override_material(s, material(nome))
		_vestir(f)


## O material do jogo para o nome que veio do Blender.
static func material(nome: String) -> Material:
	if _mats.has(nome):
		return _mats[nome]
	var m: Material
	match nome:
		"casco":
			m = _lugar(Color(0.62, 0.6, 0.54), 0.45, 0.5, 0.25)
		"metal":
			m = _lugar(Color(0.3, 0.3, 0.31), 0.35, 0.85, 0.2)
		"laranja":
			m = _lugar(Color(0.72, 0.33, 0.11), 0.6, 0.15, 0.3)
		"queimado":
			m = _lugar(Color(0.085, 0.07, 0.06), 0.92, 0.15, 0.4, 0.8)
		"painel":
			m = _lugar(Color(0.04, 0.07, 0.15), 0.16, 0.6, 0.12, 0.3)
			(m as ShaderMaterial).set_shader_parameter("especular", 0.8)
		"luz_pisca":
			m = _lugar(Color(0.2, 0.05, 0.03), 0.4, 0.0, 0.0, 0.0)
			(m as ShaderMaterial).set_shader_parameter("brilho", Color(1.0, 0.22, 0.08))
			(m as ShaderMaterial).set_shader_parameter("brilho_forca", 7.0)
			(m as ShaderMaterial).set_shader_parameter("pisca", 1.7)
		"osso":
			m = _lugar(Color(0.8, 0.75, 0.63), 0.66, 0.0, 0.35)
		"cristal":
			m = _lugar(Color(0.36, 0.2, 0.55), 0.1, 0.3, 0.12, 0.25)
			(m as ShaderMaterial).set_shader_parameter("brilho", Color(0.65, 0.32, 1.0))
			(m as ShaderMaterial).set_shader_parameter("brilho_forca", 0.55)
			(m as ShaderMaterial).set_shader_parameter("borda", 2.2)
			(m as ShaderMaterial).set_shader_parameter("pulso", 1.1)
			(m as ShaderMaterial).set_shader_parameter("especular", 0.9)
		"rocha":
			m = _lugar(Color(0.27, 0.25, 0.23), 0.9, 0.0, 0.45, 1.0)
		"terra":
			m = _lugar(_cor_terra(), 0.95, 0.0, 0.45, 0.6)
		"chao":
			m = _lugar(Acabamento.poeira * 0.92, 0.97, 0.0, 0.4, 0.3)
		"casca":
			m = _lugar(Color(0.76, 0.74, 0.6), 0.35, 0.0, 0.25, 0.5)
		"inseto":
			m = _lugar(Color(0.07, 0.055, 0.04), 0.3, 0.3, 0.2, 0.2)
		"pedra":
			m = _lugar(Color(0.24, 0.25, 0.27), 0.82, 0.05, 0.35, 0.7)
		"glifo":
			m = _lugar(Color(0.05, 0.12, 0.11), 0.4, 0.0, 0.0, 0.0)
			(m as ShaderMaterial).set_shader_parameter("brilho", Color(0.35, 0.95, 0.85))
			(m as ShaderMaterial).set_shader_parameter("brilho_forca", 3.2)
			(m as ShaderMaterial).set_shader_parameter("pulso", 0.9)
		"resina":
			if _sh_resina == null:
				_sh_resina = load("res://scripts/jogo/lugar_resina.gdshader")
			var r := ShaderMaterial.new()
			r.shader = _sh_resina
			m = r
		"furo":
			var f := StandardMaterial3D.new()
			f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			f.albedo_color = Color(0.012, 0.008, 0.005)
			m = f
		_:
			m = _lugar(Color(0.5, 0.5, 0.5), 0.8)
	_mats[nome] = m
	return m


static func _lugar(cor: Color, aspero := 0.7, metal := 0.0, detalhe := 0.3, sujeira := 1.0) -> ShaderMaterial:
	if _sh_lugar == null:
		_sh_lugar = load("res://scripts/jogo/lugar.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _sh_lugar
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("aspero", aspero)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("detalhe", detalhe)
	m.set_shader_parameter("sujeira", sujeira)
	m.set_shader_parameter("poeira", Acabamento.poeira)
	m.set_shader_parameter("ruido", Acabamento.ruido())
	return m


# ---------------------------------------------------------------- o farol

## O farol de um lugar: a faixa (mais alta quanto mais dados o lugar rende), a marca em cima do modelo, a `alto`
## metros, e uma luz azul fraca no pé. Fica debaixo de `v` (o estudo mede o lugar sem ele).
static func farol(dados: int, alto: float, semente: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Farol"
	if _mat_farol == null:
		_sh_farol = load("res://scripts/jogo/farol_lugar.gdshader")
		_mat_farol = ShaderMaterial.new()
		_mat_farol.shader = _sh_farol
		_sh_marca = load("res://scripts/jogo/marca_lugar.gdshader")
		_mat_marca = ShaderMaterial.new()
		_mat_marca.shader = _sh_marca
	var faixa := MeshInstance3D.new()
	faixa.name = "Faixa"
	faixa.mesh = _faixa()
	faixa.material_override = _mat_farol
	faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	faixa.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 260, 40))
	var fase := float(semente % 97) * 0.173
	n.set_meta("alto_feixe", 70.0 + dados * 1.5)  # o feixe do escâner; o de sempre é o baixo (`acender`)
	faixa.set_instance_shader_parameter("altura", FAROL_BAIXO)
	faixa.set_instance_shader_parameter("fase", fase)
	n.add_child(faixa)
	var marca := MeshInstance3D.new()
	marca.name = "Marca"
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	marca.mesh = q
	marca.material_override = _mat_marca
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.custom_aabb = AABB(Vector3(-45, -5, -45), Vector3(90, 90, 90))
	marca.position.y = alto + 1.8
	marca.set_instance_shader_parameter("fase", fase * 3.0)
	n.add_child(marca)
	var luz := OmniLight3D.new()
	luz.name = "Luz"
	luz.light_color = Color(0.5, 0.9, 1.0)
	luz.light_energy = 0.9
	luz.omni_range = 9.0
	luz.position.y = 2.0
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 160.0
	luz.distance_fade_length = 40.0
	n.add_child(luz)
	return n


## A faixa: um quadro vertical em fatias (u de um lado ao outro, v do pé ao topo); o shader vira e estica.
static func _faixa() -> ArrayMesh:
	if _malha_faixa:
		return _malha_faixa
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fatias := 24
	for k in fatias:
		var v0 := float(k) / fatias
		var v1 := float(k + 1) / fatias
		for q in [[0.0, v0], [1.0, v0], [1.0, v1], [0.0, v0], [1.0, v1], [0.0, v1]]:
			st.set_uv(Vector2(q[0], q[1]))
			st.add_vertex(Vector3(q[0] - 0.5, q[1], 0.0))
	_malha_faixa = st.commit()
	return _malha_faixa


## Acende o farol pela distância da sonda (0 a faixa toda apagada, perto; 1 inteira) e apaga o do lugar lido. O
## farol é o baixo, depois que subiu (`subida`, de 0 a 1: relatório §194); de longe ele enfraquece e apaga (doc
## §106). `realce` (o escâner ou a caixa-preta chegou nele há pouco) acende o feixe alto de qualquer distância.
static func acender(f: Node3D, lido: bool, d: float, realce := false, subida := 0.0) -> void:
	var longe := 1.0 - (1.0 - FEIXE_FRACO) * smoothstep(FEIXE_LONGE.x, FEIXE_LONGE.y, d)
	longe *= 1.0 - smoothstep(FEIXE_LONGE.y, FEIXE_LONGE.z, d)
	var sobe := ease(subida, 0.4)
	if realce:
		longe = maxf(longe, 0.9)
	f.visible = not lido and longe > 0.01 and (realce or subida > 0.0)
	if not f.visible:
		return
	var faixa := f.get_node("Faixa") as GeometryInstance3D
	var marca := f.get_node("Marca") as GeometryInstance3D
	var alto := float(f.get_meta("alto_feixe", 80.0)) if realce else FAROL_BAIXO * sobe
	faixa.set_instance_shader_parameter("altura", maxf(alto, 0.5))
	faixa.set_instance_shader_parameter("forca", smoothstep(SOME_PERTO.x, SOME_PERTO.y, d) * longe)
	var mf := 1.0 if realce else sobe
	marca.set_instance_shader_parameter("forca", lerpf(0.25, 1.0, smoothstep(MARCA_PERTO.x, MARCA_PERTO.y, d)) * longe * mf)
