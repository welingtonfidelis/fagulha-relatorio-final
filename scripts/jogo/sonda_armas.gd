class_name SondaArmas
extends Node3D
## As armas novas da sonda (docs/PLANO-SONDA.md, P2; relatório §155). Ele decidiu que tudo se soma (§154): cada peça
## comprada liga o seu botão, e a tela só mostra o que já está instalado. As peças são cinza (a arte é a P6). As
## metralhadoras, os foguetes e a pancada seguem na `Pilotagem`; aqui ficam:
##   - nos gatilhos e nos ombros, o que se usa andando: o canhão (L2), o morteiro (segurar L1 mostra onde cai, soltar
##     dispara a salva) e o lança-chamas (segurar ○, com tanque);
##   - nas setas, as ordens: o pulso do drone (←), os drones de apoio (↑), a torre de guarda aranha (→) e as minas (↓).
## O que se gasta a base repõe no conserto: a munição, as minas, a aranha e os drones de apoio caídos.
##
## A munição contada (relatório §157; o pedido dele: "a munição precisa ter fim e ser reposta pelos drones quando o
## jogador chamar"). O que atira bala leva muito; o que estoura em área leva pouco, para não facilitar. Os carregadores
## de cada arma (as caixas dos foguetes, os seis tubos, o tanque do lança-chamas) seguem enchendo sozinhos, mas da
## reserva da sonda; vazia a reserva, só a base repõe, e o conserto não sai no meio da luta. O pulso não gasta nada:
## é a energia do drone.

const CANHAO_ESPERA := 2.5  # s entre um tiro e o próximo (o dano e a área são os do cerco)
const MORTEIROS := 6
const MORTEIRO_ESPERA := 0.18  # s entre um tubo e o próximo, na salva
const MORTEIRO_RECARGA := 10.0  # s para os seis encherem de novo, depois da salva
const MORTEIRO_MIN := 15.0  # m: mais perto que isto, cai em 15 m
const MORTEIRO_MAX := 110.0
const MORTEIRO_ESPALHA := 3.5  # m em volta da mira
const CHAMA_ALCANCE := 8.0
const CHAMA_ABRE := 32.0  # graus para cada lado
const CHAMA_DANO := 1.5  # a cada `CHAMA_PASSO` s (o corredor tem 8)
const CHAMA_PASSO := 0.08
const CHAMA_TANQUE := 6.0  # s de jato com o tanque cheio
const CHAMA_ENCHE := 10.0  # s para encher de vazio, sem atirar
const CHAMA_VOLTA := 0.3  # seco, só volta a queimar com o tanque nisto
const CHAMA_GIRA := 1.3  # rad: o bico do queixo vira até isto para cada lado, atrás da mira
const MINAS := 6
const MINA_ARMA := 1.2  # s depois de cair, ela arma
const MINA_RAIO := 2.4  # m: um inseto mais perto que isto, ela estoura
const MINA_AREA := 6.5
const MINA_DANO := 45.0
const MINAS_NO_CHAO := 12  # passando disto, a mais velha desarma
const PULSO_ESPERA := 20.0
const PULSO_RAIO := 7.5
const PULSO_DANO := 10.0
const PULSO_FORCA := 14.0
const ARANHA_LONGE := 45.0  # m da sonda: a mira mais longe que isto, ela vai até aqui
const BALAS := 1500  # a metralhadora: 150 s de fogo com uma, 77 s com as duas
const FOGUETES_RESERVA := 24  # além dos 12 nas caixas: três cargas
const OBUSES := 30  # o canhão
const MORTEIROS_RESERVA := 12  # além dos 6 nos tubos: três salvas
const CHAMA_RESERVA := 24.0  # s de jato além do tanque cheio: cinco tanques
const ARANHA_BALAS := 400  # uns 67 s de fogo
const APOIO_BALAS := 350  # cada drone de apoio: duas saídas de carga cheia
const AVISO_ESPERA := 4.0  # s entre dois avisos de "sem munição" da mesma arma
const ORDENS := ["sonda_pulso", "sonda_apoio", "sonda_aranha", "sonda_mina"]
const PECA_DA_ORDEM := {"sonda_pulso": "pulso", "sonda_apoio": "apoio", "sonda_aranha": "aranha", "sonda_mina": "minas"}
const NOME_DA_PECA := {"pulso": "pulso do drone", "apoio": "drones de apoio", "aranha": "torre de guarda aranha", "minas": "minas"}
# no espaço do casco do andador (o modelo: casco de x ±1,18, y -0,65 a 1,12, z -1,74 a 1,73; a torre embaixo em 0,87)
const CANHAO_EM := Vector3(0, 1.62, -0.3)
const TUBOS_EM := Vector3(0, 0.45, 1.0)  # o meio da ferradura dos morteiros, em volta do drone guardado
const BICO_EM := Vector3(0, -0.55, -1.78)
const TAMBOR_EM := Vector3(0, -0.62, 1.15)
const MINA_SAI := Vector3(0, -0.65, 1.35)
const ARANHA_EM := Vector3(0, -0.05, 2.15)
const APOIO_EM := Vector3(0.95, 0.95, 1.35)  # x pelo lado

var modo: ModoSonda
var corpo: Pilotagem
var tem := {}  # as peças instaladas: id -> true

var canhao_espera := 0.0
var morteiros := MORTEIROS
var morteiro_recarga := 0.0
var mirando_morteiro := false
var alvo_morteiro := Vector3.INF
var tanque := 1.0  # o lança-chamas, 0 a 1
var seco := false
var queimando := false
var minas := MINAS
var obuses := OBUSES
var reserva_morteiros := MORTEIROS_RESERVA
var reserva_chama := CHAMA_RESERVA
var pulso_espera := 0.0
var aranha: AranhaGuarda
var apoios: Array[DroneApoio] = []

