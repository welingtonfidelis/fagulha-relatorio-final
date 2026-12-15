class_name MenuOficina
extends Node3D
## O menu do conserto e das melhorias no caminho C (docs/VISUAL-HUD.md §7): a câmera vai para o lado da sonda e cada
## melhoria vira um ponto na peça onde ela entra (as do drone em leque no encaixe dele). Escolhida uma peça do outro
## lado ou nas costas, a câmera gira em volta da sonda até ela; os pontos atrás do corpo ficam apagados. A escolhida ganha o card na
## direita: a peça de perto (uma segunda câmera, ao vivo), o que ela faz numa linha, os números com barras e o custo.
## A peça escolhida que ainda não está na sonda aparece nela enquanto está escolhida (a prova). Em cima, o conserto (a
## chave e a vida do corpo) e a experiência. Sem botões na tela; as setas andam numa ordem fixa (relatório §198, o
## caminho 1 de tools/rascunhos_menu.py com a fila do 2): à esquerda, a coluna das partes (conserto, armas, corpo,
## drone, projetos da Terra), que cima e baixo trocam; embaixo, a fila da parte como um carrossel, a escolhida no meio e
## maior, que esquerda e direita andam (`mover`). Só os pontos da parte acendem na sonda. O pedido e o fechar seguem
## com a `ModoSonda`. A última parte da coluna é a pintura (relatório §269, o caminho A de tools/rascunhos_pintura.py):
## a fila tem a sonda inteira e as partes dela (`PINTA`), cada uma com a ficha da tinta; o card mostra a parte de perto e
## a grade das tintas (`Pintura.ESQUEMAS`). O pedido abre a grade (`confirmar`): as setas andam nela e a sonda já
## aparece na tinta; o pedido de novo fica com ela, o cancelar volta à de antes (`voltar`). Desde a §307 a tinta não
## vale na hora: o pedido vai aos drones de manutenção (`ModoSonda.pedir_pintura`), que vêm pintar a sonda; a fila e a
## grade mostram as tintas pedidas, e as que ainda esperam os drones com a borda ciano. Desde a §316 nenhum pedido
## (conserto, peça, tinta) fecha a tela: enquanto os drones não acabam, o pedido do card fica apagado e, no lugar do
## custo, o aviso deles (`_aviso_drones`).
##
## Desde a §330 (o caminho B de tools/rascunhos_mapa_atalho.py, "o mapa já abre cheio") a primeira parte da coluna é o
## mapa, a linha `SEL_MAPA`, e a oficina abre nela: a carta do planeta (`TelaMapa.na_oficina`) toma a tela, por baixo da
## coluna, e some quando a escolhida sai dela. Lá o analógico anda com a mira da carta; o direcional e as setas, cima e
## baixo, trocam a parte, e esquerda e direita pulam de ponto em ponto; o pedido marca o ponto na bússola.

