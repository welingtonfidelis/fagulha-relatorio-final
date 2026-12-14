extends EspecieFauna
## A haste-bifurcada (floresta, relatório §318, a lista nova dele): o "Y" de ponta-cabeça de casca fóssil, um poliedro
## comprido em pé sobre três pontas finas, sem cabeça, sem garras e sem junta nenhuma. Fica perto das árvores-tubo e
## dos fungos, parada, com a haste balançando devagar como uma planta ao vento. Só sai do lugar quando a câmera não
## olha para ela (`Fauna.visto`) ou quando a sonda está longe: quem joga vira a câmera e as hastes mudaram de lugar.
##
## Ela anda por giro: crava uma das três pontas, tomba um pouco para cima dela e roda o corpo inteiro em volta dessa
## ponta; pousa, crava outra e roda de novo. Cada giro é escolhido entre as três pontas e os dois lados: o que deixa
## o meio dela mais perto do destino. Se a câmera volta no meio de um giro, ela o termina depressa e para.
##
## O susto da sonda: fica dura no disfarce (escondida, que conta como fugida; a haste para de balançar) e só sai
## girando quando a câmera vira, quando a sonda chega a `COLADA` m ou depois de uns segundos (cada uma no seu
## tempo). O susto da onda: sai logo, uma atrás da outra, para longe de onde ela nasceu, em giros largos e rápidos,
## como um pião. Chegando, vira planta de novo até o sossego.
##
## O modelo: `Corpo` (o nó do meio e as três pernas retas; as pontas ficam em `PES`, no chão) e `Haste` (filha, o
## pivô no nó: balança). O pivô do modelo é o chão embaixo do meio. O `b.pos.y` é o chão.

const Tronco := preload("res://scripts/mundo/fauna/tronco_floresta.gd")
const VE := 45.0  # graus: o cone em que a câmera a vê
const LONGE := 45.0  # m da sonda: mais longe, anda mesmo com a câmera olhando
const PRESSA := 4.0  # com a sonda perto e a câmera virada, a espera para andar passa tantas vezes mais depressa
const COLADA := 5.0  # m: a sonda tão perto desfaz o disfarce
const PLANTA_PERTO := 13.0  # m: a casa e os destinos ficam perto de uma árvore ou de um fungo
const POSE_PERTO := 75.0  # m da câmera: mais longe, não balança
const OLHO := Vector3(0.0, 1.8, 0.0)  # (o meio dela, para saber se a câmera a vê)
const PE_R := 0.744  # m do meio: as três pontas (as do modelo, em -90°, 30° e 150°)
const PES: Array[Vector3] = [Vector3(0.0, 0.0, -PE_R), Vector3(0.6443, 0.0, 0.372), Vector3(-0.6443, 0.0, 0.372)]
const GIRO := 1.75  # rad: o giro de um passo calmo
const GIRO_FUGA := 2.45  # rad: o giro da fuga
const T_GIRO := 0.62  # s de um giro calmo inteiro
const T_FUGA := 0.25  # s de um giro da fuga
const TOMBA := 0.13  # rad: o quanto tomba para cima da ponta cravada (as outras duas saem do chão)
const CHEGOU := 0.2  # m do destino


func _init(nome: String, b: String) -> void:
	super(nome, b)
	bandos = 4
	por_bando = Vector2i(3, 5)
	espalha = 5.5
	espanta = 15.0
	anima = 110.0
	desenho = 150.0
	sombra = ["Corpo", "Haste"]
	fuga = Vector2(13.0, 20.0)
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
	b.dados["pe"] = -1  # a ponta cravada no giro de agora (-1: as três no chão)
	b.dados["u"] = 0.0
	b.t = fauna.rng.randf_range(2.0, 12.0)


func mover(b: Bicho, bd: Fauna.Bando, dt: float, s: Vector3) -> void:
	b.fase += dt
	var d_sonda := Fauna._xz(b.pos - s).length()
	if int(b.dados["pe"]) >= 0 and b.estado != ANDA and b.estado != FOGE:
		_girar(b, dt, GIRO, T_GIRO * 0.45, false)  # (o susto veio no meio de um giro: termina-o e pousa as três pontas)
	match b.estado:
		CALMO:
			# com a sonda perto, o tempo de sair do lugar corre depressa enquanto a câmera não olha, e para se ela olha
			var solta := d_sonda > LONGE or not fauna.visto(b.pos + OLHO, VE)
			if solta:
				b.t -= dt * (1.0 if d_sonda > LONGE else PRESSA)
			if b.t <= 0.0:
				b.t = fauna.rng.randf_range(1.0, 2.5)
				b.alvo = fauna.perto_da_casa(bd, b.pos, self)
				if Fauna._xz(b.alvo - b.pos).length() > 1.0:
					b.estado = ANDA
		ANDA:
			var vista := d_sonda < LONGE and fauna.visto(b.pos + OLHO, VE)
			# (a câmera voltou: termina o giro depressa e para onde está)
			if _girar(b, dt, GIRO, T_GIRO * (0.45 if vista else 1.0), not vista):
				b.estado = CALMO
				b.t = fauna.rng.randf_range(2.0, 5.0) if vista else fauna.rng.randf_range(6.0, 16.0)
		ESCONDIDO:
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
				if fauna.rng.randf() < 0.6:
					fauna.som("fauna_haste_bifurcada_giro", Vector3(b.pos.x, b.pos.y + 1.0, b.pos.z), -8.0, 60.0)
		FOGE:
			if _girar(b, dt, GIRO_FUGA, T_FUGA, true):
				b.estado = ESCONDIDO
				b.t = 0.0
	_balancar(b, bd)