# testes (o bot)
var auto := false
var auto_canhao := false
var auto_morteiro := false
var auto_chama := false
var tiros_canhao := 0
var salvas := 0
var morteiros_soltos := 0
var mortos_chama := 0
var minas_soltas := 0
var minas_estouradas := 0
var mortos_mina := 0
var pulsos := 0
var mortos_pulso := 0
var jogados_pulso := 0

var _canhao: Node3D
var _tubos: Array[Node3D] = []
var _bico: Node3D
var _fogo: CPUParticles3D
var _anel: MeshInstance3D
var _poste: MeshInstance3D
var _salva := 0  # os morteiros que ainda saem desta salva
var _salva_t := 0.0
var _salva_alvo := Vector3.INF
var _tubo := 0
var _chama_t := 0.0
var _chama_parada := 0.0
var _chama_som := 0.0
var _minas: Array[Dictionary] = []  # {"no", "luz", "t"}
var _minas_t := 0.0
var _t := 0.0
var _avisos := {}  # arma -> quando avisou que acabou


func comecar(m: ModoSonda) -> void:
	modo = m


## Um corpo novo: as peças do corpo saem (o `ModoSonda` aplica de novo as compradas); o pulso fica, é do drone.
func novo_corpo(c: Pilotagem) -> void:
	corpo = c
	var pulso := tem.has("pulso")
	tem.clear()
	if pulso:
		tem["pulso"] = true
	_canhao = null
	_tubos.clear()
	_bico = null
	if _fogo:
		_fogo.queue_free()
		_fogo = null
	if aranha:
		aranha.queue_free()
		aranha = null
	for d in apoios:
		d.queue_free()
	apoios.clear()
	canhao_espera = 0.0
	morteiros = MORTEIROS
	morteiro_recarga = 0.0
	mirando_morteiro = false
	_salva = 0
	tanque = 1.0
	seco = false
	minas = MINAS
	# o corpo novo sai da base carregado
	obuses = OBUSES
	reserva_morteiros = MORTEIROS_RESERVA
	reserva_chama = CHAMA_RESERVA
	corpo.balas_estoque = BALAS
	corpo.reserva_foguetes = FOGUETES_RESERVA
	corpo.sem_municao.connect(_sem_municao)


## Liga uma peça comprada (e põe as caixas cinza no corpo).
func instalar(id: String) -> void:
	if corpo == null:
		return
	tem[id] = true
	var an := corpo.andador
	match id:
		"canhao":
			_canhao = Node3D.new()
			_canhao.name = "CanhaoSonda"
			an.torre.add_child(_canhao)
			_canhao.position = an.torre.transform.affine_inverse() * CANHAO_EM
			var escuro := Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, 0.0, 0.0)
			_peca(Acabamento.caixa(Vector3(0.36, 0.3, 0.7), 0.05), _cinza(), Vector3(0, 0, 0.1), _canhao)
			var cano := _peca(Acabamento.cilindro(0.09, 0.1, 2.0, 12), escuro, Vector3(0, 0.02, -1.2), _canhao)
			cano.rotation.x = PI * 0.5
			var freio := _peca(Acabamento.cilindro(0.14, 0.14, 0.22, 12), escuro, Vector3(0, 0.02, -2.2), _canhao)
			freio.rotation.x = PI * 0.5
			an.armas.append(_canhao)  # sobe e desce com as outras (`Andador.mirar`)
		"morteiro":
			var raiz := Node3D.new()
			raiz.name = "MorteirosSonda"
			an.casco.add_child(raiz)
			raiz.position = TUBOS_EM
			var escuro := Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, 0.0, 0.0)
			for k in MORTEIROS:
				var ang := deg_to_rad(-100.0 + k * 40.0)  # a ferradura, aberta para a frente (o drone sai por cima)
				var tubo := Node3D.new()
				tubo.position = Vector3(sin(ang) * 0.62, 0.0, cos(ang) * 0.62)
				tubo.rotation = Vector3(-0.25, ang, 0.0)  # para cima e um pouco para fora
				raiz.add_child(tubo)
				_peca(Acabamento.cilindro(0.075, 0.085, 0.42, 10), escuro, Vector3(0, 0.21, 0), tubo)
				_tubos.append(tubo)
		"lanca_chamas":
			_bico = Node3D.new()
			_bico.name = "BicoChamas"
			an.casco.add_child(_bico)
			_bico.position = BICO_EM
			_peca(Acabamento.caixa(Vector3(0.5, 0.22, 0.5), 0.05), _cinza(), Vector3(0, 0, 0.3), _bico)
			var cano := _peca(Acabamento.cilindro(0.06, 0.08, 0.4, 10), Acabamento.chapa(Color(0.2, 0.2, 0.21), 0.6, 0.45, 0.0, 0.0, 0.0), Vector3(0, 0, -0.1), _bico)
			cano.rotation.x = PI * 0.5
			_preparar_fogo()
		"minas":
			minas = MINAS
			var tambor := _peca(Acabamento.cilindro(0.3, 0.3, 0.5, 14), _cinza(), TAMBOR_EM, an.casco)
			tambor.rotation.z = PI * 0.5
		"aranha":
			aranha = AranhaGuarda.new()
			aranha.name = "AranhaGuarda"
			add_child(aranha)
			aranha.global_transform = _doca_aranha()
			aranha.sem_balas.connect(_sem_municao.bind("aranha"))
		"apoio":
			for lado in [-1.0, 1.0]:
				var d := DroneApoio.new()
				d.name = "DroneApoio%s" % ("E" if lado < 0.0 else "D")
				d.lado = lado
				add_child(d)
				apoios.append(d)
				d.sem_balas.connect(_sem_municao.bind("drones de apoio"))
				d.global_position = an.casco.to_global(Vector3(APOIO_EM.x * lado, APOIO_EM.y, APOIO_EM.z))


