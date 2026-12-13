extends EspecieFauna
## O louva-galho (floresta, relatório §310): a vara de madeira de pé em quatro pernas finas, com as duas garras
## dobradas e a cabeça de triângulo. Fica perto das árvores-tubo e dos fungos, parado, balançando devagar como um
## galho ao vento. Só anda quando a câmera não olha para ele (`Fauna.visto`) ou quando a sonda está longe: quem joga
## vira a câmera e os galhos mudaram de lugar. Se a câmera volta no meio do passo, ele para onde está.
##
## O susto da sonda: fica imóvel no disfarce (escondido, que conta como fugido) e só sai correndo quando a câmera
## vira, quando a sonda chega a `COLADA` m ou depois de uns segundos (cada um no seu tempo). O susto da onda: corre
## logo, um atrás do outro, para longe de onde ela nasceu. Chegando, vira galho de novo até o sossego.
##
## O modelo: `Corpo` (a vara inteira, o pivô no quadril: deita para a frente ao andar), `Cabeca` e `Garra_E`/`Garra_D`
## (filhas do corpo), `Perna_FE`, `Perna_FD`, `Perna_TE`, `Perna_TD` (o pivô no quadril). O `b.pos.y` é o chão.

const Tronco := preload("res://scripts/mundo/fauna/tronco_floresta.gd")
const VE := 45.0  # graus: o cone em que a câmera o vê
const LONGE := 45.0  # m da sonda: mais longe, anda mesmo com a câmera olhando
const PRESSA := 4.0  # com a sonda perto e a câmera virada, a espera para andar passa tantas vezes mais depressa
const COLADA := 5.0  # m: a sonda tão perto desfaz o disfarce
const PLANTA_PERTO := 13.0  # m: a casa e os destinos ficam perto de uma árvore ou de um fungo
const POSE_PERTO := 75.0  # m da câmera: mais longe, não balança
const OLHO := Vector3(0.0, 1.3, 0.0)


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 5)
	espalha = 5.5
	espanta = 15.0
	anima = 110.0
	desenho = 150.0
	sombra = ["Corpo"]
	passo = Vector2(2.3, 6.5)
	fuga = Vector2(14.0, 22.0)
	sossego = 6.0
	rampa_max = 20.0


## Chão seco e livre, perto de uma árvore-tubo ou de um fungo.
func casa_boa(q: Vector3) -> bool:
	return fauna.chao_bom(q.x, q.z, rampa_max) and Tronco.planta_perto(Tronco.mata(fauna), q, PLANTA_PERTO) \
		and fauna.livre(q)


func vestir(b: Bicho) -> void:
	b.dados["de"] = Vector3.ZERO  # de onde veio o susto
	b.dados["onda"] = false
	b.dados["fugiu"] = false
	b.dados["cabeca"] = 0.0
	b.dados["parado"] = false
	b.t = fauna.rng.randf_range(2.0, 12.0)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var d_sonda := Fauna._xz(b.pos - s).length()
	match b.estado:
		CALMO:
			b.vel = move_toward(b.vel, 0.0, 9.0 * dt)
			# com a sonda perto, o tempo de sair do lugar corre depressa enquanto a câmera não olha, e para se ela olha
			var solto := d_sonda > LONGE or not fauna.visto(b.pos + OLHO, VE)
			if solto:
				b.t -= dt * (1.0 if d_sonda > LONGE else PRESSA)
			if b.t <= 0.0:
				b.t = fauna.rng.randf_range(1.0, 2.5)
				b.alvo = fauna.perto_da_casa(bd, b.pos, self)
				if Fauna._xz(b.alvo - b.pos).length() > 1.0:
					b.estado = ANDA
		ANDA:
			if d_sonda < LONGE and fauna.visto(b.pos + OLHO, VE):
				b.estado = CALMO  # (a câmera voltou: para onde está)
				b.t = fauna.rng.randf_range(2.0, 5.0)
			else:
				ir(b, passo.x, dt, 5.0)
				if Fauna._xz(b.alvo - b.pos).length() < 0.3:
					b.estado = CALMO
					b.t = fauna.rng.randf_range(6.0, 16.0)
		ESCONDIDO:
			b.vel = move_toward(b.vel, 0.0, 12.0 * dt)
			b.t -= dt
			var corre := false
			if b.dados["fugiu"]:
				if d_sonda < COLADA + 2.0:
					corre = true
				elif bd.sossego > sossego and d_sonda > espanta + 5.0:
					b.estado = CALMO
					b.t = fauna.rng.randf_range(3.0, 9.0)
					b.dados["fugiu"] = false
			elif b.dados["onda"]:
				corre = b.t <= 0.0
			else:
				corre = b.t <= 0.0 or d_sonda < COLADA or not fauna.visto(b.pos + OLHO, VE)
			if corre:
				var de: Vector3 = b.dados["de"] if b.dados["onda"] else s
				b.alvo = fauna.destino(b.pos, fauna.fugir_de(b.pos, de), fauna.rng.randf_range(fuga.x, fuga.y), self)
				b.estado = FOGE
				b.dados["fugiu"] = true
				b.dados["onda"] = false
				if fauna.rng.randf() < 0.5:
					fauna.som("fauna_louva_galho_passo", Vector3(b.pos.x, b.pos.y + 1.0, b.pos.z), -8.0, 60.0)
		FOGE:
			var falta := Fauna._xz(b.alvo - b.pos).length()
			ir(b, passo.y * clampf(falta / 5.0, 0.4, 1.0), dt, 10.0)
			if falta < 0.4:
				b.estado = ESCONDIDO
				b.t = 0.0
	_pose(b, bd, dt, s, d_sonda)


