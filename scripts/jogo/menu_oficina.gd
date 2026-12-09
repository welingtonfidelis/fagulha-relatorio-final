class_name MenuOficina
extends Node3D
## O menu do conserto e das melhorias no caminho C (docs/VISUAL-HUD.md §7): a câmera vai para o lado da sonda e cada
## melhoria vira um ponto na peça onde ela entra (as do drone em leque no encaixe dele). Escolhida uma peça do outro
## lado ou nas costas, a câmera gira em volta da sonda até ela; os pontos atrás do corpo ficam apagados. A escolhida ganha o card na
## direita: a peça de perto (uma segunda câmera, ao vivo), o que ela faz numa linha, os números com barras e o custo.
## A peça escolhida que ainda não está na sonda aparece nela enquanto está escolhida (a prova). Em cima, o conserto (a
## chave e a vida do corpo) e a experiência; embaixo, os projetos da Terra. Sem botões na tela: as setas andam pelos
## pontos para o lado apertado (`mover`), e a seta oposta sempre volta pelo mesmo caminho (relatório §196); o pedido e
## o fechar seguem com a `ModoSonda`.

## A peça do modelo onde cada melhoria entra (`Andador.peca`). A blindagem aponta o casco (entre a torre e o drone).
const ANCORA := {
	"metralhadora2": "Arma_E", "foguetes": "Foguetes_D", "canhao": "Canhao", "morteiro": "Morteiros", "minas": "Tambor",
	"lanca_chamas": "Bico", "aranha": "Aranha", "apoio": "Apoio_D", "blindagem": "", "pernas": "Coxa_MD",
	"corrida": "Coxa_FD", "pulso": "Doca_Mente", "drone_forte": "Doca_Mente", "escaner_rapido": "Doca_Mente",
}
## O que cada uma faz, numa linha e sem botões (o `texto` das listas tem os botões; tools/rascunhos_hud2.py `CURTO`).
const CURTO := {
	"conserto": "os drones da base soldam e repõem, sem custo",
	"metralhadora2": "a segunda metralhadora rotativa", "foguetes": "rajada de 12 foguetes da torre",
	"canhao": "tiro pesado onde está a mira", "morteiro": "seis tubos que caem onde você marca",
	"minas": "seis minas soltas embaixo da sonda", "lanca_chamas": "jato curto que queima quem chega",
	"aranha": "desce, anda até a mira e crava", "apoio": "dois drones que lutam no alto",
	"blindagem": "metade a mais de vida no corpo", "pernas": "anda e vira mais rápido",
	"corrida": "corre para a frente", "pulso": "anel de choque em volta do drone",
	"drone_forte": "metade a mais de vida no drone", "escaner_rapido": "o estudo leva um quarto a menos",
	"casco": "o casco das sondas que vieram antes", "pontos_fracos": "as balas acham onde dói",
	"bateria": "a bateria de cristal no drone", "cheiro": "os bandos da noite vêm menores",
	"tripe": "as mordidas tiram menos do corpo", "solda": "o conserto e a reposição mais rápidos",
}
const TIPO := {"armas": "ARMA", "corpo": "CORPO", "drone": "DRONE", "projetos": "PROJETO DA TERRA"}
const LEQUE := 46.0  # px do ponto do encaixe até os outros do mesmo encaixe
const CARD_W := 410.0
const FOTO_H := 230.0
const IDA := 0.5  # s da câmera indo para a oficina
const FOV := 40.0
const FOV_PECA := 34.0  # a câmera do card
const FOV_ARANHA := 15.0
const CHAVE := Vector2(62.0, 50.0)  # o conserto, em cima à esquerda
## A volta da câmera: a distância no chão e a altura (as da vista do bot `--oficina`), o ângulo de começo (38° da frente
## para o lado), quanto a peça pode estar longe da vista antes de a câmera girar, o viés em que ela para (de três
## quartos para a peça) e a pressa do giro.
const VOLTA := 8.4
const VOLTA_ALTO := 2.6
const VOLTA_AZ := 0.667
const VIRA := 80.0  # graus
const VIRA_ENVIESA := 35.0  # graus
const GIRO := 3.5  # 1/s
const ATRAS := 95.0  # graus da vista: o ponto da peça está atrás do corpo, apagado
const ESCURO := Color(0.055, 0.047, 0.039)