func _cinza() -> ShaderMaterial:
	return Acabamento.chapa(Color(0.5, 0.51, 0.53), 0.45, 0.5, 0.0, 0.0, 0.0)


func _peca(malha: Mesh, mat: Material, pos: Vector3, pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


## O corpo caiu: a aranha guardada cai com ele (a que está cravada segue guardando o lugar); os drones de apoio no ar
## ficam sem encaixe e caem.
func corpo_caiu() -> void:
	mirando_morteiro = false
	_salva = 0
	_esconder_anel()
	if _fogo:
		_fogo.emitting = false
	if aranha and (aranha.guardada() or aranha.estado == AranhaGuarda.E.SUBINDO or aranha.estado == AranhaGuarda.E.DESCENDO):
		aranha.cair()
	for d in apoios:
		d.cair()


## O que a base tem de repor no conserto: a munição, minas gastas, a aranha ou os drones de apoio caídos.
func falta_repor() -> bool:
	if falta_municao() < 1.0:
		return true
	if tem.has("minas") and minas < MINAS:
		return true
	if aranha and aranha.estado == AranhaGuarda.E.CAIU:
		return true
	for d in apoios:
		if d.estado == DroneApoio.E.CAIU:
			return true
	return false


## Quanto há da munição que mais se gastou, de 0 (acabou) a 1 (cheia), entre as armas instaladas.
func falta_municao() -> float:
	var m := 1.0
	if corpo == null:
		return m
	if corpo.balas_estoque >= 0:
		m = minf(m, float(corpo.balas_estoque) / BALAS)
	if not corpo.sem_foguetes and corpo.reserva_foguetes >= 0:
		m = minf(m, float(corpo.foguetes + corpo.reserva_foguetes) / (Num.ANDADOR_FOGUETES + FOGUETES_RESERVA))
	if tem.has("canhao"):
		m = minf(m, float(obuses) / OBUSES)
	if tem.has("morteiro"):
		m = minf(m, float(morteiros + reserva_morteiros) / (MORTEIROS + MORTEIROS_RESERVA))
	if tem.has("lanca_chamas"):
		m = minf(m, minf(1.0, (tanque * CHAMA_TANQUE + reserva_chama) / (CHAMA_TANQUE + CHAMA_RESERVA - 0.05)))
	if aranha and aranha.estado != AranhaGuarda.E.CAIU:
		m = minf(m, float(aranha.balas) / ARANHA_BALAS)
	for d in apoios:
		if d.estado != DroneApoio.E.CAIU:
			m = minf(m, float(d.balas) / APOIO_BALAS)
	return m


## O que pede a base agora (o convite na tela): algo caído, minas gastas ou uma munição abaixo da metade.
func pede_repor() -> bool:
	if not falta_repor():
		return false
	return falta_municao() < 0.5 or resumo_repor() != "a munição"


## "a munição, 4 minas, a aranha"
func resumo_repor() -> String:
	var partes: Array[String] = []
	if falta_municao() < 1.0:
		partes.append("a munição")
	if tem.has("minas") and minas < MINAS:
		partes.append("%d mina%s" % [MINAS - minas, "" if MINAS - minas == 1 else "s"])
	if aranha and aranha.estado == AranhaGuarda.E.CAIU:
		partes.append("a aranha")
	var caidos := 0
	for d in apoios:
		if d.estado == DroneApoio.E.CAIU:
			caidos += 1
	if caidos > 0:
		partes.append("%d drone%s de apoio" % [caidos, "" if caidos == 1 else "s"])
	return ", ".join(partes)


func repor() -> void:
	obuses = OBUSES
	morteiros = MORTEIROS
	morteiro_recarga = 0.0
	reserva_morteiros = MORTEIROS_RESERVA
	tanque = 1.0
	seco = false
	reserva_chama = CHAMA_RESERVA
	if corpo:
		corpo.balas_estoque = BALAS
		corpo.reserva_foguetes = FOGUETES_RESERVA
		if not corpo.sem_foguetes:
			corpo.foguetes = corpo.foguetes_max()
			corpo.recarga = 0.0
	if aranha:
		aranha.balas = ARANHA_BALAS
	for d in apoios:
		d.balas = APOIO_BALAS
	_avisos.clear()
	if tem.has("minas"):
		minas = MINAS
	if aranha and aranha.estado == AranhaGuarda.E.CAIU:
		aranha.repor()
	for d in apoios:
		if d.estado == DroneApoio.E.CAIU:
			d.repor()


## O save (relatório §166): a munição de todas as armas, as minas no tambor, a aranha e os drones de apoio. As minas
## no chão se perdem (gastas); a aranha cravada volta ao corpo.
func retrato() -> Dictionary:
	var r := {"obuses": obuses, "morteiros": morteiros, "reserva_morteiros": reserva_morteiros, "tanque": tanque,
		"seco": seco, "reserva_chama": reserva_chama, "minas": minas}
	if corpo:
		r.merge({"balas": corpo.balas_estoque, "foguetes": corpo.foguetes, "reserva_foguetes": corpo.reserva_foguetes})
	if aranha:
		r["aranha"] = {"balas": aranha.balas, "caiu": aranha.estado == AranhaGuarda.E.CAIU}
	var ds := []
	for d in apoios:
		ds.append({"balas": d.balas, "caiu": d.estado == DroneApoio.E.CAIU})
	r["apoios"] = ds
	return r


## Depois das peças instaladas (`ModoSonda._aplicar`).
func restaurar(r: Dictionary) -> void:
	obuses = int(r.get("obuses", obuses))
	morteiros = int(r.get("morteiros", morteiros))
	reserva_morteiros = int(r.get("reserva_morteiros", reserva_morteiros))
	tanque = float(r.get("tanque", tanque))
	seco = bool(r.get("seco", false))
	reserva_chama = float(r.get("reserva_chama", reserva_chama))
	minas = int(r.get("minas", minas))
	if corpo:
		corpo.balas_estoque = int(r.get("balas", corpo.balas_estoque))
		corpo.reserva_foguetes = int(r.get("reserva_foguetes", corpo.reserva_foguetes))
		if not corpo.sem_foguetes:
			corpo.foguetes = clampi(int(r.get("foguetes", corpo.foguetes)), 0, corpo.foguetes_max())
	var ra: Dictionary = r.get("aranha", {})
	if aranha and not ra.is_empty():
		aranha.balas = int(ra.get("balas", aranha.balas))
		if bool(ra.get("caiu", false)):
			aranha.ja_caida()
	var ds: Array = r.get("apoios", [])
	for k in mini(ds.size(), apoios.size()):
		apoios[k].balas = int(ds[k].get("balas", apoios[k].balas))
		if bool(ds[k].get("caiu", false)):
			apoios[k].ja_caida()


## As presas do enxame que são daqui: a aranha fora e os drones de apoio no ar.
func presas() -> Array[Node3D]:
	var r: Array[Node3D] = []
	if aranha and aranha.presa_ativa:
		r.append(aranha)
	for d in apoios:
		if d.presa_ativa:
			r.append(d)
	return r


## Uma arma ficou sem munição: o clique seco e o aviso (no máximo a cada `AVISO_ESPERA` s por arma).
func _sem_municao(arma: String) -> void:
	if _t - float(_avisos.get(arma, -100.0)) < AVISO_ESPERA:
		return
	_avisos[arma] = _t
	if corpo and not corpo.destruido:
		Som.toque3d(corpo, "sem_municao", corpo.andador.global_position, -3.0)
	modo.jogo.hud_jogo.noticia("%s sem munição" % arma, "fora da luta, peça a reposição à base no menu do drone")
	print("SONDA: %s sem munição" % arma)


# ---------------------------------------------------------------- o laço

func _physics_process(delta: float) -> void:
	if modo == null or corpo == null or delta <= 0.0:
		return
	_t += delta
	var vivo := not corpo.destruido
	var livre := vivo and not modo.menu
	var sim := _sim()
	canhao_espera = maxf(0.0, canhao_espera - delta)
	pulso_espera = maxf(0.0, pulso_espera - delta)
	if tem.has("canhao") and livre and (auto_canhao if auto else Input.is_action_pressed("mirar")):
		_atirar_canhao()
	_morteiro(delta, livre)
	_chamas(delta, livre and tem.has("lanca_chamas") and (auto_chama if auto else Input.is_action_pressed("soltar")))
	_vigiar_minas(delta, sim)
	if aranha:
		var doca := _doca_aranha() if vivo else aranha.global_transform
		aranha.passo(delta, doca, _atras() if vivo else aranha.global_position, sim)
	var meio := _meio_luta()
	if sim != null and apoios.size() > 0:
		# eles vão ao encontro da onda: a roda vai para o lado do inseto mais perto do meio (até 60 m)
		var vem: Vector3 = sim.mais_perto(meio, 60.0)
		if vem.is_finite():
			meio = meio.lerp(vem, 0.6)
	var acabou := false
	for d in apoios:
		var em := Vector3(APOIO_EM.x * d.lado, APOIO_EM.y, APOIO_EM.z)
		var doca := corpo.andador.casco.to_global(em) if vivo else d.global_position
		if d.passo(delta, doca, corpo.andador.global_rotation.y, meio, sim):
			acabou = true
	if acabou:
		modo.jogo.hud_jogo.noticia("os drones de apoio voltam", "sem energia: carregam no encaixe")


func _sim() -> Object:
	var j := modo.jogo
	if j.enxame == null or j.enxame.sim == null:
		return null
	return j.enxame.sim


## Onde a aranha fica guardada: na traseira do casco, virada para trás.
func _doca_aranha() -> Transform3D:
	var c := corpo.andador.casco
	var b := c.global_basis.orthonormalized() * Basis(Vector3.UP, PI)
	return Transform3D(b, c.to_global(ARANHA_EM))


## O chão logo atrás da sonda, aonde a aranha volta antes de subir.
func _atras() -> Vector3:
	var a := corpo.andador
	var p := a.global_position + a.global_basis.z.normalized() * 3.6
	p.y = TerrenoTeste.altura(p.x, p.z)
	return p


## O meio da luta dos drones de apoio: o drone escaneador fora (estudando ou lendo uma carcaça), senão a sonda.
func _meio_luta() -> Vector3:
	var e := modo.estado
	if (e == ModoSonda.Drone.SAINDO or e == ModoSonda.Drone.ESTUDANDO or e == ModoSonda.Drone.LENDO) and modo.drone:
		return modo.drone.global_position
	return corpo.andador.global_position


# ---------------------------------------------------------------- o canhão (L2)

func _atirar_canhao() -> void:
	if canhao_espera > 0.0 or _canhao == null:
		return
	if obuses <= 0:
		_sem_municao("canhão")
		return
	obuses -= 1
	canhao_espera = CANHAO_ESPERA
	tiros_canhao += 1
	corpo.tiros_canhao += 1
	var de := _canhao.to_global(Vector3(0, 0.02, -2.35))
	var cano := -_canhao.global_basis.z.normalized()
	var mira := corpo.mira
	var dir := (mira - de).normalized() if mira.is_finite() else cano
	if dir.dot(cano) < 0.97:
		dir = cano
	var dist := Num.CERCO_CANHAO_ALCANCE
	if mira.is_finite() and dir != cano:
		dist = minf(dist, de.distance_to(mira) + 2.0)
	var fim := de + dir * dist
	corpo.lancar_obus(de, de.lerp(fim, 0.5), fim, dist / Num.CERCO_CANHAO_VEL, "canhao", 1.0)
	EfeitosTiro.clarao(corpo, de, dir, 1.5, "muzzle_01", Color(1.0, 0.75, 0.4))
	EfeitosTiro.fumaca_boca(corpo, de, dir, 2.4)
	Som.toque3d(corpo, "cerco_canhao", de, 2.0, 22.0, 280.0)
	modo.jogo.camera.tremer(0.3)


# ---------------------------------------------------------------- o morteiro (L1)

## Segurando o L1, o anel no chão mostra onde a salva cai; soltando, os tubos cheios saem um a um em arco alto.
## Vazios, recarregam inteiros em `MORTEIRO_RECARGA` s.
func _morteiro(delta: float, livre: bool) -> void:
	if morteiro_recarga > 0.0:
		morteiro_recarga = maxf(0.0, morteiro_recarga - delta)
		if morteiro_recarga <= 0.0:
			var k := mini(MORTEIROS - morteiros, reserva_morteiros)
			morteiros += k
			reserva_morteiros -= k
	if _salva > 0:
		_salva_t -= delta
		if _salva_t <= 0.0 and not corpo.destruido:
			_salva_t = MORTEIRO_ESPERA
			_salva -= 1
			_soltar_morteiro()
	var quer := livre and tem.has("morteiro") and (auto_morteiro if auto else Input.is_action_pressed("roda"))
	if quer:
		mirando_morteiro = true
		alvo_morteiro = _ponto_morteiro()
		_mostrar_anel(alvo_morteiro)
	elif mirando_morteiro:
		mirando_morteiro = false
		_esconder_anel()
		if not livre:
			return
		if _salva > 0:
			return  # a salva de antes ainda está saindo
		if morteiros <= 0:
			if morteiro_recarga <= 0.0:
				_sem_municao("morteiro")
				return
			Som.ui("ui_negado")
			modo.jogo.hud_jogo.noticia("morteiro", "recarregando · %d s" % ceili(morteiro_recarga))
			return
		_salva = morteiros
		_salva_t = 0.0
		_salva_alvo = alvo_morteiro
		salvas += 1


## A mira no chão, entre o mínimo e o máximo do alcance.
func _ponto_morteiro() -> Vector3:
	var c := corpo.andador.global_position
	var mira := corpo.mira
	var alvo := mira if mira.is_finite() else c - corpo.andador.global_basis.z * 50.0
	var plano := Vector2(alvo.x - c.x, alvo.z - c.z)
	var longe := clampf(plano.length(), MORTEIRO_MIN, MORTEIRO_MAX)
	plano = (plano.normalized() if plano.length() > 0.01 else Vector2(-corpo.andador.global_basis.z.x, -corpo.andador.global_basis.z.z).normalized()) * longe
	var p := Vector3(c.x + plano.x, 0.0, c.z + plano.y)
	p.y = TerrenoTeste.altura(p.x, p.z)
	return p


func _soltar_morteiro() -> void:
	if morteiros <= 0 or _tubos.is_empty():
		_salva = 0
		return
	var tubo := _tubos[_tubo % _tubos.size()]
	_tubo += 1
	morteiros -= 1
	morteiros_soltos += 1
	corpo.morteiros_soltos += 1
	if morteiros <= 0:
		morteiro_recarga = MORTEIRO_RECARGA if reserva_morteiros > 0 else 0.0
		_salva = 0
	var de := tubo.to_global(Vector3(0, 0.44, 0))
	var ang := randf() * TAU
	var fim := _salva_alvo + Vector3(cos(ang), 0, sin(ang)) * sqrt(randf()) * MORTEIRO_ESPALHA
	fim.y = TerrenoTeste.altura(fim.x, fim.z)
	var dist := Vector2(fim.x - de.x, fim.z - de.z).length()
	var topo := clampf(dist * 0.55, 12.0, 45.0)
	var meio := de.lerp(fim, 0.5) + Vector3.UP * topo * 2.0
	corpo.lancar_obus(de, meio, fim, 1.0 + dist / 60.0, "morteiro", 0.85)
	var sai := tubo.global_basis.y.normalized()
	EfeitosTiro.clarao(corpo, de, sai, 0.9, "muzzle_01", Color(1.0, 0.7, 0.35))
	EfeitosTiro.fumaca_boca(corpo, de, sai, 1.6)
	Som.toque3d(corpo, "morteiro_tubo", de, 0.0, 16.0, 200.0)
	modo.jogo.camera.tremer(0.12)


func _mostrar_anel(p: Vector3) -> void:
	if _anel == null:
		_anel = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.86
		t.outer_radius = 1.0
		t.rings = 48
		t.ring_segments = 6
		_anel.mesh = t
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.55, 0.2, 0.85)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
		_anel.material_override = m
		_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_anel.top_level = true
		add_child(_anel)
		# e um poste de luz no meio, para ver de longe onde cai
		_poste = MeshInstance3D.new()
		_poste.mesh = Acabamento.cilindro(0.1, 0.1, 12.0, 6)
		_poste.material_override = m
		_poste.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_poste.top_level = true
		add_child(_poste)
	var r := MORTEIRO_ESPALHA + 2.5
	_anel.visible = true
	_poste.visible = true
	_anel.global_transform = Transform3D(Basis.from_scale(Vector3(r, 0.4, r)), p + Vector3(0, 0.25, 0))
	_poste.global_position = p + Vector3(0, 6.0, 0)


