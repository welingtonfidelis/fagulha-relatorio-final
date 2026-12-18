class_name DiaNoite
extends Node
## O dia e a noite da sonda (docs/PLANO-SONDA.md, P3; relatório §161). Um dia inteiro leva `CICLO` s: 12 min com o sol
## e 8 min de noite. A partida começa logo depois de o sol nascer, e a primeira noite vem em uns 11 min.
##
## - O sol nasce a leste do rumo do meio-dia do planeta (`Mundo.sol_rotacao`, a luz que o planeta já tinha), sobe até
##   a altura dele e se põe do outro lado. No crepúsculo, a luz e o horizonte ficam alaranjados.
## - À noite, a mesma luz vira o luar: fraco, azulado, vindo da primeira lua do céu (ou do lado oposto ao sol do
##   meio-dia). O céu vai para o da noite da missão (relatório §147): quase preto, com as estrelas e a névoa escura.
##   A luz troca de lugar com o sol abaixo do horizonte, quando ela está apagada: não se vê o pulo.
## - O céu só muda a cada `PASSO` s: cada mudança faz a Godot refazer o reflexo do céu. O sol (a luz e as sombras) anda
##   a cada quadro desde a §354: de meio em meio segundo, as sombras pulavam. O céu não lê a luz (`Mundo.ceu_sol`).
## - As luzes da sonda (o holofote da torre, que segue a mira, os faróis e uma luz fraca em volta do casco) e a do
##   drone escaneador acendem sozinhas com o escuro. Os lugares da noite brilham quando estão abertos.
## - Os eventos do planeta (relatório §356, `Eventos`) mexem aqui por cima da hora: `eclipse` (0 a 1) escurece o sol e
##   o céu como a noite e, de metade para cima, é noite para o jogo (`noite`), sem a notícia, a fala e a conta das
##   noites; `tempestade` (0 a 1) fecha a névoa na cor dela, baixa o sol e tira o céu.
## - `--hora=0.75` começa nessa hora (0 o sol nascendo, `DIA` o sol se pondo); `--dia-rapido` passa o dia 20 vezes
##   mais rápido (para ver).

signal virou(noite: bool)

const CICLO := 1200.0  # s de um dia inteiro
const DIA := 0.6  # a fração do ciclo com o sol acima do horizonte (12 de 20 min)
const COMECA := 0.06
const PASSO := 0.5  # s entre uma mudança do céu e a próxima
const AVISO := 60.0  # s antes de escurecer: o aviso de que a noite vem
const NASCE := 95.0  # graus: o sol nasce e se põe a isto para cada lado do rumo do meio-dia
const LUA_ENERGIA := 0.55
const LUA_COR := Color(0.58, 0.68, 1.0)
const CREPUSCULO := Color(1.0, 0.55, 0.3)
const HORIZONTE_TARDE := Color(0.85, 0.45, 0.25)
## A noite: o céu da missão antiga (relatório §147).
const NOITE_TOPO := Color(0.012, 0.016, 0.035)
const NOITE_HORIZONTE := Color(0.16, 0.13, 0.17)
const NOITE_CHAO_H := Color(0.05, 0.035, 0.04)
const NOITE_CHAO_F := Color(0.015, 0.012, 0.012)
const NOITE_NEVOA := Color(0.06, 0.055, 0.075)
const NOITE_AMBIENTE := 0.35  # a fração do ambiente do dia que fica à noite
const NOITE_NEVOA_MAIS := 1.25  # a névoa fecha um pouco
## As luzes da sonda.
const HOLOFOTE := 9.0  # energia do holofote da torre
const HOLOFOTE_ALCANCE := 60.0
const HOLOFOTE_ABRE := 20.0  # graus
const HOLOFOTE_EM := Vector3(0.62, 1.42, -0.55)  # no espaço do casco: em cima da torre, do lado direito
const FAROL := 3.0
const FAROL_ALCANCE := 28.0
const FAROL_EM := Vector3(0.55, 0.05, -1.72)  # x pelo lado, na frente do casco
const AURA := 0.7
const LUZ_LUGAR := Color(0.45, 1.0, 0.8)  # a bioluminescência dos lugares da noite
## A gruta do cofre (relatório §350: "a caverna escura, com luz da sonda apenas"): o sol e o céu quase somem, a névoa
## vira escuro e os faróis acendem. Entra e sai em `GRUTA_T` s.
const GRUTA_T := 1.2
const GRUTA_AMBIENTE := 0.04  # a fração do ambiente que sobra lá dentro
const GRUTA_NEVOA := 0.03  # a névoa (o escuro) lá dentro: a 25 m, metade some