var modo: ModoSonda
var _cam: Camera3D
var _de := Transform3D()
var _fov_de := 70.0
var _ida := 1.0
var _az := VOLTA_AZ  # o ângulo da câmera em volta da sonda (0 de frente, positivo para o +x dela)
var _az_alvo := VOLTA_AZ
var _vista: SubViewport
var _cam_peca: Camera3D
var _prova := ""  # a melhoria mostrada na sonda enquanto está escolhida (ainda não instalada)
var _pontos := {}  # a linha (`modo.sel`) -> onde está na tela
## O caminho andado com as setas (relatório §196): cada passo, a linha de onde veio e a seta. A câmera gira com a
## escolha e os pontos mudam de lugar na tela; sem isto, a seta oposta achava outro ponto em vez de voltar.
var _caminho: Array[Dictionary] = []
var _sel_andou := -1  # a linha em que o último passo parou (escolhida por outro lado, o caminho recomeça)
var _vinheta: GradientTexture2D
var _caixa_card: StyleBoxFlat
var _t := 0.0


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.top_level = true
	_cam.fov = FOV
	add_child(_cam)
	_vista = SubViewport.new()
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vista)
	_cam_peca = Camera3D.new()
	_cam_peca.fov = FOV_PECA
	_cam_peca.far = 90.0
	_vista.add_child(_cam_peca)
	var g := Gradient.new()
	g.set_offset(0, 0.45)
	g.set_color(0, Color(0.03, 0.024, 0.016, 0.0))
	g.set_offset(1, 1.0)
	g.set_color(1, Color(0.03, 0.024, 0.016, 0.72))
	_vinheta = GradientTexture2D.new()
	_vinheta.gradient = g
	_vinheta.fill = GradientTexture2D.FILL_RADIAL
	_vinheta.fill_from = Vector2(0.44, 0.5)
	_vinheta.fill_to = Vector2(0.44 + 0.45, 0.5)
	_vinheta.width = 256
	_vinheta.height = 144
	_caixa_card = StyleBoxFlat.new()
	_caixa_card.bg_color = Color(ESCURO, 0.88)
	_caixa_card.border_color = HudJogo.LAR
	_caixa_card.set_border_width_all(2)
	_caixa_card.set_corner_radius_all(14)
	_caixa_card.shadow_color = Color(1.0, 0.6, 0.24, 0.22)
	_caixa_card.shadow_size = 26
	_caixa_card.anti_aliasing = true


func abrir() -> void:
	_t = 0.0
	var gc := modo.jogo.camera.cam
	_de = gc.global_transform
	_fov_de = gc.fov
	_az = VOLTA_AZ
	if _tapado(VOLTA_AZ):
		_az = -VOLTA_AZ  # (um morro do lado de começo: o outro)
	_az_alvo = _az
	_ida = 0.0
	_cam.global_transform = _de
	_cam.fov = _fov_de
	_cam.make_current()
	_vista.world_3d = get_viewport().world_3d
	_vista.size = Vector2i(roundi(CARD_W * Icones.escala), roundi(FOTO_H * Icones.escala))
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_pontos.clear()
	_caminho.clear()
	_provar()
	_cam_peca.global_transform = _foco_peca()
	_cam_peca.fov = _fov_peca()


func fechar() -> void:
	_desprovar()
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if modo.jogo and modo.jogo.camera:
		modo.jogo.camera.cam.make_current()


## O chão da sonda: [o meio, a frente, o lado +x], sem a inclinação do casco.
func _eixos() -> Array:
	var an := modo.corpo.andador
	var x := an.global_basis.x
	x.y = 0.0
	var fr := -an.global_basis.z
	fr.y = 0.0
	return [an.global_position + Vector3.UP * 1.5, fr.normalized(), x.normalized()]


## A câmera da oficina no ângulo `az` em volta da sonda, olhando para ela um pouco à esquerda do meio da tela (o card
## fica à direita). Com um morro ou uma pedra no caminho, mais perto; nunca dentro do chão.
func _na_volta(az: float) -> Transform3D:
	var e := _eixos()
	var meio: Vector3 = e[0]
	var dir: Vector3 = e[1] * cos(az) + e[2] * sin(az)
	var pos := meio + dir * VOLTA + Vector3.UP * VOLTA_ALTO
	var hit := _raio(meio, pos)
	if not hit.is_empty():
		pos = meio + (pos - meio).normalized() * maxf(3.2, meio.distance_to(hit["position"]) - 0.4)
	pos.y = maxf(pos.y, TerrenoTeste.altura(pos.x, pos.z) + 0.8)
	var direita := (-dir).cross(Vector3.UP).normalized()
	var olha := meio + direita * 0.6 - Vector3.UP * 0.3
	return Transform3D(Basis.looking_at(olha - pos, Vector3.UP), pos)


func _raio(meio: Vector3, pos: Vector3) -> Dictionary:
	var dir := (pos - meio).normalized()
	var q := PhysicsRayQueryParameters3D.create(meio + dir * 3.0, pos, 1 | 2)
	return get_world_3d().direct_space_state.intersect_ray(q)


func _tapado(az: float) -> bool:
	var e := _eixos()
	var dir: Vector3 = e[1] * cos(az) + e[2] * sin(az)
	return not _raio(e[0], e[0] + dir * VOLTA + Vector3.UP * VOLTA_ALTO).is_empty()


## O ângulo da peça da melhoria `id` em volta da sonda (o mesmo da câmera), ou NAN para as do meio.
func _angulo(id: String) -> float:
	var e := _eixos()
	var v: Vector3 = _ancora3d(id) - e[0]
	var vf := v.dot(e[1])
	var vx := v.dot(e[2])
	if Vector2(vf, vx).length() < 0.6:
		return NAN
	return atan2(vx, vf)


