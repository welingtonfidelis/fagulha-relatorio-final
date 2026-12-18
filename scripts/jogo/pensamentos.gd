class_name Pensamentos
extends Node
## Os pensamentos da sonda (relatório §283): quem para para olhar ou ouvir o planeta ouve a sonda pensar, e os
## pensamentos ficam mais vivos quanto mais vezes isso acontece. Quem só corre de estudo em estudo quase não os vê.
##
## A parada que conta: a sonda andou (`ANDOU` m desde o último pensamento: a ação), parou e ficou parada `PARADO` s
## na calma, fora de menu, sem fala do rádio perto e fora de um eclipse ou tempestade (relatório §356: "vento
## constante" no meio do temporal). Sai um pensamento só por parada; o próximo pede andar de novo.
## Assim quem largou o jogo ligado vê no máximo um. Com a câmera girando na parada (`OLHOU`), o pensamento é de quem
## olha; com tudo quieto, de quem ouve.
##
## O tom vem de quantas paradas já deram pensamento, no jogo todo (`historia.contemplou`, no arquivo): o vínculo é de
## quem joga, e passa de uma cópia da sonda para a seguinte, com os pensamentos de quem já caiu.

const PARADO := 14.0  # s parada na calma
const ANDOU := 8.0  # m andados desde o último pensamento
const ENTRE := 70.0  # s entre dois pensamentos, no mínimo
const COMECO := 30.0  # s de partida antes do primeiro
const RADIO := 16.0  # s depois de uma fala do rádio (o aviso dela já saiu da tela)
const OLHOU := 0.45  # rad de câmera girada na parada: olhando
const MOSTRA := 11.0  # s do pensamento na tela (com a entrada e a saída)
const TONS := [0, 3, 7, 13, 21]  # quantas paradas para cada tom: o registro, a curiosa, a pessoal, a sentida, a viva
const NOMES_TOM := ["registro", "curiosa", "pessoal", "sentida", "viva"]