static var hora_inicio := -1.0  # testes

var modo: ModoSonda
var hora := COMECA  # 0 o sol nascendo; `DIA` o sol se pondo
var velocidade := 1.0
var luz := 1.0  # 1 de dia, 0 de noite, o crepúsculo no meio (para quem acende luzes)
var noites := 0  # quantas noites começaram
var _m: Mundo
var _env: Environment
var _ceu: Material
var _sol: DirectionalLight3D
var _passo_t := 0.0
var _az0 := 0.0  # o rumo do sol do meio-dia (rad)
var _alto := 45.0  # a altura do sol ao meio-dia (graus)
var _lua_dir := Vector3.UP  # de onde vem o luar
var _noite_antes := false
var _avisou := false
var _corpo_luzes: Pilotagem
var _holofote: SpotLight3D
var _farois: Array[SpotLight3D] = []
var _aura: OmniLight3D
var _luz_drone: OmniLight3D
var _luzes_lugar := {}  # id do lugar -> OmniLight3D
var gruta := 0.0  # 1 com a câmera dentro da gruta do cofre (relatório §350): o escuro, só os faróis da sonda
var _aerea := 0.5  # a perspectiva aérea da névoa de fora (`Jogo`)
var _ceu_nevoa := 0.25  # quanto a névoa cobre o céu (`Jogo`)
## Os eventos do planeta (relatório §356): quanto de cada um vale agora, de 0 a 1, e como é a tempestade deste bioma.
var eclipse := 0.0
var tempestade := 0.0
var tempestade_cor := Color(0.5, 0.5, 0.5)
var tempestade_nevoa := 0.025  # a densidade da névoa no meio dela
var tempestade_sol := 0.5  # quanto do sol passa por ela
var _sol_cheio := 0.0  # a força do sol sem o eclipse: o disco no céu (a lua tapa o disco, não o apaga)
## O clarão de um raio (relatório §357, `Raios`), de 0 a 1: a névoa (e o céu, coberto por ela) e o ambiente acendem.
## Muda a cada quadro, sem refazer o céu.
var clarao := 0.0
var _clareou := false
var _nevoa_cor := Color.BLACK
var _ambiente := 1.0


func comecar(m: ModoSonda) -> void:
	modo = m
	var j := m.jogo
	_m = TerrenoTeste.mundo()
	_sol = j.sol
	for c in j.get_children():
		if c is WorldEnvironment:
			_env = (c as WorldEnvironment).environment
	if _env:
		_aerea = _env.fog_aerial_perspective
		_ceu_nevoa = _env.fog_sky_affect
	if _env and _env.sky:
		_ceu = _env.sky.sky_material
		_env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL  # o reflexo do céu se refaz aos poucos, em vários quadros
	# o sol do meio-dia: o que o planeta já tinha
	var s0 := Basis.from_euler(_m.sol_rotacao * PI / 180.0).z.normalized()
	_az0 = atan2(s0.x, s0.z)
	_alto = clampf(rad_to_deg(asin(clampf(s0.y, -1.0, 1.0))), 30.0, 70.0)
	# o luar: da primeira lua alta do céu, ou do lado oposto ao sol do meio-dia
	_lua_dir = Vector3(-s0.x, 0.0, -s0.z).normalized().rotated(Vector3.UP, 0.4)
	_lua_dir = (_lua_dir * cos(deg_to_rad(40.0)) + Vector3.UP * sin(deg_to_rad(40.0))).normalized()
	for l in _m.luas:
		var d: Vector3 = l["dir"]
		if d.normalized().y > sin(deg_to_rad(18.0)):
			_lua_dir = d.normalized()
			break
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--hora="):
			hora_inicio = clampf(float(a.trim_prefix("--hora=")), 0.0, 0.999)
	if "--dia-rapido" in args:
		velocidade = 20.0
	if hora_inicio >= 0.0:
		hora = hora_inicio
	_noite_antes = noite()
	_lugares()
	aplicar()
	print("SONDA: dia e noite: começa na hora %.2f (%s), meio-dia a %d graus, a noite em %d s" % [hora, "noite" if noite() else "dia",
		roundi(_alto), roundi(falta_virar()) if not noite() else 0])