## A peça da escolhida do outro lado ou nas costas (mais de `VIRA` graus da vista): a câmera gira pelo caminho mais curto
## até ficar de três quartos para ela. As do meio (o encaixe do drone), o conserto e os projetos não mexem na câmera.
func _virar() -> void:
	var id := _id(modo.sel)
	if not ANCORA.has(id):
		return
	var ang := _angulo(id)
	if is_nan(ang):
		return
	var dif := wrapf(ang - _az_alvo, -PI, PI)
	if absf(dif) <= deg_to_rad(VIRA):
		return
	_az_alvo = wrapf(ang - signf(dif) * deg_to_rad(VIRA_ENVIESA), -PI, PI)


## A peça de `id` está atrás do corpo, vista da câmera de agora.
func _atras(id: String) -> bool:
	var ang := _angulo(id)
	return not is_nan(ang) and absf(wrapf(ang - _az, -PI, PI)) > deg_to_rad(ATRAS)


func _process(delta: float) -> void:
	if modo == null or not modo.menu:
		return
	if modo.corpo == null or modo.corpo.destruido:
		modo.fechar_menu()
		return
	var d := delta / maxf(Engine.time_scale, 0.01)
	_t += d
	_az = wrapf(lerp_angle(_az, _az_alvo, 1.0 - exp(-GIRO * d)), -PI, PI)
	var volta := _na_volta(_az)
	if _ida < 1.0:
		_ida = minf(1.0, _ida + d / IDA)
		var k := smoothstep(0.0, 1.0, _ida)
		_cam.global_transform = _de.interpolate_with(volta, k)
		_cam.fov = lerpf(_fov_de, FOV, k)
	else:
		_cam.global_transform = volta
	_cam_peca.global_transform = _cam_peca.global_transform.interpolate_with(_foco_peca(), 1.0 - exp(-9.0 * d))
	_cam_peca.fov = lerpf(_cam_peca.fov, _fov_peca(), 1.0 - exp(-9.0 * d))


# ---------------------------------------------------------------- as linhas

## O id da linha `i` (a 0 é o conserto).
func _id(i: int) -> String:
	if i <= 0:
		return "conserto"
	return String(modo._itens()[i - 1]["id"])


func _item(i: int) -> Dictionary:
	if i <= 0:
		return {"id": "conserto", "parte": "conserto", "nome": "Conserto", "custo": 0}
	return modo._itens()[i - 1]


## "instalada", "a caminho", "fechado", "pode" (dá para pedir) ou "falta" (falta experiência).
func _estado(it: Dictionary) -> String:
	var id := String(it["id"])
	if modo.compradas.has(id):
		return "instalada"
	if modo.pendentes.has(id):
		return "a caminho"
	if modo._fechado(it):
		return "fechado"
	return "pode" if modo.xp >= int(it["custo"]) else "falta"


## Onde a melhoria `id` entra, no mundo.
func _ancora3d(id: String) -> Vector3:
	var an := modo.corpo.andador
	if id == "blindagem":
		var t := an.peca("Torre")
		var dm := an.peca("Doca_Mente")
		if t and dm:
			return (t.global_position + dm.global_position) * 0.5 - Vector3.UP * 0.3
	var nome := String(ANCORA.get(id, ""))
	var no := an.peca(nome) if nome != "" else null
	return no.global_position if no else an.global_position + Vector3.UP * 1.5


## A câmera do card: de fora da peça, do lado da câmera grande, olhando para ela; o conserto e os projetos, a sonda toda.
func _foco_peca() -> Transform3D:
	var an := modo.corpo.andador
	var x := an.global_basis.x
	x.y = 0.0
	x = x.normalized()
	var fr := -an.global_basis.z
	fr.y = 0.0
	fr = fr.normalized()
	var it := _item(modo.sel)
	var id := String(it["id"])
	if not ANCORA.has(id):
		var meio := an.global_position + Vector3.UP * 1.2
		var de := meio + fr * 5.6 + x * 4.2 + Vector3.UP * 1.6
		return Transform3D(Basis.looking_at(meio - de, Vector3.UP), de)
	var pp := _ancora3d(id)
	var centro := an.global_position + Vector3.UP * 1.4
	var fora := pp - centro
	fora.y = 0.0
	# para fora da peça, puxado para o lado de onde a câmera grande olha (nas costas, por trás; não pela frente)
	var lado_cam := _cam.global_position - centro
	lado_cam.y = 0.0
	lado_cam = lado_cam.normalized() if lado_cam.length() > 0.1 else fr
	fora = (fora.normalized() if fora.length() > 0.2 else lado_cam) * 0.7 + lado_cam * 0.5
	var dist := 2.4
	var alto := 0.7
	match id:
		"aranha":
			dist = 3.4  # (as patas da frente tapam de perto)
			alto = 1.9
		"apoio":
			dist = 3.0
			alto = 1.3
		"blindagem":
			dist = 4.4
		"pernas", "corrida":
			dist = 3.6
			pp -= Vector3.UP * 0.6
		"pulso", "drone_forte", "escaner_rapido":
			dist = 2.2
	var de := pp + fora.normalized() * dist + Vector3.UP * alto
	return Transform3D(Basis.looking_at(pp - de, Vector3.UP), de)