func _esconder_anel() -> void:
	if _anel:
		_anel.visible = false
		_poste.visible = false


# ---------------------------------------------------------------- o lança-chamas (○)

## Segurando o ○, o bico do queixo vira atrás da mira (até `CHAMA_GIRA` para cada lado) e queima num cone curto. O
## tanque esvazia em `CHAMA_TANQUE` s; seco, só volta com `CHAMA_VOLTA`. Solto um instante, ele enche.
func _chamas(delta: float, quer: bool) -> void:
	if _bico:
		var a := corpo.andador
		var rumo := 0.0
		var mira := corpo.mira
		if mira.is_finite():
			var l := a.casco.global_transform.affine_inverse() * mira - BICO_EM
			if Vector2(l.x, l.z).length() > 0.5:
				rumo = clampf(wrapf(atan2(-l.x, -l.z), -PI, PI), -CHAMA_GIRA, CHAMA_GIRA)
		_bico.rotation.y = rotate_toward(_bico.rotation.y, rumo, 3.0 * delta)
	if seco and tanque >= CHAMA_VOLTA:
		seco = false
	if quer and seco and reserva_chama <= 0.0 and tanque < CHAMA_VOLTA:
		_sem_municao("lança-chamas")
	queimando = quer and not seco and _bico != null
	if _fogo:
		_fogo.emitting = queimando
	if not queimando:
		_chama_parada += delta
		if _chama_parada >= 0.6 and tanque < 1.0 and reserva_chama > 0.0:
			# o tanque enche da reserva
			var q := minf(minf(1.0 - tanque, delta / CHAMA_ENCHE), reserva_chama / CHAMA_TANQUE)
			tanque += q
			reserva_chama = maxf(0.0, reserva_chama - q * CHAMA_TANQUE)
		return
	_chama_parada = 0.0
	tanque = maxf(0.0, tanque - delta / CHAMA_TANQUE)
	if tanque <= 0.0:
		seco = true
		Som.toque3d(corpo, "sem_municao", corpo.andador.global_position, -3.0)
	var origem := _bico.to_global(Vector3(0, 0, -0.32))
	var dir := -_bico.global_basis.z.normalized()
	dir = (dir + Vector3(0, -0.22, 0)).normalized()  # para baixo: os insetos andam no chão, perto dos pés
	_fogo.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), origem)
	_chama_t -= delta
	if _chama_t > 0.0:
		return
	_chama_t = CHAMA_PASSO
	var sim := _sim()
	if sim != null:
		var n := int(sim.cone(origem, dir, deg_to_rad(CHAMA_ABRE), CHAMA_ALCANCE, CHAMA_DANO, true))
		mortos_chama += n
		SonsJogo.mortes(corpo, origem + dir * CHAMA_ALCANCE * 0.6, n)
	_chama_som -= CHAMA_PASSO
	if _chama_som <= 0.0:
		_chama_som = 0.32
		Som.toque3d(corpo, "chama", origem, -2.0, 10.0, 90.0)
	get_tree().call_group("bichos", "assustar", origem)