## O save (relatório §166): a hora e as noites de antes. Sem o aviso de "a noite chegou" (a noite já estava).
func retomar(h: float, n: int) -> void:
	hora = fposmod(h, 1.0)
	noites = n
	_noite_antes = noite()
	_avisou = not noite() and falta_virar() <= AVISO
	aplicar()


## A altura do sol de -1 (meia-noite) a 1 (meio-dia); 0 no horizonte.
static func elevacao(h: float) -> float:
	h = fposmod(h, 1.0)
	if h < DIA:
		return sin(PI * h / DIA)
	return -sin(PI * (h - DIA) / (1.0 - DIA))


func noite() -> bool:
	return elevacao(hora) < 0.0 or eclipse >= 0.5


## Os segundos até o sol se pôr (de dia) ou nascer (de noite); no eclipse, até o sol voltar.
func falta_virar() -> float:
	if eclipse >= 0.5 and elevacao(hora) >= 0.0 and modo and modo.eventos:
		return modo.eventos.falta_sol()
	return ((DIA - hora) if hora < DIA else (1.0 - hora)) * CICLO / velocidade


## "dia · a noite em 6 min" ou "noite · amanhece em 3 min" (no eclipse, "eclipse · o sol volta em 50 s").
func texto() -> String:
	if eclipse >= 0.5 and elevacao(hora) >= 0.0 and modo and modo.eventos:
		return modo.eventos.texto()
	var f := falta_virar()
	var quando := "%d min" % ceili(f / 60.0) if f >= 60.0 else "%d s" % ceili(f)
	return ("noite · amanhece em " if noite() else "dia · a noite em ") + quando


func _process(delta: float) -> void:
	if modo == null or modo.jogo == null:
		return
	hora = fposmod(hora + delta * velocidade / CICLO, 1.0)
	_passo_t -= delta
	var g := move_toward(gruta, 1.0 if _na_gruta() else 0.0, delta / GRUTA_T)
	if g != gruta:  # (entrando e saindo, a luz muda a cada quadro)
		gruta = g
		_passo_t = 0.0
	if _passo_t <= 0.0:
		_passo_t = PASSO
		aplicar()
	elif _ceu is ShaderMaterial:  # (o céu de sempre não lê a luz: o sol anda a cada quadro sem refazer o céu)
		_sol_agora()
	if clarao > 0.0 or _clareou:
		_clareou = clarao > 0.0
		_clarear()
	var n := noite()
	if n != _noite_antes:
		_noite_antes = n
		if eclipse > 0.0 and elevacao(hora) >= 0.0:  # (a noite do eclipse: quem avisa é o `Eventos`)
			print("SONDA: o eclipse %s (hora %.2f)" % ["escureceu" if n else "passou", hora])
			return
		_avisou = false
		if n:
			noites += 1
		virou.emit(n)
		var hud := modo.jogo.hud_jogo
		if n:
			hud.noticia("a noite chegou", "os lugares da noite acordam · bandos andam no escuro", "lua", Color(0.6, 0.72, 1.0))
		else:
			hud.noticia("amanheceu", "os lugares do dia se abrem de novo", "sol", Color(1.0, 0.85, 0.55))
		print("SONDA: %s (hora %.2f)" % ["a noite chegou" if n else "amanheceu", hora])
	elif not n and not _avisou and falta_virar() <= AVISO:
		_avisou = true
		modo.jogo.hud_jogo.noticia("a noite vem em 1 min", "no escuro, só os faróis da sonda", "lua", Color(0.6, 0.72, 1.0))