## O campo da câmera do card: a aranha, dobrada entre as patas, de longe e mais fechado (de perto as patas a tapam).
func _fov_peca() -> float:
	return FOV_ARANHA if _id(modo.sel) == "aranha" else FOV_PECA


## A prova: a peça escolhida aparece na sonda (só as que têm peça no modelo, `Andador.PECAS`, e não estão instaladas).
## E a câmera gira, se ela está do outro lado (`_virar`).
func _provar() -> void:
	_virar()
	var id := _id(modo.sel)
	var quer := id if Andador.PECAS.has(id) and not modo.compradas.has(id) else ""
	if quer == _prova:
		return
	_desprovar()
	if quer != "" and modo.corpo:
		modo.corpo.andador.mostrar(quer, true)
		_prova = quer


func _desprovar() -> void:
	if _prova != "" and modo.corpo and not modo.compradas.has(_prova):
		modo.corpo.andador.mostrar(_prova, false)
	_prova = ""


## As setas: para o ponto mais perto do lado apertado (os da sonda, a chave do conserto e os projetos embaixo). A seta
## contrária à do último passo volta para de onde ele saiu, quantos passos forem (`_caminho`).
func mover(dir: Vector2) -> void:
	if modo.sel != _sel_andou:
		_caminho.clear()
	if not _caminho.is_empty():
		var ultimo: Dictionary = _caminho[-1]
		if (ultimo["dir"] as Vector2).dot(dir) < -0.9:
			_caminho.pop_back()
			modo.sel = int(ultimo["de"])
			_sel_andou = modo.sel
			_provar()
			Som.ui("ui_clique", -14.0)
			return
	if not _pontos.has(modo.sel):
		return
	var de: Vector2 = _pontos[modo.sel]
	var melhor := -1
	var nota := INF
	for i: int in _pontos:
		if i == modo.sel:
			continue
		var v: Vector2 = _pontos[i] - de
		var dist := v.length()
		if dist < 1.0:
			continue
		var alinha := v.normalized().dot(dir)
		if alinha < 0.3:
			continue
		var n := dist * (1.0 + 2.0 * (1.0 - alinha))
		if n < nota:
			nota = n
			melhor = i
	if melhor >= 0:
		_caminho.append({"de": modo.sel, "dir": dir})
		if _caminho.size() > 40:
			_caminho.pop_front()
		modo.sel = melhor
		_sel_andou = modo.sel
		_provar()
		Som.ui("ui_clique", -14.0)


# ---------------------------------------------------------------- a tela

func desenhar(h: HudJogo) -> void:
	if modo.corpo == null or modo.corpo.destruido:
		return
	var a := smoothstep(0.0, 1.0, _ida)
	h.draw_texture_rect(_vinheta, Rect2(Vector2.ZERO, h.size), false, Color(1, 1, 1, a))
	var cx0 := h.size.x - CARD_W - 40.0
	_pontos.clear()
	_pontos[0] = CHAVE
	_na_sonda(h, a)
	_em_cima(h, cx0)
	_projetos(h, cx0)
	_card(h, cx0, 150.0)


## Os pontos na sonda: instalada, o ✓ pequeno; as outras, o ícone no círculo (laranja dá para pedir, ciano a
## caminho, apagada falta experiência); a escolhida maior, com o anel tracejado e a linha até o card.
func _na_sonda(h: HudJogo, a: float) -> void:
	var itens := modo._itens()
	var juntas := {}  # a âncora -> as linhas que apontam para ela
	for i in itens.size():
		var it: Dictionary = itens[i]
		if String(it["parte"]) == "projetos":
			continue
		var id := String(it["id"])
		var k := String(ANCORA.get(id, ""))
		if k == "":
			k = id
		if not juntas.has(k):
			juntas[k] = []
		juntas[k].append(i + 1)
	var sel_p := Vector2.INF
	for k: String in juntas:
		var lista: Array = juntas[k]
		var p3 := _ancora3d(_id(lista[0]))
		if _cam.is_position_behind(p3):
			continue
		var base := _cam.unproject_position(p3)
		var ap := a * (0.3 if _atras(_id(lista[0])) else 1.0)  # atrás do corpo: apagado
		for n in lista.size():
			var i: int = lista[n]
			var p := base if n == 0 else base + Vector2.from_angle(deg_to_rad(-30.0 + (n - 1) * 60.0)) * LEQUE
			_pontos[i] = p
			if n > 0:
				h.draw_line(base, p, Color(HudJogo.BRANCO, 0.4 * ap), 1.0, true)
			var sel := i == modo.sel
			if sel:
				sel_p = p
			_ponto(h, p, _id(i), _estado(itens[i - 1]), sel, ap)
	if sel_p.is_finite():
		var cy := 150.0 + 150.0
		var cx0 := h.size.x - CARD_W - 40.0
		var linha := PackedVector2Array([sel_p + Vector2(24.0, 0.0), sel_p + Vector2(90.0, 0.0), Vector2(cx0 - 30.0, cy), Vector2(cx0, cy)])
		h.draw_polyline(linha, Color(HudJogo.LAR, a), 1.4, true)