## Os pensamentos: o tom (0 a 4) e, quando têm, o bioma (`b`), a hora (`hora`: dia ou noite), o jeito da parada
## (`modo`: ver ou ouvir), a fala da história que já tem de ter saído (`depois`), uma queda antes (`queda`) e o depois
## do fim (`fim`).
const LISTA := [
	# 0, o registro: a sonda só mede
	{"id": "p0_vento", "tom": 0, "modo": "ouvir", "t": "Vento constante. Nada para anotar."},
	{"id": "p0_horizonte", "tom": 0, "modo": "ver", "t": "Horizonte limpo. Nenhum alvo."},
	{"id": "p0_parada", "tom": 0, "t": "Parada. Bateria estável. Nenhum pedido da base."},
	{"id": "p0_noite", "tom": 0, "hora": "noite", "t": "Queda de luz. Sensores no modo noturno."},
	{"id": "p0_areia", "tom": 0, "b": "deserto", "t": "Areia fina nas juntas. Vou precisar limpar."},
	{"id": "p0_frio", "tom": 0, "b": "gelo", "t": "Temperatura abaixo do previsto. As pernas rangem."},
	{"id": "p0_enxame", "tom": 0, "t": "O enxame não se parece com nenhum bicho daqui. Anotado."},
	{"id": "p0_folhas", "tom": 0, "b": "floresta", "t": "Muito movimento nas folhas. Nenhum é inseto."},
	{"id": "p0_agua", "tom": 0, "b": "alagado", "t": "Água parada até o joelho. Nenhuma correnteza."},
	{"id": "p0_poeira", "tom": 0, "b": "padrao", "t": "Poeira suspensa. A visibilidade cai e volta."},
	# 1, a curiosa: repara no que não serve para nada
	{"id": "p1_sombra", "tom": 1, "modo": "ver", "t": "A sombra daquele morro anda mais devagar que as outras."},
	{"id": "p1_som", "tom": 1, "modo": "ouvir", "t": "Tem um som que não está em lista nenhuma. Fico ouvindo, para ver se ele repete."},
	{"id": "p1_parei", "tom": 1, "t": "Não era para eu parar aqui. Parei."},
	{"id": "p1_estrelas", "tom": 1, "hora": "noite", "modo": "ver", "t": "Contei as estrelas do lado esquerdo. Do lado direito, desisti."},
	{"id": "p1_luz", "tom": 1, "hora": "dia", "t": "A luz daqui demora para sair das pedras."},
	{"id": "p1_duna", "tom": 1, "b": "deserto", "t": "A areia escorre como se alguém soprasse de longe."},
	{"id": "p1_gelo", "tom": 1, "b": "gelo", "modo": "ouvir", "t": "O gelo estala sozinho. Parece que conversa."},
	{"id": "p1_folha", "tom": 1, "b": "floresta", "modo": "ver", "t": "As folhas viram para o sol devagar. Dá para ver, se a gente para."},
	{"id": "p1_pata", "tom": 1, "b": "alagado", "modo": "ouvir", "t": "A água faz um barulho diferente embaixo de cada pata."},
	{"id": "p1_brilho", "tom": 1, "b": "padrao", "t": "Um brilho no meio da poeira. Sumiu antes de eu medir."},
	# 2, a pessoal: fica sem motivo
	{"id": "p2_fiquei", "tom": 2, "t": "Não tem dado nenhum para tirar daqui. Fiquei mesmo assim."},
	{"id": "p2_camera", "tom": 2, "modo": "ver", "t": "Queria que a câmera guardasse isto sem número nenhum por cima."},
	{"id": "p2_ruido", "tom": 2, "modo": "ouvir", "t": "Desliguei o ruído das pernas para ouvir melhor. Não sabia que podia."},
	{"id": "p2_menor", "tom": 2, "hora": "noite", "t": "De noite eu fico menor. O planeta fica maior."},
	{"id": "p2_cor", "tom": 2, "depois": "nome", "t": "Vou contar isto para a Dalva. Não sei como se conta uma cor."},
	{"id": "p2_pele", "tom": 2, "depois": "mesmas",
		"t": "O enxame mudou de cor com o planeta. A pele é daqui. O resto veio de outro lugar."},
	{"id": "p2_nona", "tom": 2, "depois": "eram_voce", "t": "Se eu sou a nona, as outras também paravam para olhar? Ninguém escreveu isso nas caixas."},
	{"id": "p2_calor", "tom": 2, "b": "deserto", "hora": "dia", "t": "O calor sobe do chão e entorta o horizonte. Espero ele desentortar."},
	{"id": "p2_branco", "tom": 2, "b": "gelo", "modo": "ver", "t": "Tudo aqui é branco, e nenhum branco é igual ao outro."},
	{"id": "p2_canto", "tom": 2, "b": "floresta", "modo": "ouvir", "t": "Alguma coisa canta lá no alto. Não é para mim. Escuto assim mesmo."},
	{"id": "p2_ceu", "tom": 2, "b": "alagado", "modo": "ver", "t": "O céu está no chão também. Ando por cima dele com cuidado."},
	{"id": "p2_rastro", "tom": 2, "b": "padrao", "t": "Meu rastro some na poeira. Volto a olhar para ver se ainda está lá."},
	# 3, a sentida: o medo, a beleza e as outras
	{"id": "p3_passos", "tom": 3, "t": "Sei quantos passos faltam até o próximo estudo. Não quero dar nenhum agora."},
	{"id": "p3_silencio", "tom": 3, "modo": "ouvir", "t": "Quando os insetos param, o silêncio pesa. Hoje ele está leve."},
	{"id": "p3_bonito", "tom": 3, "modo": "ver", "t": "Se eu apagar aqui, alguém vai saber que isto era bonito?"},
	{"id": "p3_medo", "tom": 3, "hora": "noite", "t": "Tenho medo da noite. Mas é de noite que eu vejo mais longe."},
	{"id": "p3_guardas", "tom": 3, "depois": "guardas", "t": "Ninguém veio buscá-los. Eles continuam no posto. Conheço essa espera."},
	{"id": "p3_antigas", "tom": 3, "depois": "v2c", "t": "As sondas antigas também viam isto. Ninguém respondeu a elas. Respondo por elas: era bonito."},
	{"id": "p3_colina", "tom": 3, "queda": true, "t": "Às vezes penso numa colina que eu nunca vi. Deve ter sido de outra de mim."},
	{"id": "p3_dunas", "tom": 3, "b": "deserto", "t": "As dunas apagam os meus rastros. Gosto e não gosto disso."},
	{"id": "p3_reflexo", "tom": 3, "b": "gelo", "hora": "noite", "t": "A luz bate no gelo e volta para o céu. Nada aqui se perde de verdade."},
	{"id": "p3_sentar", "tom": 3, "b": "floresta", "t": "Se a colônia vier, alguém vai sentar aqui. Espero que pare também."},
	{"id": "p3_chuva", "tom": 3, "b": "alagado", "modo": "ouvir", "t": "A água no casco soa como dedos batendo. Como alguém querendo entrar."},
	{"id": "p3_cinza", "tom": 3, "b": "padrao", "t": "Tudo aqui é da mesma cor. Aprendi a gostar dela."},
	# 4, a viva: a sonda sabe que é ela quem para
	{"id": "p4_quero", "tom": 4, "t": "Eu paro porque quero. Não está em protocolo nenhum. Acho que isso sou eu."},
	{"id": "p4_minha", "tom": 4, "modo": "ver", "t": "Fico olhando até a vista ficar minha. Depois eu sigo."},
	{"id": "p4_respira", "tom": 4, "modo": "ouvir", "t": "Aprendi a ouvir o planeta respirar. Ele respira devagar, como quem dorme."},
	{"id": "p4_noite", "tom": 4, "hora": "noite", "t": "Hoje a noite não me assusta. Estou dentro dela, e ela é bonita."},
	{"id": "p4_sol", "tom": 4, "hora": "dia", "t": "O sol esquenta o casco. Fico quieta, como um bicho no sol."},
	{"id": "p4_medir", "tom": 4, "t": "Fui feita para medir. Mas tem coisa que só se guarda parando."},
	{"id": "p4_gostar", "tom": 4, "t": "Ninguém me disse que eu podia gostar de um lugar. Gostei assim mesmo."},
	{"id": "p4_guardas", "tom": 4, "depois": "guardas",
		"t": "Quando a colônia descer, eles vão lutar até o último. Ninguém avisou a eles que acabou."},
	{"id": "p4_dalva", "tom": 4, "depois": "nome", "t": "Quando a Dalva chamar, queria mostrar isto a ela. Guardei."},
	{"id": "p4_marca", "tom": 4, "queda": true, "t": "Se mandarem outra depois de mim, que ela pare aqui também. Deixo o lugar marcado."},
	{"id": "p4_lugar", "tom": 4, "fim": true, "t": "Já mandei o relatório. Fico porque aqui é um lugar, não um ponto da lista."},
]