## O céu, o sol ou a lua, a névoa, o ambiente e as luzes, pela hora agora.
func aplicar() -> void:
	var e := elevacao(hora)
	var ec := smoothstep(0.0, 1.0, eclipse)
	var ts := smoothstep(0.0, 1.0, tempestade)
	var dia := smoothstep(-0.12, 0.1, e) * (1.0 - 0.97 * ec)  # 1 de dia, 0 de noite (e no eclipse)
	var tarde := 1.0 - smoothstep(0.0, 0.3, absf(e))  # 1 com o sol no horizonte: o crepúsculo
	var nuvem := tempestade_cor * lerpf(0.12, 1.0, dia)  # a cor da tempestade (escura de noite)
	luz = dia
	Visceral.claro = lerpf(0.3, 1.0, dia)  # a poeira e o respingo não acendem no escuro (P6)
	_sol_agora()
	Mundo.ceu_sol(_ceu, _sol)
	# o céu (no eclipse, o horizonte em volta fica de crepúsculo; na tempestade, tudo some na cor dela)
	var topo := NOITE_TOPO.lerp(_m.ceu_topo, dia).lerp(nuvem * 0.7, ts * 0.85)
	var horizonte := NOITE_HORIZONTE.lerp(_m.ceu_horizonte, dia).lerp(HORIZONTE_TARDE, tarde * 0.55)
	horizonte = horizonte.lerp(HORIZONTE_TARDE * 0.45, ec * 0.6).lerp(nuvem, ts * 0.9)
	var chao_h := NOITE_CHAO_H.lerp(_m.chao_horizonte, dia).lerp(nuvem, ts * 0.9)
	var chao_f := NOITE_CHAO_F.lerp(_m.chao_fundo, dia)
	var estrelas := maxf(maxf(_m.estrelas, 1.0 - smoothstep(-0.1, 0.06, e)), ec * 0.85) * (1.0 - ts)
	if _ceu is ShaderMaterial:
		var sm := _ceu as ShaderMaterial
		sm.set_shader_parameter("topo", topo)
		sm.set_shader_parameter("horizonte", horizonte)
		sm.set_shader_parameter("chao_horizonte", chao_h)
		sm.set_shader_parameter("chao_fundo", chao_f)
		sm.set_shader_parameter("estrelas", estrelas)
		sm.set_shader_parameter("disco", smoothstep(-0.02, 0.05, e) * (1.0 - ts * 0.85))  # o disco do sol (o luar não tem)
		sm.set_shader_parameter("eclipse", ec)
		if _sol and is_instance_valid(_sol) and _sol.is_visible_in_tree():
			sm.set_shader_parameter("sol_energia", _sol_cheio)
	elif _ceu is ProceduralSkyMaterial:
		var pm := _ceu as ProceduralSkyMaterial
		pm.sky_top_color = topo
		pm.sky_horizon_color = horizonte
		pm.ground_horizon_color = chao_h
		pm.ground_bottom_color = chao_f
	if _env:
		_ambiente = _m.ambiente * lerpf(NOITE_AMBIENTE, 1.0, dia) * lerpf(1.0, GRUTA_AMBIENTE, gruta) * lerpf(1.0, 0.8, ts)
		_nevoa_cor = NOITE_NEVOA.lerp(_m.nevoa, dia).lerp(CREPUSCULO * 0.5, tarde * dia * 0.3).lerp(nuvem, ts * 0.9).lerp(Color.BLACK, gruta)
		_clarear()
		var d := _m.nevoa_densidade * lerpf(NOITE_NEVOA_MAIS, 1.0, dia)
		d = lerpf(d, maxf(d, tempestade_nevoa), ts)
		_env.fog_density = lerpf(d, maxf(d, GRUTA_NEVOA), gruta)  # (lá dentro, o escuro engole o que o farol não alcança)
		_env.fog_aerial_perspective = lerpf(_aerea, 0.0, maxf(gruta, ts))
		_env.fog_sky_affect = lerpf(_ceu_nevoa, 1.0, ts * (1.0 - gruta))
	_luzes()
	_lugares_abertos()
	LugaresVisual.acender_noite(_forca())


## A névoa e o ambiente, com o clarão de um raio por cima.
func _clarear() -> void:
	if _env == null:
		return
	var k := clarao * (1.0 - gruta)
	_env.fog_light_color = _nevoa_cor.lerp(Color(0.85, 0.9, 1.0), k * 0.7)
	_env.ambient_light_energy = _ambiente * (1.0 + 2.5 * k)