func _ponto(h: HudJogo, p: Vector2, id: String, estado: String, sel: bool, a: float) -> void:
	if estado == "instalada" and not sel:
		h.draw_circle(p, 9.0, Color(0.08, 0.06, 0.05, 0.65 * a))
		h.draw_arc(p, 9.0, 0.0, TAU, 24, Color(HudJogo.BRANCO, 0.55 * a), 1.2, true)
		Icones.desenhar(h, "check", p, 11.0, Color(HudJogo.BRANCO, a), 2.6, false)
		return
	var cor: Color = {"pode": HudJogo.LAR, "a caminho": HudJogo.CIANO, "instalada": HudJogo.BRANCO}.get(estado, Color(HudJogo.BRANCO, 0.6))
	cor.a *= a
	var r := 22.0 if sel else 17.0
	h.draw_circle(p, r, Color(0.08, 0.06, 0.05, 0.78 * a))
	h.draw_arc(p, r, 0.0, TAU, 40, cor, 2.4 if sel else 1.6, true)
	Icones.desenhar(h, id, p, 22.0 if sel else 18.0, cor, 1.6, false)
	if sel:
		_tracejado(h, p, 32.0, Color(HudJogo.LAR, a))


## O anel tracejado da escolhida, girando devagar.
func _tracejado(h: Control, c: Vector2, r: float, cor: Color) -> void:
	var n := 16
	for k in n:
		var a0 := _t * 0.4 + k * TAU / n
		h.draw_arc(c, r, a0, a0 + TAU / n * 0.45, 4, cor, 1.0, true)


## Em cima: a chave do conserto com a vida do corpo (e a caixa, se falta repor) e a experiência no meio do lado da
## sonda.
func _em_cima(h: HudJogo, cx0: float) -> void:
	var c := modo.corpo
	var q := clampf(c.vida / c.vida_max, 0.0, 1.0)
	var sel := modo.sel == 0
	var cor := HudJogo.LAR if sel else HudJogo.BRANCO
	Icones.desenhar(h, "conserto", CHAVE, 28.0, cor, 1.5)
	if sel:
		_tracejado(h, CHAVE, 24.0, HudJogo.LAR)
	var r := Rect2(CHAVE.x + 24.0, CHAVE.y - 1.5, 140.0, 3.0)
	h.draw_rect(r, Color(HudJogo.BRANCO, 0.25))
	h.draw_rect(Rect2(r.position, Vector2(r.size.x * q, 3.0)), HudJogo.BRANCO if q > 0.35 else HudJogo.VER)
	if modo.armas.falta_repor():
		Icones.desenhar(h, "caixa", Vector2(r.end.x + 20.0, CHAVE.y), 18.0, Color(HudJogo.BRANCO, 0.8), 1.6)
	if modo.quer_conserto:
		Icones.desenhar(h, "seta" if modo.manut == ModoSonda.Manut.INDO else "solda", Vector2(r.end.x + 44.0, CHAVE.y), 18.0, HudJogo.CIANO, 1.6)
	var meio := cx0 * 0.5
	var txt := str(modo.xp)
	var tw := h._fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	Icones.desenhar(h, "faisca", Vector2(meio - tw * 0.5 - 18.0, 52.0), 24.0, HudJogo.LAR, 1.8)
	h.escrever(Vector2(meio - tw * 0.5 + 2.0, 63.0), txt, 30, HudJogo.BRANCO)


## Embaixo: os projetos da Terra (P4), a Terra e um ícone por projeto, com o custo, o ✓ ou o cadeado embaixo.
func _projetos(h: HudJogo, cx0: float) -> void:
	var itens := modo._itens()
	var primeiro := ModoSonda.MELHORIAS.size()
	var n := ArquivoTerra.PROJETOS.size()
	var passo := 84.0
	var y := h.size.y - 74.0
	var x := cx0 * 0.5 - (n - 1) * passo * 0.5 + 20.0
	Icones.desenhar(h, "terra", Vector2(x - 74.0, y), 26.0, HudJogo.OURO, 1.4)
	for k in n:
		var i := primeiro + k + 1
		var it: Dictionary = itens[i - 1]
		var e := _estado(it)
		var p := Vector2(x + k * passo, y)
		_pontos[i] = p
		var cor: Color = {"instalada": Color(HudJogo.BRANCO, 0.7), "fechado": Color(HudJogo.BRANCO, 0.22), "a caminho": HudJogo.CIANO,
			"falta": Color(HudJogo.OURO, 0.5)}.get(e, HudJogo.OURO)
		Icones.desenhar(h, String(it["id"]), p, 30.0, cor, 1.4)
		var pm := p + Vector2(0.0, 30.0)
		match e:
			"instalada":
				Icones.desenhar(h, "check", pm - Vector2(0.0, 4.0), 13.0, cor, 2.4)
			"fechado":
				Icones.desenhar(h, "cadeado", pm - Vector2(0.0, 4.0), 13.0, cor, 2.0)
			"a caminho":
				Icones.desenhar(h, "seta", pm - Vector2(0.0, 4.0), 14.0, cor, 2.0)
			_:
				h.escrever(pm + Vector2(0.0, 2.0), str(int(it["custo"])), 16, cor, true)
		if i == modo.sel:
			_tracejado(h, p, 26.0, HudJogo.LAR)