## Um quadro do andar por giro, até `b.alvo`. Devolve true quando ela parou (chegou, ou `novo` é false e o giro de
## agora acabou).
func _girar(b: Bicho, dt: float, giro: float, dura: float, novo: bool) -> bool:
	if int(b.dados["pe"]) < 0:
		var falta := Fauna._xz(b.alvo - b.pos).length()
		if not novo or falta < CHEGOU:
			return true
		# o giro novo: a ponta e o lado que deixam o meio mais perto do destino (perto dele, giros menores)
		var yaw := Basis(Vector3.UP, b.rumo)
		var quanto := minf(giro, 2.0 * asin(clampf(falta / (2.0 * PE_R), 0.0, 1.0)))
		var meio := Fauna._xz(b.pos)
		var melhor := INF
		for k in 3:
			var eixo := meio + yaw * PES[k]
			for lado: float in [-1.0, 1.0]:
				var c := eixo + (meio - eixo).rotated(Vector3.UP, lado * quanto)
				var d := Fauna._xz(b.alvo - c).length_squared()
				if d < melhor:
					melhor = d
					b.dados["pe"] = k
					b.dados["ang"] = lado * quanto
					b.dados["eixo"] = eixo
		b.dados["u"] = 0.0
		b.dados["c0"] = meio
		b.dados["r0"] = b.rumo
		b.dados["dura"] = maxf(0.4, quanto / giro)
	var u := minf(1.0, float(b.dados["u"]) + dt / (dura * float(b.dados["dura"])))
	b.dados["u"] = u
	var ang: float = float(b.dados["ang"]) * smoothstep(0.0, 1.0, u)
	var eixo_: Vector3 = b.dados["eixo"]
	var c_: Vector3 = eixo_ + ((b.dados["c0"] as Vector3) - eixo_).rotated(Vector3.UP, ang)
	b.pos.x = c_.x
	b.pos.z = c_.z
	b.rumo = float(b.dados["r0"]) + ang
	b.vel = 1.0  # (mexeu: o `pousar` a põe no mundo)
	if u >= 1.0:
		b.dados["pe"] = -1
	return false


## A haste balança como uma planta ao vento; dura no disfarce, com um tremor no instante do susto; no giro, fica
## para trás.
func _balancar(b: Bicho, bd: Fauna.Bando) -> void:
	if b == bd.bichos[0]:
		bd.dados["perto"] = (fauna.camera_pos() - b.pos).length_squared() < POSE_PERTO * POSE_PERTO
	if not bd.dados.get("perto", true):
		return
	var haste: Node3D = b.partes.get("Haste")
	if haste == null:
		return
	var vento := 1.0
	var tremor := 0.0
	if b.estado == ESCONDIDO and not b.dados["fugiu"]:
		vento = 0.0
		tremor = maxf(0.0, 1.0 - bd.sossego * 2.5)
	var giro := 0.0
	if int(b.dados["pe"]) >= 0:
		giro = sin(PI * float(b.dados["u"])) * signf(b.dados["ang"])
		vento = 0.3
	haste.rotation = Vector3(0.04 * vento * sin(b.fase * 0.83) + 0.07 * tremor * sin(b.fase * 46.0), 0.0,
		0.06 * vento * sin(b.fase * 0.61 + 1.7) + 0.1 * giro)


## Parada, fica onde está; no giro, tomba para cima da ponta cravada e roda em volta dela.
func pousar(b: Bicho) -> void:
	if b.vel <= 0.0 and b.dados.get("no_chao", false):
		return
	b.dados["no_chao"] = true
	b.pos.y = fauna.chao(b.pos.x, b.pos.z)
	var base := fauna.assentar(Basis(Vector3.UP, b.rumo), b.pos, 0.5)
	var pe: int = b.dados["pe"]
	if pe < 0:
		b.vel = 0.0
		b.no.global_transform = Transform3D(base, b.pos)
		return
	var ponta := b.pos + base * PES[pe]
	var para := Fauna._xz(ponta - b.pos).normalized()
	var tomba := Basis(Vector3.UP.cross(para).normalized(), TOMBA * sin(PI * float(b.dados["u"])))
	b.no.global_transform = Transform3D(tomba * base, ponta + tomba * (b.pos - ponta))


## O susto: da sonda, o disfarce (dura, cada uma com o seu tempo); da onda, a fuga em giros, uma atrás da outra.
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