## As partículas do fogo do lança-chamas (as do robô de antes, maiores).
func _preparar_fogo() -> void:
	_fogo = CPUParticles3D.new()
	_fogo.top_level = true
	_fogo.amount = 110
	_fogo.lifetime = 0.5
	_fogo.local_coords = false
	_fogo.direction = Vector3(0, 0, -1)
	_fogo.spread = 14.0
	_fogo.initial_velocity_min = 14.0
	_fogo.initial_velocity_max = 18.0
	_fogo.gravity = Vector3(0, 2.5, 0)
	_fogo.damping_min = 6.0
	_fogo.damping_max = 9.0
	_fogo.angle_min = -180.0
	_fogo.angle_max = 180.0
	_fogo.angular_velocity_min = -90.0
	_fogo.angular_velocity_max = 90.0
	_fogo.scale_amount_min = 0.6
	_fogo.scale_amount_max = 0.9
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.35))
	curva.add_point(Vector2(1, 3.2))
	_fogo.scale_amount_curve = curva
	var cores := Gradient.new()
	cores.set_color(0, Color(1.0, 0.85, 0.45, 0.75))
	cores.add_point(0.3, Color(1.0, 0.48, 0.12, 0.6))
	cores.add_point(0.7, Color(0.7, 0.16, 0.04, 0.32))
	cores.set_color(cores.get_point_count() - 1, Color(0.25, 0.05, 0.02, 0.0))
	_fogo.color_ramp = cores
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	q.material = EfeitosTiro.mat("flame_04", Color(2.6, 2.0, 1.5, 1.0))
	_fogo.mesh = q
	_fogo.emitting = false
	add_child(_fogo)