# ---------------------------------------------------------------- o card

## O card da escolhida: a peça de perto (ou, nos projetos, o ícone grande), o tipo, o ícone e o nome, a linha do que
## faz, os números e o custo com o "pedir".
func _card(h: HudJogo, x: float, y: float) -> void:
	var it := _item(modo.sel)
	var id := String(it["id"])
	var e := "conserto" if modo.sel == 0 else _estado(it)
	var ficha := _ficha(id)
	var alto := FOTO_H + 46.0 + ficha.size() * 30.0 + 86.0
	var r := Rect2(x, y, CARD_W, alto)
	h.draw_style_box(_caixa_card, r)
	# a foto: a câmera da peça, com os cantos de cima redondos
	var rf := Rect2(x + 2.0, y + 2.0, CARD_W - 4.0, FOTO_H)
	var pts := _cantos_de_cima(rf, 12.0)
	if ANCORA.has(id) or id == "conserto":
		var uv := PackedVector2Array()
		for p in pts:
			uv.append((p - rf.position) / rf.size)
		h.draw_colored_polygon(pts, Color.WHITE, uv, _vista.get_texture())
	else:
		h.draw_colored_polygon(pts, Color(0.16, 0.12, 0.06, 0.9))
		Icones.desenhar(h, id, rf.get_center() - Vector2(0.0, 18.0), 96.0, Color(HudJogo.OURO, 0.9), 1.1)
	var y0 := rf.position.y + FOTO_H * 0.55
	var y1 := rf.end.y
	h.draw_polygon(PackedVector2Array([Vector2(rf.position.x, y0), Vector2(rf.end.x, y0), Vector2(rf.end.x, y1), Vector2(rf.position.x, y1)]),
		PackedColorArray([Color(ESCURO, 0.0), Color(ESCURO, 0.0), Color(ESCURO, 0.95), Color(ESCURO, 0.95)]))
	# a sombra de cima, para o tipo se ler em cima da foto
	var topo := _cantos_de_cima(Rect2(rf.position, Vector2(rf.size.x, 58.0)), 12.0)
	var cores := PackedColorArray()
	for p in topo:
		cores.append(Color(ESCURO, 0.8 * (1.0 - (p.y - rf.position.y) / 58.0)))
	h.draw_polygon(topo, cores)
	var parte := String(it["parte"])
	var cor_tipo := HudJogo.OURO if parte == "projetos" else HudJogo.LAR
	h.escrever(Vector2(x + 18.0, y + 28.0), String(TIPO.get(parte, "CONSERTO")), 16, cor_tipo)
	Icones.desenhar(h, id, Vector2(x + 35.0, y1 - 26.0), 34.0, cor_tipo, 1.4)
	# o nome, menor se não couber
	var nome := String(it["nome"]).to_upper()
	var tam := 26
	while tam > 18 and h._fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > CARD_W - 64.0 - 16.0:
		tam -= 1
	h.escrever(Vector2(x + 64.0, y1 - 15.0), nome, tam, HudJogo.BRANCO)
	# a linha do que faz e os números
	var yy := y1 + 30.0
	h.escrever(Vector2(x + 18.0, yy), String(CURTO.get(id, "")), 17, HudJogo.BRANCO)
	yy += 16.0
	for f: Array in ficha:
		yy += 30.0
		h.escrever(Vector2(x + 18.0, yy), String(f[0]), 16, HudJogo.APAGADO)
		var rb := Rect2(x + CARD_W - 240.0, yy - 6.0, 100.0, 3.0)
		h.draw_rect(rb, Color(HudJogo.BRANCO, 0.2))
		h.draw_rect(Rect2(rb.position, Vector2(rb.size.x * clampf(float(f[2]), 0.0, 1.0), 3.0)), HudJogo.BRANCO)
		h.escrever(Vector2(x + CARD_W - 18.0, yy), String(f[1]), 16, HudJogo.BRANCO, false, true)
	# o custo e o pedido
	yy += 24.0
	h.draw_line(Vector2(x + 18.0, yy), Vector2(x + CARD_W - 18.0, yy), Color(HudJogo.BRANCO, 0.15), 1.0)
	var yc := yy + 38.0
	if e != "conserto":
		var custo := int(it["custo"])
		var pode := e == "pode"
		Icones.desenhar(h, "faisca", Vector2(x + 30.0, yc - 8.0), 20.0, HudJogo.LAR if pode else Color(HudJogo.BRANCO, 0.6), 1.8)
		h.escrever(Vector2(x + 46.0, yc), str(custo), 26, HudJogo.LAR if pode else HudJogo.APAGADO)
		var tw := h._fonte.get_string_size(str(custo), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		if e == "pode":
			h.escrever(Vector2(x + 54.0 + tw, yc), "· fica %d" % (modo.xp - custo), 16, HudJogo.APAGADO)
		elif e == "falta":
			h.escrever(Vector2(x + 54.0 + tw, yc), "· falta %d" % (custo - modo.xp), 16, HudJogo.VER)
	_pedido(h, Rect2(x + CARD_W - 18.0 - 120.0, yc - 27.0, 120.0, 38.0), e, it)


## O "pedir" na ponta do card, ou o estado da peça no lugar dele.
func _pedido(h: HudJogo, r: Rect2, e: String, it: Dictionary) -> void:
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(19)
	caixa.anti_aliasing = true
	var c := r.get_center()
	var escuro := Color(0.1, 0.06, 0.02)
	if e == "conserto":
		if modo.quer_conserto:
			e = "a caminho"
		elif modo.corpo.ferida() or modo.armas.falta_repor():
			e = "pode"
		else:
			e = "instalada"
	match e:
		"pode":
			caixa.bg_color = HudJogo.LAR
			h.draw_style_box(caixa, r)
			h.escrever(c + Vector2(0.0, 6.0), "pedir", 18, escuro, true)
		"falta":
			caixa.bg_color = Color(HudJogo.BRANCO, 0.1)
			h.draw_style_box(caixa, r)
			h.escrever(c + Vector2(0.0, 6.0), "pedir", 18, Color(HudJogo.APAGADO, 0.8), true)
		"a caminho":
			caixa.bg_color = Color(0, 0, 0, 0)
			caixa.border_color = HudJogo.CIANO
			caixa.set_border_width_all(2)
			h.draw_style_box(caixa, r)
			Icones.desenhar(h, "seta", c, 20.0, HudJogo.CIANO, 2.0, false)
		"instalada":
			caixa.bg_color = Color(0, 0, 0, 0)
			caixa.border_color = Color(HudJogo.BRANCO, 0.5)
			caixa.set_border_width_all(2)
			h.draw_style_box(caixa, r)
			Icones.desenhar(h, "check", c, 20.0, HudJogo.BRANCO, 2.4, false)
		"fechado":
			caixa.bg_color = Color(0, 0, 0, 0)
			caixa.border_color = Color(HudJogo.BRANCO, 0.3)
			caixa.set_border_width_all(2)
			h.draw_style_box(caixa, r)
			# o cadeado e o lugar cujo primeiro estudo abre o projeto
			Icones.desenhar(h, "cadeado", c - Vector2(16.0, 0.0), 18.0, Color(HudJogo.BRANCO, 0.6), 2.0, false)
			Icones.desenhar(h, String(it.get("tipo", "lugar")), c + Vector2(16.0, 0.0), 22.0, HudJogo.OURO, 1.5, false)


## O retângulo `r` com os dois cantos de cima redondos (raio `k`), em pontos para o polígono.
static func _cantos_de_cima(r: Rect2, k: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 9:
		var a := PI + PI * 0.5 * i / 8.0
		p.append(Vector2(r.position.x + k, r.position.y + k) + Vector2.from_angle(a) * k)
	for i in 9:
		var a := PI * 1.5 + PI * 0.5 * i / 8.0
		p.append(Vector2(r.end.x - k, r.position.y + k) + Vector2.from_angle(a) * k)
	p.append(r.end)
	p.append(Vector2(r.position.x, r.end.y))
	return p


## Os números do card: [rótulo, valor, quanto da barra], das constantes do jogo.
func _ficha(id: String) -> Array:
	match id:
		"conserto":
			var c := modo.corpo
			var a := modo.armas
			var r: Array = [["corpo", "%d / %d" % [roundi(c.vida), roundi(c.vida_max)], c.vida / c.vida_max],
				["munição", "%d%%" % roundi(a.falta_municao() * 100.0), a.falta_municao()]]
			if a.tem.has("minas"):
				r.append(["minas", "%d / %d" % [a.minas, SondaArmas.MINAS], float(a.minas) / SondaArmas.MINAS])
			if a.aranha and a.aranha.estado == AranhaGuarda.E.CAIU:
				r.append(["aranha", "caída", 0.0])
			return r
		"metralhadora2":
			var uma := Num.ANDADOR_CADENCIA * Num.SONDA_CADENCIA
			return [["canos", "1 → 2", 1.0], ["balas por segundo", "%d → %d" % [roundi(uma), roundi(uma * 2.0)], 1.0],
				["balas no cofre", "%d → %d" % [SondaArmas.BALAS, SondaArmas.BALAS_DUAS], 1.0]]
		"foguetes":
			return [["por rajada", str(Num.ANDADOR_FOGUETES), 1.0], ["dano", _n(Num.ANDADOR_FOGUETE_DANO), Num.ANDADOR_FOGUETE_DANO / 60.0],
				["recarga", "%s s" % _n(Num.ANDADOR_RECARGA), Num.ANDADOR_RECARGA / 10.0], ["reserva", str(SondaArmas.FOGUETES_RESERVA), SondaArmas.FOGUETES_RESERVA / 40.0]]
		"canhao":
			return [["dano", _n(Num.CERCO_CANHAO_DANO), 1.0], ["área", "%s m" % _n(Num.CERCO_CANHAO_AREA), Num.CERCO_CANHAO_AREA / 8.0],
				["espera", "%s s" % _n(SondaArmas.CANHAO_ESPERA), SondaArmas.CANHAO_ESPERA / 10.0], ["obuses", str(SondaArmas.OBUSES), SondaArmas.OBUSES / 40.0]]
		"morteiro":
			return [["tubos", str(SondaArmas.MORTEIROS), 1.0], ["alcance", "%s a %s m" % [_n(SondaArmas.MORTEIRO_MIN), _n(SondaArmas.MORTEIRO_MAX)], 1.0],
				["recarga", "%s s" % _n(SondaArmas.MORTEIRO_RECARGA), SondaArmas.MORTEIRO_RECARGA / 20.0], ["reserva", str(SondaArmas.MORTEIROS_RESERVA), SondaArmas.MORTEIROS_RESERVA / 24.0]]
		"minas":
			return [["minas", str(SondaArmas.MINAS), SondaArmas.MINAS / 12.0], ["dano", _n(SondaArmas.MINA_DANO), SondaArmas.MINA_DANO / 60.0],
				["área", "%s m" % _n(SondaArmas.MINA_AREA), SondaArmas.MINA_AREA / 10.0]]
		"lanca_chamas":
			return [["alcance", "%s m" % _n(SondaArmas.CHAMA_ALCANCE), SondaArmas.CHAMA_ALCANCE / 20.0], ["abertura", "%s°" % _n(SondaArmas.CHAMA_ABRE * 2.0), SondaArmas.CHAMA_ABRE / 60.0],
				["tanque", "%s s" % _n(SondaArmas.CHAMA_TANQUE), SondaArmas.CHAMA_TANQUE / 10.0], ["reserva", "%s s" % _n(SondaArmas.CHAMA_RESERVA), SondaArmas.CHAMA_RESERVA / 40.0]]
		"aranha":
			return [["vida", _n(AranhaGuarda.VIDA), AranhaGuarda.VIDA / 400.0], ["balas", str(SondaArmas.ARANHA_BALAS), SondaArmas.ARANHA_BALAS / 500.0],
				["vai até", "%s m" % _n(SondaArmas.ARANHA_LONGE), SondaArmas.ARANHA_LONGE / 60.0]]
		"apoio":
			return [["drones", "2", 1.0], ["lutam por", "%s s" % _n(DroneApoio.ENERGIA), DroneApoio.ENERGIA / 60.0],
				["balas", "%d cada" % SondaArmas.APOIO_BALAS, SondaArmas.APOIO_BALAS / 500.0]]
		"blindagem":
			return [["vida do corpo", "+%s" % _n(Num.ANDADOR_VIDA * 0.5), 0.5]]
		"pernas":
			return [["andar", "%s → %s m/s" % [_n(Andador.VEL_FRENTE), _n(Andador.VEL_FRENTE * ModoSonda.PERNAS)], Andador.VEL_FRENTE * ModoSonda.PERNAS / ModoSonda.CORRIDA],
				["giro", "+%d%%" % roundi((ModoSonda.PERNAS - 1.0) * 100.0), ModoSonda.PERNAS - 1.0]]
		"corrida":
			return [["corrida", "%s m/s" % _n(ModoSonda.CORRIDA), 1.0]]
		"pulso":
			return [["raio", "%s m" % _n(SondaArmas.PULSO_RAIO), SondaArmas.PULSO_RAIO / 10.0], ["dano", _n(SondaArmas.PULSO_DANO), SondaArmas.PULSO_DANO / 60.0],
				["espera", "%s s" % _n(SondaArmas.PULSO_ESPERA), SondaArmas.PULSO_ESPERA / 30.0]]
		"drone_forte":
			return [["vida do drone", "+50%", 0.5]]
		"escaner_rapido":
			var t0: float = ModoSonda.TEMPO[0]
			var t4: float = ModoSonda.TEMPO[4]
			return [["estudo de nível 1", "%s → %s s" % [_n(t0), _n(t0 * ModoSonda.ESCANER_RAPIDO)], ModoSonda.ESCANER_RAPIDO],
				["estudo de nível 5", "%s → %s s" % [_n(t4), _n(t4 * ModoSonda.ESCANER_RAPIDO)], ModoSonda.ESCANER_RAPIDO]]
		"casco":
			return [["vida do corpo", "+%d%%" % roundi(ModoSonda.CASCO * 100.0), ModoSonda.CASCO]]
		"pontos_fracos":
			return [["dano das balas", "+%d%%" % roundi((ModoSonda.PONTOS_FRACOS - 1.0) * 100.0), ModoSonda.PONTOS_FRACOS - 1.0]]
		"bateria":
			return [["vida do drone", "+%d%%" % roundi(ModoSonda.BATERIA * 100.0), ModoSonda.BATERIA]]
		"cheiro":
			return [["bandos da noite", "−%d%%" % roundi((1.0 - ModoSonda.CHEIRO) * 100.0), 1.0 - ModoSonda.CHEIRO]]
		"tripe":
			return [["mordidas", "−%d%%" % roundi((1.0 - ModoSonda.TRIPE) * 100.0), 1.0 - ModoSonda.TRIPE]]
		"solda":
			return [["conserto", "%s× mais rápido" % _n(ModoSonda.SOLDA), 1.0]]
	return []


## O número com vírgula e sem o ",0".
static func _n(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(roundi(v))
	return ("%.1f" % v).replace(".", ",")