## A peça do modelo onde cada melhoria entra (`Andador.peca`). A blindagem aponta o casco (entre a torre e o drone).
const ANCORA := {
	"metralhadora2": "Arma_E", "foguetes": "Foguetes_D", "canhao": "Canhao", "morteiro": "Morteiros", "minas": "Tambor",
	"lanca_chamas": "Bico", "aranha": "Aranha", "apoio": "Apoio_D", "blindagem": "",
	"corrida": "Coxa_FD", "pulso": "Doca_Mente", "drone_forte": "Doca_Mente", "escaner_rapido": "Doca_Mente",
	"pintura_corpo": "Casco", "pintura_torre": "Torre", "pintura_armas": "Arma_D", "pintura_patas": "Canela_MD",
	"pintura_drone": "Doca_Mente",
}
## O que cada uma faz, numa linha e sem botões (o `texto` das listas tem os botões; tools/rascunhos_hud2.py `CURTO`).
const CURTO := {
	"conserto": "os drones da base soldam e repõem, sem custo",
	"metralhadora2": "a segunda metralhadora rotativa", "foguetes": "rajada de 12 foguetes da torre",
	"canhao": "tiro pesado onde está a mira", "morteiro": "seis tubos que caem onde você marca",
	"minas": "seis minas soltas embaixo da sonda", "lanca_chamas": "jato curto que queima quem chega",
	"aranha": "desce, anda até a mira e crava", "apoio": "dois drones que lutam no alto",
	"blindagem": "metade a mais de vida no corpo",
	"corrida": "corre para a frente", "pulso": "anel de choque em volta do drone",
	"drone_forte": "metade a mais de vida no drone", "escaner_rapido": "o estudo leva um quarto a menos",
	"casco": "o casco das sondas que vieram antes", "pontos_fracos": "as balas acham onde dói",
	"bateria": "a bateria de cristal no drone", "cheiro": "os bandos da noite vêm menores",
	"tripe": "as mordidas tiram menos do corpo", "solda": "o conserto e a reposição mais rápidos",
	"vidro": "a lente do vidro de raio no canhão", "carapaca": "placas de carapaça no drone",
	"preso": "o frio segura as ondas do estudo", "cascata": "a água da cascata esfria as metralhadoras",
	"flor": "o visgo da flor nas minas", "ambar": "o que o âmbar guardou dos insetos",
	"ovo": "o que o ovo ensinou dos bandos",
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
const VOLTA := 6.6  # (a sonda do refino tem 70 % da RECON-02, relatório §304: era a 8,4 m e 2,6 m acima)
const VOLTA_ALTO := 2.05
const VOLTA_AZ := 0.667
const VIRA := 80.0  # graus
const VIRA_ENVIESA := 35.0  # graus
const GIRO := 3.5  # 1/s
const ATRAS := 95.0  # graus da vista: o ponto da peça está atrás do corpo, apagado
const ESCURO := Color(0.055, 0.047, 0.039)
## As partes (relatório §198): o id da parte nas listas e o ícone, de cima para baixo na coluna.
const PARTES := [["mapa", "mapa"], ["conserto", "conserto"], ["armas", "metralhadora"], ["corpo", "sonda"],
	["drone", "drone"], ["projetos", "terra"], ["pintura", "pincel"]]
const NOME_PARTE := {"mapa": "MAPA", "conserto": "CONSERTO", "armas": "ARMAS", "corpo": "CORPO", "drone": "DRONE",
	"projetos": "PROJETOS DA TERRA", "pintura": "PINTURA"}
## As linhas da pintura (relatório §269), depois das da lista (`_pinta`): [a parte (`Pintura.PARTES`; "tudo", a sonda
## inteira), o ícone, o nome no card].
const PINTA := [["tudo", "sonda", "SONDA INTEIRA"], ["corpo", "casco", "CORPO"], ["torre", "torre", "TORRE"],
	["armas", "metralhadora", "ARMAS"], ["patas", "pernas", "PATAS"], ["drone", "drone", "DRONE"]]
const GRADE := 4  # tintas por linha no card
const GRADE_PASSO := 88.0  # px entre as linhas da grade
const COLUNA := Vector2(70.0, 250.0)  # o meio do quadro de cima
const COLUNA_PASSO := 64.0
const QUADRO := 52.0
const FILA_Y := 104.0  # px do pé da tela ao meio da fila
const FILA_PASSO := 56.0  # px entre duas da fila (a escolhida ganha mais 14 de cada lado)
const FILA_R := Vector2(27.0, 16.0)  # o raio da escolhida e o das de longe
const FILA_ANDA := 12.0  # a fila corre até a escolhida (1/s)
const APAGADO := 0.18  # os pontos na sonda das outras partes

## A linha do mapa (`modo.sel`; a 0 é o conserto, relatório §330).
const SEL_MAPA := -1

var modo: ModoSonda
var mapa: TelaMapa  # a carta, com o mapa escolhido
var _cam: Camera3D
var _de := Transform3D()
var _fov_de := 70.0
var _ida := 1.0
var _az := VOLTA_AZ  # o ângulo da câmera em volta da sonda (0 de frente, positivo para o +x dela)
var _az_alvo := VOLTA_AZ
var _vista: SubViewport
var _cam_peca: Camera3D
var _prova := ""  # a melhoria mostrada na sonda enquanto está escolhida (ainda não instalada)
var _na_parte := {}  # a parte -> a linha escolhida da última vez nela (cima e baixo voltam para ela)
var _fila_j := 0.0  # onde a fila está, correndo até a escolhida
var _vinheta: GradientTexture2D
var _caixa_card: StyleBoxFlat
var _t := 0.0
var _grade := false  # a grade das tintas aberta (a pintura)
var _tinta := 0  # a escolhida na grade (`Pintura.ESQUEMAS`)
var _antes := {}  # as tintas pedidas ao abrir a grade (as de agora com o pedido por cima; o cancelar volta a elas)
var _previa := {}  # as tintas mostradas na sonda com a grade aberta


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
	_grade = false
	_cam.global_transform = _de
	_cam.fov = _fov_de
	_cam.make_current()
	_vista.world_3d = get_viewport().world_3d
	_vista.size = Vector2i(roundi(CARD_W * Icones.escala), roundi(FOTO_H * Icones.escala))
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_na_parte.clear()
	_fila_j = float(_linhas(_parte_de(modo.sel)).find(modo.sel))
	_provar()
	_cam_peca.global_transform = _foco_peca()
	_cam_peca.fov = _fov_peca()


func fechar() -> void:
	voltar()
	_desprovar()
	_ver_mapa(false)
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
	return [an.global_position + Vector3.UP * 1.4, fr.normalized(), x.normalized()]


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
	_ver_mapa(no_mapa())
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

## O id da linha `i` (a 0 é o conserto, a `SEL_MAPA` o mapa).
func _id(i: int) -> String:
	if i < 0:
		return "mapa"
	if i == 0:
		return "conserto"
	var k := _pinta(i)
	if k >= 0:
		return "pintura_" + String(PINTA[k][0])
	return String(modo._itens()[i - 1]["id"])


func _item(i: int) -> Dictionary:
	if i < 0:
		return {"id": "mapa", "parte": "mapa", "nome": "Mapa", "custo": 0}
	if i == 0:
		return {"id": "conserto", "parte": "conserto", "nome": "Conserto", "custo": 0}
	var k := _pinta(i)
	if k >= 0:
		return {"id": "pintura_" + String(PINTA[k][0]), "parte": "pintura", "nome": String(PINTA[k][2]), "custo": 0}
	return modo._itens()[i - 1]


## A linha `i` da pintura: o índice dela em `PINTA`, ou -1 (as outras linhas).
func _pinta(i: int) -> int:
	var k := i - modo._itens().size() - 1
	return k if k >= 0 and k < PINTA.size() else -1


## A escolhida é da pintura (o pedido e o cancelar da `ModoSonda` passam por aqui: `confirmar`, `voltar`).
func na_pintura() -> bool:
	return _pinta(modo.sel) >= 0


## O mapa é o escolhido (a carta na tela; o pedido marca, `marcar_mapa`).
func no_mapa() -> bool:
	return modo != null and modo.menu and modo.sel == SEL_MAPA


## Abre ou fecha a carta pelo escolhido (a mira volta ao marcado ou à sonda a cada vez).
func _ver_mapa(quer: bool) -> void:
	if quer and mapa == null and modo.exploracao:
		mapa = TelaMapa.na_oficina(self, modo)
		_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED  # (a foto do card não aparece)
	elif not quer and mapa != null:
		mapa.queue_free()
		mapa = null
		_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## O pedido com o mapa escolhido: marca na bússola o ponto da mira (ou tira a marca).
func marcar_mapa() -> void:
	if mapa == null or not mapa.marcar():
		Som.ui("ui_negado", -14.0)


## Esquerda e direita das setas com o mapa escolhido: a mira pula para o ponto vizinho.
func pular_mapa(dir: Vector2) -> void:
	if mapa == null or not mapa.pular(dir):
		Som.ui("ui_negado", -18.0)


## "instalada", "a caminho", "fechado", "pode" (dá para pedir) ou "falta" (falta experiência).
func _estado(it: Dictionary) -> String:
	var id := String(it["id"])
	if String(it["parte"]) == "pintura":
		return "pintura"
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
	var no := (an.casco if nome == "Casco" else an.peca(nome)) if nome != "" else null
	return no.global_position if no else an.global_position + Vector3.UP * 1.4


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
		"corrida", "pintura_patas":
			dist = 3.6
			pp -= Vector3.UP * 0.6
		"pintura_corpo":
			dist = 4.6
			alto = 1.6
		"pintura_torre":
			dist = 3.6
			alto = 1.2
		"pintura_armas":
			dist = 2.8
		"pulso", "drone_forte", "escaner_rapido", "pintura_drone":
			dist = 1.9  # (o drone de 36 cm, relatório §304: eram 2,2 m com o de 52 cm)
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


## As linhas (`modo.sel`) da parte `k`, na ordem das listas (o conserto é a linha 0).
func _linhas(k: int) -> Array[int]:
	var out: Array[int] = []
	var pid: String = PARTES[k][0]
	if pid == "mapa":
		out.append(SEL_MAPA)
		return out
	if pid == "conserto":
		out.append(0)
		return out
	if pid == "pintura":
		for n in PINTA.size():
			out.append(modo._itens().size() + 1 + n)
		return out
	var itens := modo._itens()
	for i in itens.size():
		if String(itens[i]["parte"]) == pid:
			out.append(i + 1)
	return out


## A parte da linha `sel`.
func _parte_de(sel: int) -> int:
	if _pinta(sel) >= 0:
		return PARTES.size() - 1
	var pid := String(_item(sel)["parte"])
	for k in PARTES.size():
		if PARTES[k][0] == pid:
			return k
	return 1  # (o conserto)


## As setas (relatório §198): cima e baixo trocam a parte, voltando à escolhida da última vez nela (ou à primeira);
## esquerda e direita andam pela fila da parte e param nas pontas.
func mover(dir: Vector2) -> void:
	if _grade:
		_mover_tinta(dir)
		return
	var antes := modo.sel
	var parte := _parte_de(modo.sel)
	if absf(dir.y) > absf(dir.x):
		var k := clampi(parte + (1 if dir.y > 0.0 else -1), 0, PARTES.size() - 1)
		if k != parte:
			_na_parte[parte] = modo.sel
			modo.sel = int(_na_parte.get(k, _linhas(k)[0]))
			_fila_j = float(_linhas(k).find(modo.sel))  # (a fila nova já chega no lugar)
	else:
		var ls := _linhas(parte)
		var n := clampi(ls.find(modo.sel) + (1 if dir.x > 0.0 else -1), 0, ls.size() - 1)
		modo.sel = ls[n]
	if modo.sel == antes:
		Som.ui("ui_negado", -18.0)  # (na ponta da fila ou da coluna)
		return
	_provar()
	Som.ui("ui_clique", -14.0)


# ---------------------------------------------------------------- a tela

func desenhar(h: HudJogo) -> void:
	if modo.corpo == null or modo.corpo.destruido:
		return
	if no_mapa():
		_coluna(h, 1.0)  # (a carta, por baixo, é a `TelaMapa`)
		return
	var a := smoothstep(0.0, 1.0, _ida)
	h.draw_texture_rect(_vinheta, Rect2(Vector2.ZERO, h.size), false, Color(1, 1, 1, a))
	var cx0 := h.size.x - CARD_W - 40.0
	if na_pintura():
		_na_sonda_pintura(h, a)
	else:
		_na_sonda(h, a)
	_em_cima(h, cx0)
	_coluna(h, a)
	_fila(h, cx0, a)
	_card(h, cx0, 150.0)


## Os pontos na sonda: instalada, o ✓ pequeno; as outras, o ícone no círculo (laranja dá para pedir, ciano a
## caminho, apagada falta experiência); a escolhida maior, com o anel tracejado e a linha até o card. Os das outras
## partes quase somem (`APAGADO`).
func _na_sonda(h: HudJogo, a: float) -> void:
	var itens := modo._itens()
	var parte: String = PARTES[_parte_de(modo.sel)][0]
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
		var ap0 := a * (0.3 if _atras(_id(lista[0])) else 1.0)  # atrás do corpo: apagado
		for n in lista.size():
			var i: int = lista[n]
			var ap := ap0 * (1.0 if String(itens[i - 1]["parte"]) == parte else APAGADO)
			var p := base if n == 0 else base + Vector2.from_angle(deg_to_rad(-30.0 + (n - 1) * 60.0)) * LEQUE
			if n > 0:
				h.draw_line(base, p, Color(HudJogo.BRANCO, 0.4 * ap), 1.0, true)
			var sel := i == modo.sel
			if sel:
				sel_p = p
			_ponto(h, p, _id(i), _estado(itens[i - 1]), sel, ap)
	_linha_card(h, sel_p, a)


## A linha do ponto da escolhida até o card.
func _linha_card(h: HudJogo, sel_p: Vector2, a: float) -> void:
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
	Icones.desenhar(h, "conserto", CHAVE, 28.0, HudJogo.BRANCO, 1.5)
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


## À esquerda, a coluna das partes (relatório §198): um quadro com o ícone de cada uma, a da escolhida laranja e com o
## nome ao lado; o ponto laranja no canto quando a parte tem o que dá para pedir.
func _coluna(h: HudJogo, a: float) -> void:
	var atual := _parte_de(modo.sel)
	for k in PARTES.size():
		var c := COLUNA + Vector2(0.0, k * COLUNA_PASSO)
		var r := Rect2(c - Vector2.ONE * QUADRO * 0.5, Vector2.ONE * QUADRO)
		var sel := k == atual
		h.draw_rect(r, Color(0.055, 0.047, 0.039, 0.8 * a))
		h.draw_rect(r, Color(HudJogo.LAR, a) if sel else Color(HudJogo.BRANCO, 0.18 * a), false, 1.8 if sel else 1.0, true)
		Icones.desenhar(h, PARTES[k][1], c, 26.0, Color(HudJogo.LAR if sel else HudJogo.BRANCO, (1.0 if sel else 0.55) * a), 1.6)
		if sel and PARTES[k][0] != "mapa":  # (a carta tem o título dela)
			h.escrever(Vector2(r.end.x + 14.0, c.y + 5.0), NOME_PARTE[PARTES[k][0]], 15, Color(HudJogo.LAR, a))
		for i in _linhas(k):
			if i > 0 and _estado(_item(i)) == "pode":
				h.draw_circle(r.end - Vector2(5.0, QUADRO - 5.0), 3.2, Color(HudJogo.LAR, a))
				break
		if PARTES[k][0] == "pintura" and not Pintura.novas.is_empty():  # (uma tinta nova, ainda não vista)
			h.draw_circle(r.end - Vector2(5.0, QUADRO - 5.0), 3.2, Color(HudJogo.LAR, a))


## Embaixo, a fila da parte (relatório §198, a fila do caminho 2): a escolhida no meio, maior e laranja, com o anel
## tracejado; as vizinhas menores e apagando para os lados, cada uma na cor do estado (✓ as instaladas). Embaixo da
## escolhida, o custo (ou o ✓, o "a caminho", o cadeado) e um traço por item, o dela mais comprido.
func _fila(h: HudJogo, cx0: float, a: float) -> void:
	if na_pintura():
		_fila_pintura(h, cx0, a)
		return
	var ls := _linhas(_parte_de(modo.sel))
	var j := ls.find(modo.sel)
	_fila_j = lerpf(_fila_j, float(j), 1.0 - exp(-FILA_ANDA * get_process_delta_time() / maxf(Engine.time_scale, 0.01)))
	var meio := Vector2(cx0 * 0.5, h.size.y - FILA_Y)
	for n in ls.size():
		var d := float(n) - _fila_j
		var ad := absf(d)
		var x := meio.x + signf(d) * (ad * FILA_PASSO + minf(ad, 1.0) * 14.0)
		var r := lerpf(FILA_R.x, FILA_R.y, minf(ad, 3.0) / 3.0)
		var al := a * maxf(0.22, 1.0 - 0.22 * ad)
		var it := _item(ls[n])
		var e := "pode" if ls[n] == 0 else _estado(it)
		var sel := n == j
		var cor: Color = HudJogo.LAR if sel else {"pode": HudJogo.LAR, "a caminho": HudJogo.CIANO, "instalada": HudJogo.BRANCO}.get(e, Color(HudJogo.BRANCO, 0.5))
		cor.a *= al
		var p := Vector2(x, meio.y)
		h.draw_circle(p, r, Color(0.08, 0.06, 0.05, 0.8 * al))
		h.draw_arc(p, r, 0.0, TAU, 40, cor, 2.4 if sel else 1.5, true)
		Icones.desenhar(h, String(it["id"]), p, r * 1.05, cor, 1.6, false)
		if sel:
			_tracejado(h, p, r + 9.0, Color(HudJogo.LAR, a))
		elif e == "instalada":
			Icones.desenhar(h, "check", p + Vector2(0.0, r + 12.0), 11.0, Color(HudJogo.BRANCO, al * 0.8), 2.4)
	# embaixo da escolhida: o estado dela e os traços de onde se está
	var it0 := _item(modo.sel)
	var e0 := "conserto" if modo.sel == 0 else _estado(it0)
	var y := meio.y + FILA_R.x + 30.0
	match e0:
		"instalada":
			Icones.desenhar(h, "check", Vector2(meio.x, y - 5.0), 14.0, Color(HudJogo.BRANCO, a), 2.4)
		"fechado":
			Icones.desenhar(h, "cadeado", Vector2(meio.x, y - 5.0), 14.0, Color(HudJogo.BRANCO, 0.6 * a), 2.0)
		"a caminho":
			h.escrever(Vector2(meio.x, y), "a caminho", 16, Color(HudJogo.CIANO, a), true)
		"pode", "falta":
			var txt := str(int(it0["custo"]))
			var tw := h._fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var cor := HudJogo.LAR if e0 == "pode" else Color(HudJogo.BRANCO, 0.55)
			Icones.desenhar(h, "faisca", Vector2(meio.x - tw * 0.5 - 9.0, y - 5.0), 14.0, Color(cor, cor.a * a), 1.8)
			h.escrever(Vector2(meio.x - tw * 0.5 + 3.0, y), txt, 17, Color(cor, cor.a * a))
	if ls.size() > 1:
		var w := (ls.size() - 1) * 11.0 + 12.0
		var x0 := meio.x - w * 0.5
		for n in ls.size():
			var largo := 18.0 if n == j else 6.0
			var xn := x0 + n * 11.0 + (12.0 if n > j else 0.0)
			h.draw_rect(Rect2(xn, y + 12.0, largo, 3.0), Color(HudJogo.LAR, a) if n == j else Color(HudJogo.BRANCO, 0.3 * a))


# ---------------------------------------------------------------- o card

## O card da escolhida: a peça de perto (ou, nos projetos, o ícone grande), o tipo, o ícone e o nome, a linha do que
## faz, os números e o custo com o "pedir".
func _card(h: HudJogo, x: float, y: float) -> void:
	if na_pintura():
		_card_pintura(h, x, y)
		return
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
	_sombras_foto(h, rf)
	var y1 := rf.end.y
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
	if e == "a caminho" or (e == "conserto" and modo.quer_conserto):
		_aviso_drones(h, Vector2(x + 18.0, yc))  # (a peça já foi paga: o aviso no lugar do custo)
	elif e != "conserto":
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


## As sombras da foto do card: embaixo, para o nome; em cima, para o tipo se ler em cima da foto.
func _sombras_foto(h: HudJogo, rf: Rect2) -> void:
	var y0 := rf.position.y + FOTO_H * 0.55
	var y1 := rf.end.y
	h.draw_polygon(PackedVector2Array([Vector2(rf.position.x, y0), Vector2(rf.end.x, y0), Vector2(rf.end.x, y1), Vector2(rf.position.x, y1)]),
		PackedColorArray([Color(ESCURO, 0.0), Color(ESCURO, 0.0), Color(ESCURO, 0.95), Color(ESCURO, 0.95)]))
	var topo := _cantos_de_cima(Rect2(rf.position, Vector2(rf.size.x, 58.0)), 12.0)
	var cores := PackedColorArray()
	for p in topo:
		cores.append(Color(ESCURO, 0.8 * (1.0 - (p.y - rf.position.y) / 58.0)))
	h.draw_polygon(topo, cores)


## O "pedir" na ponta do card (ou o `texto` no lugar dele), ou o estado da peça no lugar dele.
func _pedido(h: HudJogo, r: Rect2, e: String, it: Dictionary, texto := "pedir") -> void:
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
			h.escrever(c + Vector2(0.0, 6.0), texto, 18, escuro, true)
		"falta":
			caixa.bg_color = Color(HudJogo.BRANCO, 0.1)
			h.draw_style_box(caixa, r)
			h.escrever(c + Vector2(0.0, 6.0), "pedir", 18, Color(HudJogo.APAGADO, 0.8), true)
		"a caminho":  # (pedido: o mesmo apagado do "falta"; o aviso dos drones fica à esquerda, `_aviso_drones`)
			caixa.bg_color = Color(HudJogo.BRANCO, 0.1)
			h.draw_style_box(caixa, r)
			h.escrever(c + Vector2(0.0, 6.0), texto, 18, Color(HudJogo.APAGADO, 0.8), true)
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
			# o cadeado e o que abre: o lugar cujo primeiro estudo abre o projeto; nas melhorias, a ficha da colônia e
			# quantas perguntas (relatório §270); nas tintas, o que a `Pintura.falta` diz
			var tipo := String(it.get("tipo", "terra"))
			var n := str(int(it["ficha"])) if it.has("ficha") else String(it.get("n", ""))
			var dx := 10.0 if n != "" else 0.0
			Icones.desenhar(h, "cadeado", c - Vector2(16.0 + dx, 0.0), 18.0, Color(HudJogo.BRANCO, 0.6), 2.0, false)
			Icones.desenhar(h, tipo, c + Vector2(16.0 - dx, 0.0), 22.0, HudJogo.OURO, 1.5, false)
			if n != "":
				h.escrever(c + Vector2(36.0, 6.0), n, 17, HudJogo.OURO, true)


## O aviso de um pedido que os drones de manutenção ainda não acabaram, na linha do pedido a partir de `p` (o pé do
## texto): o drone e "drones a caminho" em ciano, ou "drones trabalhando" com eles já na sonda. Pulsa devagar.
func _aviso_drones(h: HudJogo, p: Vector2) -> void:
	var txt := "drones trabalhando" if modo.manut == ModoSonda.Manut.CONSERTANDO else "drones a caminho"
	var cor := Color(HudJogo.CIANO, 0.8 + 0.2 * sin(_t * 4.0))
	Icones.desenhar(h, "drone", p + Vector2(13.0, -7.0), 22.0, cor, 1.6, false)
	h.escrever(p + Vector2(34.0, -1.0), txt, 17, cor)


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
		"corrida":
			return [["corrida", "%s m/s" % _n(ModoSonda.CORRIDA), 1.0],
				["dura", "%s s" % _n(Pilotagem.CORRIDA_DURA), Pilotagem.CORRIDA_DURA / 10.0],
				["recarga", "%s s" % _n(Pilotagem.CORRIDA_RECARGA), Pilotagem.CORRIDA_RECARGA / 20.0]]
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
		"vidro":
			return [["espera do canhão", "%s → %s s" % [_n(SondaArmas.CANHAO_ESPERA), _n(SondaArmas.CANHAO_ESPERA * ModoSonda.VIDRO)],
				1.0 - ModoSonda.VIDRO]]
		"carapaca":
			return [["mordidas no drone", "−%d%%" % roundi((1.0 - ModoSonda.CARAPACA) * 100.0), 1.0 - ModoSonda.CARAPACA]]
		"preso":
			return [["entre as ondas", "+%d%%" % roundi((ModoSonda.PRESO - 1.0) * 100.0), ModoSonda.PRESO - 1.0]]
		"cascata":
			return [["até ferver", "%s → %s s" % [_n(Num.METRALHA_CALOR), _n(Num.METRALHA_CALOR * ModoSonda.CASCATA)],
				ModoSonda.CASCATA - 1.0]]
		"flor":
			return [["área das minas", "%s → %s m" % [_n(SondaArmas.MINA_AREA), _n(SondaArmas.MINA_AREA * ModoSonda.FLOR)],
				ModoSonda.FLOR - 1.0]]
		"ambar":
			return [["experiência", "+%d%%" % roundi((ModoSonda.AMBAR - 1.0) * 100.0), ModoSonda.AMBAR - 1.0]]
		"ovo":
			return [["insetos por onda", "−%d%%" % roundi((1.0 - ModoSonda.OVO) * 100.0), 1.0 - ModoSonda.OVO]]
	return []


## O número com vírgula e sem o ",0".
static func _n(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(roundi(v))
	return ("%.1f" % v).replace(".", ",")


# ---------------------------------------------------------------- a pintura (relatório §269)

## As partes da linha de pintura escolhida (a sonda inteira: todas).
func _partes_pinta() -> Array:
	var k := _pinta(modo.sel)
	return Pintura.PARTES if k <= 0 else [String(PINTA[k][0])]


## A tinta pedida da linha `n` de `PINTA` (a que está na sonda, ou a que os drones vão pintar); a sonda inteira com
## partes em tintas diferentes, vazio (mista).
func _tinta_de(n: int) -> String:
	var t := modo.tintas_pedidas()
	if n > 0:
		return String(t.get(String(PINTA[n][0]), "fabrica"))
	var e := String(t.get(Pintura.PARTES[0], "fabrica"))
	for p: String in Pintura.PARTES:
		if String(t.get(p, "fabrica")) != e:
			return ""
	return e


## A linha `n` de `PINTA` espera os drones (a sonda inteira: alguma parte).
func _esperando(n: int) -> bool:
	return modo.pintura_pedida.has(String(PINTA[n][0])) if n > 0 else not modo.pintura_pedida.is_empty()


## O pedido na pintura: abre a grade das tintas na da parte; com a grade aberta, fica com a escolhida (a fechada não).
func confirmar() -> void:
	if not _grade:
		if _esperando(_pinta(modo.sel)):
			Som.ui("ui_negado")  # (os drones já vêm pintar esta parte: o card mostra o aviso)
			return
		_grade = true
		_antes = modo.tintas_pedidas()
		_previa = _antes.duplicate()
		Pintura.visto()
		_tinta = maxi(0, Pintura.indice(String(_antes.get(String(_partes_pinta()[0]), "fabrica"))))
		Pintura.pintar_sonda(modo, _previa)
		Som.ui("ui_clique")
		return
	if not Pintura.aberta(String(Pintura.ESQUEMAS[_tinta][0])):
		Som.ui("ui_negado")  # (o card mostra o cadeado e o marco que a abre)
		return
	_grade = false
	modo.repintar()  # (a sonda volta às tintas de agora: quem pinta são os drones)
	modo.pedir_pintura(_previa)
	Pintura.gravar()  # (as tintas vistas)
	Som.ui("ui_clique")


## O cancelar com a grade aberta: a sonda volta às tintas de antes e a grade fecha. Devolve se usou o cancelar.
func voltar() -> bool:
	if not _grade:
		return false
	_grade = false
	modo.repintar()
	Som.ui("ui_clique", -14.0)
	return true


## As setas na grade: esquerda e direita andam pelas tintas em ordem; cima e baixo trocam de linha.
func _mover_tinta(dir: Vector2) -> void:
	var j := _tinta
	if absf(dir.y) > absf(dir.x):
		j += GRADE * (1 if dir.y > 0.0 else -1)
	else:
		j += 1 if dir.x > 0.0 else -1
	if j < 0 or j >= Pintura.ESQUEMAS.size():
		Som.ui("ui_negado", -18.0)
		return
	_tinta = j
	# a sonda já na tinta escolhida (a fechada: a de antes)
	var e := String(Pintura.ESQUEMAS[j][0])
	var t := _antes.duplicate()
	if Pintura.aberta(e):
		for p: String in _partes_pinta():
			t[p] = e
	_previa = t
	Pintura.pintar_sonda(modo, _previa)
	Som.ui("ui_clique", -14.0)


## Os pontos na sonda, na pintura: um em cada parte, com o ícone dela; o da escolhida (todos, na sonda inteira)
## laranja, e a linha até o card.
func _na_sonda_pintura(h: HudJogo, a: float) -> void:
	var k := _pinta(modo.sel)
	var sel_p := Vector2.INF
	for n in range(1, PINTA.size()):
		var id := "pintura_" + String(PINTA[n][0])
		var p3 := _ancora3d(id)
		if _cam.is_position_behind(p3):
			continue
		var p := _cam.unproject_position(p3)
		var ap := a * (0.3 if _atras(id) else 1.0)
		var sel := n == k or k == 0
		var cor := Color(HudJogo.LAR if sel else HudJogo.BRANCO, (1.0 if sel else 0.6) * ap)
		var r := 22.0 if n == k else 17.0
		h.draw_circle(p, r, Color(0.08, 0.06, 0.05, 0.78 * ap))
		h.draw_arc(p, r, 0.0, TAU, 40, cor, 2.4 if sel else 1.6, true)
		Icones.desenhar(h, String(PINTA[n][1]), p, r, cor, 1.6, false)
		if n == k:
			_tracejado(h, p, 32.0, Color(HudJogo.LAR, a))
		if n == k or (k == 0 and n == 1):
			sel_p = p
	_linha_card(h, sel_p, a)


## Embaixo, na pintura: a sonda inteira e as partes, a escolhida no meio e maior; embaixo das outras, a ficha da tinta
## delas; embaixo da escolhida, a ficha e o nome da tinta.
func _fila_pintura(h: HudJogo, cx0: float, a: float) -> void:
	var j := _pinta(modo.sel)
	_fila_j = lerpf(_fila_j, float(j), 1.0 - exp(-FILA_ANDA * get_process_delta_time() / maxf(Engine.time_scale, 0.01)))
	var meio := Vector2(cx0 * 0.5, h.size.y - FILA_Y)
	for n in PINTA.size():
		var d := float(n) - _fila_j
		var ad := absf(d)
		var x := meio.x + signf(d) * (ad * FILA_PASSO + minf(ad, 1.0) * 14.0)
		var r := lerpf(FILA_R.x, FILA_R.y, minf(ad, 3.0) / 3.0)
		var al := a * maxf(0.22, 1.0 - 0.22 * ad)
		var sel := n == j
		var cor := Color(HudJogo.LAR if sel else HudJogo.BRANCO, (1.0 if sel else 0.7) * al)
		var p := Vector2(x, meio.y)
		h.draw_circle(p, r, Color(0.08, 0.06, 0.05, 0.8 * al))
		h.draw_arc(p, r, 0.0, TAU, 40, cor, 2.4 if sel else 1.5, true)
		Icones.desenhar(h, String(PINTA[n][1]), p, r * 1.05, cor, 1.6, false)
		if sel:
			_tracejado(h, p, r + 9.0, Color(HudJogo.LAR, a))
		else:
			var espera := _esperando(n)
			_ficha_tinta(h, p + Vector2(0.0, r + 13.0), 6.5, _tinta_de(n), Color(HudJogo.CIANO if espera else HudJogo.BRANCO,
					(0.95 if espera else 0.5) * al), 1.8 if espera else 1.0, al)
	# embaixo da escolhida: a ficha e o nome da tinta
	var y := meio.y + FILA_R.x + 30.0
	var e := _tinta_de(j)
	var txt := Pintura.nome(e) if e != "" else "mista"
	var tw := h._fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var espera := _esperando(j)
	_ficha_tinta(h, Vector2(meio.x - tw * 0.5 - 6.0, y - 6.0), 8.0, e, Color(HudJogo.CIANO, a) if espera else Color(HudJogo.BRANCO, 0.6 * a),
			1.8 if espera else 1.0, a)
	h.escrever(Vector2(meio.x - tw * 0.5 + 8.0, y), txt, 17, Color(HudJogo.BRANCO, a))
	if espera:  # (os drones vêm pintar)
		Icones.desenhar(h, "drone", Vector2(meio.x + tw * 0.5 + 22.0, y - 6.0), 16.0, Color(HudJogo.CIANO, a), 1.6, false)
	var w := (PINTA.size() - 1) * 11.0 + 12.0
	var x0 := meio.x - w * 0.5
	for n in PINTA.size():
		var largo := 18.0 if n == j else 6.0
		var xn := x0 + n * 11.0 + (12.0 if n > j else 0.0)
		h.draw_rect(Rect2(xn, y + 12.0, largo, 3.0), Color(HudJogo.LAR, a) if n == j else Color(HudJogo.BRANCO, 0.3 * a))


## O card da pintura: a parte de perto (a câmera da peça; a sonda toda, na sonda inteira), o tipo, o ícone e o nome, e a
## grade das tintas, a da parte com o anel laranja. Com a grade aberta, a escolhida maior e com o anel tracejado, e a
## sonda já nela; a fechada fica apagada, com o cadeado (e, escolhida, o marco que a abre no lugar do pedido).
func _card_pintura(h: HudJogo, x: float, y: float) -> void:
	var k := _pinta(modo.sel)
	var linhas := ceili(float(Pintura.ESQUEMAS.size()) / GRADE)
	var alto := FOTO_H + 24.0 + linhas * GRADE_PASSO + 76.0
	h.draw_style_box(_caixa_card, Rect2(x, y, CARD_W, alto))
	var rf := Rect2(x + 2.0, y + 2.0, CARD_W - 4.0, FOTO_H)
	var pts := _cantos_de_cima(rf, 12.0)
	var uv := PackedVector2Array()
	for p in pts:
		uv.append((p - rf.position) / rf.size)
	h.draw_colored_polygon(pts, Color.WHITE, uv, _vista.get_texture())
	_sombras_foto(h, rf)
	var y1 := rf.end.y
	h.escrever(Vector2(x + 18.0, y + 28.0), "PINTURA", 16, HudJogo.LAR)
	Icones.desenhar(h, String(PINTA[k][1]), Vector2(x + 35.0, y1 - 26.0), 34.0, HudJogo.LAR, 1.4)
	h.escrever(Vector2(x + 64.0, y1 - 15.0), String(PINTA[k][2]), 26, HudJogo.BRANCO)
	# a grade
	var atual := _tinta_de(k)
	var passo := (CARD_W - 28.0) / GRADE
	for n in Pintura.ESQUEMAS.size():
		var e := String(Pintura.ESQUEMAS[n][0])
		var c := Vector2(x + 14.0 + passo * (n % GRADE + 0.5), y1 + 40.0 + (n / GRADE) * GRADE_PASSO)
		var aberta := Pintura.aberta(e)
		var foco := _grade and n == _tinta
		var usada := e == (String(Pintura.ESQUEMAS[_tinta][0]) if _grade else atual)
		var al := 1.0 if aberta else 0.4
		var rr := 25.0 if foco else 20.0
		var borda := Color(HudJogo.LAR, al) if usada else Color(HudJogo.BRANCO, 0.4 * al)
		_ficha_tinta(h, c, rr, e, borda, 2.6 if usada else 1.2, al)
		if foco:
			_tracejado(h, c, rr + 8.0, HudJogo.LAR)
		if not aberta:
			h.draw_circle(c, rr - 1.0, Color(ESCURO, 0.55))
			Icones.desenhar(h, "cadeado", c, 16.0, Color(HudJogo.BRANCO, 0.85), 2.0, false)
		elif Pintura.novas.has(e):  # (nova, ainda não vista na grade)
			h.draw_circle(c + Vector2(rr, -rr) * 0.78, 4.0, HudJogo.LAR)
		h.escrever(c + Vector2(0.0, 52.0), Pintura.nome(e), 14, Color(HudJogo.LAR, al) if usada else Color(HudJogo.APAGADO, al), true)
	# embaixo: o pedido. Sem a grade, "pintar"; com ela, "usar" (ou o cadeado e o marco que abre a escolhida)
	var yy := y1 + 24.0 + linhas * GRADE_PASSO
	h.draw_line(Vector2(x + 18.0, yy), Vector2(x + CARD_W - 18.0, yy), Color(HudJogo.BRANCO, 0.15), 1.0)
	var yc := yy + 38.0
	var r := Rect2(x + CARD_W - 18.0 - 120.0, yc - 27.0, 120.0, 38.0)
	if not _grade:
		if _esperando(k):  # (a tinta desta parte espera os drones: o pedido apagado e o aviso)
			_aviso_drones(h, Vector2(x + 18.0, yc))
			_pedido(h, r, "a caminho", {}, "pintar")
		else:
			_pedido(h, r, "pode", {}, "pintar")
		return
	var ef := String(Pintura.ESQUEMAS[_tinta][0])
	_ficha_tinta(h, Vector2(x + 32.0, yc - 8.0), 12.0, ef, Color(HudJogo.BRANCO, 0.5), 1.0, 1.0)
	h.escrever(Vector2(x + 54.0, yc), Pintura.nome(ef), 22, HudJogo.BRANCO)
	if Pintura.aberta(ef):
		_pedido(h, r, "pode", {}, "pedir")
	else:
		var fa := Pintura.falta(ef)
		_pedido(h, r, "fechado", {"tipo": fa[0], "n": fa[1]})


## A ficha de uma tinta: um disco em três faixas (o casco em cima, o laranja no meio, o grafite embaixo); `e` vazio, a
## sonda mista (o casco de cada parte num gomo).
func _ficha_tinta(h: CanvasItem, c: Vector2, r: float, e: String, borda: Color, larg: float, al: float) -> void:
	if e == "":
		var n := Pintura.PARTES.size()
		for k in n:
			var a0 := -PI * 0.5 + TAU * k / n
			h.draw_arc(c, r * 0.5, a0, a0 + TAU / n, 8, Color(Pintura.cores(Pintura.de(Pintura.PARTES[k]))[0], al), r, true)
	else:
		var cs := Pintura.cores(e)
		var faixas := [[-0.985, 0.1], [0.1, 0.6], [0.6, 0.985]]  # em raios, de cima para baixo
		for k in 3:
			var pts := PackedVector2Array()
			for i in 11:  # o lado direito, descendo
				var yy := lerpf(faixas[k][0], faixas[k][1], i / 10.0)
				pts.append(c + Vector2(sqrt(1.0 - yy * yy), yy) * r)
			for i in 11:  # o esquerdo, subindo
				var yy := lerpf(faixas[k][1], faixas[k][0], i / 10.0)
				pts.append(c + Vector2(-sqrt(1.0 - yy * yy), yy) * r)
			h.draw_colored_polygon(pts, Color(cs[k], al))
	h.draw_arc(c, r, 0.0, TAU, 40, borda, larg, true)