# ---------------------------------------------------------------- as ordens (setas)

## Uma seta (ou Z, B, T, Q). Sem a peça, o aviso de onde comprar.
func ordem(acao: String) -> void:
	var peca := String(PECA_DA_ORDEM.get(acao, ""))
	if peca == "":
		return
	if not tem.has(peca):
		Som.ui("ui_negado")
		modo.jogo.hud_jogo.noticia("%s: não instalado" % NOME_DA_PECA[peca], "compre em conserto e melhorias")
		return
	if corpo.destruido and peca != "pulso":
		Som.ui("ui_negado")
		return
	match peca:
		"pulso":
			_pulso()
		"apoio":
			_apoio()
		"aranha":
			_aranha()
		"minas":
			_soltar_mina()


## O pulso do drone: um anel de choque em volta dele que fere e joga longe quem está perto.
func _pulso() -> void:
	var d := modo.drone
	if pulso_espera > 0.0 or d == null or not d.visible or modo.estado == ModoSonda.Drone.CAIU:
		Som.ui("ui_negado")
		if pulso_espera > 0.0:
			modo.jogo.hud_jogo.noticia("pulso do drone", "carregando · %d s" % ceili(pulso_espera))
		return
	pulso_espera = PULSO_ESPERA
	pulsos += 1
	var c := d.global_position
	var chao := Vector3(c.x, TerrenoTeste.altura(c.x, c.z), c.z)
	var sim := _sim()
	if sim != null:
		var n := int(sim.area(c, PULSO_RAIO, PULSO_DANO))
		mortos_pulso += n
		SonsJogo.mortes(self, c, n)
		jogados_pulso += int(sim.empurrar(chao, PULSO_RAIO, PULSO_FORCA, 0.0))
	get_tree().call_group("bichos", "assustar", c)
	if c.y - chao.y < 4.0:
		EfeitosTiro.onda_poeira(self, chao, PULSO_RAIO)
	_onda_pulso(c)
	var s := Som.toque3d(d, "golpe_chao", c, 2.0, 18.0, 180.0)
	if s:
		s.pitch_scale = 1.35
	Som.toque3d(d, "religar", c, -4.0, 10.0, 90.0)