## As poses: de galho (a vara de pé, as garras coladas, o balanço do vento) e andando (a vara deitada para a frente,
## as garras à frente, as pernas em pares cruzados). A cabeça acompanha a sonda quando ela está perto.
func _pose(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3, d_sonda: float) -> void:
	if b == bd.bichos[0]:
		bd.dados["perto"] = (fauna.camera_pos() - b.pos).length_squared() < POSE_PERTO * POSE_PERTO
	if not bd.dados.get("perto", true):
		return
	var w := clampf(b.vel / 2.0, 0.0, 1.0)  # 0 de galho, 1 andando
	var corpo: Node3D = b.partes.get("Corpo")
	if corpo == null:
		return
	var vento := 1.0 - 0.7 * w
	corpo.rotation = Vector3(-0.5 * w + 0.03 * vento * sin(b.fase * 0.83) + 0.05 * w * sin(b.fase * 11.0), 0.0,
		0.055 * vento * sin(b.fase * 0.61 + 1.7))
	# o susto abre as garras num tranco; andando, vão à frente; de galho, coladas na vara
	var tranco := 0.0
	if b.estado == ESCONDIDO and not b.dados["fugiu"]:
		tranco = maxf(0.0, 1.0 - bd.sossego * 2.5)
	var garra := -0.45 + 0.55 * w + 1.0 * tranco  # (negativo: para baixo, junto da vara)
	var garra_e: Node3D = b.partes["Garra_E"]
	var garra_d: Node3D = b.partes["Garra_D"]
	garra_e.rotation = Vector3(garra, 0.0, 0.0)
	garra_d.rotation = Vector3(garra + 0.05 * sin(b.fase * 0.5), 0.0, 0.0)
	# a cabeça vira para a sonda (só ela se mexe)
	var cab: Node3D = b.partes["Cabeca"]
	var quer := 0.0
	if d_sonda < 32.0 and w < 0.3:
		var para := s - b.pos
		quer = clampf(angle_difference(b.rumo, atan2(-para.x, -para.z)), -1.25, 1.25)
	var vira: float = lerpf(b.dados["cabeca"], quer, minf(1.0, 2.5 * dt))
	b.dados["cabeca"] = vira
	cab.rotation = Vector3(0.25 * w, vira, 0.0)
	# as pernas: os pares cruzados
	if w > 0.01:
		b.dados["parado"] = false
		var f := b.fase * 10.0
		for nome: String in ["Perna_FE", "Perna_TD", "Perna_FD", "Perna_TE"]:
			var p: Node3D = b.partes[nome]
			p.rotation = Vector3(0.0, 0.3 * w * sin(f), 0.09 * w * maxf(0.0, cos(f)) * (1.0 if nome.ends_with("E") else -1.0))
			if nome == "Perna_TD":
				f += PI
	elif not b.dados["parado"]:
		b.dados["parado"] = true
		for nome: String in ["Perna_FE", "Perna_TD", "Perna_FD", "Perna_TE"]:
			(b.partes[nome] as Node3D).rotation = Vector3.ZERO


## Parado, fica onde está; andando, de pé no chão (a vara quase reta, mesmo na encosta).
func pousar(b: Bicho) -> void:
	if b.vel <= 0.0 and b.dados.get("no_chao", false):
		return
	b.dados["no_chao"] = true
	b.pos.y = fauna.chao(b.pos.x, b.pos.z)
	b.no.global_transform = Transform3D(fauna.assentar(Basis(Vector3.UP, b.rumo), b.pos, 0.5), b.pos)


## O susto: da sonda, o disfarce (imóvel, cada um com o seu tempo); da onda, a corrida, um atrás do outro.
func espantar(bd: Fauna.Bando, de: Vector3) -> void:
	var onda := Fauna._xz(de - fauna.sonda()).length() > 2.0
	var k := 0
	for b: Bicho in bd.bichos:
		if b.estado == FOGE or (b.estado == ESCONDIDO and not onda):
			continue
		b.estado = ESCONDIDO
		b.dados["de"] = de
		b.dados["onda"] = onda
		b.dados["fugiu"] = false
		b.t = 0.15 + 0.3 * k if onda else fauna.rng.randf_range(2.2, 6.0)
		k += 1