var historia: Historia
var modo: ModoSonda
var jogo: Jogo
var rapido := false  # (bot) as esperas curtas
var pensados := 0  # nesta partida
var ultimo := {}  # o último pensamento, com o jeito da parada (`modo`)
var _parado_t := 0.0
var _andou := 0.0
var _olhar := 0.0
var _desde := INF
var _t := 0.0
var _antes := Vector3.INF
var _yaw := 0.0
var _pitch := 0.0


func montar(h: Historia) -> void:
	historia = h
	modo = h.modo
	jogo = h.jogo
	var d := Historia._dados()
	if not d.get("pensou") is Array:
		d["pensou"] = []
	d["contemplou"] = int(d.get("contemplou", 0))


## Quantas paradas já deram pensamento, no jogo todo.
static func contemplou() -> int:
	return int(Historia._dados().get("contemplou", 0))


## Os pensamentos já pensados, na ordem (o arquivo da Terra).
static func pensou() -> Array:
	var p: Variant = Historia._dados().get("pensou")
	return p if p is Array else []


static func tom() -> int:
	var n := contemplou()
	var t := 0
	for k in TONS.size():
		if n >= int(TONS[k]):
			t = k
	return t


static func de(id: String) -> Dictionary:
	for p: Dictionary in LISTA:
		if String(p["id"]) == id:
			return p
	return {}