func _onda_pulso(c: Vector3) -> void:
	var anel := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 8
	anel.mesh = t
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.9, 1.0, 0.9)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	anel.material_override = m
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anel.top_level = true
	add_child(anel)
	anel.global_transform = Transform3D(Basis.from_scale(Vector3(0.4, 0.4, 0.4)), c)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(anel, "scale", Vector3(PULSO_RAIO, 1.6, PULSO_RAIO), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(anel.queue_free)


## Os drones de apoio: guardados, saem os que têm carga; fora, voltam.
func _apoio() -> void:
	var algum_fora := false
	for d in apoios:
		if d.fora():
			algum_fora = true
	if algum_fora:
		for d in apoios:
			d.voltar()
		modo.jogo.hud_jogo.noticia("drones de apoio", "voltam ao encaixe")
		return
	var sairam := 0
	for d in apoios:
		if d.pode_sair():
			d.sair()
			sairam += 1
	if sairam == 0:
		Som.ui("ui_negado")
		var caidos := 0
		for d in apoios:
			if d.estado == DroneApoio.E.CAIU:
				caidos += 1
		var sem_balas := 0
		for d in apoios:
			if d.estado != DroneApoio.E.CAIU and d.balas <= 0:
				sem_balas += 1
		var por_que := "carregando no encaixe"
		if caidos == apoios.size():
			por_que = "caídos: a base repõe no conserto"
		elif caidos + sem_balas == apoios.size():
			por_que = "sem balas: a base repõe no conserto"
		modo.jogo.hud_jogo.noticia("drones de apoio", por_que)
		return
	Som.toque3d(corpo.andador, "religar", corpo.andador.global_position, -6.0, 8.0, 60.0)


## A aranha: guardada (ou voltando), desce e vai até a mira; fora, volta.
func _aranha() -> void:
	if aranha == null:
		return
	match aranha.estado:
		AranhaGuarda.E.CAIU:
			Som.ui("ui_negado")
			modo.jogo.hud_jogo.noticia("torre de guarda aranha", "caída: a base repõe no conserto")
		AranhaGuarda.E.GUARDADA, AranhaGuarda.E.VOLTANDO:
			aranha.ir(_ponto_aranha())
		AranhaGuarda.E.ANDANDO, AranhaGuarda.E.CRAVANDO, AranhaGuarda.E.CRAVADA:
			aranha.voltar()
		_:
			pass


## A mira no chão, até `ARANHA_LONGE` da sonda.
func _ponto_aranha() -> Vector3:
	var c := corpo.andador.global_position
	var mira := corpo.mira
	var alvo := mira if mira.is_finite() else c - corpo.andador.global_basis.z * 15.0
	var plano := Vector2(alvo.x - c.x, alvo.z - c.z)
	if plano.length() > ARANHA_LONGE:
		plano = plano.normalized() * ARANHA_LONGE
	var p := Vector3(c.x + plano.x, 0.0, c.z + plano.y)
	p.y = TerrenoTeste.altura(p.x, p.z)
	return p


# ---------------------------------------------------------------- as minas (↓)

func _soltar_mina() -> void:
	if minas <= 0:
		Som.ui("ui_negado")
		modo.jogo.hud_jogo.noticia("minas", "acabaram: a base repõe no conserto")
		return
	minas -= 1
	minas_soltas += 1
	var p := corpo.andador.casco.to_global(MINA_SAI)
	p.y = TerrenoTeste.altura(p.x, p.z)
	var no := Node3D.new()
	no.top_level = true
	add_child(no)
	no.global_position = p
	_peca(Acabamento.cilindro(0.3, 0.34, 0.12, 14), Acabamento.chapa(Color(0.22, 0.22, 0.23), 0.6, 0.45, 0.0, 0.0, 0.0), Vector3(0, 0.06, 0), no)
	var luz := _peca(Acabamento.cilindro(0.06, 0.06, 0.05, 8), Acabamento.luz(Color(1.0, 0.2, 0.1), 3.0, Color(1.0, 0.2, 0.1)), Vector3(0, 0.14, 0), no)
	_minas.append({"no": no, "luz": luz, "t": 0.0})
	if _minas.size() > MINAS_NO_CHAO:
		var velha: Dictionary = _minas.pop_front()
		(velha["no"] as Node3D).queue_free()
	Som.toque3d(corpo.andador, "trava", p, -8.0, 8.0, 60.0)


func _vigiar_minas(delta: float, sim: Object) -> void:
	if _minas.is_empty():
		return
	_minas_t -= delta
	var olha := _minas_t <= 0.0
	if olha:
		_minas_t = 0.1
	for m in _minas.duplicate():
		m["t"] = float(m["t"]) + delta
		var t := float(m["t"])
		var armada := t >= MINA_ARMA
		(m["luz"] as Node3D).visible = fmod(t, 1.0 if armada else 0.25) < (0.15 if armada else 0.12)
		if not armada or not olha or sim == null:
			continue
		var p := (m["no"] as Node3D).global_position
		if int(sim.contar(p, MINA_RAIO)) > 0:
			_minas.erase(m)
			(m["no"] as Node3D).queue_free()
			_estourar_mina(p, sim)


func _estourar_mina(p: Vector3, sim: Object) -> void:
	minas_estouradas += 1
	var c := p + Vector3(0, 0.5, 0)
	var n := int(sim.area(c, MINA_AREA, MINA_DANO))
	mortos_mina += n
	get_tree().call_group("maquinas", "levar_tiro", c, MINA_DANO, MINA_AREA)
	SonsJogo.mortes(self, c, n)
	EfeitosTiro.explosao(self, c, MINA_AREA * 0.75)
	Visceral.cratera(self, p, MINA_AREA)
	Som.toque3d(self, Som.variacao("explosao", 2), p, 4.0, 20.0, 240.0)
	get_tree().call_group("bichos", "assustar", p)
	var cam := modo.jogo.camera
	cam.tremer(clampf(0.9 - cam.foco.distance_to(p) * 0.03, 0.0, 0.6))


# ---------------------------------------------------------------- a tela

## As linhas das armas novas no quadro da máquina (`HudJogo._linhas_maquina`), só as instaladas.
func linhas() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var creme := Color(0.95, 0.85, 0.6)
	var fraco := Color(1, 1, 1, 0.35)
	var nota := Color(1, 1, 1, HudTeste.ALFA_MIN)
	var pouca := Color(1, 0.6, 0.5)
	if tem.has("canhao"):
		var pronto := canhao_espera <= 0.0 and obuses > 0
		r.append({"b": "{mirar} canhão", "barra": 1.0 - clampf(canhao_espera / CANHAO_ESPERA, 0.0, 1.0) if obuses > 0 else 0.0,
			"cor": creme if pronto else fraco, "nota": "acabou" if obuses <= 0 else "%d obuses" % obuses,
			"cor_nota": pouca if obuses <= OBUSES / 5 else nota})
	if tem.has("morteiro"):
		var cabe := mini(MORTEIROS, morteiros + reserva_morteiros)
		var cheios := morteiros if morteiro_recarga <= 0.0 else floori(cabe * (1.0 - morteiro_recarga / MORTEIRO_RECARGA))
		var t := "reserva %d" % reserva_morteiros
		if morteiro_recarga > 0.0:
			t = "recarregando"
		elif mirando_morteiro and morteiros > 0:
			t = "solte para atirar"
		elif morteiros + reserva_morteiros == 0:
			t = "acabou"
		r.append({"b": "{roda} morteiro", "marcas": [cheios, MORTEIROS], "cor": Color(1.0, 0.62, 0.25), "nota": t,
			"cor_nota": pouca if reserva_morteiros == 0 else nota})
	if tem.has("lanca_chamas"):
		var t := "reserva %d s" % ceili(reserva_chama)
		if seco:
			t = "sem combustível" if reserva_chama <= 0.0 else "seco: espere"
		r.append({"b": "{soltar} lança-chamas", "barra": tanque, "cor": Color(1.0, 0.5, 0.15) if not seco else fraco,
			"nota": t, "cor_nota": pouca if reserva_chama <= 0.0 else nota})
	return r


## A cruz das ordens, ao lado do quadro da máquina: cada seta com a sua peça e o estado dela (só as instaladas).
func desenhar_cruz(hud: Control) -> void:
	if corpo == null or corpo.destruido or modo.menu:
		return
	var c := Vector2(610.0, hud.size.y - 125.0)
	var branco := Color(1, 1, 1, 0.9)
	var fraco := Color(1, 1, 1, 0.5)
	var laranja := Color(1.0, 0.62, 0.25)
	if tem.has("apoio"):
		var carga := 0.0
		var t := ""
		var caidos := 0
		for d in apoios:
			carga += d.energia / apoios.size()
			if d.estado == DroneApoio.E.CAIU:
				caidos += 1
			elif d.fora():
				t = "lutando"
		if caidos == apoios.size():
			t = "caídos"
		elif apoios.all(func(d: DroneApoio) -> bool: return d.estado == DroneApoio.E.CAIU or d.balas <= 0):
			t = "sem balas"
		hud.call("_botoes", c.x, c.y - 40.0, "{sonda_apoio} apoio %s%d%%" % [t + " " if t != "" else "", roundi(carga * 100.0)], 15, laranja if caidos == apoios.size() else branco)
	if tem.has("minas"):
		hud.call("_botoes", c.x, c.y + 40.0, "{sonda_mina} minas %d" % minas, 15, branco if minas > 0 else fraco)
	if tem.has("pulso"):
		var pronto := pulso_espera <= 0.0
		hud.call("_botoes", c.x - 125.0, c.y, "{sonda_pulso} pulso" + ("" if pronto else " %d s" % ceili(pulso_espera)), 15, branco if pronto else fraco)
	if tem.has("aranha") and aranha:
		var nomes := {AranhaGuarda.E.GUARDADA: "guardada", AranhaGuarda.E.DESCENDO: "descendo", AranhaGuarda.E.ANDANDO: "andando",
			AranhaGuarda.E.CRAVANDO: "cravando", AranhaGuarda.E.CRAVADA: "cravada %d%%" % roundi(aranha.vida / AranhaGuarda.VIDA * 100.0),
			AranhaGuarda.E.VOLTANDO: "voltando", AranhaGuarda.E.SUBINDO: "subindo", AranhaGuarda.E.CAIU: "caída"}
		var sem := aranha.balas <= 0 and aranha.estado != AranhaGuarda.E.CAIU
		hud.call("_botoes", c.x + 125.0, c.y, "{sonda_aranha} aranha " + String(nomes[aranha.estado]) + (" · sem balas" if sem else ""), 15,
			laranja if aranha.estado == AranhaGuarda.E.CAIU or sem else branco)