## O sol ou a lua, pela hora agora: a direção, a força e a cor da luz. A cada quadro; o céu, só no `aplicar`.
func _sol_agora() -> void:
	var e := elevacao(hora)
	var tarde := 1.0 - smoothstep(0.0, 0.3, absf(e))  # 1 com o sol no horizonte: o crepúsculo
	var fonte := _lua_dir
	var energia := LUA_ENERGIA * smoothstep(0.0, 0.12, -e)
	var cor := LUA_COR
	if e >= 0.0:
		var t := clampf(hora / DIA, 0.0, 1.0)  # 0 nascendo, 1 se pondo
		var alt := deg_to_rad(_alto * e)
		var az := _az0 + deg_to_rad(lerpf(-NASCE, NASCE, t))
		fonte = Vector3(cos(alt) * sin(az), sin(alt), cos(alt) * cos(az))
		energia = _m.sol_energia * smoothstep(0.0, 0.12, e)
		cor = _m.sol_cor.lerp(CREPUSCULO, tarde * 0.8)
	# os eventos (relatório §356): o eclipse tapa o sol (a luz fica de crepúsculo); a tempestade o abafa
	var ec := smoothstep(0.0, 1.0, eclipse)
	energia *= lerpf(1.0, tempestade_sol, smoothstep(0.0, 1.0, tempestade)) * lerpf(1.0, 0.03, gruta)  # (sem sombras nos ajustes, o sol acenderia a gruta)
	_sol_cheio = energia
	cor = cor.lerp(CREPUSCULO, ec * 0.5)
	if _sol and is_instance_valid(_sol):
		_sol.global_basis = Basis.looking_at(-fonte, Vector3.UP if absf(fonte.y) < 0.99 else Vector3.FORWARD)
		_sol.light_energy = energia * lerpf(1.0, 0.03, ec)
		_sol.light_color = cor


# ---------------------------------------------------------------- as luzes

## As luzes acendem do crepúsculo para a noite: apagadas com `luz` acima de 0,6, cheias abaixo de 0,1.
func _forca() -> float:
	return smoothstep(0.6, 0.1, luz)


## A câmera está dentro da gruta do cofre (no corredor coberto, num corte ou no salão)?
func _na_gruta() -> bool:
	if _m == null or _m.gruta.is_empty():
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var p := cam.global_position
	return _m.dentro_da_gruta(p.x, p.z)


func _luzes() -> void:
	var c := modo.corpo
	if c != _corpo_luzes:
		_corpo_luzes = c
		if c != null and not c.destruido:
			_montar_luzes(c)
	var f := maxf(_forca(), gruta)  # (na gruta, os faróis acendem de dia também)
	var vivo := c != null and not c.destruido
	if is_instance_valid(_holofote):
		_holofote.light_energy = HOLOFOTE * f
		_holofote.visible = vivo and f > 0.01
	for s in _farois:
		if is_instance_valid(s):
			s.light_energy = FAROL * f
			s.visible = vivo and f > 0.01
	if is_instance_valid(_aura):
		_aura.light_energy = AURA * f
		_aura.visible = vivo and f > 0.01
	# o drone escaneador: uma luz fria nele, para se achar no escuro
	var d := modo.drone
	if d and _luz_drone == null:
		_luz_drone = OmniLight3D.new()
		_luz_drone.name = "LuzDrone"
		_luz_drone.light_color = Color(0.5, 0.9, 1.0)
		_luz_drone.omni_range = 7.0
		_luz_drone.shadow_enabled = false
		d.add_child(_luz_drone)
		_luz_drone.position = Vector3(0, -0.2, 0)
	if _luz_drone:
		_luz_drone.light_energy = 1.4 * f
		_luz_drone.visible = f > 0.01