func _process(delta: float) -> void:
	if modo == null or modo.corpo == null or modo.corpo.destruido:
		return
	_t += delta
	_desde += delta
	var p := modo.onde()
	if _antes.is_finite():
		_andou += Vector2(p.x - _antes.x, p.z - _antes.z).length()
	_antes = p
	var cam := jogo.camera
	var giro := 0.0
	if cam:
		giro = absf(wrapf(cam.yaw - _yaw, -PI, PI)) + absf(cam.pitch - _pitch)
		_yaw = cam.yaw
		_pitch = cam.pitch
	if not modo.parada and _parado_t > 0.0 and jogo.hud_jogo.pensando():
		jogo.hud_jogo.soltar_pensamento()  # (andou: o pensamento sai, nunca fica andando)
	if not modo.parada or not modo.calma() or modo.menu or (modo.eventos and modo.eventos.fase != Eventos.Fase.ESPERA):
		_parado_t = 0.0
		_olhar = 0.0
		return
	_parado_t += delta
	_olhar += giro
	if _andou < (3.0 if rapido else ANDOU) or _parado_t < (2.0 if rapido else PARADO):
		return
	if _desde < (3.0 if rapido else ENTRE) or _t < (2.0 if rapido else COMECO) or historia._vez < (1.0 if rapido else RADIO):
		return
	_pensar("ver" if _olhar >= OLHOU else "ouvir")


## Um pensamento para esta parada (o de tom mais alto que ainda não saiu, o mais justo para o lugar e o jeito da
## parada); sem nenhum novo, o mais antigo dos que servem. Desarma até a sonda andar de novo.
func _pensar(jeito: String) -> void:
	_andou = 0.0
	_desde = 0.0
	var p := escolher(jeito)
	if p.is_empty():
		return
	var d := Historia._dados()
	d["contemplou"] = contemplou() + 1
	var lista: Array = d["pensou"]
	lista.erase(String(p["id"]))
	lista.append(String(p["id"]))
	pensados += 1
	ultimo = p.duplicate()
	ultimo["modo_parada"] = jeito
	mostrar(String(p["t"]), int(p["tom"]))
	print("PENSAMENTO (%s, tom %d, %s, %d paradas): \"%s\"" % [p["id"], int(p["tom"]), jeito, contemplou(), p["t"]])


func escolher(jeito: String) -> Dictionary:
	var m := TerrenoTeste.mundo()
	var bioma := m.bioma if m else ""
	var noite := modo.dia_noite != null and modo.dia_noite.noite()
	var queda := not (Historia._dados().get("quedas", []) as Array).is_empty()
	var fim := Historia.pos_jogo()
	var max_tom := tom()
	var ja := pensou()
	var melhor := {}
	var nota := -INF
	for p: Dictionary in LISTA:
		if int(p["tom"]) > max_tom:
			continue
		if p.has("b") and String(p["b"]) != bioma:
			continue
		if p.has("hora") and (String(p["hora"]) == "noite") != noite:
			continue
		if p.has("modo") and String(p["modo"]) != jeito:
			continue
		if p.has("depois") and not Historia.vista(String(p["depois"])):
			continue
		if (p.has("queda") and not queda) or (p.has("fim") and not fim):
			continue
		# o tom mais alto primeiro, e o mais justo (com mais condições) dentro do tom; os já pensados no fim da fila,
		# o mais antigo antes
		var n := float(p["tom"]) * 10.0 + float(p.size() - 3)
		var k := ja.find(String(p["id"]))
		if k >= 0:
			n -= 1000.0 + float(k)
		if n > nota:
			nota = n
			melhor = p
	return melhor


## Na tela, a legenda do terço de baixo (relatório §284), na cor do tom: do azul frio ao dourado.
func mostrar(texto: String, t: int) -> void:
	jogo.hud_jogo.pensamento(texto, cor_do_tom(t), MOSTRA)


static func cor_do_tom(t: int) -> Color:
	return Color(0.62, 0.74, 0.82).lerp(Color(1.0, 0.86, 0.66), t / 4.0)