## O holofote na torre (sobe e desce com a mira), dois faróis no casco e a aura. Sem sombra: é a luz de um corpo só,
## e as sombras de luzes que andam custam caro no Mac.
func _montar_luzes(c: Pilotagem) -> void:
	_farois.clear()
	var an := c.andador
	var suporte := Node3D.new()
	suporte.name = "Holofote"
	an.torre.add_child(suporte)
	an.armas.append(suporte)  # sobe e desce com as outras armas (`Andador.mirar`)
	var no_modelo := an.peca("Holofote")  # a RECON-02 já tem a lâmpada na frente da torre
	if no_modelo:
		suporte.position = no_modelo.position
	else:
		suporte.position = an.torre.transform.affine_inverse() * HOLOFOTE_EM
		var lente := MeshInstance3D.new()
		lente.mesh = Acabamento.cilindro(0.13, 0.13, 0.12, 12)
		lente.rotation.x = PI * 0.5
		lente.material_override = Acabamento.luz(Color(1.0, 0.95, 0.85), 2.5, Color(0.2, 0.2, 0.2))
		suporte.add_child(lente)
		var caixa := MeshInstance3D.new()
		caixa.mesh = Acabamento.caixa(Vector3(0.32, 0.3, 0.36), 0.04)
		caixa.material_override = Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, 0.0, 0.0)
		caixa.position = Vector3(0, 0, 0.22)
		suporte.add_child(caixa)
	_holofote = SpotLight3D.new()
	_holofote.light_color = Color(1.0, 0.95, 0.85)
	_holofote.spot_range = HOLOFOTE_ALCANCE
	_holofote.spot_angle = HOLOFOTE_ABRE
	_holofote.spot_attenuation = 0.6
	_holofote.shadow_enabled = false
	_holofote.position = Vector3(0, 0, -0.08)
	suporte.add_child(_holofote)
	for lado in [-1.0, 1.0]:
		var s := SpotLight3D.new()
		s.light_color = Color(1.0, 0.9, 0.75)
		s.spot_range = FAROL_ALCANCE
		s.spot_angle = 45.0
		s.spot_attenuation = 0.8
		s.shadow_enabled = false
		an.casco.add_child(s)
		s.position = Vector3(FAROL_EM.x * lado, FAROL_EM.y, FAROL_EM.z)
		s.rotation = Vector3(-0.2, 0.0, 0.0)  # um pouco para baixo: o chão na frente
		_farois.append(s)
		var farol := an.peca("Farol_D" if lado > 0.0 else "Farol_E")  # os faróis do peito da RECON-02
		if farol:
			s.position = farol.position
			continue
		var l := MeshInstance3D.new()
		l.mesh = Acabamento.cilindro(0.07, 0.07, 0.06, 10)
		l.rotation.x = PI * 0.5
		l.material_override = Acabamento.luz(Color(1.0, 0.9, 0.75), 2.0, Color(0.2, 0.2, 0.2))
		l.position = s.position
		an.casco.add_child(l)
	_aura = OmniLight3D.new()
	_aura.light_color = Color(0.85, 0.9, 1.0)
	_aura.omni_range = 9.0
	_aura.shadow_enabled = false
	an.casco.add_child(_aura)
	_aura.position = Vector3(0, 2.2, 0)


# ---------------------------------------------------------------- os lugares do dia e da noite

## Uma luz em cada lugar da noite (a bioluminescência); acesa só quando ele está aberto.
func _lugares() -> void:
	for l in modo.jogo.planeta.lugares:
		if String(l.get("quando", "sempre")) != "noite":
			continue
		var o := OmniLight3D.new()
		o.name = "LuzDaNoite"
		o.light_color = LUZ_LUGAR
		o.omni_range = 14.0
		o.light_energy = 0.0
		o.shadow_enabled = false
		var v := l["visual"] as Node3D
		v.add_child(o)
		o.position = Vector3(0, 2.0, 0)
		_luzes_lugar[int(l["id"])] = o


## Quem dorme agora (o farol apagado, fora da bússola dos lugares abertos) e a luz dos da noite.
func _lugares_abertos() -> void:
	var lidos := modo.jogo.partida.pesquisa.lugares
	var f := _forca()
	for l in modo.jogo.planeta.lugares:
		var aberto := modo.aberto(l)
		l["dorme"] = not aberto
		var o: OmniLight3D = _luzes_lugar.get(int(l["id"]))
		if o:
			var acesa := aberto and not lidos.has(int(l["id"]))
			o.light_energy = 3.0 * f if acesa else 0.0
			o.visible = acesa and f > 0.01
